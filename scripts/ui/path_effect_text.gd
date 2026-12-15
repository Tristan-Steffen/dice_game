class_name PathEffectText
extends RefCounted
## Schaltungen und Mali der Leiterbahn in Klartext für ihr Info-Feld: der WERT groß, dazu in
## Worten, was er trifft, und eine RECHNUNG mit den Zahlen des Laufs (GameRun.path_calc).

const COMBO_WORDS := "auf jede Hand „%s“"

## {value, words} je fester Schaltung; die Zahlen kommen aus Circuit.
static func circuit(circuit_id: String) -> Dictionary:
	var param := Circuit.param_of(circuit_id)
	match Circuit.family_of(circuit_id):
		Circuit.COMBO_MULT:
			return _entry("+%d Mult" % Circuit.combo_mult_amount(param), COMBO_WORDS % Circuit.COMBO_LABELS[param])
		Circuit.COMBO_BASE:
			return _entry("+%d Basis" % Circuit.combo_base_amount(param), COMBO_WORDS % Circuit.COMBO_LABELS[param])
		Circuit.WAGE:
			return _entry("+$%d" % Circuit.wage_money(param),
				"für jede genommene Hand" if param == Circuit.WAGE_HAND else "für jeden Fumble")
	match circuit_id:
		Circuit.SECOND_PRESS:
			return _entry("+1", "Prägung je Runde an der Prägebank")
		Circuit.ASH_PAYS:
			return _entry("+$%d" % Circuit.ASH_MONEY, "für jeden ausgebrannten Stempel")
		Circuit.BLOCK_TWICE:
			return _entry("×2", "Block 1 spielt zweimal, dafür ruht Block 5")
		Circuit.FREE_RESTOCK:
			return _entry("Gratis", "der erste Nachschub bei jedem Ladenbesuch")
		Circuit.FREE_REROLL:
			return _entry("Gratis", "ein Neuwurf im Schwarzmarkt je Runde")
		Circuit.OVERSHOOT:
			return _entry("+%d Energie" % Circuit.OVERSHOOT_ENERGY,
				"je Überladungs-Stufe, dafür Blind +%d %%" % roundi(Circuit.OVERSHOOT_BLIND * 100.0))
		Circuit.BET_BONUS:
			return _entry("+%d %%" % roundi((Circuit.BET_BONUS_FACTOR - 1.0) * 100.0), "Gewinn aus jeder Nebenwette")
		Circuit.OVERLOAD:
			return _entry("+%d Ladung" % Circuit.OVERLOAD_CHARGES,
				"je entladenem Stempel, kostet dafür %d Energie mehr" % Circuit.OVERLOAD_ENERGY)
		Circuit.INTEREST:
			return _entry("+$1", "am Rundenende für je $%d, die du hast" % Circuit.INTEREST_PER)
		Circuit.LEFTOVER:
			return _entry("+$%d" % Circuit.LEFTOVER_MONEY, "mehr für jeden übrigen Würfel am Rundenende")
		Circuit.PAYOUT_BONUS:
			return _entry("+%d %%" % roundi((Circuit.PAYOUT_BONUS_FACTOR - 1.0) * 100.0),
				"auf die Auszahlung am Rundenende")
		Circuit.FENCE:
			return _entry("−%d Energie" % Circuit.FENCE_CUT, "auf jede Ware im Schwarzmarkt, nie unter 1")
		Circuit.MODULE_DISCOUNT:
			return _entry("−%d %%" % roundi((1.0 - Circuit.MODULE_DISCOUNT_FACTOR) * 100.0), "auf Modul-Pakete im Laden")
	return {}

## {value, words} je Malus der Leiterbahn ({} = unbekannt).
static func malus(clause_id: String) -> Dictionary:
	if GameRun.BLIND_RAISE.has(clause_id):
		return _entry("+%d %%" % roundi(float(GameRun.BLIND_RAISE[clause_id]) * 100.0), "auf den Blind: du brauchst mehr Punkte")
	match clause_id:
		DealClause.EMPTY_SHELVES:
			return _entry("−%d Pakete" % GameRun.EMPTY_SHELVES_SEATS.size(), "im Laden nach der Runde")
		DealClause.SHELF_WARMER:
			return _entry("Einfach", "Der Laden führt nur gewöhnliche Charms")
		DealClause.SOULLESS:
			return _entry("Keine", "Seelen-Pakete im Laden")
		DealClause.FLIP_SURCHARGE:
			return _entry("×2", "Preis für Nachschub im Laden")
		DealClause.BETTING_TAX:
			return _entry("×2", "Du zahlst alle gesetzten Wett-Einsätze noch einmal")
		DealClause.EMPTIES:
			return _entry("$0", "für übrige Würfel am Rundenende")
		DealClause.DEDUCTION:
			return _entry("−25 %", "von der Auszahlung am Rundenende")
		DealClause.HALF_PAYOUT:
			return _entry("−50 %", "von der Auszahlung am Rundenende")
		DealClause.SERVICE_FEE:
			return _entry("−$%d" % GameRun.SERVICE_FEE_MONEY, "für jede genommene Hand")
		DealClause.RIP_OFF:
			return _entry("−$%d" % GameRun.RIP_OFF_PER_DIE, "für jeden gewerteten Würfel")
		DealClause.INFLATION:
			return _entry("+%d %%" % roundi((GameRun.SHOP_INFLATION_FACTOR - 1.0) * 100.0), "auf alle Preise im Laden")
		DealClause.BAD_STREAK:
			return _entry("+%d %%" % roundi(GameRun.BAD_STREAK_RAISE * 100.0), "auf den Blind nach jedem Fumble")
		DealClause.STAGE_CAP:
			return _entry("Max. %d" % GameRun.STAGE_CAP_LIMIT, "Überladungs-Stufen zählen, mehr nicht")
		DealClause.MAINS_HUM:
			return _entry("×%d" % roundi(GameRun.MAINS_HUM_SCALE), "Punkte je weiterer Überladungs-Stufe statt ×2")
		DealClause.FUSE_FAILURE:
			return _entry("×%d" % roundi(GameRun.FUSE_FAILURE_SCALE), "Punkte je weiterer Überladungs-Stufe statt ×2")
		DealClause.DISCHARGE:
			return _entry("−%d Energie" % GameRun.DISCHARGE_ENERGY, "gehen mit der Unterschrift verloren")
		DealClause.HEAT_WARNING:
			return _entry("Aus", "Die Kombination mit den meisten Modulen zählt nicht")
		DealClause.BLACKOUT:
			return _entry("$0", "Diese Runde bringt gar kein Geld ein")
		DealClause.HEAT_BUILDUP:
			return _entry("−1 Modul", "bei jedem Fumble, der Zufall wählt")
		DealClause.SLOW_START:
			return _entry("−50 %", "Punkte für die erste Hand")
		DealClause.WORKSHOP_BAN:
			return _entry("Gesperrt", "Die Prägebank prägt nicht")
		DealClause.PROJECTOR_FAILURE:
			return _entry("−1 Charm", "fällt aus, der Zufall wählt welcher")
		DealClause.SHORT_TIME:
			return _entry("−1 Hand", "Der letzte Block spielt nicht mit")
		DealClause.SEIZURE:
			return _entry("−50 %", "deines Geldes mit der Unterschrift")
		DealClause.FORCED_AUCTION:
			return _entry("−1 Charm", "Dein teuerster Charm wird verkauft")
		DealClause.SHOP_CLOSED:
			return _entry("Kein Laden", "Das Regal bleibt nach der Runde leer")
		DealClause.SCRAP_PRESS:
			return _entry("−1 Modul", "wird zerstört, der Zufall wählt")
	return {}

## Die Zahlen des Laufs zum Bonus ("" = es gibt keine ehrliche Zahl).
static func circuit_calc(calc: Dictionary) -> String:
	if not calc.has("combo"):
		return ""
	var c: Array = calc["combo"]
	return "%s × %s → %s × %s" % [BigNumber.short(c[0]), BigNumber.short(c[1]), BigNumber.short(c[2]), BigNumber.short(c[3])]

static func malus_calc(calc: Dictionary) -> String:
	if calc.has("blind"):
		return "Blind %s → %s" % [BigNumber.short(calc["blind"][0]), BigNumber.short(calc["blind"][1])]
	if calc.has("stage"):
		return "Stufe 2 ab %s statt %s" % [BigNumber.short(calc["stage"][1]), BigNumber.short(calc["stage"][0])]
	if calc.has("money"):
		return "$%s → $%s" % [BigNumber.short(calc["money"][0]), BigNumber.short(calc["money"][1])]
	if calc.has("energy"):
		return "Energie %d → %d" % [calc["energy"][0], calc["energy"][1]]
	if calc.has("charm"):
		return "Trifft: %s" % calc["charm"]
	return ""

static func _entry(value: String, words: String) -> Dictionary:
	return {"value": value, "words": words}
