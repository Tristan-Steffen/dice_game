extends GutTest
## Der RINGBUS unter dem Glasboden: Gems füllen den Kanal um das Becken; die gerechnete Lage als reine
## Funktion der Gems je Stückelung, idempotentes seat, harter Weg = Endzustand jeder Fahrt; Einzahlen, Abfluss,
## Verschmelzen und Pulsen.

const HALF := Vector2(7.6, 14.28)

func _body() -> PotFloorBody:
	var body := PotFloorBody.new()
	add_child_autofree(body)
	var skin := ShaderMaterial.new()
	skin.shader = load("res://assets/shaders/display_glass_holes.gdshader")
	body.setup(HALF, skin)
	return body

func _state(pairs: Dictionary) -> Dictionary:
	var gems := Pot.empty_gems()
	for d: int in pairs:
		gems[d] = int(pairs[d])
	return {"gems": gems}

func _run_out(body: PotFloorBody, limit := 8.0) -> void:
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

func test_layout_is_pure_and_keyed_by_denomination() -> void:
	var s := PotFloorBody.normalize(_state({1: 38, 2: 12, 10: 5, 100: 1}))
	var a := PotFloorBody.layout(s, HALF)
	var b := PotFloorBody.layout(s, HALF)
	assert_eq(int(a["total"]), 56)
	for key: String in a["pieces"]:
		assert_true((a["pieces"][key]["xf"] as Transform3D).is_equal_approx(b["pieces"][key]["xf"]), key)
		assert_true(Pot.DENOMS.has(int(a["pieces"][key]["kind"])), key)
		assert_between(int(a["pieces"][key]["cut"]), 0, PotFloorBody.CUTS - 1)

func test_normalize_reads_pot_state_and_drops_unknown_keys() -> void:
	var s := PotFloorBody.normalize(_state({1: 4, 5: 2}))
	assert_eq(int(s[1]), 4)
	assert_eq(int(s[5]), 2)
	assert_false(PotFloorBody.normalize({"money": 2}).has("money"))
	assert_eq(Pot.count_of(PotFloorBody.normalize({"money": 2})), 0)

func test_every_gem_is_one_of_three_cuts_and_sized_by_its_class() -> void:
	var cuts := {}
	for j in 60:
		cuts[int(PotFloorBody.gem_look("1:%d" % j)["cut"])] = true
	assert_eq(cuts.size(), 3, "alle drei Schliffe gemischt")
	var small := float(PotFloorBody.gem_look("1:0")["size"])
	var mid := float(PotFloorBody.gem_look("50:0")["size"])
	var big := float(PotFloorBody.gem_look("1000:0")["size"])
	var prism := float(PotFloorBody.gem_look("5000:0")["size"])
	assert_lt(small, mid)
	assert_lt(mid, big)
	assert_lt(big, prism)
	assert_almost_eq(small, float(PotFloorBody.SIZE_LENGTH[Pot.SIZE_SMALL]), PotFloorBody.SIZE_JITTER * 0.4)

func test_ten_thousand_gems_lay_out_under_the_glass() -> void:
	var s := PotFloorBody.normalize({"gems": Pot.split(40000, _rng())})
	var lay := PotFloorBody.layout(s, HALF)
	assert_gt(int(lay["total"]), 5000)
	assert_lte(float(lay["top"]), -PotFloorBody.GAP, "auch der volle Topf bleibt unter dem Glas")
	assert_true(bool(lay["overfull"]))

func _rng(seed_value := 3) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return rng

func test_seat_is_idempotent() -> void:
	var body := _body()
	var state := _state({1: 38, 2: 12, 5: 5})
	body.seat(state, true)
	var first := body.pieces()
	body.seat(state.duplicate(true))
	assert_false(body.animating(), "derselbe Inhalt weich gesetzt fährt nichts")
	body.seat(state, true)
	assert_true(_same_pieces(first, body.pieces()))

func test_settled_gems_are_baked_not_bodies() -> void:
	var body := _body()
	body.seat(_state({1: 200, 2: 40, 20: 3}), true)
	assert_eq(body.baked_count(), 243)
	assert_false(body.animating(), "ein liegender Haufen kostet kein Bild")

func test_deposit_drops_onto_the_heap() -> void:
	var body := _body()
	body.seat(_state({1: 10}), true)
	body.seat(_state({1: 16, 2: 2, 10: 1}))
	assert_eq(body.shown_count(), 10, "Neues wartet auf den Beleg")
	var time := body.drop({"added": {1: 6, 2: 2, 10: 1}})
	assert_gt(time, 0.0)
	_run_out(body)
	assert_eq(body.shown_count(), 19)
	assert_eq(body.baked_count(), 19)
	for key: String in body.pieces():
		var at := (body.pieces()[key] as Transform3D).origin
		assert_true(PotFloorBody.on_ring(Vector2(at.x, at.z), HALF), key)
		assert_between(at.y, PotFloorBody.RING_Y - 0.01, PotFloorBody.RING_Y + 1.6, key)

func test_a_big_deposit_streams_some_and_grows_the_rest() -> void:
	var body := _body()
	var gems := Pot.split(4000, _rng(8))
	body.seat({"gems": gems})
	body.drop({"added": gems})
	var most := 0
	var t := 0.0
	while body.animating() and t < 10.0:
		body.tick(1.0 / 30.0)
		t += 1.0 / 30.0
		most = maxi(most, body.moving_count())
	assert_lte(most, PotFloorBody.DROP_STREAM_MAX + PotFloorBody.POP_MAX + 8, "nur wenige bewegen sich zugleich")
	assert_false(body.animating())
	assert_eq(body.baked_count(), Pot.count_of(gems))

func test_drops_stagger() -> void:
	var body := _body()
	body.seat(_state({1: 5}), true)
	body.seat(_state({1: 12, 2: 6}))
	var first := body.drop({"added": {1: 7}})
	var second := body.drop({"added": {2: 6}})
	assert_gt(second, first)
	_run_out(body)
	assert_eq(body.shown_count(), 18)

func test_undropped_gems_roll_in_by_themselves() -> void:
	var body := _body()
	body.seat(_state({1: 4}))
	_run_out(body)
	assert_eq(body.shown_count(), 4)

func test_fumble_drains_the_lost_half() -> void:
	var body := _body()
	body.seat(_state({1: 20, 2: 10}), true)
	body.seat(_state({1: 10, 2: 5}))
	body.drain({1: 10, 2: 5})
	var shards := 0
	var t := 0.0
	while body.animating() and t < 4.0:
		body.tick(1.0 / 30.0)
		t += 1.0 / 30.0
		shards = maxi(shards, body.draining_count())
	assert_gt(shards, 0, "die Gems rutschen zum Abfluss")
	assert_eq(body.draining_count(), 0, "und sind fort")
	assert_eq(body.shown_count(), 15)
	assert_eq(body.baked_count(), 15)

func test_a_huge_drain_moves_only_a_few() -> void:
	var body := _body()
	body.seat(_state({1: 3000}), true)
	body.seat(_state({1: 1500}))
	body.drain()
	body.tick(0.3)
	assert_between(body.draining_count(), 1, PotFloorBody.MOVE_MAX)
	_run_out(body)
	assert_eq(body.baked_count(), 1500)

func test_merge_lifts_everything_through_the_open_glass_to_one_point() -> void:
	var body := _body()
	body.seat(_state({1: 30, 5: 4, 10: 1}), true)
	var lying := body.shown_count()
	var fired: Array = []
	body.merged.connect(func() -> void: fired.append(true))
	body.seat(_state({}))
	var time := body.merge()
	assert_almost_eq(time, PotFloorBody.MERGE_END, 0.001)
	assert_eq(body.rising_count(), lying, "jedes Gem steigt")
	var t := 0.0
	while t < PotFloorBody.MERGE_LIFT.y + PotFloorBody.MERGE_STAGGER:
		body.tick(1.0 / 30.0)
		t += 1.0 / 30.0
	var above := 0
	for key: String in body.pieces():
		if (body.pieces()[key] as Transform3D).origin.y > 0.0:
			above += 1
	assert_eq(above, lying, "sie stehen über dem Glas")
	assert_gt(body.glass_gap().size.y, 1.0, "das Glas ist auseinander")
	while t < PotFloorBody.MERGE_GATHER.y - 0.05:
		body.tick(1.0 / 30.0)
		t += 1.0 / 30.0
	var point := PotFloorBody.MERGE_POINT
	for key: String in body.pieces():
		assert_lt((body.pieces()[key] as Transform3D).origin.distance_to(point), 1.0, "%s zieht zur Mitte" % key)
	assert_almost_eq(body.to_local(body.merge_world()).y, point.y, 0.001)
	_run_out(body)
	assert_eq(fired.size(), 1)
	assert_eq(body.rising_count(), 0)
	assert_eq(body.shown_count(), 0, "die Schale ist leer")
	assert_eq(body.glass_gap(), Rect2(), "das Glas ist wieder zu")

func test_a_deal_pulses_the_pot() -> void:
	var body := _body()
	body.seat(_state({1: 12, 2: 4}), true)
	body.pulse()
	var peak := 0.0
	var t := 0.0
	while body.animating() and t < 3.0:
		body.tick(1.0 / 30.0)
		t += 1.0 / 30.0
		peak = maxf(peak, body.glow_of(PotFloorBody.CUT_ROSE))
	assert_gt(peak, 0.5, "die Gems leuchten einmal auf")
	assert_almost_eq(body.glow_of(PotFloorBody.CUT_ROSE), 0.0, 0.001)

func test_settle_hard_ends_every_ceremony() -> void:
	var body := _body()
	body.seat(_state({1: 20, 2: 9, 10: 2}), true)
	body.seat(_state({1: 30, 2: 12, 10: 2}))
	body.drop({})
	body.tick(0.1)
	body.settle_hard()
	assert_false(body.animating())
	assert_true(_same_pieces(body.pieces(), body.target_pieces()))
	body.seat(_state({1: 15, 2: 6, 10: 1}))
	body.drain()
	body.tick(0.3)
	body.settle_hard()
	assert_eq(body.draining_count(), 0)
	assert_true(_same_pieces(body.pieces(), body.target_pieces()))
	body.seat(_state({1: 1}))
	body.merge()
	body.tick(0.5)
	body.settle_hard()
	assert_eq(body.shown_count(), 1)
	assert_eq(body.rising_count(), 0)
	assert_false(body.merging())
	assert_eq(body.glass_gap().size, Vector2.ZERO)

func test_dim_veils_the_gems() -> void:
	var body := _body()
	body.seat(_state({1: 18, 2: 9}), true)
	assert_almost_eq(body.veil(), PotFloorBody.VEIL_IDLE, 0.001)
	body.set_dim(1.0)
	_run_out(body)
	assert_almost_eq(body.veil(), PotFloorBody.VEIL_DICE, 0.001)
	body.seat(_state({1: PotFloorBody.OVERFULL}), true)
	assert_almost_eq(body.veil(), PotFloorBody.VEIL_FULL, 0.001, "übervoll dunkler")

func test_gems_wear_their_colour_below_bloom() -> void:
	for d in Pot.DENOMS:
		var c := PotFloorBody.gem_tint(d)
		assert_lte(maxf(c.r, maxf(c.g, c.b)), 1.0, str(d))
		var want := PotReadoutView.tint(d)
		assert_gt(Vector3(c.r, c.g, c.b).normalized().dot(Vector3(want.r, want.g, want.b).normalized()), 0.99, str(d))
	var sapphire := PotFloorBody.gem_tint(2)
	var gold := PotFloorBody.gem_tint(5)
	var pink := PotFloorBody.gem_tint(10)
	assert_gt(sapphire.b, sapphire.g * 2.0, "saphir ist tiefblau")
	assert_gt(gold.r, gold.b, "gold")
	assert_gt(pink.r, pink.g, "pink")
	assert_eq(PotFloorBody.gem_tint(20), sapphire, "Farbe = Ziffer")

func test_sample_state_is_a_split_value() -> void:
	var s := PotFloorBody.normalize(PotFloorBody.sample_state(600))
	assert_eq(Pot.value_of(s), 600)

func test_the_heap_grows_upward() -> void:
	var few := PotFloorBody.layout(PotFloorBody.normalize(PotFloorBody.sample_state(20)), HALF)
	var many := PotFloorBody.layout(PotFloorBody.normalize(PotFloorBody.sample_state(3000)), HALF)
	assert_gt(float(many["peak"]), float(few["peak"]), "der Haufen wächst nach oben")

func test_every_gem_lies_on_the_ring_and_all_around_it() -> void:
	var open := Vector2(DicePit.OPEN_HALF_X, DicePit.OPEN_HALF_Z)
	var lay := PotFloorBody.layout(PotFloorBody.normalize(PotFloorBody.sample_state(1900)), open)
	var sides := {}
	for key: String in lay["pieces"]:
		var at := (lay["pieces"][key]["lie"] as Transform3D).origin
		assert_true(PotFloorBody.on_ring(Vector2(at.x, at.z), open), key)
		sides[Vector2i(int(at.x > 0.0), int(at.z > 0.0))] = true
	assert_eq(sides.size(), 4, "in jedem Viertel")
	assert_gt(open.x * (PotFloorBody.RING_OUTER.x - PotFloorBody.RING_INNER.x), 2.0, "breit genug für die großen")

func test_gems_ride_the_ring_and_never_cross_the_basin() -> void:
	var body := _body()
	body.seat(_state({1: 40, 20: 4}))
	body.drop({"added": {1: 40, 20: 4}})
	var seen := 0
	var t := 0.0
	while body.animating() and t < 8.0:
		body.tick(1.0 / 30.0)
		t += 1.0 / 30.0
		var pieces := body.pieces()
		for key: String in pieces:
			var xf: Transform3D = pieces[key]
			if xf.basis.get_scale().x < 0.01 or xf.origin.y > PotFloorBody.RING_Y + 1.5:
				continue
			seen += 1
			if not PotFloorBody.on_ring(Vector2(xf.origin.x, xf.origin.z), HALF):
				fail_test("%s verläßt den Kanal bei %s" % [key, xf.origin])
				return
	assert_gt(seen, 100)
	assert_eq(body.baked_count(), 44)

func test_lost_gems_leave_the_ring_through_the_basin() -> void:
	var body := _body()
	body.seat(_state({1: 30}), true)
	body.seat(_state({1: 0}))
	body.drain()
	body.tick(PotFloorBody.DRAIN_TIME * 0.65)
	var inside := 0
	for key: String in body.pieces():
		var at := (body.pieces()[key] as Transform3D).origin
		inside += int(PotFloorBody.rho_of(Vector2(at.x, at.z), HALF * PotFloorBody.RING_INNER) < 1.0)
	assert_gt(inside, 10, "sie sind über die Lippe")

func test_dice_over_the_glass_cast_shadows_that_fade_with_height() -> void:
	var body := _body()
	assert_eq(body.dice_shadows(), 0)
	body.set_dice([body.to_global(Vector3(1.0, 1.0, 2.0)), body.to_global(Vector3(0.0, 40.0, 0.0))] as Array[Vector3])
	assert_eq(body.dice_shadows(), 1, "hoch oben fällt keiner")
	body.set_dice([] as Array[Vector3])
	assert_eq(body.dice_shadows(), 0)

func test_the_bed_sinks_only_for_a_brimming_ring() -> void:
	assert_almost_eq(PotFloorBody.depth_for_peak(0.4), -PotFloorBody.RING_Y, 0.001)
	assert_almost_eq(PotFloorBody.depth_for_peak(99.0), -PotFloorBody.RING_Y + PotFloorBody.SINK_MAX, 0.001)

func test_the_basin_lies_below_the_ring_inside_its_lip() -> void:
	assert_almost_eq(PotFloorBody.RIM, 0.0, 0.05, "Kraftfeld und Rand sind bündig")
	assert_lt(PotFloorBody.BASIN_Y, PotFloorBody.RING_Y - 2.0)
	var lip := PotFloorBody.RING_INNER - PotFloorBody.LIP_WIDE
	assert_lt(PotFloorBody.BASIN_SHARE.x, lip.x)
	assert_lt(PotFloorBody.BASIN_SHARE.y, lip.y)
	assert_gt(DicePit.OPEN_HALF_X * PotFloorBody.BASIN_SHARE.x * 2.0, StampStick.LENGTH, "ein Riegel paßt auch quer hinein")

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

func test_the_shell_is_built_once_and_the_bed_reaches_lip_and_wall() -> void:
	var body := _body()
	for part: String in ["Schale", "Kanalrand", "Kanallippe", "Becken", "Beckenboden", "Abfluss", "Bett"]:
		assert_eq(body.find_children(part, "", true, false).size(), 1, part)
	var bed := (body.find_child("Bett", true, false) as Node3D)
	assert_almost_eq(bed.position.y, PotFloorBody.RING_Y, 0.001)
	assert_almost_eq((body.find_child("Beckenboden", true, false) as MeshInstance3D).mesh.get_aabb().position.y, PotFloorBody.BASIN_Y, 0.001)

func test_deposits_start_at_the_inlet_under_the_field() -> void:
	var body := PotFloorBody.new()
	add_child_autofree(body)
	body.setup(HALF)
	var mouth := body.inlet_point()
	assert_lt(mouth.y, 0.0, "der Einlauf liegt unter dem Glas")
	assert_gt(mouth.y, PotFloorBody.RING_Y + 1.0, "über dem Kanal")
	assert_almost_eq(mouth.x, HALF.x, 0.001, "in der oberen Wand")
	assert_not_null(body.find_child("Einlauf", true, false))
	var field := body.find_child("Kraftfeld", true, false) as MeshInstance3D
	assert_not_null(field)
	assert_true(field.visible)
	assert_eq(body.glass_gap(), Rect2(), "beim Einzahlen bleibt das Glas zu")

func test_the_field_covers_the_whole_shaft_and_no_gold_ring_remains() -> void:
	var body := PotFloorBody.new()
	add_child_autofree(body)
	var frame := Rect2(-Vector2(DicePit.PIT_HALF_X, DicePit.PIT_HALF_Z), Vector2(DicePit.PIT_HALF_X, DicePit.PIT_HALF_Z) * 2.0)
	body.setup(Vector2(DicePit.OPEN_HALF_X, DicePit.OPEN_HALF_Z), null, frame)
	var box := (body.find_child("Kraftfeld", true, false) as MeshInstance3D).mesh.get_aabb()
	assert_almost_eq(box.size.x, frame.size.x, 0.01, "das Feld reicht bis an den Schacht")
	assert_almost_eq(box.size.z, frame.size.y, 0.01)
	assert_gt(box.position.y, PotFloorBody.RIM, "über dem Rahmen")
	assert_lt(box.position.y, 0.0, "unter dem Glas")
	assert_null(body.find_child("Einlage", true, false), "kein Goldring um die Grube")

func test_every_inlet_style_builds_and_launches_into_the_pit() -> void:
	var body := PotFloorBody.new()
	add_child_autofree(body)
	body.setup(HALF)
	for style in PotFloorBody.INLET_NAMES.size():
		body.set_inlet_style(style)
		var inlets := body.find_children("Einlauf", "", false, false)
		assert_eq(inlets.size(), 1, "genau ein Einlauf (%s)" % PotFloorBody.INLET_NAMES[style])
		for lane in PotFloorBody.LANES:
			var launch := body.inlet_launch(lane, lane * 7)
			var at: Vector3 = launch[0]
			assert_lt(PotFloorBody.rho_of(Vector2(at.x, at.z), HALF), 1.0, "startet in der Grube")
			assert_gt(at.y, PotFloorBody.RING_Y, "über dem Kanal")
			assert_lt((launch[1] as Vector3).x, 0.0, "rollt von der oberen Wand weg")

## Verfallene und verwettete Gems glimmen im Ring aus: keine Fahrt durchs Becken.
func test_expired_gems_fade_where_they_lie() -> void:
	var body := _body()
	body.seat(_state({1: 30, 10: 4}), true)
	body.seat(_state({1: 10}))
	var time := body.fade()
	assert_gt(time, 0.0)
	assert_eq(body.fading_count(), 24)
	_run_out(body)
	assert_eq(body.fading_count(), 0, "danach sind sie fort")
	body.seat(_state({}))
	body.fade()
	body.settle_hard()
	assert_eq(body.fading_count(), 0, "hart sofort")
