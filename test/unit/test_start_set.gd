extends GutTest
## Startsatz und die Aufwertungen der Kombinationen: was der Lauf beim Beginn mitbekommt.

func before_all() -> void:
	Prestige.ENABLED = true

func after_all() -> void:
	Prestige.ENABLED = false

func _run(id: String, levels := {}) -> GameRun:
	var prestige := Prestige.new()
	prestige.levels = {Upgrade.START_SET: 1}
	prestige.levels.merge(levels)
	prestige.start_set = id
	return GameRun.new_run(prestige)

func test_only_the_first_block_carries_the_set() -> void:
	for id in StartSet.ids():
		var run := _run(id)
		for i in run.owned_pool.size():
			assert_eq(Array(run.owned_pool[i].faces), StartSet.CATALOG[id]["faces"] if i < GameRun.BLOCK_SIZE else [1, 2, 3, 4, 5, 6],
				"%s, Würfel %d" % [id, i])

func test_ruby_lies_on_every_six_of_the_block() -> void:
	var run := _run(StartSet.RUBY)
	for i in run.owned_pool.size():
		var die := run.owned_pool[i]
		for face in die.faces.size():
			var ruby := i < GameRun.BLOCK_SIZE and die.faces[face] == 6
			assert_eq([die.materials[face], die.levels[face]], [DieMaterial.RUBY, 1] if ruby else ["", 0])

func test_each_set_has_its_price() -> void:
	assert_eq([_run(StartSet.NORMAL).money, _run(StartSet.NORMAL).projectors], [GameRun.START_MONEY, GameRun.START_PROJECTORS])
	assert_eq([_run(StartSet.ONES).money, _run(StartSet.ONES).projectors], [10, GameRun.START_PROJECTORS])
	for id: String in [StartSet.EVEN, StartSet.RUBY]:
		assert_eq([_run(id).money, _run(id).projectors], [GameRun.START_MONEY, GameRun.START_PROJECTORS - 1])
		assert_eq(_run(id, {Upgrade.PROJECTOR: 3}).projectors, GameRun.START_PROJECTORS + 2)

func test_without_the_upgrade_or_with_an_unknown_set_the_dice_are_normal() -> void:
	var prestige := Prestige.new()
	prestige.start_set = StartSet.EVEN
	var bare := GameRun.new_run(prestige)
	assert_eq([bare.start_set, bare.projectors, bare.owned_pool[0].faces[0]], [StartSet.NORMAL, GameRun.START_PROJECTORS, 1])
	assert_eq(_run("fremd").start_set, StartSet.NORMAL)

# --- Kombinationen ---

func test_the_combo_upgrades_add_to_the_growth_of_the_run() -> void:
	var levels := {}
	for key: String in Upgrade.COMBO_STEPS:
		levels[Upgrade.combo(key)] = 2
	var run := _run(StartSet.NORMAL, levels)
	run.spotlight_combos.assign([DiceScoring.FULL_HOUSE])
	assert_true(run.claim_spotlight(DiceScoring.FULL_HOUSE))
	var spot := CharmEffects.spotlight_growth({})
	assert_eq(run.growth_of(DiceScoring.FULL_HOUSE), spot, "gespeichert wird nur das Wachstum des Laufs")
	for key: String in Upgrade.COMBO_STEPS:
		var grown := spot if key == DiceScoring.FULL_HOUSE else Vector2i.ZERO
		assert_eq(run.combo_bonus_of(key), Upgrade.combo_bonus(key, 2) + grown, key)
	assert_eq(run.scoring_combo_growth().size(), 12)
	assert_eq(GameRun.new_run().scoring_combo_growth(), {})

func test_only_bought_rows_carry_a_crit() -> void:
	var run := _run(StartSet.NORMAL, {Upgrade.row_crit(3): 1})
	assert_eq([run.row_crit(3), run.row_crit(0)], [Upgrade.ROW_CRITS[3], 1.0])
	assert_eq(run.charm_score_ctx()[DiceScoring.CTX_ROW_CRITS], {3: Upgrade.ROW_CRITS[3]})
