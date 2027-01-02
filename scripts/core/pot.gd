class_name Pot
extends RefCounted
## Der Topf der Etappe: die abgerissene Beute, bis die Etappe endet und sie heimgeht. Rein;
## was beim Nehmen wohin geht, bucht GameRun.

## Stücke (PotPrize: kind, tier, pack | part | charm | amount) in der Folge, in der sie fielen.
var loot: Array[Dictionary] = []

func add_loot(item: Dictionary) -> void:
	if not item.is_empty():
		loot.append(item)

## Leert die Beute; liefert, was lag.
func clear_loot() -> Array[Dictionary]:
	var out := loot.duplicate()
	loot = []
	return out

func has_loot(item: Dictionary) -> bool:
	return loot_index(item) >= 0

## Nimmt genau dieses Stück heraus; false = es liegt nicht da.
func take_loot(item: Dictionary) -> bool:
	var at := loot_index(item)
	if at < 0:
		return false
	loot.remove_at(at)
	return true

## Platz genau dieses Stücks (-1 = es liegt nicht da).
func loot_index(item: Dictionary) -> int:
	for i in loot.size():
		if is_same(loot[i], item):
			return i
	return -1

