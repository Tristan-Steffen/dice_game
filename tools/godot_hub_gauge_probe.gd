extends SceneTree
## Sichtprobe der Hub-Startseite: Ansicht RUNDE (Hitze-Anzeige, Runden-Leiter) bei Hitze
## 2 und 5 und die Ansicht WERTE. Aufruf:
##   Godot --path . --fixed-fps 60 --resolution 1280x720 --position 4000,2400 --quit-after 900 \
##     --script tools/godot_hub_gauge_probe.gd
## Bilder: E:/Generated Images/Fumble/hub_hitze_anzeige_2026-11-28/

const OUT := "E:/Generated Images/Fumble/hub_hitze_anzeige_2026-11-28/"

var game: Node
var frame := 0
var start := -1

func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	game = (load("res://scenes/scene_root.tscn") as PackedScene).instantiate()
	root.add_child(game)
	current_scene = game

func _rig() -> CameraRig:
	return game.get("camera_rig")

func _shot(file: String) -> void:
	root.get_texture().get_image().save_png(OUT + file + ".png")
	print("SHOT ", file)

func _process(_delta: float) -> bool:
	frame += 1
	if frame == 30:
		game.call("_on_title_new_game")
	if start < 0:
		if frame > 120 and not _rig().is_animating:
			start = frame
		return frame > 850
	var t := frame - start
	var run: GameRun = game.get("run")
	var hub: HubView = game.get("table_screen").hub
	match t:
		10:
			# Zwei Runden im Zeitraffer, damit die Leiter Geschichte trägt.
			for i in 2:
				run.take_route(2 if i == 0 else 1)
				run.round_points = 300 + i * 120
				run.advance_round()
			run.round_points = 200
			game.call("_refresh_hub_info")
			_rig().zoom_to(CameraRig.Mode.HUB)
		200:
			print("Hitze %d, Rahmen %d, Inhalt %s gegen Hub %s" % [run.heat, run.max_overcharge_stages(),
				hub.content_root.size, hub.size])
			_shot("runde_hitze2")
			run.heat = 5
		290:
			_shot("runde_hitze5")
			hub.set_stage_view(HubView.VIEW_VALUES)
		320:
			_shot("werte")
			return true
	return false
