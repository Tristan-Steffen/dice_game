extends SceneTree
## Sichtprobe der WANNE: Übersicht, Charm-Station und die Wand nah (hinten, links, Ecke, vorn, Fuge).
##   Godot --path . --resolution 1280x720 --position 4000,2400 --quit-after 1500 \
##     --script tools/godot_table_wall_probe.gd -- <ordner>

var out_dir := "E:/Generated Images/Fumble/tisch_wand_2026-12-22/"
var game: Node
var cam: Camera3D
var step := -1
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
	var r := TableBodyView.inner_rect()
	var c := r.get_center()
	var e := r.end
	var p := r.position
	# Name, Auge, Ziel; ohne Auge die Kamera des Spiels.
	shots = [["uebersicht", null, null], ["charms", CameraRig.Mode.CHARMS, null],
		["ganz", Vector3(p.x - 60, 75, c.y - 20), Vector3(c.x, 0, c.y)],
		["hinten", Vector3(e.x - 34, 20, c.y - 34), Vector3(e.x, 4, c.y - 48)],
		["links", Vector3(c.x - 8, 20, p.y + 34), Vector3(c.x + 4, 4, p.y)],
		["ecke", Vector3(e.x - 38, 24, p.y + 38), Vector3(e.x - 3, 4, p.y + 3)],
		["vorn", Vector3(p.x + 34, 22, c.y + 8), Vector3(p.x, 1, c.y)],
		["fuge", Vector3(c.x + 4, 6, p.y + 13), Vector3(c.x + 8, 1.5, p.y)],
		["boss", CameraRig.Mode.CHARMS, null]]

func _process(_d: float) -> bool:
	var s := Time.get_ticks_msec() / 1000.0
	var rig := game.get("camera_rig") as CameraRig
	if step == -1:
		if s > 2.5:
			game.call("_on_title_new_game")
			step = 0
		return false
	if step == 0:
		if s > 5.5:
			cam = Camera3D.new()
			cam.fov = 50.0
			root.add_child(cam)
			step = 1
			at = s
			print("Anzeige y ", (game.get("table_screen") as TableScreen).get("_surface_y"))
		return false
	if step == 1:
		if shots.is_empty():
			return true
		var shot: Array = shots[0]
		if shot[0] == "boss":
			rig.current = true
			(game.get("run") as GameRun).in_boss_round = true
		if shot[1] is Vector3:
			cam.look_at_from_position(shot[1], shot[2], Vector3.UP)
			cam.current = true
		elif shot[1] != null:
			rig.zoom_to(shot[1])
		at = s
		step = 2
	elif s - at > (1.6 if shots[0][1] is int else 0.35):
		root.get_texture().get_image().save_png(out_dir + shots.pop_front()[0] + ".png")
		step = 1
	return false
