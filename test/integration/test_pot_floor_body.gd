extends GutTest
## Der TOPF unter dem Glasboden: ein Filzschacht mit flachem, sinkendem Boden; die gerechnete Lage als reine
## Funktion der Zahlen je Stufe, idempotentes seat, harter Weg = Endzustand jeder Fahrt; Einzahlen, Abfluss,
## Verschmelzen und Pulsen. _body() taktet ohne Physik, die Körper prüft ein eigener Test.

const HALF := Vector2(7.6, 14.28)
const PLAIN := Pot.TIER_PLAIN
const RARE := Pot.TIER_RARE
const JACKPOT := Pot.TIER_JACKPOT

func _body() -> PotFloorBody:
	var body := PotFloorBody.new()
	body.physical = false
	add_child_autofree(body)
	var skin := ShaderMaterial.new()
	skin.shader = load("res://assets/shaders/display_glass_holes.gdshader")
	body.setup(HALF, skin)
	return body

func _state(plain: int, rare := 0, jackpot := 0) -> Dictionary:
	return {"crystals": {PLAIN: plain, RARE: rare, JACKPOT: jackpot}}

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

func test_layout_is_pure_and_keyed_by_tier() -> void:
	var s := PotFloorBody.normalize(_state(38, 12, 5))
	var a := PotFloorBody.layout(s, HALF)
	var b := PotFloorBody.layout(s, HALF)
	assert_eq(a["shown"], b["shown"])
	for key: String in a["pieces"]:
		assert_true((a["pieces"][key]["xf"] as Transform3D).is_equal_approx(b["pieces"][key]["xf"]), key)
		assert_true(PotFloorBody.TIERS.has(String(a["pieces"][key]["kind"])), key)
	assert_eq(int(a["total"]), 55)

func test_normalize_reads_pot_state_and_unknown_names_count_plain() -> void:
	var s := PotFloorBody.normalize({"crystals": {PLAIN: 4, RARE: 2, JACKPOT: 3}})
	assert_eq(s, {PLAIN: 4, RARE: 2, JACKPOT: 3})
	assert_eq(PotFloorBody.normalize({"money": 2, RARE: 1})[PLAIN], 2, "alte Sorten zählen als einfach")

func test_rare_crystals_spread_over_the_heap_and_are_larger() -> void:
	var lay := PotFloorBody.layout(PotFloorBody.normalize(_state(60, 8, 3)), HALF)
	var ext := PotFloorBody.pile_half(HALF)
	var span := Vector2(INF, -INF)
	for key: String in lay["pieces"]:
		var p: Dictionary = lay["pieces"][key]
		var at := (p["xf"] as Transform3D).origin
		var rel := Vector2(at.x, at.z) - PotFloorBody.PILE_CENTER
		assert_lte(absf(rel.x), ext.x + 0.01, key)
		assert_lte(absf(rel.y), ext.y + 0.01, key)
		if p["kind"] == RARE:
			span = Vector2(minf(span.x, at.z), maxf(span.y, at.z))
	assert_gt(span.y - span.x, ext.y * 0.5, "die seltenen liegen über den Haufen verstreut")
	var plain_size := (lay["pieces"]["%s:0" % PLAIN]["xf"] as Transform3D).basis.get_scale().x
	var jackpot_size := (lay["pieces"]["%s:0" % JACKPOT]["xf"] as Transform3D).basis.get_scale().x
	assert_gt(jackpot_size, plain_size, "ein Hauptgewinn ist größer")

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

func test_adding_in_the_usual_ratio_leaves_the_heap_in_place() -> void:
	var a := PotFloorBody.layout(PotFloorBody.normalize(_state(40, 4, 1)), HALF)
	var b := PotFloorBody.layout(PotFloorBody.normalize(_state(44, 4, 1)), HALF)
	for key: String in a["pieces"]:
		assert_true((a["pieces"][key]["xf"] as Transform3D).is_equal_approx(b["pieces"][key]["xf"]), "%s bleibt liegen" % key)

func test_deposit_drops_onto_its_heap_and_ends_where_hard_starts() -> void:
	var soft := _body()
	var hard := _body()
	soft.seat(_state(10), true)
	soft.seat(_state(16, 2, 1))
	var time := soft.drop({"added": {PLAIN: 6, RARE: 2, JACKPOT: 1}, "amount": 9})
	assert_gt(time, 0.0)
	_run_out(soft)
	hard.seat(_state(16, 2, 1), true)
	assert_true(_same_pieces(soft.pieces(), hard.pieces()))

func test_drops_stagger() -> void:
	var body := _body()
	body.seat(_state(5), true)
	body.seat(_state(12, 6))
	var first := body.drop({"added": {PLAIN: 7}})
	var second := body.drop({"added": {RARE: 6}})
	assert_gt(second, first)
	_run_out(body)
	assert_true(_same_pieces(body.pieces(), body.target_pieces()))

func test_fumble_drains_the_lost_half() -> void:
	var body := _body()
	body.seat(_state(20, 10), true)
	var before := body.shown_count()
	body.seat(_state(10, 5))
	body.drain({PLAIN: 10, RARE: 5})
	var shards := 0
	var t := 0.0
	while body.animating() and t < 4.0:
		body.tick(1.0 / 30.0)
		t += 1.0 / 30.0
		shards = maxi(shards, body.draining_count())
	assert_gt(shards, 0, "die Kristalle rutschen zum Abfluss")
	assert_eq(body.draining_count(), 0, "und sind fort")
	assert_lt(body.shown_count(), before)
	assert_eq(body.shown_count(), 15)
	assert_true(_same_pieces(body.pieces(), body.target_pieces()))

func test_a_drain_at_the_cap_still_shows_a_loss() -> void:
	var body := _body()
	body.seat(_state(80000), true)
	body.seat(_state(40000))
	assert_eq(body.shown_count(), PotFloorBody.KIND_CAP, "am Deckel ändert sich die Stückzahl nicht")
	body.drain({PLAIN: 40000})
	body.tick(0.3)
	assert_gt(body.draining_count(), 0)
	_run_out(body)
	assert_eq(body.shown_count(), PotFloorBody.KIND_CAP, "die Abgeflossenen kehren zurück")

func test_merge_lifts_everything_through_the_open_glass_to_one_point() -> void:
	var body := _body()
	body.seat(_state(30, 4, 1), true)
	var lying := body.shown_count()
	var fired: Array = []
	body.merged.connect(func() -> void: fired.append(true))
	body.seat(_state(0))
	var time := body.merge()
	assert_almost_eq(time, PotFloorBody.MERGE_END, 0.001)
	assert_eq(body.rising_count(), lying, "jeder Kristall steigt")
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

func test_keep_pulses_the_factor() -> void:
	var body := _body()
	body.seat(_state(12, 4), true)
	body.pulse()
	var peak := 0.0
	var t := 0.0
	while body.animating() and t < 3.0:
		body.tick(1.0 / 30.0)
		t += 1.0 / 30.0
		peak = maxf(peak, body.glow_of(PLAIN))
	assert_gt(peak, 0.5, "die Kristalle leuchten einmal auf")
	assert_almost_eq(body.glow_of(PLAIN), 0.0, 0.001)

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
	body.drain()
	body.tick(0.3)
	body.settle_hard()
	assert_eq(body.draining_count(), 0)
	assert_true(_same_pieces(body.pieces(), body.target_pieces()))
	body.seat(_state(1))
	body.merge()
	body.tick(0.5)
	body.settle_hard()
	assert_eq(body.shown_count(), 1)
	assert_eq(body.rising_count(), 0)
	assert_false(body.merging())
	assert_eq(body.glass_gap().size, Vector2.ZERO)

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

func test_crystals_wear_their_tier_colour_below_bloom() -> void:
	for tier in PotFloorBody.TIERS:
		var c := PotFloorBody.gem_tint(tier)
		assert_lte(maxf(c.r, maxf(c.g, c.b)), 1.0, tier)
		var want := PotReadoutView.tint(tier)
		assert_gt(Vector3(c.r, c.g, c.b).normalized().dot(Vector3(want.r, want.g, want.b).normalized()), 0.99, tier)
	var gold := PotFloorBody.gem_tint(RARE)
	var pink := PotFloorBody.gem_tint(JACKPOT)
	assert_gt(gold.r, gold.b, "selten ist gold")
	assert_gt(pink.r, pink.g, "Hauptgewinn ist pink")
	assert_gt(pink.b, pink.g)

func test_sample_state_mixes_all_tiers() -> void:
	var s := PotFloorBody.normalize(PotFloorBody.sample_state(60))
	for tier in PotFloorBody.TIERS:
		assert_gt(int(s[tier]), 0, tier)

func test_the_heap_lies_on_the_flat_floor_and_grows_upward() -> void:
	var few := PotFloorBody.layout(PotFloorBody.normalize(PotFloorBody.sample_state(8)), HALF)
	var many := PotFloorBody.layout(PotFloorBody.normalize(PotFloorBody.sample_state(120)), HALF)
	for key: String in few["pieces"]:
		var at := (few["pieces"][key]["xf"] as Transform3D).origin
		assert_lt(PotFloorBody.rho_of(Vector2(at.x, at.z), HALF), PotFloorBody.FLAT_RHO, "%s liegt auf dem Boden" % key)
		assert_lt(at.y, -PotFloorBody.BOWL_DEPTH + 1.6, key)
	assert_gt(float(many["top"]) + float(many["depth"]), float(few["top"]) + float(few["depth"]), "der Haufen wächst nach oben")

func test_the_pit_has_steep_walls_and_a_wide_flat_floor() -> void:
	assert_almost_eq(PotFloorBody.floor_y(Vector2.ZERO, HALF), -PotFloorBody.BOWL_DEPTH, 0.001)
	assert_almost_eq(PotFloorBody.floor_y(Vector2(HALF.x, 0.0), HALF), PotFloorBody.RIM, 0.001, "der Rand liegt bündig am Glas")
	assert_almost_eq(PotFloorBody.RIM, 0.0, 0.05, "Kraftfeld und Rand sind bündig")
	assert_gt(PotFloorBody.FLAT_RHO, 0.5, "mehr als die halbe Breite ist Boden")
	for dir: Vector2 in [Vector2(1, 0), Vector2(0, 1), Vector2(0.6, 0.8)]:
		var reach := 1.0 / PotFloorBody.rho_of(dir, HALF)
		assert_almost_eq(PotFloorBody.floor_y(dir * reach * (PotFloorBody.FLAT_RHO - 0.02), HALF), -PotFloorBody.BOWL_DEPTH, 0.001, "eben bis zur Wand %s" % dir)
		var last := -PotFloorBody.BOWL_DEPTH
		for step in range(1, 11):
			var rho := lerpf(PotFloorBody.FLAT_RHO, 1.0, float(step) / 10.0)
			var y := PotFloorBody.floor_y(dir * reach * rho, HALF)
			assert_gt(y, last, "die Wand steigt bis zum Rand %s" % dir)
			last = y
		assert_lt(PotFloorBody.floor_y(dir * reach * 0.95, HALF), -PotFloorBody.BOWL_DEPTH * 0.3, "steil: kurz vor dem Rand noch tief")

func test_the_floor_sinks_when_the_heap_outgrows_the_pit() -> void:
	assert_almost_eq(PotFloorBody.depth_for(10, HALF), PotFloorBody.BOWL_DEPTH, 0.001, "mit wenigen steht der Boden")
	var full := PotFloorBody.depth_for(PotFloorBody.CAP, HALF)
	assert_gt(full, PotFloorBody.BOWL_DEPTH, "übervoll sinkt er")
	assert_lte(full, PotFloorBody.BOWL_DEPTH + PotFloorBody.SINK_MAX)
	var body := _body()
	body.seat(_state(90000, 90000, 90000), true)
	assert_almost_eq(body.floor_depth(), full, 0.001, "hart steht er sofort unten")
	var floor := body.find_child("Boden", true, false) as Node3D
	assert_almost_eq(floor.position.y, -full, 0.001)
	body.seat(_state(4))
	assert_true(body.animating())
	_run_out(body, 12.0)
	assert_almost_eq(body.floor_depth(), PotFloorBody.BOWL_DEPTH, 0.001, "leer steigt er wieder")

func test_crystals_fall_as_real_bodies_and_come_to_rest_in_the_pit() -> void:
	var body := PotFloorBody.new()
	add_child_autofree(body)
	body.setup(HALF)
	body.seat(_state(3), true)
	assert_eq(body.body_count(), 3, "auch hart gelegte Kristalle sind Körper")
	body.seat(_state(9, 1))
	body.drop({"added": {PLAIN: 6, RARE: 1}})
	await wait_physics_frames(30)
	assert_gt(body.body_count(), 3, "die Einzahlung rollt als Körper aus dem Einlauf")
	var waited := 0
	while body.animating() and waited < 600:
		await wait_physics_frames(10)
		waited += 10
	assert_false(body.animating(), "der Haufen kommt zur Ruhe")
	assert_eq(body.shown_count(), 10)
	for key: String in body.pieces():
		var at := (body.pieces()[key] as Transform3D).origin
		assert_lt(at.y, -PotFloorBody.BOWL_DEPTH + 3.0, "%s liegt am Boden" % key)
		assert_gt(at.y, -PotFloorBody.BOWL_DEPTH, "%s liegt auf dem Boden, nicht darunter" % key)
		assert_lt(PotFloorBody.rho_of(Vector2(at.x, at.z), HALF), 1.0, key)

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
	assert_almost_eq(box.position.y, -PotFloorBody.BOWL_DEPTH - PotFloorBody.SINK_MAX, 0.01, "der Schacht reicht unter den Boden")
	assert_almost_eq(box.end.y, PotFloorBody.RIM, 0.01)
	assert_not_null(body.find_child("Abfluss", true, false), "der Abfluss sitzt im Boden")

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
	body.physical = false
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
			assert_gt(at.y, PotFloorBody.floor_y(Vector2(at.x, at.z), HALF), "über dem Filz")
			assert_lt((launch[1] as Vector3).x, 0.0, "rollt von der oberen Wand weg")
