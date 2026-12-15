extends SceneTree
## Sichtprobe STATIONEN (docs/plan_stationen.md, Welle 1 und 2): die Bucht zu an der
## Werkstatt-Weitsicht und nah, dann mit Verschmelzer offen samt zwei Riegeln und Ziel-Schlitz,
## der Wechsel unter dem Gitter, und die Leiterbahn mit den Stationen in Reihe 4. Mißt die Bucht
## (Display-px) und die Brettzelle (Bildschirm-px an der Weitsicht).
##   Godot --path . --resolution 1280x720 --position 4000,2400 --quit-after 4000 \
##     --script tools/godot_station_probe.gd

const OUT1 := "E:/Generated Images/Fumble/stationen_welle1/"
const OUT2 := "E:/Generated Images/Fumble/stationen_welle2/"
const SETTLE := 50
const CAP := 400

var game: Node
var cam: Camera3D
var started := false
var step := 0
var wait := 0
var ready_at := -1
var uids: Array[int] = []
var reopened := false

func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(OUT1)
	DirAccess.make_dir_recursive_absolute(OUT2)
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

func _rig() -> CameraRig:
	return game.get("camera_rig")

func _run() -> GameRun:
	return game.get("run")

func _map() -> PathMapView:
	return game.get("path_map")

func _body() -> StationBayBody:
	return game.get("station_bay_body")

func _shot(path: String) -> void:
	root.get_texture().get_image().save_png(path + ".png")

func _look_at_bay(dist: float) -> void:
	var bay := _workshop().station_rect_global()
	var at := _screen().pixel_to_world(bay.get_center())
	cam.fov = 34.0
	cam.look_at_from_position(at + Vector3(-0.6, 1.0, 0.0).normalized() * dist, at, Vector3.RIGHT)
	cam.current = true

func _grant_stamps() -> void:
	for i in 6:
		var pack := Pack.number_pack() if i % 2 == 0 else Pack.material_pack()
		pack.charges = 1 + i % 3
		pack.charges_max = 3
		uids.append(_run().grant_pack(pack).pack_uid)

func _measure(name: String) -> void:
	var view := root.get_viewport().get_camera_3d()
	var bench := _screen().press_bench
	var bay := _workshop().station_rect_global()
	var cell_at := _screen().pixel_to_world(bench.board_rect().get_center()) + Vector3.UP * PressBenchBody.BOARD_TOP
	var cell := view.unproject_position(cell_at).distance_to(view.unproject_position(
		cell_at + Vector3(0, 0, bench.cell_size() / _screen().pixels_per_world())))
	print("MASS %s: bucht x %.1f-%.1f y %.1f-%.1f (%.1f x %.1f) | brettzelle %.1f px | zustand %s station %s" % [
		name, bay.position.x, bay.end.x, bay.position.y, bay.end.y, bay.size.x, bay.size.y, cell,
		_body().bay_state(), _body().shown_station()])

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
		[OUT2 + "0_leiterbahn", func() -> void:
			_play_rows(3)
			reopened = false,
			func() -> bool:
				if not reopened:
					if String(game.get("_path_page_mode")) == PathMapView.MODE_NONE:
						reopened = true
						game.set("route_pending", true)
						game.call("_refresh_hub_info")
					return false
				if _rig().mode != CameraRig.Mode.HUB and not _rig().is_animating:
					_rig().zoom_to(CameraRig.Mode.HUB)
				if wait % 60 == 0:
					print("DIAG mode %d anim %s map %s page '%s' pending %s" % [_rig().mode, _rig().is_animating,
						_map().visible, game.get("_path_page_mode"), _run().path_pending()])
				if not (_rig().mode == CameraRig.Mode.HUB and not _rig().is_animating and _map().visible):
					return false
				_map().hover_at(PathMapView.node_rect(_map().size, GameRun.STATION_ROW, 1).get_center())
				return true],
		[OUT1 + "1_werkstatt_zu", func() -> void:
			_grant_stamps()
			if _map().visible:
				_map().select(_run().path_reachable()[0])
				_map().sign_node()
			_run().set_station(""),
			func() -> bool:
				var rig := _rig()
				if wait > 30 and rig.mode != CameraRig.Mode.WORKSHOP and not rig.is_animating:
					game.call("_zoom_to_mode", CameraRig.Mode.WORKSHOP, true)
				return wait > 60 and rig.mode == CameraRig.Mode.WORKSHOP and not rig.is_animating],
		[OUT1 + "2_bucht_zu_nah", func() -> void:
			_look_at_bay(26.0),
			func() -> bool: return true],
		[OUT2 + "1_werkstatt_offen", func() -> void:
			cam.current = false
			_workshop().editing_locked = false  # die Probe legt nach der Unterschrift ein
			_run().set_station(Station.FUSER)
			var view := _workshop().station_view()
			view.arm(0)
			_workshop().slot_pack(uids[0])
			_workshop().slot_pack(uids[1]),
			func() -> bool:
				return _body().bay_state() == StationBayBody.STATE_OPEN and wait > 90],
		[OUT2 + "2_bucht_offen_nah", func() -> void:
			_look_at_bay(22.0),
			func() -> bool: return true],
		[OUT2 + "3_wechsel", func() -> void:
			_run().set_station(Station.COPIER),
			func() -> bool:
				return _body().shut() > 0.5, 0],
		[OUT2 + "4_kopierer", func() -> void:
			pass,
			func() -> bool:
				return _body().bay_state() == StationBayBody.STATE_OPEN and wait > 60],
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
	var settle := int(entry[3]) if entry.size() > 3 else SETTLE
	if wait == 0:
		(entry[1] as Callable).call()
		ready_at = -1
	wait += 1
	if ready_at < 0 and ((entry[2] as Callable).call() or wait > CAP):
		ready_at = wait
		if wait > CAP:
			print("ZEITUEBERSCHREITUNG %s" % name)
	if ready_at >= 0 and wait - ready_at >= settle:
		_measure(name.get_file())
		if name.ends_with("leiterbahn"):
			print("INFO '%s'" % _map().info_text().replace("\n", " | "))
		_shot(name)
		step += 1
		wait = 0
	return false
