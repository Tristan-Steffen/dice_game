extends GutTest
## Fumbles als Laufzähler und ihr Inhalt: Zähler im Kern, Pechsträhne,
## die vier Charms, die zwei Essenzen, und die zwei Module.

const Drive := preload("res://test/stage_drive.gd")

var run: GameRun

func before_each() -> void:
	run = GameRun.new_run()

func _ids(values: Array) -> Array[String]:
	var typed: Array[String] = []
	typed.assign(values)
	return typed

func _fumble(times: int = 1) -> void:
	for i in times:
		run.book_fumble(false)

# --- Zähler ----------------------------------------------------------------------

func test_book_fumble_counts_run_and_stage() -> void:
	_fumble(3)
	assert_eq(run.farkle_count, 3)
	assert_eq(run.priced_fumbles, 3)
	assert_eq(run.stage_fumbles, 3)

func test_priced_fumbles_reset_with_the_stage_won() -> void:
	Drive.begin(run)
	_fumble(2)
	Drive.fill(run, Stage.CENTER)
	assert_eq(run.priced_fumbles, 2, "noch in derselben Etappe")
	Drive.win(run)
	assert_eq(run.priced_fumbles, 0, "die Lampen gehen mit dem Sieg aus")
	assert_eq(int(run.next_fumble_cost()["n"]), 1)
	assert_eq(run.farkle_count, 2, "der Laufzähler sinkt nie")

# --- Charms ------------------------------------------------------------------------

func test_gallows_reprieve_fills_every_bar_by_a_part_of_what_is_missing() -> void:
	for step in 4:
		run = GameRun.new_run()
		run.paths = {ItemPath.charm(Charm.GALLOWS_REPRIEVE): step}
		run.owned_charms.append(Charm.gallows_reprieve())
		Drive.begin(run, 1000)
		Drive.assign(run, Stage.AMOUNT, 200.0)
		var hands: Array = run.stage.bars.map(func(bar: Dictionary) -> int: return bar["hands"])
		var part: float = [0.10, 0.12, 0.15, 0.5][step]
		var r := run.book_fumble(false)
		assert_eq(run.stage.bars.map(func(bar: Dictionary) -> float: return bar["points"]),
			[200.0 + 800.0 * part, 1000.0 * part, 1000.0 * part])
		assert_eq(run.stage.bars.map(func(bar: Dictionary) -> float: return bar["goal"]), [1000.0, 1000.0, 1000.0], "die Kosten stehen")
		assert_eq(run.stage.bars.map(func(bar: Dictionary) -> int: return bar["hands"]), hands, "keine Hand")
		assert_eq((r["eased"] as Array).size(), 3, "auch ohne vollen Abschnitt ein Beleg")

func test_two_reprieves_fill_one_after_the_other() -> void:
	run.owned_charms.append_array([Charm.gallows_reprieve(), Charm.gallows_reprieve()] as Array[Charm])
	Drive.begin(run, 1000)
	_fumble()
	assert_eq(float(run.stage.bars[Stage.CENTER]["points"]), 190.0, "100, dann 90")

func test_the_reprieve_pays_a_crossed_section_after_the_fumble_took_its_loot() -> void:
	run.owned_charms.append(Charm.gallows_reprieve())
	Drive.begin(run, 1000)
	Drive.assign(run, Stage.CENTER, 480.0)
	run.stage.set_kinds([{"kind": PotPrize.ITEM_MONEY, "big": false, "count": 1, "bonus": 0}, {}] as Array[Dictionary])
	run.pot.add_loot(PotPrize.money_piece(0))
	var r := run.book_fumble(false)
	assert_eq([(r["loot_lost"] as Array).size(), run.pot.loot.size()], [1, 1], "das neue Stück ist sicher")
	assert_eq([int(run.stage.bars[Stage.CENTER]["filled"]), r["eased"][0]["completed"], r["eased"][0]["steps"].size()], [1, false, 1])
	assert_true(r["eased"][0]["steps"][0].has("view"))

func test_the_reprieve_never_completes_a_bar() -> void:
	run.paths = {ItemPath.charm(Charm.GALLOWS_REPRIEVE): 3}
	run.owned_charms.append(Charm.gallows_reprieve())
	Drive.begin(run, 1000)
	for i in Stage.BAR_COUNT:
		Drive.assign(run, i, 900.0)
	for n in 20:
		run.block_uses.fill(GameRun.USES_PER_BLOCK)
		_fumble()
	assert_eq(run.stage.bars.map(func(bar: Dictionary) -> Array: return [bar["runs"], bar["points"]]), [[0, 999.0], [0, 999.0], [0, 999.0]])

func test_black_cat_discounts_two_percent_per_fumble_capped() -> void:
	run.owned_charms.append(Charm.black_cat())
	_fumble(5)
	assert_almost_eq(run.shop_price_factor(), 0.9, 0.0001)
	_fumble(30)
	assert_almost_eq(run.shop_price_factor(), 0.7, 0.0001, "höchstens −30 %")

func test_the_black_cat_reads_its_path() -> void:
	run.owned_charms.append(Charm.black_cat())
	_fumble(5)
	for step in 4:
		run.paths = {ItemPath.charm(Charm.BLACK_CAT): step}
		assert_almost_eq(run.shop_price_factor(), [0.9, 0.85, 0.8, 0.8][step], 0.0001)
	_fumble(30)
	for step in 4:
		run.paths = {ItemPath.charm(Charm.BLACK_CAT): step}
		assert_almost_eq(run.shop_price_factor(), [0.7, 0.6, 0.5, 0.5][step], 0.0001)

func test_the_mastered_black_cat_cuts_the_black_market_before_the_fenced_goods() -> void:
	run.owned_charms.append(Charm.black_cat())
	_fumble(5)
	var offer := {GameRun.OFFER_PRICE: 10}
	run.paths = {ItemPath.charm(Charm.BLACK_CAT): 2}
	assert_eq(run.secret_offer_price(offer), 10, "erst der Meisterschritt")
	assert_string_contains("\n".join(run.fumble_readers()), "Schwarze Katze: Ladenpreise −20%")
	run.paths = {ItemPath.charm(Charm.BLACK_CAT): 3}
	assert_eq(run.secret_offer_price(offer), 8)
	assert_string_contains("\n".join(run.fumble_readers()), "Laden und Schwarzmarkt −20%")
	assert_eq(run.secret_reroll_cost(), GameRun.SECRET_REROLL_BASE)
	run.owned_charms.append(Charm.fenced_goods())
	assert_eq(run.secret_offer_price(offer), 7, "erst 20 %, dann 1 ⚡")
	assert_eq(run.secret_offer_price({GameRun.OFFER_PRICE: 1}), 1)
	assert_eq(run.secret_offer_price({GameRun.OFFER_PRICE: 0}), 0)

func test_the_new_charms_are_registered() -> void:
	for charm_id in [Charm.GALLOWS_REPRIEVE, Charm.BLACK_CAT]:
		var found := false
		for charm in Charm.all():
			found = found or charm.id == charm_id
		assert_true(found, charm_id)
		assert_true(Charm.RARITIES.has(charm_id), charm_id)

# --- Essenzen ------------------------------------------------------------------------

func test_scar_grows_every_face_on_a_real_fumble() -> void:
	var die := DieDefinition.standard()
	die.essence_id = Essence.SCAR
	var before := die.faces.duplicate()
	run.scar_fumble_dice([die] as Array[DieDefinition], [2] as Array[int])
	for k in 6:
		assert_eq(die.faces[k], before[k] + EssenceEffects.SCAR_GROWTH)

func test_afterburner_fires_once_after_a_fumble() -> void:
	var part := ComboPart.afterburner()
	run.combo_parts[ComboRows.row_of(DiceScoring.TWO_KIND)] = [part, null]
	assert_true(ComboPartEffects.crit_steps(run.parts_of(ComboRows.row_of(DiceScoring.TWO_KIND)), 0).is_empty(), "kalt ohne Fumble")
	_fumble()
	var steps := ComboPartEffects.crit_steps(run.parts_of(ComboRows.row_of(DiceScoring.TWO_KIND)), 0)
	assert_eq(steps.size(), 1)
	assert_almost_eq(float(steps[0]["crit_x"]), 2.0, 0.0001)
	run.book_combo_scored(DiceScoring.TWO_KIND)
	assert_true(ComboPartEffects.crit_steps(run.parts_of(ComboRows.row_of(DiceScoring.TWO_KIND)), 0).is_empty(), "einmal je Fumble")

func test_the_afterburner_is_a_secret_crit_part() -> void:
	var part := ComboPart.afterburner()
	assert_eq(part.phase, ComboPart.PHASE_CRIT)
	assert_true(part.secret)

func test_fumble_readers_name_what_reads_the_counter() -> void:
	run.owned_charms.append(Charm.broken_mirror())
	_fumble(6)
	var lines := run.fumble_readers()
	assert_true(lines.has("Zerbrochener Spiegel: +6 Mult"), str(lines))
