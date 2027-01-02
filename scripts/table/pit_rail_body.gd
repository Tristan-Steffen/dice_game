class_name PitRailBody
extends Node3D
## GEPARKT mit den Wahlen nach dem Lauf: je MARKE eine Lampe in Limette mitten auf dem oberen Rahmen der Grube. Genommen
## leuchtet, die offene pulsiert, was noch kommt, glimmt, eine verfehlte bleibt dunkel. Plätze und Schilder kommen von
## RunChoiceView. Lokal: Ursprung = Mitte des Rahmens auf seiner Fläche, +X Bild-oben, +Z Bild-rechts.

const LAMPS := 5
const LAMP_RADIUS := 0.2
const LAMP_PULSE := 1.1
const SOCKET := Color(0.45, 0.32, 0.12)
const CHOICE_ON := PrestigeView.PRESTIGE_COLOR
const CHOICE_OFF := Color(0.05, 0.085, 0.02)
const CHOICE_DONE := "done"
const CHOICE_NOW := "now"
const CHOICE_WAITS := "waits"
const CHOICE_MISSED := "missed"

var _lamps: Array[StandardMaterial3D] = []
var _holders: Array[Node3D] = []
var _choices: Array = []
var _clock := 0.0

func _ready() -> void:
	if _lamps.is_empty():
		setup()

func setup() -> void:
	for child in get_children():
		child.free()
	_lamps.clear()
	_holders.clear()
	for i in LAMPS:
		var holder := Node3D.new()
		holder.name = "Lampe%d" % i
		add_child(holder)
		StationParts.cyl(holder, "Fassung", LAMP_RADIUS + 0.07, 0.05, Vector3(0.0, 0.025, 0.0), StationParts.steel(SOCKET, 0.25), 20)
		_lamps.append(StationParts.lit(CHOICE_OFF))
		StationParts.cyl(holder, "Glas", LAMP_RADIUS, 0.05, Vector3(0.0, 0.06, 0.0), _lamps[i], 20)
		_holders.append(holder)
	_choices = []
	_write()

## Der EINE Schreiber; choices: je Marke {state: CHOICE_…, at (Z auf dem Rahmen)}, leer = keine Lampe steht da.
func seat(choices: Array, hard := false) -> void:
	if choices != _choices:
		_choices = choices.duplicate(true)
		_write()
	set_process(pulsing())
	if hard:
		_clock = 0.0
		_write()

func lamps_shown() -> int:
	return mini(_choices.size(), LAMPS)

func pulsing() -> bool:
	return _choices.any(func(lamp: Dictionary) -> bool: return lamp["state"] == CHOICE_NOW)

func lamp_color(i: int) -> Color:
	return _lamps[i].albedo_color

func _process(delta: float) -> void:
	tick(delta)

func tick(delta: float) -> void:
	_clock += delta
	_write()

func _write() -> void:
	for i in _lamps.size():
		_holders[i].visible = i < lamps_shown()
		if i < lamps_shown():
			_holders[i].position = Vector3(0.0, 0.0, float(_choices[i]["at"]))
			_lamps[i].albedo_color = _tint(String(_choices[i]["state"]))

func _tint(state: String) -> Color:
	match state:
		CHOICE_DONE:
			return CHOICE_ON
		CHOICE_NOW:
			return CHOICE_OFF.lerp(CHOICE_ON, 0.65 + 0.35 * sin(TAU * _clock / LAMP_PULSE))
		CHOICE_WAITS:
			return CHOICE_OFF.lerp(CHOICE_ON, 0.4)
	return CHOICE_OFF
