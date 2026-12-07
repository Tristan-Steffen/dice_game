extends SceneTree
## Sichtprobe INSPEKTOR (docs/archive/plan_werkstatt_inspektor.md): Werkstatt und Karte in der
## Vorschau; Lupe und Block sind mit der Auslage gestorben (tools/godot_auslage_probe.gd). Aufruf:
##   Godot --path . --resolution 1280x720 --position 4000,2400 --quit-after 6000 \
##     --script tools/godot_inspector_probe.gd

const OUT := "E:/Generated Images/Fumble/werkstatt_inspektor_2026-12-06/"
const VIEWS := ["werkstatt", "karte_vorschau"]
const WAITS: Array[int] = [150, 90, 20]

var game: Node
var started := false
var step := 0
var wait := 0
var free_pack := 0

func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	game = (load("res://scenes/scene_root.tscn") as PackedScene).instantiate()
	root.add_child(game)
	current_scene = game

func _fill(workshop: WorkshopView) -> void:
	var run: GameRun = game.get("run")
	var first := run.grant_pack(Pack.tiered(Pack.by_type(Pack.TYPE_NUMBER), Pack.TIER_NORMAL, null))
	workshop.call("_on_pack_pressed", first.pack_uid)
	var loose := run.grant_pack(Pack.tiered(Pack.by_type(Pack.TYPE_MATERIAL), Pack.TIER_NORMAL,
		null))
	free_pack = loose.pack_uid
	workshop.choose_index(0)

## Ein Display-Maß in Bildschirm-px, an einem Display-Punkt.
func _screen_px(at_px: Vector2, display: float) -> float:
	var screen: TableScreen = game.get("table_screen")
	var cam := root.get_viewport().get_camera_3d()
	var at := screen.pixel_to_world(at_px)
	return cam.unproject_position(at).distance_to(
		cam.unproject_position(at + Vector3(display / screen.pixels_per_world(), 0.0, 0.0)))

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
	if wait < WAITS[step]:
		return false
	wait = 0
	if step > 0:
		root.get_texture().get_image().save_png(OUT + "%d_%s.png" % [step, VIEWS[step - 1]])
	if step >= VIEWS.size():
		return true
	var screen: TableScreen = game.get("table_screen")
	var workshop: WorkshopView = screen.workshop_window
	var info: WorkshopInfoView = screen.workshop_info_window
	var run: GameRun = game.get("run")
	var pcv: PackChoiceView = game.get("pack_choice_view")
	match step:
		0:
			_fill(workshop)
			game.call("_zoom_to_mode", CameraRig.Mode.WORKSHOP)
			print("MASS pool %s vorschau %s info %s" % [game.get("_pool_row_px"),
				workshop.preview_rect_px(), workshop.info_rect_px()])
			print("MASS zone %s" % game.call("_opening_area_rect"))
		1:
			game.set_process(false)
			var px: Vector2 = workshop.pack_anchor_px(free_pack)
			workshop.sync_hover_at(px)
			game.call("_write_workshop_info", workshop, px)
			game.call("_sync_die_view_dress")
			print("MASS karte modus %s" % workshop.preview_mode())
	step += 1
	return false
