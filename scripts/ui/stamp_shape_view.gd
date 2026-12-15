class_name StampShapeView
extends RefCounted
## Die FLÄCHE einer Karte als reine Daten: Zellen des Stempels samt Ladungen, oder die Seele.
## Gezeichnet wird sie nirgends mehr - der Stempel ist ein Körper (StampStick).
##
## Eine FLÄCHE ist ein Dictionary {cells: [{at, cell}], charges, charges_max}; at in
## Ausgangslage (Drehung 0), cell eine StampNet-Zelle. Eine SEELEN-Karte trägt statt Zellen
## "soul" = Essenz-Id.

## Die Sorte des Katalysator-Zeichens (er trägt keinen Stempel).
const KIND_CATALYST := "catalyst"
const CATALYST_TINT := Color("#ffb347")

## Die Fläche einer Karte. Ohne Stempel (Katalysator) bleibt ihr Zeichen als Punkt.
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

## Das Leuchten einer Seele, auf höchstens 1 gedeckelt (die Kachel ist kein Bloom).
static func soul_glow(essence_id: String) -> Color:
	var glow := Essence.glow_for(essence_id)
	var top := maxf(glow.r, maxf(glow.g, glow.b))
	return Color(glow / top, 1.0) if top > 1.0 else Color(glow, 1.0)

## Was eine Stempel-Zelle tut. Der Pfeil zeigt in eine Richtung, nicht auf eine Seite.
static func cell_hint(cell: Dictionary) -> String:
	match StampNet.kind_of(cell):
		StampNet.KIND_POINTER:
			return "Pfeil: hebt die Nachbarseite in Pfeilrichtung auf die Augen dieser Seite"
		KIND_CATALYST:
			return "Katalysator: ohne Lage, wirkt auf die ganze Prägung"
	return StampNet.cell_hint(cell)
