extends GutTest
## Der Körper der Prägebank: das Gehäuse mit Brett, Schirm und Tasten, EIN Schreiber, harter Weg.

const POOL := Rect2(2916.4, 1994.8, 585.0, 487.5)
const U := 5.042
const EDGE := 72.0
const PX := 37.5

var body: PressBenchBody
var parts: Dictionary

## Display +x = Welt +Z, Display +y = Welt -X (wie TableScreen.world_to_pixel).
func _to_world(px: Vector2) -> Vector3:
	return Vector3(-px.y / PX, 0.0, px.x / PX)

func before_each() -> void:
	parts = PressBenchView.layout(POOL, U, EDGE)
	body = PressBenchBody.new()
	add_child_autofree(body)
	body.setup(parts, _to_world)

func _state(exists := true, tint: Variant = null) -> Dictionary:
	var bays: Array = []
	for i in 6:
		bays.append({"exists": exists, "number": str(7 + i), "soul_tint": tint, "symbol": "Fe 26",
			"lit": i == 0})
	return {"bays": bays}

func test_builds_six_bays_once() -> void:
	assert_eq(body.bay_count(), 6, "ein Brett zu sechs Spalten")
	var children := body.get_child_count()
	body.setup(parts, _to_world)
	assert_eq(body.get_child_count(), children, "derselbe Grundriß baut nicht neu")
	for i in 6:
		var bay := body.get_node("Brett/Bucht%d" % i)
		for face in 6:
			assert_not_null(bay.get_node_or_null("Feld%d" % face), "Feld %d/%d" % [i, face])

func test_fields_lie_under_the_column_cells() -> void:
	var net: Rect2 = (parts["nets"] as Array)[0]
	var cell := float(parts["cell"])
	for face in 6:
		var px := net.position + (Vector2(0, DieNet.LINE.find(face)) + Vector2.ONE * 0.5) * cell
		var want := _to_world(px)
		var field: MeshInstance3D = body.get_node("Brett/Bucht0/Feld%d" % face)
		assert_almost_eq(field.position.x, want.x, 0.01)
		assert_almost_eq(field.position.z, want.z, 0.01)
		assert_almost_eq(field.global_position.y + (field.mesh as BoxMesh).size.y * 0.5,
			PressBenchBody.BOARD_TOP, 0.001, "Oberkante = Bett auf dem Sockel")

func test_seat_writes_only_changes() -> void:
	body.seat(_state())
	var first := body.writes()
	assert_eq(first, 6 + 1, "Buchten und die Kante der Wanne")
	body.seat(_state())
	assert_eq(body.writes(), first, "derselbe Zustand schreibt nicht")
	assert_eq(body.number_text(2), "9")
	assert_eq(body.stroke_color(0), PressBenchBody.STROKE_PLAIN, "ohne Essenz neutral")

func test_soul_lights_the_socket_and_engraves() -> void:
	body.seat(_state(true, Color(1.0, 0.4, 0.2)))
	assert_ne(body.vial_color(0), PressBenchBody.SOCKET_DARK)
	assert_eq(body.vial_sign(0), "Fe 26")
	assert_eq(body.stroke_color(0), Color(1.0, 0.4, 0.2), "der Strich in der Farbe des Rahmens")
	body.seat(_state(true, null))
	assert_eq(body.vial_color(0), PressBenchBody.SOCKET_DARK, "ohne Essenz dunkel")

func test_empty_bay_goes_dark() -> void:
	body.seat(_state(false, Color.RED))
	assert_eq(body.stroke_color(0), PressBenchBody.STROKE_DARK)
	assert_eq(body.vial_sign(0), "")

func test_settle_hard_rewrites() -> void:
	body.seat(_state())
	var before := body.writes()
	body.settle_hard()
	body.seat(_state())
	assert_eq(body.writes(), before + body.bay_count() + 2, "dazu Kante und Ruf der Tasten")

## Der Würfel-Geist einer Essenz-Stempel färbt die Fassung; nur der Wechsel schreibt.
func test_the_soul_preview_tints_the_socket() -> void:
	body.seat(_state())
	var dark := body.vial_color(2)
	var writes := body.writes()
	body.set_soul_preview(2, Essence.ARGON, false)
	assert_eq(body.writes(), writes + 1)
	assert_ne(body.vial_color(2), dark, "die Fassung trägt die neue Essenz")
	assert_eq(body.vial_sign(2), Essence.symbol_of(Essence.ARGON))
	var hover := body.vial_color(2)
	body.set_soul_preview(2, Essence.ARGON, false)
	assert_eq(body.writes(), writes + 1, "derselbe Stand schreibt nicht")
	body.set_soul_preview(2, Essence.ARGON, true)
	assert_gt(body.vial_color(2).get_luminance(), hover.get_luminance(), "angeheftet heller")
	body.set_soul_preview(2, "", false)
	assert_eq(body.vial_color(2), dark, "fort ist die gebuchte zurück")

## Der Zünd-Moment: die Essenz steht sofort, dann steigt sie in der Ampulle.
func test_ignite_writes_the_soul_first_and_flashes() -> void:
	body.seat(_state())
	body.ignite_soul(1, Essence.ARGON)
	assert_true(body.igniting(1))
	assert_lt(body.vial_fill(1), 0.1, "die Ampulle beginnt leer")
	assert_eq(body.vial_sign(1), Essence.symbol_of(Essence.ARGON), "Endzustand zuerst")
	for i in 60:
		body._process(1.0 / 60.0)
	assert_false(body.igniting(1), "sie ist voll")
	assert_eq(body.vial_fill(1), 1.0)
	assert_eq(body.vial_color(1), Color(StampShapeView.soul_glow(Essence.ARGON) * 0.85, 1.0))
	body.settle_hard()
	assert_true(body.soul_preview(1).is_empty())

func test_the_discharge_key_stands_only_with_the_expansion() -> void:
	assert_eq(body.key_rect("discharge"), Rect2(), "geparkt hat sie keinen Platz")
	ExpansionRig.ENABLED = true
	body.setup(PressBenchView.layout(POOL, U, EDGE), _to_world)
	ExpansionRig.ENABLED = false
	assert_gt(body.key_rect("discharge").size.x, 0.0, "der Platz ist gebaut")
	assert_eq(body.discharge_key_state(), {"shown": false, "on": false}, "ohne Entlader keine Taste")
	body.seat({"bays": [], "discharge_key": {"shown": true, "on": false}})
	assert_eq(body.discharge_key_state(), {"shown": true, "on": false})
	body.seat({"bays": [], "discharge_key": {"shown": true, "on": true}})
	assert_true(bool(body.discharge_key_state()["on"]), "an leuchtet sie violett")

func test_each_pinned_stamp_keeps_its_outline() -> void:
	var cells: Array[Vector2i] = [Vector2i(0, 0), Vector2i(1, 0)]
	var state := _state()
	state["pins"] = [{"cells": cells, "tint": Color.GREEN}, {"cells": [Vector2i(3, 3)], "tint": Color.RED}]
	body.seat(state)
	assert_eq(body.pin_count(), 2)
	assert_eq((body.get_node("Brett/Heftungen/Saum0") as MultiMeshInstance3D).multimesh.instance_count, 6)
	var writes := body.writes()
	body.seat(state)
	assert_eq(body.writes(), writes, "derselbe Stand baut nicht neu")
	state.erase("pins")
	body.seat(state)
	assert_null(body.get_node_or_null("Brett/Heftungen"))

func test_only_the_calling_key_shines() -> void:
	body.seat({"bays": [], "keys": {"press": false, "done": true}})
	assert_eq(body.key_calls(), {"press": false, "done": true})
	body.seat({"bays": [], "keys": {"press": true, "done": false}})
	assert_eq(body.key_calls(), {"press": true, "done": false})

func test_a_printed_block_goes_dull_but_keeps_its_number() -> void:
	body.seat(_state(true, Color.RED))
	assert_false(body.spent())
	var state := _state(true, Color.RED)
	state["spent"] = true
	body.seat(state)
	assert_true(body.spent())
	assert_eq(body.stroke_color(0), PressBenchBody.STROKE_DARK)
	assert_eq(body.number_text(0), "7")
	body.seat(_state(true, Color.RED))
	assert_eq(body.stroke_color(0), Color.RED)

func test_no_row_marks_and_no_gold_fingers() -> void:
	assert_null(body.find_child("Marke0", true, false))
	assert_null(body.find_child("Reihenpads", true, false))
	assert_null(body.find_child("Goldfinger", true, false))
	assert_not_null(body.find_child("Nummer", true, false), "die Nummer bleibt")

func test_the_number_plate_heads_its_column() -> void:
	var plate: Rect2 = (parts["plates"] as Array)[0]
	var socket: Rect2 = (parts["sockets"] as Array)[0]
	var net: Rect2 = (parts["nets"] as Array)[0]
	assert_lt(plate.position.y, socket.position.y, "das Schild am Kopf der Spalte")
	assert_lt(socket.position.y, net.position.y)

func test_the_ghost_lights_its_whole_shape_and_rims_the_outline() -> void:
	var cells: Array[Vector2i] = [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1)]
	var state := _state()
	state["ghost"] = {"cells": cells, "tint": Color(0.2, 0.8, 1.0), "valid": true}
	body.seat(state)
	var fill: MultiMeshInstance3D = body.get_node("Brett/Geist/Flaeche")
	var seam: MultiMeshInstance3D = body.get_node("Brett/Geist/Saum")
	assert_eq(fill.multimesh.instance_count, 3, "je Feld eine Fläche")
	assert_eq(int(seam.get_meta("boxes")), 8, "ein L aus drei Feldern hat acht Außenkanten")
	var writes := body.writes()
	body.seat(state)
	assert_eq(body.writes(), writes, "dieselbe Form baut nicht neu")
	assert_eq(body.ghost_cells(), cells)
	state.erase("ghost")
	body.seat(state)
	assert_null(body.get_node_or_null("Brett/Geist"), "leere Hand, kein Geist")
	assert_eq(body.ghost_cells(), [])
