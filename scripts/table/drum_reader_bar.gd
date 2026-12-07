class_name DrumReaderBar
extends Node3D
## Die LESEKOPF-LEISTE über der Walze (Spieler-Wahl 2026-12-04, docs/archive/plan_walze_lack_rotor.md):
## eine flache Stahlleiste im Band der Nummern, je Scheibe Nummer, Lichtfenster und ein
## LESEKOPF, der in Ruhe versenkt und unsichtbar ist und nur beim Prägen auftaucht.
## Ursprung = Leistenmitte auf dem Glas; lokal +X = Bild-oben, +Z = Bild-rechts.

const HEAD_SUNK := 0
const HEAD_UP := 1
## Flach auf der Karte - er liest.
const HEAD_READ := 2

const BAR_HEIGHT := 0.12
const SLOT_WIDTH := 0.1
const SLOT_INSET := 0.035
## Der Kopf: Lack-Klinge am Stahlarm, so weit über die Karte, wie ihr hinteres Drittel reicht.
const BLADE_REACH := 1.1
const BLADE_THICK := 0.12
const ARM_THICK := 0.06
const ARM_WIDE := 0.24
const ARM_TAIL := 0.1
const KNUCKLE_R := 0.07
const LED_HIGH := 0.06
const LED_DIM := 0.45
const LED_ON := 1.05
const LED_FLASH := 2.6
const SWEEP := 0.22
const SWEEP_TIME := 0.11
const RISE_TIME := 0.2
## Versenkt steht er so weit unter der Leiste.
const SINK_AIR := 0.3
const WINDOW_SIZE := Vector2(0.14, 0.5)
const NUMBER_COLOR := Color(0.07, 0.075, 0.09)
const STEEL := Color(0.5, 0.52, 0.57)

const LACQUER_SHADER := preload("res://assets/shaders/drum_lacquer.gdshader")

var _key := ""
var _half := Vector2.ZERO
var _heads: Array[Node3D] = []
var _blades: Array[Node3D] = []
var _leds: Array[StandardMaterial3D] = []
var _tints: Array[Color] = []
var _windows: Array[StandardMaterial3D] = []
var _state: Array[int] = []
var _tweens: Array[Tween] = []
## Je Kopf seine drei Lagen (HEAD_*).
var _poses: Array = []

## Stellt die Leiste: halbe Ausdehnung (Welt-X quer, Welt-Z längs), je Scheibe ihre Mitte
## längs (lokal Z), wie weit der Arm vom Scharnier bis aufs hintere Drittel der Karte
## reicht, die Länge der Klinge längs und die Höhe, auf der ihre Unterseite flach liegt.
## Gleiche Maße bauen nichts neu.
func setup(half: Vector2, slice_z: Array[float], reach: float, blade_len: float,
		lie_y: float) -> void:
	var key := "%s|%s|%.3f|%.3f|%.3f" % [half, slice_z, reach, blade_len, lie_y]
	if key == _key:
		return
	_key = key
	settle_hard()
	for child in get_children():
		remove_child(child)
		child.queue_free()
	_heads.clear()
	_blades.clear()
	_leds.clear()
	_tints.clear()
	_windows.clear()
	_state.clear()
	_tweens.clear()
	_poses.clear()
	_half = half
	var steel := StationParts.steel(STEEL, 0.5)
	var dark := StationParts.steel(Color(0.08, 0.085, 0.1), 0.2)
	TableProps.box(self, "Leiste", Vector3(half.x * 2.0, BAR_HEIGHT, half.y * 2.0),
		Vector3(0.0, BAR_HEIGHT * 0.5, 0.0), steel)
	var slot_x := -half.x + SLOT_INSET + SLOT_WIDTH * 0.5
	var back := Vector2(slot_x + SLOT_WIDTH * 0.5 + 0.03, half.x - 0.03)
	var label_x := (back.x + back.y) * 0.5
	var lacquer := ShaderMaterial.new()
	lacquer.shader = LACQUER_SHADER
	for i in slice_z.size():
		var z := slice_z[i]
		TableProps.box(self, "Schlitz%d" % (i + 1),
			Vector3(SLOT_WIDTH, 0.006, blade_len + 0.12),
			Vector3(slot_x, BAR_HEIGHT + 0.003, z), dark)
		StationParts.label(self, "Nummer%d" % (i + 1), str(i + 1),
			Vector3(label_x, BAR_HEIGHT + 0.004, z - blade_len * 0.25),
			minf(back.y - back.x, 0.34) * 0.9, NUMBER_COLOR)
		var window := StationParts.lit(Color.BLACK)
		_windows.append(window)
		TableProps.box(self, "Fenster%d" % (i + 1),
			Vector3(minf(WINDOW_SIZE.x, back.y - back.x), 0.012, WINDOW_SIZE.y),
			Vector3(label_x, BAR_HEIGHT + 0.006, z + blade_len * 0.18), window)
		_build_head(i, Vector3(slot_x, 0.0, z), reach, blade_len, lie_y, steel, lacquer)

func _build_head(index: int, at: Vector3, reach: float, blade_len: float, lie_y: float,
		steel: Material, lacquer: Material) -> void:
	var head := Node3D.new()
	head.name = "Kopf%d" % (index + 1)
	add_child(head)
	var arm_len := reach + ARM_TAIL
	TableProps.box(head, "Arm", Vector3(ARM_THICK, arm_len, ARM_WIDE),
		Vector3(0.0, (reach - ARM_TAIL) * 0.5, 0.0), steel)
	var knuckle := StationParts.cyl(head, "Gelenk", KNUCKLE_R, ARM_WIDE + 0.12, Vector3.ZERO,
		steel, 16)
	knuckle.rotation.x = PI * 0.5
	var blade := Node3D.new()
	blade.name = "Klinge"
	head.add_child(blade)
	TableProps.box(blade, "Lack", Vector3(BLADE_THICK, BLADE_REACH, blade_len),
		Vector3(0.0, reach - BLADE_REACH * 0.5, 0.0), lacquer)
	var led := StationParts.lit(Color.BLACK)
	TableProps.box(blade, "LED", Vector3(BLADE_THICK + 0.014, LED_HIGH, blade_len * 0.9),
		Vector3(0.0, reach - 0.14, 0.0), led)
	var up_y := BAR_HEIGHT - 0.02 + ARM_TAIL
	var sunk := Transform3D(Basis.IDENTITY,
		at + Vector3.UP * (up_y - reach - BAR_HEIGHT - SINK_AIR))
	var up := Transform3D(Basis.IDENTITY, at + Vector3.UP * up_y)
	# Um +90° um Z: der Arm zeigt nach Bild-unten (Welt -X) auf die Karte.
	var flat := Transform3D(Basis(Vector3.BACK, PI * 0.5),
		at + Vector3.UP * (lie_y + BLADE_THICK * 0.5))
	_poses.append([sunk, up, flat])
	head.transform = sunk
	head.visible = false
	_heads.append(head)
	_blades.append(blade)
	_leds.append(led)
	_tints.append(Color.WHITE)
	_state.append(HEAD_SUNK)
	_tweens.append(null)

func heads() -> int:
	return _heads.size()

func head_state(index: int) -> int:
	return _state[index] if index >= 0 and index < _state.size() else HEAD_SUNK

func head_shown(index: int) -> bool:
	return index >= 0 and index < _heads.size() and _heads[index].visible

func head(index: int) -> Node3D:
	return _heads[index] if index >= 0 and index < _heads.size() else null

## Die Pose eines Zustands (lokal zur Leiste).
func pose_of(index: int, state: int) -> Transform3D:
	return (_poses[index] as Array)[state]

## Das Lichtfenster der Scheibe index (die Farbe ist das Licht).
func set_window(index: int, color: Color) -> void:
	if index >= 0 and index < _windows.size():
		_windows[index].albedo_color = color

func window_color(index: int) -> Color:
	return _windows[index].albedo_color if index >= 0 and index < _windows.size() \
		else Color.BLACK

func set_tint(index: int, tint: Color) -> void:
	if index < 0 or index >= _tints.size():
		return
	_tints[index] = tint
	_leds[index].albedo_color = _lit(tint, _led_energy(_state[index]))

func led_color(index: int) -> Color:
	return _leds[index].albedo_color if index >= 0 and index < _leds.size() else Color.BLACK

## Der EINE Schreiber eines Kopfes: Endzustand zuerst, die Fahrt ist nur der Weg. Aus der
## liegenden Lage geht es erst aufrecht, dann hinab - nie quer durch die Karte.
func drive(index: int, state: int, time: float) -> void:
	if index < 0 or index >= _heads.size() or _state[index] == state:
		return
	var from := _state[index]
	_state[index] = state
	_kill(index)
	var node := _heads[index]
	var led := _leds[index]
	if time <= 0.0 or not is_inside_tree():
		_seat(index)
		return
	if not node.visible:
		node.transform = pose_of(index, HEAD_SUNK)
		node.visible = true
	var tween := create_tween()
	_tweens[index] = tween
	var legs: Array[int] = [state]
	if from == HEAD_READ and state == HEAD_SUNK:
		legs = [HEAD_UP, HEAD_SUNK]
	var share := time / float(legs.size())
	for leg in legs:
		tween.tween_property(node, "transform", pose_of(index, leg), share) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		tween.parallel().tween_property(led, "albedo_color",
			_lit(_tints[index], _led_energy(leg)), share)
	tween.tween_callback(func() -> void: _seat(index))

## Er LIEST: die LED blitzt, die Klinge tastet einmal längs hin und her, dann richtet er
## sich auf. Der Endzustand (aufrecht) steht sofort.
func read(index: int) -> void:
	if index < 0 or index >= _heads.size():
		return
	if _state[index] == HEAD_SUNK or not is_inside_tree():
		drive(index, HEAD_UP, 0.0)
		return
	_state[index] = HEAD_UP
	_kill(index)
	var node := _heads[index]
	var blade := _blades[index]
	var led := _leds[index]
	node.visible = true
	led.albedo_color = _lit(_tints[index], LED_FLASH)
	var tween := create_tween()
	_tweens[index] = tween
	tween.tween_property(blade, "position:z", SWEEP, SWEEP_TIME)
	tween.tween_property(blade, "position:z", 0.0, SWEEP_TIME)
	tween.tween_property(led, "albedo_color", _lit(_tints[index], LED_DIM), RISE_TIME)
	tween.parallel().tween_property(node, "transform", pose_of(index, HEAD_UP), RISE_TIME) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_callback(func() -> void: _seat(index))

## Der EINE harte Weg: alle Köpfe versenkt und unsichtbar, keine Fahrt schuldet etwas.
func settle_hard() -> void:
	for i in _heads.size():
		_state[i] = HEAD_SUNK
		_kill(i)
		_seat(i)

func _seat(index: int) -> void:
	var node := _heads[index]
	var state := _state[index]
	node.transform = pose_of(index, state)
	_blades[index].position.z = 0.0
	node.visible = state != HEAD_SUNK
	_leds[index].albedo_color = _lit(_tints[index], _led_energy(state))

func _kill(index: int) -> void:
	var tween := _tweens[index]
	if tween != null and tween.is_valid():
		tween.kill()
	_tweens[index] = null

static func _led_energy(state: int) -> float:
	match state:
		HEAD_READ:
			return LED_ON
		HEAD_UP:
			return LED_DIM
	return 0.0

static func _lit(tint: Color, energy: float) -> Color:
	return Color(tint.r * energy, tint.g * energy, tint.b * energy, 1.0)
