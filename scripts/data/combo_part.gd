class_name ComboPart
extends Resource
## Ein MODUL für einen Steckplatz einer Kombinations-Reihe. Nur Anzeige-Daten,
## Stufe und Phase; die Wirkung löst ComboPartEffects über die id auf. Teile
## tragen Zustand (Zählwerk), darum wird jedes beim Erwerb instanziiert.

# --- Modul-ids (Single Source of Truth) ---
const RELAY := "relay"
const OUTPUT_STAGE := "output_stage"
const SOLDER_JOINT := "solder_joint"
const SERIES_RESISTOR := "series_resistor"
const AMPLIFIER_TUBE := "amplifier_tube"
const COUNTER := "counter"
const COIN_VALIDATOR := "coin_validator"
const HIGH_VOLTAGE_TUBE := "high_voltage_tube"
const COUPLING := "coupling"
const SERIES_TERMINAL := "series_terminal"
const STARTER := "starter"
const POWER_PICKUP := "power_pickup"
const SHUNT := "shunt"
const PARALLEL_CIRCUIT := "parallel_circuit"
const RESONATOR := "resonator"
const AFTERBURNER := "afterburner"

## Wirk-Phasen: die Phase entscheidet, WANN ein Teil in der Wertung feuert.
const PHASE_COMBO := "kombi"
const PHASE_DIE := "wuerfel"
const PHASE_CRIT := "krit"
const PHASE_ECONOMY := "oekonomie"

const RARITY_COMMON := "common"
const RARITY_UNCOMMON := "uncommon"
const RARITY_RARE := "rare"
const RARITY_EPIC := "epic"
const RARITY_LEGENDARY := "legendary"

const RARITIES := {
	RELAY: RARITY_UNCOMMON,
	OUTPUT_STAGE: RARITY_UNCOMMON,
	SOLDER_JOINT: RARITY_COMMON,
	SERIES_RESISTOR: RARITY_COMMON,
	AMPLIFIER_TUBE: RARITY_EPIC,
	COUNTER: RARITY_EPIC,
	COIN_VALIDATOR: RARITY_COMMON,
	HIGH_VOLTAGE_TUBE: RARITY_LEGENDARY,
	COUPLING: RARITY_LEGENDARY,
	SERIES_TERMINAL: RARITY_RARE,
	STARTER: RARITY_COMMON,
	POWER_PICKUP: RARITY_RARE,
	SHUNT: RARITY_EPIC,
	PARALLEL_CIRCUIT: RARITY_LEGENDARY,
	RESONATOR: RARITY_EPIC,
	AFTERBURNER: RARITY_EPIC,
}

const RARITY_WEIGHTS := {
	RARITY_COMMON: 1.0,
	RARITY_UNCOMMON: 0.65,
	RARITY_RARE: 0.45,
	RARITY_EPIC: 0.2,
	RARITY_LEGENDARY: 0.08,
}

const RARITY_NAMES := {
	RARITY_COMMON: "gewöhnlich",
	RARITY_UNCOMMON: "ungewöhnlich",
	RARITY_RARE: "selten",
	RARITY_EPIC: "episch",
	RARITY_LEGENDARY: "legendär",
}

const RARITY_COLORS := {
	RARITY_COMMON: Color(0.85, 0.9, 1.0),
	RARITY_UNCOMMON: Color(0.3, 1.0, 0.5),
	RARITY_RARE: Color(0.25, 0.55, 1.0),
	RARITY_EPIC: Color(0.75, 0.35, 1.0),
	RARITY_LEGENDARY: Color(1.0, 0.75, 0.2),
}

## Die Farbe sagt, WAS ein Modul zahlt; es sind die Farben der Wertung, auf Bildschirmhelle gerechnet.
const POINTS_TINT := Color(0.25, 1.0, 1.0)
const MULT_TINT := Color("#ffd319")
const CRIT_TINT := Color(1.0, 0.22, 0.54)
const MONEY_TINT := Color(0.24, 1.0, 0.43)
const ENERGY_TINT := Color(0.65, 0.43, 1.0)
const RETRIGGER_TINT := Color("#50fa7b")
const BOARD_TINT := Color(0.62, 0.66, 0.74)
## Die Kopplung bringt mehr als eine Art: ein blasses Silber-Cyan.
const COUPLING_TINT := Color(0.78, 0.94, 1.0)
const TINTS := {
	SERIES_RESISTOR: POINTS_TINT,
	SOLDER_JOINT: MULT_TINT, COUNTER: MULT_TINT, STARTER: MULT_TINT,
	AMPLIFIER_TUBE: CRIT_TINT, HIGH_VOLTAGE_TUBE: CRIT_TINT, RESONATOR: CRIT_TINT, AFTERBURNER: CRIT_TINT,
	COIN_VALIDATOR: MONEY_TINT, POWER_PICKUP: ENERGY_TINT,
	RELAY: RETRIGGER_TINT, OUTPUT_STAGE: RETRIGGER_TINT, SHUNT: RETRIGGER_TINT, PARALLEL_CIRCUIT: RETRIGGER_TINT,
	COUPLING: COUPLING_TINT, SERIES_TERMINAL: MULT_TINT,
}

## STUFEN: zwei gleiche Module derselben Stufe verschmelzen zur nächsten.
const MAX_LEVEL := 5
const NUMERALS: Array[String] = ["", "I", "II", "III", "IV", "V"]
# --- Die Werte in Reihe 1, je Stufe I bis V (Schwarzmarkt: nur einer) [U] ---
const SERIES_RESISTOR_POINTS := [4, 6, 10, 16, 25]
const SOLDER_JOINT_MULT := [1.0, 1.5, 2.5, 4.0, 6.0]
## Je Kombinationswürfel, nicht je Auslösung.
const STARTER_MULT := [2, 3, 5, 8, 12]
const SERIES_TERMINAL_MULT := [2, 3, 5, 8, 12]
const COUNTER_GROWTH := [1, 2, 3, 4, 6]
const COIN_VALIDATOR_MONEY := [2, 3, 5, 8, 12]
const POWER_PICKUP_ENERGY := [1, 2, 3, 4, 5]
const RELAY_RETRIGGERS := [1, 2, 3, 4, 5]
const OUTPUT_STAGE_RETRIGGERS := [1, 2, 3, 4, 5]
## So oft lösen Würfel außerhalb der Kombination aus; ohne ihn gar nicht.
const SHUNT_TRIGGERS := [1, 2, 3, 4, 5]
const AMPLIFIER_TUBE_CRIT := 1.5
const HIGH_VOLTAGE_TUBE_CRIT := 3.0
const AFTERBURNER_CRIT := 2.0
const PARALLEL_RETRIGGERS := 1
const RESONATOR_GROWTH := 0.1

## Die EINE Zahl jedes Moduls je Stufe; ohne Eintrag (Kopplung) ist ihm Stufe und Reihe gleich.
const VALUES := {
	SERIES_RESISTOR: SERIES_RESISTOR_POINTS, SOLDER_JOINT: SOLDER_JOINT_MULT, STARTER: STARTER_MULT,
	SERIES_TERMINAL: SERIES_TERMINAL_MULT, COUNTER: COUNTER_GROWTH, COIN_VALIDATOR: COIN_VALIDATOR_MONEY,
	POWER_PICKUP: POWER_PICKUP_ENERGY, RELAY: RELAY_RETRIGGERS, OUTPUT_STAGE: OUTPUT_STAGE_RETRIGGERS,
	SHUNT: SHUNT_TRIGGERS, AMPLIFIER_TUBE: [AMPLIFIER_TUBE_CRIT], HIGH_VOLTAGE_TUBE: [HIGH_VOLTAGE_TUBE_CRIT],
	AFTERBURNER: [AFTERBURNER_CRIT], PARALLEL_CIRCUIT: [PARALLEL_RETRIGGERS], RESONATOR: [RESONATOR_GROWTH],
}
## Fester Zuschlag je Reihe über der untersten; bei Stufen-Modulen so viel, wie Stufe II über Stufe I liegt. [U]
const ROW_BONUS := {
	SERIES_RESISTOR: 2, SOLDER_JOINT: 0.5, STARTER: 1, SERIES_TERMINAL: 1, COUNTER: 1, COIN_VALIDATOR: 1,
	POWER_PICKUP: 1, RELAY: 1, OUTPUT_STAGE: 1, SHUNT: 1, AMPLIFIER_TUBE: 0.5, HIGH_VOLTAGE_TUBE: 1,
	AFTERBURNER: 1, PARALLEL_CIRCUIT: 1, RESONATOR: 0.1,
}
## Reihen über der untersten.
const TOP_TIER := 3
## Womit die Sammler beginnen.
const COUNTER_START := 1
const RESONATOR_START_TENTHS := 11
## Jede Auskunft hat dieselbe Form: [Auslöser, Wirkung, Notiz].
const TEXTS := {
	SERIES_RESISTOR: ["Kombinationswürfel", "+%s Punkte", ""],
	SOLDER_JOINT: ["Kombinationswürfel", "+%s Mult", ""],
	STARTER: ["Kombinationswürfel", "+%s Mult", "nur in der ersten Hand"],
	SERIES_TERMINAL: ["Je Modul der Reihe", "+%s Mult", ""],
	COUNTER: ["Jede Wertung, dauerhaft", "+%s Mult", ""],
	COIN_VALIDATOR: ["Jede Wertung", "+$%s", ""],
	POWER_PICKUP: ["Jede Wertung", "+%s Energie", ""],
	RELAY: ["Erster Würfel", "+%s Auslösung", ""],
	OUTPUT_STAGE: ["Letzter Würfel", "+%s Auslösung", ""],
	SHUNT: ["Übrige Würfel", "%s Auslösung", ""],
	AMPLIFIER_TUBE: ["Jede Wertung", "Krit ×%s", ""],
	HIGH_VOLTAGE_TUBE: ["Jede Wertung", "Krit ×%s", ""],
	AFTERBURNER: ["Nach einem Fumble", "Krit ×%s", ""],
	RESONATOR: ["Jede Wertung, dauerhaft", "Krit +%s", ""],
	PARALLEL_CIRCUIT: ["Kombinationswürfel", "+%s Auslösung", "kostet 1 Energie"],
	COUPLING: ["Andere Module der Reihe", "zählen doppelt", "in jeder Reihe gleich"],
}

@export var id: String = ""
## Name ohne Stufe; gezeigt wird display_name.
@export var base_name: String = ""
@export var level: int = 1
@export var rarity: String = RARITY_COMMON
@export var phase: String = PHASE_COMBO
## Nur im Schwarzmarkt (gegen ⚡); alle ×-Teile gehören hierher.
@export var secret: bool = false
## Grundpreis in $; der Schwarzmarkt rechnet ihn über secret_energy_price um.
@export var price: int = 6
## Zählwerk: dauerhafter Zuwachs, reist beim Umstecken mit. Nachbrenner: 1 = scharf
## (ein Fumble ist gefallen).
@export var counter: int = 0
## Laufzustand, nie gespeichert: Reihen über der untersten, für die es gerade zählt; schreibt allein merged_chip.
var tier := 0
## Laufzustand, nie gespeichert: wartet als Wahl aus einem Modul-Paket auf den Einbau.
var from_pack := false
## Laufzustand, nie gespeichert: aus dem Topf, liegt in der Grube; wird immer behalten, nie verworfen.
var from_pot := false
## Laufzustand, nie gespeichert: bei vollem Brett im Schwarzmarkt gekauft, das verdrängte Modul ist verloren.
var from_secret_full := false

## "Lötpunkt", "Lötpunkt II".
var display_name: String:
	get:
		return base_name if level < 2 else "%s %s" % [base_name, NUMERALS[mini(level, MAX_LEVEL)]]
## Als Text: die Wirkung in Reihe 1, darunter, wie sie wächst.
var description: String:
	get:
		return "\n".join([text_at(level), scale_text()]).strip_edges()

static func _make(part_id: String, title: String, part_phase: String,
		base_price: int, is_secret: bool = false) -> ComboPart:
	var part := ComboPart.new()
	part.id = part_id
	part.base_name = title
	part.rarity = RARITIES.get(part_id, RARITY_COMMON)
	part.phase = part_phase
	part.price = base_price
	part.secret = is_secret
	return part

## Eigene Instanz - nie eine geteilte Referenz, das Zählwerk trägt Zustand.
func instantiate() -> ComboPart:
	return duplicate() as ComboPart

func has_levels() -> bool:
	return (VALUES.get(id, []) as Array).size() == MAX_LEVEL

## Die Stufe, in der ein Lauf mit diesen Wegen das Modul findet; base ist die ohne Ausbau.
func found_level(base: int, paths: Dictionary) -> int:
	var key := ItemPath.part(id)
	return clampi(base + ItemPath.amount(paths, key) - ItemPath.value(key, 0), 1, MAX_LEVEL)

## DER Wert: Stufe plus Zuschlag, at_tier Reihen über der untersten.
func value_at(at_level: int, at_tier := 0) -> float:
	var table: Array = VALUES.get(id, [])
	return 0.0 if table.is_empty() else float(table[clampi(at_level, 1, table.size()) - 1]) + bonus_at(at_tier)

func bonus_at(at_tier: int) -> float:
	return float(ROW_BONUS.get(id, 0)) * clampi(at_tier, 0, TOP_TIER)

func trigger() -> String:
	return TEXTS[id][0]

## "+8 Punkte", "+2 Auslösungen".
func effect_at(at_level: int, at_tier := 0) -> String:
	if not VALUES.has(id):
		return TEXTS[id][1]
	var value := value_at(at_level, at_tier)
	return String(TEXTS[id][1]) % number(value) + ("en" if String(TEXTS[id][1]).ends_with("Auslösung") and value > 1.0 else "")

## Höchstens eine Notiz; Sammler nennen ihren Stand.
func note() -> String:
	return "jetzt " + stand() if stand() != "" else String(TEXTS[id][2])

## Was ein Sammler gerade zahlt ("" = kein Sammler).
func stand() -> String:
	match id:
		COUNTER:
			return "+%d Mult" % (COUNTER_START + maxi(0, counter))
		RESONATOR:
			return "Krit ×" + number((RESONATOR_START_TENTHS + maxi(0, counter)) * 0.1)
	return ""

## Dieselbe Auskunft als ein Satz.
func text_at(at_level: int, at_tier := 0) -> String:
	return "%s: %s%s." % [trigger(), effect_at(at_level, at_tier), " (%s)" % note() if note() != "" else ""]

## "Stufe I bis V: 4 / 6 / 10 / 16 / 25.\nJe Reihe höher: +2." ("" = nichts ändert es).
func scale_text() -> String:
	var lines: Array[String] = []
	if has_levels():
		lines.append("Stufe I bis V: %s." % " / ".join(VALUES[id].map(number)))
	if ROW_BONUS.has(id):
		lines.append("Je Reihe höher: +%s." % number(ROW_BONUS[id]))
	return "\n".join(lines)

## "2,5", "10".
static func number(value: float) -> String:
	return str(snappedf(value, 0.01)).trim_suffix(".0").replace(".", ",")

## Kann dieses Modul mit einem Zwilling noch steigen?
func can_rise() -> bool:
	return has_levels() and level < MAX_LEVEL

## ZWILLING: ein anderes Exemplar gleicher id und gleicher Stufe unter V.
func merges_with(other: ComboPart) -> bool:
	return other != null and other != self and other.id == id and other.level == level and can_rise()

## Das Ergebnis des Verschmelzens als neues Exemplar, die Zählstände addiert.
func merged(other: ComboPart) -> ComboPart:
	var out := instantiate()
	out.level = level + 1
	out.counter = counter + other.counter
	return out

func rarity_weight() -> float:
	return RARITY_WEIGHTS.get(rarity, 1.0)

func rarity_color() -> Color:
	return RARITY_COLORS.get(rarity, RARITY_COLORS[RARITY_COMMON])

func rarity_name() -> String:
	return RARITY_NAMES.get(rarity, rarity)

func tint() -> Color:
	return TINTS.get(id, BOARD_TINT)

# --- Katalog ---

static func relay() -> ComboPart:
	return _make(RELAY, "Relais", PHASE_DIE, 8)

static func output_stage() -> ComboPart:
	return _make(OUTPUT_STAGE, "Endstufe", PHASE_DIE, 8)

static func solder_joint() -> ComboPart:
	return _make(SOLDER_JOINT, "Lötpunkt", PHASE_DIE, 6)

static func series_resistor() -> ComboPart:
	return _make(SERIES_RESISTOR, "Vorwiderstand", PHASE_DIE, 6)

static func amplifier_tube() -> ComboPart:
	return _make(AMPLIFIER_TUBE, "Verstärkerröhre", PHASE_CRIT, 60, true)

static func counter_part() -> ComboPart:
	return _make(COUNTER, "Zählwerk", PHASE_COMBO, 14)

static func coin_validator() -> ComboPart:
	return _make(COIN_VALIDATOR, "Münzprüfer", PHASE_ECONOMY, 5)

static func high_voltage_tube() -> ComboPart:
	return _make(HIGH_VOLTAGE_TUBE, "Hochspannungsröhre", PHASE_CRIT, 120, true)

static func coupling() -> ComboPart:
	return _make(COUPLING, "Kopplung", PHASE_COMBO, 120, true)

static func series_terminal() -> ComboPart:
	return _make(SERIES_TERMINAL, "Reihenklemme", PHASE_COMBO, 10)

static func starter() -> ComboPart:
	return _make(STARTER, "Anlasser", PHASE_COMBO, 6)

static func power_pickup() -> ComboPart:
	return _make(POWER_PICKUP, "Stromabnehmer", PHASE_ECONOMY, 12)

static func shunt() -> ComboPart:
	return _make(SHUNT, "Nebenschluss", PHASE_DIE, 14)

static func parallel_circuit() -> ComboPart:
	return _make(PARALLEL_CIRCUIT, "Parallelschaltung", PHASE_DIE, 140, true)

static func resonator() -> ComboPart:
	return _make(RESONATOR, "Schwingkreis", PHASE_CRIT, 80, true)

static func afterburner() -> ComboPart:
	return _make(AFTERBURNER, "Nachbrenner", PHASE_CRIT, 80, true)

static func all() -> Array[ComboPart]:
	return [
		relay(), output_stage(), solder_joint(),
		series_resistor(), amplifier_tube(), counter_part(),
		coin_validator(), high_voltage_tube(), coupling(),
		series_terminal(), starter(), power_pickup(), shunt(),
		parallel_circuit(), resonator(), afterburner(),
	]

## Frisches Exemplar zu einer id (null = unbekannt).
static func make(part_id: String) -> ComboPart:
	for part in all():
		if part.id == part_id:
			return part
	return null

## Ladenware (flach, $) bzw. Schwarzmarkt-Ware (vervielfachend, ⚡).
static func pool(secret_only: bool) -> Array[ComboPart]:
	var out: Array[ComboPart] = []
	for part in all():
		if part.secret == secret_only:
			out.append(part)
	return out

## Gewichteter Griff nach Rarität; candidates darf nicht leer sein.
static func pick_weighted(candidates: Array[ComboPart], rng: RandomNumberGenerator = null, paths := {}) -> ComboPart:
	var weights := _weights(candidates, paths)
	var total := 0.0
	for weight in weights:
		total += weight
	var roll := (rng.randf() if rng != null else randf()) * total
	for i in candidates.size():
		roll -= weights[i]
		if roll <= 0.0:
			return candidates[i]
	return candidates.back()

## Ausgebautes wiegt CardPack.PULL-fach, auf Kosten der übrigen SEINER Seltenheit: deren Summe bleibt.
static func _weights(candidates: Array[ComboPart], paths: Dictionary) -> Array[float]:
	var shares: Array[float] = []
	var count := {}
	var sum := {}
	for part in candidates:
		var share := float(CardPack.PULL) if ItemPath.step_in(paths, ItemPath.part(part.id)) > 0 else 1.0
		shares.append(share)
		count[part.rarity] = int(count.get(part.rarity, 0)) + 1
		sum[part.rarity] = float(sum.get(part.rarity, 0.0)) + share
	var out: Array[float] = []
	for i in candidates.size():
		var rare := candidates[i].rarity
		out.append(candidates[i].rarity_weight() * (shares[i] * float(count[rare]) / float(sum[rare])))
	return out

## Ein Laden-Modul (nie ein Schwarzmarkt-Teil), frisch.
static func roll_shop(rng: RandomNumberGenerator = null) -> ComboPart:
	return pick_weighted(pool(false), rng)

## Ein Schwarzmarkt-Modul, frisch.
static func roll_secret(rng: RandomNumberGenerator = null) -> ComboPart:
	return pick_weighted(pool(true), rng)

## Kopie einer Steckplatz-Belegung (Reihe -> Array) mit eigenen Instanzen - für
## Schnappschüsse, die später nicht mitwachsen dürfen.
static func copy_layout(layout: Dictionary) -> Dictionary:
	var out := {}
	for key in layout:
		var sockets: Array = []
		for part in layout[key]:
			sockets.append((part as ComboPart).instantiate() if part != null else null)
		out[key] = sockets
	return out
