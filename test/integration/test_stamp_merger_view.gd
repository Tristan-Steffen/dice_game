extends GutTest
## Der Verschmelzer der Werkstatt: drei Schlitze, die Taste und was im Lager fehlt.

const POOL := Rect2(2916.4, 1994.8, 585.0, 487.5)

var run: GameRun
var shop: WorkshopView
var bench: PressBenchView
var merger: StampMergerView
var frame: Dictionary

func before_each() -> void:
	run = GameRun.new_run()
	run.owned_packs.clear()
	bench = PressBenchView.new()
	add_child_autofree(bench)
	shop = WorkshopView.new()
	add_child_autofree(shop)
	shop.bench = bench
	frame = WorkshopView.drum_layout(POOL, 60.0, 5.0, 3127.3, 0.0, 99999.0)
	shop.drum_frame = frame
	bench.place_layout(frame["bank"])
	bench.set_run(run)
	shop.run = run
	merger = bench.merger()

func _grant(rarity: int) -> int:
	return run.grant_pack(Pack.number_pack(null, rarity)).pack_uid

func test_it_stands_between_digits_and_done_and_holds_its_slots() -> void:
	var bank: Dictionary = frame["bank"]
	assert_gt(merger.pult_rect().position.y, (bank["digits"] as Rect2).end.y)
	assert_gt(merger.key_rect().position.y, merger.pult_rect().end.y)
	assert_gt((bank["done"] as Rect2).position.y, merger.key_rect().end.y)
	for k in StampMergerView.SLOTS:
		var slot := StampStoreView.slot_rect_in(merger.pult_rect(), merger.cell_px(), 0, k)
		assert_true(merger.pult_rect().encloses(slot), "Schlitz %d im Pult" % k)
		assert_eq(merger.slot_at(slot.get_center()), k)
	assert_true(bench.hit_rects().has(merger.pult_rect()), "nimmt Klicks an")
	assert_false(bench.takes_zoom(merger.key_rect().get_center()), "ein schneller zweiter Klick zoomt nicht")

func test_what_is_in_it_is_absent_from_the_store_and_the_readers() -> void:
	var uid := _grant(Pack.RARITY_COMMON)
	assert_true(merger.add(uid))
	assert_true(shop.absent_uids().has(uid))
	assert_false(shop.slot_pack(uid), "nicht zugleich in den Leser")
	assert_false(merger.add(uid), "nicht zweimal")
	assert_true(merger.click(StampStoreView.slot_rect_in(merger.pult_rect(), merger.cell_px(), 0, 0).get_center()))
	assert_false(shop.absent_uids().has(uid), "der Klick gibt ihn zurück")

func test_a_stranger_is_refused_with_a_reason() -> void:
	merger.add(_grant(Pack.RARITY_COMMON))
	assert_false(merger.add(_grant(Pack.RARITY_UNCOMMON)))
	assert_eq(merger.deny_text(), StampMergerView.ERROR_TEXTS["merge_unlike"])
	assert_eq(merger.laid().size(), 1)

func test_the_key_wakes_with_three_and_empties_after_the_merge() -> void:
	watch_signals(merger)
	for i in 2:
		merger.add(_grant(Pack.RARITY_COMMON))
	assert_false(merger.click(merger.key_rect().get_center()), "zwei reichen nicht")
	merger.add(_grant(Pack.RARITY_COMMON))
	merger.sync_awake()
	assert_eq(merger.key_state(), {"ready": true, "awake": true, "tint": Pack.rarity_color(Pack.RARITY_UNCOMMON)})
	assert_true(merger.click(merger.key_rect().get_center()))
	assert_signal_emit_count(merger, "merge_pressed", 1)
	var result := run.merge_packs(merger.laid())
	assert_eq(merger.laid(), [] as Array[int], "die drei sind fort")
	merger.result_uid = result.pack_uid
	assert_eq(merger.info_at(merger.key_rect().get_center())["title"], result.display_name)

func test_the_stage_sends_everything_home_and_closes_it() -> void:
	var uid := _grant(Pack.RARITY_COMMON)
	merger.add(uid)
	shop.editing_locked = true
	assert_eq(merger.laid(), [] as Array[int])
	assert_eq(merger.refusal(uid), "block")
	assert_not_null(run.pack_by_uid(uid), "nichts geht verloren")

func test_the_body_is_a_store_row_of_three() -> void:
	var body := StampStoreBody.new()
	add_child_autofree(body)
	body.setup(merger.pult_rect(), merger.cell_px(), func(px: Vector2) -> Vector3: return Vector3(-px.y, 0.0, px.x) / 37.5,
		1, StampMergerView.SLOTS)
	merger.add(_grant(Pack.RARITY_COMMON))
	body.seat({"slots": merger.slot_states(Vector2(-1, -1), {})}, true)
	assert_eq(body.slot_count(), 3)
	assert_eq(int(body.window_state(0)["uid"]), merger.uid_in(0))
	assert_eq(int(body.window_state(1)["uid"]), 0)

func test_it_sleeps_until_three_match() -> void:
	_grant(Pack.RARITY_COMMON)
	_grant(Pack.RARITY_COMMON)
	_grant(Pack.RARITY_UNCOMMON)
	merger.sync_awake()
	assert_false(merger.awake())
	_grant(Pack.RARITY_COMMON)
	merger.sync_awake()
	assert_true(merger.awake())
