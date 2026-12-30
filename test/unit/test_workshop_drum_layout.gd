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

func test_no_dead_parts_are_reported() -> void:
	for key in ["preview", "info", "podium", "upgrades", "signs", "podium_net", "chamber", "pit",
			"slices", "shelf", "columns", "trays"]:
		assert_false(frame.has(key), "%s ist gestorben" % key)

# --- Der Grundriß im Spiel (docs/plan_werkstatt_ordnung.md) ----------------------------------

func _wide() -> Dictionary:
	return WorkshopView.drum_layout(POOL, EDGE, U, FLOOR, 0.0, 99999.0)

func test_the_store_stands_under_the_pool() -> void:
	var wide := _wide()
	var store: Rect2 = wide["store"]
	assert_almost_eq(store.position.x, POOL.position.x, 0.01)
	assert_gt(store.position.y, POOL.end.y)
	assert_lt(store.end.x, ((wide["bank"] as Dictionary)["matrix"] as Rect2).position.x, "links der Matrix")
	assert_true((wide["bounds"] as Rect2).grow(0.01).encloses(store), "das Fenster trägt das Lager")

## Mit den Maßen des Spiels (37,5 Display-px je Welt, Hub-Kante 3146): Vorrat und Lager passen übereinander.
func test_all_blocks_and_the_store_end_on_the_hub_edge() -> void:
	const PPW := 37.5
	var grid := Vector2(GameRun.BLOCK_SIZE, GameRun.BLOCK_SEATS) * DiceTrayView.SPACING * PPW
	var face := DieBuilder.FACE_SIZE * DiceTrayView.DIE_SCALE * PPW
	var edge := DieBuilder.HALF_EXTENT * 2.0 * DiceTrayView.DIE_SCALE * PPW
	var wide := WorkshopView.drum_layout(Rect2(Vector2(2938.9, 1994.8), grid), edge, WorkshopView.unit_for(face),
		3146.0, PoolFeederFrame.TOP * PPW, 5074.0)
	assert_almost_eq((wide["store"] as Rect2).end.y, 3146.0, 0.1)
	assert_gt((wide["store"] as Rect2).position.y, 1994.8 + grid.y, "unter der letzten Reihe")
	assert_almost_eq(((wide["bank"] as Dictionary)["matrix"] as Rect2).end.y, 3146.0, 0.1)

func test_the_matrix_columns_stand_under_the_board_columns() -> void:
	var bank: Dictionary = _wide()["bank"]
	var view := BlockSummaryView.new()
	add_child_autofree(view)
	var matrix: Rect2 = bank["matrix"]
	view.size = matrix.size
	view.set_board_columns(float(bank["matrix_left"]), float(bank["cell"]))
	for col in 6:
		assert_almost_eq(view.die_rect(col).get_center().x + matrix.position.x,
			((bank["nets"] as Array)[col] as Rect2).get_center().x, 0.01, "Spalte %d" % col)
	for d in 10:
		assert_gt(view.label_rect(d).size.x, 20.0)
		assert_gt(view.total_rect(d).size.x, 20.0)
	assert_gt(matrix.position.y, ((bank["lips"] as Array)[0] as Rect2).end.y, "unter den Lesern")

func test_the_right_column_reads_apply_info_done() -> void:
	var wide := _wide()
	var bank: Dictionary = wide["bank"]
	var order: Array[Rect2] = [bank["press"], bank["discharge"], bank["info"], bank["digits"], bank["done"]]
	for i in order.size():
		assert_almost_eq(order[i].position.x, order[0].position.x, 0.01)
		assert_gt(order[i].position.x, (bank["matrix"] as Rect2).end.x, "rechts der Matrix")
		if i > 0:
			assert_gt(order[i].position.y, order[i - 1].end.y, "Teil %d darunter" % i)

func test_store_matrix_and_done_end_flush() -> void:
	var wide := _wide()
	var bank: Dictionary = wide["bank"]
	assert_almost_eq((wide["store"] as Rect2).end.y, (bank["matrix"] as Rect2).end.y, 0.01)
	assert_almost_eq((bank["done"] as Rect2).end.y, (bank["matrix"] as Rect2).end.y, 0.01)
