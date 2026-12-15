extends SceneTree
## Sichtprobe: Luft zwischen den Stationen - Übersicht und Werkstatt-Weitsicht samt Maßen.
##   Godot --path . --resolution 1280x720 --position 4000,2400 --quit-after 5000 \
##     --script tools/godot_table_air_probe.gd -- <name>

const OUT := "E:/Generated Images/Fumble/tisch_luft_2026-12-15/"

var game: Node
var tag := "lauf"
var frame := -1
var started := false

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		tag = args[0]
	DirAccess.make_dir_recursive_absolute(OUT)
	game = (load("res://scenes/scene_root.tscn") as PackedScene).instantiate()
	root.add_child(game)
	current_scene = game

func _shot(name: String) -> void:
	root.get_texture().get_image().save_png(OUT + tag + "_" + name + ".png")

func _process(_delta: float) -> bool:
	var ms := Time.get_ticks_msec()
	if not started:
		if ms > 2500:
			started = true
			game.call("_on_title_new_game")
		return false
	if ms < 12500:
		return false
	frame += 1
	var screen: TableScreen = game.get("table_screen")
	var rig: CameraRig = game.get("camera_rig")
	rig.tilt_locked = true
	match frame:
		5:
			(game.get("run") as GameRun).station = Station.RESHAPER
			rig.zoom_out()
		150:
			_shot("uebersicht")
			_measure(screen, rig)
			game.call("_zoom_to_mode", CameraRig.Mode.WORKSHOP)
		330:
			_shot("werkstatt")
			print("PROBE fertig")
			return true
	return false

func _measure(screen: TableScreen, rig: CameraRig) -> void:
	var ppw := screen.pixels_per_world()
	var layout: Dictionary = screen.workshop_window.drum_frame
	var bank: Dictionary = layout["bank"]
	var rects := {
		"Theke": screen.secret_shop_window.get_global_rect(),
		"Hub": screen.hub.get_global_rect(),
		"Pool": game.get("_pool_row_px"),
		"Brett": bank["board"], "Tasten": bank["keys"], "Matrix": bank["matrix"],
		"Info": bank["info"], "Lager": layout["store"], "Bucht": layout["station"],
	}
	for key: String in rects:
		var r: Rect2 = rects[key]
		var a := rig.unproject_position(screen.pixel_to_world(r.position))
		var b := rig.unproject_position(screen.pixel_to_world(r.end))
		print("MASS %-7s x %.1f-%.1f y %.1f-%.1f | Welt %.2f x %.2f | Bild %s - %s" % [key,
			r.position.x, r.end.x, r.position.y, r.end.y, r.size.x / ppw, r.size.y / ppw, a, b])
