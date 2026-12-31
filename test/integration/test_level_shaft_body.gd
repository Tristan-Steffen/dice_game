extends GutTest
## Der Level-Schacht: Blöcke steigen im Fach, ziehen in den Schacht um, der Deckel schließt das Loch; Endzustand zuerst.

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
	assert_eq([body.number_shown(), body.stones_shown(), body.animating()], [18, 22, false])
	assert_true(body.hole_open())

func test_new_levels_rise_in_the_tray() -> void:
	body.seat(_state([18], 4), true)
	body.seat(_state([18], 7))
	assert_true(body.animating())
	await _until_still()
	assert_eq([body.number_shown(), body.stones_shown()], [18, 25], "der Schacht zählt erst am Ende des Viertels")

func test_a_closed_quarter_moves_into_the_shaft() -> void:
	body.seat(_state([], 18), true)
	assert_eq(body.number_shown(), 0)
	body.seat(_state([18], 0, {"turn": 0.0}))
	assert_true(body.moving())
	await _until_still()
	assert_eq([body.number_shown(), body.stones_shown()], [18, 18])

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

func test_the_tray_dips_below_a_sentence() -> void:
	body.seat(_state([18], 24), true)
	var all := body.stones_shown()
	body.seat(_state([18], 24, {"dip": true}))
	await _until_still()
	assert_eq(body.stones_shown(), 18, "nur der Schacht bleibt")
	assert_true(body.hole_open())
	body.seat(_state([18], 24))
	await _until_still()
	assert_eq(body.stones_shown(), all)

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
	assert_eq([before["lid"], before["dip"], before["banked"], before["goal"]], [false, false, [], 50])
	body.seat(before, true)
	Drive.win(run, 14)
	hub.set_stage_state(run.stage_state(true))
	body.seat(hub.shaft_state(), true)
	hub.set_stage_state(run.stage_state())
	body.seat(hub.shaft_state())
	assert_true(hub.quarter_turning() and body.moving())
	assert_almost_eq(hub.quarter_time() - QuarterWheelView.QUARTER_TURN, float(body._move["end"]), 0.001)
	hub.settle_quarter()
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
