extends SceneTree
## Sichtprobe: Info-Schirm unter den Tasten (Würfel, Seite, Seelen-Vergleich, Text) und das
## Debug-Menü „Stationen“ mit echtem Knopfweg.
##   Godot --path . --resolution 1280x720 --position 4000,2400 --quit-after 5000 \
##     --script tools/godot_station_info_probe.gd

const OUT := "E:/Generated Images/Fumble/stationen_senkrecht_2026-12-15/info/"

var game: Node
var cam: Camera3D
var frame := -300
var started := false

func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	game = (load("res://scenes/scene_root.tscn") as PackedScene).instantiate()
	root.add_child(game)
	current_scene = game
	cam = Camera3D.new()
	cam.far = 2000.0
	root.add_child(cam)

func _look(rect: Rect2, dist: float) -> void:
	var screen: TableScreen = game.get("table_screen")
	var at := screen.pixel_to_world(rect.get_center())
	cam.fov = 34.0
	cam.look_at_from_position(at + Vector3(-0.2, 1.0, 0.0).normalized() * dist, at, Vector3.RIGHT)
	cam.current = true

func _click(control: Control) -> void:
	var screen: TableScreen = game.get("table_screen")
	var at := (game.get("camera_rig") as Camera3D).unproject_position(
		screen.pixel_to_world(control.get_global_rect().get_center()))
	print("KLICK %s bei %s" % [control.name, at])
	for pressed in [true, false]:
		var move := InputEventMouseMotion.new()
		move.position = at
		move.global_position = at
		root.push_input(move, true)
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = pressed
		event.position = at
		event.global_position = at
		root.push_input(event, true)

func _entry(hub: HubView, text: String) -> Button:
	for node in hub.debug_menu.find_children("*", "Button", true, false):
		if (node as Button).text == text:
			return node
	return null

func _shot(name: String) -> void:
	root.get_texture().get_image().save_png(OUT + name + ".png")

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
	var bench: PressBenchView = screen.workshop_window.bench
	var run: GameRun = game.get("run")
	var die := run.owned_pool[2]
	match frame:
		-200:
			_shot("7_leiterbahn")
			_click(screen.hub.page_debug_button)
		-180:
			_shot("8_menue")
			_click(_entry(screen.hub, "Stationen"))
		-160:
			_shot("9_liste")
			_click((game.get("debug_stations") as DebugStationsView).buttons[Station.RESHAPER])
		-20:
			print("KLICKWEG Station='%s' Modus=%s (Werkstatt %s)" % [run.station,
				(game.get("camera_rig") as CameraRig).mode, CameraRig.Mode.WORKSHOP])
			_shot("10_werkstatt")
		1:
			die.essence_id = Essence.ARGON
			die.materials[0] = DieMaterial.all()[0].id
			game.call("_go_to_bench_block", 0)
		200:
			game.set_process(false)
			_look(bench.info_rect(), 22.0)
			bench.show_die_info(die)
		215:
			_shot("1_wuerfel")
			bench.show_die_info(die, 0)
		230:
			_shot("2_seite")
			var after := die.instantiate()
			after.essence_id = Essence.all()[5].id
			bench.show_soul_compare(die, after, "Ersetzt Argon")
		245:
			_shot("3_seele")
			bench.show_text_info({"title": "Station", "sub": "Umpräger",
				"body": "Die Wirkung eines Stempels geht auf die Form eines anderen.", "action": "Klick: ausführen"})
		260:
			_shot("4_text")
			game.set_process(true)
			screen.hub.debug_stations_requested.emit()
			_look(screen.hub.get_global_rect(), 52.0)
		275:
			_shot("5_liste")
			var list: DebugStationsView = game.get("debug_stations")
			for id: String in Station.IDS + [""]:
				run.station_used_this_round = true
				(list.buttons[id] as Button).pressed.emit()
				print("DEBUG '%s' -> '%s' benutzt=%s" % [id, run.station, run.station_used_this_round])
		290:
			print("MASS Bank %s Info %s Bucht %s Lager %s" % [bench.part_rect("bench"), bench.info_rect(), screen.workshop_window.station_rect_global(), screen.workshop_window.drum_frame["store"]])
			print("PROBE fertig")
			return true
	return false
