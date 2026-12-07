extends SceneTree
## Sichtprobe des Material-KRISTALLS (docs/archive/plan_material_kristall.md): Magazin mit belegten und
## leeren Material-Plätzen, die Walze mit einer Material-Karte, Nahsicht neben Lochkarte,
## Runenstein und Service-Modul. Aufruf:
##   Godot --path . --resolution 1280x720 --position 4000,2400 --quit-after 1600 \
##     --script tools/godot_material_crystal_probe.gd
## Bilder: E:/Generated Images/Fumble/material_kristall_spiel_2026-12-05/

const OUT := "E:/Generated Images/Fumble/material_kristall_spiel_2026-12-05/"
## Je Schritt: Bilder warten, dann Bild speichern (Name leer = keins), dann Aktion.
const STEPS := [
	[60, "", "seed"],
	[90, "1_magazin_weit", "near"],
	[40, "2_magazin_nah", "flat"],
	[40, "3_magazin_schraeg", "drum"],
	[40, "4_walze", "row"],
	[40, "5_reihe", "close"],
	[30, "6_nah_kristall", "top"],
	[30, "7_reihe_oben", ""],
]

var game: Node
var cam: Camera3D
var started := false
var step := 0
var wait := 0
var row: Array[DataCellView] = []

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

func _act(action: String) -> void:
	var run: GameRun = game.get("run")
	var screen: TableScreen = game.get("table_screen")
	var workshop: WorkshopView = screen.workshop_window
	var up := Vector3(1, 0, 0)
	var shelf := screen.pixel_to_world(workshop.shelf_rect_global().get_center())
	var lift := shelf + Vector3(0.0, 8.0, 0.0)
	var pitch := DataCellView.HEIGHT * PackDrawerView.CASSETTE_SCALE * 1.12
	match action:
		"seed":
			for i in 3:
				run.grant_pack(Pack.tiered(Pack.material_pack(), i, null))
			var first := run.grant_pack(Pack.tiered(Pack.material_pack(), Pack.TIER_KOLOSSAL, null))
			workshop.call("_on_pack_pressed", first.pack_uid)
			run.grant_pack(Pack.tiered(Pack.number_pack(), Pack.TIER_GROSS, null))
			run.grant_pack(Pack.tiered(Pack.dice_mod_pack(), Pack.TIER_GROSS, null))
			run.grant_pack(Pack.roll_special_pack())
			cam.fov = 40.0
			cam.look_at_from_position(shelf + Vector3(-0.2588, 0.9659, 0.0) * 46.0, shelf, up)
			cam.current = true
		"near":
			var rect := workshop.shelf_column_rect(0).merge(workshop.shelf_column_rect(1))
			var t := screen.pixel_to_world(rect.get_center())
			cam.fov = 34.0
			cam.look_at_from_position(t + Vector3(-0.42, 0.9, 0.0).normalized() * 18.0, t, up)
		"flat":
			var t := screen.pixel_to_world(workshop.shelf_column_rect(1).get_center())
			cam.fov = 30.0
			cam.look_at_from_position(t + Vector3(-0.7, 0.72, 0.0).normalized() * 11.0,
				t + Vector3(-2.5, 0.0, 0.0), up)
		"drum":
			var slice := workshop.call("_global", workshop.slice_rect(0)) as Rect2
			var t := screen.pixel_to_world(slice.get_center())
			cam.fov = 30.0
			cam.look_at_from_position(t - Vector3(0.45, -0.89, 0.0).normalized() * 16.0, t, up)
		"row":
			# Die vier Träger nebeneinander, schwebend über dem Magazin.
			var sorts := [Engraving.CATEGORY_NUMBER, Engraving.CATEGORY_MATERIAL,
				Engraving.CATEGORY_DICE, ""]
			var nets := [Pack.number_pack().stamp_net, Pack.material_pack().stamp_net,
				Pack.dice_mod_pack().stamp_net, []]
			for i in 4:
				var cell := DataCellView.new()
				game.add_child(cell)
				cell.setup(String(sorts[i]), Pack.TIER_KOLOSSAL, nets[i])
				cell.set_body_scale(PackDrawerView.CASSETTE_SCALE)
				cell.lie_on_glass(lift + Vector3(0.0, 0.0, (float(i) - 1.5) * pitch))
				row.append(cell)
			cam.fov = 34.0
			cam.look_at_from_position(lift + Vector3(-0.55, 0.83, 0.0).normalized() * 24.0, lift, up)
		"close":
			var t := row[1].global_position
			cam.fov = 30.0
			cam.look_at_from_position(t + Vector3(-0.6, 0.6, 0.35).normalized() * 9.0, t, up)
		"top":
			cam.fov = 34.0
			cam.look_at_from_position(lift + Vector3(-0.05, 1.0, 0.0).normalized() * 22.0, lift, up)
