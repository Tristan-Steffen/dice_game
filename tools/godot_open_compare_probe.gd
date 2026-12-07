extends SceneTree
## Sichtprobe VERGLEICH der Würfel-Öffnung: eine Option gewählt, ein Vorrats-Würfel überfahren
## (hier angeheftet) - das Auskunft-Display zeigt beide Würfel und die Block-Matrix. Aufruf:
##   Godot --path . --resolution 1280x720 --position 4000,2400 --quit-after 3000 \
##     --script tools/godot_open_compare_probe.gd

const OUT := "E:/Generated Images/Fumble/oeffnung_vergleich_2026-12-07/"

var game: Node
var started := false
var phase := 0
var wait := 0

func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	game = (load("res://scenes/scene_root.tscn") as PackedScene).instantiate()
	root.add_child(game)
	current_scene = game

func _pcv() -> PackChoiceView:
	return game.get("pack_choice_view")

func _display_shot(name: String) -> void:
	var pcv := _pcv()
	var screen: TableScreen = game.get("table_screen")
	var cam := root.get_viewport().get_camera_3d()
	var rect := pcv.part_rect("info")
	rect.position += pcv.global_position
	print("INFO %s = %s Display-px" % [name, rect])
	var a := cam.unproject_position(screen.pixel_to_world(rect.position))
	var b := cam.unproject_position(screen.pixel_to_world(rect.end))
	var box := Rect2(a, Vector2.ZERO).expand(b).grow(10.0)
	var image := root.get_texture().get_image()
	image.save_png(OUT + name + ".png")
	box = box.intersection(Rect2(Vector2.ZERO, Vector2(image.get_size())))
	if box.size.x < 4.0 or box.size.y < 4.0:
		return
	var crop := image.get_region(Rect2i(box))
	crop.resize(crop.get_width() * 2, crop.get_height() * 2, Image.INTERPOLATE_LANCZOS)
	crop.save_png(OUT + name + "_display.png")

func _process(_delta: float) -> bool:
	var ms := Time.get_ticks_msec()
	if not started:
		if ms > 2500:
			started = true
			game.call("_on_title_new_game")
		return false
	if ms < 12000:
		return false
	var run: GameRun = game.get("run")
	var pcv := _pcv()
	wait += 1
	match phase:
		0:
			var camera: CameraRig = game.get("camera_rig")
			if camera.is_animating:
				return false
			if camera.mode != CameraRig.Mode.WORKSHOP:
				game.call("_zoom_to_mode", CameraRig.Mode.WORKSHOP, true)
				return false
			run.purchase_dice_pack(DicePack.make(DicePack.SORT_SOUL, 4, DicePack.QUALITY_FINE), 0)
			phase = 1
			wait = 0
		1:
			if pcv.mode() == PackChoiceView.MODE_DICE and pcv.visible \
					and not bool(game.call("_zone_riding")) and wait > 120:
				pcv.skip_to_pick()
				game.set("_pool_pin", run.owned_pool[2])
				phase = 2
				wait = 0
		2:
			if wait > 90:
				_display_shot("1_ohne_wahl")
				pcv.arm(1)
				phase = 3
				wait = 0
		3:
			if wait > 60:
				print("VERGLEICH: option %d seat %d view %s" % [pcv.compare_option(),
					pcv.compare_seat(), pcv.info_view().name if pcv.info_view() else "-"])
				_display_shot("2_vergleich")
				return true
	return wait > 2400
