extends SceneTree
## Spielprobe des LAUF-ABLAUFS am echten Tisch, nur über die Handler von scene_root: Würfe, Nehmen,
## ein erzwungener Fumble, Kassieren, Laden, Boss aufschieben und annehmen, Boss-Sieg, nächste Etappe,
## Stations-Münze, Lauf gewonnen. Aufruf:
##   Godot --path . --resolution 1280x720 --position 4000,2400 --quit-after 20000 \
##     --script tools/godot_run_probe.gd
## Bilder: E:/Generated Images/Fumble/aufraeumen_2026-12-18/ablauf/

const OUT := "E:/Generated Images/Fumble/aufraeumen_2026-12-18/ablauf/"
const IDLE := 0
const PAYOUT := 4
const SHOP := 5
const GAME_OVER := 6
const ROUNDS := 7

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

func _phase() -> int:
	return int(game.get("phase"))

func _frames(n: int) -> void:
	for i in n:
		await process_frame

func _shot(name: String) -> void:
	await _frames(3)
	shots += 1
	root.get_texture().get_image().save_png("%s%02d_%s.png" % [OUT, shots, name])
	print("PROBE bild %02d_%s" % [shots, name])

## Wartet, bis cond wahr ist (höchstens limit Bilder).
func _until(cond: Callable, limit := 3000) -> bool:
	for i in limit:
		if cond.call():
			return true
		await process_frame
	print("PROBE zeitueberschreitung")
	return false

func _zoom(mode: int) -> void:
	game.call("_zoom_to_mode", mode)
	await create_timer(CameraRig.ZOOM_DURATION + 0.3).timeout

func _state(tag: String) -> void:
	var run := _run()
	var leg := run.leg_state()
	print("PROBE %s | runde %d etappe %d.%d | boss %d/%d wartet %s bossrunde %s | punkte %d / %d | topf %d reihe %.1f | geld %d energie %d muenzen %d" % [
		tag, run.round_number, int(leg["leg"]), int(leg["leg_round"]), run.bosses_beaten, GameRun.BOSS_COUNT,
		run.boss_pending(), run.is_boss_round(), int(game.get("hand_total")), run.effective_goal(),
		int(run.pot_state()["worth"]), float(run.pot_state()["streak"]), run.money, run.energy, run.station_coins])

func _play() -> void:
	await create_timer(2.5).timeout
	game.call("_on_title_new_game")
	await _until(func() -> bool: return not (game.get("title_view") as Control).visible)
	await create_timer(2.0).timeout
	Engine.time_scale = 3.0
	await _zoom(CameraRig.Mode.HUB)
	await _shot("hub_etappe")
	var postponed := false
	for r in ROUNDS:
		await _until(func() -> bool: return _phase() == IDLE)
		var run := _run()
		if run.boss_pending():
			await _zoom(CameraRig.Mode.PIT)
			await create_timer(1.0).timeout
			_state("boss_angebot")
			await _shot("boss_angebot")
			game.call("_decide_boss", postponed)
			_state("boss_entschieden")
			await create_timer(1.0).timeout
			if not postponed:
				await _shot("boss_aufgeschoben")
				postponed = true
			else:
				await _shot("boss_runde")
		await _play_round(r)
		if _phase() == GAME_OVER:
			await _shot("spielende")
			break
		await _payout_and_shop(r)
	await _station_coin()
	_state("ende")
	game.call("_show_run_won")
	await create_timer(1.5).timeout
	await _shot("lauf_gewonnen")
	print("PROBE fertig, %d Bilder" % shots)
	quit()

## Eine Runde: Hand 1 nimmt gewöhnlich, in Runde 2 fumblet Hand 2, danach räumt eine Hand alle Balken.
func _play_round(r: int) -> void:
	var hand := 0
	while _phase() == IDLE or _phase() == 3 or _phase() == 1 or _phase() == 2:
		await _until(func() -> bool: return _phase() == IDLE or _phase() >= PAYOUT)
		if _phase() != IDLE:
			return
		await create_timer(0.4).timeout
		if r == 1 and hand == 0:
			await _zoom(CameraRig.Mode.PIT)
			await create_timer(1.0).timeout
			await _shot("topf_rundenbeginn")
		game.call("_on_throw_button_pressed")
		await _until(func() -> bool: return _rolled_or_over())
		if _phase() != IDLE:
			return
		await create_timer(0.6).timeout
		hand += 1
		var run := _run()
		if r == 1 and hand == 2:
			_state("vor_fumble")
			await _zoom(CameraRig.Mode.PIT)
			await _shot("vor_fumble_r%d" % (r + 1))
			game.call("_on_farkle")
			await create_timer(1.2).timeout
			_state("nach_fumble")
			await _shot("nach_fumble_r%d" % (r + 1))
			continue
		if hand >= 2 or run.is_boss_round():
			var goal := run.effective_goal() if run.is_boss_round() \
				else run.cumulative_threshold(run.max_overcharge_stages())
			game.set("hand_total", maxi(int(game.get("hand_total")), goal - 1))
		if r == 0 and hand == 1:
			await _zoom(CameraRig.Mode.PIT)
			await _shot("wurf_r1")
		game.call("_on_take_button_pressed")
		await _until(func() -> bool: return _taken())
		_state("genommen r%d h%d" % [r + 1, hand])
		if hand == 1 and r <= 1:
			await create_timer(1.0).timeout
			await _shot("genommen_r%d" % (r + 1))
		if hand == 1 and r == 2 and _phase() == IDLE:
			await _zoom(CameraRig.Mode.PIT)
			await create_timer(1.0).timeout
			await _shot("topf_zwischen_haenden")

func _rolled_or_over() -> bool:
	return _phase() == IDLE and bool(game.get("has_rolled_current_hand")) or _phase() >= PAYOUT

func _taken() -> bool:
	return _phase() >= PAYOUT or _phase() == IDLE and not bool(game.get("has_rolled_current_hand"))

func _payout_and_shop(r: int) -> void:
	await _until(func() -> bool: return _phase() == PAYOUT or _phase() == SHOP or _phase() == GAME_OVER)
	if _phase() == PAYOUT:
		# Die Topf-Karte hält vor dem Kassieren: Runde 1 läßt stehen, danach wird genommen.
		await _until(func() -> bool: return bool(game.call("_pot_decision_open")) or _phase() != PAYOUT
			or (game.get("payout_ledger") as PayoutLedgerView).cashout_button.visible)
		if bool(game.call("_pot_decision_open")):
			await create_timer(0.5).timeout
			await _shot("topf_karte_r%d" % (r + 1))
			var card := game.get("pot_decision_view") as PotDecisionView
			if r == 0:
				card.press_keep()
			else:
				card.press_take()
			await create_timer(1.2).timeout
			await _shot("topf_entschieden_r%d" % (r + 1))
		await create_timer(3.0).timeout
		if r <= 1 or _run().bosses_beaten > 0:
			await _shot("auszahlung_r%d" % (r + 1))
		if bool(game.call("_rig_choice_open")):
			await _shot("expansion_wahl_r%d" % (r + 1))
			var view := game.get("rig_choice_view") as ExpansionChoiceView
			view.pick(0)
			view.confirm()
			await _until(func() -> bool: return not bool(game.call("_rig_choice_open")))
			await create_timer(1.0).timeout
		(game.get("payout_ledger") as PayoutLedgerView).cashout_requested = true
	await _until(func() -> bool: return _phase() == SHOP or _phase() == GAME_OVER)
	if _phase() != SHOP:
		return
	await create_timer(1.5).timeout
	_state("laden")
	if r == 0:
		await _shot("laden")
	game.call("_on_shop_closed")
	await create_timer(1.0).timeout
	await _zoom(CameraRig.Mode.HUB)
	await _shot("hub_r%d" % (_run().round_number))

## Werkstatt: zwei Münzen, eine eingeworfen, eine Station gewählt.
func _station_coin() -> void:
	var run := _run()
	run.station_coins = maxi(run.station_coins, 2)
	run.station_changed.emit()
	await _zoom(CameraRig.Mode.WORKSHOP)
	await _shot("station_zu")
	game.call("_on_station_coin")
	await create_timer(0.5).timeout
	await _shot("station_muenze_fliegt")
	await create_timer(1.2).timeout
	await _shot("station_wahl")
	if not run.station_offers.is_empty():
		game.call("_on_station_chosen", run.station_offers[0])
		await create_timer(1.5).timeout
		await _shot("station_offen")
