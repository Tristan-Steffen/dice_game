extends SceneTree
## Spielprobe von PRESTIGE und ANGEBOT am echten Tisch: Titel, Kauf, STARTEN, drei Etappen bis zum Ziel, Karte mit weichendem
## Charm (erst Abbruch), Nachlaß gegen einen Block, dunkler Block, verfehltes Ziel, Wahlen, Fenster zu, AUFGEBEN. Aufruf:
##   Godot --path . --resolution 1280x720 --position 4000,2400 --quit-after 20000 --script tools/godot_offer_probe.gd
## Bilder: E:/Generated Images/Fumble/Prestige/ablauf/

const Root := preload("res://scripts/scene_root.gd")
const SAVE := "user://probe_angebot.cfg"
const IDLE := 0
const ASSIGN := 4
const PAYOUT := 5
const SHOP := 6

var out := "E:/Generated Images/Fumble/Prestige/ablauf/"
var game: Node
var run: GameRun
var rig: CameraRig
var title: TitleView
var offer: OfferView
var bad := 0

func _initialize() -> void:
	RunOffer.ENABLED = true
	Prestige.ENABLED = true
	DirAccess.make_dir_recursive_absolute(out)
	for ending: String in ["cfg", "bak", "tmp"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path("user://probe_angebot." + ending))
	_saved().save(SAVE)
	Root.prestige_path = SAVE
	game = (load("res://scenes/scene_root.tscn") as PackedScene).instantiate()
	root.add_child(game)
	current_scene = game
	_play.call_deferred()

func _saved() -> Prestige:
	var saved := Prestige.new()
	saved.points = 30.0
	return saved

func _check(what: String, ok: bool) -> void:
	bad += 0 if ok else 1
	print("PROBE %s %s" % ["ok    " if ok else "FALSCH", what])

func _file() -> Prestige:
	return Prestige.load_saved(SAVE)

func _wait(sec: float) -> void:
	await create_timer(sec).timeout

func _shot(name: String) -> void:
	await process_frame
	await process_frame
	root.get_texture().get_image().save_png("%s%s.png" % [out, name])
	print("PROBE bild ", name)

func _phase() -> int:
	return int(game.get("phase"))

func _until(what: String, cond: Callable, limit := 2500) -> bool:
	for i in limit:
		if cond.call():
			return true
		await process_frame
	_check("zeitueberschreitung " + what, false)
	return false

func _zoom(mode: int) -> void:
	rig.set_tilt_locked(true)
	rig.tilt_offset = Vector2.ZERO
	if mode == CameraRig.Mode.OVERVIEW:
		rig.zoom_out()
	else:
		rig.zoom_to(mode)
	await _until("fahrt", func() -> bool: return not rig.is_animating)
	await _wait(0.1)

## Fensterpunkt über einem Display-Pixel.
func _pointer_for(goal: Vector2) -> Vector2:
	var view := root.get_visible_rect().size
	var best := Vector2.ZERO
	var near := INF
	for y in range(4, int(view.y), 6):
		for x in range(4, int(view.x), 8):
			var off: float = (game.call("_screen_pixel", Vector2(x, y)) as Vector2).distance_to(goal)
			if off < near:
				near = off
				best = Vector2(x, y)
	return best

func _mouse(at: Vector2, button := MOUSE_BUTTON_LEFT) -> void:
	var move := InputEventMouseMotion.new()
	move.position = at
	game.call("_unhandled_input", move)
	for pressed: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = button
		event.pressed = pressed
		event.position = at
		game.call("_unhandled_input", event)
	await process_frame

## Ein echter Klick auf ein Bedienteil der Hub-Seite.
func _click(control: Control) -> void:
	await _until("kamera", func() -> bool: return not rig.is_animating)
	await _mouse(_pointer_for(control.get_global_rect().get_center()))

func _start_run() -> void:
	title.prestige_view.start_requested.emit()
	await _until("titel zu", func() -> bool: return not title.visible and _phase() == SHOP)
	await _until("fahrt", func() -> bool: return not rig.is_animating)
	run = game.get("run")

## Nimmt nach dem Lauf in jeder offenen Wahl die erste Karte und wartet auf den Titel.
func _leave_run_end() -> void:
	var prestige := game.get("prestige") as Prestige
	var view := root.find_children("*", "RunChoiceView", true, false).front() as RunChoiceView
	while prestige.choices_open() > 0:
		var open := prestige.choices_open()
		if not await _until("wahl steht", func() -> bool: return view != null and view.is_visible_in_tree() and view.accepting):
			return
		view.picked.emit(0)
		if not await _until("wahl genommen", func() -> bool: return prestige.choices_open() < open):
			return
	await _until("titel", func() -> bool: return title.visible and not rig.is_animating)
	await _wait(0.6)

func _begin_stage() -> void:
	game.call("_start_stage")
	await _until("etappe", func() -> bool: return run.stage_running() and _phase() == IDLE)
	await _until("fahrt", func() -> bool: return not rig.is_animating)
	await _wait(0.5)

## Gewinnt die laufende Etappe (vorher füllt eine Hand die Mitte bis zu diesem Level des Viertels) und kassiert; true = danach steht ein Angebot.
func _win_stage(level := 0) -> bool:
	if run.stage.level() < level:
		game.call("_preselect_block")
		run.book_hand(run.stage.points_to(run.stage.base + level), "", Stage.CENTER)
	game.call("_on_debug_win_stage")
	await _until("gewonnen", func() -> bool: return _phase() == PAYOUT)
	var ledger := game.get("payout_ledger") as PayoutLedgerView
	for i in 4000:
		game.set("_pot_skip", true)
		if not run.pot_payout_pending:
			run.pending_parts.clear()
		if run.offer.is_empty() == false and bool(game.call("_offer_open")):
			await _wait(0.6)
			return true
		if _phase() == SHOP:
			return false
		if ledger.visible and not run.pot_payout_pending:
			ledger.cashout_requested = true
		await process_frame
	_check("Etappenende hängt", false)
	return false

func _offer_line(tag: String) -> void:
	var words: Array[String] = []
	for card: Dictionary in run.offer.get("cards", []):
		words.append("%s [%s] gegen [%s] charm=%s block=%s" % [card["id"], card["gives"], card["takes"], card["needs_charm"], card["needs_block"]])
	print("PROBE %s: %s Vorsprung %s Ziel (%s) %s -> %s | %s" % [tag, run.offer.get("kind"), run.offer.get("lead"), run.offer.get("of"), run.offer.get("goal"),
		run.offer.get("goal_after"), " · ".join(words)])

func _card_of(id: String) -> int:
	for i in (run.offer.get("cards", []) as Array).size():
		if run.offer["cards"][i]["id"] == id:
			return i
	return -1

func _play() -> void:
	seed(5)
	rig = game.get("camera_rig")
	title = game.get("title_view")
	offer = game.get("offer_view")
	Engine.time_scale = 6.0
	await _wait(2.0)
	print("PROBE Pfad ", Root.prestige_path, " steht für den Spieler: ", Prestige.PATH)
	await _shot("01_titel")
	title.new_game_button.pressed.emit()
	await _wait(0.4)
	_check("30 Punkte geladen", (game.get("prestige") as Prestige).points == 30.0)
	title.prestige_view.buy_requested.emit(Upgrade.STAMP_VALUE)
	title.prestige_view.buy_requested.emit(Upgrade.combo("two_kind"))
	title.prestige_view.buy_requested.emit(Upgrade.PROJECTOR)
	_check("zwei Käufe stehen in der Datei, der teure nicht: %s, %.0f Punkte" % [_file().levels, _file().points],
		_file().levels == {Upgrade.STAMP_VALUE: 1, Upgrade.combo("two_kind"): 1} and _file().points == 11.0)
	await _shot("02_prestige")
	await _start_run()
	_check("der Lauf trägt die Käufe: %s" % run.perks, run.perks == _file().levels and PathText.paths == run.paths)
	# Vor der ersten Etappe zählt kein Lauf.
	root.propagate_notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	_check("Fenster zu im Eröffnungsladen bucht nichts", _file().runs == 0 and not run.prestige_paid)
	for charm: Charm in [Charm.horseshoe(), Charm.house_joker(), Charm.ladybug(), Charm.free_drink(), Charm.metronome()]:
		if not run.charms_full():
			run.call("_grant_charm", charm)
	for row in ComboRows.ROWS:
		run.stash_part(ComboPart.make(ComboPart.SERIES_TERMINAL))
		run.install_pending_part(row, 0)
	run.add_energy(10)
	await _wait(0.5)
	await _zoom(CameraRig.Mode.COMBOS)
	await _shot("03_modul_mit_prestige")
	await _zoom(CameraRig.Mode.CHARMS)
	await _shot("04_charms_mit_prestige")
	for n in Stage.STAGES_PER_GOAL:
		await _begin_stage()
		var offered: bool = await _win_stage([4, 8, 0][n])
		_check("Etappe %d gewonnen, Level %d, Angebot %s" % [run.stage.number, run.stage.level(), offered], offered == (n == 2))
	await _swap_charm()
	await _until("laden", func() -> bool: return _phase() == SHOP)
	await _wait(1.0)
	await _shot("09_laden_danach")
	await _swap_in_shop()
	await _relief_for_block()
	await _until("laden", func() -> bool: return _phase() == SHOP)
	await _miss_goal()
	await _second_run()
	print("PROBE fertig, falsch: %d" % bad)
	quit()

func _swap_charm() -> void:
	_offer_line("nach dem Ziel")
	await _until("hub", func() -> bool: return rig.mode == CameraRig.Mode.HUB and not rig.is_animating)
	await _shot("05_angebot")
	await _mouse(Vector2(640, 400), MOUSE_BUTTON_RIGHT)
	_check("Rechtsklick auf der Seite tut nichts", bool(game.call("_offer_open")) and rig.mode == CameraRig.Mode.HUB)
	var i := _card_of(RunOffer.SWAP_PROJECTOR_ESSENCE)
	if i < 0:
		_check("Karte Projektor gegen Essenz liegt da", false)
		return
	var charms := run.owned_charms.size()
	var money := run.money
	var ports := run.projectors
	await _click(offer.take_buttons[i])
	await _until("charms", func() -> bool: return rig.mode == CameraRig.Mode.CHARMS and not rig.is_animating)
	await _wait(0.4)
	await _shot("06_charm_weicht")
	await _mouse(Vector2(640, 400), MOUSE_BUTTON_RIGHT)
	await _until("zurück", func() -> bool: return rig.mode == CameraRig.Mode.HUB and not rig.is_animating)
	_check("Abbruch bucht nichts", run.owned_charms.size() == charms and run.projectors == ports and run.money == money
		and bool(game.call("_offer_open")) and offer.visible)
	await _shot("07_abgebrochen")
	await _click(offer.take_buttons[i])
	await _until("charms", func() -> bool: return rig.mode == CameraRig.Mode.CHARMS and not rig.is_animating)
	(game.get("_charm_pick") as Dictionary)["result"] = 1
	await process_frame
	await process_frame
	await _wait(0.5)
	await _shot("08_gebucht")
	_check("Charm und Projektor fort, Geld %d -> %d, Lager %d" % [money, run.money, run.owned_packs.size()],
		run.owned_charms.size() == charms - 1 and run.projectors == ports - 1 and run.money > money and run.owned_packs.size() >= 1)
	_check("die Reihe zeigt sie: %d Projektoren" % (game.get("charm_row") as CharmRowView).projector_count(),
		(game.get("charm_row") as CharmRowView).projector_count() == ports - 1)

## Der Tausch am vollen Dock geht denselben Weg wie die Karte.
func _swap_in_shop() -> void:
	var shop := game.get("charm_shop") as ShopController
	var bought: Charm = shop.charm_options[0]
	run.add_money(200)
	game.call("_on_shop_charm_swap", 0)
	await _until("charms", func() -> bool: return rig.mode == CameraRig.Mode.CHARMS and not rig.is_animating)
	await _wait(0.3)
	await _shot("09b_tausch")
	(game.get("_charm_pick") as Dictionary)["result"] = 0
	await _until("tausch zu Ende", func() -> bool: return (game.get("_charm_pick") as Dictionary).is_empty() and not rig.is_animating)
	_check("Tausch im Laden: %s kam, %d Charms" % [bought.id, run.owned_charms.size()],
		run.charm_ids().has(bought.id) and run.owned_charms.size() == 2)

## Eine echte Hand: die Module zählen mit ihrem Prestige.
func _play_hand() -> void:
	game.call("_preselect_block")
	await _wait(0.3)
	game.call("_on_throw_button_pressed")
	await _until("wurf", func() -> bool: return bool(game.get("has_rolled_current_hand")) and _phase() == IDLE)
	var dice: DiceController = game.get("dice")
	for i in dice.count():
		dice.set_selected(i, true)
	await _wait(0.4)
	await _shot("09c_wurf")
	for i in dice.count():
		if _phase() != IDLE:
			break
		game.call("_on_take_button_pressed")
		await process_frame
		if _phase() == IDLE:
			dice.set_selected(i, false)
			await process_frame
	await _until("wahl", func() -> bool: return _phase() == ASSIGN)
	await _wait(0.5)
	await _shot("09d_wahl")
	game.call("_on_bar_chosen", Stage.AMOUNT)
	await _wait(2.5)
	await _shot("09e_zaehlen")
	await _until("gebucht", func() -> bool: return _phase() == IDLE and not bool(game.get("_assign_running")))
	print("PROBE Hand gebucht: ", run.hand_log)

func _relief_for_block() -> void:
	for n in 2:
		await _begin_stage()
		if n == 0:
			await _play_hand()
		var offered: bool = await _win_stage()
		_check("Etappe %d gewonnen, Level %d, Angebot %s" % [run.stage.number, run.stage.level(), offered], offered == (n == 1))
	_offer_line("vor dem Ziel")
	var i := _card_of(RunOffer.RELIEF_BLOCK)
	if i < 0:
		_check("Karte Nachlaß gegen Block liegt da", false)
		return
	await _until("hub", func() -> bool: return rig.mode == CameraRig.Mode.HUB and not rig.is_animating)
	await _shot("10_rueckstand")
	await _click(offer.take_buttons[i])
	_check("die Seite fragt nach dem Block", offer.asks_block())
	await _mouse(Vector2(640, 400), MOUSE_BUTTON_RIGHT)
	_check("Rechtsklick führt zu den Karten zurück", not offer.asks_block() and bool(game.call("_offer_open")))
	await _click(offer.take_buttons[i])
	await _click(offer.block_buttons[1])
	await _shot("11_block_wahl")
	var goal := run.goal_level()
	await _click(offer.confirm_button)
	await process_frame
	_check("Block 2 fort, Ziel %d -> %d" % [goal, run.goal_level()], run.retired_blocks == [1] and run.goal_level() == goal - RunOffer.RELIEF)

func _miss_goal() -> void:
	await _wait(1.0)
	await _zoom(CameraRig.Mode.OVERVIEW)
	await _shot("12_vorrat_im_laden")
	await _zoom(CameraRig.Mode.WORKSHOP)
	await _shot("13_werkstatt")
	_check("der Block kommt nicht auf die Bank", not run.choose_bench_block(1))
	await _begin_stage()
	await _shot("14_ziel_etappe_grube")
	await _zoom(CameraRig.Mode.OVERVIEW)
	await _shot("15_ziel_etappe_uebersicht")
	_check("er hat keinen Einsatz: %s, %d Hände" % [run.block_uses, run.hands_left()], run.uses_left(1) == 0 and not run.choose_block(1))
	var before := _file()
	while run.stage_running():
		await _until("frei", func() -> bool: return _phase() == IDLE)
		game.call("_preselect_block")
		game.call("_book_hand", 1.0, "", Stage.AMOUNT)
		game.set("_assign_skip", true)
		await process_frame
	_check("Ziel verfehlt: %s" % run.stage.lost_reason(run.hands_left()), run.run_lost())
	await _until("ende", func() -> bool: return _file().runs == 1)
	var after := _file()
	_check("vor den Wahlen gebucht und gespeichert: %.0f -> %.0f, Läufe %d, Bestwerte %s" % [before.points, after.points, after.runs, after.best],
		after.points > before.points and after.runs == 1 and after.choices_open() > 0)
	root.propagate_notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	_check("Fenster zu bucht kein zweites Mal", _file().runs == 1 and _file().points == after.points)
	print("PROBE Beleg ", game.get("_run_receipt"))
	await _wait(1.5)
	await _shot("16_wahlen")
	await _leave_run_end()
	_check("Wahlen genommen und gespeichert: %s, zugesagt %s" % [_file().paths, _file().promised],
		_file().choices_open() == 0 and not _file().paths.is_empty())
	title.show_prestige()
	await _wait(0.4)
	await _shot("17_prestige_danach")

func _second_run() -> void:
	await _start_run()
	await _shot("18_neuer_lauf")
	_check("frischer Lauf", run.stage == null and run.retired_blocks.is_empty() and not run.prestige_paid)
	await _begin_stage()
	root.propagate_notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	root.propagate_notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	_check("Fenster zu mitten im Lauf bucht einmal: %d Läufe" % _file().runs, _file().runs == 2)
	# Nur in der Probe lebt das Spiel danach weiter: der nächste Lauf wird aufgegeben.
	await _zoom(CameraRig.Mode.PIT)
	game.call("_open_title", true)
	await _until("titel", func() -> bool: return not rig.is_animating)
	_check("ein bezahlter Lauf läßt sich nicht aufgeben", not title.give_up_button.visible)
	title.show_prestige()
	await _start_run()
	for n in Stage.STAGES_PER_GOAL:
		await _begin_stage()
		if await _win_stage([4, 8, 0][n]):
			await _click(offer.decline_button)
		await _until("laden", func() -> bool: return _phase() == SHOP)
	_check("abgelehnt: kein Angebot offen", run.offer.is_empty() and not offer.visible)
	await _until("fahrt", func() -> bool: return not rig.is_animating)
	await _zoom(CameraRig.Mode.HUB)
	await _shot("19_hub_nach_dem_ziel")
	game.call("_on_reset_button_pressed")
	await _until("titel", func() -> bool: return not rig.is_animating)
	await _wait(0.6)
	await _shot("20_rueckfrage")
	var before := _file()
	title.give_up_confirm.pressed.emit()
	await _leave_run_end()
	var after := _file()
	_check("aufgegeben: %.0f -> %.0f, Läufe %d" % [before.points, after.points, after.runs], after.runs == 3 and after.points > before.points)
	print("PROBE Beleg ", game.get("_run_receipt"))
	await _shot("21_aufgegeben")
	title.show_card(TitleView.Card.MENU)
	await _wait(0.3)
	await _shot("22_menue_danach")
