extends GutTest
## Die Kette der Werkstatt (Welle 3): rechts am Pool die PRÄGEBANK, so hoch wie der Pool und
## oben bündig, darunter EIN Streifen, darunter (bzw. neben der Matrix) die SPEICHERBANK.

const POOL := Rect2(2916.4, 1994.8, 585.0, 487.5)
const EDGE := 60.0
const U := 5.0
const FLOOR := 3127.3

var frame: Dictionary

func before_each() -> void:
	frame = WorkshopView.drum_layout(POOL, EDGE, U, FLOOR)

func test_the_bank_is_top_aligned_and_at_least_as_tall_as_the_pool() -> void:
	var bench: Rect2 = (frame["bank"] as Dictionary)["bench"]
	assert_almost_eq(bench.position.y, POOL.position.y, 0.01)
	assert_gte(bench.size.y, POOL.size.y - 0.01)
	assert_gt(bench.position.x, POOL.end.x, "rechts am Pool")

func test_the_band_lies_in_front_of_the_board_inside_the_bank() -> void:
	var bank: Dictionary = frame["bank"]
	var band: Rect2 = bank["band"]
	assert_almost_eq(band.position.y, (bank["board"] as Rect2).end.y, 0.01, "vor dem Brett")
	assert_true((bank["bench"] as Rect2).grow(0.01).encloses(band), "in der Bank")
	assert_eq((bank["windows"] as Array).size(), PressBenchView.READERS, "vier Leser, kein Schlitz")
	assert_false(bank.has("dock"), "das Dock ist gestorben")

func test_the_strip_lies_under_pool_and_bank() -> void:
	var bank: Dictionary = frame["bank"]
	var strip: Rect2 = bank["strip"]
	assert_gt(strip.position.y, POOL.end.y)
	assert_almost_eq(strip.position.x, POOL.position.x, 0.01)
	assert_almost_eq(strip.end.x, (bank["bench"] as Rect2).end.x, 0.01)
	for key in ["matrix", "info"]:
		assert_true(strip.grow(0.01).encloses(bank[key]), "%s im Streifen" % key)

func test_the_store_lies_below_the_strip_at_the_board_cell() -> void:
	var store: Rect2 = frame["store"]
	assert_eq(store.size, StampStoreView.size_for(EDGE), "das Lager mißt an der Brettzelle")
	assert_almost_eq(store.position.x, POOL.position.x, 0.01)
	assert_almost_eq(float(frame["store_cell"]), EDGE, 0.001)
	var strip: Rect2 = (frame["bank"] as Dictionary)["strip"]
	assert_gt(store.position.y, strip.end.y, "unter dem Streifen")
	assert_true((frame["bounds"] as Rect2).encloses(store), "das Fenster trägt das Lager")

func test_with_room_on_the_right_info_stands_below_the_keys_and_the_store_beside_the_matrix() -> void:
	var wide := WorkshopView.drum_layout(POOL, EDGE, U, FLOOR, 0.0, 99999.0)
	var bank: Dictionary = wide["bank"]
	var info: Rect2 = bank["info"]
	assert_gt(info.position.y, (bank["digits"] as Rect2).end.y, "unter den Tasten")
	assert_gt(info.position.x, (bank["board"] as Rect2).end.x, "rechts vom Brett")
	var store: Rect2 = wide["store"]
	assert_gte(store.position.y, (bank["strip"] as Rect2).position.y - 0.01)
	assert_gt(store.position.x, (bank["matrix"] as Rect2).end.x, "rechts neben der Matrix")

func test_no_dead_parts_are_reported() -> void:
	for key in ["preview", "info", "podium", "upgrades", "signs", "podium_net", "chamber", "pit",
			"slices", "shelf", "columns", "trays"]:
		assert_false(frame.has(key), "%s ist gestorben" % key)

func test_the_info_fills_the_right_column_down_to_the_store() -> void:
	var wide := WorkshopView.drum_layout(POOL, EDGE, U, FLOOR, 0.0, 99999.0)
	var info: Rect2 = (wide["bank"] as Dictionary)["info"]
	var store: Rect2 = wide["store"]
	assert_false(wide.has("station"), "die Bucht ist gestorben")
	assert_almost_eq(info.end.y, store.end.y, 0.01, "unten bündig mit dem Lager")
	assert_gt(info.position.x, store.end.x, "rechts neben dem Lager")
	assert_true((wide["bounds"] as Rect2).grow(0.01).encloses(Rect2(info.position.x, store.position.y,
		info.size.x, store.size.y)), "das Fenster trägt die Spalte neben dem Lager")

func test_the_store_columns_stand_under_both_boards() -> void:
	var wide := WorkshopView.drum_layout(POOL, EDGE, U, FLOOR, 0.0, 99999.0)
	var store: Rect2 = wide["store"]
	var nets: Array = (wide["bank"] as Dictionary)["nets"]
	assert_eq(nets.size(), StampStoreView.COLS, "zwölf Spalten über zwölf Lager-Spalten")
	for col in StampStoreView.COLS:
		var slot := StampStoreView.slot_rect_in(store, EDGE, 0, col)
		assert_almost_eq(slot.get_center().x, (nets[col] as Rect2).get_center().x, 0.01, "Spalte %d" % col)
