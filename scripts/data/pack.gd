class_name Pack
extends Resource
## Eine einzelne Data-Card - im Spiel "Karte", im Code Pack (das PAKET des Ladens
## ist CardPack). Würfel sind nie Karten; eine SEELEN-Karte gibt einem Würfel seine
## Seele. ids sind Konstanten, damit Tippfehler Compilerfehler sind.
##
## Jede Karte trägt einen STEMPEL (BossStamp) mit LADUNGEN, bei der Erzeugung gewürfelt;
## gelegt wird er an der Prägebank (GameRun.press_cards).

## Paketsorten - alle drei bilden auf Engraving-Kategorien ab (siehe engraving_category).
const TYPE_NUMBER := "number"
const TYPE_MATERIAL := "material"
## Runen-Paket.
const TYPE_DICE_MOD := "dice_mod"

## Ein Gravur-Paket = ein Prägenetz. Die Zahl steht als Konstante, damit niemand
## sie an einer Fabrik wieder aufbläht; > 1 heißt Bündel: so viele EINZELNE Karten
## (nur die Hinterzimmer-Auslage), nie mehr Zellen auf einer.
const ENGRAVING_PACK_COUNT := 1

## Die drei PAKETGRÖSSEN. Standard ist die unmarkierte Norm, Groß und Kolossal
## stehen als Adjektiv im Namen. Die Größe entscheidet das Rezept des Stempels.
const TIER_NORMAL := 0
const TIER_GROSS := 1
const TIER_KOLOSSAL := 2

## Adjektiv vor dem Sortennamen - Standard trägt keins, er ist der Normalfall.
## Alle Sortennamen enden auf "-Karte" (weiblich), darum passt eine Form je Größe.
const TIER_ADJECTIVES := {TIER_GROSS: "Große", TIER_KOLOSSAL: "Kolossale"}
## Dieselben Adjektive im Plural ("2 Große Zahlen-Karten").
const TIER_ADJECTIVES_PLURAL := {TIER_GROSS: "Große", TIER_KOLOSSAL: "Kolossale"}
## Wie die Größe heißt, wo sie ALLEIN steht (Hinweiszeile, Netz-Auskunft).
const TIER_LABELS := {TIER_NORMAL: "Standard", TIER_GROSS: "Groß",
	TIER_KOLOSSAL: "Kolossal"}

## Preisfaktoren der Größen: mehr Zellen und höhere Werte auf EINER Karte.
const TIER_PRICE_FACTORS := [1.0, 2.5, 4.5]
## Auslage-Gewichte der Größen: die Norm liegt meistens da, das Kolossale selten.
const TIER_WEIGHTS := [0.6, 0.3, 0.1]

## Preise je 1er-Paket - Runen sind die teuerste Sorte, sechs Zahlen-Pakete sind
## der Lauf auf den Sechserpasch.
const NUMBER_PRICE := 4
const MATERIAL_PRICE := 5
const DICE_MOD_PRICE := 6

## Auslage-Gewichte der Gravur-Pakete (relativ).
const SHELF_WEIGHTS := {
	TYPE_NUMBER: 6,
	TYPE_MATERIAL: 3,
	TYPE_DICE_MOD: 2,
}

const TYPE_NAMES := {
	TYPE_NUMBER: "Zahlen-Stempel",
	TYPE_MATERIAL: "Material-Stempel",
	TYPE_DICE_MOD: "Runen-Stempel",
}

@export var type: String = TYPE_NUMBER
## Paketgröße (TIER_*). Nur Gravur-Pakete ohne Fixinhalt tragen eine - ein
## Würfel-Paket presst nie, ein Fixinhalt würfelt nichts aus.
@export var tier: int = TIER_NORMAL
@export var display_name: String = ""
@export var description: String = ""
@export var count: int = 1
@export var price: int = 0
## Identität im Lager: GameRun stempelt sie beim Einlagern (_stash_pack). 0 = noch
## nie eingelagert. An ihr hängen Magazin-Platz, Liefer-Vormerkung und Körper.
@export var pack_uid: int = 0
## Genau DIESE Gravur liegt im Paket (Schmuckkästchen, Schwarzmarkt-
## Sonderposten). Ihr Phantomwürfel landet FEST auf diesem Icon und lässt sich
## nicht nachwürfeln - er spielt in der Hand trotzdem mit.
@export var fixed_engraving: Engraving = null
## KATALYSATOR-Kassette (CATALYST_*, "" = keine). Sie trägt keinen Stempel: sie verändert
## die Prägung, in der sie steckt.
@export var catalyst_id: String = ""
## OPERATOR-Kassette (StampNet.OP_*, "" = keine). Sonderbestand, kein Regal-Paket.
@export var operator_id: String = ""

## Der STEMPEL der Karte (null = sie wird nicht gelegt: Katalysator, Seelen-Karte).
@export var stamp: BossStamp = null
## LADUNGEN: übrig und ursprünglich. Genau kostet eine, blind alle; bei 0 brennt sie aus.
@export var charges: int = 1
@export var charges_max: int = 1
## SEELEN-KARTE: die Seele, die sie einem Würfel gibt ("" = keine Seelen-Karte).
@export var essence_id: String = ""
## Sonderbestand nach Inhalt (Deal-Karten mit Veredelung, Faktor, Pfeil oder Operator).
@export var special: bool = false

## Preis einer Seelen-Karte je Seltenheit der Seele.
const ESSENCE_CARD_PRICES := {
	Essence.Rarity.COMMON: 8,
	Essence.Rarity.RARE: 14,
	Essence.Rarity.EPIC: 22,
	Essence.Rarity.LEGENDARY: 34,
}

## Die SEELEN-KARTE einer Seele: Sonderbestand, kein Stempel, eine Ladung, nur genau (null = unbekannte id).
static func essence_card(soul_id: String) -> Pack:
	var essence := Essence.by_id(soul_id)
	if essence == null:
		return null
	var pack := _make(TYPE_NUMBER, 1, int(ESSENCE_CARD_PRICES.get(essence.rarity, 8)),
		"%s." % essence.description.trim_suffix("."))
	pack.display_name = essence.display_name
	pack.essence_id = essence.id
	_set_stamp(pack, null, 1)
	return pack

## Eine Seelen-Karte? Ihr Ziel ist ein ganzer Würfel, keine Seite.
func targets_die() -> bool:
	return essence_id != ""

## Seltenheit der Seele einer Seelen-Karte (-1 = keine).
func essence_rarity() -> int:
	var essence := Essence.by_id(essence_id)
	return int(essence.rarity) if essence != null else -1

## Ladungen 1..3 je Zellzahl (Gewichte): Budget Zellen × Ladungen, ein Punkt trägt eher drei;
## ab 6 Zellen meist eine, selten zwei (vorläufig).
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
	var weights: Array = CHARGE_WEIGHTS.get(clampi(cells, 1, 12), CHARGE_WEIGHTS[1])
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

## Stempel und Ladungen einer Regal-Karte nach Sorte und Größe.
static func _roll_card_stamp(pack: Pack, pack_tier: int, rng: RandomNumberGenerator) -> void:
	var card_stamp := BossStamp.roll_card(pack.engraving_category(), pack_tier, rng)
	_set_stamp(pack, card_stamp, roll_charges(card_stamp.size(), rng))

## Darf die Karte blind auf einen Block? Nie aus dem Sonderbestand.
func blind_allowed() -> bool:
	return shelf_of(self) != SHELF_SPECIAL

## Braucht die Karte eine Lage? Der Katalysator nicht.
func needs_placement() -> bool:
	return not is_catalyst()

## „Linie · 3 Zellen · +2 Augen je Zelle · 2 Ladungen“ - Form, der EINE Wert, Ladungen.
static func stamp_line(pack: Pack) -> String:
	if pack == null:
		return ""
	var parts: Array[String] = []
	if pack.targets_die():
		parts.append("Seele")
		var essence := Essence.by_id(pack.essence_id)
		if essence != null:
			parts.append(Essence.rarity_name(essence.rarity))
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

## --- Die Paketgröße ---------------------------------------------------------

static func tier_label(pack_tier: int) -> String:
	return String(TIER_LABELS.get(pack_tier, TIER_LABELS[TIER_NORMAL]))

## Das Adjektiv einer Größe im passenden Numerus ("" bei Standard) - eine Quelle
## für den Paketnamen und für jede Anzeige, die Beute in Mehrzahl nennt.
static func tier_adjective(pack_tier: int, amount: int = 1) -> String:
	var table: Dictionary = TIER_ADJECTIVES if amount == 1 else TIER_ADJECTIVES_PLURAL
	return String(table.get(pack_tier, ""))

## Die EINE Formulierung einer Stempel-MENGE: Zahl, Größe, Sorte ("2 Große
## Material-Stempel", "1 Zahlen-Stempel"). Namensquellen sind TYPE_NAMES und
## tier_adjective - wer Ware in Worten nennt, nennt sie hier und nirgends sonst.
static func amount_phrase(pack_type: String, pack_tier: int, amount: int) -> String:
	return named_phrase(String(TYPE_NAMES.get(pack_type, pack_type)), pack_tier, amount)

## Dieselbe Formulierung für einen eigenen Namen ("2 Große Multiplikator-Karten").
static func named_phrase(singular: String, pack_tier: int, amount: int) -> String:
	var sort := singular if amount == 1 else plural(singular)
	var adjective := tier_adjective(pack_tier, amount)
	if adjective == "":
		return "%d %s" % [amount, sort]
	return "%d %s %s" % [amount, adjective, sort]

## Mehrzahl eines Namens ("Karte" -> "Karten", "Paket" -> "Pakete", "Stempel" bleibt).
static func plural(singular: String) -> String:
	if singular.ends_with("Stempel"):
		return singular
	return singular + ("n" if singular.ends_with("e") else "e")

static func tier_price_factor(pack_tier: int) -> float:
	if pack_tier < 0 or pack_tier >= TIER_PRICE_FACTORS.size():
		return 1.0
	return float(TIER_PRICE_FACTORS[pack_tier])

## Darf dieses Paket überhaupt eine Größe tragen? Fixinhalt, Katalysator und Operator
## sind größenlos.
static func tierable(pack: Pack) -> bool:
	return pack != null and pack.fixed_engraving == null and pack.catalyst_id == "" \
		and pack.operator_id == "" and pack.essence_id == "" and not pack.special

## Setzt einem Gravur-Paket seine Größe auf: Name, Preis UND Stempel wachsen mit.
static func tiered(pack: Pack, pack_tier: int, rng: RandomNumberGenerator = null) -> Pack:
	if not tierable(pack) or pack_tier == TIER_NORMAL:
		return pack
	pack.tier = pack_tier
	pack.display_name = "%s %s" % [tier_adjective(pack_tier), pack.display_name]
	pack.price = int(roundf(float(pack.price) * tier_price_factor(pack_tier)))
	_roll_card_stamp(pack, pack_tier, rng)
	return pack

## Die Größe einer Karte, die NICHT aus einem Karten-Paket kommt: Kolossal (4 × 4) gibt nur Royal.
static func loose_tier(pack_tier: int) -> int:
	return clampi(pack_tier, TIER_NORMAL, TIER_GROSS)

## Gewichteter Griff in die Größen-Tabelle (60 / 30 / 10 %, der Großauftrag reicht
## eine eigene herein).
static func roll_tier(rng: RandomNumberGenerator = null, weights: Array = TIER_WEIGHTS) -> int:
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

## Grundpreis einer Regal-Sorte (ohne Netz-Wurf).
static func type_price(pack_type: String) -> int:
	match pack_type:
		TYPE_MATERIAL:
			return MATERIAL_PRICE
		TYPE_DICE_MOD:
			return DICE_MOD_PRICE
	return NUMBER_PRICE

## Preis einer Größe aus dem Grundpreis - dieselbe Rundung wie tiered.
static func tier_price(base_price: int, pack_tier: int) -> int:
	return int(roundf(float(base_price) * tier_price_factor(pack_tier)))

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

static func number_pack(rng: RandomNumberGenerator = null) -> Pack:
	var pack := _make(TYPE_NUMBER, ENGRAVING_PACK_COUNT, NUMBER_PRICE,
		"Ein Stempel aus Zahl-Zellen, versiegelt.")
	_roll_card_stamp(pack, TIER_NORMAL, rng)
	return pack

static func material_pack(rng: RandomNumberGenerator = null) -> Pack:
	var pack := _make(TYPE_MATERIAL, ENGRAVING_PACK_COUNT, MATERIAL_PRICE,
		"Ein Stempel aus Material-Zellen, versiegelt.")
	_roll_card_stamp(pack, TIER_NORMAL, rng)
	return pack

static func dice_mod_pack(rng: RandomNumberGenerator = null) -> Pack:
	var pack := _make(TYPE_DICE_MOD, ENGRAVING_PACK_COUNT, DICE_MOD_PRICE,
		"Ein Stempel aus Runen-Zellen, versiegelt.")
	_roll_card_stamp(pack, TIER_NORMAL, rng)
	return pack

## Fester Goldpreis eines Sonderposten-Einzelstücks im normalen Regal - er hängt
## weder an der Sorte noch an der Fortschrittsstufe. Bündel gibt es nur im Hinterzimmer.
const SPECIAL_PRICE := 18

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

## Der Stempel eines Fixinhalts: Veredelung und Pointer als Punkt mit EINER Ladung, Material
## und Rune als Form aus cells Zellen.
static func _fixed_stamp(pack: Pack, engraving: Engraving, cells: int,
		rng: RandomNumberGenerator) -> void:
	match engraving.id:
		Engraving.DOPING:
			_set_stamp(pack, BossStamp.dope_card(), 1)
			return
		Engraving.POINTER:
			_set_stamp(pack, BossStamp.pointer_card(), 1)
			return
	var cell := StampNet.value_cell(1)
	var rune_id := Engraving.rune_id_of(engraving.id)
	if rune_id != "":
		cell = StampNet.rune_cell(rune_id)
	elif engraving.material_id() != "":
		cell = StampNet.material_cell(engraving.material_id())
	var card_stamp := BossStamp.filled(cell, cells)
	_set_stamp(pack, card_stamp, roll_charges(card_stamp.size(), rng))

## --- Die OPERATOR-KASSETTEN ---------------------------------------------------
## Sonderbestand mit genau EINER Operator-Zelle (StampNet.OPERATORS).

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
	match op_id:
		StampNet.OP_DOUBLER:
			_set_stamp(pack, BossStamp.factor_card(2), 1)
		_:
			_set_stamp(pack, BossStamp.operator_card(op_id, int(cell.get("value", 0))), 1)
	return pack

## --- Die KATALYSATOR-KASSETTEN ------------------------------------------------
## Sonderbestand ohne Stempel: eine solche Karte prägt nichts, sie belegt eine Scheibe
## und verändert die Prägung.

const CATALYST_GROUND := "ground"
## Die EINE Tabelle der Karten: Name, Wirkzeile und Geldpreis. Die Wirkung
## selbst liegt in GameRun.press_cards - hier steht nur, was auf dem Schild
## steht (und die Reihenfolge, in der sie ausgewürfelt werden). "secret" = nur im
## Schwarzmarkt.
const CATALYSTS := {
	CATALYST_GROUND: {"name": "Erdungsklemme", "price": 8,
		"effect": "Dieses Prägen verbraucht die Prägung der Runde nicht"},
}

## Der Satz, der jede Katalysator-Karte beschließt - eine Quelle, damit Regal,
## Magazin und Hinterzimmer dieselbe Zusage geben.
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

## Eine Katalysator-Kassette (null bei unbekannter id - eine namenlose Karte im
## Magazin wäre schlimmer als gar keine).
static func catalyst(id: String) -> Pack:
	if not CATALYSTS.has(id):
		return null
	var pack := _make(TYPE_NUMBER, 1, catalyst_price(id),
		"%s. %s" % [catalyst_effect(id), catalyst_scope(id)])
	pack.display_name = catalyst_name(id)
	pack.catalyst_id = id
	return pack

## Schlüssel des Sonderposten-Wurfs, der KEIN Katalysator und kein Operator ist.
const SPECIAL_ENGRAVING := "engraving"

## Gewichte des Sonderposten-Platzes (relativ): Gravur-Sonderposten, Katalysator und
## jeder Operator - EINE Tabelle, an der Wurf und Test hängen.
const SPECIAL_ROLL_WEIGHTS := {
	SPECIAL_ENGRAVING: 30,
	CATALYST_GROUND: 10,
	StampNet.OP_DOUBLER: 10,
	StampNet.OP_MIRROR: 10,
	StampNet.OP_RASTER: 10,
	StampNet.OP_PRISM: 10,
}

## Sonderposten fürs normale Regal: welche der DREI Familien, entscheidet der
## Wurf - dass überhaupt einer ausliegt, entscheidet GameRun.shop_special_chance.
static func roll_special_pack() -> Pack:
	var key := _roll_special_key()
	if key != SPECIAL_ENGRAVING:
		var card := catalyst(key)
		if card == null:
			card = operator_pack(key)
		if card != null:
			return card
	return roll_special_engraving_pack()

## Nur die Gravur-Familie des Sonderbestands. Der Weg jeder QUELLE, die einen
## Sonderposten VERSPRICHT (Füllhorn, Reinraum): dort ist "ein Sonderposten" die
## Zusage, und eine Katalysator-Kassette hielte sie nicht.
static func roll_special_engraving_pack() -> Pack:
	var special := Engraving.by_id(Engraving.roll_special_id())
	if special == null:
		return roll_engraving_pack()
	return fixed_engraving_pack(special, ENGRAVING_PACK_COUNT, SPECIAL_PRICE)

static func _roll_special_key() -> String:
	var total := 0
	for weight: int in SPECIAL_ROLL_WEIGHTS.values():
		total += weight
	var pick := randi() % maxi(total, 1)
	for key: String in SPECIAL_ROLL_WEIGHTS:
		pick -= int(SPECIAL_ROLL_WEIGHTS[key])
		if pick < 0:
			return key
	return SPECIAL_ENGRAVING

## Paketsorte einer Gravur-Kategorie (Umkehrung von engraving_category).
static func pack_type_for_category(category: String) -> String:
	match category:
		Engraving.CATEGORY_MATERIAL:
			return TYPE_MATERIAL
		Engraving.CATEGORY_DICE:
			return TYPE_DICE_MOD
	return TYPE_NUMBER

## Kanonische Auslage der Gravur-Pakete.
static func all_engraving_packs() -> Array[Pack]:
	return [number_pack(), material_pack(), dice_mod_pack()]

## Frisches Gravur-Paket zur Sorte - damit Tabellen mit Typ-ids
## arbeiten können statt mit Fabrik-Referenzen.
static func by_type(pack_type: String) -> Pack:
	match pack_type:
		TYPE_MATERIAL:
			return material_pack()
		TYPE_DICE_MOD:
			return dice_mod_pack()
	return number_pack()

# --- Magazin-Taxonomie: welcher Sorte ein Paket im Lager zugehört -----------------
# Wohnt in data/, weil auch GameRun (tidy_packs) danach sortiert; die Farben dazu
# hält die UI (StampStoreView.COLORS spiegelt die Schlüssel, Rune.tint-Regel).

## Pseudo-Sorte der Sonderposten (Engraving.SPECIAL_IDS): sie trägt keine
## Gravur-Kategorie, braucht aber ihren Platz im Magazin.
const SHELF_SPECIAL := "special"

## Kanonische Sorten-Reihenfolge - EINE Quelle für Magazin, tidy und Siegel.
const SHELF_ORDER := [Engraving.CATEGORY_NUMBER, Engraving.CATEGORY_MATERIAL,
	Engraving.CATEGORY_DICE, SHELF_SPECIAL]

## Ein Fixinhalt-Paket mit Sonderposten gehört zum Sonderbestand, und die
## Katalysatoren wie die Operatoren liegen als weitere Familien daneben; alles
## andere zählt zu seiner Gravur-Sorte.
static func pack_belongs(pack: Pack, shelf: String) -> bool:
	if pack == null:
		return false
	if pack.is_catalyst() or pack.is_operator() or pack.targets_die() or pack.special:
		return shelf == SHELF_SPECIAL
	var fixed := pack.fixed_engraving
	if fixed != null and Engraving.is_special_id(fixed.id):
		return shelf == SHELF_SPECIAL
	return pack.engraving_category() == shelf

## Die Magazin-Sorte dieses Pakets ("" = keine).
static func shelf_of(pack: Pack) -> String:
	for shelf: String in SHELF_ORDER:
		if pack_belongs(pack, shelf):
			return shelf
	return ""

## Ihr RANG in SHELF_ORDER - zugleich das TABLETT des Magazins (eine Sorte, ein
## Tablett). Ohne Sorte das letzte.
static func shelf_rank(pack: Pack) -> int:
	var rank := SHELF_ORDER.find(shelf_of(pack))
	return rank if rank >= 0 else SHELF_ORDER.size() - 1

## Die Umkehrung: der Pakettyp, dessen Siegel diese Sorte zeichnet ("" = der
## Sonderbestand, dessen Zeichen der Eckrahmen ist). EINE Zuordnung, in beide
## Richtungen gelesen - eine zweite Tabelle liefe auseinander.
static func pack_type_of_shelf(shelf: String) -> String:
	for pack_type: String in [TYPE_NUMBER, TYPE_MATERIAL, TYPE_DICE_MOD]:
		if shelf_for_pack_type(pack_type) == shelf:
			return pack_type
	return ""

## Sorte, in der ein Paket dieses Typs landet (Lieferweg des Ladens - dort ist
## nur der Typ bekannt, nie ein Fixinhalt).
static func shelf_for_pack_type(pack_type: String) -> String:
	match pack_type:
		TYPE_MATERIAL:
			return Engraving.CATEGORY_MATERIAL
		TYPE_DICE_MOD:
			return Engraving.CATEGORY_DICE
	return Engraving.CATEGORY_NUMBER

## Name einer Magazin-Sorte: die Paketsorte, die dort wohnt - der Sonderbestand
## trägt keine und nennt sich selbst.
const SHELF_NAME_SPECIAL := "Sonderbestand"

## Das KÜRZEL einer Sorte - die Aufschrift ihrer Taste an der Knopfleiste.
const SHELF_SHORT := {
	Engraving.CATEGORY_NUMBER: "Zahl",
	Engraving.CATEGORY_MATERIAL: "Mat",
	Engraving.CATEGORY_DICE: "Rune",
	SHELF_SPECIAL: "Sonder",
}

static func shelf_short(shelf: String) -> String:
	return String(SHELF_SHORT.get(shelf, shelf))

static func shelf_name(shelf: String) -> String:
	if shelf == SHELF_SPECIAL:
		return SHELF_NAME_SPECIAL
	return String(TYPE_NAMES.get(pack_type_of_shelf(shelf), shelf))

## Engraving-Kategorie hinter einer Gravur-Paketsorte ("" bei Würfel-Paketen).
func engraving_category() -> String:
	match type:
		TYPE_NUMBER:
			return Engraving.CATEGORY_NUMBER
		TYPE_MATERIAL:
			return Engraving.CATEGORY_MATERIAL
		TYPE_DICE_MOD:
			return Engraving.CATEGORY_DICE
	return ""

## Eine Katalysator-Kassette? Sie prägt nichts - sie verändert die Prägung, in der
## sie steckt.
func is_catalyst() -> bool:
	return catalyst_id != ""

## Eine VERDICHTETE Karte liegt im Sonderbestand (ihr Inhalt stammt aus mehreren Sorten),
## trägt Stahlblau und taugt nicht als Futter einer weiteren Pressung.
## Eine Operator-Kassette? Ihr Netz trägt genau eine Rechen-Zelle.
func is_operator() -> bool:
	return operator_id != ""

## Zufällige Gravur-Paketsorte für einen Auslage-Platz. Bewusst OHNE Fortschrittsstufe:
## die Sorte entscheiden allein die Regal-Gewichte - stark wird eine Kassette an
## ihrem Netz (Größe, Seltenheits-Gewichte).
## Die GRÖSSE kommt von außen, höchstens Groß (loose_tier).
static func roll_engraving_pack(pack_tier: int = TIER_NORMAL,
		rng: RandomNumberGenerator = null) -> Pack:
	return tiered(by_type(roll_engraving_type()), loose_tier(pack_tier), rng)

## Nur die SORTE, ohne ein Paket zu bauen - dieselben Regal-Gewichte. Der Wett-Tresen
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

## --- Stationen der Werkstatt -------------------------------------------------------
## Sorten, an denen eine Station formen darf (gleichförmige Regal-Stempel).
const STATION_SORT_VALUE := "value"
const STATION_SORT_MATERIAL := "material"
const STATION_SORT_RUNE := "rune"

## Die Sorte für Stationen: Zahl, Material oder Rune; "" für Sonderbestand, Seelen und Gemischtes.
static func station_sort(pack: Pack) -> String:
	if pack == null or pack.stamp == null or pack.stamp.size() == 0 or not pack.stamp.uniform():
		return ""
	if shelf_of(pack) == SHELF_SPECIAL:
		return ""
	match StampNet.kind_of(pack.stamp.cell_at(0)):
		StampNet.KIND_VALUE:
			return STATION_SORT_VALUE
		StampNet.KIND_MATERIAL:
			return STATION_SORT_MATERIAL
		StampNet.KIND_RUNE:
			return STATION_SORT_RUNE
	return ""

## Eine Kopie mit eigenem Stempel; die uid stempelt das Lager.
static func copied(pack: Pack) -> Pack:
	var out := pack.duplicate() as Pack
	out.pack_uid = 0
	if pack.stamp != null:
		out.stamp = pack.stamp.copy()
	return out

## Paketgröße einer Klasse (klein = Normal, mittel = Groß, groß = Kolossal).
static func tier_of_class(k: String) -> int:
	return clampi(BossStamp.class_rank(k), TIER_NORMAL, TIER_KOLOSSAL)

## Setzt Größe samt Namens-Beiwort (der Preis bleibt).
static func retier(pack: Pack, pack_tier: int) -> void:
	var old := tier_adjective(pack.tier)
	var name := pack.display_name
	if old != "" and name.begins_with(old + " "):
		name = name.substr(old.length() + 1)
	pack.tier = pack_tier
	var fresh := tier_adjective(pack_tier)
	pack.display_name = name if fresh == "" else "%s %s" % [fresh, name]
