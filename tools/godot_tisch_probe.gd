extends SceneTree
## Sichtprobe der Tisch-Anpassung (2026-12-18): Expansions links und rechts des Zielbalkens, der Abgang der
## Würfel in den Vorrat, das Topf-Feld im Hub. Aufruf:
##   Godot --path . --resolution 1280x720 --position 4000,2400 --quit-after 6000 \
##     --script tools/godot_tisch_probe.gd [-- geo]   (geo: nur Maße und Übersicht)
## Bilder: E:/Generated Images/Fumble/anpassung_2026-12-18/tisch/

const OUT := "E:/Generated Images/Fumble/anpassung_2026-12-18/tisch/"
const IDLE := 0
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
	_cam().set_tilt_locked(false)
	game.call("_zoom_to_mode", mode)
	await create_timer(CameraRig.ZOOM_DURATION + 0.4).timeout
	_straight()

func _cam() -> CameraRig:
	return game.get("camera_rig") as CameraRig

## Ohne Maus-Rundschauen: der Blick der Station.
func _straight() -> void:
	var cam := _cam()
	cam.set_tilt_locked(true)
	cam.global_transform = Transform3D(cam.anchor_basis, cam.anchor_origin)

func _rig(ids: Array, patches: Array = []) -> void:
	var rig := _run().rig
	rig.owned.clear()
	for id in ids:
		rig.add(String(id))
	for spec: Array in patches:
		rig.install(Patch.make(String(spec[0]), int(spec[1]) if spec.size() > 1 else LEG))
	_run().expansions_changed.emit()
	game.call("_sync_expansion_field", true)

func _world(ts: TableScreen, r: Rect2) -> String:
	var a := ts.pixel_to_world(r.position)
	var b := ts.pixel_to_world(r.end)
	return "px %s  world x %.2f..%.2f z %.2f..%.2f" % [r, minf(a.x, b.x), maxf(a.x, b.x), minf(a.z, b.z), maxf(a.z, b.z)]

func _geo() -> void:
	var ts := game.get("table_screen") as TableScreen
	print("PROBE ppw %.3f" % ts.pixels_per_world())
	print("PROBE score   ", _world(ts, ts.score_rect))
	print("PROBE goalbar ", _world(ts, Rect2(ts.goal_bar.position, ts.goal_bar.size)))
	print("PROBE pit     ", _world(ts, Rect2(ts.pit_window.position, ts.pit_window.size)))
	print("PROBE cluster ", _world(ts, ts.cluster_rect))
	print("PROBE card    ", _world(ts, ts.combo_card_rect()))
	for r in ts.expansion_rects:
		print("PROBE field   ", _world(ts, r))
	print("PROBE bets    ", _world(ts, Rect2(ts.side_bet_window.position, ts.side_bet_window.size)))
	print("PROBE hub     ", _world(ts, Rect2(ts.hub.position, ts.hub.size)))
	print("PROBE treas   ", _world(ts, Rect2(ts.treasure_window.position, ts.treasure_window.size)))
	var row := game.get("charm_row") as Node3D
	print("PROBE charmrow ", row.global_position, " front ", row.to_global(Vector3(CharmRowView.front_edge_x(), 0, 0)))

func _play() -> void:
	await create_timer(2.5).timeout
	game.call("_on_title_new_game")
	await _until(func() -> bool: return not (game.get("title_view") as Control).visible)
	await create_timer(2.0).timeout
	_geo()
	await _zoom(CameraRig.Mode.PIT)
	await _shot("grube_leer")
	_rig([Expansion.PROGNOSE, Expansion.SHADER],
		[[Patch.MODEL_SIZE], [Patch.LEARNING_RATE, 1], [Patch.REWARD, 2], [Patch.TRAINING_DATA, 3], [Patch.OVERSHOOT, 0],
		[Patch.SATURATION, 2], [Patch.PRIMER, 4], [Patch.COLOR_DEPTH, 0], [Patch.CONTRAST, 1], [Patch.RELIEF, 3]])
	await create_timer(1.0).timeout
	await _shot("grube_zwei_voll")
	_cam().set_tilt_locked(false)
	_cam().zoom_out()
	await create_timer(CameraRig.ZOOM_DURATION + 0.4).timeout
	_straight()
	await _shot("uebersicht")
	if OS.get_cmdline_user_args().has("geo"):
		quit()
		return
	# Der Hub mit leerem Topf, dann gefüllt.
	await _zoom(CameraRig.Mode.HUB)
	await _shot("hub_topf_leer")
	var run := _run()
	run.pay_overcharge(0, run.cumulative_threshold(3))
	game.call("_pot_hard")
	await _frames(4)
	await _shot("hub_topf_voll")
	# Grube: Würfel liegen (ohne Prognose, die vor dem Wurf eine Ansage will).
	_rig([Expansion.ROLLBACK, Expansion.SHADER],
		[[Patch.SATURATION, 2], [Patch.PRIMER, 4], [Patch.COLOR_DEPTH, 0], [Patch.CONTRAST, 1], [Patch.RELIEF, 3]])
	await _zoom(CameraRig.Mode.PIT)
	game.call("_on_throw_button_pressed")
	await _until(func() -> bool: return int(game.get("phase")) == IDLE and bool(game.get("has_rolled_current_hand")))
	await create_timer(0.8).timeout
	_straight()
	await _shot("grube_wuerfel")
	# Nehmen: Zählung samt Expansion-Schritt, dann der Heimweg in Bildern.
	game.call("_auto_select_best_combo")
	game.call("_on_take_button_pressed")
	for k in 40:
		await create_timer(0.25).timeout
		if k % 4 == 1:
			await _shot("wertung_%02d" % k)
		if not (game.get("_dice_flying") as Dictionary).is_empty():
			break
	for k in 8:
		await _shot("heimweg_%d" % k)
		await create_timer(0.08).timeout
	await create_timer(1.0).timeout
	await _shot("heimweg_daheim")
	print("PROBE fertig, %d Bilder" % shots)
	quit()
