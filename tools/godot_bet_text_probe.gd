extends SceneTree
## Sichtprobe der Nebenwetten (2026-12-01): das echte Fenster in der Übersicht, einmal als
## Angebot und einmal mit gesetzter erster Wette. Mißt die Schrift in Bild-px. Aufruf:
##   Godot --path . --resolution 1280x720 --position 4000,2400 --quit-after 2400 \
##     --script tools/godot_bet_text_probe.gd
## Bilder: E:/Generated Images/Fumble/wetten_lesbar_2026-12-01/

const OUT := "E:/Generated Images/Fumble/wetten_lesbar_2026-12-01/"

var game: Node
var started := false
var step := 0
var wait := 0

func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	game = (load("res://scenes/scene_root.tscn") as PackedScene).instantiate()
	root.add_child(game)
	current_scene = game

func _screen_rect(screen: TableScreen, rect: Rect2) -> Rect2:
	var view := root.get_camera_3d()
	var out := Rect2()
	var first := true
	for corner: Vector2 in [rect.position, rect.position + Vector2(rect.size.x, 0), rect.end,
			rect.position + Vector2(0, rect.size.y)]:
		var p := view.unproject_position(screen.pixel_to_world(corner))
		out = Rect2(p, Vector2.ZERO) if first else out.expand(p)
		first = false
	return out

func _shot(name: String, screen: TableScreen, rect: Rect2) -> void:
	var image := root.get_texture().get_image()
	image.save_png(OUT + name + ".png")
	var ratio := Vector2(image.get_size()) / root.get_visible_rect().size
	var on_screen := _screen_rect(screen, rect).grow(10.0)
	var area := Rect2i(Rect2(on_screen.position * ratio, on_screen.size * ratio)).intersection(
		Rect2i(Vector2i.ZERO, image.get_size()))
	var crop := image.get_region(area)
	crop.resize(crop.get_width() * 3, crop.get_height() * 3, Image.INTERPOLATE_NEAREST)
	crop.save_png(OUT + name + "_x3.png")
	var scale := on_screen.size.y * ratio.y / (rect.size.y + 20.0)
	var window: SideBetPanel = screen.side_bet_window
	for i in window.offers.size():
		if window._seat_offers[i].visible:
			print("  %s: „%s“ %.1f px · Einsatz „%s“ %.1f px · Gewinn „%s“ %.1f px" % [name,
				window.offers[i].goal_text(),
				window._seat_goals[i].get_theme_font_size("normal_font_size") * scale,
				window._seat_stakes[i].text, window._seat_stakes[i].get_theme_font_size("font_size") * scale,
				window._seat_prizes[i].text, window._seat_prizes[i].get_theme_font_size("font_size") * scale])
		else:
			print("  %s: Melder „%s“" % [name, window.meter_line(i)])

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
	if wait < 90:
		return false
	wait = 0
	var screen: TableScreen = game.get("table_screen")
	var window: SideBetPanel = screen.side_bet_window
	var rect := Rect2(window.position, window.size)
	match step:
		0:
			(game.get("run") as GameRun).add_money(20)
		1:
			_shot("3_neu_angebot", screen, rect)
			for i in window.offers.size():
				if (game.get("run") as GameRun).can_place_side_bet(window.offers[i]):
					window._on_bet_pressed(i)
					break
		2:
			_shot("4_neu_gesetzt", screen, rect)
			return true
	step += 1
	return false
