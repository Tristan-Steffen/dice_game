extends GutTest
## Die Kette der Werkstatt (Welle 3): rechts am Pool die PRÄGEBANK, so hoch wie der Pool und
## oben bündig, darunter EIN Streifen mit drei Scheiben, darunter das MAGAZIN unverändert.

const POOL := Rect2(2916.4, 1994.8, 585.0, 487.5)
const CARD := Vector2(194.4, 129.6)
const U := 5.0
const FLOOR := 3127.3

var frame: Dictionary

func before_each() -> void:
	frame = WorkshopView.drum_layout(POOL, CARD, 60.0, U, FLOOR)

func test_the_bank_is_as_tall_as_the_pool_and_top_aligned() -> void:
	var bench: Rect2 = (frame["bank"] as Dictionary)["bench"]
	assert_almost_eq(bench.position.y, POOL.position.y, 0.01)
	assert_almost_eq(bench.size.y, POOL.size.y, 0.01)
	assert_gt(bench.position.x, POOL.end.x, "rechts am Pool")

func test_three_slices_run_left_to_right_inside_the_pit() -> void:
	var slices: Array = frame["slices"]
	assert_eq(slices.size(), 3)
	assert_eq(slices.size(), GameRun.PRESS_SLICES)
	var pit: Rect2 = frame["pit"]
	for i in slices.size():
		var slice: Rect2 = slices[i]
		assert_true(pit.grow(0.01).encloses(slice), "Scheibe %d im Graben" % (i + 1))
		if i > 0:
			assert_gt(slice.position.x, (slices[i - 1] as Rect2).position.x)

func test_the_strip_lies_under_pool_and_bank() -> void:
	var bank: Dictionary = frame["bank"]
	var strip: Rect2 = bank["strip"]
	assert_gt(strip.position.y, POOL.end.y)
	assert_almost_eq(strip.position.x, POOL.position.x, 0.01)
	assert_almost_eq(strip.end.x, (bank["bench"] as Rect2).end.x, 0.01)
	for key in ["drum", "matrix", "keys"]:
		assert_true(strip.grow(0.01).encloses(bank[key]), "%s im Streifen" % key)

func test_the_shelf_is_unchanged_four_trays_ending_on_the_hub_floor() -> void:
	var shelf: Rect2 = frame["shelf"]
	assert_eq(shelf.size, PackDrawerView.shelf_for(CARD), "das Magazin behält sein Maß")
	assert_almost_eq(shelf.position.x, POOL.position.x, 0.01)
	var columns: Array = frame["columns"]
	assert_eq(columns.size(), PackDrawerView.COLUMNS)
	assert_eq((frame["trays"] as Array).size(), PackDrawerView.COLUMNS)
	var bottom := 0.0
	for hole: Rect2 in columns:
		bottom = maxf(bottom, hole.end.y)
	assert_almost_eq(bottom, FLOOR, 0.01, "die Gruben enden auf der Hub-Unterkante")
	var strip: Rect2 = (frame["bank"] as Dictionary)["strip"]
	assert_gt(shelf.position.y, strip.end.y, "unter dem Streifen")

func test_no_dead_parts_are_reported() -> void:
	for key in ["preview", "info", "podium", "upgrades", "signs", "podium_net", "chamber"]:
		assert_false(frame.has(key), "%s ist gestorben" % key)
