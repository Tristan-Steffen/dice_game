class_name PoolFeederFrame
extends Node3D
## Die FASSUNG des Vorrats (LADESTREIFEN), fest auf dem Deck um das Pool-Loch: links und rechts
## je eine SCHIENE mit Zahnstange innen und je Zeile den SITZ-LAMPEN ihrer nahen Hälfte (von
## oben nach unten = von links nach rechts; die Würfel verdecken sie nie), über der Mündung (Welt
## +X) die niedrige BRÜCKE mit Lichtstrich, je Spalte einer Gabel-Lichtschranke, einer SPALTEN-LAMPE und dem ZEIGER
## an ihrer Vorderkante; hinten auf der Brücke der Druck „VORRAT“ und der ZÄHLER „UNBENUTZT“.
## Nichts davon steht im Loch.
## Ursprung = Mitte des Lochs auf der Fläche, x Bild-oben, z Bild-rechts.

const PITCH := DiceTrayView.SPACING.x
const TEETH_WIDTH := 0.08
const RAIL_WIDTH := 0.26
## Die Schiene beginnt knapp außerhalb der Lochkante (gemessen frei: links 0,50, rechts 0,53 Welt).
const RAIL_GAP := 0.01
const RAIL_TOP := 0.3
const FOOT := 0.004
const TEETH_PITCH := 0.42
const SEG_SPAN := 2.5
const SEG_GAP := 0.1
const LAMP_WIDTH := 0.2
const COL_LAMP := 2.3
const LAMP_HEIGHT := 0.02
## Die Brücke: hinter der Mündung, so niedrig, daß sie die vorderste Reihe nie verdeckt. Über
## dem Loch liegen bis zum Haupt-Bus nur 1,04 Welt frei - sie endet 0,1 davor.
const BRIDGE_FROM := 0.12
const BRIDGE_DEPTH := 0.82
const BRIDGE_TOP := 0.428
const BRIDGE_OVER := 0.05
const STRIP_DEPTH := 0.05
const FORK_SPREAD := 0.9
## Der Zeiger läuft an der Vorderkante der Brücke, Zähler und Druck stehen dahinter.
const POINTER_SIZE := Vector2(0.16, 1.6)
const POINTER_TIME := 0.2
const WINDOW_SIZE := Vector2(0.5, 1.2)
const WINDOW_RIM := 0.04
const WINDOW_RISE := 0.03
const DIGIT_HEIGHT := 0.46
const WORD_HEIGHT := 0.26
const TITLE_HEIGHT := 0.34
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
var _lamps: Array[MeshInstance3D] = []
var _col_lamps: Array[MeshInstance3D] = []
var _strip: MeshInstance3D
var _pointer: MeshInstance3D
var _pointer_tween: Tween
var _pointer_col := -1
var _digits: Label3D

## Der Grundriß der Fassung in Welt um die Lochmitte: (x von, z von, x bis, z bis) als Rect2 mit
## position = (x, z) unten links.
static func footprint(hole_half: Vector2) -> Rect2:
	var side := hole_half.y + BRIDGE_OVER + RAIL_GAP + TEETH_WIDTH + RAIL_WIDTH
	var top := hole_half.x + BRIDGE_FROM + BRIDGE_DEPTH
	return Rect2(Vector2(-hole_half.x, -side), Vector2(hole_half.x + top, side * 2.0))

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
	_col_lamps.clear()
	_build_materials()
	_build_rails()
	_build_bridge()
	_build_counter()
	_pointer_col = -1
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

## Der EINE Schreiber: count, live, next_row/next_col (-1 = kein Zeiger), cells (je Reihe und
## Spalte ein PoolFeederSled-Zustand), cols (je Spalte einer). Nur der Wechsel schreibt; der Zeiger fährt, hart springt er.
func seat(state: Dictionary, hard := false) -> void:
	if state == _state and not hard:
		return
	_state = state.duplicate()
	if _digits == null:
		return
	_writes += 1
	_digits.text = str(int(_state.get("count", 0)))
	var live := bool(_state.get("live", false))
	_strip.material_override = _mat["strip_live"] if live else _mat["strip_idle"]
	var cells: Array = _state.get("cells", [])
	for k in _lamps.size():
		var cell := int(cells[k]) if k < cells.size() else PoolFeederSled.LEER
		_lamps[k].material_override = _mat.get(cell, _mat[PoolFeederSled.LEER])
	var cols: Array = _state.get("cols", [])
	for c in _col_lamps.size():
		var col := int(cols[c]) if c < cols.size() else PoolFeederSled.LEER
		_col_lamps[c].material_override = _mat.get(col, _mat[PoolFeederSled.LEER])
	_seat_pointer(int(_state.get("next_row", -1)), int(_state.get("next_col", -1)), hard)

func settle_hard() -> void:
	var state := _state
	_state = {}
	seat(state, true)

func writes() -> int:
	return _writes

func count_shown() -> String:
	return _digits.text if _digits != null else ""

func pointer_shown() -> bool:
	return _pointer != null and _pointer.visible

func pointer_z() -> float:
	return _pointer.position.z if _pointer != null else 0.0

## Die Sitz-Lampe (Reihe der Fassung, Spalte) auf ihrer Schiene.
func lamp(row: int, col: int) -> MeshInstance3D:
	return _lamps[row * columns + col]

func col_lamp(col: int) -> MeshInstance3D:
	return _col_lamps[col]

func strip() -> MeshInstance3D:
	return _strip

func col_z(c: int) -> float:
	return (float(c) - (float(columns) - 1.0) * 0.5) * PITCH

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
		"strip_live": StationParts.lit(da * 1.4),
		"strip_idle": StationParts.lit(da * 0.35),
		"pointer": StationParts.lit(_color(PoolFeederSled.NAECHSTER)),
	}
	for state in [PoolFeederSled.LEER, PoolFeederSled.DA, PoolFeederSled.NAECHSTER,
			PoolFeederSled.GEWAEHLT, PoolFeederSled.ERSATZ, PoolFeederSled.LABOR]:
		_mat[state] = StationParts.lit(_color(state))

func _restyle() -> void:
	if _pointer != null:
		_pointer.material_override = _mat["pointer"]
	if _digits != null:
		_digits.modulate = _color(PoolFeederSled.DA) * 1.3
		_digits.outline_modulate = _color(PoolFeederSled.DA) * 0.5

func _rail_z(side: float) -> float:
	return side * (half.y + RAIL_GAP + TEETH_WIDTH + RAIL_WIDTH * 0.5)

func _build_rails() -> void:
	var length := half.x * 2.0 + BRIDGE_FROM + BRIDGE_DEPTH - 0.04
	var mid_x := -half.x + length * 0.5
	var teeth: Array[Transform3D] = []
	for side: float in [-1.0, 1.0]:
		StationParts.box(self, "Schiene%s" % ("Links" if side < 0.0 else "Rechts"),
			Vector3(length, RAIL_TOP - FOOT, RAIL_WIDTH), Vector3(mid_x, (RAIL_TOP + FOOT) * 0.5, _rail_z(side)),
			_mat["steel"])
		var tz := side * (half.y + RAIL_GAP + TEETH_WIDTH * 0.5)
		var x := -half.x + 0.12
		while x < half.x:
			teeth.append(StationParts.cube(Vector3(0.16, 0.2, TEETH_WIDTH), Vector3(x, 0.006 + 0.1, tz)))
			x += TEETH_PITCH
	_swarm(self, "Zahnstange", teeth, _mat["lacquer"])
	var left := (columns + 1) / 2
	for p in rows:
		for c in columns:
			var on_left := c < left
			var n := left if on_left else columns - left
			var k := c if on_left else c - left
			var seg := (SEG_SPAN - SEG_GAP * float(n - 1)) / float(n)
			var x := row_x(p) + SEG_SPAN * 0.5 - seg * 0.5 - float(k) * (seg + SEG_GAP)
			_lamps.append(StationParts.box(self, "Lampe%d_%d" % [p, c], Vector3(seg, LAMP_HEIGHT, LAMP_WIDTH),
				Vector3(x, RAIL_TOP + LAMP_HEIGHT * 0.5, _rail_z(-1.0 if on_left else 1.0)),
				_mat[PoolFeederSled.LEER]))

func _build_bridge() -> void:
	var width := (half.y + RAIL_GAP + TEETH_WIDTH + RAIL_WIDTH + BRIDGE_OVER) * 2.0
	var x := half.x + BRIDGE_FROM + BRIDGE_DEPTH * 0.5
	StationParts.box(self, "Bruecke", Vector3(BRIDGE_DEPTH, BRIDGE_TOP - 0.008, width),
		Vector3(x, (BRIDGE_TOP + 0.008) * 0.5, 0.0), _mat["steel"])
	_strip = StationParts.box(self, "MuendungLicht", Vector3(STRIP_DEPTH, 0.016, half.y * 2.0),
		Vector3(half.x + 0.02 + STRIP_DEPTH * 0.5, FOOT + 0.008, 0.0), _mat["strip_idle"])
	var forks: Array[Transform3D] = []
	for c in columns:
		for side: float in [-1.0, 1.0]:
			forks.append(StationParts.cube(Vector3(BRIDGE_FROM - 0.07, 0.214, 0.1),
				Vector3(half.x + 0.07 + (BRIDGE_FROM - 0.07) * 0.5, 0.006 + 0.107, col_z(c) + side * FORK_SPREAD)))
	_swarm(self, "Gabeln", forks, _mat["lacquer"])
	for c in columns:
		_col_lamps.append(StationParts.box(self, "SpaltenLampe%d" % c, Vector3(POINTER_SIZE.x - 0.04, 0.012, COL_LAMP),
			Vector3(half.x + BRIDGE_FROM + POINTER_SIZE.x * 0.5 + 0.02, BRIDGE_TOP + 0.006, col_z(c)),
			_mat[PoolFeederSled.LEER]))
	_pointer = StationParts.box(self, "Zeiger", Vector3(POINTER_SIZE.x, 0.03, POINTER_SIZE.y),
		Vector3(half.x + BRIDGE_FROM + POINTER_SIZE.x * 0.5 + 0.02, BRIDGE_TOP + 0.015, 0.0), _mat["pointer"])
	_pointer.visible = false

## Hinten auf der Brücke: rechts das Fenster des Zählers, links davon „UNBENUTZT“, links „VORRAT“.
func _build_counter() -> void:
	var x := half.x + BRIDGE_FROM + BRIDGE_DEPTH - 0.06 - WINDOW_RIM - WINDOW_SIZE.x * 0.5
	var right := half.y + RAIL_GAP + TEETH_WIDTH + RAIL_WIDTH + BRIDGE_OVER
	var wz := right - 0.12 - WINDOW_RIM - WINDOW_SIZE.y * 0.5
	var top := BRIDGE_TOP + WINDOW_RISE
	StationParts.box(self, "ZaehlerGlas", Vector3(WINDOW_SIZE.x, WINDOW_RISE, WINDOW_SIZE.y),
		Vector3(x, BRIDGE_TOP + WINDOW_RISE * 0.5, wz), _mat["glass"])
	_swarm(self, "ZaehlerRahmen", StationParts.frame_boxes(Vector2(x, wz),
		WINDOW_SIZE + Vector2.ONE * WINDOW_RIM * 2.0, WINDOW_SIZE, BRIDGE_TOP + 0.024, 0.044), _mat["lacquer"])
	_digits = StationParts.label(self, "Zaehler", "", Vector3(x, top + 0.004, wz), DIGIT_HEIGHT,
		_color(PoolFeederSled.DA))
	_digits.font = DieFaceDisplay.NUMBER_FONT
	_digits.outline_size = 8
	# Die Disketten-Schrift ist dicktengleich: die Breite folgt aus der Zeichenzahl.
	var word := 9.0 * MONO_WIDTH * WORD_HEIGHT
	StationParts.label(self, "Unbenutzt", "UNBENUTZT",
		Vector3(x, BRIDGE_TOP + 0.002, wz - WINDOW_SIZE.y * 0.5 - WINDOW_RIM - 0.2 - word * 0.5), WORD_HEIGHT, SILK)
	StationParts.label(self, "Druck", "VORRAT",
		Vector3(x, BRIDGE_TOP + 0.002, -right + 0.25 + 6.0 * MONO_WIDTH * TITLE_HEIGHT * 0.5), TITLE_HEIGHT, SILK)
	_restyle()

func _seat_pointer(row: int, col: int, hard: bool) -> void:
	var shown := row >= 0 and col >= 0 and col < columns
	_pointer.visible = shown
	if not shown:
		_pointer_col = -1
		return
	var z := col_z(col)
	if _pointer_tween != null and _pointer_tween.is_valid():
		_pointer_tween.kill()
	if hard or _pointer_col < 0 or not is_inside_tree():
		_pointer.position.z = z
	else:
		_pointer_tween = create_tween()
		_pointer_tween.tween_property(_pointer, "position:z", z, POINTER_TIME) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_pointer_col = col

## Ein Schwarm, der seine Quader auch als Meta "boxes" trägt (der Kopflos-Renderer liest sie nicht zurück).
func _swarm(host: Node3D, part: String, boxes: Array[Transform3D], material: Material) -> MultiMeshInstance3D:
	var node := StationParts.swarm(host, part, boxes, material)
	node.set_meta("boxes", boxes)
	return node
