extends GutTest
## Die Beute beim KASSIEREN: Zeichen steigen übers Glas und werden zu Körpern, in Reihen und Gruppen; Module übernimmt der
## Aufrufer.

var loot: PotLootBody
var items: Array

func before_each() -> void:
	loot = PotLootBody.new()
	add_child_autofree(loot)
	items = [
		{"kind": PotPrize.ITEM_STAMP, "tier": 0, "pack": Pack.number_pack()},
		{"kind": PotPrize.ITEM_PART, "tier": 1, "part": ComboPart.pool(false)[0].instantiate()},
		{"kind": PotPrize.ITEM_SOUL, "tier": 2, "pack": Pack.essence_card(Essence.tradeable()[0].id)},
	]

func _state(shelf: Array, plan := []) -> Dictionary:
	return {"shelf": shelf, "plan": plan if not plan.is_empty() else shelf}

func _run(seconds: float) -> void:
	for i in ceili(seconds / 0.05) + 2:
		loot.tick(0.05)

## Das Zeichen steigt allein, erst nach seiner Drehung ist der Körper da.
func test_an_icon_rises_and_turns_into_the_body() -> void:
	loot.seat(_state([items[0]]))
	loot.tick(PotLootBody.LIFT_TIME * 0.5)
	var body := loot.find_child("Riegel", false, false) as Node3D
	assert_eq(loot.icons_shown(), 1)
	assert_false(body.visible, "noch ein Zeichen")
	_run(PotLootBody.rise_time(1))
	assert_true(body.visible)
	assert_eq(loot.icons_shown(), 0)
	assert_false(loot.animating())
	assert_almost_eq(body.position, loot.shelf_slot(0), Vector3.ONE * 0.001)

func test_hard_ends_a_rise_with_the_body_in_place() -> void:
	loot.seat(_state(items))
	loot.tick(0.1)
	loot.settle_hard()
	assert_false(loot.animating())
	assert_eq(loot.icons_shown(), 0)
	assert_eq(loot.shelf_points().size(), 3)
	loot.seat(_state([], items), true)
	assert_eq(loot.piece_count(), 0)

func test_every_kind_stands_inside_its_foot_on_the_glass() -> void:
	var goods := [] + items
	goods.append(PotPrize.powerbank_piece())
	goods.append({"kind": PotPrize.ITEM_PROJECTOR, "tier": 3, "serial": 1})
	for tier in Pack.RARITIES:
		goods.append(PotPrize.money_piece(tier))
		goods.append(PotPrize.energy_piece(tier))
	for item: Dictionary in goods:
		var foot := PotLootBody.foot_of(item)
		var slots := PotLootBody.slots_of(PotLootBody.kind_of(item), PotLootBody.parts_of(item).size())
		assert_eq(slots.size(), PotLootBody.parts_of(item).size())
		var alone := PotLootBody.shelf_layout([foot] as Array[Vector2])
		assert_gte(float(alone[0]["width"]), maxf(foot.y, PotLootBody.SHELF_PITCH), "sein Name hat Platz")
		assert_ne(PotPrize.item_name(item), "")
		var node: Node3D = PotLootBody.make_piece(PotLootBody.parts_of(item)[0])
		add_child_autofree(node)
		var box := PotLootBody.item_bounds(node)
		assert_almost_eq(box.position.y, 0.0, 0.02, "liegt auf")
		assert_lte(box.size.x, foot.x + 0.2)
		assert_lte(box.size.z, foot.y + 0.2)

func test_gather_makes_one_pile_of_all_money_and_puts_modules_last() -> void:
	var a := PotPrize.money_piece(1)
	var b := PotPrize.money_piece(2)
	var e := PotPrize.energy_piece(1)
	var out := PotLootBody.gather([items[1], a, items[0], e, b])
	assert_eq(out.size(), 4)
	assert_eq(out[0], items[0])
	assert_eq(int(out[1]["amount"]), int(a["amount"]) + int(b["amount"]))
	assert_eq(int(out[1]["tier"]), 2, "die höchste Seltenheit")
	assert_eq(out[2], e, "ein einzelnes bleibt es selbst")
	assert_eq(out[3], items[1], "Module bleiben in der Grube, also zuletzt")
	assert_eq(PotLootBody.parts_of(out[1]).size(), PotLootBody.parts_of(a).size() + PotLootBody.parts_of(b).size())

func test_taking_raises_the_loot_into_one_row() -> void:
	loot.seat(_state(items))
	_run(PotLootBody.rise_time(3))
	var points := loot.shelf_points()
	assert_eq(points.size(), 3)
	for i in points.size():
		var at: Vector3 = points[i]["at"]
		assert_almost_eq(at.y, LiftShaftView.FLOOR_CLEAR, 0.01, "auf dem Glas")
		if i > 0:
			assert_gt(at.z, (points[i - 1]["at"] as Vector3).z, "von links nach rechts")
	var parts := loot.release_parts()
	assert_eq(parts.size(), 1, "das Modul übernimmt der Aufrufer")
	assert_null(parts[0].get_parent())
	assert_true(parts[0].has_meta("loot_at"))
	parts[0].free()
	loot.seat(_state([]))
	_run(PotLootBody.TAKE_TIME)
	assert_eq(loot.piece_count(), 0, "die übrigen gehen")

func test_a_full_page_makes_two_rows_with_room_for_names() -> void:
	var feet: Array[Vector2] = []
	for i in PotLootBody.SHELF_PAGE:
		feet.append(Vector2(StampStick.LENGTH, StampStick.WIDTH))
	var lay := PotLootBody.shelf_layout(feet)
	var rows := {}
	for entry in lay:
		rows[(entry["at"] as Vector2).x] = true
		assert_gte(float(entry["width"]), PotLootBody.SHELF_PITCH, "jeder Name hat seine Breite")
		assert_lte(absf((entry["at"] as Vector2).y) + float(entry["width"]) * 0.5,
			PotLootBody.SHELF_SPAN * 0.5 + 0.01, "innerhalb der Spanne")
	assert_eq(rows.size(), 2, "eine Gruppe füllt zwei Reihen")
	assert_almost_eq((lay[0]["at"] as Vector2).x, PotLootBody.SHELF_X, 0.001, "die erste Reihe unten")
	assert_gt(PotLootBody.SHELF_ROW_STEP - StampStick.LENGTH, 1.5, "zwischen den Reihen stehen die Namen der oberen")

func test_wide_pieces_never_open_a_third_row() -> void:
	var feet: Array[Vector2] = []
	for i in PotLootBody.SHELF_PAGE:
		feet.append(PotLootBody.foot_of(PotPrize.powerbank_piece() if i % 5 == 1 else items[0]))
	var lay := PotLootBody.shelf_layout(feet)
	var rows := {}
	for i in lay.size():
		var at: Vector2 = lay[i]["at"]
		rows[at.x] = true
		assert_gte(float(lay[i]["width"]), feet[i].y)
		assert_lte(absf(at.y) + float(lay[i]["width"]) * 0.5, PotLootBody.SHELF_SPAN * 0.5 + 0.01)
		if i > 0 and (lay[i - 1]["at"] as Vector2).x == at.x:
			assert_gte(at.y - (lay[i - 1]["at"] as Vector2).y, (feet[i].y + feet[i - 1].y) * 0.5, "kein Stück unter dem andern")
	assert_eq(rows.size(), 2)

func test_an_item_leaves_as_its_own_body() -> void:
	loot.seat(_state(items), true)
	var out := loot.release_item(items[2])
	assert_eq(out.size(), 1)
	assert_null(out[0].get_parent())
	assert_true(out[0].has_meta("loot_at"))
	assert_eq(loot.piece_count(), 2)
	out[0].free()

## Jede Gruppe steht ganz auf dem Glas, auch eine Summe aus vielen Chips.
func test_every_page_stands_on_the_glass() -> void:
	var goods: Array = []
	for i in 12:
		goods.append({"kind": PotPrize.ITEM_STAMP, "tier": i % 5, "pack": Pack.number_pack(null, i % 5)})
	for i in 6:
		goods.append(PotPrize.money_piece(3))
		goods.append(PotPrize.energy_piece(3))
	var all := PotLootBody.gather(goods)
	for page: Array in PotLootBody.take_pages(all):
		loot.seat(_state(page))
		_run(PotLootBody.rise_time(page.size()))
		assert_eq(loot.shelf_points().size(), page.size())
		loot.seat(_state([], page))
		_run(PotLootBody.TAKE_TIME)
		assert_eq(loot.piece_count(), 0)

func test_many_pages_of_loot_stay_short() -> void:
	for count: int in [1, 25, 80, 900]:
		var pages := PotLootBody.take_pages(range(count))
		var time := 0.0
		for n in pages.size():
			time += PotLootBody.TAKE_PAGE_TIME * PotLootBody.take_pace_of(n, pages.size())
		assert_lte(time, 13.0, "%d Stücke" % count)
		assert_eq(pages.back().back(), count - 1, "Geld und Module kommen zuletzt immer")
