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
const BRIDGE := "bridge"
const AFTERBURNER := "afterburner"

## Wirk-Phasen: die Phase entscheidet, WANN ein Teil in der Wertung feuert.
const PHASE_COMBO := "kombi"
const PHASE_DIE := "wuerfel"
const PHASE_CRIT := "krit"
const PHASE_ECONOMY := "oekonomie"
const PHASE_LINK := "verbindung"

const RARITY_COMMON := "common"
const RARITY_RARE := "rare"
const RARITY_EPIC := "epic"
const RARITY_LEGENDARY := "legendary"

const RARITIES := {
	RELAY: RARITY_RARE,
	OUTPUT_STAGE: RARITY_RARE,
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
	BRIDGE: RARITY_LEGENDARY,
	AFTERBURNER: RARITY_EPIC,
}

const RARITY_WEIGHTS := {
	RARITY_COMMON: 1.0,
	RARITY_RARE: 0.45,
	RARITY_EPIC: 0.2,
	RARITY_LEGENDARY: 0.08,
}

const RARITY_NAMES := {
	RARITY_COMMON: "gewöhnlich",
	RARITY_RARE: "selten",
	RARITY_EPIC: "episch",
	RARITY_LEGENDARY: "legendär",
}

const RARITY_COLORS := {
	RARITY_COMMON: Color(0.85, 0.9, 1.0),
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
## Kopplung und Reihenklemme bringen mehr als eine Art: ein blasses Silber-Cyan.
const COUPLING_TINT := Color(0.78, 0.94, 1.0)
const LINK_TINT := Color(1.0, 0.45, 0.85)
const TINTS := {
	SERIES_RESISTOR: POINTS_TINT,
	SOLDER_JOINT: MULT_TINT, COUNTER: MULT_TINT, STARTER: MULT_TINT,
	AMPLIFIER_TUBE: CRIT_TINT, HIGH_VOLTAGE_TUBE: CRIT_TINT, RESONATOR: CRIT_TINT, AFTERBURNER: CRIT_TINT,
	COIN_VALIDATOR: MONEY_TINT, POWER_PICKUP: ENERGY_TINT,
	RELAY: RETRIGGER_TINT, OUTPUT_STAGE: RETRIGGER_TINT, SHUNT: RETRIGGER_TINT, PARALLEL_CIRCUIT: RETRIGGER_TINT,
	COUPLING: COUPLING_TINT, SERIES_TERMINAL: COUPLING_TINT, BRIDGE: LINK_TINT,
}

## Artikel im Dativ ("Wohin mit dem Relais?").
const DATIVES := {
	RELAY: "dem", OUTPUT_STAGE: "der", SOLDER_JOINT: "dem", SERIES_RESISTOR: "dem",
	AMPLIFIER_TUBE: "der", COUNTER: "dem",
	COIN_VALIDATOR: "dem", HIGH_VOLTAGE_TUBE: "der", COUPLING: "der",
	SERIES_TERMINAL: "der", STARTER: "dem",
	POWER_PICKUP: "dem", SHUNT: "dem",
	PARALLEL_CIRCUIT: "der", RESONATOR: "dem",
	BRIDGE: "der", AFTERBURNER: "dem",
}

## STUFEN: zwei gleiche Module derselben Stufe verschmelzen zur nächsten.
const MAX_LEVEL := 3
const LEVEL_NUMERALS: Array[String] = ["", "", " II", " III"]
## Der Text je Stufe; wer hier fehlt (Schwarzmarkt), hat keine Stufen. Die Zahlen rechnet
## ComboPartEffects, ein Test hält beide gleich.
const LEVEL_TEXTS := {
	SERIES_RESISTOR: ["Jeder Kombinationswürfel: +4 Punkte je Auslösung.",
		"Jeder Kombinationswürfel: +10 Punkte je Auslösung.",
		"Jeder Kombinationswürfel: +20 Punkte je Auslösung."],
	SOLDER_JOINT: ["Jeder Kombinationswürfel: +1 Mult je Auslösung.",
		"Jeder Kombinationswürfel: +2,5 Mult je Auslösung.",
		"Jeder Kombinationswürfel: +5 Mult je Auslösung."],
	COIN_VALIDATOR: ["+$2 je Wertung dieser Reihe.", "+$5 je Wertung dieser Reihe.",
		"+$10 je Wertung dieser Reihe."],
	STARTER: ["Erste Hand der Runde: +2 Mult je Kombinationswürfel.",
		"Erste Hand der Runde: +5 Mult je Kombinationswürfel.",
		"Erste Hand der Runde: +10 Mult je Kombinationswürfel."],
	RELAY: ["Der erste Würfel der Kombination löst 1× zusätzlich aus.",
		"Der erste Würfel der Kombination löst 2× zusätzlich aus.",
		"Der erste Würfel der Kombination löst 3× zusätzlich aus."],
	OUTPUT_STAGE: ["Der letzte Würfel der Kombination löst 1× zusätzlich aus.",
		"Der letzte Würfel der Kombination löst 2× zusätzlich aus.",
		"Der letzte Würfel der Kombination löst 3× zusätzlich aus."],
	SERIES_TERMINAL: ["+5 Punkte und +2 Mult je Modul dieser Reihe.",
		"+12 Punkte und +5 Mult je Modul dieser Reihe.",
		"+25 Punkte und +10 Mult je Modul dieser Reihe."],
	POWER_PICKUP: ["+1 ⚡ je Wertung dieser Reihe.", "+2 ⚡ je Wertung dieser Reihe.",
		"+3 ⚡ je Wertung dieser Reihe."],
	COUNTER: ["+1 Mult, wächst dauerhaft um +1 bei jeder Wertung dieser Reihe.",
		"+1 Mult, wächst dauerhaft um +2 bei jeder Wertung dieser Reihe.",
		"+1 Mult, wächst dauerhaft um +4 bei jeder Wertung dieser Reihe."],
	SHUNT: ["Auch Würfel außerhalb der Kombination werden gewertet.",
		"Auch Würfel außerhalb der Kombination werden gewertet und lösen 1× zusätzlich aus.",
		"Auch Würfel außerhalb der Kombination werden gewertet und lösen 2× zusätzlich aus."],
}

@export var id: String = ""
## Name ohne Stufe; gezeigt wird display_name.
@export var base_name: String = ""
## Text ohne Stufe (nur Module außerhalb von LEVEL_TEXTS).
@export var base_text: String = ""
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
## Laufzustand, nie gespeichert: wartet als Wahl aus einem Modul-Paket auf den Einbau.
var from_pack := false
## Laufzustand, nie gespeichert: aus dem Topf, liegt in der Grube; wird immer behalten, nie verworfen.
var from_pot := false
## Laufzustand, nie gespeichert: bei vollem Brett im Schwarzmarkt gekauft, das verdrängte Modul ist verloren.
var from_secret_full := false

## "Lötpunkt", "Lötpunkt II".
var display_name: String:
	get:
		return base_name + LEVEL_NUMERALS[clampi(level, 0, MAX_LEVEL)]
var description: String:
	get:
		return text_at(level)

static func _make(part_id: String, title: String, desc: String, part_phase: String,
		base_price: int, is_secret: bool = false) -> ComboPart:
	var part := ComboPart.new()
	part.id = part_id
	part.base_name = title
	part.base_text = desc
	part.rarity = RARITIES.get(part_id, RARITY_COMMON)
	part.phase = part_phase
	part.price = base_price
	part.secret = is_secret
	return part

## Eigene Instanz - nie eine geteilte Referenz, das Zählwerk trägt Zustand.
func instantiate() -> ComboPart:
	return duplicate() as ComboPart

func has_levels() -> bool:
	return LEVEL_TEXTS.has(id)

func text_at(at_level: int) -> String:
	if not has_levels():
		return base_text
	return String(LEVEL_TEXTS[id][clampi(at_level, 1, MAX_LEVEL) - 1])

## Kann dieses Modul mit einem Zwilling noch steigen?
func can_rise() -> bool:
	return has_levels() and level < MAX_LEVEL

## ZWILLING: ein anderes Exemplar gleicher id und gleicher Stufe unter III.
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

## "dem Relais", "der Endstufe II".
func with_dative() -> String:
	return "%s %s" % [DATIVES.get(id, "dem"), display_name]

# --- Katalog ---

static func relay() -> ComboPart:
	return _make(RELAY, "Relais", "", PHASE_DIE, 10)

static func output_stage() -> ComboPart:
	return _make(OUTPUT_STAGE, "Endstufe", "", PHASE_DIE, 10)

static func solder_joint() -> ComboPart:
	return _make(SOLDER_JOINT, "Lötpunkt", "", PHASE_DIE, 6)

static func series_resistor() -> ComboPart:
	return _make(SERIES_RESISTOR, "Vorwiderstand", "", PHASE_DIE, 6)

static func amplifier_tube() -> ComboPart:
	return _make(AMPLIFIER_TUBE, "Verstärkerröhre", "×1,5 Mult.", PHASE_CRIT, 30, true)

static func counter_part() -> ComboPart:
	return _make(COUNTER, "Zählwerk", "", PHASE_COMBO, 14)

static func coin_validator() -> ComboPart:
	return _make(COIN_VALIDATOR, "Münzprüfer", "", PHASE_ECONOMY, 5)

static func high_voltage_tube() -> ComboPart:
	return _make(HIGH_VOLTAGE_TUBE, "Hochspannungsröhre", "×3 Mult.", PHASE_CRIT, 50, true)

static func coupling() -> ComboPart:
	return _make(COUPLING, "Kopplung", "Jedes andere Modul dieser Reihe zählt einmal mehr. Je Reihe wirkt höchstens eine.", PHASE_COMBO, 50, true)

static func series_terminal() -> ComboPart:
	return _make(SERIES_TERMINAL, "Reihenklemme", "", PHASE_COMBO, 10)

static func starter() -> ComboPart:
	return _make(STARTER, "Anlasser", "", PHASE_COMBO, 6)

static func power_pickup() -> ComboPart:
	return _make(POWER_PICKUP, "Stromabnehmer", "", PHASE_ECONOMY, 12)

static func shunt() -> ComboPart:
	return _make(SHUNT, "Nebenschluss", "", PHASE_DIE, 14)

static func parallel_circuit() -> ComboPart:
	return _make(PARALLEL_CIRCUIT, "Parallelschaltung", "Kostet 1 ⚡: jeder Kombinationswürfel löst 1× zusätzlich aus. Ohne Energie wirkungslos.", PHASE_DIE, 60, true)

static func resonator() -> ComboPart:
	return _make(RESONATOR, "Schwingkreis", "×1,1 Mult, wächst dauerhaft um ×0,1 bei jeder Wertung dieser Reihe.", PHASE_CRIT, 40, true)

static func bridge() -> ComboPart:
	return _make(BRIDGE, "Brücke", "Zündet auch die Module der Reihe darunter. In Reihe 1 wirkungslos.", PHASE_LINK, 60, true)

static func afterburner() -> ComboPart:
	return _make(AFTERBURNER, "Nachbrenner", "×2 Mult in der ersten Hand dieser Reihe nach einem Fumble.", PHASE_CRIT, 40, true)

static func all() -> Array[ComboPart]:
	return [
		relay(), output_stage(), solder_joint(),
		series_resistor(), amplifier_tube(), counter_part(),
		coin_validator(), high_voltage_tube(), coupling(),
		series_terminal(), starter(), power_pickup(), shunt(),
		parallel_circuit(), resonator(), bridge(), afterburner(),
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
static func pick_weighted(candidates: Array[ComboPart], rng: RandomNumberGenerator = null) -> ComboPart:
	var total := 0.0
	for part in candidates:
		total += part.rarity_weight()
	var roll := (rng.randf() if rng != null else randf()) * total
	for part in candidates:
		roll -= part.rarity_weight()
		if roll <= 0.0:
			return part
	return candidates.back()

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
