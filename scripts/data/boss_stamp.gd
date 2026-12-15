class_name BossStamp
extends Resource
## Der STEMPEL eines Deals: eine Form aus 1-12 Zellen, jede trägt genau EINE Wirkung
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
const RING3 := "ring3"
const QUADRAT := "quadrat"
const S4 := "s4"
const U5 := "u5"
const ECKE5 := "ecke5"
const RING4 := "ring4"
const BARREN := "barren"
const TREPPE4 := "treppe4"
const BLITZ5 := "blitz5"

## Jede Form hängt über KANTEN zusammen (nie nur über Ecken).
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
	RING3: [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(0, 1), Vector2i(2, 1),
		Vector2i(0, 2), Vector2i(1, 2), Vector2i(2, 2)],
	QUADRAT: [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)],
	S4: [Vector2i(1, 0), Vector2i(2, 0), Vector2i(0, 1), Vector2i(1, 1)],
	U5: [Vector2i(0, 0), Vector2i(2, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(2, 1)],
	ECKE5: [Vector2i(0, 0), Vector2i(0, 1), Vector2i(0, 2), Vector2i(1, 2), Vector2i(2, 2)],
	RING4: [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(3, 0), Vector2i(0, 1),
		Vector2i(3, 1), Vector2i(0, 2), Vector2i(3, 2), Vector2i(0, 3), Vector2i(1, 3),
		Vector2i(2, 3), Vector2i(3, 3)],
	BARREN: [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(3, 0), Vector2i(0, 1),
		Vector2i(1, 1), Vector2i(2, 1), Vector2i(3, 1)],
	TREPPE4: [Vector2i(0, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(1, 2), Vector2i(2, 2),
		Vector2i(2, 3), Vector2i(3, 3)],
	BLITZ5: [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(2, 1), Vector2i(3, 1)],
}
const SHAPE_NAMES := {
	PUNKT: "Punkt", PAAR: "Paar", LINIE3: "Linie", WINKEL3: "Winkel", T4: "T-Stück", LINIE4: "Linie",
	KREUZ: "Kreuz", L5: "Haken", Y5: "Gabel", T5: "Anker", RING3: "Ring", QUADRAT: "Quadrat",
	S4: "Stufe", U5: "Bügel", ECKE5: "Ecke", RING4: "Rahmen", BARREN: "Barren",
	TREPPE4: "Treppe", BLITZ5: "Blitz",
}
## GRÖSSENKLASSE nach Umriß: klein = höchstens 3 Zellen in 3 × 2, mittel = bis 3 × 3, groß = eine Seite 4.
const CLASS_KLEIN := "klein"
const CLASS_MITTEL := "mittel"
const CLASS_GROSS := "gross"
const SHAPE_CLASS := {
	PUNKT: CLASS_KLEIN, PAAR: CLASS_KLEIN, LINIE3: CLASS_KLEIN, WINKEL3: CLASS_KLEIN,
	T4: CLASS_MITTEL, KREUZ: CLASS_MITTEL, T5: CLASS_MITTEL, RING3: CLASS_MITTEL, QUADRAT: CLASS_MITTEL,
	S4: CLASS_MITTEL, U5: CLASS_MITTEL, ECKE5: CLASS_MITTEL,
	LINIE4: CLASS_GROSS, L5: CLASS_GROSS, Y5: CLASS_GROSS, RING4: CLASS_GROSS, BARREN: CLASS_GROSS,
	TREPPE4: CLASS_GROSS, BLITZ5: CLASS_GROSS,
}
## Die Formen je Klasse, in Tabellen-Reihenfolge (der Zug ist gleichverteilt).
const CLASS_SHAPES := {
	CLASS_KLEIN: [PUNKT, PAAR, LINIE3, WINKEL3],
	CLASS_MITTEL: [T4, KREUZ, T5, RING3, QUADRAT, S4, U5, ECKE5],
	CLASS_GROSS: [LINIE4, L5, Y5, RING4, BARREN, TREPPE4, BLITZ5],
}
const SIZE_SHAPES := {1: [PUNKT], 2: [PAAR], 3: [LINIE3, WINKEL3], 4: [T4, LINIE4],
	5: [KREUZ, L5, Y5, T5]}
## Ein Pfeil des Stempels zeigt in eine dieser Richtungen (im Bild des ungedrehten Stempels).
const DIRECTIONS: Array[Vector2i] = [Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1)]
## Ein Pfeil hebt die Nachbarseite nur, wenn seine Seite mehr Augen trägt.
const FIZZLE_LOW := "low"

## Das BRETT eines Blocks: Spalte = Würfel des Blocks, Reihe = Seite (S1..S6).
const BOARD_COLUMNS := 6
const BOARD_ROWS := 6
## Kein Feld (Pfeil ins Leere, ungültige Lage).
const NO_CELL := Vector2i(-1, -1)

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

static func shape_class(shape: String) -> String:
	return String(SHAPE_CLASS.get(shape, CLASS_KLEIN))

## Umriß des Stempels in Ausgangslage (Breite, Höhe).
func bounds() -> Vector2i:
	var high := Vector2i(-1, -1)
	for at in base_offsets():
		high = Vector2i(maxi(high.x, at.x), maxi(high.y, at.y))
	return high + Vector2i.ONE

## Teilen zwei Feldlisten ein Feld?
static func cells_overlap(a: Array[Vector2i], b: Array[Vector2i]) -> bool:
	for at in a:
		if b.has(at):
			return true
	return false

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

## Je Zelle ihr Brettfeld (Spalte, Reihe), wenn Zelle cell auf (col, row) liegt und der
## Stempel um turns Vierteldrehungen gedreht ist; leer = ein Feld läge neben dem Brett.
func board_cells(col: int, row: int, cell: int, turns: int) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var offs := offsets(turns)
	if cell < 0 or cell >= offs.size():
		return out
	var anchor := Vector2i(col, row) - offs[cell]
	for off in offs:
		var at := anchor + off
		if not on_board(at):
			out.clear()
			return out
		out.append(at)
	return out

static func on_board(at: Vector2i) -> bool:
	return at.x >= 0 and at.x < BOARD_COLUMNS and at.y >= 0 and at.y < BOARD_ROWS

## Das Brettfeld, auf das der Pfeil der Zelle i in dieser Lage zeigt (NO_CELL = kein Pfeil,
## ungültige Lage oder neben dem Brett).
func board_pointer_target(col: int, row: int, cell: int, turns: int, i: int) -> Vector2i:
	var dir: Variant = cell_at(i).get("dir")
	if dir == null:
		return NO_CELL
	var at := board_cells(col, row, cell, turns)
	if i < 0 or i >= at.size():
		return NO_CELL
	var to: Vector2i = at[i] + rotate_dir(dir, turns)
	return to if on_board(to) else NO_CELL

## Alle gültigen Lagen {col, row, cell, turns, cells}; Zelle 0 ist der Anker, gleiche
## Feldmengen (symmetrische Formen) stehen nur einmal in der Liste.
func board_placements() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if cells.is_empty():
		return out
	var seen := {}
	for turns in 4:
		for row in BOARD_ROWS:
			for col in BOARD_COLUMNS:
				var at := board_cells(col, row, 0, turns)
				if at.is_empty():
					continue
				var key := str(at)
				if seen.has(key) and not _has_pointer():
					continue
				seen[key] = true
				out.append({"col": col, "row": row, "cell": 0, "turns": turns, "cells": at})
	return out

func _has_pointer() -> bool:
	for entry in cells:
		if (entry["cell"] as Dictionary).has("dir"):
			return true
	return false

## --- Die KARTEN-Stempel ---------------------------------------------------------
## Je Paketgröße (Pack.TIER_*): die Größenklasse der Form und das AUGEN-BUDGET der ganzen
## Form (vorläufig); es teilt sich gleich auf die Zellen, mindestens 1 je Zelle.
const CARD_RECIPES := [
	{"class": CLASS_KLEIN, "budget": Vector2i(2, 4)},
	{"class": CLASS_MITTEL, "budget": Vector2i(8, 12)},
	{"class": CLASS_GROSS, "budget": Vector2i(12, 18)},
]

## Augen je Zelle aus Budget und Zellzahl (große Formen breit, aber flach).
static func card_value(budget: int, count: int) -> int:
	return maxi(1, budget / maxi(count, 1))

## Stempel einer Regal-Karte: category ist die Engraving-Kategorie (Zahl, Material, Rune),
## tier die Paketgröße (sie wählt die Klasse, die Form fällt gleichverteilt darin);
## ALLE Zellen tragen dieselbe EINE Wirkung.
static func roll_card(category: String, card_tier: int, rng: RandomNumberGenerator = null) -> BossStamp:
	var recipe: Dictionary = CARD_RECIPES[clampi(card_tier, 0, CARD_RECIPES.size() - 1)]
	var shapes: Array = CLASS_SHAPES[recipe["class"]]
	var shape: String = shapes[StampNet._range(rng, 0, shapes.size() - 1)]
	var count: int = (SHAPES[shape] as Array).size()
	var cell: Dictionary
	match category:
		Engraving.CATEGORY_MATERIAL:
			cell = StampNet.material_cell(StampNet._pick_material(rng))
		Engraving.CATEGORY_DICE:
			cell = StampNet.rune_cell(StampNet._pick_rune(rng))
		_:
			var budget: Vector2i = recipe["budget"]
			cell = StampNet.value_cell(card_value(StampNet._range(rng, budget.x, budget.y), count))
	var cell_list: Array[Dictionary] = []
	for i in count:
		cell_list.append(cell.duplicate())
	return make(shape, cell_list, card_tier)

## Tragen alle Zellen dieselbe Wirkung?
func uniform() -> bool:
	for entry in cells:
		if entry["cell"] != cells[0]["cell"]:
			return false
	return true

## Sonder-Wirkungen (Pfeil, Veredelung, Operator, Faktor) gibt es nur einzellig.
static func is_special_kind(kind: String) -> bool:
	return kind in [StampNet.KIND_POINTER, StampNet.KIND_DOPE, StampNet.KIND_OPERATOR, StampNet.KIND_FACTOR]

## Der EINE Wert der Karte im Klartext: „+2 Augen“, „Rubin“, „Echo“, „×2“, „Pfeil“ …
func value_word() -> String:
	var cell := cell_at(0)
	match StampNet.kind_of(cell):
		StampNet.KIND_VALUE:
			return "+%d Augen" % int(cell.get("value", 0))
		StampNet.KIND_FACTOR:
			return StampNet.factor_glyph(int(cell.get("value", 1)))
		StampNet.KIND_POINTER:
			return "Pfeil"
		StampNet.KIND_OPERATOR:
			return StampNet.operator_cell_title(cell)
	return cell_name(cell)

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

## --- Formen ändern (Stationen der Werkstatt) ----------------------------------------
## Eine Form, die keine benannte ist (Formfräse).
const CUSTOM := "custom"
## Größte Seite einer Form (4 × 4).
const MAX_SIDE := 4
const CLASS_ORDER := [CLASS_KLEIN, CLASS_MITTEL, CLASS_GROSS]
const NEIGHBOURS := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]

func shape_name() -> String:
	return String(SHAPE_NAMES.get(shape_id, "Form"))

## Die Klasse dieses Stempels; eine freie Form nach ihrem Umriß.
func klass() -> String:
	if SHAPE_CLASS.has(shape_id):
		return String(SHAPE_CLASS[shape_id])
	return class_of_offsets(base_offsets())

## Klasse beliebiger Zellen: eine Seite 4 = groß, höchstens 3 Zellen in 3 × 2 = klein, sonst mittel.
static func class_of_offsets(list: Array) -> String:
	var box := box_of(list)
	if maxi(box.x, box.y) >= MAX_SIDE:
		return CLASS_GROSS
	if list.size() <= 3 and mini(box.x, box.y) <= 2 and maxi(box.x, box.y) <= 3:
		return CLASS_KLEIN
	return CLASS_MITTEL

static func next_class(k: String) -> String:
	var i := CLASS_ORDER.find(k)
	return CLASS_ORDER[clampi(i + 1, 0, CLASS_ORDER.size() - 1)]

static func class_rank(k: String) -> int:
	return maxi(CLASS_ORDER.find(k), 0)

## Breite und Höhe des Umrisses.
static func box_of(list: Array) -> Vector2i:
	if list.is_empty():
		return Vector2i.ZERO
	var lo := Vector2i(list[0])
	var hi := Vector2i(list[0])
	for at: Vector2i in list:
		lo = Vector2i(mini(lo.x, at.x), mini(lo.y, at.y))
		hi = Vector2i(maxi(hi.x, at.x), maxi(hi.y, at.y))
	return hi - lo + Vector2i.ONE

## Auf (0,0) geschoben, Reihenfolge bleibt.
static func normalized(list: Array) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	if list.is_empty():
		return out
	var lo := Vector2i(list[0])
	for at: Vector2i in list:
		lo = Vector2i(mini(lo.x, at.x), mini(lo.y, at.y))
	for at: Vector2i in list:
		out.append(at - lo)
	return out

## Hängen die Zellen über Kanten zusammen?
static func connected(list: Array) -> bool:
	if list.is_empty():
		return false
	var seen := {Vector2i(list[0]): true}
	var todo: Array[Vector2i] = [Vector2i(list[0])]
	while not todo.is_empty():
		var at: Vector2i = todo.pop_back()
		for step: Vector2i in NEIGHBOURS:
			var next := at + step
			if list.has(next) and not seen.has(next):
				seen[next] = true
				todo.append(next)
	return seen.size() == list.size()

## Die benannte Form genau dieser Zellen (gleiche Lage), sonst CUSTOM.
static func shape_of_offsets(list: Array) -> String:
	var mine := normalized(list)
	for id: String in SHAPES:
		var theirs: Array = SHAPES[id]
		if theirs.size() != mine.size():
			continue
		var same := true
		for at: Vector2i in mine:
			if not theirs.has(at):
				same = false
				break
		if same:
			return id
	return CUSTOM

## Eine echte Kopie (Zellen samt Wirkung).
func copy() -> BossStamp:
	var out := BossStamp.new()
	out.shape_id = shape_id
	out.tier = tier
	for entry in cells:
		out.cells.append({"at": entry["at"], "cell": (entry["cell"] as Dictionary).duplicate(true)})
	return out

## Ein Stempel mit diesen Zellen, jede trägt cell (gleichförmig).
static func of_offsets(list: Array, cell: Dictionary, stamp_tier: int = DealClause.Tier.ONE) -> BossStamp:
	var out := BossStamp.new()
	var offs := normalized(list)
	out.shape_id = shape_of_offsets(offs)
	out.tier = stamp_tier
	for at in offs:
		out.cells.append({"at": at, "cell": cell.duplicate(true)})
	return out

## Freie Nachbarfelder (Koordinaten der Ausgangslage, auch negativ), an denen eine Zelle
## ansetzen darf, ohne den Umriß über 4 × 4 zu heben.
func add_spots() -> Array[Vector2i]:
	var own := base_offsets()
	var out: Array[Vector2i] = []
	for at in own:
		for step: Vector2i in NEIGHBOURS:
			var spot := at + step
			if own.has(spot) or out.has(spot):
				continue
			var grown: Array = own.duplicate()
			grown.append(spot)
			var box := box_of(grown)
			if box.x <= MAX_SIDE and box.y <= MAX_SIDE:
				out.append(spot)
	return out

## Zellen, die abgenommen werden dürfen: nie die letzte, der Rest bleibt verbunden.
func remove_spots() -> Array[Vector2i]:
	var own := base_offsets()
	var out: Array[Vector2i] = []
	if own.size() < 2:
		return out
	for at in own:
		var rest: Array = own.duplicate()
		rest.erase(at)
		if connected(rest):
			out.append(at)
	return out

## Augen je Zelle (0 = keine Zahl-Wirkung).
func value() -> int:
	var cell := cell_at(0)
	return int(cell.get("value", 0)) if StampNet.kind_of(cell) == StampNet.KIND_VALUE else 0

## Augen der ganzen Form.
func budget() -> int:
	return value() * size()

## Eine Form der Klasse, gleichverteilt.
static func roll_class_shape(k: String, rng: RandomNumberGenerator = null) -> String:
	var shapes: Array = CLASS_SHAPES.get(k, CLASS_SHAPES[CLASS_KLEIN])
	return String(shapes[StampNet._range(rng, 0, shapes.size() - 1)])

## Drei neue Wirkungen derselben Sorte (Wandler), nie die alte: Zahl drei Werte um den alten,
## Material drei andere, Rune die übrigen.
func effect_options(rng: RandomNumberGenerator = null) -> Array[Dictionary]:
	var cell := cell_at(0)
	var out: Array[Dictionary] = []
	var pool: Array = []
	match StampNet.kind_of(cell):
		StampNet.KIND_VALUE:
			var v := value()
			for step in [1, -1, 2, -2, 3, 4]:
				if v + step >= 1:
					pool.append(v + step)
			pool = _shuffled(pool, rng).slice(0, 3)
			pool.sort()
			for amount: int in pool:
				out.append(StampNet.value_cell(amount))
		StampNet.KIND_MATERIAL:
			for material in DieMaterial.all():
				if material.id != String(cell.get("id", "")):
					pool.append(material.id)
			for id: String in _shuffled(pool, rng).slice(0, 3):
				out.append(StampNet.material_cell(id))
		StampNet.KIND_RUNE:
			for rune in Rune.all():
				if rune.id != String(cell.get("id", "")):
					pool.append(rune.id)
			for id: String in _shuffled(pool, rng).slice(0, 3):
				out.append(StampNet.rune_cell(id))
	return out

static func _shuffled(list: Array, rng: RandomNumberGenerator) -> Array:
	var out := list.duplicate()
	for i in range(out.size() - 1, 0, -1):
		var j := StampNet._range(rng, 0, i)
		var held: Variant = out[i]
		out[i] = out[j]
		out[j] = held
	return out
