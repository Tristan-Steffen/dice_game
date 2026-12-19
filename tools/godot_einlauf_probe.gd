extends SceneTree
## Sichtprobe der drei EINLAUF-Formen (Schlitz, Düse, Naht) am echten Tisch: je Form in Ruhe, beim
## Ausrollen und beim Fallen. Aufruf:
##   Godot --path . --resolution 1280x720 --position 4000,2400 --quit-after 9000 \
##     --script tools/godot_einlauf_probe.gd
## Bilder: E:/Generated Images/Fumble/einlauf_2026-12-19/

const OUT := "E:/Generated Images/Fumble/einlauf_2026-12-19/"

var game: Node
var run: GameRun

func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	game = (load("res://scenes/scene_root.tscn") as PackedScene).instantiate()
	root.add_child(game)
	current_scene = game
	_play.call_deferred()

func _wait(sec: float) -> void:
	await create_timer(sec).timeout

func _shot(name: String) -> void:
	root.get_texture().get_image().save_png(OUT + name + ".png")
	print("PROBE bild %s" % name)

func _until(cond: Callable, limit := 3000) -> bool:
	for i in limit:
		if cond.call():
			return true
		await process_frame
	return false

func _play() -> void:
	await _wait(2.5)
	game.call("_on_title_new_game")
	await _until(func() -> bool: return not (game.get("title_view") as Control).visible)
	await _wait(2.0)
	run = game.get("run")
	(game.get("camera_rig") as CameraRig).set_tilt_locked(true)
	game.set("probe_pointer", Vector2(640, 715))
	game.call("_zoom_to_mode", CameraRig.Mode.PIT)
	await _wait(CameraRig.ZOOM_DURATION + 0.4)
	var floor: PotFloorBody = game.get("pot_floor")
	for style in PotFloorBody.INLET_NAMES.size():
		var name := "%d_%s" % [style + 1, PotFloorBody.INLET_NAMES[style]]
		floor.set_inlet_style(style)
		run.pot.crystals = {Pot.TIER_PLAIN: 12, Pot.TIER_RARE: 2, Pot.TIER_JACKPOT: 0}
		game.call("_pot_hard")
		await _wait(0.6)
		_shot(name + "_ruhe")
		var receipt := run.pot.deposit(3, 1.5)
		game.call("_play_pot_deposits", [receipt] as Array[Dictionary])
		await _wait(0.3)
		_shot(name + "_rollt")
		await _wait(0.35)
		_shot(name + "_faellt")
		await _wait(3.0)
	floor.set_inlet_style(PotFloorBody.INLET_SLOT)
	quit()
