extends SceneTree
## Nahaufnahmen der Jukebox-Front: wo Schirm-Gehäuse auf den Boden und an die Wände trifft.
##   Godot --path . --resolution 1600x900 --position 4000,2400 --quit-after 1500 \
##     --script tools/godot_jukebox_detail_probe.gd -- <ordner>

var out_dir := "E:/Generated Images/Fumble/jukebox_feinschliff_2026-12-05/"
var game: Node
var jb: JukeboxView
var cam: Camera3D
var phase := 0
var at := 0.0
var shots: Array = []

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		out_dir = args[0].trim_suffix("/") + "/"
	DirAccess.make_dir_recursive_absolute(out_dir)
	game = (load("res://scenes/scene_root.tscn") as PackedScene).instantiate()
	root.add_child(game)
	current_scene = game

func _look(eye_local: Vector3, aim_local: Vector3) -> void:
	var eye := jb.to_global(eye_local)
	cam.global_transform = Transform3D(Basis.looking_at(jb.to_global(aim_local) - eye, Vector3.UP), eye)

func _process(_d: float) -> bool:
	var s := Time.get_ticks_msec() / 1000.0
	match phase:
		0:
			if s > 2.5:
				game.call("_on_title_new_game")
				phase = 1
		1:
			if s > 8.0:
				jb = game.get("jukebox") as JukeboxView
				cam = Camera3D.new()
				cam.fov = 40.0
				root.add_child(cam)
				cam.current = true
				var o := JukeboxView.OUT
				var r := JukeboxView.ROW
				var mid := JukeboxView.screen_point(0.5, 0.0)
				var left := JukeboxView.screen_point(0.0, 0.3)
				var right := JukeboxView.screen_point(1.0, 0.3)
				var joint := JukeboxView.plane_point(Vector2(13.0, 2.2), JukeboxView.WALL_GAP, -1.0)
				var joint_r := JukeboxView.plane_point(Vector2(13.0, 2.2), JukeboxView.WALL_GAP, 1.0)
				shots = [
					["anschluss_links", joint + o * 11.0 + r * 6.0 + Vector3.UP * 6.0, joint],
					["anschluss_rechts", joint_r + o * 11.0 - r * 6.0 + Vector3.UP * 6.0, joint_r],
					["station", null, null],
					["boden_mitte", mid + o * 7.0 + Vector3.UP * 3.0, mid + Vector3.UP * 0.4],
					["ende_links", left + o * 7.0 - r * 1.0 + Vector3.UP * 3.5, left],
					["ende_rechts", right + o * 7.0 + r * 1.0 + Vector3.UP * 3.5, right],
					["uebersicht", JukeboxView.RING_AT + o * 30.0 + r * -10.0 + Vector3.UP * 16.0, JukeboxView.RING_AT + o * 9.0],
				]
				at = s
				phase = 2
		2:
			if shots.is_empty():
				return true
			if s - at > 0.6:
				var shot: Array = shots.pop_front()
				if shot[1] == null:
					cam.global_transform = jb.station_eye()
					cam.fov = (game.get("camera_rig") as Camera3D).fov
				else:
					cam.fov = 40.0
					_look(shot[1], shot[2])
				at = s
				phase = 3
				shots.push_front(shot)
		3:
			if s - at > 0.5:
				var shot: Array = shots.pop_front()
				root.get_texture().get_image().save_png(out_dir + shot[0] + ".png")
				at = s
				phase = 2
	return false
