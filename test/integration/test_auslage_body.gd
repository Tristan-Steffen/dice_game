extends GutTest
## Die versenkten WÜRFEL-SITZE der Auslage: EIN Schreiber (nur der Wechsel), ein harter Weg,
## nichts höher als ein liegender Würfel, keine zwei Teile teilen eine Fläche; Karten bauen
## nichts.

const PX_PER_WORLD := 37.5
const DIE_EDGE := 63.75

func _to_world(p: Vector2) -> Vector3:
	return Vector3(-p.y / PX_PER_WORLD, 0.0, p.x / PX_PER_WORLD)

func _view() -> PackChoiceView:
	var view := PackChoiceView.new()
	add_child_autofree(view)
	view.position = Vector2(1830, 2020)
	view.size = Vector2(1030, 1090)
	view.luck_side = 92.0
	return view

func _dice_view(count: int) -> PackChoiceView:
	var run := GameRun.new_run()
	run.money = 999
	var choice := run.purchase_dice_pack(DicePack.make(DicePack.SORT_NORMAL, 6), 1)
	var base: Array = choice.options.duplicate()
	choice.options.clear()
	for i in count:
		choice.options.append((base[i % base.size()] as DieDefinition).instantiate())
	var view := _view()
	view.open(choice, Vector2.ONE * DIE_EDGE, 1, 5, true, 2)
	return view

func _card_view() -> PackChoiceView:
	var run := GameRun.new_run()
	run.money = 999
	var choice := run.purchase_card_pack(CardPack.make(CardPack.SORT_NUMBER, CardPack.SIZE_LARGE), 1)
	var view := _view()
	view.open(choice, Vector2(194.4, 129.6), 1, 5, true)
	return view

func _body(view: PackChoiceView) -> AuslageBody:
	var body := AuslageBody.new()
	add_child_autofree(body)
	body.setup(view.parts_px(), _to_world)
	body.seat(view.body_state())
	return body

func test_one_writer_writes_only_the_change() -> void:
	var view := _dice_view(4)
	var body := _body(view)
	assert_eq(body.writes(), 1)
	body.seat(view.body_state())
	assert_eq(body.writes(), 1, "derselbe Zustand schreibt nicht")
	view.arm(2)
	body.seat(view.body_state())
	assert_eq(body.writes(), 2)
	assert_eq(body.edge_of(2), AuslageBody.EDGE_PICKED, "gewählt leuchtet golden")
	assert_eq(body.bay_count(), 4)

func test_a_rebuild_only_on_a_new_layout() -> void:
	var view := _dice_view(3)
	var body := _body(view)
	var shell := body.get_node("Sitze")
	body.setup(view.parts_px(), _to_world)
	assert_same(body.get_node("Sitze"), shell, "dieselben Teile bauen nicht neu")

func test_the_hard_path_forgets_the_state() -> void:
	var view := _dice_view(2)
	var body := _body(view)
	body.settle_hard()
	body.seat(view.body_state())
	assert_eq(body.writes(), 2, "der harte Weg vergißt den Zustand, der nächste schreibt")

func test_cards_build_no_seats() -> void:
	var body := _body(_card_view())
	assert_eq(body.bay_count(), 0, "Karten liegen flach auf dem Glas")
	assert_eq(body.boxes().size(), 0)

func test_nothing_is_taller_than_a_lying_die() -> void:
	var body := _body(_dice_view(6))
	assert_lt(body.top_height(), DieBuilder.HALF_EXTENT * DiceTrayView.DIE_SCALE * 2.0)
	assert_lt(body.top_height(), 0.1, "nur der Messingrand ragt heraus")

## Zwei Teile, die sich im Grundriß überlappen, teilen weder Ober- noch Unterkante.
func test_no_two_parts_share_a_face() -> void:
	var body := _body(_dice_view(6))
	var boxes := body.boxes()
	assert_gt(boxes.size(), 20)
	var clashes := 0
	for i in boxes.size():
		var a: AABB = boxes[i][1]
		for j in range(i + 1, boxes.size()):
			if String(boxes[i][0]) == String(boxes[j][0]):
				continue
			var b: AABB = boxes[j][1]
			var overlap := a.position.x < b.end.x - 0.001 and b.position.x < a.end.x - 0.001 \
				and a.position.z < b.end.z - 0.001 and b.position.z < a.end.z - 0.001
			if not overlap:
				continue
			if absf(a.end.y - b.end.y) < 0.0005 or absf(a.position.y - b.position.y) < 0.0005:
				clashes += 1
				if clashes < 4:
					gut.p("Fläche geteilt: %s / %s" % [boxes[i][0], boxes[j][0]])
	assert_eq(clashes, 0)

func test_a_block_builds_a_seat_per_bay() -> void:
	var view := _view()
	var run := GameRun.new_run()
	var dice: Array = run.owned_pool.slice(0, 6)
	dice[1] = null
	view.open_block(dice, 1, Vector2.ONE * DIE_EDGE)
	var body := _body(view)
	assert_eq(body.bay_count(), 6)
	assert_eq(body.edge_of(1), AuslageBody.EDGE_SPENT, "ein leerer Sitz bleibt dunkel")
