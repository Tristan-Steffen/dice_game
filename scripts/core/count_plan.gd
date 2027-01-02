class_name CountPlan
extends RefCounted
## Rein: die Zählung einer Hand als Zeitplan. Aus den Schritten der Zerlegung werden SCHLÄGE: Zuwächse derselben Quelle
## fallen als Akkord, jeder Krit bekommt seinen eigenen, die folgenden werden schneller. Ein Klick (skip) läßt den Rest
## als EINEN Schlag fallen, ein zweiter setzt die Zahl sofort.

const COMBO := "combo"
const FACTOR := "factor"
const PART := "part"
const DIE := "die"
const DIE_CHARM := "die_charm"
const CHARM := "charm"
const ROW := "row"
const RIG := "rig"

## Randzeichen eines Schritts: vor ihm bzw. nach seinem Einschlag.
const CUE_DIE := "die"
const CUE_CHAIN := "chain"
const CUE_NET := "net"
const CUE_SCORED := "scored"
const CUE_PIPS := "pips"
const CUE_RELEASE := "release"
const CUE_SPOTLIGHT := "spotlight"

const FIRST_BEAT := 0.42
## So lange reist das Licht; die Fahrt überlappt den vorigen Schlag.
const TRAVEL := 0.3
const SOLO_ADDS := 10
const CHORDS := 7
const ADD_GAP := 0.28
## Von Ebene zu Ebene; nach der untersten steht das Licht länger.
const FALL_GAP := 0.24
const FALL_REST := 0.36
const ADD_GAP_MIN := 0.07
const CRIT_PACE := 0.74
## Ab diesem Faktor ist ein neuer stärkster Krit ein Rekord und darf länger stehen.
const RECORD_FROM := 2.5
## Länger dauert keine Zählung bis zur Gesamtzahl.
const MAX_TIME := 9.0
const SKIP_FALL := 0.17
## Mehr Marken trägt der Grubenrand nicht.
const MAX_MARKS := 14

#region Schritte

## Alle Schritte in Zählfolge: {kind, src, slot, base_add, mult_add, base_x, mult_x, crit, base_after, mult_after, who,
## before, after}. Folge wie RoundLog.flatten; die Endstände kommen aus der Zerlegung, nie aus eigener Rechnung.
static func steps_of(breakdown: Dictionary, charm_ids: Array[String] = []) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	# Je Tiefe ein Schritt: das Licht fällt Ebene für Ebene (src.keys).
	for fall: Dictionary in breakdown["combo_falls"]:
		_add(out, COMBO, fall)
	for step: Dictionary in breakdown.get("combo_factor_steps", []):
		_add(out, FACTOR, step, {"base_x": roundi(float(step.get("factor", 1.0)))})
	for step: Dictionary in breakdown.get("part_steps", []):
		_add(out, PART, step)
	_cue_after(out, {"cue": CUE_SCORED})
	for step: Dictionary in breakdown.get("combo_repeat_steps", []):
		_add(out, FACTOR, step)
	var dice: Array = breakdown.get("die_steps", [])
	for i in dice.size():
		var before: Array[Dictionary] = [{"cue": CUE_DIE, "index": i}]
		var chain := 0
		for group: Dictionary in dice[i]["die_triggers"]:
			if bool(group.get("recursion", false)):
				chain += 1
				before.append({"cue": CUE_CHAIN, "slot": dice[i]["slot"], "count": chain})
			for firing: Dictionary in group["firings"]:
				_add_firing(out, firing, dice[i], before, charm_ids)
				before = []
			for link: Dictionary in group["links"]:
				before.append({"cue": CUE_NET, "slot": dice[i]["slot"], "face": int(link["face"])})
				_add_firing(out, link, dice[i], before, charm_ids)
				before = []
	for step: Dictionary in breakdown.get("part_crit_steps", []):
		_add(out, PART, step, {"crit": step["crit_x"],
			"who": "Modul · " + RoundLog.part_name(String(step.get("part_id", "")), int(step.get("level", 1)))})
	_cue_after(out, {"cue": CUE_RELEASE})
	for step: Dictionary in breakdown.get("charm_steps", []):
		if bool(step.get("spotlight", false)):
			_cue_after(out, {"cue": CUE_SPOTLIGHT, "index": int(step["charm_indices"][0])})
			continue
		var pulses: Array = step.get("pulses", [])
		for pulse: Dictionary in pulses:
			_add(out, CHARM, step, {"slot": pulse["slot"], "base_add": pulse["base"], "mult_add": pulse["mult"],
				"base_after": pulse["base_after"], "mult_after": pulse["mult_after"], "base_x": 1, "mult_x": 1.0})
		if not pulses.is_empty():
			continue
		var crit := float(step.get("crit_x", 1.0))
		if crit > 1.0:
			_add(out, CHARM, step, {"crit": crit, "who": _charm_who(step["charm_indices"], charm_ids)})
		else:
			_add(out, CHARM, step)
	for step: Dictionary in breakdown.get("row_crit_steps", []):
		_add(out, ROW, step, {"crit": step["crit_x"], "who": ComboRows.title_of(int(step["row"]))})
	for step: Dictionary in breakdown.get("expansion_steps", []):
		var x := float(step.get("x", 1.0))
		_add(out, RIG, step, {"crit": x if x > 1.0 else 1.0, "mult_x": x if x < 1.0 else 1.0, "who": RoundLog.rig_label(step)})
	return out

static func _add(out: Array[Dictionary], kind: String, src: Dictionary, own := {}) -> void:
	out.append({"kind": kind, "src": src,
		"slot": int(own.get("slot", -1)),
		"base_add": float(own.get("base_add", src.get("base_add", 0.0))),
		"mult_add": float(own.get("mult_add", src.get("mult_add", 0.0))),
		"base_x": int(own.get("base_x", src.get("base_x", 1))),
		"mult_x": float(own.get("mult_x", src.get("mult_x", 1.0))),
		"crit": float(own.get("crit", 1.0)),
		"base_after": float(own.get("base_after", src.get("base_after", 0.0))),
		"mult_after": float(own.get("mult_after", src.get("mult_after", 0.0))),
		"who": String(own.get("who", "")),
		"before": own.get("before", []), "after": []})

static func _cue_after(out: Array[Dictionary], cue: Dictionary) -> void:
	(out[-1]["after"] as Array).append(cue)

## Eine Auslösung: Augen und Material, der Anteil der Charms und Module, dann jeder Krit für sich.
static func _add_firing(out: Array[Dictionary], pulse: Dictionary, die: Dictionary, before: Array[Dictionary],
		charm_ids: Array[String]) -> void:
	var slot := int(die["slot"])
	_add(out, DIE, pulse, {"slot": slot, "before": before})
	out[-1]["eye_charms"] = [] if pulse.has("face") else die.get("eye_charm_indices", [])
	if float(pulse["charm_base_add"]) != 0.0 or not is_zero_approx(float(pulse["charm_mult_add"])):
		_add(out, DIE_CHARM, pulse, {"slot": slot, "base_add": pulse["charm_base_add"], "mult_add": pulse["charm_mult_add"],
			"base_after": pulse["charm_base_after"], "mult_after": pulse["charm_mult_after"]})
	for crit: Dictionary in pulse.get("crit_steps", []):
		var from_die := bool(crit["from_die"])
		_add(out, DIE if from_die else CHARM, crit, {"slot": slot, "crit": crit["crit_x"],
			"who": _die_who(crit) if from_die else _charm_who(crit["charm_indices"], charm_ids)})
	if pulse.has("value_after"):
		_cue_after(out, {"cue": CUE_PIPS, "pulse": pulse, "slot": slot})

static func _die_who(crit: Dictionary) -> String:
	var names: Array[String] = []
	var material := DieMaterial.by_id(String(crit.get("material", "")))
	if material != null:
		names.append(material.name_for(int(crit.get("level", 1))))
	for id: String in crit.get("essences", []):
		var essence := Essence.by_id(id)
		if essence != null and not names.has(essence.display_name):
			names.append(essence.display_name)
	return "Würfel" if names.is_empty() else "Würfel · " + ", ".join(names.slice(0, 2))

static func _charm_who(indices: Array, charm_ids: Array[String]) -> String:
	var index := int(indices[0]) if not indices.is_empty() else -1
	return "Charm" if index < 0 or index >= charm_ids.size() else "Charm · " + RoundLog.charm_name(charm_ids[index])

#endregion

#region Zeitplan

## {beats, marks, base, mult, total, heat, merge_at, spread_at, fold_at, hush_at, end, big}. Ein Schlag: {steps, base_before,
## mult_before, base, mult, crit (1 = Zuwachs), who, launch (Licht los), at (Krit springt auf), rise, fuse, land (die
## Zahl steht), record, all}. cost = die Punkte, die eine Reihe abreißen, an ihnen mißt sich, wie groß die Hand ist. skip = {at, hard}.
static func lay(steps: Array[Dictionary], total: float, cost: float, skip := {}) -> Dictionary:
	var beats := _beats(steps)
	var heat := _heat(total, cost)
	var big := heat >= 0.4
	var tail: Array = [0.1, lerpf(0.36, 0.44, heat), 0.12, lerpf(0.12, 0.26, heat)] if big else [0.03, 0.18, 0.08, 0.04]
	var merge_at := _lay_beats(beats)
	if not skip.is_empty():
		var at := float(skip["at"])
		var hard := bool(skip.get("hard", false))
		beats = _cut(beats, at, at if hard else at + SKIP_FALL)
		merge_at = minf(merge_at, at if hard else at + SKIP_FALL)
		tail = [0.0, 0.0, 0.0, 0.0] if hard else [0.0, 0.08, 0.06, 0.04]
		big = false
	var spread: float = merge_at + float(tail[0])
	var fold: float = spread + float(tail[1])
	var hush: float = fold + float(tail[2])
	var last := beats[-1]
	return {"beats": beats, "marks": marks_of(beats), "base": last["base"], "mult": last["mult"], "total": total,
		"heat": heat, "big": big, "merge_at": merge_at, "spread_at": spread, "fold_at": fold, "hush_at": hush,
		"end": maxf(hush + float(tail[3]), float(skip.get("at", 0.0)))}

## 0 = weit unter dem, was eine Reihe abreißt, 1 = ein Vielfaches davon.
static func _heat(total: float, cost: float) -> float:
	if total <= 0.0:
		return 0.0
	return clampf((log(total / maxf(cost, 1.0)) / log(10.0) + 1.0) / 1.8, 0.0, 1.0)

static func _beats(steps: Array[Dictionary]) -> Array[Dictionary]:
	var adds := steps.filter(func(step: Dictionary) -> bool: return not is_crit(step) and step["kind"] != COMBO).size()
	var chord := 1 if adds <= SOLO_ADDS else ceili(float(adds) / CHORDS)
	var out: Array[Dictionary] = []
	var base := 0.0
	var mult := 0.0
	var i := 0
	while i < steps.size():
		var own: Array[Dictionary] = [steps[i]]
		var first := steps[i]
		i += 1
		if not is_crit(first) and first["kind"] != COMBO:
			while i < steps.size() and own.size() < chord and not is_crit(steps[i]) and _same_source(steps[i], first):
				own.append(steps[i])
				i += 1
		var beat := _beat(own, base, mult)
		beat["crit"] = first["crit"] if is_crit(first) else 1.0
		beat["who"] = first["who"]
		out.append(beat)
		base = beat["base"]
		mult = beat["mult"]
	return out

static func _beat(steps: Array[Dictionary], base: float, mult: float) -> Dictionary:
	return {"steps": steps, "base_before": base, "mult_before": mult, "base": steps[-1]["base_after"],
		"mult": steps[-1]["mult_after"], "crit": 1.0, "who": "", "record": false, "all": false, "rise": 0.0, "fuse": 0.0}

static func is_crit(entry: Dictionary) -> bool:
	return float(entry.get("crit", 1.0)) > 1.0

static func _same_source(a: Dictionary, b: Dictionary) -> bool:
	var dice := [DIE, DIE_CHARM]
	return a["kind"] == b["kind"] or (a["kind"] in dice and b["kind"] in dice)

## Schreibt launch, at, land je Schlag; Rückgabe = ab hier verschmilzt es.
static func _lay_beats(beats: Array[Dictionary]) -> float:
	var crits := beats.filter(is_crit).size()
	var chorded := beats.any(func(beat: Dictionary) -> bool: return (beat["steps"] as Array).size() > 1)
	var clock := FIRST_BEAT
	var nth_add := 0
	var nth := 0
	var best := 1.0
	for i in beats.size():
		var beat := beats[i]
		if not is_crit(beat):
			beat["at"] = clock
			beat["land"] = clock
			if beat["steps"][0]["kind"] == COMBO:
				clock += FALL_GAP if i + 1 < beats.size() and beats[i + 1]["steps"][0]["kind"] == COMBO else FALL_REST
			else:
				clock += maxf(ADD_GAP_MIN, ADD_GAP * pow(0.84 if chorded else 0.89, nth_add))
				nth_add += 1
			continue
		var x := float(beat["crit"])
		var weight := log(x) / log(2.0)
		var pace := pow(CRIT_PACE, nth)
		nth += 1
		var last := nth == crits
		var record := x > best and x >= RECORD_FROM
		best = maxf(best, x)
		var strong := record or last
		var hold := maxf(0.06, (0.2 + 0.05 * weight) * pace)
		if last:
			hold = 0.3 + 0.04 * weight
		elif record:
			hold = 0.16 + 0.05 * weight
		beat["record"] = strong
		beat["at"] = clock + (0.08 if strong else 0.04 + 0.04 * pace)
		beat["rise"] = 0.09 if strong else 0.06 + 0.04 * pace
		beat["fuse"] = 0.1 if last else 0.07 + 0.03 * pace
		beat["land"] = float(beat["at"]) + float(beat["rise"]) + minf(hold, 0.7) + float(beat["fuse"])
		clock = float(beat["land"]) + (0.26 if last else (0.13 if record else 0.05 + 0.1 * pace))
	var squeeze := minf(1.0, MAX_TIME / clock)
	for beat in beats:
		for field in ["at", "land", "rise", "fuse"]:
			beat[field] = float(beat[field]) * squeeze
		beat["launch"] = maxf(0.05, float(beat["at"]) - TRAVEL)
	return clock * squeeze

## Der Klick: was noch nicht steht, fällt zusammen bei land. Seine Krits stehen danach als Marken da.
static func _cut(beats: Array[Dictionary], at: float, land: float) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var rest: Array[Dictionary] = []
	var covers: Array[Dictionary] = []
	for beat in beats:
		if float(beat["land"]) <= at:
			out.append(beat)
			continue
		rest.append_array(beat["steps"])
		if is_crit(beat):
			covers.append(beat)
	if rest.is_empty():
		return out
	var before: Dictionary = out[-1] if not out.is_empty() else {"base": 0.0, "mult": 0.0}
	var fall := _beat(rest, before["base"], before["mult"])
	fall.merge({"all": true, "launch": at, "at": land, "land": land, "crits": covers}, true)
	out.append(fall)
	return out

## Die Marken am Grubenrand: je Krit eine. Sind es zu viele, teilen sich gleiche (Quelle und Faktor) eine, und was dann
## noch übersteht, steht in der letzten. {crits: [Schlag …], crit, who, land, rest}.
static func marks_of(beats: Array[Dictionary]) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for beat in beats:
		if bool(beat["all"]):
			for crit: Dictionary in beat["crits"]:
				out.append(_mark(crit, beat["land"]))
		elif is_crit(beat):
			out.append(_mark(beat, beat["land"]))
	if out.size() <= MAX_MARKS:
		return out
	var shared: Array[Dictionary] = []
	var known := {}
	for mark in out:
		var key := [mark["who"], mark["crit"]]
		if known.has(key):
			(known[key]["crits"] as Array).append_array(mark["crits"])
		else:
			known[key] = mark
			shared.append(mark)
	if shared.size() <= MAX_MARKS:
		return shared
	var last := shared[MAX_MARKS - 1]
	last["rest"] = true
	for mark: Dictionary in shared.slice(MAX_MARKS):
		(last["crits"] as Array).append_array(mark["crits"])
	return shared.slice(0, MAX_MARKS)

static func _mark(beat: Dictionary, land: float) -> Dictionary:
	return {"crits": [beat], "crit": beat["crit"], "who": beat["who"], "land": land, "rest": false}

## Was eine Marke zusammen vervielfacht hat.
static func factor_of(mark: Dictionary) -> float:
	var x := 1.0
	for beat: Dictionary in mark["crits"]:
		x *= float(beat["crit"])
	return x

#endregion
