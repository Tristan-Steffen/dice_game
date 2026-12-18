extends GutTest
## Der TOPF unter dem Glasboden: Lage als reine Funktion des Inhalts, idempotentes seat, harter
## Weg = Endzustand jeder Fahrt, Tausch in größere Chips, Deckel bei 250 Stücken.

const HALF := Vector2(7.6, 14.28)

func _body() -> PotFloorBody:
	var body := PotFloorBody.new()
	add_child_autofree(body)
	var skin := ShaderMaterial.new()
	skin.shader = load("res://assets/shaders/display_glass_holes.gdshader")
	body.setup(HALF, skin)
	return body

func _state(money: int, energy := 0, coins := 0, stamps := 0, parts := 0) -> Dictionary:
	var packs: Array = []
	for i in stamps:
		packs.append(Pack.all_engraving_packs()[i % 3])
	var ids: Array = []
	for i in parts:
		ids.append(ComboPart.all()[i % ComboPart.all().size()].id)
	return {"money": money, "energy": energy, "coins": coins, "stamps": packs, "parts": ids}

func _run_out(body: PotFloorBody, limit := 6.0) -> void:
	var t := 0.0
	while body.animating() and t < limit:
		body.tick(1.0 / 30.0)
		t += 1.0 / 30.0

func _same_pieces(a: Dictionary, b: Dictionary) -> bool:
	if a.size() != b.size():
		return false
	for key: String in a:
		if not b.has(key) or not (a[key] as Transform3D).is_equal_approx(b[key]):
			return false
	return true

func test_layout_is_pure() -> void:
	var s := PotFloorBody.normalize(_state(186, 9, 3, 2, 1))
	var a := PotFloorBody.layout(s, HALF)
	var b := PotFloorBody.layout(s, HALF)
	assert_eq(a["shown"], b["shown"])
	for key: String in a["pieces"]:
		assert_true((a["pieces"][key]["xf"] as Transform3D).is_equal_approx(b["pieces"][key]["xf"]), key)

func test_seat_is_idempotent() -> void:
	var body := _body()
	var state := _state(186, 9, 3, 2, 1)
	body.seat(state, true)
	var first := body.pieces()
	body.seat(state.duplicate())
	assert_false(body.animating(), "derselbe Inhalt weich gesetzt fährt nichts")
	body.seat(state, true)
	assert_true(_same_pieces(first, body.pieces()))
	assert_eq(body.node_count(PotFloorBody.G_STAMP), 2)
	assert_eq(body.node_count(PotFloorBody.G_PART), 1)

func test_soft_with_drop_ends_where_hard_starts() -> void:
	var soft := _body()
	var hard := _body()
	soft.seat(_state(40, 2), true)
	soft.seat(_state(186, 9, 3, 2, 1))
	var time := soft.drop({"money": 146, "energy": 7, "coins": 3})
	assert_gt(time, 0.0)
	_run_out(soft)
	hard.seat(_state(186, 9, 3, 2, 1), true)
	assert_true(_same_pieces(soft.pieces(), hard.pieces()))
	assert_almost_eq(soft.deck_y(), hard.deck_y(), 0.001)

func test_adding_leaves_the_pile_in_place() -> void:
	var a := PotFloorBody.layout(PotFloorBody.normalize(_state(186, 9, 3, 2, 1)), HALF)
	var b := PotFloorBody.layout(PotFloorBody.normalize(_state(186, 10, 4, 2, 1)), HALF)
	var kept := 0
	for key: String in a["pieces"]:
		var pa: Vector3 = (a["pieces"][key]["xf"] as Transform3D).origin
		var pb: Vector3 = (b["pieces"][key]["xf"] as Transform3D).origin
		if Vector2(pa.x, pa.z).is_equal_approx(Vector2(pb.x, pb.z)):
			kept += 1
	assert_eq(kept, (a["pieces"] as Dictionary).size(), "nichts rückt seitlich, nur Neues kommt dazu")

func test_chips_exchange_into_bigger_ones() -> void:
	for money: int in [0, 1, 7, 186, 999, 14820, 123456]:
		var counts := PotFloorBody.chip_counts(money)
		var sum := 0
		for value: int in counts:
			sum += value * int(counts[value])
			if value != ChipTrayView.VALUES[ChipTrayView.TOP]:
				assert_lte(int(counts[value]), PotFloorBody.CHIP_CAP + 4, "Rinne %d" % value)
		assert_eq(sum, money)
	assert_gt(int(PotFloorBody.chip_counts(14820)[2500]), 0, "viel Geld liegt in großen Chips")

func test_visible_pieces_are_capped() -> void:
	var s := PotFloorBody.normalize(_state(5000000, 900, 300, 30, 30))
	var lay := PotFloorBody.layout(s, HALF)
	assert_lte(int(lay["shown"]), PotFloorBody.CAP)
	assert_gt(int(lay["total"]), PotFloorBody.CAP, "tiefere Lagen stehen nur in der Zahl")
	assert_true(bool(lay["overfull"]))

func test_top_layer_stays_under_the_glass() -> void:
	for spec: Dictionary in [_state(3), _state(186, 9, 3, 2, 1), _state(5000000, 900, 300, 30, 30)]:
		var body := _body()
		body.seat(spec, true)
		var lay := PotFloorBody.layout(PotFloorBody.normalize(spec), HALF)
		if float(lay["depth"]) > PotFloorBody.MIN_DEPTH:
			assert_almost_eq(body.deck_y() + float(lay["top"]), -PotFloorBody.GAP, 0.001)
		else:
			assert_almost_eq(body.deck_y(), -PotFloorBody.MIN_DEPTH, 0.001)
		for key: String in body.pieces():
			assert_lt((body.pieces()[key] as Transform3D).origin.y, 0.0, key)

func test_small_pot_lies_in_the_free_middle() -> void:
	var lay := PotFloorBody.layout(PotFloorBody.normalize(_state(7)), HALF)
	for key: String in lay["pieces"]:
		var at: Vector3 = (lay["pieces"][key]["xf"] as Transform3D).origin
		assert_lt(absf(at.x - PotFloorBody.PILE_CENTER.x), 2.5, "weg von Würfelreihe und Knöpfen")
		assert_lt(absf(at.z), 5.0)

func test_settle_hard_ends_every_ceremony() -> void:
	var body := _body()
	body.seat(_state(186, 9, 3, 2, 1), true)
	body.seat(_state(300, 12, 4, 2, 1))
	body.drop({})
	body.tick(0.1)
	body.settle_hard()
	assert_false(body.animating())
	assert_true(_same_pieces(body.pieces(), body.target_pieces()))
	body.seat(_state(90, 6, 2, 1, 1))
	body.spill(true)
	body.tick(0.3)
	body.settle_hard()
	assert_eq(body.flap_angles(), [0.0, 0.0])
	assert_true(_same_pieces(body.pieces(), body.target_pieces()))
	body.seat({})
	body.cash_out()
	body.tick(0.5)
	body.settle_hard()
	assert_eq(body.shown_count(), 0)
	assert_eq(body.glass_gap().size, Vector2.ZERO)

func test_cash_out_lifts_then_releases_and_empties() -> void:
	var body := _body()
	body.seat(_state(186, 9, 3, 2, 1), true)
	var fired: Array = []
	body.released.connect(func() -> void: fired.append(true))
	body.seat({})
	var time := body.cash_out()
	assert_almost_eq(time, PotFloorBody.CASH_END, 0.001)
	var t := 0.0
	while t < PotFloorBody.CASH_RELEASE - 0.05:
		body.tick(1.0 / 30.0)
		t += 1.0 / 30.0
	assert_gt(body.deck_y(), 0.0, "die Platte hebt die Ware über das Glas")
	assert_gt(body.glass_gap().size.y, 1.0, "das Glas ist auseinander")
	assert_gt(body.to_local(body.item_world(PotFloorBody.KIND_MONEY)).y, 0.0)
	_run_out(body)
	assert_eq(fired.size(), 1)
	assert_eq(body.shown_count(), 0)
	assert_almost_eq(body.deck_y(), -PotFloorBody.MIN_DEPTH, 0.001)

func test_cash_out_without_seat_empties_too() -> void:
	var body := _body()
	body.seat(_state(186, 9), true)
	body.cash_out()
	_run_out(body)
	assert_eq(body.shown_count(), 0)
	body.seat({})
	assert_false(body.animating(), "der spätere leere Zustand ist schon erreicht")

func test_half_spill_opens_one_flap_and_reseats() -> void:
	var body := _body()
	body.seat(_state(186, 9, 3, 2, 1), true)
	body.seat(_state(93, 4, 1, 1, 1))
	body.spill(true)
	var t := 0.0
	var max_open := [0.0, 0.0]
	while body.animating() and t < 5.0:
		body.tick(1.0 / 30.0)
		t += 1.0 / 30.0
		var angles := body.flap_angles()
		max_open = [maxf(max_open[0], angles[0]), maxf(max_open[1], angles[1])]
	assert_eq(max_open[0], 0.0, "Backup: nur EINE Klappe")
	assert_gt(max_open[1], 1.0)
	assert_true(_same_pieces(body.pieces(), body.target_pieces()))

func test_full_spill_empties() -> void:
	var body := _body()
	body.seat(_state(186, 9, 3, 2, 1), true)
	body.seat({})
	body.spill(false)
	_run_out(body)
	assert_eq(body.shown_count(), 0)
	assert_eq(body.pieces().size(), 0)

func test_drops_stagger() -> void:
	var body := _body()
	body.seat(_state(186, 9, 3), true)
	body.seat(_state(220, 14, 5))
	var first := body.drop({"money": 10, "energy": 5})
	var second := body.drop({"money": 24, "coins": 2})
	assert_gt(second, first)
	_run_out(body)
	assert_true(_same_pieces(body.pieces(), body.target_pieces()))

func test_dim_veils_the_loot() -> void:
	var body := _body()
	body.seat(_state(186, 9), true)
	assert_almost_eq(body.veil(), PotFloorBody.VEIL_IDLE, 0.001)
	body.set_dim(1.0)
	_run_out(body)
	assert_almost_eq(body.veil(), PotFloorBody.VEIL_DICE, 0.001)
	body.seat(_state(5000000, 900, 300, 30, 30), true)
	assert_almost_eq(body.veil(), PotFloorBody.VEIL_FULL, 0.001, "übervoll dunkler")

func test_station_coin_has_one_mesh() -> void:
	var coin := StationCoinBody.new()
	add_child_autofree(coin)
	var mesh := (coin.get_node("Coin") as MeshInstance3D).mesh
	assert_same(mesh, StationCoinBody.coin_mesh())
	var box := mesh.get_aabb()
	assert_almost_eq(box.size.x, StationCoinBody.RADIUS * 2.0, 0.15)

