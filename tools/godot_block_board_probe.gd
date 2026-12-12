extends SceneTree
## Sichtprobe BLOCK-BRETT (Plan docs/plan_block_brett.md): sechs Würfel als Spalten, ein
## Stempel über zwei Würfel, ungültig am Rand, geheftet, Entladen, nach dem Prägen. Aufruf:
##   Godot --path . --resolution 1280x720 --position 4000,2400 --quit-after 1500 \
##     --script tools/godot_block_board_probe.gd

const OUT := "E:/Generated Images/Fumble/block_brett_2026-12-11/"
const SETTLE := 60
const CAP := 600

var game: Node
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

func _bench() -> PressBenchView:
	return (game.get("table_screen") as TableScreen).press_bench

func _cam() -> CameraRig:
	return game.get("camera_rig")

func _still() -> bool:
	return not _cam().is_animating

func _shot(name: String) -> void:
	root.get_texture().get_image().save_png(OUT + name + ".png")

func _card(shape: String, cell: Dictionary, charges: int) -> int:
	var run: GameRun = game.get("run")
	var pack := Pack.number_pack()
	var cells: Array = []
	for i in (BossStamp.SHAPES[shape] as Array).size():
		cells.append(cell)
	pack.stamp = BossStamp.make(shape, cells)
	pack.charges = charges
	pack.charges_max = charges
	return run.grant_pack(pack).pack_uid

func _lay(i: int) -> void:
	var workshop: WorkshopView = (game.get("table_screen") as TableScreen).workshop_window
	workshop.slot_pack(uids[i])

func _measure(label: String) -> void:
	var bench := _bench()
	var screen: TableScreen = game.get("table_screen")
	var cam := root.get_viewport().get_camera_3d()
	var at := screen.pixel_to_world(bench.get_global_rect().get_center())
	var shift := Vector3(0.0, 0.0, bench.cell_size() / screen.pixels_per_world())
	var px := cam.unproject_position(at).distance_to(cam.unproject_position(at + shift))
	print("MASS %s: bank %s brett %s zelle %.1f display-px = %.1f bildschirm-px, plan %d, fehler '%s'" % [
		label, bench.part_rect("bench"), bench.board_rect(), bench.cell_size(), px, bench.plan().size(),
		bench.error_text()])

func _steps() -> Array:
	var bench := _bench()
	return [
		["1_ruhe", func() -> void:
			game.call("_zoom_to_mode", CameraRig.Mode.WORKSHOP, true)
			game.call("_bench_show_block", 0),
			func() -> bool: return _cam().mode == CameraRig.Mode.WORKSHOP and _still()],
		["2_geist_zwei_wuerfel", func() -> void:
			(game.get("run") as GameRun).energy = 5
			uids.append(_card(BossStamp.PAAR, StampNet.value_cell(4), 2))
			uids.append(_card(BossStamp.LINIE3, StampNet.value_cell(2), 1))
			_lay(0)
			bench.hover_cell(2, 3),
			func() -> bool: return not bench.ghost().is_empty()],
		["3_ungueltig_am_rand", func() -> void: bench.hover_cell(5, 3),
			func() -> bool: return not bool(bench.ghost().get("valid", true))],
		["4_geheftet", func() -> void:
			bench.hover_cell(2, 3)
			bench.pin()
			_lay(1)
			bench.hover_cell(0, 1)
			bench.rotate(1),
			func() -> bool: return not bench.ghost().is_empty()],
		["5_entladen", func() -> void:
			bench.hover_cell(-1, -1)
			bench.click(bench.mode_rect().get_center()),
			func() -> bool: return bench.discharging()],
		["6_genau_gepraegt", func() -> void:
			bench.set_blind(false)
			bench.hover_cell(0, 1)
			bench.pin()
			bench.hover_cell(-1, -1)
			bench.request_press(),
			func() -> bool: return not bench.ceremony_running()],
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
