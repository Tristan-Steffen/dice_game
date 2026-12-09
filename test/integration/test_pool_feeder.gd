extends GutTest
## Der LADESTREIFEN des Vorrats: Schlitten (Lamellen, Kontaktleisten) und Fassung (Rahmen,
## Reihen-Lampen, Pfeile, Zähler), die reine Zustands-Rechnung und der SITZENDE Vorrat (die Warteschlange schwebt).

const PALETTE := {
	PoolFeederSled.DA: Color(0.15, 0.35, 0.75),
	PoolFeederSled.NAECHSTER: Color(1.5, 1.24, 0.15),
	PoolFeederSled.GEWAEHLT: Color(1.0, 0.83, 0.1),
	PoolFeederSled.ERSATZ: Color(1.6, 0.18, 0.12),
}

func _sled(rows := 5, columns := 6) -> PoolFeederSled:
	var sled := PoolFeederSled.new()
	add_child_autofree(sled)
	sled.set_palette(PALETTE)
	sled.build(rows, columns)
	return sled

func _frame(rows := 5, columns := 6) -> PoolFeederFrame:
	var frame := PoolFeederFrame.new()
	add_child_autofree(frame)
	frame.set_palette(PALETTE)
	frame.setup(Vector2(rows, columns) * DiceTrayView.SPACING.x * 0.5, rows, columns)
	return frame

func _albedo(node: GeometryInstance3D) -> Color:
	return (node.material_override as StandardMaterial3D).albedo_color

func test_one_lamella_per_row_and_as_many_empty_ones_behind() -> void:
	var sled := _sled()
	assert_eq(sled.lamella_count(), 10, "fünf Zeilen, fünf leere dahinter")
	for r in 10:
		var lamella := sled.lamella(r).get_node("Sitze")
		for c in 6:
			assert_not_null(lamella.get_node_or_null("Bett%d" % c), "Bett je Sitz")
			assert_null(lamella.get_node_or_null("Kachel%d" % c), "keine Kachel")
			assert_eq(lamella.get_node_or_null("Kontakt%d_0" % c) != null, r < 5, "Kontakte nur an echten Sitzen")
		assert_not_null(lamella.get_node_or_null("Wand"), "ein Wand-Schwarm je Lamelle")
		assert_not_null(lamella.get_node_or_null("Goldrand"))
		assert_null(lamella.get_node_or_null("Nr0"), "keine Nummern")
	assert_true(sled.lamella(4).position.x < sled.lamella(0).position.x, "Zeile 0 liegt an der Mündung (+X)")
	assert_true(sled.lamella(5).position.x < sled.lamella(4).position.x, "die leeren liegen dahinter")

func test_the_contacts_reach_a_resting_die_and_let_go() -> void:
	var sled := _sled()
	var half := PoolFeederSled.DIE_HALF
	var z := sled.bed(0).position.z
	for side in 4:
		var open := sled.contact(0, side)
		var back := Vector2(open.position.x, open.position.z - z).length()
		assert_almost_eq(back, PoolFeederSled.PIN_TRAVEL, 0.0001, "offen stecken die Federn zurück")
		assert_lt(PoolFeederSled.PIN_TO + back, PoolFeederSled.WALL_OUT, "aber nie durch die Wand hinaus")
	assert_false(sled.gap_light(0).visible, "offen leuchtet der Spalt nicht")
	var held: Array[bool] = []
	for i in 30:
		held.append(i == 0)
	var moves: Array = []
	sled.latch_moved.connect(func(seat: int, shut: bool) -> void: moves.append([seat, shut]))
	sled.seat([PoolFeederSled.DA])
	sled.set_held(held, true)
	assert_eq(moves, [], "hart schnappt nichts hörbar")
	assert_true(sled.held(0))
	assert_eq(sled.grip(0), 1.0)
	assert_eq(sled.grip(1), 0.0, "der leere Sitz bleibt offen")
	for side in 4:
		var shut := sled.contact(0, side)
		assert_almost_eq(Vector2(shut.position.x, shut.position.z - z).length(), 0.0, 0.0001)
		assert_gt(PoolFeederSled.TIP_FROM, half, "die Spitze schneidet den Würfel nicht")
		assert_lt(PoolFeederSled.TIP_FROM, half + 0.02, "sie liegt an")
		assert_eq(_albedo(sled.tips(0, side)), PALETTE[PoolFeederSled.DA], "zu leuchten die Spitzen")
	assert_true(sled.gap_light(0).visible, "und der Spalt")
	assert_eq(_albedo(sled.gap_light(0)), PALETTE[PoolFeederSled.DA])
	held[0] = false
	sled.set_held(held)
	assert_false(sled.held(0), "Endzustand zuerst")
	assert_eq(moves, [[0, false]], "das Aufschnappen meldet sich einmal")
	await wait_seconds(PoolFeederSled.PIN_TIME + 0.1)
	assert_almost_eq(sled.grip(0), 0.0, 0.0001, "die Federn fahren zurück")
	assert_false(sled.gap_light(0).visible)

func test_seat_is_idempotent_and_colours_each_state() -> void:
	var sled := _sled()
	var states: Array[int] = []
	for i in 30:
		states.append(PoolFeederSled.DA)
	states[0] = PoolFeederSled.NAECHSTER
	states[1] = PoolFeederSled.GEWAEHLT
	states[2] = PoolFeederSled.ERSATZ
	states[3] = PoolFeederSled.ERSATZ
	states[4] = PoolFeederSled.LEER
	sled.seat(states)
	var writes := sled.writes()
	sled.seat(states.duplicate())
	assert_eq(sled.writes(), writes, "derselbe Stand schreibt nicht")
	for i in 4:
		var want: Color = PALETTE[states[i]]
		assert_eq(_albedo(sled.led(i)), want, "LEDs %d" % i)
		assert_eq(_albedo(sled.bed(i)), want * PoolFeederSled.BED_GLOW, "Lichtgrund %d" % i)
	assert_eq(_albedo(sled.led(4)), PoolFeederSled.OFF, "leer ist dunkel")
	assert_eq(_albedo(sled.bed(4)), PoolFeederSled.BED_DARK, "das leere Bett ohne Licht")
	assert_true(_albedo(sled.bed(0)).get_luminance() < _albedo(sled.led(0)).get_luminance(),
		"der Lichtgrund ist schwächer als die LEDs")
	assert_eq(sled.led(5).material_override, sled.led(6).material_override, "ein Material je Zustand")
	assert_eq(sled.bed(5).material_override, sled.bed(6).material_override)
	sled.set_muted(true)
	assert_eq(_albedo(sled.led(0)), PoolFeederSled.OFF, "unter dem Raster stumm")
	assert_eq(_albedo(sled.bed(0)), PoolFeederSled.BED_DARK)
	sled.set_muted(false)
	assert_eq(_albedo(sled.led(0)), PALETTE[PoolFeederSled.NAECHSTER])

func test_a_new_column_count_builds_anew_and_the_same_does_not() -> void:
	var sled := _sled()
	var first := sled.lamella(0)
	sled.build(5, 6)
	assert_eq(sled.lamella(0), first, "gleiches Raster baut nichts")
	sled.build(5, 7)
	assert_ne(sled.lamella(0), first, "neue Spaltenzahl baut neu")
	assert_not_null(sled.contact(34, 3))
	assert_eq(sled.key(), "5x7")

func test_travel_hides_gone_rows_and_shows_empty_lamellae() -> void:
	assert_false(PoolFeederSled.lamella_shown(5, 5, 0.0, -1.0), "ohne Vorrücken keine leere Lamelle")
	assert_true(PoolFeederSled.lamella_shown(0, 5, 0.0, -1.0))
	assert_false(PoolFeederSled.lamella_shown(0, 5, 1.0, -1.0), "Zeile 0 ist über die Mündung")
	assert_true(PoolFeederSled.lamella_shown(5, 5, 1.0, -1.0), "die erste leere rückt nach")
	assert_false(PoolFeederSled.lamella_shown(6, 5, 1.0, -1.0))
	assert_false(PoolFeederSled.lamella_shown(5, 5, 0.2, 1.0), "sie ragte durch den kurzen Hohlraum")
	assert_true(PoolFeederSled.lamella_shown(5, 5, 0.8, 1.0))

func test_the_state_rule_without_scene_root() -> void:
	var shown: Array = []
	for i in 30:
		shown.append(i >= 7)
	var marks := {12: PoolFeederSled.ERSATZ, 13: PoolFeederSled.GEWAEHLT, 8: PoolFeederSled.ERSATZ}
	var round_state := PoolFeederSled.feeder_state(5, 6, shown, marks, true, 1)
	var seats: Array = round_state["seats"]
	assert_eq(seats[0], PoolFeederSled.LEER, "gezogen")
	assert_eq(seats[7], PoolFeederSled.NAECHSTER, "der erste belegte Träger-Sitz")
	assert_eq(seats[8], PoolFeederSled.ERSATZ)
	assert_eq(seats[12], PoolFeederSled.ERSATZ)
	assert_eq(seats[13], PoolFeederSled.GEWAEHLT)
	assert_eq(seats[20], PoolFeederSled.DA)
	assert_eq(round_state["count"], 23, "gezählt wird, was einen Würfel zeigt")
	assert_eq(round_state["next_col"], 1)
	assert_eq(round_state["next_row"], 0, "um den Vorschub versetzt")
	var lamps: Array = round_state["lamps"]
	assert_eq(lamps[0], PoolFeederSled.NAECHSTER)
	assert_eq(lamps[3], PoolFeederSled.DA)
	assert_eq(lamps[4], PoolFeederSled.LEER, "hinter dem Träger ist nichts")
	var shop := PoolFeederSled.feeder_state(5, 6, shown, {}, false, 0)
	assert_eq(shop["next_seat"], -1, "im Laden gibt es keinen Nächsten")
	assert_eq(shop["next_row"], -1)
	assert_eq((shop["seats"] as Array)[7], PoolFeederSled.DA)
	var mark_over_next := PoolFeederSled.feeder_state(5, 6, shown, {7: PoolFeederSled.GEWAEHLT}, true, 0)
	assert_eq((mark_over_next["seats"] as Array)[7], PoolFeederSled.GEWAEHLT, "die Markierung schlägt den Nächsten")

func test_the_frame_counts_points_and_lights() -> void:
	var frame := _frame()
	var shown: Array[bool] = []
	for i in 30:
		shown.append(i >= 4 and i < 18)
	var round_state := PoolFeederSled.feeder_state(5, 6, shown, {9: PoolFeederSled.GEWAEHLT}, true, 0)
	var state := {"count": 23, "live": true, "next_col": round_state["next_col"], "lamps": round_state["lamps"]}
	frame.seat(state, true)
	assert_eq(frame.count_shown(), "23")
	assert_eq(frame.lit_arrow(), 4, "der Pfeil der nächsten Spalte leuchtet")
	assert_eq((frame.arrow_material(4) as StandardMaterial3D).albedo_color, PALETTE[PoolFeederSled.NAECHSTER])
	assert_ne(frame.arrow_material(3), frame.arrow_material(4))
	assert_almost_eq(frame.arrow(4).position.z, frame.col_z(4), 0.001, "über seiner Spalte")
	var shifted := state.duplicate()
	shifted["col_shift"] = -3.08
	frame.seat(shifted, true)
	assert_almost_eq(frame.arrow(4).position.z, frame.col_z(4) - 3.08, 0.001, "die Pfeile folgen den Sitzen")
	frame.seat(state, true)
	var live := _albedo(frame.bar())
	var writes := frame.writes()
	frame.seat(state.duplicate())
	assert_eq(frame.writes(), writes, "derselbe Stand schreibt nicht")
	frame.seat({"count": 30, "live": false, "next_col": -1, "lamps": round_state["lamps"]}, true)
	assert_eq(frame.lit_arrow(), -1, "im Laden kein Pfeil")
	assert_true(_albedo(frame.bar()).get_luminance() < live.get_luminance(), "die Lichtleiste ist gedimmt")

func test_nothing_of_the_frame_stands_in_the_hole() -> void:
	var frame := _frame()
	var hole := AABB(Vector3(-frame.half.x, -1.0, -frame.half.y), Vector3(frame.half.x * 2.0, 2.0, frame.half.y * 2.0))
	var foot := PoolFeederFrame.footprint(frame.half)
	for box: AABB in _boxes(frame):
		assert_false(hole.grow(-0.001).intersects(box), "nichts im Loch")
		assert_true(box.position.x >= foot.position.x - 0.001 and box.end.x <= foot.end.x + 0.001
			and box.position.z >= foot.position.y - 0.001 and box.end.z <= foot.end.y + 0.001,
			"alles im gemeldeten Grundriß")

func test_no_two_parts_share_a_face() -> void:
	for host: Node3D in [_sled(), _frame()]:
		var items := _items(host)
		var fights: Array[String] = []
		for i in items.size():
			for j in range(i + 1, items.size()):
				if items[i][2] == items[j][2]:
					continue
				if _share_face(items[i][1], items[j][1]):
					fights.append("%s/%s" % [items[i][0], items[j][0]])
		assert_eq(fights, [] as Array[String], host.name)

func test_the_walls_leave_air_between_the_seats() -> void:
	assert_gt(PoolFeederSled.PITCH - PoolFeederSled.WALL_OUT * 2.0, 0.2, "Luft zwischen zwei Wänden")
	assert_lt(PoolFeederSled.WALL_OUT, PoolFeederSled.LAMELLA_DEPTH * 0.5 - PoolFeederSled.LIP_WIDTH - 0.01,
		"die Wand bleibt vor der Lippe")
	assert_lt(PoolFeederSled.WALL_OUT, PoolFeederSled.PITCH * 0.5 - PoolFeederSled.LAMELLA_AIR, "und auf der Lamelle")

func test_the_pool_sits_on_its_bed() -> void:
	var pool := (load("res://scenes/dice_pool_tray.tscn") as PackedScene).instantiate() as DiceTrayView
	add_child_autofree(pool)
	assert_almost_eq(pool.seat_floor, PoolFeederSled.SEAT_FLOOR, 0.0001, "auf dem Bett der Fassung")
	var rest := PoolFeederSled.SEAT_FLOOR + DiceTrayView.DIE_SCALE * DieBuilder.HALF_EXTENT
	assert_almost_eq(pool.rest_height(), rest, 0.0001)
	assert_almost_eq(pool.slot_base_y[0], rest, 0.0001)
	assert_almost_eq(pool.slot_home_position(4, true).y, pool.global_position.y + rest, 0.0001)
	assert_true(pool.rest_height() - DiceTrayView.DIE_SCALE * DieBuilder.HALF_EXTENT
		< PoolFeederSled.WALL_TOP, "der Fuß steckt in der Wand")
	var emitter := pool.slot_emitter(0)
	assert_not_null(emitter, "fragbar bleibt er")
	assert_eq(emitter.get_child_count(), 0, "aber ohne Körper")
	assert_false(emitter.visible)
	emitter.ripple()
	emitter.set_tint(Color.RED)
	pool.fill([DieDefinition.standard(), DieDefinition.standard()] as Array[DieDefinition])
	assert_false(emitter.visible, "auch belegt kein Emitter")
	assert_false(pool.slot_face_displays[0].pool_allowed, "keine Lichtlache durch die Lamelle")
	pool.set_slot_lift(1, 0.5)
	for k in 3:
		await wait_frames(4)
		assert_almost_eq(pool.slot_roots[0].position.y, rest, 0.0001, "kein Wippen")
	assert_almost_eq(pool.slot_roots[0].rotation.y, DiceTrayView.YAW_REST, 0.0001, "kein Gieren")
	assert_almost_eq(pool.slot_roots[1].position.y, rest + 0.5, 0.0001, "gehoben vom Sitz")

# --- Helfer -------------------------------------------------------------------------------

## [Name, AABB, Material] je Fläche, auch je Instanz eines Schwarms (in Host-Koordinaten).
func _items(host: Node3D) -> Array:
	var out: Array = []
	var inverse := host.global_transform.affine_inverse()
	for mesh: MeshInstance3D in host.find_children("*", "MeshInstance3D", true, false):
		if mesh.is_visible_in_tree():
			out.append([mesh.name, inverse * mesh.global_transform * mesh.get_aabb(), mesh.material_override])
	for swarm: MultiMeshInstance3D in host.find_children("*", "MultiMeshInstance3D", true, false):
		var boxes: Array = swarm.get_meta("boxes", [])
		for k in boxes.size():
			out.append(["%s#%d" % [swarm.name, k],
				inverse * swarm.global_transform * (boxes[k] as Transform3D) * swarm.multimesh.mesh.get_aabb(),
				swarm.material_override])
	return out

func _boxes(host: Node3D) -> Array[AABB]:
	var out: Array[AABB] = []
	for item in _items(host):
		out.append(item[1])
	return out

func _share_face(a: AABB, b: AABB) -> bool:
	for axis in 3:
		for side in 2:
			var fa: float = a.end[axis] if side == 1 else a.position[axis]
			var fb: float = b.end[axis] if side == 1 else b.position[axis]
			if absf(fa - fb) > 0.0005:
				continue
			var overlap := true
			for other in 3:
				if other == axis:
					continue
				if minf(a.end[other], b.end[other]) - maxf(a.position[other], b.position[other]) <= 0.0005:
					overlap = false
			if overlap:
				return true
	return false

func test_the_frame_names_the_row_under_a_point() -> void:
	var frame := _frame()
	for r in 5:
		assert_eq(frame.row_at(Vector3(frame.row_x(r), 0.0, 0.0)), r, "die Reihe unter dem Punkt")
	assert_eq(frame.row_at(Vector3(frame.row_x(0) + PoolFeederFrame.PITCH, 0.0, 0.0)), -1, "über der ersten Reihe")
	assert_eq(frame.row_at(Vector3(0.0, 0.0, frame.half.y + PoolFeederFrame.SIDE + 0.1)), -1, "neben der Fassung")

func test_the_number_plate_is_the_grip_of_its_block() -> void:
	var sled := _sled()
	var left := sled.lamella(0).get_node("Schild") as Node3D
	for r in 5:
		var x := sled.lamella(r).position.x
		assert_eq(sled.label_row_at(Vector3(x, 0.0, left.position.z)), r, "das Schild greift seinen Block")
		assert_eq(sled.label_row_at(Vector3(x, 0.0, DiceTrayView.block_column_z(2, 6))), -1,
			"über den Würfeln greift nichts")

func test_the_plate_changes_sides_and_the_seats_follow() -> void:
	var sled := _sled()
	var plate := sled.lamella(0).get_node("Schild") as Node3D
	var left_z := plate.position.z
	assert_lt(left_z, 0.0, "das Schild steht links")
	sled.set_label_side(true, true)
	assert_almost_eq(plate.position.z, -left_z, 0.0001, "und dann rechts")
	assert_almost_eq(sled.seat_shift(), -2.0 * DiceTrayView.BLOCK_SHIFT, 0.0001, "die Sitze rücken nach links")
	assert_almost_eq(DiceTrayView.block_column_z(0, 6) + sled.seat_shift(),
		-DiceTrayView.block_column_z(5, 6), 0.0001, "die Sitze stehen gespiegelt")
	var x := sled.lamella(1).position.x
	assert_eq(sled.label_row_at(Vector3(x, 0.0, -left_z)), 1, "rechts greift es ebenso")
	assert_eq(sled.label_row_at(Vector3(x, 0.0, left_z)), -1, "links ist nichts mehr")
	for s in [0.1, 0.5, 0.9]:
		var pose := PoolFeederSled.side_pose(s)
		assert_lt(float(pose["scale"]), 1.0, "im Wechsel ist das Schild fort oder klein, %.1f" % s)
	assert_eq(float(PoolFeederSled.side_pose(0.5)["scale"]), 0.0, "die Sitze gleiten ohne Schild")

func test_the_pool_dice_follow_the_block_shift() -> void:
	var pool := (load("res://scenes/dice_pool_tray.tscn") as PackedScene).instantiate() as DiceTrayView
	add_child_autofree(pool)
	var z := pool.slot_offset(3).z
	pool.block_shift = -3.08
	assert_almost_eq(pool.slot_offset(3).z, z - 3.08, 0.0001)
	assert_almost_eq(pool.field_offset(3).z, pool.field_offset(3).z, 0.0001, "der Grundriß bleibt")

func test_a_grabbed_tray_rides_over_its_target() -> void:
	var sled := _sled()
	sled.carry(1, 3, true)
	assert_eq(sled.carried_row(), 1)
	var pose := sled.row_pose(1)
	assert_almost_eq(pose.y, PoolFeederSled.CARRY_HEIGHT, 0.0001, "die Schale steht oben")
	assert_almost_eq(sled.lamella(1).position.x, sled.lamella(3).position.x, 0.0001, "über Reihe 4")
	assert_eq(sled.row_pose(0), Vector2.ZERO, "die anderen liegen")
	sled.carry(-1, -1, true)
	assert_eq(sled.row_pose(1), Vector2.ZERO)
	assert_false(sled.rows_moved())

func test_the_carried_tray_clears_every_seated_row() -> void:
	var dice_top := PoolFeederSled.SEAT_FLOOR + PoolFeederSled.DIE_HALF * 2.0
	assert_gt(PoolFeederSled.CARRY_HEIGHT + PoolFeederSled.PLATE_BOTTOM, dice_top + 0.1)
	assert_gt(PoolFeederSled.OVER_HEIGHT + PoolFeederSled.PLATE_BOTTOM,
		PoolFeederSled.CARRY_HEIGHT + dice_top + 0.1, "und über die verdrängte")

func test_the_swap_never_crosses_two_trays() -> void:
	# Gegriffen war Reihe 0, sie schwebt über Reihe 3; a = 0 bekommt den Inhalt von 3.
	var pitch := PoolFeederSled.PITCH
	var start_a := Vector2(-3.0 * pitch, 0.0)
	var start_b := Vector2(0.0, PoolFeederSled.CARRY_HEIGHT)
	var dice_top := PoolFeederSled.SEAT_FLOOR + PoolFeederSled.DIE_HALF * 2.0
	var t := 0.0
	while t <= PoolFeederSled.SWAP_TIME + 0.001:
		var poses := PoolFeederSled.swap_poses(t, start_a, start_b)
		var a_x: float = poses[0].x
		var b_x: float = poses[1].x - 3.0 * pitch
		if absf(a_x - b_x) < PoolFeederSled.LAMELLA_DEPTH:
			var low: Vector2 = poses[0] if poses[0].y <= poses[1].y else poses[1]
			var high: Vector2 = poses[1] if low == poses[0] else poses[0]
			assert_gt(high.y + PoolFeederSled.PLATE_BOTTOM, low.y + dice_top, "t %.2f" % t)
		# Quer fährt nur, wer über allen sitzenden Reihen steht.
		for k in 2:
			var p: Vector2 = poses[k]
			var rest := 0.0 if k == 0 else -3.0 * pitch
			var off := fposmod(p.x - rest + pitch * 0.5, pitch) - pitch * 0.5
			if absf(off) > 0.2 and absf(p.x - (0.0 if k == 0 else 0.0)) > 0.01:
				assert_gt(p.y + PoolFeederSled.PLATE_BOTTOM, dice_top, "quer nur oben, t %.2f" % t)
		t += 0.01
	var end := PoolFeederSled.swap_poses(PoolFeederSled.SWAP_TIME, start_a, start_b)
	assert_eq(end[0], Vector2.ZERO, "beide sitzen am Ende")
	assert_eq(end[1], Vector2.ZERO)

func test_a_hard_swap_seats_both_trays() -> void:
	var sled := _sled()
	sled.carry(0, 2, true)
	sled.swap_rows(0, 2, true)
	assert_eq(sled.carried_row(), -1)
	assert_eq(sled.row_pose(0), Vector2.ZERO)
	assert_eq(sled.row_pose(2), Vector2.ZERO)
	assert_false(sled.swapping())

func test_each_block_is_a_tray_lit_in_its_row_state() -> void:
	var sled := _sled()
	for r in 10:
		assert_not_null(sled.lamella(r).get_node_or_null("Kasten"), "Kastenwand je Schale")
		assert_eq(sled.row_state(r), PoolFeederSled.LEER, "ohne Meldung dunkel")
	assert_lt(PoolFeederSled.LAMELLA_DEPTH, PoolFeederSled.PITCH - 0.15, "ein Kanal trennt die Schalen")
	var writes := sled.writes()
	sled.set_row_states([PoolFeederSled.NAECHSTER, PoolFeederSled.DA, PoolFeederSled.DA, PoolFeederSled.LEER,
		PoolFeederSled.DA], 0)
	assert_eq(sled.row_state(0), PoolFeederSled.NAECHSTER)
	assert_eq(sled.row_state(3), PoolFeederSled.LEER)
	assert_eq(_albedo(sled.edge(0)), sled.edge_color(PoolFeederSled.NAECHSTER), "die Kante trägt den Block")
	assert_eq(_albedo(sled.row_floor(1)), sled.floor_color(PoolFeederSled.DA), "der Boden ebenso")
	assert_eq(sled.writes(), writes, "die Sitze schreibt das nicht")
	sled.set_row_states([PoolFeederSled.DA], 2)
	assert_eq(sled.row_state(2), PoolFeederSled.DA, "die Fassungs-Reihe zählt um shift versetzt")
	assert_eq(sled.row_state(0), PoolFeederSled.LEER)
	sled.set_muted(true)
	assert_eq(_albedo(sled.edge(2)), sled.edge_color(PoolFeederSled.LEER), "unter dem Raster dunkel")

func test_the_dice_sit_close_in_their_cassette_and_the_footprint_stays() -> void:
	var pool := (load("res://scenes/dice_pool_tray.tscn") as PackedScene).instantiate() as DiceTrayView
	add_child_autofree(pool)
	assert_true(pool.blocked, "der Vorrat steht in Blöcken")
	for i in pool.slot_roots.size():
		assert_almost_eq(pool.slot_offset(i).x, pool.field_offset(i).x, 0.0001, "Reihen bleiben")
	assert_almost_eq(pool.slot_offset(1).z - pool.slot_offset(0).z, DiceTrayView.BLOCK_PITCH, 0.0001, "dicht")
	assert_almost_eq(pool.field_offset(1).z - pool.field_offset(0).z, DiceTrayView.SPACING.y, 0.0001,
		"der Grundriß bleibt das Raster")
	var sled := _sled()
	var lamella := sled.lamella(0)
	var inner := (float(6) * PoolFeederSled.PITCH - PoolFeederSled.LAMELLA_AIR * 2.0) * 0.5 \
		- PoolFeederSled.BOX_INSET - PoolFeederSled.LIP_WIDTH
	var last := DiceTrayView.block_column_z(5, 6) + PoolFeederSled.WALL_OUT
	assert_lt(last, inner, "der letzte Sitz bleibt in der Kassette")
	assert_gt(DiceTrayView.BLOCK_PITCH - PoolFeederSled.WALL_OUT * 2.0, 0.05,
		"Luft zwischen zwei Sitzen")
	var schild := lamella.get_node("Schild") as Node3D
	var steg := schild.get_node("Steg") as MeshInstance3D
	var steg_z := schild.position.z + steg.position.z
	assert_lt(steg_z, DiceTrayView.block_column_z(0, 6) - PoolFeederSled.WALL_OUT, "Steg vor dem ersten Sitz")
	assert_lt(schild.position.z, steg_z, "das Schild links davon")
	assert_eq(sled.label(0).text, "1", "die Nummer nennt den Block")
	assert_eq(sled.label(7).text, "", "leere Kassetten tragen keine")
