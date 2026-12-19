extends GutTest
## Der TOPF unter dem Glasboden: eine durchgehend gewölbte Filzschale, EIN gemischter Haufen als reine Funktion der Zahlen,
## idempotentes seat, harter Weg = Endzustand jeder Fahrt; Einzahlen, Zerspringen, Nehmen und Pulsen.

const HALF := Vector2(7.6, 14.28)

func _body() -> PotFloorBody:
	var body := PotFloorBody.new()
	add_child_autofree(body)
	var skin := ShaderMaterial.new()
	skin.shader = load("res://assets/shaders/display_glass_holes.gdshader")
	body.setup(HALF, skin)
	return body

func _state(money: int, energy := 0, goods := 0) -> Dictionary:
	return {"crystals": {"money": money, "energy": energy, "goods": goods}}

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
	var s := PotFloorBody.normalize(_state(38, 12, 5))
	var a := PotFloorBody.layout(s, HALF)
	var b := PotFloorBody.layout(s, HALF)
	assert_eq(a["shown"], b["shown"])
	for key: String in a["pieces"]:
		assert_true((a["pieces"][key]["xf"] as Transform3D).is_equal_approx(b["pieces"][key]["xf"]), key)
	assert_eq(int(a["total"]), 55)

func test_normalize_reads_pot_state_and_aliases() -> void:
	var s := PotFloorBody.normalize({"crystals": {Pot.WARE_MONEY: 4, Pot.WARE_ENERGY: 2, Pot.WARE_GOODS: 3}})
	assert_eq(s, {"money": 4, "energy": 2, "goods": 3})
	assert_eq(PotFloorBody.normalize({"energie": 2, "parts": 1})["goods"], 1, "alte Namen landen auf ihrer Sorte")

func test_the_kinds_intermingle_in_one_pile() -> void:
	var lay := PotFloorBody.layout(PotFloorBody.normalize(_state(30, 30, 30)), HALF)
	var ext := PotFloorBody.pile_half(HALF)
	var spans := {}
	for key: String in lay["pieces"]:
		var p: Dictionary = lay["pieces"][key]
		var at := (p["xf"] as Transform3D).origin
		var rel := Vector2(at.x, at.z) - PotFloorBody.PILE_CENTER
		assert_lte(absf(rel.x), ext.x + 0.01, key)
		assert_lte(absf(rel.y), ext.y + 0.01, key)
		var span: Vector2 = spans.get(p["kind"], Vector2(INF, -INF))
		spans[p["kind"]] = Vector2(minf(span.x, at.z), maxf(span.y, at.z))
	for kind in PotFloorBody.CRYSTAL_KINDS:
		assert_gt((spans[kind] as Vector2).y - (spans[kind] as Vector2).x, ext.y, "%s liegt über den ganzen Haufen verstreut" % kind)

func test_heap_size_grows_with_the_count_but_is_capped() -> void:
	assert_eq(PotFloorBody.shown_for(0), 0)
	assert_eq(PotFloorBody.shown_for(7), 7, "kleine Zahlen einer je Kristall")
	assert_gt(PotFloorBody.shown_for(100), PotFloorBody.shown_for(40))
	assert_eq(PotFloorBody.shown_for(100000), PotFloorBody.KIND_CAP)
	var lay := PotFloorBody.layout(PotFloorBody.normalize(_state(90000, 90000, 90000)), HALF)
	assert_lte(int(lay["shown"]), PotFloorBody.CAP, "kein Körper je Kristall")
	assert_true(bool(lay["overfull"]))

func test_seat_is_idempotent() -> void:
	var body := _body()
	var state := _state(38, 12, 5)
	body.seat(state, true)
	var first := body.pieces()
	body.seat(state.duplicate(true))
	assert_false(body.animating(), "derselbe Inhalt weich gesetzt fährt nichts")
	body.seat(state, true)
	assert_true(_same_pieces(first, body.pieces()))

func test_adding_leaves_the_heap_in_place() -> void:
	var a := PotFloorBody.layout(PotFloorBody.normalize(_state(10, 4, 3)), HALF)
	var b := PotFloorBody.layout(PotFloorBody.normalize(_state(14, 4, 3)), HALF)
	for key: String in a["pieces"]:
		assert_true((a["pieces"][key]["xf"] as Transform3D).is_equal_approx(b["pieces"][key]["xf"]), "%s bleibt liegen" % key)

func test_deposit_drops_onto_its_heap_and_ends_where_hard_starts() -> void:
	var soft := _body()
	var hard := _body()
	soft.seat(_state(10), true)
	soft.seat(_state(16, 9, 2))
	var time := soft.drop({"added": {Pot.WARE_MONEY: 6, Pot.WARE_ENERGY: 9, Pot.WARE_GOODS: 2}, "amount": 17})
	assert_gt(time, 0.0)
	soft.tick(0.1)
	var gap := soft.glass_gap()
	assert_true(gap.grow(0.01).has_point(PotFloorBody.PILE_CENTER), "der Schlitz öffnet über dem Haufen")
	_run_out(soft)
	hard.seat(_state(16, 9, 2), true)
	assert_true(_same_pieces(soft.pieces(), hard.pieces()))

func test_drops_stagger() -> void:
	var body := _body()
	body.seat(_state(5), true)
	body.seat(_state(12, 6))
	var first := body.drop({"added": {"money": 7}})
	var second := body.drop({"added": {"energy": 6}})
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
	body.seat(_state(9, 0, 5), true)
	var fired: Array = []
	body.released.connect(func() -> void: fired.append(true))
	body.seat(_state(1, 0, 5))
	var time := body.take({"money": 4})
	assert_almost_eq(time, PotFloorBody.TAKE_END, 0.001)
	var t := 0.0
	var pieces_seen := 0
	while t < PotFloorBody.TAKE_RELEASE - 0.05:
		body.tick(1.0 / 30.0)
		t += 1.0 / 30.0
		pieces_seen = maxi(pieces_seen, body.piece_count(PotFloorBody.KIND_MONEY))
	var risen := 0
	for key: String in body.pieces():
		if (body.pieces()[key] as Transform3D).origin.y > 0.0:
			risen += 1
	assert_gt(risen, 0, "die umgewandelten Kristalle steigen über das Glas")
	assert_gt(body.glass_gap().size.y, 1.0, "das Glas ist auseinander")
	assert_eq(pieces_seen, 4, "jedes ganze Stück erscheint")
	assert_gt(body.to_local(body.item_world(PotFloorBody.KIND_MONEY)).y, 0.0, "Licht startet über dem Glas")
	_run_out(body)
	assert_eq(fired.size(), 1)
	assert_eq(body.piece_count(PotFloorBody.KIND_MONEY), 0)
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
	body.seat(_state(20, 9, 2), true)
	body.seat(_state(30, 12, 2))
	body.drop({})
	body.tick(0.1)
	body.settle_hard()
	assert_false(body.animating())
	assert_true(_same_pieces(body.pieces(), body.target_pieces()))
	body.seat(_state(15, 6, 1))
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
	for spec: Dictionary in [_state(3), _state(38, 12, 5), _state(90000, 90000, 90000)]:
		var body := _body()
		body.seat(spec, true)
		var lay := PotFloorBody.layout(PotFloorBody.normalize(spec), HALF)
		assert_lte(float(lay["top"]), -PotFloorBody.GAP, "auch der volle Topf bleibt unter dem Glas")
		for key: String in body.pieces():
			assert_lt((body.pieces()[key] as Transform3D).origin.y, 0.0, key)

func test_dim_veils_the_crystals() -> void:
	var body := _body()
	body.seat(_state(18, 9), true)
	assert_almost_eq(body.veil(), PotFloorBody.VEIL_IDLE, 0.001)
	body.set_dim(1.0)
	_run_out(body)
	assert_almost_eq(body.veil(), PotFloorBody.VEIL_DICE, 0.001)
	body.seat(_state(90000, 90000, 90000), true)
	assert_almost_eq(body.veil(), PotFloorBody.VEIL_FULL, 0.001, "übervoll dunkler")

func test_crystals_wear_their_kind_colour_below_bloom() -> void:
	for kind in PotFloorBody.KINDS:
		var c := PotFloorBody.gem_tint(kind)
		assert_lte(maxf(c.r, maxf(c.g, c.b)), 1.0, kind)
		var want := PotReadoutView.tint(kind)
		assert_gt(Vector3(c.r, c.g, c.b).normalized().dot(Vector3(want.r, want.g, want.b).normalized()), 0.99, kind)

func test_sample_state_mixes_all_kinds() -> void:
	var s := PotFloorBody.normalize(PotFloorBody.sample_state(60))
	for kind in PotFloorBody.KINDS:
		assert_gt(int(s[kind]), 0, kind)

func test_the_heap_fills_the_bowl_from_the_bottom() -> void:
	var ext := PotFloorBody.pile_half(HALF)
	var few := PotFloorBody.layout(PotFloorBody.normalize(PotFloorBody.sample_state(15)), HALF)
	var many := PotFloorBody.layout(PotFloorBody.normalize(PotFloorBody.sample_state(60)), HALF)
	var spread := func(lay: Dictionary) -> Vector2:
		var lo := Vector2(INF, INF)
		var hi := -lo
		for key: String in lay["pieces"]:
			var at := (lay["pieces"][key]["xf"] as Transform3D).origin
			lo = Vector2(minf(lo.x, at.x), minf(lo.y, at.z))
			hi = Vector2(maxf(hi.x, at.x), maxf(hi.y, at.z))
		return hi - lo
	var s15: Vector2 = spread.call(few)
	var s60: Vector2 = spread.call(many)
	assert_lt(s15.y, ext.y, "wenige Kristalle sammeln sich am tiefsten Punkt")
	assert_gt(s60.y, s15.y, "mehr Kristalle steigen die Schale hinauf")
	assert_gt(s60.x, s15.x)
	assert_gt(float(many["top"]), float(few["top"]), "der Haufen wächst auch nach oben")

func test_the_bowl_curves_all_the_way_down() -> void:
	assert_almost_eq(PotFloorBody.floor_y(Vector2.ZERO, HALF), -PotFloorBody.BOWL_DEPTH, 0.001, "tiefster Punkt in der Mitte")
	assert_almost_eq(PotFloorBody.floor_y(Vector2(HALF.x, 0.0), HALF), PotFloorBody.RIM, 0.001, "der Rand liegt auf Tischhöhe")
	for dir: Vector2 in [Vector2(1, 0), Vector2(0, 1), Vector2(0.6, 0.8), Vector2(-0.8, 0.6)]:
		var reach := minf(HALF.x / maxf(absf(dir.x), 0.001), HALF.y / maxf(absf(dir.y), 0.001)) * 0.9
		var last := PotFloorBody.floor_y(Vector2.ZERO, HALF)
		for step in range(1, 21):
			var y := PotFloorBody.floor_y(dir * reach * float(step) / 20.0, HALF)
			assert_gt(y, last, "nirgends eben: der Filz steigt von der Mitte bis zum Rand %s" % dir)
			last = y

func test_the_cove_meets_the_glass_where_the_dice_walls_stand() -> void:
	var open := Vector2(DicePit.OPEN_HALF_X, DicePit.OPEN_HALF_Z)
	var share := PotFloorBody.glass_share()
	assert_almost_eq(PotFloorBody.floor_y(Vector2(open.x * share, 0.0), open), 0.0, 0.05)
	assert_almost_eq(open.x * (1.0 - share), DicePit.COVE.x, 0.05, "kein Würfel liegt im Filz")
	assert_almost_eq(open.y * (1.0 - share), DicePit.COVE.y, 0.05)

func test_a_wood_rail_fills_the_frame_around_the_bowl() -> void:
	var body := PotFloorBody.new()
	add_child_autofree(body)
	var open := Vector2(DicePit.OPEN_HALF_X, DicePit.OPEN_HALF_Z)
	var frame := Rect2(-Vector2(DicePit.PIT_HALF_X, DicePit.PIT_HALF_Z), Vector2(DicePit.PIT_HALF_X, DicePit.PIT_HALF_Z) * 2.0)
	body.setup(open, null, frame)
	var rail := body.find_child("Rahmen", true, false) as MeshInstance3D
	assert_not_null(rail)
	var box := rail.mesh.get_aabb()
	assert_almost_eq(box.position.y, PotFloorBody.RIM, 0.001, "flach auf Randhöhe")
	assert_almost_eq(box.size.y, 0.0, 0.001)
	assert_almost_eq(box.end.x, frame.end.x, 0.1, "oben bis an den Schacht: dort liegt die Zählplatte")
	assert_almost_eq(box.size.z, frame.size.y, 0.2)

func test_the_bowl_is_one_mesh() -> void:
	var body := _body()
	var bowl := body.find_child("Schale", true, false) as MeshInstance3D
	assert_not_null(bowl)
	var box := bowl.mesh.get_aabb()
	assert_almost_eq(box.position.y, -PotFloorBody.BOWL_DEPTH, 0.01)
	assert_almost_eq(box.end.y, PotFloorBody.RIM, 0.01)
	assert_null(body.find_child("Platte", true, false), "keine ebene Platte mehr")

func test_deposits_start_at_the_inlet_under_the_field() -> void:
	var body := PotFloorBody.new()
	add_child_autofree(body)
	body.setup(HALF)
	var mouth := body.inlet_point()
	assert_lt(mouth.y, 0.0, "der Einlauf liegt unter dem Glas")
	assert_almost_eq(PotFloorBody.floor_y(Vector2(mouth.x, 0.0), HALF), PotFloorBody.INLET_Y, 0.02, "in der oberen Wand")
	assert_not_null(body.find_child("Einlauf", true, false))
	var field := body.find_child("Kraftfeld", true, false) as MeshInstance3D
	assert_not_null(field)
	assert_true(field.visible)
	assert_eq(body.glass_gap(), Rect2(), "beim Einzahlen bleibt das Glas zu")

