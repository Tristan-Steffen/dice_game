extends SceneTree
## Sichtprobe: Klick auf einen Vorrats-Würfel vom HUB aus (Kamera fährt an die Werkstatt,
## der Block blüht auf), dann Block-Wechsel an der Werkstatt (zuklappen, heimfliegen).
## Aufruf:
##   Godot --path . --resolution 1280x720 --position 4000,2400 --quit-after 3000 \
##     --script tools/godot_bench_switch_probe.gd

const OUT := "E:/Generated Images/Fumble/bank_wechsel_2026-12-09/"

var game: Node
var started := false
var step := 0
var wait := 0

func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	game = (load("res://scenes/scene_root.tscn") as PackedScene).instantiate()
	root.add_child(game)
	current_scene = game

func _cam() -> CameraRig:
	return game.get("camera_rig")

func _shot(name: String) -> void:
	root.get_texture().get_image().save_png(OUT + name + ".png")
	var blooms: Dictionary = game.get("_bench_blooms")
	var homing: Dictionary = game.get("_bench_homing")
	print("BILD %s: modus %d bank %d heim %d" % [name, _cam().mode, blooms.size(), homing.size()])

## Klick auf Pool-Sitz seat über den echten Eingabeweg.
func _click_seat(seat: int) -> void:
	var tray: DiceTrayView = game.get("pool_tray_view")
	var cam := root.get_viewport().get_camera_3d()
	var at := cam.unproject_position(tray.slot_bodies[seat].global_position)
	at *= Vector2(DisplayServer.window_get_size()) / root.get_visible_rect().size
	Input.warp_mouse(at)
	for pressed: bool in [true, false]:
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.pressed = pressed
		ev.position = at
		ev.global_position = at
		Input.parse_input_event(ev)
	print("KLICK sitz %d bei %s" % [seat, at])

func _process(_delta: float) -> bool:
	var ms := Time.get_ticks_msec()
	if not started:
		if ms > 2500:
			started = true
			game.call("_on_title_new_game")
		return false
	if ms < 12500:
		return false
	wait += 1
	match step:
		0:
			game.call("_zoom_to_mode", CameraRig.Mode.HUB, true)
			step = 1
			wait = 0
		1:
			if wait > 90 and not _cam().is_animating:
				_shot("0_hub")
				_click_seat(8)
				step = 2
				wait = 0
		2:
			if wait in [8, 20, 40]:
				_shot("1_hub_klick_%02d" % wait)
			if wait > 40 and not _cam().is_animating and wait > 120:
				_shot("2_werkstatt_offen")
				game.call("_go_to_bench_block", 2)
				step = 3
				wait = 0
		3:
			if wait in [6, 14, 22, 30, 40]:
				_shot("3_wechsel_%02d" % wait)
			if wait > 100:
				_shot("4_wechsel_fertig")
				return true
	return false
