extends SceneTree
## MOCK-UP der PRÄGEBANK (Plan docs/plan_karten_stempel.md): flach, in Display-Pixeln der
## Werkstatt, nichts davon ist Spielcode. Aufruf:
##   Godot --path . --resolution 1300x860 --position 4000,2400 --quit-after 300 \
##     --script tools/godot_praegebank_mock_probe.gd
## Bilder: E:/Generated Images/Fumble/praegebank_mock_2026-12-09/

const OUT := "E:/Generated Images/Fumble/praegebank_mock_2026-12-09/"
const SCALE := 0.69
const GOLD := Color(1.0, 0.72, 0.15)
const INK := Color(0.89, 0.9, 0.96)
const MUTED := Color(0.55, 0.58, 0.7)
const DARK := Color(0.05, 0.06, 0.08)
const WELL := Color(0.08, 0.09, 0.13)
const RIM := Color(0.3, 0.75, 0.9, 0.5)
const SORT_NUMBER := Color(0.45, 0.95, 0.55)
const SORT_MATERIAL := Color(1.0, 0.5, 0.75)
const SORT_RUNE := Color(1.0, 0.85, 0.3)
const SORT_SPECIAL := Color(0.7, 0.6, 1.0)

const POOL := Rect2(0, 0, 585, 487)
const BENCH := Rect2(605, 0, 1026, 487)
const DRUM := Rect2(0, 543, 690, 214)
const MATRIX := Rect2(710, 543, 560, 214)
const KEYS := Rect2(1290, 543, 341, 214)
const SHELF_Y := 808.0
const TRAY := Vector2(441.7, 328.0)

var frames := 0
var stage: Control
var precise_marks: Control
var blind_marks: Control
var key_title: Label
var key_sub: Label
var net_origins: Array[Vector2] = []
var net_cell := 0.0

func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	var back := ColorRect.new()
	back.color = Color(0.03, 0.09, 0.07)
	back.size = Vector2(1300, 860)
	root.add_child(back)
	stage = Control.new()
	stage.position = Vector2(18, 30)
	stage.scale = Vector2(SCALE, SCALE)
	back.add_child(stage)
	var dice := _block_dice()
	_build_pool()
	_build_bench(dice)
	_build_drum()
	_build_matrix(dice)
	_build_keys()
	_build_shelf()
	_build_marks()

func _block_dice() -> Array:
	var specs := [
		[[1, 2, 3, 4, 5, 6], {}],
		[[4, 4, 3, 4, 5, 6], {0: DieMaterial.RUBY}],
		[[1, 2, 4, 4, 14, 6], {4: DieMaterial.GOLD}],
		[[2, 2, 3, 4, 4, 6], {}],
		[[1, 4, 3, 4, 5, 24], {2: DieMaterial.AMBER}],
		[[4, 2, 3, 8, 5, 6], {3: DieMaterial.COPPER}],
	]
	var dice: Array = []
	for spec: Array in specs:
		var def := DieDefinition.standard()
		for face in 6:
			def.faces[face] = int(spec[0][face])
		for face: int in spec[1]:
			def.set_face_material(face, spec[1][face])
		dice.append(def)
	return dice

func _panel(parent: Control, rect: Rect2, fill: Color, border: Color, width := 2,
		radius := 6) -> Panel:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = border
	box.set_border_width_all(width)
	box.set_corner_radius_all(radius)
	var panel := Panel.new()
	panel.add_theme_stylebox_override("panel", box)
	panel.position = rect.position
	panel.size = rect.size
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(panel)
	return panel

func _label(parent: Control, text: String, rect: Rect2, px: int, color: Color,
		centered := false) -> Label:
	var label := Label.new()
	label.text = text
	label.position = rect.position
	label.size = rect.size
	label.add_theme_font_size_override("font_size", px)
	label.add_theme_color_override("font_color", color)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if centered:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.clip_text = true
	parent.add_child(label)
	return label

func _caption(text: String, rect: Rect2) -> void:
	_label(stage, text, Rect2(rect.position + Vector2(0, -34), Vector2(rect.size.x, 30)), 24, MUTED)

func _build_pool() -> void:
	_caption("VORRAT · Reihe antippen wählt den Block", POOL)
	_panel(stage, POOL, WELL, RIM)
	var row_h := POOL.size.y / 5.0
	for row in 5:
		var chosen := row == 1
		var y := POOL.position.y + row * row_h + 10
		var tint := GOLD if chosen else Color(0.25, 0.45, 0.8)
		_panel(stage, Rect2(8, y, 52, row_h - 20), Color(0.06, 0.08, 0.16), tint, 3)
		_label(stage, str(row + 1), Rect2(8, y, 52, row_h - 20), 34, tint, true)
		for i in 6:
			var die := Rect2(74 + i * 84, y + 4, 70, 70)
			_panel(stage, die, Color(0.82, 0.83, 0.85), GOLD if chosen else Color(0.5, 0.5, 0.55),
				4 if chosen else 2, 8)
			_panel(stage, die.grow(-14), Color(0.05, 0.05, 0.06), Color(0, 0, 0, 0), 0, 4)

func _build_bench(dice: Array) -> void:
	_caption("PRÄGEBANK · Block 2 · alle sechs Netze", BENCH)
	_panel(stage, BENCH, WELL, RIM)
	var bay := Vector2(BENCH.size.x / 3.0, BENCH.size.y / 2.0)
	net_cell = DieNetView.cell_for(bay - Vector2(34, 26))
	var net := DieNetView.net_size(net_cell)
	for i in 6:
		var corner := BENCH.position + Vector2((i % 3) * bay.x, (i / 3) * bay.y)
		_panel(stage, Rect2(corner + Vector2(6, 6), bay - Vector2(12, 12)), Color(0.04, 0.05, 0.07),
			Color(0.2, 0.25, 0.32), 2)
		_label(stage, "Würfel %d" % (i + 1), Rect2(corner + Vector2(bay.x - 150, 12), Vector2(134, 30)), 22, MUTED)
		var view := DieNetView.build(dice[i], -1, net_cell)
		var origin := corner + (bay - net) * 0.5
		view.position = origin
		stage.add_child(view)
		net_origins.append(origin)

func _mark(parent: Control, die: int, face: int, color: Color, text: String, tag: String) -> void:
	var pos := net_origins[die] + DieNetView.cell_position(face, net_cell)
	var rect := Rect2(pos, Vector2(net_cell, net_cell))
	_panel(parent, rect.grow(3), color.lerp(Color.WHITE, 0.25), color, 5, 8)
	_label(parent, text, rect, int(net_cell * 0.42), Color(0.04, 0.05, 0.06), true)
	if tag != "":
		var chip := Rect2(pos + Vector2(-8, -8), Vector2(28, 28))
		_panel(parent, chip, Color(0.04, 0.05, 0.07), color, 2, 14)
		_label(parent, tag, chip, 18, color, true)

func _build_marks() -> void:
	precise_marks = Control.new()
	stage.add_child(precise_marks)
	for face: int in [1, 0, 4]:
		_mark(precise_marks, 1, face, SORT_NUMBER, "+3", "1")
	for face: int in [3, 0, 4]:
		_mark(precise_marks, 4, face, GOLD, "Rubin", "2")
	blind_marks = Control.new()
	blind_marks.visible = false
	stage.add_child(blind_marks)
	for face: int in [1, 0, 4]:
		_mark(blind_marks, 1, face, SORT_NUMBER, "+3", "1")
	for face: int in [3, 0, 4]:
		_mark(blind_marks, 4, face, SORT_MATERIAL, "Rubin", "2")
	for hit: Array in [[0, 2], [3, 5], [5, 1]]:
		_mark(blind_marks, int(hit[0]), int(hit[1]), SORT_RUNE, "Echo", "3")

func _build_drum() -> void:
	_caption("WALZE · drei Scheiben · Reihenfolge 1 → 2 → 3", DRUM)
	_panel(stage, DRUM, Color(0.03, 0.03, 0.05), Color(0.35, 0.38, 0.45), 3)
	var cards := [
		["Zahl · Linie 3", SORT_NUMBER, [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0)], 3, 2,
			"GENAU · Würfel 2", SORT_NUMBER, false],
		["Material · Winkel", SORT_MATERIAL, [Vector2i(0, 0), Vector2i(0, 1), Vector2i(1, 1)], 2, 1,
			"Klick auf ein Netz", GOLD, true],
		["Runen · Punkt", SORT_RUNE, [Vector2i(0, 0)], 2, 0, "BLIND · 4×", SORT_RUNE, false],
	]
	var pitch := DRUM.size.x / 3.0
	for i in 3:
		var spec: Array = cards[i]
		var tint: Color = spec[1]
		var x := DRUM.position.x + i * pitch + (pitch - 194) * 0.5
		var y := DRUM.position.y + 12
		var card := Rect2(x, y, 194, 130)
		if spec[7]:
			_panel(stage, card.grow(7), Color(0, 0, 0, 0), GOLD, 4, 10)
		_panel(stage, card, Color(0.04, 0.04, 0.05), tint, 3, 8)
		_label(stage, str(i + 1), Rect2(x - 22, y - 4, 26, 30), 24, MUTED)
		for cell: Vector2i in spec[2]:
			_panel(stage, Rect2(x + 14 + cell.x * 30, y + 14 + cell.y * 30, 27, 27), Color(tint, 0.85),
				tint, 1, 4)
		_label(stage, String(spec[0]), Rect2(x + 10, y + 78, 176, 24), 17, tint)
		for lamp in int(spec[3]):
			var lit := lamp < int(spec[3]) - int(spec[4]) or int(spec[4]) == 0
			_panel(stage, Rect2(x + 14 + lamp * 24, y + 104, 16, 16), tint if lit else Color(tint, 0.2),
				tint, 1, 8)
		var mode := Rect2(x, y + 142, 194, 46)
		_panel(stage, mode, Color(0.06, 0.07, 0.1), spec[6], 2, 6)
		_label(stage, String(spec[5]), mode, 17, spec[6], true)

func _build_matrix(dice: Array) -> void:
	_caption("ZIFFERN-MATRIX · vorher → nachher", MATRIX)
	_panel(stage, MATRIX, DARK, RIM)
	var view := BlockSummaryView.new()
	view.position = MATRIX.position + Vector2(10, 8)
	view.size = MATRIX.size - Vector2(20, 16)
	stage.add_child(view)
	view.show_block(dice, 4, 4)

func _build_keys() -> void:
	_caption("EINE Prägung je Runde", KEYS)
	var key := Rect2(KEYS.position, Vector2(KEYS.size.x, 132))
	_panel(stage, key, Color(0.1, 0.08, 0.02), GOLD, 4, 10)
	key_title = _label(stage, "PRÄGEN", Rect2(key.position + Vector2(0, 14), Vector2(key.size.x, 62)),
		50, GOLD, true)
	key_sub = _label(stage, "3 Karten · Block 2", Rect2(key.position + Vector2(0, 80),
		Vector2(key.size.x, 34)), 23, INK, true)
	var toggle := Rect2(KEYS.position + Vector2(0, 146), Vector2(KEYS.size.x, 68))
	_panel(stage, toggle, Color(0.04, 0.09, 0.11), Color(0.3, 0.85, 0.95), 2, 8)
	_label(stage, "+  ERGEBNIS zeigen", toggle, 23, Color(0.3, 0.85, 0.95), true)

func _build_shelf() -> void:
	var names := ["Zahl 5", "Material 3", "Runen 4", "Sonder 2"]
	var tints := [SORT_NUMBER, SORT_MATERIAL, SORT_RUNE, SORT_SPECIAL]
	var counts := [3, 2, 3, 2]
	_caption("MAGAZIN · Karte antippen legt sie auf die nächste Scheibe", Rect2(0, SHELF_Y, 1800, 0))
	for column in 4:
		var tint: Color = tints[column]
		var tray := Rect2(Vector2(column * (TRAY.x + 12), SHELF_Y), TRAY)
		_panel(stage, tray, Color(0.02, 0.02, 0.03), Color(tint, 0.6), 3)
		for slot in 4:
			var seat := Rect2(tray.position + Vector2(12 + (slot % 2) * 210, 10 + (slot / 2) * 142),
				Vector2(194, 130))
			var filled: bool = slot < int(counts[column])
			_panel(stage, seat, Color(0.04, 0.04, 0.05), tint if filled else Color(tint, 0.2),
				3 if filled else 1, 8)
			if filled:
				for lamp in 1 + (slot + column) % 3:
					_panel(stage, Rect2(seat.position + Vector2(14 + lamp * 24, 104), Vector2(16, 16)),
						tint, tint, 1, 8)
				_panel(stage, Rect2(seat.position + Vector2(14, 14), Vector2(27, 27)), Color(tint, 0.85),
					tint, 1, 4)
				if (slot + column) % 2 == 0:
					_panel(stage, Rect2(seat.position + Vector2(44, 14), Vector2(27, 27)),
						Color(tint, 0.85), tint, 1, 4)
		_label(stage, String(names[column]), Rect2(tray.position + Vector2(0, TRAY.y - 40),
			Vector2(TRAY.x, 36)), 24, tint, true)

func _process(_delta: float) -> bool:
	frames += 1
	if frames == 30:
		root.get_texture().get_image().save_png(OUT + "1_genau_anheften.png")
		precise_marks.visible = false
		blind_marks.visible = true
		key_title.text = "BLIND 3 / 4"
		key_sub.text = "Klick springt ans Ende"
	if frames == 45:
		root.get_texture().get_image().save_png(OUT + "2_blind_laeuft.png")
		return true
	return false
