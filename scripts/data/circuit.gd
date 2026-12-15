class_name Circuit
extends Resource
## Eine SCHALTUNG der Leiterbahn: wirkt einen Akt lang, gelötet dauerhaft. Nur Daten
## und Texte - die Wirkung lösen die Abfragen in GameRun über die id auf.

# --- Schaltungs-ids (Single Source of Truth) ---
const SECOND_PRESS := "second_press"
const ASH_PAYS := "ash_pays"
const BLOCK_TWICE := "block_twice"
const FREE_RESTOCK := "free_restock"
const FREE_REROLL := "free_reroll"
const OVERSHOOT := "overshoot"
const BET_BONUS := "bet_bonus"
const OVERLOAD := "overload"
const INTEREST := "interest"
const LEFTOVER := "leftover"
const PAYOUT_BONUS := "payout_bonus"
const FENCE := "fence"
const MODULE_DISCOUNT := "module_discount"
## Familien: id = Präfix + ":" + param.
const COMBO_MULT := "combo_mult"
const COMBO_BASE := "combo_base"
const WAGE := "wage"
const FAMILY_SEP := ":"

## Handlungen der Lohn-Familie.
const WAGE_HAND := "hand"
const WAGE_FUMBLE := "fumble"

## Farbe nach Wertungsart.
const KIND_MONEY := "money"
const KIND_ENERGY := "energy"
const KIND_MULT := "mult"
const KIND_BASE := "base"
const KIND_NEUTRAL := "neutral"

## Klasse = Bahn der Leiterbahn: Standard, Risiko, Knebel.
const KLASS_STANDARD := 0
const KLASS_RISK := 1
const KLASS_GAG := 2
const KLASSES := [KLASS_STANDARD, KLASS_RISK, KLASS_GAG]

# --- Zahlen (vorläufig, geeicht mit tools/sim) ---
const ASH_MONEY := 3
const OVERSHOOT_ENERGY := 1
const OVERSHOOT_BLIND := 0.10
const BET_BONUS_FACTOR := 1.25
const OVERLOAD_CHARGES := 1
const OVERLOAD_ENERGY := 1
const WAGE_MONEY := {WAGE_HAND: 2, WAGE_FUMBLE: 4}
## Kombinations-Familien: Zuwachs je Klasse.
const COMBO_MULT_BY_KLASS := [2, 4, 8]
const COMBO_BASE_BY_KLASS := [10, 20, 40]
## Die festen Schaltungen der Welle 4 (vorläufig).
const INTEREST_PER := 10
const LEFTOVER_MONEY := 1
const PAYOUT_BONUS_FACTOR := 1.5
const FENCE_CUT := 1
const MODULE_DISCOUNT_FACTOR := 0.6
## Höchstens so viele Kombinations-Schaltungen liegen auf einer Karte, je Kombination eine.
const MAX_COMBOS_PER_MAP := 5

## Spiegel von DiceScoring.CATEGORIES (data/ liest core/ nicht; ein Test hält beide gleich),
## je Kombination ihre Klasse: häufige Standard, mittlere Risiko, seltene Knebel.
const COMBO_LABELS := {
	"two_kind": "Paar",
	"two_pair": "Zwei Paare",
	"three_kind": "Dreierpasch",
	"small_straight": "Kleine Straße",
	"four_kind": "Viererpasch",
	"full_house": "Full House",
	"three_pairs": "Drei Zweierpäsche",
	"double_three_kind": "Doppelter Dreierpasch",
	"four_kind_and_pair": "Viererpasch mit Paar",
	"large_straight": "Große Straße",
	"five_kind": "Fünferpasch",
	"six_kind": "Sechserpasch",
}
const COMBO_KLASS := {
	"two_kind": KLASS_STANDARD,
	"two_pair": KLASS_STANDARD,
	"three_kind": KLASS_STANDARD,
	"small_straight": KLASS_STANDARD,
	"four_kind": KLASS_RISK,
	"full_house": KLASS_RISK,
	"three_pairs": KLASS_RISK,
	"double_three_kind": KLASS_RISK,
	"four_kind_and_pair": KLASS_GAG,
	"large_straight": KLASS_GAG,
	"five_kind": KLASS_GAG,
	"six_kind": KLASS_GAG,
}
## Kurze Kombinations-Namen für den Knoten der Leiterbahn.
const COMBO_SHORT := {
	"two_kind": "Paar",
	"two_pair": "2 Paare",
	"three_kind": "Dreier",
	"small_straight": "Kl. Straße",
	"four_kind": "Vierer",
	"full_house": "Full House",
	"three_pairs": "3 Paare",
	"double_three_kind": "2× Dreier",
	"four_kind_and_pair": "Vierer+Paar",
	"large_straight": "Gr. Straße",
	"five_kind": "Fünfer",
	"six_kind": "Sechser",
}

@export var id: String = ""
@export var display_name: String = ""
@export var text: String = ""
@export var kind: String = KIND_NEUTRAL
@export var glyph: String = ""
@export var klass: int = KLASS_STANDARD
@export var param: String = ""
@export var needs_port: bool = false
## Knoten-Name der Leiterbahn; leer = display_name.
@export var short: String = ""

static func _make(circuit_id: String, title: String, body: String, circuit_kind: String,
		circuit_glyph: String, circuit_klass: int, circuit_param: String = "") -> Circuit:
	var c := Circuit.new()
	c.id = circuit_id
	c.display_name = title
	c.text = body
	c.kind = circuit_kind
	c.glyph = circuit_glyph
	c.klass = circuit_klass
	c.param = circuit_param
	return c

func short_name() -> String:
	return short if short != "" else display_name

static func is_combo(circuit_id: String) -> bool:
	var family := family_of(circuit_id)
	return family == COMBO_MULT or family == COMBO_BASE

static func family_id(family: String, family_param: String) -> String:
	return family + FAMILY_SEP + family_param

## Präfix einer Familien-id ("" = keine Familie).
static func family_of(circuit_id: String) -> String:
	var at := circuit_id.find(FAMILY_SEP)
	return circuit_id.substr(0, at) if at > 0 else ""

static func param_of(circuit_id: String) -> String:
	var at := circuit_id.find(FAMILY_SEP)
	return circuit_id.substr(at + 1) if at > 0 else ""

static func combo_mult_amount(combo_key: String) -> int:
	return COMBO_MULT_BY_KLASS[int(COMBO_KLASS.get(combo_key, KLASS_STANDARD))]

static func combo_base_amount(combo_key: String) -> int:
	return COMBO_BASE_BY_KLASS[int(COMBO_KLASS.get(combo_key, KLASS_STANDARD))]

static func wage_money(action: String) -> int:
	return int(WAGE_MONEY.get(action, 0))

static func all() -> Array[Circuit]:
	var out: Array[Circuit] = [
		_make(SECOND_PRESS, "Zweite Prägung", "+1 Prägung je Runde.", KIND_NEUTRAL, "press", KLASS_RISK),
		_make(ASH_PAYS, "Aschegeld", "Ausgebrannter Stempel: +$%d." % ASH_MONEY, KIND_MONEY, "ash", KLASS_STANDARD),
		_make(BLOCK_TWICE, "Doppelblock", "Block 1 spielt zweimal, Block 5 ruht.", KIND_NEUTRAL, "twice", KLASS_GAG),
		_make(FREE_RESTOCK, "Gratis-Nachschub", "Erster Nachschub je Besuch gratis.", KIND_MONEY, "restock", KLASS_STANDARD),
		_make(FREE_REROLL, "Freier Neuwurf", "Ein Schwarzmarkt-Neuwurf je Runde gratis.", KIND_ENERGY, "reroll", KLASS_STANDARD),
		_make(OVERSHOOT, "Überschuss", "Je Überladungs-Stufe +%d Energie. Blind +%d %%." % [OVERSHOOT_ENERGY,
			roundi(OVERSHOOT_BLIND * 100.0)], KIND_ENERGY, "overshoot", KLASS_GAG),
		_make(BET_BONUS, "Wettbonus", "Nebenwetten zahlen %d %% mehr." % roundi((BET_BONUS_FACTOR - 1.0) * 100.0),
			KIND_MONEY, "bet", KLASS_RISK),
		_make(OVERLOAD, "Überspannung", "Entladen: +%d Ladung und +%d Energie je Stempel." % [OVERLOAD_CHARGES,
			OVERLOAD_ENERGY], KIND_ENERGY, "overload", KLASS_GAG),
		_make(family_id(WAGE, WAGE_HAND), "Akkordlohn", "Genommene Hand: +$%d." % wage_money(WAGE_HAND),
			KIND_MONEY, "wage", KLASS_STANDARD, WAGE_HAND),
		_make(family_id(WAGE, WAGE_FUMBLE), "Schmerzensgeld", "Fumble: +$%d." % wage_money(WAGE_FUMBLE),
			KIND_MONEY, "wage", KLASS_STANDARD, WAGE_FUMBLE),
		_make(INTEREST, "Zinseszins", "Rundenende: +$1 je $%d." % INTEREST_PER, KIND_MONEY, "interest",
			KLASS_STANDARD),
		_make(LEFTOVER, "Restposten", "Übriger Würfel: +$%d." % LEFTOVER_MONEY, KIND_MONEY, "leftover",
			KLASS_STANDARD),
		_make(PAYOUT_BONUS, "Prämienschein", "Rundenauszahlung +%d %%." % roundi((PAYOUT_BONUS_FACTOR - 1.0) * 100.0),
			KIND_MONEY, "payout", KLASS_GAG),
		_make(FENCE, "Hehlerrabatt", "Schwarzmarkt-Ware: −%d Energie." % FENCE_CUT, KIND_ENERGY, "fence",
			KLASS_RISK),
		_make(MODULE_DISCOUNT, "Modulhändler", "Modul-Pakete im Laden −%d %%." % roundi((1.0 - MODULE_DISCOUNT_FACTOR)
			* 100.0), KIND_MONEY, "module", KLASS_RISK),
	]
	for key: String in COMBO_LABELS:
		var label: String = COMBO_LABELS[key]
		var k := int(COMBO_KLASS[key])
		var brief: String = COMBO_SHORT.get(key, label)
		var mult := _make(family_id(COMBO_MULT, key), "%s-Mult" % label,
			"%s: +%d Mult." % [label, combo_mult_amount(key)], KIND_MULT, "combo", k, key)
		mult.short = "%s +%d Mult" % [brief, combo_mult_amount(key)]
		out.append(mult)
		var base := _make(family_id(COMBO_BASE, key), "%s-Basis" % label,
			"%s: +%d Basis." % [label, combo_base_amount(key)], KIND_BASE, "combo", k, key)
		base.short = "%s +%d Basis" % [brief, combo_base_amount(key)]
		out.append(base)
	return out

static var _by_id: Dictionary = {}

## Eine geteilte Instanz je id (nie verändern); null = unbekannt.
static func by_id(circuit_id: String) -> Circuit:
	if _by_id.is_empty():
		for c in all():
			_by_id[c.id] = c
	return _by_id.get(circuit_id)

static func is_valid_id(circuit_id: String) -> bool:
	return by_id(circuit_id) != null

## Liegt auf keiner Karte aus: der Doppelblock wartet, bis der Ladestreifen Block 1 zweimal
## zeigen kann (der Träger koppelt Sitz und Stapel-Eintrag).
const NOT_OFFERED: Array[String] = [BLOCK_TWICE]

## Schaltungen, die nur ausliegen, wenn ihre Station steht oder im Akt angeboten wird.
const NEEDS_STATION := {OVERLOAD: Station.DISCHARGER}

## Die Station, die diese Schaltung braucht ("" = keine).
static func needed_station(circuit_id: String) -> String:
	return String(NEEDS_STATION.get(circuit_id, ""))

static func ids_for_klass(circuit_klass: int) -> Array[String]:
	var ids: Array[String] = []
	for c in all():
		if c.klass == circuit_klass and not NOT_OFFERED.has(c.id):
			ids.append(c.id)
	return ids

## Die festen (nicht-Kombinations-)Schaltungen einer Klasse, die ausliegen dürfen.
static func fixed_ids_for_klass(circuit_klass: int) -> Array[String]:
	var ids: Array[String] = []
	for circuit_id in ids_for_klass(circuit_klass):
		if not is_combo(circuit_id):
			ids.append(circuit_id)
	return ids

static func combo_ids_for_klass(circuit_klass: int) -> Array[String]:
	var ids: Array[String] = []
	for circuit_id in ids_for_klass(circuit_klass):
		if is_combo(circuit_id):
			ids.append(circuit_id)
	return ids
