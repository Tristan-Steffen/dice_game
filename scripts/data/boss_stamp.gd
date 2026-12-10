class_name BossStamp
extends Resource
## Der STEMPEL eines Deals: eine Form aus 1-4 Zellen, jede trägt genau EINE Wirkung
## (eine StampNet-Zelle). Gelegt wird er mit der Unterschrift auf den ECHTEN Würfel: er
## darf über jede Kante laufen, gedreht in Vierteldrehungen, nie gespiegelt. Seit dem
## 2026-12-09 trägt auch jede Karte (Pack.stamp) einen; gebucht wird in CardStamping.

const PUNKT := "punkt"
const PAAR := "paar"
const LINIE3 := "linie3"
const WINKEL3 := "winkel3"
const T4 := "t4"
const LINIE4 := "linie4"
const KREUZ := "kreuz"
const L5 := "l5"
const Y5 := "y5"
const T5 := "t5"

## Form -> Zell-Versätze (Spalte, Zeile; Zeile wächst nach Bild-unten) in Ausgangslage.
const SHAPES := {
	PUNKT: [Vector2i(0, 0)],
	PAAR: [Vector2i(0, 0), Vector2i(1, 0)],
	LINIE3: [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0)],
	WINKEL3: [Vector2i(0, 0), Vector2i(0, 1), Vector2i(1, 1)],
	T4: [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(1, 1)],
	LINIE4: [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(3, 0)],
	KREUZ: [Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(2, 1), Vector2i(1, 2)],
	L5: [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(3, 0), Vector2i(0, 1)],
	Y5: [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(3, 0), Vector2i(1, 1)],
	T5: [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(1, 1), Vector2i(1, 2)],
}
const SHAPE_NAMES := {
	PUNKT: "Punkt", PAAR: "Paar", LINIE3: "Linie", WINKEL3: "Winkel", T4: "T-Stück", LINIE4: "Linie",
	KREUZ: "Kreuz", L5: "Haken", Y5: "Gabel", T5: "Anker",
}
const SIZE_SHAPES := {1: [PUNKT], 2: [PAAR], 3: [LINIE3, WINKEL3], 4: [T4, LINIE4],
	5: [KREUZ, L5, Y5, T5]}
## Ein Pfeil des Stempels zeigt in eine dieser Richtungen (im Bild des ungedrehten Stempels).
const DIRECTIONS: Array[Vector2i] = [Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1)]
## Ein Pfeil hebt die Nachbarseite nur, wenn seine Seite mehr Augen trägt.
const FIZZLE_LOW := "low"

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

## Was die Stufe hergibt (vorläufig): Zellzahl, Augen gesamt auf Stufe 1 (verteilt auf die
## Augen-Zellen - wenige Zellen heißt starke Zellen), Sonder-Zellen nach Gewicht.
## special = Chance der ersten, second = Chance der zweiten Sonder-Zelle; factors = die
## möglichen Faktoren einer Faktor-Zelle.
const STAMP_RECIPES := {
	DealClause.Tier.ONE: {"cells": Vector2i(1, 3), "eyes": Vector2i(3, 5),
		"special": 0.0, "second": 0.0, "kinds": {}, "factors": [2]},
	DealClause.Tier.TWO: {"cells": Vector2i(1, 4), "eyes": Vector2i(10, 14),
		"special": 1.0, "second": 0.0, "factors": [2],
		"kinds": {StampNet.KIND_MATERIAL: 4, StampNet.KIND_RUNE: 3, StampNet.KIND_FACTOR: 1,
			StampNet.KIND_POINTER: 1}},
	DealClause.Tier.THREE: {"cells": Vector2i(1, 5), "eyes": Vector2i(20, 26),
		"special": 1.0, "second": 0.75, "factors": [2, 3],
		"kinds": {StampNet.KIND_MATERIAL: 2, StampNet.KIND_RUNE: 2, StampNet.KIND_DOPE: 1,
			StampNet.KIND_FACTOR: 2, StampNet.KIND_POINTER: 2}},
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
		var cell := (cells[i]["cell"] as Dictionary).duplicate()
		if cell.has("dir"):
			cell["dir"] = rotate_dir(cell["dir"], turns)
		copy.cells.append({"at": turned[i], "cell": cell})
	return copy

## Eine Richtung nach turns Vierteldrehungen im Uhrzeigersinn (wie rotate_offsets).
static func rotate_dir(dir: Vector2i, turns: int) -> Vector2i:
	var out := dir
	for t in posmod(turns, 4):
		out = Vector2i(-out.y, out.x)
	return out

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
	var out: Array[int] = []
	for frame: Array in frames_for(face, cell, turns):
		out.append(face_of_normal(frame[0]))
	return out

## Je Zelle ihr Bezugssystem [Normale, rechts, unten] in dieser Lage; leer = ungültig.
func frames_for(face: int, cell: int, turns: int) -> Array:
	var none: Array = []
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
	var out: Array = []
	var seen: Array[int] = []
	for i in offs.size():
		if not frames.has(i):
			return none
		var hit := face_of_normal(frames[i][0])
		if hit < 0 or seen.has(hit):
			return none
		seen.append(hit)
		out.append(frames[i])
	return out

## Die Seite, auf die der Pfeil der Zelle i in dieser Lage zeigt (-1 = kein Pfeil, ungültig).
func pointer_target(face: int, cell: int, turns: int, i: int) -> int:
	var dir: Variant = cell_at(i).get("dir")
	if dir == null:
		return -1
	var frames := frames_for(face, cell, turns)
	if i < 0 or i >= frames.size():
		return -1
	return face_of_normal(roll_frame(frames[i], rotate_dir(dir, turns))[0])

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
## Eine Veredelung fällt nur, wenn allow_dope sagt, daß der Boss-Würfel ein unveredeltes Material trägt.
static func roll(stamp_tier: int, frame_factor: float = 1.0, rng: RandomNumberGenerator = null,
		allow_dope := false) -> BossStamp:
	var recipe: Dictionary = STAMP_RECIPES.get(stamp_tier, STAMP_RECIPES[DealClause.Tier.TWO])
	var count := StampNet._range(rng, recipe["cells"].x, recipe["cells"].y)
	var shapes: Array = SIZE_SHAPES[count]
	var shape: String = shapes[StampNet._range(rng, 0, shapes.size() - 1)]
	var kinds: Dictionary = (recipe["kinds"] as Dictionary).duplicate()
	if not allow_dope:
		kinds.erase(StampNet.KIND_DOPE)
	var specials: Array[String] = []
	if not kinds.is_empty() and StampNet._roll_float(rng) < float(recipe["special"]):
		specials.append(_pick_kind(kinds, rng))
		if StampNet._roll_float(rng) < float(recipe["second"]):
			specials.append(_pick_kind(kinds, rng))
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
			cell_list.append(_special_cell(specials[slot], recipe["factors"], rng))
		else:
			cell_list.append(StampNet.value_cell(shares[next_value]))
			next_value += 1
	return make(shape, cell_list, stamp_tier)

## --- Der WERT eines Stempels (Deal-Karten) --------------------------------------------
## Augen zählen ihren Betrag, jede Sonder-Zelle einen festen Wert.
const VALUE_MATERIAL := 6
const VALUE_RUNE := 6
const VALUE_DOPE := 8
const VALUE_POINTER := 8
const VALUE_OPERATOR := 10
const VALUE_FACTORS := {2: 12, 3: 20}

static func cell_value(cell: Dictionary) -> int:
	match StampNet.kind_of(cell):
		StampNet.KIND_VALUE:
			return int(cell.get("value", 0))
		StampNet.KIND_MATERIAL:
			return VALUE_MATERIAL
		StampNet.KIND_RUNE:
			return VALUE_RUNE
		StampNet.KIND_DOPE:
			return VALUE_DOPE
		StampNet.KIND_POINTER:
			return VALUE_POINTER
		StampNet.KIND_FACTOR:
			return int(VALUE_FACTORS.get(int(cell.get("value", 2)), VALUE_FACTORS[2]))
		StampNet.KIND_OPERATOR:
			return VALUE_OPERATOR
	return 0

## Summe der Zell-Werte.
func value() -> int:
	var total := 0
	for entry in cells:
		total += cell_value(entry["cell"])
	return total

## Wert einer Sonder-Zelle dieser Art vor dem Wurf (der Faktor mit seinem kleinsten).
static func _kind_value(kind: String, factors: Array) -> int:
	match kind:
		StampNet.KIND_MATERIAL:
			return VALUE_MATERIAL
		StampNet.KIND_RUNE:
			return VALUE_RUNE
		StampNet.KIND_DOPE:
			return VALUE_DOPE
		StampNet.KIND_POINTER:
			return VALUE_POINTER
		StampNet.KIND_FACTOR:
			var low := 99
			for f in factors:
				low = mini(low, int(VALUE_FACTORS.get(int(f), 99)))
			return low
	return 0

## Ein Stempel auf einen WERT: Form und Sonder-Zellen nach STAMP_RECIPES (nur, was in den
## Wert paßt; die Veredelung ist immer erlaubt), die Augen füllen den Rest. eye_factor hebt
## die Augen (Fortschrittsstufe); jede Augen-Zelle trägt mindestens 1.
static func roll_valued(stamp_tier: int, target: float, eye_factor: float = 1.0,
		rng: RandomNumberGenerator = null) -> BossStamp:
	var recipe: Dictionary = STAMP_RECIPES.get(stamp_tier, STAMP_RECIPES[DealClause.Tier.TWO])
	var count := StampNet._range(rng, recipe["cells"].x, recipe["cells"].y)
	var shapes: Array = SIZE_SHAPES[count]
	var shape: String = shapes[StampNet._range(rng, 0, shapes.size() - 1)]
	var factors: Array = recipe["factors"]
	var wanted: Array[bool] = []
	if StampNet._roll_float(rng) < float(recipe["special"]):
		wanted.append(true)
		if StampNet._roll_float(rng) < float(recipe["second"]):
			wanted.append(true)
	var specials: Array[Dictionary] = []
	var spent := 0
	for i in mini(wanted.size(), count - 1):
		# Die Augen-Zellen brauchen je mindestens 1; nur Arten, die noch hineinpassen.
		var room := target - float(spent) - float(count - specials.size() - 1)
		var kinds: Dictionary = {}
		for kind: String in recipe["kinds"]:
			if float(_kind_value(kind, factors)) <= room:
				kinds[kind] = recipe["kinds"][kind]
		if kinds.is_empty():
			break
		var cell := _special_cell(_pick_kind(kinds, rng), _fitting_factors(factors, room), rng)
		spent += cell_value(cell)
		specials.append(cell)
	var special_at: Array[int] = []
	while special_at.size() < specials.size():
		var at := StampNet._range(rng, 0, count - 1)
		if not special_at.has(at):
			special_at.append(at)
	var value_cells := count - specials.size()
	var eyes := maxi(value_cells, roundi(maxf(target - float(spent), 0.0) * maxf(eye_factor, 1.0)))
	var shares: Array[int] = []
	for i in value_cells:
		shares.append(1)
	for i in eyes - value_cells:
		shares[StampNet._range(rng, 0, value_cells - 1)] += 1
	var cell_list: Array[Dictionary] = []
	var next_value := 0
	for i in count:
		var slot := special_at.find(i)
		if slot >= 0:
			cell_list.append(specials[slot])
		else:
			cell_list.append(StampNet.value_cell(shares[next_value]))
			next_value += 1
	return make(shape, cell_list, stamp_tier)

static func _fitting_factors(factors: Array, room: float) -> Array:
	var out: Array = []
	for f in factors:
		if float(VALUE_FACTORS.get(int(f), 99)) <= room:
			out.append(f)
	return out if not out.is_empty() else factors

static func _pick_kind(kinds: Dictionary, rng: RandomNumberGenerator) -> String:
	var total := 0
	for kind: String in kinds:
		total += int(kinds[kind])
	var roll := StampNet._range(rng, 1, total)
	for kind: String in kinds:
		roll -= int(kinds[kind])
		if roll <= 0:
			return kind
	return kinds.keys().back()

static func _special_cell(kind: String, factors: Array, rng: RandomNumberGenerator) -> Dictionary:
	match kind:
		StampNet.KIND_MATERIAL:
			return StampNet.material_cell(StampNet._pick_material(rng))
		StampNet.KIND_RUNE:
			return StampNet.rune_cell(StampNet._pick_rune(rng))
		StampNet.KIND_FACTOR:
			return StampNet.factor_cell(int(factors[StampNet._range(rng, 0, factors.size() - 1)]))
		StampNet.KIND_POINTER:
			return pointer_cell(DIRECTIONS[StampNet._range(rng, 0, DIRECTIONS.size() - 1)])
		_:
			return StampNet.dope_cell()

## --- Die KARTEN-Stempel ---------------------------------------------------------
## Je Paketgröße (Pack.TIER_*): Zellzahl, Augen JE Zelle (wie StampNet.NUMBER_VALUES) und
## die Chance, daß eine Material-Karte all ihre Zellen in EIN Material gießt.
const CARD_RECIPES := [
	{"cells": Vector2i(1, 2), "values": Vector2i(1, 2), "monolith": 0.0},
	{"cells": Vector2i(2, 4), "values": Vector2i(1, 3), "monolith": 0.0},
	{"cells": Vector2i(3, 5), "values": Vector2i(2, 5), "monolith": 0.3},
]

## Stempel einer Regal-Karte: category ist die Engraving-Kategorie (Zahl, Material, Rune),
## tier die Paketgröße; jede Zelle trägt eine Wirkung ihrer Sorte.
static func roll_card(category: String, card_tier: int, rng: RandomNumberGenerator = null) -> BossStamp:
	var recipe: Dictionary = CARD_RECIPES[clampi(card_tier, 0, CARD_RECIPES.size() - 1)]
	var count := StampNet._range(rng, recipe["cells"].x, recipe["cells"].y)
	var shapes: Array = SIZE_SHAPES[count]
	var shape: String = shapes[StampNet._range(rng, 0, shapes.size() - 1)]
	var monolith := ""
	if category == Engraving.CATEGORY_MATERIAL and StampNet._roll_float(rng) < float(recipe["monolith"]):
		monolith = StampNet._pick_material(rng)
	var cell_list: Array[Dictionary] = []
	for i in count:
		match category:
			Engraving.CATEGORY_MATERIAL:
				cell_list.append(StampNet.material_cell(monolith if monolith != "" else StampNet._pick_material(rng)))
			Engraving.CATEGORY_DICE:
				cell_list.append(StampNet.rune_cell(StampNet._pick_rune(rng)))
			_:
				cell_list.append(StampNet.value_cell(StampNet._range(rng, recipe["values"].x, recipe["values"].y)))
	return make(shape, cell_list, card_tier)

## Ein Stempel aus count Zellen derselben Wirkung (Fixinhalt); Form nach Zellzahl, höchstens fünf.
static func filled(cell: Dictionary, count := 1) -> BossStamp:
	var n := clampi(count, 1, 5)
	var cell_list: Array[Dictionary] = []
	for i in n:
		cell_list.append(cell)
	return make(SIZE_SHAPES[n][0], cell_list)

static func dope_card() -> BossStamp:
	return filled(StampNet.dope_cell())

## Die Pfeil-Karte (Pointer): der Spieler dreht sie in die Richtung, die er will.
static func pointer_card(dir := Vector2i(1, 0)) -> BossStamp:
	return filled(pointer_cell(dir))

static func factor_card(factor := 2) -> BossStamp:
	return filled(StampNet.factor_cell(factor))

static func operator_card(op_id: String, digit := 0) -> BossStamp:
	return filled(StampNet.operator_cell(op_id, digit))

## Ein Pfeil des Stempels: hebt die Nachbarseite in Richtung dir auf die Augen seiner Seite.
static func pointer_cell(dir: Vector2i) -> Dictionary:
	return {"kind": StampNet.KIND_POINTER, "dir": dir}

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

## Name einer Sonder-Zelle („Rubin“, „Echo“, „Veredelung“, „×2“, „Pfeil“; "" für Augen).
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
