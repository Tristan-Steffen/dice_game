extends SceneTree
## Sichtprobe von Balken, Beute und Ziel-Etappe: eine Hand füllt die Menge, eine läuft an der Mitte über fünf Level, eine
## über sechzig, eine wird übersprungen; dann BEENDEN mit übrigen Händen, der Laden, ein erreichtes und ein verfehltes
## Ziel und ein Laufwechsel mitten im Licht. Aufruf:
##   Godot --path . --resolution 1280x720 --position 4000,2400 --quit-after 20000 --script tools/godot_beute_probe.gd
## Bilder: E:/Generated Images/Fumble/Prestige/beute/

const OUT := "E:/Generated Images/Fumble/Prestige/beute/"
const IDLE := 0

var game: Node
var run: GameRun
var shots := 0

func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	load("res://scripts/scene_root.gd").prestige_path = "user://probe_beute.cfg"  # nie die Datei des Spielers
	game = (load("res://scenes/scene_root.tscn") as PackedScene).instantiate()
	root.add_child(game)
	current_scene = game
	_play.call_deferred()

func _wait(sec: float) -> void:
	await create_timer(sec).timeout

func _shot(name: String) -> void:
	shots += 1
	root.get_texture().get_image().save_png("%sscene_%02d_%s.png" % [OUT, shots, name])
	print("PROBE bild %02d_%s" % [shots, name])

func _until(what: String, cond: Callable, limit := 8000) -> bool:
	for i in limit:
		if cond.call():
			return true
		await process_frame
	print("PROBE zeitueberschreitung ", what)
	return false

func _zoom(mode: int) -> void:
	var rig := game.get("camera_rig") as CameraRig
	rig.set_tilt_locked(true)
	rig.tilt_offset = Vector2.ZERO
	rig.zoom_to(mode)
	await _wait(CameraRig.ZOOM_DURATION + 0.4)

func _idle() -> bool:
	return int(game.get("phase")) == IDLE and not bool(game.get("_assign_running"))

func _now() -> float:
	return Time.get_ticks_msec() / 1000.0

## Wirft echte Würfel und nimmt die Hand; nach der Zählung stehen die Vorschauen an den Balken.
func _throw(take := true) -> void:
	await _ready_for_hand()
	game.call("_on_throw_button_pressed")
	await _until("wurf", func() -> bool: return bool(game.get("has_rolled_current_hand")) and int(game.get("phase")) == IDLE)
	await _wait(0.6)
	var dice: DiceController = game.get("dice")
	for i in dice.count():
		dice.set_selected(i, true)
	await _wait(0.2)
	if not take:
		return
	for i in dice.count():
		if int(game.get("phase")) == IDLE:
			game.call("_on_take_button_pressed")
			await process_frame
			if int(game.get("phase")) == IDLE:
				dice.set_selected(i, false)
				await process_frame
	await _until("wahl", func() -> bool: return not (game.get("_bar_values") as Array).is_empty())
	await _wait(0.3)

func _ready_for_hand() -> void:
	await _until("bereit", func() -> bool: return _idle() and run.can_start_hand())
	game.call("_preselect_block")
	await _wait(0.3)

## Bucht eine Hand ohne Würfel und zeigt ihr Licht; Bilder zu den genannten Zeiten.
func _book(tag: String, bar: int, points: float, times: Array) -> void:
	await _ready_for_hand()
	game.call("_book_hand", points, "", bar)
	await _watch(tag, times)

func _watch(tag: String, times: Array) -> void:
	var t0 := _now()
	for at: float in times:
		while _now() - t0 < at and bool(game.get("_assign_running")):
			await process_frame
		_shot("%s_%03d" % [tag, int(at * 10)])
	await _until("ende", func() -> bool: return not bool(game.get("_assign_running")))
	var loot := game.get("pot_loot") as PotLootBody
	print("PROBE %s dauer %.2f s, level %d, beute %d, verborgen %d, geheim %d, bilder/s %d" % [tag, _now() - t0, run.stage.level(),
		run.pot.loot.size(), loot.hidden_count(), (game.get("_loot_secret") as Array).size(), Engine.get_frames_per_second()])

func _blanks() -> Array:
	var ware := game.get("bar_ware") as BarWareBody
	return range(Stage.MAX_SECTIONS).map(func(k: int) -> int: return ware.blanks_in(k).size())

func _to_shop(tag: String) -> void:
	var t0 := _now()
	await _until("nehmen", func() -> bool: return bool(game.get("_pot_holding")) or int(game.get("phase")) != 5)
	var t1 := _now()
	await _wait(3.2)
	_shot(tag + "_nehmen")
	await _until("genommen", func() -> bool: return not bool(game.get("_pot_holding")))
	print("PROBE %s nehmen %.1f s (nach %.1f s)" % [tag, _now() - t1, t1 - t0])
	await _wait(CameraRig.ZOOM_DURATION + 0.6)
	_shot(tag + "_kasse")
	Engine.time_scale = 4.0
	# Module warten auf ihren Platz und ein Angebot auf seine Karte: beides ist hier nicht das Thema.
	await _until("laden", func() -> bool:
		run.pending_parts.clear()
		if bool(game.call("_offer_open")):
			(game.get("_offer_page") as Dictionary)["declined"] = true
		(game.get("payout_ledger") as Control).set("cashout_requested", true)
		return int(game.get("phase")) in [6, 7])
	await _wait(1.5)
	Engine.time_scale = 1.0
	print("PROBE %s laden: phase %d, offen %s, loch %s, rohlinge %s, module %d, faecher %d" % [tag, int(game.get("phase")), run.shop_open(),
		(game.get("table_screen") as TableScreen).pit_open(TableScreen.PIT_BAR), _blanks(), run.pending_parts.size(), run.secret_bays()])

## Vom Laden in die nächste Etappe; wartende Module verfallen, und die Kamera kehrt vom Einbau zurück.
func _next_stage() -> void:
	if not run.pending_parts.is_empty():
		run.pending_parts.clear()
		await _wait(3.0)
	game.call("_start_stage")
	await _until("etappe", func() -> bool: return run.stage_running())
	await _wait(1.8)
	await _zoom(CameraRig.Mode.PIT)

func _play() -> void:
	seed(11)
	await _wait(2.0)
	game.call("_on_title_new_game")
	await _until("titel", func() -> bool: return not (game.get("title_view") as Control).visible)
	await _wait(2.0)
	run = game.get("run")
	(game.get("camera_rig") as CameraRig).set_tilt_locked(true)
	game.set("probe_pointer", Vector2(640, 715))
	await _next_stage()
	print("PROBE start: rohlinge %s" % [_blanks()])
	_shot("bereit")
	# Eine echte Hand füllt die Menge.
	run.stage.bars[Stage.AMOUNT]["goal"] = 20.0
	await _throw()
	_shot("wahl")
	game.call("_on_bar_chosen", Stage.AMOUNT)
	await _until("licht", func() -> bool: return bool(game.get("_assign_running")))
	await _watch("menge", [0.6, 1.3, 1.9, 2.3])
	await _wait(0.8)
	print("PROBE menge: rohlinge %s" % [_blanks()])
	_shot("menge_ende")
	# Die Mitte läuft über fünf Level.
	await _book("fuenf", Stage.CENTER, run.stage.points_to(5) + 200.0, [0.9, 1.6, 2.4, 3.0, 3.6, 4.2, 4.8, 5.4, 6.0])
	await _wait(0.8)
	_shot("fuenf_ende")
	(game.get("camera_rig") as CameraRig).zoom_out()
	await _wait(1.5)
	_shot("fuenf_uebersicht")
	await _zoom(CameraRig.Mode.PIT)
	await _book("seltenheit", Stage.RARITY, 700.0, [1.0])
	# BEENDEN: Rückfrage, zurück, wieder fragen, wirklich.
	await _ready_for_hand()
	game.call("_on_take_button_pressed")
	game.call("_on_take_button_pressed")
	await _wait(0.6)
	_shot("beenden_frage")
	print("PROBE doppelklick: laeuft noch %s, fragt %s" % [run.stage_running(), game.get("_finish_asking")])
	game.call("_cancel_finish_question")
	await _wait(0.3)
	game.call("_on_take_button_pressed")
	await _wait(0.7)
	game.call("_on_take_button_pressed")
	print("PROBE beendet: %s, energie %d" % [run.last_win.get("hands"), run.last_win.get("energy")])
	await _wait(0.6)
	_shot("beenden_licht")
	await _to_shop("frei")
	(game.get("camera_rig") as CameraRig).zoom_out()
	await _wait(1.5)
	_shot("frei_laden_uebersicht")
	# Ein Klick springt aus der Mitte einer langen Hand.
	await _next_stage()
	print("PROBE etappe 2: rohlinge %s" % [_blanks()])
	await _ready_for_hand()
	game.call("_book_hand", run.stage.points_to(run.stage.run_level() + 3), "", Stage.CENTER)
	await _wait(2.6)
	_shot("vor_klick")
	game.set("_assign_skip", true)
	await _until("ende", func() -> bool: return not bool(game.get("_assign_running")))
	await process_frame
	await process_frame
	_shot("nach_klick")
	print("PROBE klick: level %d, beute %d, koerper %d" % [run.stage.level(), run.pot.loot.size(), (game.get("pot_loot") as PotLootBody).piece_count()])
	await _wait(0.8)
	# Galgenfrist: ein Fumble füllt die Balken, an der Mitte über die Grenze eines Abschnitts.
	run._grant_charm(Charm.gallows_reprieve())
	for i: int in [Stage.CENTER, Stage.AMOUNT]:
		run.stage.bars[i]["points"] = floorf(float(run.stage.bars[i]["goal"]) * 0.48)
	await _throw(false)
	game.call("_on_farkle")
	await _until("licht", func() -> bool: return bool(game.get("_assign_running")))
	await _watch("galgenfrist", [0.8, 2.0])
	await _wait(0.8)
	game.call("_on_debug_win_stage")
	await _to_shop("zwei")
	# Das Ziel fällt in einer Hand.
	await _next_stage()
	_shot("ziel_bereit")
	print("PROBE ziel: aktiv %s, frei zu beenden %s" % [run.stage.goal_stage, run.can_finish_stage()])
	await _book("ziel", Stage.CENTER, run.stage.points_needed(), [1.3, 1.7, 2.0, 2.6, 4.0, 6.0])
	await _wait(0.5)
	_shot("ziel_gesichert")
	game.call("_on_take_button_pressed")
	await _wait(0.7)
	game.call("_on_take_button_pressed")
	await _to_shop("ziel")
	(game.get("camera_rig") as CameraRig).zoom_to(CameraRig.Mode.SHOP)
	await _wait(2.5)
	_shot("ziel_laden_tresor")
	# Eine Hand ohne Maß, dann eine Beute, die nicht aufs Glas paßt.
	await _next_stage()
	await _book("riese", Stage.CENTER, 1.0e12, [1.5, 4.0, 5.5, 6.5, 8.0, 9.5, 11.0, 12.2])
	await _wait(1.0)
	_shot("riese_ende")
	game.call("_on_debug_win_stage")
	await _to_shop("riese")
	# Laufwechsel mitten im Licht.
	await _next_stage()
	await _ready_for_hand()
	game.call("_book_hand", 1.0e13, "", Stage.CENTER)
	await _wait(2.4)
	game.call("_on_title_new_game")
	await _wait(3.0)
	run = game.get("run")
	print("PROBE neuer lauf: loch %s, beute %d, stuecke %d, gehalten %d, rohlinge %s" % [
		(game.get("table_screen") as TableScreen).pit_open(TableScreen.PIT_BAR), run.pot.loot.size(),
		(game.get("pot_loot").get("_pieces") as Dictionary).size(), (game.get("_loot_held") as Array).size(), _blanks()])
	_shot("neuer_lauf")
	# Ein verfehltes Ziel.
	run.stage_number = 3
	run.stages_won = 2
	await _next_stage()
	for b in run.block_uses.size():
		run.block_uses[b] = 1 if b == 0 else 0
	await _book("verloren", Stage.CENTER, 100.0, [1.0])
	await _wait(3.5)
	_shot("verloren_titel")
	print("PROBE verloren: phase %d, grund %s" % [int(game.get("phase")), run.stage.lost_reason(0)])
	quit()
