extends GutTest
## Charms und Essenzen im Takt der Etappe: erste Hand, Boss, letzter Einsatz, Zähler je Block, Ablage.

const Pyramid := preload("res://test/pyramid_fixture.gd")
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

func _begin() -> void:
	engine.begin_stage()
	Drive.strip(run)

func _hand(block: int) -> Dictionary:
	engine.choose_block(block)
	engine.throw()
	return engine.take(engine.best_selection())

## Was die abgerissenen Reihen einer Hand an Geld brachten.
func _lamp_money(taken: Dictionary) -> int:
	return int(GameRun.joined_receipt(taken["booking"]["pours"])["money"])

## Feste Würfel verbessern sich nie: jeder Neuwurf fumblet.
func _fumble(block: int) -> Dictionary:
	engine.choose_block(block)
	engine.throw()
	return engine.throw([0] as Array[int])

# --- Erste Hand ---

func test_the_first_hand_opens_every_stage_once() -> void:
	_fixed_pool()
	run.combo_parts = Pyramid.layout({DiceScoring.SIX_KIND: ComboPart.starter()})
	for number: int in [1, 3]:
		Drive.skip_to(run, number)
		_begin()
		assert_true(run.first_hand())
		engine.choose_block(0)
		engine.throw()
		var shown := float(engine.preview(engine.best_selection())["total"])
		var opening := float(engine.take(engine.best_selection())["total"])
		assert_eq(opening, shown, "Vorschau und Nehmen sind eins")
		assert_false(run.first_hand())
		var later := float(_hand(1)["total"])
		assert_gt(opening, later, "der Anlasser zündet in der ersten Hand der Etappe")
		assert_eq(float(_hand(2)["total"]), later)
		if number == 1:
			Drive.win(run)
			engine.finish()
			engine.take_pot()

func test_the_elmsfeuer_burns_at_the_boss() -> void:
	var totals := []
	for glass: bool in [false, true]:
		for number: int in [1, 3]:
			before_each()
			_fixed_pool()
			run.owned_pool[0].essence_id = Essence.ST_ELMOS_FIRE
			if glass:
				run.owned_charms.append(Charm.storm_glass())
			Drive.skip_to(run, number)
			_begin()
			engine.choose_block(0)
			engine.throw()
			totals.append(float(engine.preview(engine.best_selection())["total"]))
			assert_eq(float(engine.take(engine.best_selection())["total"]), totals.back())
	assert_gt(totals[1], totals[0], "am Boss")
	assert_eq([totals[2], totals[3]], [totals[1], totals[1]], "das Sturmglas gilt immer")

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
	var lamps := _lamp_money(_hand(0))
	assert_eq(run.money, 100 - 6 * CharmEffects.PROTECTION_FEE + lamps)
	for i in 6:
		assert_eq(run.owned_pool[i].faces.max(), 6 + 10)

func test_the_mastered_protection_money_works_in_a_taken_hand_until_it_is_switched_off() -> void:
	_fixed_pool()
	run.paths = {ItemPath.charm(Charm.PROTECTION_MONEY): 3}
	run.owned_charms.append(Charm.protection_money())
	_begin()
	run.money = 95
	var lamps := _lamp_money(_hand(0))
	assert_eq([run.money, run.owned_pool[0].faces.max()], [85 + lamps, 6 + 100])
	assert_true(run.toggle_charm(0))
	lamps += _lamp_money(_hand(1))
	assert_eq([run.money, run.owned_pool[6].faces.max()], [85 + lamps, 6])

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

func test_the_counters_survive_a_torn_row_and_end_with_the_stage() -> void:
	_fixed_pool()
	_begin()
	_hand(0)
	Drive.tear(run)
	engine.choose_block(0)
	assert_eq(run.block_mark(GameRun.MARK_HANDS), 1)
	Drive.win(run)
	engine.finish()
	engine.take_pot()
	_begin()
	engine.choose_block(0)
	assert_eq(run.block_mark(GameRun.MARK_HANDS), 0)

# --- Ablage ---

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

func test_a_fumble_costs_the_use_and_the_started_row_only() -> void:
	_fixed_pool()
	_begin()
	Drive.tear(run, 2)
	_hand(0)
	run.stage.tower.value = 77.0
	var torn := run.stage.tower.torn
	var bits := run.bits
	var left := run.hands_left()
	_fumble(1)
	assert_eq([run.stage.tower.value, run.stage.tower.torn, run.bits], [0.0, torn, bits])
	assert_eq(run.hands_left(), left - 1)

func test_the_reprieve_works_the_same_way_at_the_engine() -> void:
	_fixed_pool()
	run.owned_charms.append(Charm.gallows_reprieve())
	_begin()
	run.stage.tower.value = 100.0
	_fumble(0)
	assert_eq([run.stage.tower.value, engine.last_fumble["after"]], [50.0, 50.0])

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
		Charm.high_flyer(): ["+$%d" % CharmEffects.HIGH_FLYER_PER_ROW],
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

const DEAD_WORDS := "Runde(?!t)|Rundenende|\\bBlinds?\\b|Überladung|[Aa]ufschieb|Vorschuß|\\bHebel\\b"

## Kein sichtbarer Text spricht noch von Runden, Blinds oder Überladung (geparkte Mechaniken ausgenommen).
func test_no_text_speaks_of_rounds() -> void:
	var dead := RegEx.create_from_string(DEAD_WORDS)
	var texts: Array[String] = []
	for charm in Charm.all():
		texts.append(charm.description)
	for essence in Essence.all():
		texts.append_array([essence.description, essence.short_text] if "short_text" in essence else [essence.description])
	for part in ComboPart.all():
		for level in range(1, ComboPart.MAX_LEVEL + 1):
			texts.append(part.text_at(level))
		texts.append(part.description)
	for text in texts:
		assert_null(dead.search(text), text)

func test_no_page_of_the_lexikon_speaks_of_rounds() -> void:
	var dead := RegEx.create_from_string(DEAD_WORDS)
	for id: String in Lexikon.entries():
		var text := "%s %s" % [Lexikon.entry(id)["body"], Lexikon.summary(id)]
		assert_null(dead.search(text), text)
