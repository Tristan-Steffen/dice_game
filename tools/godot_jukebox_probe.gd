extends SceneTree
## Sichtprobe der JUKEBOX in der Ecke oben rechts. Aufruf:
##   Godot --path . --resolution 1600x900 --position 4000,2400 --quit-after 2400 \
##     --script tools/godot_jukebox_probe.gd
## Bilder: E:/Generated Images/Fumble/jukebox_spiel_2026-12-04/

const OUT := "E:/Generated Images/Fumble/jukebox_spiel_2026-12-04/"
const VIEWS := ["uebersicht", "oben", "schraeg", "station"]

var game: Node
var cam: Camera3D
var started := false
var step := 0
var wait := 0

func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	game = (load("res://scenes/scene_root.tscn") as PackedScene).instantiate()
	root.add_child(game)
	current_scene = game
	cam = Camera3D.new()
	cam.near = 1.0
	cam.far = 2000.0
	root.add_child(cam)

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
	if wait < 8:
		return false
	wait = 0
	if step > 0:
		root.get_texture().get_image().save_png(OUT + "%d_%s.png" % [step, VIEWS[step - 1]])
	if step >= VIEWS.size():
		return true
	var inner := TableBodyView.inner_rect()
	var corner := Vector3(inner.end.x, 0.0, inner.end.y)
	cam.fov = 40.0
	match step:
		0:
			(game.get("camera_rig") as Camera3D).current = true
		1:
			var t := corner + Vector3(-14.0, 0.0, -14.0)
			cam.look_at_from_position(t + Vector3(0, 95, 0), t, Vector3(1, 0, 0))
			cam.current = true
		2:
			var t := corner + Vector3(-6.0, 6.0, -6.0)
			cam.look_at_from_position(t + Vector3(-55, 45, -40), t, Vector3.UP)
			cam.current = true
		3:
			var rig := game.get("camera_rig") as CameraRig
			(game.get("music_director") as MusicDirector).toggle_enabled(1)
			if "JUKEBOX" in CameraRig.Mode:
				rig.current = true
				rig.zoom_to(CameraRig.Mode.get("JUKEBOX"))
				wait = -90
	step += 1
	return false
