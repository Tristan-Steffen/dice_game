class_name RunOffer
extends RefCounted
## Das ANGEBOT nach einer gewonnenen Etappe (docs/plan_ziele_angebote_prestige.md, 1.2): welche Lage gilt und welche
## Karten sich gerade erfüllen lassen. Rein; gebucht wird in GameRun.book_offer.

## Geparkt: aus legt keine Etappe ein Angebot aus.
static var ENABLED := false

# --- Lagen ---
const AHEAD := "ahead"
const ON_TRACK := "on_track"
const BEHIND := "behind"

const OF_RUN := "run"
const OF_QUARTER := "quarter"

# --- Karten ---
const ESSENCE := "essence"
const PROJECTOR := "projector"
const PRESTIGE := "prestige"
const SWAP_PROJECTOR_ESSENCE := "swap_projector_essence"
const SWAP_BLOCK_PROJECTOR := "swap_block_projector"
const SWAP_ENERGY_STAMP := "swap_energy_stamp"
const RELIEF_PROJECTOR := "relief_projector"
const RELIEF_BLOCK := "relief_block"

const CARDS := {
	AHEAD: [ESSENCE, PROJECTOR, PRESTIGE],
	ON_TRACK: [SWAP_PROJECTOR_ESSENCE, SWAP_BLOCK_PROJECTOR, SWAP_ENERGY_STAMP],
	BEHIND: [RELIEF_PROJECTOR, RELIEF_BLOCK],
}
const GIVES_ESSENCE: Array[String] = [ESSENCE, SWAP_PROJECTOR_ESSENCE]
const GIVES_PROJECTOR: Array[String] = [PROJECTOR, SWAP_BLOCK_PROJECTOR]
const TAKES_PROJECTOR: Array[String] = [SWAP_PROJECTOR_ESSENCE, RELIEF_PROJECTOR]
const TAKES_BLOCK: Array[String] = [SWAP_BLOCK_PROJECTOR, RELIEF_BLOCK]

# --- Zahlen, alle ungemessen ---
## Ab so vielen Leveln über dem Viertelziel gilt VORSPRUNG; das LAUFZIEL steigt dann um den Vorsprung durch RAISE_SHARE.
const AHEAD_FROM := 5
const RAISE_SHARE := 2
## RÜCKSTAND: vor der Ziel-Etappe fehlt mehr als der BEHIND_FROM-te Teil des Abschnitts.
const BEHIND_FROM := 3
const RELIEF := 3
## So viel bleibt dem Lauf immer.
const MIN_PROJECTORS := 1
const MIN_BLOCKS := 2
const ENERGY_MIN := 8
## Zahlt die Essenz-Karte im VORSPRUNG, wenn keine legendäre mehr frei ist.
const ESSENCE_CASH := 300

const PROJECTOR_WORD := "1 Projektor"

## Das Angebot nach der eben gewonnenen Etappe, {} = keines: {kind, lead, shift, goal, goal_after, cards: [{id, gives,
## takes, essence, needs_charm, needs_block, pack}]}. Erst nach dem Nehmen der Beute rufen: sie füllt Energie,
## Projektoren und Essenzen.
static func roll(run: GameRun, rng: RandomNumberGenerator = null) -> Dictionary:
	if not ENABLED:
		return {}
	var out := situation_of(run)
	if out.is_empty():
		return {}
	var cards: Array[Dictionary] = []
	for id: String in CARDS[out["kind"]]:
		var card := _card(run, id, out, rng)
		if not card.is_empty():
			cards.append(card)
	out["cards"] = cards
	return out if not cards.is_empty() else {}

## Die Lage ohne Karten. Im Rückstand zählt lead gegen das kommende Viertelziel, sonst gegen das eben erreichte. of nennt,
## welches Ziel goal und goal_after meinen: OF_RUN das Laufziel, OF_QUARTER das des Viertels.
static func situation_of(run: GameRun) -> Dictionary:
	var stage := run.stage
	if stage == null or stage.phase != Stage.Phase.WON or run.run_won():
		return {}
	var goal := run.goal_level()
	if stage.goal_stage:
		var lead := stage.level() - stage.target
		if lead >= AHEAD_FROM:
			return _situation(run, AHEAD, lead, lead / RAISE_SHARE, run.run_goal(), OF_RUN)
		return _situation(run, ON_TRACK, lead, 0, goal)
	var missing := goal - (run.run_level() - run.quarter_base(run.current_quarter()))
	if Stage.is_goal_stage(stage.number + 1) and missing * BEHIND_FROM > goal:
		return _situation(run, BEHIND, -missing, -RELIEF, goal)
	return {}

static func _situation(run: GameRun, kind: String, lead: int, shift: int, goal: int, of := OF_QUARTER) -> Dictionary:
	return {"kind": kind, "of": of, "quarter": run.current_quarter(), "lead": lead, "shift": shift, "goal": goal, "goal_after": goal + shift}

## Läßt sich diese Karte gerade geben und bezahlen? Dieselbe Prüfung beim Auslegen und beim Buchen.
static func can_fulfil(run: GameRun, id: String) -> bool:
	if id == PRESTIGE and not Prestige.ENABLED:
		return false
	if TAKES_PROJECTOR.has(id) and run.projectors <= MIN_PROJECTORS:
		return false
	if TAKES_BLOCK.has(id) and run.playing_blocks().size() <= MIN_BLOCKS:
		return false
	if GIVES_PROJECTOR.has(id) and run.projectors >= GameRun.MAX_PROJECTORS:
		return false
	return id != SWAP_ENERGY_STAMP or run.energy >= ENERGY_MIN

## Muß mit dem Projektor ein Charm gehen?
static func needs_charm(run: GameRun, id: String) -> bool:
	return TAKES_PROJECTOR.has(id) and run.owned_charms.size() > run.projectors - 1

## Legendäre Essenzen, die weder ein Würfel noch das Lager noch die Beute hält.
static func essence_free(run: GameRun, essence_id: String) -> bool:
	return not (PotPrize.room_of(run)["souls"] as Array).has(essence_id)

static func _card(run: GameRun, id: String, situation: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	if not can_fulfil(run, id):
		return {}
	var essence := ""
	if GIVES_ESSENCE.has(id):
		essence = _roll_essence(run, rng)
		if essence == "" and id == SWAP_PROJECTOR_ESSENCE:
			return {}
	var pack := Pack.material_pack(rng, Pack.RARITY_LEGENDARY) if id == SWAP_ENERGY_STAMP else null
	return {"id": id, "gives": _gives_text(id, essence, pack, situation), "takes": _takes_text(run, id), "essence": essence,
		"needs_charm": needs_charm(run, id), "needs_block": TAKES_BLOCK.has(id), "pack": pack}

## "" = alle im Besitz.
static func _roll_essence(run: GameRun, rng: RandomNumberGenerator) -> String:
	var legendary := int(Essence.Rarity.LEGENDARY)
	return DiceOffer._soul_for(legendary, legendary, true, PotPrize.room_of(run)["souls"], [] as Array[String], rng)

static func _gives_text(id: String, essence: String, pack: Pack, situation: Dictionary) -> String:
	if essence != "":
		return "Legendäre Essenz: %s" % Essence.by_id(essence).display_name
	if GIVES_PROJECTOR.has(id):
		return PROJECTOR_WORD
	match id:
		ESSENCE:
			return "$%d" % ESSENCE_CASH
		PRESTIGE:
			return "Prestige ×%s" % ScoreBreakdown.format_add(Prestige.DEAL_BONUS)
		SWAP_ENERGY_STAMP:
			return "Legendärer Stempel: %s" % pack.stamp.value_word()
	return "%s %d → %d" % ["Laufziel" if situation["of"] == OF_RUN else "Viertelziel", situation["goal"], situation["goal_after"]]

static func _takes_text(run: GameRun, id: String) -> String:
	if TAKES_PROJECTOR.has(id):
		return PROJECTOR_WORD
	if TAKES_BLOCK.has(id):
		return "1 Block"
	return "Ganze Energie (%d)" % run.energy if id == SWAP_ENERGY_STAMP else ""
