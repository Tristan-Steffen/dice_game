extends SceneTree
## Sichtprobe ADRESSMATRIX der Prägebank: Leiterbahnen von den Scheiben in Spalten und Reihen,
## Tasten als Körper, ENDZIFFER, ENTLADEN, mitten im Schlag. Aufruf:
##   Godot --path . --resolution 1280x720 --position 4000,2400 --quit-after 1500 \
##     --script tools/godot_bank_bus_game_probe.gd

const OUT := "E:/Generated Images/Fumble/bank_bus_spiel_2026-12-12/"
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

## Drei Karten mit Stempel: Zahl, Material, Zahl (die dritte geht blind).
func _grant_cards() -> void:
	var run: GameRun = game.get("run")
	for pack: Pack in [Pack.number_pack(), Pack.material_pack(), Pack.number_pack()]:
		uids.append(run.grant_pack(pack).pack_uid)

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
	print("MASS %s: bank %s zelle %.1f display-px = %.1f bildschirm-px, plan %d, fehler '%s'" % [
		label, bench.get_global_rect(), bench.cell_size(), px, bench.plan().size(), bench.error_text()])
	print("  modus blind %s, entladung %s, kosten %d, energie %d" % [bench.blind_mode(), bench.discharge_line(), bench.discharge_cost(), (game.get("run") as GameRun).energy])

func _steps() -> Array:
	var bench := _bench()
	return [
		["1_werkstatt_weit", func() -> void:
			game.call("_zoom_to_mode", CameraRig.Mode.WORKSHOP, true),
			func() -> bool: return _cam().mode == CameraRig.Mode.WORKSHOP and _still()],
		["2_genau", func() -> void:
			(game.get("run") as GameRun).energy = 5
			game.call("_bench_show_block", 0)
			_grant_cards()
			_lay(0)
			bench.hover_cell(1, 0)
			bench.pin()
			_lay(1)
			bench.hover_cell(3, 2)
			bench.pin()
			_lay(2)
			bench.hover_cell(4, 1),
			func() -> bool: return not bench.ghost().is_empty()],
		["3_endziffer", func() -> void:
			bench.pin()
			bench.hover_cell(-1, -1)
			bench.set_digits(true),
			func() -> bool: return bench.digits_only()],
		["4_entladen", func() -> void:
			bench.set_digits(false)
			bench.click(bench.mode_rect().get_center()),
			func() -> bool: return bench.discharging()],
		["5_genau_schlag", func() -> void:
			bench.click(bench.mode_rect().get_center())
			bench.request_press(),
			func() -> bool:
				var p := bench.ceremony_progress()
				return bench.ceremony_running() and p.x >= 1],
		["6_danach", func() -> void: pass,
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
	# Mitten in der Zeremonie sofort, sonst nach dem Einschwingen.
	var settle := 0 if name == "5_genau_schlag" else SETTLE
	if ready_at >= 0 and wait - ready_at >= settle:
		_measure(name)
		_shot(name)
		step += 1
		wait = 0
	return false
