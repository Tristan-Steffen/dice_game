class_name Stage
extends RefCounted
## EINE Etappe: drei Balken, die Kosten, Punkte und Stand den ganzen Lauf behalten; eine Etappe reicht sie an die nächste
## weiter. Drei Etappen sind ein VIERTEL, die dritte ist seine ZIEL-ETAPPE: bis zu ihrer letzten Hand muß die Mitte genug
## LEVEL dieses Viertels haben. Der Balken selbst zählt nur die Level des Laufs (runs), base zieht die früheren Viertel ab.
## Rein: kennt GameRun nicht; Ziel, Maßstab der Kosten und Arten der Stücke bekommt sie fertig gereicht.

enum Phase { RUNNING, WON, LOST }

const AMOUNT := 0
const CENTER := 1
const RARITY := 2
const BAR_COUNT := 3

const STAGES_PER_GOAL := 3
const QUARTERS := 4
const LAST_STAGE := QUARTERS * STAGES_PER_GOAL
## So viele Level der Mitte verlangt jedes Viertel, und so viele der ganze Lauf. [U]
const LEVELS_PER_GOAL := 10
const RUN_GOAL := 50
## Um so viel verteuert ein Level der Mitte das nächste, je Viertel; im Viertel fest. [U]
const QUARTER_FACTOR: Array[float] = [1.15, 1.2, 1.3, 1.4]

## Kosten je Balken: das Vorige mal Faktor, und der Faktor wächst mit jedem Mal um den Schritt. Gerundet wird nur das
## Ergebnis. Die Mitte folgt statt dessen QUARTER_FACTOR. [U]
const COST_START := 500.0
const COST_FACTOR: Array[float] = [1.2, 1.15, 1.5]
const COST_STEP: Array[float] = [0.05, 0.0, 0.1]
const COST_ROUNDING := 5.0
## Mehr bringt keine Hand in einen Balken: hält die Rechnung endlich und die Zahl der Level einer Riesenhand klein.
const MAX_POINTS := 1.0e150

## Abschnitte der Mitte: nach je so vielen Leveln einer mehr. Die Seiten haben nur den einen.
const START_SECTIONS := 2
const MAX_SECTIONS := 5
const LEVELS_PER_SECTION := 3

## Jede Seltenheit ist so oft wie die vorige mal q = 1 − GAP · DECAY^n (n volle Balken rechts): GAP ist am Anfang der
## Anteil der Gewöhnlichen, DECAY das Tempo. q bleibt unter 1, darum ist keine je häufiger als die vorige.
const ODDS_GAP := 0.8
const ODDS_DECAY := 0.93

## Grund einer Niederlage (lost_reason): keine Hand mehr und das Ziel nicht erreicht.
const LOST_NO_GOAL := "no_goal"

var number: int
var goal_stage: bool
## Level des Viertels, das seine Ziel-Etappe verlangt.
var target: int
## Viertel (1..) und das Level des Laufs, bei dem es begann.
var quarter := 1
var base := 0
## So viel mal teurer sind alle drei Balken (Startkosten).
var cost_scale := 1.0
## Level des Laufs beim Etappenbeginn.
var start_level := 0
var phase: int = Phase.RUNNING
## Je Balken {cost (ungerundet beim Maßstab 1, daraus folgt der nächste), goal (gerundete Kosten des sichtbaren Durchgangs), points, sections, filled, total (volle Abschnitte des Laufs), runs
## (volle Durchgänge, an der Mitte das Level des LAUFS), rules, hands, combos, blocks (Gespieltes DIESER Etappe), kinds, earned}.
## Die letzten beiden füllt nur die Mitte: je Abschnitt {kind, big, count (Grundstücke), bonus (aus der Menge)} und die
## Stücke [{item, extra, home}], die daraus wurden.
var bars: Array[Dictionary] = []
## Je Schritt der letzten Buchung der Balken, wie er an dessen Ende aussah.
var trail: Array[Dictionary] = []
## So oft füllt ein Guß einen Seitenbalken höchstens; GameRun stellt es vor jeder Hand (Reservekanister).
var side_passes := 1
var _lost := ""
var _start_total := 0

## goal: verlangtes Level des Viertels (-1 = die Pflicht), start: Level des Laufs bei dessen Beginn (-1 = aus from).
## scale gilt immer, auch für Balken aus from.
func _init(stage_number := 1, from: Stage = null, goal := -1, scale := 1.0, start := -1) -> void:
	number = maxi(1, stage_number)
	goal_stage = is_goal_stage(number)
	quarter = goal_index(number)
	target = goal if goal >= 0 else LEVELS_PER_GOAL
	cost_scale = scale
	for i in BAR_COUNT:
		var bar := _snapshot(from.bars[i]) if from != null else {"cost": COST_START, "goal": cost_of(i, 0, cost_scale), "points": 0.0,
			"sections": sections_of(i, 0), "filled": 0, "total": 0, "runs": 0, "kinds": [] as Array[Dictionary], "earned": []}
		bar["rules"] = [] as Array[BarRule]
		bar["hands"] = 0
		bar["combos"] = [] as Array[String]
		bar["blocks"] = [] as Array[int]
		bars.append(bar)
	base = start
	if start < 0:
		base = 0 if from == null else (from.base if from.quarter == quarter else from.run_level())
	start_level = run_level()
	_start_total = _total()

static func _snapshot(bar: Dictionary) -> Dictionary:
	var out := bar.duplicate()
	for key: String in ["rules", "combos", "blocks", "kinds", "earned"]:
		if out.has(key):
			out[key] = (out[key] as Array).duplicate()
	return out

## Unabhängige Kopie für Vorschauen; Stücke und Regeln bleiben dieselben Exemplare.
func copy() -> Stage:
	var out := Stage.new(number, null, target, cost_scale, base)
	out.quarter = quarter
	out.start_level = start_level
	out.phase = phase
	out.side_passes = side_passes
	out._lost = _lost
	out._start_total = _start_total
	for i in BAR_COUNT:
		out.bars[i] = _snapshot(bars[i])
	return out

func is_running() -> bool:
	return phase == Phase.RUNNING

# --- Kosten, Abschnitte, Ziele ---------------------------------------------------------

## Ungerundete Kosten je Balken und Durchgang beim Maßstab 1, so weit sie schon gebraucht wurden.
static var _costs: Array = [[COST_START], [COST_START], [COST_START]]

## So viel mal teurer wird Balken i, wenn er nach so vielen vollen das nächste Mal voll ist; an der Mitte zählt nur das Viertel.
static func growth_of(i: int, runs: int, in_quarter := 1) -> float:
	if i == CENTER:
		return QUARTER_FACTOR[clampi(in_quarter, 1, QUARTERS) - 1]
	return COST_FACTOR[i] + COST_STEP[i] * runs

## Kosten des Durchgangs, der auf so viele volle folgt. An der Mitte gilt das nur im ersten Viertel, danach hängt der Preis
## am Weg dorthin (bar["cost"]).
static func cost_of(i: int, runs: int, scale := 1.0) -> float:
	var known: Array = _costs[i]
	while known.size() <= runs:
		known.append(float(known.back()) * growth_of(i, known.size() - 1))
	return rounded(float(known[maxi(0, runs)]) * scale)

static func rounded(cost: float) -> float:
	return roundf(cost / COST_ROUNDING) * COST_ROUNDING

static func sections_of(i: int, runs: int) -> int:
	return mini(START_SECTIONS + runs / LEVELS_PER_SECTION, MAX_SECTIONS) if i == CENTER else 1

## Das Viertel (1..QUARTERS) dieser Etappe.
static func goal_index(stage_number: int) -> int:
	return mini((maxi(1, stage_number) - 1) / STAGES_PER_GOAL + 1, QUARTERS)

static func is_goal_stage(stage_number: int) -> bool:
	return stage_number > 0 and stage_number % STAGES_PER_GOAL == 0

## Volle Abschnitte bei points; der letzte steht genau am Ende des Balkens.
static func sections_at(bar_goal: float, sections: int, points: float) -> int:
	if points >= bar_goal:
		return sections
	var n := 0
	while n < sections - 1 and points >= bar_goal * (n + 1) / sections:
		n += 1
	return n

func _total() -> int:
	var n := 0
	for bar in bars:
		n += int(bar["total"])
	return n

## Volle Abschnitte dieser Etappe an allen Balken; ein voller Seitenbalken zählt als einer.
func sections_filled() -> int:
	return _total() - _start_total

## Level dieses Viertels.
func level() -> int:
	return run_level() - base

## Level des ganzen Laufs.
func run_level() -> int:
	return int(bars[CENTER]["runs"])

func levels_won() -> int:
	return run_level() - start_level

func can_take(i: int) -> bool:
	return is_running() and i >= 0 and i < bars.size()

# --- Chancen und Stücke ------------------------------------------------------------

## Chance eines Stücks auf ungewöhnlich oder besser.
func rise_chance() -> float:
	return rise_at(int(bars[RARITY]["runs"]))

static func rise_at(runs: int) -> float:
	return 1.0 - float(odds_at(runs)[Pack.RARITY_COMMON])

## Das q der Seltenheiten nach so vielen vollen Balken rechts.
static func ratio_at(runs: int) -> float:
	return 1.0 - ODDS_GAP * pow(ODDS_DECAY, runs)

func ratio() -> float:
	return ratio_at(int(bars[RARITY]["runs"]))

## Anteil je Seltenheit für ein Stück, das bei from beginnt; StageRewards.roll_tier würfelt danach.
static func odds_at(runs: int, from: int = Pack.RARITY_COMMON) -> Dictionary:
	return shares(ratio_at(runs), from)

static func shares(q: float, from: int) -> Dictionary:
	var out := {}
	var sum := 0.0
	for tier in Pack.RARITIES:
		out[tier] = pow(q, tier - from) if tier >= from else 0.0
		sum += float(out[tier])
	for tier: int in out:
		out[tier] = float(out[tier]) / sum
	return out

func odds() -> Dictionary:
	return odds_at(int(bars[RARITY]["runs"]))

## Ist das die Mitte einer laufenden Ziel-Etappe?
func at_goal(i: int) -> bool:
	return i == CENTER and goal_stage and is_running()

## Legt die Arten des sichtbaren Durchgangs der Mitte aus.
func set_kinds(kinds: Array[Dictionary]) -> void:
	bars[CENTER]["kinds"] = kinds
	bars[CENTER]["earned"] = []
	for k in int(bars[CENTER]["sections"]):
		(bars[CENTER]["earned"] as Array).append([])

## Was aus Abschnitt k des sichtbaren Durchgangs wurde.
func note_earned(k: int, pieces: Array) -> void:
	bars[CENTER]["earned"][k] = pieces

## Menge: jeder noch nicht verdiente Abschnitt der sichtbaren Mitte bringt ein Stück mehr. Liefert, wie viele.
func _raise_open() -> int:
	var kinds: Array = bars[CENTER]["kinds"]
	var n := 0
	for k in range(int(bars[CENTER]["filled"]), kinds.size()):
		var slot: Dictionary = (kinds[k] as Dictionary).duplicate()
		slot["bonus"] = int(slot.get("bonus", 0)) + 1
		kinds[k] = slot
		n += 1
	return n

# --- Zuteilung ---------------------------------------------------------------------

## Der Beleg einer Zuteilung ohne Buchung; {} = nicht erlaubt. Spätere Durchgänge der Mitte kennt er ohne Arten.
func preview(i: int, points: float) -> Dictionary:
	return copy().assign(i, points)

## Bucht points auf Balken i. facts {combo, block}: was die Hand spielte. lay() -> Array[Dictionary] legt nach jedem
## vollen Durchgang der Mitte die nächsten Arten aus. Der Beleg nennt in target das Ziel, in secures, ob er es erreicht;
## alle Level darin sind solche des LAUFS, base zieht die früheren Viertel ab. price_after: was das nächste Mal voll kostet.
func assign(i: int, points: float, facts := {}, lay := Callable()) -> Dictionary:
	if not can_take(i) or is_nan(points) or points < 0.0:
		return {}
	var bar := bars[i]
	bar["hands"] += 1
	var combo := String(facts.get("combo", ""))
	if combo != "" and not (bar["combos"] as Array).has(combo):
		bar["combos"].append(combo)
	var block := int(facts.get("block", -1))
	if block >= 0 and not (bar["blocks"] as Array).has(block):
		bar["blocks"].append(block)
	return _pour(i, minf(points, MAX_POINTS), lay)

## Punkte, die ein Charm weiterleitet: wie assign, aber keine Hand an diesem Balken.
func pour(i: int, points: float, lay := Callable()) -> Dictionary:
	return _pour(i, minf(points, MAX_POINTS), lay) if can_take(i) else {}

## Füllt Balken i um percent (< 100) der Punkte, die ihm noch fehlen, times mal nacheinander; keine Hand. Abgerundet, damit
## er nie allein dadurch voll wird. Beleg wie von assign, {} = nichts kam dazu.
func fill_missing(i: int, percent: int, times := 1) -> Dictionary:
	if not can_take(i):
		return {}
	var missing := float(bars[i]["goal"]) - float(bars[i]["points"])
	var points := 0.0
	for n in times:
		points += floorf((missing - points) * percent / 100.0)
	return _pour(i, points, Callable()) if points > 0.0 and points < missing else {}

## Die Mitte läuft über, bis die Punkte verbraucht sind; an den Seiten verfällt, was über side_passes volle geht.
## raised: Abschnitte, die JEDER volle Durchgang der Menge hob.
func _pour(i: int, points: float, lay: Callable) -> Dictionary:
	var bar := bars[i]
	var level_before := int(bar["runs"])
	var before := float(bar["points"])
	var rest := points
	var steps: Array[Dictionary] = []
	var fresh := 0
	var pieces := 0
	var raised := 0
	trail = []
	while true:
		var goal := float(bar["goal"])
		var from := float(bar["points"])
		var need := goal - from
		var full := rest >= need
		var to := goal if full else minf(from + rest, goal)
		rest = rest - need if full else 0.0
		var parts := int(bar["sections"])
		var sections: Array[int] = []
		var kinds: Array[Dictionary] = []
		for k in range(int(bar["filled"]), sections_at(goal, parts, to)):
			sections.append(k)
			if k < (bar["kinds"] as Array).size():
				kinds.append(bar["kinds"][k])
			if i == CENTER:
				pieces += pieces_of(kinds.back()) if kinds.size() == sections.size() \
					else (StageRewards.BIG_COUNT if k == parts - 1 else 1)
		bar["points"] = to
		bar["filled"] = int(bar["filled"]) + sections.size()
		bar["total"] += sections.size()
		fresh += sections.size()
		steps.append({"level": int(bar["runs"]), "goal": goal, "parts": parts, "from": from, "to": to,
			"sections": sections, "kinds": kinds, "completed": full})
		trail.append(_snapshot(bar))
		if not full:
			break
		_restart(i)
		if i == AMOUNT:
			raised = _raise_open()
		if i == CENTER and lay.is_valid():
			set_kinds(lay.call())
		if rest <= 0.0 or (i != CENTER and int(bar["runs"]) - level_before >= side_passes):
			break
	var wasted := rest if i != CENTER else 0.0
	return {"bar": i, "points": points, "added": maxf(0.0, points - wasted), "wasted": wasted,
		"before": before, "after": float(steps.back()["to"]), "level_before": level_before, "level_after": int(bar["runs"]),
		"completed": int(bar["runs"]) > level_before,
		"secures": goal_stage and i == CENTER and level_before < base + target and int(bar["runs"]) >= base + target,
		"target": base + target, "base": base, "price_before": float(steps[0]["goal"]), "price_after": float(bar["goal"]),
		"raised": raised, "rise_chance": rise_chance(), "odds": odds(), "sections": fresh, "loot_count": pieces,
		"steps": steps}

## Alle Stücke eines Platzes.
static func pieces_of(slot: Dictionary) -> int:
	return int(slot.get("count", 0)) + int(slot.get("bonus", 0))

func _restart(i: int) -> void:
	var bar := bars[i]
	bar["cost"] = float(bar["cost"]) * growth_of(i, int(bar["runs"]), quarter)
	bar["runs"] += 1
	bar["points"] = 0.0
	bar["filled"] = 0
	bar["goal"] = rounded(float(bar["cost"]) * cost_scale)
	bar["sections"] = sections_of(i, int(bar["runs"]))
	if i == CENTER:
		set_kinds([] as Array[Dictionary])

## Debug: hebt die Mitte um levels, ohne Hand und Stücke; der angefangene Durchgang beginnt von vorn.
func debug_add_levels(levels: int) -> void:
	for n in levels:
		_restart(CENTER)

# --- Regeln (geparkt, BarRule.ENABLED) ------------------------------------------------------------------------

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

## Kann diese Etappe nicht mehr verloren gehen? Freie nie, die Ziel-Etappe ab dem Ziel.
func secured() -> bool:
	return not goal_stage or level() >= target

func can_finish() -> bool:
	return is_running() and secured()

## Beendet die Etappe von Hand.
func finish() -> bool:
	if not can_finish():
		return false
	_win()
	return true

## Regeln gelten nur für ihre Etappe.
func _win() -> void:
	phase = Phase.WON
	for bar in bars:
		bar["rules"] = [] as Array[BarRule]

## Punkte bis zum Ziel (0 = erreicht).
func points_needed() -> float:
	return points_to(base + target)

## Punkte bis zu diesem Level des LAUFS, zum Faktor von in_quarter (0 = dem eigenen).
func points_to(goal_level: int, in_quarter := 0) -> float:
	if run_level() >= goal_level:
		return 0.0
	var need := float(bars[CENTER]["goal"]) - float(bars[CENTER]["points"])
	var cost := float(bars[CENTER]["cost"])
	for n in range(run_level() + 1, goal_level):
		cost *= growth_of(CENTER, n, in_quarter if in_quarter > 0 else quarter)
		need += rounded(cost * cost_scale)
	return need

## Warum die Etappe mit so vielen übrigen Händen verloren ist ("" = sie ist es nicht).
func lost_reason(hands_left: int) -> String:
	if phase == Phase.LOST:
		return _lost
	if phase == Phase.WON or hands_left > 0 or secured():
		return ""
	return LOST_NO_GOAL

## Zieht das Ende: ohne Hände ist die Etappe gewonnen, wenn sie gesichert ist, sonst verloren.
func conclude(hands_left: int) -> String:
	var reason := lost_reason(hands_left)
	if reason != "":
		phase = Phase.LOST
		_lost = reason
	elif is_running() and hands_left <= 0:
		_win()
	return reason
