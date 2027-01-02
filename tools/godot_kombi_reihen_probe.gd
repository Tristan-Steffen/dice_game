extends SceneTree
## Sichtprobe der KOMBINATIONS-PYRAMIDE (docs/plan_pyramide.md) im echten Spiel: Ruhe, Module, Lichtfall beim Zählen,
## Station, Einbau, Umstecken, Übersicht, Laufwechsel mitten im Fall. Prüft nebenbei, was das Licht bucht und zeigt.
## Aufruf: Godot --path . --resolution 1920x1080 --position 4000,2400 --quit-after 9000 --script tools/godot_kombi_reihen_probe.gd
## Bilder: E:/Generated Images/Fumble/pyramide_2027-01-02/

const OUT := "E:/Generated Images/Fumble/pyramide_2027-01-02/"
const AWAY := Vector2(960, 1070)

var game: Node
var run: GameRun
var rig: CameraRig

func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	load("res://scripts/scene_root.gd").prestige_path = "user://probe_pyramide.cfg"  # nie die Datei des Spielers
	game = (load("res://scenes/scene_root.tscn") as PackedScene).instantiate()
	root.add_child(game)
	current_scene = game
	_go.call_deferred()

func _wait(s: float) -> void:
	await create_timer(s).timeout

func _shot(title: String) -> void:
	root.get_texture().get_image().save_png(OUT + title + ".png")
	print("PROBE bild ", title)

func _say(what: String, ok: bool) -> void:
	print("PROBE ", "ok     " if ok else "FALSCH ", what)

func _until(what: String, cond: Callable, limit := 2400) -> bool:
	for i in limit:
		if cond.call():
			return true
		await process_frame
	print("PROBE FALSCH zeitueberschreitung ", what)
	return false

func _phase() -> int:
	return int(game.get("phase"))

func _falls() -> ComboFallsView:
	return game.get("combo_falls")

func _view_of(key: String) -> ComboRowView:
	return (game.get("combo_rows") as Array)[ComboRows.row_of(key)]

func _part(id: String, level := 1, counter := 0) -> ComboPart:
	var part := ComboPart.make(id)
	if part.has_levels():
		part.level = level
	part.counter = counter
	return part

func _put(key: String, part: ComboPart) -> void:
	var home := ComboRows.home_of(key)
	run.parts_of(home.x)
	run.combo_parts[home.x][home.y] = part
	run.combo_parts_changed.emit(home.x)

func _px(key: String, socket := false) -> Vector2:
	var view := _view_of(key)
	var slot := ComboRows.home_of(key).y
	return root.get_camera_3d().unproject_position(view.slot_world(slot) + Vector3.UP * 0.5 if socket else view.to_global(view.plate_center(slot) + Vector3.UP * 0.5))

func _point(at: Vector2) -> void:
	game.set("probe_pointer", at)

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

func _zoom(mode: CameraRig.Mode) -> void:
	rig.set_tilt_locked(true)
	rig.tilt_offset = Vector2.ZERO
	if mode == CameraRig.Mode.OVERVIEW:
		rig.zoom_out()
	else:
		rig.zoom_to(mode)
	await _wait(CameraRig.ZOOM_DURATION + 0.4)
	rig.tilt_offset = Vector2.ZERO
	await _wait(0.1)

## Die Höhe der Namen in Bildschirm-Pixeln bei 1280 x 720.
func _measure(where: String) -> void:
	var least := INF
	var cam := root.get_camera_3d()
	for view: ComboRowView in game.get("combo_rows"):
		for label: Label3D in view.find_children("Name*", "Label3D", true, false):
			var up := label.global_basis.y.normalized() * label.pixel_size * ComboRowView.FONT_SIZE * 0.5
			least = minf(least, cam.unproject_position(label.global_position + up).distance_to(cam.unproject_position(label.global_position - up)))
	print("PROBE kleinster Name %s: %.1f px" % [where, least * 720.0 / root.get_visible_rect().size.y])

func _throw(faces: Array) -> void:
	Engine.time_scale = 4.0
	await _until("bereit", func() -> bool: return _phase() == 0 and not bool(game.get("_assign_running")) and run.can_start_hand())
	game.call("_preselect_block")
	await _wait(0.3)
	var block := run.block_dice(run.chosen_block)
	for i in block.size():
		for face in 6:
			block[i].faces[face] = faces[i]
	game.call("_on_throw_button_pressed")
	await _until("wurf", func() -> bool: return bool(game.get("has_rolled_current_hand")) and _phase() == 0)
	await _wait(1.6)
	Engine.time_scale = 1.0
	await _wait(0.8)

func _go() -> void:
	seed(11)
	Engine.time_scale = 4.0
	await _wait(2.0)
	game.call("_on_title_new_game")
	await _until("titel", func() -> bool: return not (game.get("title_view") as Control).visible)
	await _wait(2.0)
	Engine.time_scale = 1.0
	run = game.get("run")
	rig = game.get("camera_rig")
	rig.set_tilt_locked(true)
	_point(AWAY)
	await _station()
	await _installing()
	await _playing()
	quit()

func _fill() -> void:
	_put(DiceScoring.SIX_KIND, _part(ComboPart.AMPLIFIER_TUBE, 0))
	_put(DiceScoring.LARGE_STRAIGHT, _part(ComboPart.SOLDER_JOINT, 2))
	_put(DiceScoring.FIVE_KIND, _part(ComboPart.STARTER, 2))
	_put(DiceScoring.DOUBLE_THREE_KIND, _part(ComboPart.COUPLING, 0))
	_put(DiceScoring.FULL_HOUSE, _part(ComboPart.RELAY, 1))
	_put(DiceScoring.THREE_KIND, _part(ComboPart.COUNTER, 1, 5))
	_put(DiceScoring.TWO_PAIR, _part(ComboPart.COIN_VALIDATOR, 2))
	_put(DiceScoring.TWO_KIND, _part(ComboPart.SERIES_RESISTOR, 3))

func _station() -> void:
	await _zoom(CameraRig.Mode.COMBOS)
	_measure("an der Station")
	_shot("05_station_leer")
	_fill()
	await _wait(0.3)
	_point(_px(DiceScoring.FULL_HOUSE))
	await _wait(0.8)
	_shot("06_station_zeiger_full_house")
	_say("der Zeiger zeigt sein Licht", _falls().source() == DiceScoring.FULL_HOUSE and _falls().lit(DiceScoring.TWO_PAIR) and not _falls().lit(DiceScoring.TWO_KIND))
	_point(_px(DiceScoring.THREE_KIND, true))
	await _wait(0.8)
	_shot("07_station_zeiger_modul")
	# Umstecken: vom Paar auf den freien Platz der Kleinen Straße.
	var from := _px(DiceScoring.TWO_KIND, true)
	var to := _px(DiceScoring.SMALL_STRAIGHT, true)
	_say("ein Modul läßt sich greifen", game.call("_try_start_part_drag", from))
	game.call("_handle_part_drag_input", _motion(from + Vector2(60, 60)))
	game.call("_handle_part_drag_input", _motion(to))
	_point(to)
	await _wait(0.4)
	_shot("08_umstecken")
	game.call("_handle_part_drag_input", _button(to, false))
	await _wait(1.0)
	var home := ComboRows.home_of(DiceScoring.SMALL_STRAIGHT)
	_say("es steckt an der Kleinen Straße", run.parts_of(home.x)[home.y] != null and _view_of(DiceScoring.SMALL_STRAIGHT).slot_body(home.y) != null)
	_point(AWAY)

func _installing() -> void:
	run.pending_parts.append(_part(ComboPart.RELAY, 1))
	run.pending_parts_changed.emit()
	await _wait(1.8)
	var at := _px(DiceScoring.FULL_HOUSE, true)
	_point(at)
	await _wait(0.8)
	_shot("09_einbau_zwilling")
	game.call("_handle_part_install_input", _button(at, true))
	game.call("_handle_part_install_input", _button(at, false))
	await _wait(2.2)
	var home := ComboRows.home_of(DiceScoring.FULL_HOUSE)
	_say("verschmolzen zu Stufe 2", run.parts_of(home.x)[home.y].level == 2 and run.pending_parts.is_empty())
	_point(AWAY)
	await _zoom(CameraRig.Mode.OVERVIEW)
	_shot("10_uebersicht")

func _take(title: String, source: String) -> void:
	var counter := _view_of(DiceScoring.THREE_KIND).slot_body(ComboRows.home_of(DiceScoring.THREE_KIND).y)
	var before := counter.digits_text()
	game.call("_on_take_button_pressed")
	_say("gebucht, gezeigt wird der alte Stand", counter.digits_text() == before)
	var depths := {}
	var gains := {}
	var deepest := ComboRows.falls_from(source).size() - 1
	while _phase() == 3 or int(game.get("_take_depth")) < 0:
		await process_frame
		var depth := int(game.get("_take_depth"))
		if depth >= 0 and not depths.has(depth):
			depths[depth] = true
			if depth == mini(1, deepest):
				await _wait(0.12)
				_shot(title + "_im_fall")
			if depth == deepest:
				await _wait(0.45)
				_shot(title + "_ganz")
		for key in ComboRows.ORDER:
			var text := _view_of(key).gain_text(ComboRows.home_of(key).y)
			if text != "" and not gains.has(key + text):
				gains[key + text] = true
		if depths.size() > 0 and String(game.get("_take_light")) == "":
			break
	print("PROBE %s Tiefen %s, Zahlen am Platz %s" % [title, depths.keys(), gains.keys()])
	_say("jede Ebene fiel einmal", depths.size() == deepest + 1)
	_say("danach steht der neue Stand: %s" % counter.digits_text(), not counter.holds_state() and counter.digits_text() != before)

func _playing() -> void:
	game.call("_start_stage")
	await _until("etappe", func() -> bool: return run.stage_running())
	await _wait(1.8)
	for key in ComboRows.ORDER:
		_put(key, null)
	await _zoom(CameraRig.Mode.PIT)
	_measure("an der Grube")
	_shot("01_grube_ruhe")
	_fill()
	await _wait(0.4)
	_shot("02_grube_module")
	# Full House plus Beiwerk.
	await _throw([5, 5, 5, 2, 2, 4])
	_say("Klick auf die Platte wählt ihre Würfel", game.call("_try_declare_combo", _px(DiceScoring.FULL_HOUSE)))
	await _wait(0.8)
	var sure := ComboPartEffects.light_score(run.combo_parts, DiceScoring.FULL_HOUSE, run.scoring_combo_growth())
	print("PROBE Vorschau %s × %s, Taste %s" % [sure[0], sure[1], game.call("_take_text")])
	_say("die liegende Hand leuchtet weich", _falls().source() == DiceScoring.FULL_HOUSE)
	_shot("03a_full_house_liegt")
	await _take("03b_full_house", DiceScoring.FULL_HOUSE)
	await _until("turm", func() -> bool: return _phase() == 0 and not bool(game.get("_assign_running")))
	_shot("03e_danach")
	await _throw([6, 6, 6, 6, 6, 6])
	var dice: DiceController = game.get("dice")
	for i in dice.count():
		dice.set_selected(i, true)
	await _wait(0.6)
	await _take("04_sechserpasch", DiceScoring.SIX_KIND)
	await _until("turm", func() -> bool: return _phase() == 0 and not bool(game.get("_assign_running")))
	# Der Rückblick stellt das Licht Schritt für Schritt.
	game.call("_open_round_log")
	var log: RoundLog = game.get("round_log")
	game.call("_on_log_entry_selected", log.entries.size() - 1)
	var seen: Array[int] = []
	for i in 9:
		game.call("_log_step", 1)
		if _falls().source() != "" and not seen.has(_falls().depth()):
			seen.append(_falls().depth())
	await _wait(1.2)
	_shot("11_rueckblick")
	print("PROBE Rueckblick Quelle %s Tiefen %s" % [_falls().source(), seen])
	game.call("_close_round_log")
	await _wait(0.8)
	# Überspringen stellt das volle Licht hin, ein Laufwechsel räumt es ab.
	await _throw([6, 6, 6, 6, 6, 6])
	for i in dice.count():
		dice.set_selected(i, true)
	await _wait(0.4)
	game.call("_on_take_button_pressed")
	await _until("erste Ebene", func() -> bool: return int(game.get("_take_depth")) >= 0)
	game.set("_count_skip", true)
	await _until("voller Fall", func() -> bool: return int(game.get("_take_depth")) >= 4 or _phase() == 0, 300)
	await _wait(0.1)
	_say("der Sprung trifft alles", _falls().lit(DiceScoring.TWO_KIND))
	game.call("_on_title_new_game")
	await _wait(1.5)
	_say("nach dem Laufwechsel ist es dunkel", _falls().source() == "" and not _falls().lit(DiceScoring.SIX_KIND))
