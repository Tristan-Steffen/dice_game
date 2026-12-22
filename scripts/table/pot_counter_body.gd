class_name PotCounterBody
extends Node3D
## Die ZÄHLLEISTE des Topfs: eine Messingplatte, flach auf dem Kopf des Gruben-Rahmens. Links
## ein weißes Gem als Probe und das Zählwerk des WERTS aller Gems.
## Links neben der Platte stehen auf dem Rahmen der Hand-Zähler (set_hand) und die FUMBLE-LAMPEN:
## je Fumble der Etappe eine rote, die nächste glimmt, solange ein Neuwurf droht.
## Lokal: Ursprung = Mitte der Platte auf dem Rahmen, +X Bild-oben, +Z Bild-rechts.

const VALUE := "value"
const COUNTERS: Array[String] = [VALUE]
const DRUMS := {VALUE: 6}

const WIDTH := 6.4
const DEPTH := 1.4
const THICK := 0.1
const WINDOW_HEIGHT := 1.04
const DIGIT_HEIGHT := 1.16
const SMALL_DIGIT := 0.86
const DRUM_WIDE := 0.66
const SMALL_DRUM := 0.5
## Probe-Gem je Zählwerk und der Abstand bis zur Mitte seines Fensters.
const GEM_AT := {VALUE: -2.4}
const GEM_TO_WINDOW := {VALUE: 3.05}
## Der Hand-Zähler: so hoch die Schrift, so weit links der Plattenmitte endet er höchstens.
const HAND_HEIGHT := 0.6
const HAND_COLOR := Color(0.74, 0.78, 0.86)
## Die Fumble-Lampen: fünf links der Platte; ab fünf Fumbles brennen alle.
const LAMPS := 5
const LAMP_RADIUS := 0.2
const LAMP_PITCH := 0.62
const LAMP_GAP := 0.7
const LAMP_ON := Color(0.95, 0.1, 0.12)
const LAMP_OFF := Color(0.07, 0.025, 0.028)
const LAMP_THREAT := Color(0.42, 0.06, 0.07)
const LAMP_FLASH := Color(2.6, 0.5, 0.45)
const LAMP_TIME := 0.6
const LAMP_PULSE := 1.1
const GEM_SCALE := 0.95
const SMALL_GEM := 0.75

const ROLL_TIME := 0.22
const ROLL_REACH := 0.3

const BRASS := Color(0.78, 0.57, 0.22)
const BRASS_DARK := Color(0.45, 0.32, 0.12)
const WINDOW := Color(0.02, 0.018, 0.016)
## Führende Nullen stehen nur als Schatten auf der Rolle.
const IDLE_SHARE := 0.28

var _face: Node3D
var _hand: Label3D
## Zählwerk -> [Label3D je Rolle, höchste Stelle zuerst].
var _drums: Dictionary = {}
var _shown := {}
## Label3D -> Startzeit seiner Rolle.
var _rolls: Dictionary = {}
var _lamps: Array[StandardMaterial3D] = []
var _lit := 0
var _threat := false
## Lampe -> Zeit, zu der sie anging.
var _lamp_t0: Dictionary = {}
var _clock := 0.0

func _ready() -> void:
	if _face == null:
		setup()

func setup() -> void:
	for child in get_children():
		child.free()
	_drums.clear()
	_rolls.clear()
	_shown = {}
	_build_lamps()
	StationParts.box(self, "Platte", Vector3(DEPTH, THICK, WIDTH), Vector3(0.0, THICK * 0.5, 0.0),
		StationParts.steel(BRASS, 0.3))
	_face = Node3D.new()
	_face.name = "Front"
	_face.transform = Transform3D(StationParts.FLAT, Vector3(0.0, THICK, 0.0))
	add_child(_face)
	var dark := StationParts.steel(BRASS_DARK, 0.2)
	for side: float in [-1.0, 1.0]:
		StationParts.box(_face, "Leiste", Vector3(WIDTH, 0.07, 0.03), Vector3(0.0, side * (DEPTH * 0.5 - 0.06), 0.015), dark)
	for key in COUNTERS:
		var small := key != VALUE
		var gem_at := float(GEM_AT[key])
		var scale := SMALL_GEM if small else GEM_SCALE
		var gem := MeshInstance3D.new()
		gem.name = "Probe_" + key
		gem.mesh = PotFloorBody.cut_mesh(PotFloorBody.CUT_BRILLIANT)
		gem.material_override = PotFloorBody.cut_material(PotFloorBody.CUT_BRILLIANT)
		gem.transform = Transform3D(Basis(Vector3.RIGHT, PI * 0.5).scaled(Vector3.ONE * scale),
			Vector3(gem_at, 0.0, 0.2 * scale))
		gem.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_face.add_child(gem)
		var drums := int(DRUMS[key])
		var wide := SMALL_DRUM if small else DRUM_WIDE
		var at := gem_at + float(GEM_TO_WINDOW[key])
		_window(at, wide * float(drums), WINDOW_HEIGHT * (0.8 if small else 1.0))
		var row: Array[Label3D] = []
		for d in drums:
			var x := at + (float(d) - float(drums - 1) * 0.5) * wide
			row.append(_digit(x, PotReadoutView.POT_WHITE, SMALL_DIGIT if small else DIGIT_HEIGHT))
			if d > 0:
				StationParts.box(_face, "Steg", Vector3(0.03, WINDOW_HEIGHT * (0.8 if small else 1.0), 0.012),
					Vector3(x - wide * 0.5, 0.0, 0.012), dark)
		_drums[key] = row
	_hand = StationParts.label(_face, "Hand", "", Vector3.ZERO, HAND_HEIGHT, HAND_COLOR)
	_hand.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_hand.visible = false
	seat({}, true)

## „HAND 2 / 5“ auf dem Rahmen, linksbündig bei left (lokales Z); leer = fort.
func set_hand(text: String, left: float) -> void:
	if _hand == null:
		return
	_hand.visible = text != ""
	if _hand.text != text:
		_hand.text = text
	_hand.transform = Transform3D(Basis(), Vector3(left, 0.0, 0.006 - THICK))

## Platz der Lampe i (lokal, auf dem Rahmen), die erste links.
static func lamp_at(i: int) -> Vector3:
	return Vector3(0.0, 0.0, -WIDTH * 0.5 - LAMP_GAP - float(LAMPS - 1 - i) * LAMP_PITCH)

func _build_lamps() -> void:
	_lamps.clear()
	_lamp_t0.clear()
	for i in LAMPS:
		var at := lamp_at(i)
		StationParts.cyl(self, "Lampenfassung", LAMP_RADIUS + 0.07, 0.05, at + Vector3(0.0, 0.025, 0.0), StationParts.steel(BRASS_DARK, 0.25), 20)
		var glass := StationParts.lit(LAMP_OFF)
		StationParts.cyl(self, "Fumble%d" % i, LAMP_RADIUS, 0.05, at + Vector3(0.0, 0.06, 0.0), glass, 20)
		_lamps.append(glass)

func hand_text() -> String:
	return _hand.text if _hand != null and _hand.visible else ""

func _window(at: float, wide: float, high := WINDOW_HEIGHT) -> void:
	StationParts.box(_face, "Fenster", Vector3(wide, high, 0.012), Vector3(at, 0.0, 0.006), StationParts.lit(WINDOW))

func _digit(at: float, color: Color, high: float) -> Label3D:
	var node := StationParts.label(_face, "Ziffer", "", Vector3(at, 0.0, 0.02), high, color)
	node.transform = Transform3D(Basis(), Vector3(at, 0.0, 0.02))
	node.set_meta("tint", color)
	return node

# --- Zustand (rein) --------------------------------------------------------------------------------

## Rechte Kante des letzten Zählwerks (lokal), für den Platz auf der Platte.
static func right_edge() -> float:
	var key := VALUE
	return float(GEM_AT[key]) + float(GEM_TO_WINDOW[key]) + SMALL_DRUM * float(DRUMS[key]) * 0.5

## state wie GameRun.pot_state(): {gems}. Ergebnis: {value: Ziffern}.
static func readings(state: Dictionary) -> Dictionary:
	var out := {}
	var counts := PotReadoutView.counts_of(state)
	var numbers := {VALUE: PotReadoutView.value_of(counts)}
	for key in COUNTERS:
		var drums := int(DRUMS[key])
		out[key] = ("%0" + str(drums) + "d") % clampi(int(numbers[key]), 0, int(pow(10.0, drums)) - 1)
	return out

# --- Schreiber -------------------------------------------------------------------------------------

## Der EINE Schreiber: nur gewechselte Rollen drehen; hart stehen sie sofort. fumbles stellt die Lampen,
## threat läßt die nächste glimmen.
func seat(state: Dictionary, hard := false) -> void:
	_seat_lamps(int(state.get("fumbles", 0)), bool(state.get("threat", false)))
	var next := readings(state)
	if next == _shown and not hard:
		return
	for key in COUNTERS:
		var digits := String(next[key])
		var lead := true
		var row: Array = _drums[key]
		for d in row.size():
			var label: Label3D = row[d]
			var ch := digits[d]
			lead = lead and ch == "0" and d < row.size() - 1
			var tint: Color = label.get_meta("tint")
			label.set_meta("rest", Color(tint.r, tint.g, tint.b, IDLE_SHARE if lead else 1.0))
			if label.text != ch:
				label.text = ch
				_roll(label, hard)
			elif not _rolls.has(label):
				label.modulate = label.get_meta("rest")
	_shown = next
	if hard:
		settle_hard()

func _seat_lamps(fumbles: int, threat: bool) -> void:
	var lit := clampi(fumbles, 0, LAMPS)
	if lit == _lit and threat == _threat:
		return
	for i in range(_lit, lit):
		_lamp_t0[i] = _clock
	for i in range(lit, _lit):
		_lamp_t0.erase(i)
	_lit = lit
	_threat = threat
	set_process(true)
	_write_lamps()

func _write_lamps() -> void:
	for i in _lamps.size():
		var tint := LAMP_ON if i < _lit else LAMP_OFF
		if i == _lit and _threat:
			tint = LAMP_OFF.lerp(LAMP_THREAT, 0.65 + 0.35 * sin(TAU * _clock / LAMP_PULSE))
		elif _lamp_t0.has(i):
			tint = LAMP_FLASH.lerp(LAMP_ON, clampf((_clock - float(_lamp_t0[i])) / LAMP_TIME, 0.0, 1.0))
		_lamps[i].albedo_color = tint

## Wie viele Lampen brennen, und ob die nächste glimmt (Tests).
func lamps_lit() -> int:
	return _lit

func lamp_threatens() -> bool:
	return _threat and _lit < LAMPS

func lamp_color(i: int) -> Color:
	return _lamps[i].albedo_color

func settle_hard() -> void:
	_rolls.clear()
	_lamp_t0.clear()
	_write_lamps()
	_write()
	set_process(lamp_threatens())

func _roll(label: Label3D, hard: bool) -> void:
	if hard:
		_rolls.erase(label)
		return
	_rolls[label] = _clock
	set_process(true)

func _process(delta: float) -> void:
	tick(delta)

## Ein Zeitschritt (auch für Tests).
func tick(delta: float) -> void:
	_clock += delta
	for label: Label3D in _rolls.keys():
		if _clock - float(_rolls[label]) >= ROLL_TIME:
			_rolls.erase(label)
	for i: int in _lamp_t0.keys():
		if _clock - float(_lamp_t0[i]) >= LAMP_TIME:
			_lamp_t0.erase(i)
	_write_lamps()
	_write()
	if _rolls.is_empty() and _lamp_t0.is_empty() and not lamp_threatens():
		set_process(false)

func _write() -> void:
	var labels: Array = []
	for key in COUNTERS:
		labels.append_array(_drums[key])
	for label: Label3D in labels:
		var u := 1.0
		if _rolls.has(label):
			u = clampf((_clock - float(_rolls[label])) / ROLL_TIME, 0.0, 1.0)
			u = u * u * (3.0 - 2.0 * u)
		var rest: Color = label.get_meta("rest", label.get_meta("tint"))
		label.position.y = -(1.0 - u) * ROLL_REACH
		label.modulate = Color(rest.r, rest.g, rest.b, rest.a * u)

# --- Abfragen (Tests) ------------------------------------------------------------------------------

## Ziffern des Zählwerks "value".
func digits(key: String) -> String:
	var out := ""
	for label: Label3D in _drums.get(key, []):
		out += label.text
	return out

func rolling() -> bool:
	return not _rolls.is_empty()
