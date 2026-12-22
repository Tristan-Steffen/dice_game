extends SceneTree
## Sichtprobe WERKSTATT in ihren Zuständen (docs/plan_werkstatt_ordnung.md): leeres Lager, volles
## Lager, Stempel in der Hand, Plan fertig. Mißt dazu die Flächenanteile der Teile im Bild.
##   Godot --path . --resolution 1280x720 --position 4000,2400 --fixed-fps 60 --quit-after 1500 \
##     --script tools/godot_workshop_states_probe.gd

const OUT := "E:/Generated Images/Fumble/werkstatt_zustaende_2026-12-22/"
const SETTLE := 45

var game: Node
var frame := 0
var step := -1
var since := 0

func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	game = (load("res://scenes/scene_root.tscn") as PackedScene).instantiate()
	root.add_child(game)
	current_scene = game

func _bench() -> PressBenchView:
	return (game.get("table_screen") as TableScreen).press_bench

func _dress_dice(run: GameRun) -> void:
	var ids := ["ruby", "amber", "gold", "bone", "glass", "copper", "quartz"]
	var souls := ["helium", "neon", "argon", "krypton", "xenon", "oxygen"]
	for i in run.owned_pool.size():
		var die: DieDefinition = run.owned_pool[i]
		die.essence_id = souls[i % 6]
		for face in 6:
			die.materials[face] = ids[(i * 3 + face * 2) % 7]
			die.levels[face] = 1 + (i + face) % 3

func _fill_store(run: GameRun) -> void:
	for i in 15:
		run.grant_pack(Pack.number_pack(null, i % 4) if i % 2 == 0 else Pack.material_pack(null, i % 4))

func _shot(name: String) -> void:
	root.get_texture().get_image().save_png(OUT + name + ".png")
	var bench := _bench()
	print("BILD %s bild=%d text='%s' tasten=%s blüten=%d" % [name, frame, bench.next_step_text(), bench.key_state(),
		(game.get("_bench_blooms") as Dictionary).size()])

## Das Spiel steht still, also schreibt die Probe den eingeschwungenen Fokus selbst.
func _focus(share: float) -> void:
	game.set("_bench_focus", share)
	(game.get("pool_tray_view") as DiceTrayView).set_veil(share)
	for call: String in ["_sync_bench_body", "_sync_bench_plates"]:
		game.call(call)

func _measure() -> void:
	var screen: TableScreen = game.get("table_screen")
	var cam := root.get_viewport().get_camera_3d()
	var whole := root.get_visible_rect().size
	var bench := _bench()
	var parts := {"brett": bench.board_rect(), "matrix": bench.matrix_rect(), "info": bench.info_rect(),
		"anwenden": bench.press_rect(), "endziffer": bench.digits_rect(), "fertig": bench.done_rect(),
		"zelle": bench.board_cell_rect(Vector2i(2, 2)), "lager": screen.workshop_window.store().get_global_rect()}
	for name: String in parts:
		var r: Rect2 = parts[name]
		var pts := PackedVector2Array()
		for p: Vector2 in [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]:
			pts.append(cam.unproject_position(screen.pixel_to_world(p)))
		var area := 0.0
		for i in 4:
			area += pts[i].cross(pts[(i + 1) % 4]) * 0.5
		print("MASS %s %.1f %% des Bilds, Höhe %.0f px" % [name, absf(area) / (whole.x * whole.y) * 100.0,
			pts[3].y - pts[0].y])

func _process(_delta: float) -> bool:
	frame += 1
	var run: GameRun = game.get("run")
	if step < 0:
		if frame == 60:
			game.call("_on_title_new_game")
		if frame == 260:
			run.owned_packs.clear()
			game.call("_zoom_to_mode", CameraRig.Mode.WORKSHOP, true)
			step = 0
		return false
	since += 1
	var open := (game.get("_bench_blooms") as Dictionary).size() == 6
	if since < SETTLE or (step == 0 and since < 200 and not open) or (game.get("camera_rig") as CameraRig).is_animating:
		return false
	var bench := _bench()
	since = 0
	match step:
		0:
			_measure()
			_shot("1_lager_leer")
			_dress_dice(run)
			game.call("_bench_dice_home_hard")
			game.call("_refresh_pool_tray") if game.has_method("_refresh_pool_tray") else null
			_fill_store(run)
			since = -140
		1:
			_shot("2_lager_voll")
			var uid := 0
			for pack: Pack in run.owned_packs:
				if pack.stamp.size() >= 4:
					uid = pack.pack_uid
			(game.get("table_screen") as TableScreen).workshop_window.slot_pack(uid)
		2:
			# Der Fokus muß im laufenden Spiel von selbst kommen.
			print("FOKUS live %.2f schleier %.2f zielt %s" % [game.get("_bench_focus"),
				(game.get("pool_tray_view") as DiceTrayView).veil_share(), bench.aiming()])
			game.set_process(false)
			bench.hover_cell(0, 2, 2)
			for call: String in ["_sync_bench_body", "_sync_bench_stamps", "_sync_bench_plates"]:
				game.call(call)
			_focus(1.0)
		3:
			_shot("3_stempel_in_der_hand")
			bench.dock_held()
			_focus(0.0)
		4:
			_shot("4_plan_fertig")
			for pack: Pack in run.owned_packs:
				if not bench.reserved_uids().has(pack.pack_uid) and pack.stamp.size() >= 3:
					(game.get("table_screen") as TableScreen).workshop_window.slot_pack(pack.pack_uid)
					break
			bench.hover_cell(0, 3, 4)
			_focus(1.0)
		5:
			_shot("5_zweiter_ueber_dem_ersten")
			return true
	step += 1
	return false
