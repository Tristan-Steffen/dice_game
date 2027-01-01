extends GutTest
## Die Kette der Werkstatt mit den Maßen des Spiels: links der Vorrat, daneben das Gehäuse, darunter das Kreuz aus Block
## und vier Lagern.

## Display-px je Welt, der Rahmen des Hubs und seine Unterkante.
const PPW := 37.5
const HUB_RIGHT := 2890.1
const FLOOR := 3146.0

var pool: Rect2
var edge := DieBuilder.HALF_EXTENT * 2.0 * DiceTrayView.DIE_SCALE * PPW
var frame: Dictionary
var bank: Dictionary

func before_each() -> void:
	pool = Rect2(Vector2(2938.9, 1994.8), Vector2(GameRun.BLOCK_SIZE, GameRun.BLOCK_SEATS) * DiceTrayView.SPACING * PPW)
	var face := DieBuilder.FACE_SIZE * DiceTrayView.DIE_SCALE * PPW
	frame = WorkshopView.drum_layout(pool, edge, WorkshopView.unit_for(face), FLOOR, PoolFeederFrame.TOP * PPW, HUB_RIGHT + 13.0)
	bank = frame["bank"]

func test_the_case_stands_right_of_the_pool_and_inside_the_display() -> void:
	var case: Rect2 = bank["bench"]
	assert_gt(case.position.x, pool.end.x)
	assert_lt(case.end.x, float(TableScreen.RESOLUTION.x) - 20.0)

func test_the_stores_end_on_the_hub_edge() -> void:
	var stores: Array = frame["stores"]
	assert_eq(stores.size(), PressBenchView.READERS)
	assert_almost_eq((stores[2] as Rect2).end.y, FLOOR, 0.5)
	assert_almost_eq((stores[3] as Rect2).end.y, FLOOR, 0.5)
	assert_gt((stores[0] as Rect2).position.y, (bank["bench"] as Rect2).end.y)
	assert_gt((stores[0] as Rect2).position.y, pool.end.y)

## Jede Grube stößt außen an IHR Viertel und an nichts sonst.
func test_the_stores_touch_neither_hub_nor_block_nor_each_other() -> void:
	var all: Array[Rect2] = [bank["cross"], bank["bench"]]
	for k in PressBenchView.READERS:
		var store: Rect2 = frame["stores"][k]
		assert_gt(store.position.x, HUB_RIGHT, "am Hub vorbei")
		assert_lt(store.end.x, float(TableScreen.RESOLUTION.x))
		for other in all:
			assert_false(store.intersects(other), "Lager %d" % k)
		all.append(store)
		var quarter: Rect2 = bank["quarters"][k]
		assert_lt(minf(absf(store.end.x - quarter.position.x), absf(quarter.end.x - store.position.x)), PPW, "dicht am Platz")
		assert_true((frame["bounds"] as Rect2).grow(0.01).encloses(store), "das Fenster trägt das Lager")

func test_the_windows_do_not_touch() -> void:
	for k in PressBenchView.READERS:
		var slot := StampStoreView.slot_rect_in(frame["stores"][k], frame["store_cell"], PressBenchView.SLOT_SHELVES[k], 0, 0)
		assert_gte(slot.size.x, StampStoreView.WINDOW.x * PPW)
