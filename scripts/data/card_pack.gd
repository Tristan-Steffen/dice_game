class_name CardPack
extends Resource
## Ein STEMPEL- oder ESSENZ-PAKET des Ladens: außen Sorte und SELTENHEIT, innen drei OPTIONEN, der
## Spieler nimmt EINE (docs/plan_paket_magazin.md). Von außen verrät es keine Karte.

const SORT_NUMBER := "number"
const SORT_MATERIAL := "material"
const SORT_SPECIAL := "special"
## Drei ESSENZ-Karten; den Inhalt würfelt core/ (DiceOffer.roll_soul_cards).
const SORT_SOUL := "soul"
const SORTS := [SORT_NUMBER, SORT_MATERIAL, SORT_SPECIAL, SORT_SOUL]

const SORT_NAMES := {
	SORT_NUMBER: "Zahlen-Paket",
	SORT_MATERIAL: "Material-Paket",
	SORT_SPECIAL: "Sonder-Paket",
	SORT_SOUL: "Essenz-Paket",
}
## Name des Essenz-Pakets aus dem Hinterzimmer.
const SECRET_NAME := "Hinterzimmer"

## Regal-Paketsorte -> Pack-Typ seiner Karten (das Sonder-Paket würfelt den Sonderbestand).
const SORT_TYPES := {
	SORT_NUMBER: Pack.TYPE_NUMBER,
	SORT_MATERIAL: Pack.TYPE_MATERIAL,
}

## Preis je Sorte und Seltenheit (Pack.RARITY_*), NONE = gibt es nicht. Ungemessen.
const NONE := -1
const PRICES := {
	SORT_NUMBER: [8, 15, 30, 60, 120],
	SORT_MATERIAL: [10, 18, 35, 70, 140],
	SORT_SPECIAL: [NONE, NONE, 40, 75, 140],
	SORT_SOUL: [25, 50, 95, 175, 300],
}

## Die zweite Bahn führt Material oder, seltener, Sonder.
const EXTRA_WEIGHTS := {SORT_MATERIAL: 3, SORT_SPECIAL: 1}

## Zahlen und Material: mit dieser Chance liegt EINE Option eine Stufe höher. Ungemessen.
const STEP_UP_CHANCE := 0.1
## Ausgebaute Ware kommt innerhalb ihrer Seltenheit so viel öfter. Ungemessen.
const PULL := 3
## Jedes Paket zeigt so viele Optionen (PackChoice liest sie hier, data/ kennt core/ nicht).
const OPTIONS := 3

@export var sort: String = SORT_NUMBER
@export var rarity: int = Pack.RARITY_COMMON
## Essenz-Paket aus dem Hinterzimmer: ab selten, Schwarzmarkt-Essenzen eingeschlossen.
@export var secret: bool = false
## Diese Essenz (id) liegt sicher darin ("" = keine versprochen).
@export var sure := ""

static func make(pack_sort: String, pack_rarity: int = Pack.RARITY_COMMON) -> CardPack:
	var card_pack := CardPack.new()
	card_pack.sort = pack_sort if SORTS.has(pack_sort) else SORT_NUMBER
	card_pack.rarity = nearest_rarity(card_pack.sort, pack_rarity)
	return card_pack

## Die Seltenheiten, die es für diese Sorte gibt (Sonder beginnt bei selten).
static func rarities_of(pack_sort: String) -> Array[int]:
	var row: Array = PRICES.get(pack_sort, PRICES[SORT_NUMBER])
	var out: Array[int] = []
	for i in row.size():
		if int(row[i]) != NONE:
			out.append(i)
	return out

static func nearest_rarity(pack_sort: String, pack_rarity: int) -> int:
	var known := rarities_of(pack_sort)
	return clampi(pack_rarity, known[0], known[known.size() - 1])

## Der EINE Preis (vor Rabatten); ohne Seltenheit der des billigsten Pakets.
static func price_of(pack_sort: String, pack_rarity: int = Pack.RARITY_COMMON) -> int:
	var row: Array = PRICES.get(pack_sort, PRICES[SORT_NUMBER])
	return int(row[nearest_rarity(pack_sort, pack_rarity)])

## Der Preis dieses Exemplars in der Auslage (ShopStock.tag_price); 0 = der Tabellenpreis.
@export var asked := 0

var price: int:
	get:
		return asked if asked > 0 else price_of(sort, rarity)

## Das Essenz-Paket des Hinterzimmers: alle drei ab selten.
static func secret_soul_pack(pack_rarity: int = Pack.RARITY_RARE) -> CardPack:
	var card_pack := make(SORT_SOUL, maxi(pack_rarity, Pack.RARITY_RARE))
	card_pack.secret = true
	return card_pack

func is_soul() -> bool:
	return sort == SORT_SOUL

static func sort_name(pack_sort: String) -> String:
	return String(SORT_NAMES.get(pack_sort, SORT_NAMES[SORT_NUMBER]))

## "Zahlen-Paket · Selten"; gewöhnlich bleibt unmarkiert.
var display_name: String:
	get:
		if secret:
			return named(SECRET_NAME, rarity)
		return named(sort_name(sort), rarity)

static func named(base: String, pack_rarity: int) -> String:
	return base if pack_rarity == Pack.RARITY_COMMON \
		else "%s · %s" % [base, Pack.rarity_name(pack_rarity).capitalize()]

## Die Auskunft der Wahl jedes Stempel- und Essenz-Pakets.
const CHOICE_LINE := "3 Stempel. Wähle 1."
const SOUL_CHOICE_LINE := "3 Essenzen. Wähle 1."

const CONTENT_LINES := {
	SORT_NUMBER: "Zahlen-Stempel: normal, breit und hoch.",
	SORT_MATERIAL: "Material-Stempel: drei Materialien.",
	SORT_SPECIAL: "Nur Sonder-Stempel.",
	SORT_SOUL: "Essenzen: je eine füllt einen Würfel.",
}

## Was das Paket von außen sagt: Inhalt, Seltenheit und Wahl - nie die Karten.
static func info_body(card_pack: CardPack) -> String:
	if card_pack == null:
		return ""
	if card_pack.secret:
		return "Essenzen ab selten, auch vom Schwarzmarkt. %s\n%s" % [_promise(card_pack), SOUL_CHOICE_LINE]
	return "%s %s%s\n%s" % [String(CONTENT_LINES[card_pack.sort]), _promise(card_pack), sure_line(card_pack.sure_name()),
		SOUL_CHOICE_LINE if card_pack.is_soul() else CHOICE_LINE]

func sure_name() -> String:
	return Essence.by_id(sure).display_name if sure != "" else ""

## Die eigene Zeile „Sicher: Halogen.“ ("" ohne Zusage); auch die der Modul-Pakete.
static func sure_line(ware_name: String) -> String:
	return "\nSicher: %s." % ware_name if ware_name != "" else ""

static func _promise(card_pack: CardPack) -> String:
	var word := Pack.rarity_name(card_pack.rarity)
	if card_pack.is_soul() and card_pack.rarity == (Pack.RARITY_RARE if card_pack.secret else Pack.RARITY_COMMON):
		return "Alle %s." % word
	if not SORT_TYPES.has(card_pack.sort):
		return "%s ist sicher %s." % ["Eine" if card_pack.is_soul() else "Einer", word]
	if card_pack.rarity == Pack.RARITY_LEGENDARY:
		return "Alle %s." % word
	return "Alle %s, manchmal einer seltener." % word

# --- Die Auslage ------------------------------------------------------------------

## Ein Paket dieser Sorte; seine Seltenheit folgt odds (GameRun.shop_odds).
static func roll_shop(pack_sort: String, odds: Dictionary, rng: RandomNumberGenerator = null) -> CardPack:
	return make(pack_sort, Pack.pick_rarity(odds, rarities_of(pack_sort), rng))

## Das Paket der zweiten Bahn: Material oder Sonder.
static func roll_extra(odds: Dictionary, rng: RandomNumberGenerator = null) -> CardPack:
	return roll_shop(String(_pick_key(EXTRA_WEIGHTS, rng)), odds, rng)

# --- Der Inhalt -------------------------------------------------------------------

## Die drei OPTIONEN (Essenzen würfelt DiceOffer); Neu mischen ruft dasselbe noch einmal.
## step_up: Chance auf eine seltenere Option.
static func roll_contents(card_pack: CardPack, rng: RandomNumberGenerator = null, step_up := STEP_UP_CHANCE) -> Array[Pack]:
	if card_pack == null or card_pack.is_soul():
		return [] as Array[Pack]
	if card_pack.sort == SORT_SPECIAL:
		return _roll_specials(card_pack.rarity, rng)
	return _roll_regular(card_pack, rng, step_up)

## Zahlen: je ein Phänotyp; Material: drei verschiedene. Alle in der Seltenheit des Pakets.
static func _roll_regular(card_pack: CardPack, rng: RandomNumberGenerator, step_up: float) -> Array[Pack]:
	var rarities: Array[int] = []
	for i in OPTIONS:
		rarities.append(card_pack.rarity)
	if card_pack.rarity < Pack.RARITY_LEGENDARY and _unit(rng) < step_up:
		rarities[_roll_unit_index(OPTIONS, rng)] += 1
	var kinds: Array = [BossStamp.PHENO_NORMAL, BossStamp.PHENO_BIG, BossStamp.PHENO_TALL]
	if card_pack.sort == SORT_MATERIAL:
		kinds = StampNet.pick_materials(OPTIONS, rng)
	var cards: Array[Pack] = []
	for i in OPTIONS:
		cards.append(Pack.by_type(String(SORT_TYPES[card_pack.sort]), rarities[i], rng, String(kinds[i])))
	return cards

## Ein Sonderstück in der Seltenheit des Pakets, zwei höchstens so selten, ohne Dublette;
## reicht der Katalog nicht, die nächsthöhere.
static func _roll_specials(pack_rarity: int, rng: RandomNumberGenerator) -> Array[Pack]:
	var left: Array = Pack.SPECIAL_ROLL_WEIGHTS.keys()
	var cards: Array[Pack] = []
	for i in OPTIONS:
		var pool := {}
		var least := pack_rarity if i == 0 else Pack.RARITY_COMMON
		for most in range(pack_rarity, Pack.RARITY_LEGENDARY + 1):
			for key: String in left:
				var key_rarity := Pack.special_rarity(key)
				if key_rarity >= least and key_rarity <= most:
					pool[key] = Pack.SPECIAL_ROLL_WEIGHTS[key]
			if not pool.is_empty():
				break
		var picked := String(_pick_key(pool, rng))
		left.erase(picked)
		cards.append(Pack.special_by_key(picked, rng))
	return shuffled(cards, rng)

## Die Lage des sicheren Stücks verrät nichts.
static func shuffled(cards: Array[Pack], rng: RandomNumberGenerator) -> Array[Pack]:
	for i in range(cards.size() - 1, 0, -1):
		var k := _roll_unit_index(i + 1, rng)
		var held := cards[i]
		cards[i] = cards[k]
		cards[k] = held
	return cards

# --- Würfel-Helfer ------------------------------------------------------------------

## Der Lostopf EINER Seltenheit: Ausgebautes liegt PULL-mal darin. pool trägt Ware mit id oder bloße ids, kind ist
## ItemPath.CHARM usw.
static func pulled(pool: Array, kind: String, paths: Dictionary) -> Array:
	var out := pool.duplicate()
	for ware: Variant in pool:
		var id := String(ware) if ware is String else String(ware.get("id"))
		if ItemPath.step_in(paths, kind + ":" + id) > 0:
			for n in PULL - 1:
				out.append(ware)
	return out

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
