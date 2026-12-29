class_name PitRailBody
extends Node3D
## Die FUMBLE-LAMPEN mitten auf dem oberen Rahmen der Grube, zwischen den Zählern BASIS und MULT (TableScreen): je Fumble
## der Etappe eine rote, die nächste glimmt, solange ein Neuwurf droht.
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

var _lamps: Array[StandardMaterial3D] = []
var _lit := 0
var _threat := false
## Lampe -> Zeit, zu der sie anging.
var _lamp_t0: Dictionary = {}
var _clock := 0.0

func _ready() -> void:
	if _lamps.is_empty():
		setup()

func setup() -> void:
	for child in get_children():
		child.free()
	_lamps.clear()
	_lamp_t0.clear()
	for i in LAMPS:
		var at := lamp_at(i)
		StationParts.cyl(self, "Lampenfassung", LAMP_RADIUS + 0.07, 0.05, at + Vector3(0.0, 0.025, 0.0), StationParts.steel(SOCKET, 0.25), 20)
		var glass := StationParts.lit(LAMP_OFF)
		StationParts.cyl(self, "Fumble%d" % i, LAMP_RADIUS, 0.05, at + Vector3(0.0, 0.06, 0.0), glass, 20)
		_lamps.append(glass)
	seat({}, true)

## Platz der Lampe i, die erste links.
static func lamp_at(i: int) -> Vector3:
	return Vector3(0.0, 0.0, (float(i) - float(LAMPS - 1) * 0.5) * LAMP_PITCH)

## Der EINE Schreiber; state: {fumbles, threat (die nächste glimmt)}.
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
	if hard:
		settle_hard()

func _write_lamps() -> void:
	for i in _lamps.size():
		var tint := LAMP_ON if i < _lit else LAMP_OFF
		if i == _lit and _threat:
			tint = LAMP_OFF.lerp(LAMP_THREAT, 0.65 + 0.35 * sin(TAU * _clock / LAMP_PULSE))
		elif _lamp_t0.has(i):
			tint = LAMP_FLASH.lerp(LAMP_ON, clampf((_clock - float(_lamp_t0[i])) / LAMP_TIME, 0.0, 1.0))
		_lamps[i].albedo_color = tint

func lamps_lit() -> int:
	return _lit

func lamp_threatens() -> bool:
	return _threat and _lit < LAMPS

func lamp_color(i: int) -> Color:
	return _lamps[i].albedo_color

func settle_hard() -> void:
	_lamp_t0.clear()
	_write_lamps()
	set_process(lamp_threatens())

func _process(delta: float) -> void:
	tick(delta)

## Ein Zeitschritt (auch für Tests).
func tick(delta: float) -> void:
	_clock += delta
	for i: int in _lamp_t0.keys():
		if _clock - float(_lamp_t0[i]) >= LAMP_TIME:
			_lamp_t0.erase(i)
	_write_lamps()
	if _lamp_t0.is_empty() and not lamp_threatens():
		set_process(false)
