extends GutTest
## Der LADESTREIFEN des Vorrats: Schlitten (Lamellen, Fassungen, Sitz-Kacheln) und Fassung (Schienen,
## Brücke, Zähler), die reine Zustands-Rechnung und der SITZENDE Vorrat (die Warteschlange schwebt).

const PALETTE := {
	PoolFeederSled.DA: Color(0.15, 0.35, 0.75),
	PoolFeederSled.NAECHSTER: Color(1.5, 1.24, 0.15),
	PoolFeederSled.GEWAEHLT: Color(1.0, 0.83, 0.1),
	PoolFeederSled.ERSATZ: Color(1.6, 0.18, 0.12),
	PoolFeederSled.LABOR: Color(0.6, 0.4, 0.92),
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
		var lamella := sled.lamella(r)
		for c in 6:
			assert_not_null(lamella.get_node_or_null("Bett%d" % c), "Bett je Sitz")
			assert_not_null(lamella.get_node_or_null("Lichtkante%d" % c), "Lichtkante je Sitz")
			assert_not_null(lamella.get_node_or_null("Kachel%d" % c), "Kachel je Sitz")
		assert_not_null(lamella.get_node_or_null("Kragen"), "ein Kragen-Schwarm je Lamelle")
		assert_eq(lamella.get_node_or_null("Nr0") != null, r < 5, "nur echte Zeilen tragen Nummern")
	assert_true(sled.lamella(4).position.x < sled.lamella(0).position.x, "Zeile 0 liegt an der Mündung (+X)")
	assert_true(sled.lamella(5).position.x < sled.lamella(4).position.x, "die leeren liegen dahinter")

func test_every_seat_carries_its_number() -> void:
	var sled := _sled()
	for i in 30:
		assert_eq(sled.number(i).text, str(i + 1))
		assert_eq(sled.number(i).font, DieFaceDisplay.NUMBER_FONT, "Würfel-Schrift")

func test_seat_is_idempotent_and_colours_each_state() -> void:
	var sled := _sled()
	var states: Array[int] = []
	for i in 30:
		states.append(PoolFeederSled.DA)
	states[0] = PoolFeederSled.NAECHSTER
	states[1] = PoolFeederSled.GEWAEHLT
	states[2] = PoolFeederSled.ERSATZ
	states[3] = PoolFeederSled.LABOR
	states[4] = PoolFeederSled.LEER
	sled.seat(states)
	var writes := sled.writes()
	sled.seat(states.duplicate())
	assert_eq(sled.writes(), writes, "derselbe Stand schreibt nicht")
	for i in 4:
		var want: Color = PALETTE[states[i]]
		assert_eq(_albedo(sled.lit_edge(i)), want, "Lichtkante %d" % i)
		assert_eq(sled.tile_rim(i).material_override, sled.lit_edge(i).material_override, "Kachel wie Kante")
		assert_eq(sled.number(i).modulate, want, "Nummer %d" % i)
		assert_eq(_albedo(sled.bed(i)), want * PoolFeederSled.BED_GLOW, "Lichtgrund %d" % i)
	assert_eq(_albedo(sled.lit_edge(4)), PoolFeederSled.OFF, "leer ist dunkel")
	assert_eq(_albedo(sled.bed(4)), PoolFeederSled.BED_DARK, "das leere Bett ohne Licht")
	assert_true(_albedo(sled.bed(0)).get_luminance() < _albedo(sled.lit_edge(0)).get_luminance(),
		"der Lichtgrund ist schwächer als die Kante")
	assert_eq(sled.lit_edge(5).material_override, sled.lit_edge(6).material_override, "ein Material je Zustand")
	assert_eq(sled.bed(5).material_override, sled.bed(6).material_override)
	sled.set_muted(true)
	assert_eq(_albedo(sled.lit_edge(0)), PoolFeederSled.OFF, "unter dem Raster stumm")
	assert_eq(_albedo(sled.bed(0)), PoolFeederSled.BED_DARK)
	sled.set_muted(false)
	assert_eq(_albedo(sled.lit_edge(0)), PALETTE[PoolFeederSled.NAECHSTER])

func test_a_new_column_count_builds_anew_and_the_same_does_not() -> void:
	var sled := _sled()
	var first := sled.lamella(0)
	sled.build(5, 6)
	assert_eq(sled.lamella(0), first, "gleiches Raster baut nichts")
	sled.build(5, 7)
	assert_ne(sled.lamella(0), first, "neue Spaltenzahl baut neu")
	assert_eq(sled.number(34).text, "35")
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
	var marks := {12: PoolFeederSled.LABOR, 13: PoolFeederSled.GEWAEHLT, 8: PoolFeederSled.ERSATZ}
	var round_state := PoolFeederSled.feeder_state(5, 6, shown, marks, true, 1)
	var seats: Array = round_state["seats"]
	assert_eq(seats[0], PoolFeederSled.LEER, "gezogen")
	assert_eq(seats[7], PoolFeederSled.NAECHSTER, "der erste belegte Träger-Sitz")
	assert_eq(seats[8], PoolFeederSled.ERSATZ)
	assert_eq(seats[12], PoolFeederSled.LABOR)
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
	var labor_over_next := PoolFeederSled.feeder_state(5, 6, shown, {7: PoolFeederSled.LABOR}, true, 0)
	assert_eq((labor_over_next["seats"] as Array)[7], PoolFeederSled.LABOR, "die Markierung schlägt den Nächsten")

func test_the_frame_counts_points_and_lights() -> void:
	var frame := _frame()
	var shown: Array[bool] = []
	for i in 30:
		shown.append(i >= 4 and i < 18)
	var round_state := PoolFeederSled.feeder_state(5, 6, shown, {9: PoolFeederSled.LABOR}, true, 0)
	var cells: Array = round_state["cells"]
	var cols: Array = round_state["cols"]
	frame.seat({"count": 23, "live": true, "next_row": 0, "next_col": 4, "cells": cells, "cols": cols}, true)
	assert_eq(frame.count_shown(), "23")
	assert_true(frame.pointer_shown())
	assert_almost_eq(frame.pointer_z(), frame.col_z(4), 0.001, "der Zeiger steht über der Spalte")
	assert_eq(_albedo(frame.lamp(0, 4)), PALETTE[PoolFeederSled.NAECHSTER])
	assert_eq(_albedo(frame.lamp(0, 0)), PoolFeederSled.OFF, "gezogen ist dunkel")
	assert_eq(_albedo(frame.lamp(1, 3)), PALETTE[PoolFeederSled.LABOR], "der Sitz zeigt seinen Zustand")
	assert_eq(_albedo(frame.lamp(3, 0)), PoolFeederSled.OFF)
	assert_true(frame.lamp(1, 2).position.z < 0.0 and frame.lamp(1, 3).position.z > 0.0, "je Hälfte ihre Schiene")
	assert_true(frame.lamp(1, 0).position.x > frame.lamp(1, 2).position.x, "von oben nach unten = von links nach rechts")
	assert_eq(_albedo(frame.col_lamp(3)), PALETTE[PoolFeederSled.LABOR], "die Spalte zeigt den ranghöchsten")
	assert_eq(_albedo(frame.col_lamp(4)), PALETTE[PoolFeederSled.NAECHSTER])
	var live := _albedo(frame.strip())
	var writes := frame.writes()
	frame.seat({"count": 23, "live": true, "next_row": 0, "next_col": 4, "cells": cells, "cols": cols})
	assert_eq(frame.writes(), writes, "derselbe Stand schreibt nicht")
	frame.seat({"count": 30, "live": false, "next_row": -1, "next_col": -1, "cells": cells, "cols": cols}, true)
	assert_false(frame.pointer_shown(), "im Laden kein Zeiger")
	assert_true(_albedo(frame.strip()).get_luminance() < live.get_luminance(), "die Mündung ist gedimmt")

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

func test_the_tiles_fill_the_gap_between_two_collars() -> void:
	var sled := _sled()
	var lamella := sled.lamella(0)
	var half := 3.0 * PoolFeederSled.PITCH
	for c in 6:
		var tile := lamella.get_node("Kachel%d" % c) as MeshInstance3D
		var box := tile.get_aabb()
		var lo := tile.position.z - box.size.z * 0.5 - PoolFeederSled.TILE_RIM
		var hi := tile.position.z + box.size.z * 0.5 + PoolFeederSled.TILE_RIM
		var z := (float(c) - 2.5) * PoolFeederSled.PITCH
		assert_true(hi < z - PoolFeederSled.COLLAR_OUT, "Kachel %d frei vom eigenen Kragen" % c)
		if c > 0:
			assert_true(lo > z - PoolFeederSled.PITCH + PoolFeederSled.COLLAR_OUT, "und vom Nachbarn")
			assert_gt(box.size.z, 0.6, "sie füllt die Lücke")
		else:
			assert_true(lo > -half + PoolFeederSled.LAMELLA_AIR - 0.0001, "die erste bleibt im Saum")
	assert_gt(sled.number(1).pixel_size * sled.number(1).font_size, 0.8, "einstellig groß")
	assert_gt(sled.number(13).pixel_size * sled.number(13).font_size, 0.6, "zweistellig groß")

func test_the_pool_sits_and_the_queue_floats() -> void:
	var queue := (load("res://scenes/dice_queue_tray.tscn") as PackedScene).instantiate() as DiceTrayView
	var pool := (load("res://scenes/dice_pool_tray.tscn") as PackedScene).instantiate() as DiceTrayView
	add_child_autofree(queue)
	add_child_autofree(pool)
	assert_false(queue.seated, "die Warteschlange schwebt Zahl für Zahl")
	assert_eq(queue.rest_height(), DiceTrayView.FLOAT_HEIGHT)
	assert_eq(queue.slot_base_y[0], DiceTrayView.FLOAT_HEIGHT)
	assert_gt(queue.slot_emitter(0).get_child_count(), 0, "unter ihr steht die Station")
	assert_true(pool.seated, "der Vorrat sitzt")
	assert_almost_eq(pool.seat_floor, PoolFeederSled.SEAT_FLOOR, 0.0001, "auf dem Bett der Fassung")
	var rest := PoolFeederSled.SEAT_FLOOR + DiceTrayView.DIE_SCALE * DieBuilder.HALF_EXTENT
	assert_almost_eq(pool.rest_height(), rest, 0.0001)
	assert_almost_eq(pool.slot_base_y[0], rest, 0.0001)
	assert_almost_eq(pool.slot_home_position(4, true).y, pool.global_position.y + rest, 0.0001)
	assert_true(pool.rest_height() - DiceTrayView.DIE_SCALE * DieBuilder.HALF_EXTENT
		< PoolFeederSled.COLLAR_TOP, "der Fuß steckt im Kragen")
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
