extends SceneTree
## Sichtprobe GRUBE und WAHL (2026-12-18): die Würfelreihe weicht dem Datenblatt nach oben und kehrt zurück,
## das kleinere Würfelnetz, die Wahl nach dem Boss mit zwei Karten (ohne und mit liegenden Würfeln), Flug und
## Landung, die Stempel-Öffnung ohne Schild. Mißt Schrift in Bildschirm-px. Aufruf:
##   Godot --path . --resolution 1280x720 --position 4000,2400 --quit-after 9000 \
##     --script tools/godot_grube_wahl_probe.gd

const OUT := "E:/Generated Images/Fumble/grube_wahl_2026-12-18/"
const IDLE := 0
const PAYOUT := 4

var game: Node
var shots := 0

func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	game = (load("res://scenes/scene_root.tscn") as PackedScene).instantiate()
	root.add_child(game)
	current_scene = game
	_play.call_deferred()

func _run() -> GameRun:
	return game.get("run") as GameRun

func _screen() -> TableScreen:
	return game.get("table_screen") as TableScreen

func _frames(n: int) -> void:
	for i in n:
		await process_frame

func _shot(name: String) -> void:
	await _frames(4)
	shots += 1
	root.get_texture().get_image().save_png("%s%02d_%s.png" % [OUT, shots, name])
	print("PROBE bild %02d_%s" % [shots, name])

func _until(cond: Callable, limit := 3000) -> bool:
	for i in limit:
		if cond.call():
			return true
		await process_frame
	print("PROBE zeitueberschreitung")
	return false

func _zoom(mode: int) -> void:
	game.call("_zoom_to_mode", mode)
	await create_timer(CameraRig.ZOOM_DURATION + 0.4).timeout

## Bildschirm-px je Display-px auf dem Grubenboden (versenkt) bzw. auf dem Tisch.
func _ratio(at_px: Vector2, sunk := true) -> float:
	var cam := root.get_viewport().get_camera_3d()
	var a := _screen().pixel_to_world(at_px)
	var b := _screen().pixel_to_world(at_px + Vector2(0.0, 100.0))
	if sunk:
		a.y = DicePit.FLOOR_TOP
		b.y = DicePit.FLOOR_TOP
	return cam.unproject_position(a).distance_to(cam.unproject_position(b)) / 100.0

func _rig(ids: Array, patches: Array = []) -> void:
	var rig := _run().rig
	rig.owned.clear()
	for id in ids:
		rig.add(String(id))
	for spec: Array in patches:
		rig.install(Patch.make(String(spec[0]), int(spec[1]) if spec.size() > 1 else Patch.Rarity.LEGENDARY))
	_run().expansions_changed.emit()
	game.call("_sync_expansion_field", true)

func _hover(place: int, slot: int) -> void:
	var field := game.get("expansion_field") as ExpansionFieldBody
	var at := field.slot_world(place, slot)
	if slot < 0:
		at = field.place_world(place) + Vector3(0.0, PatchTileBody.HEIGHT, 0.0)
	game.set("probe_pointer", root.get_viewport().get_camera_3d().unproject_position(at))
	await create_timer(0.6).timeout

func _away() -> void:
	game.set("probe_pointer", Vector2(640, 715))
	await create_timer(0.6).timeout

func _row_x() -> String:
	var dice: DiceController = game.get("dice")
	var xs: Array[String] = []
	for i in dice.count():
		if dice.roots[i].visible:
			xs.append("%.2f" % dice.bodies[i].global_position.x)
	return ",".join(xs)

func _measure_sheet(label: String) -> void:
	var sheet := game.get("expansion_sheet") as ExpansionSheetView
	if sheet == null or not sheet.visible:
		print("MASS %s: kein Blatt" % label)
		return
	var k := _ratio(sheet.position + sheet.size * 0.5)
	var rows: Array[String] = []
	var low := 999.0
	for i in Expansion.SLOTS:
		var row := sheet.row_label(i)
		if row != null:
			var px := row.get_theme_font_size("font_size") * k
			low = minf(low, px)
			rows.append("%.1f" % px)
	var rule := sheet.rule_label()
	print("MASS %s: blatt %s (%.0f bildschirm-px hoch, k %.3f) regel %d display = %.1f bildschirm-px, zeilen %s (min %.1f), reihe x %s" % [
		label, sheet.size, sheet.size.y * k, k, rule.get_theme_font_size("font_size"),
		rule.get_theme_font_size("font_size") * k, ",".join(rows), low, _row_x()])

func _measure_choice(label: String) -> void:
	var view := game.get("rig_choice_view") as ExpansionChoiceView
	if view == null or not view.visible:
		print("MASS %s: keine Wahl" % label)
		return
	var k := _ratio(view.position + view.size * 0.5)
	print("MASS %s: wahl %s, körper %.1f display-px" % [label, view.size, view.body_px])
	for i in view.entries.size():
		print("MASS %s: karte %d text %d display = %.1f bildschirm-px, karte %s, reihe x %s" % [label, i,
			view.text_px(i), view.text_px(i) * k, (view.current_layout()["columns"][i] as Rect2).size, _row_x()])

func _measure_net(label: String) -> void:
	var s := _screen()
	var bar := s.pit_info_bar.get_global_rect()
	var dice: DiceController = game.get("dice")
	var low := INF
	for i in dice.count():
		if dice.roots[i].visible:
			var half := DiceTrayView.DIE_SCALE * DieBuilder.HALF_EXTENT
			low = minf(low, -s.world_to_pixel(dice.bodies[i].global_position - Vector3(half, 0, 0)).y)
	var take := Rect2(s.pit_actions_root.position + s.take_action_button.position, s.take_action_button.size)
	var roll := Rect2(s.pit_actions_root.position + s.roll_action_button.position, s.roll_action_button.size)
	print("MASS %s: netz %s, würfel-unterkante y %.0f, frei zu nehmen %s zu neuwurf %s" % [label, bar, -low,
		not bar.intersects(take), not bar.intersects(roll)])

func _play() -> void:
	await create_timer(2.5).timeout
	game.call("_on_title_new_game")
	await _until(func() -> bool: return not (game.get("title_view") as Control).visible)
	await create_timer(2.0).timeout
	(game.get("camera_rig") as CameraRig).set_tilt_locked(true)
	await _stamps()
	(game.get("camera_rig") as CameraRig).set_tilt_locked(true)
	await _choice("wahl_zwei_karten", false)
	await _zoom(CameraRig.Mode.PIT)
	_rig([Expansion.ROLLBACK, Expansion.OVERFLOW], [[Patch.VERSIONING, 2], [Patch.UNDO], [Patch.CRASHDUMP, 3],
		[Patch.DIFF, 2], [Patch.VERSIONING, 4], [Patch.ADDRESS_SPACE, 3], [Patch.UNDERFLOW, 2], [Patch.WRAPAROUND]])
	game.call("_on_throw_button_pressed")
	await _until(func() -> bool: return bool(game.get("has_rolled_current_hand")))
	await create_timer(1.5).timeout
	await _away()
	await _shot("wurf_reihe_mitte")
	print("PROBE reihe mitte %s" % _row_x())
	await _hover(1, -1)
	await _shot("blatt_maschine_overflow")
	_measure_sheet("overflow")
	await _hover(0, -1)
	await _shot("blatt_rollback_fuenf")
	_measure_sheet("rollback")
	await _hover(0, 2)
	await _shot("blatt_kachel")
	_measure_sheet("kachel")
	await _away()
	await _shot("reihe_zurueck")
	print("PROBE reihe zurueck %s" % _row_x())
	var dice: DiceController = game.get("dice")
	var order: Array = game.get("player_order")
	for k in [0, order.size() / 2, order.size() - 1]:
		var i := int(order[k])
		game.call("_show_pit_net", dice.slot_defs[i], dice.face_indices[i])
		await _frames(2)
		await _shot("netz_wuerfel_%d" % k)
		_measure_net("netz %d" % k)
	await _away()
	game.call("_pick_patch_slot", Expansion.ROLLBACK)
	await create_timer(CameraRig.ZOOM_DURATION + 0.5).timeout
	await _hover(0, 2)
	await _shot("platzwahl")
	_measure_sheet("platzwahl")
	var pick: Dictionary = game.get("_slot_pick")
	if not pick.is_empty():
		pick["result"] = -1
	await create_timer(0.6).timeout
	await _away()
	await _choice("wahl_mit_wuerfeln", true)
	print("PROBE fertig, %d Bilder" % shots)
	quit()

func _choice(name: String, with_dice: bool) -> void:
	var run := _run()
	_rig([])
	run.bosses_beaten = 1
	run.expansion_offers.assign(run.rig.offers())
	print("PROBE angebote %s" % [run.expansion_offers])
	game.set("phase", PAYOUT)
	game.call("_boss_choice_hold")
	await create_timer(CameraRig.ZOOM_DURATION + 1.8).timeout
	await _shot(name)
	_measure_choice(name)
	var view := game.get("rig_choice_view") as ExpansionChoiceView
	view.pick(0)
	await _shot(name + "_gewaehlt")
	view.confirm()
	await create_timer(0.55).timeout
	await _shot(name + "_flug")
	await _until(func() -> bool: return not bool(game.call("_rig_choice_open")))
	await create_timer(0.5).timeout
	await _shot(name + "_gelandet")
	game.set("phase", IDLE)
	if with_dice:
		print("PROBE reihe nach der wahl %s" % _row_x())

func _stamps() -> void:
	var run := _run()
	run.purchase_card_pack(CardPack.make(CardPack.SORT_NUMBER, CardPack.QUALITY_STANDARD), 0)
	var pcv := game.get("pack_choice_view") as PackChoiceView
	await _until(func() -> bool: return pcv.mode() != PackChoiceView.MODE_NONE and pcv.choosing() \
		and not (game.get("camera_rig") as CameraRig).is_animating)
	await create_timer(1.2).timeout
	await _shot("stempel_auslage")
	var grid := pcv.grid_rect(0)
	var k := _ratio(pcv.global_position + grid.get_center(), false)
	print("MASS stempel: raster %s (%.0f bildschirm-px), bett %s, schild %s" % [grid.size, grid.size.x * k,
		pcv.bed_rect(0).size, pcv.bay_label(0)])
	pcv.confirmed.emit([])
	await create_timer(1.0).timeout
	run.purchase_card_pack(CardPack.make(CardPack.SORT_SOUL), 0)
	await _until(func() -> bool: return pcv.mode() != PackChoiceView.MODE_NONE and pcv.choosing() \
		and not (game.get("camera_rig") as CameraRig).is_animating)
	await create_timer(1.2).timeout
	await _shot("seelen_auslage")
	pcv.confirmed.emit([])
	await create_timer(2.0).timeout
