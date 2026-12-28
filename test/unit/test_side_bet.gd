extends GutTest
## Tier-1-Tests der Nebenwetten (SideBet): Auslage aus dem Stand des Topfs, Bedingungs-Auswertung gegen eine
## Rundenbilanz, Einsatz, Abrechnung und Etiketten.

## Höchste Freischalt-Stufe im Katalog - damit rollt jede Vorlage.
const TOP_TIER := 10
const EASY := SideBet.ODDS_EASY
const MEDIUM := SideBet.ODDS_MEDIUM
const HARD := SideBet.ODDS_HARD

const Drive := preload("res://test/stage_drive.gd")

var run: GameRun

func after_each() -> void:
	SideBet.ENABLED = false

func before_each() -> void:
	SideBet.ENABLED = true
	run = GameRun.new_run()
	Drive.begin(run, 1200)

func _rng(seed_value := 3) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return rng

func _roll(count := 99, tier := TOP_TIER, quota := 400, seed_value := 3) -> Array[SideBet]:
	return SideBet.roll_offers(count, tier, quota, run, _rng(seed_value))

func _loot(tier := Pack.RARITY_COMMON) -> Dictionary:
	var item := PotPrize.money_piece(tier)
	run.pot.add_loot(item)
	return item

func _fill_loot(count: int) -> void:
	for i in count:
		_loot(i % 4)

func _result(overrides: Dictionary = {}) -> Dictionary:
	var base := {
		"cleared": true, "combo_counts": {}, "best_hand_score": 0,
		"first_hand_score": 0, "dice_scored": 0, "farkled": false,
		"stages_cleared": 0, "distinct_combos": 0, "hands_taken": 0,
		"combo_repeated": false, "high_hand": false,
		"max_hand_dice": 0, "full_combos": 0, "blind_hand": 0,
	}
	for key in overrides:
		base[key] = overrides[key]
	return base

func _bet(id: String, quota: int = 0) -> SideBet:
	for t in SideBet.TEMPLATES:
		if t["id"] == id:
			return SideBet._from_template(t, quota)
	return null

# --- Die Auslage --------------------------------------------------------------

func test_roll_offers_returns_distinct_bets():
	_fill_loot(5)
	for i in 20:
		var ids := {}
		var bets := _roll(3, TOP_TIER, 400, i)
		assert_eq(bets.size(), 3)
		for bet in bets:
			ids[bet.id] = true
			assert_eq(int(bet.prize["tier"]), bet.prize_tier, "der Gewinn liegt fertig dabei")
		assert_eq(ids.size(), 3, "keine Dubletten in der Auslage")

func test_the_loot_limits_the_offers():
	assert_true(_roll().is_empty(), "ohne Beute keine Wette")
	_fill_loot(2)
	assert_eq(_roll(3).size(), 2)
	_fill_loot(60)
	assert_eq(_roll().size(), SideBet.TEMPLATES.size())

func test_every_offer_stakes_its_own_piece():
	_fill_loot(4)
	for i in 40:
		var seen: Array[Dictionary] = []
		for bet in _roll(4, TOP_TIER, 400, i):
			assert_true(run.pot.has_loot(bet.stake_item))
			for other in seen:
				assert_not_same(other, bet.stake_item)
			seen.append(bet.stake_item)

func test_better_loot_is_staked_more_often():
	_loot()
	_loot(Pack.RARITY_EPIC)
	var epic := 0
	for i in 200:
		epic += 1 if int(_roll(1, TOP_TIER, 400, i)[0].stake_item["tier"]) == Pack.RARITY_EPIC else 0
	assert_between(epic, 125, 175, "Gewicht 3 gegen 1")

func test_roll_offers_filters_by_tier():
	_fill_loot(60)
	var ids := {}
	for bet in _roll(99, SideBet.UNLOCK_BASE):
		assert_eq(bet.unlock_level, SideBet.UNLOCK_BASE, "keine höhere Stufe in der Auslage")
		ids[bet.id] = true
	assert_gt(ids.size(), 3)
	ids.clear()
	for bet in _roll():
		ids[bet.id] = true
	assert_true(ids.has("circuit_contract") and ids.has("quick_start"))
	assert_false(ids.has("resupply") or ids.has("clean_room"), "gestrichen")

func test_the_loot_table():
	for odds in [EASY, MEDIUM, HARD]:
		for tier in [Pack.RARITY_COMMON, Pack.RARITY_RARE, Pack.RARITY_EPIC]:
			var bet := _bet("big_hand")
			bet.odds = odds
			bet.stake_loot(PotPrize.money_piece(tier))
			assert_eq(bet.prize_tier, tier if odds == EASY else tier + 1)
			assert_eq(bet.returns_stake, odds != MEDIUM)
		var top := _bet("big_hand")
		top.odds = odds
		top.stake_loot(PotPrize.money_piece(Pack.RARITY_LEGENDARY))
		assert_eq(top.prize_tier, Pack.RARITY_EPIC, "höher geht die Leiter nicht")
		assert_true(top.returns_stake)

func test_the_offers_share_one_room():
	_fill_loot(40)
	for i in 40:
		var souls := {}
		for bet in _roll(99, TOP_TIER, 400, i):
			if String(bet.prize["kind"]) == PotPrize.ITEM_SOUL:
				var id := (bet.prize["pack"] as Pack).essence_id
				assert_false(souls.has(id), "keine Essenz zweimal")
				souls[id] = true

func test_nice_target_rounds_to_readable_numbers():
	assert_eq(SideBet._nice_target(390.0), 400, "unter 1000 auf 25er")
	assert_eq(SideBet._nice_target(412.0), 400)
	assert_eq(SideBet._nice_target(1137.0), 1100, "ab 1000 auf 100er")
	assert_eq(SideBet._nice_target(5.0), 25, "Mindestziel")

func test_scaled_target_follows_quota():
	var bet := _bet("big_hand", 525)  # Faktor 1.0
	assert_eq(bet.target, SideBet._nice_target(525.0))
	var whale := _bet("whale", 600)  # Faktor 2.5
	assert_eq(whale.target, SideBet._nice_target(1500.0))

func test_scaled_description_carries_the_number():
	var bet := _bet("big_hand", 400)
	assert_true(bet.description.contains("400"), "Ziel steht in der Beschreibung")
	assert_false(bet.description.contains("%"), "Formatstring ist gefüllt")

func test_offer_targets_are_frozen_at_roll_time():
	_fill_loot(60)
	for bet in _roll(99, TOP_TIER, 300):
		if bet.target_factor > 0.0:
			assert_eq(bet.target, SideBet._nice_target(300.0 * bet.target_factor))

# --- Bedingungen: Bestand -----------------------------------------------------

func test_unwon_when_round_not_cleared():
	var bet := _bet("clean_run")
	assert_false(bet.evaluate(_result({"cleared": false, "farkled": false})),
		"verlorene Runde verliert jede Wette")

func _counts(counts: Dictionary) -> Dictionary:
	return _result({"combo_counts": counts})

func test_combo_bet_needs_exactly_that_combination():
	var bet := _bet("full_house")
	assert_true(bet.evaluate(_counts({DiceScoring.FULL_HOUSE: 1})), "Full House gewinnt")
	assert_true(bet.evaluate(_counts({DiceScoring.FULL_HOUSE: 3})), "auch mehrmals")
	assert_false(bet.evaluate(_counts({DiceScoring.SIX_KIND: 1})), "besser zählt nicht")
	assert_false(bet.evaluate(_counts({DiceScoring.TWO_PAIR: 2})), "schwächer auch nicht")

func test_combo_count_bet_needs_the_exact_number():
	var bet := _bet("two_pair")  # genau 2× Zwei Paare
	assert_true(bet.evaluate(_counts({DiceScoring.TWO_PAIR: 2, DiceScoring.TWO_KIND: 3})))
	assert_false(bet.evaluate(_counts({DiceScoring.TWO_PAIR: 1})), "zu wenig")
	assert_false(bet.evaluate(_counts({DiceScoring.TWO_PAIR: 3})), "zu viel")
	assert_false(bet.evaluate(_counts({DiceScoring.THREE_PAIRS: 2})), "andere Kombination")
	assert_eq(bet.live_state(_counts({DiceScoring.TWO_PAIR: 1})), SideBet.Live.PENDING)
	assert_eq(bet.live_state(_counts({DiceScoring.TWO_PAIR: 2})), SideBet.Live.ON_TRACK)
	assert_eq(bet.live_state(_counts({DiceScoring.TWO_PAIR: 3})), SideBet.Live.FAILED, "überzogen")
	assert_false(bet.decides_early(), "ein Treffer kann noch überzogen werden")
	assert_eq(bet.goal_text(), "Genau 2× Zwei Paare")
	assert_eq(bet.stand(_counts({DiceScoring.TWO_PAIR: 1})), "1 / 2")

func test_hand_score_bet():
	var bet := _bet("big_hand", 400)
	assert_true(bet.evaluate(_result({"best_hand_score": 400})))
	assert_true(bet.evaluate(_result({"best_hand_score": 999})))
	assert_false(bet.evaluate(_result({"best_hand_score": 399})))

func test_many_dice_bet():
	var bet := _bet("bulk_order")  # >= 20 gewertete Würfel
	assert_true(bet.evaluate(_result({"dice_scored": 20})))
	assert_false(bet.evaluate(_result({"dice_scored": 19})))

func test_no_farkle_bet():
	var bet := _bet("clean_run")
	assert_true(bet.evaluate(_result({"farkled": false})))
	assert_false(bet.evaluate(_result({"farkled": true})))

# --- Bedingungen: neue Sorten -------------------------------------------------

func test_first_hand_bet():
	var bet := _bet("quick_start", 500)  # Faktor 0.6 -> 300
	assert_eq(bet.target, 300)
	assert_true(bet.evaluate(_result({"first_hand_score": 300, "hands_taken": 2})))
	assert_false(bet.evaluate(_result({"first_hand_score": 299, "best_hand_score": 900,
		"hands_taken": 2})), "eine spätere Hand rettet nichts")

func test_first_hand_live_state_decides_after_the_first_hand():
	var bet := _bet("quick_start", 500)
	assert_eq(bet.live_state(_result()), SideBet.Live.PENDING, "vor der ersten Hand offen")
	assert_eq(bet.live_state(_result({"hands_taken": 1, "first_hand_score": 300})),
		SideBet.Live.ON_TRACK)
	assert_eq(bet.live_state(_result({"hands_taken": 1, "first_hand_score": 120})),
		SideBet.Live.FAILED, "zu schwache erste Hand ist endgültig")

func test_overcharge_bet():
	var bet := _bet("overclocker")  # 3 Stufen
	assert_true(bet.evaluate(_result({"stages_cleared": 3})))
	assert_false(bet.evaluate(_result({"stages_cleared": 2})))
	assert_eq(bet.live_state(_result({"stages_cleared": 2})), SideBet.Live.PENDING)
	assert_eq(bet.live_state(_result({"stages_cleared": 4})), SideBet.Live.ON_TRACK)

func test_distinct_combos_bet():
	var bet := _bet("connoisseur")  # 4 Sorten
	assert_true(bet.evaluate(_result({"distinct_combos": 4})))
	assert_false(bet.evaluate(_result({"distinct_combos": 3})))
	assert_eq(bet.live_state(_result({"distinct_combos": 3})), SideBet.Live.PENDING)

func test_a_clean_bet_dies_with_a_fumble():
	var bet := _bet("collector")  # 5 Sorten ohne Fumble
	assert_true(bet.evaluate(_result({"distinct_combos": 5})))
	assert_false(bet.evaluate(_result({"distinct_combos": 5, "farkled": true})))
	assert_eq(bet.live_state(_result({"distinct_combos": 2, "farkled": true})), SideBet.Live.FAILED)
	assert_false(bet.decides_early(), "ein späterer Fumble kann sie noch reißen")

func test_blind_by_hand_bet():
	var bet := _bet("efficiency")  # Blind bis Hand 3
	assert_true(bet.evaluate(_result({"blind_hand": 3, "hands_taken": 5})))
	assert_false(bet.evaluate(_result({"blind_hand": 4, "hands_taken": 5})), "zu spät")
	assert_false(bet.evaluate(_result({"blind_hand": 0})), "nie erreicht")
	assert_eq(bet.live_state(_result({"hands_taken": 2})), SideBet.Live.PENDING)
	assert_eq(bet.live_state(_result({"hands_taken": 2, "blind_hand": 2})), SideBet.Live.ON_TRACK)
	assert_eq(bet.live_state(_result({"hands_taken": 3})), SideBet.Live.FAILED, "dritte Hand ohne Blind")
	assert_true(bet.decides_early())

func test_comeback_bet_needs_a_farkle():
	var bet := _bet("comeback")
	assert_true(bet.evaluate(_result({"farkled": true})))
	assert_false(bet.evaluate(_result({"farkled": false})), "ohne Farkle kein Comeback")
	assert_eq(bet.live_state(_result({"farkled": false})), SideBet.Live.PENDING)
	assert_eq(bet.live_state(_result({"farkled": true})), SideBet.Live.ON_TRACK)

func test_high_dice_bet():
	var bet := _bet("upper_class")
	assert_true(bet.evaluate(_result({"high_hand": true})))
	assert_false(bet.evaluate(_result({"high_hand": false})))
	assert_eq(bet.live_state(_result({"high_hand": false})), SideBet.Live.PENDING)

func test_max_hand_dice_bet():
	var bet := _bet("small_fry")  # keine Hand > 3 Würfel
	assert_true(bet.evaluate(_result({"max_hand_dice": 3})))
	assert_false(bet.evaluate(_result({"max_hand_dice": 4})))
	assert_eq(bet.live_state(_result({"max_hand_dice": 4})), SideBet.Live.FAILED)

func test_full_hands_bet():
	var bet := _bet("full_grip")  # 2 Kombinationen aus sechs Würfeln
	assert_true(bet.evaluate(_result({"full_combos": 2})))
	assert_false(bet.evaluate(_result({"full_combos": 1})))
	assert_eq(bet.live_state(_result({"full_combos": 1})), SideBet.Live.PENDING)
	assert_eq(bet.live_state(_result({"full_combos": 2})), SideBet.Live.ON_TRACK)

func test_no_repeat_bet():
	var bet := _bet("variety")
	assert_true(bet.evaluate(_result({"combo_repeated": false})))
	assert_false(bet.evaluate(_result({"combo_repeated": true})))
	assert_eq(bet.live_state(_result({"combo_repeated": true})), SideBet.Live.FAILED)

# --- Anzeige ------------------------------------------------------------------

func test_live_state_combo():
	var bet := _bet("full_house")
	assert_eq(bet.live_state(_counts({DiceScoring.FULL_HOUSE: 1})),
		SideBet.Live.ON_TRACK, "Full House erreicht -> on track")
	assert_eq(bet.live_state(_counts({DiceScoring.FOUR_KIND_AND_PAIR: 1})),
		SideBet.Live.PENDING, "anderes -> noch offen (kann noch kommen)")

func test_live_state_many_dice_waits_until_reached():
	var bet := _bet("bulk_order")  # >= 20 Würfel
	assert_eq(bet.live_state(_result({"dice_scored": 19})), SideBet.Live.PENDING)
	assert_eq(bet.live_state(_result({"dice_scored": 20})), SideBet.Live.ON_TRACK)

func test_live_state_no_farkle_fails_on_farkle():
	var bet := _bet("clean_run")
	assert_eq(bet.live_state(_result({"farkled": false})), SideBet.Live.ON_TRACK)
	assert_eq(bet.live_state(_result({"farkled": true})), SideBet.Live.FAILED)

func test_progress_fraction_hand_score():
	var bet := _bet("big_hand", 400)
	assert_almost_eq(bet.progress_fraction(_result({"best_hand_score": 200})), 0.5, 0.01)
	assert_eq(bet.progress_fraction(_result({"best_hand_score": 800})), 1.0, "über Ziel gedeckelt")

func test_progress_fraction_is_binary_for_flag_conditions():
	assert_eq(_bet("variety").progress_fraction(_result({"combo_repeated": true})), 0.0)
	assert_eq(_bet("variety").progress_fraction(_result({"combo_repeated": false})), 1.0)
	assert_eq(_bet("upper_class").progress_fraction(_result({"high_hand": true})), 1.0)

func test_stand_counts_progress():
	assert_eq(_bet("big_hand", 400).stand(_result({"best_hand_score": 260})), "260 / 400")
	assert_eq(_bet("bulk_order").stand(_result({"dice_scored": 6})), "6 / 20")
	assert_eq(_bet("clean_run").stand(_result({"farkled": false})), "")
	assert_eq(_bet("overclocker").stand(_result({"stages_cleared": 1})), "1 / 3")
	assert_eq(_bet("efficiency").stand(_result({"hands_taken": 2})), "Hand 2 / 3")

func test_every_template_carries_an_odds_class():
	for t in SideBet.TEMPLATES:
		assert_true([EASY, MEDIUM, HARD].has(float(t.get("odds", 0.0))), "%s: eine der drei Quoten" % t["id"])
		for dead in ["stake", "stake_packs", "stake_energy", "payout", "special"]:
			assert_false(t.has(dead), "%s trägt kein %s mehr" % [t["id"], dead])

func test_template_ids_are_unique():
	var ids := {}
	for t in SideBet.TEMPLATES:
		var id: String = t["id"]
		assert_false(ids.has(id), "doppelte Vorlagen-id: %s" % id)
		ids[id] = true

func test_stake_and_reward_labels():
	var bet := _bet("big_hand", 400)
	bet.stake_loot(PotPrize.money_piece(Pack.RARITY_COMMON))
	bet.prize = PotPrize.powerbank_piece()
	assert_eq(bet.reward_label(), "Powerbank")
	bet.stake_loot(PotPrize.money_piece(Pack.RARITY_LEGENDARY))
	assert_eq(bet.stake_label(), PotPrize.item_name(bet.stake_item))
	assert_eq(bet.reward_label(), "Powerbank + Einsatz zurück")

## Der Setzen-Knopf nennt die Bedingung KURZ: jede Vorlage hat einen Kern und bleibt knapp.
func test_every_template_has_a_short_goal():
	for t: Dictionary in SideBet.TEMPLATES:
		var bet := SideBet._from_template(t, 3225)
		var parts := bet.goal_parts()
		assert_eq(parts.size(), 3, "%s: davor, Kern, danach" % t["id"])
		assert_ne(parts[1], "", "%s hat einen Kern" % t["id"])
		assert_lte(bet.goal_text().length(), 34, "%s bleibt kurz (%s)" % [t["id"], bet.goal_text()])
		assert_lt(bet.goal_text().length(), bet.description.length() + 1,
			"%s: nie länger als der volle Satz" % t["id"])


# --- Setzen und Abrechnen im Lauf -----------------------------------------------

const WIN := {"cleared": true, "farkled": false}
const LOSS := {"cleared": true, "farkled": true}

## Setzt ein frisches Stück Beute; mittel: der Gewinn liegt eine Stufe höher, der Einsatz ist weg.
func _clean(tier := Pack.RARITY_COMMON) -> SideBet:
	var bet := _bet("clean_run")
	bet.stake_loot(_loot(tier))
	bet.prize = PotPrize.money_piece(bet.prize_tier)
	return bet

func test_a_stake_leaves_the_pot_at_once():
	var bet := _clean()
	watch_signals(run)
	assert_true(run.place_side_bet(bet))
	assert_true(run.pot.loot.is_empty())
	assert_signal_emitted(run, "side_bets_changed")
	assert_signal_emitted(run, "pot_changed")
	assert_false(run.place_side_bet(bet))
	assert_eq(run.active_side_bets, [bet] as Array[SideBet])

func test_a_loot_stake_is_exactly_that_piece():
	var other := _loot()
	var item := _loot()
	var bet := _bet("clean_run")
	bet.stake_loot(item)
	bet.prize = PotPrize.money_piece(bet.prize_tier)
	var twin := _bet("big_hand")
	twin.stake_loot(item)
	assert_true(run.place_side_bet(bet))
	assert_eq(run.pot.loot.size(), 1)
	assert_same(run.pot.loot[0], other)
	assert_false(run.can_place_side_bet(twin), "das Stück ist schon verwettet")

func test_a_fumble_leaves_the_stakes_alone():
	run.priced_fumbles = 9
	var item := _loot()
	var loot_bet := _bet("tinkerer")  # leicht: das Stück kehrt zurück
	loot_bet.stake_loot(item)
	loot_bet.prize = PotPrize.money_piece(loot_bet.prize_tier)
	run.place_side_bet(loot_bet)
	run.place_side_bet(_clean())
	_loot()
	run.book_fumble(false)
	assert_true(run.pot.loot.is_empty())
	var won := run.resolve_side_bets({"cleared": true, "farkled": true, "distinct_combos": 3})
	assert_eq(won, [loot_bet] as Array[SideBet])
	assert_eq(run.pot.loot.size(), 2)
	assert_true(run.pot.has_loot(item), "der Einsatz ist zurück")

func test_a_lost_stake_is_gone():
	for result: Dictionary in [LOSS, {"cleared": false}]:
		run.place_side_bet(_clean())
		assert_true(run.resolve_side_bets(result).is_empty())
		assert_true(run.pot.loot.is_empty())
		assert_true(run.active_side_bets.is_empty())

func test_running_bets_count_as_taken_room():
	var charm: Charm = Charm.all().filter(func(c: Charm) -> bool: return c.rarity == Charm.RARITY_LEGENDARY)[0]
	var free := int(PotPrize.room_of(run)["projectors"])
	var bet := _bet("clean_run")
	bet.prize = {"kind": PotPrize.ITEM_CHARM, "tier": Pack.RARITY_LEGENDARY, "charm": charm}
	bet.stake_item = {"kind": PotPrize.ITEM_CHARM, "tier": Pack.RARITY_LEGENDARY, "charm": charm}
	run.active_side_bets.append(bet)
	var room := PotPrize.room_of(run)
	assert_eq(int(room["projectors"]), free - 2, "Gewinn und Einsatz")
	assert_true((room["charms"] as Array).has(charm.id))

func test_parked_bets_never_show_nor_stand():
	assert_true(run.can_place_side_bet(_clean()))
	SideBet.ENABLED = false
	assert_false(run.side_bets_open())
	assert_false(run.can_place_side_bet(_clean()))
	assert_true(_roll().is_empty())

func test_a_win_goes_straight_to_the_player():
	var bet := _clean()
	run.place_side_bet(bet)
	run.resolve_side_bets(WIN)
	Drive.win(run, 1, _rng())
	var r := run.take_pot()
	assert_true((r["loot"] as Array).has(bet.prize))
	assert_gte(run.money, int(bet.prize["amount"]))

# Eine Diskette ragt über ihre Fassung hinaus: höchstens eine je Auslage, und sie steht oben.
func test_a_charm_prize_comes_alone_and_first() -> void:
	var run := GameRun.new_run()
	for i in 3:
		run.pot.add_loot(PotPrize.money_piece(Pack.RARITY_COMMON))
	var seen := 0
	for i in 150:
		var at: Array[int] = []
		var bets := SideBet.roll_offers(3, 4, 200.0, run)
		for k in bets.size():
			if bets[k].prize["kind"] == PotPrize.ITEM_CHARM:
				at.append(k)
		if not at.is_empty():
			seen += 1
			assert_eq(at, [0] as Array[int])
	assert_gt(seen, 0, "und es gibt sie")

func test_monotone_conditions_decide_early():
	for id in ["full_house", "big_hand", "overclocker", "connoisseur", "comeback",
			"upper_class", "quick_start", "efficiency", "full_grip", "bulk_order", "shipment"]:
		assert_true(_bet(id).decides_early(),
			"%s kann mitten in der Runde erfüllt sein" % id)

func test_end_of_round_conditions_do_not():
	for id in ["pawn", "two_pair", "small_fry",
			"variety", "collector"]:
		assert_false(_bet(id).decides_early(),
			"%s entscheidet sich erst am Rundenende" % id)

func test_the_reporter_flips_exactly_once():
	var bet := _bet("big_hand")
	bet.target = 100
	assert_eq(bet.live_state({"best_hand_score": 40}), SideBet.Live.PENDING)
	assert_eq(bet.live_state({"best_hand_score": 120}), SideBet.Live.ON_TRACK)
	assert_eq(bet.live_state({"best_hand_score": 400}), SideBet.Live.ON_TRACK,
		"einmal erfüllt bleibt erfüllt - der Melder darf nur EINMAL zünden")
