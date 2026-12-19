class_name PotCounterBody
extends Node3D
## Die ZÄHLLEISTE des Topfs: eine Messingplatte, flach auf dem Kopfholz des Gruben-Rahmens. Links
## das Fenster des FAKTORS, daneben je Sorte ein Kristall als Probe und ein Rollenzählwerk.
## Lokal: Ursprung = Mitte der Platte auf dem Holz, +X Bild-oben, +Z Bild-rechts.

const KINDS: Array[String] = [PotFloorBody.KIND_MONEY, PotFloorBody.KIND_ENERGY, PotFloorBody.KIND_GOODS]
const DRUMS := 4
const MAX_COUNT := 9999

const WIDTH := 19.8
const DEPTH := 1.4
const THICK := 0.1
const WINDOW_HEIGHT := 1.04
const DIGIT_HEIGHT := 1.16
const DRUM_WIDE := 0.66
const FACTOR_WIDE := 2.9
const FACTOR_AT := -4.9
const LABEL_AT := -8.05
const FIRST_GEM := -2.55
const COUNTER_PITCH := 4.45
const GEM_TO_WINDOW := 2.05
const GEM_SCALE := 0.7

const ROLL_TIME := 0.22
const ROLL_REACH := 0.3

const BRASS := Color(0.78, 0.57, 0.22)
const BRASS_DARK := Color(0.45, 0.32, 0.12)
const WINDOW := Color(0.02, 0.018, 0.016)
const LABEL := "FAKTOR"
## Führende Nullen stehen nur als Schatten auf der Rolle.
const IDLE_SHARE := 0.28

var _face: Node3D
var _factor: Label3D
## Sorte -> [Label3D je Rolle, höchste Stelle zuerst].
var _drums: Dictionary = {}
var _shown := {}
## Label3D -> Startzeit seiner Rolle.
var _rolls: Dictionary = {}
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
	StationParts.box(self, "Platte", Vector3(DEPTH, THICK, WIDTH), Vector3(0.0, THICK * 0.5, 0.0),
		StationParts.steel(BRASS, 0.3))
	_face = Node3D.new()
	_face.name = "Front"
	_face.transform = Transform3D(StationParts.FLAT, Vector3(0.0, THICK, 0.0))
	add_child(_face)
	var dark := StationParts.steel(BRASS_DARK, 0.2)
	for side: float in [-1.0, 1.0]:
		StationParts.box(_face, "Leiste", Vector3(WIDTH, 0.07, 0.03), Vector3(0.0, side * (DEPTH * 0.5 - 0.06), 0.015), dark)
	var word := StationParts.label(_face, "Wort", LABEL, Vector3(LABEL_AT, 0.0, 0.006), 0.68, ChipFrameView.ETCH)
	word.transform = Transform3D(Basis(), Vector3(LABEL_AT, 0.0, 0.006))
	_window(FACTOR_AT, FACTOR_WIDE)
	_factor = _digit(FACTOR_AT, PotReadoutView.FACTOR_TEXT)
	for i in KINDS.size():
		var kind := KINDS[i]
		var gem_at := FIRST_GEM + COUNTER_PITCH * float(i)
		var gem := MeshInstance3D.new()
		gem.name = "Probe_" + kind
		gem.mesh = PotFloorBody.gem_mesh()
		gem.material_override = PotFloorBody.gem_material(kind)
		gem.transform = Transform3D(Basis(Vector3(0, 0, 1), 0.5).scaled(Vector3.ONE * GEM_SCALE),
			Vector3(gem_at, 0.0, PotFloorBody.GEM_RADIUS * GEM_SCALE * 0.8))
		gem.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_face.add_child(gem)
		var at := gem_at + GEM_TO_WINDOW
		_window(at, DRUM_WIDE * float(DRUMS))
		var row: Array[Label3D] = []
		for d in DRUMS:
			var x := at + (float(d) - float(DRUMS - 1) * 0.5) * DRUM_WIDE
			row.append(_digit(x, PotReadoutView.tint(kind)))
			if d > 0:
				StationParts.box(_face, "Steg", Vector3(0.03, WINDOW_HEIGHT, 0.012), Vector3(x - DRUM_WIDE * 0.5, 0.0, 0.012), dark)
		_drums[kind] = row
	seat({}, true)

func _window(at: float, wide: float) -> void:
	StationParts.box(_face, "Fenster", Vector3(wide, WINDOW_HEIGHT, 0.012), Vector3(at, 0.0, 0.006), StationParts.lit(WINDOW))

func _digit(at: float, color: Color) -> Label3D:
	var node := StationParts.label(_face, "Ziffer", "", Vector3(at, 0.0, 0.02), DIGIT_HEIGHT, color)
	node.transform = Transform3D(Basis(), Vector3(at, 0.0, 0.02))
	node.set_meta("tint", color)
	return node

# --- Zustand (rein) --------------------------------------------------------------------------------

## state wie GameRun.pot_state(): {factor, crystals}. Ergebnis: {factor: Text, Sorte: Ziffern}.
static func readings(state: Dictionary) -> Dictionary:
	var out := {"factor": PotReadoutView.factor_text(float(state.get("factor", 1.0)))}
	var counts := PotReadoutView.counts_of(state)
	for kind in KINDS:
		out[kind] = ("%0" + str(DRUMS) + "d") % clampi(int(counts.get(kind, 0)), 0, MAX_COUNT)
	return out

# --- Schreiber -------------------------------------------------------------------------------------

## Der EINE Schreiber: nur gewechselte Rollen drehen; hart stehen sie sofort.
func seat(state: Dictionary, hard := false) -> void:
	var next := readings(state)
	if next == _shown and not hard:
		return
	if _factor.text != String(next["factor"]):
		_factor.text = String(next["factor"])
		_roll(_factor, hard)
	for kind in KINDS:
		var digits := String(next[kind])
		var lead := true
		var row: Array = _drums[kind]
		for d in DRUMS:
			var label: Label3D = row[d]
			var ch := digits[d]
			lead = lead and ch == "0" and d < DRUMS - 1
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

func settle_hard() -> void:
	_rolls.clear()
	_write()
	set_process(false)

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
	_write()
	if _rolls.is_empty():
		set_process(false)

func _write() -> void:
	var labels: Array = [_factor]
	for kind in KINDS:
		labels.append_array(_drums[kind])
	for label: Label3D in labels:
		var u := 1.0
		if _rolls.has(label):
			u = clampf((_clock - float(_rolls[label])) / ROLL_TIME, 0.0, 1.0)
			u = u * u * (3.0 - 2.0 * u)
		var rest: Color = label.get_meta("rest", label.get_meta("tint"))
		label.position.y = -(1.0 - u) * ROLL_REACH
		label.modulate = Color(rest.r, rest.g, rest.b, rest.a * u)

# --- Abfragen (Tests) ------------------------------------------------------------------------------

func factor_label() -> String:
	return _factor.text

func digits(kind: String) -> String:
	var out := ""
	for label: Label3D in _drums[PotFloorBody.kind_of(kind)]:
		out += label.text
	return out

func rolling() -> bool:
	return not _rolls.is_empty()
