extends SceneTree
## Sichtprobe der HEIMSEITE des Hubs samt Boss-Kette und Register auf dem echten Tisch, mit den Ständen aus test/stage_fixture.gd:
## früh, Boss, spät mit viel Beute, gewonnen; dazu Auskünfte unter dem Zeiger und landende Bits. Aufruf (Ordner nach --):
##   Godot --path . --resolution 1280x720 --position 4000,2400 --quit-after 3000 --script tools/godot_hub_probe.gd -- hub
## Bilder: E:/Generated Images/Fumble/tear_off_bau/<Ordner>/. Mit „kurz“ als zweitem Wort nur die vier Stände.

const PARKED := Vector2(8, 1070)  # über keiner Auskunft

var out := "E:/Generated Images/Fumble/tear_off_bau/hub/"
var game: Node
var hub: HubView

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		out = "E:/Generated Images/Fumble/tear_off_bau/%s/" % args[0]
	DirAccess.make_dir_recursive_absolute(out)
	load("res://scripts/scene_root.gd").prestige_path = "user://probe_hub.cfg"  # nie die Datei des Spielers
	game = (load("res://scenes/scene_root.tscn") as PackedScene).instantiate()
	root.add_child(game)
	current_scene = game
	_play.call_deferred(args.size() > 1 and args[1] == "kurz")

func _wait(sec: float) -> void:
	await create_timer(sec).timeout

func _shot(name: String) -> void:
	await process_frame
	root.get_texture().get_image().save_png("%s%s.png" % [out, name])
	print("PROBE bild ", name)

func _zoom(mode: int) -> void:
	var rig := game.get("camera_rig") as CameraRig
	rig.set_tilt_locked(true)
	rig.tilt_offset = Vector2.ZERO
	if mode == CameraRig.Mode.OVERVIEW:
		rig.zoom_out()
	else:
		rig.zoom_to(mode)
	for i in 600:
		if not rig.is_animating:
			break
		await process_frame
	await _wait(0.1)

## Hält diesen Stand für alle Anzeigen fest.
func _show(state: Dictionary) -> void:
	game.set("_stage_held", state)
	await process_frame
	(game.get("boss_board") as BossBoardBody).settle_hard()
	await _wait(0.2)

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

## Der Zeiger auf einem Punkt der Hub-Seite (eigene Pixel der Heimseite), dann ein Bild.
func _hover(at: Vector2, name: String) -> void:
	game.set("probe_pointer", _pointer_for(at + hub.home.get_global_rect().position))
	await _wait(0.3)
	print("PROBE %s trifft '%s'" % [name, hub.home.spot])
	await _shot(name)
	game.set("probe_pointer", PARKED)

func _play(brief: bool) -> void:
	seed(11)
	Engine.time_scale = 3.0
	await _wait(2.0)
	game.call("_on_title_new_game")
	for i in 900:
		if not (game.get("title_view") as Control).visible:
			break
		await process_frame
	await _wait(2.0)
	hub = (game.get("table_screen") as TableScreen).hub
	game.set("probe_pointer", PARKED)
	game.call("_start_stage")
	await _wait(2.5)
	await _zoom(CameraRig.Mode.HUB)
	var stands := {"1_frueh": StageFixture.early(), "2_boss": StageFixture.boss(), "3_spaet": StageFixture.late(), "4_gewonnen": StageFixture.won()}
	for name: String in stands:
		await _show(stands[name])
		await _shot(name)
	if not brief:
		await _details()
	print("PROBE fertig")
	quit()

func _details() -> void:
	await _show(StageFixture.late())
	var plan := hub.home.plan()
	for part: String in ["lamps", "register", "hands"]:
		await _hover((plan[part] as Rect2).get_center(), "5_zeiger_" + part)
	await _hover((plan["plates"][3] as Rect2).get_center(), "5_zeiger_viertel")
	await _hover(hub.home.loot_point(7), "5_zeiger_stueck")
	await _zoom(CameraRig.Mode.PIT)
	await _shot("6_von_der_grube")
	await _zoom(CameraRig.Mode.OVERVIEW)
	await _shot("6_uebersicht")
	await _zoom(CameraRig.Mode.HUB)
	# Zwölf Bits fliegen noch: jede Landung hebt das Register, das volle zündet eine Lampe.
	var board := game.get("boss_board") as BossBoardBody
	var before := StageFixture.late()
	before["hub"]["bits"] -= 12
	await _show(before)
	board.hold(12)
	game.set("_stage_held", StageFixture.late())
	await _wait(0.1)
	Engine.time_scale = 1.0
	await _shot("7_bits_0")
	for i in 12:
		board.arrive(1)
		await _wait(0.06)
		if i in [3, 5, 11]:
			await _shot("7_bits_%d" % (i + 1))
	await _wait(0.6)
	await _shot("7_bits_ruhe")
	await _show(StageFixture.state(12, 30 * 16 + 9, {}, 4))
	await _shot("8_boss_80")
