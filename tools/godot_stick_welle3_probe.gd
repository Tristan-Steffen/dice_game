extends SceneTree
## Sichtprobe RIEGEL ÜBERALL (Welle 3): Werkstatt weit (drei gesteckt, einer geheftet, einer
## entlädt), Band nah, Lager mit ausgefahrenem Riegel, Seele im Leser mit Fassungs-Geist, Theke mit
## Stempel im Schubfach, Übersicht, Karten-Paket-Öffnung im Hub mit drei Riegeln.
##   Godot --path . --resolution 1280x720 --position 4000,2400 --quit-after 4000 \
##     --script tools/godot_stick_welle3_probe.gd

const OUT := "E:/Generated Images/Fumble/riegel_spiel_2026-12-14/runde4/"
const SETTLE := 50
const CAP := 300
const SHAPES := [BossStamp.PUNKT, BossStamp.PAAR, BossStamp.LINIE3, BossStamp.WINKEL3, BossStamp.T4,
	BossStamp.QUADRAT, BossStamp.LINIE4, BossStamp.KREUZ]

var game: Node
var cam: Camera3D
var started := false
var step := 0
var wait := 0
var ready_at := -1
var uids: Array[int] = []
var soul_uid := 0
var peek_uid := 0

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

func _workshop() -> WorkshopView:
	return _screen().workshop_window

func _rig() -> CameraRig:
	return game.get("camera_rig")

func _run() -> GameRun:
	return game.get("run")

func _shot(name: String) -> void:
	root.get_texture().get_image().save_png(OUT + name + ".png")

func _grant_stamps() -> void:
	var shapes := [BossStamp.LINIE3, BossStamp.WINKEL3, BossStamp.PUNKT, BossStamp.PAAR, BossStamp.T4,
		BossStamp.QUADRAT, BossStamp.LINIE4]
	for i in 22:
		var pack: Pack
		match i % 3:
			0:
				pack = Pack.number_pack()
			1:
				pack = Pack.material_pack()
			_:
				pack = Pack.material_pack(null, 2)
		if pack.stamp != null and pack.stamp.size() > 0:
			var cell: Dictionary = pack.stamp.cell_at(0)
			if i % 3 == 0:
				cell = StampNet.value_cell(1 + i % 5)
			var cells: Array = []
			var shape: String = shapes[i % shapes.size()]
			for k in (BossStamp.SHAPES[shape] as Array).size():
				cells.append(cell)
			pack.stamp = BossStamp.make(shape, cells)
		pack.charges = 1 + i % 3
		pack.charges_max = 3
		uids.append(_run().grant_pack(pack).pack_uid)
	soul_uid = _run().grant_pack(Pack.essence_card(Essence.ARGON)).pack_uid
	peek_uid = uids[12]

func _over(col: int, row: int) -> Vector2:
	return _bench().board_cell_rect(Vector2i(col, row)).get_center()

func _look(target: Vector3, dir: Vector3, dist: float, fov: float) -> void:
	cam.fov = fov
	cam.look_at_from_position(target + dir.normalized() * dist, target, Vector3.RIGHT)
	cam.current = true

func _px(view: Camera3D, a: Vector3, b: Vector3) -> float:
	return view.unproject_position(a).distance_to(view.unproject_position(b))

## Mini-Zellen je Form: Leser-Fenster, Lager-Fenster (gleiche Regel) und Riegel-Deckel.
func _measure(label: String) -> void:
	var bench := _bench()
	var view := root.get_viewport().get_camera_3d()
	var win := _screen().pixel_to_world(bench.window_rect(0).get_center()) + Vector3.UP * PressBenchBody.SOCKEL
	var cell_at := _screen().pixel_to_world(bench.board_rect().get_center()) + Vector3.UP * PressBenchBody.BOARD_TOP
	var line := "MASS %s: brettzelle %.1f px |" % [label,
		_px(view, cell_at, cell_at + Vector3(0, 0, bench.cell_size() / _screen().pixels_per_world()))]
	for shape: String in SHAPES:
		var cells: Array = []
		for at in BossStamp.SHAPES[shape]:
			cells.append(Vector2i(at))
		var mini := StampStick.fit_pitch(cells, StampStoreBody.MINI_BOX, StampStoreBody.MINI_CAP)
		var deck := StampStick.fit_pitch(cells, Vector2(StampStick.SCREEN_W, StampStick.SCREEN_LEN),
			StampStick.PIXEL_CAP)
		line += " %s fenster %.1f (alt %.1f) deckel %.1f (alt %.1f) |" % [shape,
			_px(view, win, win + Vector3(0, 0, mini)), _px(view, win, win + Vector3(0, 0, 0.2)),
			_px(view, win, win + Vector3(0, 0, deck)), _px(view, win, win + Vector3(0, 0, 0.3))]
	print(line)
	print("  entladen %d plan %d fehler '%s' energie %d" % [bench.discharge_count(),
		bench.plan().size(), bench.error_text(), _run().energy])

func _steps() -> Array:
	var bench := _bench()
	return [
		["1_werkstatt_weit", func() -> void:
			_grant_stamps()
			_run().energy = 20
			game.call("_zoom_to_mode", CameraRig.Mode.WORKSHOP, true)
			game.call("_go_to_workshop")
			_rig().zoom_to(CameraRig.Mode.WORKSHOP)
			_rig().zoom_workshop_wide()
			_workshop().slot_pack(uids[0])
			bench.hover_at(_over(1, 1))
			bench.click(_over(1, 1))
			_workshop().slot_pack(uids[3])
			bench.hover_at(_over(4, 2))
			bench.click(_over(4, 2))
			_workshop().slot_pack(uids[6])
			bench.hover_at(_over(3, 3)),
			func() -> bool:
				var rig := _rig()
				if rig.mode != CameraRig.Mode.WORKSHOP and not rig.is_animating:
					game.call("_zoom_to_mode", CameraRig.Mode.WORKSHOP, true)
				return rig.mode == CameraRig.Mode.WORKSHOP and not rig.is_animating \
					and not (game.get("_bench_gliding") as Dictionary).size() > 0],
		["1b_fokus", func() -> void:
			bench.drop_held()
			bench.hover_at(_over(1, 1)),
			func() -> bool:
				game.set_process(false)
				bench.hover_at(_over(1, 1))
				game.call("_sync_bench_plates")
				return wait > 40],
		["1c_entladen", func() -> void:
			game.set_process(true)
			bench.hover_at(Vector2(-1e9, -1e9))
			pass,
			func() -> bool: return wait > 40],
		["2_band_nah", func() -> void:
			var at := _screen().pixel_to_world(bench.band_rect().get_center())
			_look(at + Vector3(-1.5, 0.5, 0.0), Vector3(-1.0, 1.1, 0.0), 22.0, 34.0),
			func() -> bool: return true],
		["3_lager_riegel_aus", func() -> void:
			var store := _workshop().store_rect_global()
			_look(_screen().pixel_to_world(store.get_center()), Vector3(-0.5, 1.0, 0.0), 34.0, 34.0),
			func() -> bool:
				# Der Zeiger-Zustand direkt: scene_root steht still, nur das Lager gleicht ab.
				game.set_process(false)
				game.call("_sync_pack_hover", peek_uid)
				game.call("_sync_store_stamps")
				return wait > 60],
		["4_seele_im_leser", func() -> void:
			game.set_process(true)
			game.call("_sync_pack_hover", 0)
			for uid in bench.reserved_uids():
				bench.eject(uid)
			_workshop().slot_pack(soul_uid)
			var at := _screen().pixel_to_world(bench.board_rect().get_center())
			_look(at + Vector3(1.0, 0.0, 0.0), Vector3(-0.6, 1.0, 0.0), 34.0, 34.0),
			func() -> bool:
				if wait < 30:
					return false
				game.set_process(false)
				bench.hover_at(bench.soul_rect(2).get_center())
				game.call("_sync_bench_souls")
				game.call("_sync_bench_plates")
				return wait > 60],
		["5_theke", func() -> void:
			game.set_process(true)
			cam.current = false
			_run().round_number = 2
			_run().secret_stock[0] = _run()._secret_engraving_offer()
			_run().secret_stock[1] = _run()._secret_engraving_offer()
			# Das Regal offen wie nach dem Kassieren: Tore auf, Pakete auf den Bahnen.
			game.set("shop_reopen_allowed", true)
			game.set("round_committed", false)
			(game.get("charm_shop") as ShopController).open()
			game.call("_zoom_to_mode", CameraRig.Mode.SHOP, true),
			func() -> bool:
				return _rig().mode == CameraRig.Mode.SHOP and not _rig().is_animating and wait > 60],
		["6_uebersicht", func() -> void:
			_rig().zoom_out(),
			func() -> bool: return not _rig().is_animating],
		["7_oeffnung_hub", func() -> void:
			_run().round_number = 1
			_run().money = 200
			for uid in bench.reserved_uids():
				bench.eject(uid)
			_run().purchase_card_pack(CardPack.make(CardPack.SORT_NUMBER, CardPack.QUALITY_ROYAL), 0),
			func() -> bool:
				return bool(game.get("_choice_landed")) and not _rig().is_animating and wait > 90],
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
