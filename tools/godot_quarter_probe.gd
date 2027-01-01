extends "res://tools/godot_offer_probe.gd"
## Spielprobe der VIER VIERTEL am echten Tisch: Wechsel nach dem Kassieren, Laden danach, Sieg mit Viertel 4, Ende-Karte.
##   Godot --path . --resolution 1280x720 --position 4000,2400 --quit-after 20000 --script tools/godot_quarter_probe.gd
## Bilder: E:/Generated Images/Fumble/viertel/ablauf/

var turned := false

func _initialize() -> void:
	RunOffer.ENABLED = true
	out = "E:/Generated Images/Fumble/viertel/ablauf/"
	DirAccess.make_dir_recursive_absolute(out)
	for ending: String in ["cfg", "bak", "tmp"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path("user://probe_angebot." + ending))
	Root.prestige_path = SAVE
	game = (load("res://scenes/scene_root.tscn") as PackedScene).instantiate()
	root.add_child(game)
	current_scene = game
	_play.call_deferred()

## Ein Hänger beendet die Probe, statt bis --quit-after zu warten.
func _until(what: String, cond: Callable, limit := 2500) -> bool:
	if await super(what, cond, limit):
		return true
	await _shot("haenger")
	quit(1)
	return false

func _start_run() -> void:
	title.prestige_view.start_requested.emit()
	await _until("titel zu", func() -> bool: return not title.visible and _phase() == SHOP)
	await _until("fahrt", func() -> bool: return not rig.is_animating)
	run = game.get("run")

func _hub() -> HubView:
	return (game.get("table_screen") as TableScreen).hub

## Schaut während der Auszahlung zu: bis zum Kassieren steht das alte Viertel, dann dreht der Hub.
func _watch_turn() -> void:
	var quarter := run.current_quarter()
	await _until("gewonnen", func() -> bool: return _phase() == PAYOUT)
	var shown: Dictionary = game.call("_shown_stage")
	_check("in der Auszahlung steht noch Viertel %d" % quarter, int(shown["goal"]["quarter"]) == quarter)
	await _until("dreht", func() -> bool: return _hub().quarter_turning(), 6000)
	turned = _hub().quarter_turning()
	await _shot("02_wechsel")

func _play() -> void:
	seed(5)
	rig = game.get("camera_rig")
	title = game.get("title_view")
	offer = game.get("offer_view")
	Engine.time_scale = 4.0
	await _wait(2.0)
	title.new_game_button.pressed.emit()
	await _wait(0.4)
	await _shot("00_neuer_lauf")
	await _start_run()
	game.call("_on_debug_add_stage")
	game.call("_on_debug_add_stage")
	await _begin_stage()
	await _shot("01_ziel_etappe")
	_watch_turn()
	var offered := await _win_stage(14)
	_check("der Hub hat gedreht", turned)
	_check("Viertel 1 mit 14 gebucht: %s" % [run.quarter_levels], run.quarter_levels == [14])
	_check("Angebot: %s" % run.offer.get("kind"), offered)
	if offered:
		await _shot("03_angebot")
		await _click(offer.decline_button)
	await _until("laden", func() -> bool: return _phase() == SHOP)
	await _until("fahrt", func() -> bool: return not rig.is_animating)
	await _wait(0.6)
	await _shot("04_laden")
	await _zoom(CameraRig.Mode.HUB)
	await _shot("05_hub")
	while run.stages_won < Stage.LAST_STAGE - 1:
		var before := run.stages_won
		game.call("_on_debug_add_stage")
		if run.stages_won == before:
			break
	_check("vor Etappe 12: %d, Viertel %s" % [run.stages_won, run.quarter_levels], run.stages_won == 11 and run.quarter_levels.size() == 3)
	await _begin_stage()
	await _shot("06_letzte_etappe")
	_check("Viertel 4 verlangt %d" % run.goal_level(), run.goal_level() == maxi(10, run.run_goal() - run.run_level()))
	game.call("_on_debug_win_stage")
	await _until("sieg", func() -> bool: return run.run_won())
	await _wait(0.6)
	await _shot("07_sieg")
	_check("sofort gespeichert, ein Lauf, Stufe 0 gewonnen: %s" % [_file().records()], _file().runs == 1 and bool(_file().record_of(0)["won"]))
	await _until("titel", func() -> bool: return title.visible and not rig.is_animating)
	await _wait(0.8)
	await _shot("08_ende_karte")
	root.propagate_notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	_check("Fenster zu bucht kein zweites Mal", _file().runs == 1)
	print("PROBE fertig, falsch: %d" % bad)
	quit()
