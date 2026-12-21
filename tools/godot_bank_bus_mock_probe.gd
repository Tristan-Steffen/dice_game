extends SceneTree
## MOCK-UP der Prägebank mit BUS (Verbindung A/B, zwei Layouts): flach, nichts davon ist Spielcode.
##   Godot --path . --resolution 1660x900 --position 4000,2400 --quit-after 300 \
##     --script tools/godot_bank_bus_mock_probe.gd
## Bilder: E:/Generated Images/Fumble/bank_bus_mock_2026-12-12/

const OUT := "E:/Generated Images/Fumble/bank_bus_mock_2026-12-12/"
const GOLD := Color(1.0, 0.72, 0.15)
const BRASS := Color(0.62, 0.5, 0.25)
const STEEL := Color(0.45, 0.48, 0.55)
const INK := Color(0.89, 0.9, 0.96)
const MUTED := Color(0.5, 0.56, 0.62)
const LACQUER := Color(0.035, 0.04, 0.055)
const GROOVE := Color(0.012, 0.03, 0.028)
const GREEN := Color(0.45, 0.95, 0.55)
const PINK := Color(1.0, 0.5, 0.75)
const YELLOW := Color(1.0, 0.85, 0.3)
const VIOLET := Color(0.66, 0.45, 1.0)
const CYAN := Color(0.3, 0.85, 0.95)

const CELL := 72.0
const CHANNEL := 22.0
const PITCH := CELL + CHANNEL
const BOARD_X := 670.0
const SOUL := 72.0
const GRID_Y := SOUL
const PLUG_Y := GRID_Y + 6.0 * CELL
const BOARD_END := PLUG_Y + 36.0
const SLOT_Y := 650.0
const SLOT := Vector2(170, 110)
const KEYS_X := BOARD_X + 6.0 * PITCH + 44.0
const BASE := [[4, 4, 4, 2, 4, 1], [2, 2, 152, 3, 2, 2], [3, 3, 3, 3, 3, 3], [4, 4, 4, 4, 24, 4],
	[5, 5, 5, 5, 5, 13], [6, 6, 6, 6, 6, 6]]
## je Scheibe: Farbe, Zellen [Spalte, Reihe, Text], geheftet
const STAMPS := [
	[GREEN, [[2, 0, 2], [1, 1, 5], [2, 1, 5], [3, 1, 5], [2, 2, 2]], true],
	[PINK, [[4, 3, 0], [4, 4, 0], [5, 4, 0]], true],
	[YELLOW, [], false],
]

var frames := 0
var canvas: Control
var font: Font
var variant := "B"
var swapped := true
var discharge := false
var last_digit := false
var title := ""

func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	font = ThemeDB.fallback_font
	var back := ColorRect.new()
	back.color = Color(0.03, 0.09, 0.07)
	back.size = Vector2(1660, 900)
	root.add_child(back)
	canvas = Control.new()
	canvas.position = Vector2(34, 62)
	canvas.draw.connect(_paint)
	back.add_child(canvas)
	_show("B", true, false, false, "B · KAMMBUS  —  Scheiben unter dem Brett (Vorschlag)")

func _show(v: String, swap: bool, dis: bool, digit: bool, text: String) -> void:
	variant = v
	swapped = swap
	discharge = dis
	last_digit = digit
	title = text
	canvas.queue_redraw()

func _box(rect: Rect2, fill: Color, border := Color(0, 0, 0, 0), width := 0, radius := 6) -> void:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = border
	box.set_border_width_all(width)
	box.set_corner_radius_all(radius)
	canvas.draw_style_box(box, rect)

func _text(text: String, rect: Rect2, px: int, color: Color, centered := true) -> void:
	var base := rect.position + Vector2(0, rect.size.y * 0.5 + px * 0.36)
	canvas.draw_string(font, base, text, HORIZONTAL_ALIGNMENT_CENTER if centered
		else HORIZONTAL_ALIGNMENT_LEFT, rect.size.x, px, color)

func _wire(points: PackedVector2Array, color: Color, lit := 1.0) -> void:
	if points.size() < 2:
		return
	canvas.draw_polyline(points, Color(color, 0.16 * lit), 11.0)
	canvas.draw_polyline(points, Color(color, 0.25 + 0.75 * lit), 3.0)

func _cell_rect(col: int, row: int) -> Rect2:
	return Rect2(BOARD_X + col * PITCH + CHANNEL, GRID_Y + row * CELL, CELL, CELL)

func _slot_rect(k: int) -> Rect2:
	if swapped:
		return Rect2(BOARD_X + CHANNEL + k * (6.0 * PITCH - CHANNEL - SLOT.x) / 2.0, SLOT_Y, SLOT.x, SLOT.y)
	return Rect2(12 + k * 194.0, SLOT_Y, SLOT.x, SLOT.y)

func _track_x(col: int, k: int) -> float:
	return BOARD_X + col * PITCH + 5.0 + k * 6.0

func _bus_y(k: int) -> float:
	return BOARD_END + 30.0 + k * 16.0

func _paint() -> void:
	_text(title, Rect2(0, -52, 1590, 36), 26, INK, false)
	_paint_pool()
	_paint_board()
	_paint_slots()
	if discharge:
		_paint_discharge()
	elif variant == "A":
		_paint_matrix_lines()
	else:
		_paint_comb()
	_paint_keys()
	_paint_side()

func _paint_pool() -> void:
	_text("VORRAT", Rect2(0, -6, 200, 20), 15, MUTED, false)
	for row in 5:
		var y := 22.0 + row * 93.0
		var on_bench := row == 1
		_box(Rect2(0, y, 585, 84), LACQUER, GOLD if on_bench else Color(0.2, 0.3, 0.5), 2)
		for i in 6:
			var die := Rect2(14 + i * 80.0, y + 9, 66, 66)
			if on_bench:
				_box(die, GROOVE, Color(GOLD, 0.25), 1)
			else:
				_box(die, Color(0.8, 0.81, 0.84), STEEL, 2, 8)
				_box(die.grow(-12), Color(0.05, 0.05, 0.06), Color(0, 0, 0, 0), 0, 4)
				_text("4", die, 26, INK)
		var plate := Rect2(500, y + 9, 74, 66)
		_box(plate, Color(0.05, 0.07, 0.14), GOLD if on_bench else Color(0.25, 0.45, 0.8), 2)
		_text(str(row + 1), plate, 34, GOLD if on_bench else Color(0.3, 0.5, 0.9))

func _hit(col: int, row: int) -> Array:
	for k in 2:
		for cell: Array in STAMPS[k][1]:
			if cell[0] == col and cell[1] == row:
				return [k, cell[2]]
	return []

func _paint_board() -> void:
	# kein Schirm: sechs Spalten-Sockel direkt auf dem Deck, dazwischen offene Lichtkanäle
	for col in 6:
		var x := BOARD_X + col * PITCH
		_box(Rect2(x + 1, 0, CHANNEL - 2, BOARD_END + 14), GROOVE, Color(0.1, 0.2, 0.18), 1, 3)
		var socket := Rect2(x + CHANNEL - 3, -4, CELL + 6, BOARD_END + 4)
		_box(socket, LACQUER, BRASS, 2, 5)
		canvas.draw_arc(Vector2(x + CHANNEL + CELL * 0.5, SOUL * 0.5), 24, 0, TAU, 40, STEEL, 2.0)
		canvas.draw_arc(Vector2(x + CHANNEL + CELL * 0.5, SOUL * 0.5), 17, 0, TAU, 40, Color(STEEL, 0.4), 1.0)
		for row in 6:
			var rect := _cell_rect(col, row)
			var value := int(BASE[row][col])
			var fill := Color(0.06, 0.06, 0.07)
			var ink := INK
			var rim := Color(0.75, 0.78, 0.85)
			var hit := _hit(col, row)
			if not hit.is_empty() and not discharge:
				var tint: Color = STAMPS[hit[0]][0]
				rim = tint
				if hit[0] == 0:
					value += int(hit[1])
					ink = GREEN
				else:
					fill = Color(0.55, 0.2, 0.1)
					ink = Color(1.0, 0.85, 0.6)
			if discharge:
				fill = fill.lerp(VIOLET, 0.12 + 0.1 * ((col + row) % 3))
			if last_digit:
				value = value % 10
			_box(rect.grow(-3), fill, rim, 3 if not hit.is_empty() and not discharge else 2, 4)
			_text(str(value), rect, 30 if value < 100 else 24, ink)
		# Kantenstecker statt Nummernschild
		var plug := Rect2(x + CHANNEL + 4, PLUG_Y + 5, CELL - 8, 28)
		_box(plug, Color(0.08, 0.07, 0.04), BRASS, 1, 3)
		for finger in 7:
			canvas.draw_rect(Rect2(plug.position.x + 5 + finger * 8.6, plug.position.y + 16, 5, 10), GOLD)
		_text(str(col + 1), Rect2(plug.position, Vector2(plug.size.x, 16)), 12, GOLD)
	for row in 6:
		_text("S%d" % (row + 1), Rect2(BOARD_X - 34, GRID_Y + row * CELL, 30, CELL), 14, MUTED)

func _paint_slots() -> void:
	var names := ["Zahl · Kreuz", "Material · Winkel", "Sonder · Paar"]
	for k in 3:
		var tint: Color = STAMPS[k][0]
		var rect := _slot_rect(k)
		_box(rect.grow(6), LACQUER, STEEL, 2, 8)
		_box(rect, Color(0.02, 0.02, 0.03), tint, 2, 6)
		_text(str(k + 1), Rect2(rect.position + Vector2(-4, -30), Vector2(30, 20)), 16, MUTED, false)
		_text(names[k], Rect2(rect.position + Vector2(0, 78), Vector2(rect.size.x, 24)), 15, tint)
		var shape: Array = [[[1, 0], [0, 1], [1, 1], [2, 1], [1, 2]], [[0, 0], [0, 1], [1, 1]], [[0, 0], [1, 0]]][k]
		for cell: Array in shape:
			_box(Rect2(rect.position + Vector2(54 + int(cell[0]) * 22, 8 + int(cell[1]) * 22), Vector2(20, 20)),
				Color(tint, 0.8), tint, 1, 3)

func _tap(k: int) -> Vector2:
	var rect := _slot_rect(k)
	return Vector2(rect.get_center().x + (k - 1) * 10.0, rect.position.y - 6)

func _paint_comb() -> void:
	for k in 3:
		var tint: Color = STAMPS[k][0]
		var tap := _tap(k)
		var bus := _bus_y(k)
		if not STAMPS[k][2]:
			# gelegt, nicht geheftet: gedimmt bis an die Brettkante
			_wire([tap, Vector2(tap.x, bus), Vector2(tap.x - 60, bus)], tint, 0.25)
			canvas.draw_arc(Vector2(tap.x - 68, bus), 6, 0, TAU, 20, Color(tint, 0.6), 2.0)
			continue
		var cols := {}
		for cell: Array in STAMPS[k][1]:
			var top: float = min(float(cols.get(cell[0], 99)), float(cell[1]))
			cols[cell[0]] = top
		var left := tap.x
		var right := tap.x
		for col: int in cols:
			left = minf(left, _track_x(col, k))
			right = maxf(right, _track_x(col, k))
		_wire([tap, Vector2(tap.x, bus)], tint)
		_wire([Vector2(left, bus), Vector2(right, bus)], tint)
		for col: int in cols:
			var x := _track_x(col, k)
			var top_y := GRID_Y + int(cols[col]) * CELL + CELL * 0.5 + (k - 1) * 12.0
			_wire([Vector2(x, bus), Vector2(x, top_y)], tint)
		for cell: Array in STAMPS[k][1]:
			var x := _track_x(int(cell[0]), k)
			var y: float = GRID_Y + cell[1] * CELL + CELL * 0.5 + (k - 1) * 12.0
			var end := Vector2(BOARD_X + int(cell[0]) * PITCH + CHANNEL + 9, y)
			_wire([Vector2(x, y), end], tint)
			canvas.draw_circle(end, 5, tint)
			_text("S%d" % (cell[1] + 1), Rect2(BOARD_X - 34, GRID_Y + cell[1] * CELL, 30, CELL), 14, INK)

func _paint_matrix_lines() -> void:
	for k in 3:
		var tint: Color = STAMPS[k][0]
		var tap := _tap(k)
		var bus := _bus_y(k)
		if not STAMPS[k][2]:
			_wire([tap, Vector2(tap.x, bus), Vector2(tap.x - 60, bus)], tint, 0.25)
			continue
		var cols := {}
		var rows := {}
		for cell: Array in STAMPS[k][1]:
			cols[cell[0]] = true
			rows[cell[1]] = true
		var riser := BOARD_X - 44.0 - k * 8.0
		var left := riser
		var right := tap.x
		_wire([tap, Vector2(tap.x, bus)], tint)
		for col: int in cols:
			var x := BOARD_X + col * PITCH + CHANNEL + CELL * 0.5 + (k - 1) * 10.0
			right = maxf(right, x)
			_wire([Vector2(x, bus), Vector2(x, PLUG_Y + 30)], tint)
			canvas.draw_rect(Rect2(BOARD_X + col * PITCH + CHANNEL, 0, CELL, PLUG_Y), Color(tint, 0.13))
		var top_y := 999.0
		for row: int in rows:
			var y := GRID_Y + row * CELL + CELL * 0.5 + (k - 1) * 10.0
			top_y = minf(top_y, y)
			_wire([Vector2(riser, y), Vector2(BOARD_X - 4, y)], tint)
			canvas.draw_rect(Rect2(BOARD_X, GRID_Y + row * CELL, 6.0 * PITCH, CELL), Color(tint, 0.13))
			_text("S%d" % (row + 1), Rect2(BOARD_X - 34, GRID_Y + row * CELL, 30, CELL), 14, INK)
		_wire([Vector2(riser, bus), Vector2(riser, top_y)], tint)
		_wire([Vector2(left, bus), Vector2(right, bus)], tint)

func _paint_discharge() -> void:
	for k in 3:
		var tap := _tap(k)
		var bus := _bus_y(k)
		_wire([tap, Vector2(tap.x, bus)], VIOLET)
		_wire([Vector2(minf(tap.x, _track_x(0, k)), bus), Vector2(maxf(tap.x, _track_x(5, k)), bus)], VIOLET)
		for col in 6:
			var x := _track_x(col, k)
			_wire([Vector2(x, bus), Vector2(x, 6)], VIOLET, 0.75)

func _key(rect: Rect2, cap: Color, border: Color) -> void:
	_box(Rect2(rect.position + Vector2(5, 7), rect.size), Color(0, 0, 0, 0.55), Color(0, 0, 0, 0), 0, 10)
	_box(rect.grow(7), Color(0.1, 0.11, 0.13), STEEL, 2, 12)
	_box(rect, cap, border, 3, 8)

func _paint_keys() -> void:
	# drei eigene Bauteile auf dem Deck
	var rocker := Rect2(KEYS_X, 90, 290, 74)
	_box(Rect2(rocker.position + Vector2(5, 7), rocker.size), Color(0, 0, 0, 0.55), Color(0, 0, 0, 0), 0, 10)
	_box(rocker.grow(7), Color(0.1, 0.11, 0.13), STEEL, 2, 12)
	var halves := [Rect2(rocker.position, Vector2(145, 74)), Rect2(rocker.position + Vector2(145, 0), Vector2(145, 74))]
	var active := 1 if discharge else 0
	for i in 2:
		var on := i == active
		var tint := VIOLET if i == 1 else GOLD
		_box(halves[i], tint if on else Color(0.05, 0.05, 0.07), tint if on else Color(tint, 0.3), 2, 6)
		_text(["GENAU", "ENTLADEN"][i], Rect2(halves[i].position + Vector2(0, 8), Vector2(145, 30)), 20,
			Color(0.05, 0.04, 0.02) if on else Color(tint, 0.6))
		_text(["1 Ladung je Karte", "alle Ladungen"][i], Rect2(halves[i].position + Vector2(0, 40),
			Vector2(145, 22)), 12, Color(0.05, 0.04, 0.02) if on else MUTED)
	_text("KIPPSCHALTER", Rect2(KEYS_X, 62, 290, 18), 12, MUTED, false)

	var press := Rect2(KEYS_X, 214, 290, 150)
	var tint := VIOLET if discharge else GOLD
	_box(press.grow(16), Color(0.07, 0.07, 0.08), STEEL, 3, 14)
	for stripe in 9:
		canvas.draw_rect(Rect2(press.position.x - 12 + stripe * 36.0, press.position.y - 13, 18, 6), Color(tint, 0.7))
		canvas.draw_rect(Rect2(press.position.x - 12 + stripe * 36.0, press.end.y + 7, 18, 6), Color(tint, 0.7))
	_key(press, Color(tint.r * 0.16, tint.g * 0.16, tint.b * 0.16), tint)
	_text("ENTLADEN" if discharge else "PRÄGEN", Rect2(press.position + Vector2(0, 28), Vector2(290, 60)), 44, tint)
	_text("3 Karten · 3 Energie" if discharge else "2 Karten · Block 2", Rect2(press.position + Vector2(0, 98),
		Vector2(290, 26)), 17, INK)
	_text("SCHUTZTASTER", Rect2(KEYS_X, 180, 290, 18), 12, MUTED, false)

	var digit := Rect2(KEYS_X, 424, 290, 70)
	_key(digit, Color(0.04, 0.12, 0.14) if last_digit else Color(0.05, 0.05, 0.07), CYAN if last_digit else Color(CYAN, 0.35))
	canvas.draw_circle(digit.position + Vector2(26, 35), 8, CYAN if last_digit else Color(CYAN, 0.2))
	_text("ENDZIFFER", Rect2(digit.position + Vector2(44, 8), Vector2(240, 30)), 22,
		CYAN if last_digit else Color(CYAN, 0.6), false)
	_text("157 → 7   ·   " + ("AN" if last_digit else "AUS"), Rect2(digit.position + Vector2(44, 38), Vector2(240, 24)), 14,
		MUTED, false)
	_text("RASTTASTE", Rect2(KEYS_X, 396, 290, 18), 12, MUTED, false)

func _paint_side() -> void:
	# Ziffern-Matrix und Info-Schirm: getauscht unter dem Vorrat, sonst unter dem Brett
	var matrix := Rect2(0, 520, 330, 250) if swapped else Rect2(BOARD_X + CHANNEL, SLOT_Y - 6, 300, 124)
	var info := Rect2(350, 520, 235, 250) if swapped else Rect2(BOARD_X + CHANNEL + 320, SLOT_Y - 6, 222, 124)
	if swapped:
		info = Rect2(KEYS_X - 6, SLOT_Y - 6, 302, 124)
		matrix = Rect2(0, 520, 585, 250)
	_box(matrix, Color(0.03, 0.04, 0.07), Color(CYAN, 0.5), 2)
	_text("ZIFFERN-MATRIX", Rect2(matrix.position + Vector2(12, 4), Vector2(200, 22)), 13, MUTED, false)
	var step: float = minf((matrix.size.x - 24) / 10.0, (matrix.size.y - 34) / 6.0)
	for row in 6:
		for digit in 10:
			var lit := (digit * 7 + row * 3) % 5 < 2 and digit > 1 and digit < 9
			canvas.draw_rect(Rect2(matrix.position + Vector2(12 + digit * step, 30 + row * step),
				Vector2(step - 3, step - 3)), Color(CYAN, 0.55) if lit else Color(1, 1, 1, 0.06))
	_box(info, Color(0.05, 0.07, 0.16), Color(CYAN, 0.7), 2, 10)
	_text("Zahl · Kreuz" if not discharge else "Entladen", Rect2(info.position + Vector2(14, 8), Vector2(info.size.x, 30)),
		20, INK, false)
	_text("Spalten 2–4 · Reihen S1–S3" if not discharge else "9 + 4 + 1 Stempel · zufällig",
		Rect2(info.position + Vector2(14, 42), Vector2(info.size.x, 24)), 15, INK, false)
	_text("Rechtsklick dreht · Klick heftet" if not discharge else "Ergebnis unbekannt",
		Rect2(info.position + Vector2(14, 78), Vector2(info.size.x, 22)), 13, MUTED, false)

func _process(_delta: float) -> bool:
	frames += 1
	if frames == 20:
		root.get_texture().get_image().save_png(OUT + "1_B_kammbus_getauscht.png")
		_show("A", true, false, false, "A · ADRESSMATRIX  —  Scheiben unter dem Brett")
	if frames == 35:
		root.get_texture().get_image().save_png(OUT + "2_A_adressmatrix_getauscht.png")
		_show("B", false, false, false, "B · KAMMBUS  —  Scheiben bleiben unter dem Vorrat (Korridor)")
	if frames == 50:
		root.get_texture().get_image().save_png(OUT + "3_B_kammbus_korridor.png")
		_show("B", true, true, true, "B · ENTLADEN  +  ENDZIFFER an")
	if frames == 65:
		root.get_texture().get_image().save_png(OUT + "4_B_entladen_endziffer.png")
		return true
	return false
