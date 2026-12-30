class_name Pot
extends RefCounted
## Der Topf der Etappe (docs/plan_drei_akte.md): die Beute, die in der Grube liegt, bis die Etappe endet. Rein;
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

## Die Stücke, die ein Fumble treffen kann: alle ohne die safe seltensten (bei Gleichstand ist das ältere sicher).
func exposed(safe: int) -> Array[Dictionary]:
	var out := loot.duplicate()
	for i in mini(safe, loot.size()):
		var best := 0
		for k in range(1, out.size()):
			if int(out[k]["tier"]) > int(out[best]["tier"]):
				best = k
		out.remove_at(best)
	return out

## Zerstört count zufällige Stücke, nie eines der safe seltensten; liefert die verlorenen.
func shatter_loot(count: int, rng: RandomNumberGenerator = null, safe := 0) -> Array[Dictionary]:
	var lost: Array[Dictionary] = []
	var open := exposed(safe)
	for i in clampi(count, 0, open.size()):
		var at := (rng.randi_range(0, open.size() - 1) if rng != null else randi_range(0, open.size() - 1))
		lost.append(open[at])
		take_loot(open[at])
		open.remove_at(at)
	return lost
