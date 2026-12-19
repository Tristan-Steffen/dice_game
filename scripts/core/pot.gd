class_name Pot
extends RefCounted
## Der EINE Topf (docs/plan_topf_buendel.md): Kristalle je Stufe und der Faktor aus den
## geschafften Runden der Etappe. Rein; was beim Nehmen wohin geht, bucht GameRun.

const TIER_PLAIN := "plain"
const TIER_RARE := "rare"
const TIER_JACKPOT := "jackpot"
const TIERS: Array[String] = [TIER_PLAIN, TIER_RARE, TIER_JACKPOT]
## Wert-Punkte je Kristall. [V]
const VALUE := {TIER_PLAIN: 1, TIER_RARE: 3, TIER_JACKPOT: 10}
## Jeder Kristall zieht seine Stufe selbst (Prozent). [V]
const DRAW_CHANCE := {TIER_PLAIN: 88, TIER_RARE: 10, TIER_JACKPOT: 2}
const ROLL_MIN := 2
const ROLL_MAX := 5
## Faktor = 1 + KEEP_GAIN × keeps, höchstens MAX_KEEPS (×3).
const KEEP_GAIN := 0.5
const MAX_KEEPS := 4
## Rundungs-Spiel gegen 2,4 = 2,3999…
const EPS := 0.000001

var crystals := empty_crystals()
var keeps := 0

func factor() -> float:
	return 1.0 + KEEP_GAIN * float(keeps)

static func factor_of(keep_count: int) -> float:
	return 1.0 + KEEP_GAIN * float(clampi(keep_count, 0, MAX_KEEPS))

## Kristalle einer Einzahlung bei diesem Wurf: aufgerundet.
static func amount_for(roll: int, number: int, p_factor: float, bonus: float) -> int:
	return ceili(float(roll) * float(number) * p_factor * (1.0 + bonus) - EPS)

## Kleinste und größte Zahl Kristalle, die Überladung number bringen kann.
static func range_for(number: int, p_factor: float, bonus := 0.0) -> Vector2i:
	return Vector2i(amount_for(ROLL_MIN, number, p_factor, bonus), amount_for(ROLL_MAX, number, p_factor, bonus))

## Die Stufe EINES Kristalls.
static func draw_tier(rng: RandomNumberGenerator = null) -> String:
	var total := 0
	for tier in TIERS:
		total += int(DRAW_CHANCE[tier])
	var roll := (rng.randi_range(1, total) if rng != null else randi_range(1, total))
	for tier in TIERS:
		roll -= int(DRAW_CHANCE[tier])
		if roll <= 0:
			return tier
	return TIER_PLAIN

static func empty_crystals() -> Dictionary:
	return {TIER_PLAIN: 0, TIER_RARE: 0, TIER_JACKPOT: 0}

## Wert eines Haufens Stufe → Zahl.
static func value_of(counts: Dictionary) -> int:
	var n := 0
	for tier in TIERS:
		n += int(counts.get(tier, 0)) * int(VALUE[tier])
	return n

## Legt count neu gezogene Kristalle ein; liefert sie je Stufe.
func add_drawn(count: int, rng: RandomNumberGenerator = null) -> Dictionary:
	var added := empty_crystals()
	for i in maxi(count, 0):
		var tier := draw_tier(rng)
		added[tier] = int(added[tier]) + 1
	for tier in TIERS:
		crystals[tier] = int(crystals[tier]) + int(added[tier])
	return added

## Legt Überladung number ein; jeder Kristall zieht seine Stufe. {number, amount, roll, added: {Stufe → int}}.
func deposit(number: int, p_factor: float, bonus := 0.0, rng: RandomNumberGenerator = null) -> Dictionary:
	var roll := (rng.randi_range(ROLL_MIN, ROLL_MAX) if rng != null else randi_range(ROLL_MIN, ROLL_MAX))
	var amount := amount_for(roll, number, p_factor, bonus)
	var added := add_drawn(amount, rng)
	return {"number": number, "amount": amount, "roll": roll, "added": added}

## Zerstört share der Kristalle (abgerundet behalten), je Kristall zufällig über alle Stufen
## gezogen. Liefert den Verlust je Stufe.
func shatter(share: float, rng: RandomNumberGenerator = null) -> Dictionary:
	var lost := empty_crystals()
	var n := total()
	var kept := int(floor(float(n) * (1.0 - clampf(share, 0.0, 1.0)) + EPS))
	for i in n - kept:
		var left := total()
		var pick := (rng.randi_range(0, left - 1) if rng != null else randi_range(0, left - 1))
		for tier in TIERS:
			pick -= int(crystals[tier])
			if pick < 0:
				crystals[tier] = int(crystals[tier]) - 1
				lost[tier] = int(lost[tier]) + 1
				break
	return lost

## Senkt den Faktor um so viele halbe Schritte, nie unter ×1.
func lower(steps: int) -> void:
	keeps = clampi(keeps - steps, 0, MAX_KEEPS)

func keep() -> void:
	keeps = mini(keeps + 1, MAX_KEEPS)

## Wert aller Kristalle.
func value() -> int:
	return value_of(crystals)

## Wert samt bonus (Snapshot), abgerundet.
func value_with(bonus := 0.0) -> int:
	return int(floor(float(value()) * (1.0 + maxf(bonus, 0.0)) + EPS))

## Gibt spent Wert-Punkte aus; der Rest (Wert samt bonus minus spent) bleibt als einfache
## Kristalle, der Faktor fällt auf ×1. {value, spent, left}.
func take(spent: int, bonus := 0.0) -> Dictionary:
	var worth := value_with(bonus)
	var used := clampi(spent, 0, worth)
	crystals = empty_crystals()
	crystals[TIER_PLAIN] = worth - used
	keeps = 0
	return {"value": worth, "spent": used, "left": worth - used}

## Leert die Kristalle; liefert, was lag. Der Faktor bleibt.
func clear() -> Dictionary:
	var out := crystals.duplicate()
	crystals = empty_crystals()
	return out

## Zahl der Kristalle.
func total() -> int:
	var n := 0
	for tier in TIERS:
		n += int(crystals[tier])
	return n

func is_empty() -> bool:
	return total() <= 0
