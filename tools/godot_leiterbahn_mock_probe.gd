extends SceneTree
## MOCK-UP der LEITERBAHN hochkant im Hub-Format: Start unten, Boss oben; Knoten zahlen
## AKT-BONI, der Boss macht einen davon dauerhaft. Flach, kein Spielcode. Aufruf:
##   Godot --path . --resolution 1280x720 --position 4000,2400 --quit-after 600 \
##     --script tools/godot_leiterbahn_mock_probe.gd
## Bild: E:/Generated Images/Fumble/runden_pfad_mock_2026-12-11/leiterbahn_hochkant.png

const OUT := "E:/Generated Images/Fumble/runden_pfad_mock_2026-12-11/"
const SIZE := Vector2(1000, 1180)
const TEXT := Color("e8ebf1")
const MUTED := Color("9aa3b3")
const BONUS := Color("50fa7b")
const MALUS := Color("ff6b6b")
const GOLD := Color("ffbf3f")
const BOSS := Color("ff3b3b")
const SIGNAL := Color(0.45, 1.0, 0.95)
const MONEY := Color(0.47, 1.0, 0.6)
const ENERGY := Color(0.75, 0.55, 1.0)
const DECK := Color(0.03, 0.09, 0.07)
const TRACE := Color(0.2, 0.55, 0.42)
const MATERIAL := Color(1.0, 0.5, 0.75)
const RUNE := Color(1.0, 0.85, 0.3)
const SPECIAL := Color(0.7, 0.6, 1.0)
const SOUL := Color(0.95, 0.97, 1.0)
const TIERS := [Color("6fd3ff"), Color("c48cff"), Color("ff5f6d"), Color("ffcc00"), Color(0.75, 0.55, 1.0), Color("8a95a1")]
const KIND_SHORT := ["STANDARD", "RISIKO", "KNEBEL", "WETTE", "MARKT", "RUHE"]
const BLINDS := [520, 625, 750, 900, 1080]

## Je Runde (unten zuerst) drei Knoten: [Art, Gewinn, Farbe, Malus]
const NODES := [
	[[0, "+$3 je Hand", BONUS, "kein Malus"], [0, "+2 Mult auf Paare", BONUS, "1. Hand halb"], [1, "Erster Fumble frei", BONUS, "Blind +20 %"]],
	[[1, "+15 Basis je Straße", BONUS, "Akt: nur 4 Hände"], [0, "+1 Energie je Runde", BONUS, "Kein Nachschub"], [3, "Wette ×2", GOLD, "Einsatz Pflicht"]],
	[[2, "×1,5 Mult auf Paare", BONUS, "Akt: Blind +10 %"], [0, "+2 Mult auf Paare", BONUS, "kein Malus"], [1, "Fumble zahlt $4", BONUS, "Fumble −$5"]],
	[[5, "Ruhe", MUTED, "kein Gewinn"], [2, "Karte: Runen · Kreuz", RUNE, "Akt: Blind +10 %"], [0, "Karte: Material", MATERIAL, "Kein Markt"]],
	[[1, "Karte: Sonder ×2", SPECIAL, "Blind +20 %"], [4, "Markt neu bestückt", ENERGY, "Regal zu"], [2, "Karte: Seele", SOUL, "Blind +50 %"]],
]
const EDGES := [
	[Vector2i(0, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(1, 2), Vector2i(2, 2)],
	[Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(2, 1), Vector2i(2, 2)],
	[Vector2i(0, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(2, 1), Vector2i(2, 2)],
	[Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(1, 2), Vector2i(2, 2)],
]
const NODE := Vector2(240, 76)
const LANES := [230.0, 520.0, 810.0]
const PITCH := 140.0
const PORT := 50.0

var frames := 0
var board: ColorRect
var stage: SubViewport

func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	board = ColorRect.new()
	board.color = DECK
	board.size = SIZE
	stage = SubViewport.new()
	stage.size = Vector2i(SIZE)
	stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(stage)
	stage.add_child(board)
	_label("LEITERBAHN · Akt 2", Rect2(24, 12, 600, 36), 28, TEXT)
	_label("Unten startest du, oben wartet der Boss.", Rect2(24, 48, 600, 24), 16, MUTED)
	_label("$ 47", Rect2(760, 16, 90, 32), 24, MONEY)
	_label("Energie 3/5", Rect2(850, 16, 140, 32), 19, ENERGY)
	for row in EDGES.size():
		for edge: Vector2i in EDGES[row]:
			_trace(LANES[edge.x], _row_y(row) - NODE.y * 0.5, LANES[edge.y], edge.y - edge.x, _edge_color(row, edge),
				7.0 if row == 0 and edge == Vector2i(1, 1) else 4.0)
	for lane in 3:
		_trace(LANES[lane], _row_y(4) - NODE.y * 0.5, 520.0 + (lane - 1) * 90.0, 1 - lane, Color(TRACE, 0.7), 4.0, false)
	for row in NODES.size():
		_label("RUNDE %d" % (row + 1), Rect2(8, _row_y(row) - 22, 96, 22), 14, GOLD if row == 2 else TEXT)
		_label("Blind %s" % _num(BLINDS[row]), Rect2(8, _row_y(row), 96, 20), 13, MUTED)
		for lane in 3:
			_node(row, lane)
	_boss()
	_detail()

func _row_y(row: int) -> float:
	return 830.0 - row * PITCH

func _num(value: int) -> String:
	var text := str(value)
	return text if value < 1000 else text.substr(0, text.length() - 3) + "." + text.substr(text.length() - 3)

func _panel(host: Node, rect: Rect2, fill: Color, border: Color, width := 2, radius := 8) -> void:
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

func _label(text: String, rect: Rect2, px: int, color: Color, centered := false, host: Node = null) -> void:
	var label := Label.new()
	label.text = text
	label.position = rect.position
	label.size = rect.size
	label.add_theme_font_size_override("font_size", px)
	label.add_theme_color_override("font_color", color)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if centered:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	(host if host else board).add_child(label)

func _edge_color(row: int, edge: Vector2i) -> Color:
	if row == 0 and edge == Vector2i(1, 1):
		return SIGNAL
	if row == 1 and edge.x == 1:
		return GOLD
	if row < 2 or (row == 2 and edge.x == 2):
		return Color(TRACE, 0.22)
	return Color(TRACE, 0.7)

## Zwei Spuren je Lücke: nach rechts die untere, nach links die obere - Kreuzungen bleiben lesbar.
func _trace(from_x: float, from_y: float, to_x: float, side: int, tint: Color, wide: float, ported := true) -> void:
	var gap := PITCH - NODE.y
	var start := Vector2(from_x + side * PORT, from_y)
	var finish := Vector2(to_x - (side * PORT if ported else 0.0), from_y - gap)
	var points := PackedVector2Array([start])
	if side != 0:
		var track := from_y - (27.0 if side > 0 else 37.0)
		points.append(Vector2(start.x, track + 17.0))
		points.append(Vector2(start.x + side * 17.0, track))
		points.append(Vector2(finish.x - side * 17.0, track))
		points.append(Vector2(finish.x, track - 17.0))
	points.append(finish)
	var line := Line2D.new()
	line.points = points
	line.width = wide
	line.default_color = tint
	line.joint_mode = Line2D.LINE_JOINT_ROUND
	board.add_child(line)

func _node_alpha(row: int, lane: int) -> float:
	if row < 2:
		return 1.0 if lane == 1 else 0.25
	if row == 2 and lane == 2:
		return 0.3
	return 1.0 if row == 2 else 0.8

func _node(row: int, lane: int) -> void:
	var spec: Array = NODES[row][lane]
	var tint: Color = TIERS[spec[0]]
	var holder := Control.new()
	holder.position = Vector2(LANES[lane], _row_y(row)) - NODE * 0.5
	holder.size = NODE
	holder.modulate = Color(1, 1, 1, _node_alpha(row, lane))
	board.add_child(holder)
	var current := row == 1 and lane == 1
	if current or (row == 2 and lane < 2):
		_panel(holder, Rect2(Vector2(-6, -6), NODE + Vector2(12, 12)), Color(GOLD, 0.0), SIGNAL if current else GOLD, 3, 14)
	_panel(holder, Rect2(Vector2.ZERO, NODE), Color(0.02, 0.04, 0.04), tint, 3, 9)
	var quiet := String(spec[3]).begins_with("kein")
	_label(KIND_SHORT[spec[0]], Rect2(12, 4, 100, 20), 12, tint, false, holder)
	_label("geschafft" if row == 0 and lane == 1 else ("du bist hier" if current else ""), Rect2(120, 4, 108, 20), 12,
		BONUS if row == 0 else SIGNAL, false, holder)
	_label(String(spec[1]), Rect2(12, 22, NODE.x - 20, 28), 18, spec[2], false, holder)
	_label(String(spec[3]), Rect2(12, 50, NODE.x - 20, 20), 13, MUTED if quiet else MALUS, false, holder)

func _boss() -> void:
	var rect := Rect2(250, 84, 540, 110)
	_panel(board, rect, Color(0.16, 0.05, 0.05), BOSS, 4, 14)
	_label("BOSS · Blind 1.295", Rect2(270, 90, 300, 24), 15, BOSS)
	_label("Der Eintreiber", Rect2(270, 114, 300, 36), 26, TEXT)
	_label("Nur Drilling und besser zählen", Rect2(270, 154, 300, 28), 16, MALUS)
	_label("Beute", Rect2(580, 90, 200, 24), 14, MUTED)
	_label("1 Akt-Bonus wird dauerhaft", Rect2(580, 116, 210, 28), 16, GOLD)
	_label("Seele · Wolfram", Rect2(580, 146, 200, 28), 16, SOUL)

func _detail() -> void:
	_panel(board, Rect2(20, 896, 470, 264), Color(0, 0, 0, 0.35), TIERS[2], 2, 10)
	_label("Unter dem Zeiger · Runde 3", Rect2(38, 904, 400, 22), 14, MUTED)
	_label("Knebelvertrag", Rect2(38, 926, 400, 34), 24, TIERS[2])
	_label("Akt-Bonus", Rect2(38, 972, 100, 24), 15, MUTED)
	_label("×1,5 Mult auf Paare", Rect2(140, 972, 340, 24), 17, BONUS)
	_label("gilt 4 Runden, bis nach dem Boss", Rect2(140, 996, 340, 22), 14, MUTED)
	_label("Malus", Rect2(38, 1030, 100, 24), 15, MUTED)
	_label("Blind +10 %", Rect2(140, 1030, 340, 24), 17, MALUS)
	_label("bleibt den ganzen Akt, auch am Boss", Rect2(140, 1054, 340, 22), 14, MUTED)
	_label("Führt zu", Rect2(38, 1090, 100, 24), 15, MUTED)
	_label("Ruhe  oder  Knebel · Runen", Rect2(140, 1090, 340, 24), 17, TEXT)
	_label("Passt zu: +2 Mult auf Paare", Rect2(38, 1124, 430, 24), 14, GOLD)
	_panel(board, Rect2(510, 896, 470, 264), Color(0, 0, 0, 0.35), Color(MUTED, 0.4), 2, 10)
	_label("AKTIV IN DIESEM AKT", Rect2(528, 904, 400, 22), 14, MUTED)
	_label("+2 Mult auf Paare", Rect2(528, 932, 300, 26), 17, BONUS)
	_label("Runde 1", Rect2(860, 932, 100, 26), 14, MUTED)
	_label("+1 Energie je Runde", Rect2(528, 962, 300, 26), 17, BONUS)
	_label("Runde 2", Rect2(860, 962, 100, 26), 14, MUTED)
	_label("1. Hand zählt halb", Rect2(528, 992, 300, 26), 17, Color(MALUS, 0.45))
	_label("vorbei", Rect2(860, 992, 100, 26), 14, MUTED)
	_panel(board, Rect2(528, 1034, 434, 2), Color(MUTED, 0.4), Color(MUTED, 0.0), 0, 0)
	_label("DAUERHAFT", Rect2(528, 1044, 400, 22), 14, MUTED)
	_label("+$3 je Hand", Rect2(528, 1072, 300, 26), 17, GOLD)
	_label("Boss Akt 1", Rect2(860, 1072, 100, 26), 14, MUTED)
	_label("Nach dem Boss enden alle Akt-Boni – einen behältst du.", Rect2(528, 1124, 440, 24), 14, MUTED)

func _process(_delta: float) -> bool:
	frames += 1
	if frames == 30:
		stage.get_texture().get_image().save_png(OUT + "leiterbahn_hochkant.png")
		return true
	return false
