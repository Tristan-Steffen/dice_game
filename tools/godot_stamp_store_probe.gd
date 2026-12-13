extends SceneTree
## Sichtprobe STEMPELLAGER (Welle 3): Werkstatt weit, Lager nah vorn und am Ende, ein Stempel in
## der Hand über dem Brett (sein Platz bleibt frei), flacher Winkel an der Haube mit einem 4 × 4,
## der über die Fensterkante ragt. Aufruf:
##   Godot --path . --resolution 1280x720 --position 4000,2400 --quit-after 2400 \
##     --script tools/godot_stamp_store_probe.gd

const OUT := "E:/Generated Images/Fumble/stempellager_spiel_2026-12-13/"
const SETTLE := 45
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

func _workshop() -> WorkshopView:
	return _screen().workshop_window

func _store() -> StampStoreView:
	return _workshop().store()

func _run() -> GameRun:
	return game.get("run")

func _shot(name: String) -> void:
	root.get_texture().get_image().save_png(OUT + name + ".png")

func _card(shape: String, sort: int) -> void:
	var pack: Pack
	match sort:
		1:
			pack = Pack.material_pack()
		2:
			pack = Pack.dice_mod_pack()
		_:
			pack = Pack.number_pack()
	var template: Array = pack.stamp.cells if pack.stamp != null else []
	var cells: Array = []
	for k in (BossStamp.SHAPES[shape] as Array).size():
		cells.append(template[k % template.size()]["cell"] if not template.is_empty()
			else StampNet.value_cell(3))
	pack.stamp = BossStamp.make(shape, cells)
	pack.charges = 2
	pack.charges_max = 3
	uids.append(_run().grant_pack(pack).pack_uid)

func _grant() -> void:
	for spec in [[BossStamp.RING4, 0], [BossStamp.RING3, 0], [BossStamp.LINIE3, 0],
			[BossStamp.PUNKT, 0], [BossStamp.KREUZ, 0], [BossStamp.WINKEL3, 0],
			[BossStamp.X3, 1], [BossStamp.PAAR, 1], [BossStamp.T4, 1], [BossStamp.RING3, 1],
			[BossStamp.L5, 2], [BossStamp.PUNKT, 2], [BossStamp.LINIE4, 2], [BossStamp.Y5, 2],
			[BossStamp.LINIE4, 0], [BossStamp.LINIE4, 0], [BossStamp.T5, 1], [BossStamp.U5, 1],
			[BossStamp.LINIE4, 2], [BossStamp.ECKE5, 2]]:
		_card(spec[0], spec[1])

func _look(target: Vector3, dir: Vector3, dist: float, fov: float) -> void:
	cam.fov = fov
	cam.look_at_from_position(target + dir.normalized() * dist, target, Vector3.RIGHT)
	cam.current = true

func _window_center() -> Vector3:
	return _screen().pixel_to_world(_workshop().store_window_rect().get_center())

func _measure(label: String) -> void:
	var store := _store()
	var view := root.get_viewport().get_camera_3d()
	var at := _window_center()
	var shift := Vector3(0.0, 0.0, store.cell / _screen().pixels_per_world())
	var px := view.unproject_position(at).distance_to(view.unproject_position(at + shift))
	var seen := 0
	for body: Variant in (game.get("store_stamps") as Dictionary).values():
		if body is Node3D and (body as Node3D).visible:
			seen += 1
	print("MASS %s: zelle %.1f display-px = %.1f bildschirm-px; lager %s fenster %s" % [label,
		store.cell, px, _workshop().store_rect_global(), _workshop().store_window_rect()])
	print("  stand %d / %d, spalten %d, körper %d sichtbar %d, abschnitte %s" % [store.scroll(),
		store.max_scroll(), store.cols_total(), (game.get("store_stamps") as Dictionary).size(), seen,
		store.sections()])

func _steps() -> Array:
	var rig: CameraRig = game.get("camera_rig")
	return [
		["1_werkstatt_weit", func() -> void:
			_grant()
			game.call("_zoom_to_mode", CameraRig.Mode.WORKSHOP, true)
			rig.zoom_workshop_wide(),
			func() -> bool:
				if rig.mode != CameraRig.Mode.WORKSHOP and not rig.is_animating:
					game.call("_zoom_to_mode", CameraRig.Mode.WORKSHOP, true)
				return rig.mode == CameraRig.Mode.WORKSHOP and not rig.is_animating],
		["2_lager_vorn", func() -> void:
			_look(_window_center(), Vector3(-0.45, 1.0, 0.0), 44.0, 40.0),
			func() -> bool: return true],
		["3_lager_ende", func() -> void:
			_store().set_scroll(_store().max_scroll()),
			func() -> bool: return _store().settled()],
		["4_in_der_hand", func() -> void:
			_store().set_scroll(0)
			_store().settle_scroll()
			game.call("_go_to_bench_block", 0)
			_workshop().slot_pack(uids[1])
			var bench := _screen().press_bench
			bench.hover_at(bench.board_cell_rect(Vector2i(2, 2)).get_center())
			var both := _workshop().store_window_rect().merge(bench.board_rect())
			_look(_screen().pixel_to_world(both.get_center()), Vector3(-0.3, 1.0, 0.0), 60.0, 40.0),
			func() -> bool: return not _screen().press_bench.held().is_empty()],
		["5_flach_haube", func() -> void:
			_screen().press_bench.drop_held()
			_store().set_scroll(2)
			var window := _workshop().store_window_rect()
			var edge := _screen().pixel_to_world(Vector2(window.position.x + _store().cell * 1.5,
				window.get_center().y))
			_look(edge, Vector3(-1.0, 0.45, -0.35), 16.0, 40.0),
			func() -> bool: return _store().settled()],
		["6_flach_ende", func() -> void:
			_store().set_scroll(_store().max_scroll())
			var window := _workshop().store_window_rect()
			var edge := _screen().pixel_to_world(Vector2(window.end.x - _store().cell * 1.5,
				window.get_center().y))
			_look(edge, Vector3(-1.0, 0.45, 0.35), 16.0, 40.0),
			func() -> bool: return _store().settled()],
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
