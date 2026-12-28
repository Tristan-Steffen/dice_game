extends SceneTree
## Sichtprobe der AUFGEKLAPPTEN WÜRFEL in der Prägebank (docs/plan_wuerfel_abwicklung.md):
## Ruhe ohne Block, Ankunft im Flug, offen, Geist, angeheftet, ERGEBNIS, Schlag, danach,
## Würfel ohne Seele, Übersicht - jeweils an der Werkstatt-Weitsicht samt Ausschnitt der Bank.
## Aufruf:
##   Godot --path . --resolution 1280x720 --position 4000,2400 --quit-after 2400 \
##     --script tools/godot_die_unfold_game_probe.gd

const OUT := "E:/Generated Images/Fumble/werkstatt_umbau_2026-12-09/"
const SETTLE := 50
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

func _screen() -> TableScreen:
	return game.get("table_screen")

func _bench() -> PressBenchView:
	return _screen().press_bench

func _cam() -> CameraRig:
	return game.get("camera_rig")

func _still() -> bool:
	return not _cam().is_animating

func _blooms() -> Dictionary:
	return game.get("_bench_blooms")

func _all_open() -> bool:
	var blooms := _blooms()
	if blooms.size() < 6:
		return false
	for bloom: DieBloom in blooms.values():
		if not bloom.is_open():
			return false
	return true

func _flying() -> bool:
	for bloom: DieBloom in _blooms().values():
		if bloom.share() <= 0.0 and bloom.global_position.y > 0.5:
			return true
	return false

## Bildschirm-Rechteck der Bank (zum Ausschnitt).
func _bench_screen_rect() -> Rect2:
	var cam := root.get_viewport().get_camera_3d()
	var rect: Rect2 = _bench().part_rect("area").merge(game.get("_pool_row_px"))
	var scale := Vector2(root.get_texture().get_size()) / root.get_visible_rect().size
	var points: Array[Vector2] = []
	for c in [rect.position, rect.end, Vector2(rect.position.x, rect.end.y), Vector2(rect.end.x, rect.position.y)]:
		points.append(cam.unproject_position(_screen().pixel_to_world(c)) * scale)
	var out := Rect2(points[0], Vector2.ZERO)
	for p in points:
		out = out.expand(p)
	return out.grow(24.0)

func _shot(name: String) -> void:
	var image := root.get_texture().get_image()
	image.save_png(OUT + name + ".png")
	var crop := _bench_screen_rect().intersection(Rect2(Vector2.ZERO, Vector2(image.get_size())))
	if crop.size.x > 8.0 and crop.size.y > 8.0:
		var part := image.get_region(Rect2i(crop))
		part.resize(int(crop.size.x * 2.0), int(crop.size.y * 2.0), Image.INTERPOLATE_LANCZOS)
		part.save_png(OUT + name + "_bank.png")

func _grant_cards() -> void:
	var run: GameRun = game.get("run")
	for pack: Pack in [Pack.number_pack(), Pack.material_pack()]:
		uids.append(run.grant_pack(pack).pack_uid)

func _lay(i: int) -> void:
	_screen().workshop_window.slot_pack(uids[i])

func _measure(label: String) -> void:
	var bench := _bench()
	var cam := root.get_viewport().get_camera_3d()
	var at := _screen().pixel_to_world(bench.net_cell_rect(0, 0).get_center())
	var shift := Vector3(0.0, 0.0, bench.cell_size() / _screen().pixels_per_world())
	var px := cam.unproject_position(at).distance_to(cam.unproject_position(at + shift))
	print("MASS %s: bank %s zelle %.1f display-px = %.1f bildschirm-px, wuerfel %d, info %s, schild rechts %s, pool %s" % [
		label, bench.part_rect("bench"), bench.cell_size(), px, _blooms().size(), bench.hint(),
		(game.get("pool_feeder_sled") as PoolFeederSled).label_on_right(), game.get("_pool_row_px")])

## Der Zeiger auf einen Display-Pixel (der INFO-SCHIRM fragt ihn je Bild).
func _warp(pixel: Vector2) -> void:
	var cam := root.get_viewport().get_camera_3d()
	Input.warp_mouse(cam.unproject_position(_screen().pixel_to_world(pixel)))

func _soul_first() -> void:
	var run: GameRun = game.get("run")
	run.owned_pool[0].essence_id = Essence.NEON
	run.owned_pool[1].essence_id = ""
	game.call("_refresh_dice_trays")

func _steps() -> Array:
	var bench := _bench()
	return [
		["0_ruhe_ohne_block", func() -> void:
			_soul_first()
			game.call("_zoom_to_mode", CameraRig.Mode.WORKSHOP, true),
			func() -> bool:
				if _still() and _cam().mode != CameraRig.Mode.WORKSHOP:
					game.call("_zoom_to_mode", CameraRig.Mode.WORKSHOP, true)
				return _cam().mode == CameraRig.Mode.WORKSHOP and _still()],
		["1_ankunft", func() -> void:
			_soul_first()
			game.call("_bench_show_block", 0),
			func() -> bool: return _flying()],
		["2_offen", func() -> void:
			var run: GameRun = game.get("run")
			print("SEELE pool0 '%s' bank %s" % [run.owned_pool[0].essence_id,
				_blooms().keys().map(func(d: DieDefinition) -> String: return d.essence_id)]),
			_all_open],
		["3_geist", func() -> void:
			_grant_cards()
			_lay(0)
			bench.hover_cell(0, 1, 0)
			_warp(bench.net_cell_rect(4, 0).get_center()),
			func() -> bool: return not bench.ghost().is_empty()],
		["4_angeheftet", func() -> void:
			bench.pin()
			_lay(1)
			bench.hover_cell(0, 3, 2),
			func() -> bool: return true],
		["5_ergebnis", func() -> void:
			bench.pin()
			bench.hover_cell(0, -1, -1)
			bench.set_digits(true),
			func() -> bool: return bench.digits_only()],
		["6_schlag", func() -> void: bench.request_press(),
			func() -> bool: return bench.ceremony_running()],
		["7_nach_dem_praegen", func() -> void: pass,
			func() -> bool: return not bench.ceremony_running()],
		["8_heimflug", func() -> void: game.call("_bench_toggle_row", 0),
			func() -> bool: return true],
		["9_uebersicht", func() -> void:
			game.call("_bench_show_block", 0)
			_cam().zoom_out(),
			func() -> bool: return _cam().mode == CameraRig.Mode.OVERVIEW and _still() and _all_open()],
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
	var settle := SETTLE
	if name in ["1_ankunft", "6_schlag"]:
		settle = 6
	elif name == "8_heimflug":
		settle = 20
	if ready_at >= 0 and wait - ready_at >= settle:
		_measure(name)
		_shot(name)
		step += 1
		wait = 0
	return false
