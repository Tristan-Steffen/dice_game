class_name Stage
extends RefCounted
## EINE Etappe: gewöhnlich ein Turm (BitTower), jede dritte ein Boss (BossString). Drei Etappen sind ein VIERTEL. Nur der Boss
## kann den Lauf beenden. Rein: kennt GameRun nicht.

enum Phase { RUNNING, WON, LOST }

const PER_QUARTER := 3
const QUARTERS := 4
const LAST_STAGE := QUARTERS * PER_QUARTER

## Die drei Breiten je Viertel; die erste Etappe des Laufs kennt nur die schmalste. Mehr als 22 Lampen samt drei Stück Beute
## faßt die Grube nicht. [U]
const WIDTHS: Array = [[8, 10, 12], [10, 12, 14], [14, 16, 18], [18, 20, 22]]
## Beute je Reihe, zur Breite gleicher Stelle. [U]
const PIECES: Array[int] = [1, 2, 3]
## Länge der Boss-Kette je Viertel, und um so viel länger je Stufe des Laufs. [U]
const BOSS_LENGTHS: Array[int] = [16, 32, 48, 64]
const BOSS_PER_STEP := 4
## Stück Beute für den besiegten Boss. [U]
const BOSS_PIECES := 3

## Jede Seltenheit ist so oft wie die vorige mal q = 1 − GAP · DECAY^n. n ist der AUFSTIEG: er wächst fest je Viertel und je
## Reihe nach oben. q bleibt unter 1, darum ist keine je häufiger als die vorige. [U]
const ODDS_GAP := 0.8
const ODDS_DECAY := 0.93
const RISE_PER_QUARTER := 5
const RISE_PER_ROW := 1

const LOST_BOSS := "boss"

var number: int
var quarter: int
var boss: bool
## Genau eines von beiden steht, das andere ist null.
var tower: BitTower = null
var chain: BossString = null
var phase: int = Phase.RUNNING
var _lost := ""

func _init(stage_number: int, on: BitTower = null, against: BossString = null) -> void:
	number = clampi(stage_number, 1, LAST_STAGE)
	quarter = quarter_of(number)
	boss = is_boss(number)
	chain = (against if against != null else BossString.new(boss_length(quarter))) if boss else null
	tower = (on if on != null else BitTower.new(WIDTHS[quarter - 1][0], PIECES[0])) if not boss else null

func copy() -> Stage:
	var out := Stage.new(number, tower.copy() if tower != null else null, chain.copy() if chain != null else null)
	out.phase = phase
	out._lost = _lost
	return out

static func quarter_of(stage_number: int) -> int:
	return clampi((stage_number - 1) / PER_QUARTER + 1, 1, QUARTERS)

static func is_boss(stage_number: int) -> bool:
	return stage_number > 0 and stage_number % PER_QUARTER == 0

static func boss_length(in_quarter: int, step := 0) -> int:
	return BOSS_LENGTHS[clampi(in_quarter, 1, QUARTERS) - 1] + BOSS_PER_STEP * maxi(0, step)

## Was vor dieser Etappe zur Wahl steht: [{width, pieces}]; vor dem Boss nichts, vor der ersten nur die schmalste.
static func offer_of(stage_number: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if is_boss(stage_number) or stage_number > LAST_STAGE:
		return out
	var widths: Array = WIDTHS[quarter_of(stage_number) - 1]
	for i in (1 if stage_number <= 1 else widths.size()):
		out.append({"width": widths[i], "pieces": PIECES[i]})
	return out

func is_running() -> bool:
	return phase == Phase.RUNNING

## Schreibt eine Hand in den Turm oder an den Boss; Beleg von dort, {} = die Etappe läuft nicht.
func write(points: float) -> Dictionary:
	if not is_running():
		return {}
	return chain.write(points) if boss else tower.write(points)

# --- Chancen --------------------------------------------------------------------------------

## Aufstieg der untersten Reihe in diesem Viertel.
static func rise_of(in_quarter: int) -> int:
	return RISE_PER_QUARTER * (clampi(in_quarter, 1, QUARTERS) - 1)

static func ratio_at(rise: int) -> float:
	return 1.0 - ODDS_GAP * pow(ODDS_DECAY, rise)

## Anteil je Seltenheit für ein Stück, das bei from beginnt; StageRewards.roll_tier würfelt danach.
static func odds_at(rise: int, from: int = Pack.RARITY_COMMON) -> Dictionary:
	return shares(ratio_at(rise), from)

static func shares(q: float, from: int) -> Dictionary:
	var out := {}
	var sum := 0.0
	for tier in Pack.RARITIES:
		out[tier] = pow(q, tier - from) if tier >= from else 0.0
		sum += float(out[tier])
	for tier: int in out:
		out[tier] = float(out[tier]) / sum
	return out

# --- Ende -----------------------------------------------------------------------------------

## Kann diese Etappe nicht mehr verloren gehen?
func secured() -> bool:
	return not boss or chain.beaten()

func can_finish() -> bool:
	return is_running() and secured()

## Beendet die Etappe von Hand.
func finish() -> bool:
	if not can_finish():
		return false
	phase = Phase.WON
	return true

## Warum die Etappe mit so vielen übrigen Händen verloren ist ("" = sie ist es nicht).
func lost_reason(hands_left: int) -> String:
	if phase == Phase.LOST:
		return _lost
	return "" if phase == Phase.WON or hands_left > 0 or secured() else LOST_BOSS

## Zieht das Ende: ein besiegter Boss gewinnt sofort, sonst entscheidet die letzte Hand.
func conclude(hands_left: int) -> String:
	var reason := lost_reason(hands_left)
	if reason != "":
		phase = Phase.LOST
		_lost = reason
	elif is_running() and (hands_left <= 0 or (boss and chain.beaten())):
		phase = Phase.WON
	return reason
