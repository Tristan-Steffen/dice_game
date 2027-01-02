class_name PitRow
extends RefCounted
## Die Lage der Würfelreihe in der Grube: im oberen Teil des Schachts, damit der Turm darunter zu sehen bleibt, und
## ein Stück höher, wenn Datenblatt oder Karte den Boden brauchen. EIN Schreiber (seat): erst der Zustand, dann die Fahrt; die Würfel behalten ihre Größe.

const CENTER_X := 5.9
const RAISED_X := 6.4
const SHIFT_TIME := 0.28

var raised := false
var _tween: Tween

static func x_of(up: bool) -> float:
	return DicePit.PIT_CENTER.x + (RAISED_X if up else CENTER_X)

func row_x() -> float:
	return x_of(raised)

## Fährt die ruhenden (eingefrorenen) Körper an die Reihe von want; hard setzt sofort. true = gewechselt.
func seat(want: bool, bodies: Array, host: Node, hard := false) -> bool:
	if want == raised and not hard:
		return false
	raised = want
	if _tween != null and _tween.is_valid():
		_tween.kill()
	var x := row_x()
	var moving: Array[Node3D] = []
	for body: Node3D in bodies:
		if body is RigidBody3D and not (body as RigidBody3D).freeze:
			continue
		moving.append(body)
	if hard or moving.is_empty() or host == null:
		for body in moving:
			body.global_position.x = x
		return true
	_tween = host.create_tween().set_parallel(true)
	for body in moving:
		_tween.tween_property(body, "global_position:x", x, SHIFT_TIME) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	return true

func busy() -> bool:
	return _tween != null and _tween.is_valid() and _tween.is_running()

## Ein Klick springt ans Ende.
func finish() -> void:
	if busy():
		_tween.custom_step(60.0)
