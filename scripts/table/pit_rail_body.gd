class_name PitRailBody
extends Node3D
## Die FUMBLE-LAMPEN mitten auf dem oberen Rahmen der Grube, zwischen den Zählern BASIS und MULT (TableScreen): je Fumble
## der Etappe eine rote, die nächste glimmt, solange ein Neuwurf droht. Dahinter klein der FREIWURF, wenn der Lauf einen hat.
## Nach dem Lauf stehen dieselben Lampen in Limette für die MARKEN der Wahlen: genommen leuchtet, die offene pulsiert, was noch
## kommt, glimmt, eine verfehlte bleibt dunkel. Ihre Plätze und Schilder kommen von RunChoiceView.
## Lokal: Ursprung = Mitte des Rahmens auf seiner Fläche, +X Bild-oben, +Z Bild-rechts.

## Ab fünf Fumbles brennen alle.
const LAMPS := 5
const LAMP_RADIUS := 0.2
const LAMP_PITCH := 0.62
const LAMP_ON := Color(0.95, 0.1, 0.12)
const LAMP_OFF := Color(0.07, 0.025, 0.028)
const LAMP_THREAT := Color(0.42, 0.06, 0.07)
const LAMP_FLASH := Color(2.6, 0.5, 0.45)
const LAMP_TIME := 0.6
const LAMP_PULSE := 1.1
const SOCKET := Color(0.45, 0.32, 0.12)
const CHOICE_ON := PrestigeView.PRESTIGE_COLOR
const CHOICE_OFF := Color(0.05, 0.085, 0.02)
const CHOICE_DONE := "done"
const CHOICE_NOW := "now"
const CHOICE_WAITS := "waits"
const CHOICE_MISSED := "missed"
const FREE_RADIUS := 0.12
const FREE_OFF := Color(0.035, 0.05, 0.02)

var _lamps: Array[StandardMaterial3D] = []
var _lit := 0
var _threat := false
## Lampe -> Zeit, zu der sie anging.
var _lamp_t0: Dictionary = {}
## Je Lampe Fassung und Glas.
var _row: Node3D
var _holders: Array[Node3D] = []
var _choices: Array = []
var _free := -1
var _free_holder: Node3D
var _free_glass: StandardMaterial3D
var _clock := 0.0

func _ready() -> void:
	if _lamps.is_empty():
		setup()

func setup() -> void:
	for child in get_children():
		child.free()
	_lamps.clear()
	_lamp_t0.clear()
	_holders.clear()
	_row = Node3D.new()
	_row.name = "Reihe"
	add_child(_row)
	for i in LAMPS:
		_lamps.append(_put_lamp("Fumble%d" % i, lamp_at(i), LAMP_RADIUS, LAMP_OFF))
		_holders.append(_row.get_child(i))
	_free_glass = _put_lamp("Freiwurf", lamp_at(LAMPS), FREE_RADIUS, FREE_OFF)
	_free_holder = _row.get_child(LAMPS)
	_free_holder.visible = false
	seat({}, true)

func _put_lamp(lamp_name: String, at: Vector3, radius: float, tint: Color) -> StandardMaterial3D:
	var holder := Node3D.new()
	holder.name = lamp_name
	_row.add_child(holder)
	holder.position = at
	StationParts.cyl(holder, "Fassung", radius + 0.07, 0.05, Vector3(0.0, 0.025, 0.0), StationParts.steel(SOCKET, 0.25), 20)
	var glass := StationParts.lit(tint)
	StationParts.cyl(holder, "Glas", radius, 0.05, Vector3(0.0, 0.06, 0.0), glass, 20)
	return glass

## Platz der Lampe i, die erste links; der Freiwurf sitzt hinter der letzten.
static func lamp_at(i: int) -> Vector3:
	return Vector3(0.0, 0.0, (float(i) - float(LAMPS - 1) * 0.5) * LAMP_PITCH)

## Der EINE Schreiber; state: {fumbles, threat (die nächste glimmt), free (übrige Freiwürfe; -1 = der Lauf hat keinen),
## choices (je Marke {state: CHOICE_…, at (Z auf dem Rahmen)}; leer = es zählen Fumbles)}.
func seat(state: Dictionary, hard := false) -> void:
	var lit := clampi(int(state.get("fumbles", 0)), 0, LAMPS)
	var threat := bool(state.get("threat", false))
	if lit != _lit or threat != _threat:
		for i in range(_lit, lit):
			_lamp_t0[i] = _clock
		for i in range(lit, _lit):
			_lamp_t0.erase(i)
		_lit = lit
		_threat = threat
		set_process(true)
		_write_lamps()
	var choices: Array = state.get("choices", [])
	var free := int(state.get("free", -1)) if choices.is_empty() else -1
	if choices != _choices or free != _free:
		_choices = choices.duplicate(true)
		_free = free
		_free_holder.visible = free >= 0
		for i in LAMPS:
			_holders[i].visible = i < lamps_shown()
			_holders[i].position = Vector3(0.0, 0.0, float(choices[i]["at"])) if i < choices.size() else lamp_at(i)
		set_process(true)
		_write_lamps()
	if hard:
		settle_hard()

func lamps_shown() -> int:
	return LAMPS if _choices.is_empty() else mini(_choices.size(), LAMPS)

func _write_lamps() -> void:
	_free_glass.albedo_color = CHOICE_ON if _free > 0 else FREE_OFF
	if not _choices.is_empty():
		for i in lamps_shown():
			_lamps[i].albedo_color = _choice_tint(_choices[i]["state"])
		return
	for i in _lamps.size():
		var tint := LAMP_ON if i < _lit else LAMP_OFF
		if i == _lit and _threat:
			tint = LAMP_OFF.lerp(LAMP_THREAT, 0.65 + 0.35 * sin(TAU * _clock / LAMP_PULSE))
		elif _lamp_t0.has(i):
			tint = LAMP_FLASH.lerp(LAMP_ON, clampf((_clock - float(_lamp_t0[i])) / LAMP_TIME, 0.0, 1.0))
		_lamps[i].albedo_color = tint

func _choice_tint(state: String) -> Color:
	match state:
		CHOICE_DONE:
			return CHOICE_ON
		CHOICE_NOW:
			return CHOICE_OFF.lerp(CHOICE_ON, 0.65 + 0.35 * sin(TAU * _clock / LAMP_PULSE))
		CHOICE_WAITS:
			return CHOICE_OFF.lerp(CHOICE_ON, 0.4)
	return CHOICE_OFF

func lamps_lit() -> int:
	return _lit

func lamp_threatens() -> bool:
	return _threat and _lit < LAMPS

## Pulsiert eine Lampe (Drohung oder offene Wahl)?
func pulsing() -> bool:
	return lamp_threatens() if _choices.is_empty() else _choices.any(func(lamp: Dictionary) -> bool: return lamp["state"] == CHOICE_NOW)

func free_lamp_shown() -> bool:
	return _free_holder.visible

func free_lamp_color() -> Color:
	return _free_glass.albedo_color

func lamp_color(i: int) -> Color:
	return _lamps[i].albedo_color

func settle_hard() -> void:
	_lamp_t0.clear()
	_write_lamps()
	set_process(pulsing())

func _process(delta: float) -> void:
	tick(delta)

## Ein Zeitschritt (auch für Tests).
func tick(delta: float) -> void:
	_clock += delta
	for i: int in _lamp_t0.keys():
		if _clock - float(_lamp_t0[i]) >= LAMP_TIME:
			_lamp_t0.erase(i)
	_write_lamps()
	if _lamp_t0.is_empty() and not pulsing():
		set_process(false)
