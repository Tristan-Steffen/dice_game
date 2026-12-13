extends SceneTree
## Sichtprobe STEMPEL sind KÖRPER: Werkstatt weit, Brett nah mit drei angedockten und einem
## gehaltenen Stempel, flacher Winkel, Dock gefüllt. Aufruf:
##   Godot --path . --resolution 1280x720 --position 4000,2400 --quit-after 1800 \
##     --script tools/godot_stamp_bench_probe.gd

const OUT := "E:/Generated Images/Fumble/stempel_koerper_spiel_2026-12-13/"
const SETTLE := 50
const CAP := 200

var game: Node
var cam: Camera3D
var started := false
var step := 0
var wait := 0
var ready_at := -1
var uids: Array[int] = []

func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	game = (load("res://scenes/scene_root.tscn") as PackedScene).instantiate()
	root.add_child(game)
	current_scene = game
	cam = Camera3D.new()
	cam.near = 0.3
	cam.far = 2000.0
	root.add_child(cam)

func _screen() -> TableScreen:
	return game.get("table_screen")

func _bench() -> PressBenchView:
	return _screen().press_bench

func _run() -> GameRun:
	return game.get("run")

func _shot(name: String) -> void:
	root.get_texture().get_image().save_png(OUT + name + ".png")

## Karten mit festen Formen: Linie 3, Winkel 3, Punkt, Paar (gehalten), drei fürs Dock.
func _grant_cards() -> void:
	var shapes := [BossStamp.LINIE3, BossStamp.WINKEL3, BossStamp.PUNKT, BossStamp.PAAR,
		BossStamp.PUNKT, BossStamp.PAAR, BossStamp.PUNKT]
	var sorts := [0, 1, 0, 1, 0, 0, 1]
	for i in shapes.size():
		var pack := Pack.number_pack() if sorts[i] == 0 else Pack.material_pack()
		var cells: Array = []
		var template: Array = pack.stamp.cells if pack.stamp != null else []
		for k in (BossStamp.SHAPES[shapes[i]] as Array).size():
			cells.append(StampNet.value_cell(2 + i) if sorts[i] == 0 or template.is_empty()
				else template[0]["cell"])
		pack.stamp = BossStamp.make(shapes[i], cells)
		pack.charges = 2
		pack.charges_max = 3
		uids.append(_run().grant_pack(pack).pack_uid)

func _over(col: int, row: int) -> Vector2:
	return _bench().board_cell_rect(Vector2i(col, row)).get_center()

func _dock_board(i: int, col: int, row: int) -> void:
	var workshop: WorkshopView = _screen().workshop_window
	workshop.slot_pack(uids[i])
	_bench().hover_at(_over(col, row))
	_bench().click(_over(col, row))

func _dock_dock(i: int) -> void:
	var workshop: WorkshopView = _screen().workshop_window
	workshop.slot_pack(uids[i])
	var at := _bench().dock_grid_rect().get_center()
	_bench().hover_at(at)
	_bench().click(at)

func _look(target: Vector3, dir: Vector3, dist: float, fov: float) -> void:
	cam.fov = fov
	cam.look_at_from_position(target + dir.normalized() * dist, target, Vector3.RIGHT)
	cam.current = true

func _board_center() -> Vector3:
	return _screen().pixel_to_world(_bench().board_rect().get_center())

func _measure(label: String) -> void:
	var bench := _bench()
	var view := root.get_viewport().get_camera_3d()
	var at := _board_center()
	var shift := Vector3(0.0, 0.0, bench.cell_size() / _screen().pixels_per_world())
	var px := view.unproject_position(at).distance_to(view.unproject_position(at + shift))
	print("  kamera modus %d, eigene %s" % [(game.get("camera_rig") as CameraRig).mode, cam.current])
	print("MASS %s: zelle %.1f display-px = %.1f bildschirm-px" % [label, bench.cell_size(), px])
	print("  bank %s brett %s dock %s (%d spalten) matrix %s info %s" % [bench.part_rect("bench"),
		bench.board_rect(), bench.dock_rect(), bench.dock_cols(), bench.matrix_rect(), bench.info_rect()])
	print("  plan %d, fehler '%s', hand %s, stempel %d" % [bench.plan().size(), bench.error_text(),
		bench.held().get("over", "-"), (game.get("_bench_stamps") as Dictionary).size()])
	for entry in bench.laid():
		var pack := _run().pack_by_uid(int(entry["uid"]))
		print("  liegt %s %s: %s" % [entry["seat"], entry["cells"], Pack.stamp_line(pack)])
	for slot in 6:
		print("  spalte %d geändert %s" % [slot, bench.changed_faces(slot)])

func _steps() -> Array:
	var bench := _bench()
	return [
		["1_werkstatt_weit", func() -> void:
			game.call("_zoom_to_mode", CameraRig.Mode.WORKSHOP, true)
			game.call("_go_to_bench_block", 0)
			(game.get("camera_rig") as CameraRig).zoom_to(CameraRig.Mode.WORKSHOP)
			(game.get("camera_rig") as CameraRig).zoom_workshop_wide(),
			func() -> bool:
				var rig: CameraRig = game.get("camera_rig")
				if rig.mode != CameraRig.Mode.WORKSHOP and not rig.is_animating:
					game.call("_zoom_to_mode", CameraRig.Mode.WORKSHOP, true)
				return rig.mode == CameraRig.Mode.WORKSHOP and not rig.is_animating],
		["2_brett_nah", func() -> void:
			game.call("_go_to_bench_block", 0)
			print("  block %d, stehend %s" % [bench.block_row(), game.get("_pool_standing")])
			_grant_cards()
			_dock_board(0, 1, 1)
			_dock_board(1, 3, 3)
			_dock_board(2, 5, 0)
			(_screen().workshop_window as WorkshopView).slot_pack(uids[3])
			bench.hover_at(_over(0, 4))
			_look(_board_center(), Vector3(-0.35, 1.0, 0.0), 26.0, 34.0),
			func() -> bool: return bench.laid().size() == 3 and not bench.held().is_empty()],
		["3_flach", func() -> void:
			_look(_board_center(), Vector3(-1.0, 0.55, 0.25), 24.0, 34.0),
			func() -> bool: return true],
		["4_dock_gefuellt", func() -> void:
			bench.drop_held()
			bench.return_laid()
			_dock_dock(4)
			_dock_dock(5)
			_dock_dock(6)
			_look(_screen().pixel_to_world(bench.dock_rect().get_center()), Vector3(-0.4, 1.0, 0.0), 34.0, 34.0),
			func() -> bool: return bench.dock_count() == 3],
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
			print("ZEITÜBERSCHREITUNG %s" % name)
	if ready_at >= 0 and wait - ready_at >= SETTLE:
		_measure(name)
		_shot(name)
		step += 1
		wait = 0
	return false
