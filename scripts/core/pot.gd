class_name Pot
extends RefCounted
## Der EINE Topf (docs/plan_gems.md): Gems je Stückelung und die Beute. Rein; was beim Nehmen
## wohin geht, bucht GameRun.

## Stückelungen 2-5-10 in drei Größen; der 5000er entsteht nur durch Verschmelzen.
const DENOMS: Array[int] = [1, 2, 5, 10, 20, 50, 100, 200, 500, 1000, 5000]
const SIZE_SMALL := 0
const SIZE_MEDIUM := 1
const SIZE_LARGE := 2
const SIZE_PRISM := 3
const SIZE_OF := {1: SIZE_SMALL, 2: SIZE_SMALL, 5: SIZE_SMALL, 10: SIZE_SMALL, 20: SIZE_MEDIUM,
	50: SIZE_MEDIUM, 100: SIZE_MEDIUM, 200: SIZE_LARGE, 500: SIZE_LARGE, 1000: SIZE_LARGE, 5000: SIZE_PRISM}
## Farbe = Ziffer: weiß 1, saphir 2, gold 5, pink 10, prismatisch 5000.
const COLOR_WHITE := 0
const COLOR_SAPPHIRE := 1
const COLOR_GOLD := 2
const COLOR_PINK := 3
const COLOR_PRISM := 4
const COLOR_OF := {1: COLOR_WHITE, 2: COLOR_SAPPHIRE, 5: COLOR_GOLD, 10: COLOR_PINK, 20: COLOR_SAPPHIRE,
	50: COLOR_GOLD, 100: COLOR_PINK, 200: COLOR_SAPPHIRE, 500: COLOR_GOLD, 1000: COLOR_PINK, 5000: COLOR_PRISM}
## Jedes Stück zieht seine Größe (Prozent klein/mittel/groß), dann seine Farbe darin. [U]
const SIZE_WEIGHTS: Array[int] = [94, 5, 1]
const SIZE_DENOMS: Array = [[1, 2, 5, 10], [20, 50, 100], [200, 500, 1000]]
const COLOR_WEIGHTS: Array = [[70, 18, 8, 4], [70, 22, 8], [70, 22, 8]]
## Kein Stück ist mehr wert als ein Fünftel der Einzahlung.
const MAX_PIECE_SHARE := 5
## So viele Stücke dürfen liegen; darüber verschmelzen die kleinsten wertgleich.
const GEM_CAP := 10000
## Tausch von unten nach oben: [Stückelung, Zahl, wird zu].
const FUSES: Array = [[1, 2, 2], [2, 5, 10], [5, 2, 10], [10, 2, 20], [20, 5, 100], [50, 2, 100],
	[100, 2, 200], [200, 5, 1000], [500, 2, 1000], [1000, 5, 5000]]
## Einzahlung je Hand: 100 · log10(1 + K · Punkte/Ziel), mindestens GEM_MIN. [U]
const GEM_SCALE := 100.0
const GEM_K := 4.0  # Hände je Runde: r misst die Hand an ihrem Anteil am Ziel.
const GEM_MIN := 1
const GEM_JITTER := 0.1
## Höchstes Verhältnis vor dem log: INF und 1e308 bleiben endlich.
const RATIO_CAP := 1e300
## Rundungs-Spiel gegen 2,4 = 2,3999…
const EPS := 0.000001

var gems := empty_gems()
## Geprägte Stücke (PotPrize: kind, tier, pack | part | charm), die bis zum Boss im Topf liegen.
var loot: Array[Dictionary] = []

## Rohwert einer Hand vor Gewinn und Zufall: 100 · log10(1 + K · r), r geklemmt.
static func hand_worth(points: float, goal: float) -> float:
	var r := points / maxf(goal, 1.0) if not is_nan(points) else 0.0
	r = clampf(r, 0.0, RATIO_CAP) if not is_inf(r) else (RATIO_CAP if r > 0.0 else 0.0)
	return GEM_SCALE * log(1.0 + GEM_K * r) / log(10.0)

## Wert einer Hand: Rohwert × gain × Zufall(1 ± GEM_JITTER), gerundet, nie unter GEM_MIN.
static func hand_value(points: float, goal: float, gain: float, roll := 1.0) -> int:
	return maxi(GEM_MIN, roundi(hand_worth(points, goal) * maxf(gain, 0.0) * roll))

static func empty_gems() -> Dictionary:
	var out := {}
	for d in DENOMS:
		out[d] = 0
	return out

## Wert eines Haufens Stückelung → Zahl.
static func value_of(counts: Dictionary) -> int:
	var n := 0
	for d in DENOMS:
		n += int(counts.get(d, 0)) * d
	return n

static func count_of(counts: Dictionary) -> int:
	var n := 0
	for d in DENOMS:
		n += int(counts.get(d, 0))
	return n

static func _pick(weights: Array, rng: RandomNumberGenerator) -> int:
	var total := 0
	for w in weights:
		total += int(w)
	var roll := (rng.randi_range(1, total) if rng != null else randi_range(1, total))
	for i in weights.size():
		roll -= int(weights[i])
		if roll <= 0:
			return i
	return 0

## Stückelt value (Summe EXAKT): Größe 94/5/1, dann Farbe; zu große Stücke fallen auf die nächstkleinere
## Stufe. Nie ein 5000er. Stückelung → Zahl.
static func split(value: int, rng: RandomNumberGenerator = null) -> Dictionary:
	var out := empty_gems()
	var rest := maxi(value, 0)
	var top := maxi(1, value / MAX_PIECE_SHARE)
	while rest > 0:
		var size := _pick(SIZE_WEIGHTS, rng)
		var d: int = SIZE_DENOMS[size][_pick(COLOR_WEIGHTS[size], rng)]
		var i := DENOMS.find(d)
		while i > 0 and (DENOMS[i] > top or DENOMS[i] > rest):
			i -= 1
		d = DENOMS[i]
		out[d] = int(out[d]) + 1
		rest -= d
	return out

func _add(counts: Dictionary) -> void:
	for d in DENOMS:
		gems[d] = int(gems[d]) + int(counts.get(d, 0))

## Legt value neu gestückelt ein; liefert die Stücke.
func add_value(value: int, rng: RandomNumberGenerator = null) -> Dictionary:
	var added := split(value, rng)
	_add(added)
	return added

## Einzahlung eines Werts: {value, added: {Stückelung → int}, fused}.
func deposit_value(value: int, rng: RandomNumberGenerator = null) -> Dictionary:
	var added := add_value(value, rng)
	var fused := fuse()
	return {"value": maxi(value, 0), "added": added, "fused": fused}

## Über GEM_CAP Stücken tauscht der Topf von unten nach oben wertgleich. true = es wurde getauscht.
func fuse() -> bool:
	var changed := false
	var progress := true
	while total() > GEM_CAP and progress:
		progress = false
		for rule: Array in FUSES:
			var over := total() - GEM_CAP
			if over <= 0:
				break
			var from := int(rule[0])
			var n := int(rule[1])
			var swaps := mini(int(gems[from]) / n, ceili(float(over) / float(n - 1)))
			if swaps <= 0:
				continue
			gems[from] = int(gems[from]) - swaps * n
			gems[int(rule[2])] = int(gems[int(rule[2])]) + swaps
			progress = true
			changed = true
	return changed

## Zerstört share der Stücke (abgerundet behalten), je Stück zufällig über alle Stückelungen.
## Liefert den Verlust je Stückelung.
func shatter(share: float, rng: RandomNumberGenerator = null) -> Dictionary:
	var lost := empty_gems()
	var n := total()
	var kept := int(floor(float(n) * (1.0 - clampf(share, 0.0, 1.0)) + EPS))
	for i in n - kept:
		var left := total()
		var pick := (rng.randi_range(0, left - 1) if rng != null else randi_range(0, left - 1))
		for d in DENOMS:
			pick -= int(gems[d])
			if pick < 0:
				gems[d] = int(gems[d]) - 1
				lost[d] = int(lost[d]) + 1
				break
	return lost

func value() -> int:
	return value_of(gems)

## Wert samt bonus (Snapshot), abgerundet.
func value_with(bonus := 0.0) -> int:
	return int(floor(float(value()) * (1.0 + maxf(bonus, 0.0)) + EPS))

## Nimmt genau amount heraus: große Stücke zuerst, das kleinste zu große wird gewechselt.
## {taken, change} je Stückelung ({} = so viel liegt nicht, nichts gebucht).
func withdraw(amount: int, rng: RandomNumberGenerator = null) -> Dictionary:
	if amount < 0 or amount > value():
		return {}
	var taken := empty_gems()
	var rest := amount
	for i in range(DENOMS.size() - 1, -1, -1):
		var d := DENOMS[i]
		var n := mini(int(gems[d]), rest / d)
		taken[d] = n
		gems[d] = int(gems[d]) - n
		rest -= n * d
	var change := empty_gems()
	if rest > 0:
		for d in DENOMS:
			if int(gems[d]) > 0:
				gems[d] = int(gems[d]) - 1
				taken[d] = int(taken[d]) + 1
				change = add_value(d - rest, rng)
				break
	return {"taken": taken, "change": change}

func add_loot(item: Dictionary) -> void:
	if not item.is_empty():
		loot.append(item)

## Leert die Beute; liefert, was lag.
func clear_loot() -> Array[Dictionary]:
	var out := loot.duplicate()
	loot = []
	return out

func has_loot(item: Dictionary) -> bool:
	return _loot_index(item) >= 0

## Nimmt genau dieses Stück heraus; false = es liegt nicht da.
func take_loot(item: Dictionary) -> bool:
	var at := _loot_index(item)
	if at < 0:
		return false
	loot.remove_at(at)
	return true

func _loot_index(item: Dictionary) -> int:
	for i in loot.size():
		if is_same(loot[i], item):
			return i
	return -1

## Zerstört count zufällige Stücke (höchstens alle); liefert die verlorenen.
func shatter_loot(count: int, rng: RandomNumberGenerator = null) -> Array[Dictionary]:
	var lost: Array[Dictionary] = []
	for i in clampi(count, 0, loot.size()):
		var at := (rng.randi_range(0, loot.size() - 1) if rng != null else randi_range(0, loot.size() - 1))
		lost.append(loot[at])
		loot.remove_at(at)
	return lost

## Leert die Gems; liefert, was lag. Die Beute bleibt.
func clear() -> Dictionary:
	var out := gems.duplicate()
	gems = empty_gems()
	return out

## Zahl der Stücke.
func total() -> int:
	return count_of(gems)

func is_empty() -> bool:
	return total() <= 0
