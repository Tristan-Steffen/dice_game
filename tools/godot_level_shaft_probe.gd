extends SceneTree
## Sichtprobe der LEVEL-WAGEN und ihres Schachts auf dem echten Tisch: Blöcke steigen, die Wagen rollen, Deckel und Krone, Umzug samt sinkendem Stockwerk, Satz,
## große Pflicht, Übersicht und Grube, Sieg; dazu die Bildzeit. Aufruf:
##   Godot --path . --resolution 1280x720 --position 4000,2400 --quit-after 4000 --script tools/godot_level_shaft_probe.gd
## Bilder: E:/Generated Images/Fumble/hub_wagen_spiel/.

const OUT := "E:/Generated Images/Fumble/hub_wagen_spiel/"

var game: Node
var run: GameRun
var hub: HubView
var shaft: LevelShaftBody
var failed := 0

func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	load("res://scripts/scene_root.gd").prestige_path = "user://probe_level_shaft.cfg"  # nie die Datei des Spielers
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
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg("%s%s.jpg" % [OUT, name], 0.9)

func _zoom(mode: int) -> void:
	var rig := game.get("camera_rig") as CameraRig
	rig.set_tilt_locked(true)
	rig.tilt_offset = Vector2.ZERO
	if mode == CameraRig.Mode.OVERVIEW:
		rig.zoom_out()
	else:
		rig.zoom_to(mode)
	await _until("fahrt", func() -> bool: return not rig.is_animating)
	await _wait(0.4)

## Der Ort eines Punkts des Rads im Viewport, durch Annäherung über _screen_pixel.
func _place(at: Vector2) -> Vector2:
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

func _still() -> void:
	await process_frame
	await process_frame
	await _until("ruhe", func() -> bool: return not shaft.animating() and not hub.quarter_turning())
	await process_frame

func _frame_ms(frames := 60) -> float:
	var from := Time.get_ticks_usec()
	for i in frames:
		await process_frame
	return float(Time.get_ticks_usec() - from) / 1000.0 / float(frames)

## Stellt Etappe number mit den Leveln je gespielter Etappe; live zählt in der laufenden.
func _set_run(history: Array, live: int) -> void:
	run.stage_history.clear()
	run.quarter_levels.clear()
	for levels: int in history:
		run.stage_history.append({"levels": levels, "hands": [{"points": 1000.0 * levels, "fumble": false, "bar": Stage.CENTER, "levels": levels}]})
	for q in history.size() / Stage.STAGES_PER_GOAL:
		run.quarter_levels.append(history.slice(q * 3, q * 3 + 3).reduce(func(sum: int, levels: int) -> int: return sum + levels, 0))
	var number := mini(history.size() + 1, Stage.LAST_STAGE)
	run.stage_number = number
	run.stages_won = number - 1
	run.stage.number = number
	run.stage.goal_stage = Stage.is_goal_stage(number)
	run.stage.quarter = run.current_quarter()
	run.stage.base = run.quarter_base(run.stage.quarter)
	run.stage.target = run.goal_level()
	run.stage.bars[Stage.CENTER]["runs"] = history.reduce(func(sum: int, levels: int) -> int: return sum + levels, 0) + live
	run.stage.bars[Stage.CENTER]["points"] = 0.6 * float(run.stage.bars[Stage.CENTER]["goal"])
	game.set("_quarter_shown", run.quarter_levels.size())

func _play() -> void:
	seed(11)
	Engine.time_scale = 3.0
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	await _wait(2.0)
	game.call("_on_title_new_game")
	await _until("titel", func() -> bool: return not (game.get("title_view") as Control).visible)
	await _wait(1.5)
	run = game.get("run")
	hub = (game.get("table_screen") as TableScreen).hub
	shaft = game.get("level_shaft")
	game.set("probe_pointer", Vector2(640, 715))
	game.call("_start_stage")
	await _until("etappe", func() -> bool: return run.stage_running())
	await _wait(1.5)
	Engine.time_scale = 1.0
	await _zoom(CameraRig.Mode.HUB)
	await _still()
	await _shot("01_leer")
	_set_run([4, 6], 0)
	await _still()
	_set_run([4, 6], 8)
	await _wait(0.45)
	await _shot("02_steigen")
	await _still()
	await _shot("03_achtzehn")
	for to: int in [0, 1]:
		hub.home.wheel.turn_to(to)
		await _wait(0.35)
		await _shot("03_rollen_%d" % to)
		await _still()
		await _shot("03_oben_%d" % to)
	hub.home.wheel.set_open(true)
	for i in 3:
		await _wait(0.12)
		await _shot("04_deckel_%d" % i)
	await _wait(0.8)
	_check("Loch ist zu", not (game.get("table_screen") as TableScreen).pit_open(TableScreen.PIT_LEVELS))
	await _shot("05_krone")
	hub.home.wheel.set_open(false)
	await _wait(0.6)
	await _shot("06_deckel_auf")
	await _still()
	_check("Loch ist offen", (game.get("table_screen") as TableScreen).pit_open(TableScreen.PIT_LEVELS))
	_set_run([4, 6, 8], 0)
	for i in 8:
		await _wait([0.7, 0.5, 0.5, 0.8, 0.8, 0.5, 0.6, 0.6][i])
		await _shot("07_umzug_%d" % i)
	await _still()
	await _shot("08_viertel_2")
	_check("18 im Schacht", shaft.number_shown() == 18)
	_set_run([4, 6, 8, 7, 10, 14, 8, 13], 17)
	await _still()
	await _shot("09_vor_fuenfzig")
	print("PROBE Bildzeit in Ruhe %.1f ms" % await _frame_ms())
	_set_run([4, 6, 8, 7, 10, 14, 8, 13, 17], 0)
	for i in 5:
		await _wait([0.95, 0.35, 0.3, 0.3, 0.7][i])
		await _shot("10_sinken_%d" % i)
	await _still()
	_set_run([4, 6, 8, 7, 10, 14, 8, 13, 17], 6)
	await _still()
	await _shot("11_viertel_4")
	hub.home.wheel._levels_after = hub.home.wheel._levels + 7
	await _wait(0.2)
	await _shot("11_vorschau")
	hub.home.wheel._levels_after = hub.home.wheel._levels
	game.set("probe_pointer", _place(hub.home.wheel.corner_rects()[0].get_center()))
	await _wait(0.4)
	await _shot("12_satz")
	game.set("probe_pointer", Vector2(640, 715))
	await _zoom(CameraRig.Mode.PIT)
	await _shot("13_grube")
	game.set("probe_pointer", _place(hub.home.wheel.corner_rects()[-1].get_center()))
	await _wait(0.5)
	await _shot("13_grube_satz")
	game.set("probe_pointer", Vector2(640, 715))
	await _zoom(CameraRig.Mode.OVERVIEW)
	await _shot("14_uebersicht")
	await _zoom(CameraRig.Mode.HUB)
	_set_run([120, 140, 150, 160, 180, 200, 210, 220, 230], 3)
	await _still()
	await _shot("15_viele")
	print("PROBE Bildzeit bei %d Bloecken in Ruhe %.1f ms" % [shaft.stones_shown(), await _frame_ms()])
	shaft.position.y = -500.0
	print("PROBE Bildzeit ohne Schacht %.1f ms" % await _frame_ms())
	shaft.position.y = 0.0
	var from := Time.get_ticks_usec()
	for i in 20:
		shaft._write()
	print("PROBE ein voller Schreibgang %.2f ms" % (float(Time.get_ticks_usec() - from) / 20000.0))
	_set_run([3, 2, 2, 3, 2, 2, 3, 2, 2], 0)
	await _still()
	_set_run([3, 2, 2, 3, 2, 2, 3, 2, 2], 24)
	await _still()
	await _shot("16_pflicht_%d" % run.stage.target)
	_set_run([40, 50, 60, 60, 70, 80, 70, 80, 90, 80, 100], 110)
	await _still()
	run.stage_history.append({"levels": 110, "hands": []})
	run.quarter_levels.append(290)
	run.stage.phase = Stage.Phase.WON
	game.call("_on_run_won")
	await _wait(1.2)
	var spent := await _frame_ms(40)
	print("PROBE Bildzeit im Umzug %.1f ms" % spent)
	await _shot("17_sieg_umzug")
	await _until("umzug", func() -> bool: return not shaft.moving())
	await _wait(0.4)
	await _shot("18_ring")
	await _wait(0.9)
	await _shot("19_gewonnen")
	_check("alle Level im Schacht", shaft.number_shown() == 890)
	print("PROBE fertig, Fehler: ", failed)
	quit(failed)
