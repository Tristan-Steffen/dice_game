extends SceneTree
## Sichtprobe BLOCK-VERGLEICH: die Matrix der Zusammenfassung in Ruhe, mit gewähltem Würfel,
## mit Kandidat aus dem Vorrat (samt Netz in der Bucht und grünem Saum), mit überfahrener
## Ziffer und ein Kandidat ohne Wahl. Je Schritt ein Bild und das Display dreifach vergrößert.
##   Godot --path . --resolution 1280x720 --position 4000,2400 --quit-after 3000 \
##     --script tools/godot_block_compare_probe.gd

const OUT := "E:/Generated Images/Fumble/block_vergleich_2026-12-07/runde3/"
const SETTLE := 120
const CANDIDATE_SEAT := 8
## Das Display samt Würfel-Karte im Bild (1280 × 720).
const CROP := Rect2i(830, 300, 440, 155)

var game: Node
var started := false
var step := 0
var wait := 0
var pointing := false
## Fenster-Skalierung: gemeldete Zeigerlage / gesendete.
var _pointer_scale := Vector2.ONE

func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	game = (load("res://scenes/scene_root.tscn") as PackedScene).instantiate()
	root.add_child(game)
	current_scene = game

func _pcv() -> PackChoiceView:
	return game.get("pack_choice_view")

func _shot(name: String) -> void:
	var image := root.get_texture().get_image()
	image.save_png(OUT + name + ".png")
	var crop := image.get_region(CROP)
	crop.resize(crop.get_width() * 3, crop.get_height() * 3, Image.INTERPOLATE_LANCZOS)
	crop.save_png(OUT + "nah_" + name + ".png")

## Der Zeiger steht über einem Vorrats-Würfel.
func _point_at_seat() -> void:
	var tray: DiceTrayView = game.get("pool_tray_view")
	var cam := root.get_viewport().get_camera_3d()
	var at := cam.unproject_position(tray.slot_home_position(CANDIDATE_SEAT, true))
	var sent := at / _pointer_scale
	Input.warp_mouse(sent)
	var motion := InputEventMouseMotion.new()
	motion.position = sent
	motion.global_position = sent
	root.push_input(motion)
	var seen := root.get_mouse_position()
	if seen.x > 1.0 and seen.y > 1.0 and sent.x > 1.0 and sent.y > 1.0:
		_pointer_scale = seen / sent

func _steps() -> Array:
	var run: GameRun = game.get("run")
	var pcv := _pcv()
	return [
		["0_werkstatt", func() -> void:
			game.call("_zoom_to_mode", CameraRig.Mode.WORKSHOP, true)],
		["1_ruhe", func() -> void:
			var odd: DieDefinition = run.owned_pool[CANDIDATE_SEAT]
			odd.faces.assign([2, 8, 9, 12, 9, 7])
			(run.owned_pool[1] as DieDefinition).faces.assign([4, 4, 1, 5, 6, 3])
			game.call("_open_block_view", 0)],
		["2_gewaehlt", func() -> void: pcv.set_block_pick(1)],
		["3_kandidat", func() -> void: pointing = true],
		["4_kandidat_ziffer", func() -> void: pcv.set_hover_digit(9)],
		["5_ohne_wahl", func() -> void:
			pcv.set_hover_digit(-1)
			pcv.set_block_pick(-1)],
		["6_zeile", func() -> void:
			pointing = false
			Input.warp_mouse(Vector2(4, 4))
			var away := InputEventMouseMotion.new()
			away.position = Vector2(4, 4)
			root.push_input(away)
			pcv.set_block_pick(1)
			pcv._on_slot_hover(4, true)],
	]

func _process(_delta: float) -> bool:
	var ms := Time.get_ticks_msec()
	if not started:
		if ms > 2500:
			started = true
			game.call("_on_title_new_game")
		return false
	if ms < 12000:
		return false
	var steps := _steps()
	if step >= steps.size():
		return true
	var entry: Array = steps[step]
	if wait == 0:
		(entry[1] as Callable).call()
	if pointing:
		_point_at_seat()
	wait += 1
	var block_up := _pcv().mode() == PackChoiceView.MODE_BLOCK and not bool(game.call("_zone_riding"))
	if step == 0:
		block_up = not (game.get("camera_rig") as CameraRig).is_animating
	if wait >= SETTLE + (240 if step == 1 else 0) and (block_up or wait > 1500):
		var cand := _pcv().swap_candidate()
		print("SCHRITT %s: wahl %d kandidat %s netz %s display %s" % [entry[0], _pcv().block_pick(),
			cand != null, _pcv().candidate_net() != null, _pcv().part_rect("info").size])
		_shot(String(entry[0]))
		step += 1
		wait = 0
	return false
