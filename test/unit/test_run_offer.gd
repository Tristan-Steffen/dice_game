extends GutTest
## Angebote: welche Lage welche Karten auslegt (RunOffer) und was ihre Buchung ändert (GameRun.book_offer).

const Drive := preload("res://test/stage_drive.gd")
const BotGierig := preload("res://tools/sim/sim_bot_gierig.gd")
const LEGENDARY: Array[String] = [Essence.AURORA, Essence.QUINTESSENCE, Essence.ANTIMATTER, Essence.BACKGROUND_RADIATION,
	Essence.GAMMA_BURST]

var run: GameRun

func before_each() -> void:
	RunOffer.ENABLED = true
	run = GameRun.new_run()

func after_each() -> void:
	RunOffer.ENABLED = false
	Prestige.ENABLED = false
	GameRun.secret_projector_chance = GameRun.SECRET_PROJECTOR_CHANCE

func _rng(seed_value := 3) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return rng

## Gewinnt Etappe number mit genau diesem Level des Viertels, ohne Beute; das Angebot liegt danach aus.
func _win_at(number: int, level: int, take := true) -> void:
	Drive.skip_to(run, number)
	Drive.begin(run)
	run.stage.bars[Stage.CENTER]["runs"] = run.stage.base + level
	assert_false(run.finish_stage(_rng()).is_empty(), "Etappe %d mit Level %d" % [number, level])
	if take:
		run.take_pot(_rng())

func _ids() -> Array:
	return (run.offer.get("cards", []) as Array).map(func(card: Dictionary) -> String: return card["id"])

func _card(id: String) -> Dictionary:
	return run.offer["cards"][_ids().find(id)]

func _book(id: String, charm := -1, block := -1) -> Dictionary:
	return run.book_offer(_ids().find(id), charm, block, _rng())

func _fill_charms(count: int) -> void:
	for charm: Charm in [Charm.rabbits_foot(), Charm.parrot_totem(), Charm.patchwork_rug(), Charm.rag_collector(),
			Charm.high_flyer()].slice(0, count):
		run.owned_charms.append(charm)

func _own_essences(ids: Array[String]) -> void:
	for i in ids.size():
		run.owned_pool[i].essence_id = ids[i]

func _snapshot() -> Array:
	return [run.money, run.energy, run.projectors, run.projectors_gained, run.owned_charms.duplicate(), run.owned_packs.duplicate(),
		run.store_waiting.duplicate(), run.retired_blocks.duplicate(), run.run_goal_shift, run.goal_relief, run.prestige_pending,
		run.prestige_deals, run.pack_serial, run.offer.duplicate(true), run.bench_block, run.secret_stock.duplicate(true)]

func _assert_refused(index: int, charm := -1, block := -1, why := "") -> void:
	var before := _snapshot()
	watch_signals(run)
	assert_eq(run.book_offer(index, charm, block, _rng()), {}, why)
	assert_eq(_snapshot(), before, why)
	for signal_name in ["money_changed", "charms_changed", "stage_changed", "packs_changed", "projectors_changed"]:
		assert_signal_not_emitted(run, signal_name, why)

# --- Lagen ---

func test_the_lead_decides_between_ahead_and_on_track() -> void:
	Prestige.ENABLED = true
	for row: Array in [[10, RunOffer.ON_TRACK, 0, 0], [14, RunOffer.ON_TRACK, 4, 0], [15, RunOffer.AHEAD, 5, 2], [17, RunOffer.AHEAD, 7, 3],
			[40, RunOffer.AHEAD, 30, 15]]:
		before_each()
		run.energy = 10
		_win_at(3, row[0])
		assert_eq([run.offer["kind"], run.offer["lead"], run.offer["shift"]], row.slice(1), "Level %d" % row[0])
		var ahead: bool = row[1] == RunOffer.AHEAD
		assert_eq([run.offer["of"], run.offer["goal"], run.offer["goal_after"]],
			[RunOffer.OF_RUN, 50, 50 + int(row[3])] if ahead else [RunOffer.OF_QUARTER, 10, 10], "gehoben wird nur das Laufziel")
		assert_eq(_ids(), RunOffer.CARDS[row[1]])

func test_behind_means_a_third_of_the_section_is_missing() -> void:
	for row: Array in [[0, true], [6, true], [7, false], [10, false], [12, false]]:
		before_each()
		_win_at(2, row[0])
		assert_eq(run.offer.get("kind", "") == RunOffer.BEHIND, row[1], "Level %d" % row[0])
	before_each()
	_win_at(2, 6)
	assert_eq([run.offer["lead"], run.offer["shift"], run.offer["goal"], run.offer["goal_after"]], [-4, -3, 10, 7])
	assert_eq(_ids(), [RunOffer.RELIEF_PROJECTOR, RunOffer.RELIEF_BLOCK])
	assert_eq(_card(RunOffer.RELIEF_BLOCK)["gives"], "Viertelziel 10 → 7")

func test_the_pace_counts_only_this_quarter() -> void:
	for row: Array in [[10, 6, true], [10, 7, false], [25, 6, true], [25, 7, false]]:
		before_each()
		run.quarter_levels = [row[0]] as Array[int]
		_win_at(5, row[1])
		assert_eq(run.offer.get("kind", "") == RunOffer.BEHIND, row[2], str(row))

func test_the_last_quarter_measures_against_what_the_run_lacks() -> void:
	# Nach 36 verlangt Viertel 4 vierzehn: ein Drittel davon sind 4,7.
	for row: Array in [[36, 9, true], [36, 10, false], [45, 6, true], [45, 7, false]]:
		before_each()
		run.quarter_levels = [row[0], 0, 0] as Array[int]
		_win_at(11, row[1])
		assert_eq(run.offer.get("kind", "") == RunOffer.BEHIND, row[2], str(row))

func test_the_relief_of_the_last_quarter_lowers_both_goals() -> void:
	for row: Array in [[36, 14, 11], [40, 10, 7], [45, 10, 7]]:
		before_each()
		run.quarter_levels = [row[0], 0, 0] as Array[int]
		_win_at(11, 0)
		assert_eq([run.offer["goal"], run.offer["goal_after"]], [row[1], row[2]])
		_book(RunOffer.RELIEF_BLOCK, -1, 2)
		assert_eq([run.goal_level(), run.run_goal()], [row[2], 47], "nach %d Leveln" % row[0])
		run.begin_stage(_rng())
		assert_eq(run.stage.target, row[2], "die Karte versprach nichts Leeres")

func test_a_won_last_quarter_offers_nothing() -> void:
	run.quarter_levels = [10, 10, 10] as Array[int]
	_win_at(12, 40)
	assert_true(run.run_won())
	assert_eq([run.offer, RunOffer.roll(run)], [{}, {}])

func test_the_lead_counts_against_the_lowered_target() -> void:
	run.goal_relief = 3
	_win_at(3, 8)
	assert_eq(run.offer["lead"], 1)

func test_the_other_stages_offer_nothing() -> void:
	for number in [1, 4, 7]:
		before_each()
		_win_at(number, 0)
		assert_eq(run.offer, {}, "Etappe %d" % number)
	assert_eq(RunOffer.roll(GameRun.new_run()), {}, "im Eröffnungsladen")
	Drive.begin(run)
	assert_eq(RunOffer.roll(run), {}, "in der Etappe")

func test_parked_no_stage_lays_out_an_offer() -> void:
	for row: Array in [[3, 15], [3, 10], [2, 0]]:
		before_each()
		RunOffer.ENABLED = false
		_win_at(row[0], row[1])
		assert_eq(run.offer, {}, "Etappe %d, Level %d" % row)
	assert_false(Lexikon.has_entry(Lexikon.ANGEBOT))
	for id: String in [Lexikon.BLOCK, Lexikon.LAUFZIEL]:
		assert_false(String(Lexikon.entry(id)["body"]).contains("Angebot"), id)
	RunOffer.ENABLED = true
	assert_true(Lexikon.has_entry(Lexikon.ANGEBOT))

# --- Karten ---

func test_the_cards_name_what_they_give_and_take() -> void:
	Prestige.ENABLED = true
	_win_at(3, 15)
	var texts: Array = run.offer["cards"].map(func(card: Dictionary) -> Array: return [card["gives"], card["takes"]])
	var essence := Essence.by_id(run.offer["cards"][0]["essence"])
	assert_eq(int(essence.rarity), int(Essence.Rarity.LEGENDARY))
	assert_eq(texts, [["Legendäre Essenz: " + essence.display_name, ""], ["1 Projektor", ""], ["Prestige ×1,5", ""]])
	before_each()
	run.energy = 14
	_win_at(3, 10)
	var pack: Pack = _card(RunOffer.SWAP_ENERGY_STAMP)["pack"]
	assert_eq([pack.type, pack.rarity], [Pack.TYPE_MATERIAL, Pack.RARITY_LEGENDARY])
	assert_eq(_card(RunOffer.SWAP_ENERGY_STAMP)["gives"], "Legendärer Stempel: " + pack.stamp.value_word())
	assert_eq(run.offer["cards"].map(func(card: Dictionary) -> String: return card["takes"]), ["1 Projektor", "1 Block", "Ganze Energie (20)"],
		"das Beenden zahlte bis zum Deckel")
	assert_eq(run.offer["cards"].map(func(card: Dictionary) -> bool: return card["needs_block"]), [false, true, false])

func test_cards_nobody_can_fulfil_stay_out() -> void:
	Prestige.ENABLED = true
	run.projectors = GameRun.MAX_PROJECTORS
	_win_at(3, 15)
	assert_eq(_ids(), [RunOffer.ESSENCE, RunOffer.PRESTIGE])
	before_each()
	run.projectors = GameRun.MAX_PROJECTORS
	run.energy = GameRun.new_run().energy_cap()
	_win_at(3, 10)
	assert_eq(_ids(), [RunOffer.SWAP_PROJECTOR_ESSENCE, RunOffer.SWAP_ENERGY_STAMP], "die Ports sind voll")
	before_each()
	run.projectors = RunOffer.MIN_PROJECTORS
	run.retired_blocks = [0] as Array[int]
	_win_at(2, 0)
	assert_eq(run.offer, {}, "nichts herzugeben, also keine Seite")

func test_an_empty_store_of_energy_has_no_stamp_card() -> void:
	for row: Array in [[7, false], [8, true]]:
		before_each()
		_win_at(3, 10, false)
		run.energy = row[0]
		run.take_pot(_rng())
		assert_eq(_ids().has(RunOffer.SWAP_ENERGY_STAMP), row[1], "%d Energie" % row[0])

func test_the_essence_is_one_nobody_holds() -> void:
	for free in LEGENDARY:
		before_each()
		var held := LEGENDARY.duplicate()
		held.erase(free)
		_own_essences([held[0]] as Array[String])
		run.grant_pack(Pack.essence_card(held[1]))
		run.store_waiting.append(Pack.essence_card(held[2]))
		_win_at(3, 15, false)
		run.pot.add_loot({"kind": PotPrize.ITEM_SOUL, "tier": Pack.RARITY_LEGENDARY, "pack": Pack.essence_card(held[3])})
		run.take_pot(_rng())
		assert_eq(_card(RunOffer.ESSENCE)["essence"], free)

func test_without_a_free_essence_ahead_pays_money() -> void:
	_own_essences(LEGENDARY)
	_win_at(3, 15)
	assert_eq([_card(RunOffer.ESSENCE)["gives"], _card(RunOffer.ESSENCE)["essence"]], ["$300", ""])
	run.money = 10
	var receipt := _book(RunOffer.ESSENCE)
	assert_eq([run.money, receipt["money"], receipt["uid"]], [310, 300, -1])
	before_each()
	_own_essences(LEGENDARY)
	_win_at(3, 10)
	assert_false(_ids().has(RunOffer.SWAP_PROJECTOR_ESSENCE), "im Plan fällt die Karte weg")

func test_the_same_seed_lays_out_the_same_cards() -> void:
	var seen := {}
	for seed_value in 12:
		var rolled: Array = []
		for n in 2:
			before_each()
			_win_at(3, 10, false)
			run.take_pot(_rng(seed_value))
			rolled.append(run.offer["cards"].map(func(card: Dictionary) -> Array: return [card["gives"], card["takes"], card["essence"]]))
		assert_eq(rolled[0], rolled[1])
		seen[rolled[0][0][2]] = true
	assert_gt(seen.size(), 2, "jede freie kann es sein")

# --- Nach der Beute ---

func test_the_offer_waits_for_the_pot() -> void:
	run.energy = 0
	_win_at(3, 10, false)
	run.energy = 5
	assert_eq(run.offer, {})
	run.pot.add_loot(PotPrize.energy_piece(Pack.RARITY_EPIC))
	run.pot.add_loot(PotPrize.projector_piece())
	run.take_pot(_rng())
	assert_eq(_card(RunOffer.SWAP_ENERGY_STAMP)["takes"], "Ganze Energie (10)")
	assert_eq(run.projectors, GameRun.START_PROJECTORS + 1)

func test_a_pot_that_fills_the_last_port_drops_the_projector_card() -> void:
	run.projectors = GameRun.MAX_PROJECTORS - 1
	_win_at(3, 15, false)
	run.pot.add_loot(PotPrize.projector_piece())
	run.take_pot(_rng())
	assert_false(_ids().has(RunOffer.PROJECTOR))

# --- Buchen ---

func test_every_ahead_card_raises_the_goal_of_the_run() -> void:
	Prestige.ENABLED = true
	for id: String in RunOffer.CARDS[RunOffer.AHEAD]:
		before_each()
		_win_at(3, 17)
		var after := int(run.offer["goal_after"])
		watch_signals(run)
		var receipt := _book(id)
		assert_eq([receipt["id"], receipt["kind"], receipt["shift"]], [id, RunOffer.AHEAD, 3])
		assert_eq([run.run_goal_shift, run.run_goal(), after, run.goal_level(), run.offer], [3, 53, 53, 10, {}], "das Viertelziel bleibt")
		assert_signal_emitted(run, "stage_changed")
		assert_eq(run.stage_state()["goal"]["run"], {"level": 17, "goal": 53, "left": 36})

func test_the_essence_card_lays_the_shown_essence_into_the_store() -> void:
	_win_at(3, 15)
	var shown := String(_card(RunOffer.ESSENCE)["essence"])
	var receipt := _book(RunOffer.ESSENCE)
	assert_eq(run.pack_by_uid(receipt["uid"]).essence_id, shown)
	assert_eq([receipt["projector"], receipt["money"], receipt["charm"], receipt["block"]], [0, 0, -1, -1])

func test_a_full_store_lets_the_essence_wait() -> void:
	for i in GameRun.STORE_CAPACITY:
		run._stash_pack(Pack.number_pack())
	_win_at(3, 15)
	var shown := String(_card(RunOffer.ESSENCE)["essence"])
	var receipt := _book(RunOffer.ESSENCE)
	assert_eq([run.owned_packs.size(), run.store_waiting.size()], [GameRun.STORE_CAPACITY, 1])
	assert_eq([run.store_waiting[0].essence_id, run.store_waiting[0].pack_uid], [shown, receipt["uid"]])
	assert_true(run.owned_essence_ids().has(shown), "auch wartend gehört sie dem Spieler")

func test_the_projector_card_counts_as_gained() -> void:
	_win_at(3, 15)
	var receipt := _book(RunOffer.PROJECTOR)
	assert_eq([receipt["projector"], run.projectors, run.projectors_gained], [1, GameRun.START_PROJECTORS + 1, 1])
	assert_eq(run.projector_price(), 2 * GameRun.PROJECTOR_PRICE_STEP)

func test_a_block_buys_a_projector() -> void:
	run.choose_bench_block(2)
	_win_at(3, 10)
	run.chosen_block = 2
	var receipt := _book(RunOffer.SWAP_BLOCK_PROJECTOR, -1, 2)
	assert_eq([receipt["block"], receipt["projector"], receipt["shift"]], [2, 1, 0])
	assert_eq([run.retired_blocks, run.projectors, run.run_goal_shift], [[2] as Array[int], GameRun.START_PROJECTORS + 1, 0])
	assert_ne(run.bench_block, 2)
	assert_eq([run.chosen_block, run.uses_left(2)], [-1, 0])
	assert_false(run.block_pressable(2) or run.block_givable(2))
	run.begin_stage(_rng())
	assert_eq(run.hands_left(), 4)
	assert_false(run.choose_block(2))

func test_all_energy_buys_the_shown_stamp() -> void:
	_win_at(3, 10, false)
	run.energy = 14
	run.take_pot(_rng())
	var pack: Pack = _card(RunOffer.SWAP_ENERGY_STAMP)["pack"]
	var receipt := _book(RunOffer.SWAP_ENERGY_STAMP)
	assert_eq(run.energy, 0)
	assert_same(run.pack_by_uid(receipt["uid"]), pack)

func test_a_free_projector_buys_an_essence_without_a_sale() -> void:
	_fill_charms(2)
	_win_at(3, 10)
	assert_false(_card(RunOffer.SWAP_PROJECTOR_ESSENCE)["needs_charm"])
	var receipt := _book(RunOffer.SWAP_PROJECTOR_ESSENCE, 0)
	assert_eq([receipt["charm"], receipt["money"], receipt["projector"]], [-1, 0, -1], "die Wahl zählt nur, wo einer gehen muß")
	assert_eq([run.projectors, run.owned_charms.size()], [2, 2])

func test_a_taken_projector_sells_its_charm_first() -> void:
	for index in 3:
		before_each()
		_fill_charms(3)
		run.money = 0
		_win_at(3, 10)
		assert_true(_card(RunOffer.SWAP_PROJECTOR_ESSENCE)["needs_charm"])
		var left := run.owned_charms.duplicate()
		var worth := run.charm_sell_value(index)
		left.remove_at(index)
		var seen: Array = []
		run.projectors_changed.connect(func() -> void: seen.append([run.owned_charms.size(), run.projectors]))
		var receipt := _book(RunOffer.SWAP_PROJECTOR_ESSENCE, index)
		assert_eq([receipt["charm"], receipt["money"], run.money], [index, worth, worth])
		assert_eq(run.owned_charms, left)
		assert_eq(seen, [[2, 2]], "die Reihe schrumpft erst, wenn der Charm fort ist")
		run.charm_ids()
		run.begin_stage(_rng())
		assert_true(run.stage_running())

func test_a_given_projector_makes_none_cheaper() -> void:
	run._add_projector()
	_win_at(3, 10)
	_book(RunOffer.SWAP_PROJECTOR_ESSENCE)
	assert_eq([run.projectors, run.projectors_gained, run.projector_price()], [GameRun.START_PROJECTORS, 1, 2 * GameRun.PROJECTOR_PRICE_STEP])

func test_the_relief_lowers_only_the_next_goal() -> void:
	_win_at(2, 0)
	var receipt := _book(RunOffer.RELIEF_BLOCK, -1, 2)
	assert_eq([receipt["shift"], run.goal_relief, run.run_goal_shift, run.goal_level(), run.run_goal()], [-3, 3, 0, 7, 50], "das Laufziel bleibt")
	run.begin_stage(_rng())
	assert_eq(run.stage.target, 7)
	run.stage.bars[Stage.CENTER]["runs"] = 7
	run.finish_stage(_rng())
	run.take_pot(_rng())
	assert_eq([run.goal_relief, run.goal_level(), run.quarter_levels], [0, 10, [7] as Array[int]])
	assert_eq([run.offer["kind"], run.offer["lead"]], [RunOffer.ON_TRACK, 0], "der Vorsprung zählt gegen das gesenkte Ziel")

func test_a_relieved_goal_can_still_be_missed() -> void:
	_win_at(2, 0)
	_book(RunOffer.RELIEF_PROJECTOR)
	assert_eq(run.projectors, GameRun.START_PROJECTORS - 1)
	run.begin_stage(_rng())
	run.stage.bars[Stage.CENTER]["runs"] = 6
	run.block_uses.fill(0)
	run.block_uses[0] = 1
	run.choose_block(0)
	run.hand_open = true
	assert_eq(run.book_hand(1.0, DiceScoring.TWO_KIND, Stage.AMOUNT, {}, _rng())["lost"], Stage.LOST_NO_GOAL)
	assert_true(run.run_lost())
	assert_eq(run.offer, {})
	assert_eq(run.take_pot(), {}, "eine Niederlage legt nichts aus")

func test_prestige_counts_only_at_the_next_goal_and_multiplies() -> void:
	Prestige.ENABLED = true
	_win_at(3, 16)
	_book(RunOffer.PRESTIGE)
	assert_eq([run.prestige_pending, run.prestige_deals], [true, 0])
	_win_at(4, 1)
	_win_at(5, 7)
	assert_eq([run.prestige_pending, run.prestige_deals], [true, 0], "freie Etappen erfüllen nichts")
	Drive.begin(run)
	run.stage.bars[Stage.CENTER]["runs"] = 16 + 9
	assert_eq(run.finish_stage(), {}, "die 16 des ersten Viertels zählen hier nicht")
	run.stage.bars[Stage.CENTER]["runs"] = 16 + 17
	run.finish_stage(_rng())
	assert_eq([run.prestige_pending, run.prestige_deals], [false, 1])
	run.take_pot(_rng())
	assert_eq(run.offer["shift"], 3)
	_book(RunOffer.PRESTIGE)
	assert_eq([run.run_goal_shift, run.run_goal(), run.goal_level()], [6, 56, 10])
	_win_at(9, 11)
	assert_eq(run.prestige_deals, 2)
	assert_eq(run.stage_state()["prestige"]["worth"], Prestige.payout(44, 0, 2))

# --- Ablehnen und Verweigern ---

func test_declining_changes_nothing_else() -> void:
	_win_at(3, 15)
	var before := _snapshot()
	watch_signals(run)
	run.decline_offer()
	run.decline_offer()
	assert_signal_emit_count(run, "stage_changed", 1)
	assert_eq(run.offer, {})
	before[13] = {}
	assert_eq(_snapshot(), before)
	assert_eq(_book(RunOffer.ESSENCE), {})

func test_the_next_stage_declines() -> void:
	_win_at(3, 15)
	run.begin_stage(_rng())
	assert_eq([run.offer, run.run_goal_shift, run.stage.target], [{}, 0, 10])
	before_each()
	_win_at(3, 15, false)
	run.begin_stage(_rng())
	assert_eq(run.offer, {}, "auch eines, das erst der Beginn auslegte")
	assert_eq(run.book_offer(0), {})

func test_a_refusal_books_nothing() -> void:
	_fill_charms(3)
	_win_at(3, 10)
	_assert_refused(-1)
	_assert_refused(3)
	var essence := _ids().find(RunOffer.SWAP_PROJECTOR_ESSENCE)
	_assert_refused(essence, -1, -1, "kein Charm gewählt")
	_assert_refused(essence, 3, -1, "den gibt es nicht")
	var block := _ids().find(RunOffer.SWAP_BLOCK_PROJECTOR)
	_assert_refused(block, -1, -1, "kein Block gewählt")
	_assert_refused(block, -1, GameRun.BLOCK_COUNT, "den gibt es nicht")
	run.retired_blocks = [1] as Array[int]
	_assert_refused(block, -1, 1, "schon hergegeben")
	_assert_refused(block, -1, 0, "die letzten zwei bleiben")
	run.energy = 7
	_assert_refused(_ids().find(RunOffer.SWAP_ENERGY_STAMP), -1, -1, "zu wenig Energie")
	run.projectors = GameRun.MAX_PROJECTORS
	run.retired_blocks.clear()
	_assert_refused(block, -1, 0, "alle Ports belegt")
	run.projectors = 1
	_assert_refused(essence, 0, -1, "der letzte Projektor bleibt")
	run.projectors = 3
	run.owned_pool[0].essence_id = _card(RunOffer.SWAP_PROJECTOR_ESSENCE)["essence"]
	_assert_refused(essence, 0, -1, "ein Unikat gibt es nie zweimal")

func test_a_block_without_dice_is_none_to_give() -> void:
	for i in GameRun.BLOCK_SIZE:
		run.owned_pool.append(DieDefinition.standard())
	_win_at(2, 0)
	assert_false(run.block_givable(4))
	_assert_refused(_ids().find(RunOffer.RELIEF_BLOCK), -1, 4)
	assert_true(run.block_givable(3))

func test_a_listener_cannot_book_the_same_offer_twice() -> void:
	_win_at(3, 15)
	var second: Array = []
	run.packs_changed.connect(func() -> void: second.append(run.book_offer(0)))
	_book(RunOffer.ESSENCE)
	assert_eq(second, [{}])
	assert_eq(run.run_goal_shift, 2)

# --- Der Projektor im Schwarzmarkt ---

func _list_projector() -> void:
	run.secret_stock[0] = run._secret_offer(GameRun.KIND_PROJECTOR, null, run.projector_price())

func test_a_listed_projector_follows_the_price() -> void:
	GameRun.secret_projector_chance = 0.0
	_win_at(3, 15)
	_list_projector()
	_book(RunOffer.PROJECTOR)
	assert_eq(run.secret_stock[0][GameRun.OFFER_KIND], GameRun.KIND_PROJECTOR)
	assert_between(int(run.secret_stock[0][GameRun.OFFER_PRICE]), 8, 12)
	before_each()
	_win_at(1, 0, false)
	_list_projector()
	run.pot.add_loot(PotPrize.projector_piece())
	run.take_pot()
	assert_between(int(run.secret_stock[0][GameRun.OFFER_PRICE]), 8, 12, "auch aus der Beute")
	before_each()
	_win_at(3, 10)
	_list_projector()
	_book(RunOffer.SWAP_PROJECTOR_ESSENCE)
	assert_eq(run.secret_stock[0][GameRun.OFFER_PRICE], GameRun.PROJECTOR_PRICE_STEP, "ein hergegebener ändert ihn nicht")

func test_the_last_port_clears_the_listed_projector() -> void:
	run.projectors = GameRun.MAX_PROJECTORS - 1
	_win_at(3, 15)
	_list_projector()
	_book(RunOffer.PROJECTOR)
	assert_ne(run.secret_stock[0][GameRun.OFFER_KIND], GameRun.KIND_PROJECTOR)
	assert_false(run.secret_stock[0][GameRun.OFFER_SOLD])

# --- Der gierige Bot des Simulators ---

func _bot_books() -> Dictionary:
	var pick: Dictionary = BotGierig.new().pick_offer({"run": run})
	return run.book_offer(int(pick["index"]), int(pick.get("charm", -1)), int(pick.get("block", -1))) if not pick.is_empty() else {}

func test_the_greedy_bot_only_picks_what_can_be_booked() -> void:
	_win_at(3, 15)
	assert_eq(_bot_books()["id"], RunOffer.ESSENCE)
	before_each()
	_own_essences(LEGENDARY)
	_win_at(3, 15)
	assert_eq(_bot_books()["id"], RunOffer.PROJECTOR)
	before_each()
	_win_at(3, 10)
	assert_eq(_bot_books(), {}, "im Plan tauscht er nicht")
	before_each()
	_win_at(2, 0)
	assert_eq(_bot_books()["id"], RunOffer.RELIEF_PROJECTOR)
	before_each()
	_fill_charms(3)
	run.owned_pool[0].faces = [1, 1, 1, 1, 1, 1] as Array[int]
	_win_at(2, 0)
	assert_eq(_bot_books()["block"], 0)
	before_each()
	_fill_charms(3)
	run.retired_blocks = [0] as Array[int]
	_win_at(2, 0)
	assert_ne(_bot_books()["charm"], -1)
