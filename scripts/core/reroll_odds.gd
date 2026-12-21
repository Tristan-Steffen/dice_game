class_name RerollOdds
extends RefCounted
## Das Fumble-Risiko eines Neuwurfs als eine von fünf Stufen: spielt Ausgänge der ungehaltenen
## Würfel durch und zählt mit der echten Fumble-Regel (wie DiceScoring.options_beat). Bis
## EXACT_LIMIT Ausgänge der Reihe nach, darüber als geseedete Stichprobe. Gerechnet wird nur,
## bis die Stufe feststeht: vollständig, sobald der Rest sie nicht mehr kippen kann, als Stichprobe,
## sobald ihr Vertrauensband in einer Stufe liegt. full = jeden Ausgang rechnen (Vergleich in Tests).
## Der ctx bleibt der des liegenden Wurfs - Punkte sind darum genähert, Ränge nicht.

const EXACT_LIMIT := 36
const SAMPLES := 200
## Weniger Stichproben entscheiden nie: sonst sagte ein Glückstreffer früh „sicher“.
const MIN_SAMPLES := 24
## Breite des Vertrauensbands der Stichprobe (Wilson, z = 1,64: 90 %).
const Z := 1.64
## Was eine Stichprobe ohne Fumble meldet: klein, aber nicht null.
const UNPROVEN := 0.01

var safe := 0
var total := 0
## Je Kombination, wie oft sie nach einem SICHEREN Neuwurf die ranghöchste war.
var by_key: Dictionary = {}

var _values: Array[int] = []
var _materials: Array[String] = []
var _slots: Array[int] = []
var _faces: Array = []  # je Neuwurf-Slot {values, materials}
var _charm_ids: Array[String] = []
var _parts: Dictionary = {}
var _ctx: Dictionary = {}
var _first := false
var _old_rank := 0
var _old_top := 0.0
var _outcomes := 1
var _goal := 0
var _exact := true
var _full := false
var _settled := false
var _seen: Dictionary = {}  # Stichprobe: Seiten-Code -> sicher-Schlüssel ("" = Fumble)
var _rng := RandomNumberGenerator.new()

## reroll: Slot -> {values: Array, materials: Array} (die Seiten des Würfels).
func _init(values: Array[int], materials: Array[String], reroll: Dictionary,
		charm_ids: Array[String] = [], parts: Dictionary = {}, ctx: Dictionary = {},
		first_hand := false, seed_value := 0, full := false) -> void:
	_values = values.duplicate()
	_materials = materials.duplicate()
	_charm_ids = charm_ids
	_parts = parts
	# Wie der Fumble-Vergleich: ohne Expansion-Schritte, Schluß-Faktoren und Rekursion.
	_ctx = DiceScoring.safe_ctx(ctx)
	_first = first_hand
	_full = full
	_rng.seed = seed_value
	for slot: int in reroll:
		var sides: Dictionary = reroll[slot]
		if (sides["values"] as Array).is_empty():
			continue
		_slots.append(slot)
		_faces.append(sides)
		_outcomes *= (sides["values"] as Array).size()
	var old := DiceScoring.hand_options(_values, _charm_ids, _first, _materials, _parts, _ctx)
	_old_rank = DiceScoring.lying_rank(_values, _charm_ids, _ctx)
	_old_top = DiceScoring.top_score(old)
	_exact = full or _outcomes <= EXACT_LIMIT
	_goal = 0 if _slots.is_empty() else (_outcomes if _exact else SAMPLES)

func done() -> bool:
	return _settled or total >= _goal

## Wahr, wenn der Reihe nach gerechnet wird (keine Stichprobe).
func exact() -> bool:
	return _exact

## Anteil der gerechneten Ausgänge am Höchstmaß (0..1).
func progress() -> float:
	return 1.0 if _goal <= 0 or done() else float(total) / float(_goal)

## Fumble-Anteil; -1, solange nichts gerechnet ist. Steht die Stufe fest, liegt er sicher in ihr.
func risk() -> float:
	if total <= 0:
		return -1.0
	var share := 1.0 - float(safe) / float(total)
	var band := _band()
	# „Sicher“ sagt nur, wer jeden Ausgang kennt; eine Stichprobe ohne Fumble heißt „gering“.
	if share <= 0.0 and not (_exact and total >= _outcomes):
		return minf(UNPROVEN, band.y)
	return clampf(share, band.x, band.y)

## Die Stufe des Risikos (RISK_BOUNDS); −1, solange nichts gerechnet ist.
func level() -> int:
	return -1 if total <= 0 else risk_step(risk())

func chance(key: String) -> float:
	return 0.0 if total <= 0 else float(by_key.get(key, 0)) / float(total)

## Die Kombinationen nach Chance, häufigste zuerst: [{key, chance}].
func outs() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for key: String in by_key:
		out.append({"key": key, "chance": chance(key)})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return a["chance"] > b["chance"])
	return out

## Rechnet bis zu count weitere Ausgänge.
func step(count: int) -> void:
	for _i in count:
		if done():
			return
		var values := _values.duplicate()
		var materials := _materials.duplicate()
		var code := total
		var picked := 0
		for k in _slots.size():
			var faces: Array = _faces[k]["values"]
			var face := 0
			if _exact:
				face = code % faces.size()
				code /= faces.size()
			else:
				face = _rng.randi_range(0, faces.size() - 1)
			picked = picked * faces.size() + face
			var slot := _slots[k]
			values[slot] = int(faces[face])
			var mats: Array = _faces[k].get("materials", [])
			if slot < materials.size():
				materials[slot] = String(mats[face]) if face < mats.size() else ""
		var key := ""
		if not _exact and _seen.has(picked):
			key = _seen[picked]
		else:
			key = _safe_key(values, materials)
			if not _exact:
				_seen[picked] = key
		total += 1
		if key != "":
			safe += 1
			by_key[key] = int(by_key.get(key, 0)) + 1
		if not _full and _level_settled():
			_settled = true

## Rechnet, bis usec Mikrosekunden um sind (mindestens einen Ausgang).
func step_for(usec: int) -> void:
	var start := Time.get_ticks_usec()
	while not done():
		step(1)
		if Time.get_ticks_usec() - start >= usec:
			return

## Die Fumble-Regel, sparsam: erst die Ränge, Punkte nur so weit, bis die Frage entschieden ist.
## Liefert die ranghöchste Kombination eines sicheren Ausgangs, sonst "".
func _safe_key(values: Array[int], materials: Array[String]) -> String:
	var shown := DiceScoring.shown_values(values, _charm_ids, _ctx)
	var lying := DiceScoring.qualifying_keys(shown, _ctx, _charm_ids, true)
	if lying.is_empty():
		return ""
	var keys: Array[String] = []
	for key in lying:
		if not DiceScoring.is_throttled(key, _ctx):
			keys.append(key)
	# Auch eine gedrosselte Kombination hebt den Rang.
	if keys.is_empty() or keys[0] != lying[0]:
		if DiceScoring.hand_rank(lying[0]) < _old_rank:
			return keys[0] if not keys.is_empty() else lying[0]
		if keys.is_empty():
			return ""
	# Ein höherer Rang ist sicher, sobald er punktet; gerechnet wird das nur im vollen Vergleich,
	# sonst gilt eine zutreffende Kombination als punktend (Basis 0 bringen nur Sonderfälle).
	if DiceScoring.hand_rank(keys[0]) < _old_rank:
		if not _full:
			return keys[0]
		for key in keys:
			if DiceScoring.score_qualified(key, values, shown, _charm_ids, materials, _parts, _ctx) > 0:
				return keys[0]
		return ""
	for key in keys:
		if DiceScoring.score_qualified(key, values, shown, _charm_ids, materials, _parts, _ctx) > _old_top:
			return keys[0]
	return ""

## Das Band, in dem der wahre Fumble-Anteil liegt: der Reihe nach fest, als Stichprobe nach Wilson.
func _band() -> Vector2:
	var fumbles := float(total - safe)
	if _exact:
		var n := float(_outcomes)
		return Vector2(fumbles / n, (fumbles + float(_outcomes - total)) / n)
	if total >= _goal:
		var share := fumbles / float(total)
		return Vector2(share, share)
	var t := float(total)
	var p := fumbles / t
	var z2 := Z * Z
	var denom := 1.0 + z2 / t
	var center := (p + z2 / (2.0 * t)) / denom
	var half := Z * sqrt(p * (1.0 - p) / t + z2 / (4.0 * t * t)) / denom
	return Vector2(maxf(0.0, center - half), minf(1.0, center + half))

## Steht die Stufe fest? „Sicher“ (gar kein Fumble) zeigt nur, wer jeden Ausgang kennt.
func _level_settled() -> bool:
	if not _exact and total < MIN_SAMPLES:
		return false
	var band := _band()
	if risk_step(band.x) != risk_step(band.y):
		return false
	return not (_exact and total < _outcomes and safe == total)

## Fünf Stufen für die Anzeige; ab 40 % heißt es „hoch“ - mehr als jeder zweite Neuwurf wäre keine Mitte.
const RISK_BOUNDS: Array[float] = [0.15, 0.3, 0.4, 0.6]

static func risk_step(share: float) -> int:
	var step := 0
	for bound in RISK_BOUNDS:
		if share >= bound:
			step += 1
	return step

const RISK_WORDS: Array[String] = ["gering", "mäßig", "mittel", "hoch", "sehr hoch"]

static func risk_word(share: float) -> String:
	return "sicher" if share <= 0.0 else RISK_WORDS[risk_step(share)]
