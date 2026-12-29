class_name StampNet
extends Resource
## Das ZELL-VOKABULAR der Stempel: Zell-Sorten, Zell-Konstruktoren, der Operator-Katalog
## und ihre Lesarten. Je Zelle GENAU EINES: Zahl, Faktor, Material, Operator
## oder Pfeil. Gelegt wird ein Stempel in CardStamping.

## Zell-Sorten - "kind" entscheidet, welche weiteren Felder eine Zelle trägt.
const KIND_VALUE := "value"        # {"value": int}
const KIND_FACTOR := "factor"      # {"value": int} - vervielfacht die ganze Seite (Augen samt Summe)
const KIND_MATERIAL := "material"  # {"id": DieMaterial-id, "level": 1 bis 3}
const KIND_OPERATOR := "operator"  # {"id": OP_*}
const KIND_POINTER := "pointer"    # {"to": Nachbarseite}

## --- Die OPERATOREN ------------------------------------------------------------
## Sonderbestand: genau eine Operator-Zelle je Karte.

const OP_DOUBLER := "doubler"
const OP_MIRROR := "mirror"
## Seit dem 2026-12-06 (Spieler-Entscheid): Raster, Prisma; die Blaupause ist am 2026-12-13 gestorben.
const OP_RASTER := "raster"
const OP_PRISM := "prism"

## Die Faktoren: ×4 auf einer Zelle, ×2 auf zwei.
const OP_QUAD := "quad"
const OP_TWIN := "twin"

const OPERATOR_IDS := [OP_DOUBLER, OP_QUAD, OP_TWIN, OP_MIRROR, OP_RASTER, OP_PRISM]
## Faktor-Operatoren: ihr Stempel trägt Faktor-Zellen [Zellen, Faktor].
const FACTOR_OPERATORS := {OP_DOUBLER: [1, 2], OP_QUAD: [1, 4], OP_TWIN: [2, 2]}

## Die Ziel-Endziffer eines Rasters steht in der Zelle ("value"), gewürfelt 1-6.
const RASTER_DIGITS := [1, 6]

const OPERATORS := {
	OP_DOUBLER: {"name": "Verdoppler", "glyph": "×2", "price": 60, "rarity": Pack.RARITY_EPIC,
		"effect": "Verdoppelt diese Seite - Augen des Würfels samt bisherigen Boni"},
	OP_QUAD: {"name": "Vervierfacher", "glyph": "×4", "price": 110, "rarity": Pack.RARITY_LEGENDARY,
		"effect": "Vervierfacht diese Seite - Augen des Würfels samt bisherigen Boni"},
	OP_TWIN: {"name": "Zwilling", "glyph": "×2", "price": 100, "rarity": Pack.RARITY_LEGENDARY,
		"effect": "Verdoppelt zwei benachbarte Seiten - Augen des Würfels samt bisherigen Boni"},
	OP_MIRROR: {"name": "Spiegel", "glyph": "⇄", "price": 55, "rarity": Pack.RARITY_EPIC,
		"effect": "Kopiert die Summe dieser Seite auf die Gegenseite"},
	OP_RASTER: {"name": "Raster", "glyph": "≈", "price": 60, "rarity": Pack.RARITY_EPIC,
		"effect": "Rundet jede Seite auf die nächste Zahl mit der Endziffer %d"},
	OP_PRISM: {"name": "Prisma", "glyph": "❖", "price": 95, "rarity": Pack.RARITY_LEGENDARY,
		"effect": "Breitet das Material dieser Seite auf alle vier Nachbarseiten aus"},
}

static func operator_name(op_id: String) -> String:
	return String(Dictionary(OPERATORS.get(op_id, {})).get("name", ""))

## digit nur beim Raster: seine Ziel-Endziffer (0 = die Wirkung ohne Zahl).
static func operator_effect(op_id: String, digit := 0) -> String:
	var text := String(Dictionary(OPERATORS.get(op_id, {})).get("effect", ""))
	if op_id == OP_RASTER:
		return text % digit if digit > 0 else text.replace(" %d", "")
	return text

static func operator_glyph(op_id: String, digit := 0) -> String:
	var glyph := String(Dictionary(OPERATORS.get(op_id, {})).get("glyph", ""))
	return glyph + str(digit) if op_id == OP_RASTER and digit > 0 else glyph

## Name auf der Karte: das Raster nennt seine Ziffer ("Raster 6").
static func operator_title(op_id: String, digit := 0) -> String:
	var title := operator_name(op_id)
	return "%s %d" % [title, digit] if op_id == OP_RASTER and digit > 0 else title

## Dieselben drei Lesarten an einer Zelle.
static func operator_cell_glyph(cell: Dictionary) -> String:
	return operator_glyph(String(cell.get("id", "")), int(cell.get("value", 0)))

static func operator_cell_effect(cell: Dictionary) -> String:
	return operator_effect(String(cell.get("id", "")), int(cell.get("value", 0)))

static func operator_cell_title(cell: Dictionary) -> String:
	return operator_title(String(cell.get("id", "")), int(cell.get("value", 0)))

static func operator_price(op_id: String) -> int:
	return int(Dictionary(OPERATORS.get(op_id, {})).get("price", 0))

static func operator_rarity(op_id: String) -> int:
	return int(Dictionary(OPERATORS.get(op_id, {})).get("rarity", Pack.RARITY_COMMON))

static func is_operator_id(op_id: String) -> bool:
	return OPERATORS.has(op_id)

static func is_factor_operator(op_id: String) -> bool:
	return FACTOR_OPERATORS.has(op_id)

## --- Zellen --------------------------------------------------------------------

static func value_cell(amount: int) -> Dictionary:
	return {"kind": KIND_VALUE, "value": amount}

static func factor_cell(factor: int) -> Dictionary:
	return {"kind": KIND_FACTOR, "value": factor}

static func material_cell(material_id: String, level := 1) -> Dictionary:
	return {"kind": KIND_MATERIAL, "id": material_id, "level": level}

## Stufe einer Material-Zelle (ohne Eintrag 1).
static func cell_level(cell: Dictionary) -> int:
	return int(cell.get("level", 1))

static func operator_cell(op_id: String, digit := 0) -> Dictionary:
	if op_id == OP_RASTER:
		return {"kind": KIND_OPERATOR, "id": op_id, "value": digit}
	return {"kind": KIND_OPERATOR, "id": op_id}

static func pointer_cell(to_face: int) -> Dictionary:
	return {"kind": KIND_POINTER, "to": to_face}

## Sorte einer Zelle ("" = leer).
static func kind_of(cell: Dictionary) -> String:
	return String(cell.get("kind", ""))

static func factor_glyph(factor: int) -> String:
	return "×%d" % factor

## --- Anzeige -------------------------------------------------------------------

## Was EINE Zelle tut, im Klartext ("" = leere Zelle). Die Quellen sind die
## bestehenden: das Material seine Seiten-Zeile, der Operator seine
## Wirkung - hier wird nichts zweitformuliert.
static func cell_hint(cell: Dictionary) -> String:
	match kind_of(cell):
		KIND_VALUE:
			return "Zahl: +%d auf diese Seite" % int(cell.get("value", 0))
		KIND_FACTOR:
			var factor := factor_glyph(int(cell.get("value", 0)))
			return "Multiplikator: %s auf die ganze Seite - Augen des Würfels samt bisherigen Boni" % factor
		KIND_MATERIAL:
			return DieMaterial.face_hint(String(cell.get("id", "")), cell_level(cell))
		KIND_OPERATOR:
			return "%s: %s" % [operator_cell_title(cell), operator_cell_effect(cell)]
		KIND_POINTER:
			return "Pointer: kopiert diese Seite auf Seite %d" % (int(cell.get("to", 0)) + 1)
	return ""

## --- Wurf-Werkzeug -------------------------------------------------------------

static func _roll_float(rng: RandomNumberGenerator) -> float:
	return rng.randf() if rng != null else randf()

static func _range(rng: RandomNumberGenerator, from: int, to: int) -> int:
	if to <= from:
		return from
	if rng != null:
		return rng.randi_range(from, to)
	return randi_range(from, to)

## Materialien fallen nach der SELTENHEIT ihrer Gravur (Engraving.RARITY_WEIGHTS);
## die Tabelle wird EINMAL gebaut.
static var _material_weights: Dictionary = {}

static func _material_table() -> Dictionary:
	if _material_weights.is_empty():
		for material in DieMaterial.all():
			_material_weights[material.id] = Engraving.weight_of(material.id)
	return _material_weights

static func _pick_material(rng: RandomNumberGenerator) -> String:
	return _pick_weighted(_material_table(), rng)

## count VERSCHIEDENE Materialien nach denselben Gewichten.
static func pick_materials(count: int, rng: RandomNumberGenerator = null) -> Array[String]:
	var left := _material_table().duplicate()
	var out: Array[String] = []
	for i in mini(count, left.size()):
		out.append(_pick_weighted(left, rng))
		left.erase(out[i])
	return out

static func _pick_weighted(weights: Dictionary, rng: RandomNumberGenerator) -> String:
	var total := 0.0
	for weight: float in weights.values():
		total += weight
	if total <= 0.0:
		return String(weights.keys()[0]) if not weights.is_empty() else ""
	var roll := _roll_float(rng) * total
	var last := ""
	for id: String in weights:
		roll -= float(weights[id])
		last = id
		if roll < 0.0:
			return id
	return last
