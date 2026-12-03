extends SceneTree
## Sichtprobe des RUNENSTEINS im Spiel-Code (2026-12-03): oben die Steinhülle in allen
## Größen, darunter Runensteine mit Netz, rechts die Fassung des Basaltbetts.
##   Godot --path . --resolution 1280x720 --position 4000,2400 --quit-after 300 \
##     --script tools/godot_rune_stone_probe.gd
## Bilder: E:/Generated Images/Fumble/runenstein_2026-12-03/spiel_*.png

const OUT := "E:/Generated Images/Fumble/runenstein_2026-12-03/"

var camera: Camera3D
var frames := 0

func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.02, 0.03, 0.03)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.5, 0.5, 0.75)
	e.ambient_light_energy = 0.22
	e.glow_enabled = true
	e.glow_hdr_threshold = 0.95
	env.environment = e
	root.add_child(env)
	var light := OmniLight3D.new()
	light.position = Vector3(4.0, 17.0, 0.0)
	light.omni_range = 60.0
	light.light_energy = 1.3
	root.add_child(light)
	var felt := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(80, 80)
	felt.mesh = plane
	felt.position.y = -0.02
	felt.material_override = TableProps.metal(Color(0.03, 0.08, 0.06), Color(0.02, 0.05, 0.04),
		1.0, 0.0, 1.0)
	root.add_child(felt)
	var sort := String(Pack.SHELF_ORDER[2])
	for i in 5:
		var hull := CardPackView.new()
		root.add_child(hull)
		hull.setup_pack(CardPack.SORT_RUNE, i + 2, false, mini(i, 2))
		hull.rotation.y = -PI / 2.0
		hull.set_body_scale(PackDrawerView.CASSETTE_SCALE)
		hull.position = Vector3(5.0, 0.0, -12.0 + i * 6.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for i in 3:
		var cell := DataCellView.new()
		root.add_child(cell)
		cell.setup(sort, i, StampNet.roll(Engraving.CATEGORY_DICE, i, rng))
		cell.rotation.y = -PI / 2.0
		cell.set_body_scale(PackDrawerView.CASSETTE_SCALE)
		cell.position = Vector3(-1.0, 0.0, -12.0 + i * 6.0)
	var tray := Node3D.new()
	tray.position = Vector3(-1.0, 0.0, 9.0)
	root.add_child(tray)
	MagazinTrayDress.build_frame(tray, MagazinTrayDress.RUNE, Vector2(7.6, 5.6),
		Vector3(0.4, 0.4, 1.2))
	camera = Camera3D.new()
	camera.fov = 40.0
	root.add_child(camera)
	camera.look_at_from_position(Vector3(-12.0, 26.0, 0.0), Vector3(1.5, 0.0, 0.0))
	camera.current = true

func _process(_delta: float) -> bool:
	frames += 1
	if frames == 30:
		root.get_texture().get_image().save_png(OUT + "spiel_uebersicht.png")
		camera.look_at_from_position(Vector3(-2.0, 9.0, -6.0), Vector3(5.0, 0.0, -6.0))
	if frames == 45:
		root.get_texture().get_image().save_png(OUT + "spiel_paket_nah.png")
		camera.look_at_from_position(Vector3(-7.0, 8.0, 9.0), Vector3(-1.0, 0.0, 9.0))
	if frames == 60:
		root.get_texture().get_image().save_png(OUT + "spiel_tray_nah.png")
		return true
	return false
