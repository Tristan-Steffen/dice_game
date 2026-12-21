extends SceneTree
## Spielprobe der EXPANSIONS am echten Tisch: Wahl nach dem Boss, Firmware samt Platzwahl, Ansage,
## jede Expansion der Reihe nach mit Patches und einer gespielten Hand (Zählung als Bildfolge),
## Undo, Schulden, Datenblatt des Felds. Aufruf:
##   Godot --path . --resolution 1280x720 --position 4000,2400 --quit-after 30000 \
##     --script tools/godot_expansion_run_probe.gd [-- kurz]   (kurz: ohne die acht Hände)
## Bilder: E:/Generated Images/Fumble/aufraeumen_2026-12-18/expansions/

const OUT := "E:/Generated Images/Fumble/aufraeumen_2026-12-18/expansions/"
const IDLE := 0
const SCORING := 3
const PAYOUT := 4
const SHOP := 5
const GAME_OVER := 6
const LEG := Patch.Rarity.LEGENDARY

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

func _rig(ids: Array, patches: Array = []) -> void:
	var rig := _run().rig
	rig.owned.clear()
	for id in ids:
		rig.add(String(id))
	for spec: Array in patches:
		rig.install(Patch.make(String(spec[0]), int(spec[1]) if spec.size() > 1 else LEG))
	_run().expansions_changed.emit()
	game.call("_sync_expansion_field", true)

func _play() -> void:
	await create_timer(2.5).timeout
	game.call("_on_title_new_game")
	await _until(func() -> bool: return not (game.get("title_view") as Control).visible)
	await create_timer(2.0).timeout
	await _boss_choice()
	await _firmware_choice()
	await _call_round()
	var ids := [] if OS.get_cmdline_user_args().has("kurz") else [Expansion.ROLLBACK, Expansion.BACKUP, Expansion.BOOTLOADER, Expansion.OVERFLOW, Expansion.SHADER,
			Expansion.HOT_SWAP, Expansion.RUNTIME, Expansion.RECURSION]
	for id in ids:
		await _expansion_hand(id)
	await _undo()
	await _debt()
	await _tooltip()
	print("PROBE fertig, %d Bilder" % shots)
	quit()

## Boss 1 geschlagen: drei Waben steigen, eine wird gewählt und fliegt ins Feld.
func _boss_choice() -> void:
	var run := _run()
	run.bosses_beaten = 1
	run.expansion_offers.assign([Expansion.ROLLBACK, Expansion.PROGNOSE, Expansion.HOT_SWAP])
	game.set("phase", PAYOUT)
	game.call("_boss_choice_hold")
	await create_timer(CameraRig.ZOOM_DURATION + 0.35).timeout
	await _shot("wahl_steigt")
	await create_timer(1.2).timeout
	await _shot("wahl_offen")
	var view := game.get("rig_choice_view") as ExpansionChoiceView
	view.pick(1)
	await create_timer(0.5).timeout
	await _shot("wahl_gewaehlt")
	view.confirm()
	await create_timer(0.55).timeout
	await _shot("wahl_flug")
	await create_timer(1.6).timeout
	await _shot("wahl_gelandet")
	await _until(func() -> bool: return not bool(game.call("_rig_choice_open")))
	game.set("phase", IDLE)

## Boss 4: Firmware für eine volle Expansion, der Spieler wählt die Kachel, die weicht.
func _firmware_choice() -> void:
	var run := _run()
	_rig([Expansion.PROGNOSE, Expansion.SHADER, Expansion.ROLLBACK],
		[[Patch.MODEL_SIZE], [Patch.LEARNING_RATE, 1], [Patch.REWARD, 2], [Patch.TRAINING_DATA, 3], [Patch.OVERSHOOT, 0],
		[Patch.SATURATION, 2], [Patch.CRASHDUMP, 1]])
	run.bosses_beaten = 4
	run.firmware_offers.assign([Patch.make(Patch.ENSEMBLE), Patch.make(Patch.MONOCHROME), Patch.make(Patch.UNDO)])
	game.set("phase", PAYOUT)
	game.call("_boss_choice_hold")
	await create_timer(CameraRig.ZOOM_DURATION + 1.6).timeout
	await _shot("firmware_wahl")
	var view := game.get("rig_choice_view") as ExpansionChoiceView
	view.pick(0)
	view.confirm()
	await create_timer(CameraRig.ZOOM_DURATION + 0.6).timeout
	await _shot("firmware_platzwahl")
	var pick: Dictionary = game.get("_slot_pick")
	if not pick.is_empty():
		pick["result"] = 2
	await create_timer(0.8).timeout
	await _shot("firmware_flug")
	await _until(func() -> bool: return not bool(game.call("_rig_choice_open")))
	await create_timer(0.4).timeout
	await _shot("firmware_steckt")
	game.set("phase", IDLE)

## Ensemble: drei Ansagen vor dem ersten Wurf, Marken an den Chips, dann eine Hand.
func _call_round() -> void:
	var run := _run()
	run.rig.begin_round()
	run.rig_round_thrown = false
	await _zoom(CameraRig.Mode.PIT)
	await create_timer(0.6).timeout
	await _shot("ansage_schild")
	var draft: Array[String] = [DiceScoring.TWO_KIND, DiceScoring.TWO_PAIR, DiceScoring.THREE_KIND]
	game.set("_call_draft", draft)
	run.announce(draft)
	await _zoom(CameraRig.Mode.COMBOS)
	await _shot("ansage_marken")
	await _zoom(CameraRig.Mode.PIT)
	await _hand("prognose", false)

## Eine Expansion mit Patches, eine Hand gespielt, die Zählung als Bildfolge.
func _expansion_hand(id: String) -> void:
	var patches: Array = []
	for p in Patch.ids_for(id):
		patches.append([p, 2 + patches.size() % 3])
		if patches.size() >= 4:
			break
	_rig([id], patches)
	if id == Expansion.OVERFLOW:
		_run().money = -20
	if id == Expansion.SHADER:
		for d in _run().owned_pool:
			d.set_face_material(0, DieMaterial.RUBY)
			d.set_face_material(1, DieMaterial.AMBER)
	if id == Expansion.RUNTIME:
		for d in _run().owned_pool:
			d.set_face_material(2, DieMaterial.QUARTZ)
	if id == Expansion.RECURSION:
		_rig([id, Expansion.HOT_SWAP], patches + [[Patch.QUEUE, 3]])
	await _hand(id, id == Expansion.HOT_SWAP or id == Expansion.ROLLBACK or id == Expansion.RECURSION)

func _ensure_idle() -> void:
	await _until(func() -> bool: return _phase() == IDLE or _phase() >= PAYOUT)
	if _phase() == PAYOUT:
		await create_timer(6.0).timeout
		(game.get("payout_ledger") as PayoutLedgerView).cashout_requested = true
		await _until(func() -> bool: return _phase() == SHOP or _phase() == GAME_OVER)
	if _phase() == SHOP:
		await create_timer(1.0).timeout
		game.call("_on_shop_closed")
		await _until(func() -> bool: return _phase() == IDLE)
		if _run().boss_pending():
			game.call("_decide_boss", false)
	await create_timer(0.4).timeout

func _hand(tag: String, reroll: bool) -> void:
	await _ensure_idle()
	if _phase() != IDLE:
		return
	if not bool(game.call("_call_complete")):
		var need := _run().call_needed()
		var draft: Array[String] = []
		for k in DiceScoring.HAND_PRIORITY.slice(DiceScoring.HAND_PRIORITY.size() - maxi(need, 1)):
			draft.append(k)
		game.set("_call_draft", draft)
		_run().announce(draft)
		if _run().monochrome_pending():
			_run().choose_monochrome(DiceScoring.TWO_KIND)
	await _zoom(CameraRig.Mode.PIT)
	game.call("_on_throw_button_pressed")
	await _until(func() -> bool: return bool(game.get("has_rolled_current_hand")) or _phase() >= PAYOUT)
	await create_timer(0.8).timeout
	if reroll and _phase() == IDLE:
		var dice: Variant = game.get("dice")
		for i in 2:
			dice.call("set_selected", i, false)
		game.call("_on_throw_button_pressed")
		await create_timer(0.6).timeout
		await _shot("%s_neuwurf" % tag)
		await _until(func() -> bool: return _phase() == IDLE)
		await create_timer(0.6).timeout
		await _shot("%s_nach_neuwurf" % tag)
	if _phase() != IDLE or not bool(game.get("has_rolled_current_hand")):
		return
	await _shot("%s_wurf" % tag)
	game.call("_on_take_button_pressed")
	for k in 10:
		await create_timer(0.45).timeout
		if _phase() != SCORING:
			break
		await _shot("%s_zaehlung_%d" % [tag, k])
	await _until(func() -> bool: return _phase() != SCORING)
	await create_timer(0.5).timeout

## Firmware Undo: ZURÜCK steht nach einem Neuwurf in der Grube.
func _undo() -> void:
	_rig([Expansion.ROLLBACK], [[Patch.UNDO], [Patch.CRASHDUMP, 2], [Patch.DIFF, 3]])
	await _ensure_idle()
	game.call("_on_throw_button_pressed")
	await _until(func() -> bool: return bool(game.get("has_rolled_current_hand")) or _phase() >= PAYOUT)
	await create_timer(0.8).timeout
	if _phase() != IDLE:
		return
	var dice: Variant = game.get("dice")
	dice.call("set_selected", 0, true)
	for i in range(1, 6):
		dice.call("set_selected", i, false)
	game.call("_on_throw_button_pressed")
	await _until(func() -> bool: return _phase() == IDLE)
	await create_timer(0.8).timeout
	print("PROBE undo moeglich %s benutzt %s firmware %s" % [_run().undo_available(), _run().rig.undo_used,
		_run().rig.firmware(Patch.UNDO)])
	await _shot("undo_taste")
	game.call("_on_undo_pressed")
	await create_timer(0.3).timeout
	await _shot("undo_gedrueckt")

## Schulden: rot im Hub und über dem Chip-Tray.
func _debt() -> void:
	_rig([Expansion.OVERFLOW], [[Patch.ADDRESS_SPACE, 2]])
	_run().money = -35
	_run().money_changed.emit(_run().money)
	await _zoom(CameraRig.Mode.HUB)
	await _shot("schulden_hub")
	await _zoom(CameraRig.Mode.CHIPS)
	await _shot("schulden_tray")

## Datenblatt: der Zeiger über Maschine und Kachel des Felds legt es auf den Grubenboden.
func _tooltip() -> void:
	_rig([Expansion.SHADER, Expansion.OVERFLOW, Expansion.PROGNOSE],
		[[Patch.SATURATION, 3], [Patch.PRIMER, 1], [Patch.MONOCHROME], [Patch.UNDERFLOW, 4]])
	await _zoom(CameraRig.Mode.PIT)
	var field := game.get("expansion_field") as ExpansionFieldBody
	var camera := root.get_viewport().get_camera_3d()
	for target in [[0, -1], [0, 1], [1, 0]]:
		var at := field.slot_world(int(target[0]), int(target[1]))
		# Das Fenster liegt außerhalb des Bildschirms: der Zeiger des Blatts kommt über probe_pointer.
		game.set("probe_pointer", camera.unproject_position(at))
		await create_timer(0.5).timeout
		print("PROBE datenblatt %s treffer %s schluessel %s" % [target, field.hit(at), game.get("_sheet_key")])
		await _shot("datenblatt_%d_%d" % [int(target[0]), int(target[1])])
	game.set("probe_pointer", Vector2(-1.0, -1.0))
