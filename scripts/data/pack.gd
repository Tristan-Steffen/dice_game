class_name Pack
extends Resource
## Eine einzelne Data-Card - im Spiel "Karte", im Code Pack (das PAKET des Ladens
## ist CardPack). Würfel sind nie Karten; eine ESSENZ-Karte gibt einem Würfel seine
## Essenz. ids sind Konstanten, damit Tippfehler Compilerfehler sind.
##
## Jede Karte trägt einen STEMPEL (BossStamp) mit LADUNGEN, bei der Erzeugung gewürfelt;
## gelegt wird er an der Prägebank (GameRun.press_cards).

## Paketsorten - beide bilden auf Engraving-Kategorien ab (siehe engraving_category).
const TYPE_NUMBER := "number"
const TYPE_MATERIAL := "material"

## Ein Gravur-Paket = ein Stempel. Die Zahl steht als Konstante, damit niemand
## sie an einer Fabrik wieder aufbläht; > 1 heißt Bündel: so viele EINZELNE Karten
## (nur die Hinterzimmer-Auslage), nie mehr Zellen auf einer.
const ENGRAVING_PACK_COUNT := 1

## Die SELTENHEIT eines Stempels: gewöhnlich ist die unmarkierte Norm, die übrigen stehen als
## Adjektiv im Namen. Sie wählt das Rezept (BossStamp.NUMBER_RECIPES, MATERIAL_RECIPES) und den Preis.
const RARITY_COMMON := 0
const RARITY_UNCOMMON := 1
const RARITY_RARE := 2
const RARITY_EPIC := 3
const RARITY_LEGENDARY := 4
const RARITIES: Array[int] = [RARITY_COMMON, RARITY_UNCOMMON, RARITY_RARE, RARITY_EPIC, RARITY_LEGENDARY]
## Namen und Farben leiht ComboPart: eine Seltenheit sieht überall gleich aus.
const RARITY_KEYS: Array[String] = [ComboPart.RARITY_COMMON, ComboPart.RARITY_UNCOMMON,
	ComboPart.RARITY_RARE, ComboPart.RARITY_EPIC, ComboPart.RARITY_LEGENDARY]
const RARITY_ADJECTIVES := {RARITY_UNCOMMON: "Ungewöhnlicher", RARITY_RARE: "Seltener", RARITY_EPIC: "Epischer",
	RARITY_LEGENDARY: "Legendärer"}
const RARITY_ADJECTIVES_PLURAL := {RARITY_UNCOMMON: "Ungewöhnliche", RARITY_RARE: "Seltene", RARITY_EPIC: "Epische",
	RARITY_LEGENDARY: "Legendäre"}
## Gewichte loser Quellen ohne eigene Tabelle (ungemessen).
const RARITY_WEIGHTS := [0.5, 0.25, 0.15, 0.08, 0.02]

## Preise je 1er-Paket - sechs Zahlen-Pakete sind der Lauf auf den Sechserpasch.
const NUMBER_PRICE := 4
const MATERIAL_PRICE := 5
## Ladenpreis je Seltenheit.
const RARITY_PRICES := {
	TYPE_NUMBER: [NUMBER_PRICE, 7, 10, 18, 30],
	TYPE_MATERIAL: [MATERIAL_PRICE, 8, 12, 20, 32],
}
## Der Pfeil (Gravur-Sonderposten) ist selten.
const POINTER_RARITY := RARITY_RARE

## Auslage-Gewichte der Gravur-Pakete (relativ).
const SHELF_WEIGHTS := {
	TYPE_NUMBER: 6,
	TYPE_MATERIAL: 4,
}

const TYPE_NAMES := {
	TYPE_NUMBER: "Zahlen-Stempel",
	TYPE_MATERIAL: "Material-Stempel",
}

@export var type: String = TYPE_NUMBER
## Seltenheit (RARITY_*); Sonderstempel tragen ihre feste, Essenz-Karten die der Essenz.
@export var rarity: int = RARITY_COMMON
@export var display_name: String = ""
@export var description: String = ""
@export var count: int = 1
@export var price: int = 0
## Identität im Lager: GameRun stempelt sie beim Einlagern (_stash_pack). 0 = noch
## nie eingelagert. An ihr hängen Lager-Platz, Liefer-Vormerkung und Körper.
@export var pack_uid: int = 0
## Genau DIESE Gravur liegt im Paket (Schwarzmarkt-
## Sonderposten). Ihr Phantomwürfel landet FEST auf diesem Icon und lässt sich
## nicht nachwürfeln - er spielt in der Hand trotzdem mit.
@export var fixed_engraving: Engraving = null
## KATALYSATOR-Karte (CATALYST_*, "" = keine). Sie trägt keinen Stempel: sie verändert
## die Prägung, in der sie steckt.
@export var catalyst_id: String = ""
## OPERATOR-Karte (StampNet.OP_*, "" = keine). Sonderbestand, kein Regal-Paket.
@export var operator_id: String = ""

## Der STEMPEL der Karte (null = sie wird nicht gelegt: Katalysator, Essenz-Karte).
@export var stamp: BossStamp = null
## LADUNGEN: übrig und ursprünglich. Genau kostet eine, blind alle; bei 0 brennt sie aus.
@export var charges: int = 1
@export var charges_max: int = 1
## ESSENZ-KARTE: die Essenz, die sie einem Würfel gibt ("" = keine Essenz-Karte).
@export var essence_id: String = ""
## Sonderbestand nach Inhalt (Stempel mit Pfeil oder Operator).
@export var special: bool = false
## Die Aufwertungen des Laufs stecken schon in dieser Karte (lift): nie ein zweites Mal.
@export var lifted: bool = false
## BEHALTEN: der Spieler schützt ihn vor dem Verschmelzen.
@export var kept: bool = false

## Preis einer Essenz-Karte je Seltenheit der Essenz.
const ESSENCE_CARD_PRICES := {
	Essence.Rarity.COMMON: 8,
	Essence.Rarity.UNCOMMON: 11,
	Essence.Rarity.RARE: 14,
	Essence.Rarity.EPIC: 22,
	Essence.Rarity.LEGENDARY: 34,
}

## Die ESSENZ-KARTE einer Essenz: Sonderbestand, kein Stempel, eine Ladung, nur genau (null = unbekannte id).
static func essence_card(soul_id: String) -> Pack:
	var essence := Essence.by_id(soul_id)
	if essence == null:
		return null
	var pack := _make(TYPE_NUMBER, 1, int(ESSENCE_CARD_PRICES.get(essence.rarity, 8)),
		"%s." % essence.description.trim_suffix("."))
	pack.display_name = essence.display_name
	pack.essence_id = essence.id
	pack.rarity = int(essence.rarity)
	_set_stamp(pack, null, 1)
	return pack

## Essenzen, deren Meisterschritt eine zweite Ladung ist (ItemPath).
const TWICE_ESSENCES: Array[String] = [Essence.HALOGEN, Essence.HELIUM, Essence.ARGON]

## Legt die Aufwertungen (Upgrade-id -> Stufe) und Wege eines Laufs auf eine frisch gewürfelte Karte, genau einmal. Seltenheit,
## Name und Preis bleiben. Der EINE Ort; gerufen über GameRun.lift_pack.
func lift(perks: Dictionary, paths: Dictionary, rng: RandomNumberGenerator = null) -> Pack:
	if lifted:
		return self
	lifted = true
	if targets_die():
		var key := ItemPath.essence(essence_id)
		if ItemPath.step_in(paths, key) > 0:
			description = ItemPath.text(key, ItemPath.step_in(paths, key))
		if TWICE_ESSENCES.has(essence_id) and ItemPath.mastered(paths, key):
			_charge_at_least(2)
		return self
	if stamp == null:
		return self
	var charge := int(perks.get(Upgrade.STAMP_CHARGE, 0))
	match shelf_of(self):
		Engraving.CATEGORY_NUMBER:
			var eyes := int(perks.get(Upgrade.STAMP_VALUE, 0))
			if eyes > 0:
				stamp = stamp.with_eyes(eyes)
			if charge >= 1:
				_charge_at_least(2)
		Engraving.CATEGORY_MATERIAL:
			# Die Ladungen sind schon für die kleinere Form gewürfelt: größer ist nie schlechter.
			var extra := int(perks.get(Upgrade.STAMP_SIZE, 0))
			if extra > 0:
				stamp = stamp.grown(extra, rng)
			if charge >= 2:
				_charge_at_least(2)
		SHELF_SPECIAL:
			if int(perks.get(Upgrade.SPECIAL_CHARGE, 0)) > 0:
				_charge_at_least(2)
	return self

func _charge_at_least(amount: int) -> void:
	var more := maxi(0, amount - charges_max)
	charges_max += more
	charges += more

## Eine Essenz-Karte? Ihr Ziel ist ein ganzer Würfel, keine Seite.
func targets_die() -> bool:
	return essence_id != ""

## Die STÄRKE innerhalb einer Seltenheit: Augen über alle Zellen, beim Material erst die Stufe, dann die Zellen.
func strength() -> int:
	match shelf_of(self):
		Engraving.CATEGORY_NUMBER:
			return stamp.eye_total() if stamp != null else 0
		Engraving.CATEGORY_MATERIAL:
			return StampNet.cell_level(stamp.cell_at(0)) * 100 + stamp.size() if stamp != null else 0
	return 0

## Das Material des Stempels ("" = keines).
func material_id() -> String:
	return String(stamp.cell_at(0).get("id", "")) if stamp != null and StampNet.kind_of(stamp.cell_at(0)) == StampNet.KIND_MATERIAL else ""

## Seltenheit der Essenz einer Essenz-Karte (-1 = keine).
func essence_rarity() -> int:
	var essence := Essence.by_id(essence_id)
	return int(essence.rarity) if essence != null else -1

## Ladungen 1..3 eines Zahlen-Stempels je Seltenheit (Gewichte, ungemessen).
const NUMBER_CHARGE_WEIGHTS := [[60, 30, 10], [55, 32, 13], [50, 35, 15], [40, 40, 20], [30, 40, 30]]

## Ladungen 1..3 eines Material-Stempels je Zellzahl (Gewichte): ein Punkt trägt eher drei.
const CHARGE_WEIGHTS := {
	1: [20, 35, 45],
	2: [30, 45, 25],
	3: [45, 40, 15],
	4: [60, 32, 8],
	5: [75, 22, 3],
	6: [85, 15, 0],
	7: [85, 15, 0],
	8: [88, 12, 0],
	9: [90, 10, 0],
	10: [90, 10, 0],
	11: [92, 8, 0],
	12: [92, 8, 0],
}

static func roll_charges(cells: int, rng: RandomNumberGenerator = null) -> int:
	return _roll_charge_row(CHARGE_WEIGHTS.get(clampi(cells, 1, 12), CHARGE_WEIGHTS[1]), rng)

static func roll_number_charges(pack_rarity: int, rng: RandomNumberGenerator = null) -> int:
	return _roll_charge_row(NUMBER_CHARGE_WEIGHTS[clampi(pack_rarity, 0, NUMBER_CHARGE_WEIGHTS.size() - 1)], rng)

static func _roll_charge_row(weights: Array, rng: RandomNumberGenerator) -> int:
	var total := 0
	for w: int in weights:
		total += w
	var pick := (rng.randi_range(1, total) if rng != null else randi_range(1, total))
	for i in weights.size():
		pick -= int(weights[i])
		if pick <= 0:
			return i + 1
	return 1

static func _set_stamp(pack: Pack, card_stamp: BossStamp, amount: int) -> void:
	pack.stamp = card_stamp
	pack.charges_max = clampi(amount, 1, 3)
	pack.charges = pack.charges_max

## Stempel und Ladungen einer Regal-Karte nach Sorte und Seltenheit.
static func _roll_card_stamp(pack: Pack, pack_rarity: int, rng: RandomNumberGenerator, kind := "") -> void:
	var card_stamp := BossStamp.roll_card(pack.engraving_category(), pack_rarity, rng, kind)
	var amount := roll_number_charges(pack_rarity, rng) if pack.type == TYPE_NUMBER \
		else roll_charges(card_stamp.size(), rng)
	_set_stamp(pack, card_stamp, amount)

## Darf die Karte blind auf einen Block? Nie aus dem Sonderbestand.
func blind_allowed() -> bool:
	return shelf_of(self) not in [SHELF_ESSENCE, SHELF_SPECIAL]

## Braucht die Karte eine Lage? Der Katalysator nicht.
func needs_placement() -> bool:
	return not is_catalyst()

## „Linie · 3 Zellen · +2 Augen je Zelle · 2 Ladungen“ - Form, der EINE Wert, Ladungen.
static func stamp_line(pack: Pack) -> String:
	if pack == null:
		return ""
	var parts: Array[String] = []
	if pack.targets_die():
		parts.append("Essenz")
	elif pack.stamp != null and pack.stamp.uniform() and pack.stamp.size() > 0:
		var count := pack.stamp.size()
		parts.append(pack.stamp.shape_name())
		if count > 1:
			parts.append("%d Zellen" % count)
		var word := pack.stamp.value_word()
		if count > 1 and StampNet.kind_of(pack.stamp.cell_at(0)) == StampNet.KIND_VALUE:
			word += " je Zelle"
		parts.append(word)
	elif pack.stamp != null:
		parts.append(pack.stamp.shape_name())
		parts.append(pack.stamp.summary())
		for entry in pack.stamp.cells:
			var name := _stamp_cell_name(entry["cell"])
			if name != "":
				parts.append(name)
	elif pack.is_catalyst():
		parts.append(catalyst_name(pack.catalyst_id))
	else:
		parts.append(pack.display_name)
	parts.append(charge_text(pack))
	return " · ".join(parts)

## „2 Ladungen“, teilverbraucht „1/3 Ladungen“.
static func charge_text(pack: Pack) -> String:
	if pack.charges == pack.charges_max:
		return "%d %s" % [pack.charges, "Ladung" if pack.charges == 1 else "Ladungen"]
	return "%d/%d Ladungen" % [pack.charges, pack.charges_max]

## Was summary() nicht nennt: Faktor, Pfeil, Operator.
static func _stamp_cell_name(cell: Dictionary) -> String:
	match StampNet.kind_of(cell):
		StampNet.KIND_FACTOR:
			return StampNet.factor_glyph(int(cell.get("value", 1)))
		StampNet.KIND_POINTER:
			return "Pfeil"
		StampNet.KIND_OPERATOR:
			return StampNet.operator_cell_title(cell)
	return ""

static func _make(pack_type: String, amount: int, cost: int, desc: String) -> Pack:
	var pack := Pack.new()
	pack.type = pack_type
	pack.display_name = TYPE_NAMES.get(pack_type, pack_type)
	pack.count = amount
	pack.price = cost
	pack.description = desc
	return pack

## --- Die Seltenheit -------------------------------------------------------

static func rarity_name(pack_rarity: int) -> String:
	return String(ComboPart.RARITY_NAMES[RARITY_KEYS[clampi(pack_rarity, 0, RARITY_LEGENDARY)]])

static func rarity_color(pack_rarity: int) -> Color:
	return ComboPart.RARITY_COLORS[RARITY_KEYS[clampi(pack_rarity, 0, RARITY_LEGENDARY)]]

## Das Adjektiv einer Seltenheit im passenden Numerus ("" bei gewöhnlich).
static func rarity_adjective(pack_rarity: int, amount: int = 1) -> String:
	var table: Dictionary = RARITY_ADJECTIVES if amount == 1 else RARITY_ADJECTIVES_PLURAL
	return String(table.get(pack_rarity, ""))

## Die EINE Formulierung einer Stempel-MENGE ("2 Seltene Material-Stempel", "1 Zahlen-Stempel").
static func amount_phrase(pack_type: String, pack_rarity: int, amount: int) -> String:
	return named_phrase(String(TYPE_NAMES.get(pack_type, pack_type)), pack_rarity, amount)

static func named_phrase(singular: String, pack_rarity: int, amount: int) -> String:
	var sort := singular if amount == 1 else plural(singular)
	var adjective := rarity_adjective(pack_rarity, amount)
	if adjective == "":
		return "%d %s" % [amount, sort]
	return "%d %s %s" % [amount, adjective, sort]

## Mehrzahl eines Namens ("Karte" -> "Karten", "Paket" -> "Pakete", "Stempel" bleibt).
static func plural(singular: String) -> String:
	if singular.ends_with("Stempel"):
		return singular
	return singular + ("n" if singular.ends_with("e") else "e")

## Regalware: ein gewürfelter Zahlen- oder Material-Stempel (kein Fixinhalt, Katalysator,
## Operator, keine Essenz).
static func regular(pack: Pack) -> bool:
	return pack != null and pack.fixed_engraving == null and pack.catalyst_id == "" \
		and pack.operator_id == "" and pack.essence_id == "" and not pack.special

## Name, Preis und Stempel einer Regal-Karte in dieser Seltenheit.
static func _dress(pack: Pack, pack_rarity: int, rng: RandomNumberGenerator, kind := "") -> Pack:
	pack.rarity = clampi(pack_rarity, RARITY_COMMON, RARITY_LEGENDARY)
	var adjective := rarity_adjective(pack.rarity)
	var base := String(TYPE_NAMES.get(pack.type, pack.type))
	pack.display_name = base if adjective == "" else "%s %s" % [adjective, base]
	pack.price = rarity_price(pack.type, pack.rarity)
	_roll_card_stamp(pack, pack.rarity, rng, kind)
	return pack

## Gewichteter Griff in eine Seltenheits-Tabelle.
static func roll_rarity(rng: RandomNumberGenerator = null, weights: Array = RARITY_WEIGHTS) -> int:
	var total := 0.0
	for weight in weights:
		total += float(weight)
	var roll := (rng.randf() if rng != null else randf()) * total
	var sum := 0.0
	for i in weights.size():
		sum += float(weights[i])
		if roll < sum:
			return i
	return weights.size() - 1

## Grundpreis einer Regal-Sorte (gewöhnlich).
static func type_price(pack_type: String) -> int:
	return rarity_price(pack_type, RARITY_COMMON)

static func rarity_price(pack_type: String, pack_rarity: int) -> int:
	var row: Array = RARITY_PRICES.get(pack_type, RARITY_PRICES[TYPE_NUMBER])
	return int(row[clampi(pack_rarity, 0, row.size() - 1)])

## Die Seltenheit, aus der ein Material-Stempel dieser Stufe kommt.
static func rarity_of_level(level: int) -> int:
	match level:
		2:
			return RARITY_EPIC
		3:
			return RARITY_LEGENDARY
	return RARITY_COMMON

## Was auf der Fläche dieser Karte steht - Form, Wirkung, Ladungen (stamp_line).
static func net_line(pack: Pack) -> String:
	if pack == null:
		return ""
	if pack.is_catalyst():
		return "%s · %s" % [catalyst_effect(pack.catalyst_id), charge_text(pack)]
	return stamp_line(pack)

## Was eine Karte WIRKT, in voller Länge: ihre Beschreibung und die Zeile ihres
## Stempels (net_line). EINE Quelle - Laden, Paket-Auskunft und Werkstatt-Info lesen sie.
static func info_body(pack: Pack) -> String:
	if pack == null:
		return ""
	var net := net_line(pack)
	if net == "" or pack.description.contains(net):
		return pack.description
	return "%s\n%s" % [pack.description, net]

## phenotype (BossStamp.PHENO_*) leer = gewürfelt.
static func number_pack(rng: RandomNumberGenerator = null, pack_rarity := RARITY_COMMON, phenotype := "") -> Pack:
	var pack := _make(TYPE_NUMBER, ENGRAVING_PACK_COUNT, NUMBER_PRICE,
		"Ein Stempel aus Zahl-Zellen, versiegelt.")
	return _dress(pack, pack_rarity, rng, phenotype)

## Die Stufe folgt der Seltenheit (Rezept); material_id leer = gewürfelt.
static func material_pack(rng: RandomNumberGenerator = null, pack_rarity := RARITY_COMMON, material_id := "") -> Pack:
	var pack := _make(TYPE_MATERIAL, ENGRAVING_PACK_COUNT, MATERIAL_PRICE,
		"Ein Stempel aus Material-Zellen, versiegelt.")
	return _dress(pack, pack_rarity, rng, material_id)

## Setzt jede Material-Zelle des Stempels auf diese Stufe (alle Zellen eines Stempels gleich).
static func with_material_level(pack: Pack, level: int) -> Pack:
	if pack == null or pack.stamp == null:
		return pack
	for entry in pack.stamp.cells:
		var cell: Dictionary = entry["cell"]
		if StampNet.kind_of(cell) == StampNet.KIND_MATERIAL:
			cell["level"] = level
	return pack

## Ein Material-Stempel aus genau diesem Material und dieser Stufe (Lasurpinsel).
static func material_stamp_pack(material_id: String, level: int,
		rng: RandomNumberGenerator = null) -> Pack:
	var pack := with_material_level(material_pack(rng, rarity_of_level(level)), level)
	for entry in pack.stamp.cells:
		(entry["cell"] as Dictionary)["id"] = material_id
	return pack

## Fester Goldpreis eines Sonderposten-Einzelstücks im normalen Regal - er hängt
## weder an der Sorte noch an der Fortschrittsstufe. Bündel gibt es nur im Hinterzimmer.
const SPECIAL_PRICE := 35

## Fixinhalt-Paket: sein Stempel trägt cells Zellen dieses Inhalts - in der Regel
## eine, die STARKE Karte des Hinterzimmers mehr. amount > 1 ist nur noch ein
## Anzeige-Stapel. Preis 0 ist der Regelfall: so etwas wird gefunden oder
## abgegossen; nur der Handel setzt einen.
static func fixed_engraving_pack(engraving: Engraving, amount := ENGRAVING_PACK_COUNT,
		cost := 0, rng: RandomNumberGenerator = null, cells := 1) -> Pack:
	if engraving == null:
		return number_pack(rng)
	var many := maxi(amount, 1)
	var faces := clampi(cells, 1, 5)
	var piece := engraving.display_name if faces == 1 \
		else "%s auf %d Seiten" % [engraving.display_name, faces]
	var text := "%s, versiegelt." % piece if many == 1 \
		else "%d Stempel %s, versiegelt." % [many, piece]
	var pack := _make(pack_type_for_category(engraving.category), many, cost, text)
	pack.display_name = engraving.display_name
	pack.fixed_engraving = engraving
	_fixed_stamp(pack, engraving, faces, rng)
	return pack

## Der Stempel eines Fixinhalts: Pointer als Punkt mit EINER Ladung, Material (Stufe 1)
## als Form aus cells Zellen.
static func _fixed_stamp(pack: Pack, engraving: Engraving, cells: int,
		rng: RandomNumberGenerator) -> void:
	if engraving.id == Engraving.POINTER:
		pack.rarity = POINTER_RARITY
		_set_stamp(pack, BossStamp.pointer_card(), 1)
		return
	var cell := StampNet.value_cell(1)
	if engraving.material_id() != "":
		cell = StampNet.material_cell(engraving.material_id())
	var card_stamp := BossStamp.filled(cell, cells)
	_set_stamp(pack, card_stamp, roll_charges(card_stamp.size(), rng))

## --- Die OPERATOR-KARTEN ---------------------------------------------------
## Sonderbestand (StampNet.OPERATORS): eine Operator-Zelle oder Faktor-Zellen.

## digit nur beim Raster (0 = gewürfelt).
static func operator_pack(op_id: String, rng: RandomNumberGenerator = null,
		digit := 0) -> Pack:
	if not StampNet.is_operator_id(op_id):
		return null
	if op_id == StampNet.OP_RASTER and digit <= 0:
		digit = StampNet._range(rng, int(StampNet.RASTER_DIGITS[0]), int(StampNet.RASTER_DIGITS[1]))
	var cell := StampNet.operator_cell(op_id, digit)
	var pack := _make(TYPE_NUMBER, 1, StampNet.operator_price(op_id),
		"%s." % StampNet.operator_cell_effect(cell))
	pack.display_name = StampNet.operator_cell_title(cell)
	pack.operator_id = op_id
	pack.rarity = StampNet.operator_rarity(op_id)
	if StampNet.is_factor_operator(op_id):
		var spec: Array = StampNet.FACTOR_OPERATORS[op_id]
		_set_stamp(pack, BossStamp.filled(StampNet.factor_cell(int(spec[1])), int(spec[0])), 1)
	else:
		_set_stamp(pack, BossStamp.operator_card(op_id, int(cell.get("value", 0))), 1)
	return pack

## --- Die KATALYSATOR-KARTEN ------------------------------------------------
## Sonderbestand ohne Stempel: eine solche Karte prägt nichts, sie belegt einen Leser
## und verändert die Prägung.

const CATALYST_GROUND := "ground"
## Die EINE Tabelle der Karten: Name, Wirkzeile und Geldpreis. Die Wirkung
## selbst liegt in GameRun.press_cards - hier steht nur, was auf dem Schild
## steht (und die Reihenfolge, in der sie ausgewürfelt werden). "secret" = nur im
## Schwarzmarkt.
const CATALYSTS := {
	CATALYST_GROUND: {"name": "Erdungsklemme", "price": 25, "rarity": RARITY_RARE,
		"effect": "Dieses Prägen verbraucht keine deiner Prägungen"},
}

## Der Satz, der jede Katalysator-Karte beschließt - eine Quelle, damit Regal,
## Lager und Hinterzimmer dieselbe Zusage geben.
const CATALYST_SCOPE := "Wirkt auf die Prägung, in der sie steckt, und wird mit ihr verbraucht."

static func catalyst_scope(id: String) -> String:
	return String(Dictionary(CATALYSTS.get(id, {})).get("scope", CATALYST_SCOPE))

static func catalyst_ids() -> Array[String]:
	var ids: Array[String] = []
	ids.assign(CATALYSTS.keys())
	return ids

static func catalyst_name(id: String) -> String:
	return String(Dictionary(CATALYSTS.get(id, {})).get("name", ""))

## Die Wirkzeile allein (ohne den Zusatz) - Karte, Hover und Test lesen sie hier.
static func catalyst_effect(id: String) -> String:
	return String(Dictionary(CATALYSTS.get(id, {})).get("effect", ""))

static func catalyst_price(id: String) -> int:
	return int(Dictionary(CATALYSTS.get(id, {})).get("price", 0))

static func catalyst_rarity(id: String) -> int:
	return int(Dictionary(CATALYSTS.get(id, {})).get("rarity", RARITY_COMMON))

## Eine Katalysator-Karte (null bei unbekannter id - eine namenlose Karte im
## Lager wäre schlimmer als gar keine).
static func catalyst(id: String) -> Pack:
	if not CATALYSTS.has(id):
		return null
	var pack := _make(TYPE_NUMBER, 1, catalyst_price(id),
		"%s. %s" % [catalyst_effect(id), catalyst_scope(id)])
	pack.display_name = catalyst_name(id)
	pack.catalyst_id = id
	pack.rarity = catalyst_rarity(id)
	return pack

## Schlüssel des Sonderposten-Wurfs, der KEIN Katalysator und kein Operator ist.
const SPECIAL_ENGRAVING := "engraving"

## Gewichte des Sonderposten-Platzes (relativ): Gravur-Sonderposten (nur noch der Pointer),
## Katalysator und jeder Operator - EINE Tabelle, an der Wurf und Test hängen.
const SPECIAL_ROLL_WEIGHTS := {
	SPECIAL_ENGRAVING: 5,
	CATALYST_GROUND: 10,
	StampNet.OP_DOUBLER: 10,
	StampNet.OP_QUAD: 10,
	StampNet.OP_TWIN: 10,
	StampNet.OP_MIRROR: 10,
	StampNet.OP_RASTER: 10,
	StampNet.OP_PRISM: 10,
}

## Sonderposten fürs normale Regal: welche der DREI Familien, entscheidet der
## Wurf - dass überhaupt einer ausliegt, entscheidet GameRun.shop_special_chance.
## odds (Seltenheit -> Anteil) wählt die Seltenheit, leer = nur die Gewichte.
static func roll_special_pack(odds := {}) -> Pack:
	return special_by_key(_roll_special_key(odds))

## Eine Seltenheit aus tiers im Verhältnis von odds; was dort fehlt, verteilt sich auf die übrigen.
static func pick_rarity(odds: Dictionary, tiers: Array, rng: RandomNumberGenerator = null) -> int:
	var total := 0.0
	for tier: int in tiers:
		total += float(odds.get(tier, 0.0))
	var pick := (rng.randf() if rng != null else randf()) * total
	for tier: int in tiers:
		pick -= float(odds.get(tier, 0.0))
		if pick < 0.0:
			return tier
	return int(tiers[0])

## Das Sonderstück zu einem Schlüssel aus SPECIAL_ROLL_WEIGHTS.
static func special_by_key(key: String, rng: RandomNumberGenerator = null) -> Pack:
	if key != SPECIAL_ENGRAVING:
		var card := catalyst(key)
		if card == null:
			card = operator_pack(key, rng)
		if card != null:
			return card
	return roll_special_engraving_pack()

## Die feste Seltenheit eines Sonderstücks.
static func special_rarity(key: String) -> int:
	if key == SPECIAL_ENGRAVING:
		return POINTER_RARITY
	return catalyst_rarity(key) if CATALYSTS.has(key) else StampNet.operator_rarity(key)

## Nur die Gravur-Familie des Sonderbestands. Der Weg jeder QUELLE, die einen
## Sonderposten VERSPRICHT: dort ist "ein Sonderposten" die
## Zusage, und eine Katalysator-Karte hielte sie nicht.
static func roll_special_engraving_pack() -> Pack:
	var special := Engraving.by_id(Engraving.roll_special_id())
	if special == null:
		return roll_engraving_pack()
	return fixed_engraving_pack(special, ENGRAVING_PACK_COUNT, SPECIAL_PRICE)

static func _roll_special_key(odds := {}) -> String:
	var keys: Array = SPECIAL_ROLL_WEIGHTS.keys()
	if not odds.is_empty():
		var tiers: Array[int] = []
		for key: String in keys:
			if not tiers.has(special_rarity(key)):
				tiers.append(special_rarity(key))
		var rolled := pick_rarity(odds, tiers)
		keys = keys.filter(func(key: String) -> bool: return special_rarity(key) == rolled)
	var total := 0
	for key: String in keys:
		total += int(SPECIAL_ROLL_WEIGHTS[key])
	var pick := randi() % maxi(total, 1)
	for key: String in keys:
		pick -= int(SPECIAL_ROLL_WEIGHTS[key])
		if pick < 0:
			return key
	return SPECIAL_ENGRAVING

## Paketsorte einer Gravur-Kategorie (Umkehrung von engraving_category).
static func pack_type_for_category(category: String) -> String:
	match category:
		Engraving.CATEGORY_MATERIAL:
			return TYPE_MATERIAL
	return TYPE_NUMBER

## Kanonische Auslage der Gravur-Pakete.
static func all_engraving_packs() -> Array[Pack]:
	return [number_pack(), material_pack()]

## Frisches Gravur-Paket zur Sorte - damit Tabellen mit Typ-ids
## arbeiten können statt mit Fabrik-Referenzen. kind = Phänotyp bzw. Material (leer = gewürfelt).
static func by_type(pack_type: String, pack_rarity := RARITY_COMMON,
		rng: RandomNumberGenerator = null, kind := "") -> Pack:
	match pack_type:
		TYPE_MATERIAL:
			return material_pack(rng, pack_rarity, kind)
	return number_pack(rng, pack_rarity, kind)

# --- Lager-Taxonomie: welcher Sorte ein Paket im Lager zugehört -----------------
# Wohnt in data/, weil auch GameRun (tidy_packs) danach sortiert; die Farben dazu
# hält die UI (StampStoreView.COLORS spiegelt die Schlüssel).

## Pseudo-Sorte der Sonderposten (Engraving.SPECIAL_IDS): sie trägt keine
## Gravur-Kategorie, braucht aber ihren Platz im Lager.
const SHELF_SPECIAL := "special"
const SHELF_ESSENCE := "soul"

## Kanonische Sorten-Reihenfolge - EINE Quelle für Lager, tidy und Siegel.
const SHELF_ORDER := [Engraving.CATEGORY_NUMBER, Engraving.CATEGORY_MATERIAL, SHELF_ESSENCE, SHELF_SPECIAL]

## Ein Fixinhalt-Paket mit Sonderposten gehört zum Sonderbestand, und die
## Katalysatoren wie die Operatoren liegen als weitere Familien daneben; alles
## andere zählt zu seiner Gravur-Sorte.
static func pack_belongs(pack: Pack, shelf: String) -> bool:
	if pack == null:
		return false
	if pack.targets_die():
		return shelf == SHELF_ESSENCE
	if pack.is_catalyst() or pack.is_operator() or pack.special:
		return shelf == SHELF_SPECIAL
	var fixed := pack.fixed_engraving
	if fixed != null and Engraving.is_special_id(fixed.id):
		return shelf == SHELF_SPECIAL
	return pack.engraving_category() == shelf

## Die Lager-Sorte dieses Pakets ("" = keine).
static func shelf_of(pack: Pack) -> String:
	for shelf: String in SHELF_ORDER:
		if pack_belongs(pack, shelf):
			return shelf
	return ""

## Ihr RANG in SHELF_ORDER - zugleich das TABLETT des Lagers (eine Sorte, ein
## Tablett). Ohne Sorte das letzte.
static func shelf_rank(pack: Pack) -> int:
	var rank := SHELF_ORDER.find(shelf_of(pack))
	return rank if rank >= 0 else SHELF_ORDER.size() - 1

## Die Umkehrung: der Pakettyp, dessen Siegel diese Sorte zeichnet ("" = der
## Sonderbestand, dessen Zeichen der Eckrahmen ist). EINE Zuordnung, in beide
## Richtungen gelesen - eine zweite Tabelle liefe auseinander.
static func pack_type_of_shelf(shelf: String) -> String:
	for pack_type: String in [TYPE_NUMBER, TYPE_MATERIAL]:
		if shelf_for_pack_type(pack_type) == shelf:
			return pack_type
	return ""

## Sorte, in der ein Paket dieses Typs landet (Lieferweg des Ladens - dort ist
## nur der Typ bekannt, nie ein Fixinhalt).
static func shelf_for_pack_type(pack_type: String) -> String:
	match pack_type:
		TYPE_MATERIAL:
			return Engraving.CATEGORY_MATERIAL
	return Engraving.CATEGORY_NUMBER

## Name einer Lager-Sorte: die Paketsorte, die dort wohnt - der Sonderbestand
## trägt keine und nennt sich selbst.
const SHELF_NAME_SPECIAL := "Sonderbestand"
const SHELF_NAME_ESSENCE := "Essenzen"

static func shelf_name(shelf: String) -> String:
	if shelf == SHELF_SPECIAL:
		return SHELF_NAME_SPECIAL
	if shelf == SHELF_ESSENCE:
		return SHELF_NAME_ESSENCE
	return String(TYPE_NAMES.get(pack_type_of_shelf(shelf), shelf))

## Engraving-Kategorie hinter einer Gravur-Paketsorte ("" bei Würfel-Paketen).
func engraving_category() -> String:
	match type:
		TYPE_NUMBER:
			return Engraving.CATEGORY_NUMBER
		TYPE_MATERIAL:
			return Engraving.CATEGORY_MATERIAL
	return ""

## Eine Katalysator-Karte? Sie prägt nichts - sie verändert die Prägung, in der
## sie steckt.
func is_catalyst() -> bool:
	return catalyst_id != ""

## Eine VERDICHTETE Karte liegt im Sonderbestand (ihr Inhalt stammt aus mehreren Sorten),
## trägt Stahlblau und taugt nicht als Futter einer weiteren Pressung.
## Eine Operator-Karte? Ihr Netz trägt genau eine Rechen-Zelle.
func is_operator() -> bool:
	return operator_id != ""

## Zufällige Gravur-Paketsorte nach den Regal-Gewichten; die Seltenheit nennt die Quelle.
static func roll_engraving_pack(pack_rarity: int = RARITY_COMMON,
		rng: RandomNumberGenerator = null) -> Pack:
	return by_type(roll_engraving_type(), pack_rarity, rng)

## Nur die SORTE, ohne ein Paket zu bauen - dieselben Regal-Gewichte. Die Nebenwette
## würfelt sie beim Auslegen und NENNT seinen Gewinn danach beim Namen.
static func roll_engraving_type() -> String:
	var pool: Array[String] = []
	var weights: Array[int] = []
	for pack_type: String in SHELF_WEIGHTS:
		pool.append(pack_type)
		weights.append(SHELF_WEIGHTS[pack_type])
	var total := 0
	for w in weights:
		total += w
	var pick := randi() % total
	for i in pool.size():
		pick -= weights[i]
		if pick < 0:
			return pool[i]
	return TYPE_NUMBER
