class_name MergeText
## Was der Info-Schirm über den Verschmelzen-Tasten sagt, rein aus GameRun.merge_plan.

const TITLE := "Verschmelzen"
const TITLE_ALL := "Alles verschmelzen"
const RULE := "Drei gleicher Sorte und Seltenheit werden einer der nächsten."
const RANDOM := "Form und Wert zufällig"
const RANDOM_ESSENCE := "Essenz zufällig"
const OFF := "Aus. Ein Klick auf Grün, Blau oder Violett setzt den Halt."
const OFF_ALL := "Alles aus: je Sorte einen Halt setzen."
const LOCKED := "Die Etappe läuft."
const TOO_FEW := "Unter dem Halt liegen keine drei gleichen."
const STOP_TITLE := "Halt: %s"
const STOP_BODY := "Alles darunter verschmilzt, bis es %s ist. Höheres bleibt liegen."
const STOP_ACTION := "Klick: Halt setzen"
const STOP_ACTION_OFF := "Klick: ausschalten"

static func info(run: GameRun, sorts: Array[String], excluded: Array[int], locked: bool) -> Dictionary:
	var out := {"title": TITLE if sorts.size() == 1 else TITLE_ALL}
	var plan := run.merge_plan(sorts, excluded)
	var off: Array = plan["off"]
	if locked or not run.shop_open():
		out["body"] = LOCKED
		return out
	if off.size() == sorts.size():
		out["body"] = OFF if sorts.size() == 1 else OFF_ALL
		return out
	var lines: Array[String] = []
	if int(plan["merges"]) < 1:
		out["sub"] = "nichts zu tun"
		lines = [TOO_FEW, RULE]
	else:
		var before: Array = plan["before"]
		var after: Array = plan["after"]
		out["sub"] = "%d → %d Stempel" % [_sum(before), _sum(after)]
		for rarity: int in Pack.RARITIES:
			if int(before[rarity]) != int(after[rarity]):
				lines.append("%s %d → %d" % [Pack.rarity_name(rarity).capitalize(), before[rarity], after[rarity]])
		lines.append("Ladungen %d → %d" % [plan["charges_before"], plan["charges_after"]])
		lines.append(RANDOM_ESSENCE if sorts == [Pack.SHELF_ESSENCE] else RANDOM)
	var rest: Array[String] = []
	if int(plan["kept"]) > 0:
		rest.append("%d behalten" % plan["kept"])
	for sort: String in off:
		if sorts.size() > 1:
			rest.append("%s aus" % Pack.shelf_name(sort))
	if not rest.is_empty():
		lines.append(" · ".join(rest))
	out["body"] = "\n".join(lines)
	return out

static func stop_info(run: GameRun, sort: String, rarity: int) -> Dictionary:
	var word := Pack.rarity_name(rarity)
	return {"title": STOP_TITLE % word.capitalize(), "sub_tint": Pack.rarity_color(rarity), "body": STOP_BODY % word,
		"action": STOP_ACTION_OFF if run.merge_stop_of(sort) == rarity else STOP_ACTION}

static func _sum(counts: Array) -> int:
	var sum := 0
	for n: int in counts:
		sum += n
	return sum
