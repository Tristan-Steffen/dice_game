class_name SideBet
extends RefCounted
## Eine Nebenwette aus dem Topf (docs/plan_wetten_aus_dem_topf.md): Einsatz sind Gems, ein Stück Beute oder ein
## Anteil jeder Hand, Gewinn ein fertiges Topf-Stück; geprüft am Rundenende gegen die Rundenbilanz. Rein.

## Geparkt: aus liegt keine Wette aus. Tests schalten ein. „Runde“ heißt hier Etappe, der „Blind“ ein Abschnitt.
static var ENABLED := false

## Bedingung, die die Runde erfüllen muss:
## COMBO           - eine genommene Hand GENAU der Kombination target_combo,
## HAND_SCORE      - eine einzelne Hand mit >= target Punkten,
## MANY_DICE       - mindestens target GEWERTETE Würfel in allen Händen der Runde zusammen,
## NO_FARKLE       - die Runde ohne einen einzigen Farkle räumen,
## FIRST_HAND      - schon die ERSTE genommene Hand wertet >= target Punkte,
## OVERCHARGE      - die Runde räumt >= target Überladungs-Stufen,
## DISTINCT_COMBOS - >= target VERSCHIEDENE Kombinationen genommen,
## BLIND_BY_HAND   - der Blind steht spätestens nach der target-ten genommenen Hand,
## COMEBACK        - nach einem Farkle trotzdem geräumt,
## HIGH_DICE       - eine Hand aus >= HIGH_DICE_MIN Würfeln, alle mit >= HIGH_DICE_EYES Augen,
## CLEARED         - nur räumen (die Anteil-Wetten tragen die Herausforderung im Einsatz),
## MAX_HAND_DICE   - keine Hand nutzt mehr als target Würfel,
## FULL_HANDS      - >= target Hände, deren Kombination alle sechs Würfel nutzt,
## NO_REPEAT       - keine Kombination zweimal genommen,
## COMBO_COUNT     - GENAU target Hände der Kombination target_combo.
enum Condition { COMBO, HAND_SCORE, MANY_DICE, NO_FARKLE, FIRST_HAND, OVERCHARGE,
	DISTINCT_COMBOS, BLIND_BY_HAND, COMEBACK, HIGH_DICE, CLEARED, MAX_HAND_DICE,
	FULL_HANDS, NO_REPEAT, COMBO_COUNT }

## GEMS und LOOT sind beim Setzen fällig, die Anteile behalten je Hand etwas von dem, was sie einzahlt.
enum Stake { GEMS, LOOT, GEMS_PER_HAND, GEMS_PER_DIE }

## Quoten je Schwierigkeit: Topf-Preis des Gewinns / Quote = Gem-Einsatz.
const ODDS_EASY := 2.0
const ODDS_MEDIUM := 2.5
const ODDS_HARD := 3.0
## Höchstens dieser Anteil des Gesamtwerts (Gems + Topf-Preise der Beute) ist ein Gem-Einsatz. [U]
const STAKE_SHARE := 0.4
const STAKE_ROUND := 5
## Anteil der Gems je Hand bzw. je genommenem Würfel. [U]
const HAND_SHARE := 0.4
const DIE_SHARE := 0.1
## Gewinn der Anteil-Wetten und Beigabe der legendären Beute-Wette.
const SHARE_PRIZE_TIER := Pack.RARITY_COMMON
const LEGENDARY_PRIZE_TIER := Pack.RARITY_EPIC
const EPS := 0.000001

## Fortschrittsstufe, ab der eine Wette ohne eigenen "unlock" ausliegt: ab Runde 1.
const UNLOCK_BASE := 1

## Eine "volle" Kombination nutzt alle sechs Würfel der Grube.
const FULL_HAND_DICE := 6

## Oberklasse: so viele Würfel muss die Hand werten, jeder mit so vielen Augen.
const HIGH_DICE_MIN := 3
const HIGH_DICE_EYES := 6

var id: String = ""
var condition: int = Condition.COMBO
var target: int = 0             # HAND_SCORE: Punkte; MANY_DICE: min. Würfel; ...
var target_combo: String = ""   # COMBO, COMBO_COUNT: DiceScoring-Kategorie-Key
## Zusätzlich: ein Fumble verliert die Wette.
var clean: bool = false
## > 0: target wird beim Auslegen aus dem Blind gerechnet (siehe _nice_target).
var target_factor: float = 0.0
var stake_kind: int = Stake.GEMS
var stake_gems: int = 0            # nur GEMS
var stake_item: Dictionary = {}    # nur LOOT: genau dieses Stück aus pot.loot
var share: float = 0.0             # nur Anteile: je Hand bzw. je Würfel
var odds: float = ODDS_MEDIUM
## Das gewürfelte Topf-Stück (PotPrize); das gezeigte ist das gebuchte.
var prize: Dictionary = {}
var prize_tier: int = Pack.RARITY_COMMON
## Kehrt der Beute-Einsatz beim Gewinn zurück?
var returns_stake: bool = false
var unlock_level: int = UNLOCK_BASE
var display_name: String = ""
var description: String = ""
## Beleg des Gem-Einsatzes (Pot.withdraw) und die bisher einbehaltenen Gems einer Anteil-Wette.
var paid_gems: Dictionary = {}
var taxed_gems: int = 0
## Was die gewonnene Wette in den Topf gelegt hat: Gewinn, zurückkehrender Einsatz, Quotenblatt.
var awarded: Array[Dictionary] = []

## Vorlagen der Auslage (id -> Parameter). Fehlende Schlüssel = Standard
## (Quote mittel, unlock UNLOCK_BASE). Einsatz und Gewinn würfelt das Auslegen aus dem Topf;
## stake_kind nennen nur die Anteil-Wetten. desc = NUR die Gewinnbedingung.
## Mit target_factor ist desc ein Formatstring: der Blind füllt die Zahl.
const TEMPLATES := [
	# --- Grundstock (ab UNLOCK_BASE) ---
	{"id": "two_pair", "condition": Condition.COMBO_COUNT, "combo": DiceScoring.TWO_PAIR, "target": 2,
		"odds": ODDS_MEDIUM, "name": "Doppelspiel",
		"desc": "Nimm genau zwei Hände Zwei Paare."},
	{"id": "full_house", "condition": Condition.COMBO, "combo": DiceScoring.FULL_HOUSE,
		"odds": ODDS_EASY, "name": "Volles Haus",
		"desc": "Nimm ein Full House - genau diese Kombination."},
	{"id": "large_straight", "condition": Condition.COMBO, "combo": DiceScoring.LARGE_STRAIGHT,
		"odds": ODDS_HARD, "name": "Die lange Reihe",
		"desc": "Nimm eine Große Straße."},
	{"id": "big_hand", "condition": Condition.HAND_SCORE, "target_factor": 1.0,
		"odds": ODDS_MEDIUM, "name": "Großer Wurf",
		"desc": "Werte eine einzelne Hand mit %d+ Punkten."},
	{"id": "bulk_order", "condition": Condition.MANY_DICE, "target": 20,
		"odds": ODDS_MEDIUM, "name": "Großabnahme",
		"desc": "Werte in der ganzen Runde mindestens 20 Würfel."},
	{"id": "jackpot", "condition": Condition.COMBO, "combo": DiceScoring.FOUR_KIND,
		"odds": ODDS_MEDIUM, "name": "Jackpot",
		"desc": "Nimm einen Viererpasch - genau diese Kombination."},
	{"id": "pawn", "condition": Condition.COMBO_COUNT, "combo": DiceScoring.THREE_KIND, "target": 2,
		"odds": ODDS_MEDIUM, "name": "Pfandleihe",
		"desc": "Nimm genau zwei Hände Dreierpasch."},
	{"id": "clean_run", "condition": Condition.NO_FARKLE, "odds": ODDS_MEDIUM, "name": "Saubere Runde",
		"desc": "Räume die Runde ohne Fumble."},
	{"id": "chain_reaction", "condition": Condition.COMBO_COUNT, "combo": DiceScoring.SMALL_STRAIGHT,
		"target": 2, "odds": ODDS_HARD, "name": "Kettenreaktion",
		"desc": "Nimm genau zwei Hände Kleine Straße."},
	{"id": "tinkerer", "condition": Condition.DISTINCT_COMBOS, "target": 3,
		"odds": ODDS_EASY, "name": "Bastler",
		"desc": "Nimm drei verschiedene Kombinationen."},
	# --- Salon (5) ---
	{"id": "high_roller", "condition": Condition.HAND_SCORE, "target_factor": 2.0,
		"odds": ODDS_HARD, "name": "Hoher Einsatz",
		"unlock": 5, "desc": "Werte eine Hand mit %d+ Punkten."},
	{"id": "prototype", "condition": Condition.HAND_SCORE, "target_factor": 1.5,
		"odds": ODDS_MEDIUM, "name": "Prototyp",
		"unlock": 5, "desc": "Werte eine Hand mit %d+ Punkten."},
	{"id": "quick_start", "condition": Condition.FIRST_HAND, "target_factor": 0.6,
		"odds": ODDS_MEDIUM, "name": "Blitzstart", "unlock": 5,
		"desc": "Werte schon die erste Hand mit %d+ Punkten."},
	{"id": "overclocker", "condition": Condition.OVERCHARGE, "target": 3,
		"odds": ODDS_MEDIUM, "name": "Übertakter", "unlock": 5,
		"desc": "Räume mindestens drei Überladungs-Stufen."},
	{"id": "table_fee", "condition": Condition.CLEARED,
		"stake_kind": Stake.GEMS_PER_HAND, "odds": ODDS_EASY, "name": "Tischgebühr",
		"desc": "Räume die Runde - jede genommene Hand kostet."},
	# --- VIP-Lounge (6) ---
	{"id": "collateral", "condition": Condition.HAND_SCORE, "target_factor": 1.3,
		"odds": ODDS_MEDIUM, "name": "Sicherheit",
		"unlock": 6, "desc": "Werte eine Hand mit %d+ Punkten."},
	{"id": "connoisseur", "condition": Condition.DISTINCT_COMBOS, "target": 4,
		"odds": ODDS_MEDIUM, "name": "Kenner", "unlock": 6,
		"desc": "Nimm vier verschiedene Kombinationen."},
	{"id": "upper_class", "condition": Condition.HIGH_DICE,
		"odds": ODDS_MEDIUM, "name": "Oberklasse",
		"unlock": 6, "desc": "Werte eine Hand aus mindestens drei Würfeln mit je 6+ Augen."},
	{"id": "dice_toll", "condition": Condition.CLEARED,
		"stake_kind": Stake.GEMS_PER_DIE, "odds": ODDS_EASY, "name": "Würfelzoll",
		"desc": "Räume die Runde - jeder genommene Würfel kostet Zoll."},
	{"id": "variety", "condition": Condition.NO_REPEAT,
		"odds": ODDS_HARD, "name": "Abwechslung",
		"unlock": 6, "desc": "Nimm keine Kombination zweimal."},
	# --- Suite (7) ---
	{"id": "efficiency", "condition": Condition.BLIND_BY_HAND, "target": 3,
		"odds": ODDS_HARD, "name": "Effizienz", "unlock": 7,
		"desc": "Erreiche den Blind spätestens mit der dritten Hand."},
	{"id": "comeback", "condition": Condition.COMEBACK,
		"odds": ODDS_MEDIUM, "name": "Comeback",
		"unlock": 7, "desc": "Räume die Runde nach einem Fumble."},
	{"id": "small_fry", "condition": Condition.MAX_HAND_DICE, "target": 3,
		"odds": ODDS_HARD, "name": "Kleinvieh", "unlock": 7,
		"desc": "Nimm keine Hand aus mehr als drei Würfeln."},
	# --- Penthouse (8) ---
	{"id": "deep_energy", "condition": Condition.OVERCHARGE, "target": 5,
		"odds": ODDS_HARD,
		"name": "Tiefenladung", "unlock": 8,
		"desc": "Räume mindestens fünf Überladungs-Stufen."},
	{"id": "blank_check", "condition": Condition.FIRST_HAND, "target_factor": 1.2,
		"odds": ODDS_HARD, "name": "Blankoscheck",
		"unlock": 8, "desc": "Werte schon die erste Hand mit %d+ Punkten."},
	{"id": "feedback_loop", "condition": Condition.OVERCHARGE, "target": 4,
		"odds": ODDS_MEDIUM,
		"name": "Rückkopplung", "unlock": 8,
		"desc": "Räume mindestens vier Überladungs-Stufen."},
	{"id": "patent", "condition": Condition.COMBO_COUNT, "combo": DiceScoring.FULL_HOUSE, "target": 2,
		"odds": ODDS_HARD, "name": "Patent", "unlock": 8,
		"desc": "Nimm genau zwei Hände Full House."},
	# --- Privatclub (9) ---
	{"id": "collector", "condition": Condition.DISTINCT_COMBOS, "target": 4, "clean": true,
		"odds": ODDS_HARD,
		"name": "Sammler", "unlock": 9,
		"desc": "Nimm vier verschiedene Kombinationen ohne Fumble."},
	{"id": "whale", "condition": Condition.HAND_SCORE, "target_factor": 2.5,
		"odds": ODDS_HARD, "name": "Der Wal",
		"unlock": 9, "desc": "Werte eine Hand mit %d+ Punkten."},
	{"id": "shipment", "condition": Condition.MANY_DICE, "target": 22,
		"odds": ODDS_HARD, "name": "Warensendung", "unlock": 9,
		"desc": "Werte in der ganzen Runde mindestens 22 Würfel."},
	{"id": "full_grip", "condition": Condition.FULL_HANDS, "target": 2,
		"odds": ODDS_HARD,
		"name": "Vollgriff", "unlock": 9,
		"desc": "Nimm zwei Hände, deren Kombination alle sechs Würfel nutzt."},
	# --- High Roller (10) ---
	{"id": "circuit_contract", "condition": Condition.OVERCHARGE, "target": 6,
		"odds": ODDS_HARD, "name": "Platinenauftrag", "unlock": 10,
		"desc": "Räume mindestens sechs Überladungs-Stufen."},
	{"id": "all_in_hand", "condition": Condition.BLIND_BY_HAND, "target": 1,
		"odds": ODDS_HARD, "name": "Alles auf eine Hand", "unlock": 10,
		"desc": "Erreiche den Blind schon mit der ersten Hand."},
]


## Kleinstes ausgelegtes Punktziel.
const MIN_TARGET := 25

## Rundet ein aus dem Blind gerechnetes Punktziel auf eine lesbare Zahl:
## unter 1000 auf 25er, darüber auf 100er - eine "1137" auf dem Knopf sähe aus
## wie ein Rechenfehler.
static func _nice_target(raw: float) -> int:
	var step := 100 if raw >= 1000.0 else MIN_TARGET
	return maxi(MIN_TARGET, roundi(raw / float(step)) * step)

## quota = ein Abschnitt der Etappe. Ohne Einsatz und Gewinn, die setzt stake_….
static func _from_template(t: Dictionary, quota: int = 0) -> SideBet:
	var bet := SideBet.new()
	bet.id = t["id"]
	bet.condition = t["condition"]
	bet.target = int(t.get("target", 0))
	bet.target_combo = t.get("combo", "")
	bet.clean = bool(t.get("clean", false))
	bet.target_factor = float(t.get("target_factor", 0.0))
	bet.stake_kind = int(t.get("stake_kind", Stake.GEMS))
	bet.share = _share_of(bet.stake_kind)
	bet.odds = float(t.get("odds", ODDS_MEDIUM))
	bet.unlock_level = int(t.get("unlock", UNLOCK_BASE))
	bet.display_name = t["name"]
	bet.description = t["desc"]
	if bet.target_factor > 0.0:
		bet.target = _nice_target(float(quota) * bet.target_factor)
		bet.description = t["desc"] % bet.target
	return bet

static func _share_of(kind: int) -> float:
	match kind:
		Stake.GEMS_PER_HAND:
			return HAND_SHARE
		Stake.GEMS_PER_DIE:
			return DIE_SHARE
	return 0.0

func is_share() -> bool:
	return stake_kind in [Stake.GEMS_PER_HAND, Stake.GEMS_PER_DIE]

# --- Die Auslage ----------------------------------------------------------------

## Würfelt count verschiedene Wetten aus dem Stand des Topfs: tier filtert die Vorlagen, quota füllt die
## Punktziele. Liegt Beute, ist genau eine Beute-Wette dabei; unbezahlbare Gem-Wetten kommen zuletzt,
## reichen die Gems für keine, stehen also die Anteil-Wetten vorn.
static func roll_offers(count: int, tier: int, quota: int, run: GameRun,
		rng: RandomNumberGenerator = null) -> Array[SideBet]:
	var pool: Array[SideBet] = []
	if not ENABLED:
		return pool
	for t: Dictionary in TEMPLATES:
		if int(t.get("unlock", UNLOCK_BASE)) <= tier:
			pool.append(_from_template(t, quota))
	_shuffle(pool, rng)
	var room := PotPrize.room_of(run)
	var gems := run.pot.value()
	var worth := gems + PotPrize.spent(run.pot.loot)
	var bets: Array[SideBet] = []
	var unpaid: Array[SideBet] = []
	var wants_loot := not run.pot.loot.is_empty()
	for bet in pool:
		if bet.is_share():
			bet.prize_tier = SHARE_PRIZE_TIER
			bets.append(bet)
		elif wants_loot:
			wants_loot = false
			bet.stake_loot(_pick_loot(run.pot.loot, rng))
			bets.push_front(bet)
		else:
			var prize_at := bet.gem_tier(worth, gems)
			bet.stake_gem(maxi(prize_at, Pack.RARITY_COMMON))
			if prize_at < 0:
				unpaid.append(bet)
			else:
				bets.append(bet)
	bets.append_array(unpaid)
	bets.resize(mini(count, bets.size()))
	_shuffle(bets, rng)
	for bet in bets:
		bet.prize = PotPrize.roll_piece(run, bet.prize_tier, rng, room)
		if String(bet.prize["kind"]) == PotPrize.ITEM_CHARM:
			room["projectors"] = 0  # höchstens EIN Charm je Auslage
	_charm_first(bets)
	return bets

## Eine Diskette ragt über ihre Fassung hinaus, nur über der obersten ist Platz.
static func _charm_first(bets: Array[SideBet]) -> void:
	for i in bets.size():
		if String(bets[i].prize.get("kind", "")) == PotPrize.ITEM_CHARM:
			var held := bets[i]
			bets.remove_at(i)
			bets.push_front(held)
			return

static func _shuffle(bets: Array[SideBet], rng: RandomNumberGenerator) -> void:
	for i in range(bets.size() - 1, 0, -1):
		var k := rng.randi_range(0, i) if rng != null else randi_range(0, i)
		var held := bets[i]
		bets[i] = bets[k]
		bets[k] = held

## Ein Stück der Beute, bessere öfter (Gewicht = Stufe + 1).
static func _pick_loot(loot: Array[Dictionary], rng: RandomNumberGenerator) -> Dictionary:
	var total := 0
	for item in loot:
		total += int(item["tier"]) + 1
	var pick := rng.randi_range(1, total) if rng != null else randi_range(1, total)
	for item in loot:
		pick -= int(item["tier"]) + 1
		if pick <= 0:
			return item
	return loot.back()

## Gem-Einsatz für einen Gewinn dieser Stufe.
static func gem_price(tier: int, bet_odds: float) -> int:
	return roundi(float(PotPrize.price(tier)) / bet_odds / float(STAKE_ROUND)) * STAKE_ROUND

## Die höchste Stufe, deren Einsatz in STAKE_SHARE des Gesamtwerts und in die Gems paßt; sonst Gewöhnlich,
## soweit die Gems reichen (−1 = nicht einmal das).
func gem_tier(worth: int, gems: int) -> int:
	for tier in PotPrize.TIERS:
		var price := gem_price(tier, odds)
		if price <= gems and float(price) <= float(worth) * STAKE_SHARE + EPS:
			return tier
	return Pack.RARITY_COMMON if gem_price(Pack.RARITY_COMMON, odds) <= gems else -1

func stake_gem(tier: int) -> void:
	stake_kind = Stake.GEMS
	stake_gems = gem_price(tier, odds)
	prize_tier = tier
	returns_stake = false

## Leicht: Stück zurück und eines derselben Stufe; mittel: die nächste Stufe; schwer: beides.
## Legendär geht es nicht höher: Stück zurück und ein episches.
func stake_loot(item: Dictionary) -> void:
	stake_kind = Stake.LOOT
	stake_item = item
	var tier := int(item["tier"])
	if tier >= Pack.RARITY_LEGENDARY:
		prize_tier = LEGENDARY_PRIZE_TIER
		returns_stake = true
		return
	prize_tier = tier if odds <= ODDS_EASY else tier + 1
	returns_stake = odds <= ODDS_EASY or odds >= ODDS_HARD

## Was die Wette von value Gems einer Hand mit hand_dice Würfeln behält.
func tax_of(value: int, hand_dice: int) -> int:
	var part := 0.0
	match stake_kind:
		Stake.GEMS_PER_HAND:
			part = share
		Stake.GEMS_PER_DIE:
			part = share * float(maxi(hand_dice, 0))
	return roundi(float(maxi(value, 0)) * minf(part, 1.0))

## Prüft die Wette gegen die Rundenbilanz (siehe scene_root._round_result).
## Eine nicht geräumte Runde (Game Over) verliert immer.
func evaluate(result: Dictionary) -> bool:
	if not result.get("cleared", false):
		return false
	if clean and bool(result.get("farkled", true)):
		return false
	match condition:
		Condition.COMBO:
			return combo_count(result) >= 1
		Condition.COMBO_COUNT:
			return combo_count(result) == target
		Condition.HAND_SCORE:
			return float(result.get("best_hand_score", 0.0)) >= float(target)
		Condition.MANY_DICE:
			return int(result.get("dice_scored", 0)) >= target
		Condition.NO_FARKLE:
			return not bool(result.get("farkled", true))
		Condition.FIRST_HAND:
			return float(result.get("first_hand_score", 0.0)) >= float(target)
		Condition.OVERCHARGE:
			return int(result.get("stages_cleared", 0)) >= target
		Condition.DISTINCT_COMBOS:
			return int(result.get("distinct_combos", 0)) >= target
		Condition.BLIND_BY_HAND:
			return _blind_reached_in_time(result)
		Condition.COMEBACK:
			return bool(result.get("farkled", false))
		Condition.HIGH_DICE:
			return bool(result.get("high_hand", false))
		Condition.CLEARED:
			return true
		Condition.MAX_HAND_DICE:
			return int(result.get("max_hand_dice", 0)) <= target
		Condition.FULL_HANDS:
			return int(result.get("full_combos", 0)) >= target
		Condition.NO_REPEAT:
			return not bool(result.get("combo_repeated", false))
	return false

## Wie oft die Zielkombination genommen wurde.
func combo_count(result: Dictionary) -> int:
	var counts: Dictionary = result.get("combo_counts", {})
	return int(counts.get(target_combo, 0))

## blind_hand = die Hand, mit der der Blind stand (0 = noch nicht).
func _blind_reached_in_time(result: Dictionary) -> bool:
	var at := int(result.get("blind_hand", 0))
	return at >= 1 and at <= target

## Live-Zustand während der Runde (für die Fortschrittsanzeige): PENDING = noch
## offen, ON_TRACK = aktuell erfüllt, FAILED = nicht mehr erreichbar.
enum Live { PENDING, ON_TRACK, FAILED }

## result trägt dieselben Schlüssel wie evaluate(), aber ohne "cleared" (die
## Runde läuft noch). Siehe scene_root._refresh_side_bet_panel.
func live_state(result: Dictionary) -> int:
	if clean and bool(result.get("farkled", false)):
		return Live.FAILED
	match condition:
		Condition.COMBO:
			return Live.ON_TRACK if combo_count(result) >= 1 else Live.PENDING
		Condition.COMBO_COUNT:
			var count := combo_count(result)
			if count > target:
				return Live.FAILED
			return Live.ON_TRACK if count == target else Live.PENDING
		Condition.HAND_SCORE:
			return Live.ON_TRACK if float(result.get("best_hand_score", 0.0)) >= float(target) else Live.PENDING
		Condition.MANY_DICE:
			return Live.ON_TRACK if int(result.get("dice_scored", 0)) >= target else Live.PENDING
		Condition.NO_FARKLE:
			return Live.FAILED if bool(result.get("farkled", false)) else Live.ON_TRACK
		Condition.FIRST_HAND:
			# Vor der ersten Hand offen, danach endgültig entschieden.
			if int(result.get("hands_taken", 0)) <= 0:
				return Live.PENDING
			return Live.ON_TRACK if float(result.get("first_hand_score", 0.0)) >= float(target) else Live.FAILED
		Condition.OVERCHARGE:
			return Live.ON_TRACK if int(result.get("stages_cleared", 0)) >= target else Live.PENDING
		Condition.DISTINCT_COMBOS:
			return Live.ON_TRACK if int(result.get("distinct_combos", 0)) >= target else Live.PENDING
		Condition.BLIND_BY_HAND:
			if _blind_reached_in_time(result):
				return Live.ON_TRACK
			return Live.FAILED if int(result.get("hands_taken", 0)) >= target else Live.PENDING
		Condition.COMEBACK:
			return Live.ON_TRACK if bool(result.get("farkled", false)) else Live.PENDING
		Condition.HIGH_DICE:
			return Live.ON_TRACK if bool(result.get("high_hand", false)) else Live.PENDING
		Condition.CLEARED:
			return Live.ON_TRACK
		Condition.MAX_HAND_DICE:
			return Live.FAILED if int(result.get("max_hand_dice", 0)) > target else Live.ON_TRACK
		Condition.FULL_HANDS:
			return Live.ON_TRACK if int(result.get("full_combos", 0)) >= target else Live.PENDING
		Condition.NO_REPEAT:
			return Live.FAILED if bool(result.get("combo_repeated", false)) else Live.ON_TRACK
	return Live.PENDING

## Kann diese Wette schon MITTEN in der Runde erfüllt sein? Genau die Bedingungen,
## deren live_state offen beginnt und dann auf ON_TRACK kippt - die übrigen lauten
## bloß "noch nicht gescheitert" und entscheiden sich erst am Rundenende. Abgeleitet
## aus derselben EINEN Fortschritts-Rechnung (leere Bilanz = nichts ist geschehen),
## damit es keine zweite Bedingungs-Auswertung gibt. Genaue Zahlen und saubere Wetten können
## nach dem Treffer noch reißen, sie entscheidet erst das Rundenende.
func decides_early() -> bool:
	if clean or condition == Condition.COMBO_COUNT:
		return false
	return live_state({}) == Live.PENDING

## Balkenfüllung 0..1 (binäre Bedingungen liefern 0 oder 1).
func progress_fraction(result: Dictionary) -> float:
	match condition:
		Condition.COMBO:
			return 1.0 if combo_count(result) >= 1 else 0.0
		Condition.COMBO_COUNT:
			return _ratio(combo_count(result))
		Condition.HAND_SCORE:
			return _ratio_points(float(result.get("best_hand_score", 0.0)))
		Condition.MANY_DICE:
			return _ratio(int(result.get("dice_scored", 0)))
		Condition.NO_FARKLE:
			return 1.0
		Condition.FIRST_HAND:
			return _ratio_points(float(result.get("first_hand_score", 0.0)))
		Condition.OVERCHARGE:
			return _ratio(int(result.get("stages_cleared", 0)))
		Condition.DISTINCT_COMBOS:
			return _ratio(int(result.get("distinct_combos", 0)))
		Condition.BLIND_BY_HAND:
			return 1.0 if _blind_reached_in_time(result) else 0.0
		Condition.COMEBACK:
			return 1.0 if bool(result.get("farkled", false)) else 0.0
		Condition.HIGH_DICE:
			return 1.0 if bool(result.get("high_hand", false)) else 0.0
		Condition.CLEARED:
			return 1.0
		Condition.MAX_HAND_DICE:
			return _ratio(int(result.get("max_hand_dice", 0)))
		Condition.FULL_HANDS:
			return _ratio(int(result.get("full_combos", 0)))
		Condition.NO_REPEAT:
			return 0.0 if bool(result.get("combo_repeated", false)) else 1.0
	return 0.0

func _ratio(value: int) -> float:
	return clampf(float(value) / float(maxi(target, 1)), 0.0, 1.0)

func _ratio_points(value: float) -> float:
	return clampf(value / float(maxi(target, 1)), 0.0, 1.0)

## Die Bedingung KURZ, für den Setzen-Knopf: [davor, Kern, danach]. Der Kern ist das,
## woran man die Wette erkennt; der volle Satz bleibt description.
func goal_parts() -> PackedStringArray:
	match condition:
		Condition.COMBO:
			return ["", DiceScoring.label_for(target_combo), ""]
		Condition.COMBO_COUNT:
			return ["Genau ", "%d× %s" % [target, DiceScoring.label_for(target_combo)], ""]
		Condition.HAND_SCORE:
			return ["", "%d+" % target, " Punkte in einer Hand"]
		Condition.FIRST_HAND:
			return ["", "%d+" % target, " Punkte in der ersten Hand"]
		Condition.MANY_DICE:
			return ["Mindestens ", "%d Würfel" % target, " gewertet"]
		Condition.NO_FARKLE:
			return ["", "Kein Fumble", ""]
		Condition.OVERCHARGE:
			return ["", "%d" % target, " Überladungs-Stufen"]
		Condition.DISTINCT_COMBOS:
			return ["", "%d" % target, " verschiedene Kombis ohne Fumble" if clean else " verschiedene Kombinationen"]
		Condition.BLIND_BY_HAND:
			return ["Blind mit ", "Hand 1", ""] if target == 1 else ["Blind bis ", "Hand %d" % target, ""]
		Condition.COMEBACK:
			return ["Sieg nach ", "Fumble", ""]
		Condition.HIGH_DICE:
			return ["Hand mit ", "%d× %d+" % [HIGH_DICE_MIN, HIGH_DICE_EYES], " Augen"]
		Condition.CLEARED:
			return ["", "Runde schaffen", ""]
		Condition.MAX_HAND_DICE:
			return ["Höchstens ", "%d Würfel" % target, " je Hand"]
		Condition.FULL_HANDS:
			return ["", "%d×" % target, " Kombination aus %d Würfeln" % FULL_HAND_DICE]
		Condition.NO_REPEAT:
			return ["", "Keine Kombination", " doppelt"]
	return ["", description, ""]

func goal_text() -> String:
	return "".join(goal_parts())

## Das Ziel in höchstens drei Wörtern, für die Fassung neben der Grube.
func short_goal() -> String:
	match condition:
		Condition.COMBO:
			return DiceScoring.label_for(target_combo)
		Condition.COMBO_COUNT:
			return "%d× %s" % [target, DiceScoring.label_for(target_combo)]
		Condition.HAND_SCORE:
			return "%d+ Punkte" % target
		Condition.FIRST_HAND:
			return "1. Hand %d+" % target
		Condition.MANY_DICE:
			return "Min. %d Würfel" % target
		Condition.NO_FARKLE:
			return "Kein Fumble"
		Condition.OVERCHARGE:
			return "%d Stufen" % target
		Condition.DISTINCT_COMBOS:
			return "%d Sorten sauber" % target if clean else "%d Sorten" % target
		Condition.BLIND_BY_HAND:
			return "Blind mit Hand 1" if target == 1 else "Blind bis Hand %d" % target
		Condition.COMEBACK:
			return "Nach Fumble"
		Condition.HIGH_DICE:
			return "%d× %d+ Augen" % [HIGH_DICE_MIN, HIGH_DICE_EYES]
		Condition.CLEARED:
			return "Runde schaffen"
		Condition.MAX_HAND_DICE:
			return "Max. %d je Hand" % target
		Condition.FULL_HANDS:
			return "%d× %d Würfel" % [target, FULL_HAND_DICE]
		Condition.NO_REPEAT:
			return "Nichts doppelt"
	return display_name

## Der gezählte Stand „1 / 2“; leer, wo es nichts zu zählen gibt.
func stand(result: Dictionary) -> String:
	match condition:
		Condition.COMBO_COUNT:
			return "%d / %d" % [combo_count(result), target]
		Condition.HAND_SCORE:
			return "%s / %d" % [ScoreBreakdown.format_points(float(result.get("best_hand_score", 0.0))), target]
		Condition.MANY_DICE:
			return "%d / %d" % [int(result.get("dice_scored", 0)), target]
		Condition.OVERCHARGE:
			return "%d / %d" % [int(result.get("stages_cleared", 0)), target]
		Condition.DISTINCT_COMBOS:
			return "%d / %d" % [int(result.get("distinct_combos", 0)), target]
		Condition.BLIND_BY_HAND:
			return "Hand %d / %d" % [int(result.get("hands_taken", 0)), target]
		Condition.MAX_HAND_DICE:
			return "%d / %d" % [int(result.get("max_hand_dice", 0)), target]
		Condition.FULL_HANDS:
			return "%d / %d" % [int(result.get("full_combos", 0)), target]
	return ""

## Der Einsatz, wie ihn der Knopf nennt.
func stake_label() -> String:
	match stake_kind:
		Stake.LOOT:
			return PotPrize.item_name(stake_item)
		Stake.GEMS_PER_HAND:
			return "%d %% der Gems je Hand" % roundi(share * 100.0)
		Stake.GEMS_PER_DIE:
			return "%d %% der Gems je Würfel" % roundi(share * 100.0)
	return "%d Gems" % stake_gems

## Der Gewinn, wie ihn der Knopf nennt; das Quotenblatt legt ein weiteres Stück der Stufe dazu.
func reward_label(charm_ids: Array[String] = []) -> String:
	var out := PotPrize.item_name(prize)
	var extra := CharmEffects.side_bet_extra(charm_ids)
	if extra > 0:
		out += " + %d %s" % [extra, "Stück" if extra == 1 else "Stücke"]
	if returns_stake:
		out += " + Einsatz zurück"
	return out
