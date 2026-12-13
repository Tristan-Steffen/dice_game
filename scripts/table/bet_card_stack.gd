class_name BetCardStack
extends Node3D
## Der Gewinn einer Stempel-Wette in ihrer Grube: JEDER Stempel liegt einzeln da, 1:1 wie
## im Lager, nebeneinander längs des Plots; reicht der Platz nicht, gefächert übereinander.
## Der Ursprung ist der Glaspunkt des Plots - die Hebebühne fährt sie als EINEN Körper.

## Luft zwischen zwei Stempeln nebeneinander (Welt).
const SIDE_AIR := 0.3
## Wie weit ein Stempel den nächsten gefächert höchstens freigibt (Anteil seiner Länge).
const FAN_MAX_SHARE := 0.35
## Luft zwischen zwei gefächerten Stempeln über ihrer Dicke.
const LAYER_AIR := 0.04

var cards: Array[StampBody] = []
var packs: Array[Pack] = []

func _init() -> void:
	name = "BetCardStack"

## Baut je Paket seinen Stempel; fan_span = die Plot-Länge in Welt (Bild-waagerecht = +Z).
func setup(card_packs: Array[Pack], fan_span: float) -> void:
	packs = card_packs.duplicate()
	for child in get_children():
		child.free()
	cards.clear()
	var lengths: Array[float] = []
	var total := 0.0
	for pack in packs:
		var stamp := StampBody.new()
		add_child(stamp)
		stamp.setup(pack)
		stamp.set_state(StampBody.STATE_LOOSE)
		cards.append(stamp)
		var foot := stamp.footprint_local()
		lengths.append(foot.size.y)
		total += foot.size.y
	var count := cards.size()
	if count == 0:
		return
	var side_by_side := total + SIDE_AIR * float(count - 1) <= fan_span or count == 1
	var step := 0.0
	if not side_by_side and count > 1:
		var longest: float = lengths.max()
		step = clampf((fan_span - longest) / float(count - 1), 0.0, longest * FAN_MAX_SHARE)
	var cursor := -(total + SIDE_AIR * float(count - 1)) * 0.5
	for i in count:
		var stamp := cards[i]
		var z := cursor + lengths[i] * 0.5 if side_by_side \
			else (float(i) - float(count - 1) * 0.5) * step
		var lift := 0.0 if side_by_side else float(i) * (StampBody.body_height() + LAYER_AIR)
		stamp.position = stamp.origin_centered(Vector3(0.0, lift, z))
		cursor += lengths[i] + SIDE_AIR

## Liegen die Stempel nebeneinander (sonst gefächert)?
func side_by_side() -> bool:
	for i in cards.size():
		for k in range(i + 1, cards.size()):
			if absf(cards[i].position.y - cards[k].position.y) > 0.001:
				return false
	return true

## Wie hoch der Stapel über dem Glas aufragt - der Schacht muß ihn ganz schlucken.
func body_height() -> float:
	var top := 0.0
	for stamp in cards:
		top = maxf(top, stamp.position.y)
	return top + StampBody.body_height()

func seat_hard(at: Vector3) -> void:
	global_position = at

func materialize() -> void:
	for stamp in cards:
		stamp.materialize()

func flare() -> void:
	for stamp in cards:
		stamp.flare()

func set_hovered(on: bool) -> void:
	for stamp in cards:
		stamp.set_hovered(on)
