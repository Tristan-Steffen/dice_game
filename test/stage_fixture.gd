class_name StageFixture
## Stände der Etappe im Aufbau von GameRun.stage_state() (docs/plan_tear_off.md, 6.2) für Anzeigen und Proben.

const WIDTHS: Array = [[8, 10, 12], [10, 12, 14], [14, 16, 18], [18, 20, 22]]
const BOSSES: Array[int] = [16, 32, 48, 64]
const KINDS: Array[String] = [PotPrize.ITEM_STAMP, PotPrize.ITEM_PART, PotPrize.ITEM_SOUL, PotPrize.ITEM_ENERGY]
const ODDS := {0: 0.8, 1: 0.16, 2: 0.032, 3: 0.006, 4: 0.002}

## Ein laufender Stand der Etappe number mit so vielen Bits im Hub; extra überschreibt oben, step verlängert jeden Boss.
static func state(number := 1, bits := 0, extra := {}, step := 0) -> Dictionary:
	var phase := String(extra.get("phase", "running"))
	var quarter := (number - 1) / 3 + 1
	var boss := number % 3 == 0
	var shown := mini(4, quarter + 1) if boss and phase == "won" else quarter
	var lamps := bits / 16
	var quarters: Array[Dictionary] = []
	for q in range(1, 5):
		var done := q < quarter or (q == quarter and boss and phase == "won")
		quarters.append({"quarter": q, "widths": WIDTHS[q - 1], "boss": BOSSES[q - 1] + step * 4,
			"state": "done" if done else ("now" if q == shown else "ahead")})
	var out := {"phase": phase, "number": number, "next": number + 1 if phase == "won" else number, "last": 12, "quarter": shown, "boss": boss,
		"to_boss": shown * 3 - number, "hands_left": 6, "hands_per_stage": 6, "hands_taken": 0, "hand_open": false, "chosen_block": 0,
		"uses_left": [2, 2, 2], "uses_per_block": 2, "encore": "", "can_finish": not boss, "secured": not boss, "finish_energy": 0 if boss else 6, "hand_log": [], "history": [],
		"tower": {} if boss or phase == "shop" else {"width": WIDTHS[quarter - 1][0], "pieces": 1, "value": 0.0, "torn": 0, "rows": []},
		"chain": {"length": BOSSES[quarter - 1] + step * 4, "gold": lamps, "value": 0.0, "beaten": false, "reached": lamps} if boss else {},
		"offer": [], "choice": 0, "measure": 0,
		"hub": {"bits": bits, "lamps": lamps, "register": bits % 16, "per_lamp": 16, "boss_length": BOSSES[shown - 1] + step * 4},
		"quarters": quarters, "loot": loot(0), "odds": ODDS, "lost_reason": ""}
	out.merge(extra, true)
	return out

static func loot(count: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for i in count:
		out.append({"kind": KINDS[(i * 7 + i / 5) % 4], "tier": [0, 0, 1, 0, 2, 0, 1, 0, 3, 1, 0, 4][i % 12]})
	return out

static func hand(points: float, rows := 0, bits := 0, fumble := false) -> Dictionary:
	return {"points": points, "rows": rows, "bits": bits, "fumble": fumble}

## Der Beleg einer Hand am Turm, wie GameRun ihn liefert.
static func receipt(before: float, points: float, width: int, pieces := 1) -> Dictionary:
	var tower := BitTower.new(width, pieces, func(_row: int) -> Array[Dictionary]: return loot(pieces))
	tower.value = before
	return _priced(tower.write(points))

static func boss_receipt(before: float, points: float, length: int, gold: int) -> Dictionary:
	var chain := BossString.new(length, gold)
	chain.value = before
	var out := _priced(chain.write(points))
	if out["beaten"]:
		out.merge({"bits": length, "money": chain.lit(), "prizes": loot(3)}, true)
	return out

static func _priced(out: Dictionary) -> Dictionary:
	out.merge({"bits": 0, "money": 0, "by": ""})
	for step: Dictionary in out["steps"]:
		if step["tears"]:
			out["bits"] += int(step["width"])
			out["money"] += int(step["lit"])
	return out

static func early() -> Dictionary:
	return state(2, 18, {"hands_left": 4, "loot": loot(3), "hand_log": [hand(187), hand(271, 2, 16)]})

## Boss 32 mit 20 Lampen aus dem Hub.
static func boss() -> Dictionary:
	var out := state(6, 325, {"hands_left": 3, "hand_log": [hand(430), hand(0, 0, 0, true), hand(1210)]})
	out["chain"].merge({"value": 1640.0, "reached": 31}, true)
	return out

static func late() -> Dictionary:
	return state(11, 52 * 16 + 13, {"hands_left": 1, "loot": loot(60),
		"hand_log": [hand(1.2e6, 1, 18), hand(3.0e8, 2, 36), hand(0, 0, 0, true), hand(8.4e9, 2, 36), hand(6.1e5)]})

static func won() -> Dictionary:
	return state(12, 70 * 16 + 4, {"phase": "won", "hands_left": 2, "secured": true})
