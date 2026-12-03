extends SceneTree
## Sichtprobe der KARTEN-PRESSE im Labor: Karten wählen (Flug ins Labor), eine zurückholen,
## START, laufend.
## Aufruf:
##   Godot --path . --fixed-fps 60 --resolution 1280x720 --position 4000,2400 --quit-after 1200 \
##     --script tools/godot_labor_cards_probe.gd [-- <ausgabe-ordner>]
## Bilder: E:/Generated Images/Fumble/labor_karten_2026-12-03/<ordner>/*.png

const OUT := "E:/Generated Images/Fumble/labor_karten_2026-12-03/"

var game: Node
var frame := 0
var start := -1
var out := OUT
var uids: Array = []

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	out = OUT + (args[0] if not args.is_empty() else "spiel") + "/"
	DirAccess.make_dir_recursive_absolute(out)
	game = (load("res://scenes/scene_root.tscn") as PackedScene).instantiate()
	root.add_child(game)
	current_scene = game

func _shot(name: String) -> void:
	root.get_texture().get_image().save_png(out + name + ".png")
	print("SHOT ", name)

func _rig() -> CameraRig:
	return game.get("camera_rig")

func _process(_delta: float) -> bool:
	frame += 1
	if frame == 30:
		game.call("_on_title_new_game")
	if start < 0:
		if frame > 120 and not _rig().is_animating:
			start = frame
		return frame > 1150
	var t := frame - start
	var run: GameRun = game.get("run")
	match t:
		5:
			run.stress_tests_passed = 1
			run.open_labor()
			run.labor_job = null
			run.labor_station = Labor.KARTEN
			run.energy = run.energy_cap()
			var rng := RandomNumberGenerator.new()
			rng.seed = 7
			for pack in [Pack.number_pack(rng), Pack.multiplier_pack(rng), Pack.material_pack(rng), Pack.number_pack(rng)]:
				uids.append(run.grant_pack(pack).pack_uid)
			run.labor_changed.emit()
		40:
			_rig().zoom_to(CameraRig.Mode.WORKSHOP)
		120:
			game.call("_arm_labor_pick")
		200:
			_shot("1_werkstatt_vorher")
			for uid in uids:
				game.call("_stage_labor_card", uid)
		204:
			_shot("2_werkstatt_abflug")
		260:
			_shot("3_werkstatt_nachher")
			game.call("_finish_labor_pick")
		360:
			_shot("4_labor_gewaehlt")
		361:
			# Der echte Zeiger läßt sich off-screen nicht fälschen: der Abgleich ruht, die Probe zeigt.
			game.set_process(false)
			(game.get("labor_body") as LaborBody).set_hover_card(2)
		390:
			_shot("5_labor_karte_gezeigt")
			var lb: LaborBody = game.get("labor_body")
			lb.set_hover_card(-1)
			lb.set_hover_face(2)
		410:
			game.set_process(true)
		406:
			_shot("6_labor_ausgabe_zeiger")
			game.call("_unstage_labor_card", uids[1])
		421:
			_shot("7_labor_rueckflug")
		480:
			_shot("8_labor_eine_zurueck")
			game.call("_on_labor_start_pressed")
			var body: LaborBody = game.get("labor_body")
			body.settle_hard()
			game.call("_skip_labor_roll")
		560:
			_shot("9_labor_gestartet")
			return true
	return false

func _mouse(world: Vector3) -> void:
	var pos := _rig().unproject_position(world)
	var motion := InputEventMouseMotion.new()
	motion.position = pos
	motion.global_position = motion.position
	Input.parse_input_event(motion)
