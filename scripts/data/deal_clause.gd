class_name DealClause
extends Resource
## Eine Boss-Kondition: sie gilt allein in ihrer Boss-Runde. Hier stehen nur Daten und Texte;
## die WIRKUNG lösen GameRun-Abfragen über die id auf (boss_goal, parity_filter, ...).

## Laufzeit einer Klausel; Boss-Konditionen gelten ihre Runde.
enum Scope { INSTANT, ROUND, BLOCK }

enum Kind { BONUS, MALUS }

## Stufe; Boss-Konditionen tragen BOSS. Die übrigen Werte halten Stempel-Stufen (BossStamp.tier).
enum Tier { ONE, TWO, THREE, TREAT, BOSS }

## Themen-Etiketten: sie färben die Marke.
const TAG_PAYOUT := "auszahlung"
const TAG_QUOTA := "quota"
const TAG_SIDEBET := "nebenwette"
const TAG_OVERCHARGE := "überladung"
const TAG_LEFTOVER := "übrig"
const TAG_SHOP := "shop"
const TAG_ENERGY := "energie"
const TAG_THROTTLE := "drossel"
const TAG_MONEY := "geld"
const TAG_WORKSHOP := "werkstatt"
const TAG_CHARM := "charm"
const TAG_MODULE := "modul"

# --- Boss-Konditionen (Single Source of Truth) ---------------------------------
const HIGH_EXPECTATIONS := "high_expectations"
const ALL_IN := "all_in"
const STANDARD_PROTOCOL := "standard_protocol"
const ALL_ROUNDER := "all_rounder"
const TILTED_FLOOR := "tilted_floor"
const BALANCED_SCALES := "balanced_scales"
const PENALTY_FEE := "penalty_fee"

## Farbe der Marke: das erste Tag bestimmt sie, damit gleiche Themen am Hub
## gleich aussehen. Tag-lose Klauseln erben die Stufenfarbe.
const TAG_COLORS := {
	TAG_PAYOUT: "#ffd319",
	TAG_QUOTA: "#ff5555",
	TAG_SIDEBET: "#ff79c6",
	TAG_OVERCHARGE: "#50fa7b",
	TAG_LEFTOVER: "#ffa62b",
	TAG_SHOP: "#bd93f9",
	TAG_ENERGY: "#7ef9ff",
	TAG_THROTTLE: "#ff8c42",
	TAG_MONEY: "#ffd319",
	TAG_WORKSHOP: "#f1fa8c",
	TAG_CHARM: "#e6e6ff",
	TAG_MODULE: "#3ddc97",
}
const TIER_FALLBACK_COLORS := ["#9aa6ff", "#c9a2ff", "#ff9ecf", "#ffd319", "#ff5555"]

@export var id: String = ""
@export var display_name: String = ""
## Spielertext der Wirkung (eine Zeile auf der Karte).
@export var text: String = ""
@export var kind: Kind = Kind.MALUS
@export var scope: Scope = Scope.ROUND
@export var tier: Tier = Tier.BOSS
@export var tags: Array[String] = []
@export var color: Color = Color.WHITE

static func _boss(clause_id: String, name: String, effect: String,
		clause_tags: Array[String] = []) -> DealClause:
	var clause := DealClause.new()
	clause.id = clause_id
	clause.display_name = name
	clause.text = effect
	clause.tags = clause_tags
	clause.color = _color_for(clause_tags, Tier.BOSS)
	return clause

static func _color_for(clause_tags: Array[String], clause_tier: Tier) -> Color:
	if not clause_tags.is_empty() and TAG_COLORS.has(clause_tags[0]):
		return Color(TAG_COLORS[clause_tags[0]])
	return Color(TIER_FALLBACK_COLORS[int(clause_tier)])

static func high_expectations() -> DealClause:
	return _boss(HIGH_EXPECTATIONS, "Hohe Erwartungen", "Ziel 500 % statt 250 %.", [TAG_QUOTA])

static func all_in() -> DealClause:
	return _boss(ALL_IN, "All in", "Nur eine Hand.")

static func standard_protocol() -> DealClause:
	return _boss(STANDARD_PROTOCOL, "Standardprotokoll", "Nur 1 Kombinationsart.", [TAG_THROTTLE])

static func all_rounder() -> DealClause:
	return _boss(ALL_ROUNDER, "Allrounder", "Jede Kombination nur 1×.", [TAG_THROTTLE])

static func tilted_floor() -> DealClause:
	return _boss(TILTED_FLOOR, "Schieflage", "Nur ungerade Augen.", [TAG_THROTTLE])

static func balanced_scales() -> DealClause:
	return _boss(BALANCED_SCALES, "Gleichgewicht", "Nur gerade Augen.", [TAG_THROTTLE])

static func penalty_fee() -> DealClause:
	return _boss(PENALTY_FEE, "Strafgebühr", "Fumble: 1 Charm zerstört.", [TAG_MONEY])

static func all() -> Array[DealClause]:
	return [high_expectations(), all_in(), standard_protocol(), all_rounder(),
		tilted_floor(), balanced_scales(), penalty_fee()]

## Alle Klausel-ids einer Stufe und Art.
static func ids_for(clause_tier: Tier, clause_kind: Kind = Kind.MALUS) -> Array[String]:
	var ids: Array[String] = []
	for clause in all():
		if clause.kind == clause_kind and clause.tier == clause_tier:
			ids.append(clause.id)
	return ids

## Die Boss-Konditionen.
static func boss_ids() -> Array[String]:
	return ids_for(Tier.BOSS)

## Nachschlage-Tabelle id -> Klausel, EINMAL gebaut; alle Aufrufer LESEN nur.
static var _by_id: Dictionary = {}

static func find(clause_id: String) -> DealClause:
	if _by_id.is_empty():
		for clause in all():
			_by_id[clause.id] = clause
	return _by_id.get(clause_id, null)

## Wirkungstext einer Klausel.
static func text_for(clause_id: String, _bonus_factor: int = 1) -> String:
	var clause := find(clause_id)
	return clause.text if clause != null else ""

## Laufzeit-Etikett der Klausel.
static func scope_label(clause_scope: Scope) -> String:
	match clause_scope:
		Scope.INSTANT:
			return "sofort"
		Scope.ROUND:
			return "diese Runde"
	return "bis zur Abrechnung"

static func is_valid_id(clause_id: String) -> bool:
	return find(clause_id) != null
