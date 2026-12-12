extends SceneTree
## Draufsicht des ganzen Tisches (orthografisch) samt Eichung Display-Pixel -> Bildpixel,
## um freien Platz auf dem Deck zu finden. Aufruf:
##   Godot --path . --resolution 1280x720 --position 4000,2400 --quit-after 900 \
##     --script tools/godot_deck_space_probe.gd

const OUT := "E:/Generated Images/Fumble/runden_pfad_mock_2026-12-11/"

var game: Node
var frames := 0
var eye: Camera3D

func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	game = (load("res://scenes/scene_root.tscn") as PackedScene).instantiate()
	root.add_child(game)
	current_scene = game

func _process(_delta: float) -> bool:
	frames += 1
	if frames == 240:
		var screen: TableScreen = game.get("table_screen")
		var low := screen.pixel_to_world(Vector2.ZERO)
		var high := screen.pixel_to_world(Vector2(TableScreen.RESOLUTION))
		var center := (low + high) * 0.5
		eye = Camera3D.new()
		eye.projection = Camera3D.PROJECTION_ORTHOGONAL
		eye.size = 88.0
		eye.far = 400.0
		root.add_child(eye)
		eye.look_at_from_position(center + Vector3.UP * 120.0, center, Vector3(1, 0, 0))
		eye.make_current()
		print("EICHUNG welt ", low, " ", high, " aufloesung ", TableScreen.RESOLUTION)
	if frames == 260:
		var screen: TableScreen = game.get("table_screen")
		for px: Vector2 in [Vector2.ZERO, Vector2(TableScreen.RESOLUTION), Vector2(1000, 1000), Vector2(4000, 2000)]:
			print("EICHUNG display ", px, " -> bild ", eye.unproject_position(screen.pixel_to_world(px)))
		root.get_texture().get_image().save_png(OUT + "deck_draufsicht.png")
		return true
	return false
