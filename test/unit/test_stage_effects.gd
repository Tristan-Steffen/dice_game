extends GutTest
## Charms und Essenzen im Takt der Etappe: erste Hand, Ziel-Etappe, letzter Einsatz, Zähler je Block, Ablage.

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

func _hand(block: int, bar := 0) -> Dictionary:
	engine.choose_block(block)
	engine.throw()
	return engine.take(engine.best_selection(), bar)

## Feste Würfel verbessern sich nie: jeder Neuwurf fumblet.
func _fumble(block: int) -> Dictionary:
	engine.choose_block(block)
	engine.throw()
	return engine.throw([0] as Array[int])

# --- Erste Hand ---

func test_the_first_hand_returns_at_the_centre_of_a_goal_stage() -> void:
	_fixed_pool()
	for row in ComboRows.ROWS:
		run.combo_parts[row] = [ComboPart.starter()]
	Drive.skip_to(run, 3)
	_begin()
	assert_true(run.first_hand())
	var opening := float(_hand(0)["total"])
	assert_false(run.first_hand())
	var later := float(_hand(1)["total"])
	assert_gt(opening, later, "der Anlasser zündet in der ersten Hand der Etappe")
	engine.choose_block(2)
	engine.throw()
	assert_eq(float(engine.preview(engine.best_selection(), 0)["total"]), later, "an den Seiten nicht")
	assert_eq(float(engine.preview(engine.best_selection(), Stage.CENTER)["total"]), opening)
	assert_eq(float(engine.take(engine.best_selection(), Stage.CENTER)["total"]), opening, "und in der ersten an der Mitte")
	assert_eq(float(_hand(3, Stage.CENTER)["total"]), later)

func test_the_elmsfeuer_burns_at_the_centre_of_a_goal_stage() -> void:
	_fixed_pool()
	run.owned_pool[0].essence_id = Essence.ST_ELMOS_FIRE
	Drive.skip_to(run, 3)
	_begin()
	_hand(1)
	_hand(1, Stage.CENTER)
	engine.choose_block(0)
	engine.throw()
	var best := engine.best_selection()
	assert_eq(float(engine.preview(best, Stage.RARITY)["total"]), float(engine.preview(best, 0)["total"]))
	assert_gt(float(engine.preview(best, Stage.CENTER)["total"]), float(engine.preview(best, 0)["total"]))
	run.owned_charms.append(Charm.storm_glass())
	assert_eq(float(engine.preview(best, Stage.CENTER)["total"]), float(engine.preview(best, 0)["total"]), "das Sturmglas gilt immer")

func test_a_fumble_leaves_the_first_hand_open() -> void:
	_fixed_pool()
	_begin()
	_fumble(0)
	assert_true(run.first_hand(), "erst eine genommene Hand verbraucht sie")

func test_the_gold_rush_pays_a_stage_without_a_fumble() -> void:
	for fumbled in [false, true]:
		before_each()
		_fixed_pool()
		run.owned_charms.append(Charm.gold_rush())
		_begin()
		_hand(0)
		if fumbled:
			_fumble(1)
		run.money = 100
		Drive.win(run)
		var paid := CharmEffects.stage_end_income(run.money, run.money, run.charm_ids(), 0, 0, run.stage_fumbles == 0)
		assert_eq(paid, 0 if fumbled else 20)

func test_the_flywheel_starts_again_with_the_stage() -> void:
	_fixed_pool()
	_begin()
	_hand(0)
	_hand(1)
	assert_eq(engine.momentum_streak, 2)
	Drive.win(run)
	engine.finish()
	engine.take_pot()
	_begin()
	assert_eq(engine.momentum_streak, 0)

func test_the_protection_money_grows_the_dice_of_a_taken_hand() -> void:
	_fixed_pool()
	run.owned_charms.append(Charm.protection_money())
	_begin()
	run.money = 100
	_hand(0)
	assert_eq(run.money, 100 - 6 * CharmEffects.PROTECTION_FEE)
	for i in 6:
		assert_eq(run.owned_pool[i].faces.max(), 6 + 10)

func test_the_mastered_protection_money_works_in_a_taken_hand_until_it_is_switched_off() -> void:
	_fixed_pool()
	run.paths = {ItemPath.charm(Charm.PROTECTION_MONEY): 3}
	run.owned_charms.append(Charm.protection_money())
	_begin()
	run.money = 95
	_hand(0)
	assert_eq([run.money, run.owned_pool[0].faces.max()], [85, 6 + 100])
	assert_true(run.toggle_charm(0))
	_hand(1)
	assert_eq([run.money, run.owned_pool[6].faces.max()], [85, 6])

func test_a_taken_hand_claims_only_its_own_spotlight() -> void:
	_fixed_pool()
	run.paths = {ItemPath.charm(Charm.SPOTLIGHT): 3}
	run.owned_charms.append(Charm.spotlight())
	_begin()
	run.spotlight_combos.assign([DiceScoring.TWO_KIND, DiceScoring.SIX_KIND])
	assert_eq(String(_hand(0)["key"]), DiceScoring.SIX_KIND)
	assert_eq([run.spotlight_combos, run.growth_of(DiceScoring.SIX_KIND)], [[DiceScoring.TWO_KIND], Vector2i(12, 4)])
	_hand(1)
	assert_eq(run.growth_of(DiceScoring.SIX_KIND), Vector2i(12, 4), "einmal je Etappe")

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

func test_the_counters_survive_a_level_and_end_with_the_stage() -> void:
	_fixed_pool()
	_begin()
	_hand(0)
	Drive.fill_center(run)
	engine.choose_block(0)
	assert_eq(run.block_mark(GameRun.MARK_HANDS), 1)
	Drive.win(run)
	engine.finish()
	engine.take_pot()
	_begin()
	engine.choose_block(0)
	assert_eq(run.block_mark(GameRun.MARK_HANDS), 0)

# --- Balken, Ablage ---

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

# --- Fumble ---

func test_a_fumble_costs_the_use_not_the_points() -> void:
	_fixed_pool()
	_begin()
	Drive.fill_center(run)
	_hand(0, Stage.CENTER)
	var points := float(run.stage.bars[Stage.CENTER]["points"])
	assert_gt(points, 0.0)
	var left := run.hands_left()
	_fumble(1)
	assert_eq(float(run.stage.bars[Stage.CENTER]["points"]), points)
	assert_eq(run.hands_left(), left - 1)

func test_a_fumble_fills_the_bars_the_same_way_at_the_engine() -> void:
	_fixed_pool()
	run.owned_charms.append(Charm.gallows_reprieve())
	_begin()
	_fumble(0)
	for bar in run.stage.bars:
		assert_eq(float(bar["points"]), floorf(float(bar["goal"]) * 0.1))
	assert_eq((engine.last_fumble["eased"] as Array).size(), 3)

# --- Texte ---

## Die Zahlen in charm.gd stehen als Wort, die Wirkung als Konstante: beide müssen gleich lauten. Zahlen eines Weges prüft test_item_path.
func test_the_texts_name_the_built_numbers() -> void:
	var wants := {
		Charm.old_penny(): ["+$%d" % CharmEffects.OLD_PENNY_BASE, "$%d mehr" % CharmEffects.OLD_PENNY_STEP],
		Charm.interest_penny(): ["+10 %", "$20)"],
		Charm.emergency_fund(): ["auf $%d" % CharmEffects.EMERGENCY_FUND_FLOOR],
		Charm.deposit_shelf(): ["$%d)" % CharmEffects.DEPOSIT_SHELF_CAP],
		Charm.stamp_machine(): ["%d zufällige" % GameRun.STAMP_PACKS],
		Charm.dynamo(): ["+%d ⚡" % CharmEffects.DYNAMO_ENERGY],
		Charm.odometer(): ["+%d Mult" % CharmEffects.ODOMETER_MULT],
		Charm.spotlight(): ["+%d Basispunkte" % CharmEffects.spotlight_growth({}).x, "+%d Mult" % CharmEffects.spotlight_growth({}).y],
		Charm.gold_rush(): ["+%d %%" % CharmEffects.GOLD_RUSH_PERCENT, "$%d)" % CharmEffects.GOLD_RUSH_CAP],
		Charm.high_flyer(): ["+$%d" % CharmEffects.HIGH_FLYER_PER_LEVEL],
		Charm.jackpot_bell(): ["+$%d" % CharmEffects.JACKPOT_BELL_MONEY],
		Charm.free_drink(): ["+30 B"],
		Charm.sediment(): ["+%d Mult" % CharmEffects.SEDIMENT_MULT],
		Charm.display_case(): ["+%d / +%d / +%d" % CharmEffects.DISPLAY_CASE_MULTS],
		Charm.inventory(): ["+%d B" % CharmEffects.INVENTORY_BASE_PER_MATERIAL],
		Charm.blood_diamond(): ["max. %d)" % MaterialEffects.BLOOD_DIAMOND_CAP],
		Charm.protection_money(): ["+%d" % ItemPath.amount({}, ItemPath.charm(Charm.PROTECTION_MONEY)), "$%d" % CharmEffects.PROTECTION_FEE],
	}
	for charm: Charm in wants:
		for part: String in wants[charm]:
			assert_string_contains(charm.description, part)

## Kein sichtbarer Text spricht noch von Runden, Blinds oder Überladung (geparkte Mechaniken ausgenommen).
func test_no_text_speaks_of_rounds() -> void:
	var dead := RegEx.create_from_string("Runde(?!t)|Rundenende|\\bBlinds?\\b|Überladung|[Aa]ufschieb|Vorschuß|\\bHebel\\b")
	var texts: Array[String] = []
	for charm in Charm.all():
		texts.append(charm.description)
	for essence in Essence.all():
		texts.append_array([essence.description, essence.short_text] if "short_text" in essence else [essence.description])
	for part in ComboPart.all():
		for level in range(1, ComboPart.MAX_LEVEL + 1):
			texts.append(part.text_at(level))
		texts.append(part.description)
	for rule in BarRule.all():
		texts.append(rule.text())
	for id: String in Lexikon.entries():
		texts.append("%s %s" % [Lexikon.entry(id)["body"], Lexikon.summary(id)])
	for text in texts:
		assert_null(dead.search(text), text)
