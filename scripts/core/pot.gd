class_name Pot
extends RefCounted
## Der EINE Topf (docs/plan_topf_kristalle.md): Kristalle je Sorte, ganze Stations-Münzen und der
## Faktor aus stehen gelassenen Runden. Rein; was beim Nehmen wohin geht, bucht GameRun.

const WARE_MONEY := "money"
const WARE_ENERGY := "energy"
const WARE_GOODS := "goods"
## Die Sorten der Kristalle; die Münze ist keine Sorte, sie liegt ganz im Topf.
const WARES: Array[String] = [WARE_MONEY, WARE_ENERGY, WARE_GOODS]
const COIN := "coin"
## Jeder Kristall einer Einzahlung zieht seine Sorte selbst (Prozent); COIN = er ist eine ganze Münze.
const DRAW_CHANCE := {WARE_MONEY: 50, WARE_ENERGY: 28, WARE_GOODS: 20, COIN: 2}
const DRAW_ORDER: Array[String] = [WARE_MONEY, WARE_ENERGY, WARE_GOODS, COIN]
## Kristalle je ganzem Stück ($1, 1 Energie, 1 Stempel oder Modul). [V]
const PRICE := {WARE_MONEY: 2, WARE_ENERGY: 4, WARE_GOODS: 12}
const ROLL_MIN := 2
const ROLL_MAX := 5
## Faktor = 1 + KEEP_GAIN × keeps, höchstens MAX_KEEPS (×3).
const KEEP_GAIN := 0.5
const MAX_KEEPS := 4
## Ein Stück Ware ist zur Hälfte Stempel, zur Hälfte Modul (gewürfelt beim Nehmen).
const GOODS_STAMP_CHANCE := 0.5
## Rundungs-Spiel gegen 2,4 = 2,3999…
const EPS := 0.000001

var crystals := {WARE_MONEY: 0, WARE_ENERGY: 0, WARE_GOODS: 0}
## Ganze Stations-Münzen: ein Fumble zerschlägt sie nicht, NEHMEN nimmt alle.
var coins := 0
var keeps := 0

func factor() -> float:
	return 1.0 + KEEP_GAIN * float(keeps)

static func factor_of(keep_count: int) -> float:
	return 1.0 + KEEP_GAIN * float(clampi(keep_count, 0, MAX_KEEPS))

## Kristalle einer Einzahlung bei diesem Wurf: aufgerundet (Münzen zählen mit).
static func amount_for(roll: int, number: int, p_factor: float, bonus: float) -> int:
	return ceili(float(roll) * float(number) * p_factor * (1.0 + bonus) - EPS)

## Kleinste und größte Zahl Kristalle, die Überladung number bringen kann.
static func range_for(number: int, p_factor: float, bonus := 0.0) -> Vector2i:
	return Vector2i(amount_for(ROLL_MIN, number, p_factor, bonus), amount_for(ROLL_MAX, number, p_factor, bonus))

## Die Sorte EINES Kristalls (oder COIN).
static func draw_kind(rng: RandomNumberGenerator = null) -> String:
	var total := 0
	for kind in DRAW_ORDER:
		total += int(DRAW_CHANCE[kind])
	var roll := (rng.randi_range(1, total) if rng != null else randi_range(1, total))
	for kind in DRAW_ORDER:
		roll -= int(DRAW_CHANCE[kind])
		if roll <= 0:
			return kind
	return WARE_MONEY

## Legt Überladung number ein; jeder Kristall zieht seine Sorte, etwa jeder fünfzigste ist eine Münze.
## {number, amount, roll, added: {Sorte → int}, coins}.
func deposit(number: int, p_factor: float, bonus := 0.0, rng: RandomNumberGenerator = null) -> Dictionary:
	var roll := (rng.randi_range(ROLL_MIN, ROLL_MAX) if rng != null else randi_range(ROLL_MIN, ROLL_MAX))
	var amount := amount_for(roll, number, p_factor, bonus)
	var added := empty_crystals()
	var minted := 0
	for i in amount:
		var kind := draw_kind(rng)
		if kind == COIN:
			minted += 1
		else:
			added[kind] = int(added[kind]) + 1
	for ware in WARES:
		crystals[ware] = int(crystals[ware]) + int(added[ware])
	coins += minted
	return {"number": number, "amount": amount, "roll": roll, "added": added, "coins": minted}

static func empty_crystals() -> Dictionary:
	return {WARE_MONEY: 0, WARE_ENERGY: 0, WARE_GOODS: 0}

## Zerstört share jeder Sorte (abgerundet behalten); Münzen bleiben. Liefert den Verlust je Sorte.
func shatter(share: float) -> Dictionary:
	var lost := empty_crystals()
	share = clampf(share, 0.0, 1.0)
	for ware in WARES:
		var n := int(crystals[ware])
		var kept := int(floor(float(n) * (1.0 - share) + EPS))
		lost[ware] = n - kept
		crystals[ware] = kept
	return lost

## Senkt den Faktor um so viele halbe Schritte, nie unter ×1.
func lower(steps: int) -> void:
	keeps = clampi(keeps - steps, 0, MAX_KEEPS)

func keep() -> void:
	keeps = mini(keeps + 1, MAX_KEEPS)

## Ganze Stücke je Sorte aus den Kristallen samt bonus (Anteil obendrauf).
func pieces(bonus := 0.0) -> Dictionary:
	var out := empty_crystals()
	for ware in WARES:
		out[ware] = _boosted(ware, bonus) / int(PRICE[ware])
	return out

func _boosted(ware: String, bonus: float) -> int:
	return int(floor(float(crystals[ware]) * (1.0 + maxf(bonus, 0.0)) + EPS))

## Kristalle, die nach dem Nehmen liegen blieben (samt bonus).
func left_after(bonus := 0.0) -> int:
	var n := 0
	for ware in WARES:
		n += _boosted(ware, bonus) % int(PRICE[ware])
	return n

## Wandelt je Sorte die ganzen Stücke um, der Rest bleibt; alle Münzen gehen mit, der Faktor fällt auf ×1.
func take(bonus := 0.0) -> Dictionary:
	var got := empty_crystals()
	var left := empty_crystals()
	for ware in WARES:
		var boosted := _boosted(ware, bonus)
		var price := int(PRICE[ware])
		got[ware] = boosted / price
		left[ware] = boosted - int(got[ware]) * price
		crystals[ware] = left[ware]
	var taken_coins := coins
	coins = 0
	keeps = 0
	return {"pieces": got, "left": left.duplicate(), "coins": taken_coins}

## Leert die Kristalle; liefert, was lag. Münzen und Faktor bleiben.
func clear() -> Dictionary:
	var out := crystals.duplicate()
	crystals = empty_crystals()
	return out

## Zahl der Kristalle (ohne Münzen).
func total() -> int:
	var n := 0
	for ware in WARES:
		n += int(crystals[ware])
	return n

func is_empty() -> bool:
	return total() <= 0 and coins <= 0
