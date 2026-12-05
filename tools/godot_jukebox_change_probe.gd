extends SceneTree
## Sichtprobe des PLATTENWECHSLERS: Station JUKEBOX, ein Kartenklick, dann alle 0,3 s ein Bild.
##   Godot --path . --resolution 1600x900 --position 4000,2400 --quit-after 3000 \
##     --script tools/godot_jukebox_change_probe.gd
## Bilder: E:/Generated Images/Fumble/jukebox_wechsel_2026-12-04/

const OUT := "E:/Generated Images/Fumble/jukebox_wechsel_2026-12-04/"
const SHOTS := 50
const EVERY := 0.3

var game: Node
var started := false
var zoomed := false
var change_at := -1.0
var shot := 0

func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	game = (load("res://scenes/scene_root.tscn") as PackedScene).instantiate()
	root.add_child(game)
	current_scene = game

func _process(_delta: float) -> bool:
	var s := Time.get_ticks_msec() / 1000.0
	if not started:
		if s > 2.5:
			started = true
			game.call("_on_title_new_game")
		return false
	if s < 9.0:
		return false
	if not zoomed:
		zoomed = true
		var cam := Camera3D.new()
		cam.fov = (game.get("camera_rig") as Camera3D).fov
		root.add_child(cam)
		cam.global_transform = (game.get("jukebox") as JukeboxView).station_eye()
		cam.current = true
		return false
	if s < 12.0:
		return false
	if change_at < 0.0:
		var md := game.get("music_director") as MusicDirector
		md.jump_to(2 if md.track_index() != 2 else 1)
		change_at = s
		(game.get("jukebox") as JukeboxView).needle_down.connect(
			func(_slot: int) -> void: print("Nadel nach %.2f s" % (Time.get_ticks_msec() / 1000.0 - change_at)))
		return false
	if s - change_at >= shot * EVERY:
		root.get_texture().get_image().save_png(OUT + "f%02d.png" % shot)
		shot += 1
	return shot >= SHOTS
