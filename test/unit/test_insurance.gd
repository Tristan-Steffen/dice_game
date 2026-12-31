extends GutTest
## Versicherung: die seltensten Stücke Beute überleben jeden Fumble; angekündigt wird, was wirklich fällt.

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
	return run

func _piece(tier: int, serial: int) -> Dictionary:
	return {"kind": PotPrize.ITEM_MONEY, "tier": tier, "amount": 1, "serial": serial}

func _serials(loot: Array) -> Array:
	return loot.map(func(item: Dictionary) -> int: return item["serial"])

func test_the_rarest_are_safe_and_the_older_wins_a_tie() -> void:
	var pot := Pot.new()
	for i in 4:
		pot.add_loot(_piece([1, 3, 0, 3][i], i))
	assert_eq(_serials(pot.exposed(0)), [0, 1, 2, 3])
	assert_eq(_serials(pot.exposed(1)), [0, 2, 3])
	assert_eq(_serials(pot.exposed(2)), [0, 2])
	assert_eq(_serials(pot.exposed(9)), [])

func test_no_fumble_ever_takes_an_insured_piece() -> void:
	for seed_value in 20:
		var run := _run(2)
		var rng := RandomNumberGenerator.new()
		rng.seed = seed_value
		for i in 5:
			run.pot.add_loot(_piece([4, 0, 2, 0, 1][i], i))
		for items: int in [1, 2, 0]:
			run.choose_block(0 if run.uses_left(0) > 0 else 1)
			assert_eq(int(run.next_fumble_cost()["items"]), items, "nur Unversichertes zählt")
			assert_eq((run.book_fumble(false, {"rng": rng})["loot_lost"] as Array).size(), items)
		assert_eq(_serials(run.pot.loot), [0, 2])

## Die Folge der Zufalls-Aufrufe ist Teil der Regel: ohne Versicherung fällt dasselbe wie beim Ziehen aus der Beute.
func test_without_insurance_the_seed_breaks_the_same_pieces() -> void:
	var pot := Pot.new()
	var twin: Array = []
	for i in 6:
		pot.add_loot(_piece(i % 3, i))
		twin.append(i)
	var a := RandomNumberGenerator.new()
	var b := RandomNumberGenerator.new()
	a.seed = 5
	b.seed = 5
	var expected := []
	for i in 3:
		expected.append(twin.pop_at(b.randi_range(0, twin.size() - 1)))
	assert_eq(_serials(pot.shatter_loot(3, a)), expected)
	assert_eq(_serials(pot.loot), twin)
