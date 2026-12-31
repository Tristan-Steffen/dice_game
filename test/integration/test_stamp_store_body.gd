extends GutTest
## Der Körper der SPEICHERBANK: ein Pult mit 5 × 6 Schlitzen samt Fenster, seat() der EINE
## Schreiber (nur der Wechsel baut), der überfahrene Platz fährt seinen Riegel heraus.

const CELL := 72.0
const PX := 37.5

var body: StampStoreBody

func _to_world(px: Vector2) -> Vector3:
	return Vector3(-px.y / PX, 0.0, px.x / PX)

func _slots(hover_index := -1) -> Array:
	var out: Array = []
	for i in StampStoreView.ROWS * StampStoreView.COLS:
		if i < 3:
			out.append({"uid": i + 1, "tint": Color.GREEN, "cells": [Vector2i(0, 0), Vector2i(1, 0)],
				"word": "+%d" % (i + 1), "away": false, "hover": i == hover_index})
		else:
			out.append({"uid": 0})
	return out

func _store() -> Rect2:
	return Rect2(Vector2(100, 200), StampStoreView.size_for(CELL))

func before_each() -> void:
	body = StampStoreBody.new()
	add_child_autofree(body)
	body.setup(_store(), CELL, _to_world)

func test_it_builds_one_slot_per_place_and_not_twice() -> void:
	assert_true(body.built())
	assert_eq(body.slot_count(), StampStoreView.ROWS * StampStoreView.COLS)
	var pult := body.get_node("Pult")
	body.setup(_store(), CELL, _to_world)
	assert_eq(body.get_node("Pult"), pult, "derselbe Grundriß baut nicht neu")

func test_seat_writes_only_changes() -> void:
	body.seat({"slots": _slots()}, true)
	assert_eq(body.window_state(0)["word"], "+1")
	assert_eq(int(body.window_state(5)["uid"]), 0)
	var writes := body.writes()
	body.seat({"slots": _slots()})
	assert_eq(body.writes(), writes, "gleicher Inhalt schreibt nichts")

func test_a_filled_slot_lights_its_rarity() -> void:
	var slots := _slots()
	slots[0]["rarity"] = Pack.rarity_color(Pack.RARITY_EPIC)
	body.seat({"slots": slots}, true)
	var bar := body.get_node("Fenster0_0/Seltenheit") as MeshInstance3D
	assert_eq((bar.material_override as StandardMaterial3D).albedo_color, Pack.rarity_color(Pack.RARITY_EPIC))
	assert_false(body.has_node("Fenster0_5/Seltenheit"), "ein leerer Platz bleibt dunkel")
	var writes := body.writes()
	slots[0]["rarity"] = Pack.rarity_color(Pack.RARITY_RARE)
	body.seat({"slots": slots})
	assert_eq(body.writes(), writes + 1, "eine andere Seltenheit schreibt neu")

func test_the_hovered_slot_peeks_out() -> void:
	body.seat({"slots": _slots(1)}, true)
	assert_almost_eq(body.slot_out(0, 1), StampStoreBody.OUT_PEEK, 0.001)
	assert_almost_eq(body.slot_out(0, 0), StampStoreBody.OUT_REST, 0.001)

func test_a_stored_stick_pokes_out_of_its_maw_above_the_desk() -> void:
	var pose := body.slot_pose(1, 3, StampStoreBody.OUT_REST)
	var stick := StampStick.new()
	add_child_autofree(stick)
	stick.setup(Pack.number_pack())
	stick.global_transform = pose
	var end := stick.end_point()
	assert_gt(end.y, StampStoreBody.TOP, "das freie Ende ragt über das Pult")
	var maw := body.slot_point(1, 3)
	assert_lt(Vector2(end.x - maw.x, end.z - maw.z).length(), StampStick.LENGTH, "nah am Maul")
	var plane := body.clip_plane()
	assert_true(plane.is_point_over(end) == false, "das freie Ende wird nicht abgeschnitten")

## Der Rahmen um den Platz der gewählten Option: gesetzt, versetzt, fort.
func test_the_landing_slot_is_framed() -> void:
	assert_false(body.target_marked())
	body.mark_target(1, 2, Color.GREEN)
	assert_true(body.target_marked())
	var frame := body.get_node("Ziel")
	body.mark_target(1, 2, Color.GREEN)
	assert_eq(body.get_node("Ziel"), frame, "idempotent")
	body.mark_target(-1)
	assert_false(body.target_marked())

func test_only_rows_with_stamps_shine() -> void:
	body.seat({"slots": _slots()}, true)
	assert_true(body.row_lit(0))
	assert_false(body.row_lit(1), "eine leere Reihe tritt zurück")
	body.seat({"slots": _slots(), "awake": true})
	assert_true(body.row_lit(1))

func test_the_window_counts_the_charges() -> void:
	var slots := _slots()
	slots[0]["charges"] = 1
	slots[0]["charges_max"] = 3
	body.seat({"slots": slots}, true)
	var lit := (body.get_node("Fenster0_0/Ladung0") as MeshInstance3D).material_override as StandardMaterial3D
	var spent := (body.get_node("Fenster0_0/Ladung2") as MeshInstance3D).material_override as StandardMaterial3D
	assert_gt(lit.albedo_color.get_luminance(), spent.albedo_color.get_luminance())
	assert_false(body.has_node("Fenster0_1/Ladung0"))
