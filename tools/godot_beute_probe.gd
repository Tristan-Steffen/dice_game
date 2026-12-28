extends SceneTree
## Sichtprobe der BEUTE UNTER DEM BALKEN (docs/plan_beute_unter_dem_balken.md): Wanne vor der ersten Hand, eine Hand für einen
## Abschnitt, eine für den Rest der Mitte samt Doppel, Regelwahl, neue Rohlinge, dann dasselbe übersprungen. Aufruf:
##   Godot --path . --resolution 1280x720 --position 4000,2400 --quit-after 6000 --script tools/godot_beute_probe.gd
## Bilder: E:/Generated Images/Fumble/beute_im_spiel/

const OUT := "E:/Generated Images/Fumble/beute_im_spiel/"
const IDLE := 0

var game: Node
var run: GameRun
var shots := 0

func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	game = (load("res://scenes/scene_root.tscn") as PackedScene).instantiate()
	root.add_child(game)
	current_scene = game
	_play.call_deferred()

func _wait(sec: float) -> void:
	await create_timer(sec).timeout

func _shot(name: String) -> void:
	shots += 1
	root.get_texture().get_image().save_png("%s%02d_%s.png" % [OUT, shots, name])
	print("PROBE bild %02d_%s" % [shots, name])

func _until(what: String, cond: Callable, limit := 8000) -> bool:
	for i in limit:
		if cond.call():
			return true
		await process_frame
	print("PROBE zeitueberschreitung ", what)
	return false

func _zoom(mode: int) -> void:
	game.call("_zoom_to_mode", mode)
	await _wait(CameraRig.ZOOM_DURATION + 0.4)

func _idle() -> bool:
	return int(game.get("phase")) == IDLE and not bool(game.get("_assign_running"))

func _now() -> float:
	return Time.get_ticks_msec() / 1000.0

## Wirft und nimmt eine Hand; share des Restes der Mitte wird voll (das Ziel wird passend gestellt).
func _hand(share: float) -> void:
	await _until("bereit", func() -> bool: return _idle() and run.can_start_hand())
	game.call("_preselect_block")
	await _wait(0.3)
	game.call("_on_throw_button_pressed")
	await _until("wurf", func() -> bool: return bool(game.get("has_rolled_current_hand")) and int(game.get("phase")) == IDLE)
	await _wait(0.6)
	var dice: DiceController = game.get("dice")
	for i in dice.count():
		dice.set_selected(i, true)
	await _wait(0.2)
	for i in dice.count():
		if int(game.get("phase")) == IDLE:
			game.call("_on_take_button_pressed")
			await process_frame
			if int(game.get("phase")) == IDLE:
				dice.set_selected(i, false)
				await process_frame
	await _until("wahl", func() -> bool: return not (game.get("_bar_values") as Array).is_empty())
	var bar: Dictionary = run.stage.bars[Stage.CENTER]
	var points := float(game.get("_bar_values")[Stage.CENTER]["receipt"]["points"])
	bar["points"] = 0.0
	bar["goal"] = maxi(3, int(points / share)) if share < 1.0 else maxi(3, int(points * 0.9))
	game.call("_refresh_bar_values")
	await _wait(0.2)

func _choose_center() -> void:
	game.call("_on_bar_chosen", Stage.CENTER)
	await _until("licht", func() -> bool: return bool(game.get("_assign_running")))

func _ceremony(tag: String, times: Array) -> void:
	var loot := game.get("pot_loot") as PotLootBody
	var ware := game.get("bar_ware") as BarWareBody
	await _until("rutsche", func() -> bool: return not run.stage_running() or _sent(ware))
	var t0 := _now()
	for at: float in times:
		while _now() - t0 < at and bool(game.get("_assign_running")):
			await process_frame
		_shot("%s_%03d" % [tag, int(at * 100)])
	await _until("ende", func() -> bool: return not bool(game.get("_assign_running")))
	print("PROBE %s dauer ab rutsche %.2f s, beute %d, rest_unterwegs %s" % [tag, _now() - t0, run.pot.loot.size(), loot.animating()])

## Rutscht oder ging schon Ware zur Grube?
func _sent(ware: BarWareBody) -> bool:
	return ((ware.get("_wares") as Array) + (ware.get("_sinking") as Array)).any(func(w: Dictionary) -> bool: return not w.is_empty() and String(w["mode"]) == "send")

func _slot(kind: String, big := false) -> Dictionary:
	return {"kind": kind, "big": big, "count": 2 if big else 1}

func _play() -> void:
	seed(11)
	await _wait(2.0)
	game.call("_on_title_new_game")
	await _until("titel", func() -> bool: return not (game.get("title_view") as Control).visible)
	await _wait(2.0)
	run = game.get("run")
	(game.get("camera_rig") as CameraRig).set_tilt_locked(true)
	game.set("probe_pointer", Vector2(640, 715))
	game.call("_on_shop_closed")
	await _until("etappe", func() -> bool: return run.stage_running())
	run.stage.bars[Stage.CENTER]["kinds"] = [_slot("stamp"), _slot("energy"), _slot("money", true)] as Array[Dictionary]
	await _wait(1.5)
	(game.get("camera_rig") as CameraRig).zoom_out()
	await _wait(1.5)
	_shot("uebersicht_bereit")
	await _zoom(CameraRig.Mode.PIT)
	_shot("grube_bereit")
	await _hand(0.4)
	_shot("wahl")
	await _choose_center()
	await _ceremony("ein", [0.15, 0.3, 0.75, 1.0, 1.4, 1.7])
	await _wait(0.5)
	_shot("nach_einem")
	run.stage.bars[Stage.RARITY]["total"] = 4
	run.stage.bars[Stage.AMOUNT]["total"] = 1
	run.stage.bars[Stage.CENTER]["filled"] = 1
	await _hand(1.0)
	await _choose_center()
	await _ceremony("voll", [0.1, 0.3, 0.6, 0.9, 1.1, 1.3, 1.6, 1.9, 2.3, 2.7, 3.1])
	await _wait(0.4)
	_shot("regelwahl")
	if run.stage.rule_choice() >= 0:
		game.call("_on_rule_chosen", Stage.CENTER, 0)
	await _wait(0.3)
	_shot("neue_steigen")
	await _wait(1.0)
	_shot("neuer_durchgang")
	# Fünf Abschnitte, dann ein Klick mitten hinein.
	var bar: Dictionary = run.stage.bars[Stage.CENTER]
	bar["sections"] = 5
	bar["units"] = 5
	bar["kinds"] = [_slot("part"), _slot("soul"), _slot("money"), _slot("stamp"), _slot("part", true)] as Array[Dictionary]
	bar["earned"] = [[], [], [], [], []]
	bar["rules"] = [] as Array[BarRule]
	run.stage.bars[Stage.AMOUNT]["total"] = 0
	await _wait(1.5)
	_shot("fuenf")
	await _hand(1.0)
	await _choose_center()
	await _ceremony("fuenf", [0.3, 1.0, 1.5, 2.0, 2.6, 3.3])
	await _wait(0.4)
	if run.stage.rule_choice() >= 0:
		game.call("_on_rule_chosen", Stage.CENTER, 0)
	run.stage.bars[Stage.CENTER]["rules"] = [] as Array[BarRule]
	await _wait(1.2)
	await _hand(1.0)
	await _choose_center()
	await _until("rutsche", func() -> bool: return _sent(game.get("bar_ware")))
	await _wait(1.3)
	_shot("vor_klick")
	game.set("_assign_skip", true)
	await _until("ende", func() -> bool: return not bool(game.get("_assign_running")))
	await process_frame
	await process_frame
	_shot("nach_klick")
	print("PROBE klick: beute %d, wanne faehrt %s" % [run.pot.loot.size(), (game.get("bar_ware") as BarWareBody).animating()])
	await _wait(1.5)
	(game.get("camera_rig") as CameraRig).zoom_out()
	await _wait(1.5)
	_shot("uebersicht_ende")
	game.call("_open_title", true)
	await _wait(2.0)
	_shot("titel")
	game.call("_on_title_resume")
	await _wait(2.0)
	await _zoom(CameraRig.Mode.PIT)
	# Die letzte Hand füllt die Mitte: Enthüllung, dann erst das Nehmen.
	if run.stage.rule_choice() >= 0:
		game.call("_on_rule_chosen", Stage.CENTER, 0)
	run.stage.bars[Stage.CENTER]["rules"] = [] as Array[BarRule]
	run.pot.clear_loot()
	game.call("_pot_hard")
	await _wait(1.0)
	await _hand(1.0)
	for b in run.block_uses.size():
		run.block_uses[b] = 1 if b == run.chosen_block else 0
	await _choose_center()
	await _ceremony("letzte", [0.4, 2.2])
	await _wait(0.2)
	_shot("letzte_ende")
	await _wait(1.6)
	_shot("nehmen")
	await _until("laden", func() -> bool:
		game.get("payout_ledger").set("cashout_requested", true)
		return run.shop_open() and int(game.get("phase")) == 6)
	await _wait(1.5)
	(game.get("camera_rig") as CameraRig).zoom_to(CameraRig.Mode.PIT)
	await _wait(1.5)
	_shot("laden_grube")
	print("PROBE laden: loch %s, wanne %s" % [(game.get("table_screen") as TableScreen).pit_open(TableScreen.PIT_BAR), (game.get("bar_ware") as BarWareBody).visible])
	# Laufwechsel mitten in der Rutsche.
	game.call("_on_shop_closed")
	if not run.stage_running():
		game.call("_start_stage")
	await _wait(1.5)
	await _zoom(CameraRig.Mode.PIT)
	await _hand(1.0)
	await _choose_center()
	await _until("rutsche", func() -> bool: return _sent(game.get("bar_ware")))
	await _wait(0.7)
	game.call("_on_title_new_game")
	await _wait(0.5)
	run = game.get("run")
	print("PROBE neuer lauf: loch %s, beute %d, stuecke %d, gehalten %d" % [(game.get("table_screen") as TableScreen).pit_open(TableScreen.PIT_BAR), run.pot.loot.size(), (game.get("pot_loot").get("_pieces") as Dictionary).size(), (game.get("_loot_held") as Array).size()])
	quit()
