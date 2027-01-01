extends GutTest
## Der PLATZ-BLOCK: vier Viertel, je Viertel ein Platz, in dem der ganze Riegel liegt, seat() der EINE Schreiber.

const POOL := Rect2(2916.4, 1994.8, 664.2, 551.2)
const U := 5.042
const EDGE := 72.0
const PX := 37.5

var body: StampBlockBody
var view: PressBenchView

func _to_world(px: Vector2) -> Vector3:
	return Vector3(-px.y / PX, 0.0, px.x / PX)

func before_each() -> void:
	var run := GameRun.new_run()
	view = PressBenchView.new()
	add_child_autofree(view)
	view.place(POOL, U, EDGE)
	view.set_run(run)
	body = StampBlockBody.new()
	add_child_autofree(body)
	body.setup(PressBenchView.layout(POOL, U, EDGE), _to_world)

func _state(armed := false, all := false) -> Dictionary:
	var slots: Array = []
	for k in PressBenchView.READERS:
		slots.append(view.reader_state(k))
	return {"slots": slots, "armed": armed, "all": all}

func test_it_writes_only_changes() -> void:
	body.seat(_state())
	var writes := body.writes()
	assert_eq(writes, PressBenchView.READERS + 1, "vier Viertel und der Riegel")
	body.seat(_state())
	assert_eq(body.writes(), writes)
	body.seat(_state(false, true))
	assert_eq(body.writes(), writes + 1, "nur der Riegel")

func test_a_chosen_stamp_lies_whole_in_its_slot() -> void:
	for k in PressBenchView.READERS:
		var pose := body.slot_pose(k)
		assert_almost_eq(pose.basis.y.y, 1.0, 0.001, "flach, der Deckel oben")
		for corner: Vector2 in [Vector2(0.0, -0.5), Vector2(0.0, 0.5), Vector2(1.0, -0.5), Vector2(1.0, 0.5)]:
			var at := pose * Vector3(corner.x * StampStick.LENGTH, 0.0, corner.y * StampStick.WIDTH)
			assert_true(view.seat_rect(k).has_point(Vector2(at.z, -at.x) * PX), "Ecke %s in Platz %d" % [corner, k])
		assert_gt(pose.origin.y, StampStoreBody.GROOVE)
		assert_lt(pose.origin.y + StampStick.THICK, StampBlockBody.TOP, "im Viertel versenkt")

func test_plugging_runs_one_light_and_settles_hard() -> void:
	var state := _state()
	body.seat(state)
	var idle := body.seam_color(0)
	state["slots"][0] = (state["slots"][0] as Dictionary).merged({"uid": 7, "tint": Color.GREEN, "cells": [Vector2i.ZERO], "word": "+2"}, true)
	body.seat(state)
	assert_eq(body.lights(), 1)
	assert_eq(body.shown(0), 7)
	assert_gt(body.seam_color(0).get_luminance(), idle.get_luminance(), "belegt leuchtet der Saum voll")
	body.settle_hard()
	assert_eq(body.lights(), 0)

func test_arming_lights_the_lines() -> void:
	body.seat(_state())
	var idle := body.line_color(0)
	body.seat(_state(true))
	assert_gt(body.line_color(0).get_luminance(), idle.get_luminance())
