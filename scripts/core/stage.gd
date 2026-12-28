class_name Stage
extends RefCounted
## EINE Etappe (docs/plan_etappe_drei_balken.md): drei Punktebalken zu je drei Abschnitten, je Balken
## ein Boss. Rein: kennt GameRun nicht, Löhne sind undurchsichtige Dictionaries, gebucht wird dort.

enum Phase { BARS, FIGHT, WON, LOST }

const BAR_COUNT := 3
const SECTIONS := 3
## Hohe Erwartungen: Ziel des Bosses in Vielfachen seines Balkens.
const HIGH_GOAL_FACTOR := 2

## Boss-Zustände: sein Balken ist noch offen, er wartet auf den Ruf, er kämpft, er ist geschlagen,
## er ist entkommen (All in verfehlt oder die Etappe endete, ehe er fiel).
const BOSS_DORMANT := "dormant"
const BOSS_WAITING := "waiting"
const BOSS_STANDING := "standing"
const BOSS_BEATEN := "beaten"
const BOSS_ESCAPED := "escaped"

## Gründe einer Niederlage (lost_reason).
const LOST_NO_BAR := "no_bar"    # keine Hand mehr und kein Balken voll
const LOST_NO_BOSS := "no_boss"  # keine Hand mehr und kein Boss besiegt
const LOST_ALL_IN := "all_in"    # der letzte Boss entkam mit All in, besiegt ist keiner

## Ziel jedes Balkens beim Etappenbeginn; daran mißt sich der Gem-Wert, auch wenn Ziele später sinken.
var goal: int
var phase: int = Phase.BARS
## Je Balken {goal, points, filled (gezahlte Abschnitte), rewards: [je Abschnitt],
## boss: {clause, goal, points, hands, combos: [], state, reward}}.
var bars: Array[Dictionary] = []
var _lost := ""

## section_rewards: je Balken drei Löhne; bosses: je Balken {clause, reward}. Fehlendes bleibt leer.
func _init(bar_goal: int = 1, section_rewards: Array = [], bosses: Array = []) -> void:
	goal = maxi(1, bar_goal)
	for i in BAR_COUNT:
		var spec: Dictionary = bosses[i] if i < bosses.size() else {}
		var clause := String(spec.get("clause", ""))
		var rewards: Array = section_rewards[i].duplicate() if i < section_rewards.size() else []
		while rewards.size() < SECTIONS:
			rewards.append({})
		bars.append({"goal": goal, "points": 0.0, "filled": 0, "rewards": rewards,
			"boss": {"clause": clause, "goal": boss_goal(goal, clause), "points": 0.0, "hands": 0,
				"combos": [], "state": BOSS_DORMANT, "reward": spec.get("reward", {})}})

static func boss_goal(bar_goal: int, clause: String) -> int:
	return bar_goal * (HIGH_GOAL_FACTOR if clause == DealClause.HIGH_EXPECTATIONS else 1)

## Unabhängige Kopie für Vorschauen; die Lohn-Stücke bleiben dieselben.
func copy() -> Stage:
	var out := Stage.new(goal)
	out.phase = phase
	out.bars = bars.duplicate(true)
	out._lost = _lost
	return out

func is_running() -> bool:
	return phase == Phase.BARS or phase == Phase.FIGHT

func section_size() -> float:
	return float(goal) / SECTIONS

## Volle Abschnitte bei points; der letzte steht genau am Ziel.
static func sections_at(bar_goal: int, points: float) -> int:
	var n := 0
	while n < SECTIONS and points >= float(bar_goal) * (n + 1) / SECTIONS:
		n += 1
	return n

func sections_filled() -> int:
	var n := 0
	for bar in bars:
		n += int(bar["filled"])
	return n

func full_bars() -> int:
	var n := 0
	for bar in bars:
		n += int(int(bar["filled"]) >= SECTIONS)
	return n

func bosses_in(state: String) -> Array[int]:
	var out: Array[int] = []
	for i in bars.size():
		if bars[i]["boss"]["state"] == state:
			out.append(i)
	return out

## Wer die nächste Hand bekommen darf: offene Balken bzw. stehende Bosse.
func targets() -> Array[int]:
	var out: Array[int] = []
	for i in bars.size():
		if can_take(i):
			out.append(i)
	return out

func can_take(i: int) -> bool:
	if i < 0 or i >= bars.size():
		return false
	match phase:
		Phase.BARS:
			return bars[i]["boss"]["state"] == BOSS_DORMANT
		Phase.FIGHT:
			return bars[i]["boss"]["state"] == BOSS_STANDING
	return false

# --- Zuteilung ---------------------------------------------------------------------

## Der Beleg einer Zuteilung ohne Buchung; {} = i darf nichts bekommen. {bar, fight, points, before, after,
## added, wasted, sections (frisch volle, 0-basiert), rewards (deren Löhne), full (der Boss wartet jetzt),
## beaten, failed (All in: er entkommt), won (kein Boss steht mehr, mindestens einer fiel)}.
func preview(i: int, points: float) -> Dictionary:
	if not can_take(i) or is_nan(points) or points < 0.0:
		return {}
	return _receipt(i, points, true)

## Bucht points auf Balken bzw. Boss i; derselbe Beleg wie preview. combo zählt nur beim Boss.
func assign(i: int, points: float, combo := "") -> Dictionary:
	var receipt := preview(i, points)
	if receipt.is_empty():
		return {}
	if phase == Phase.FIGHT:
		var boss: Dictionary = bars[i]["boss"]
		boss["hands"] += 1
		if combo != "" and not boss["combos"].has(combo):
			boss["combos"].append(combo)
	_apply(receipt)
	return receipt

func _receipt(i: int, points: float, is_hand: bool) -> Dictionary:
	var fight := phase == Phase.FIGHT
	var bar := bars[i]
	var target: Dictionary = bar["boss"] if fight else bar
	var before := float(target["points"])
	var after := minf(before + points, float(target["goal"]))
	var added := maxf(0.0, after - before)
	var full := after >= float(target["goal"])
	var sections: Array[int] = []
	var rewards: Array[Dictionary] = []
	if not fight:
		for k in range(int(bar["filled"]), sections_at(int(bar["goal"]), after)):
			sections.append(k)
			rewards.append(bar["rewards"][k])
	var failed: bool = fight and is_hand and not full and target["clause"] == DealClause.ALL_IN
	return {"bar": i, "fight": fight, "points": points, "before": before, "after": after, "added": added,
		"wasted": points - added, "sections": sections, "rewards": rewards, "full": full and not fight,
		"beaten": full and fight,
		"failed": failed, "won": fight and (full or failed) and bosses_in(BOSS_STANDING).size() == 1
			and (full or any_beaten())}

func _apply(receipt: Dictionary) -> void:
	var bar := bars[int(receipt["bar"])]
	var boss: Dictionary = bar["boss"]
	if not receipt["fight"]:
		bar["points"] = receipt["after"]
		bar["filled"] += (receipt["sections"] as Array).size()
		if receipt["full"]:
			boss["state"] = BOSS_WAITING
		return
	boss["points"] = receipt["after"]
	if receipt["beaten"]:
		boss["state"] = BOSS_BEATEN
	elif receipt["failed"]:
		boss["state"] = BOSS_ESCAPED
	if bosses_in(BOSS_STANDING).is_empty():
		if any_beaten():
			phase = Phase.WON
		else:
			_lose(LOST_ALL_IN)

## Senkt alle offenen Ziele (Balken und ungeschlagene Bosse) um den Faktor. Was dadurch voll wird,
## kommt als Beleg wie von assign zurück, ohne Hand.
func ease_goals(factor: float) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if not is_running():
		return out
	for bar in bars:
		if bar["boss"]["state"] == BOSS_DORMANT:
			bar["goal"] = maxi(1, roundi(int(bar["goal"]) * factor))
		if not bar["boss"]["state"] in [BOSS_BEATEN, BOSS_ESCAPED]:
			bar["boss"]["goal"] = maxi(1, roundi(int(bar["boss"]["goal"]) * factor))
	for i in targets():
		var receipt := _receipt(i, 0.0, false)
		if not (receipt["sections"] as Array).is_empty() or receipt["beaten"]:
			_apply(receipt)
			out.append(receipt)
	return out

# --- Der Ruf und der Kampf -----------------------------------------------------------

func can_call() -> bool:
	return phase == Phase.BARS and not bosses_in(BOSS_WAITING).is_empty()

## Ruft ALLE wartenden Bosse; endgültig.
func call_bosses() -> bool:
	if not can_call():
		return false
	for i in bosses_in(BOSS_WAITING):
		bars[i]["boss"]["state"] = BOSS_STANDING
	phase = Phase.FIGHT
	return true

## Steht gerade ein Boss mit dieser Kondition?
func clause_stands(clause_id: String) -> bool:
	if phase != Phase.FIGHT:
		return false
	for i in bosses_in(BOSS_STANDING):
		if bars[i]["boss"]["clause"] == clause_id:
			return true
	return false

## Kombinationen, die an Boss i nicht mehr werten (aus den Händen, die ER schon bekam).
func throttled_combos(i: int) -> Array[String]:
	var out: Array[String] = []
	var boss: Dictionary = bars[i]["boss"]
	var used: Array = boss["combos"]
	match String(boss["clause"]):
		DealClause.ALL_ROUNDER:
			out.assign(used)
		DealClause.STANDARD_PROTOCOL:
			if not used.is_empty():
				for key: String in DiceScoring.HAND_PRIORITY:
					if not used.has(key):
						out.append(key)
	return out

## Paritäts-Filter an Boss i (DiceScoring.PARITY_*).
func parity(i: int) -> int:
	match String(bars[i]["boss"]["clause"]):
		DealClause.TILTED_FLOOR:
			return DiceScoring.PARITY_ODD
		DealClause.BALANCED_SCALES:
			return DiceScoring.PARITY_EVEN
	return DiceScoring.PARITY_ANY

# --- Aussicht und Niederlage -----------------------------------------------------------

## EIN besiegter Boss gewinnt die Etappe, jeder weitere bringt nur mehr Lohn.
func any_beaten() -> bool:
	return not bosses_in(BOSS_BEATEN).is_empty()

## Der Boss, der am leichtesten fällt (All in zuletzt, er nimmt nur eine Hand); -1 = keiner wartet oder steht.
func _easiest() -> int:
	var best := -1
	var least := INF
	for i in bosses_in(BOSS_STANDING if phase == Phase.FIGHT else BOSS_WAITING):
		var gap := _gap(i) + (1.0e15 if bars[i]["boss"]["clause"] == DealClause.ALL_IN else 0.0)
		if gap < least:
			least = gap
			best = i
	return best

func _gap(i: int) -> float:
	return maxf(0.0, float(bars[i]["boss"]["goal"]) - float(bars[i]["boss"]["points"]))

## Punkte bis zum nächsten besiegten Boss (0 = keiner wartet oder steht).
func points_needed() -> float:
	var i := _easiest()
	return _gap(i) if i >= 0 else 0.0

## Dasselbe je Hand; bei All in muß es eine einzige bringen.
func needed_per_hand(hands_left: int) -> float:
	var i := _easiest()
	if i < 0:
		return 0.0
	return _gap(i) / (1.0 if bars[i]["boss"]["clause"] == DealClause.ALL_IN else float(maxi(1, hands_left)))

## Warum die Etappe mit so vielen übrigen Händen verloren ist ("" = sie ist es nicht).
func lost_reason(hands_left: int) -> String:
	match phase:
		Phase.LOST:
			return _lost
		Phase.WON:
			return ""
	if hands_left > 0 or any_beaten():
		return ""
	return LOST_NO_BAR if full_bars() == 0 else LOST_NO_BOSS

## Zieht das Ende: ohne Hände ist die Etappe gewonnen, wenn ein Boss fiel, sonst verloren. Wer beim Sieg
## noch steht, entkommt. Liefert den Grund einer Niederlage.
func conclude(hands_left: int) -> String:
	var reason := lost_reason(hands_left)
	if reason != "":
		_lose(reason)
	elif phase == Phase.FIGHT and hands_left <= 0:
		phase = Phase.WON
	if phase == Phase.WON:
		for i in bosses_in(BOSS_STANDING):
			bars[i]["boss"]["state"] = BOSS_ESCAPED
	return reason

func _lose(reason: String) -> void:
	phase = Phase.LOST
	_lost = reason
