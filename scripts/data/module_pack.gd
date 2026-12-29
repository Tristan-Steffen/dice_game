class_name ModulePack
extends Resource
## Ein MODUL-PAKET des Ladens: von außen nur die SELTENHEITS-STUFE.
## Darin liegen drei Module, und genau eines darf EINGEBAUT werden.

## Die Stufe IST eine Seltenheit (Pack.RARITY_*); legendäre Module gibt es nur im Schwarzmarkt.
const GRADE_COMMON := Pack.RARITY_COMMON
const GRADE_UNCOMMON := Pack.RARITY_UNCOMMON
const GRADE_RARE := Pack.RARITY_RARE
const GRADE_EPIC := Pack.RARITY_EPIC
const GRADES := [GRADE_COMMON, GRADE_UNCOMMON, GRADE_RARE, GRADE_EPIC]
## Preis je Stufe. Ungemessen.
const PRICES := [10, 12, 14, 19]

## Laden: Gewichte der Stufen und ihre Verschiebung je Laden-Stufe, gerechnet nach dem besten
## Modul der alten Pakete.
const SHOP_GRADE_WEIGHTS := [12, 30, 39, 19]
const SHOP_GRADE_SHIFT := [-1, -1, 0, 2]

@export var grade: int = GRADE_COMMON

static func make(pack_grade: int) -> ModulePack:
	var module_pack := ModulePack.new()
	module_pack.grade = clampi(pack_grade, GRADE_COMMON, GRADE_EPIC)
	return module_pack

static func price_of(pack_grade: int) -> int:
	return int(PRICES[clampi(pack_grade, 0, PRICES.size() - 1)])

var price: int:
	get:
		return price_of(grade)

static func grade_name(pack_grade: int) -> String:
	return Pack.rarity_name(pack_grade)

## Die EINE Farbe jedes Modul-Pakets (wie die Sortenfarbe der Stempel-Pakete).
const TINT := Color("#3fb8d6")

static func grade_tint(pack_grade: int) -> Color:
	return Pack.rarity_color(pack_grade)

## "Modul-Paket · Selten" (Gewöhnlich unmarkiert).
var display_name: String:
	get:
		return CardPack.named("Modul-Paket", grade)

## Die Auskunft der Wahl jedes Modul-Pakets.
const CHOICE_LINE := "3 Module. Baue 1 ein."

## Was das Paket von außen sagt: Wahl und Stufe - nie die Module.
static func info_body(module_pack: ModulePack) -> String:
	if module_pack == null:
		return ""
	var promise := "Alle %s." if module_pack.grade == GRADE_COMMON else "Eines ist sicher %s."
	return "%s\n%s" % [promise % grade_name(module_pack.grade), CHOICE_LINE]

# --- Die Auslage ------------------------------------------------------------------

static func shop_grade_weights(tier: int) -> Array:
	var steps := maxi(tier - 1, 0)
	var out: Array = []
	for i in SHOP_GRADE_WEIGHTS.size():
		out.append(maxi(int(SHOP_GRADE_WEIGHTS[i]) + int(SHOP_GRADE_SHIFT[i]) * steps, 0))
	return out

## grade_weights leer = die Gewichte der Stufe 1.
static func roll_shop(rng: RandomNumberGenerator = null, grade_weights: Array = []) -> ModulePack:
	var weights := grade_weights if not grade_weights.is_empty() else SHOP_GRADE_WEIGHTS
	return make(CardPack._pick_index(weights, rng))

# --- Der Inhalt -------------------------------------------------------------------

## Würfelt count Laden-Module ohne Dublette: EINES in der Stufe des Pakets, die übrigen höchstens
## so selten. Jedes ist eine EIGENE Instanz; count < 0 = CardPack.OPTIONS.
static func roll_contents(module_pack: ModulePack, count := -1,
		rng: RandomNumberGenerator = null) -> Array[ComboPart]:
	var out: Array[ComboPart] = []
	if module_pack == null:
		return out
	if count < 0:
		count = CardPack.OPTIONS
	var left: Array[ComboPart] = []
	for part in ComboPart.pool(false):
		if rank_of(part) <= module_pack.grade:
			left.append(part)
	for i in mini(count, left.size()):
		var candidates := left
		if i == 0:
			candidates = left.filter(func(part: ComboPart) -> bool: return rank_of(part) == module_pack.grade)
		var pick := ComboPart.pick_weighted(candidates, rng)
		left.erase(pick)
		out.insert(CardPack._roll_unit_index(out.size() + 1, rng), pick.instantiate())
	return out

static func rank_of(part: ComboPart) -> int:
	return Pack.RARITY_KEYS.find(part.rarity)
