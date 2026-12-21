class_name CardPack
extends Resource
## Ein KARTEN-PAKET des Ladens: Sorte und GÜTE. Geöffnet zeigt es drei OPTIONEN (je eine
## Karte), der Spieler nimmt EINE; die Güte entscheidet die Kartengrößen bzw. die
## Seltenheit der Seelen. Je Kartensorte EIN Paket, und die vorderste Karte (front) liegt
## sichtbar darin: sie ist IMMER Option 0, genau so (das Seelen-Paket zeigt keine).

const SORT_NUMBER := "number"
const SORT_MATERIAL := "material"
const SORT_SPECIAL := "special"
## Drei SEELEN-Karten; den Inhalt würfelt core/ (DiceOffer.roll_soul_cards).
const SORT_SOUL := "soul"
const SORTS := [SORT_NUMBER, SORT_MATERIAL, SORT_SPECIAL, SORT_SOUL]

const SORT_NAMES := {
	SORT_NUMBER: "Zahlen-Paket",
	SORT_MATERIAL: "Material-Paket",
	SORT_SPECIAL: "Sonder-Paket",
	SORT_SOUL: "Seelen-Paket",
}
## Name des Seelen-Pakets aus dem Hinterzimmer.
const SECRET_NAME := "Hinterzimmer"

# --- Die GÜTE ----------------------------------------------------------------------

const QUALITY_STANDARD := 0
const QUALITY_FINE := 1
const QUALITY_ROYAL := 2
const QUALITIES := [QUALITY_STANDARD, QUALITY_FINE, QUALITY_ROYAL]
const QUALITY_NAMES := ["Standard", "Edel", "Royal"]
## Laden: Grund-Gewichte Standard/Edel/Royal; je Stufe über 1 wandern +3 Edel, +2 Royal.
const SHOP_QUALITY_WEIGHTS := [65, 27, 8]
const SHOP_QUALITY_SHIFT := [-5, 3, 2]

static func quality_name(pack_quality: int) -> String:
	return String(QUALITY_NAMES[clampi(pack_quality, 0, QUALITY_ROYAL)])

## Güte-Gewichte des Ladens auf dieser Stufe.
static func shop_quality_weights(tier: int) -> Array:
	var steps := maxi(tier - 1, 0)
	var out: Array = []
	for i in SHOP_QUALITY_WEIGHTS.size():
		out.append(maxi(int(SHOP_QUALITY_WEIGHTS[i]) + int(SHOP_QUALITY_SHIFT[i]) * steps, 0))
	return out

## Regal-Paketsorte -> Pack-Typ seiner Karten (das Sonder-Paket würfelt den Sonderbestand).
const SORT_TYPES := {
	SORT_NUMBER: Pack.TYPE_NUMBER,
	SORT_MATERIAL: Pack.TYPE_MATERIAL,
}

## Die PREISE je Sorte und Güte (Standard, Edel, Royal) - eingefroren aus den alten 3er-Paketen.
## Das Sonder-Paket gibt es nur in Standard.
const PRICES := {
	SORT_NUMBER: [9, 12, 17],
	SORT_MATERIAL: [11, 15, 21],
	SORT_SPECIAL: [25],
	SORT_SOUL: [27, 46, 76],
}

## Kartengrößen (Standard/Groß/Kolossal) je GÜTE; Kolossal (4 × 4) nur aus Royal.
const QUALITY_TIER_WEIGHTS := [[0.75, 0.25, 0.0], [0.45, 0.55, 0.0], [0.20, 0.45, 0.35]]
## Wie groß die Stempel der Güte werden.
const QUALITY_SIZE_LINES := ["Stempel bis 3 Zellen.", "Stempel bis 3 × 3.", "Stempel bis 4 × 4."]
## Garantie unter den Optionen je Güte: so groß ist mindestens eine Karte (-1 = keine).
const QUALITY_GUARANTEE := [-1, Pack.TIER_GROSS, Pack.TIER_KOLOSSAL]
## Auslage-Gewichte: Zahlen/Material wie Pack.SHELF_WEIGHTS (×3), Sonder selten.
const SHOP_SORT_WEIGHTS := {SORT_NUMBER: 18, SORT_MATERIAL: 12, SORT_SPECIAL: 4}
## Chance auf Stufe 2 je Material-Stempel nach Güte (Standard, Edel, Royal).
const QUALITY_LEVEL2_CHANCES := [0.10, 0.25, 0.45]
## Jedes Paket zeigt so viele Optionen (PackChoice liest sie hier, data/ kennt core/ nicht).
const OPTIONS := 3
## So oft wird eine doppelte Karte neu gewürfelt, bevor sie bleibt.
const DUPLICATE_RETRIES := 8

@export var sort: String = SORT_NUMBER
@export var quality: int = QUALITY_STANDARD
## Seelen-Paket aus dem Hinterzimmer: ab selten, Schwarzmarkt-Seelen eingeschlossen.
@export var secret: bool = false
## Die VORDERSTE Karte: sie liegt sichtbar im Paket und ist beim Öffnen Option 0.
@export var front: Pack

static func make(pack_sort: String, pack_quality: int = QUALITY_STANDARD) -> CardPack:
	var card_pack := CardPack.new()
	card_pack.sort = pack_sort if SORTS.has(pack_sort) else SORT_NUMBER
	card_pack.quality = mini(_quality(pack_quality), qualities_of(card_pack.sort).size() - 1)
	return card_pack

## Die Güten, die es für diese Sorte gibt (das Sonder-Paket nur Standard).
static func qualities_of(pack_sort: String) -> Array:
	var row: Array = PRICES.get(pack_sort, PRICES[SORT_NUMBER])
	return range(row.size())

static func _quality(pack_quality: int) -> int:
	return clampi(pack_quality, QUALITY_STANDARD, QUALITY_ROYAL)

## Der EINE Preis (vor Rabatten) aus der festen Tabelle.
static func price_of(pack_sort: String, pack_quality: int = QUALITY_STANDARD) -> int:
	var row: Array = PRICES.get(pack_sort, PRICES[SORT_NUMBER])
	return int(row[clampi(pack_quality, 0, row.size() - 1)])

var price: int:
	get:
		return price_of(sort, quality)

func guaranteed_tier() -> int:
	if not SORT_TYPES.has(sort):
		return -1
	return int(QUALITY_GUARANTEE[_quality(quality)])

## Das Seelen-Paket des Hinterzimmers.
static func secret_soul_pack() -> CardPack:
	var card_pack := make(SORT_SOUL, QUALITY_STANDARD)
	card_pack.secret = true
	return card_pack

func is_soul() -> bool:
	return sort == SORT_SOUL

## Die vorderste Karte; beim ersten Fragen gewürfelt (Sorte und Güte des Pakets) und dann fest.
## Das Seelen-Paket zeigt keine (null).
func front_card(rng: RandomNumberGenerator = null) -> Pack:
	if front == null and not is_soul():
		var weights: Array = QUALITY_TIER_WEIGHTS[_quality(quality)]
		front = _roll_card(sort, Pack.roll_tier(rng, weights), rng, quality)
	return front

static func sort_name(pack_sort: String) -> String:
	return String(SORT_NAMES.get(pack_sort, SORT_NAMES[SORT_NUMBER]))

## "Zahlen-Paket · Edel"; Standard bleibt unmarkiert.
var display_name: String:
	get:
		var base := sort_name(sort)
		if secret:
			return "%s · %s" % [base, SECRET_NAME]
		return base if quality == QUALITY_STANDARD \
			else "%s · %s" % [base, quality_name(quality)]

## Was das Paket von außen sagt: Inhalt, Wahl und Garantie - nie die Karten.
static func info_body(card_pack: CardPack) -> String:
	if card_pack == null:
		return ""
	var line := CHOICE_LINE
	if card_pack.is_soul():
		return "%s\n%s" % [_soul_line(card_pack), line]
	match card_pack.guaranteed_tier():
		Pack.TIER_GROSS:
			line += " Mindestens eine Große."
		Pack.TIER_KOLOSSAL:
			line += " Mindestens eine Kolossale."
	var content := _content_line(card_pack.sort) + " Der sichtbare Stempel ist dabei."
	if SORT_TYPES.has(card_pack.sort):
		content += " " + String(QUALITY_SIZE_LINES[_quality(card_pack.quality)])
	return "%s\n%s" % [content, line]

## Die Auskunft der Wahl jedes Karten-Pakets.
const CHOICE_LINE := "3 Stempel. Wähle 1."

static func _soul_line(card_pack: CardPack) -> String:
	if card_pack.secret:
		return "Seelen-Stempel ab selten, auch Schwarzmarkt-Seelen."
	match _quality(card_pack.quality):
		QUALITY_FINE:
			return "Seelen-Stempel, oft eine Stufe seltener."
		QUALITY_ROYAL:
			return "Seelen-Stempel, mindestens eine epische Seele."
	return "Seelen-Stempel."

static func _content_line(pack_sort: String) -> String:
	match pack_sort:
		SORT_MATERIAL:
			return "Nur Material-Stempel."
		SORT_SPECIAL:
			return "Nur Sonder-Stempel."
	return "Zahlen-Stempel, manchmal ein Multiplikator."

# --- Die Auslage ------------------------------------------------------------------

## Ein Paket für einen Laden-Platz: Sorte und Güte nach den Auslage-Gewichten;
## quality_weights leer = die Güte-Gewichte der Stufe 1 (dieselben wie bei Würfel-Paketen).
static func roll_shop(rng: RandomNumberGenerator = null, quality_weights: Array = []) -> CardPack:
	var pack_sort := String(_pick_key(SHOP_SORT_WEIGHTS, rng))
	var weights := quality_weights if not quality_weights.is_empty() \
		else SHOP_QUALITY_WEIGHTS
	return make(pack_sort, _pick_index(weights, rng))

# --- Der Inhalt -------------------------------------------------------------------

## Würfelt count OPTIONEN (ohne count: OPTIONS) nach Sorte und Güte,
## mit Garantie und ohne doppeltes Netz. Option 0 ist IMMER die vorderste Karte des Pakets,
## unverändert - auch nach Neu mischen. Nie Reparatur-Karte.
static func roll_contents(card_pack: CardPack, rng: RandomNumberGenerator = null,
		count := -1) -> Array[Pack]:
	var cards: Array[Pack] = []
	if card_pack == null:
		return cards
	if count < 0:
		count = OPTIONS
	if count <= 0 or card_pack.is_soul():
		return cards
	var weights: Array = QUALITY_TIER_WEIGHTS[_quality(card_pack.quality)]
	var shown := card_pack.front_card(rng)
	var tiers: Array[int] = [shown.tier]
	for i in count - 1:
		tiers.append(Pack.roll_tier(rng, weights))
	var guarantee := card_pack.guaranteed_tier()
	if guarantee >= 0 and count > 1 and tiers.max() < guarantee:
		tiers[1 + _roll_unit_index(count - 1, rng)] = guarantee
	cards.append(shown)
	var seen := {content_key(shown): true}
	for i in range(1, count):
		cards.append(_roll_unique(card_pack.sort, tiers[i], rng, seen, card_pack.quality))
	# Die Garantie trägt nur eine Karte MIT Größe - sonst übernimmt eine Regal-Karte.
	if guarantee >= 0 and count > 1 and not _meets(cards, guarantee):
		cards[count - 1] = _tiered_card(_regular_type(card_pack.sort), guarantee, rng, card_pack.quality)
	return cards

static func _meets(cards: Array[Pack], tier: int) -> bool:
	for card in cards:
		if card.tier >= tier:
			return true
	return false

static func _roll_unique(pack_sort: String, tier: int, rng: RandomNumberGenerator,
		seen: Dictionary, pack_quality := QUALITY_STANDARD) -> Pack:
	var card: Pack = null
	for attempt in DUPLICATE_RETRIES:
		card = _roll_card(pack_sort, tier, rng, pack_quality)
		if not seen.has(content_key(card)):
			break
	seen[content_key(card)] = true
	return card

## Der Inhalts-Schlüssel einer Karte: zwei Karten mit gleichem gelten als Dublette.
static func content_key(card: Pack) -> String:
	if card.targets_die():
		return "soul|%s" % card.essence_id
	var fixed := card.fixed_engraving.id if card.fixed_engraving != null else ""
	var stamp := ""
	if card.stamp != null:
		stamp = "%s:%s" % [card.stamp.shape_id, var_to_str(card.stamp.cells)]
	return "%s|%s|%s|%s|%s" % [card.type, card.catalyst_id, card.operator_id, fixed, stamp]

static func _roll_card(pack_sort: String, tier: int, rng: RandomNumberGenerator,
		pack_quality := QUALITY_STANDARD) -> Pack:
	if pack_sort == SORT_SPECIAL:
		return Pack.roll_special_pack()
	return _tiered_card(String(SORT_TYPES.get(pack_sort, Pack.TYPE_NUMBER)), tier, rng, pack_quality)

## Eine Regal-Karte dieses Typs in dieser Größe; ein Material-Stempel würfelt seine Stufe nach Güte.
static func _tiered_card(pack_type: String, tier: int, rng: RandomNumberGenerator,
		pack_quality := QUALITY_STANDARD) -> Pack:
	var base: Pack
	match pack_type:
		Pack.TYPE_MATERIAL:
			base = Pack.material_pack(rng)
		_:
			base = Pack.number_pack(rng)
	var card := Pack.tiered(base, tier, rng)
	if pack_type == Pack.TYPE_MATERIAL:
		Pack.with_material_level(card, roll_material_level(pack_quality, rng))
	return card

## Stufe eines Material-Stempels aus einem Paket dieser Güte: 1 oder 2.
static func roll_material_level(pack_quality: int, rng: RandomNumberGenerator = null) -> int:
	return 2 if _unit(rng) < float(QUALITY_LEVEL2_CHANCES[_quality(pack_quality)]) else 1

## Der Kartentyp der Garantie-Karte.
static func _regular_type(pack_sort: String) -> String:
	return String(SORT_TYPES.get(pack_sort, Pack.TYPE_NUMBER))

# --- Würfel-Helfer ------------------------------------------------------------------

static func _unit(rng: RandomNumberGenerator) -> float:
	return rng.randf() if rng != null else randf()

static func _roll_unit_index(count: int, rng: RandomNumberGenerator) -> int:
	return mini(int(_unit(rng) * count), count - 1)

static func _pick_index(weights: Array, rng: RandomNumberGenerator) -> int:
	var total := 0.0
	for weight in weights:
		total += float(weight)
	var roll := _unit(rng) * total
	for i in weights.size():
		roll -= float(weights[i])
		if roll < 0.0:
			return i
	return weights.size() - 1

static func _pick_key(weights: Dictionary, rng: RandomNumberGenerator) -> Variant:
	var keys := weights.keys()
	keys.sort()  # feste Reihenfolge - der Wurf hängt sonst an der Dictionary-Laune
	var values: Array = []
	for key in keys:
		values.append(weights[key])
	return keys[_pick_index(values, rng)]
