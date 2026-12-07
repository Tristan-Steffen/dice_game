extends SceneTree
## Sichtprobe VORRAT in BLÖCKEN: Werkstatt weit, Pool-Station, Fassung von oben und schräg,
## ein gegriffener Block. Aufruf (Name des Unterordners als Nutzer-Argument, Standard „nachher“):
##   Godot --path . --resolution 1280x720 --position 4000,2400 --quit-after 2400 \
##     --script tools/godot_pool_blocks_probe.gd -- vorher
## Bilder: E:/Generated Images/Fumble/vorrat_bloecke_2026-12-07/<name>/

var out := "E:/Generated Images/Fumble/vorrat_bloecke_2026-12-07/nachher/"
var game: Node
var started := false
var step := 0
var wait := 0
var _cam: Camera3D
var _rig_cam: Camera3D

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		out = "E:/Generated Images/Fumble/vorrat_bloecke_2026-12-07/%s/" % args[0]
	DirAccess.make_dir_recursive_absolute(out)
	game = (load("res://scenes/scene_root.tscn") as PackedScene).instantiate()
	root.add_child(game)
	current_scene = game

func _shot(name: String) -> void:
	root.get_texture().get_image().save_png(out + name + ".png")

func _detail(at: Vector3, look := Vector3.ZERO) -> void:
	var frame: Node3D = game.get("pool_feeder_frame")
	if _rig_cam == null:
		_rig_cam = root.get_viewport().get_camera_3d()
	if _cam == null:
		_cam = Camera3D.new()
		_cam.fov = 40.0
		game.add_child(_cam)
	var center := frame.global_position + look
	_cam.global_position = center + at
	_cam.look_at(center, Vector3.UP)
	_cam.current = true

func _rig_view() -> void:
	if _rig_cam != null:
		_rig_cam.current = true

func _process(_delta: float) -> bool:
	var ms := Time.get_ticks_msec()
	if not started:
		if ms > 2500:
			started = true
			game.call("_on_title_new_game")
		return false
	if ms < 12000:
		return false
	wait += 1
	if wait < 90:
		return false
	wait = 0
	match step:
		0:
			game.call("_zoom_to_mode", CameraRig.Mode.WORKSHOP)
		1:
			_shot("1_werkstatt_weit")
			game.call("_zoom_to_mode", CameraRig.Mode.POOL)
		2:
			_shot("2_pool_station")
			_detail(Vector3(-0.3, 26.0, 0.0))
		3:
			_shot("3_oben")
			_detail(Vector3(-14.0, 11.0, 0.0))
		4:
			_shot("4_schraeg")
			_rig_view()
			game.set("block_drag_row", 1)
			game.set("block_drag_over", 1)
		5:
			_shot("5_gegriffen")
			game.set("block_drag_row", -1)
			game.set("block_drag_over", -1)
		_:
			return true
	step += 1
	return false
