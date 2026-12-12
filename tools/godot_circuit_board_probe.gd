extends SceneTree
## Sichtprobe des SCHALTFELDS im echten Spiel: drei Akt-Schaltungen und eine dauerhafte,
## Übersicht, Station CHIPS (mit Zeiger über R1), Nahsicht, Lieferung und Löten. Aufruf:
##   Godot --path . --resolution 1280x720 --position 4000,2400 --quit-after 900 \
##     --script tools/godot_circuit_board_probe.gd
## Bilder: E:/Generated Images/Fumble/schaltfeld_spiel_2026-12-12/

const OUT := "E:/Generated Images/Fumble/schaltfeld_spiel_2026-12-12/"
const FORWARD := Vector3(0.2588, -0.9659, 0.0)

var game: Node
var cam: Camera3D
var frame := 0
var start := -1

func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	game = (load("res://scenes/scene_root.tscn") as PackedScene).instantiate()
	root.add_child(game)
	current_scene = game
	cam = Camera3D.new()
	cam.near = 0.3
	cam.far = 2000.0
	cam.fov = 40.0
	root.add_child(cam)

func _shot(name: String) -> void:
	root.get_texture().get_image().save_png(OUT + name + ".png")

func _run() -> GameRun:
	return game.get("run")

func _board() -> CircuitBoardBody:
	return game.get("circuit_board")

func _fill() -> void:
	var run := _run()
	run.akt_circuits = [Circuit.ASH_PAYS, "", Circuit.SECOND_PRESS, Circuit.FREE_REROLL, ""] as Array[String]
	run.permanent_circuits = [Circuit.family_id(Circuit.WAGE, Circuit.WAGE_HAND), "", "", ""] as Array[String]

func _overview() -> void:
	var screen: TableScreen = game.get("table_screen")
	var t := screen.pixel_to_world(Vector2(TableScreen.RESOLUTION) * 0.5)
	cam.look_at_from_position(t - FORWARD * 118.0, t, Vector3(1, 0, 0))
	cam.current = true

func _near() -> void:
	var t := _board().global_position
	cam.look_at_from_position(t + Vector3(-12.0, 13.0, 3.0), t + Vector3(-1.0, 0.0, 0.0), Vector3.UP)
	cam.current = true

func _hover_r1() -> void:
	var rig_cam: Camera3D = game.get("camera_rig")
	var at := _board().global_transform * _board().socket_center(0, false)
	var motion := InputEventMouseMotion.new()
	motion.position = rig_cam.unproject_position(at + Vector3.UP * 0.7)
	motion.global_position = motion.position
	root.push_input(motion)

func _process(_delta: float) -> bool:
	frame += 1
	if frame == 30:
		game.call("_on_title_new_game")
	if start < 0:
		var rig: CameraRig = game.get("camera_rig")
		if frame > 120 and not rig.is_animating:
			start = frame
			_fill()
			game.set("_circuit_hard", true)
			game.call("_zoom_to_mode", CameraRig.Mode.CHIPS)
		return frame > 880
	match frame - start:
		90:
			_hover_r1()
		100:
			_shot("2_station_chips")
			print("INFO ", _board().info_title(), " | ", _board().info_text())
			var ts: TableScreen = game.get("table_screen")
			var rig_cam: Camera3D = game.get("camera_rig")
			var mp := rig_cam.unproject_position(_board().global_transform * _board().socket_center(0, false)
				+ Vector3.UP * 0.7)
			var px: Vector2 = game.call("_screen_pixel", mp)
			var w := ts.circuit_board_window
			print("DBG mouse ", mp, " px ", px, " win ", w.position, " vis ", w.visible, " hit ",
				w.socket_at(px - w.position), " r0 ", w.part_px("socket_r0"))
			print("DBG info ", CircuitBoardView.socket_info(_run().circuit_board_state(), w.socket_at(px - w.position)))
			_overview()
		120:
			_shot("1_uebersicht")
			_near()
		140:
			_shot("3_nah")
			# Lieferung: R2 kommt als Licht und steigt an der Kontaktleiste.
			var before := _run().akt_circuits.duplicate()
			_run().akt_circuits[1] = Circuit.OVERSHOOT
			game.call("_deliver_new_circuits", before)
		150:
			_shot("4_lieferung_unterwegs")
		200:
			_shot("5_lieferung_steigt")
		240:
			_shot("6_lieferung_steht")
			_run().solder_pending = true
			_run().solder(2)
		262:
			_shot("7_loeten_bogen")
		290:
			_shot("8_loeten_klammern")
		330:
			_shot("9_geloetet")
			print("CARTS ", _board().cart_count())
			return true
	return false
