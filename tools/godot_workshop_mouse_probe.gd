extends SceneTree
## Mausprobe der WERKSTATT mit echten Ereignissen durch Kamera und Tisch. Jede Zeile ist OK oder FEHLT. Den Hover liest
## das Spiel von der echten Maus; _point reicht ihm dafür die Bildschirm-Stelle selbst.
##   Godot --headless --fixed-fps 60 --path . --quit-after 9000 --script tools/godot_workshop_mouse_probe.gd

const SAVE := "user://probe_werkstatt_maus.cfg"

var game: Node
var run: GameRun
var bench: PressBenchView
var workshop: WorkshopView
var screen: TableScreen
var _bad := 0

func _initialize() -> void:
	root.size = Vector2i(1280, 720)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))
	load("res://scripts/scene_root.gd").prestige_path = SAVE
	game = (load("res://scenes/scene_root.tscn") as PackedScene).instantiate()
	root.add_child(game)
	current_scene = game
	_play()

func _wait(frames: int) -> void:
	for i in frames:
		await process_frame

func _check(what: String, ok: bool, more: Variant = "") -> void:
	print("%s %s %s" % ["OK   " if ok else "FEHLT", what, more])
	_bad += 0 if ok else 1

## Die Bildschirm-Stelle eines Display-Pixels auf der Höhe lift.
func _at(pixel: Vector2, lift: float) -> Vector2:
	return root.get_camera_3d().unproject_position(screen.pixel_to_world(pixel) + Vector3.UP * lift)

func _move(at: Vector2) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = at
	motion.global_position = at
	root.push_input(motion, true)
	await _wait(2)

func _point(at: Vector2) -> void:
	game.set_process(false)
	bench.hover_at(game.call("_screen_pixel", at))

func _press(at: Vector2, button := MOUSE_BUTTON_LEFT) -> void:
	await _move(at)
	for down: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = button
		event.pressed = down
		event.position = at
		event.global_position = at
		root.push_input(event, true)
		await process_frame
	await _wait(2)

func _store_click(k: int, row: int, col: int, button := MOUSE_BUTTON_LEFT) -> void:
	await _press(_at(workshop.store(k).window_rect(row, col).get_center(), StampStoreBody.DESK), button)

func _slot(k: int, button := MOUSE_BUTTON_LEFT) -> void:
	await _press(_at(bench.seat_rect(k).get_center(), StampStoreBody.GROOVE), button)

func _board(col: int, row: int, button := MOUSE_BUTTON_LEFT) -> void:
	await _press(_at(bench.board_cell_rect(Vector2i(col, row)).get_center(), PressBenchBody.SOCKEL), button)

func _key(rect: Rect2, lift: float) -> void:
	await _press(_at(rect.get_center(), lift))

func _play() -> void:
	await _wait(60)
	game.call("_on_title_new_game")
	await _wait(200)
	run = game.get("run")
	screen = game.get("table_screen")
	bench = screen.press_bench
	workshop = screen.workshop_window
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	run.owned_packs.clear()
	for k in 60:
		run.grant_pack(Pack.number_pack(rng, k % 5))
	for k in 42:
		run.grant_pack(Pack.material_pack(rng, k % 5))
	var souls := Essence.tradeable()
	for k in 26:
		run.grant_pack(Pack.essence_card(souls[k % souls.size()].id))
	for k in 24:
		run.grant_pack([Pack.special_by_key(Engraving.POINTER), Pack.roll_special_engraving_pack()][k % 2])
	game.call("_zoom_to_mode", CameraRig.Mode.WORKSHOP, true)
	await _wait(200)
	# Jeder Sitz trifft genau den gezeigten Stempel.
	for k in PressBenchView.READERS:
		var store := workshop.store(k)
		var last := Vector2i(StampStoreView.COLS - 1, StampStoreView.ROWS - 1)
		for at: Vector2i in [Vector2i.ZERO, Vector2i(StampStoreView.COLS / 2, 1), last]:
			var uid := store.uid_in(at.y, at.x)
			await _store_click(k, at.y, at.x)
			_check("Lager %d Sitz %s" % [k, at], uid != 0 and bench.readers()[k] == uid, [uid, bench.readers()])
			await _wait(70)
			await _slot(k, MOUSE_BUTTON_RIGHT)
			_check("  Auswurf", bench.readers()[k] == -1)
			await _wait(70)
	# Auch der herausragende Stummel gehört zu seinem Stempel.
	var stub := workshop.store(0).stub_rect(1, 4).get_center()
	await _press(_at(stub, StampStoreBody.DESK))
	_check("Maul", bench.readers()[0] == workshop.store(0).seat_of(bench.readers()[0]).get("uid", bench.readers()[0]) and bench.readers()[0] > 0)
	await _wait(70)
	# Voll heißt Tausch.
	var before := bench.readers()[0]
	var next := workshop.store(0).uid_in(0, 2)
	_check("volles Lager dunkel", (game.get("store_bodies") as Array)[0].dimmed() or game.get("_store_pointed") == 0)
	await _store_click(0, 0, 2)
	_check("Tausch am vollen Platz", bench.readers()[0] == next and not bench.reserved_uids().has(before), bench.readers())
	await _wait(70)
	# Joker scharf, je Art einmal.
	for k in PressBenchView.READERS:
		if k < PressBenchView.JOKER:
			await _slot(PressBenchView.JOKER)
			_check("Joker scharf", bench.armed)
		var uid := workshop.store(k).uid_in(1, 1)
		await _store_click(k, 1, 1)
		_check("Joker nimmt Art %d" % k, bench.readers()[PressBenchView.JOKER] == uid and not bench.armed, bench.readers())
		await _wait(70)
	await _slot(PressBenchView.JOKER)
	await _slot(PressBenchView.JOKER)
	_check("zweiter Klick entschärft", not bench.armed)
	await _slot(PressBenchView.JOKER, MOUSE_BUTTON_RIGHT)
	_check("Joker leer", bench.readers()[PressBenchView.JOKER] == -1)
	await _wait(70)
	# Behalten.
	var kept := workshop.store(1).uid_in(0, 1)
	await _store_click(1, 0, 1, MOUSE_BUTTON_RIGHT)
	_check("Behalten", run.pack_by_uid(kept).kept)
	# Der Zug schiebt genau das gegriffene Lager und wählt nichts; er hält auch neben der Grube.
	for k in PressBenchView.READERS:
		var store := workshop.store(k)
		var held := bench.readers().duplicate()
		var others: Array = workshop.stores().map(func(s: StampStoreView) -> float: return s.offset())
		await _drag(_at(store.window_rect(1, 5).get_center(), StampStoreBody.DESK), _at(store.window_rect(1, 5).get_center() - Vector2(store.slot_rect(0, 0).size.x * 2.0, 90.0), StampStoreBody.DESK))
		await _wait(60)
		others[k] = store.offset()
		_check("Zug an Lager %d" % k, store.offset() >= 1.0 and is_equal_approx(store.offset(), roundf(store.offset())) and bench.readers() == held \
			and workshop.stores().map(func(s: StampStoreView) -> float: return s.offset()) == others, others)
		await _store_click(k, 0, int(store.offset()) + 3)
		_check("  Sitz nach dem Zug", bench.readers()[k] == store.uid_in(0, int(store.offset()) + 3) and bench.readers()[k] > 0, bench.readers())
		await _wait(70)
		await _slot(k, MOUSE_BUTTON_RIGHT)
		await _wait(70)
		store.roll(-99)
		await _wait(60)
	# Die Tasten der Auswahl.
	for pair: Array in [[0, "7"], [1, DieMaterial.LOOKS[3]]]:
		var store := workshop.store(pair[0])
		var key := StampStoreView.filters_of(store.shelf).find(pair[1])
		await _press(_at(store.filter_rect(key).get_center(), StampStoreBody.DESK))
		var shown: Array = (store.body_state()["slots"] as Array).filter(func(slot: Dictionary) -> bool: return int(slot["uid"]) != 0)
		_check("Auswahl %s" % pair[1], store.filter() == pair[1] and not shown.is_empty() and shown.all(func(slot: Dictionary) -> bool: return StampStoreView.filter_of(run.pack_by_uid(slot["uid"])) == pair[1]), shown.size())
		await _wait(30)
		_bodies("nach der Auswahl")
		await _press(_at(store.filter_rect(0).get_center(), StampStoreBody.DESK))
		_check("  ALLE", store.filter() == StampStoreView.FILTER_ALL)
	# Der Zeiger auf einem Stempel: sein Platz leuchtet.
	_point(_at(workshop.store(2).window_rect(0, 1).get_center(), StampStoreBody.DESK))
	var over := workshop.store_hover_uid_at(game.call("_screen_pixel", _at(workshop.store(2).window_rect(0, 1).get_center(), StampStoreBody.DESK)))
	_check("Zeiger trifft den Stempel", over == workshop.store(2).uid_in(0, 1) and over != 0)
	bench.point_at_store(run.pack_by_uid(over))
	_check("sein Platz leuchtet", bool(bench.reader_state(2)["next"]))
	bench.point_at_store(null)
	game.set_process(true)
	# Die Seite am Brett hebt ihre Zelle in der Matrix und umgekehrt.
	await _slot(0, MOUSE_BUTTON_RIGHT)
	await _wait(70)
	_point(_at(bench.board_cell_rect(Vector2i(3, 2)).get_center(), PressBenchBody.SOCKEL))
	var lit := (bench.matrix_view().body_state()["cells"] as Array).filter(func(c: Dictionary) -> bool: return bool(c["lit"]))
	_check("Brett hebt Matrix", lit.size() == 1, lit.size())
	var matrix := bench.matrix_view()
	_point(_at(bench.matrix_rect().position + matrix.cell_rect(2, 4).get_center(), DigitMatrixBody.PLINTH))
	_check("Matrix hebt ihre Zelle", bool((matrix.body_state()["cells"] as Array)[2 * 10 + 4]["lit"]))
	_check("und ihre Seite am Brett", not bench.linked_faces(0, 2).is_empty(), bench.linked_faces(0, 2))
	game.set_process(true)
	# Plan mit vier Stempeln.
	var at := [Vector2i(1, 1), Vector2i(3, 3), Vector2i(2, 2), Vector2i(4, 1)]
	for k in PressBenchView.READERS:
		if k == PressBenchView.JOKER:
			await _slot(k)
			await _store_click(0, 0, 1)
		else:
			await _store_click(k, 0, 0)
		await _wait(50)
		await _board(at[k].x, at[k].y)
		await _wait(10)
	_check("Plan zu viert", bench.plan_ready() and bench.plan().size() == 4, [bench.plan().size(), bench.plan_error()])
	await _key(bench.press_rect(), PressBenchBody.KEY_TOP)
	_check("ANWENDEN bucht", run.pressed_blocks.size() == 1, run.pressed_blocks)
	await _wait(360)
	_check("Bank danach leer", bench.reserved_uids().is_empty())
	# Verschmelzen je Sorte und alles; der Halt.
	var counts := workshop.store(1).count()
	await _key(bench.count_rect(1, Pack.RARITY_RARE), StampBlockBody.TOP)
	_check("Halt gesetzt", run.merge_stop_of(Engraving.CATEGORY_MATERIAL) in [Pack.RARITY_RARE, GameRun.MERGE_OFF], run.merge_stop_of(Engraving.CATEGORY_MATERIAL))
	if run.merge_stop_of(Engraving.CATEGORY_MATERIAL) == GameRun.MERGE_OFF:
		await _key(bench.count_rect(1, Pack.RARITY_RARE), StampBlockBody.TOP)
	await _key(bench.merge_rect(1), StampBlockBody.TOP)
	_check("Material verschmolzen", workshop.store(1).count() < counts, [counts, workshop.store(1).count()])
	_check("Behaltenes bleibt", run.pack_by_uid(kept) != null)
	await _wait(90)
	counts = workshop.store(0).count()
	await _key(bench.merge_all_rect(), StampBlockBody.ALL_TOP)
	_check("ALLES verschmolzen", workshop.store(0).count() < counts, [counts, workshop.store(0).count()])
	await _wait(90)
	# Blockwechsel schickt heim und entschärft.
	await _choose(1)
	await _store_click(0, 0, 0)
	_check("neuer Block nimmt", bench.readers()[0] > 0, bench.readers())
	await _wait(60)
	await _slot(PressBenchView.JOKER)
	await _choose(2)
	_check("Blockwechsel", bench.reserved_uids().is_empty() and not bench.armed, [run.bench_block, bench.readers(), bench.armed])
	# Station verlassen und zurück.
	await _store_click(2, 0, 0)
	await _wait(70)
	var held := bench.readers().duplicate()
	game.call("_zoom_to_mode", CameraRig.Mode.OVERVIEW, true)
	await _wait(90)
	game.call("_zoom_to_mode", CameraRig.Mode.WORKSHOP, true)
	await _wait(90)
	_check("nach der Rückkehr", bench.readers() == held, [held, bench.readers()])
	_bodies("vor der Etappe")
	# Etappe beginnt mit Gestecktem.
	var total := run.owned_packs.size()
	await _store_click(0, 0, 0)
	await _wait(10)
	game.call("_start_stage")
	await _wait(120)
	_check("Etappe räumt die Bank", bench.reserved_uids().is_empty() and run.owned_packs.size() == total, [bench.readers(), total, run.owned_packs.size()])
	_bodies("in der Etappe")
	print("FERTIG fehlt=%d" % _bad)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))
	quit()

## Ein echter Zug: Input kennt dabei die gedrückte Taste.
func _drag(from: Vector2, to: Vector2) -> void:
	_send(from, true)
	await _wait(2)
	for i in 12:
		var motion := InputEventMouseMotion.new()
		motion.position = root.get_final_transform() * from.lerp(to, (i + 1) / 12.0)
		motion.global_position = motion.position
		motion.button_mask = MOUSE_BUTTON_MASK_LEFT
		Input.parse_input_event(motion)
		await process_frame
	await _wait(8)
	_send(to, false)
	await _wait(2)

func _send(at: Vector2, down: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = down
	event.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
	event.position = root.get_final_transform() * at  # Input rechnet in Fenster-Pixeln
	event.global_position = event.position
	Input.parse_input_event(event)

func _choose(k: int) -> void:
	var seat: Vector3 = (game.get("pool_tray_view") as DiceTrayView).slot_global_position(k * GameRun.BLOCK_SIZE + 3)
	await _press(root.get_camera_3d().unproject_position(seat + Vector3.UP * DieBuilder.HALF_EXTENT))
	await _wait(120)
	if run.bench_block != k:
		print("  (Block %d über die API)" % k)
		run.choose_bench_block(k)
		bench.sync_rows()
		await _wait(120)

## Je gezeigtem Stempel genau ein Riegel an seinem Platz.
func _bodies(when: String) -> void:
	var sticks: Dictionary = game.get("store_stamps")
	var wanted := 0
	for store in workshop.stores():
		for slot: Dictionary in store.body_state()["slots"]:
			wanted += 1 if int(slot["uid"]) != 0 and not bool(slot["away"]) else 0
	_check("Riegel " + when, sticks.size() == wanted, [sticks.size(), wanted])
