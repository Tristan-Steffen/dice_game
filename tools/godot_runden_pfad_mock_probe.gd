extends SceneTree
## MOCK-UP zweier Runden-Pfade am Hub: AUFTRAGSBUCH (Reihenfolge der Verträge selbst legen)
## und LEITERBAHN (verzweigte Karte bis zum Boss). Flach, kein Spielcode. Aufruf:
##   Godot --path . --resolution 1600x900 --position 4000,2400 --quit-after 600 \
##     --script tools/godot_runden_pfad_mock_probe.gd
## Bilder: E:/Generated Images/Fumble/runden_pfad_mock_2026-12-11/

const OUT := "E:/Generated Images/Fumble/runden_pfad_mock_2026-12-11/"
const SIZE := Vector2(1600, 900)
const TEXT := Color("e8ebf1")
const MUTED := Color("9aa3b3")
const BONUS := Color("50fa7b")
const MALUS := Color("ff6b6b")
const GOLD := Color("ffbf3f")
const BOSS := Color("ff3b3b")
const MONEY := Color(0.47, 1.0, 0.6)
const ENERGY := Color(0.75, 0.55, 1.0)
const PANEL := Color("16212e")
const DECK := Color(0.03, 0.09, 0.07)
const TRACE := Color(0.2, 0.55, 0.42)
const NUMBER := Color(0.45, 0.95, 0.55)
const MATERIAL := Color(1.0, 0.5, 0.75)
const RUNE := Color(1.0, 0.85, 0.3)
const SPECIAL := Color(0.7, 0.6, 1.0)
const SOUL := Color(0.95, 0.97, 1.0)
const TIERS := [Color("6fd3ff"), Color("c48cff"), Color("ff5f6d"), Color("ffcc00"), Color(0.75, 0.55, 1.0), Color("8a95a1")]
const TIER_NAMES := ["Standardvertrag", "Risikovertrag", "Knebelvertrag"]
const KIND_SHORT := ["STANDARD", "RISIKO", "KNEBEL", "WETTE", "MARKT", "RUHE"]
const BLINDS := [520, 625, 750, 900, 1080]
const BOSS_BLIND := 1295

## [Stufe, Belohnung, Farbe, Stempel-Zellen, Boni, Malus, Blind-Aufschlag]
const CONTRACTS := [
	[0, "Zahl · Linie 3", NUMBER, [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0)], ["+$4 je Hand", "+1 Energie"], "Erste Hand zählt halb", 0.0],
	[1, "Material · Winkel", MATERIAL, [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1)], ["+2 Mult auf Paare"], "Blind +20 %", 0.2],
	[0, "Zahl · Paar", NUMBER, [Vector2i(0, 0), Vector2i(1, 0)], ["+$6 am Rundenende", "Nachschub gratis"], "Kein Schwarzmarkt", 0.0],
	[2, "Runen · Kreuz", RUNE, [Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(2, 1), Vector2i(1, 2)], [], "Nur 4 Hände · Blind +35 %", 0.35],
	[1, "Sonder · Verdoppler", SPECIAL, [Vector2i(0, 0)], ["+1 Energie je Fumble"], "Fumble kostet $5", 0.0],
]

## Karte je Runde: [Art, Belohnung, Farbe, Malus]
const NODES := [
	[[0, "Zahl", NUMBER, "kein Malus"], [0, "Material", MATERIAL, "1. Hand halb"], [1, "Runen", RUNE, "Blind +20 %"]],
	[[1, "Zahl", NUMBER, "Nur 4 Hände"], [0, "Sonder", SPECIAL, "Kein Nachschub"], [3, "Wette ×2", GOLD, "Einsatz Pflicht"]],
	[[2, "Seele", SOUL, "Blind +35 %"], [0, "Zahl", NUMBER, "kein Malus"], [1, "Material", MATERIAL, "Fumble −$5"]],
	[[5, "Ruhe", MUTED, "ohne Karte"], [2, "Runen", RUNE, "Nur 3 Hände"], [0, "Material", MATERIAL, "Kein Markt"]],
	[[1, "Sonder", SPECIAL, "Blind +20 %"], [4, "Markt", ENERGY, "Regal zu"], [2, "Seele", SOUL, "Blind +50 %"]],
]
const EDGES := [
	[Vector2i(0, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(1, 2), Vector2i(2, 2)],
	[Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(2, 1), Vector2i(2, 2)],
	[Vector2i(0, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(2, 1), Vector2i(2, 2)],
	[Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(1, 2), Vector2i(2, 2)],
]
const NODE := Vector2(116, 92)
const LANES := [230.0, 360.0, 490.0]

var frames := 0
var book: ColorRect
var board: ColorRect

func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	book = _page(PANEL)
	board = _page(DECK)
	_build_book()
	_build_board()
	board.visible = false

func _page(fill: Color) -> ColorRect:
	var page := ColorRect.new()
	page.color = fill
	page.size = SIZE
	root.add_child(page)
	return page

func _panel(host: Node, rect: Rect2, fill: Color, border: Color, width := 2, radius := 8) -> Panel:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = border
	box.set_border_width_all(width)
	box.set_corner_radius_all(radius)
	var panel := Panel.new()
	panel.add_theme_stylebox_override("panel", box)
	panel.position = rect.position
	panel.size = rect.size
	host.add_child(panel)
	return panel

func _label(host: Node, text: String, rect: Rect2, px: int, color: Color, centered := false, wrap := false) -> void:
	var label := Label.new()
	label.text = text
	label.position = rect.position
	label.size = rect.size
	label.add_theme_font_size_override("font_size", px)
	label.add_theme_color_override("font_color", color)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if centered:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if wrap:
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.clip_text = not wrap
	host.add_child(label)

func _num(value: int) -> String:
	var text := str(value)
	return text if value < 1000 else text.substr(0, text.length() - 3) + "." + text.substr(text.length() - 3)

func _blind(base: int, plus: float) -> int:
	return int(floor(base * (1.0 + plus) / 5.0)) * 5

func _header(host: Node, title: String, sub: String) -> void:
	_label(host, title, Rect2(40, 18, 900, 40), 30, TEXT)
	_label(host, sub, Rect2(40, 58, 1100, 30), 18, MUTED)
	_label(host, "$ 47", Rect2(1330, 22, 100, 36), 26, MONEY)
	_label(host, "Energie 3/5", Rect2(1420, 22, 160, 36), 22, ENERGY)

func _stamp(host: Node, at: Vector2, cells: Array, tint: Color, cell: float) -> void:
	for offset: Vector2i in cells:
		_panel(host, Rect2(at + Vector2(offset) * (cell + 2.0), Vector2(cell, cell)), Color(tint, 0.25), tint, 2, 3)

#region Auftragsbuch
func _build_book() -> void:
	_header(book, "AUFTRAGSBUCH · Akt 2", "Fünf Verträge, deine Reihenfolge. Der Blind wächst mit jedem Platz – wann spielst du den Knebel?")
	var wide := 240.0
	var gap := 16.0
	var placed := {0: 3, 1: 0}
	for i in 6:
		var x := 40.0 + i * (wide + gap)
		var slot := Rect2(x, 110, wide, 400)
		if i == 5:
			_boss_slot(slot)
			continue
		var hover := i == 2
		_panel(book, slot, Color(0, 0, 0, 0.25), GOLD if hover else Color(MUTED, 0.35), 3 if hover else 2, 10)
		_label(book, "RUNDE %d" % (i + 1), Rect2(x, 116, wide, 26), 18, TEXT, true)
		_label(book, "Grundblind %s" % _num(BLINDS[i]), Rect2(x, 140, wide, 22), 14, MUTED, true)
		var inner := Rect2(x + 8, 168, wide - 16, 280)
		if placed.has(i):
			var spec: Array = CONTRACTS[placed[i]]
			_contract(book, inner, spec, 1.0)
			_label(book, "Blind %s" % _num(_blind(BLINDS[i], spec[6])), Rect2(x, 456, wide, 44), 26, TIERS[spec[0]], true)
		elif hover:
			_contract(book, inner, CONTRACTS[1], 0.55)
			_label(book, "Blind %s" % _num(_blind(BLINDS[i], 0.2)), Rect2(x, 456, wide, 44), 26, GOLD, true)
		else:
			_label(book, "frei", inner, 22, Color(MUTED, 0.5), true)
			_label(book, "Blind ab %s" % _num(BLINDS[i]), Rect2(x, 456, wide, 44), 20, MUTED, true)
	_label(book, "OFFENE VERTRÄGE", Rect2(40, 530, 400, 28), 18, MUTED)
	_label(book, "Risikovertrag über Runde 3: Blind 900. In Runde 5 wären es 1.295.", Rect2(440, 530, 760, 28), 18, GOLD)
	var open := [1, 2, 4]
	for i in open.size():
		var rect := Rect2(40.0 + i * (wide + gap), 566, wide - 16, 280)
		_contract(book, rect, CONTRACTS[open[i]], 0.18 if i == 0 else 1.0)
		if i == 0:
			_label(book, "in der Hand", rect, 20, GOLD, true)
	_panel(book, Rect2(1180, 780, 380, 66), Color("26323f"), Color(MUTED, 0.5), 2, 10)
	_label(book, "Akt beginnen  (3 von 5 gelegt)", Rect2(1180, 780, 380, 66), 22, MUTED, true)
	_label(book, "Belohnung gibt es nur für geschaffte Runden.\nFrüh gespielt hilft eine Karte länger,\nspät gespielt ist ihr Malus teurer.",
		Rect2(820, 590, 740, 150), 20, MUTED, false, true)

func _contract(host: Node, rect: Rect2, spec: Array, alpha: float) -> void:
	var tint: Color = TIERS[spec[0]]
	var holder := Control.new()
	holder.position = rect.position
	holder.size = rect.size
	holder.modulate = Color(1, 1, 1, alpha)
	host.add_child(holder)
	var size := rect.size
	_panel(holder, Rect2(Vector2.ZERO, size), Color(0.04, 0.05, 0.07), tint, 3, 10)
	_label(holder, TIER_NAMES[spec[0]], Rect2(0, 6, size.x, 28), 19, tint, true)
	_panel(holder, Rect2(10, 40, size.x - 20, 84), Color(spec[2], 0.08), Color(spec[2], 0.6), 2, 6)
	_stamp(holder, Vector2(18, 50), spec[3], spec[2], 16.0)
	_label(holder, "Belohnung", Rect2(82, 44, size.x - 92, 20), 13, MUTED)
	_label(holder, String(spec[1]), Rect2(82, 64, size.x - 92, 52), 14, spec[2], false, true)
	var y := 134.0
	for bonus: String in spec[4]:
		_label(holder, bonus, Rect2(14, y, size.x - 28, 26), 16, BONUS)
		y += 28.0
	_label(holder, String(spec[5]), Rect2(14, y, size.x - 28, 50), 16, MALUS, false, true)
	_panel(holder, Rect2(10, size.y - 44, size.x - 20, 2), Color(MUTED, 0.4), Color(MUTED, 0.0), 0, 0)
	var plus: float = spec[6]
	_label(holder, "Blind", Rect2(14, size.y - 40, 80, 34), 15, MUTED)
	_label(holder, "+%d %%" % int(plus * 100.0) if plus > 0.0 else "normal", Rect2(size.x - 110, size.y - 40, 96, 34), 18,
		MALUS if plus > 0.0 else TEXT, true)

func _boss_slot(slot: Rect2) -> void:
	_panel(book, slot, Color(BOSS, 0.08), BOSS, 3, 10)
	_label(book, "BOSS-RUNDE", Rect2(slot.position.x, 116, slot.size.x, 26), 18, BOSS, true)
	_label(book, "steht fest", Rect2(slot.position.x, 140, slot.size.x, 22), 14, MUTED, true)
	_label(book, "Der Eintreiber", Rect2(slot.position.x, 190, slot.size.x, 34), 24, TEXT, true)
	_label(book, "Nur Drilling und\nbesser zählen.", Rect2(slot.position.x + 16, 236, slot.size.x - 32, 70), 17, MALUS, true, true)
	_label(book, "Belohnung", Rect2(slot.position.x, 330, slot.size.x, 22), 14, MUTED, true)
	_label(book, "Seele · Wolfram", Rect2(slot.position.x, 352, slot.size.x, 30), 20, SOUL, true)
	_label(book, "Blind %s" % _num(BOSS_BLIND), Rect2(slot.position.x, 456, slot.size.x, 44), 26, BOSS, true)
#endregion

#region Leiterbahn
func _column_x(col: int) -> float:
	return 150.0 + col * 255.0

func _build_board() -> void:
	_header(board, "LEITERBAHN · Akt 2", "Dein Signal läuft von links zum Boss. Jeder Knoten ist ein Vertrag – du siehst, was hinter ihm liegt.")
	for col in 5:
		_label(board, "RUNDE %d" % (col + 1), Rect2(_column_x(col) - 100, 110, 200, 26), 18, GOLD if col == 2 else TEXT, true)
		_label(board, "Blind %s" % _num(BLINDS[col]), Rect2(_column_x(col) - 100, 134, 200, 22), 14, MUTED, true)
	_label(board, "BOSS", Rect2(1340, 110, 200, 26), 18, BOSS, true)
	_label(board, "Blind %s" % _num(BOSS_BLIND), Rect2(1340, 134, 200, 22), 14, MUTED, true)
	var boss_left := Vector2(1365, LANES[1])
	for col in EDGES.size():
		for edge: Vector2i in EDGES[col]:
			var from := Vector2(_column_x(col) + NODE.x * 0.5, LANES[edge.x])
			var to := Vector2(_column_x(col + 1) - NODE.x * 0.5, LANES[edge.y])
			_trace(from, to, _edge_color(col, edge), 7.0 if _edge_lit(col, edge) else 4.0)
	for lane in 3:
		_trace(Vector2(_column_x(4) + NODE.x * 0.5, LANES[lane]), boss_left, Color(TRACE, 0.7), 4.0)
	for col in NODES.size():
		for lane in 3:
			_node(col, lane)
	_panel(board, Rect2(1365, 250, 150, 220), Color(BOSS, 0.12), BOSS, 4, 14)
	_label(board, "BOSS", Rect2(1365, 262, 150, 26), 18, BOSS, true)
	_label(board, "Der\nEintreiber", Rect2(1365, 292, 150, 60), 20, TEXT, true)
	_label(board, "Nur Drilling\nund besser", Rect2(1373, 356, 134, 54), 14, MALUS, true)
	_label(board, "Seele · Wolfram", Rect2(1365, 420, 150, 36), 15, SOUL, true)
	_detail()

func _edge_lit(col: int, edge: Vector2i) -> bool:
	return col == 0 and edge == Vector2i(1, 1)

func _edge_color(col: int, edge: Vector2i) -> Color:
	if _edge_lit(col, edge):
		return Color(0.45, 1.0, 0.95)
	if col == 1 and edge.x == 1:
		return GOLD
	if col < 2 or (col == 2 and edge.x == 2):
		return Color(TRACE, 0.22)
	return Color(TRACE, 0.7)

func _trace(from: Vector2, to: Vector2, tint: Color, wide: float) -> void:
	var slope := absf(to.y - from.y)
	var lead := maxf((to.x - from.x - slope) * 0.5, 0.0)
	var line := Line2D.new()
	line.points = PackedVector2Array([from, from + Vector2(lead, 0), Vector2(from.x + lead + slope, to.y), to])
	line.width = wide
	line.default_color = tint
	line.joint_mode = Line2D.LINE_JOINT_ROUND
	board.add_child(line)

func _node_alpha(col: int, lane: int) -> float:
	if col < 2:
		return 1.0 if lane == 1 else 0.25
	if col == 2 and lane == 2:
		return 0.3
	return 1.0 if col == 2 else 0.8

func _node(col: int, lane: int) -> void:
	var spec: Array = NODES[col][lane]
	var tint: Color = TIERS[spec[0]]
	var holder := Control.new()
	holder.position = Vector2(_column_x(col), LANES[lane]) - NODE * 0.5
	holder.size = NODE
	holder.modulate = Color(1, 1, 1, _node_alpha(col, lane))
	board.add_child(holder)
	var current := col == 1 and lane == 1
	var done := col == 0 and lane == 1
	var reachable := col == 2 and lane < 2
	if reachable or current:
		_panel(holder, Rect2(Vector2(-7, -7), NODE + Vector2(14, 14)), Color(GOLD, 0.0),
			Color(0.45, 1.0, 0.95) if current else GOLD, 3, 16)
	_panel(holder, Rect2(Vector2.ZERO, NODE), Color(0.02, 0.04, 0.04), tint, 3, 10)
	_label(holder, KIND_SHORT[spec[0]], Rect2(0, 4, NODE.x, 20), 13, tint, true)
	_panel(holder, Rect2(10, 28, 16, 22), Color(spec[2], 0.35), spec[2], 2, 3)
	_label(holder, String(spec[1]), Rect2(32, 26, NODE.x - 36, 26), 16, spec[2])
	_label(holder, String(spec[3]), Rect2(2, 58, NODE.x - 4, 28), 12, MUTED if spec[3].begins_with("kein") or spec[3].begins_with("ohne") else MALUS, true)
	if done:
		_label(holder, "geschafft", Rect2(0, NODE.y + 2, NODE.x, 20), 13, BONUS, true)
	if current:
		_label(holder, "du bist hier", Rect2(-20, NODE.y + 8, NODE.x + 40, 20), 14, Color(0.45, 1.0, 0.95), true)

func _detail() -> void:
	_panel(board, Rect2(40, 600, 700, 270), Color(0, 0, 0, 0.35), TIERS[2], 2, 10)
	_label(board, "Unter dem Zeiger · Runde 3", Rect2(60, 610, 500, 24), 15, MUTED)
	_label(board, "Knebelvertrag", Rect2(60, 634, 400, 36), 26, TIERS[2])
	_label(board, "Belohnung", Rect2(60, 680, 120, 26), 16, MUTED)
	_label(board, "Seelen-Karte (3 zur Wahl)", Rect2(180, 680, 400, 26), 18, SOUL)
	_label(board, "Malus", Rect2(60, 712, 120, 26), 16, MUTED)
	_label(board, "Blind +35 %  →  1.010", Rect2(180, 712, 400, 26), 18, MALUS)
	_label(board, "Führt zu", Rect2(60, 744, 120, 26), 16, MUTED)
	_label(board, "Ruhe  oder  Knebel · Runen", Rect2(180, 744, 500, 26), 18, TEXT)
	_label(board, "Der andere Weg (Standard · Zahl) führt in Runde 4 nur zum Knebel · Runen.", Rect2(60, 790, 660, 60), 16, MUTED, false, true)
	_panel(board, Rect2(770, 600, 790, 270), Color(0, 0, 0, 0.35), Color(MUTED, 0.4), 2, 10)
	_label(board, "Knoten", Rect2(790, 610, 300, 24), 15, MUTED)
	var legend := [[0, "Standard – kleiner Malus"], [1, "Risiko – bessere Karte"], [2, "Knebel – beste Karte, harter Malus"],
		[3, "Wette – doppelter Einsatz, doppelter Gewinn"], [4, "Markt – Schubfächer neu bestückt"], [5, "Ruhe – kein Malus, keine Karte"]]
	for i in legend.size():
		var at := Vector2(790.0 + (i % 2) * 385.0, 644.0 + (i / 2) * 40.0)
		_panel(board, Rect2(at, Vector2(22, 22)), Color(0.02, 0.04, 0.04), TIERS[legend[i][0]], 3, 5)
		_label(board, String(legend[i][1]), Rect2(at.x + 32, at.y - 3, 340, 28), 16, TEXT)
	_label(board, "Belohnung", Rect2(790, 772, 300, 24), 15, MUTED)
	var sorts := [["Zahl", NUMBER], ["Material", MATERIAL], ["Runen", RUNE], ["Sonder", SPECIAL], ["Seele", SOUL]]
	for i in sorts.size():
		var at := Vector2(790.0 + i * 150.0, 806.0)
		_panel(board, Rect2(at, Vector2(16, 22)), Color(sorts[i][1], 0.35), sorts[i][1], 2, 3)
		_label(board, String(sorts[i][0]), Rect2(at.x + 24, at.y - 3, 120, 28), 16, sorts[i][1])
#endregion

func _process(_delta: float) -> bool:
	frames += 1
	if frames == 30:
		root.get_texture().get_image().save_png(OUT + "auftragsbuch.png")
		book.visible = false
		board.visible = true
	if frames == 60:
		root.get_texture().get_image().save_png(OUT + "leiterbahn.png")
		return true
	return false
