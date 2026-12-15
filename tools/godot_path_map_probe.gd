extends SceneTree
## Sichtprobe LEITERBAHN (docs/plan_leiterbahn.md, Welle 2): die Hub-Seite zu Laufbeginn, mit
## gewähltem Knoten, nach drei Runden und als LÖTEN. Mißt den kleinsten Schriftgrad in
## Bildschirm-Pixeln. Aufruf:
##   Godot --path . --resolution 1280x720 --position 4000,2400 --quit-after 1800 \
##     --script tools/godot_path_map_probe.gd

const OUT := "E:/Generated Images/Fumble/leiterbahn_info_2026-12-15/"
const SETTLE := 50
const CAP := 600

var game: Node
var started := false
var step := 0
var wait := 0
var ready_at := -1
var reopened := false

func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	game = (load("res://scenes/scene_root.tscn") as PackedScene).instantiate()
	root.add_child(game)
	current_scene = game

func _run() -> GameRun:
	return game.get("run")

func _map() -> PathMapView:
	return game.get("path_map")

func _cam() -> CameraRig:
	return game.get("camera_rig")

func _ready_hub() -> bool:
	return _cam().mode == CameraRig.Mode.HUB and not _cam().is_animating and _map().visible

func _shot(name: String) -> void:
	root.get_texture().get_image().save_png(OUT + name + ".png")

## Kleinster Schriftgrad der Seite in Bildschirm-Pixeln: Display-px mal Bildschirm je Display.
func _measure(name: String) -> void:
	var screen: TableScreen = game.get("table_screen")
	var map := _map()
	var rect := map.get_global_rect()
	var a: Vector3 = screen.pixel_to_world(rect.position)
	var b: Vector3 = screen.pixel_to_world(rect.position + Vector2(rect.size.x, 0.0))
	var cam := root.get_camera_3d()
	var span := cam.unproject_position(a).distance_to(cam.unproject_position(b))
	var ratio := span / rect.size.x
	print("PROBE %s: Seite %.1f x %.1f Display-px, %.3f Bildschirm-px je Display-px, kleinste Schrift %.1f Display-px = %.1f Bildschirm-px" % [
		name, rect.size.x, rect.size.y, ratio, map.min_font_px(), map.min_font_px() * ratio])

func _play_rows(count: int) -> void:
	var run := _run()
	for i in count:
		var reach := run.path_reachable()
		if run.path_pending() and not reach.is_empty():
			run.take_path(reach[reach.size() - 1])
		run.round_points = run.effective_goal()
		run.advance_round()

func _steps() -> Array:
	return [
		["1_leiterbahn_start", func() -> void:
			# Längste Texte: die offene Seite muß von selbst nachziehen.
			var nodes: Array = _run().path_map["nodes"]
			nodes[0][1]["malus"] = DealClause.BETTING_TAX
			nodes[1][0]["malus"] = DealClause.SHELF_WARMER
			nodes[1][1]["circuit"] = Circuit.family_id(Circuit.COMBO_BASE, "four_kind_and_pair")
			nodes[2][2]["circuit"] = Circuit.family_id(Circuit.COMBO_MULT, "double_three_kind"),
			func() -> bool: return _ready_hub()],
		["1b_karte", func() -> void:
			var nodes: Array = _run().path_map["nodes"]
			nodes[0][1]["circuit"] = Circuit.family_id(Circuit.COMBO_MULT, "three_pairs")
			nodes[0][1]["malus"] = DealClause.FUSE_FAILURE
			_map().open(_run().path_view_state(), _run().circuit_board_state())
			_map().select(1),
			func() -> bool: return _ready_hub()],
		["2_knoten_gewaehlt", func() -> void:
			var reach := _run().path_reachable()
			_map().select(reach[1])
			_map().hover_at(_map().node_rect(2, 1).get_center()),
			func() -> bool: return _ready_hub()],
		["3_runde_4", func() -> void:
			_map().hover_at(Vector2(-1, -1))
			_map().sign_node()
			_play_rows(3)
			reopened = false,
			func() -> bool:
				# Erst wenn die Seite nach der Unterschrift fort ist, die nächste Runde aufschlagen.
				if not reopened:
					if String(game.get("_path_page_mode")) == PathMapView.MODE_NONE:
						reopened = true
						game.set("route_pending", true)
						game.call("_refresh_hub_info")
					return false
				if not (_ready_hub() and _map().mode == PathMapView.MODE_PATH):
					return false
				_map().select(_run().path_reachable()[0])
				return true],
		["4_loeten", func() -> void:
			_play_rows(2)
			var run := _run()
			run.solder_pending = not run.solder_candidates().is_empty()
			game.set("_solder_open", true),
			func() -> bool:
				if not (_ready_hub() and _map().is_solder()):
					return false
				_map().solder_select(_run().solder_candidates()[0])
				return true],
	]

func _process(_delta: float) -> bool:
	var ms := Time.get_ticks_msec()
	if not started:
		if ms > 2500:
			started = true
			game.call("_on_title_new_game")
		return false
	if ms < 12500:
		return false
	var steps := _steps()
	if step >= steps.size():
		print("PROBE fertig")
		return true
	var entry: Array = steps[step]
	var name := String(entry[0])
	if wait == 0:
		(entry[1] as Callable).call()
		ready_at = -1
	wait += 1
	if ready_at < 0 and ((entry[2] as Callable).call() or wait > CAP):
		ready_at = wait
		if wait > CAP:
			print("ZEITUEBERSCHREITUNG %s" % name)
	if ready_at >= 0 and wait - ready_at >= SETTLE:
		_measure(name)
		print("PROBE %s: info '%s'" % [name, _map().info_text().replace("\n", " | ")])
		_shot(name)
		step += 1
		wait = 0
	return false
