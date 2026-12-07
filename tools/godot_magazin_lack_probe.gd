extends SceneTree
## Sichtprobe des MAGAZINS im Stil der LACK-WALZE (docs/archive/plan_magazin_lack.md): Werkstatt-
## Weitsicht und Nahsichten auf je zwei Trays mit belegten UND leeren Plätzen. Aufruf:
##   Godot --path . --resolution 1280x720 --position 4000,2400 --quit-after 1600 \
##     --script tools/godot_magazin_lack_probe.gd
## Bilder: E:/Generated Images/Fumble/magazin_lack_spiel_2026-12-04/

const OUT := "E:/Generated Images/Fumble/magazin_lack_spiel_2026-12-04/"
## Je Schritt: Bilder warten, dann Bild speichern (Name leer = keins), dann Aktion.
const STEPS := [
	[60, "", "seed"],
	[90, "1_weit", "near_left"],
	[40, "2_nah_zahl_material", "near_right"],
	[40, "3_nah_rune_sonder", "flat"],
	[40, "4_oben_leiste", "highlight"],
	[30, "5_hervorgehoben", ""],
]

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
	cam.near = 0.3
	cam.far = 2000.0
	root.add_child(cam)

func _process(_delta: float) -> bool:
	var ms := Time.get_ticks_msec()
	if not started:
		if ms > 2500:
			started = true
			game.call("_on_title_new_game")
		return false
	if ms < 12000 or step >= STEPS.size():
		return step >= STEPS.size()
	wait += 1
	var entry: Array = STEPS[step]
	if wait < int(entry[0]):
		return false
	wait = 0
	if String(entry[1]) != "":
		root.get_texture().get_image().save_png(OUT + "%s.png" % entry[1])
	_act(String(entry[2]))
	step += 1
	return false

## Die Mitte zweier Trays in Welt.
func _pair(screen: TableScreen, workshop: WorkshopView, a: int, b: int) -> Vector3:
	var rect := workshop.shelf_column_rect(a).merge(workshop.shelf_column_rect(b))
	return screen.pixel_to_world(rect.get_center())

func _act(action: String) -> void:
	var run: GameRun = game.get("run")
	var screen: TableScreen = game.get("table_screen")
	var workshop: WorkshopView = screen.workshop_window
	var up := Vector3(1, 0, 0)
	match action:
		"seed":
			# Zahl 3, Material 1, Runen 2, Sonder 1 - belegte und leere Plätze in jedem Tray.
			for i in 3:
				run.grant_pack(Pack.tiered(Pack.number_pack(), i % 3, null))
			run.grant_pack(Pack.tiered(Pack.material_pack(), Pack.TIER_GROSS, null))
			for i in 2:
				run.grant_pack(Pack.tiered(Pack.dice_mod_pack(), i, null))
			run.grant_pack(Pack.roll_special_pack())
			var shelf := workshop.shelf_rect_global()
			var t := screen.pixel_to_world(shelf.get_center())
			cam.fov = 40.0
			cam.look_at_from_position(t + Vector3(-0.2588, 0.9659, 0.0) * 46.0, t, up)
			cam.current = true
		"near_left":
			var t := _pair(screen, workshop, 0, 1)
			cam.fov = 34.0
			cam.look_at_from_position(t + Vector3(-0.42, 0.9, 0.0).normalized() * 20.0, t, up)
		"near_right":
			var t := _pair(screen, workshop, 2, 3)
			cam.fov = 34.0
			cam.look_at_from_position(t + Vector3(-0.42, 0.9, 0.0).normalized() * 20.0, t, up)
		"flat":
			var t := screen.pixel_to_world(workshop.shelf_column_rect(2).get_center())
			cam.fov = 30.0
			cam.look_at_from_position(t + Vector3(-0.7, 0.72, 0.0).normalized() * 11.0,
				t + Vector3(-2.5, 0.0, 0.0), up)
		"highlight":
			var stack: ShelfStackView = game.get("shelf_stack")
			if stack != null:
				stack.set_highlight(2)
