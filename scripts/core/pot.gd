class_name Pot
extends RefCounted
## Der EINE Topf (docs/plan_apparate_und_topf.md, Abschnitt 3): Inhalt, Reihe und die vorab
## gezogene nächste Ware. Rein; was beim Auszahlen wohin geht, bucht GameRun.

const WARE_MONEY := "money"
const WARE_ENERGY := "energy"
const WARE_COIN := "coin"
const WARE_GOODS := "goods"
## Zug-Reihenfolge und Chancen in Prozent.
const WARES: Array[String] = [WARE_MONEY, WARE_ENERGY, WARE_COIN, WARE_GOODS]
const WARE_CHANCE := {WARE_MONEY: 69, WARE_ENERGY: 13, WARE_COIN: 10, WARE_GOODS: 8}
## Wert je Stück; Geld zählt in Dollar, Wert 1 = MONEY_PER_VALUE Dollar.
const WARE_PRICE := {WARE_MONEY: 1.0 / 2.0, WARE_ENERGY: 1.0, WARE_COIN: 4.0, WARE_GOODS: 4.0}
const MONEY_PER_VALUE := 2
## Die Reihe: ×1 + Schritte × Zuwachs, höchstens so viele Schritte.
const STEP_GAIN := 0.2
const MAX_STEPS := 10
## Ein Stück Ware ist zur Hälfte Stempel, zur Hälfte Modul.
const GOODS_STAMP_CHANCE := 0.5
## Rundungs-Spiel gegen 2,4 = 2,3999…
const EPS := 0.000001

var money := 0
var energy := 0
var coins := 0
var packs: Array[Pack] = []
var parts: Array[ComboPart] = []
var steps := 0
var next_ware := WARE_MONEY

func streak(step_gain := STEP_GAIN) -> float:
	return 1.0 + float(steps) * step_gain

## Ein Schritt mehr, bis zum Deckel.
func raise_streak() -> void:
	steps = mini(steps + 1, MAX_STEPS)

static func value_of(number: int, streak_value: float) -> float:
	return float(number) * streak_value

## Ob der Wert diese Ware deckt (Geld immer).
static func covers(ware: String, value: float) -> bool:
	return value + EPS >= float(WARE_PRICE[ware])

## Was Überladung number bei dieser Reihe brächte: {ware, count, money}.
func preview(number: int, streak_value: float) -> Dictionary:
	return _split(next_ware, value_of(number, streak_value))

static func _split(ware: String, value: float) -> Dictionary:
	if not covers(ware, value):
		ware = WARE_MONEY
	if ware == WARE_MONEY:
		return {"ware": ware, "count": 0, "money": int(floor(value * MONEY_PER_VALUE + EPS))}
	var price: float = WARE_PRICE[ware]
	var count := int(floor(value / price + EPS))
	var rest := maxf(0.0, value - float(count) * price)
	return {"ware": ware, "count": count, "money": int(floor(rest * MONEY_PER_VALUE + EPS))}

## Zieht die nächste Ware vorab, nur unter denen, die der Wert der Überladung number deckt.
func draw_next(number: int, streak_value: float, rng: RandomNumberGenerator = null) -> String:
	var value := value_of(number, streak_value)
	var total := 0
	for ware in WARES:
		if covers(ware, value):
			total += int(WARE_CHANCE[ware])
	var roll := (rng.randi_range(1, total) if rng != null else randi_range(1, total))
	next_ware = WARE_MONEY
	for ware in WARES:
		if not covers(ware, value):
			continue
		roll -= int(WARE_CHANCE[ware])
		if roll <= 0:
			next_ware = ware
			break
	return next_ware

## Legt Überladung number ein und zieht die Ware der nächsten. Beleg wie überall.
func deposit(number: int, streak_value: float, rng: RandomNumberGenerator = null) -> Dictionary:
	var value := value_of(number, streak_value)
	var split := _split(next_ware, value)
	var receipt := empty_receipt()
	receipt["number"] = number
	receipt["value"] = value
	receipt["ware"] = split["ware"]
	receipt["money"] = int(split["money"])
	var count := int(split["count"])
	match String(split["ware"]):
		WARE_ENERGY:
			receipt["energy"] = count
		WARE_COIN:
			receipt["coins"] = count
		WARE_GOODS:
			for i in count:
				if (rng.randf() if rng != null else randf()) < GOODS_STAMP_CHANCE:
					(receipt["packs"] as Array[Pack]).append(Pack.roll_engraving_pack(Pack.TIER_NORMAL, rng))
				else:
					(receipt["parts"] as Array[ComboPart]).append(ComboPart.roll_shop(rng).instantiate())
	_add(receipt)
	draw_next(number + 1, streak_value, rng)
	return receipt

static func empty_receipt() -> Dictionary:
	return {"number": 0, "value": 0.0, "ware": "", "money": 0, "energy": 0, "coins": 0,
		"packs": [] as Array[Pack], "parts": [] as Array[ComboPart]}

func _add(receipt: Dictionary) -> void:
	money += int(receipt["money"])
	energy += int(receipt["energy"])
	coins += int(receipt["coins"])
	packs.append_array(receipt["packs"])
	parts.append_array(receipt["parts"])

## Verliert share von Geld und Energie (abgerundet behalten), jedes Stück mit dieser Chance.
## Liefert den VERLUST als Beleg.
func halve(rng: RandomNumberGenerator = null, share := 0.5) -> Dictionary:
	var lost := empty_receipt()
	share = clampf(share, 0.0, 1.0)
	lost["money"] = money - int(floor(float(money) * (1.0 - share) + EPS))
	lost["energy"] = energy - int(floor(float(energy) * (1.0 - share) + EPS))
	money -= int(lost["money"])
	energy -= int(lost["energy"])
	var kept_coins := 0
	for i in coins:
		if _roll(rng) >= share:
			kept_coins += 1
	lost["coins"] = coins - kept_coins
	coins = kept_coins
	var kept_packs: Array[Pack] = []
	for pack in packs:
		if _roll(rng) >= share:
			kept_packs.append(pack)
		else:
			(lost["packs"] as Array[Pack]).append(pack)
	packs = kept_packs
	var kept_parts: Array[ComboPart] = []
	for part in parts:
		if _roll(rng) >= share:
			kept_parts.append(part)
		else:
			(lost["parts"] as Array[ComboPart]).append(part)
	parts = kept_parts
	return lost

static func _roll(rng: RandomNumberGenerator) -> float:
	return rng.randf() if rng != null else randf()

## Leert den Topf; liefert den ganzen Inhalt als Beleg. Die Reihe bleibt.
func clear() -> Dictionary:
	var out := empty_receipt()
	out["money"] = money
	out["energy"] = energy
	out["coins"] = coins
	(out["packs"] as Array[Pack]).append_array(packs)
	(out["parts"] as Array[ComboPart]).append_array(parts)
	money = 0
	energy = 0
	coins = 0
	packs = []
	parts = []
	return out

## Geld ÷ MONEY_PER_VALUE + Energie + der Preis je Münze, Stempel und Modul.
func worth() -> float:
	return float(money) / float(MONEY_PER_VALUE) + float(energy) \
		+ float(WARE_PRICE[WARE_COIN]) * float(coins + packs.size() + parts.size())

func is_empty() -> bool:
	return money <= 0 and energy <= 0 and coins <= 0 and packs.is_empty() and parts.is_empty()
