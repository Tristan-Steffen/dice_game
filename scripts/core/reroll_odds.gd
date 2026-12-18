class_name RerollOdds
extends RefCounted
## Die Chance eines Neuwurfs: spielt die möglichen Ausgänge der ungehaltenen Würfel durch
## und zählt mit der echten Fumble-Regel (DiceScoring.options_beat). Bis EXACT_LIMIT
## Ausgänge vollständig, darüber als Stichprobe; step() verteilt die Arbeit auf Bilder.
## Der ctx bleibt der des liegenden Wurfs - Punkte sind darum genähert, Ränge nicht.

const EXACT_LIMIT := 216
const SAMPLES := 300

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
var _old: Array[Dictionary] = []
var _goal := 0
var _exact := true
var _rng := RandomNumberGenerator.new()

## reroll: Slot -> {values: Array, materials: Array} (die Seiten des Würfels).
func _init(values: Array[int], materials: Array[String], reroll: Dictionary,
		charm_ids: Array[String] = [], parts: Dictionary = {}, ctx: Dictionary = {},
		first_hand := false, seed_value := 0) -> void:
	_values = values.duplicate()
	_materials = materials.duplicate()
	_charm_ids = charm_ids
	_parts = parts
	# Wie der Fumble-Vergleich: ohne Expansion-Schritte, Schluß-Faktoren und Rekursion.
	_ctx = DiceScoring.safe_ctx(ctx)
	_first = first_hand
	_rng.seed = seed_value
	var outcomes := 1
	for slot: int in reroll:
		var sides: Dictionary = reroll[slot]
		if (sides["values"] as Array).is_empty():
			continue
		_slots.append(slot)
		_faces.append(sides)
		outcomes *= (sides["values"] as Array).size()
	_old = DiceScoring.hand_options(_values, _charm_ids, _first, _materials, _parts, _ctx)
	_exact = outcomes <= EXACT_LIMIT
	_goal = 0 if _slots.is_empty() else (outcomes if _exact else SAMPLES)

func done() -> bool:
	return total >= _goal

## Wahr, wenn jeder Ausgang gerechnet wird (keine Stichprobe).
func exact() -> bool:
	return _exact

## Anteil der gerechneten Ausgänge (0..1).
func progress() -> float:
	return 1.0 if _goal <= 0 else float(total) / float(_goal)

## Fumble-Anteil der bisherigen Ausgänge; -1, solange nichts gerechnet ist.
func risk() -> float:
	return -1.0 if total <= 0 else 1.0 - float(safe) / float(total)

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
		for k in _slots.size():
			var sides: Dictionary = _faces[k]
			var faces: Array = sides["values"]
			var face := 0
			if _exact:
				face = code % faces.size()
				code /= faces.size()
			else:
				face = _rng.randi_range(0, faces.size() - 1)
			var slot := _slots[k]
			values[slot] = int(faces[face])
			var mats: Array = sides.get("materials", [])
			if slot < materials.size():
				materials[slot] = String(mats[face]) if face < mats.size() else ""
		var options := DiceScoring.hand_options(values, _charm_ids, _first, materials, _parts, _ctx)
		total += 1
		if DiceScoring.options_beat(options, _old):
			safe += 1
			var key := String(options[0]["key"])
			by_key[key] = int(by_key.get(key, 0)) + 1

## Rechnet, bis usec Mikrosekunden um sind (mindestens einen Ausgang).
func step_for(usec: int) -> void:
	var start := Time.get_ticks_usec()
	while not done():
		step(1)
		if Time.get_ticks_usec() - start >= usec:
			return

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
