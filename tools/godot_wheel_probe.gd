extends SceneTree
## Sichtprobe des RADS im Hub auf dem echten Tisch, bedient mit echten Mausereignissen: zu, offen, gedreht, Wechsel des Viertels,
## letztes Viertel, Laden, Blick von Grube und Übersicht. Aufruf:
##   Godot --path . --resolution 1280x720 --position 4000,2400 --quit-after 4000 --script tools/godot_wheel_probe.gd
## Bilder: E:/Generated Images/Fumble/hub_krone/.

const OUT := "E:/Generated Images/Fumble/hub_krone/"
const IDLE := 0

var game: Node
var run: GameRun
var wheel: QuarterWheelView
var failed := 0

func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	load("res://scripts/scene_root.gd").prestige_path = "user://probe_wheel.cfg"  # nie die Datei des Spielers
	game = (load("res://scenes/scene_root.tscn") as PackedScene).instantiate()
	root.add_child(game)
	current_scene = game
	_play.call_deferred()

func _wait(sec: float) -> void:
	await create_timer(sec).timeout

func _until(what: String, cond: Callable, limit := 900) -> void:
	for i in limit:
		if cond.call():
			return
		await process_frame
	failed += 1
	print("PROBE FEHLER zeitueberschreitung ", what)

func _check(what: String, ok: bool) -> void:
	failed += int(not ok)
	print("PROBE %s %s" % ["ok" if ok else "FEHLER", what])

func _shot(name: String) -> void:
	await process_frame
	await process_frame
	root.get_texture().get_image().save_png("%s%s.png" % [OUT, name])

func _zoom(mode: int) -> void:
	var rig := game.get("camera_rig") as CameraRig
	rig.set_tilt_locked(true)
	rig.tilt_offset = Vector2.ZERO
	if mode == CameraRig.Mode.OVERVIEW:
		rig.zoom_out()
	else:
		rig.zoom_to(mode)
	await _until("fahrt", func() -> bool: return not rig.is_animating)
	await _wait(0.6)

## Der Ort eines Punkts des Rads im Viewport, durch Annäherung über _screen_pixel.
func _place(at: Vector2) -> Vector2:
	var hub: HubView = (game.get("table_screen") as TableScreen).hub
	var spot := root.get_visible_rect().size * 0.5
	for n in 40:
		var here := hub.wheel_point(game.call("_screen_pixel", spot))
		var right := hub.wheel_point(game.call("_screen_pixel", spot + Vector2(4, 0))) - here
		var down := hub.wheel_point(game.call("_screen_pixel", spot + Vector2(0, 4))) - here
		var det := right.cross(down)
		var off := at - here
		if off.length() < 1.0 or is_zero_approx(det):
			break
		spot += Vector2(off.cross(down) / det, right.cross(off) / det) * 4.0
	return spot

func _mouse(event: InputEventMouse, spot: Vector2) -> void:
	event.position = root.get_final_transform() * spot
	event.global_position = event.position
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func _button(at: Vector2, down: bool, button := MOUSE_BUTTON_LEFT) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = button
	event.pressed = down
	event.button_mask = MOUSE_BUTTON_MASK_LEFT if down and button == MOUSE_BUTTON_LEFT else 0
	_mouse(event, _place(at))
	await process_frame

func _click(at: Vector2, button := MOUSE_BUTTON_LEFT) -> void:
	await _button(at, true, button)
	await _button(at, false, button)
	await _wait(0.8)

func _drag(points: Array, shot := "") -> void:
	await _button(points[0], true)
	for i in range(1, points.size()):
		for step in 8:
			var motion := InputEventMouseMotion.new()
			motion.button_mask = MOUSE_BUTTON_MASK_LEFT
			_mouse(motion, _place((points[i - 1] as Vector2).lerp(points[i], float(step + 1) / 8.0)))
			await process_frame
		if shot != "" and i == 1:
			await _shot(shot)
	await _button(points.back(), false)
	await _wait(0.8)

func _hand(points: float, bar: int, levels: int) -> Dictionary:
	return {"points": maxf(points, 0.0), "fumble": points < 0.0, "bar": bar if points >= 0.0 else -1, "levels": levels}

func _stage_of(rows: Array) -> Dictionary:
	var hands: Array = rows.map(func(row: Array) -> Dictionary: return _hand(row[0], row[1], row[2]))
	return {"levels": hands.reduce(func(sum: int, hand: Dictionary) -> int: return sum + int(hand["levels"]), 0), "hands": hands}

## Stellt die laufende Etappe hinter diese Vergangenheit; rows sind ihre Hände.
func _set_run(history: Array, rows: Array, goal: float) -> void:
	run.stage_history.assign(history)
	run.quarter_levels.clear()
	for q in history.size() / Stage.STAGES_PER_GOAL:
		run.quarter_levels.append(history.slice(q * 3, q * 3 + 3).reduce(func(sum: int, entry: Dictionary) -> int: return sum + int(entry["levels"]), 0))
	var number := history.size() + 1
	var quarter := run.current_quarter()
	run.stage_number = number
	run.stages_won = number - 1
	run.stage.number = number
	run.stage.goal_stage = Stage.is_goal_stage(number)
	run.stage.quarter = quarter
	run.stage.base = run.quarter_base(quarter)
	run.stage.target = run.goal_level()
	var live := _stage_of(rows)
	run.hand_log.assign(live["hands"])
	run.hands_taken = rows.size()
	for k in run.block_uses.size():
		run.block_uses[k] = clampi(6 - rows.size() - k * 2, 0, 2)
	run.stage.bars[Stage.CENTER]["runs"] = history.reduce(func(sum: int, entry: Dictionary) -> int: return sum + int(entry["levels"]), 0) + int(live["levels"])
	run.stage.bars[Stage.CENTER]["goal"] = goal
	run.stage.bars[Stage.CENTER]["cost"] = goal

func _play() -> void:
	seed(11)
	Engine.time_scale = 3.0
	await _wait(2.0)
	game.call("_on_title_new_game")
	await _until("titel", func() -> bool: return not (game.get("title_view") as Control).visible)
	await _wait(2.0)
	run = game.get("run")
	wheel = (game.get("table_screen") as TableScreen).hub.home.wheel
	game.set("probe_pointer", Vector2(640, 715))
	await _zoom(CameraRig.Mode.HUB)
	await _shot("01_laden_zu")
	game.call("_start_stage")
	await _until("etappe", func() -> bool: return run.stage_running())
	await _wait(1.8)
	var first := [_stage_of([[320, 1, 0], [610, 1, 1], [280, 0, 0], [540, 1, 1], [190, 2, 0], [420, 1, 1]]),
		_stage_of([[900, 1, 1], [450, 0, 0], [1250, 1, 1], [-1, 1, 0], [1980, 1, 2], [760, 2, 0]]),
		_stage_of([[2100, 1, 1], [1400, 2, 0], [3900, 1, 2], [1750, 0, 0], [5200, 1, 3], [3100, 1, 1]])]
	var fourth := _stage_of([[3300, 1, 0], [2900, 0, 0], [4700, 1, 2], [-1, 1, 0], [5100, 1, 1], [2700, 2, 0]])
	_set_run(first + [fourth], [[4900, 1, 0], [2600, 1, 1]], 6100.0)
	await _wait(1.5)
	await _zoom(CameraRig.Mode.PIT)
	await _shot("02_grube")
	await _zoom(CameraRig.Mode.HUB)
	await _shot("03_zu")
	await _click(Vector2(525, 200))
	_check("Klick oeffnet", wheel.is_open())
	await _shot("04_offen")
	await _click(Vector2(260, 830))
	_check("Klick waehlt Etappe 4", int(wheel.shown_stage()["number"]) == 4)
	await _shot("05_etappe_4")
	await _drag([Vector2(330, 860), Vector2(525, 760), Vector2(820, 850)], "06_gezogen")
	_check("Zug zeigt Viertel 1", wheel.shown_quarter() == 0 and wheel.is_open())
	var third := QuarterWheelView.COLUMNS.position + Vector2(QuarterWheelView.COLUMNS.size.x * 0.75, 200)
	game.set("probe_pointer", _place(third))
	await _wait(0.3)
	await _shot("07_viertel_1_zeiger")
	game.set("probe_pointer", Vector2(640, 715))
	await _click(wheel.tab_rect().get_center())
	_check("Lasche fuehrt zurueck", wheel.shown_quarter() == 1 and wheel.is_open())
	await _drag([Vector2(820, 850), Vector2(525, 760), Vector2(330, 860)])
	_check("Zug zeigt Viertel 3", wheel.shown_quarter() == 2)
	await _shot("08_viertel_3")
	await _click(Vector2(525, 900), MOUSE_BUTTON_RIGHT)
	_check("Rechtsklick schliesst", not wheel.is_open() and game.get("camera_rig").mode == CameraRig.Mode.HUB)
	await _click(Vector2(525, 200))
	await _click(Vector2(525, 900), MOUSE_BUTTON_RIGHT)
	await _click(Vector2(525, 900), MOUSE_BUTTON_RIGHT)
	await _until("heraus", func() -> bool: return not game.get("camera_rig").is_animating)
	await _wait(0.6)
	_check("zweiter Rechtsklick fuehrt hinaus, das Rad kehrt heim", game.get("camera_rig").mode == CameraRig.Mode.OVERVIEW \
		and wheel.shown_quarter() == 1 and wheel.openness() == 0.0)
	await _shot("09_uebersicht")
	await _zoom(CameraRig.Mode.HUB)
	Engine.time_scale = 1.0
	_set_run(first + [fourth, _stage_of([[4900, 1, 0], [2600, 1, 1], [8800, 1, 1], [3400, 2, 0], [9100, 1, 1], [7600, 1, 1]]),
		_stage_of([[12400, 1, 1], [-1, 1, 0], [9900, 1, 0], [9590, 1, 1], [14100, 1, 1], [6100, 2, 0]])], [], 24000.0)
	await _wait(0.75)
	await _shot("10_wechsel")
	Engine.time_scale = 3.0
	await _wait(2.5)
	_check("Wechsel zu Viertel 3", wheel.shown_quarter() == 2 and not wheel.turning())
	await _shot("11_viertel_3")
	var big := _stage_of([[1.2e6, 1, 1], [9.0e5, 0, 0], [3.1e6, 1, 2], [2.2e6, 1, 1], [1.0e6, 2, 0], [4.0e6, 1, 1]])
	_set_run(first + [fourth, big, big, big, big, big, big], [[4.0e6, 1, 1], [5.5e6, 1, 1], [5.3e6, 0, 0]], 9.4e6)
	run.pot.loot.clear()
	for tier in 5:
		run.pot.add_loot(PotPrize.money_piece(tier))
	game.set("_pot_shown", run.pot_state())
	await _wait(2.5)
	await _shot("12_viertel_4_zu")
	await _click(Vector2(525, 200))
	await _shot("13_viertel_4_offen")
	run.stage.phase = Stage.Phase.WON
	run._book_history(run.stage.number)
	await _wait(1.0)
	await _shot("14_laden_offen")
	print("PROBE fertig, Fehler: ", failed)
	quit(failed)
