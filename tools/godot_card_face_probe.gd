extends SceneTree
## Sichtprobe der KARTEN-FLÄCHE (Plan docs/plan_karten_stempel.md 6b, Welle 2a): Stempel
## zentriert, Ladungen unten rechts, auf allen vier Trägern; Sonderkarten; die 2D-Fläche.
## Kein Spielcode außer den Karten selbst. Aufruf:
##   Godot --path . --resolution 1280x720 --position 4000,2400 --quit-after 600 \
##     --script tools/godot_card_face_probe.gd
## Bilder: E:/Generated Images/Fumble/karten_flaeche_spiel_2026-12-09/

const OUT := "E:/Generated Images/Fumble/karten_flaeche_spiel_2026-12-09/"
const PITCH_Z := 6.4
const PITCH_X := 4.6

var cam: Camera3D
var grid: Node3D
var specials: Node3D
var sheet: CanvasLayer
var frame := 0
var rng := RandomNumberGenerator.new()

func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)

## Erst im ersten Bild bauen: vorher steht der Baum noch nicht.
func _build_all() -> void:
	rng.seed = 2026
	var world := Node3D.new()
	root.add_child(world)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.02, 0.06, 0.05)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.5, 0.5, 0.55)
	world.add_child(env)
	cam = Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	world.add_child(cam)
	grid = Node3D.new()
	world.add_child(grid)
	specials = Node3D.new()
	world.add_child(specials)
	_build_grid()
	_build_specials()
	_build_sheet()

## Je Träger eine Reihe: kleine Form voll, große Form voll, teilverbraucht, eine Ladung.
func _build_grid() -> void:
	var rows := [
		[Pack.number_pack(), "Zahl"],
		[Pack.material_pack(), "Material"],
		[Pack.dice_mod_pack(), "Rune"],
		[Pack.operator_pack(StampNet.OP_DOUBLER), "Sonder"],
	]
	var variants := [[BossStamp.PUNKT, 3, 3], [BossStamp.KREUZ, 3, 3],
		[BossStamp.L5, 3, 1], [BossStamp.WINKEL3, 1, 1]]
	for r in rows.size():
		for c in variants.size():
			var pack: Pack = (rows[r][0] as Pack).duplicate()
			var spec: Array = variants[c]
			pack.stamp = BossStamp.make(spec[0], _cells(String(rows[r][1]), BossStamp.SHAPES[spec[0]].size()))
			pack.charges_max = int(spec[1])
			pack.charges = int(spec[2])
			_lay(grid, pack, r, c)

func _cells(kind: String, count: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for i in count:
		match kind:
			"Material":
				out.append(StampNet.material_cell(StampNet._pick_material(rng)))
			"Rune":
				out.append(StampNet.rune_cell(StampNet._pick_rune(rng)))
			"Sonder":
				out.append(StampNet.factor_cell(2) if i == 0 else StampNet.value_cell(i + 1))
			_:
				out.append(StampNet.value_cell(i + 1 + (3 if count == 1 else 0)))
	return out

func _build_specials() -> void:
	var packs := [Pack.operator_pack(StampNet.OP_DOUBLER), Pack.operator_pack(StampNet.OP_MIRROR),
		Pack.operator_pack(StampNet.OP_RASTER, null, 4), Pack.operator_pack(StampNet.OP_PRISM),
		Pack.fixed_engraving_pack(Engraving.by_id(Engraving.POINTER), 1),
		Pack.fixed_engraving_pack(Engraving.doping(), 1),
		Pack.operator_pack(StampNet.OP_BLUEPRINT), Pack.catalyst(Pack.CATALYST_GROUND)]
	for i in packs.size():
		_lay(specials, packs[i], i / 4, i % 4)

func _lay(host: Node3D, pack: Pack, row: int, column: int) -> void:
	var cell := DataCellView.new()
	host.add_child(cell)
	cell.setup(Pack.shelf_of(pack), pack.tier, pack)
	cell.set_body_scale(PackDrawerView.CASSETTE_SCALE)
	cell.lie_on_glass(Vector3(-float(row) * PITCH_X, 0.0, float(column) * PITCH_Z))
	cell.rotation.y = -PI / 2.0  # Bildschirm-oben = Welt+X, wie im Spiel

func _build_sheet() -> void:
	sheet = CanvasLayer.new()
	sheet.visible = false
	root.add_child(sheet)
	var back := ColorRect.new()
	back.color = Color(0.03, 0.07, 0.06)
	back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sheet.add_child(back)
	var shapes := BossStamp.SHAPES.keys()
	var cell := 42.0
	var field := StampShapeView.field_size(cell)
	for i in shapes.size():
		var shape: String = shapes[i]
		var face := StampShapeView.face_from(BossStamp.make(shape,
			_cells("Zahl", BossStamp.SHAPES[shape].size())), 1 + i % 3, 3)
		var at := Vector2(30 + (i % 5) * (field.x + 50), 40 + (i / 5) * (field.y + 60))
		var frame_box := Panel.new()
		var box := StyleBoxFlat.new()
		box.bg_color = Color(0.02, 0.02, 0.03)
		box.border_color = Color(0.45, 0.95, 0.55)
		box.set_border_width_all(2)
		frame_box.add_theme_stylebox_override("panel", box)
		frame_box.position = at - Vector2(8, 8)
		frame_box.size = field + Vector2(16, 16)
		sheet.add_child(frame_box)
		var drawing := StampShapeView.build(face, cell, Color(0.45, 0.95, 0.55))
		drawing.position = at
		sheet.add_child(drawing)

func _frame(node: Node3D, rows: int, columns: int) -> void:
	var center := Vector3(-float(rows - 1) * PITCH_X * 0.5, 0.0, float(columns - 1) * PITCH_Z * 0.5)
	cam.size = maxf(float(rows) * PITCH_X + 1.5, (float(columns) * PITCH_Z + 1.5) * 720.0 / 1280.0)
	cam.look_at_from_position(center + Vector3(0, 30, 0), center, Vector3(1, 0, 0))
	cam.current = true
	grid.visible = node == grid
	specials.visible = node == specials

func _process(_delta: float) -> bool:
	frame += 1
	match frame:
		1:
			_build_all()
		5:
			_frame(grid, 4, 4)
		40:
			_save("1_traeger_raster")
			cam.projection = Camera3D.PROJECTION_PERSPECTIVE
			cam.fov = 30.0
			var t := Vector3(-PITCH_X * 1.5, 0.0, PITCH_Z * 1.5)
			cam.look_at_from_position(t + Vector3(-0.26, 0.97, 0.0) * 46.0, t, Vector3(1, 0, 0))
		70:
			_save("2_traeger_schraeg")
			cam.look_at_from_position(Vector3(-PITCH_X, 0, PITCH_Z * 0.5) + Vector3(-0.3, 0.95, 0.0) * 18.0,
				Vector3(-PITCH_X, 0, PITCH_Z * 0.5), Vector3(1, 0, 0))
		100:
			_save("3_nah_material")
			cam.projection = Camera3D.PROJECTION_ORTHOGONAL
			_frame(specials, 2, 4)
		130:
			_save("4_sonderkarten")
			sheet.visible = true
		160:
			_save("5_flaeche_2d")
			return true
	return false

func _save(name: String) -> void:
	root.get_texture().get_image().save_png(OUT + name + ".png")
