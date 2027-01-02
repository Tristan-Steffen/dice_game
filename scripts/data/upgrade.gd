class_name Upgrade
extends Resource
## Die dauerhaften AUFWERTUNGEN der Prestige-Karte (docs/plan_aufwertungskarten_prestige.md, 2.2 bis 2.4). Reine Daten; gekauft wird in Prestige.

const TAB_GENERAL := "general"
const TAB_STAMPS := "stamps"
const TAB_COMBOS := "combos"

const RESTOCK := "restock"
const OPENING_PACK := "opening_pack"
const REGULARS := "regulars"
const INSURANCE := "insurance"
const START_SET := "start_set"
const FREE_THROW := "free_throw"
const ENCORE := "encore"
const PROJECTOR := "projector"

const STAMP_VALUE := "stamp_value"
const STAMP_CHARGE := "stamp_charge"
const STAMP_SIZE := "stamp_size"
const SECOND_PRESS := "second_press"
const SPECIAL_CHARGE := "special_charge"

## id -> {tab, name, effects (kurz, Schritt 0 zuerst), texts (Satz je Schritt), prices (je Schritt)}; die Folge ist die der Anzeige. Preise ungemessen.
## Versicherung: Anteil der angefangenen Reihe, der einen Fumble übersteht, je Stufe.
const INSURED: Array[float] = [0.0, 0.2, 0.35, 0.5]

const CATALOG := {
	RESTOCK: {"tab": TAB_GENERAL, "name": "Nachschub", "effects": ["1 gratis", "2 gratis", "3 gratis"],
		"texts": ["Die ersten 2 Nachschübe je Besuch sind gratis.", "Die ersten 3 Nachschübe je Besuch sind gratis."], "prices": [15, 40]},
	OPENING_PACK: {"tab": TAB_GENERAL, "name": "Eröffnungspaket", "effects": ["–", "1 gratis", "ab ungewöhnlich"],
		"texts": ["Im Eröffnungsladen ist ein Paket gratis.", "Im Eröffnungsladen sind alle Pakete mindestens ungewöhnlich, eines ist gratis."],
		"prices": [20, 60]},
	REGULARS: {"tab": TAB_GENERAL, "name": "Stammplatz", "effects": ["–", "1 Charm", "2 Charms"],
		"texts": ["Im Eröffnungsladen liegt 1 Charm, den du schon ausgebaut hast.", "Im Eröffnungsladen liegen 2 Charms, die du schon ausgebaut hast."],
		"prices": [40, 150]},
	INSURANCE: {"tab": TAB_GENERAL, "name": "Versicherung", "effects": ["–", "behält 20 %", "behält 35 %", "behält 50 %"],
		"texts": ["Fumble: die angefangene Reihe behält 20 % ihrer Punkte.", "Fumble: die angefangene Reihe behält 35 % ihrer Punkte.",
			"Fumble: die angefangene Reihe behält 50 % ihrer Punkte."], "prices": [40, 100, 220]},
	START_SET: {"tab": TAB_GENERAL, "name": "Startsatz", "effects": ["–", "wählbar"],
		"texts": ["Du wählst vor jedem Lauf deine Startwürfel."], "prices": [90]},
	FREE_THROW: {"tab": TAB_GENERAL, "name": "Freiwurf", "effects": ["–", "1 je Etappe", "2 je Etappe"],
		"texts": ["Einmal je Etappe ist ein Neuwurf ohne Verbesserung kein Fumble: die Hand läuft weiter.",
			"Zweimal je Etappe ist ein Neuwurf ohne Verbesserung kein Fumble: die Hand läuft weiter."], "prices": [100, 400]},
	ENCORE: {"tab": TAB_GENERAL, "name": "Zugabe", "effects": ["–", "+1 Hand"],
		"texts": ["Nach der letzten Hand der Etappe spielst du noch eine, mit einem Block deiner Wahl."], "prices": [500]},
	PROJECTOR: {"tab": TAB_GENERAL, "name": "Projektor", "effects": ["–", "+1", "+2", "+3"],
		"texts": ["Der Lauf beginnt mit 1 Projektor mehr.", "Der Lauf beginnt mit 2 Projektoren mehr.", "Der Lauf beginnt mit 3 Projektoren mehr."],
		"prices": [60, 250, 600]},
	STAMP_VALUE: {"tab": TAB_STAMPS, "name": "Höhere Augen", "effects": ["–", "+1", "+2", "+3"],
		"texts": ["Zahlen-Stempel: +1 Auge je Zelle.", "Zahlen-Stempel: +2 Augen je Zelle.", "Zahlen-Stempel: +3 Augen je Zelle."], "prices": [15, 40, 90]},
	STAMP_CHARGE: {"tab": TAB_STAMPS, "name": "Mehr Ladung", "effects": ["–", "Zahlen ab 2", "alle ab 2"],
		"texts": ["Zahlen-Stempel haben mindestens 2 Ladungen.", "Zahlen- und Material-Stempel haben mindestens 2 Ladungen."], "prices": [40, 120]},
	STAMP_SIZE: {"tab": TAB_STAMPS, "name": "Größere Form", "effects": ["–", "+1 Zelle", "+2 Zellen"],
		"texts": ["Material-Stempel decken 1 Zelle mehr.", "Material-Stempel decken 2 Zellen mehr."], "prices": [40, 110]},
	SECOND_PRESS: {"tab": TAB_STAMPS, "name": "Zweiter Druck", "effects": ["–", "1 Block"],
		"texts": ["Ein Block je Besuch darf zweimal geprägt werden."], "prices": [180]},
	SPECIAL_CHARGE: {"tab": TAB_STAMPS, "name": "Doppelte Sonder", "effects": ["–", "2 Ladungen"],
		"texts": ["Sonder-Stempel haben 2 Ladungen."], "prices": [300]},
}

const COMBO_PREFIX := "combo_"
const ROW_CRIT_PREFIX := "row_crit_"
## Kombination (DiceScoring-Schlüssel) -> [Basispunkte, Mult] je Schritt; Folge wie ComboRows.ORDER (die seltenste zuerst).
const COMBO_STEPS := {
	"six_kind": [24, 4],
	"large_straight": [18, 2], "five_kind": [20, 3],
	"four_kind_and_pair": [16, 2], "double_three_kind": [14, 2],
	"four_kind": [10, 1], "full_house": [11, 1], "three_pairs": [13, 2],
	"small_straight": [9, 1], "three_kind": [7, 1], "two_pair": [6, 1], "two_kind": [5, 1],
}
## Kombinationen je Ebene, die Spitze zuerst (wie ComboRows.LEVELS).
const COMBOS_IN_ROW := [1, 2, 2, 3, 4]
## Je Ebene (Index wie ComboRows, 0 = Spitze): Preise der drei Schritte, der Krit und sein Preis.
const COMBO_PRICES := [[12, 25, 45], [12, 25, 45], [9, 18, 30], [6, 12, 20], [4, 8, 14]]
const ROW_CRITS := [2.5, 2.25, 2.0, 1.75, 1.5]
const ROW_CRIT_PRICES := [240, 200, 160, 120, 80]
const NO_PRICE := -1.0

static func combo(key: String) -> String:
	return COMBO_PREFIX + key

static func row_crit(row: int) -> String:
	return ROW_CRIT_PREFIX + str(row)

## Ebene einer Kombinations-Aufwertung oder eines Ebenen-Krits, sonst -1.
static func row_of(id: String) -> int:
	if id.begins_with(ROW_CRIT_PREFIX):
		return int(id.trim_prefix(ROW_CRIT_PREFIX))
	var at := COMBO_STEPS.keys().find(id.trim_prefix(COMBO_PREFIX)) if id.begins_with(COMBO_PREFIX) else -1
	for row in COMBOS_IN_ROW.size() if at >= 0 else 0:
		at -= COMBOS_IN_ROW[row]
		if at < 0:
			return row
	return -1

## Die Kombinationen einer Ebene.
static func combos_of(row: int) -> Array:
	var from := 0
	for above in row:
		from += COMBOS_IN_ROW[above]
	return COMBO_STEPS.keys().slice(from, from + COMBOS_IN_ROW[row])

static func is_row_crit(id: String) -> bool:
	return id.begins_with(ROW_CRIT_PREFIX) and exists(id)

static func exists(id: String) -> bool:
	return ids().has(id)

static func tab_of(id: String) -> String:
	return String(CATALOG[id]["tab"]) if CATALOG.has(id) else TAB_COMBOS

## Alle ids eines Reiters ("" = alle); die Kombinationen Ebene für Ebene, hinter jeder ihr Krit.
static func ids(tab := "") -> Array[String]:
	var out: Array[String] = []
	for id: String in CATALOG:
		if tab == "" or CATALOG[id]["tab"] == tab:
			out.append(id)
	if tab == "" or tab == TAB_COMBOS:
		for row in COMBOS_IN_ROW.size():
			for key: String in combos_of(row):
				out.append(combo(key))
			out.append(row_crit(row))
	return out

static func prices(id: String) -> Array:
	if CATALOG.has(id):
		return CATALOG[id]["prices"]
	var row := row_of(id)
	if row < 0 or row >= COMBO_PRICES.size():
		return []
	return [ROW_CRIT_PRICES[row]] if id.begins_with(ROW_CRIT_PREFIX) else COMBO_PRICES[row]

static func max_level(id: String) -> int:
	return prices(id).size()

## Preis des Schritts NACH level; NO_PRICE am Ende.
static func price(id: String, level: int) -> float:
	var row := prices(id)
	return float(row[level]) if level >= 0 and level < row.size() else NO_PRICE

## Was fertig sein muß, bevor id zu kaufen ist (der Krit einer Ebene: ihre Kombinationen).
static func needs(id: String) -> Array[String]:
	var out: Array[String] = []
	if is_row_crit(id):
		for key: String in combos_of(row_of(id)):
			out.append(combo(key))
	return out

## Zuschlag einer Kombination nach level Schritten: (Basispunkte, Mult).
static func combo_bonus(key: String, level: int) -> Vector2i:
	var step: Array = COMBO_STEPS.get(key, [0, 0])
	return Vector2i(int(step[0]), int(step[1])) * clampi(level, 0, max_level(combo(key)))

## Krit einer Ebene, 1 = nicht gekauft.
static func row_crit_factor(row: int, level: int) -> float:
	return float(ROW_CRITS[row]) if level > 0 and row >= 0 and row < ROW_CRITS.size() else 1.0
