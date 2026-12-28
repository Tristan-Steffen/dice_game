class_name Stage
extends RefCounted
## EINE Etappe (docs/plan_beute_unter_dem_balken.md): drei endlose Balken, die mit jedem vollen DURCHGANG neu beginnen und
## eine Regel mehr tragen. Das ZIEL zählt die Durchgänge der Mitte. Rein: kennt GameRun nicht; Regeln und Arten der
## Stücke bekommt sie fertig gereicht (StageRewards).

enum Phase { RUNNING, WON, LOST }

const AMOUNT := 0
const CENTER := 1
const RARITY := 2
const BAR_COUNT := 3
## Länge des ersten Durchgangs in Abschnittsgrößen.
const START_UNITS: Array[int] = [2, 3, 2]
## Zahlende Teile je Balken am Beginn; an den Seiten bleibt es der eine.
const START_SECTIONS: Array[int] = [1, 3, 1]
## Länger wird die Mitte nicht; die Seiten wachsen ohne Deckel.
const MAX_SECTIONS := 5
## Der erste Durchgang der Mitte; an ihm mißt sich ein Abschnitt.
const GOAL_SECTIONS := 3
## Doppel-Chance je vollem Balken links. [U]
const AMOUNT_STEP := 0.5
const MAX_BAR_GOAL := 9.0e18

## Grund einer Niederlage (lost_reason): keine Hand mehr und das Ziel nicht erreicht.
const LOST_NO_GOAL := "no_goal"

## Punkte des ersten Durchgangs der Mitte beim Etappenbeginn; ein Abschnitt bleibt so groß, auch wenn Ziele später sinken.
var goal: int
## So oft muß die Mitte voll werden.
var quota: int
var phase: int = Phase.RUNNING
## Je Balken {goal, points, units (Länge in Abschnittsgrößen), sections (zahlende Teile: Mitte = units, Seiten immer 1),
## filled, total (volle Teile aller Durchgänge), runs, rules, next (ausgelegte nächste Regeln), choosing, hands, combos,
## blocks (Gespieltes DIESES Durchgangs), kinds, earned}. Die letzten beiden füllt nur die Mitte: je Abschnitt des
## Durchgangs {kind, big, count} und die Stücke [{item, extra}], die daraus wurden.
var bars: Array[Dictionary] = []
var _lost := ""

func _init(bar_goal: int = 1, center_runs: int = 1, kinds: Array[Dictionary] = []) -> void:
	goal = maxi(1, bar_goal)
	quota = maxi(1, center_runs)
	for i in BAR_COUNT:
		bars.append({"goal": goal_of(START_UNITS[i]), "points": 0.0, "units": START_UNITS[i],
			"sections": START_SECTIONS[i], "filled": 0, "total": 0, "runs": 0,
			"rules": [] as Array[BarRule], "next": [] as Array[BarRule], "choosing": false, "hands": 0,
			"combos": [] as Array[String], "blocks": [] as Array[int], "kinds": [] as Array[Dictionary], "earned": []})
	set_kinds(kinds)

## Unabhängige Kopie für Vorschauen; Stücke und Regeln bleiben dieselben Exemplare.
func copy() -> Stage:
	var out := Stage.new(goal, quota)
	out.phase = phase
	out._lost = _lost
	for i in BAR_COUNT:
		var bar := bars[i].duplicate()
		for key: String in ["rules", "next", "combos", "blocks", "kinds", "earned"]:
			bar[key] = (bar[key] as Array).duplicate()
		out.bars[i] = bar
	return out

func is_running() -> bool:
	return phase == Phase.RUNNING

func section_size() -> float:
	return float(goal) / GOAL_SECTIONS

## Ziel eines Durchgangs, der so viele Abschnittsgrößen lang ist.
func goal_of(units: int) -> int:
	if units == GOAL_SECTIONS:
		return goal
	return maxi(1, int(minf(roundf(section_size() * units), MAX_BAR_GOAL)))

## Länge von Balken i nach n weiteren vollen Durchgängen.
func units_after(i: int, n: int) -> int:
	var units := int(bars[i]["units"]) + n
	return mini(units, MAX_SECTIONS) if i == CENTER else units

## Volle Teile bei points; der letzte steht genau am Ziel.
static func sections_at(bar_goal: int, sections: int, points: float) -> int:
	if points >= float(bar_goal):
		return sections
	var n := 0
	while n < sections - 1 and points >= float(bar_goal) * (n + 1) / sections:
		n += 1
	return n

## Volle Abschnitte der Etappe an allen Balken; ein voller Seitenbalken zählt als einer.
func sections_filled() -> int:
	var n := 0
	for bar in bars:
		n += int(bar["total"])
	return n

## Volle Durchgänge der Etappe an allen Balken.
func runs_done() -> int:
	var n := 0
	for bar in bars:
		n += int(bar["runs"])
	return n

func can_take(i: int) -> bool:
	return is_running() and rule_choice() < 0 and i >= 0 and i < bars.size()

## Der Balken, dessen neue Regel der Spieler noch wählen muß (-1 = keiner).
func rule_choice() -> int:
	if is_running():
		for i in bars.size():
			if bars[i]["choosing"]:
				return i
	return -1

# --- Chancen und Stücke ------------------------------------------------------------

## Doppel-Chance je Stück; über 1 ist das zweite sicher und der Rest die Chance auf ein drittes.
func amount_chance() -> float:
	return AMOUNT_STEP * int(bars[AMOUNT]["total"])

## Aufstiegschance je Stück.
func rise_chance() -> float:
	return rise_at(int(bars[RARITY]["total"]))

## p nach so vielen vollen Balken rechts. [U]
static func rise_at(runs: int) -> float:
	return float(2 * runs + 1) / float(2 * runs + 9)

## Anteil je Seltenheit für ein Stück, das gewöhnlich beginnt: dieselbe Treppe, die StageRewards.roll_tier würfelt.
static func odds_at(runs: int) -> Dictionary:
	var p := rise_at(runs)
	var out := {}
	var rest := 1.0
	for tier in Pack.RARITIES:
		out[tier] = rest if tier == Pack.RARITY_LEGENDARY else rest * (1.0 - p)
		rest *= p
	return out

func odds() -> Dictionary:
	return odds_at(int(bars[RARITY]["total"]))

## Trägt dieser Balken eine Regel?
func under_rule(i: int) -> bool:
	return i >= 0 and i < bars.size() and not (bars[i]["rules"] as Array).is_empty()

## Legt die Arten des laufenden Durchgangs der Mitte aus.
func set_kinds(kinds: Array[Dictionary]) -> void:
	bars[CENTER]["kinds"] = kinds
	bars[CENTER]["earned"] = []
	for k in int(bars[CENTER]["sections"]):
		(bars[CENTER]["earned"] as Array).append([])

## Was aus Abschnitt k des laufenden Durchgangs wurde.
func note_earned(k: int, pieces: Array) -> void:
	bars[CENTER]["earned"][k] = pieces

# --- Zuteilung ---------------------------------------------------------------------

## Der Beleg einer Zuteilung ohne Buchung; {} = nicht erlaubt. {bar, points, before, after, added, wasted, sections
## (frisch volle, 0-basiert), completed (der Durchgang ist voll), secures (er erreicht das Ziel), kinds (je Eintrag von
## sections der Platz {kind, big, count}; nur Mitte), amount_chance, rise_chance, odds (Stand NACH dieser Hand)}.
func preview(i: int, points: float) -> Dictionary:
	if not can_take(i) or is_nan(points) or points < 0.0:
		return {}
	return _receipt(i, points)

## Bucht points auf Balken i; derselbe Beleg wie preview. facts {combo, block}: was die Hand spielte.
func assign(i: int, points: float, facts := {}) -> Dictionary:
	var receipt := preview(i, points)
	if receipt.is_empty():
		return {}
	var bar := bars[i]
	bar["hands"] += 1
	var combo := String(facts.get("combo", ""))
	if combo != "" and not (bar["combos"] as Array).has(combo):
		bar["combos"].append(combo)
	var block := int(facts.get("block", -1))
	if block >= 0 and not (bar["blocks"] as Array).has(block):
		bar["blocks"].append(block)
	_apply(receipt)
	return receipt

## Ein Durchgang ist die Grenze: was darüber hinausgeht, verfällt.
func _receipt(i: int, points: float) -> Dictionary:
	var bar := bars[i]
	var before := float(bar["points"])
	var after := minf(before + points, float(bar["goal"]))
	var added := maxf(0.0, after - before)
	var completed := after >= float(bar["goal"])
	var sections: Array[int] = []
	var kinds: Array[Dictionary] = []
	for k in range(int(bar["filled"]), sections_at(int(bar["goal"]), int(bar["sections"]), after)):
		sections.append(k)
		if k < (bar["kinds"] as Array).size():
			kinds.append(bar["kinds"][k])
	var amount := int(bars[AMOUNT]["total"]) + (sections.size() if i == AMOUNT else 0)
	var rarity := int(bars[RARITY]["total"]) + (sections.size() if i == RARITY else 0)
	return {"bar": i, "points": points, "before": before, "after": after, "added": added, "wasted": points - added,
		"sections": sections, "completed": completed,
		"secures": i == CENTER and completed and int(bar["runs"]) + 1 == quota, "kinds": kinds,
		"amount_chance": AMOUNT_STEP * amount, "rise_chance": rise_at(rarity), "odds": odds_at(rarity)}

func _apply(receipt: Dictionary) -> void:
	var i := int(receipt["bar"])
	var bar := bars[i]
	bar["points"] = receipt["after"]
	bar["filled"] = maxi(int(bar["filled"]), sections_at(int(bar["goal"]), int(bar["sections"]), float(receipt["after"])))
	bar["total"] += (receipt["sections"] as Array).size()
	if receipt["completed"]:
		_restart(i)

## Der volle Balken beginnt neu, eine Abschnittsgröße länger (die Mitte bis MAX_SECTIONS); der Spieler wählt seine neue Regel. Liegt nur eine aus, gilt
## sie sofort.
func _restart(i: int) -> void:
	var bar := bars[i]
	bar["runs"] += 1
	bar["points"] = 0.0
	bar["filled"] = 0
	bar["hands"] = 0
	bar["combos"] = [] as Array[String]
	bar["blocks"] = [] as Array[int]
	bar["units"] = units_after(i, 1)
	bar["goal"] = goal_of(int(bar["units"]))
	if i == CENTER:
		bar["sections"] = bar["units"]
		set_kinds([] as Array[Dictionary])
	if (bar["next"] as Array).size() > 1:
		bar["choosing"] = true
	elif not (bar["next"] as Array).is_empty():
		_take_rule(i, 0)

## Die gewählte neue Regel; null = nichts zu wählen. Die nächsten legt deal_rules aus.
func choose_rule(i: int, k: int) -> BarRule:
	if not is_running() or i < 0 or i >= bars.size() or not bars[i]["choosing"]:
		return null
	if k < 0 or k >= (bars[i]["next"] as Array).size():
		return null
	bars[i]["choosing"] = false
	return _take_rule(i, k)

## Dieselbe Regel in schärferer Stufe ersetzt die alte an ihrem Platz.
func _take_rule(i: int, k: int) -> BarRule:
	var rule: BarRule = bars[i]["next"][k]
	var rules: Array = bars[i]["rules"]
	var at := -1
	for n in rules.size():
		if (rules[n] as BarRule).id == rule.id:
			at = n
	if at >= 0:
		rules[at] = rule
	else:
		rules.append(rule)
	bars[i]["next"] = [] as Array[BarRule]
	return rule

## Legt die Regeln aus, die auf den laufenden Durchgang folgen.
func deal_rules(i: int, options: Array[BarRule]) -> void:
	bars[i]["next"] = options.duplicate()

## Senkt die Ziele aller Balken um den Faktor. Was dadurch voll wird, kommt als Beleg wie von assign zurück,
## ohne Hand; auch hier endet jeder Balken an seinem Durchgang.
func ease_goals(factor: float) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if not is_running():
		return out
	for i in bars.size():
		bars[i]["goal"] = maxi(1, roundi(int(bars[i]["goal"]) * factor))
		var receipt := _receipt(i, 0.0)
		if receipt["completed"] or not (receipt["sections"] as Array).is_empty():
			_apply(receipt)
			out.append(receipt)
	return out

# --- Regeln ------------------------------------------------------------------------

func rule_of(i: int, rule_id: String) -> BarRule:
	for rule: BarRule in bars[i]["rules"]:
		if rule.id == rule_id:
			return rule
	return null

## Die Bedingungen, die diese Hand an Balken i bricht: dann ist sie dort 0 wert. facts {dice (gewählte Würfel),
## rerolls, block, first_use}. Augen und Kombinationen urteilen über score_ctx.
func broken(i: int, facts: Dictionary) -> Array[BarRule]:
	var out: Array[BarRule] = []
	for rule: BarRule in bars[i]["rules"]:
		if _breaks(rule, bars[i], facts):
			out.append(rule)
	return out

static func _breaks(rule: BarRule, bar: Dictionary, facts: Dictionary) -> bool:
	match rule.id:
		BarRule.NARROW:
			return int(facts.get("dice", 0)) > rule.value()
		BarRule.FULL_COUNT:
			return int(facts.get("dice", 0)) < rule.value()
		BarRule.SWIFT:
			return int(facts.get("rerolls", 0)) > rule.value()
		BarRule.DARING:
			return int(facts.get("rerolls", 0)) < rule.value()
		BarRule.FRESH:
			return not bool(facts.get("first_use", true))
		BarRule.ROTATION:
			return (bar["blocks"] as Array).has(int(facts.get("block", -1)))
	return false

## Die Wertungs-Schlüssel der Regeln von Balken i. usual_combos: die Kombinationen des Laufs, meistgespielte zuerst.
func score_ctx(i: int, usual_combos: Array[String] = []) -> Dictionary:
	return ctx_of(bars[i]["rules"], usual_combos, bars[i]["combos"])

static func ctx_of(rules: Array, usual_combos: Array[String] = [], played: Array = []) -> Dictionary:
	var out := {}
	var throttled: Array[String] = []
	for rule: BarRule in rules:
		match rule.id:
			BarRule.FLAT:
				out[DiceScoring.CTX_PIPS_MAX] = rule.value()
			BarRule.STEEP:
				out[DiceScoring.CTX_PIPS_MIN] = rule.value()
			BarRule.TILTED_FLOOR:
				out[DiceScoring.CTX_PARITY] = DiceScoring.PARITY_ODD
			BarRule.BALANCED_SCALES:
				out[DiceScoring.CTX_PARITY] = DiceScoring.PARITY_EVEN
			BarRule.REGULAR:
				throttled.append_array(usual_combos.slice(0, rule.value()))
			BarRule.ALL_ROUNDER:
				throttled.append_array(played)
			BarRule.STANDARD_PROTOCOL:
				if not played.is_empty():
					for key: String in DiceScoring.HAND_PRIORITY:
						if not played.has(key):
							throttled.append(key)
	if not throttled.is_empty():
		out[DiceScoring.CTX_THROTTLED] = throttled
	return out

# --- Aussicht und Ende ---------------------------------------------------------------

## Durchgänge der Mitte, die auf das Ziel zählen.
func quota_done() -> int:
	return mini(int(bars[CENTER]["runs"]), quota)

## Ziel erreicht: die Etappe ist sicher, alles danach ist Zugabe.
func secured() -> bool:
	return quota_done() >= quota

func can_finish() -> bool:
	return is_running() and secured()

## Beendet die gesicherte Etappe von Hand, auch während eine Regel zur Wahl steht.
func finish() -> bool:
	if not can_finish():
		return false
	phase = Phase.WON
	return true

## So viele Hände braucht der Sieg mindestens noch: keine reicht über einen Durchgang hinaus.
func min_hands_to_win() -> int:
	return quota - quota_done() if is_running() else 0

## Punkte bis zum Ziel (0 = gesichert).
func points_needed() -> float:
	if secured():
		return 0.0
	var bar := bars[CENTER]
	var need := maxf(0.0, float(bar["goal"]) - float(bar["points"]))
	for n in range(1, quota - int(bar["runs"])):
		need += float(goal_of(units_after(CENTER, n)))
	return need

func needed_per_hand(hands_left: int) -> float:
	return points_needed() / float(maxi(1, hands_left))

## Warum die Etappe mit so vielen übrigen Händen verloren ist ("" = sie ist es nicht).
func lost_reason(hands_left: int) -> String:
	if phase == Phase.LOST:
		return _lost
	if phase == Phase.WON or hands_left > 0 or secured():
		return ""
	return LOST_NO_GOAL

## Zieht das Ende: ohne Hände ist die Etappe gewonnen, wenn das Ziel steht, sonst verloren.
func conclude(hands_left: int) -> String:
	var reason := lost_reason(hands_left)
	if reason != "":
		phase = Phase.LOST
		_lost = reason
	elif is_running() and hands_left <= 0:
		phase = Phase.WON
	return reason
