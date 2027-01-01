extends GutTest
## Der Körper EINES LAGERS: eine Grube, darin das gezogene Band, seat() der EINE Schreiber (nur der Wechsel baut), der
## überfahrene Platz fährt seinen Riegel heraus.

const CELL := 72.0
const PX := 37.5
const SHELF := Engraving.CATEGORY_NUMBER

var body: StampStoreBody

func _to_world(px: Vector2) -> Vector3:
	return Vector3(-px.y / PX, 0.0, px.x / PX)

## Drei Stempel auf den ersten Plätzen: (0, 0), (1, 0), (0, 1); first = die erste gezeigte Spalte.
func _slots(hover_index := -1, first := 0, cols := StampStoreView.COLS) -> Array:
	var out: Array = []
	for i in range(first * StampStoreView.ROWS, (first + cols) * StampStoreView.ROWS):
		var at := {"row": i % StampStoreView.ROWS, "col": i / StampStoreView.ROWS}
		if i < 3:
			out.append({"uid": i + 1, "tint": Color.GREEN, "cells": [Vector2i(0, 0), Vector2i(1, 0)],
				"word": "+%d" % (i + 1), "away": false, "hover": i == hover_index}.merged(at))
		else:
			out.append({"uid": 0}.merged(at))
	return out

func _store() -> Rect2:
	return Rect2(Vector2(100, 200), Vector2(700, StampStoreView.depth_for(CELL, SHELF)))

func _inlet() -> Rect2:
	return Rect2(820, 260, 100, 110)

func before_each() -> void:
	body = StampStoreBody.new()
	add_child_autofree(body)
	body.setup(_store(), _inlet(), CELL, SHELF, _to_world)

func _window(i: int) -> Node:
	return body.window_at(i % StampStoreView.ROWS, i / StampStoreView.ROWS)

func test_it_builds_one_slot_per_place_and_not_twice() -> void:
	assert_true(body.built())
	assert_eq(body.slot_count(), StampStoreView.ROWS * (StampStoreView.COLS + 1), "eine Spalte mehr, als man sieht")
	var pult := body.get_node("Pult")
	body.setup(_store(), _inlet(), CELL, SHELF, _to_world)
	assert_eq(body.get_node("Pult"), pult, "derselbe Grundriß baut nicht neu")

## Gezogen rücken Fenster und Riegel gleich weit, geschrieben wird nur, was neu hereinkommt.
func test_sliding_moves_windows_and_sticks_together() -> void:
	body.seat({"slots": _slots()}, 0.0, false, true)
	var writes := body.writes()
	var window := (_window(2) as Node3D).position.z
	var stick := body.slot_pose(0, 1, StampStoreBody.OUT_REST).origin.z
	body.seat({"slots": _slots(-1, 0, StampStoreView.COLS + 1)}, 0.5)
	var step := window - (_window(2) as Node3D).position.z
	assert_gt(step, 0.5)
	assert_almost_eq(stick - body.slot_pose(0, 1, StampStoreBody.OUT_REST).origin.z, step, 0.001)
	assert_eq(body.writes(), writes + StampStoreView.ROWS, "nur die neue Spalte")
	body.seat({"slots": _slots(-1, 1)}, 1.0)
	assert_null(body.window_at(0, 0), "Spalte 0 ist links hinaus")
	assert_eq(body.window_state(0, 1)["word"], "+3", "und Spalte 1 blieb, was sie war")

## Alles auf dem Band liegt unter dem Tisch, sonst stieße es gezogen durch ihn.
func test_the_band_passes_below_the_table() -> void:
	var stick := StampStick.new()
	add_child_autofree(stick)
	stick.setup(Pack.number_pack())
	stick.global_transform = body.slot_pose(0, 0, StampStoreBody.OUT_REST)
	assert_lt(stick.to_global(Vector3(StampStick.LENGTH, StampStick.THICK, 0.0)).y, StampStoreBody.GROOVE)

func test_the_keys_and_the_bar_follow_the_state() -> void:
	var filters := [{"text": "ALLE", "count": 3, "tint": Color.GREEN, "on": true}, {"text": "1", "count": 0, "tint": Color.GREEN, "on": false}]
	body.seat({"slots": _slots(), "filters": filters, "cols": StampStoreView.COLS}, 0.0, false, true)
	var head := body.get_node("Kopf")
	assert_eq(head.find_children("Gewaehlt*", "", true, false).size(), 1)
	assert_false(head.has_node("Griff"), "alles zu sehen: keine Leiste")
	body.seat({"slots": _slots(), "filters": filters, "cols": StampStoreView.COLS * 2}, 0.0)
	assert_true(body.get_node("Kopf").has_node("Griff"))

func test_seat_writes_only_changes() -> void:
	body.seat({"slots": _slots()}, 0.0, false, true)
	assert_eq(body.window_state(0, 0)["word"], "+1")
	assert_eq(int(body.window_state(1, 2)["uid"]), 0)
	var writes := body.writes()
	body.seat({"slots": _slots()})
	assert_eq(body.writes(), writes, "gleicher Inhalt schreibt nichts")

func test_a_filled_slot_lights_its_rarity() -> void:
	var slots := _slots()
	slots[0]["rarity"] = Pack.rarity_color(Pack.RARITY_EPIC)
	body.seat({"slots": slots}, 0.0, false, true)
	var bar := _window(0).get_node("Seltenheit") as MeshInstance3D
	assert_eq((bar.material_override as StandardMaterial3D).albedo_color, Pack.rarity_color(Pack.RARITY_EPIC))
	assert_false(_window(5).has_node("Seltenheit"), "ein leerer Platz bleibt dunkel")
	var writes := body.writes()
	slots[0]["rarity"] = Pack.rarity_color(Pack.RARITY_RARE)
	body.seat({"slots": slots})
	assert_eq(body.writes(), writes + 1, "eine andere Seltenheit schreibt neu")

## Das volle Lager wird dunkel, die Seltenheiten zeichnen darüber.
func test_dimming_spares_the_rarities() -> void:
	var slots := _slots()
	slots[0]["rarity"] = Pack.rarity_color(Pack.RARITY_EPIC)
	body.seat({"slots": slots}, 0.0, true, true)
	assert_true(body.dimmed())
	var bar := (_window(0).get_node("Seltenheit") as MeshInstance3D).material_override as StandardMaterial3D
	assert_gt(bar.render_priority, StampStoreBody.VEIL_PRIORITY)
	var writes := body.writes()
	body.seat({"slots": slots})
	assert_false(body.dimmed())
	assert_eq(body.writes(), writes, "der Schleier schreibt kein Fenster")

func test_the_hovered_slot_peeks_out() -> void:
	body.seat({"slots": _slots(2)}, 0.0, false, true)
	assert_almost_eq(body.slot_out(0, 1), StampStoreBody.OUT_PEEK, 0.001)
	assert_almost_eq(body.slot_out(0, 0), StampStoreBody.OUT_REST, 0.001)

func test_a_stored_stick_pokes_out_above_the_sunken_desk() -> void:
	var stick := StampStick.new()
	add_child_autofree(stick)
	stick.setup(Pack.number_pack())
	stick.global_transform = body.slot_pose(1, 3, StampStoreBody.OUT_REST)
	var end := stick.end_point()
	assert_gt(end.y, StampStoreBody.DESK, "das freie Ende ragt über das Pult")
	assert_false(StampStoreBody.clip_plane().is_point_over(end), "und wird nicht abgeschnitten")
	assert_lt(StampStoreBody.DESK, 0.0, "das Pult liegt unter dem Tisch")
	assert_lt(StampStoreBody.FLOOR, StampStoreBody.DESK - StampStoreBody.POCKET)

## Der Rahmen um den Platz der gewählten Option: gesetzt, versetzt, fort.
func test_the_landing_slot_is_framed() -> void:
	assert_false(body.target_marked())
	var rect := StampStoreView.slot_rect_in(_store(), CELL, SHELF, 1, 2)
	body.mark_target(rect, Color.GREEN)
	assert_true(body.target_marked())
	var frame := body.get_node("Ziel")
	body.mark_target(rect, Color.GREEN)
	assert_eq(body.get_node("Ziel"), frame, "idempotent")
	body.mark_target(Rect2())
	assert_false(body.target_marked())

func test_only_rows_with_stamps_shine() -> void:
	body.seat({"slots": _slots()}, 0.0, false, true)
	assert_true(body.row_lit(0) and body.row_lit(1))
	body.seat({"slots": _slots(-1, 1)}, 1.0)
	assert_true(body.row_lit(0))
	assert_false(body.row_lit(1), "eine leere Reihe tritt zurück")

func test_the_window_counts_the_charges() -> void:
	var slots := _slots()
	slots[0]["charges"] = 1
	slots[0]["charges_max"] = 3
	body.seat({"slots": slots}, 0.0, false, true)
	assert_eq((_window(0).get_node("Ladung") as MultiMeshInstance3D).multimesh.instance_count, 1)
	assert_eq((_window(0).get_node("Verbraucht") as MultiMeshInstance3D).multimesh.instance_count, 2)
	assert_false(_window(1).has_node("Ladung"))

func test_kept_and_fresh_are_marked_on_the_window() -> void:
	var slots := _slots()
	slots[0]["kept"] = true
	slots[1]["fresh"] = true
	body.seat({"slots": slots}, 0.0, false, true)
	assert_true(_window(0).has_node("Behalten"))
	assert_true(_window(1).has_node("Neu"))
	assert_false(_window(1).has_node("Behalten"))
	slots[0]["kept"] = false
	body.seat({"slots": slots})
	assert_false(_window(0).has_node("Behalten"))
