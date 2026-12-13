class_name StampStoreBody
extends Node3D
## Der Körper des STEMPELLAGERS (Plan docs/plan_stempel_koerper.md, Welle 3): ein versenkter
## SCHLITTEN unter dem Fenster im Tisch (Loch TableScreen.PIT_STORE) - Boden mit feinem Raster,
## Leuchtboden unter belegten Feldern, Trennlinien zwischen den Sorten, Federstifte an den Ecken
## gelagerter Stempel -, darum Lackfassung mit Stahl-Fase, an beiden Enden eine HAUBE mit Lichtschlitz,
## darunter die LEISTE (je Sorte Lichtlinie und Aufschrift) und die ROLLSCHIENE. Alles, was rollt,
## liegt UNTER der Tischfläche: außerhalb des Fensters deckt die Anzeige, die Wände das Loch.
## Gebaut aus den gemeldeten Display-Rechtecken (StampStoreView.parts_in), geschrieben nur über seat().

## Die Oberseite eines gelagerten Stempels liegt so tief unter der Tischfläche.
const FLOOR_SINK := 0.1
const FLOOR_Y := -(StampBody.THICK + FLOOR_SINK)
const PLATE := 0.06
const WALL := 0.1
const FRAME_H := 0.06
const BEVEL := 0.07
const HOOD_H := 0.2
const HOOD_EDGE := 0.06
const SLIT_W := 0.05
const BAR_H := 0.05
const LINE_W := 0.05
const RAIL_H := 0.02
const GRID_W := 0.018
const OUTLINE_W := 0.04
## So viele Spalten baut der Schlitten über das Fenster hinaus (unter dem Tisch, verdeckt).
const MARGIN := 1
const FLOOR_COLOR := Color(0.035, 0.04, 0.055)
const WALL_COLOR := Color(0.025, 0.028, 0.04)
const GRID_COLOR := Color(0.11, 0.125, 0.17)
const SLIT_COLOR := Color(0.35, 0.75, 1.0)
const GROOVE_COLOR := Color(0.03, 0.032, 0.045)
const THUMB_COLOR := Color(0.55, 0.6, 0.78)
const INK_MUTED := Color(0.4, 0.42, 0.5)
## Anteile der Sortenfarbe: Leuchtboden, freigehaltener Platz, Stiftkopf, Trennlinie, Leiste.
const LIT_SHARE := 0.16
const RESERVED_SHARE := 0.4
const PIN_SHARE := 0.5
const DIVIDER_SHARE := 0.7
const BAR_LINE_SHARE := 0.85
## Die Schrift der Leiste: Anteil der Leistenhöhe (lesbar an der Werkstatt-Weitsicht).
const BAR_LABEL_SHARE := 0.8
## Ein Abschnitt, der schmaler im Fenster steht, trägt keine Aufschrift.
const LABEL_MIN_COLS := 1.6

var _built_key := ""
## Das Fenster in Welt: x = Welt-X (Anfang), y = Welt-Z (Anfang).
var _window := Rect2()
var _bar := Rect2()
var _rail := Rect2()
var _cell := 1.92
var _sled: Node3D
var _swarm_host: Node3D
var _pins: PinGridBody
var _bar_lines: Array[MeshInstance3D] = []
var _bar_labels: Array[Label3D] = []
var _thumb: MeshInstance3D
var _content_key := []
var _bar_key := []
var _scroll := 0.0
var _base := 0
var _writes := 0

## parts: die Display-Rechtecke aus StampStoreView.parts_in samt cell (px); to_world(px) -> Weltpunkt
## auf dem Tisch. Nur ein neuer Grundriß baut.
func setup(parts: Dictionary, to_world: Callable) -> void:
	var key := var_to_str([parts.get("window"), parts.get("bar"), parts.get("rail"),
		parts.get("hood_left"), parts.get("hood_right")])
	if key == _built_key:
		return
	_built_key = key
	for child in get_children():
		child.free()
	_bar_lines.clear()
	_bar_labels.clear()
	_content_key = []
	_bar_key = []
	var window_px: Rect2 = parts.get("window", Rect2())
	if window_px.size.x <= 0.0:
		return
	_window = _world_rect(window_px, to_world)
	_cell = _window.size.y / float(StampStoreView.WINDOW_COLS)
	_bar = _world_rect(parts["bar"], to_world)
	_rail = _world_rect(parts["rail"], to_world)
	var lacquer := DrumView.lacquer()
	var steel := StationParts.steel()
	var c := _window.get_center()
	# Die Grube: Wände außen an der Lochkante, ein fester Boden - beides unter dem Tisch.
	var deep := -FLOOR_Y + PLATE + 0.02
	var walls: Array[Transform3D] = StationParts.frame_boxes(c, _window.size + Vector2.ONE * WALL * 2.0,
		_window.size, -deep * 0.5 - 0.004, deep)
	StationParts.swarm(self, "Wand", walls, StationParts.lit(WALL_COLOR))
	StationParts.box(self, "Boden", Vector3(_window.size.x, PLATE, _window.size.y),
		Vector3(c.x, FLOOR_Y - 0.012 - PLATE * 0.5, c.y), StationParts.lit(FLOOR_COLOR))
	# Fassung und Fase auf dem Tisch.
	var frame := _world_rect(parts["frame"], to_world)
	StationParts.swarm(self, "Fassung", StationParts.frame_boxes(c, frame.size, _window.size,
		FRAME_H * 0.5, FRAME_H), lacquer)
	StationParts.swarm(self, "Fase", StationParts.frame_boxes(c, _window.size + Vector2.ONE * BEVEL * 2.0,
		_window.size, (FRAME_H + 0.01) * 0.5, FRAME_H + 0.01), steel)
	for side: String in ["hood_left", "hood_right"]:
		_build_hood(_world_rect(parts[side], to_world), side == "hood_left", lacquer, steel)
	var bc := _bar.get_center()
	StationParts.box(self, "Leiste", Vector3(_bar.size.x, BAR_H, _bar.size.y),
		Vector3(bc.x, BAR_H * 0.5, bc.y), lacquer)
	for i in Pack.SHELF_ORDER.size():
		var line := StationParts.box(self, "Leistenlicht%d" % i, Vector3.ONE, Vector3.ZERO,
			StationParts.lit(StampStoreView.tint_of(Pack.SHELF_ORDER[i]) * BAR_LINE_SHARE))
		line.visible = false
		_bar_lines.append(line)
		var label := StationParts.label(self, "Leistenschrift%d" % i, "", Vector3.ZERO,
			_bar.size.x * BAR_LABEL_SHARE, StampStoreView.tint_of(Pack.SHELF_ORDER[i]))
		label.visible = false
		_bar_labels.append(label)
	var rc := _rail.get_center()
	StationParts.box(self, "Schiene", Vector3(_rail.size.x, RAIL_H, _rail.size.y),
		Vector3(rc.x, RAIL_H * 0.5, rc.y), StationParts.lit(GROOVE_COLOR))
	_thumb = StationParts.box(self, "Schieber", Vector3.ONE, Vector3.ZERO, StationParts.lit(THUMB_COLOR))
	_sled = Node3D.new()
	_sled.name = "Schlitten"
	add_child(_sled)
	_swarm_host = Node3D.new()
	_swarm_host.name = "Raster"
	_sled.add_child(_swarm_host)
	_pins = PinGridBody.new()
	_pins.name = "Stifte"
	_sled.add_child(_pins)
	var cols := StampStoreView.WINDOW_COLS + MARGIN * 2
	_pins.setup(cols, StampStoreView.ROWS, _cell)
	_pins.position = Vector3(_window.end.x - float(StampStoreView.ROWS) * 0.5 * _cell, FLOOR_Y,
		_window.position.y + (float(cols) * 0.5 - float(MARGIN)) * _cell)

## Eine Haube: Lack über der Haubenfläche, Stahlkante zum Fenster, oben ein Lichtschlitz.
func _build_hood(w: Rect2, left: bool, lacquer: Material, steel: Material) -> void:
	var c := w.get_center()
	var tag := "Links" if left else "Rechts"
	StationParts.box(self, "Haube" + tag, Vector3(w.size.x, HOOD_H, w.size.y),
		Vector3(c.x, HOOD_H * 0.5, c.y), lacquer)
	var edge_z := w.end.y - HOOD_EDGE * 0.5 if left else w.position.y + HOOD_EDGE * 0.5
	StationParts.box(self, "Haubenkante" + tag, Vector3(w.size.x, HOOD_H + 0.012, HOOD_EDGE),
		Vector3(c.x, (HOOD_H + 0.012) * 0.5, edge_z), steel)
	StationParts.box(self, "Haubenschlitz" + tag, Vector3(w.size.x * 0.8, 0.01, SLIT_W),
		Vector3(c.x, HOOD_H + 0.005, c.y), StationParts.lit(SLIT_COLOR))

static func _world_rect(rect: Rect2, to_world: Callable) -> Rect2:
	var a: Vector3 = to_world.call(rect.position)
	var b: Vector3 = to_world.call(rect.end)
	var lo := Vector2(minf(a.x, b.x), minf(a.z, b.z))
	var hi := Vector2(maxf(a.x, b.x), maxf(a.z, b.z))
	return Rect2(lo, hi - lo)

func built() -> bool:
	return _sled != null

func cell_world() -> float:
	return _cell

## Die Weltmitte eines Feldes (absolute Spalte, auch gebrochen) bei diesem Roll-Stand, auf dem
## Schlittenboden.
func cell_center(col: float, row: int, scroll: float) -> Vector3:
	return Vector3(_window.end.x - (float(row) + 0.5) * _cell, FLOOR_Y,
		_window.position.y + (col - scroll + 0.5) * _cell)

## Liegt die Spalte (absolut) bei diesem Stand auch nur teilweise im Fenster?
static func col_visible(col: float, scroll: float) -> bool:
	return col + 1.0 > scroll and col < scroll + float(StampStoreView.WINDOW_COLS)

## state: {scroll (Spalten, gebrochen), cols_total, sections [{col, cols, sort, count, text}],
## cells (Feld → Farbe der gelagerten Stempel), reserved (Feld → Farbe freigehaltener Plätze)}.
## Der EINE Schreiber: der Inhalt baut nur bei Wechsel, der Roll-Stand schiebt.
func seat(state: Dictionary, hard := false) -> void:
	if _sled == null:
		return
	_scroll = float(state.get("scroll", 0.0))
	var base := floori(_scroll)
	var cells: Dictionary = state.get("cells", {})
	var reserved: Dictionary = state.get("reserved", {})
	var sections: Array = state.get("sections", [])
	var key := [base, cells, reserved, sections]
	if key != _content_key or hard:
		var shifted := base != _base
		_content_key = key.duplicate(true)
		_base = base
		_writes += 1
		_build_sled(cells, reserved, sections)
		_pins.seat(_pin_corners(cells), hard or shifted)
	_sled.position = Vector3(0.0, 0.0, -(_scroll - float(base)) * _cell)
	var bar_key := [_scroll, sections, int(state.get("cols_total", 0))]
	if bar_key != _bar_key or hard:
		_bar_key = bar_key.duplicate(true)
		_write_bar(sections, int(state.get("cols_total", 0)))

func settle_hard() -> void:
	if _pins != null:
		_pins.settle_hard()

func writes() -> int:
	return _writes

func pins() -> PinGridBody:
	return _pins

## Die Kreuzungen der Stifte (relativ zum ersten gebauten Feld) samt Kopf-Farbe.
func _pin_corners(cells: Dictionary) -> Dictionary:
	var out := {}
	var first := _base - MARGIN
	var cols := StampStoreView.WINDOW_COLS + MARGIN * 2
	for at: Vector2i in cells:
		var tint: Color = cells[at]
		for corner in PinGridBody.corners_of(at):
			var key := Vector2i(corner.x - first, corner.y)
			if key.x >= 0 and key.x <= cols:
				out[key] = tint * PIN_SHARE
	return out

## Raster, Leuchtböden, freigehaltene Umrisse und Trennlinien der gebauten Spalten.
func _build_sled(cells: Dictionary, reserved: Dictionary, sections: Array) -> void:
	for child in _swarm_host.get_children():
		child.free()
	var first := _base - MARGIN
	var last := _base + StampStoreView.WINDOW_COLS + MARGIN
	var rows := StampStoreView.ROWS
	var span_z := float(last - first) * _cell
	var mid_z := _window.position.y + (float(first - _base) + float(last - first) * 0.5) * _cell
	var grid: Array[Transform3D] = []
	var y := FLOOR_Y - 0.008
	for col in range(first, last + 1):
		var z := _window.position.y + float(col - _base) * _cell
		grid.append(StationParts.cube(Vector3(_window.size.x, 0.004, GRID_W),
			Vector3(_window.get_center().x, y, z)))
	for row in rows + 1:
		grid.append(StationParts.cube(Vector3(GRID_W, 0.004, span_z),
			Vector3(_window.end.x - float(row) * _cell, y, mid_z)))
	StationParts.swarm(_swarm_host, "Raster", grid, StationParts.lit(GRID_COLOR))
	var by_tint := {}
	for at: Vector2i in cells:
		if at.x < first or at.x >= last:
			continue
		var tint: Color = cells[at]
		if not by_tint.has(tint):
			by_tint[tint] = [] as Array[Transform3D]
		var c := _local_center(at)
		(by_tint[tint] as Array[Transform3D]).append(StationParts.cube(
			Vector3(_cell * 0.92, 0.004, _cell * 0.92), Vector3(c.x, FLOOR_Y - 0.006, c.z)))
	var n := 0
	for tint: Color in by_tint:
		StationParts.swarm(_swarm_host, "Leuchtboden%d" % n, by_tint[tint], StationParts.lit(tint * LIT_SHARE))
		n += 1
	var outlines := {}
	for at: Vector2i in reserved:
		if at.x < first or at.x >= last:
			continue
		var tint: Color = reserved[at]
		if not outlines.has(tint):
			outlines[tint] = [] as Array[Transform3D]
		var c := _local_center(at)
		for d: Vector2i in BossStamp.DIRECTIONS:
			if reserved.has(at + d):
				continue
			var off := Vector3(-float(d.y), 0.0, float(d.x)) * (_cell * 0.5 - OUTLINE_W)
			var size := Vector3(OUTLINE_W, 0.004, _cell) if d.y != 0 else Vector3(_cell, 0.004, OUTLINE_W)
			(outlines[tint] as Array[Transform3D]).append(StationParts.cube(size,
				Vector3(c.x, FLOOR_Y - 0.004, c.z) + off))
	n = 0
	for tint: Color in outlines:
		StationParts.swarm(_swarm_host, "Umriss%d" % n, outlines[tint], StationParts.lit(tint * RESERVED_SHARE))
		n += 1
	for i in range(1, sections.size()):
		var divider := int(sections[i]["col"]) - 1
		if divider < first or divider >= last:
			continue
		var c := _local_center(Vector2i(divider, 0))
		var tint := StampStoreView.tint_of(String(sections[i]["sort"])) * DIVIDER_SHARE
		StationParts.box(_swarm_host, "Trenner%d" % i, Vector3(_window.size.x * 0.96, 0.006, LINE_W),
			Vector3(_window.get_center().x, FLOOR_Y - 0.004, c.z), StationParts.lit(tint))

## Die Mitte eines Feldes im Schlitten (ohne den gebrochenen Rest des Roll-Stands).
func _local_center(at: Vector2i) -> Vector3:
	return Vector3(_window.end.x - (float(at.y) + 0.5) * _cell, FLOOR_Y,
		_window.position.y + (float(at.x - _base) + 0.5) * _cell)

## Leiste und Schieber: je Abschnitt sein sichtbarer Teil als Lichtlinie samt Aufschrift.
func _write_bar(sections: Array, cols_total: int) -> void:
	var lo := _window.position.y
	var hi := _window.end.y
	for i in _bar_lines.size():
		var line := _bar_lines[i]
		var label := _bar_labels[i]
		if i >= sections.size():
			line.visible = false
			label.visible = false
			continue
		var s: Dictionary = sections[i]
		var a := maxf(lo + (float(s["col"]) - _scroll) * _cell, lo)
		var b := minf(lo + (float(s["col"]) + float(s["cols"]) - _scroll) * _cell, hi)
		line.visible = b - a > 0.01
		if line.visible:
			line.scale = Vector3(LINE_W, 0.01, b - a)
			line.position = Vector3(_bar.end.x - LINE_W, BAR_H + 0.005, (a + b) * 0.5)
		label.visible = b - a >= LABEL_MIN_COLS * _cell
		label.text = String(s.get("text", ""))
		label.position = Vector3(_bar.get_center().x - LINE_W * 0.5, BAR_H + 0.004, (a + b) * 0.5)
		label.modulate = StampStoreView.tint_of(String(s["sort"])) if int(s.get("count", 0)) > 0 else INK_MUTED
	var share := StampStoreView.rail_thumb_for(cols_total, _scroll)
	var z0 := _rail.position.y + share.x * _rail.size.y
	_thumb.scale = Vector3(_rail.size.x * 0.8, 0.02, maxf(share.y * _rail.size.y, 0.05))
	_thumb.position = Vector3(_rail.get_center().x, RAIL_H + 0.01, z0 + share.y * _rail.size.y * 0.5)

func bar_text(i: int) -> String:
	return _bar_labels[i].text if i >= 0 and i < _bar_labels.size() else ""

func bar_visible(i: int) -> bool:
	return i >= 0 and i < _bar_labels.size() and _bar_labels[i].visible

func thumb_span() -> Vector2:
	if _thumb == null:
		return Vector2.ZERO
	return Vector2(_thumb.position.z - _thumb.scale.z * 0.5, _thumb.position.z + _thumb.scale.z * 0.5)
