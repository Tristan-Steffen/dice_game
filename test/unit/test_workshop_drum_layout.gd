extends GutTest
## Die Kette der Werkstatt (Welle 3): rechts am Pool die PRÄGEBANK, so hoch wie der Pool und
## oben bündig, darunter EIN Streifen, darunter das STEMPELLAGER (Zelle = Brettzelle).

const POOL := Rect2(2916.4, 1994.8, 585.0, 487.5)
const EDGE := 60.0
const U := 5.0
const FLOOR := 3127.3

var frame: Dictionary

func before_each() -> void:
	frame = WorkshopView.drum_layout(POOL, EDGE, U, FLOOR)

func test_the_bank_is_as_tall_as_the_pool_and_top_aligned() -> void:
	var bench: Rect2 = (frame["bank"] as Dictionary)["bench"]
	assert_almost_eq(bench.position.y, POOL.position.y, 0.01)
	assert_almost_eq(bench.size.y, POOL.size.y, 0.01)
	assert_gt(bench.position.x, POOL.end.x, "rechts am Pool")

func test_the_dock_stands_beside_the_board_inside_the_bank() -> void:
	var bank: Dictionary = frame["bank"]
	var dock: Rect2 = bank["dock"]
	assert_gt(dock.position.x, (bank["board"] as Rect2).end.x, "rechts am Brett")
	assert_true((bank["bench"] as Rect2).grow(0.01).encloses(dock), "in der Bank")
	assert_eq(int(bank["dock_cols"]), PressBenchView.DOCK_MIN_COLS, "ohne Rand die kleinste Breite")

func test_the_strip_lies_under_pool_and_bank() -> void:
	var bank: Dictionary = frame["bank"]
	var strip: Rect2 = bank["strip"]
	assert_gt(strip.position.y, POOL.end.y)
	assert_almost_eq(strip.position.x, POOL.position.x, 0.01)
	assert_almost_eq(strip.end.x, (bank["bench"] as Rect2).end.x, 0.01)
	for key in ["matrix", "info"]:
		assert_true(strip.grow(0.01).encloses(bank[key]), "%s im Streifen" % key)

func test_the_store_window_ends_on_the_hub_floor_below_the_strip() -> void:
	var store: Rect2 = frame["store"]
	assert_eq(store.size, StampStoreView.size_for(EDGE), "das Lager mißt an der Brettzelle")
	assert_almost_eq(store.position.x, POOL.position.x, 0.01)
	assert_almost_eq(float(frame["store_cell"]), EDGE, 0.001)
	var window: Rect2 = frame["store_window"]
	assert_almost_eq(window.end.y, FLOOR, 0.01, "das Fenster endet auf der Hub-Unterkante")
	assert_almost_eq(window.size.x, EDGE * StampStoreView.WINDOW_COLS, 0.01)
	assert_almost_eq(window.size.y, EDGE * StampStoreView.ROWS, 0.01)
	var strip: Rect2 = (frame["bank"] as Dictionary)["strip"]
	assert_gt(store.position.y, strip.end.y, "unter dem Streifen")
	assert_true((frame["bounds"] as Rect2).encloses(store), "das Fenster trägt das Lager")

func test_no_dead_parts_are_reported() -> void:
	for key in ["preview", "info", "podium", "upgrades", "signs", "podium_net", "chamber", "pit",
			"slices", "shelf", "columns", "trays"]:
		assert_false(frame.has(key), "%s ist gestorben" % key)
