class_name BossStamp
extends Resource
## Der STEMPEL eines Deals: eine Form aus 1-4 Zellen, jede trägt genau EINE Wirkung
## (eine StampNet-Zelle). Gelegt wird er mit der Unterschrift auf den ECHTEN Würfel: er
## darf über jede Kante laufen, gedreht in Vierteldrehungen, nie gespiegelt.

const PUNKT := "punkt"
const PAAR := "paar"
const LINIE3 := "linie3"
const WINKEL3 := "winkel3"
const T4 := "t4"
const LINIE4 := "linie4"

## Form -> Zell-Versätze (Spalte, Zeile; Zeile wächst nach Bild-unten) in Ausgangslage.
const SHAPES := {
	PUNKT: [Vector2i(0, 0)],
	PAAR: [Vector2i(0, 0), Vector2i(1, 0)],
	LINIE3: [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0)],
	WINKEL3: [Vector2i(0, 0), Vector2i(0, 1), Vector2i(1, 1)],
	T4: [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(1, 1)],
	LINIE4: [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(3, 0)],
}
const SHAPE_NAMES := {
	PUNKT: "Punkt", PAAR: "Paar", LINIE3: "Linie", WINKEL3: "Winkel", T4: "T-Stück", LINIE4: "Linie",
}
const SIZE_SHAPES := {1: [PUNKT], 2: [PAAR], 3: [LINIE3, WINKEL3], 4: [T4, LINIE4]}

## Bezugssystem jeder Seite, wie sie im Netz gezeichnet ist: [Normale, Bild-rechts,
## Bild-unten] als Würfel-Vektoren. Ein Test hält es gegen DieNetView und DieDefinition.
const FACE_FRAMES := {
	0: [Vector3i(0, 0, 1), Vector3i(1, 0, 0), Vector3i(0, -1, 0)],
	1: [Vector3i(-1, 0, 0), Vector3i(0, 0, 1), Vector3i(0, -1, 0)],
	2: [Vector3i(0, -1, 0), Vector3i(1, 0, 0), Vector3i(0, 0, -1)],
	3: [Vector3i(0, 1, 0), Vector3i(1, 0, 0), Vector3i(0, 0, 1)],
	4: [Vector3i(1, 0, 0), Vector3i(0, 0, -1), Vector3i(0, -1, 0)],
	5: [Vector3i(0, 0, -1), Vector3i(-1, 0, 0), Vector3i(0, -1, 0)],
}

## Was die Stufe hergibt (vorläufig): Zellzahl, Augen gesamt auf Stufe 1, Sonder-Zellen.
## special = Chance der ersten, second = Chance der zweiten Sonder-Zelle.
const STAMP_RECIPES := {
	DealClause.Tier.ONE: {"cells": Vector2i(1, 2), "eyes": Vector2i(3, 5),
		"special": 0.0, "second": 0.0, "kinds": []},
	DealClause.Tier.TWO: {"cells": Vector2i(2, 3), "eyes": Vector2i(7, 10),
		"special": 0.5, "second": 0.0, "kinds": [StampNet.KIND_MATERIAL]},
	DealClause.Tier.THREE: {"cells": Vector2i(3, 4), "eyes": Vector2i(12, 16),
		"special": 1.0, "second": 0.5,
		"kinds": [StampNet.KIND_MATERIAL, StampNet.KIND_RUNE, StampNet.KIND_DOPE]},
}

@export var shape_id: String = PUNKT
@export var tier: int = DealClause.Tier.ONE
## Je Zelle {at: Vector2i (Versatz in Ausgangslage), cell: StampNet-Zelle}.
@export var cells: Array[Dictionary] = []

static func make(shape: String, cell_list: Array, stamp_tier: int = DealClause.Tier.ONE) -> BossStamp:
	var stamp := BossStamp.new()
	stamp.shape_id = shape
	stamp.tier = stamp_tier
	var offsets: Array = SHAPES.get(shape, SHAPES[PUNKT])
	for i in offsets.size():
		var cell: Dictionary = cell_list[i] if i < cell_list.size() else StampNet.value_cell(1)
		stamp.cells.append({"at": offsets[i], "cell": cell.duplicate()})
	return stamp

func size() -> int:
	return cells.size()

func cell_at(i: int) -> Dictionary:
	return cells[i]["cell"] if i >= 0 and i < cells.size() else {}

func base_offsets() -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for entry in cells:
		out.append(entry["at"])
	return out

## Versätze nach turns Vierteldrehungen im Uhrzeigersinn, auf (0,0) geschoben; Reihenfolge = Zellen.
func offsets(turns: int) -> Array[Vector2i]:
	return rotate_offsets(base_offsets(), turns)

static func rotate_offsets(list: Array[Vector2i], turns: int) -> Array[Vector2i]:
	var out: Array[Vector2i] = list.duplicate()
	for t in posmod(turns, 4):
		for i in out.size():
			out[i] = Vector2i(-out[i].y, out[i].x)
	if out.is_empty():
		return out
	var low := out[0]
	for v in out:
		low = Vector2i(mini(low.x, v.x), mini(low.y, v.y))
	for i in out.size():
		out[i] -= low
	return out

## Eine gedrehte Kopie (die Zellen behalten ihre Wirkung).
func rotated(turns: int) -> BossStamp:
	var copy := BossStamp.new()
	copy.shape_id = shape_id
	copy.tier = tier
	var turned := offsets(turns)
	for i in cells.size():
		copy.cells.append({"at": turned[i], "cell": (cells[i]["cell"] as Dictionary).duplicate()})
	return copy

## Die Seite mit dieser Normalen (-1 = keine).
static func face_of_normal(normal: Vector3i) -> int:
	for face: int in FACE_FRAMES:
		if FACE_FRAMES[face][0] == normal:
			return face
	return -1

## Kippt ein Bezugssystem [n, r, d] um einen Schritt im Bild der Seite über die Kante.
static func roll_frame(frame: Array, step: Vector2i) -> Array:
	var n: Vector3i = frame[0]
	var r: Vector3i = frame[1]
	var d: Vector3i = frame[2]
	if step == Vector2i(1, 0):
		return [r, -n, d]
	if step == Vector2i(-1, 0):
		return [-r, n, d]
	if step == Vector2i(0, 1):
		return [d, r, -n]
	if step == Vector2i(0, -1):
		return [-d, r, n]
	return frame

## Je Zelle die getroffene Seite, wenn Zelle cell auf Seite face liegt und der Stempel um
## turns Vierteldrehungen gedreht ist (im Bild dieser Seite). Leer = ungültig.
func faces_for(face: int, cell: int, turns: int) -> Array[int]:
	var none: Array[int] = []
	var offs := offsets(turns)
	if not FACE_FRAMES.has(face) or cell < 0 or cell >= offs.size():
		return none
	var frames := {cell: FACE_FRAMES[face]}
	var queue: Array[int] = [cell]
	while not queue.is_empty():
		var at: int = queue.pop_front()
		for other in offs.size():
			var step: Vector2i = offs[other] - offs[at]
			if frames.has(other) or absi(step.x) + absi(step.y) != 1:
				continue
			frames[other] = roll_frame(frames[at], step)
			queue.append(other)
	var out: Array[int] = []
	for i in offs.size():
		if not frames.has(i):
			return none
		var hit := face_of_normal(frames[i][0])
		if hit < 0 or out.has(hit):
			return none
		out.append(hit)
	return out

## Alle gültigen Lagen {face, cell, turns, faces}; Zelle 0 dient als Anker - so liegt jede
## physische Lage genau einmal in der Liste.
func placements() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if cells.is_empty():
		return out
	for turns in 4:
		for face: int in FACE_FRAMES:
			var faces := faces_for(face, 0, turns)
			if not faces.is_empty():
				out.append({"face": face, "cell": 0, "turns": turns, "faces": faces})
	return out

## Würfelt einen Stempel nach STAMP_RECIPES; frame_factor hebt die Augen wie jeden Laden-Würfel.
static func roll(stamp_tier: int, frame_factor: float = 1.0, rng: RandomNumberGenerator = null) -> BossStamp:
	var recipe: Dictionary = STAMP_RECIPES.get(stamp_tier, STAMP_RECIPES[DealClause.Tier.TWO])
	var count := StampNet._range(rng, recipe["cells"].x, recipe["cells"].y)
	var shapes: Array = SIZE_SHAPES[count]
	var shape: String = shapes[StampNet._range(rng, 0, shapes.size() - 1)]
	var kinds: Array = recipe["kinds"]
	var specials: Array[String] = []
	if not kinds.is_empty() and StampNet._roll_float(rng) < float(recipe["special"]):
		specials.append(kinds[StampNet._range(rng, 0, kinds.size() - 1)])
		if StampNet._roll_float(rng) < float(recipe["second"]):
			specials.append(kinds[StampNet._range(rng, 0, kinds.size() - 1)])
	# Eine Sonder-Zelle ersetzt eine Augen-Zelle, mindestens eine Augen-Zelle bleibt.
	specials = specials.slice(0, count - 1)
	var special_at: Array[int] = []
	while special_at.size() < specials.size():
		var at := StampNet._range(rng, 0, count - 1)
		if not special_at.has(at):
			special_at.append(at)
	var eyes := roundi(float(StampNet._range(rng, recipe["eyes"].x, recipe["eyes"].y)) * maxf(frame_factor, 1.0))
	var value_cells := count - specials.size()
	var shares: Array[int] = []
	for i in value_cells:
		shares.append(1)
	for i in maxi(0, eyes - value_cells):
		shares[StampNet._range(rng, 0, value_cells - 1)] += 1
	var cell_list: Array[Dictionary] = []
	var next_value := 0
	for i in count:
		var slot := special_at.find(i)
		if slot >= 0:
			cell_list.append(_special_cell(specials[slot], rng))
		else:
			cell_list.append(StampNet.value_cell(shares[next_value]))
			next_value += 1
	return make(shape, cell_list, stamp_tier)

static func _special_cell(kind: String, rng: RandomNumberGenerator) -> Dictionary:
	match kind:
		StampNet.KIND_MATERIAL:
			return StampNet.material_cell(StampNet._pick_material(rng))
		StampNet.KIND_RUNE:
			return StampNet.rune_cell(StampNet._pick_rune(rng))
		_:
			return StampNet.dope_cell()

func eye_total() -> int:
	var total := 0
	for entry in cells:
		var cell: Dictionary = entry["cell"]
		if StampNet.kind_of(cell) == StampNet.KIND_VALUE:
			total += int(cell.get("value", 0))
	return total

func special_count() -> int:
	var count := 0
	for entry in cells:
		if StampNet.kind_of(entry["cell"]) != StampNet.KIND_VALUE:
			count += 1
	return count

## Name einer Sonder-Zelle („Rubin“, „Nachglühen“, „Veredelung“; "" für Augen).
static func cell_name(cell: Dictionary) -> String:
	match StampNet.kind_of(cell):
		StampNet.KIND_MATERIAL:
			var material := DieMaterial.by_id(String(cell.get("id", "")))
			return material.display_name if material != null else ""
		StampNet.KIND_RUNE:
			var rune := Rune.by_id(String(cell.get("id", "")))
			return rune.display_name if rune != null else ""
		StampNet.KIND_DOPE:
			return "Veredelung"
	return ""

## „3 Zellen · +10 Augen · Rubin“.
func summary() -> String:
	var parts: Array[String] = ["%d %s" % [size(), "Zelle" if size() == 1 else "Zellen"]]
	var eyes := eye_total()
	if eyes > 0:
		parts.append("+%d Augen" % eyes)
	for entry in cells:
		var name := cell_name(entry["cell"])
		if name != "":
			parts.append(name)
	return " · ".join(parts)

## Reine Werte für die Ansicht.
func view() -> Dictionary:
	var list: Array[Dictionary] = []
	for entry in cells:
		var cell: Dictionary = entry["cell"]
		var kind := StampNet.kind_of(cell)
		list.append({"at": entry["at"], "kind": kind,
			"value": int(cell.get("value", 0)) if kind == StampNet.KIND_VALUE else 0,
			"material": String(cell.get("id", "")) if kind == StampNet.KIND_MATERIAL else "",
			"rune": String(cell.get("id", "")) if kind == StampNet.KIND_RUNE else "",
			"name": cell_name(cell)})
	return {"cells": list, "size": size(), "shape": shape_id,
		"shape_name": SHAPE_NAMES.get(shape_id, ""), "summary": summary(), "tier": tier}
