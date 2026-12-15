class_name BetCardStack
extends Node3D
## Der Gewinn einer Stempel-Wette in ihrer Grube: JEDER Stempel liegt als Riegel quer da (freies
## Ende Bild-rechts), nebeneinander längs des Plots; reicht der Platz nicht, gefächert übereinander.
## Der Ursprung ist der Glaspunkt des Plots - die Hebebühne fährt sie als EINEN Körper.

## Luft zwischen zwei Riegeln nebeneinander (Welt).
const SIDE_AIR := 0.3
## Wie weit ein Riegel den nächsten gefächert höchstens freigibt (Anteil seiner Länge).
const FAN_MAX_SHARE := 0.35
## Luft zwischen zwei gefächerten Riegeln über ihrer Dicke.
const LAYER_AIR := 0.04

var cards: Array[StampStick] = []
var packs: Array[Pack] = []

func _init() -> void:
	name = "BetCardStack"

## Baut je Paket seinen Riegel; fan_span = die Plot-Länge in Welt (Bild-waagerecht = +Z).
func setup(card_packs: Array[Pack], fan_span: float) -> void:
	packs = card_packs.duplicate()
	for child in get_children():
		child.free()
	cards.clear()
	for pack in packs:
		var stick := StampStick.new()
		add_child(stick)
		stick.setup(pack, true)
		cards.append(stick)
	var count := cards.size()
	if count == 0:
		return
	var length := StampStick.LENGTH
	var total := length * float(count)
	var side_by_side := total + SIDE_AIR * float(count - 1) <= fan_span or count == 1
	var step := 0.0
	if not side_by_side and count > 1:
		step = clampf((fan_span - length) / float(count - 1), 0.0, length * FAN_MAX_SHARE)
	var cursor := -(total + SIDE_AIR * float(count - 1)) * 0.5
	var across := StampStick.basis_across()
	for i in count:
		var z := cursor + length * 0.5 if side_by_side \
			else (float(i) - float(count - 1) * 0.5) * step
		var lift := 0.0 if side_by_side else float(i) * (StampStick.THICK + LAYER_AIR)
		cards[i].transform = Transform3D(across, Vector3(0.0, lift, z) + across * Vector3(-length * 0.5, 0.0, 0.0))
		cursor += length + SIDE_AIR

## Die Mitte eines Riegels (lokal zum Stapel).
func card_center(i: int) -> Vector3:
	var stick := cards[i]
	return stick.position + stick.basis * Vector3(StampStick.LENGTH * 0.5, 0.0, 0.0)

## Liegen die Riegel nebeneinander (sonst gefächert)?
func side_by_side() -> bool:
	for i in cards.size():
		for k in range(i + 1, cards.size()):
			if absf(cards[i].position.y - cards[k].position.y) > 0.001:
				return false
	return true

## Wie hoch der Stapel über dem Glas aufragt - der Schacht muß ihn ganz schlucken.
func body_height() -> float:
	var top := 0.0
	for stick in cards:
		top = maxf(top, stick.position.y)
	return top + StampStick.THICK

func seat_hard(at: Vector3) -> void:
	global_position = at

func materialize() -> void:
	for stick in cards:
		stick.materialize()

func flare() -> void:
	for stick in cards:
		stick.set_hovered(true)
	if not is_inside_tree():
		return
	get_tree().create_timer(0.5).timeout.connect(func() -> void:
		for stick in cards:
			if is_instance_valid(stick):
				stick.set_hovered(false))

func set_hovered(on: bool) -> void:
	for stick in cards:
		stick.set_hovered(on)
