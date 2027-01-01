extends SceneTree
## Sichtprobe WERKSTATT als Kreuz (docs/plan_werkstatt_kreuz.md): früher Lauf, voller Vorrat, gezogenes Band, Auswahl, Zeiger auf Stempel
## und Tasten, Stempel in der Hand, volle Plätze, scharfer Joker, fertiger Plan, geprägter Block, Verschmelzen, die
## Karten im Info-Schirm, ein Blick von der Seite.
##   Godot --path . --resolution 1280x720 --position 4000,2400 --fixed-fps 60 --quit-after 4000 \
##     --script tools/godot_workshop_states_probe.gd

const OUT := "E:/Generated Images/Fumble/werkstatt_band_2027-01-01/"
const SAVE := "user://probe_werkstatt.cfg"

var game: Node
var run: GameRun
var bench: PressBenchView
var workshop: WorkshopView

func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))
	load("res://scripts/scene_root.gd").prestige_path = SAVE
	game = (load("res://scenes/scene_root.tscn") as PackedScene).instantiate()
	root.add_child(game)
	current_scene = game
	_play()

func _wait(frames: int) -> void:
	for i in frames:
		await process_frame

func _shot(title: String) -> void:
	root.get_texture().get_image().save_png(OUT + title + ".png")
	print("BILD %s scharf=%s band=%.2f/%d riegel=%d text='%s'" % [title, bench.armed, workshop.store().offset(), workshop.store().max_offset(),
		(game.get("store_stamps") as Dictionary).size(), bench.next_step_text()])

## Die echte Maus liegt fern: die Probe hält das Spiel an und stellt den Zeiger selbst.
func _hover_shot(title: String, pixel: Vector2) -> void:
	game.set_process(false)
	var uid := workshop.store_hover_uid_at(pixel)
	game.set("_store_hover_uid", uid)
	game.set("_store_pointed", workshop.stores().find(workshop.store_at(pixel)))
	bench.point_at_store(run.pack_by_uid(uid) if uid != 0 else null)
	game.call("_write_press_bench_hint", pixel, Vector2.ZERO, uid)
	for i in 30:
		game.call("_sync_bench_body")
		game.call("_sync_store_stamps")
		await process_frame
	_shot(title)
	game.set_process(true)

func _dress_dice() -> void:
	var ids := ["ruby", "amber", "gold", "bone", "glass", "copper", "quartz"]
	var souls := ["helium", "neon", "argon", "krypton", "xenon", "oxygen"]
	for i in run.owned_pool.size():
		var die: DieDefinition = run.owned_pool[i]
		die.essence_id = souls[i % 6]
		for face in 6:
			die.materials[face] = ids[(i * 3 + face * 2) % 7]
			die.levels[face] = 1 + (i + face) % 3
	run.note_pool_changed()

func _stock(numbers: int, materials: int, essences: int, specials: int) -> void:
	run.owned_packs.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var spread := [0, 0, 0, 0, 1, 1, 1, 2, 2, 3, 0, 1, 0, 0, 2, 4]
	for i in numbers:
		run.grant_pack(Pack.number_pack(rng, spread[i % spread.size()]))
	for i in materials:
		run.grant_pack(Pack.material_pack(rng, spread[i % spread.size()]))
	var souls := Essence.tradeable()
	for i in essences:
		run.grant_pack(Pack.essence_card(souls[i * 3 % souls.size()].id))
	for i in specials:
		run.grant_pack([Pack.special_by_key(Engraving.POINTER), Pack.catalyst(Pack.CATALYST_GROUND), Pack.roll_special_engraving_pack()][i % 3])

func _first(shelf: String, big := 0) -> int:
	var uid := 0
	for pack in run.owned_packs:
		if Pack.shelf_of(pack) == shelf and not pack.is_catalyst() and not bench.reserved_uids().has(pack.pack_uid) \
				and (uid == 0 or (pack.stamp != null and pack.stamp.size() >= big and big > 0)):
			uid = pack.pack_uid
			if big == 0:
				break
	return uid

func _plug(shelf: String, cell: Vector2i, big := 0, joker := false) -> void:
	bench.set_armed(joker)
	workshop.slot_pack(_first(shelf, big))
	bench.hover_cell(0, cell.x, cell.y)
	await process_frame
	bench.hover_cell(0, cell.x, cell.y)

func _play() -> void:
	await _wait(60)
	game.call("_on_title_new_game")
	await _wait(200)
	run = game.get("run")
	var screen: TableScreen = game.get("table_screen")
	bench = screen.press_bench
	workshop = screen.workshop_window
	_stock(3, 1, 0, 0)
	game.call("_zoom_to_mode", CameraRig.Mode.WORKSHOP, true)
	await _wait(320)
	_shot("01_frueher_lauf")
	_dress_dice()
	_stock(120, 24, 11, 4)
	await _wait(90)
	_shot("02_voller_vorrat")
	for k in 3:
		var store := workshop.store(k)
		store.press(store.window_rect(0, 5).get_center())
		store.drag(store.window_rect(0, 5).get_center() - Vector2(20, 0))
		store.drag(store.window_rect(0, 5).get_center() - Vector2(20 + store.slot_rect(0, 0).size.x * (0.4 if k < 2 else 0.0), 0))
	game.set_process(false)
	game.set("_store_grab", null)
	for i in 30:
		game.call("_sync_bench_body")
		game.call("_sync_store_stamps")
		await process_frame
	_shot("03_band_gezogen")
	game.set_process(true)
	for store in workshop.stores():
		store.settle_hard()
		store.roll(-99)
	workshop.store(0).set_filter("1")
	workshop.store(1).set_filter("gold")
	await _wait(60)
	_shot("03b_auswahl")
	workshop.store(0).set_filter("")
	workshop.store(1).set_filter("")
	await _wait(60)
	await _hover_shot("04_zeiger_stempel", workshop.store().window_rect(1, 2).get_center())
	await _plug(Engraving.CATEGORY_NUMBER, Vector2i(2, 2), 3)
	await _wait(70)
	game.set_process(false)
	bench.hover_cell(0, 2, 2)
	for call: String in ["_sync_bench_body", "_sync_bench_stamps", "_sync_bench_plates", "_sync_store_stamps"]:
		game.call(call)
	await _wait(4)
	_shot("05_in_der_hand")
	game.set_process(true)
	bench.hover_cell(0, 2, 2)
	bench.dock_held()
	await _wait(70)
	_shot("06_platz_voll")
	await _hover_shot("07_zeiger_tausch", workshop.store().window_rect(0, 3).get_center())
	bench.set_armed(true)
	await _wait(20)
	_shot("08_joker_scharf")
	await _plug(Engraving.CATEGORY_MATERIAL, Vector2i(4, 4))
	bench.dock_held()
	await _plug(Pack.SHELF_ESSENCE, Vector2i(1, 1))
	bench.dock_held()
	await _plug(Engraving.CATEGORY_NUMBER, Vector2i(4, 1), 0, true)
	bench.dock_held()
	await _wait(90)
	_shot("09_plan_fertig")
	var rig: CameraRig = game.get("camera_rig")
	var home := rig.global_transform
	var mid := screen.pixel_to_world(bench.cross_rect().get_center())
	game.set_process(false)
	rig.set_process(false)
	rig.look_at_from_position(mid + Vector3(-15.0, 13.0, -3.0), mid + Vector3(3.0, 0.0, 1.0), Vector3.UP)
	await _wait(6)
	_shot("10_schraeg")
	rig.global_transform = home
	rig.set_process(true)
	game.set_process(true)
	bench.request_press()
	await _wait(160)
	_shot("11_gepraegt")
	run.toggle_kept(_first(Engraving.CATEGORY_NUMBER))
	run.toggle_kept(_first(Engraving.CATEGORY_NUMBER, 5))
	if run.merge_stop_of(Engraving.CATEGORY_NUMBER) != Pack.RARITY_EPIC:
		run.toggle_merge_stop(Engraving.CATEGORY_NUMBER, Pack.RARITY_EPIC)
	workshop.refresh()
	await _wait(60)
	await _hover_shot("12_zeiger_verschmelzen", bench.merge_rect(0).get_center())
	await _hover_shot("13_zeiger_alles", bench.merge_all_rect().get_center())
	bench.click(bench.merge_all_rect().get_center())
	await _wait(8)
	_shot("14_verschmelzen_brennt")
	await _wait(70)
	_shot("15_verschmolzen")
	game.set_process(false)
	bench.show_die_info(run.owned_pool[0])
	await _wait(6)
	_shot("16_wuerfel_karte")
	bench.show_die_info(run.owned_pool[0], 2)
	await _wait(6)
	_shot("17_seiten_karte")
	var after := run.owned_pool[0].instantiate()
	after.essence_id = "krypton"
	bench.show_soul_compare(run.owned_pool[0], after, run.owned_pool[0].essence_id)
	await _wait(6)
	_shot("18_essenz_vergleich")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))
	quit()
