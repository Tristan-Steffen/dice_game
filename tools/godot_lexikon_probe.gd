extends SceneTree
## Sichtprobe des LEXIKON-Bands im echten Spiel, bedient mit echten Mausereignissen. Aufruf:
##   Godot --path . --resolution 1280x720 --position 4000,2400 --quit-after 2400 --script tools/godot_lexikon_probe.gd
## Mit "-- griffe" nur die Bedienung. Bilder: E:/Generated Images/Fumble/lexikon_band/

const OUT := "E:/Generated Images/Fumble/lexikon_band/"

var game: Node
var rig: CameraRig
var pit: LexikonPitView

func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	game = (load("res://scenes/scene_root.tscn") as PackedScene).instantiate()
	root.add_child(game)
	current_scene = game
	_run()

func _run() -> void:
	await _wait(2.0)
	game.call("_on_title_new_game")
	await _wait(6.0)
	rig = game.get("camera_rig")
	pit = game.get("lexikon_pit")
	rig.zoom_out()
	await _wait(1.0)
	await _shot("1_uebersicht")
	rig.zoom_to(CameraRig.Mode.SHOP)
	await _wait(1.0)
	_say("die Theke steht offen", game.call("_shop_holds_camera"))
	game.call("_zoom_to_mode", CameraRig.Mode.BANK)
	await _wait(1.2)
	_say("aus dem Laden ans Lexikon", rig.mode == CameraRig.Mode.BANK)
	_move(Vector2(800, 450))
	await _wait(0.6)
	await _shot("2_begriffe")
	var from := _screen_of(Vector2(9.0, 24.0))
	var to := _screen_of(Vector2(9.0, 8.0))
	_button(from, true)
	for i in 12:
		_move(from.lerp(to, (i + 1) / 12.0))
		await process_frame
	var dragged := pit.offset()
	_say("das Band folgt dem Zug (%.1f)" % dragged, dragged > 10.0)
	_button(to, false)
	await _wait(1.6)
	_say("Schwung trägt weiter (%.1f)" % pit.offset(), pit.offset() > dragged and not pit.moving())
	pit.go_to_chapter(Lexikon.CAT_CHARMS)
	await _wait(1.6)
	await _shot("3_charms")
	var seen := pit.wanted_bodies().filter(func(s: Dictionary) -> bool: return float(s["v"]) - pit.offset() > 5.0)
	var spec: Dictionary = seen[1]
	await _tap(_screen_of(Vector2(spec["u"], float(spec["v"]) - pit.offset())))
	await _wait(0.8)
	_say("der Klick öffnet das Fach", pit.open_id == spec["id"])
	await _shot("4_fach")
	pit.go_to(Lexikon.KRIT)
	await _wait(1.0)
	var link := _find_link()
	_say("im Text steht ein Verweis", link.x > 0.0)
	_move(_screen_of(link))
	await _wait(0.8)
	var before := pit.offset()
	var at := _screen_of(link)  # der Blick ist erst jetzt ruhig
	print("PROBE  Ziel %s %s, zurück gerechnet %s, dort %s" % [pit.band.pick(link)["id"], link,
		pit.band_point(rig.project_ray_origin(at), rig.project_ray_normal(at)), pit.band.pick(pit.band_point(rig.project_ray_origin(at), rig.project_ray_normal(at)))["id"]])
	_button(at, true)
	await process_frame
	_button(at, false)
	await _wait(1.3)
	_say("der Verweis springt (%.1f -> %.1f)" % [before, pit.offset()], absf(pit.offset() - before) > 5.0)
	await _shot("5_verweis")
	if not OS.get_cmdline_user_args().has("griffe"):
		await _chapters()
	_button(Vector2(800, 450), true, MOUSE_BUTTON_RIGHT)
	_button(Vector2(800, 450), false, MOUSE_BUTTON_RIGHT)
	await _wait(1.0)
	_say("der Rechtsklick führt an die Theke zurück", rig.mode == CameraRig.Mode.SHOP)
	_say("der Laden ist noch offen", game.call("_shop_holds_camera"))
	rig.zoom_out()
	await _wait(1.0)
	game.call("open_lexikon", Lexikon.MULT)
	await _wait(1.2)
	_button(Vector2(800, 450), true, MOUSE_BUTTON_RIGHT)
	_button(Vector2(800, 450), false, MOUSE_BUTTON_RIGHT)
	await _wait(1.0)
	_say("aus der Übersicht führt er in die Übersicht", rig.mode == CameraRig.Mode.OVERVIEW)
	quit()

func _chapters() -> void:
	for chapter: String in [Lexikon.CAT_ESSENZEN, Lexikon.CAT_MATERIALIEN, Lexikon.CAT_STEMPEL, Lexikon.CAT_MODULE, Lexikon.CAT_PAKETE, Lexikon.CAT_REGELN]:
		pit.go_to_chapter(chapter)
		await _wait(1.3)
		await _shot("6_" + chapter)
	pit.go_to(LexikonBand.FORMS_ID)
	await _wait(1.0)
	await _shot("7_formen")
	pit.go_to(Lexikon.GELD)
	await _wait(1.0)
	await _shot("7_geld")
	await _ride("kalt")
	await _ride("warm")

## Fährt ein Stück durch die Charms und mißt die Bilder.
func _ride(what: String) -> void:
	pit.seat({"offset": LexikonBand.chapter_start(pit.rows, Lexikon.CAT_CHARMS) + 60.0}, true)
	await _wait(0.5)
	var times: Array[float] = []
	for i in 90:
		pit.seat({"offset": pit.offset() + 0.8}, true)
		var tick := Time.get_ticks_usec()
		await process_frame
		times.append((Time.get_ticks_usec() - tick) / 1000.0)
	times.sort()
	print("PROBE  Fahrt %s: Mitte %.0f ms, 90 %% %.0f ms, schlimmstes %.0f ms" % [what, times[45], times[81], times[-1]])

func _find_link() -> Vector2:
	var y := 0.3
	while y < pit.window_height():
		for i in 60:
			var at := Vector2(1.0 + i * 0.3, y)
			var hit := pit.band.pick(at)
			if hit["kind"] == "link" and Lexikon.entry(hit["id"])["category"] == Lexikon.CAT_ESSENZEN:
				return at + Vector2(0.1, 0.1)
		y += 0.25
	return Vector2(-1, -1)

func _screen_of(at: Vector2) -> Vector2:
	var rect := LexikonPitView.pit_rect()
	return rig.unproject_position(pit.to_global(Vector3(rect.end.x - at.y, -LexikonPitView.DEPTH, rect.position.y + at.x)))

func _tap(at: Vector2) -> void:
	_move(at)
	await _wait(0.5)  # der Blick folgt dem Zeiger ein Stück
	_button(at, true)
	await process_frame
	await process_frame
	_button(at, false)

func _move(at: Vector2) -> void:
	at = root.get_final_transform() * at  # Bild- in Fenster-Pixel
	var event := InputEventMouseMotion.new()
	event.position = at
	event.global_position = at
	event.button_mask = MOUSE_BUTTON_MASK_LEFT if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) else 0
	Input.parse_input_event(event)

func _button(at: Vector2, down: bool, index := MOUSE_BUTTON_LEFT) -> void:
	at = root.get_final_transform() * at
	var event := InputEventMouseButton.new()
	event.button_index = index
	event.pressed = down
	event.position = at
	event.global_position = at
	Input.parse_input_event(event)

func _wait(seconds: float) -> void:
	await create_timer(seconds).timeout

func _shot(part: String) -> void:
	await process_frame
	await process_frame
	root.get_texture().get_image().save_png(OUT + part + ".png")
	print("Bild %s: draws %d, fps %d, Körper %d" % [part,
		Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
		Performance.get_monitor(Performance.TIME_FPS), pit.body_count()])

func _say(what: String, ok: bool) -> void:
	print("PROBE ", "ok     " if ok else "FALSCH ", what)
