extends SceneTree
## Spielprobe des Turms: Breite, Vorschau, Abriß, Kassieren, Breitenwahl, Boss, Fumble, am echten Tisch.
## Aufruf: Godot --path . --resolution 1280x720 --position 4000,2400 --quit-after 9000 --script tools/godot_tower_probe.gd
## Bilder: E:/Generated Images/Fumble/tear_off_bau/spiel/

const OUT := "E:/Generated Images/Fumble/tear_off_bau/spiel/"

var game: Node
var run: GameRun

func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	load("res://scripts/scene_root.gd").prestige_path = "user://probe_turm.cfg"  # nie die Datei des Spielers
	game = (load("res://scenes/scene_root.tscn") as PackedScene).instantiate()
	root.add_child(game)
	current_scene = game
	_play.call_deferred()

func _wait(sec: float) -> void:
	await create_timer(sec).timeout

func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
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

func _idle() -> bool:
	return _phase() == 0 and not bool(game.get("_assign_running"))

func _line(tag: String) -> void:
	var s := run.stage_state()
	print("PROBE %s etappe %d %s turm %s kette %s bits %d beute %d geld %d haende %d phase %d" % [tag, s["number"], s["phase"],
		[s["tower"].get("width"), s["tower"].get("torn"), s["tower"].get("value")], s["chain"], run.bits, run.pot.loot.size(), run.money,
		s["hands_left"], _phase()])

## Wirft eine Hand aus lauter face und wählt alle Würfel.
func _throw(face: int, pick := true) -> void:
	Engine.time_scale = 4.0
	await _until("bereit", func() -> bool: return _idle() and run.can_start_hand())
	game.call("_preselect_block")
	await _wait(0.3)
	for die in run.block_dice(run.chosen_block):
		for f in 6:
			die.faces[f] = face
	game.call("_on_throw_button_pressed")
	await _until("wurf", func() -> bool: return bool(game.get("has_rolled_current_hand")) and _phase() == 0)
	if pick:
		var dice: DiceController = game.get("dice")
		for i in dice.count():
			dice.set_selected(i, true)
	await _wait(1.6)
	Engine.time_scale = 1.0

func _take() -> void:
	game.call("_on_take_button_pressed")
	await _until("turm", func() -> bool: return bool(game.get("_assign_running")))

func _pit() -> void:
	var rig := game.get("camera_rig") as CameraRig
	rig.tilt_offset = Vector2.ZERO
	rig.zoom_to(CameraRig.Mode.PIT)
	await _wait(CameraRig.ZOOM_DURATION + 0.4)

func _start() -> void:
	game.call("_start_stage")
	await _until("etappe", func() -> bool: return run.stage_running())
	await _wait(1.6)
	await _pit()

func _cash_out() -> void:
	await _until("kasse", func() -> bool: return bool((game.get("payout_ledger") as Control).visible) and _phase() != 0)
	await _until("kassieren", func() -> bool:
		if _phase() == 5:
			return true
		game.get("payout_ledger").set("cashout_requested", true)
		return false)

func _play() -> void:
	seed(11)
	Engine.time_scale = 4.0
	await _wait(2.0)
	game.call("_on_title_new_game")
	await _until("titel", func() -> bool: return not (game.get("title_view") as Control).visible)
	await _wait(2.0)
	run = game.get("run")
	(game.get("camera_rig") as CameraRig).set_tilt_locked(true)
	game.set("probe_pointer", Vector2(640, 715))
	await _start()
	await _wait(0.5)
	await _shot("01_etappe1")
	await _throw(4)
	await _shot("02_vorschau")
	_line("vor hand 1")
	await _take()
	for i in 6:
		await _wait(0.3)
		await _shot("03_abriss_%d" % i)
	await _until("fertig", _idle)
	_line("nach hand 1")
	await _shot("04_danach")
	(game.get("camera_rig") as CameraRig).zoom_to(CameraRig.Mode.HUB)
	await _wait(1.2)
	await _shot("05_hub")
	# Fumble mit angefangener Reihe.
	await _pit()
	await _throw(2)
	await _shot("06_zweite_hand")
	var before := run.stage.tower.value
	game.call("_on_throw_button_pressed")
	await _until("neuwurf", func() -> bool: return _phase() == 0)
	await _wait(0.8)
	_line("nach neuwurf (vorher %s)" % before)
	await _shot("07_neuwurf")
	if bool(game.get("has_rolled_current_hand")):
		await _take()
		await _until("fertig2", _idle)
	# Kassieren: aus den Zeichen werden Stücke.
	game.call("_finish_now")
	for i in 8:
		await _wait(0.7)
		await _shot("08_kassieren_%d" % i)
	await _cash_out()
	_line("im laden")
	await _pit()
	await _shot("09_breite")
	run.choose_width(2)
	await _wait(0.4)
	await _shot("10_breite_gewaehlt")
	await _start()
	_line("etappe 2")
	await _throw(6)
	await _take()
	await _wait(1.0)
	await _shot("11_breit_abriss")
	await _until("fertig3", _idle)
	game.call("_finish_now")
	Engine.time_scale = 4.0
	await _cash_out()
	await _pit()
	Engine.time_scale = 1.0
	await _shot("12_vor_dem_boss")
	await _start()
	_line("boss")
	await _shot("13_boss")
	await _throw(5)
	await _shot("14_boss_vorschau")
	await _take()
	await _wait(0.9)
	await _shot("15_boss_hand")
	await _until("boss fertig", func() -> bool: return not bool(game.get("_assign_running")))
	_line("nach boss-hand")
	if _phase() == 0:
		game.call("_on_debug_win_stage")
		await _wait(1.4)
		await _shot("16_boss_besiegt")
	await _wait(4.0)
	(game.get("camera_rig") as CameraRig).zoom_to(CameraRig.Mode.OVERVIEW)
	await _wait(1.0)
	await _shot("17_uebersicht")
	_line("ende")
	quit()
