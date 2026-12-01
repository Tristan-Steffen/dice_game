extends SceneTree
## Sichtprobe der WETT-CHIPS (2026-12-01): das echte Spiel mit einer gesetzten Geld-Wette;
## in den Kamm eines zweiten Plots stellt die Probe zum Vergleich den größten Einsatz
## (acht Chips, $24). Aufruf:
##   Godot --path . --resolution 1280x720 --position 4000,2400 --quit-after 3000 \
##     --script tools/godot_bet_chip_probe.gd
## Bilder: E:/Generated Images/Fumble/wetten_chip_2026-12-01/kamm/

const OUT := "E:/Generated Images/Fumble/wetten_chip_2026-12-01/kamm/"

var game: Node
var cam: Camera3D
var started := false
var step := 0
var wait := 0

func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	game = (load("res://scenes/scene_root.tscn") as PackedScene).instantiate()
	root.add_child(game)
	current_scene = game
	cam = Camera3D.new()
	cam.near = 0.5
	cam.far = 2000.0
	cam.fov = 40.0
	root.add_child(cam)

func _mid() -> Vector3:
	var screen: TableScreen = game.get("table_screen")
	var window: SideBetPanel = screen.side_bet_window
	var at := screen.pixel_to_world(window.position + window.size * 0.5)
	at.y = 0.0
	return at

func _shot(name: String) -> void:
	root.get_texture().get_image().save_png(OUT + name + ".png")
	var screen: TableScreen = game.get("table_screen")
	var window: SideBetPanel = screen.side_bet_window
	var bank: Rect2 = game.get("_energy_bank_px")
	print("%s: Tresen x %.1f–%.1f, Grube endet %.1f, Tray ab %.1f, Bank bis %.1f von %d" % [name,
		window.position.x, window.position.x + window.size.x,
		screen.pit_window.position.x + screen.pit_window.size.x, screen.treasure_window.position.x,
		bank.end.x, TableScreen.RESOLUTION.x])

func _process(_delta: float) -> bool:
	var ms := Time.get_ticks_msec()
	if not started:
		if ms > 2500:
			started = true
			game.call("_on_title_new_game")
		return false
	if ms < 12000:
		return false
	wait += 1
	if wait < 120:
		return false
	wait = 0
	var window: SideBetPanel = (game.get("table_screen") as TableScreen).side_bet_window
	var run := game.get("run") as GameRun
	match step:
		0:
			run.add_money(30)
		1:
			_shot("1_uebersicht")
			var placed := -1
			for i in window.offers.size():
				if window.offers[i].stake_kind == SideBet.Stake.MONEY and run.can_place_side_bet(window.offers[i]):
					placed = i
					window._on_bet_pressed(i)
					break
			var other := (placed + 1) % 3
			game.call("_hold_bet_stake", other, game.call("_throw_chip_bodies", ChipStackView.split_greedy(24)))
			var forward := Vector3(0.2588, -0.9659, 0.0)
			var at := _mid() + Vector3(0.0, 0.0, -1.4)
			cam.look_at_from_position(at - forward * 23.0, at, Vector3(1, 0, 0))
			cam.current = true
		2:
			_shot("2_station")
			var low := Vector3(0.5, -0.866, 0.0)
			var top := _mid() + Vector3(1.2, 0.0, -3.6)
			cam.look_at_from_position(top - low * 12.5, top, Vector3(1, 0, 0))
		3:
			_shot("3_nah")
			return true
	step += 1
	return false
