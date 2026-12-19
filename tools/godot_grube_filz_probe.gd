extends SceneTree
## Sichtprobe der FILZ-GRUBE am echten Tisch: Kehle, Schale unter dem Glas, Zählleiste. Leer, 15 und
## 60 Kristalle, voll, Übersicht. Aufruf:
##   Godot --path . --resolution 1280x720 --position 4000,2400 --quit-after 12000 \
##     --script tools/godot_grube_filz_probe.gd
## Bilder: E:/Generated Images/Fumble/grube_physik_2026-12-19/

const OUT := "E:/Generated Images/Fumble/grube_physik_2026-12-19/"

var game: Node
var run: GameRun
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

func _fill(money: int, energy: int, goods: int, keeps := 0) -> void:
	run.pot.crystals = {Pot.TIER_PLAIN: money, Pot.TIER_RARE: energy, Pot.TIER_JACKPOT: goods}
	run.pot.keeps = keeps
	game.call("_pot_hard")

func _play() -> void:
	await _wait(2.5)
	game.call("_on_title_new_game")
	await _until(func() -> bool: return not (game.get("title_view") as Control).visible)
	await _wait(2.0)
	run = game.get("run")
	(game.get("camera_rig") as CameraRig).set_tilt_locked(true)
	game.set("probe_pointer", Vector2(640, 715))
	await _zoom(CameraRig.Mode.PIT)
	_fill(0, 0, 0)
	await _frames(30)
	_shot("leer")
	_fill(5, 6, 2)
	await _frames(30)
	_shot("haufen_13_hart")
	var receipt := run.pot.deposit(4, 1.5)
	game.call("_play_pot_deposits", [receipt] as Array[Dictionary])
	await _wait(0.5)
	_shot("einzahlung_rollt")
	await _wait(0.7)
	_shot("einzahlung_faellt")
	await _wait(4.0)
	_shot("einzahlung_liegt")
	var big := run.pot.deposit(14, 3.0)
	game.call("_play_pot_deposits", [big] as Array[Dictionary])
	await _wait(2.0)
	_shot("grosse_einzahlung_faellt")
	await _wait(7.0)
	_shot("grosse_einzahlung_liegt")
	var lost := run.pot.shatter(0.5)
	game.call("_play_pot_fumble", {"pot_lost": lost})
	await _wait(0.45)
	_shot("fumble_abfluss")
	await _wait(3.0)
	_shot("nach_fumble")
	_fill(400, 300, 250, 4)
	await _frames(30)
	_shot("voll_hart")
	var more := run.pot.deposit(3, 1.0)
	game.call("_play_pot_deposits", [more] as Array[Dictionary])
	await _wait(5.0)
	_shot("voll_nach_einzahlung")
	_fill(26, 11, 7, 2)
	game.call("_on_throw_button_pressed")
	await _until(func() -> bool: return bool(game.get("has_rolled_current_hand")))
	await _wait(1.5)
	_shot("wuerfel_liegen")
	(game.get("camera_rig") as CameraRig).zoom_out()
	await _wait(CameraRig.ZOOM_DURATION + 0.6)
	_shot("uebersicht")
	quit()
