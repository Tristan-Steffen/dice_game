class_name StampShapeView
extends RefCounted
## Die KARTEN-FLÄCHE (Plan docs/plan_karten_stempel.md, 6b): die Form des Stempels ZENTRIERT
## im 4 × 3-Feld des alten Netzes, EINE Zellgröße für alle Karten, unten rechts je Ladung ein
## Punkt (gefüllt = übrig, hohl = verbraucht). Die EINE Layout-Quelle für die Backung
## (StampNetOven) und jede 2D-Ansicht einer Karte.
##
## Eine FLÄCHE ist ein Dictionary {cells: [{at, cell}], charges, charges_max}; at in
## Ausgangslage (Drehung 0), cell eine StampNet-Zelle. Eine SEELEN-Karte trägt statt Zellen
## "soul" = Essenz-Id: ihre Element-Kachel mittig im Feld.

const COLUMNS := 4
const ROWS := 3
## Ladungs-Punkte in Zellen: Durchmesser, Teilung, Randabstand, Saum des hohlen.
const PIP_SIZE := 0.34
const PIP_PITCH := 0.44
const PIP_INSET := 0.08
const PIP_RIM := 0.07
## Ein verbrauchter Punkt: nur ein Hauch Füllung.
const PIP_SPENT_ALPHA := 0.12
## Die dunkle Leiste unter den Punkten: sie trennt sie vom Druck des Trägers.
const PIP_BED := Color(0.01, 0.01, 0.015, 0.88)
const PIP_BED_PAD := 0.05
## Der Pfeil einer Pfeil-Zelle, Anteil der Zelle.
const ARROW_SHARE := 0.78
## Die Sorte des Katalysator-Zeichens (er trägt keinen Stempel).
const KIND_CATALYST := "catalyst"
const CATALYST_TINT := Color("#ffb347")
## Die Element-Kachel einer Seelen-Karte: Anteil der Feldhöhe.
const SOUL_TILE_SHARE := 0.82

## Die Fläche einer Karte. Ohne Stempel (Katalysator, Blaupause) bleibt ihr Zeichen als Punkt.
static func face_of(pack: Pack) -> Dictionary:
	if pack == null:
		return blank_face()
	var soul := soul_of(pack)
	if soul != "":
		return {"cells": [], "soul": soul, "charges": pack.charges, "charges_max": pack.charges_max}
	var cells: Array = []
	if pack.stamp != null:
		var offs := pack.stamp.offsets(0)
		for i in pack.stamp.size():
			cells.append({"at": offs[i], "cell": pack.stamp.cell_at(i).duplicate()})
	elif pack.is_catalyst():
		cells.append({"at": Vector2i.ZERO, "cell": {"kind": KIND_CATALYST}})
	elif pack.is_operator():
		cells.append({"at": Vector2i.ZERO, "cell": StampNet.operator_cell(pack.operator_id)})
	return {"cells": cells, "charges": pack.charges, "charges_max": pack.charges_max}

## Die Seele einer Seelen-Karte ("" = keine).
static func soul_of(pack: Pack) -> String:
	return pack.essence_id if pack != null else ""

## Die Fläche einer Seelen-Karte ohne Karte (Deal-Lohn, Vorschau).
static func soul_face(essence_id: String, charges := 1, charges_max := 1) -> Dictionary:
	return {"cells": [], "soul": essence_id, "charges": charges, "charges_max": charges_max}

static func soul_id(face: Dictionary) -> String:
	return String(face.get("soul", ""))

## Trägt die Fläche etwas (Stempel-Zellen oder eine Seele)?
static func has_content(face: Dictionary) -> bool:
	return soul_id(face) != "" or not (face.get("cells", []) as Array).is_empty()

static func face_from(stamp: BossStamp, charges: int, charges_max: int) -> Dictionary:
	var cells: Array = []
	if stamp != null:
		var offs := stamp.offsets(0)
		for i in stamp.size():
			cells.append({"at": offs[i], "cell": stamp.cell_at(i).duplicate()})
	return {"cells": cells, "charges": charges, "charges_max": charges_max}

## Eine Karte, die ihren Inhalt noch nicht zeigt: leer, ohne Punkte.
static func blank_face() -> Dictionary:
	return {"cells": [], "charges": 0, "charges_max": 0}

static func cell_count(face: Dictionary) -> int:
	return (face.get("cells", []) as Array).size()

static func entry(face: Dictionary, i: int) -> Dictionary:
	var cells: Array = face.get("cells", [])
	return cells[i]["cell"] if i >= 0 and i < cells.size() else {}

static func has_operator(face: Dictionary) -> bool:
	for item: Dictionary in face.get("cells", []):
		if StampNet.kind_of(item["cell"]) == StampNet.KIND_OPERATOR:
			return true
	return false

# --- Die RECHNUNG -----------------------------------------------------------------

## Das ganze Feld bei Zellkante cell: dasselbe Maß wie das alte Kreuz.
static func field_size(cell: float) -> Vector2:
	return DieNetView.net_size(cell)

## Die Zellkante, bei der das Feld in area paßt.
static func cell_for(area: Vector2) -> float:
	var span := field_size(1.0)
	return maxf(0.0, minf(area.x / span.x, area.y / span.y))

static func step(cell: float) -> float:
	return cell * (1.0 + DieNetView.GAP_FACTOR)

## Das Feld in area, mittig.
static func field_rect(area: Rect2) -> Rect2:
	var span := field_size(cell_for(area.size))
	return Rect2(area.position + (area.size - span) * 0.5, span)

## Je Zelle ihr Rechteck: die Form mittig im Feld (Mitte des Umrisses = Mitte des Felds).
static func cell_rects(face: Dictionary, area: Rect2) -> Array[Rect2]:
	var out: Array[Rect2] = []
	var cells: Array = face.get("cells", [])
	if cells.is_empty():
		return out
	var cell := cell_for(area.size)
	var pitch := step(cell)
	var low := Vector2i(cells[0]["at"])
	var high := low
	for item: Dictionary in cells:
		var at := Vector2i(item["at"])
		low = Vector2i(mini(low.x, at.x), mini(low.y, at.y))
		high = Vector2i(maxi(high.x, at.x), maxi(high.y, at.y))
	var span := Vector2(high - low) * pitch + Vector2.ONE * cell
	var origin := field_rect(area).get_center() - span * 0.5 - Vector2(low) * pitch
	for item: Dictionary in cells:
		out.append(Rect2(origin + Vector2(Vector2i(item["at"])) * pitch, Vector2.ONE * cell))
	return out

## Die Element-Kachel einer Seelen-Fläche: ein Quadrat mittig im Feld.
static func soul_rect(area: Rect2) -> Rect2:
	var field := field_rect(area)
	var side := field.size.y * SOUL_TILE_SHARE
	return Rect2(field.get_center() - Vector2.ONE * side * 0.5, Vector2.ONE * side)

## Das Leuchten einer Seele, auf höchstens 1 gedeckelt (die Kachel ist kein Bloom).
static func soul_glow(essence_id: String) -> Color:
	var glow := Essence.glow_for(essence_id)
	var top := maxf(glow.r, maxf(glow.g, glow.b))
	return Color(glow / top, 1.0) if top > 1.0 else Color(glow, 1.0)

## Die Ladungs-Punkte, rechtsbündig in der unteren rechten Ecke des Felds.
static func pip_rects(total: int, area: Rect2) -> Array[Rect2]:
	var out: Array[Rect2] = []
	var field := field_rect(area)
	var cell := cell_for(area.size)
	var dia := cell * PIP_SIZE
	var right := field.end.x - cell * PIP_INSET
	var top := field.end.y - cell * PIP_INSET - dia
	for i in maxi(total, 0):
		var x := right - dia - float(total - 1 - i) * cell * PIP_PITCH
		out.append(Rect2(Vector2(x, top), Vector2(dia, dia)))
	return out

## Die Stempel-Zelle unter einem Punkt (-1 = keine).
static func cell_at(face: Dictionary, area: Rect2, point: Vector2) -> int:
	var rects := cell_rects(face, area)
	for i in rects.size():
		if rects[i].has_point(point):
			return i
	return -1

## Dieselbe Frage am HOCHKANTEN Rahmen (build_upright), als Anteil 0..1 je Achse.
static func upright_cell_at(face: Dictionary, share: Vector2) -> int:
	if share.x < 0.0 or share.x > 1.0 or share.y < 0.0 or share.y > 1.0:
		return -1
	var span := field_size(1.0)
	var flat := Vector2(share.y * span.x, (1.0 - share.x) * span.y)
	return cell_at(face, Rect2(Vector2.ZERO, span), flat)

## Was eine Stempel-Zelle tut. Der Pfeil zeigt in eine Richtung, nicht auf eine Seite.
static func cell_hint(cell: Dictionary) -> String:
	match StampNet.kind_of(cell):
		StampNet.KIND_POINTER:
			return "Pfeil: hebt die Nachbarseite in Pfeilrichtung auf die Augen dieser Seite"
		KIND_CATALYST:
			return "Katalysator: ohne Lage, wirkt auf die ganze Prägung"
	return StampNet.cell_hint(cell)

# --- Die ZEICHNUNG ----------------------------------------------------------------

## Die Fläche im 4 × 3-Feld bei Zellkante cell: Zellen "StampCell<i>", Punkte "Ladung<i>".
static func build(face: Dictionary, cell: float, accent: Color, dim := false) -> Control:
	var area := Rect2(Vector2.ZERO, field_size(cell))
	var root := Control.new()
	root.name = "StampFace"
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.custom_minimum_size = area.size
	root.size = area.size
	var rects := cell_rects(face, area)
	for i in rects.size():
		var chip := _chip(entry(face, i), cell, accent, dim)
		chip.name = "StampCell%d" % i
		chip.position = rects[i].position
		chip.size = rects[i].size
		root.add_child(chip)
	var soul := soul_id(face)
	if soul != "":
		var place := soul_rect(area)
		var tile := soul_tile(soul, place.size.x, dim)
		tile.position = place.position
		root.add_child(tile)
	var total := int(face.get("charges_max", 0))
	var left := int(face.get("charges", 0))
	var pips := pip_rects(total, area)
	if not pips.is_empty():
		var pad := cell * PIP_BED_PAD
		var bed := Panel.new()
		bed.name = "Ladungsleiste"
		bed.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var box := StyleBoxFlat.new()
		box.bg_color = PIP_BED
		box.set_corner_radius_all(int(ceilf(pips[0].size.y * 0.5 + pad)))
		bed.add_theme_stylebox_override("panel", box)
		var span := pips[0].merge(pips[pips.size() - 1]).grow(pad)
		bed.position = span.position
		bed.size = span.size
		root.add_child(bed)
	for i in pips.size():
		var pip := PipMark.new()
		pip.name = "Ladung%d" % i
		pip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pip.lit = i < left
		pip.tint = accent
		pip.position = pips[i].position
		pip.size = pips[i].size
		if dim:
			pip.modulate = PressNetView.DRAINED_MODULATE
		root.add_child(pip)
	return root

## Die ELEMENT-KACHEL einer Seele: Ordnungszahl oben links, Kürzel groß, im Leuchten der Seele.
static func soul_tile(essence_id: String, side: float, dim := false) -> Panel:
	var glow := soul_glow(essence_id)
	var tile := Panel.new()
	tile.name = "SoulTile"
	tile.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tile.size = Vector2.ONE * side
	tile.custom_minimum_size = tile.size
	var box := StyleBoxFlat.new()
	box.bg_color = Color(glow.r * 0.26, glow.g * 0.18, glow.b * 0.14)
	box.border_color = glow
	box.set_border_width_all(maxi(1, int(side * 0.06)))
	box.set_corner_radius_all(maxi(1, int(side * 0.1)))
	tile.add_theme_stylebox_override("panel", box)
	var number := CasinoStyle.label(str(Essence.number_of(essence_id)), side * 0.2, glow)
	number.name = "Ordnungszahl"
	number.position = Vector2(side * 0.1, side * 0.05)
	number.size = Vector2(side * 0.6, side * 0.26)
	tile.add_child(number)
	var symbol := CasinoStyle.label(Essence.symbol_of(essence_id), side * 0.44, glow,
		HORIZONTAL_ALIGNMENT_CENTER)
	symbol.name = "Kuerzel"
	symbol.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	symbol.position = Vector2(0.0, side * 0.24)
	symbol.size = Vector2(side, side * 0.66)
	tile.add_child(symbol)
	if dim:
		tile.modulate = PressNetView.DRAINED_MODULATE
	return tile

## Dieselbe Fläche im HOCHKANTEN Rahmen, wie die Karte sie trägt (Vierteldrehung im
## Uhrzeigersinn).
static func build_upright(face: Dictionary, cell: float, accent: Color, dim := false) -> Control:
	var root := build(face, cell, accent, dim)
	var span := root.size
	var host := Control.new()
	host.name = "StampFaceTurned"
	host.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host.custom_minimum_size = Vector2(span.y, span.x)
	host.size = host.custom_minimum_size
	root.rotation = PI * 0.5
	root.position = Vector2(span.y, 0.0)
	host.add_child(root)
	return host

static func pip_marks(drawing: Node) -> Array[PipMark]:
	var out: Array[PipMark] = []
	for node in drawing.find_children("Ladung*", "", true, false):
		if node is PipMark:
			out.append(node as PipMark)
	return out

static func filled_pips(drawing: Node) -> int:
	var count := 0
	for pip in pip_marks(drawing):
		if pip.lit:
			count += 1
	return count

static func _chip(item: Dictionary, cell: float, accent: Color, dim: bool) -> Panel:
	var kind := StampNet.kind_of(item)
	if kind == KIND_CATALYST:
		return _catalyst_chip(cell, dim)
	var chip := PressNetView.stamp_cell(item, cell, accent, dim)
	if kind == StampNet.KIND_POINTER:
		var arrow := DieNetView.PointerArrow.new()
		arrow.name = "Pfeil"
		arrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var dir: Vector2i = item.get("dir", Vector2i(1, 0))
		arrow.dir = Vector2(dir).normalized()
		var side := cell * ARROW_SHARE
		arrow.size = Vector2.ONE * side
		arrow.position = Vector2.ONE * (cell - side) * 0.5
		chip.add_child(arrow)
	return chip

static func _catalyst_chip(cell: float, dim: bool) -> Panel:
	var chip := Panel.new()
	chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var box := StyleBoxFlat.new()
	box.bg_color = PressNetView.EMPTY_CELL
	box.border_color = CATALYST_TINT
	box.set_border_width_all(maxi(1, int(cell * 0.08)))
	box.set_corner_radius_all(maxi(1, int(cell * 0.2)))
	chip.add_theme_stylebox_override("panel", box)
	var mark := GroundMark.new()
	mark.name = "Erdung"
	mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mark.tint = CATALYST_TINT
	mark.size = Vector2.ONE * cell
	chip.add_child(mark)
	if dim:
		chip.modulate = PressNetView.DRAINED_MODULATE
	return chip

## Ein Ladungs-Punkt: gefüllt = übrig, ein Ring = verbraucht.
class PipMark:
	extends Control
	var lit := true
	var tint := Color.WHITE

	func _draw() -> void:
		var radius := minf(size.x, size.y) * 0.5
		var rim := maxf(1.0, radius * 2.0 * StampShapeView.PIP_RIM / StampShapeView.PIP_SIZE)
		var center := size * 0.5
		if lit:
			draw_circle(center, radius, tint.lightened(0.2), true, -1.0, true)
			draw_circle(center, radius - rim, tint, true, -1.0, true)
		else:
			draw_circle(center, radius, Color(tint, StampShapeView.PIP_SPENT_ALPHA), true, -1.0, true)
			draw_circle(center, radius - rim * 0.5, Color(tint, 0.8), false, rim, true)

## Das Erdungszeichen des Katalysators: Stiel und drei kürzer werdende Balken.
class GroundMark:
	extends Control
	var tint := Color.WHITE

	func _draw() -> void:
		var w := maxf(1.5, size.x * 0.07)
		var mid := size.x * 0.5
		draw_line(Vector2(mid, size.y * 0.2), Vector2(mid, size.y * 0.5), tint, w)
		for k in 3:
			var half := size.x * (0.3 - 0.09 * k)
			var y := size.y * (0.5 + 0.12 * k)
			draw_line(Vector2(mid - half, y), Vector2(mid + half, y), tint, w)
