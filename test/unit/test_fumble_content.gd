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
	assert_eq(run.stage_fumbles, 3)

func test_the_stage_counter_starts_again_the_run_counter_never() -> void:
	Drive.begin(run)
	_fumble(2)
	Drive.win(run, 1)
	assert_eq(run.stage_fumbles, 2, "das Etappenende liest ihn noch")
	Drive.begin(run)
	assert_eq([run.stage_fumbles, run.pot_state()["fumbles"]], [0, 0])
	assert_eq(run.farkle_count, 2, "der Laufzähler sinkt nie")

# --- Charms ------------------------------------------------------------------------

func test_gallows_reprieve_keeps_a_part_of_the_started_row() -> void:
	for step in 4:
		run = GameRun.new_run()
		run.paths = {ItemPath.charm(Charm.GALLOWS_REPRIEVE): step}
		run.owned_charms.append(Charm.gallows_reprieve())
		Drive.begin(run)
		run.stage.tower.value = 100.0
		assert_almost_eq(float(run.next_fumble_cost()["keeps"]), [0.5, 0.6, 0.7, 1.0][step], 1.0e-9)
		var r := run.book_fumble(false)
		assert_eq([r["before"], r["after"], run.stage.tower.value], [100.0, [50.0, 60.0, 70.0, 100.0][step], [50.0, 60.0, 70.0, 100.0][step]],
			"Schritt %d" % step)

func test_two_reprieves_save_one_after_the_other() -> void:
	run.owned_charms.append_array([Charm.gallows_reprieve(), Charm.gallows_reprieve()] as Array[Charm])
	Drive.begin(run)
	run.stage.tower.value = 100.0
	_fumble()
	assert_eq(run.stage.tower.value, 75.0, "die Hälfte, dann die Hälfte vom Rest")

func test_the_mastered_reprieve_keeps_the_row_but_never_tears_it() -> void:
	run.paths = {ItemPath.charm(Charm.GALLOWS_REPRIEVE): 3}
	run.owned_charms.append(Charm.gallows_reprieve())
	Drive.begin(run)
	run.stage.tower.value = 127.0
	for n in 20:
		run.block_uses.fill(GameRun.USES_PER_BLOCK)
		_fumble()
	assert_eq([run.stage.tower.torn, run.stage.tower.value, run.bits], [0, 127.0, 0])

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
	var home := ComboRows.home_of(DiceScoring.TWO_KIND)
	run.combo_parts[home.x] = run.parts_of(home.x)
	run.combo_parts[home.x][home.y] = part
	assert_true(ComboPartEffects.crit_steps(run.lit_parts(DiceScoring.TWO_KIND)).is_empty(), "kalt ohne Fumble")
	_fumble()
	var steps := ComboPartEffects.crit_steps(run.lit_parts(DiceScoring.TWO_KIND))
	assert_eq(steps.size(), 1)
	assert_almost_eq(float(steps[0]["crit_x"]), 2.0, 0.0001)
	run.book_combo_scored(DiceScoring.TWO_KIND)
	assert_true(ComboPartEffects.crit_steps(run.lit_parts(DiceScoring.TWO_KIND)).is_empty(), "einmal je Fumble")

func test_the_afterburner_is_a_secret_crit_part() -> void:
	var part := ComboPart.afterburner()
	assert_eq(part.phase, ComboPart.PHASE_CRIT)
	assert_true(part.secret)

func test_fumble_readers_name_what_reads_the_counter() -> void:
	run.owned_charms.append(Charm.broken_mirror())
	_fumble(6)
	var lines := run.fumble_readers()
	assert_true(lines.has("Zerbrochener Spiegel: +6 Mult"), str(lines))
