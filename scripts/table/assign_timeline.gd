class_name AssignTimeline
extends RefCounted
## Rein: der Ablauf einer Zuteilung als Zeitplan aus ihren Belegen. Jeder Schritt füllt seinen Balken, dann rutschen seine
## Waren zur Grube und enthüllen sich dort. Der erste läuft ruhig, die nächsten schneller und ineinander; wie viele Level
## eine Hand auch füllt, länger als MAX_TIME dauert es nicht.

const FILL := "fill"
const BOSS := "boss"
const RAISE := "raise"
const SEND := "send"
const DROP := "drop"
const KNOWN := "known"
const BOOK := "book"

const PACES: Array[float] = [1.0, 0.7, 0.5, 0.3]
const SECTION_GAP := 0.35
const NEXT_GAP := 0.15
## Das letzte Stück ist enthüllt und bleibt so lange lesbar.
const READ_HOLD := 0.35
## So lange steht das Wort zum besiegten Boss allein, ehe die Stücke fallen.
const BOSS_HOLD := 0.9
const MAX_TIME := 12.0
## Reicht MAX_TIME nicht, läuft es bis hier wie immer, danach im Takt: dichter als TICK_MIN zeigt er mehrere Schritte als einen.
const CALM_TIME := 5.0
const TICK_MIN := 0.12
## Schneller steigt kein Stück die Treppe.
const REVEAL_PACE := 0.3
## Was nach dem letzten Takt noch enthüllt.
const TAIL := 1.8

## {events: [{at, do, ...}] nach Zeit, end}. FILL {bar, view, time, pace, due (Abschnitte, deren Ware noch liegt), full,
## nth}; BOSS; RAISE (die Menge hebt die Rohlinge); SEND {section, pace}; DROP {items, splits (Doppel -> Grundstück),
## pace}; KNOWN {items}: enthüllt, auch ohne Körper; BOOK: ab hier gilt der gebuchte Stand.
static func plan(receipts: Array) -> Dictionary:
	var steps := steps_of(receipts)
	var out := _lay(steps, false)
	return _lay(steps, true) if float(out["end"]) > MAX_TIME else out

## Alle Schritte in Folge: {bar, view, full, boss, raised, sections, groups: {Abschnitt: {items, splits, lags}}}.
static func steps_of(receipts: Array) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for receipt: Dictionary in receipts:
		var first := out.size()
		for step: Dictionary in receipt["steps"]:
			var full := bool(step["completed"])
			out.append({"bar": int(receipt["bar"]), "view": step["view"], "full": full, "boss": false,
				"raised": full and int(receipt["raised"]) > 0, "sections": step["sections"] if int(receipt["bar"]) == Stage.CENTER else [],
				"groups": {}, "level": int(step["level"])})
		if bool(receipt["secures"]):
			for n in range(first, out.size()):
				out[n]["boss"] = out[n]["full"] and int(out[n]["level"]) + 1 == _target_of(receipt)
		var base := {}
		var nth := 0
		for piece: Dictionary in receipt["pieces"]:
			var item: Dictionary = piece["item"]
			var group: Dictionary = (out[first + int(piece["step"])]["groups"] as Dictionary).get_or_add(int(piece["section"]),
				{"items": [], "splits": {}, "lags": []})
			if bool(piece["extra"]):
				nth += 1
				group["splits"][PotLootBody.key_of(item)] = PotLootBody.key_of(base)
			else:
				base = item
				nth = 0
			group["items"].append(item)
			group["lags"].append(nth)
	return out

## Das Level des Bosses: das eine Vielfache, das dieser Beleg überschreitet.
static func _target_of(receipt: Dictionary) -> int:
	return (int(receipt["level_before"]) / Stage.LEVELS_PER_BOSS + 1) * Stage.LEVELS_PER_BOSS

static func _lay(steps: Array[Dictionary], squeeze: bool) -> Dictionary:
	var events: Array[Dictionary] = []
	var clock := 0.0
	var end := 0.0
	var filled := 0.0
	var n := 0
	while n < steps.size() and not (squeeze and clock >= CALM_TIME):
		var step := steps[n]
		var pace := PACES[mini(n, PACES.size() - 1)]
		var time := StageBarsView.FILL_TIME * pace
		events.append(_fill(clock, step, time, pace, n))
		clock += time + (StageBarsView.FULL_HOLD * pace if step["full"] else 0.0)
		filled = clock
		end = maxf(end, clock)
		if step["raised"]:
			events.append({"at": clock, "do": RAISE})
			end = maxf(end, clock + BarWareBody.RISE_TIME)
		if step["boss"]:
			events.append({"at": clock, "do": BOSS})
			clock += BOSS_HOLD
			end = maxf(end, clock)
		var sections: Array = step["sections"]
		for k: int in sections:
			events.append({"at": clock, "do": SEND, "section": k, "pace": pace})
			var landed := clock + BarWareBody.send_time(pace)
			if (step["groups"] as Dictionary).has(k):
				end = maxf(end, _arrive(events, [step["groups"][k]], landed, pace))
			clock += SECTION_GAP * pace
		if not sections.is_empty():
			# Der erste Schritt läßt seine Stücke in die Grube kommen, ehe der nächste beginnt.
			clock += (BarWareBody.send_time(pace) if n == 0 else NEXT_GAP * pace) - SECTION_GAP * pace
		n += 1
	if n < steps.size():
		var rest := steps.size() - n
		var span := maxf(MAX_TIME - TAIL - clock, TICK_MIN)
		var ticks := clampi(int(span / TICK_MIN), 1, rest)
		var tick := span / float(ticks)
		var pace := minf(tick / (StageBarsView.FILL_TIME + StageBarsView.FULL_HOLD + SECTION_GAP), PACES.back())
		for i in ticks:
			var from := n + rest * i / ticks
			var upto := n + rest * (i + 1) / ticks
			var step := steps[upto - 1]
			events.append(_fill(clock, step, tick * 0.5, pace, upto - 1))
			filled = clock + tick * 0.6
			var groups: Array = []
			for m in range(from, upto):
				groups.append_array((steps[m]["groups"] as Dictionary).values())
				for mark: String in ["raised", "boss"]:
					if steps[m][mark]:
						events.append({"at": filled, "do": RAISE if mark == "raised" else BOSS})
			for k: int in step["sections"]:
				events.append({"at": filled, "do": SEND, "section": k, "pace": pace})
			end = maxf(end, _arrive(events, groups, filled + BarWareBody.send_time(pace), REVEAL_PACE))
			clock += tick
		end = maxf(end, clock)
	events.append({"at": filled, "do": BOOK})
	for i in events.size():
		events[i]["seq"] = i
	events.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return a["at"] < b["at"] or (a["at"] == b["at"] and a["seq"] < b["seq"]))
	return {"events": events, "end": end}

static func _fill(at: float, step: Dictionary, time: float, pace: float, nth: int) -> Dictionary:
	return {"at": at, "do": FILL, "bar": step["bar"], "view": step["view"], "time": time, "pace": pace,
		"due": step["sections"], "full": step["full"], "nth": nth}

## Die Stücke dieser Abschnitte kommen zusammen am Einlauf an; Rückgabe = das letzte ist lesbar.
static func _arrive(events: Array[Dictionary], groups: Array, at: float, pace: float) -> float:
	var items: Array = []
	var splits := {}
	var reveal := 0.0
	for group: Dictionary in groups:
		splits.merge(group["splits"])
		for i in (group["items"] as Array).size():
			items.append(group["items"][i])
			reveal = maxf(reveal, PotLootBody.reveal_time(group["items"][i], group["lags"][i], pace))
	if items.is_empty():
		return at
	events.append({"at": at, "do": DROP, "items": items, "splits": splits, "pace": pace})
	events.append({"at": at + reveal, "do": KNOWN, "items": items})
	return at + reveal + READ_HOLD
