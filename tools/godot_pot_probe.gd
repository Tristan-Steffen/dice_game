extends SceneTree
## Sichtprobe des TOPFS am echten Tisch (Grubenkamera): leerer Topf, gemischter Haufen mit etwa 15 und
## 60 Kristallen samt Münze, eine gemischte Einzahlung, ein Fumble, die Karte, NEHMEN, die Auskunft auf
## dem Glas mit liegenden Würfeln und den Knöpfen, ein voller Topf, Hub und Zielbalken. Aufruf:
##   Godot --path . --resolution 1280x720 --position 4000,2400 --quit-after 9000 \
##     --script tools/godot_pot_probe.gd
## Bilder: E:/Generated Images/Fumble/topf_mix_2026-12-18/

const OUT := "E:/Generated Images/Fumble/topf_mix_2026-12-18/"

var game: Node
var run: GameRun
var pot: PotFloorBody
var shots := 0

func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	game = (load("res://scenes/scene_root.tscn") as PackedScene).instantiate()
	root.add_child(game)
	current_scene = game
	_play.call_deferred()

func _frames(n: int) -> void:
	for i in n:
		await process_frame

func _wait(sec: float) -> void:
	await create_timer(sec).timeout

func _shot(name: String) -> void:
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
	await _wait(CameraRig.ZOOM_DURATION + 0.4)

func _fill(money: int, energy: int, goods: int, coins: int) -> void:
	run.pot.crystals = {Pot.WARE_MONEY: money, Pot.WARE_ENERGY: energy, Pot.WARE_GOODS: goods}
	run.pot.coins = coins
	game.call("_pot_hard")

func _readout() -> void:
	var view := game.get("pot_readout") as PotReadoutView
	print("PROBE auskunft sichtbar=%s rect=%s schrift=%d texte=%s" % [view.visible,
		Rect2(view.position, view.size), view.font_px(), view.texts()])

func _play() -> void:
	await _wait(2.5)
	game.call("_on_title_new_game")
	await _until(func() -> bool: return not (game.get("title_view") as Control).visible)
	await _wait(2.0)
	run = game.get("run")
	pot = game.find_child("PotFloor", true, false)
	(game.get("camera_rig") as CameraRig).set_tilt_locked(true)
	game.set("probe_pointer", Vector2(640, 715))
	await _zoom(CameraRig.Mode.PIT)
	_fill(0, 0, 0, 0)
	await _frames(30)
	_readout()
	_shot("leer")
	_fill(8, 4, 3, 1)
	await _frames(30)
	_readout()
	_shot("haufen_15_muenze")
	_fill(30, 17, 12, 1)
	await _frames(30)
	_readout()
	_shot("haufen_60_muenze")
	await _zoom(CameraRig.Mode.HUB)
	await _wait(0.6)
	_shot("hub_ohne_wurf")
	await _zoom(CameraRig.Mode.PIT)
	# Eine gemischte Einzahlung fällt.
	var receipt := run.pot.deposit(4, 1.5)
	print("PROBE einzahlung ", receipt)
	game.call("_play_pot_deposits", [receipt] as Array[Dictionary])
	await _wait(0.4)
	_shot("einzahlung_faellt")
	await _wait(1.4)
	_shot("einzahlung_liegt")
	var lost := run.pot.shatter(0.5)
	game.call("_play_pot_fumble", {"pot_lost": lost})
	await _wait(0.3)
	_shot("fumble")
	await _wait(1.6)
	_readout()
	_shot("fumble_ende_muenze_bleibt")
	# Die Karte.
	_fill(38, 9, 13, 2)
	run.pot.keeps = 1
	run.pot_decision_pending = true
	game.call("_open_pot_decision")
	await _frames(40)
	_shot("karte")
	(game.get("pot_decision_view") as PotDecisionView).close()
	game.call("_book_pot_take")
	await _wait(1.3)
	_shot("nehmen_stuecke")
	await _wait(2.0)
	_shot("nehmen_rest")
	run.pending_parts.clear()
	# Würfel liegen, die Knöpfe stehen: die Auskunft bleibt frei.
	_fill(26, 11, 7, 1)
	run.pot.keeps = 2
	game.call("_on_throw_button_pressed")
	await _until(func() -> bool: return bool(game.get("has_rolled_current_hand")))
	await _wait(1.5)
	_readout()
	_shot("auskunft_wuerfel_knoepfe")
	# Spät im Lauf: ein voller Topf bei ×3.
	_fill(1460, 520, 210, 9)
	run.pot.keeps = 4
	await _frames(40)
	_readout()
	_shot("voller_topf")
	await _zoom(CameraRig.Mode.HUB)
	await _wait(0.6)
	_shot("hub_mit_wurf")
	await _zoom(CameraRig.Mode.OVERVIEW)
	await _wait(0.6)
	_shot("uebersicht")
	quit()
