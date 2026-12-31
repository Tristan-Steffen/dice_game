extends SceneTree
## Sichtprobe der HEIMSEITE des Hubs und der Zähler BASIS und MULT in der Grube: Laden, Etappe ohne Hand, liegender Wurf,
## Hand am Balken, Ziel-Etappe, wartendes Prestige-Angebot. Je Lage ein Bild von Grube, Hub und Übersicht. Aufruf (Ordner nach --):
##   Godot --path . --resolution 1280x720 --position 4000,2400 --quit-after 6000 --script tools/godot_hub_probe.gd -- vorher
## Bilder: E:/Generated Images/Fumble/Prestige/<Ordner>/. Das Rad selbst prüft godot_wheel_probe.gd.

const IDLE := 0
const ASSIGN := 4

var out := "E:/Generated Images/Fumble/Prestige/hub/"
var game: Node
var run: GameRun

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		out = "E:/Generated Images/Fumble/Prestige/%s/" % args[0]
	DirAccess.make_dir_recursive_absolute(out)
	load("res://scripts/scene_root.gd").prestige_path = "user://probe_hub.cfg"  # nie die Datei des Spielers
	game = (load("res://scenes/scene_root.tscn") as PackedScene).instantiate()
	root.add_child(game)
	current_scene = game
	_play.call_deferred()

func _wait(sec: float) -> void:
	await create_timer(sec).timeout

func _shot(name: String) -> void:
	await process_frame
	root.get_texture().get_image().save_png("%s%s.png" % [out, name])
	print("PROBE bild ", name)

func _until(what: String, cond: Callable, limit := 1500) -> bool:
	for i in limit:
		if cond.call():
			return true
		await process_frame
	print("PROBE zeitueberschreitung ", what)
	return false

func _zoom(mode: int) -> void:
	var rig := game.get("camera_rig") as CameraRig
	rig.set_tilt_locked(true)
	rig.tilt_offset = Vector2.ZERO
	if mode == CameraRig.Mode.OVERVIEW:
		rig.zoom_out()
	else:
		rig.zoom_to(mode)
	await _until("fahrt", func() -> bool: return not rig.is_animating)
	await _wait(0.1)

func _both(name: String) -> void:
	# Am Hub ruht der Zeiger auf dem Rad, an der Grube unter ihr: beide erklären nichts.
	game.set("probe_pointer", Vector2(640, 370))
	await _zoom(CameraRig.Mode.HUB)
	await _shot(name + "_hub")
	game.set("probe_pointer", Vector2(640, 715))
	await _zoom(CameraRig.Mode.PIT)
	await _shot(name + "_grube")

## Der Zeiger auf einem Teil der Hub-Seite (StageHomeView.layout, „goal“ die linke Eckzahl), Bild vom Hub.
func _hover(part: String, name: String) -> void:
	await _zoom(CameraRig.Mode.HUB)
	var screen := game.get("table_screen") as TableScreen
	var home := screen.hub.home
	var goal := home.wheel.corner_rects()[0].get_center() * home.size.x / QuarterWheelView.WIDE if part == "goal" \
		else (StageHomeView.layout(home.size)[part] as Rect2).get_center()
	goal += home.get_global_rect().position
	game.set("probe_pointer", _pointer_for(goal))
	await _wait(0.3)
	print("PROBE zeiger %s auf %s, trifft '%s'" % [game.get("probe_pointer"), part, home.spot])
	await _shot(name)
	game.set("probe_pointer", Vector2(640, 715))

func _throw() -> void:
	await _until("bereit", func() -> bool: return int(game.get("phase")) == IDLE and run.can_start_hand())
	game.call("_preselect_block")
	await _wait(0.3)
	game.call("_on_throw_button_pressed")
	await _until("wurf", func() -> bool: return bool(game.get("has_rolled_current_hand")) and int(game.get("phase")) == IDLE)
	await _wait(1.0)

## Sucht im ganzen Viewport: er ist größer als das Fenster (Streckung des Projekts).
func _pointer_for(goal: Vector2) -> Vector2:
	var view := root.get_visible_rect().size
	var best := Vector2(640, 40)
	var near := INF
	for y in range(4, int(view.y), 8):
		for x in range(4, int(view.x), 16):
			var off: float = (game.call("_screen_pixel", Vector2(x, y)) as Vector2).distance_to(goal)
			if off < near:
				near = off
				best = Vector2(x, y)
	return best

## Zeigt auf Balken i, solange die Kamera an der Grube steht.
func _point_at_bar(i: int) -> void:
	game.set("probe_pointer", _pointer_for((game.get("table_screen") as TableScreen).bar_center(i)))
	await _wait(0.3)

func _play() -> void:
	seed(11)
	Engine.time_scale = 3.0
	await _wait(2.0)
	game.call("_on_title_new_game")
	await _until("titel", func() -> bool: return not (game.get("title_view") as Control).visible)
	await _wait(2.0)
	run = game.get("run")
	game.set("probe_pointer", Vector2(640, 715))
	await _both("1_laden")
	await _hover("goal", "1_ziel_gezeigt_hub")
	(game.get("table_screen") as TableScreen).hub.settings_button.pressed.emit()
	await _zoom(CameraRig.Mode.HUB)
	await _shot("1_menue_hub")
	(game.get("table_screen") as TableScreen).hub.settings_button.pressed.emit()
	game.call("_start_stage")
	await _until("etappe", func() -> bool: return run.stage_running())
	await _wait(1.8)
	await _both("2_etappe")
	await _zoom(CameraRig.Mode.OVERVIEW)
	await _shot("2_etappe_uebersicht")
	await _zoom(CameraRig.Mode.PIT)
	await _throw()
	await _both("3_wurf")
	await _hover("stake", "3_beute_gezeigt_hub")
	await _zoom(CameraRig.Mode.PIT)
	var dice: DiceController = game.get("dice")
	for i in dice.count():
		dice.set_selected(i, true)
	await _wait(0.4)
	await _shot("3_wurf_gewaehlt_grube")
	for i in dice.count():
		if int(game.get("phase")) == IDLE:
			game.call("_on_take_button_pressed")
			await process_frame
			if int(game.get("phase")) == IDLE:
				dice.set_selected(i, false)
				await process_frame
	await _until("wahl", func() -> bool: return int(game.get("phase")) == ASSIGN)
	await _wait(0.6)
	await _both("4_wahl")
	for i in Stage.BAR_COUNT:
		await _point_at_bar(i)
		await _shot("4_balken_%d_grube" % i)
	game.set("probe_pointer", Vector2(640, 715))
	game.call("_on_bar_chosen", Stage.CENTER)
	for t in 5:
		await _wait(0.35)
		await _shot("5_zaehlen_%d" % t)
	await _until("licht", func() -> bool: return int(game.get("phase")) == IDLE and not bool(game.get("_assign_running")))
	await _wait(0.8)
	for tier in 5:
		run.pot.add_loot(PotPrize.money_piece(tier))
	game.set("_pot_shown", run.pot_state())
	await _wait(0.5)
	await _both("6_danach")
	await _throw()
	await _zoom(CameraRig.Mode.HUB)
	await _shot("6_wurf_mit_beute_hub")
	# Die Ziel-Etappe, wie sie die Heimseite zeigt.
	run.hand_log.assign([320.0, 510.0, 0.0, 1380.0, 95.0].map(func(p: float) -> Dictionary: return {"points": p, "fumble": p <= 0.0, "bar": Stage.CENTER, "levels": 0}))
	run.hands_taken = 4
	run.stage_points = 2305.0
	run.stage.goal_stage = true
	run.stage.number = Stage.STAGES_PER_GOAL
	run.stage_number = Stage.STAGES_PER_GOAL
	await _wait(0.5)
	await _both("7_ziel")
	# Voraus, mit Bonus, wartendem Angebot und einem hergegebenen Block.
	run.stage.bars[Stage.CENTER]["runs"] = 17
	run.cost_step = 1
	run.prestige_deals = 1
	run.prestige_pending = true
	run.retired_blocks.assign([2])
	await _wait(0.5)
	game.set("probe_pointer", Vector2(640, 370))
	await _zoom(CameraRig.Mode.HUB)
	await _shot("8_voraus_hub")
	run.stage.bars[Stage.CENTER]["runs"] = 7
	for b in run.block_uses.size():
		run.block_uses[b] = 1 if b == 0 else 0
	await _wait(0.5)
	game.set("probe_pointer", Vector2(640, 370))
	await _zoom(CameraRig.Mode.HUB)
	await _shot("9_knapp_hub")
	run.stage.phase = Stage.Phase.WON
	await _wait(0.5)
	await _shot("9_laden_block_weg_hub")
	print("PROBE fertig")
	quit()
