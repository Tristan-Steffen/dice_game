class_name SideBetPanel
extends Control
## Die Nebenwetten neben der Wurfgrube: hält Auslage, Buchung und Urteil und MELDET drei Plätze samt Zustand.
## Es malt nichts und nimmt keinen Klick: gesetzt wird auf den Karten der Grube (PitBetOfferView → place),
## die Körper (BetSocketBody) stellt scene_root.

## Nach dem Platzieren einer Wette - scene_root aktualisiert ggf. die Anzeige.
signal changed
## NACH der Buchung: scene_root schickt den Einsatz auf den Weg.
signal bet_placed(index: int)

enum Mode { BETTING, PROGRESS }
enum Verdict { RUNNING, WON, LOST }

const OFFER_COUNT := 3
## Fuge zwischen zwei Plätzen (Anteil der Höhe).
const GAP_SHARE := 0.02
const MUTED_COLOR := Color(0.75, 0.78, 0.9)

var run: GameRun
var mode: int = Mode.PROGRESS
var offers: Array[SideBet] = []
var placed: Array[bool] = []
## Der Einsatz ist angekommen: erst dann kommt der Gewinn in Sicht.
var arrived: Array[bool] = []
## Der Gewinn ist als Licht in den Topf gegangen; das Urteil bleibt bis zur nächsten Auslage stehen.
var taken: Array[bool] = []
var _verdicts: Array[int] = []
var _result: Dictionary = {}

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE

## Neue Auslage vor dem ersten Wurf; alte Urteile sind fort.
func open_betting(new_offers: Array[SideBet]) -> void:
	mode = Mode.BETTING
	offers = new_offers
	_result = {}
	for list: Array in [placed, arrived, taken]:
		list.resize(offers.size())
		list.fill(false)
	_verdicts.resize(offers.size())
	_verdicts.fill(Verdict.RUNNING)

func close_betting() -> void:
	mode = Mode.PROGRESS

func clear() -> void:
	open_betting([] as Array[SideBet])
	close_betting()

func place(index: int) -> void:
	if mode != Mode.BETTING or index < 0 or index >= offers.size() or placed[index] or run == null:
		return
	if not run.place_side_bet(offers[index]):
		return
	placed[index] = true
	bet_placed.emit(index)
	changed.emit()

func arrive(index: int) -> void:
	if index >= 0 and index < arrived.size():
		arrived[index] = true

func take(index: int) -> void:
	if index >= 0 and index < taken.size():
		taken[index] = true

# --- Das Urteil ------------------------------------------------------------------

## Schreibt den Stand der laufenden Runde fort und liefert die Plätze, die eben entschieden wurden.
## Gewonnen heißt mitten in der Runde nur, was nicht mehr kippen kann (decides_early); ein Urteil steht fest.
func update_progress(result: Dictionary) -> Array[int]:
	_result = result
	var fresh: Array[int] = []
	if mode == Mode.BETTING:
		return fresh
	for i in offers.size():
		if not placed[i] or _verdicts[i] != Verdict.RUNNING:
			continue
		var live := offers[i].live_state(result)
		if live == SideBet.Live.FAILED:
			_verdicts[i] = Verdict.LOST
		elif live == SideBet.Live.ON_TRACK and offers[i].decides_early():
			_verdicts[i] = Verdict.WON
		else:
			continue
		fresh.append(i)
	return fresh

## Die Abrechnung: was gesetzt und nicht gewonnen ist, ist verloren.
func settle(won: Array[SideBet]) -> void:
	for i in offers.size():
		if placed[i]:
			_verdicts[i] = Verdict.WON if won.has(offers[i]) else Verdict.LOST

func verdict(index: int) -> int:
	return _verdicts[index]

# --- Was gemeldet wird -------------------------------------------------------------

func laid_out() -> bool:
	return size.x > 1.0 and size.y > 1.0

## Die drei Plätze untereinander, in Display-Pixeln.
func socket_rects() -> Array[Rect2]:
	var out: Array[Rect2] = []
	var gap := size.y * GAP_SHARE
	var high := (size.y - gap * float(OFFER_COUNT - 1)) / float(OFFER_COUNT)
	for i in OFFER_COUNT:
		out.append(Rect2(position + Vector2(0.0, float(i) * (high + gap)), Vector2(size.x, high)))
	return out

## Der gesetzte Platz unter dem Pixel, sonst -1.
func socket_at(pixel: Vector2) -> int:
	var rects := socket_rects()
	for i in mini(offers.size(), rects.size()):
		if placed[i] and rects[i].has_point(pixel):
			return i
	return -1

## Was der Körper des Platzes zeigt (BetSocketBody.seat).
func socket_state(index: int) -> Dictionary:
	if index >= offers.size() or not placed[index]:
		return {"state": BetSocketBody.EMPTY, "goal": "Wette %d" % (index + 1),
			"stand": "frei" if mode == Mode.BETTING and index < offers.size() else "–"}
	var bet := offers[index]
	var out := {"state": BetSocketBody.RUNNING, "goal": bet.short_goal(), "stand": bet.stand(_result),
		"share": bet.progress_fraction(_result), "tint": prize_tint(bet), "prize": bet.prize}
	match _verdicts[index]:
		Verdict.WON:
			out["state"] = BetSocketBody.WON
		Verdict.LOST:
			out["state"] = BetSocketBody.LOST
	if _verdicts[index] == Verdict.LOST or taken[index]:
		return out
	if arrived[index]:
		out["item"] = bet.prize
	elif bet.stake_kind == SideBet.Stake.LOOT:
		out["waits"] = true
		out["stake"] = bet.stake_item
	return out

## Die Auskunft unter dem Zeiger: das ganze Ziel, Stand, Einsatz und Gewinn.
func info_body(index: int) -> String:
	var bet := offers[index]
	var state := "läuft"
	match _verdicts[index]:
		Verdict.WON:
			state = "gewonnen"
		Verdict.LOST:
			state = "verloren"
	var stand := bet.stand(_result)
	if stand != "":
		state += ", " + stand
	return "%s\n\nStand: %s\nEinsatz: %s\nGewinn: %s" % [bet.description, state, bet.stake_label(), prize_label(index)]

## Die GEWINN-Beschriftung eines Angebots - die EINE Formulierung des Hauses, samt Quotenblatt.
func prize_label(index: int) -> String:
	if index < 0 or index >= offers.size() or offers[index] == null:
		return ""
	var charms := run.charm_ids() if run != null else [] as Array[String]
	return offers[index].reward_label(charms)

## Der Einsatz in seiner Farbe: Gems topf-weiß, ein Beute-Stück in seiner Seltenheit.
static func stake_tint(bet: SideBet) -> Color:
	if bet.stake_kind == SideBet.Stake.LOOT:
		return Pack.rarity_color(int(bet.stake_item.get("tier", 0)))
	return PotReadoutView.POT_WHITE

## Der Gewinn trägt überall die Farbe seiner Seltenheit.
static func prize_tint(bet: SideBet) -> Color:
	return Pack.rarity_color(bet.prize_tier)
