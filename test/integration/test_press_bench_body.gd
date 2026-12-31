extends GutTest
## Der Körper der Prägebank: Sockel mit dem Brett, Band mit vier Lesern, EIN Schreiber, harter Weg.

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
	parts = PressBenchView.layout(POOL, U, 0.0, EDGE)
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
	assert_eq(first, 6 + body.reader_count(), "Buchten und Leser")
	body.seat(_state())
	assert_eq(body.writes(), first, "derselbe Zustand schreibt nicht")
	assert_eq(body.number_text(2), "9")
	assert_eq(body.seam_color(0), PressBenchBody.SEAM_ON)
	assert_eq(body.seam_color(1), PressBenchBody.SEAM_IDLE)

func test_soul_lights_the_socket_and_engraves() -> void:
	body.seat(_state(true, Color(1.0, 0.4, 0.2)))
	assert_ne(body.vial_color(0), PressBenchBody.SOCKET_DARK)
	assert_eq(body.vial_sign(0), "Fe 26")
	body.seat(_state(true, null))
	assert_eq(body.vial_color(0), PressBenchBody.SOCKET_DARK, "ohne Essenz dunkel")

func test_empty_bay_goes_dark() -> void:
	body.seat(_state(false, Color.RED))
	assert_eq(body.seam_color(0), PressBenchBody.SEAM_EMPTY)
	assert_eq(body.vial_sign(0), "")

## Der Leser, in den der gezeigte Stempel käme, leuchtet im ganzen Fenster.
func test_the_next_reader_lights_its_window() -> void:
	var state := _state()
	body.seat(state)
	state["readers"] = [{"uid": -1, "next": true}]
	body.seat(state)
	assert_ne(body.reader_glass(0), PressBenchBody.WINDOW_COLOR)
	assert_eq(body.reader_lamp(0), PressBenchBody.SEAM_ON)
	state["readers"] = [{"uid": -1}]
	body.seat(state)
	assert_eq(body.reader_glass(0), PressBenchBody.WINDOW_COLOR, "fort, sobald der Zeiger geht")

func test_settle_hard_rewrites() -> void:
	body.seat(_state())
	var before := body.writes()
	body.settle_hard()
	body.seat(_state())
	assert_eq(body.writes(), before + body.bay_count() + body.reader_count() + 2, "dazu ENTLADEN und der Ruf der Tasten")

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

func _reader(uid: int, active := false, word := "+2") -> Dictionary:
	return {"uid": uid, "tint": Color(0.3, 0.9, 0.5), "cells": [Vector2i(0, 0), Vector2i(1, 0)],
		"word": word, "active": active, "pinned": false, "deny": 0.0}

func test_band_builds_four_readers() -> void:
	assert_eq(body.reader_count(), PressBenchView.READERS)
	assert_not_null(body.get_node_or_null("Leser3"))
	assert_null(body.get_node_or_null("Entladen"), "kein eigener Schlitz")
	assert_eq(body.key_rect("mode"), Rect2(), "die Taste ENTLADEN ist fort - entladen wird im Entlader")
	assert_ne(body.key_rect("press"), Rect2(), "PRÄGEN bleibt")
	assert_null(body.get_node_or_null("Tray"), "keine Wanne mehr")
	assert_eq(body.board_top(), PressBenchBody.SOCKEL + PressBenchBody.BED_TOP)
	for k in body.reader_count():
		var window: Rect2 = (parts["windows"] as Array)[k]
		assert_almost_eq(body.reader_mouth(k).z, _to_world(window.get_center()).z, 0.01, "der Mund unter dem Fenster")

func test_a_plugged_stick_rests_in_the_mouth_and_shows_its_stub() -> void:
	var stick := StampStick.new()
	add_child_autofree(stick)
	stick.setup(Pack.number_pack())
	stick.global_transform = body.reader_pose(1)
	var mouth := body.reader_mouth(1)
	var end := stick.end_point()
	assert_almost_eq(mouth.x - end.x, StampStick.STUB, 0.001, "der Stummel schaut STUB heraus")
	assert_almost_eq(end.y, PressBenchBody.SLOT_Y, 0.001, "auf Höhe des Schlitzes")
	assert_lt(body.reader_approach(1).origin.x, stick.global_position.x, "die Anfahrt liegt davor")

func test_seat_writes_the_reader_windows_and_lamps() -> void:
	var dark := body.reader_lamp(0)
	body.seat({"bays": [], "readers": [_reader(7, true), {"uid": -1}, {"uid": -1}, {"uid": -1}]})
	assert_eq(int(body.reader_window(0)["uid"]), 7)
	assert_eq(body.reader_window(0)["word"], "+2")
	assert_gt(body.reader_lamp(0).get_luminance(), dark.get_luminance(), "die Lampe brennt")
	var writes := body.writes()
	body.seat({"bays": [], "readers": [_reader(7, true), {"uid": -1}, {"uid": -1}, {"uid": -1}]})
	assert_eq(body.writes(), writes, "derselbe Stand schreibt nicht")
	body.seat({"bays": [], "readers": [{"uid": -1}, {"uid": -1}, {"uid": -1}, {"uid": -1, "deny": 1.0}]})
	assert_eq(body.reader_lamp(3), Color(PressBenchBody.DENY_COLOR, 1.0), "der Leser blinkt rot")
	body.seat({"bays": [], "readers": [{"uid": -1, "discharge": true}, {"uid": -1}, {"uid": -1}, {"uid": -1}]})
	assert_gt(body.reader_lamp(0).b, body.reader_lamp(0).g, "die Entladung färbt violett")

func test_the_discharge_key_stands_only_with_the_expansion() -> void:
	assert_gt(body.key_rect("discharge").size.x, 0.0, "der Platz ist gebaut")
	assert_eq(body.discharge_key_state(), {"shown": false, "on": false}, "ohne Entlader keine Taste")
	body.seat({"bays": [], "readers": [], "discharge_key": {"shown": true, "on": false}})
	assert_eq(body.discharge_key_state(), {"shown": true, "on": false})
	body.seat({"bays": [], "readers": [], "discharge_key": {"shown": true, "on": true}})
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
	body.seat({"bays": [], "readers": [], "keys": {"press": false, "done": true}})
	assert_eq(body.key_calls(), {"press": false, "done": true})
	body.seat({"bays": [], "readers": [], "keys": {"press": true, "done": false}})
	assert_eq(body.key_calls(), {"press": true, "done": false})

func test_no_row_marks_and_no_gold_fingers() -> void:
	assert_null(body.find_child("Marke0", true, false))
	assert_null(body.find_child("Reihenpads", true, false))
	assert_null(body.find_child("Goldfinger", true, false))
	assert_not_null(body.find_child("Nummer", true, false), "die Nummer bleibt")

func test_no_tally_on_the_band() -> void:
	assert_null(body.find_child("Belegung", true, false))
	assert_false(body.has_method("tally_text"))

func test_the_number_plate_heads_its_column() -> void:
	var plate: Rect2 = (parts["plates"] as Array)[0]
	var socket: Rect2 = (parts["sockets"] as Array)[0]
	var net: Rect2 = (parts["nets"] as Array)[0]
	assert_lt(plate.position.y, socket.position.y, "das Schild am Kopf der Spalte")
	assert_lt(socket.position.y, net.position.y)
	assert_almost_eq(net.end.y, (parts["band"] as Rect2).position.y, 0.01, "unter dem Brett das Band")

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
