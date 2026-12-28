extends GutTest
## Fumbles als Laufzähler und ihr Inhalt: Zähler im Kern, Pechsträhne, Strafgebühr,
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

func test_priced_fumbles_reset_with_the_fight_won() -> void:
	Drive.begin(run)
	_fumble(2)
	Drive.fight(run)
	assert_eq(run.priced_fumbles, 2, "noch in derselben Etappe")
	Drive.win(run)
	assert_eq(run.priced_fumbles, 0, "die Lampen gehen mit dem Sieg aus")
	assert_eq(int(run.next_fumble_cost()["n"]), 1)
	assert_eq(run.farkle_count, 2, "der Laufzähler sinkt nie")

# --- Boss-Konditionen --------------------------------------------------------------

func test_penalty_fee_destroys_a_charm_while_its_boss_stands() -> void:
	assert_eq(run.fumble_charm_loss(), -1, "ohne Klausel kein Verlust")
	Drive.begin(run)
	for i in 2:
		run.stage.bars[i]["boss"]["clause"] = DealClause.PENALTY_FEE if i == 0 else ""
	Drive.fight(run, 2)
	assert_eq(run.fumble_charm_loss(), -1, "ohne Charm nichts zu verlieren")
	run.owned_charms.append(Charm.odds_sheet())
	run.owned_charms.append(Charm.chimney_sweep())
	var index := run.fumble_charm_loss()
	assert_between(index, 0, 1)
	run.destroy_charm(index)
	assert_eq(run.owned_charms.size(), 1)
	run._settle_receipt(run.stage.assign(0, INF), null)
	assert_eq(run.fumble_charm_loss(), -1, "nur solange dieser Boss steht")

func test_the_boss_conditions_carry_their_tier() -> void:
	for clause_id in DealClause.boss_ids():
		assert_eq(DealClause.find(clause_id).tier, DealClause.Tier.BOSS)
		assert_eq(DealClause.find(clause_id).kind, DealClause.Kind.MALUS)
	assert_eq(DealClause.all().size(), 7, "nur die Boss-Konditionen bleiben")

# --- Charms ------------------------------------------------------------------------

func test_gallows_reprieve_lowers_the_open_goals() -> void:
	run.owned_charms.append(Charm.gallows_reprieve())
	Drive.begin(run, 1000)
	_fumble(2)
	assert_eq(int(run.stage.bars[0]["goal"]), 941, "1000 → 970 → 941")
	assert_eq(int(run.stage.bars[2]["boss"]["goal"]), 941)
	assert_eq(run.stage.goal, 1000, "der Gem-Maßstab bleibt")
	run.pending_points = 299.0
	run.assign_points(0)
	assert_eq(int(run.stage.bars[0]["filled"]), 0)
	run.stage.bars[0]["rewards"][0] = {"item": PotPrize.money_piece(Pack.RARITY_COMMON)}
	var r: Dictionary = {}
	while (r.get("eased", []) as Array).is_empty() and run.stage_fumbles < 9:
		r = run.book_fumble(false)  # der nächste Fumble nähme das Stück wieder
	assert_eq(int(run.stage.bars[0]["filled"]), 1, "ein sinkendes Ziel kann einen Abschnitt füllen")
	assert_eq(run.pot.loot.size(), 1)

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
