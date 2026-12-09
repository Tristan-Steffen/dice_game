class_name StampNet
extends Resource
## Das ZELL-VOKABULAR der Stempel: Zell-Sorten, Zell-Konstruktoren, der Operator-Katalog
## und ihre Lesarten. Je Zelle GENAU EINES: Zahl, Faktor, Material, Rune, Operator,
## Veredelung oder Pfeil. Gelegt wird ein Stempel in CardStamping.

## Zell-Sorten - "kind" entscheidet, welche weiteren Felder eine Zelle trägt.
const KIND_VALUE := "value"        # {"value": int}
const KIND_FACTOR := "factor"      # {"value": int} - vervielfacht die ganze Seite (Augen samt Summe)
const KIND_MATERIAL := "material"  # {"id": DieMaterial-id}
const KIND_RUNE := "rune"          # {"id": Rune-id}
const KIND_OPERATOR := "operator"  # {"id": OP_*}
const KIND_DOPE := "dope"          # sättigt das Material dieser Seite
const KIND_POINTER := "pointer"    # {"to": Nachbarseite}

## --- Die OPERATOREN ------------------------------------------------------------
## Sonderbestand: genau eine Operator-Zelle je Karte.

const OP_DOUBLER := "doubler"
const OP_MIRROR := "mirror"
## Seit dem 2026-12-06 (Spieler-Entscheid): Raster, Blaupause, Prisma.
const OP_RASTER := "raster"
const OP_BLUEPRINT := "blueprint"
const OP_PRISM := "prism"

const OPERATOR_IDS := [OP_DOUBLER, OP_MIRROR, OP_RASTER, OP_BLUEPRINT, OP_PRISM]

## Die Ziel-Endziffer eines Rasters steht in der Zelle ("value"), gewürfelt 1-6.
const RASTER_DIGITS := [1, 6]

const OPERATORS := {
	OP_DOUBLER: {"name": "Verdoppler", "glyph": "×2", "price": 12,
		"effect": "Verdoppelt diese Seite - Augen des Würfels samt bisherigen Boni"},
	OP_MIRROR: {"name": "Spiegel", "glyph": "⇄", "price": 11,
		"effect": "Kopiert die Summe dieser Seite auf die Gegenseite"},
	OP_RASTER: {"name": "Raster", "glyph": "≈", "price": 12,
		"effect": "Rundet jede Seite auf die nächste Zahl mit der Endziffer %d"},
	OP_BLUEPRINT: {"name": "Blaupause", "glyph": "❐", "price": 13,
		"effect": "Wiederholt die Karte vor ihr in der Serie"},
	OP_PRISM: {"name": "Prisma", "glyph": "❖", "price": 15,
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

static func is_operator_id(op_id: String) -> bool:
	return OPERATORS.has(op_id)

## Augen-Spannen je Paketgröße (BossStamp.CARD_RECIPES liest sie).
const NUMBER_VALUES := [[1, 2], [1, 3], [2, 5]]

## --- Zellen --------------------------------------------------------------------

static func value_cell(amount: int) -> Dictionary:
	return {"kind": KIND_VALUE, "value": amount}

static func factor_cell(factor: int) -> Dictionary:
	return {"kind": KIND_FACTOR, "value": factor}

static func material_cell(material_id: String) -> Dictionary:
	return {"kind": KIND_MATERIAL, "id": material_id}

static func rune_cell(rune_id: String) -> Dictionary:
	return {"kind": KIND_RUNE, "id": rune_id}

static func operator_cell(op_id: String, digit := 0) -> Dictionary:
	if op_id == OP_RASTER:
		return {"kind": KIND_OPERATOR, "id": op_id, "value": digit}
	return {"kind": KIND_OPERATOR, "id": op_id}

static func dope_cell() -> Dictionary:
	return {"kind": KIND_DOPE}

static func pointer_cell(to_face: int) -> Dictionary:
	return {"kind": KIND_POINTER, "to": to_face}

## Sorte einer Zelle ("" = leer).
static func kind_of(cell: Dictionary) -> String:
	return String(cell.get("kind", ""))

static func is_filled(cell: Dictionary) -> bool:
	return kind_of(cell) != ""

static func factor_glyph(factor: int) -> String:
	return "×%d" % factor

## --- Anzeige -------------------------------------------------------------------

## Was EINE Zelle tut, im Klartext ("" = leere Zelle). Die Quellen sind die
## bestehenden: das Material seine Seiten-Zeile, die Rune ihre, der Operator seine
## Wirkung - hier wird nichts zweitformuliert.
static func cell_hint(cell: Dictionary) -> String:
	match kind_of(cell):
		KIND_VALUE:
			return "Zahl: +%d auf diese Seite" % int(cell.get("value", 0))
		KIND_FACTOR:
			var factor := factor_glyph(int(cell.get("value", 0)))
			return "Multiplikator: %s auf die ganze Seite - Augen des Würfels samt bisherigen Boni" % factor
		KIND_MATERIAL:
			return DieMaterial.face_hint(String(cell.get("id", "")))
		KIND_RUNE:
			return Rune.hint(String(cell.get("id", "")))
		KIND_OPERATOR:
			return "%s: %s" % [operator_cell_title(cell), operator_cell_effect(cell)]
		KIND_DOPE:
			return "Veredelung: sättigt das Material dieser Seite"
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

## Material bzw. Rune fallen nach der SELTENHEIT ihrer Gravur (Engraving.RARITY_WEIGHTS);
## die Tabellen werden EINMAL gebaut.
static var _material_weights: Dictionary = {}
static var _rune_weights: Dictionary = {}

static func _pick_material(rng: RandomNumberGenerator) -> String:
	if _material_weights.is_empty():
		for material in DieMaterial.all():
			_material_weights[material.id] = Engraving.weight_of(material.id)
	return _pick_weighted(_material_weights, rng)

static func _pick_rune(rng: RandomNumberGenerator) -> String:
	if _rune_weights.is_empty():
		for rune in Rune.all():
			_rune_weights[rune.id] = Engraving.weight_of(Engraving.RUNE_PREFIX + rune.id)
	return _pick_weighted(_rune_weights, rng)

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
