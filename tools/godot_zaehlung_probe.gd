extends SceneTree
## Sichtprobe der Zählung: eine Hand mit Krits samt Auskunft einer Marke, eine übersprungene, ein Laufwechsel mittendrin.
## Aufruf: Godot --path . --resolution 1280x720 --position 4000,2400 --quit-after 9000 --script tools/godot_zaehlung_probe.gd
## Bilder: E:/Generated Images/Fumble/zaehlen_ideen_2026-12-31/7_im_spiel/

const OUT := "E:/Generated Images/Fumble/zaehlen_ideen_2026-12-31/7_im_spiel/"

var game: Node
var run: GameRun

func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	load("res://scripts/scene_root.gd").prestige_path = "user://probe_zaehlung.cfg"  # nie die Datei des Spielers
	game = (load("res://scenes/scene_root.tscn") as PackedScene).instantiate()
	root.add_child(game)
	current_scene = game
	_play.call_deferred()

func _wait(sec: float) -> void:
	await create_timer(sec).timeout

func _shot(name: String) -> void:
	root.get_texture().get_image().save_png("%s%s.png" % [OUT, name])

func _until(what: String, cond: Callable, limit := 1500) -> bool:
	for i in limit:
		if cond.call():
			return true
		await process_frame
	print("PROBE zeitueberschreitung ", what)
	return false

func _phase() -> int:
	return int(game.get("phase"))

## Wirft und nimmt die Hand; materials je Würfel des Blocks, "" = blank.
func _take(materials: Array) -> void:
	Engine.time_scale = 4.0
	await _until("bereit", func() -> bool: return _phase() == 0 and not bool(game.get("_assign_running")) and run.can_start_hand())
	game.call("_preselect_block")
	await _wait(0.3)
	var block := run.block_dice(run.chosen_block)
	for i in block.size():
		for face in 6:
			block[i].faces[face] = 3
			if String(materials[i]) != "":
				block[i].set_face_material(face, materials[i], 3)
	game.call("_on_throw_button_pressed")
	await _until("wurf", func() -> bool: return bool(game.get("has_rolled_current_hand")) and _phase() == 0)
	var dice: DiceController = game.get("dice")
	for i in dice.count():
		dice.set_selected(i, true)
	await _wait(0.6)
	Engine.time_scale = 1.0
	game.call("_on_take_button_pressed")
	print("PROBE genommen phase %d werte %s" % [_phase(), dice.values])

func _view() -> CountView:
	return (game.get("table_screen") as TableScreen).count_view

func _plan_line(tag: String) -> void:
	var plan := _view().plan
	print("PROBE %s schlaege %d marken %d basis %s mult %s gesamt %s ende %.2f s" % [tag, (plan["beats"] as Array).size(),
		(plan["marks"] as Array).size(), plan["base"], plan["mult"], plan["total"], plan["end"]])

func _play() -> void:
	seed(11)
	Engine.time_scale = 4.0
	await _wait(2.0)
	game.call("_on_title_new_game")
	await _until("titel", func() -> bool: return not (game.get("title_view") as Control).visible)
	await _wait(2.0)
	run = game.get("run")
	var rig := game.get("camera_rig") as CameraRig
	rig.set_tilt_locked(true)
	game.set("probe_pointer", Vector2(640, 715))
	run.owned_charms.append(Charm._make(Charm.AFTER_WORK_BEER, "Feierabendbier", ""))
	run.owned_charms.append(Charm._make(Charm.TWIN_RING, "Zwillingsring", ""))
	game.call("_start_stage")
	await _until("etappe", func() -> bool: return run.stage_running())
	await _wait(1.8)
	rig.tilt_offset = Vector2.ZERO
	rig.zoom_to(CameraRig.Mode.PIT)
	await _wait(CameraRig.ZOOM_DURATION + 0.4)
	# 1: Krits in voller Länge, Bilder nach der Uhr der Zählung.
	await _take(["glass", "glass", "", "ruby", "glass", ""])
	await _until("zaehlung", func() -> bool: return _view().running())
	_plan_line("hand1")
	var plan := _view().plan
	var times := {"a_anfang": 0.75}
	var n := 0
	for beat: Dictionary in plan["beats"]:
		if CountPlan.is_crit(beat):
			n += 1
			times["b_krit%d" % n] = float(beat["at"]) + float(beat["rise"])
	times["c_flaeche"] = float(plan["fold_at"]) - 0.03
	times["d_zahl"] = float(plan["end"]) - 0.02
	var t0 := Time.get_ticks_msec()
	for name: String in times:
		await _until(name, func() -> bool: return _view().clock >= float(times[name]))
		_shot("1" + name)
	await _until("wahl", func() -> bool: return not (game.get("_bar_values") as Array).is_empty())
	print("PROBE hand1 bis zur Wahl %.2f s" % ((Time.get_ticks_msec() - t0) / 1000.0))
	await _wait(0.3)
	_shot("1e_wahl")
	# Der Zeiger auf der stärksten Marke.
	var camera := root.get_camera_3d()
	var table := game.get("table_screen") as TableScreen
	var at := table.pixel_to_world(_view().mark_px(0))
	game.set("probe_pointer", camera.unproject_position(Vector3(at.x, DicePit.FLOOR_TOP, at.z)))
	await _wait(0.25)
	print("PROBE hover %d" % _view().hovered)
	_shot("1f_auskunft")
	game.set("probe_pointer", Vector2(640, 715))
	game.call("_on_bar_chosen", 1)
	# 2: übersprungen, Geld muß trotzdem ankommen.
	await _take(["glass", "gold", "gold", "glass", "gold", ""])
	await _wait(0.8)
	var money := run.money
	_plan_line("hand2")
	game.set("_count_skip", true)
	await _until("fall", func() -> bool: return _view().merged())
	_plan_line("hand2 nach klick")
	_shot("2a_klick")
	await _until("wahl2", func() -> bool: return not (game.get("_bar_values") as Array).is_empty())
	await _wait(1.5)
	print("PROBE hand2 geld %d -> %d" % [money, run.money])
	_shot("2b_wahl")
	game.call("_on_bar_chosen", 0)
	# 3: Laufwechsel mitten in der Zählung.
	await _take(["glass", "glass", "glass", "glass", "glass", "glass"])
	await _wait(1.0)
	game.call("_on_title_new_game")
	await _wait(0.6)
	print("PROBE laufwechsel phase %d zaehlt %s" % [_phase(), _view().running()])
	_shot("3_laufwechsel")
	quit()
