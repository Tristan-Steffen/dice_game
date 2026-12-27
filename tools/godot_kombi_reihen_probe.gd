extends SceneTree
## Sichtprobe der KOMBINATIONS-REIHEN und ihrer Module (docs/plan_kombi_reihen.md) im echten Spiel, mit
## festen Kameras (die Maus neigt das Rig). Fünf Läufe: "reihen" (Tisch, Station, Nahsicht, Klickwege),
## "orte" (Wett-Fassung, Grube samt Paket und Topf, Schwarzmarkt, Bibliothek; einzeln als "orte wetten|grube|haus") und "wege" (Einbau per Tipp und
## Zug, Umstecken, Verschmelzen, eine gespielte Hand, Rückblick, Neustart), "verschmelzen" (Zwillinge,
## Zeremonie, Sperre, Klick und Laufwechsel darin, Schwarzmarkt bei vollem Brett) und "wertung" (Ansage,
## Rampenlicht, eine Hand, Boss-Drossel). Aufruf:
##   Godot --path . --resolution 1280x720 --position 4000,2400 --quit-after 4000 \
##     --script tools/godot_kombi_reihen_probe.gd -- reihen
## Bilder: E:/Generated Images/Fumble/kombi_reihen_bau_2026-12-22/

const OUT := "E:/Generated Images/Fumble/kombi_reihen_bau_2026-12-22/"
const FORWARD := Vector3(0.2588, -0.9659, 0.0)

var game: Node
var run: GameRun
var rig: CameraRig
var cam: Camera3D

func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	game = (load("res://scenes/scene_root.tscn") as PackedScene).instantiate()
	root.add_child(game)
	current_scene = game
	_go.call_deferred()

func _wait(s: float) -> void:
	await create_timer(s).timeout

func _shot(title: String) -> void:
	await _wait(0.3)
	root.get_texture().get_image().save_png(OUT + title + ".png")
	print("PROBE ", title)

func _go() -> void:
	await _wait(2.5)
	game.call("_on_title_new_game")
	await _wait(4.0)
	run = game.get("run")
	rig = game.get("camera_rig")
	rig.set_tilt_locked(true)
	cam = Camera3D.new()
	cam.fov = rig.fov
	cam.near = 0.5
	cam.far = rig.far
	root.add_child(cam)
	cam.current = true
	if OS.get_cmdline_user_args().has("orte"):
		await _places()
	elif OS.get_cmdline_user_args().has("verschmelzen"):
		await _merging()
	elif OS.get_cmdline_user_args().has("wertung"):
		await _scoring()
	elif OS.get_cmdline_user_args().has("wege"):
		await _paths()
	else:
		await _rows()
	quit()

func _overview() -> void:
	cam.fov = rig.fov
	cam.global_transform = Transform3D(rig.anchor_basis, rig.anchor_origin)

func _station() -> void:
	cam.fov = rig.fov
	var d := maxf(CameraRig.COMBOS_NEAREST, rig.tilted_fit_distance(rig.combos_half, CameraRig.COMBOS_MARGIN))
	cam.global_transform = Transform3D(CameraRig.ZOOM_BASIS,
		rig.station_target(CameraRig.Mode.COMBOS) - CameraRig.ZOOM_FORWARD * d)

func _over(at: Vector3, distance: float, fov := 40.0) -> void:
	cam.fov = fov
	cam.look_at_from_position(at - FORWARD * distance, at, Vector3(1, 0, 0))

func _part(id: String, level: int, counter := 0) -> ComboPart:
	var part := ComboPart.make(id)
	if part.has_levels():
		part.level = level
	part.counter = counter
	return part

func _views() -> Array:
	return game.get("combo_rows")

func _put(row: int, parts: Array) -> void:
	for slot in parts.size():
		if parts[slot] == null:
			continue
		run.combo_parts[row] = run.parts_of(row).duplicate()
		run.combo_parts[row][slot] = parts[slot]
	run.combo_parts_changed.emit(row)

# --- Lauf 1 --------------------------------------------------------------------------------------

func _rows() -> void:
	_overview()
	await _shot("01_uebersicht_leer")
	_station()
	await _shot("02_station_leer")
	_measure_names()
	_put(0, [_part(ComboPart.SERIES_RESISTOR, 1), _part(ComboPart.SOLDER_JOINT, 2), _part(ComboPart.RELAY, 3),
		_part(ComboPart.AMPLIFIER_TUBE, 0), _part(ComboPart.COUPLING, 0)])
	_put(1, [_part(ComboPart.COUNTER, 1, 26), _part(ComboPart.SERIES_TERMINAL, 3), _part(ComboPart.STARTER, 2), _part(ComboPart.PARALLEL_CIRCUIT, 0)])
	_put(2, [_part(ComboPart.COIN_VALIDATOR, 1), _part(ComboPart.POWER_PICKUP, 3), _part(ComboPart.RESONATOR, 0, 3)])
	_put(3, [_part(ComboPart.PARALLEL_CIRCUIT, 0), _part(ComboPart.AFTERBURNER, 0, 1)])
	await _shot("03_station_module")
	_check_picks()
	var rows := _views()
	(rows[1] as ComboRowView).set_glow(ComboRows.keys_of(1)[1], 1.0)
	(rows[2] as ComboRowView).set_throttled(ComboRows.keys_of(2)[0], true)
	game.set_process(false)  # sonst nimmt der Abgleich der Ansage die Marke ab
	(rows[0] as ComboRowView).set_call(ComboRows.keys_of(0)[2], "ANSAGE ×3", RigTable.CALL_COLOR)
	await _shot("04_station_gold_aus_ansage")
	_over((rows[0] as Node3D).global_position + Vector3(-3.6, 0, 4.5), 27.0)
	await _shot("05_nah_rechts")
	_over((rows[2] as Node3D).global_position + Vector3(-1.0, 0, 4.5), 27.0)
	await _shot("06_nah_unten")
	(rows[0] as ComboRowView).set_call(ComboRows.keys_of(0)[2], "", Color.WHITE)
	_put(0, [_part(ComboPart.SHUNT, 1), _part(ComboPart.SHUNT, 3), _part(ComboPart.OUTPUT_STAGE, 2),
		_part(ComboPart.HIGH_VOLTAGE_TUBE, 0), _part(ComboPart.COUNTER, 3, 140)])
	game.call("_sync_combo_sockets", 0)
	_put(3, [null, _part(ComboPart.AFTERBURNER, 0, 0)])
	(rows[3] as ComboRowView).set_socket_hover(0)
	for key in ComboRows.keys_of(2):
		(rows[2] as ComboRowView).set_throttled(key, true)
	(rows[1] as ComboRowView).set_socket_beckon(true, true)
	_station()
	await _shot("07_station_zweite_module_reihe_aus_zeiger")
	_overview()
	await _shot("08_uebersicht_voll")
	var at := (rows[1] as Node3D).global_position + Vector3(0, 0.6, 5.0)
	cam.fov = 34.0
	cam.look_at_from_position(at + Vector3(-15, 12, 8), at, Vector3.UP)
	await _shot("09_schraeg")

func _measure_names() -> void:
	var least := INF
	for view: ComboRowView in _views():
		for label in view.find_children("Name*", "Label3D", true, false):
			var up: Vector3 = label.global_basis.y.normalized() * label.pixel_size * 96.0 * 0.5
			var px := cam.unproject_position(label.global_position + up).distance_to(cam.unproject_position(label.global_position - up))
			least = minf(least, px)
	print("PROBE kleinster Name ", snappedf(least, 0.1), " px")

## Der Zeigerweg des Spiels: jede Zeile antwortet mit ihrem Schlüssel, jeder Platz mit Reihe und Nummer.
func _check_picks() -> void:
	var good := 0
	var bad := 0
	for view: ComboRowView in _views():
		for key in ComboRows.keys_of(view.row):
			var name_label := view.find_child("Name%d" % view.line_of(key), true, false) as Node3D
			var pick: Dictionary = game.call("_part_pick_at", cam.unproject_position(name_label.global_position))
			if pick == {"row": view.row, "slot": -1, "key": key}: good += 1
			else:
				bad += 1
				print("PROBE FALSCH Zeile ", key, " ", pick)
		for slot in view.socket_count():
			var pick: Dictionary = game.call("_part_pick_at", cam.unproject_position(view.slot_world(slot) + Vector3.UP * ComboPartBody.TOP))
			if pick == {"row": view.row, "slot": slot, "key": ""}: good += 1
			else:
				bad += 1
				print("PROBE FALSCH Platz ", view.row, "/", slot, " ", pick)
	print("PROBE Klickwege richtig ", good, " falsch ", bad)

# --- Lauf 2 --------------------------------------------------------------------------------------

## Drei Teile (je unter einer Minute), wählbar als zweites Wort: "wetten", "grube", "haus"; ohne alle.
func _places() -> void:
	var words := OS.get_cmdline_user_args()
	var every := not (words.has("wetten") or words.has("grube") or words.has("haus"))
	if every or words.has("wetten"):
		await _bet_places()
	if every or words.has("grube"):
		await _pit_places()
	if every or words.has("haus"):
		await _house_places()

func _loot_part(id: String, level := 1, tier := 1) -> Dictionary:
	return {"kind": PotPrize.ITEM_PART, "tier": tier, "part": _part(id, level)}

func _bet(id: String, prize: Dictionary, stake := {}) -> SideBet:
	for t: Dictionary in SideBet.TEMPLATES:
		if t["id"] != id:
			continue
		var bet := SideBet._from_template(t, run.round_goal)
		if stake.is_empty():
			bet.stake_gem(Pack.RARITY_COMMON)
		else:
			bet.stake_loot(stake)
		bet.prize = prize
		bet.prize_tier = int(prize.get("tier", 0))
		return bet
	return null

func _open_bets(bets: Array[SideBet]) -> SideBetPanel:
	var panel := (game.get("table_screen") as TableScreen).side_bet_window
	run.active_side_bets.clear()
	run.pot.gems = Pot.split(9000)
	game.call("_open_side_bet_betting")
	panel.open_betting(bets)
	return panel

## Alle setzen, warten, die Auslage schließen.
func _place_all(bets: Array[SideBet]) -> SideBetPanel:
	var panel := _open_bets(bets)
	for i in bets.size():
		panel.place(i)
	await _wait(2.8)
	game.call("_close_side_bet_betting")
	await _wait(0.4)
	return panel

func _over_socket(index: int, distance: float) -> void:
	var socket := (game.get("bet_sockets") as Array)[index] as Node3D
	_over(Vector3(socket.global_position.x, 0, socket.global_position.z), distance)

func _bet_places() -> void:
	run.pot.add_loot(_loot_part(ComboPart.SERIES_TERMINAL))
	run.pot.add_loot(_loot_part(ComboPart.RELAY))
	game.call("_pot_hard")
	var stick := {"kind": PotPrize.ITEM_STAMP, "tier": 1, "pack": Pack.material_pack(null, 1)}
	var panel := _open_bets([_bet("collector", stick, run.pot.loot[0]), _bet("full_house", _loot_part(ComboPart.COUNTER)),
		_bet("patent", _loot_part(ComboPart.STARTER))] as Array[SideBet])
	var body := (game.get("bet_sockets") as Array)[0] as BetSocketBody
	_over_socket(1, 34.0)
	await _wait(0.8)
	panel.place(0)
	await _wait(0.62)
	_snap("60_einsatz_modul_fliegt")
	await _wait(0.45)
	_snap("61_einsatz_modul_landet")
	await _wait(1.8)
	_say("nach dem Einsatz liegt der Riegel, die Fassung ruht", body.settled() and not body._side)
	await _shot("62_einsatz_wurde_riegel")
	panel.place(1)
	panel.place(2)
	await _wait(2.0)
	game.call("_close_side_bet_betting")
	panel = await _place_all([_bet("collector", _loot_part(ComboPart.COUNTER)), _bet("chain_reaction", _loot_part(ComboPart.SERIES_TERMINAL)),
		_bet("high_roller", _loot_part(ComboPart.RELAY))] as Array[SideBet])
	game.set("round_best_hand_score", 260.0)
	game.set("round_combo_keys", {DiceScoring.SMALL_STRAIGHT: 1})
	game.call("_refresh_side_bet_panel")
	_over_socket(1, 22.0)
	await _wait(0.5)
	await _shot("63_drei_module_laufen")
	panel._verdicts[0] = SideBetPanel.Verdict.WON
	panel._verdicts[1] = SideBetPanel.Verdict.LOST
	await _wait(1.6)
	await _shot("64_gewonnen_verloren_laeuft")
	_overview()
	await _shot("65_wetten_uebersicht")
	_over(Vector3(0, 0, 6), 40.0)
	await _shot("66_wetten_neben_der_grube")
	var essence := {"kind": PotPrize.ITEM_SOUL, "tier": 2, "pack": Pack.essence_card(Essence.all()[3].id)}
	await _place_all([_bet("efficiency", {"kind": PotPrize.ITEM_CHARM, "tier": 3, "charm": Charm.chimney_sweep()}),
		_bet("full_house", PotPrize.powerbank_piece()), _bet("collector", stick)] as Array[SideBet])
	_over_socket(1, 24.0)
	await _shot("67_charm_powerbank_riegel")
	await _place_all([_bet("efficiency", PotPrize.money_piece(3)), _bet("full_house", PotPrize.energy_piece(2)),
		_bet("two_pair", essence)] as Array[SideBet])
	await _shot("68_chips_energie_essenz")
	run.active_side_bets.clear()
	(game.get("table_screen") as TableScreen).side_bet_window.clear()

func _full_loot() -> void:
	run.pot.loot.clear()
	run.pot.gems = Pot.split(420)
	for part: Dictionary in [_loot_part(ComboPart.SERIES_RESISTOR, 1, 0), _loot_part(ComboPart.RELAY), _loot_part(ComboPart.COUNTER, 1, 2),
			_loot_part(ComboPart.SHUNT, 1, 2), _loot_part(ComboPart.SERIES_TERMINAL)]:
		run.pot.add_loot(part)
	run.pot.add_loot({"kind": PotPrize.ITEM_STAMP, "tier": 1, "pack": Pack.material_pack(null, 1)})
	run.pot.add_loot({"kind": PotPrize.ITEM_STAMP, "tier": 0, "pack": Pack.number_pack(null, 0)})
	run.pot.add_loot({"kind": PotPrize.ITEM_CHARM, "tier": 3, "charm": Charm.chimney_sweep()})
	run.pot.add_loot(PotPrize.money_piece(1))
	run.pot.add_loot(PotPrize.energy_piece(1))

## Jedes liegende Stück der Beute bleibt unter dem Glas.
func _loot_top() -> float:
	var top := -INF
	for nodes: Array in (game.get("pot_loot") as PotLootBody).pieces_in("heap"):
		for node: Node3D in nodes:
			var high := node.global_position.y + PotLootBody.item_bounds(node).end.y
			print("PROBE   ", node.name, " ", node.global_position.snappedf(0.01), " oben %.2f" % high, " gedreht %d°" % roundi(rad_to_deg(node.global_basis.get_euler().y)),
				" geneigt %d°" % roundi(rad_to_deg(node.global_basis.y.angle_to(Vector3.UP))))
			top = maxf(top, high)
	return top

func _pit_places() -> void:
	_full_loot()
	game.call("_pot_hard")
	_over(DicePit.PIT_CENTER, 34.0)
	await _wait(6.5)
	print("PROBE Beute oben ", _loot_top(), " Glas ", DicePit.FLOOR_TOP)
	await _shot("69_kanal_voll")
	run.pot.add_loot(_loot_part(ComboPart.SOLDER_JOINT, 1, 0))
	game.set("_pot_shown", game.call("_pot_view"))
	await _wait(PotLootBody.MINT_TIME + 0.2)
	_snap("70_modul_wird_gepraegt")
	await _wait(3.0)
	print("PROBE Beute oben ", _loot_top())
	await _shot("70b_modul_liegt")
	# Das Paket öffnet, die Beute liegt darunter.
	for id: String in [ComboPart.SERIES_RESISTOR, ComboPart.SERIES_TERMINAL, ComboPart.POWER_PICKUP]:
		var part := _part(id, 1)
		part.from_pack = true
		run.pending_parts.append(part)
	run.module_keeps = 1
	game.set("_module_bag_open", false)
	var bag: CardPackView = game.call("_spawn_bag", ModulePack.make(ModulePack.GRADE_COMMON), Vector3(0, 6, 20))
	game.call("_start_module_bag_show", bag)
	run.pending_parts_changed.emit()
	await _wait(1.36)
	print("PROBE Einbau ", game.call("_part_install_forced"), " Phase ", game.get("phase"), " Glas gedeckt ", (game.get("pot_floor") as PotFloorBody).cover())
	_over(DicePit.PIT_CENTER + Vector3(0, 0, 3), 26.0)
	await _wait(0.12)
	_snap("71_paket_erstes_steigt")
	await _wait(0.2)
	_snap("72_paket_eins_fliegt")
	await _wait(2.0)
	await _freeze()
	_point(Vector2(5, 5))
	await _shot("73_drei_module")
	game.set("_pit_selected", run.pending_parts[1])
	await _wait(0.5)
	await _shot("74_gewaehlt")
	for id: String in [ComboPart.COUNTER, ComboPart.SHUNT]:
		var part := _part(id, 1)
		part.from_pot = true
		run.pending_parts.append(part)
	await _wait(0.6)
	await _shot("75_fuenf_warten")
	run.pending_parts.clear()
	run.pending_parts_changed.emit()
	await _wait(2.0)
	# Der Topf nach dem Boss.
	_full_loot()
	run.pot.gems = Pot.split(900)
	run.pot_payout_pending = true
	game.call("_pot_hard")
	game.set("phase", game.Phase.PAYOUT)
	_over(DicePit.PIT_CENTER, 34.0)
	game.call("_pot_payout_hold")
	for i in 900:
		await process_frame
		if (game.get("pot_loot") as PotLootBody).shelf_points().size() >= 10:
			break
	await _wait(1.9)
	await _shot("76_topf_auf_dem_glas")
	await _wait(1.0)
	await _shot("76b_module_bleiben")
	for i in 900:
		await process_frame
		if not bool(game.get("_pot_holding")):
			break
	game.set("phase", game.Phase.IDLE)
	await _wait(1.0)
	_point(Vector2(5, 5))
	await _freeze()
	await _shot("77_topf_module_warten")
	run.pending_parts.clear()
	run.pending_parts_changed.emit()

func _house_places() -> void:
	run.round_number = 2
	run.storage_rows = 4
	run.energy = run.energy_cap()
	run.secret_stock[0] = run._secret_part_offer()
	run.secret_stock[1] = run._secret_part_offer()
	run.secret_stock_changed.emit()
	game.set("_secret_hard", true)
	var screen := game.get("table_screen") as TableScreen
	_over(screen.pixel_to_world(screen.secret_part_px("bay0").merge(screen.secret_part_px("bay1")).get_center()), 24.0)
	await _wait(1.5)
	await _shot("78_schwarzmarkt")
	var bank := game.find_children("*", "TableBankView", true, false)[0] as TableBankView
	var rect: Rect2 = TableBankView.section_rects(TableBankView.tray_rect(TableBodyView.free_band()))["MODULE"]
	_over(Vector3(rect.get_center().x + 3.0, 0, rect.get_center().y), 34.0)
	for id: String in [ComboPart.SERIES_RESISTOR, ComboPart.SERIES_TERMINAL, ComboPart.COUNTER, ComboPart.SHUNT, ComboPart.PARALLEL_CIRCUIT]:
		for i in bank.item_count():
			if bank.item_title(i) == ComboPart.make(id).display_name:
				_point(cam.unproject_position(bank.item_ray(i)))
				game.set_process(false)
				bank.show_item(i)
		await _wait(0.2)
		await _shot("79_bibliothek_" + id)
	game.set_process(true)

# --- Lauf 3 --------------------------------------------------------------------------------------

func _say(what: String, ok: bool) -> void:
	print("PROBE ", "ok     " if ok else "FALSCH ", what)

func _button(at: Vector2, down: bool) -> InputEventMouseButton:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = down
	event.position = at
	return event

func _motion(at: Vector2) -> InputEventMouseMotion:
	var event := InputEventMouseMotion.new()
	event.position = at
	return event

func _slot_px(row: int, slot: int) -> Vector2:
	return root.get_camera_3d().unproject_position((_views()[row] as ComboRowView).slot_world(slot) + Vector3.UP * 0.5)

func _line_px(key: String) -> Vector2:
	var view := _views()[ComboRows.row_of(key)] as ComboRowView
	return root.get_camera_3d().unproject_position((view.find_child("Name%d" % view.line_of(key), true, false) as Node3D).global_position)

func _pend(ids: Array, from_pack: bool) -> void:
	for id: String in ids:
		var part := _part(id, 1)
		part.from_pack = from_pack
		run.pending_parts.append(part)
	run.module_keeps = ids.size() if from_pack else 0
	run.pending_parts_changed.emit()

func _paths() -> void:
	rig.current = true
	# Aus der Hand: ein Tipp auf den fünften Platz, einer auf eine Zeile.
	_pend([ComboPart.SERIES_TERMINAL], false)
	await _wait(1.8)
	game.call("_handle_part_install_input", _button(_slot_px(0, 4), true))
	_say("Tipp steckt in Reihe 0, Platz 4", run.parts_of(0)[4] != null)
	await _wait(1.8)
	_say("sein Körper steht dort", (_views()[0] as ComboRowView).slot_body(4) != null and (_views()[0] as ComboRowView).slot_body(4).visible)
	_pend([ComboPart.STARTER], false)
	await _wait(1.8)
	game.call("_handle_part_install_input", _button(_line_px(ComboRows.keys_of(2)[2]), true))
	_say("Tipp auf eine Zeile steckt in ihren ersten freien Platz", run.parts_of(2)[0] != null)
	await _wait(1.8)
	# Aus der Grube gezogen, das zweite auf seinen Zwilling.
	_pend([ComboPart.RELAY, ComboPart.RELAY], true)
	await _wait(1.8)
	for target: Vector2i in [Vector2i(3, 1), Vector2i(3, 1)]:
		var part: ComboPart = run.pending_parts[0]
		var body: Node3D = (game.get("_pit_part_bodies") as Dictionary)[part]
		var from := root.get_camera_3d().unproject_position(body.global_position + Vector3.UP * 0.8)
		game.call("_handle_part_install_input", _button(from, true))
		game.call("_handle_part_install_input", _motion(from + Vector2(40, 0)))
		game.call("_handle_part_install_input", _motion(_slot_px(target.x, target.y)))
		await _wait(0.6)
		if run.pending_parts.size() == 2:
			await _shot("30_zug_ueber_dem_platz")
		game.call("_handle_part_install_input", _button(_slot_px(target.x, target.y), false))
		await _wait(1.8)
	var merged: ComboPart = run.parts_of(3)[1]
	_say("Zug steckt, der Zwilling verschmilzt zu Stufe II", merged != null and merged.level == 2)
	_say("der Körper zeigt das neue Exemplar", (_views()[3] as ComboRowView).slot_body(1).part == merged)
	# Umstecken an der Station.
	game.call("_zoom_to_mode", CameraRig.Mode.COMBOS)
	await _wait(1.2)
	_say("Zug beginnt", game.call("_try_start_part_drag", _slot_px(0, 4)))
	game.call("_handle_part_drag_input", _motion(_slot_px(0, 4) + Vector2(60, 60)))
	game.call("_handle_part_drag_input", _motion(_slot_px(1, 3)))
	await _shot("31_umstecken_in_der_hand")
	game.call("_handle_part_drag_input", _button(_slot_px(1, 3), false))
	_say("umgesteckt von 0/4 nach 1/3", run.parts_of(0)[4] == null and run.parts_of(1)[3] != null)
	# Eine Hand mit Modulen in jeder Reihe.
	_put(0, [null, _part(ComboPart.SERIES_RESISTOR, 1)])
	_put(1, [_part(ComboPart.SOLDER_JOINT, 2), _part(ComboPart.PARALLEL_CIRCUIT, 0), _part(ComboPart.COUNTER, 1)])
	_put(2, [null, _part(ComboPart.HIGH_VOLTAGE_TUBE, 0), _part(ComboPart.PARALLEL_CIRCUIT, 0)])
	_put(3, [_part(ComboPart.COIN_VALIDATOR, 1), null])
	game.call("_zoom_to_mode", CameraRig.Mode.PIT)
	await _wait(1.0)
	game.call("_on_throw_button_pressed")
	for i in 900:
		await process_frame
		if bool(game.get("has_rolled_current_hand")) and int(game.get("phase")) == 0:
			break
	await _wait(1.0)
	var options: Array = game.call("_pit_options")
	_say("es liegt etwas", not options.is_empty())
	if options.is_empty():
		return
	var key := String(options[-1]["key"])
	_say("Klick auf die Zeile wählt %s" % key, game.call("_try_declare_combo", _line_px(key)))
	_say("ein Platz wählt nichts", not game.call("_try_declare_combo", _slot_px(0, 0)))
	_overview_cam()
	await _shot("32_gewaehlte_zeile")
	game.call("_on_take_button_pressed")
	await _wait(0.9)
	await _shot("33_wertung")
	# Der Rückblick steht nur im Spalt zwischen Wertung und nächstem Wurf offen.
	for i in 2400:
		await process_frame
		if game.call("_log_can_open"):
			break
	_say("die Hand ist gewertet", float(game.get("round_best_hand_score")) > 0.0)
	game.call("_on_log_button_pressed")
	await _wait(0.4)
	_say("Rückblick offen", bool(game.get("log_open")))
	if bool(game.get("log_open")):
		game.call("_on_log_entry_selected", 0)
		await _wait(0.8)
		await _shot("34_rueckblick")
		game.call("_on_log_button_pressed")
	_say("Rückblick zu, die Belegung lebt", not bool(game.get("log_open")) and (_views()[1] as ComboRowView).socket_part(3) == run.parts_of(1)[3])
	# Neuer Lauf: leere Plätze, keine Marken.
	game.call("_reset_game")
	await _wait(4.0)
	var clean := true
	for view: ComboRowView in _views():
		for slot in view.socket_count():
			clean = clean and view.socket_part(slot) == null and view.slot_body(slot) == null
		for combo_key in ComboRows.keys_of(view.row):
			clean = clean and view.glow(combo_key) < 0.01 and view.call_text(combo_key) == ""
	_say("nach dem Neustart ist alles leer", clean)

func _overview_cam() -> void:
	cam.current = true
	_station()

# --- Lauf 4: Verschmelzen --------------------------------------------------------------------------

func _snap(title: String) -> void:
	root.get_texture().get_image().save_png(OUT + title + ".png")
	print("PROBE ", title)

## Die Lage des Rigs einfrieren, sobald es steht.
func _freeze() -> void:
	for i in 240:
		await process_frame
		if not rig.is_animating:
			break
	cam.fov = rig.fov
	cam.global_transform = rig.global_transform
	cam.current = true

func _point(at: Vector2) -> void:
	game.set("probe_pointer", at)

func _info() -> String:
	var view := game.get("pit_module_info") as PitModuleInfoView
	return "%s | %s" % [view.title_label.text, view.body_label.text.replace("\n", " / ")] if view != null and view.visible else ""

func _body_px(part: ComboPart) -> Vector2:
	var body: Node3D = (game.get("_pit_part_bodies") as Dictionary)[part]
	return root.get_camera_3d().unproject_position(body.global_position + Vector3.UP * 0.8)

func _twins() -> Array:
	var out: Array = []
	for view: ComboRowView in _views():
		for slot in view.socket_count():
			if view.socket_twin(slot):
				out.append(Vector2i(view.row, slot))
	return out

## Keine Zeremonie, kein Rest: jeder Platz zeigt genau den Körper seines Moduls.
func _settled() -> bool:
	if bool(game.get("_install_seating")) or not (game.get("_seat_show") as Dictionary).is_empty():
		return false
	for view: ComboRowView in _views():
		for slot in view.socket_count():
			var part: ComboPart = run.parts_of(view.row)[slot]
			var body := view.slot_body(slot)
			if view.holds_twin(slot) or view.slot_away(slot) or (part == null) != (body == null):
				return false
			if body != null and (body.part != part or not body.visible or not body.position.is_zero_approx()
					or not is_equal_approx(body.shape_share(), 1.0)):
				return false
	return true

func _tap(at: Vector2) -> void:
	game.call("_handle_part_install_input", _button(at, true))
	game.call("_handle_part_install_input", _button(at, false))

func _clear_board() -> void:
	run.pending_parts.clear()
	run.module_keeps = 0
	run.pending_parts_changed.emit()
	for row in ComboRows.ROWS:
		run.combo_parts[row] = []
		run.combo_parts_changed.emit(row)

func _drag(from: Vector2i, to: Vector2i) -> bool:
	if not game.call("_try_start_part_drag", _slot_px(from.x, from.y)):
		return false
	game.call("_handle_part_drag_input", _motion(_slot_px(from.x, from.y) + Vector2(60, 60)))
	game.call("_handle_part_drag_input", _motion(_slot_px(to.x, to.y)))
	_point(_slot_px(to.x, to.y))
	await _wait(0.3)
	return true

func _drop(to: Vector2i) -> void:
	game.call("_handle_part_drag_input", _button(_slot_px(to.x, to.y), false))

func _merging() -> void:
	await _merge_from_pack()
	await _merge_locked()
	await _merge_at_station()
	await _market_full()
	await _merge_run_change()

func _merge_from_pack() -> void:
	var old := _part(ComboPart.SOLDER_JOINT, 1)
	_put(0, [_part(ComboPart.RELAY, 1), null, _part(ComboPart.SOLDER_JOINT, 2)])
	_put(2, [_part(ComboPart.STARTER, 1), old])
	_pend([ComboPart.SOLDER_JOINT, ComboPart.COUNTER, ComboPart.POWER_PICKUP], true)
	run.module_keeps = 1
	await _wait(1.8)
	await _freeze()
	_point(Vector2(5, 5))
	await _wait(0.2)
	_say("ohne Wahl leuchtet kein Zwilling", _twins().is_empty())
	_tap(_body_px(run.pending_parts[0]))
	await _wait(0.4)
	_say("genau der Zwilling leuchtet %s" % [_twins()], _twins() == [Vector2i(2, 1)])
	print("PROBE Auskunft: ", _info())
	await _shot("40_gruene_zwillinge")
	for spot: Array in [[Vector2i(2, 1), "41_auskunft_verschmelzen"], [Vector2i(0, 0), "42_auskunft_ersetzt"], [Vector2i(1, 2), "43_auskunft_einbau"]]:
		_point(_slot_px(spot[0].x, spot[0].y))
		await _wait(0.2)
		print("PROBE Auskunft: ", _info())
		await _shot(spot[1])
	var at := _slot_px(2, 1)
	_tap(at)
	var merged: ComboPart = run.parts_of(2)[1]
	_say("sofort gebucht: Stufe II am Ziel", merged != null and merged.level == 2 and merged.id == ComboPart.SOLDER_JOINT)
	_say("das Verschmelzen war die eine Wahl, der Rest verfällt", run.module_keeps == 0 and run.pending_parts.is_empty())
	_say("der Platz trägt schon den neuen Körper", (_views()[2] as ComboRowView).slot_body(1).part == merged and (_views()[2] as ComboRowView).holds_twin(1))
	_point(Vector2(5, 5))
	var started := Time.get_ticks_msec()
	_over((_views()[2] as Node3D).global_position + Vector3(0.6, 0.0, 6.0), 24.0)
	await _wait(0.16)
	_snap("44_zeremonie_bogen")
	while (_views()[2] as ComboRowView).holds_twin(1) and (_views()[2] as ComboRowView).socket_flash(1) <= 0.0:
		await process_frame
	await process_frame
	_snap("45_zeremonie_blitz")
	while (_views()[2] as ComboRowView).holds_twin(1):
		await process_frame
	await _wait(0.05)
	_snap("46_zeremonie_stufe_waechst")
	while (_views()[2] as ComboRowView).slot_body(1).shape_share() < 0.999:
		await process_frame
	print("PROBE Zeremonie samt Bildern ", Time.get_ticks_msec() - started, " ms")
	await _wait(0.9)
	_say("danach steht alles fertig", _settled())
	await _shot("47_ergebnis_stufe_zwei")
	# Ein Klick mitten in der Zeremonie springt ans Ende.
	_clear_board()
	await _wait(1.4)
	_put(3, [_part(ComboPart.COUNTER, 1, 6)])
	_pend([ComboPart.COUNTER], false)
	run.pending_parts[0].counter = 3
	await _wait(1.6)
	await _freeze()
	_point(_slot_px(3, 0))
	await _wait(0.2)
	print("PROBE Auskunft: ", _info())
	_tap(_slot_px(3, 0))
	await _wait(0.1)
	_say("die Zeremonie läuft", bool(game.get("_install_seating")) and not _settled())
	game.call("_unhandled_input", _button(Vector2(640, 300), true))
	_say("ein Klick springt ans Ende", _settled())
	_say("die Stände sind addiert", run.parts_of(3)[0].counter == 9 and run.parts_of(3)[0].level == 2)
	_say("das Zählwerk zeigt sie: %s" % (_views()[3] as ComboRowView).slot_body(0).digits_text(),
		(_views()[3] as ComboRowView).slot_body(0).digits_text() == "010")
	await _wait(1.6)
	_say("nichts kommt nach", _settled())

## Bearbeitungs-Fenster zu: der Zwilling nimmt nicht, und die Auskunft sagt warum.
func _merge_locked() -> void:
	_clear_board()
	await _wait(1.0)
	_put(1, [_part(ComboPart.RELAY, 1)])
	_pend([ComboPart.RELAY], true)
	await _wait(1.8)
	await _freeze()
	_tap(_body_px(run.pending_parts[0]))
	game.set("round_committed", true)
	_point(Vector2(5, 5))
	await _wait(0.2)
	_say("zu: kein Zwilling leuchtet", _twins().is_empty())
	print("PROBE Auskunft: ", _info())
	_point(_slot_px(1, 0))
	await _wait(0.2)
	print("PROBE Auskunft: ", _info())
	await _shot("48_auskunft_gesperrt")
	_tap(_slot_px(1, 0))
	_say("nichts gebucht", run.pending_parts.size() == 1 and run.parts_of(1)[0].level == 1 and run.module_keeps == 1 and _settled())
	# Volles Brett samt Zwilling: das Modul wartet, ohne den Tisch zu sperren, und paßt, sobald das Fenster aufgeht.
	_fill()
	run.combo_parts[1][0] = _part(ComboPart.RELAY, 1)
	run.combo_parts_changed.emit(1)
	await _wait(0.2)
	_say("volles Brett, Fenster zu: der Einbau hält niemanden fest", not game.call("_part_install_forced"))
	game.set("round_committed", false)
	await _wait(0.4)
	_say("Fenster offen: er ruft und der Zwilling leuchtet", game.call("_part_install_forced") and _twins() == [Vector2i(1, 0)])
	await _wait(1.2)
	await _freeze()
	_tap(_slot_px(1, 0))
	_say("und verschmilzt am vollen Brett", run.pending_parts.is_empty() and run.parts_of(1)[0].level == 2)
	await _wait(1.5)
	_say("fertig gestellt", _settled())

func _fill() -> void:
	for row in ComboRows.ROWS:
		var parts: Array = []
		for slot in ComboRows.slots_of(row):
			parts.append(_part(ComboPart.STARTER, 3))
		run.combo_parts[row] = parts
		run.combo_parts_changed.emit(row)

func _merge_at_station() -> void:
	_clear_board()
	await _wait(1.2)
	_put(0, [_part(ComboPart.SERIES_RESISTOR, 2), _part(ComboPart.OUTPUT_STAGE, 3), _part(ComboPart.STARTER, 1)])
	_put(1, [null, _part(ComboPart.OUTPUT_STAGE, 3), _part(ComboPart.SERIES_RESISTOR, 2)])
	_put(3, [_part(ComboPart.PARALLEL_CIRCUIT, 0)])
	game.call("_zoom_to_mode", CameraRig.Mode.COMBOS)
	await _wait(0.3)
	await _freeze()
	_say("Zug beginnt", await _drag(Vector2i(0, 0), Vector2i(1, 2)))
	_say("der Zwilling in der anderen Reihe leuchtet", _twins() == [Vector2i(1, 2)])
	await _shot("49_station_zug_auf_zwilling")
	game.call("_handle_part_drag_input", _motion(_slot_px(1, 2) + Vector2(150, 90)))
	_point(_slot_px(1, 2) + Vector2(150, 90))
	await _shot("49b_station_zwilling_gruen")
	_drop(Vector2i(1, 2))
	_say("verschmolzen zu III am Ziel, die Quelle ist frei", run.parts_of(1)[2].level == 3 and run.parts_of(0)[0] == null)
	await _wait(0.42)
	_snap("50_station_zeremonie")
	await _wait(0.8)
	_say("fertig gestellt", _settled())
	var a: ComboPart = run.parts_of(0)[1]
	var b: ComboPart = run.parts_of(1)[1]
	await _drag(Vector2i(0, 1), Vector2i(1, 1))
	_say("Stufe III hat keinen Zwilling", _twins().is_empty())
	await _shot("51_stufe_drei_tauscht")
	_drop(Vector2i(1, 1))
	_say("Stufe III tauscht nur", run.parts_of(1)[1] == a and run.parts_of(0)[1] == b)
	await _wait(0.12)
	_snap("52_tausch_im_flug")
	await _wait(0.8)
	_say("fertig gestellt", _settled())
	await _drag(Vector2i(3, 0), Vector2i(3, 1))
	await _shot("53_schwarzmarkt_modul_im_zug")
	_drop(Vector2i(3, 1))
	_say("umgesteckt", run.parts_of(3)[1] != null and run.parts_of(3)[0] == null)
	game.call("_settle_seat_show")
	game.set("round_committed", true)
	_say("Fenster zu: kein Umstecken", not game.call("_try_start_part_drag", _slot_px(0, 2)))
	game.set("round_committed", false)

func _market_full() -> void:
	_clear_board()
	_point(Vector2(-1, -1))
	run.round_number = 2
	run.storage_rows = 6
	run.energy = run.energy_cap()
	_fill()
	run.secret_stock[0] = run._secret_part_offer()
	run.secret_stock_changed.emit()
	game.set("_secret_hard", true)
	game.set("round_committed", true)
	var screen := game.get("table_screen") as TableScreen
	var market := screen.secret_shop_window
	_over(screen.pixel_to_world(screen.secret_part_px("bay0").get_center()), 24.0)
	await _wait(0.8)
	_say("zu: STECKPLÄTZE VOLL", market.bay_state(0)["state"] == SecretShopView.STATE_BLOCKED)
	await _shot("54_schwarzmarkt_steckplaetze_voll")
	var energy := run.energy
	market.buy_offer(0)
	_say("nichts gekauft", run.pending_parts.is_empty() and run.energy == energy)
	game.set("round_committed", false)
	await _wait(0.4)
	_say("offen: verkauft", market.bay_state(0)["state"] == SecretShopView.STATE_AFFORD)
	print("PROBE Ware: ", market.bay_info(0)["body"])
	market.buy_offer(0)
	_say("gekauft, wartet auf seinen Platz", run.pending_parts.size() == 1 and run.energy < energy)
	await _wait(2.6)
	await _freeze()
	_point(Vector2(5, 5))
	await _wait(0.2)
	print("PROBE Auskunft: ", _info())
	_point(_slot_px(2, 1))
	await _wait(0.3)
	print("PROBE Auskunft: ", _info())
	await _shot("55_schwarzmarkt_ersetzt")
	var bought := run.pending_parts[0]
	_tap(_slot_px(2, 1))
	_say("gesteckt, das verdrängte ist fort", run.parts_of(2)[1] == bought and run.pending_parts.is_empty())
	await _wait(1.6)
	_say("fertig gestellt", _settled())

func _merge_run_change() -> void:
	_clear_board()
	await _wait(1.0)
	_put(2, [_part(ComboPart.RELAY, 1)])
	_pend([ComboPart.RELAY], true)
	await _wait(1.8)
	await _freeze()
	_tap(_body_px(run.pending_parts[0]))
	await _wait(0.1)
	_tap(_slot_px(2, 0))
	await _wait(0.1)
	_say("die Zeremonie läuft", not _settled())
	game.call("_reset_game")
	run = game.get("run")
	_say("der neue Lauf steht sofort leer", _settled() and run.free_socket_count() == 14)
	await _wait(3.0)
	_say("nichts kommt nach", _settled())
	_say("kein Körper blieb liegen", game.find_children("PitPart*", "ComboPartBody", true, false).is_empty())

# --- Lauf 5: Ansage, Rampenlicht, Wertung, Drossel ----------------------------------------------------

func _scoring() -> void:
	# Ein Block mit festen Augen: die Hand ist ein Viererpasch, also Reihe 2 (Index 2).
	for i in GameRun.BLOCK_SIZE * 2:
		var face: int = [4, 4, 4, 4, 2, 6][i % GameRun.BLOCK_SIZE]
		for f in 6:
			run.owned_pool[i].faces[f] = face
	var key: String = ComboRows.keys_of(2)[0]
	run.spotlight_combo = ComboRows.keys_of(2)[1]
	run.leg_round = GameRun.LEG_ROUNDS
	run.round_number = GameRun.LEG_ROUNDS + 1
	run.active_clauses.append({"id": DealClause.ALL_ROUNDER, "round": run.round_number})
	run.in_boss_round = true
	game.call("_set_spotlight_combo", run.spotlight_combo)
	run.rig.add(Expansion.PROGNOSE)
	run.expansions_changed.emit()
	_put(2, [_part(ComboPart.COUNTER, 2, 5), _part(ComboPart.SOLDER_JOINT, 1), _part(ComboPart.PARALLEL_CIRCUIT, 0)])
	_put(3, [_part(ComboPart.COIN_VALIDATOR, 2), _part(ComboPart.POWER_PICKUP, 2)])
	_put(1, [_part(ComboPart.RELAY, 2)])
	run.energy = 0
	game.call("_zoom_to_mode", CameraRig.Mode.COMBOS)
	await _wait(0.3)
	await _freeze()
	_say("das Rampenlicht steht auf Full House", (_views()[2] as ComboRowView).spotlit(run.spotlight_combo))
	_say("eine Ansage fehlt", game.call("_call_open") and not game.call("_call_complete"))
	_say("Klick auf die Zeile sagt an", game.call("_try_rig_call_click", _line_px(key)))
	await _wait(0.3)
	_say("ihr Schild: %s" % (_views()[2] as ComboRowView).call_text(key), (_views()[2] as ComboRowView).call_text(key).begins_with("ANSAGE") and game.call("_call_complete"))
	await _shot("56_ansage_und_rampenlicht")
	game.set_process(false)
	for row in ComboRows.ROWS:
		(_views()[row] as ComboRowView).set_call(ComboRows.keys_of(row)[2 if row != 1 else 0], ["ANSAGE ×25", "ANSAGE ERFÜLLT", "ANSAGE ×4", "ANSAGE ×3 · MONOCHROM ×5"][row], RigTable.CALL_COLOR)
	(_views()[2] as ComboRowView).set_call(ComboRows.keys_of(2)[1], "ANSAGE ×4", RigTable.CALL_COLOR)
	await _shot("57_schilder_alle_reihen")
	game.set_process(true)
	await _wait(0.1)
	game.call("_zoom_to_mode", CameraRig.Mode.PIT)
	await _wait(0.3)
	await _freeze()
	await _shot("58_schild_von_der_grube")
	game.call("_on_throw_button_pressed")
	for i in 1500:
		await process_frame
		if bool(game.get("has_rolled_current_hand")) and int(game.get("phase")) == 0:
			break
	await _wait(1.0)
	_say("Viererpasch liegt und ist gewählt", game.call("_try_declare_combo", _line_px(key)))
	_station()
	cam.current = true
	var money := run.money
	var counter := run.parts_of(2)[0] as ComboPart
	game.call("_on_take_button_pressed")
	var view := _views()[2] as ComboRowView
	var below := _views()[3] as ComboRowView
	var seen := {}
	var order: Array[String] = []
	for i in 3000:
		await process_frame
		for v: ComboRowView in [view, below]:
			for slot in v.socket_count():
				var text := v.gain_text(slot)
				var id := "%d/%d %s" % [v.row, slot, text]
				if text != "" and order.count(id) == 0:
					order.append(id)
		if not seen.has("alt") and counter.counter == 7:
			seen["alt"] = view.slot_body(0).digits_text()
		if not seen.has("zuwachs") and view.gain_text(0) != "":
			seen["zuwachs"] = true
			await _wait(0.12)
			_snap("59a_zuwachs_zaehlwerk")
		if not seen.has("unten") and below.socket_flash(0) > 0.3:
			seen["unten"] = view.gain_text(0)
			_snap("59b_wertung")
		if not seen.has("zahlt") and below.gain_text(0) != "":
			seen["zahlt"] = true
			await _wait(0.1)
			_snap("59c_auszahlung_am_platz")
		if not seen.has("wuerfel") and view.gain_text(1) != "":
			seen["wuerfel"] = true
			await _wait(0.1)
			_snap("59d_loetpunkt")
		if view.throttled(key):
			break
	print("PROBE Zahlen am Platz: ", order)
	_say("gebucht, aber gezeigt wird erst der alte Stand: %s" % seen.get("alt", "?"), seen.get("alt", "") == "006")
	_say("danach der neue: %s" % view.slot_body(0).digits_text(), view.slot_body(0).digits_text() == "008")
	_say("die Reihe darunter blitzte", seen.has("unten"))
	_say("Münzprüfer der unteren Reihe zahlte %d" % (run.money - money), run.money - money >= 5)
	_say("Stromabnehmer lud %d" % run.energy, run.energy >= 2)
	_say("Relais der Reihe darüber schwieg", not order.any(func(t: String) -> bool: return t.begins_with("1/")))
	for i in 900:
		await process_frame
		if view.throttled(key):
			break
	_say("Allrounder drosselt die gespielte Kombination", run.throttled_combos.has(key) and view.throttled(key))
	_say("ihre Module wirken für die anderen Zeilen weiter", not view.slot_body(0).dimmed())
	await _shot("59e_gedrosselt")
	_say("nichts blieb gehalten", not view.slot_body(0).holds_state() and _settled())
	await _second_hand(key)

## Auslösungen, Punkte je Würfel und Krit: Relais, Vorwiderstand und Schwingkreis in einer zweiten Hand.
func _second_hand(key: String) -> void:
	run.active_clauses.clear()
	run.throttled_combos.clear()
	game.call("_set_throttled_combos", run.throttled_combos)
	_put(2, [_part(ComboPart.RELAY, 2), _part(ComboPart.SERIES_RESISTOR, 1), _part(ComboPart.RESONATOR, 0)])
	_put(3, [])
	game.call("_on_throw_button_pressed")
	for i in 1500:
		await process_frame
		if bool(game.get("has_rolled_current_hand")) and int(game.get("phase")) == 0:
			break
	await _wait(1.0)
	_say("zweite Hand liegt", game.call("_try_declare_combo", _line_px(key)))
	_station()
	cam.current = true
	var hands := int(game.get("hands_taken_this_round"))
	var view := _views()[2] as ComboRowView
	game.call("_on_take_button_pressed")
	var order: Array[String] = []
	var held := false
	var taken := false
	for i in 2400:
		await process_frame
		held = held or view.slot_body(2).holds_state()
		for slot in 3:
			for lane in 2:
				var id := "%d %s" % [slot, view.gain_text(slot, lane)]
				if view.gain_text(slot, lane) != "" and not order.has(id):
					order.append(id)
					if slot == 2 and lane == 0:
						await _wait(0.1)
						_snap("59f_krit_am_platz")
		taken = taken or int(game.get("hands_taken_this_round")) > hands
		if taken and int(game.get("phase")) == 0:
			break
	print("PROBE Zahlen am Platz: ", order)
	_say("Relais, Vorwiderstand und Schwingkreis zeigen ihren Anteil", order.any(func(t: String) -> bool: return t.begins_with("0 ")) \
		and order.any(func(t: String) -> bool: return t.begins_with("1 ")) and order.has("2 ×+0,1"))
	_say("der Schwingkreis hielt seinen Stand bis zum Schlag", held and not view.slot_body(2).holds_state())
	await _wait(1.0)
	_say("fertig gestellt", _settled())
