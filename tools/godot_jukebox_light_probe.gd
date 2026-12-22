extends SceneTree
## Sichtprobe des Kathedralen-Lichts: Station in Ruhe, mitten im Plattenwechsel, mit neuem Song,
## dazu Rosette und Säule nah.
##   Godot --path . --resolution 1280x720 --position 4000,2400 --quit-after 3000 \
##     --script tools/godot_jukebox_light_probe.gd -- <ordner>

var out_dir := "E:/Generated Images/Fumble/jukebox_licht_2026-12-22/"
var game: Node
var jb: JukeboxView
var cam: Camera3D
var step := -2
var at := 0.0
var frames := 0
var since := 0

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		out_dir = args[0].trim_suffix("/") + "/"
	DirAccess.make_dir_recursive_absolute(out_dir)
	game = (load("res://scenes/scene_root.tscn") as PackedScene).instantiate()
	root.add_child(game)
	current_scene = game

func _look(eye: Vector3, aim: Vector3) -> void:
	cam.fov = 45.0
	var e := jb.to_global(eye)
	cam.global_transform = Transform3D(Basis.looking_at(jb.to_global(aim) - e, Vector3.UP), e)

func _shot(shot_name: String) -> void:
	root.get_texture().get_image().save_png(out_dir + shot_name + ".png")

func _process(_d: float) -> bool:
	var s := Time.get_ticks_msec() / 1000.0
	var o := JukeboxView.OUT
	var ring := JukeboxView.RING_AT
	frames += 1
	match step:
		-2:
			if s > 2.5:
				game.call("_on_title_new_game")
				step = -1
		-1:
			if s > 6.0:
				jb = game.get("jukebox") as JukeboxView
				cam = Camera3D.new()
				cam.fov = (game.get("camera_rig") as Camera3D).fov
				root.add_child(cam)
				cam.global_transform = jb.station_eye()
				cam.current = true
				at = s
				step = 0
		0:
			if s - at > 1.5:
				_shot("1_station")
				print("Pegel ", (game.get("music_director") as MusicDirector).music_levels(0.0))
				var md := game.get("music_director") as MusicDirector
				md.jump_to(3 if md.track_index() != 3 else 1)
				at = s
				step = 1
		1:
			if s - at > 3.0:
				_shot("2_wechsel")
				step = 2
		2:
			if s - at > 7.0:
				_shot("3_neuer_song")
				_look(ring + o * 9.0 + Vector3.UP * 12.0, ring - o * 8.5 + Vector3.UP * 13.6)
				at = s
				step = 3
		3:
			if s - at > 0.5:
				_shot("4_rosette")
				_look(ring + o * 14.0 + Vector3.UP * 9.0, ring + JukeboxView.ROW * 9.0 + Vector3.UP * 7.0)
				at = s
				step = 4
		4:
			if s - at > 0.5:
				_shot("5_saeule")
				_look(ring + o * 13.0 + Vector3.UP * 13.0, ring + Vector3.UP * 3.0)
				at = s
				step = 5
		5:
			if s - at > 0.5:
				_shot("6_trommel")
				cam.fov = (game.get("camera_rig") as Camera3D).fov
				cam.global_transform = jb.station_eye()
				DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
				at = s
				step = 6
		6, 8:
			# Bildzeit an der Station, erst mit, dann ohne Jukebox.
			if s - at > 0.5:
				frames = 0
				since = Time.get_ticks_usec()
				at = s
				step += 1
		7, 9:
			if s - at > 3.0:
				print("BILDZEIT %s: %.2f ms" % ["mit" if step == 7 else "ohne", (Time.get_ticks_usec() - since) / 1000.0 / frames])
				if step == 9:
					return true
				jb.visible = false
				at = s
				step = 8
	return false
