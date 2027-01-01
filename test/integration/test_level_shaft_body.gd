extends GutTest
## Das Rad als Maschine: Blöcke steigen im Wagen, ziehen in den Schacht um, die Wagen rollen weiter, der Deckel schließt; Endzustand zuerst.

const Drive := preload("res://test/stage_drive.gd")

var body: LevelShaftBody

func before_each() -> void:
	body = add_child_autofree(LevelShaftBody.new())
	body.setup(Vector3.ZERO, LevelShaftBody.UNIT)

func _state(banked: Array, levels: int, more := {}) -> Dictionary:
	var out := {"banked": banked, "levels": levels, "need": 10, "goal": 50, "won": false, "turn": float(banked.size()), "lid": false, "dip": false}
	out.merge(more, true)
	return out

func _until_still(limit := 900) -> void:
	for i in limit:
		if not body.animating():
			break
		await wait_physics_frames(1)
	assert_false(body.animating(), "die Fahrt endet")
	await wait_physics_frames(2)

func test_the_first_state_stands_at_once() -> void:
	body.seat(_state([18], 4), true)
	assert_eq([body.number_shown(), body.stones_shown(), body.run_shown(), body.animating()], [18, 22, 22, false])
	assert_true(body.hole_open())
	assert_eq(body._number_label.text, "22", "die Säule nennt den ganzen Lauf")

func test_new_levels_rise_in_the_tray() -> void:
	body.seat(_state([18], 4), true)
	body.seat(_state([18], 7))
	assert_true(body.animating())
	await _until_still()
	assert_eq([body.number_shown(), body.stones_shown(), body.run_shown()], [18, 25, 25], "in den Schacht geht es erst am Ende des Viertels")

func test_a_closed_quarter_moves_into_the_shaft() -> void:
	body.seat(_state([], 18), true)
	assert_eq(body.number_shown(), 0)
	body.seat(_state([18], 0, {"turn": 0.0, "dock": 0}))
	assert_true(body.moving())
	assert_eq(body.run_shown(), 18, "der Umzug ändert den Lauf nicht")
	await _until_still()
	assert_eq([body.number_shown(), body.stones_shown(), body.run_shown()], [18, 18, 18])

## Mit einer vollen Überführung sinkt das Stockwerk, kein Block geht verloren.
func test_level_51_opens_a_new_storey() -> void:
	body.seat(_state([18, 31], 38), true)
	body.seat(_state([18, 31, 38], 0, {"turn": 2.0}))
	await _until_still()
	assert_eq([body.number_shown(), body.stones_shown()], [87, 87])

func test_a_click_jumps_to_the_same_end() -> void:
	body.seat(_state([18], 24), true)
	body.seat(_state([18, 24], 0))
	await wait_physics_frames(20)
	body.settle_hard()
	assert_eq([body.number_shown(), body.stones_shown(), body.animating()], [42, 42, false])

func test_any_other_jump_stands() -> void:
	body.seat(_state([18, 24], 6), true)
	for next: Array in [[[], 0], [[10, 10], 3], [[10], 2]]:
		body.seat(_state(next[0], next[1]))
		assert_false(body.moving())

func test_the_lid_shuts_the_hole_only_when_closed() -> void:
	body.seat(_state([18], 4), true)
	body.seat(_state([18], 4, {"lid": true}))
	assert_true(body.hole_open(), "noch fährt der Deckel")
	await _until_still()
	assert_false(body.hole_open())
	assert_false(body.visible, "unter dem Deckel wird nichts gezeichnet")
	assert_eq(body.number_shown(), 18)
	body.seat(_state([18], 4))
	await _until_still()
	assert_eq([body.hole_open(), body.stones_shown()], [true, 22])

## Im Loch ist keine Anzeige: einen Satz zeigt die Scheibe über den Wagen, am selben Ort.
func test_a_sentence_lies_on_the_plate() -> void:
	var area := Rect2(44.0, 226.0, 962.0, 146.0)
	body.seat(_state([18], 24, {"plate": area}), true)
	assert_true(body._sheet.visible)
	assert_almost_eq((body._sheet_skin.get_shader_parameter("middle") as Vector3).x, body.to_global(Vector3((606.0 - area.get_center().y) * LevelShaftBody.UNIT, 0.0, 0.0)).x, 0.001)
	assert_gt(body._sheet.position.y, body.wagons().tray_pose(1, LevelWagonsBody.R_OUT, 0.0, 1.06).origin.y - 0.3)
	body.seat(_state([18], 24, {"plate": area, "lid": true}), true)
	assert_false(body._sheet.is_visible_in_tree(), "unter dem Deckel steht er auf der Seite")
	body.seat(_state([18], 24), true)
	assert_false(body._sheet.visible)

## Ein Wagen nach dem anderen: der obere sinkt, dann rollen alle, dann steigt der neue; der Ring der Plätze dreht mit.
func test_the_wagons_roll_only_when_none_is_docked() -> void:
	body.seat(_state([18], 4), true)
	var cars := body.wagons()
	assert_eq([cars.lifted(), cars.turn_shown()], [1, 1.0])
	var first := body._landing_of(body._places[0])
	body.seat(_state([18], 4, {"turn": 2.0, "dock": 2}))
	while body.animating():
		if cars._lift.max() > 0.3:
			assert_true(is_equal_approx(cars.turn_shown(), 1.0) or is_equal_approx(cars.turn_shown(), 2.0), "gehoben rollt keiner")
		await wait_physics_frames(1)
	assert_eq([cars.lifted(), cars.turn_shown()], [2, 2.0])
	var after := body._landing_of(body._places[0])
	assert_almost_eq(angle_difference(atan2(first.z, first.x), atan2(after.z, after.x)), -PI * 0.5, 0.05)

## Kein Stein teilt sich einen Platz, keiner liegt außerhalb seines Wagens.
func test_every_seat_fits_into_the_wagon() -> void:
	for need: int in [7, 10, 12, 17, 20, 34]:
		for n: int in [need, need + 9, need + 34]:
			var seen := {}
			for piece in LevelStack.rest(n, need):
				var slot := LevelWagonsBody.slot_of(piece["seat"], need)
				assert_lt(absf(slot[1]) + 0.57 / float(slot[0]), LevelWagonsBody.INNER + 0.01, "Pflicht %d, %s" % [need, piece["seat"]])
				var key := "%.2f %.3f %.2f" % slot
				assert_false(seen.has(key), "Pflicht %d, %d Level: %s doppelt" % [need, n, key])
				seen[key] = true

func test_a_done_wagon_is_shut_and_the_next_waits_open() -> void:
	body.seat(_state([18, 14], 3, {"needs": [10, 10, 10, 12]}), true)
	var cars := body.wagons()
	assert_eq(cars._done, [1.0, 1.0, 0.0, 0.0] as Array[float])
	assert_eq(cars._gold, [0.0, 0.0, 1.0, 0.0] as Array[float])
	assert_eq(cars._wagons.map(func(w: Dictionary) -> String: return (w["big"] as Label3D).text + (w["small"] as Label3D).text), ["18/10", "14/10", "3/10", "0/12"])
	assert_eq(cars._wagons.map(func(w: Dictionary) -> int: return (w["pads"] as MultiMesh).visible_instance_count), [0, 0, 10, 0], "Plätze zeigt nur der laufende")
	assert_eq(cars._wagons.map(func(w: Dictionary) -> bool: return (w["cover"] as Node3D).visible), [true, true, false, true])

func test_the_last_quarter_shows_as_many_seats_as_it_demands() -> void:
	body.seat(_state([7, 7, 7], 3, {"need": 17, "needs": [7, 7, 7, 17]}), true)
	assert_eq((body.wagons()._wagons[3]["pads"] as MultiMesh).visible_instance_count, 17)

func test_a_level_during_the_move_waits_for_its_end() -> void:
	body.seat(_state([], 12), true)
	body.seat(_state([12], 0))
	body.seat(_state([12], 2))
	assert_true(body.moving())
	await _until_still()
	assert_eq([body.number_shown(), body.stones_shown()], [12, 14])

func test_a_huge_run_stays_within_the_built_blocks() -> void:
	body.seat(_state([900, 900, 900], 700), true)
	assert_eq(body.number_shown(), 2700)
	assert_lte(body.stones_shown(), LevelShaftBody.STONES_BUILT)

## Auf der echten Seite: Rad und Körper meinen dieselbe Zeit, und wo ein Blatt liegt, ist der Deckel zu.
func test_the_hub_tells_the_shaft_what_it_shows() -> void:
	var hub: HubView = add_child_autofree(HubView.new())
	hub.size = Vector2(1068, 1252)
	hub.layout()
	var run := GameRun.new_run()
	Drive.skip_to(run, Stage.STAGES_PER_GOAL)
	Drive.begin(run, 600)
	hub.set_stage_state(run.stage_state())
	var before := hub.shaft_state()
	assert_eq([before["lid"], before["plate"], before["banked"], before["goal"], before["dock"]], [false, Rect2(), [], 50, 0])
	body.seat(before, true)
	Drive.win(run, 14)
	hub.set_stage_state(run.stage_state(true))
	body.seat(hub.shaft_state(), true)
	hub.set_stage_state(run.stage_state())
	body.seat(hub.shaft_state())
	assert_true(hub.quarter_turning() and body.moving())
	assert_almost_eq(hub.quarter_time() - QuarterWheelView.CHANGE_TIME, float(body._move["end"]), 0.001)
	hub.settle_quarter()
	hub.home.spot = StageHomeView.SPOT_GOAL
	assert_true((hub.shaft_state()["plate"] as Rect2).has_area(), "ein Satz liegt auf der Scheibe")
	hub.home.spot = ""
	hub.home.wheel.set_open(true)
	assert_true(hub.shaft_state()["lid"], "zuerst der Deckel")
	assert_eq(hub.home.wheel.openness(), 0.0)
	hub.home.wheel.settle_hard()
	assert_false(hub.shaft_state()["lid"])
	hub.settings_button.pressed.emit()
	assert_true(hub.shaft_state()["lid"], "unter dem Menü ist er zu")
	hub.settings_button.pressed.emit()
	hub.set_reroll({"dice": []})
	hub.home.spot = StageHomeView.SPOT_STAKE
	assert_true(hub.shaft_state()["lid"], "unter der Matrix auch")

func test_the_win_moves_the_last_quarter_and_seals() -> void:
	body.seat(_state([18, 31, 38], 43, {"need": 20}), true)
	body.seat(_state([18, 31, 38, 43], 0, {"won": true, "turn": 3.0}))
	await _until_still()
	assert_eq(body.number_shown(), 130)
	assert_eq(body._foot_label.text, LevelShaftBody.WON_WORD)
