extends GutTest
## Der TOPF unter dem Glasboden: Kristall-Haufen als reine Funktion der Zahlen, idempotentes seat,
## harter Weg = Endzustand jeder Fahrt; Einzahlen, Zerspringen, Nehmen und Pulsen.

const HALF := Vector2(7.6, 14.28)

func _body() -> PotFloorBody:
	var body := PotFloorBody.new()
	add_child_autofree(body)
	var skin := ShaderMaterial.new()
	skin.shader = load("res://assets/shaders/display_glass_holes.gdshader")
	body.setup(HALF, skin)
	return body

func _state(money: int, energy := 0, coin := 0, goods := 0) -> Dictionary:
	return {"crystals": {"money": money, "energy": energy, "coin": coin, "goods": goods}}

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

func test_layout_is_pure_and_keyed_by_kind() -> void:
	var s := PotFloorBody.normalize(_state(38, 12, 21, 5))
	var a := PotFloorBody.layout(s, HALF)
	var b := PotFloorBody.layout(s, HALF)
	assert_eq(a["shown"], b["shown"])
	for key: String in a["pieces"]:
		assert_true((a["pieces"][key]["xf"] as Transform3D).is_equal_approx(b["pieces"][key]["xf"]), key)
	assert_eq(int(a["total"]), 76)
	assert_true((a["pieces"] as Dictionary).has("coin:0"))

func test_normalize_reads_pot_state_and_aliases() -> void:
	var s := PotFloorBody.normalize({"crystals": {Pot.WARE_MONEY: 4, Pot.WARE_ENERGY: 2, Pot.WARE_COIN: 1, Pot.WARE_GOODS: 3}})
	assert_eq(s, {"money": 4, "energy": 2, "coin": 1, "goods": 3})
	assert_eq(PotFloorBody.normalize({"coins": 2, "parts": 1})["coin"], 2, "alte Namen landen auf ihrer Sorte")

func test_every_kind_lies_in_its_own_heap() -> void:
	var lay := PotFloorBody.layout(PotFloorBody.normalize(_state(30, 30, 30, 30)), HALF)
	for kind in PotFloorBody.KINDS:
		var c := PotFloorBody.heap_center(kind, HALF)
		for key: String in lay["pieces"]:
			var p: Dictionary = lay["pieces"][key]
			if p["kind"] != kind:
				continue
			var at := (p["xf"] as Transform3D).origin
			assert_lt(Vector2(at.x, at.z).distance_to(c), PotFloorBody.HEAP_RADIUS + 0.6, key)
	var zs: Array[float] = []
	for kind in PotFloorBody.KINDS:
		zs.append(PotFloorBody.heap_center(kind, HALF).y)
	for i in range(1, zs.size()):
		assert_gt(zs[i] - zs[i - 1], PotFloorBody.HEAP_RADIUS * 2.0, "die Haufen berühren sich nicht")

func test_heap_size_grows_with_the_count_but_is_capped() -> void:
	assert_eq(PotFloorBody.shown_for(0), 0)
	assert_eq(PotFloorBody.shown_for(7), 7, "kleine Zahlen einer je Kristall")
	assert_gt(PotFloorBody.shown_for(100), PotFloorBody.shown_for(40))
	assert_eq(PotFloorBody.shown_for(100000), PotFloorBody.KIND_CAP)
	var lay := PotFloorBody.layout(PotFloorBody.normalize(_state(90000, 90000, 90000, 90000)), HALF)
	assert_lte(int(lay["shown"]), PotFloorBody.CAP, "kein Körper je Kristall")
	assert_true(bool(lay["overfull"]))

func test_seat_is_idempotent() -> void:
	var body := _body()
	var state := _state(38, 12, 21, 5)
	body.seat(state, true)
	var first := body.pieces()
	body.seat(state.duplicate(true))
	assert_false(body.animating(), "derselbe Inhalt weich gesetzt fährt nichts")
	body.seat(state, true)
	assert_true(_same_pieces(first, body.pieces()))

func test_adding_leaves_the_heap_in_place() -> void:
	var a := PotFloorBody.layout(PotFloorBody.normalize(_state(10, 4)), HALF)
	var b := PotFloorBody.layout(PotFloorBody.normalize(_state(14, 9, 3)), HALF)
	for key: String in a["pieces"]:
		assert_true((a["pieces"][key]["xf"] as Transform3D).is_equal_approx(b["pieces"][key]["xf"]), "%s bleibt liegen" % key)

func test_deposit_drops_onto_its_heap_and_ends_where_hard_starts() -> void:
	var soft := _body()
	var hard := _body()
	soft.seat(_state(10), true)
	soft.seat(_state(10, 9))
	var time := soft.drop({"ware": Pot.WARE_ENERGY, "amount": 9})
	assert_gt(time, 0.0)
	var gap := soft.glass_gap()
	soft.tick(0.1)
	gap = soft.glass_gap()
	var center := PotFloorBody.heap_center(PotFloorBody.KIND_ENERGY, HALF)
	assert_true(gap.grow(0.01).has_point(center), "der Schlitz öffnet über dem Energie-Haufen")
	_run_out(soft)
	hard.seat(_state(10, 9), true)
	assert_true(_same_pieces(soft.pieces(), hard.pieces()))
	assert_almost_eq(soft.deck_y(), hard.deck_y(), 0.001)

func test_drops_stagger() -> void:
	var body := _body()
	body.seat(_state(5), true)
	body.seat(_state(12, 6))
	var first := body.drop({"ware": "money", "amount": 7})
	var second := body.drop({"ware": "energy", "amount": 6})
	assert_gt(second, first)
	_run_out(body)
	assert_true(_same_pieces(body.pieces(), body.target_pieces()))

func test_fumble_shatters_the_lost_half() -> void:
	var body := _body()
	body.seat(_state(20, 10), true)
	var before := body.shown_count()
	body.seat(_state(10, 5))
	body.shatter({"money": 10, "energy": 5})
	var shards := 0
	var t := 0.0
	while body.animating() and t < 4.0:
		body.tick(1.0 / 30.0)
		t += 1.0 / 30.0
		shards = maxi(shards, body.shard_count())
	assert_gt(shards, 0, "die Kristalle zerspringen in Splitter")
	assert_eq(body.shard_count(), 0, "Splitter vergehen")
	assert_lt(body.shown_count(), before)
	assert_eq(body.shown_count(), 15)
	assert_true(_same_pieces(body.pieces(), body.target_pieces()))

func test_shatter_at_the_cap_still_shows_a_loss() -> void:
	var body := _body()
	body.seat(_state(80000), true)
	body.seat(_state(40000))
	assert_eq(body.shown_count(), PotFloorBody.KIND_CAP, "am Deckel ändert sich die Stückzahl nicht")
	body.shatter({"money": 40000})
	body.tick(0.3)
	assert_gt(body.shard_count(), 0)
	_run_out(body)
	assert_eq(body.shown_count(), PotFloorBody.KIND_CAP, "die Gesprungenen kehren zurück")

func test_take_lifts_converts_releases_and_leaves_the_rest() -> void:
	var body := _body()
	body.seat(_state(9, 0, 21), true)
	var fired: Array = []
	body.released.connect(func() -> void: fired.append(true))
	body.seat(_state(1, 0, 5))
	var time := body.take({"money": 4, "coin": 1})
	assert_almost_eq(time, PotFloorBody.TAKE_END, 0.001)
	var t := 0.0
	var pieces_seen := 0
	while t < PotFloorBody.TAKE_RELEASE - 0.05:
		body.tick(1.0 / 30.0)
		t += 1.0 / 30.0
		pieces_seen = maxi(pieces_seen, body.piece_count(PotFloorBody.KIND_COIN))
	assert_gt(body.deck_y(), 0.0, "die Platte hebt die Haufen über das Glas")
	assert_gt(body.glass_gap().size.y, 1.0, "das Glas ist auseinander")
	assert_eq(pieces_seen, 1, "aus den Kristallen wird eine Münze")
	assert_gt(body.to_local(body.item_world(PotFloorBody.KIND_COIN)).y, 0.0, "Licht startet über dem Glas")
	_run_out(body)
	assert_eq(fired.size(), 1)
	assert_eq(body.piece_count(PotFloorBody.KIND_COIN), 0)
	assert_eq(body.shown_count(), 6, "der Rest bleibt als Saat liegen")
	assert_true(_same_pieces(body.pieces(), body.target_pieces()))

func test_keep_pulses_the_factor() -> void:
	var body := _body()
	body.seat(_state(12, 4), true)
	body.pulse()
	var peak := 0.0
	var t := 0.0
	while body.animating() and t < 3.0:
		body.tick(1.0 / 30.0)
		t += 1.0 / 30.0
		peak = maxf(peak, body.glow_of(PotFloorBody.KIND_MONEY))
	assert_gt(peak, 0.5, "die Kristalle leuchten einmal auf")
	assert_almost_eq(body.glow_of(PotFloorBody.KIND_MONEY), 0.0, 0.001)

func test_settle_hard_ends_every_ceremony() -> void:
	var body := _body()
	body.seat(_state(20, 9, 3, 2), true)
	body.seat(_state(30, 12, 4, 2))
	body.drop({})
	body.tick(0.1)
	body.settle_hard()
	assert_false(body.animating())
	assert_true(_same_pieces(body.pieces(), body.target_pieces()))
	body.seat(_state(15, 6, 2, 1))
	body.shatter()
	body.tick(0.3)
	body.settle_hard()
	assert_eq(body.shard_count(), 0)
	assert_true(_same_pieces(body.pieces(), body.target_pieces()))
	body.seat(_state(1))
	body.take({"money": 7, "energy": 1})
	body.tick(0.5)
	body.settle_hard()
	assert_eq(body.shown_count(), 1)
	assert_eq(body.glass_gap().size, Vector2.ZERO)
	assert_eq(body.piece_count(PotFloorBody.KIND_MONEY), 0)

func test_top_layer_stays_under_the_glass() -> void:
	for spec: Dictionary in [_state(3), _state(38, 12, 21, 5), _state(90000, 90000, 90000, 90000)]:
		var body := _body()
		body.seat(spec, true)
		var lay := PotFloorBody.layout(PotFloorBody.normalize(spec), HALF)
		if float(lay["depth"]) > PotFloorBody.MIN_DEPTH:
			assert_almost_eq(body.deck_y() + float(lay["top"]), -PotFloorBody.GAP, 0.001)
		else:
			assert_almost_eq(body.deck_y(), -PotFloorBody.MIN_DEPTH, 0.001)
		for key: String in body.pieces():
			assert_lt((body.pieces()[key] as Transform3D).origin.y, 0.0, key)

func test_dim_veils_the_crystals() -> void:
	var body := _body()
	body.seat(_state(18, 9), true)
	assert_almost_eq(body.veil(), PotFloorBody.VEIL_IDLE, 0.001)
	body.set_dim(1.0)
	_run_out(body)
	assert_almost_eq(body.veil(), PotFloorBody.VEIL_DICE, 0.001)
	body.seat(_state(90000, 90000, 90000, 90000), true)
	assert_almost_eq(body.veil(), PotFloorBody.VEIL_FULL, 0.001, "übervoll dunkler")

func test_crystals_wear_their_kind_colour_below_bloom() -> void:
	for kind in PotFloorBody.KINDS:
		var c := PotFloorBody.gem_tint(kind)
		assert_lte(maxf(c.r, maxf(c.g, c.b)), 1.0, kind)
		var want := PotPanelView.tint(kind)
		assert_gt(Vector3(c.r, c.g, c.b).normalized().dot(Vector3(want.r, want.g, want.b).normalized()), 0.99, kind)

func test_station_coin_has_one_mesh() -> void:
	var coin := StationCoinBody.new()
	add_child_autofree(coin)
	var mesh := (coin.get_node("Coin") as MeshInstance3D).mesh
	assert_same(mesh, StationCoinBody.coin_mesh())
	var box := mesh.get_aabb()
	assert_almost_eq(box.size.x, StationCoinBody.RADIUS * 2.0, 0.15)
