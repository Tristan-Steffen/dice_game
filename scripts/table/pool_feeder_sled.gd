class_name PoolFeederSled
extends Node3D
## Der SCHLITTEN des Vorrats (LADESTREIFEN): je Zeile des Trays eine flache LAMELLE, je Sitz
## die FASSUNG - ein BETT mit schwachem Lichtgrund, darum ein niedriger Stahl-KRAGEN mit
## LICHTKANTE obenauf -, in der der Würfel SITZT, und links daneben die SITZ-KACHEL mit der
## Nummer; Lichtgrund, Lichtkante und Kachel tragen die Farbe des Sitz-Zustands. Hinter der
## letzten Zeile ebenso viele LEERE Lamellen. Kind des Pool-Trays: er sinkt, rückt vor und
## steigt mit ihm. Ursprung = Tray-Ursprung, x Bild-oben, z Bild-rechts, y = 0 die Fläche.

enum { LEER, DA, NAECHSTER, GEWAEHLT, ERSATZ, LABOR }

const PITCH := DiceTrayView.SPACING.x
const LAMELLA_DEPTH := 2.8
## Luft zwischen Lamelle und Lochkante (je Seite).
const LAMELLA_AIR := 0.03
const PLATE_BOTTOM := 0.004
const PLATE_TOP := 0.07
const LIP_WIDTH := 0.08
const LIP_TOP := 0.1
## Das Bett: knapp größer als der Würfelfuß (Kante 1,92).
const BED_HALF := 0.98
const BED_TOP := 0.09
## Der Würfel steht so weit über dem Bett - Boden und Bett teilten sonst eine Ebene.
const SEAT_CLEAR := 0.004
## Die Sitzfläche, die das Tray des Vorrats tragen muß (DiceTrayView.seat_floor).
const SEAT_FLOOR := BED_TOP + SEAT_CLEAR
const COLLAR_OUT := 1.09
const COLLAR_TOP := 0.21
const EDGE_IN := 0.99
const EDGE_OUT := 1.08
const EDGE_BOTTOM := 0.214
const EDGE_TOP := 0.228
## Der Lichtgrund im Bett: ein schwacher Abglanz der Zustandsfarbe.
const BED_GLOW := 0.28
## Die Kachel füllt die Lücke zwischen zwei Kragen bis auf diese Luft; die der ersten Spalte
## reicht nur bis an den Saum des Lochs (die Lamellenkante).
const TILE_AIR := 0.02
const TILE_DEPTH := 1.16
const TILE_RIM := 0.03
const TILE_BOTTOM := 0.07
const TILE_TOP := 0.1
## Größte Zeilenhöhe der Nummer; breite Nummern werden so klein, daß sie in die Kachel passen.
const NUMBER_HEIGHT := 0.86
## So viel der Kachelbreite darf die Nummer füllen.
const NUMBER_FILL := 0.9
## Ziffernbreite je Zeilenhöhe, falls die Schrift nicht meßbar ist.
const DIGIT_WIDTH := 0.5
## Leere Lamellen zeigen sich erst, wenn ihr Überstand vor die Lochkante im Hohlraum bleibt.
const TRAVEL_EPS := 0.001

const PLATE := Color(0.13, 0.14, 0.16)
const BED_DARK := Color(0.018, 0.02, 0.024)
const GLASS := Color(0.012, 0.016, 0.02)
const OFF := Color(0.07, 0.085, 0.1)
const OFF_TEXT := Color(0.2, 0.26, 0.3)

var rows := 0
var columns := 0
var _palette := {}
var _states: Array = []
var _muted := false
var _writes := 0
var _mat := {}
## Je Sitz: Bett, Lichtkante, Kachelrahmen, Nummer.
var _beds: Array[MeshInstance3D] = []
var _edges: Array[MultiMeshInstance3D] = []
var _rims: Array[MultiMeshInstance3D] = []
var _numbers: Array[Label3D] = []
var _lamellae: Array[Node3D] = []
var _travel := Vector2(0.0, -1.0)

## Baut neu, wenn sich das Raster geändert hat (ensure_capacity läßt die Spalten wachsen).
func build(tray_rows: int, tray_columns: int) -> void:
	if tray_rows == rows and tray_columns == columns and not _lamellae.is_empty():
		return
	rows = tray_rows
	columns = tray_columns
	for child in get_children():
		remove_child(child)
		child.queue_free()
	_beds.clear()
	_edges.clear()
	_rims.clear()
	_numbers.clear()
	_lamellae.clear()
	_build_materials()
	for r in rows * 2:
		_build_lamella(r)
	_states.clear()
	_write()
	_place_travel()

func key() -> String:
	return "%dx%d" % [rows, columns]

## Die Farbe je Zustand (gemeldet von scene_root aus den vorhandenen Konstanten).
func set_palette(palette: Dictionary) -> void:
	if palette == _palette:
		return
	_palette = palette.duplicate()
	_build_materials()
	_write()

## Der EINE Schreiber: je Sitz ein Zustand. Nur der Wechsel schreibt; gebaut wird nichts.
func seat(states: Array, hard := false) -> void:
	if states == _states and not hard:
		return
	_states = states.duplicate()
	_write()

## Stumm, solange das Raster liegt: Lichtgrund, Lichtkanten und Kacheln dunkel.
func set_muted(muted: bool) -> void:
	if muted == _muted:
		return
	_muted = muted
	_write()

func muted() -> bool:
	return _muted

func writes() -> int:
	return _writes

## Der gefahrene Träger-Stand in Reihen (auch zwischen zwei Reihen): eine Reihe, die ganz vor der
## Mündung ist, ist fort; eine leere Lamelle zeigt sich erst, wenn ihr Überstand hinter der
## Lochkante noch im vorderen Hohlraum liegt (front_span; < 0 = unbegrenzt).
func set_travel(shift: float, front_span: float) -> void:
	var at := Vector2(shift, front_span)
	if at.is_equal_approx(_travel):
		return
	_travel = at
	_place_travel()

static func lamella_shown(index: int, row_count: int, shift: float, front_span: float) -> bool:
	if index < row_count:
		# Reihe index ist ganz über die Mündung, sobald ihre Innenkante die Lochkante passiert.
		return (shift - float(index)) * PITCH < (PITCH + LAMELLA_DEPTH) * 0.5 - TRAVEL_EPS
	var spare := index - row_count
	if shift <= float(spare) + TRAVEL_EPS:
		return false
	if front_span < 0.0:
		return true
	var reach := (float(spare) + 1.0 - shift) * PITCH + (LAMELLA_DEPTH - PITCH) * 0.5
	return reach <= front_span + TRAVEL_EPS

func lamella_count() -> int:
	return _lamellae.size()

func lamella(index: int) -> Node3D:
	return _lamellae[index]

func bed(seat_index: int) -> MeshInstance3D:
	return _beds[seat_index]

func lit_edge(seat_index: int) -> MultiMeshInstance3D:
	return _edges[seat_index]

func tile_rim(seat_index: int) -> MultiMeshInstance3D:
	return _rims[seat_index]

func number(seat_index: int) -> Label3D:
	return _numbers[seat_index]

func state_color(state: int) -> Color:
	return _palette.get(state, OFF) if state != LEER else OFF

func bed_color(state: int) -> Color:
	return BED_DARK if state == LEER else state_color(state) * BED_GLOW

## Die Kachel links von Spalte c als (Mitte z, Glasbreite) - die erste endet am Saum des Lochs.
static func tile_span(c: int) -> Vector2:
	var near := -COLLAR_OUT - TILE_AIR
	var far := -PITCH + COLLAR_OUT + TILE_AIR
	if c == 0:
		far = -PITCH * 0.5 + LAMELLA_AIR + TILE_AIR * 0.5
	return Vector2((near + far) * 0.5, near - far - TILE_RIM * 2.0)

## Die Zeilenhöhe der Nummer in einer Kachel der Glasbreite width.
static func number_height(text: String, width: float) -> float:
	var em := DIGIT_WIDTH * float(text.length())
	var font: Font = DieFaceDisplay.NUMBER_FONT
	if font != null:
		var measured := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1,
			StationParts.FONT_SIZE).x / float(StationParts.FONT_SIZE)
		if measured > 0.0:
			em = measured
	return minf(NUMBER_HEIGHT, width * NUMBER_FILL / em)

## Die reine Zustands-Rechnung, ohne scene_root. shown: je Sitz, ob er einen Würfel zeigt;
## marks: Sitz -> GEWAEHLT/ERSATZ/LABOR; live: die Runde läuft (der Vorrat ist Träger);
## shift: die gefahrenen Träger-Reihen. Rückgabe: seats (je Sitz), count, next_seat,
## next_row (die Reihe der Fassung, also um shift versetzt), next_col, lamps (je Reihe der
## Fassung: NAECHSTER, DA oder LEER), cells (je Reihe der Fassung und Spalte der Sitz-Zustand),
## cols (je Spalte der ranghöchste Zustand).
static func feeder_state(row_count: int, column_count: int, shown: Array, marks: Dictionary,
		live: bool, shift: int) -> Dictionary:
	var size := row_count * column_count
	var seats: Array[int] = []
	var count := 0
	var next := -1
	for i in size:
		var has: bool = i < shown.size() and bool(shown[i])
		if has:
			count += 1
			if live and next < 0:
				next = i
		seats.append(DA if has else LEER)
	if next >= 0:
		seats[next] = NAECHSTER
	for key in marks:
		var i := int(key)
		if i >= 0 and i < size:
			var state := int(marks[key])
			if _rank(state) > _rank(seats[i]):
				seats[i] = state
	var lamps: Array[int] = []
	for p in row_count:
		var r := p + shift
		var lamp := LEER
		for c in column_count:
			var i := r * column_count + c
			if r < row_count and i < size and seats[i] != LEER:
				lamp = DA
		lamps.append(lamp)
	var next_row := -1
	var next_col := -1
	if next >= 0:
		next_row = next / maxi(column_count, 1) - shift
		next_col = next % maxi(column_count, 1)
		if next_row >= 0 and next_row < row_count:
			lamps[next_row] = NAECHSTER
		else:
			next_row = -1
	var cells: Array[int] = []
	var cols: Array[int] = []
	cols.resize(column_count)
	cols.fill(LEER)
	for p in row_count:
		for c in column_count:
			var i := (p + shift) * column_count + c
			var cell := seats[i] if p + shift < row_count and i < size else LEER
			cells.append(cell)
			if _rank(cell) > _rank(cols[c]):
				cols[c] = cell
	return {"seats": seats, "count": count, "next_seat": next, "next_row": next_row,
		"next_col": next_col, "lamps": lamps, "cells": cells, "cols": cols}

static func _rank(state: int) -> int:
	return [0, 1, 2, 3, 5, 4][state]

# --- Bau ----------------------------------------------------------------------------------

func _build_materials() -> void:
	var plate: Material = _mat.get("plate")
	var steel: Material = _mat.get("steel")
	_mat = {
		"plate": plate if plate != null else StationParts.steel(PLATE, 0.7),
		"steel": steel if steel != null else StationParts.steel(ChipFrameView.STEEL, 0.4),
		"glass": StationParts.lit(GLASS),
	}
	for state in [LEER, DA, NAECHSTER, GEWAEHLT, ERSATZ, LABOR]:
		_mat[state] = StationParts.lit(state_color(state))
		_mat["bed%d" % state] = StationParts.lit(bed_color(state))

func _row_x(r: int) -> float:
	return ((float(rows) - 1.0) * 0.5 - float(r)) * PITCH

func _col_z(c: int) -> float:
	return (float(c) - (float(columns) - 1.0) * 0.5) * PITCH

func _build_lamella(r: int) -> void:
	var node := Node3D.new()
	node.name = "Lamelle%d" % r
	node.position = Vector3(_row_x(r), 0.0, 0.0)
	add_child(node)
	_lamellae.append(node)
	var real := r < rows
	var width := float(columns) * PITCH - LAMELLA_AIR * 2.0
	StationParts.box(node, "Platte", Vector3(LAMELLA_DEPTH, PLATE_TOP - PLATE_BOTTOM, width),
		Vector3(0.0, (PLATE_TOP + PLATE_BOTTOM) * 0.5, 0.0), _mat["plate"])
	for side: float in [-1.0, 1.0]:
		StationParts.box(node, "Lippe%s" % ("Vorn" if side < 0.0 else "Hinten"),
			Vector3(LIP_WIDTH, LIP_TOP - PLATE_TOP, width - 0.12),
			Vector3(side * (LAMELLA_DEPTH * 0.5 - 0.06), (LIP_TOP + PLATE_TOP) * 0.5, 0.0), _mat["steel"])
	var collars: Array[Transform3D] = []
	for c in columns:
		var z := _col_z(c)
		var bed_node := StationParts.box(node, "Bett%d" % c, Vector3(BED_HALF * 2.0, BED_TOP - PLATE_TOP,
			BED_HALF * 2.0), Vector3(0.0, (BED_TOP + PLATE_TOP) * 0.5, z), _mat["bed%d" % LEER])
		collars.append_array(StationParts.frame_boxes(Vector2(0.0, z), Vector2.ONE * COLLAR_OUT * 2.0,
			Vector2.ONE * BED_HALF * 2.0, (COLLAR_TOP + PLATE_TOP) * 0.5, COLLAR_TOP - PLATE_TOP))
		var edge := _swarm(node, "Lichtkante%d" % c, StationParts.frame_boxes(Vector2(0.0, z),
			Vector2.ONE * EDGE_OUT * 2.0, Vector2.ONE * EDGE_IN * 2.0, (EDGE_TOP + EDGE_BOTTOM) * 0.5,
			EDGE_TOP - EDGE_BOTTOM), _mat[LEER])
		var span := tile_span(c)
		var tz := z + span.x
		var glass := Vector2(TILE_DEPTH, span.y)
		StationParts.box(node, "Kachel%d" % c, Vector3(glass.x, TILE_TOP - TILE_BOTTOM, glass.y),
			Vector3(0.0, (TILE_TOP + TILE_BOTTOM) * 0.5, tz), _mat["glass"])
		var rim := _swarm(node, "KachelRand%d" % c, StationParts.frame_boxes(Vector2(0.0, tz),
			glass + Vector2.ONE * TILE_RIM * 2.0, glass, 0.0875, 0.04), _mat[LEER])
		if not real:
			continue
		_beds.append(bed_node)
		_edges.append(edge)
		_rims.append(rim)
		var text := str(r * columns + c + 1)
		var label := StationParts.label(node, "Nr%d" % c, text, Vector3(0.0, TILE_TOP + 0.004, tz),
			number_height(text, glass.y), OFF_TEXT)
		label.font = DieFaceDisplay.NUMBER_FONT
		_numbers.append(label)
	_swarm(node, "Kragen", collars, _mat["steel"])

# --- Zustand ------------------------------------------------------------------------------

func _write() -> void:
	if _beds.is_empty():
		return
	_writes += 1
	for i in _beds.size():
		var state: int = LEER if _muted or i >= _states.size() else int(_states[i])
		var material: Material = _mat[state]
		_beds[i].material_override = _mat["bed%d" % state]
		_edges[i].material_override = material
		_rims[i].material_override = material
		_numbers[i].modulate = OFF_TEXT if state == LEER else state_color(state)

func _place_travel() -> void:
	for r in _lamellae.size():
		_lamellae[r].visible = lamella_shown(r, rows, _travel.x, _travel.y)

## Ein Schwarm, der seine Quader auch als Meta "boxes" trägt (der Kopflos-Renderer liest sie nicht zurück).
func _swarm(host: Node3D, part: String, boxes: Array[Transform3D], material: Material) -> MultiMeshInstance3D:
	var node := StationParts.swarm(host, part, boxes, material)
	node.set_meta("boxes", boxes)
	return node
