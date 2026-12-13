extends SceneTree
## MOCK-UP: Karten als STEMPEL-KÖRPER 1:1 (Form = Körper), Magazin als BAND, Paket mit Sichtfenster.
## Flach, nichts davon ist Spielcode.
##   Godot --path . --resolution 1660x900 --position 4000,2400 --quit-after 300 \
##     --script tools/godot_stempel_form_mock_probe.gd
## Bilder: E:/Generated Images/Fumble/stempel_form_mock_2026-12-13/

const OUT := "E:/Generated Images/Fumble/stempel_form_mock_2026-12-13/"
const GOLD := Color(1.0, 0.72, 0.15)
const STEEL := Color(0.45, 0.48, 0.55)
const INK := Color(0.89, 0.9, 0.96)
const MUTED := Color(0.5, 0.56, 0.62)
const LACQUER := Color(0.035, 0.04, 0.055)
const GREEN := Color(0.45, 0.95, 0.55)
const PINK := Color(1.0, 0.5, 0.75)
const YELLOW := Color(1.0, 0.85, 0.3)
const ICE := Color(0.6, 0.85, 1.0)
const TINTS := [GREEN, PINK, YELLOW, ICE]
const RIMS := [GOLD, Color(1.0, 0.82, 0.92), Color(1.0, 0.85, 0.3, 0.75), Color(0.7, 0.78, 0.86)]
const SORTS := ["Zahl", "Material", "Rune", "Sonder"]
const NUMBERS := ["+2", "+3", "+5", "+1", "+4"]
const MATERIALS := ["RUB", "GLD", "OPL", "JAD"]
const SPECIALS := ["×2", "SPG", "→", "PRS"]

const P1 := [[0, 0]]
const PAAR := [[0, 0], [1, 0]]
const HOCH2 := [[0, 0], [0, 1]]
const LINIE3 := [[0, 0], [1, 0], [2, 0]]
const WINKEL := [[0, 0], [0, 1], [1, 1]]
const T4 := [[0, 0], [1, 0], [2, 0], [1, 1]]
const LINIE4 := [[0, 0], [1, 0], [2, 0], [3, 0]]
const KREUZ := [[1, 0], [0, 1], [1, 1], [2, 1], [1, 2]]
const HAKEN := [[0, 0], [0, 1], [0, 2], [1, 2], [2, 2]]
const X3 := [[0, 0], [2, 0], [1, 1], [0, 2], [2, 2]]
const BASE := [[4, 4, 4, 2, 4, 1], [2, 2, 152, 3, 2, 2], [3, 3, 3, 3, 3, 3], [4, 4, 4, 4, 24, 4],
	[5, 5, 5, 5, 5, 13], [6, 6, 6, 6, 6, 6]]

var frames := 0
var canvas: Control
var font: Font
var page := 0

func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	font = ThemeDB.fallback_font
	var back := ColorRect.new()
	back.color = Color(0.03, 0.09, 0.07)
	back.size = Vector2(1660, 900)
	root.add_child(back)
	canvas = Control.new()
	canvas.draw.connect(_paint)
	back.add_child(canvas)

func _ring(n: int) -> Array:
	var cells := []
	for y in n:
		for x in n:
			if x == 0 or y == 0 or x == n - 1 or y == n - 1:
				cells.append([x, y])
	return cells

func _check(n: int) -> Array:
	var cells := []
	for y in n:
		for x in n:
			if (x + y) % 2 == 0:
				cells.append([x, y])
	return cells

func _diag(n: int) -> Array:
	var cells := []
	for i in n:
		cells.append([i, i])
	return cells

func _mk(sort: int, shape: Array, charges := 1, cap := 1, built := 99) -> Dictionary:
	return {"sort": sort, "shape": shape, "charges": charges, "cap": cap, "built": built}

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

func _rune(rect: Rect2, kind: int, color: Color, width: float) -> void:
	var strokes := [
		[[[0.3, 0.8], [0.3, 0.2], [0.5, 0.45], [0.7, 0.2], [0.7, 0.8]]],
		[[[0.5, 0.85], [0.5, 0.15]], [[0.25, 0.2], [0.5, 0.5], [0.75, 0.2]]],
		[[[0.55, 0.15], [0.3, 0.4], [0.55, 0.6]], [[0.45, 0.4], [0.7, 0.62], [0.45, 0.85]]],
	]
	for stroke: Array in strokes[kind % 3]:
		var points := PackedVector2Array()
		for p: Array in stroke:
			points.append(rect.position + Vector2(float(p[0]), float(p[1])) * rect.size)
		canvas.draw_polyline(points, Color(color, color.a * 0.25), width * 3.0)
		canvas.draw_polyline(points, color, width)

func _face(rect: Rect2, sort: int, i: int, a: float) -> void:
	var c := rect.size.x
	var px := int(c * 0.34)
	match sort:
		0:
			canvas.draw_rect(rect, Color(0.03, 0.03, 0.04, a))
			canvas.draw_rect(rect.grow(-c * 0.08), Color(GREEN, 0.55 * a), false, 1.5)
			_text(NUMBERS[i % 5], rect, px, Color(GOLD, a))
		1:
			canvas.draw_rect(rect, Color(0.16, 0.07, 0.12, a))
			canvas.draw_rect(rect.grow(-c * 0.06), Color(PINK, 0.2 * a))
			for dx in 4:
				for dy in 4:
					canvas.draw_circle(rect.position + Vector2(dx + 0.5, dy + 0.5) * c * 0.25, c * 0.018,
						Color(1, 1, 1, 0.35 * a))
			_text(MATERIALS[i % 4], rect, int(c * 0.27), Color(1.0, 0.9, 0.95, a))
		2:
			canvas.draw_rect(rect, Color(0.085, 0.085, 0.095, a))
			_rune(rect, i, Color(YELLOW, a), c * 0.055)
		3:
			canvas.draw_rect(rect, Color(0.02, 0.05, 0.045, a))
			for t in 3:
				var y := rect.position.y + c * (0.2 + t * 0.3)
				canvas.draw_line(Vector2(rect.position.x + c * 0.1, y), Vector2(rect.end.x - c * 0.1, y),
					Color(0.2, 0.4, 0.36, 0.6 * a), 1.0)
			for corner: Vector2 in [Vector2(0.14, 0.14), Vector2(0.86, 0.14), Vector2(0.14, 0.86)]:
				canvas.draw_circle(rect.position + corner * c, c * 0.045, Color(GOLD, 0.8 * a))
			_text(SPECIALS[i % 4], rect, px, Color(ICE, a))

## Der Körper eines Stempels: Zellen ohne Fuge, EIN Umriß, Ladungs-Lampen auf der Ankerzelle.
func _piece(origin: Vector2, c: float, piece: Dictionary, flat := false, a := 1.0) -> void:
	var cells: Array = piece["shape"]
	var sort: int = piece["sort"]
	var tint: Color = TINTS[sort]
	var rim: Color = RIMS[sort]
	var has := {}
	for cell: Array in cells:
		has[Vector2i(int(cell[0]), int(cell[1]))] = true
	if not flat:
		for cell: Array in cells:
			canvas.draw_rect(Rect2(origin + Vector2(int(cell[0]), int(cell[1])) * c + Vector2(5, 7), Vector2(c, c)),
				Color(0, 0, 0, 0.4 * a))
	# Träger-Stege zwischen Zellen, die sich nur an der Ecke berühren
	for p: Vector2i in has:
		for d: Vector2i in [Vector2i(1, 1), Vector2i(-1, 1)]:
			if has.has(p + d) and not has.has(p + Vector2i(d.x, 0)) and not has.has(p + Vector2i(0, d.y)):
				canvas.draw_line(origin + (Vector2(p) + Vector2(0.5, 0.5)) * c,
					origin + (Vector2(p + d) + Vector2(0.5, 0.5)) * c, Color(tint if flat else STEEL, a), c * 0.14)
	for i in cells.size():
		var rect := Rect2(origin + Vector2(int(cells[i][0]), int(cells[i][1])) * c, Vector2(c, c))
		if flat:
			canvas.draw_rect(rect.grow(-1), Color(tint, 0.85 * a))
		elif i >= int(piece["built"]):
			canvas.draw_rect(rect.grow(-3), Color(tint, 0.1))
			canvas.draw_rect(rect.grow(-3), Color(tint, 0.5), false, 1.5)
		else:
			_face(rect, sort, i, a)
	if flat:
		return
	var w := maxf(2.0, c * 0.045)
	for p: Vector2i in has:
		var r := Rect2(origin + Vector2(p) * c, Vector2(c, c))
		var sides := [[Vector2i(0, -1), r.position, Vector2(r.end.x, r.position.y)],
			[Vector2i(1, 0), Vector2(r.end.x, r.position.y), r.end],
			[Vector2i(0, 1), Vector2(r.position.x, r.end.y), r.end],
			[Vector2i(-1, 0), r.position, Vector2(r.position.x, r.end.y)]]
		for side: Array in sides:
			if not has.has(p + (side[0] as Vector2i)):
				canvas.draw_line(side[1], side[2], Color(rim, 0.18 * a), w * 3.0)
				canvas.draw_line(side[1], side[2], Color(rim, rim.a * a), w)
	var anchor := Rect2(origin + Vector2(int(cells[0][0]), int(cells[0][1])) * c, Vector2(c, c))
	for k in int(piece["cap"]):
		canvas.draw_circle(anchor.end - Vector2(c * 0.14 + k * c * 0.17, c * 0.13), c * 0.055,
			Color(1, 1, 1, a) if k < int(piece["charges"]) else Color(0.25, 0.25, 0.28, a))

func _size(shape: Array) -> Vector2:
	var far := Vector2.ZERO
	for cell: Array in shape:
		far = far.max(Vector2(int(cell[0]) + 1, int(cell[1]) + 1))
	return far

func _paint() -> void:
	match page:
		0: _paint_pieces()
		1: _paint_bench()
		2: _paint_band()
		3: _paint_packs()

# --- 1 · die Körper ------------------------------------------------------------

func _old_card(at: Vector2, scale: float, tint: Color, shape: Array) -> void:
	var rect := Rect2(at, Vector2(5.18, 3.46) * scale)
	_box(rect, LACQUER, tint, 2, 5)
	var mini := rect.size.y * 0.8 / 3.0
	var size := _size(shape)
	var origin := rect.get_center() - size * mini * 0.5
	for cell: Array in shape:
		canvas.draw_rect(Rect2(origin + Vector2(int(cell[0]), int(cell[1])) * mini, Vector2(mini, mini)).grow(-1),
			Color(tint, 0.8))

func _paint_pieces() -> void:
	var c := 64.0
	_text("STEMPEL 1 : 1  —  die Form IST der Körper, Zelle = Brett-Zelle (1,92 Welt)", Rect2(40, 14, 1500, 36), 26, INK, false)
	var x := 40.0
	_text("HEUTE", Rect2(x, 70, 200, 20), 14, MUTED, false)
	_old_card(Vector2(x, 100), c / 1.92, GREEN, KREUZ)
	_text("Karte · 5,18 × 3,46 Welt", Rect2(x, 222, 200, 20), 13, MUTED, false)
	_text("Zelle im Druck 34 px", Rect2(x, 242, 200, 20), 13, MUTED, false)
	x += 5.18 * c / 1.92 + 60.0
	var top := [[_mk(0, P1, 3, 3), "Punkt"], [_mk(2, PAAR, 2, 2), "Paar"], [_mk(1, WINKEL, 1, 2), "Winkel"],
		[_mk(0, T4, 2, 2), "T-Stück"], [_mk(3, LINIE4, 1, 1), "Linie 4"], [_mk(0, KREUZ, 2, 3), "Kreuz"]]
	_text("NEU · 1 bis 5 Zellen: so groß wie die Karte heute oder kleiner", Rect2(x, 70, 900, 20), 14, MUTED, false)
	for entry: Array in top:
		var piece: Dictionary = entry[0]
		var size := _size(piece["shape"])
		_piece(Vector2(x, 100), c, piece)
		_text("%s · %s" % [SORTS[piece["sort"]], entry[1]], Rect2(x, 100 + size.y * c + 8, maxf(size.x * c, 150), 20), 13,
			TINTS[piece["sort"]], false)
		x += size.x * c + 42.0
	x = 40.0
	var y := 400.0
	_text("NEU · 3 × 3 und 4 × 4: lichte Muster statt voller Blöcke, über Eck mit Träger-Stegen", Rect2(x, y - 30, 1200, 20),
		14, MUTED, false)
	var low := [[_mk(1, _ring(3), 2, 2), "Ring 3×3 · 8 Zellen"], [_mk(2, X3, 1, 2), "Kreuzstich 3×3 · 5"],
		[_mk(0, _ring(4), 1, 1), "Ring 4×4 · 12 Zellen"], [_mk(3, _check(4), 1, 1), "Schachbrett 4×4 · 8"],
		[_mk(2, _diag(4), 3, 3), "Diagonale 4×4 · 4"]]
	for entry: Array in low:
		var piece: Dictionary = entry[0]
		var size := _size(piece["shape"])
		_piece(Vector2(x, y), c, piece)
		_text("%s · %s" % [SORTS[piece["sort"]], entry[1]], Rect2(x, y + size.y * c + 10, size.x * c, 20), 14,
			TINTS[piece["sort"]], false)
		x += size.x * c + 48.0
	_text("Onyx mit Goldziffer  ·  Quarz mit Punktgitter  ·  Basalt mit Futhark  ·  Platine mit Pads      "
		+ "Lampen auf der Ankerzelle = Ladungen", Rect2(40, 720, 1560, 24), 16, INK, false)
	_text("Zelle am Körper 72 Display-px statt 34 im Kartendruck — jede Wirkung liest doppelt so groß.",
		Rect2(40, 752, 1560, 24), 16, MUTED, false)

# --- 2 · auf der Bank ----------------------------------------------------------

func _paint_bench() -> void:
	var c := 72.0
	var board := Vector2(600, 110)
	_text("PRÄGEBANK  —  der Stempel liegt selbst auf dem Brett, als GLAS: jede Zelle zeigt ihr Ergebnis",
		Rect2(40, 14, 1580, 36), 26, INK, false)
	var laid := [[_mk(0, KREUZ, 2, 3), Vector2i(1, 0)], [_mk(1, WINKEL, 1, 2), Vector2i(4, 3)]]
	var hand := _mk(2, _ring(3), 2, 2)
	var hand_at := Vector2i(2, 2)
	var hits := {}
	for k in laid.size():
		var shape: Array = laid[k][0]["shape"]
		for i in shape.size():
			hits[(laid[k][1] as Vector2i) + Vector2i(int(shape[i][0]), int(shape[i][1]))] = [k, i]
	for col in 6:
		_text(str(col + 1), Rect2(board.x + col * c, board.y - 26, c, 20), 14, MUTED)
		for row in 6:
			var rect := Rect2(board + Vector2(col, row) * c, Vector2(c, c))
			var value := int(BASE[row][col])
			var ink := INK
			var fill := Color(0.06, 0.06, 0.07)
			var hit: Array = hits.get(Vector2i(col, row), [])
			if not hit.is_empty() and int(hit[0]) == 0:
				value += int(NUMBERS[int(hit[1]) % 5])
				ink = GREEN
				fill = Color(0.05, 0.11, 0.07)
			elif not hit.is_empty():
				fill = Color(0.3, 0.1, 0.18)
				ink = Color(1.0, 0.85, 0.92)
			_box(rect.grow(-3), fill, Color(0.75, 0.78, 0.85, 0.5), 2, 4)
			_text(str(value), rect, 30 if value < 100 else 24, ink)
	for row in 6:
		_text("S%d" % (row + 1), Rect2(board.x - 36, board.y + row * c, 30, c), 14, MUTED)
	for k in laid.size():
		var piece: Dictionary = laid[k][0]
		var at: Vector2i = laid[k][1]
		_glass(board + Vector2(at) * c, c, piece, 1.0)
		var first: Array = piece["shape"][0]
		var badge := board + (Vector2(at) + Vector2(int(first[0]) + 1, int(first[1]))) * c
		canvas.draw_circle(badge, 15, LACQUER)
		canvas.draw_arc(badge, 15, 0, TAU, 32, TINTS[piece["sort"]], 2.5)
		_text(str(k + 1), Rect2(badge - Vector2(15, 15), Vector2(30, 30)), 18, INK)
	# in der Hand: gehoben, Schatten auf den Zielzellen
	var lift := Vector2(-9, -12)
	for cell: Array in hand["shape"]:
		canvas.draw_rect(Rect2(board + (Vector2(hand_at) + Vector2(int(cell[0]), int(cell[1]))) * c, Vector2(c, c)),
			Color(0, 0, 0, 0.3))
	_glass(board + Vector2(hand_at) * c + lift, c, hand, 1.6)
	_text("in der Hand · Rechtsklick dreht · Klick heftet als 3", Rect2(board.x + 2 * c, board.y + 6 * c + 12, 420, 22), 15,
		YELLOW, false)

	_text("REIHENFOLGE", Rect2(40, 96, 300, 20), 14, MUTED, false)
	var rows := [[laid[0][0], "1 · Zahl · Kreuz", "Spalten 2–4 · S1–S3"], [laid[1][0], "2 · Material · Winkel", "Spalten 5–6 · S4–S5"],
		[hand, "3 · Rune · Ring 3×3", "in der Hand"]]
	for k in rows.size():
		var rect := Rect2(40, 124 + k * 104.0, 470, 92)
		var piece: Dictionary = rows[k][0]
		_box(rect, LACQUER, Color(TINTS[piece["sort"]], 0.7), 2)
		_piece(rect.position + Vector2(14, 14), 21, piece, true)
		_text(rows[k][1], Rect2(rect.position + Vector2(112, 12), Vector2(340, 28)), 20, INK, false)
		_text(rows[k][2], Rect2(rect.position + Vector2(112, 46), Vector2(340, 22)), 14, MUTED, false)
	_text("Die drei Scheiben der Walze werden zur Liste:", Rect2(40, 452, 470, 22), 15, MUTED, false)
	_text("was liegt, in welcher Folge. Ein Zug sortiert um.", Rect2(40, 474, 470, 22), 15, MUTED, false)

	var notes := ["LIEGT = GLAS", "Zelle zeigt das Ergebnis groß,", "die Wirkung als Marke oben links.", "",
		"ÜBERLAPPEN", "spätere Stempel liegen höher,", "ihr Umriß deckt den früheren.", "",
		"ENTLADEN", "Stempel bleiben in der Liste", "und feuern zufällig ins Brett."]
	for i in notes.size():
		var head: bool = i % 4 == 0
		_text(notes[i], Rect2(1110, 124 + i * 26.0, 500, 24), 17 if head else 15, GOLD if head else INK, false)
	var press := Rect2(1110, 440, 300, 110)
	_box(press.grow(10), Color(0.07, 0.07, 0.08), STEEL, 3, 14)
	_box(press, Color(0.16, 0.115, 0.024), GOLD, 3, 8)
	_text("PRÄGEN", Rect2(press.position + Vector2(0, 14), Vector2(300, 50)), 40, GOLD)
	_text("2 Stempel · Block 2", Rect2(press.position + Vector2(0, 72), Vector2(300, 24)), 16, INK)

func _glass(origin: Vector2, c: float, piece: Dictionary, glow: float) -> void:
	var sort: int = piece["sort"]
	var tint: Color = TINTS[sort]
	var has := {}
	var cells: Array = piece["shape"]
	for cell: Array in cells:
		has[Vector2i(int(cell[0]), int(cell[1]))] = true
	for i in cells.size():
		var rect := Rect2(origin + Vector2(int(cells[i][0]), int(cells[i][1])) * c, Vector2(c, c))
		canvas.draw_rect(rect, Color(tint, 0.1 * glow))
		var tag := Rect2(rect.position + Vector2(4, 4), Vector2(c * 0.36, c * 0.26))
		_box(tag, Color(0, 0, 0, 0.75), Color(tint, 0.8), 1, 3)
		match sort:
			0: _text(NUMBERS[i % 5], tag, 13, GOLD)
			1: _text(MATERIALS[i % 4], tag, 10, PINK)
			2: _rune(tag, i, YELLOW, 1.5)
			3: _text(SPECIALS[i % 4], tag, 12, ICE)
	for p: Vector2i in has:
		var r := Rect2(origin + Vector2(p) * c, Vector2(c, c))
		var sides := [[Vector2i(0, -1), r.position, Vector2(r.end.x, r.position.y)],
			[Vector2i(1, 0), Vector2(r.end.x, r.position.y), r.end],
			[Vector2i(0, 1), Vector2(r.position.x, r.end.y), r.end],
			[Vector2i(-1, 0), r.position, Vector2(r.position.x, r.end.y)]]
		for side: Array in sides:
			if not has.has(p + (side[0] as Vector2i)):
				canvas.draw_line(side[1], side[2], Color(tint, 0.2), 12.0)
				canvas.draw_line(side[1], side[2], tint, 3.5)

# --- 3 · das Band --------------------------------------------------------------

func _paint_band() -> void:
	var c := 60.0
	var at := Vector2(80, 110)
	var high := 4.5 * c
	_text("MAGAZIN als BAND  —  Stempel 1 : 1, von selbst gepackt, rollt seitwärts",
		Rect2(40, 14, 1580, 36), 26, INK, false)
	_text("NEU · gleicher Grundriß wie das Magazin heute (25 × 4,5 Zellen), 0,3 Zellen Luft zwischen den Körpern",
		Rect2(at.x, at.y - 32, 1200, 20), 14, MUTED, false)
	_box(Rect2(at - Vector2(10, 10), Vector2(25 * c + 20, high + 20)), LACQUER, STEEL, 2, 6)
	var sections := [[0.0, 10.2, 6], [10.5, 5.9, 5], [16.7, 7.6, 3], [24.6, 0.4, 4]]
	for s in sections.size():
		var x0 := at.x + float(sections[s][0]) * c
		var wide := float(sections[s][1]) * c
		if s > 0:
			canvas.draw_line(Vector2(x0 - 0.15 * c, at.y - 10), Vector2(x0 - 0.15 * c, at.y + high + 10), STEEL, 3.0)
		canvas.draw_rect(Rect2(x0, at.y + high + 18, wide - 12, 3), TINTS[s])
		if s < 3:
			_text("%s %d" % [SORTS[s], int(sections[s][2])], Rect2(x0, at.y + high + 26, wide, 24), 17, TINTS[s], false)
	var lay := [
		[_mk(0, _ring(4), 1, 1), 0.0, 0.25], [_mk(0, KREUZ, 2, 3), 4.3, 0.0], [_mk(0, PAAR, 1, 2), 4.3, 3.3],
		[_mk(0, P1, 3, 3), 6.6, 3.3], [_mk(0, WINKEL, 2, 2), 7.9, 0.0], [_mk(0, PAAR, 2, 2), 7.9, 2.3],
		[_mk(1, _ring(3), 2, 2), 10.5, 0.0], [_mk(1, LINIE3, 1, 1), 10.5, 3.3], [_mk(1, WINKEL, 1, 2), 13.8, 0.0],
		[_mk(1, HOCH2, 2, 2), 13.8, 2.3], [_mk(1, P1, 1, 1), 15.1, 2.3],
		[_mk(2, _diag(4), 3, 3), 16.7, 0.25], [_mk(2, X3, 1, 2), 21.0, 0.0], [_mk(2, PAAR, 2, 2), 21.0, 3.3],
		[_mk(3, _check(4), 1, 1), 24.6, 0.25],
	]
	for entry: Array in lay:
		_piece(at + Vector2(float(entry[1]), float(entry[2])) * c, c, entry[0])
	# das Band läuft rechts unter die Fassung weiter
	canvas.draw_rect(Rect2(at.x + 25 * c, at.y - 12, 200, high + 24), Color(0.03, 0.09, 0.07))
	canvas.draw_line(Vector2(at.x + 25 * c + 9, at.y - 10), Vector2(at.x + 25 * c + 9, at.y + high + 10), STEEL, 2.0)
	_text("Sonder ›", Rect2(at.x + 25 * c - 80, at.y + high + 26, 90, 24), 17, ICE, false)
	var rail := Rect2(at.x, at.y + high + 62, 25 * c, 8)
	_box(rail, Color(0, 0, 0, 0.6), Color(0, 0, 0, 0), 0, 4)
	_box(Rect2(rail.position, Vector2(rail.size.x * 0.82, 8)), Color(STEEL, 0.9), Color(0, 0, 0, 0), 0, 4)
	_text("14 Stempel ganz im Fenster, davon zwei 4 × 4 und drei 3 × 3   ·   die Sorte bleibt der Platz: vier Abschnitte, so breit wie ihr Bestand",
		Rect2(at.x, rail.end.y + 12, 1500, 22), 15, INK, false)

	var scale := c / 1.92
	var old := Vector2(80, 590)
	_text("HEUTE · vier Trays, je vier Karten sichtbar (16), im selben Maßstab", Rect2(old.x, old.y - 32, 900, 20), 14,
		MUTED, false)
	var shapes := [KREUZ, T4, PAAR, WINKEL]
	for tray in 4:
		var rect := Rect2(old + Vector2(tray * 12.1 * scale, 0), Vector2(11.78, 8.76) * scale)
		_box(rect, LACQUER, Color(TINTS[tray], 0.5), 2, 5)
		for i in 4:
			_old_card(rect.position + Vector2(8 + (i % 2) * 5.5 * scale, 6 + (i / 2) * 3.82 * scale), scale * 0.98,
				TINTS[tray], shapes[(i + tray) % 4])
		_text(SORTS[tray], Rect2(rect.position.x, rect.end.y - 22, rect.size.x, 20), 13, TINTS[tray])

# --- 4 · Paket und Öffnung -----------------------------------------------------

func _paint_packs() -> void:
	_text("PAKET  —  die Hülle bleibt gleich groß, ihr Sichtfenster zeigt die Form; die Öffnung fertigt 1 : 1",
		Rect2(40, 14, 1580, 36), 26, INK, false)
	var packs := [[0, "Zahlen-Paket", "Standard", "bis 3 Zellen", INK, T4.slice(0, 3)],
		[1, "Material-Paket", "EDEL", "bis 3 × 3", Color(0.8, 0.84, 0.9), _ring(3)],
		[2, "Runen-Paket", "ROYAL", "bis 4 × 4", GOLD, _ring(4)]]
	_text("AUSLAGE", Rect2(40, 76, 200, 20), 14, MUTED, false)
	for k in packs.size():
		var sort: int = packs[k][0]
		var tint: Color = TINTS[sort]
		var rect := Rect2(40, 104 + k * 196.0, 300, 172)
		_box(Rect2(rect.position + Vector2(5, 7), rect.size), Color(0, 0, 0, 0.5), Color(0, 0, 0, 0), 0, 8)
		_box(rect, [Color(0.5, 0.42, 0.28), Color(0.07, 0.07, 0.09), Color(0.11, 0.11, 0.12)][k],
			Color(tint, 0.8), 2, 8)
		var window := Rect2(rect.position + Vector2(14, 14), Vector2(116, 116))
		_box(window, Color(0.01, 0.015, 0.02), packs[k][4], 2, 4)
		var shape: Array = packs[k][5]
		var size := _size(shape)
		var mini := 100.0 / 4.0
		_piece(window.get_center() - size * mini * 0.5, mini, _mk(sort, shape), true)
		_text("SICHTFENSTER", Rect2(window.position.x, window.end.y + 4, 116, 16), 10,
			Color(0.1, 0.08, 0.05) if k == 0 else MUTED)
		var dark: bool = k == 0
		_text(packs[k][1], Rect2(rect.position + Vector2(144, 16), Vector2(150, 26)), 18,
			Color(0.08, 0.06, 0.03) if dark else INK, false)
		_text(packs[k][3], Rect2(rect.position + Vector2(144, 46), Vector2(150, 22)), 15,
			Color(0.15, 0.12, 0.06) if dark else tint, false)
		_text("3 Optionen · 1 Wahl", Rect2(rect.position + Vector2(144, 72), Vector2(150, 20)), 12,
			Color(0.2, 0.16, 0.1) if dark else MUTED, false)
		var sash := Rect2(rect.end - Vector2(104, 38), Vector2(96, 28))
		_box(sash, Color(0, 0, 0, 0.7), packs[k][4], 2, 3)
		_text(packs[k][2], sash, 14, packs[k][4])
	_text("Die Güte öffnet die Größe.", Rect2(40, 700, 300, 22), 15, INK, false)
	_text("Das Fenster zeigt die vorderste Form", Rect2(40, 724, 320, 22), 14, MUTED, false)
	_text("als Druck — den Körper fertigt die Öffnung.", Rect2(40, 746, 320, 22), 14, MUTED, false)

	var c := 72.0
	var page_rect := Rect2(400, 76, 1220, 770)
	_box(page_rect, Color(0.04, 0.06, 0.12, 0.9), Color(0.3, 0.5, 0.9, 0.7), 2, 10)
	_text("Runen-Paket · Royal", Rect2(page_rect.position + Vector2(26, 14), Vector2(500, 34)), 26, INK, false)
	_text("Wähle 1 von 3", Rect2(page_rect.position + Vector2(460, 14), Vector2(300, 34)), 22, GOLD)
	var options := [[_mk(2, _ring(4), 1, 1), "Ring 4 × 4 · 12 Zellen", "1 Ladung"],
		[_mk(2, X3, 2, 2), "Kreuzstich 3 × 3 · 5 Zellen", "2 Ladungen"],
		[_mk(2, HAKEN, 3, 3, 3), "Haken · 5 Zellen", "wird gefertigt …"]]
	for k in 3:
		var bay := Rect2(page_rect.position + Vector2(26 + k * 398.0, 70), Vector2(372, 500))
		var picked: bool = k == 0
		_box(bay, LACQUER, GOLD if picked else Color(YELLOW, 0.35), 3 if picked else 2, 8)
		var field := Rect2(bay.position + Vector2(42, 30), Vector2(4 * c, 4 * c))
		for col in 5:
			for row in 5:
				canvas.draw_circle(field.position + Vector2(col, row) * c, 1.5, Color(1, 1, 1, 0.16))
		var piece: Dictionary = options[k][0]
		var size := _size(piece["shape"])
		var origin := field.position + ((Vector2(4, 4) - size) * 0.5).floor() * c
		_piece(origin, c, piece)
		if k == 2:
			var scan := origin.y + 1.0 * c
			canvas.draw_line(Vector2(field.position.x - 10, scan), Vector2(field.end.x + 10, scan), Color(YELLOW, 0.9), 2.0)
			canvas.draw_line(Vector2(field.position.x - 10, scan), Vector2(field.end.x + 10, scan), Color(YELLOW, 0.2), 10.0)
		_text(options[k][1], Rect2(bay.position + Vector2(0, 350), Vector2(372, 28)), 19, INK)
		_text("Echo · Schild · Ernte", Rect2(bay.position + Vector2(0, 386), Vector2(372, 24)), 15, YELLOW)
		_text(options[k][2], Rect2(bay.position + Vector2(0, 420), Vector2(372, 24)), 15, MUTED)
		if picked:
			_text("GEWÄHLT", Rect2(bay.position + Vector2(0, 456), Vector2(372, 24)), 15, GOLD)
	var info := Rect2(page_rect.position + Vector2(26, 596), Vector2(760, 148))
	_box(info, Color(0.05, 0.07, 0.16), Color(0.3, 0.85, 0.95, 0.7), 2, 10)
	_text("Ring 4 × 4", Rect2(info.position + Vector2(18, 12), Vector2(700, 30)), 22, INK, false)
	_text("12 Zellen um ein freies Feld von 2 × 2 · 9 Lagen auf dem Brett, 4 Drehungen", Rect2(info.position + Vector2(18, 50),
		Vector2(720, 24)), 16, INK, false)
	_text("Im Magazin: Rune 4 · belegt 16 Zellen des Bandes", Rect2(info.position + Vector2(18, 86), Vector2(720, 22)), 14,
		MUTED, false)
	var take := Rect2(page_rect.position + Vector2(812, 596), Vector2(382, 68))
	_box(take, Color(0.16, 0.115, 0.024), GOLD, 3, 8)
	_text("Nehmen", take, 26, GOLD)
	var mix := Rect2(page_rect.position + Vector2(812, 676), Vector2(382, 68))
	_box(mix, Color(0.06, 0.04, 0.1), Color(0.66, 0.45, 1.0), 2, 8)
	_text("Neu mischen · 1 Energie", mix, 20, Color(0.66, 0.45, 1.0))

func _process(_delta: float) -> bool:
	frames += 1
	var names := ["1_stempel_koerper.png", "2_praegebank.png", "3_magazin_band.png", "4_paket_oeffnung.png"]
	if frames >= 20 and (frames - 20) % 15 == 0:
		root.get_texture().get_image().save_png(OUT + names[page])
		page += 1
		if page >= names.size():
			return true
		canvas.queue_redraw()
	return false
