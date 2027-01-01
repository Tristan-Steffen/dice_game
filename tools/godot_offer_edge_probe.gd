extends "res://tools/godot_offer_probe.gd"
## Randfälle von PRESTIGE und ANGEBOT, je Lauf einer (Name nach --), mit echten Maus- und Tastenereignissen:
##   vorsprung  drei Hebungen, das Prestige-Angebot zahlt am nächsten Ziel, Ende mit unbeschreibbarer Datei
##   plan       Block gegen Projektor, Energie gegen Stempel bei vollem Lager, weichender Charm, Escape, Pausenmenü
##   start      Lauf mit Aufwertungen und höheren Startkosten
##   Godot --path . --resolution 1280x720 --position 4000,2400 --quit-after 20000 --script tools/godot_offer_edge_probe.gd -- plan
## Bilder: E:/Generated Images/Fumble/Prestige/ablauf2/

var mode := "vorsprung"

func _initialize() -> void:
	RunOffer.ENABLED = true
	if not OS.get_cmdline_user_args().is_empty():
		mode = OS.get_cmdline_user_args()[0]
	out = "E:/Generated Images/Fumble/Prestige/ablauf2/%s_" % mode
	super()

func _saved() -> Prestige:
	var saved := super()
	if mode == "start":
		saved.levels = {Upgrade.PROJECTOR: 2, Upgrade.STAMP_VALUE: 1}
		saved.paid = {Upgrade.PROJECTOR: 310.0, Upgrade.STAMP_VALUE: 15.0}
		saved.paths = {ItemPath.charm(Charm.HOUSE_JOKER): 2, ItemPath.charm(Charm.FREE_DRINK): 1}
		saved.cleared = {0: true}
		saved.step = 1
	return saved

func _play() -> void:
	seed(5)
	rig = game.get("camera_rig")
	title = game.get("title_view")
	offer = game.get("offer_view")
	rig.set_tilt_locked(true)
	Engine.time_scale = 6.0
	await _wait(2.0)
	title.new_game_button.pressed.emit()
	await _wait(0.4)
	await _shot("00_prestige")
	await _start_run()
	await call("_play_" + mode)
	print("PROBE fertig, falsch: %d" % bad)
	quit()

# --- Echte Eingaben --------------------------------------------------------------

func _move(at: Vector2) -> void:
	game.set("probe_pointer", at)  # get_mouse_position folgt der echten Maus, nicht dem Ereignis
	var event := InputEventMouseMotion.new()
	event.position = root.get_final_transform() * at
	event.global_position = event.position
	Input.parse_input_event(event)
	await process_frame
	await process_frame

func _press(at: Vector2, button := MOUSE_BUTTON_LEFT) -> void:
	await _until("kamera", func() -> bool: return not rig.is_animating)
	await _move(at)
	for down: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = button
		event.pressed = down
		event.position = root.get_final_transform() * at
		event.global_position = event.position
		Input.parse_input_event(event)
		await process_frame
		await process_frame

## Der Blick neigt sich dem Zeiger nach: hinfahren, bis der Leser stillsteht.
func _reader_at(i: int) -> Vector2:
	var row := game.get("charm_row") as CharmRowView
	for n in 6:
		await _move(row.readers[i].screen_rect(rig).get_center())
		await _wait(0.5)
	return row.readers[i].screen_rect(rig).get_center()

func _shelf_at(index: int) -> Vector2:
	for y in range(200, 420, 10):
		for x in range(200, 1000, 10):
			game.set("probe_pointer", Vector2(x, y))
			var hit: Dictionary = game.call("_shop_item_under_pointer")
			if hit.get("kind") == "charm" and hit.get("index") == index:
				return Vector2(x + 30, y + 30)
	return Vector2.ZERO

func _press_on(control: Control) -> void:
	await _until("kamera", func() -> bool: return not rig.is_animating)
	await _press(_pointer_for(control.get_global_rect().get_center()))

func _escape() -> void:
	for down: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = KEY_ESCAPE
		event.physical_keycode = KEY_ESCAPE
		event.pressed = down
		Input.parse_input_event(event)
		await process_frame
		await process_frame

# --- Bausteine -------------------------------------------------------------------

## Gewinnt ein Viertel; die Mitte steht nach seinen Etappen auf near, near, last (Level des Viertels).
func _to_goal(near: int, last: int) -> void:
	for n in Stage.STAGES_PER_GOAL:
		await _begin_stage()
		var offered: bool = await _win_stage(near if n < 2 else last)
		_check("Etappe %d, Level %d im Viertel, %d im Lauf, Angebot %s" % [run.stage.number, run.stage.level(), run.run_level(), offered], offered == (n == 2))
		if not offered:
			await _until("laden", func() -> bool: return _phase() == SHOP)

func _offer_shot(name: String) -> void:
	await _until("hub", func() -> bool: return rig.mode == CameraRig.Mode.HUB and not rig.is_animating)
	await _wait(0.4)
	await _shot(name)

func _shop_again() -> void:
	await _until("laden", func() -> bool: return _phase() == SHOP and not offer.visible)
	await _until("kamera", func() -> bool: return not rig.is_animating)

func _overview(name: String) -> void:
	await _zoom(CameraRig.Mode.HUB)
	await _shot(name + "_hub")

# --- VORSPRUNG und die unbeschreibbare Datei ----------------------------------------

func _play_vorsprung() -> void:
	await _to_goal(8, 16)
	_offer_line("Vorsprung 1")
	await _offer_shot("01_essenz")
	var i := _card_of(RunOffer.ESSENCE)
	await _press_on(offer.take_buttons[i])
	await _shop_again()
	_check("Essenz im Lager, Laufziel jetzt %d" % run.run_goal(), run.run_goal() == 53 and run.goal_level() == 10 and run.owned_packs.any(func(p: Pack) -> bool: return p.targets_die() and p.rarity == Pack.RARITY_LEGENDARY))
	await _overview("02_laufziel_53")
	await _begin_stage()
	await _zoom(CameraRig.Mode.PIT)
	await _shot("03_viertel_2_grube")
	await _win_stage(3)
	await _shop_again()
	await _begin_stage()
	_check("kein Rückstand bei 7 von 10", not await _win_stage(7))
	await _shop_again()
	await _begin_stage()
	_check("Ziel der Etappe %d" % run.stage.target, run.stage.target == 10)
	await _zoom(CameraRig.Mode.PIT)
	await _shot("03_viertel_2_ziel_etappe")
	_check("Vorsprung 2", await _win_stage(16))
	_offer_line("Vorsprung 2")
	await _offer_shot("04_projektor")
	var ports := run.projectors
	await _press_on(offer.take_buttons[_card_of(RunOffer.PROJECTOR)])
	await _wait(1.0)
	await _shot("05_projektor_kommt")
	await _shop_again()
	_check("ein Projektor mehr, Laufziel %d" % run.run_goal(), run.projectors == ports + 1 and run.run_goal() == 56
		and (game.get("charm_row") as CharmRowView).projector_count() == ports + 1)
	await _to_goal(8, 16)
	_offer_line("Vorsprung 3")
	await _offer_shot("06_prestige")
	var worth := Prestige.worth_of(run, true)
	await _press_on(offer.take_buttons[_card_of(RunOffer.PRESTIGE)])
	await _shop_again()
	_check("wartet nur: Laufziel %d, Viertel 4 verlangt %d, Wert %.0f" % [run.run_goal(), run.goal_level(), Prestige.worth_of(run, true)],
		run.prestige_pending and run.prestige_deals == 0 and run.run_goal() == 59 and run.goal_level() == 11 and Prestige.worth_of(run, true) == worth)
	await _overview("07_prestige_wartet")
	# Viertel 4 bleibt offen: sein Ende schlösse den Lauf, hier soll das Aufgeben zahlen.
	await _begin_stage()
	_check("keine Karte in Etappe 10", not await _win_stage(8))
	await _shop_again()
	await _overview("08_viertel_4")
	# Kein Ordner, keine Datei: das Ende steht trotzdem.
	Root.prestige_path = "user://gibt_es_nicht/prestige.cfg"
	var prestige := game.get("prestige") as Prestige
	var before := prestige.points
	game.call("_on_reset_button_pressed")
	await _until("titel", func() -> bool: return not rig.is_animating)
	await _wait(0.6)
	await _shot("09_rueckfrage")
	await _press_on(title.give_up_confirm)
	await _leave_run_end()
	await _shot("10_nicht_gespeichert")
	_check("im Speicher bleibt es: %.0f -> %.0f" % [before, prestige.points], prestige.points > before and prestige.runs == 1)
	_check("die alte Datei steht", _file().runs == 0)
	title.show_prestige()
	await _wait(0.5)
	await _shot("11_prestige_danach")
	await _start_run()
	await _begin_stage()
	_check("das Spiel geht weiter", run.stage_running())
	Root.prestige_path = SAVE
	root.propagate_notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	_check("beim Schließen ist die Datei wieder heil: %d Läufe, %.0f Punkte" % [_file().runs, _file().points], _file().runs == 2 and _file().points == prestige.points)

# --- IM PLAN, Lager voll, weichender Charm, Menü ---------------------------------------

func _play_plan() -> void:
	await _to_goal(8, 10)
	_offer_line("im Plan 1")
	await _offer_shot("01_karten")
	await _escape()
	_check("Escape auf den Karten tut nichts", bool(game.call("_offer_open")) and offer.visible and not title.visible)
	var ports := run.projectors
	await _press_on(offer.take_buttons[_card_of(RunOffer.SWAP_BLOCK_PROJECTOR)])
	_check("die Seite fragt nach dem Block", offer.asks_block())
	await _escape()
	_check("Escape führt zu den Karten", not offer.asks_block() and bool(game.call("_offer_open")))
	await _press_on(offer.take_buttons[_card_of(RunOffer.SWAP_BLOCK_PROJECTOR)])
	await _press_on(offer.block_buttons[2])
	await _shot("02_block_3")
	await _press_on(offer.confirm_button)
	await _wait(1.0)
	await _shot("03_projektor_kommt")
	await _shop_again()
	_check("Block 3 gegen Projektor", run.retired_blocks == [2] and run.projectors == ports + 1)
	await _overview("04_hub_danach")
	while run.owned_packs.size() < GameRun.STORE_CAPACITY:
		run.grant_pack(Pack.material_pack(null, Pack.RARITY_COMMON))
	for charm: Charm in [Charm.horseshoe(), Charm.house_joker(), Charm.ladybug(), Charm.free_drink()]:
		if not run.charms_full():
			run.call("_grant_charm", charm)
	run.add_energy(12)
	await _to_goal(8, 10)
	_offer_line("im Plan 2")
	await _offer_shot("05_karten")
	var waiting := run.store_waiting.size()
	var energy := run.energy
	await _press_on(offer.take_buttons[_card_of(RunOffer.SWAP_ENERGY_STAMP)])
	await _wait(0.4)
	await _shot("06_stempel_wartet")
	_check("volles Lager: %d liegen, %d -> %d warten, Energie %d -> %d" % [run.owned_packs.size(), waiting, run.store_waiting.size(), energy, run.energy],
		run.owned_packs.size() == GameRun.STORE_CAPACITY and run.store_waiting.size() == waiting + 1 and run.energy == 0)
	await _shop_again()
	await _zoom(CameraRig.Mode.WORKSHOP)
	await _shot("07_lager_voll")
	var last: Pack = run.store_waiting.back()
	run.owned_packs.resize(run.owned_packs.size() - waiting - 1)
	run.call("_admit_waiting")
	run.packs_changed.emit()
	_check("er rückt nach, wenn Platz ist", run.owned_packs.has(last) and run.store_waiting.is_empty())
	await _to_goal(8, 10)
	_offer_line("im Plan 3")
	await _offer_shot("08_karten")
	await _leaving_charm()
	await _shop_again()
	await _pause_menu()

## Der weichende Charm mit der echten Maus.
func _leaving_charm() -> void:
	var i := _card_of(RunOffer.SWAP_PROJECTOR_ESSENCE)
	if i < 0:
		_check("Karte Projektor gegen Essenz liegt da", false)
		return
	await _press_on(offer.take_buttons[i])
	await _until("charms", func() -> bool: return rig.mode == CameraRig.Mode.CHARMS and not rig.is_animating)
	var leaves: Charm = run.owned_charms[1]
	var count := run.owned_charms.size()
	await _press(Vector2(640, 690))
	_check("ein Klick daneben wählt nichts", run.owned_charms.size() == count and int((game.get("_charm_pick") as Dictionary)["result"]) == -2)
	var at := await _reader_at(1)
	await _shot("09_charm_gezeigt")
	await _press(at)
	await _wait(0.1)
	_check("%s ist fort" % leaves.id, run.owned_charms.size() == count - 1 and not run.owned_charms.has(leaves))
	await _wait(0.4)
	await _shot("10_charm_fort")

## Mitten in der Etappe: AUFGEBEN, zurück, weiterspielen.
func _pause_menu() -> void:
	await _begin_stage()
	await _zoom(CameraRig.Mode.PIT)
	var hub := (game.get("table_screen") as TableScreen).hub
	await _zoom(CameraRig.Mode.HUB)
	await _press_on(hub.settings_button)
	for entry: Node in hub.settings_menu.find_children("*", "Button", true, false):
		if (entry as Button).text == "Hauptmenü":
			await _press_on(entry as Button)
			break
	await _until("titel", func() -> bool: return title.visible and not rig.is_animating)
	await _wait(0.5)
	await _shot("11_menue")
	await _press_on(title.new_game_button)
	await _wait(0.3)
	_check("NEUES SPIEL fragt erst", title.give_up_confirm.is_visible_in_tree())
	await _shot("12_rueckfrage")
	await _escape()
	await _wait(0.3)
	_check("Escape führt ins Menü zurück", title.visible and title.resume_button.is_visible_in_tree())
	await _press_on(title.give_up_button)
	await _wait(0.3)
	await _press_on(title.give_up_confirm.get_parent().get_child(title.give_up_confirm.get_index() + 1))
	await _wait(0.3)
	await _press_on(title.resume_button)
	await _until("zurück", func() -> bool: return not title.visible and not rig.is_animating)
	_check("nichts gebucht, die Etappe läuft", _file().runs == 0 and run == game.get("run") and run.stage_running() and not run.prestige_paid and _phase() == IDLE)
	var hands := run.hands_left()
	await _play_hand()
	_check("die nächste Hand zählt", run.hands_left() == hands - 1)

# --- Start mit Aufwertungen --------------------------------------------------------

func _play_start() -> void:
	_check("Projektoren %d, Kosten %.0f" % [run.projectors, Stage.cost_of(0, 0, run.cost_scale())],
		run.projectors == GameRun.START_PROJECTORS + 2)
	for charm: Charm in [Charm.house_joker(), Charm.pendulum(), Charm.small_fry(), Charm.momentum(), Charm.free_drink()]:
		run.call("_grant_charm", charm)
	await _wait(0.6)
	_check("Leser an der Reihe", (game.get("charm_row") as CharmRowView).projector_count() == run.projectors)
	await _zoom(CameraRig.Mode.CHARMS)
	await _shot("01_disketten")
	for i: int in [1, 2]:
		await _reader_at(i)
		await _shot("02_charm_%d" % i)
	await _zoom(CameraRig.Mode.SHOP)
	await _shot("03_theke")
	# Der längste Text der Theke: ausgebaut, volles Dock, sperrbar.
	var shop := game.get("charm_shop") as ShopController
	shop.charm_options[0] = Charm.house_joker()
	shop.call("_show")
	await _wait(0.5)
	for n in 3:
		await _move(_shelf_at(0))
		await _wait(0.5)
	print("PROBE Auskunft: ", shop.charm_info(0)["body"])
	await _shot("03b_theke_gezeigt")
	await _begin_stage()
	await _zoom(CameraRig.Mode.PIT)
	_check("Balken kosten %.0f" % float(run.stage.bars[Stage.CENTER]["goal"]),
		float(run.stage.bars[Stage.CENTER]["goal"]) == Stage.COST_START * Prestige.STEP_SCALE)
	await _shot("04_grube")
	await _overview("05")
