extends SceneTree
## Sichtprobe: die Verbindung Ziffern-Matrix <-> Brett, in beide Richtungen. Der Zeiger geht als
## Pixel durch Kamera und _screen_pixel; die echte Maus bleibt unberührt.
##   Godot --path . --resolution 1280x720 --position 4000,2400 --quit-after 5000 \
##     --script tools/godot_matrix_link_probe.gd

const OUT := "E:/Generated Images/Fumble/matrix_verbindung_2026-12-15/"

var game: Node
var frame := -1
var started := false

func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	game = (load("res://scenes/scene_root.tscn") as PackedScene).instantiate()
	root.add_child(game)
	current_scene = game

func _point(pixel: Vector2, lift := 0.0) -> void:
	var screen: TableScreen = game.get("table_screen")
	var rig: CameraRig = game.get("camera_rig")
	var mouse := rig.unproject_position(screen.pixel_to_world(pixel) + Vector3.UP * lift)
	game.set_process(false)
	screen.press_bench.peek_block(-1)
	screen.press_bench.hover_at(game.call("_screen_pixel", mouse))
	game.call("_sync_bench_plates")

func _report(name: String) -> void:
	root.get_texture().get_image().save_png(OUT + name + ".png")
	var bench: PressBenchView = (game.get("table_screen") as TableScreen).press_bench
	var matrix := bench.get_node("Matrix") as BlockSummaryView
	print("STAND erlaubt ", game.call("_bench_dice_allowed"), " steht ", game.get("_pool_standing"),
		" Blüten ", (game.get("_bench_blooms") as Dictionary).size(), " Würfel im Flug ", (game.get("_bench_homing") as Dictionary).size())
	print("PROBE %s Sitz %d Ziffer %d Seiten %s" % [name, matrix.hovered_row(),
		matrix.hovered_digit(), bench.bay_state(0, 5).get("linked")])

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
	var run: GameRun = game.get("run")
	var bench: PressBenchView = (game.get("table_screen") as TableScreen).press_bench
	var matrix := bench.get_node("Matrix") as BlockSummaryView
	(game.get("camera_rig") as CameraRig).tilt_locked = true
	match frame:
		1:
			for face in 6:
				run.owned_pool[5].faces[face] = [5, 15, 4, 235, 1, 50][face]
			for seat in 5:
				for face in 6:
					run.owned_pool[seat].faces[face] = 1150 + seat + face
			game.call("_go_to_workshop")
		300:
			_point(bench.matrix_rect().position + matrix.cell_rect(5, 5).get_center())
		330:
			_report("1_matrix_zelle")
			_point(bench.net_cell_rect(5, 3).get_center(), PressBenchBody.SOCKEL)
		360:
			_report("2_platte")
			_point(bench.info_rect().get_center())
		390:
			_report("3_ruhe")
			return true
	return false
