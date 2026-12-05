extends SceneTree
## Sichtprobe des COVER-SCHIRMS der Jukebox von der Station: drei echte Songs, dann 24 samt Blättern.
##   Godot --path . --resolution 1600x900 --position 4000,2400 --quit-after 2400 \
##     --script tools/godot_jukebox_screen_probe.gd
## Bilder: E:/Generated Images/Fumble/jukebox_gehaeuse_2026-12-05/

const OUT_DIR := "E:/Generated Images/Fumble/jukebox_gehaeuse_2026-12-05/"

var game: Node
var jb: JukeboxView
var phase := 0
var at := 0.0

func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(OUT_DIR)
	game = (load("res://scenes/scene_root.tscn") as PackedScene).instantiate()
	root.add_child(game)
	current_scene = game

func _shot(name: String) -> void:
	root.get_texture().get_image().save_png(OUT_DIR + name + ".png")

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
				game.set("jukebox", null)
				var cam := Camera3D.new()
				cam.fov = (game.get("camera_rig") as Camera3D).fov
				root.add_child(cam)
				cam.global_transform = jb.station_eye()
				cam.current = true
				jb.set_hover(Vector2i(JukeboxView.KIND_COVER, 1))
				at = s
				phase = 2
		2:
			if s - at > 1.0:
				_shot("1_drei_songs")
				var names: Array[String] = []
				for i in 24:
					names.append(["Neon Lounge", "Cyberpunk Nights", "Neon Drive"][i % 3] if i < 3 else "Song %d" % (i + 1))
				jb.set_tracks(names)
				var off: Array[int] = [4, 11]
				jb.set_disabled(off)
				jb.set_hover(Vector2i(JukeboxView.KIND_LAMP, 4))
				at = s
				phase = 3
		3:
			if s - at > 1.0:
				_shot("2_viele_songs")
				jb.scroll(3)
				jb.set_hover(Vector2i(JukeboxView.KIND_NEXT, -1))
				at = s
				phase = 4
		4:
			if s - at > 0.08 and phase == 4:
				_shot("3_blaettern_mitten")
				phase = 5
		5:
			if s - at > 1.5:
				_shot("4_geblaettert")
				var cam := root.get_viewport().get_camera_3d()
				var eye := jb.station_eye()
				var side := jb.to_global(JukeboxView.RING_AT + JukeboxView.ROW * -14.0 + JukeboxView.OUT * 25.0 + Vector3.UP * 11.0)
				cam.global_transform = Transform3D(Basis.looking_at(jb.to_global(JukeboxView.RING_AT + JukeboxView.OUT * 10.0 + Vector3.UP * 2.0) - side, Vector3.UP), side)
				at = s
				phase = 6
		6:
			if s - at > 0.5:
				_shot("5_seite")
				return true
	return false
