class_name BossString
extends RefCounted
## Der BOSS: eine einzige Kette fester Länge. Was der Hub an Lampen hat, brennt vom oberen Ende her, die Summe aller Hände
## wächst vom unteren. Treffen sie sich, ist er besiegt. Rein.

var length: int
## Lampen aus dem Hub.
var gold: int
## Summe aller Hände.
var value := 0.0

func _init(lamps: int, from_hub := 0) -> void:
	length = lamps
	gold = from_hub

func copy() -> BossString:
	var out := BossString.new(length, gold)
	out.value = value
	return out

## Lampen, die bis jetzt erreicht sind, höchstens alle.
func reached() -> int:
	return mini(length, gold + BitTower.length_of(value))

func beaten() -> bool:
	return gold + BitTower.length_of(value) >= length

## Brennende Lampen aus den Händen, soweit sie nicht unter Gold liegen.
func lit() -> int:
	return BitTower.lit_in(value, maxi(0, length - gold))

## Schreibt eine Hand; Beleg {points, before, after, torn, steps, length, gold, beaten}.
func write(points: float) -> Dictionary:
	points = BitTower.clean(points)
	var before := value
	value = minf(value + points, BitTower.MAX_POINTS)
	return {"points": points, "before": before, "after": value, "torn": 0, "steps": [] as Array[Dictionary],
		"length": length, "gold": gold, "beaten": beaten()}
