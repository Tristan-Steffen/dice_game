extends SceneTree
## Sichtprobe des DATENBLATTS: der Zeiger über Maschine und Kachel des Expansion-Felds, das Blatt auf dem
## Grubenboden unter der Würfelreihe; dazu Platzwahl, Übersicht, Boss-Wahl und Patch-Feld der Theke. Aufruf:
##   Godot --path . --resolution 1280x720 --position 4000,2400 --quit-after 9000 \
##     --script tools/godot_expansion_sheet_probe.gd
## Bilder: E:/Generated Images/Fumble/datenblatt_2026-12-18/

const OUT := "E:/Generated Images/Fumble/datenblatt_2026-12-18/"
const IDLE := 0
const PAYOUT := 4
const SHOP := 5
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

func _rig(ids: Array, patches: Array = []) -> void:
	var rig := _run().rig
	rig.owned.clear()
	for id in ids:
		rig.add(String(id))
	for spec: Array in patches:
		rig.install(Patch.make(String(spec[0]), int(spec[1]) if spec.size() > 1 else LEG))
	_run().expansions_changed.emit()
	game.call("_sync_expansion_field", true)

func _hover(place: int, slot: int) -> void:
	var field := game.get("expansion_field") as ExpansionFieldBody
	var at := field.slot_world(place, slot)
	if slot < 0:
		at = field.place_world(place) + Vector3(0.0, PatchTileBody.HEIGHT, 0.0)
	_move(root.get_viewport().get_camera_3d().unproject_position(at))
	await create_timer(0.3).timeout
	print("PROBE hover %d:%d schluessel '%s'" % [place, slot, game.get("_sheet_key")])

## Das Fenster liegt außerhalb des Bildschirms: der Zeiger des Blatts kommt über probe_pointer.
func _move(pos: Vector2) -> void:
	game.set("probe_pointer", pos)

func _away() -> void:
	game.set("probe_pointer", Vector2(640, 715))
	await create_timer(0.3).timeout

func _play() -> void:
	await create_timer(2.5).timeout
	game.call("_on_title_new_game")
	await _until(func() -> bool: return not (game.get("title_view") as Control).visible)
	await create_timer(2.0).timeout
	(game.get("camera_rig") as CameraRig).set_tilt_locked(true)
	await _boss_choice()
	_rig([Expansion.PROGNOSE, Expansion.SHADER],
		[[Patch.MODEL_SIZE, 1], [Patch.MODEL_SIZE, 1], [Patch.LEARNING_RATE, 3], [Patch.REWARD, 2], [Patch.ENSEMBLE],
		[Patch.SATURATION, 4], [Patch.PRIMER, 0], [Patch.CONTRAST, 2], [Patch.RELIEF, 3]])
	var draft: Array[String] = [DiceScoring.TWO_KIND, DiceScoring.TWO_PAIR, DiceScoring.THREE_KIND]
	game.set("_call_draft", draft)
	_run().announce(draft)
	await _zoom(CameraRig.Mode.PIT)
	await _away()
	await _shot("grube_ohne_wurf")
	await _hover(0, -1)
	await _shot("leer_grube_maschine")
	game.call("_on_throw_button_pressed")
	await _until(func() -> bool: return bool(game.get("has_rolled_current_hand")))
	await create_timer(1.2).timeout
	await _away()
	await _shot("wurf_ohne_hover")
	await _hover(0, -1)
	await _shot("blatt_maschine")
	await _hover(0, 0)
	await _shot("blatt_kachel0")
	await _hover(1, 3)
	await _shot("blatt_kachel_rechts")
	await _away()
	await _shot("zurueck_knoepfe")
	_rig([Expansion.ROLLBACK], [[Patch.UNDO], [Patch.CRASHDUMP, 2], [Patch.DIFF, 3]])
	await _hover(1, -1)
	await _shot("blatt_leerer_platz")
	(game.get("camera_rig") as CameraRig).zoom_out()
	await create_timer(CameraRig.ZOOM_DURATION + 0.4).timeout
	await _hover(0, 1)
	await _shot("uebersicht_hover")
	await _zoom(CameraRig.Mode.PIT)
	_rig([Expansion.PROGNOSE, Expansion.SHADER],
		[[Patch.MODEL_SIZE, 1], [Patch.MODEL_SIZE, 1], [Patch.LEARNING_RATE, 3], [Patch.REWARD, 2], [Patch.OVERSHOOT, 0],
		[Patch.SATURATION, 4], [Patch.PRIMER, 0], [Patch.CONTRAST, 2], [Patch.RELIEF, 3], [Patch.COLOR_DEPTH, 1]])
	await _away()
	await _shot("volle_maschinen")
	game.call("_pick_patch_slot", Expansion.PROGNOSE)
	await create_timer(CameraRig.ZOOM_DURATION + 0.5).timeout
	await _hover(0, 2)
	await _shot("platzwahl")
	var pick: Dictionary = game.get("_slot_pick")
	if not pick.is_empty():
		pick["result"] = -1
	await create_timer(0.4).timeout
	_rig([Expansion.RECURSION, Expansion.BOOTLOADER],
		[[Patch.BRANCHING, 2], [Patch.TAIL_CALL, 3], [Patch.BRANCHING, 1], [Patch.STACK_DEPTH, 4], [Patch.LOOP_COUNTER],
		[Patch.QUICKSTART, 1], [Patch.CLOCK_RATE, 2], [Patch.DRIVER, 3], [Patch.SIGNATURE, 4], [Patch.STANDBY, 0]])
	await _away()
	await _shot("lange_namen")
	await _hover(0, 2)
	await _shot("blatt_rekursion_gestapelt")
	_rig([Expansion.ROLLBACK, Expansion.OVERFLOW], [[Patch.VERSIONING, 2], [Patch.UNDO], [Patch.ADDRESS_SPACE, 3],
		[Patch.UNDERFLOW, 2], [Patch.WRAPAROUND]])
	_run().money = -35
	await _hover(1, -1)
	await _shot("blatt_overflow_schulden")
	await _hover(0, -1)
	await _shot("blatt_rollback")
	await _shop()
	print("PROBE fertig, %d Bilder" % shots)
	quit()

func _boss_choice() -> void:
	var run := _run()
	_rig([])
	run.bosses_beaten = 1
	run.expansion_offers.assign([Expansion.ROLLBACK, Expansion.PROGNOSE, Expansion.HOT_SWAP])
	game.set("phase", PAYOUT)
	game.call("_boss_choice_hold")
	await create_timer(CameraRig.ZOOM_DURATION + 1.8).timeout
	await _hover(0, -1)
	await _shot("boss_wahl")
	var view := game.get("rig_choice_view") as ExpansionChoiceView
	view.pick(1)
	view.confirm()
	await create_timer(0.55).timeout
	await _shot("boss_wahl_flug")
	await _until(func() -> bool: return not bool(game.call("_rig_choice_open")))
	await create_timer(0.5).timeout
	await _shot("boss_wahl_gelandet")
	game.set("phase", IDLE)

func _shop() -> void:
	var run := _run()
	run.money = 300
	_rig([Expansion.ROLLBACK, Expansion.OVERFLOW])
	await _zoom(CameraRig.Mode.SHOP)
	game.set("phase", SHOP)
	var shop := game.get("charm_shop") as ShopController
	shop.open()
	await create_timer(1.0).timeout
	shop.spread.patches.clear()
	shop.spread.patch_prices.clear()
	shop.spread.patch_sold = false
	var p := Patch.make(Patch.VERSIONING, 3)
	shop.spread.patches.append(p)
	shop.spread.patch_prices.append(ShopStock.patch_price(run, p))
	shop.set("_vitrine_grade", ShopController.GRADE_RISE)
	shop.call("_show")
	await create_timer(1.5).timeout
	await _shot("theke_patch_feld")
	var image := root.get_texture().get_image()
	var part := image.get_region(Rect2i(760, 150, 200, 200))
	part.resize(800, 800, Image.INTERPOLATE_LANCZOS)
	part.save_png(OUT + "theke_patch_feld_nah.png")
