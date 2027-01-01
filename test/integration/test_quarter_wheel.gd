extends GutTest
## Das Rad der Viertel: drehen, öffnen, eine Etappe wählen, zurück; Endzustand zuerst.

const Drive := preload("res://test/stage_drive.gd")
const TOP := Vector2(525.0, 200.0)

var hub: HubView
var wheel: QuarterWheelView
var run: GameRun

## Etappe 5 läuft: 14 Level im ersten Viertel, 4 im zweiten.
func before_each() -> void:
	hub = add_child_autofree(HubView.new())
	hub.size = Vector2(1068, 1252)
	hub.layout()
	wheel = hub.home.wheel
	run = GameRun.new_run()
	for levels: int in [3, 4, 7, 3]:
		Drive.win(run, levels)
		run.take_pot()
	Drive.begin(run, 600)
	Drive.fill_center(run, 1)
	hub.set_stage_state(run.stage_state())
	await wait_frames(2)

func _settle() -> void:
	await wait_seconds(QuarterWheelView.LID_TIME + QuarterWheelView.GLIDE + 0.1)

func _tap(at: Vector2) -> void:
	assert_true(wheel.press(at, at))
	wheel.release()
	await _settle()

func _drag(points: Array) -> void:
	assert_true(wheel.press(points[0], points[0]))
	for i in range(1, points.size()):
		for step in 6:
			var at: Vector2 = (points[i - 1] as Vector2).lerp(points[i], float(step + 1) / 6.0)
			wheel.drag(at, at)
	wheel.release()
	await _settle()

func _stand() -> Array:
	return [wheel.shown_quarter(), wheel.is_open(), int(wheel.shown_stage()["number"])]

func test_it_starts_shut_on_the_current_quarter() -> void:
	assert_eq(_stand(), [1, false, 5])
	assert_eq(wheel.shown_stage()["levels"], 1)

func test_a_click_opens_it_and_the_ring_shuts_it() -> void:
	await _tap(TOP)
	assert_eq(_stand(), [1, true, 5])
	assert_eq(wheel.openness(), 1.0)
	await _tap(Vector2(525.0, 910.0))
	assert_eq(_stand(), [1, false, 5])
	await _tap(Vector2(525.0, 606.0))
	assert_true(wheel.is_open(), "auch die Säule öffnet")

func test_dragging_right_shows_what_was() -> void:
	await _drag([Vector2(300, 250), Vector2(525, 190), Vector2(760, 260)])
	assert_eq(_stand(), [0, false, 3], "die beste Etappe des ersten Viertels")
	await _drag([Vector2(300, 250), Vector2(525, 190), Vector2(760, 260)])
	assert_eq(wheel.shown_quarter(), 0, "vor dem ersten ist Schluß")
	await _drag([Vector2(760, 260), Vector2(525, 190), Vector2(300, 250)])
	assert_eq(_stand(), [1, false, 5])

func test_the_open_wheel_turns_from_the_panel_too() -> void:
	await _tap(TOP)
	await _drag([Vector2(560, 300), Vector2(1300, 320)])
	assert_eq(_stand(), [0, true, 3])
	await _tap(wheel.tab_rect().get_center())
	assert_eq(_stand(), [1, true, 5], "die Lasche führt zurück")
	assert_false(wheel.tab_rect().has_area())

func test_a_short_drag_springs_back() -> void:
	await _drag([Vector2(525, 190), Vector2(570, 190)])
	assert_eq(_stand(), [1, false, 5])

func test_a_sector_fills_the_panel() -> void:
	await _tap(TOP)
	await _tap(Vector2(260.0, 830.0))
	assert_eq(_stand(), [1, true, 4])
	await _tap(Vector2(790.0, 830.0))
	assert_eq(_stand(), [1, true, 6])

func test_a_neighbour_turns_up_without_opening() -> void:
	await _tap(Vector2(120.0, 606.0))
	assert_eq(_stand(), [0, false, 3])

func test_beside_the_wheel_nothing_happens() -> void:
	assert_false(wheel.press(Vector2(60.0, 1180.0), Vector2.ZERO))
	assert_false(wheel.pressing())

func test_sending_home_shuts_and_turns_back() -> void:
	await _tap(TOP)
	wheel.turn_to(0)
	for n in 3:
		wheel.send_home()
		assert_eq(_stand().slice(0, 2), [1, false], "das Ziel steht sofort")
	await _settle()
	assert_eq([wheel.openness(), wheel.shown_stage()["number"]], [0.0, 5])

func test_turning_by_hand_is_not_the_change_of_the_quarter() -> void:
	wheel.turn_to(0)
	assert_false(hub.quarter_turning())

## Gehoben ist der obere Wagen nur, solange nichts rollt.
func test_the_station_is_free_while_it_rolls() -> void:
	assert_eq(hub.shaft_state()["dock"], 1)
	wheel.turn_to(0)
	assert_eq(hub.shaft_state()["dock"], -1)
	await _settle()
	assert_eq(hub.shaft_state()["dock"], 0)

## Die Fassungen zeigen, was die Hand am Balken brächte.
func test_the_preview_lights_the_coming_seats() -> void:
	assert_eq(hub.shaft_state()["coming"], [])
	run.choose_block(0)
	hub.set_stage_state(run.stage_state(), run.preview_assign(Stage.CENTER, 1.0e6), Stage.CENTER)
	var state := hub.shaft_state()
	assert_gt((state["coming"] as Array).size(), 0)
	assert_eq(state["levels"], run.stage.level(), "gebucht ist nichts")

func test_a_hand_explains_itself() -> void:
	run.choose_block(0)
	run.book_hand(300.0, DiceScoring.TWO_KIND, Stage.AMOUNT)
	hub.set_stage_state(run.stage_state())
	await _tap(TOP)
	var first := Vector2(QuarterWheelView.COLUMNS.position.x + 40.0, 300.0)
	assert_eq(wheel.hand_at(first), 0)
	assert_eq(wheel.hand_at(first + Vector2(200.0, 0.0)), -1, "eine offene Hand schweigt")
	hub.point_at(hub.home.get_global_rect().position + first * hub.home.size.x / QuarterWheelView.WIDE)
	assert_string_contains(hub.home.lines()["line"], "Hand 1: 300 Punkte")

func test_the_loadout_covers_the_wheel() -> void:
	hub.set_loadout(LoadoutView.charms(run))
	assert_false(wheel.is_visible_in_tree())
	assert_false(hub.page_free())
	hub.set_loadout({})
	assert_true(hub.page_free())
