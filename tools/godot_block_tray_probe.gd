extends SceneTree
## Sichtprobe der BLOCK-SCHALEN (S2 · REITER): Schale 2 wird gegriffen, fährt über Reihe 4,
## wird losgelassen und tauscht. Aufruf:
##   Godot --path . --resolution 1280x720 --position 4000,2400 --quit-after 1500 \
##     --script tools/godot_block_tray_probe.gd
## Bilder: E:/Generated Images/Fumble/vorrat_block_schalen_2026-12-05/spiel/

const OUT := "E:/Generated Images/Fumble/vorrat_block_schalen_2026-12-05/spiel/"

var game: Node
var started := false
var calm := 0
var step := 0
var wait := 0
var before: Array = []
var t0 := 0
var shot_at := 0

func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	game = (load("res://scenes/scene_root.tscn") as PackedScene).instantiate()
	root.add_child(game)
	current_scene = game

func _shot(name: String) -> void:
	root.get_texture().get_image().save_png(OUT + name + ".png")

func _sled() -> PoolFeederSled:
	return game.get("pool_feeder_sled") as PoolFeederSled

func _tray() -> DiceTrayView:
	return game.get("pool_tray_view") as DiceTrayView

func _process(_delta: float) -> bool:
	if not started:
		if Time.get_ticks_msec() > 2500:
			started = true
			game.call("_on_title_new_game")
		return false
	if (game.get("title_view") as Control).visible:
		calm = 0
		return false
	calm += 1
	if calm < 120:
		return false
	wait += 1
	match step:
		0:
			step = 1
			wait = 0
			game.call("_zoom_to_mode", CameraRig.Mode.POOL)
		1:
			if wait > 90:
				_shot("01_vorrat")
				game.set("block_drag_row", 1)
				game.set("block_drag_over", 1)
				step = 2
				wait = 0
		2:
			if wait == 6:
				_shot("02_greift")
			if wait > 20:
				game.set("block_drag_over", 3)
				step = 3
				wait = 0
		3:
			if wait == 5:
				_shot("03_faehrt")
			if wait > 30:
				print("PROBE getragen ", _sled().row_pose(1), " wuerfel ", _tray().slot_lift[6], " / ", _tray().slot_slide[6],
					" gehalten ", _sled().held(6))
				_shot("04_ueber_reihe4")
				var run := game.get("run") as GameRun
				before = run.owned_pool.slice(6, 12)
				game.call("_end_block_drag")
				print("PROBE tausch ", game.call("_swap_block_rows", 1, 3), " laeuft ", _sled().swapping())
				step = 4
				wait = 0
				t0 = Time.get_ticks_msec()
		4:
			var ms := Time.get_ticks_msec() - t0
			var marks := [[110, "05_tausch_hoch"], [330, "06_tausch_quer"], [560, "07_tausch_sinkt"]]
			if shot_at < marks.size() and ms >= int(marks[shot_at][0]):
				print("PROBE bild ", marks[shot_at][1], " bei ", ms, " ms ", _sled().row_pose(1), _sled().row_pose(3))
				_shot(marks[shot_at][1])
				shot_at += 1
			if wait > 60:
				var run := game.get("run") as GameRun
				print("PROBE fertig ", not _sled().rows_moved(), " block2 jetzt in reihe4 ",
					run.owned_pool.slice(18, 24) == before, " wuerfel ", _tray().slot_lift[18], " / ", _tray().slot_slide[18])
				_shot("08_getauscht")
				return true
	return false
