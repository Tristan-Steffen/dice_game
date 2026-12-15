extends SceneTree
## Sichtprobe STATIONEN, Wellen 5 und 6 (docs/plan_stationen.md): Entlader und Seelenschmiede,
## dann je Station die Bucht nah und weit samt gemessener Schriftgrade an der Werkstatt-Weitsicht.
##   Godot --path . --resolution 1280x720 --position 4000,2400 --quit-after 9000 \
##     --script tools/godot_station_w56_probe.gd

const OUT5 := "E:/Generated Images/Fumble/tisch_luft_2026-12-15/stationen_a/"
const OUT6 := "E:/Generated Images/Fumble/tisch_luft_2026-12-15/stationen_b/"
const SETTLE := 40
const CAP := 420

var game: Node
var cam: Camera3D
var started := false
var step := 0
var wait := 0
var ready_at := -1
var uids: Array[int] = []
var measures: Array[String] = []

func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(OUT5)
	DirAccess.make_dir_recursive_absolute(OUT6)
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

func _wide() -> void:
	cam.current = false
	_rig().current = true

func _stamp(shape: String, cell: Dictionary, charges: int) -> int:
	var pack := Pack.number_pack()
	pack.stamp = BossStamp.of_offsets(BossStamp.SHAPES[shape], cell)
	pack.charges = charges
	pack.charges_max = charges
	return _run().grant_pack(pack).pack_uid

func _grant() -> void:
	_run().owned_packs.clear()
	uids.clear()
	uids.append(_stamp(BossStamp.PAAR, StampNet.value_cell(3), 1))
	uids.append(_stamp(BossStamp.LINIE3, StampNet.value_cell(2), 2))
	uids.append(_stamp(BossStamp.PUNKT, StampNet.value_cell(4), 3))
	uids.append(_stamp(BossStamp.WINKEL3, StampNet.material_cell(DieMaterial.all()[0].id), 2))
	uids.append(_stamp(BossStamp.T4, StampNet.value_cell(2), 1))
	uids.append(_stamp(BossStamp.PUNKT, StampNet.value_cell(5), 2))
	_run().packs_changed.emit()

func _load(station_id: String, picks: Array) -> void:
	_wide()
	var run := _run()
	run.money = 200
	run.energy = 9
	run.station_used_this_round = false
	run.clear_station_options()
	_workshop().editing_locked = false
	run.set_station(station_id)
	_view().arm(0)
	for i: int in picks:
		if i < uids.size() and run.pack_by_uid(uids[i]) != null:
			_workshop().slot_pack(uids[i])

func _load_prep(station_id: String, picks: Array, prep: Callable) -> void:
	_load(station_id, picks)
	if prep.is_valid():
		prep.call()

func _open_ready() -> bool:
	return _body().bay_state() == StationBayBody.STATE_OPEN and wait > 60

## Schriftgrad (em) jedes sichtbaren Label3D der Bucht in Bildschirm-px an der Hauptkamera.
func _measure(name: String) -> void:
	var main := _rig() as Camera3D
	var parts: Array[String] = []
	var smallest := 1e9
	for node in _labels(_body()):
		var label := node as Label3D
		if not label.is_visible_in_tree() or label.text.strip_edges() == "":
			continue
		var basis := label.global_basis
		var em := float(label.font_size) * label.pixel_size * basis.y.length()
		var p0 := label.global_position
		var p1 := p0 + basis.y.normalized() * em
		var px := main.unproject_position(p0).distance_to(main.unproject_position(p1))
		smallest = minf(smallest, px)
		parts.append("%s '%s' %.1f" % [label.name, label.text.replace("\n", " / ").left(28), px])
	var line := "MASS %s: kleinste em %.1f px | %s" % [name, smallest, " ; ".join(parts)]
	print(line)
	measures.append(line)

func _labels(node: Node) -> Array:
	var out: Array = []
	for child in node.get_children():
		if child is Label3D:
			out.append(child)
		out.append_array(_labels(child))
	return out

## Station laden, an der Weitsicht messen und knipsen, dann nah knipsen.
func _station_step(out: String, station_id: String, picks: Array, prep := Callable()) -> Array:
	return [out, func() -> void: _load_prep(station_id, picks, prep),
		func() -> bool:
			if not _open_ready():
				return false
			if wait == 70:
				_measure(out.get_file())
				_shot(out + "_weit")
				_look_at_bay(34.0)
			return wait > 80]

func _steps() -> Array:
	var steps: Array = []
	steps.append([OUT5 + "0_bank", func() -> void:
		_grant()
		var die := _run().owned_pool[2]
		die.essence_id = Essence.ARGON
		game.call("_go_to_bench_block", 0),
		func() -> bool: return wait > 150 and _rig().mode == CameraRig.Mode.WORKSHOP, 20])
	steps.append([OUT5 + "0_zu", func() -> void: _wide(), func() -> bool:
		if wait == 5:
			_shot(OUT5 + "0_zu_weit")
			_look_at_bay(34.0)
		return wait > 10, 5])
	steps.append(_station_step(OUT5 + "1_entlader", Station.DISCHARGER, [1, 2]))
	steps.append([OUT5 + "2_entladen_weit", func() -> void:
		_wide()
		game.call("_on_bench_press_requested"),
		func() -> bool: return wait > 30, 1])
	steps.append([OUT5 + "3_entladen_danach", func() -> void: _wide(),
		func() -> bool: return wait > 420, 1])
	steps.append([OUT5 + "4_schmiede_ziel", func() -> void:
		_load(Station.SOULFORGE, [])
		_workshop().call("_on_socket_pressed", 2),
		func() -> bool:
			if not _open_ready():
				return false
			if wait == 70:
				_measure("schmiede_ziel")
				_look_at_bay(34.0)
			return wait > 80])
	steps.append([OUT5 + "5_schmiede_optionen", func() -> void:
		game.call("_on_station_key"),
		func() -> bool:
			if wait == 20:
				_measure("schmiede_optionen")
				_look_at_bay(34.0)
			return wait > 30])
	steps.append([OUT5 + "6_schmiede_gewaehlt", func() -> void:
		_view().option_pick = 0
		_workshop().refresh()
		game.call("_on_station_key"),
		func() -> bool:
			if wait == 30:
				print("SEELE nach der Wahl: %s" % _run().owned_pool[2].essence_id)
				_look_at_bay(34.0)
			return wait > 40])
	_grant_again(steps)
	steps.append(_station_step(OUT6 + "1_verschmelzer", Station.FUSER, [0, 4, 0]))
	steps.append(_station_step(OUT6 + "2_ladestation", Station.CHARGER, [0]))
	steps.append(_station_step(OUT6 + "3_umpraeger", Station.RESHAPER, [1, 4]))
	steps.append(_station_step(OUT6 + "4_entlader", Station.DISCHARGER, [1, 5]))
	steps.append(_station_step(OUT6 + "5_formfraese", Station.MILL, [4]))
	steps.append(_station_step(OUT6 + "6_kopierer", Station.COPIER, [4]))
	steps.append(_station_step(OUT6 + "7_wandler", Station.CONVERTER, [0]))
	steps.append(_station_step(OUT6 + "8_schredder", Station.SHREDDER, [1]))
	steps.append(_station_step(OUT6 + "9_seelenschmiede", Station.SOULFORGE, [],
		func() -> void: _workshop().call("_on_socket_pressed", 2)))
	return steps

func _grant_again(steps: Array) -> void:
	steps.append([OUT6 + "0_neu", func() -> void:
		_grant()
		_run().owned_pool[2].essence_id = Essence.ARGON,
		func() -> bool: return wait > 10, 1])

var _cached: Array = []

func _process(_delta: float) -> bool:
	var ms := Time.get_ticks_msec()
	if not started:
		if ms > 2500:
			started = true
			game.call("_on_title_new_game")
		return false
	if ms < 12500:
		return false
	if _cached.is_empty():
		_cached = _steps()
	if step >= _cached.size():
		var file := FileAccess.open(OUT6 + "masse.txt", FileAccess.WRITE)
		file.store_string("\n".join(measures))
		print("PROBE fertig")
		return true
	var entry: Array = _cached[step]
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
		_shot(name)
		step += 1
		wait = 0
	return false
