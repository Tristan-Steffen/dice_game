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

func test_gallows_reprieve_lowers_the_open_goals() -> void:
	run.owned_charms.append(Charm.gallows_reprieve())
	Drive.begin(run, 1000)
	_fumble(2)
	assert_eq(int(run.stage.bars[Stage.CENTER]["goal"]), 941, "1000 → 970 → 941")
	assert_eq(int(run.stage.bars[Stage.AMOUNT]["goal"]), 628, "667 → 647 → 628")
	assert_eq(run.stage.goal, 1000, "das Maß eines Abschnitts bleibt")
	Drive.assign(run, Stage.CENTER, 299.0)
	assert_eq(int(run.stage.bars[Stage.CENTER]["filled"]), 0)
	run.stage.set_kinds([{"kind": PotPrize.ITEM_MONEY, "big": false, "money": 0}, {}, {}] as Array[Dictionary])
	var r: Dictionary = {}
	while (r.get("eased", []) as Array).is_empty() and run.stage_fumbles < 9:
		r = run.book_fumble(false)  # der nächste Fumble nähme das Stück wieder
	assert_eq(int(run.stage.bars[Stage.CENTER]["filled"]), 1, "ein sinkendes Ziel kann einen Abschnitt füllen")
	assert_eq(run.pot.loot.size(), 1)

func test_the_reprieve_can_reach_the_goal_with_the_last_hand() -> void:
	run.owned_charms.append(Charm.gallows_reprieve())
	Drive.begin(run)
	run.stage.set_kinds([{}, {}, {"kind": PotPrize.ITEM_STAMP, "big": true, "money": 20}] as Array[Dictionary])
	run.stage.assign(Stage.CENTER, float(run.stage.bars[Stage.CENTER]["goal"]) - 1.0)
	run.block_uses.fill(0)
	run.block_uses[0] = 1
	run.choose_block(0)
	var r := run.book_fumble(false)
	assert_true(r["eased"][0]["secures"])
	assert_eq(String(r["lost"]), "")
	assert_eq([int(r["win"]["runs"]), (r["win"]["loot"] as Array).size()], [1, 2], "die Beute steht vor dem Sieg im Topf")

func test_the_reprieve_waits_for_the_choice_of_a_full_side() -> void:
	run.owned_charms.append(Charm.gallows_reprieve())
	run.begin_stage()
	run.stage.assign(Stage.AMOUNT, float(run.stage.bars[Stage.AMOUNT]["goal"]) - 1.0)
	_fumble()
	assert_eq(run.rule_choice(), Stage.AMOUNT)
	assert_not_null(run.choose_rule(Stage.AMOUNT, 0))

func test_black_cat_discounts_two_percent_per_fumble_capped() -> void:
	run.owned_charms.append(Charm.black_cat())
	_fumble(5)
	assert_almost_eq(run.shop_price_factor(), 0.9, 0.0001)
	_fumble(30)
	assert_almost_eq(run.shop_price_factor(), 0.7, 0.0001, "höchstens −30 %")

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
	assert_true(ComboPartEffects.crit_steps(run.parts_of(ComboRows.row_of(DiceScoring.TWO_KIND))).is_empty(), "kalt ohne Fumble")
	_fumble()
	var steps := ComboPartEffects.crit_steps(run.parts_of(ComboRows.row_of(DiceScoring.TWO_KIND)))
	assert_eq(steps.size(), 1)
	assert_almost_eq(float(steps[0]["crit_x"]), 2.0, 0.0001)
	run.book_combo_scored(DiceScoring.TWO_KIND)
	assert_true(ComboPartEffects.crit_steps(run.parts_of(ComboRows.row_of(DiceScoring.TWO_KIND))).is_empty(), "einmal je Fumble")

func test_the_afterburner_is_a_secret_crit_part() -> void:
	var part := ComboPart.afterburner()
	assert_eq(part.phase, ComboPart.PHASE_CRIT)
	assert_true(part.secret)

func test_fumble_readers_name_what_reads_the_counter() -> void:
	run.owned_charms.append(Charm.broken_mirror())
	_fumble(6)
	var lines := run.fumble_readers()
	assert_true(lines.has("Zerbrochener Spiegel: +6 Mult"), str(lines))
