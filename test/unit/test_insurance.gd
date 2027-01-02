extends GutTest
## Versicherung: ein Teil der angefangenen Reihe überlebt jeden Fumble, zusammen mit der Galgenfrist.

const Drive := preload("res://test/stage_drive.gd")

func before_all() -> void:
	Prestige.ENABLED = true

func after_all() -> void:
	Prestige.ENABLED = false

func _run(level: int) -> GameRun:
	var prestige := Prestige.new()
	prestige.levels = {Upgrade.INSURANCE: level}
	var run := GameRun.new_run(prestige)
	Drive.begin(run)
	run.stage.tower.value = 100.0
	return run

func test_every_level_keeps_its_share() -> void:
	for level in Upgrade.INSURED.size():
		var run := _run(level)
		var share := Upgrade.INSURED[level]
		assert_almost_eq(float(run.next_fumble_cost()["keeps"]), share, 1.0e-9)
		assert_eq(run.book_fumble(false)["after"], roundf(100.0 * share), "Stufe %d" % level)

func test_the_texts_name_the_shares() -> void:
	var entry: Dictionary = Upgrade.CATALOG[Upgrade.INSURANCE]
	assert_eq((entry["prices"] as Array).size(), Upgrade.INSURED.size() - 1)
	for level in range(1, Upgrade.INSURED.size()):
		var percent := "%d %%" % roundi(Upgrade.INSURED[level] * 100.0)
		assert_string_contains(String(entry["effects"][level]), percent)
		assert_string_contains(String(entry["texts"][level - 1]), percent)

func test_the_reprieve_saves_half_of_what_the_insurance_leaves() -> void:
	var run := _run(3)
	run.owned_charms.append(Charm.gallows_reprieve())
	assert_eq(run.book_fumble(false)["after"], 75.0)

func test_the_loot_needs_no_insurance() -> void:
	for level in [0, 3]:
		var run := _run(level)
		run.pot.add_loot(PotPrize.energy_piece(Pack.RARITY_RARE))
		run.book_fumble(false)
		assert_eq(run.pot.loot.size(), 1)
