extends SceneTree
## Sichtprobe STATIONEN, Wellen 3 und 4 (docs/plan_stationen.md): je Station die Bucht nah mit
## eingelegten Stempeln und Vorschau, die drei Optionen des Wandlers, das Fräs-Raster, und je
## Welle eine Weitsicht nach der Handlung (Ergebnis im Lager).
##   Godot --path . --resolution 1280x720 --position 4000,2400 --quit-after 6000 \
##     --script tools/godot_station_actions_probe.gd

const OUT3 := "E:/Generated Images/Fumble/stationen_welle3/"
const OUT4 := "E:/Generated Images/Fumble/stationen_welle4/"
const SETTLE := 40
const CAP := 400

var game: Node
var cam: Camera3D
var started := false
var step := 0
var wait := 0
var ready_at := -1
var uids: Array[int] = []

func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(OUT3)
	DirAccess.make_dir_recursive_absolute(OUT4)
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

func _body() -> StationBayBody:
	return game.get("station_bay_body")

func _view() -> StationView:
	return _workshop().station_view()

func _shot(path: String) -> void:
	root.get_texture().get_image().save_png(path + ".png")

func _look_at_bay(dist: float) -> void:
	var bay := _workshop().station_rect_global()
	var at := _screen().pixel_to_world(bay.get_center())
	cam.fov = 34.0
	cam.look_at_from_position(at + Vector3(-0.35, 1.0, 0.0).normalized() * dist, at, Vector3.RIGHT)
	cam.current = true

func _stamp(shape: String, cell: Dictionary, charges: int) -> int:
	var pack := Pack.number_pack()
	pack.stamp = BossStamp.of_offsets(BossStamp.SHAPES[shape], cell)
	pack.charges = charges
	pack.charges_max = charges
	return _run().grant_pack(pack).pack_uid

func _grant() -> void:
	_run().owned_packs.clear()
	uids.append(_stamp(BossStamp.PAAR, StampNet.value_cell(3), 1))
	uids.append(_stamp(BossStamp.LINIE3, StampNet.value_cell(2), 2))
	uids.append(_stamp(BossStamp.PUNKT, StampNet.value_cell(4), 3))
	uids.append(_stamp(BossStamp.WINKEL3, StampNet.material_cell(DieMaterial.all()[0].id), 2))
	uids.append(_stamp(BossStamp.T4, StampNet.value_cell(2), 1))
	_run().packs_changed.emit()

## Station setzen, Stempel einlegen, Geld und Energie auffüllen.
func _load(station_id: String, picks: Array) -> void:
	cam.current = false
	var run := _run()
	run.money = 200
	run.energy = 8
	run.station_used_this_round = false
	_workshop().editing_locked = false
	run.set_station(station_id)
	_view().arm(0)
	for i: int in picks:
		if run.pack_by_uid(uids[i]) != null:
			_workshop().slot_pack(uids[i])

func _open_ready() -> bool:
	return _body().bay_state() == StationBayBody.STATE_OPEN and wait > 60

func _measure(name: String) -> void:
	var view := _view()
	var p := _run().station_preview(view.slots(), view.action_arg())
	print("MASS %s: station %s slots %s ok %s error '%s' money %d energy %d | schirm %s" % [name,
		_run().station, str(view.slots()), p.get("ok"), p.get("error"), int(p.get("money", 0)),
		int(p.get("energy", 0)), str(_body().screen_texts())])

func _steps() -> Array:
	return [
		[OUT3 + "1_ladestation", func() -> void:
			_grant()
			_load(Station.CHARGER, [0]),
			func() -> bool:
				if not _open_ready():
					return false
				_look_at_bay(30.0)
				return true],
		[OUT3 + "2_schredder", func() -> void:
			_load(Station.SHREDDER, [1]),
			func() -> bool:
				if not _open_ready():
					return false
				_look_at_bay(30.0)
				return true],
		[OUT3 + "3_kopierer", func() -> void:
			_load(Station.COPIER, [4]),
			func() -> bool:
				if not _open_ready():
					return false
				_look_at_bay(30.0)
				return true],
		[OUT3 + "4_wandler_optionen", func() -> void:
			_load(Station.CONVERTER, [0]),
			func() -> bool:
				if not _open_ready():
					return false
				if wait == 61:
					game.call("_on_station_key")
				if wait < 70:
					return false
				_view().option_pick = 1
				_look_at_bay(30.0)
				return true],
		[OUT3 + "5_kopiert_weit", func() -> void:
			_load(Station.COPIER, [2]),
			func() -> bool:
				if not _open_ready():
					return false
				if wait == 61:
					game.call("_on_station_key")
					game.call("_zoom_to_mode", CameraRig.Mode.WORKSHOP, true)
				return wait > 200, 30],
		[OUT4 + "1_verschmelzer", func() -> void:
			_load(Station.FUSER, [0, 1, 2]),
			func() -> bool:
				if not _open_ready():
					return false
				_look_at_bay(30.0)
				return true],
		[OUT4 + "2_umpraeger", func() -> void:
			_load(Station.RESHAPER, [1, 4]),
			func() -> bool:
				if not _open_ready():
					return false
				_look_at_bay(30.0)
				return true],
		[OUT4 + "3_formfraese", func() -> void:
			_load(Station.MILL, [4]),
			func() -> bool:
				if not _open_ready():
					return false
				var pack := _run().pack_by_uid(uids[4])
				_view().mill_cell = pack.stamp.add_spots()[0]
				_view().mill_add = true
				_view().mill_set = true
				_look_at_bay(30.0)
				return true],
		[OUT4 + "4_verschmolzen_weit", func() -> void:
			_load(Station.FUSER, [0, 1, 2]),
			func() -> bool:
				if not _open_ready():
					return false
				if wait == 61:
					game.call("_on_station_key")
					game.call("_zoom_to_mode", CameraRig.Mode.WORKSHOP, true)
				return wait > 200, 30],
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
		_shot(name)
		step += 1
		wait = 0
	return false
