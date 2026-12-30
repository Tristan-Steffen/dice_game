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
const PRICES := [12, 22, 45, 85]

@export var grade: int = GRADE_COMMON
## Dieses Modul (id) liegt sicher darin ("" = keines versprochen).
@export var sure := ""

static func make(pack_grade: int) -> ModulePack:
	var module_pack := ModulePack.new()
	module_pack.grade = clampi(pack_grade, GRADE_COMMON, GRADE_EPIC)
	return module_pack

static func price_of(pack_grade: int) -> int:
	return int(PRICES[clampi(pack_grade, 0, PRICES.size() - 1)])

## Der Preis dieses Exemplars in der Auslage (ShopStock.tag_price); 0 = der Tabellenpreis.
@export var asked := 0

var price: int:
	get:
		return asked if asked > 0 else price_of(grade)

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
	return "%s%s\n%s" % [promise % grade_name(module_pack.grade), CardPack.sure_line(module_pack.sure_name()), CHOICE_LINE]

func sure_name() -> String:
	return ComboPart.make(sure).base_name if sure != "" else ""

# --- Die Auslage ------------------------------------------------------------------

## Die Stufe folgt odds (GameRun.shop_odds).
static func roll_shop(odds: Dictionary, rng: RandomNumberGenerator = null) -> ModulePack:
	return make(Pack.pick_rarity(odds, GRADES, rng))

# --- Der Inhalt -------------------------------------------------------------------

## Würfelt count Laden-Module ohne Dublette: EINES in der Stufe des Pakets, die übrigen höchstens
## so selten. Das versprochene (sure) nimmt einen der Plätze. Jedes ist eine EIGENE Instanz in seiner Fundstufe nach
## paths; count < 0 = CardPack.OPTIONS.
static func roll_contents(module_pack: ModulePack, count := -1,
		rng: RandomNumberGenerator = null, paths := {}) -> Array[ComboPart]:
	var out: Array[ComboPart] = []
	if module_pack == null:
		return out
	if count < 0:
		count = CardPack.OPTIONS
	var left: Array[ComboPart] = []
	for part in ComboPart.pool(false):
		if rank_of(part) <= module_pack.grade:
			left.append(part)
	var promised: Array[ComboPart] = left.filter(func(part: ComboPart) -> bool: return part.id == module_pack.sure)
	count = mini(count, left.size())
	# Trägt das versprochene nicht die Stufe des Pakets, bleibt deren sicherer Platz bestehen.
	var sure_at := -1 if promised.is_empty() else (0 if rank_of(promised[0]) == module_pack.grade else count - 1)
	if sure_at > 0:
		left.erase(promised[0])
	for i in count:
		var candidates := left
		if i == sure_at:
			candidates = promised
		elif i == 0:
			candidates = left.filter(func(part: ComboPart) -> bool: return rank_of(part) == module_pack.grade)
		var pick := ComboPart.pick_weighted(candidates, rng, paths)
		left.erase(pick)
		var part := pick.instantiate()
		if part.has_levels():
			part.level = part.found_level(1, paths)
		out.insert(CardPack._roll_unit_index(out.size() + 1, rng), part)
	return out

static func rank_of(part: ComboPart) -> int:
	return Pack.RARITY_KEYS.find(part.rarity)
