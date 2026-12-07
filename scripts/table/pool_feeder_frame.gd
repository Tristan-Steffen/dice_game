class_name PoolFeederFrame
extends Node3D
## Die FASSUNG des Vorrats (PRÄZISIONSRAHMEN), fest auf dem Deck um das Pool-Loch: ein Rahmen aus
## Lack mit einer Stahl-FASE an der Lochkante, je Reihe links und rechts der REITER (ein
## Leuchtfenster mit der Blocknummer) zwischen zwei REIHEN-LAMPEN in der Farbe der Reihe, über
## der Mündung (Welt +X) die Kopfleiste: vorn die LICHTLEISTE mit einem PFEIL je Spalte (der der
## nächsten Spalte leuchtet gold), dahinter „VORRAT“ und „UNBENUTZT“, rechts das ZÄHLER-Fenster.
## Nichts davon steht im Loch. Ursprung = Mitte des Lochs auf der Fläche, x Bild-oben, z Bild-rechts.

const PITCH := DiceTrayView.SPACING.x
## Rahmenbreiten (gemessen frei: links 0,50, rechts 0,53, unten 0,60, oben 1,04 bis zum Haupt-Bus).
const SIDE := 0.45
const BOTTOM := 0.45
const TOP := 0.92
const FRAME_TOP := 0.24
const FOOT := 0.004
## Die Fase hängt an der Lochkante und steht eine Spur über dem Lack.
const BEVEL := 0.078
const BEVEL_TOP := 0.27
const LAMP_SIZE := Vector2(1.6, 0.14)
const LAMP_HEIGHT := 0.02
## Der Reiter: Glas (x längs der Reihe, y quer), Stahlrand, Ziffer.
const TAB_SIZE := Vector2(0.52, 0.26)
const TAB_DIGIT := 0.34
## Je Seite zwei Lampen-Stücke neben dem Reiter.
const LAMP_PART := 0.42
## Die Lichtleiste liegt vorn in der Kopfleiste, Druck und Zähler dahinter.
const BAR_FROM := 0.14
const BAR_DEPTH := 0.26
const BAR_HEIGHT := 0.016
const ARROW_SIZE := 0.5
const ARROW_STROKE := 0.08
const LABEL_X := 0.68
const WINDOW_SIZE := Vector2(0.62, 1.0)
const WINDOW_RIM := 0.04
const WINDOW_RISE := 0.03
const DIGIT_HEIGHT := 0.5
const WORD_HEIGHT := 0.22
const TITLE_HEIGHT := 0.26
const MONO_WIDTH := 0.55

const LACQUER := Color(0.02, 0.022, 0.026)
const GLASS := Color(0.012, 0.016, 0.02)
const OFF := Color(0.07, 0.085, 0.1)
const SILK := Color(0.55, 0.6, 0.57)

var half := Vector2.ZERO
var rows := 0
var columns := 0
var _palette := {}
var _state := {}
var _writes := 0
var _mat := {}
## Je Reihe die Lampen-Stücke und die Blocknummern (erst links, dann rechts), je Spalte ein Pfeil.
var _lamps: Array = []
var _numbers: Array = []
var _arrows: Array[Node3D] = []
var _arrow_strokes: Array = []
var _bar: MeshInstance3D
var _digits: Label3D
var _next_col := -1

## Der Grundriß der Fassung in Welt um die Lochmitte: position = (x, z) unten links.
static func footprint(hole_half: Vector2) -> Rect2:
	var side := hole_half.y + SIDE
	return Rect2(Vector2(-hole_half.x - BOTTOM, -side), Vector2(hole_half.x * 2.0 + BOTTOM + TOP, side * 2.0))

## Stellt die Fassung um ein Loch der halben Größe hole_half (x = Reihen, y = Spalten).
func setup(hole_half: Vector2, tray_rows: int, tray_columns: int) -> void:
	if hole_half.is_equal_approx(half) and tray_rows == rows and tray_columns == columns \
			and get_child_count() > 0:
		return
	half = hole_half
	rows = tray_rows
	columns = tray_columns
	for child in get_children():
		remove_child(child)
		child.queue_free()
	_lamps.clear()
	_numbers.clear()
	_arrows.clear()
	_arrow_strokes.clear()
	_build_materials()
	_build_frame()
	_build_head()
	_build_counter()
	var state := _state
	_state = {}
	seat(state, true)

func set_palette(palette: Dictionary) -> void:
	if palette == _palette:
		return
	_palette = palette.duplicate()
	if get_child_count() > 0:
		_build_materials()
		_restyle()
		var state := _state
		_state = {}
		seat(state, true)

## Der EINE Schreiber: count, live, next_col (-1 = kein Pfeil), lamps (je Reihe der Fassung ein
## PoolFeederSled-Zustand), shift (so viele Blöcke sind schon über die Mündung). Nur der Wechsel schreibt.
func seat(state: Dictionary, hard := false) -> void:
	if state == _state and not hard:
		return
	_state = state.duplicate()
	if _digits == null:
		return
	_writes += 1
	_digits.text = str(int(_state.get("count", 0)))
	var live := bool(_state.get("live", false))
	_bar.material_override = _mat["bar_live"] if live else _mat["bar_idle"]
	var lamps: Array = _state.get("lamps", [])
	for r in _lamps.size():
		var lamp := int(lamps[r]) if r < lamps.size() else PoolFeederSled.LEER
		for node: MeshInstance3D in _lamps[r]:
			node.material_override = _mat.get(lamp, _mat[PoolFeederSled.LEER])
		var block := r + int(_state.get("shift", 0))
		for digit: Label3D in _numbers[r]:
			digit.text = str(block + 1) if block < rows else ""
			digit.modulate = _color(lamp) * (1.3 if lamp != PoolFeederSled.LEER else 2.0)
	_next_col = int(_state.get("next_col", -1)) if live else -1
	for c in _arrow_strokes.size():
		for stroke: MeshInstance3D in _arrow_strokes[c]:
			stroke.material_override = _mat["arrow_next"] if c == _next_col else _mat["arrow"]

func settle_hard() -> void:
	var state := _state
	_state = {}
	seat(state, true)

func writes() -> int:
	return _writes

func count_shown() -> String:
	return _digits.text if _digits != null else ""

## Die Spalte, deren Pfeil leuchtet (-1 = keiner).
func lit_arrow() -> int:
	return _next_col

func arrow(col: int) -> Node3D:
	return _arrows[col]

func arrow_material(col: int) -> Material:
	return (_arrow_strokes[col][0] as MeshInstance3D).material_override

## Eine Reihen-Lampe (Reihe der Fassung) links bzw. rechts.
func lamp(row: int, right := false) -> MeshInstance3D:
	return _lamps[row][2 if right else 0]

## Die Blocknummer im Reiter der Reihe, links bzw. rechts.
func number(row: int, right := false) -> Label3D:
	return _numbers[row][1 if right else 0]

## Die Reihe auf Höhe local (-1 = neben der Fassung).
func row_at(local: Vector3) -> int:
	if rows <= 0 or absf(local.z) > half.y + SIDE:
		return -1
	var r := int(floor((row_x(0) + PITCH * 0.5 - local.x) / PITCH))
	return r if r >= 0 and r < rows else -1

## Die Reihe, an deren Seitenband local liegt (-1 = keine): der Griff des Block-Tauschs.
func grip_row(local: Vector3) -> int:
	return row_at(local) if absf(local.z) >= half.y else -1

func bar() -> MeshInstance3D:
	return _bar

## Die Spalte steht über ihren Würfeln, also in der Block-Teilung.
func col_z(c: int) -> float:
	return DiceTrayView.block_column_z(c, columns)

func row_x(r: int) -> float:
	return ((float(rows) - 1.0) * 0.5 - float(r)) * PITCH

# --- Bau ----------------------------------------------------------------------------------

func _color(state: int) -> Color:
	return _palette.get(state, OFF) if state != PoolFeederSled.LEER else OFF

func _build_materials() -> void:
	var da := _color(PoolFeederSled.DA)
	_mat = {
		"steel": _mat.get("steel", StationParts.steel(ChipFrameView.STEEL, 0.4)),
		"lacquer": StationParts.lit(LACQUER),
		"glass": StationParts.lit(GLASS),
		"bar_live": StationParts.lit(da * 1.4),
		"bar_idle": StationParts.lit(da * 0.35),
		"arrow": StationParts.lit(LACQUER * 3.0),
		"arrow_next": StationParts.lit(_color(PoolFeederSled.NAECHSTER)),
	}
	for state in [PoolFeederSled.LEER, PoolFeederSled.DA, PoolFeederSled.NAECHSTER,
			PoolFeederSled.GEWAEHLT, PoolFeederSled.ERSATZ, PoolFeederSled.LABOR]:
		_mat[state] = StationParts.lit(_color(state))

func _restyle() -> void:
	if _digits != null:
		_digits.modulate = _color(PoolFeederSled.DA) * 1.3
		_digits.outline_modulate = _color(PoolFeederSled.DA) * 0.5

## Der Lack-Rahmen (unten, Seiten, Kopfleiste) und die Fase an der Lochkante.
func _build_frame() -> void:
	var inner := BEVEL + 0.002
	var z_out := half.y + SIDE
	var boxes: Array[Transform3D] = []
	var x_lo := -half.x - BOTTOM
	var x_hi := half.x + TOP
	boxes.append(_slab(x_lo, -half.x - inner, -z_out, z_out))
	boxes.append(_slab(half.x + inner, x_hi, -z_out, z_out))
	for side: float in [-1.0, 1.0]:
		var z0 := side * (half.y + inner)
		boxes.append(_slab(-half.x - inner, half.x + inner, minf(z0, side * z_out), maxf(z0, side * z_out)))
	_swarm(self, "Rahmen", boxes, _mat["lacquer"])
	_swarm(self, "Fase", StationParts.frame_boxes(Vector2.ZERO, Vector2(half.x, half.y) * 2.0 + Vector2.ONE * BEVEL * 2.0,
		Vector2(half.x, half.y) * 2.0, (BEVEL_TOP + FOOT) * 0.5, BEVEL_TOP - FOOT), _mat["steel"])
	var lamp_z := half.y + inner + (SIDE - inner) * 0.5
	var rims: Array[Transform3D] = []
	for r in rows:
		var parts: Array[MeshInstance3D] = []
		var digits: Array[Label3D] = []
		for side: float in [-1.0, 1.0]:
			var tag := "%d%s" % [r, "Links" if side < 0.0 else "Rechts"]
			for end: float in [-1.0, 1.0]:
				parts.append(StationParts.box(self, "Reihe%s%s" % [tag, "A" if end < 0.0 else "B"],
					Vector3(LAMP_PART, LAMP_HEIGHT, LAMP_SIZE.y),
					Vector3(row_x(r) + end * (LAMP_SIZE.x - LAMP_PART) * 0.5, FRAME_TOP + 0.004 + LAMP_HEIGHT * 0.5,
					side * lamp_z), _mat[PoolFeederSled.LEER]))
			StationParts.box(self, "Reiter%sGlas" % tag, Vector3(TAB_SIZE.x, WINDOW_RISE, TAB_SIZE.y),
				Vector3(row_x(r), FRAME_TOP + WINDOW_RISE * 0.5 + 0.002, side * lamp_z), _mat["glass"])
			rims.append_array(StationParts.frame_boxes(Vector2(row_x(r), side * lamp_z),
				TAB_SIZE + Vector2.ONE * WINDOW_RIM * 2.0, TAB_SIZE, FRAME_TOP + 0.024, 0.044))
			var digit := StationParts.label(self, "Reiter%s" % tag, "",
				Vector3(row_x(r), FRAME_TOP + WINDOW_RISE + 0.006, side * lamp_z), TAB_DIGIT, OFF)
			digit.font = DieFaceDisplay.NUMBER_FONT
			# Links nennt das Schild der Kassette den Block schon groß.
			digit.visible = side > 0.0
			digits.append(digit)
		_lamps.append(parts)
		_numbers.append(digits)
	_swarm(self, "ReiterRahmen", rims, _mat["steel"])

## Ein Lack-Quader von x0 bis x1, z0 bis z1, vom Fuß bis zur Rahmenhöhe.
func _slab(x0: float, x1: float, z0: float, z1: float) -> Transform3D:
	return StationParts.cube(Vector3(x1 - x0, FRAME_TOP - FOOT, z1 - z0),
		Vector3((x0 + x1) * 0.5, (FRAME_TOP + FOOT) * 0.5, (z0 + z1) * 0.5))

## Vorn in der Kopfleiste die Lichtleiste, auf ihr je Spalte ein Pfeil zur Mündung.
func _build_head() -> void:
	var bar_x := half.x + BAR_FROM + BAR_DEPTH * 0.5
	var bar_width := (col_z(columns - 1) - col_z(0)) + 1.4
	_bar = StationParts.box(self, "Lichtleiste", Vector3(BAR_DEPTH, BAR_HEIGHT, bar_width),
		Vector3(bar_x, FRAME_TOP + 0.004 + BAR_HEIGHT * 0.5, (col_z(0) + col_z(columns - 1)) * 0.5),
		_mat["bar_idle"])
	var y := FRAME_TOP + 0.004 + BAR_HEIGHT + 0.006
	for c in columns:
		var holder := Node3D.new()
		holder.name = "Pfeil%d" % c
		holder.position = Vector3(bar_x, y, col_z(c))
		add_child(holder)
		var strokes: Array[MeshInstance3D] = []
		for side: float in [-1.0, 1.0]:
			var stroke := StationParts.box(holder, "Strich%s" % ("Links" if side < 0.0 else "Rechts"),
				Vector3(ARROW_STROKE, 0.012, ARROW_SIZE * 0.62), Vector3(0.0, 0.006, side * ARROW_SIZE * 0.2),
				_mat["arrow"])
			stroke.rotation.y = side * deg_to_rad(45.0)
			strokes.append(stroke)
		_arrows.append(holder)
		_arrow_strokes.append(strokes)

## Hinten in der Kopfleiste: links „VORRAT“, rechts das Zähler-Fenster samt „UNBENUTZT“.
func _build_counter() -> void:
	var x := half.x + TOP - 0.06 - WINDOW_RIM - WINDOW_SIZE.x * 0.5
	var right := half.y + SIDE
	var wz := right - 0.06 - WINDOW_RIM - WINDOW_SIZE.y * 0.5
	StationParts.box(self, "ZaehlerGlas", Vector3(WINDOW_SIZE.x, WINDOW_RISE, WINDOW_SIZE.y),
		Vector3(x, FRAME_TOP + WINDOW_RISE * 0.5 + 0.002, wz), _mat["glass"])
	_swarm(self, "ZaehlerRahmen", StationParts.frame_boxes(Vector2(x, wz),
		WINDOW_SIZE + Vector2.ONE * WINDOW_RIM * 2.0, WINDOW_SIZE, FRAME_TOP + 0.024, 0.044), _mat["steel"])
	_digits = StationParts.label(self, "Zaehler", "", Vector3(x, FRAME_TOP + WINDOW_RISE + 0.006, wz),
		DIGIT_HEIGHT, _color(PoolFeederSled.DA))
	_digits.font = DieFaceDisplay.NUMBER_FONT
	_digits.outline_size = 8
	# Die Disketten-Schrift ist dicktengleich: die Breite folgt aus der Zeichenzahl.
	var label_x := half.x + LABEL_X
	var word := 9.0 * MONO_WIDTH * WORD_HEIGHT
	StationParts.label(self, "Unbenutzt", "UNBENUTZT",
		Vector3(label_x, FRAME_TOP + 0.002, wz - WINDOW_SIZE.y * 0.5 - WINDOW_RIM - 0.15 - word * 0.5), WORD_HEIGHT, SILK)
	StationParts.label(self, "Druck", "VORRAT",
		Vector3(label_x, FRAME_TOP + 0.002, -right + 0.2 + 6.0 * MONO_WIDTH * TITLE_HEIGHT * 0.5), TITLE_HEIGHT, SILK)
	_restyle()

## Ein Schwarm, der seine Quader auch als Meta "boxes" trägt (der Kopflos-Renderer liest sie nicht zurück).
func _swarm(host: Node3D, part: String, boxes: Array[Transform3D], material: Material) -> MultiMeshInstance3D:
	var node := StationParts.swarm(host, part, boxes, material)
	node.set_meta("boxes", boxes)
	return node
