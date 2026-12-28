extends GutTest
## Charms, Essenzen und Boss-Konditionen im Takt der Etappe: erste Hand, letzter Einsatz, Zähler je Block,
## volle Balken, Ablage.

const Drive := preload("res://test/stage_drive.gd")

var run: GameRun
var engine: RoundEngine

func before_each() -> void:
	run = GameRun.new_run()
	run.money = 0
	engine = RoundEngine.new(run)

func _fixed_pool(value := 6) -> void:
	var pool: Array[DieDefinition] = []
	for i in GameRun.POOL_SIZE:
		pool.append(DieDefinition.fixed(value, "fest"))
	run.owned_pool = pool

func _begin(goal := 1000000) -> void:
	engine.begin_stage()
	Drive.strip(run)
	Drive.set_goal(run, goal)

func _hand(block: int, boss := -1) -> Dictionary:
	engine.choose_block(block)
	engine.throw()
	var out := engine.take(engine.best_selection(), boss)
	if run.pending_points > 0.0:
		engine.assign(run.stage.targets()[0])
	return out

## Feste Würfel verbessern sich nie: jeder Neuwurf fumblet.
func _fumble(block: int) -> Dictionary:
	engine.choose_block(block)
	engine.throw()
	return engine.throw([0] as Array[int])

# --- Erste Hand ---

func test_the_first_hand_returns_with_the_fight() -> void:
	_fixed_pool()
	run.owned_charms.append(Charm.magic_card())
	_begin()
	assert_true(run.first_hand())
	var opening := float(_hand(0)["total"])
	assert_false(run.first_hand())
	var later := float(_hand(1)["total"])
	assert_gt(opening, later, "die Zauberkarte zündet in der ersten Hand der Etappe")
	Drive.fight(run)
	assert_true(run.first_hand(), "der Ruf eröffnet neu")
	assert_eq(float(_hand(2)["total"]), opening, "und in der ersten des Kampfs")
	assert_eq(float(_hand(3)["total"]), later)

func test_a_fumble_leaves_the_first_hand_open() -> void:
	_fixed_pool()
	_begin()
	_fumble(0)
	assert_true(run.first_hand(), "erst eine genommene Hand verbraucht sie")

func test_the_gold_rush_knows_only_the_first_hand_of_the_stage() -> void:
	_fixed_pool()
	run.owned_charms.append(Charm.gold_rush())
	_begin()
	run.money = 100
	_hand(0)
	assert_eq(run.money, 150)
	_hand(1)
	Drive.fight(run)
	var before := run.money
	_hand(2)
	assert_eq(run.money, before, "nicht noch einmal im Kampf")

# --- Letzter Einsatz ---

func test_the_beer_and_the_sediment_wait_for_the_last_use() -> void:
	for charm: Charm in [Charm.after_work_beer(), Charm.sediment()]:
		before_each()
		_fixed_pool()
		run.owned_charms.append(charm)
		_begin()
		var first := float(_hand(0)["total"])
		assert_eq(float(_hand(1)["total"]), first, "ein anderer Block fängt vorn an")
		for i in GameRun.USES_PER_BLOCK - 2:
			assert_eq(float(_hand(0)["total"]), first)
		assert_gt(float(_hand(0)["total"]), first, charm.display_name)

func test_a_returned_use_moves_the_last_one() -> void:
	_fixed_pool()
	run.owned_charms.append(Charm.recycling())
	_begin()
	for hand in GameRun.USES_PER_BLOCK:
		engine.choose_block(0)
		assert_false(run.last_use(), "Hand %d" % (hand + 1))
		_hand(0)
	engine.choose_block(0)
	assert_true(run.last_use(), "mit dem Bumerang ist es eine Hand mehr")

# --- Zähler je Block ---

func test_the_counters_belong_to_the_block() -> void:
	_fixed_pool()
	_begin()
	run.block_uses[0] = 3
	_hand(0)
	_fumble(0)
	engine.choose_block(0)
	assert_eq(run.block_mark(GameRun.MARK_HANDS), 1)
	assert_eq(run.block_mark(GameRun.MARK_FUMBLES), 1)
	assert_gt(run.block_mark(GameRun.MARK_TRIGGERS), 0)
	assert_eq(run.block_mark(GameRun.MARK_BARE), 6)
	engine.choose_block(1)
	for mark in [GameRun.MARK_HANDS, GameRun.MARK_FUMBLES, GameRun.MARK_TRIGGERS, GameRun.MARK_CRITS, GameRun.MARK_BARE]:
		assert_eq(run.block_mark(mark), 0, mark)
	assert_eq(run.stage_fumbles, 1, "die Etappe zählt alle")

func test_midnight_sun_and_volcano_count_their_own_block() -> void:
	_fixed_pool()
	run.owned_pool[0].essence_id = Essence.MIDNIGHT_SUN
	run.owned_pool[6].essence_id = Essence.VOLCANIC_LIGHTNING
	_begin()
	var sun := float(_hand(0)["total"])
	var calm := float(_hand(1)["total"])
	assert_eq(float(_hand(1)["total"]), calm, "fremde Hände wecken nichts")
	assert_gt(float(_hand(0)["total"]), sun, "die Sonne zählt ihre eigene Hand")
	_fumble(2)
	assert_eq(float(_hand(1)["total"]), calm, "der Fumble von Block 3 zählt nicht für Block 2")
	before_each()
	_fixed_pool()
	run.owned_pool[6].essence_id = Essence.VOLCANIC_LIGHTNING
	_begin()
	_fumble(1)
	assert_gt(float(_hand(1)["total"]), calm, "der eigene schon")

func test_the_counters_survive_the_call_and_end_with_the_stage() -> void:
	_fixed_pool()
	_begin()
	_hand(0)
	Drive.fight(run)
	engine.choose_block(0)
	assert_eq(run.block_mark(GameRun.MARK_HANDS), 1)
	Drive.win(run)
	engine.finish()
	engine.take_pot()
	_begin()
	engine.choose_block(0)
	assert_eq(run.block_mark(GameRun.MARK_HANDS), 0)

# --- Balken, Ablage ---

func test_the_jackpot_bell_rings_per_full_bar() -> void:
	run.owned_charms.append(Charm.jackpot_bell())
	Drive.begin(run)
	run.pending_points = float(run.stage.goal) * 0.5
	assert_true((run.assign_points(0)["flyer"] as Array).is_empty())
	Drive.fill(run, 0)
	Drive.fill(run, 1)
	assert_eq(run.money, 2 * CharmEffects.JACKPOT_BELL_MONEY)
	assert_eq(run.stage.full_bars(), 2)
	Drive.win(run)
	assert_eq(run.money, 2 * CharmEffects.JACKPOT_BELL_MONEY + 2 * StageRewards.BOSS_MONEY, "ein Boss ist kein Balken")

func test_the_encore_needs_all_three_bars() -> void:
	for bars in [2, 3]:
		before_each()
		run.owned_charms.append(Charm.encore())
		_begin()
		Drive.win(run, bars)
		var before := run.owned_packs.size()
		engine.finish()
		assert_eq(run.owned_packs.size() - before, 1 if bars == 3 else 0, "%d Balken" % bars)

func test_a_replayed_block_grows_once_under_the_radio_telescope() -> void:
	_fixed_pool()
	run.owned_charms.append(Charm.radio_telescope())
	run.owned_pool[0].essence_id = Essence.BACKGROUND_RADIATION
	_begin()
	_hand(1)
	_hand(0)
	assert_eq(run.owned_pool[6].faces[0], 6 + EssenceEffects.BACKGROUND_GROWTH, "die Ablage wächst mit")
	assert_eq(run.owned_pool[1].faces[0], 6 + EssenceEffects.BACKGROUND_GROWTH)
	_hand(0)
	assert_eq(run.owned_pool[1].faces[0], 6 + 2 * EssenceEffects.BACKGROUND_GROWTH, "liegt und lag schon: einmal")
	assert_eq(run.owned_pool[6].faces[0], 6 + 2 * EssenceEffects.BACKGROUND_GROWTH)

func test_the_discard_holds_every_die_once() -> void:
	_fixed_pool()
	_begin()
	assert_eq(engine.discarded.size(), 0)
	_hand(0)
	_hand(0)
	_hand(1)
	assert_eq(engine.discarded.size(), 12)

# --- Boss-Konditionen im Kampf ---

func _fight_against(clause: String, bosses := 1) -> void:
	_fixed_pool()
	_begin()
	for i in bosses:
		run.stage.bars[i]["boss"]["clause"] = clause if i == 0 else ""
	Drive.fight(run, bosses)

func test_the_penalty_fee_takes_a_charm_until_its_boss_falls() -> void:
	run.owned_charms.append(Charm.horseshoe())
	run.owned_charms.append(Charm.ladybug())
	_fight_against(DealClause.PENALTY_FEE, 2)
	assert_true(_fumble(0)["fumble"])
	assert_eq(run.owned_charms.size(), 1)
	run.stage.bars[0]["boss"]["goal"] = 1
	_hand(1, 0)
	assert_eq(run.stage.targets(), [1] as Array[int])
	_fumble(1)
	assert_eq(run.owned_charms.size(), 1, "der Boss ist gefallen, die Gebühr auch")

func test_the_scales_want_even_eyes() -> void:
	_fight_against(DealClause.BALANCED_SCALES)
	engine.choose_block(0)
	engine.throw()
	var open := float(engine.preview(engine.best_selection(), 0)["total"])
	assert_eq(open, float(engine.preview(engine.best_selection())["total"]), "Sechsen zählen voll")
	before_each()
	run.owned_pool.clear()
	_fixed_pool(5)
	_begin()
	run.stage.bars[0]["boss"]["clause"] = DealClause.BALANCED_SCALES
	Drive.fight(run)
	engine.choose_block(0)
	engine.throw()
	assert_eq(float(engine.preview(engine.best_selection(), 0)["total"]), 0.0, "Fünfen nicht")

func test_the_standard_protocol_keeps_the_first_combination() -> void:
	_fight_against(DealClause.STANDARD_PROTOCOL, 2)
	var key := String(_hand(0, 0)["key"])
	assert_eq(key, DiceScoring.SIX_KIND)
	assert_eq(run.stage.bars[0]["boss"]["combos"], [key])
	assert_eq(String(_hand(0, 0)["key"]), key, "dieselbe zählt weiter")
	assert_false(run.stage.throttled_combos(0).has(key))
	assert_true(run.stage.throttled_combos(0).has(DiceScoring.TWO_KIND))
	assert_true(run.stage.throttled_combos(1).is_empty(), "den anderen Boss geht das nichts an")

func test_a_fumble_in_the_fight_costs_the_use_not_the_boss() -> void:
	_fight_against("", 1)
	_hand(0)
	var points := float(run.stage.bars[0]["boss"]["points"])
	var left := run.hands_left()
	_fumble(1)
	assert_eq(float(run.stage.bars[0]["boss"]["points"]), points)
	assert_eq(run.hands_left(), left - 1)

func test_the_phoenix_feather_returns_one_use() -> void:
	_fixed_pool()
	run.owned_charms.append(Charm.phoenix_feather())
	_begin()
	_fumble(0)
	assert_eq(run.uses_left(0), GameRun.USES_PER_BLOCK)
	_fumble(0)
	assert_eq(run.uses_left(0), GameRun.USES_PER_BLOCK - 1)

# --- Texte ---

## Die Zahlen in charm.gd stehen als Wort, die Wirkung als Konstante: beide müssen gleich lauten.
func test_the_texts_name_the_built_numbers() -> void:
	var wants := {
		Charm.old_penny(): ["+$%d" % CharmEffects.OLD_PENNY_BASE, "$%d mehr" % CharmEffects.OLD_PENNY_STEP],
		Charm.interest_penny(): ["je $%d" % CharmEffects.INTEREST_PENNY_PER, "$%d)" % CharmEffects.INTEREST_PENNY_CAP],
		Charm.emergency_fund(): ["auf $%d" % CharmEffects.EMERGENCY_FUND_FLOOR],
		Charm.deposit_shelf(): ["$%d)" % CharmEffects.DEPOSIT_SHELF_CAP],
		Charm.stamp_machine(): ["%d zufällige" % GameRun.STAMP_PACKS],
		Charm.dynamo(): ["+%d ⚡" % CharmEffects.DYNAMO_ENERGY],
		Charm.odometer(): ["+%d Mult" % CharmEffects.ODOMETER_MULT],
		Charm.spotlight(): ["+%d Basispunkte" % GameRun.SPOTLIGHT_POINTS, "+%d Mult" % GameRun.SPOTLIGHT_MULT],
		Charm.gold_rush(): ["+%d %%" % CharmEffects.GOLD_RUSH_PERCENT, "$%d)" % CharmEffects.GOLD_RUSH_CAP],
		Charm.high_flyer(): ["+$%d" % CharmEffects.HIGH_FLYER_PER_SECTION],
		Charm.jackpot_bell(): ["+$%d" % CharmEffects.JACKPOT_BELL_MONEY],
	}
	for charm: Charm in wants:
		for part: String in wants[charm]:
			assert_string_contains(charm.description, part)

## Kein sichtbarer Text spricht noch von Runden, Blinds oder Überladung (geparkte Mechaniken ausgenommen).
func test_no_text_speaks_of_rounds() -> void:
	var dead := RegEx.create_from_string("Runde|Rundenende|\\bBlinds?\\b|Überladung|[Aa]ufschieb|Vorschuß|\\bHebel\\b")
	var texts: Array[String] = []
	for charm in Charm.all():
		texts.append(charm.description)
	for essence in Essence.all():
		texts.append_array([essence.description, essence.short_text] if "short_text" in essence else [essence.description])
	for part in ComboPart.all():
		for level in range(1, ComboPart.MAX_LEVEL + 1):
			texts.append(part.text_at(level))
	for clause in DealClause.all():
		texts.append(DealClause.text_for(clause.id, 1))
	for id: String in Lexikon.entries():
		texts.append("%s %s" % [Lexikon.entry(id)["body"], Lexikon.summary(id)])
	for text in texts:
		assert_null(dead.search(text), text)
