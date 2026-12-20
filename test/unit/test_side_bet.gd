extends GutTest
## Tier-1-Tests der Nebenwetten (SideBet): Auslage-Erzeugung samt Stufen-Filter und
## Quota-Skalierung, Bedingungs-Auswertung gegen eine Rundenbilanz,
## genaue Kombinationen, Verfall und Etiketten.

## Höchste Freischalt-Stufe im Katalog - damit rollt jede Vorlage.
const TOP_TIER := 10

func _result(overrides: Dictionary = {}) -> Dictionary:
	var base := {
		"cleared": true, "combo_counts": {}, "best_hand_score": 0,
		"first_hand_score": 0, "dice_taken": 0, "farkled": false,
		"stages_cleared": 0, "distinct_combos": 0, "hands_taken": 0,
		"combo_repeated": false, "high_hand": false,
		"max_hand_dice": 0, "full_combos": 0, "blind_hand": 0,
	}
	for key in overrides:
		base[key] = overrides[key]
	return base

func _bet(id: String, quota: int = 0) -> SideBet:
	for t in SideBet.TEMPLATES:
		if t["id"] == id:
			return SideBet._from_template(t, quota)
	return null

# --- Auslage: Stufen-Filter, Quota-Skalierung und das echte Inventar ----------

## Ein Magazin, das jede Paket-Einsatz-Vorlage tragen kann (die teuerste nimmt 2).
func _full_stock() -> Dictionary:
	var stock: Dictionary = {}
	for pack_type: String in Pack.SHELF_WEIGHTS:
		for tier in [Pack.TIER_NORMAL, Pack.TIER_GROSS, Pack.TIER_KOLOSSAL]:
			stock[SideBet.pack_stock_key(pack_type, tier)] = 4
	return stock

func test_roll_offers_returns_distinct_bets():
	var bets := SideBet.roll_offers(3, TOP_TIER, 400, _full_stock())
	assert_eq(bets.size(), 3)
	var ids := {}
	for bet in bets:
		ids[bet.id] = true
	assert_eq(ids.size(), 3, "keine Dubletten in der Auslage")

func test_roll_offers_caps_at_template_count():
	assert_eq(SideBet.roll_offers(99, TOP_TIER, 400, _full_stock()).size(),
		SideBet.TEMPLATES.size())

func test_roll_offers_filters_by_tier():
	var bets := SideBet.roll_offers(99, SideBet.UNLOCK_BASE, 400, _full_stock())
	assert_gt(bets.size(), 3, "die Grundstufe trägt genug Vorlagen")
	for bet in bets:
		assert_eq(bet.unlock_level, SideBet.UNLOCK_BASE, "keine höhere Stufe in der Auslage")

func test_roll_offers_opens_up_with_the_tier():
	var ids := {}
	for bet in SideBet.roll_offers(99, TOP_TIER, 400, _full_stock()):
		ids[bet.id] = true
	assert_true(ids.has("circuit_contract"), "Sonderposten-Wette ab Stufe 10 dabei")
	assert_true(ids.has("quick_start"), "Stufe-5-Wette dabei")

## OHNE passende Pakete erscheint keine Paket-Einsatz-Vorlage: der Tresen verlangt
## nichts, was der Spieler nicht hat.
func test_pack_stakes_stay_off_the_shelf_without_the_ware():
	for bet in SideBet.roll_offers(99, TOP_TIER, 400):
		assert_ne(bet.stake_kind, SideBet.Stake.PACKS,
			"%s dürfte ohne Magazin nicht ausliegen" % bet.id)

## Der falsche Typ hilft nicht, und die falsche ZAHL auch nicht - erst genug von
## einer Sorte macht die Vorlage auslegbar.
func test_a_pack_stake_needs_enough_of_ONE_named_sort():
	var thin: Dictionary = {SideBet.pack_stock_key(Pack.TYPE_NUMBER, Pack.TIER_NORMAL): 1}
	var seen := {}
	for bet in SideBet.roll_offers(99, TOP_TIER, 400, thin):
		if bet.stake_kind == SideBet.Stake.PACKS:
			seen[bet.id] = bet
			assert_eq(bet.stake_packs, 1, "nur die Ein-Paket-Vorlagen liegen aus")
			assert_eq(bet.stake_pack_type, Pack.TYPE_NUMBER, "und sie nennen den Besitz")
			assert_eq(bet.stake_pack_tier, Pack.TIER_NORMAL)
	assert_gt(seen.size(), 0, "ein passendes Paket genügt für die kleinen Vorlagen")
	var fat: Dictionary = {SideBet.pack_stock_key(Pack.TYPE_MATERIAL, Pack.TIER_GROSS): 2}
	var big := false
	for bet in SideBet.roll_offers(99, TOP_TIER, 400, fat):
		if bet.stake_kind == SideBet.Stake.PACKS and bet.stake_packs == 2:
			big = true
			assert_eq(bet.stake_pack_type, Pack.TYPE_MATERIAL)
			assert_eq(bet.stake_pack_tier, Pack.TIER_GROSS)
	assert_true(big, "zwei passende Pakete tragen auch die große Vorlage")

## Und die Auslage bleibt VOLL, solange der Katalog hergibt: eine ausgefallene
## Paket-Vorlage schiebt die nächste nach.
func test_a_skipped_pack_template_lets_the_next_one_move_up():
	for i in 20:
		assert_eq(SideBet.roll_offers(3, TOP_TIER, 400).size(), 3,
			"drei Angebote, auch ganz ohne Pakete im Magazin")

func test_nice_target_rounds_to_readable_numbers():
	assert_eq(SideBet._nice_target(390.0), 400, "unter 1000 auf 25er")
	assert_eq(SideBet._nice_target(412.0), 400)
	assert_eq(SideBet._nice_target(1137.0), 1100, "ab 1000 auf 100er")
	assert_eq(SideBet._nice_target(5.0), 25, "Mindestziel")

func test_scaled_target_follows_quota():
	var bet := _bet("big_hand", 525)  # Faktor 1.0
	assert_eq(bet.target, SideBet._nice_target(525.0))
	var whale := _bet("whale", 600)  # Faktor 2.5
	assert_eq(whale.target, SideBet._nice_target(1500.0))

func test_scaled_description_carries_the_number():
	var bet := _bet("big_hand", 400)
	assert_true(bet.description.contains("400"), "Ziel steht in der Beschreibung")
	assert_false(bet.description.contains("%"), "Formatstring ist gefüllt")

func test_offer_targets_are_frozen_at_roll_time():
	for bet in SideBet.roll_offers(99, TOP_TIER, 300):
		if bet.target_factor > 0.0:
			assert_eq(bet.target, SideBet._nice_target(300.0 * bet.target_factor))

# --- Bedingungen: Bestand -----------------------------------------------------

func test_unwon_when_round_not_cleared():
	var bet := _bet("clean_run")
	assert_false(bet.evaluate(_result({"cleared": false, "farkled": false})),
		"verlorene Runde verliert jede Wette")

func test_voided_bet_always_loses():
	var bet := _bet("table_fee")
	assert_true(bet.evaluate(_result()), "bezahlte Steuerwette gewinnt mit der Runde")
	bet.voided = true
	assert_false(bet.evaluate(_result()), "zahlungsunfähig = verloren")
	assert_eq(bet.live_state(_result()), SideBet.Live.FAILED)

func _counts(counts: Dictionary) -> Dictionary:
	return _result({"combo_counts": counts})

func test_combo_bet_needs_exactly_that_combination():
	var bet := _bet("full_house")
	assert_true(bet.evaluate(_counts({DiceScoring.FULL_HOUSE: 1})), "Full House gewinnt")
	assert_true(bet.evaluate(_counts({DiceScoring.FULL_HOUSE: 3})), "auch mehrmals")
	assert_false(bet.evaluate(_counts({DiceScoring.SIX_KIND: 1})), "besser zählt nicht")
	assert_false(bet.evaluate(_counts({DiceScoring.TWO_PAIR: 2})), "schwächer auch nicht")

func test_combo_count_bet_needs_the_exact_number():
	var bet := _bet("two_pair")  # genau 2× Zwei Paare
	assert_true(bet.evaluate(_counts({DiceScoring.TWO_PAIR: 2, DiceScoring.TWO_KIND: 3})))
	assert_false(bet.evaluate(_counts({DiceScoring.TWO_PAIR: 1})), "zu wenig")
	assert_false(bet.evaluate(_counts({DiceScoring.TWO_PAIR: 3})), "zu viel")
	assert_false(bet.evaluate(_counts({DiceScoring.THREE_PAIRS: 2})), "andere Kombination")
	assert_eq(bet.live_state(_counts({DiceScoring.TWO_PAIR: 1})), SideBet.Live.PENDING)
	assert_eq(bet.live_state(_counts({DiceScoring.TWO_PAIR: 2})), SideBet.Live.ON_TRACK)
	assert_eq(bet.live_state(_counts({DiceScoring.TWO_PAIR: 3})), SideBet.Live.FAILED, "überzogen")
	assert_false(bet.decides_early(), "ein Treffer kann noch überzogen werden")
	assert_eq(bet.goal_text(), "Genau 2× Zwei Paare")
	assert_eq(bet.status_label(_counts({DiceScoring.TWO_PAIR: 1})), "1 / 2")

func test_hand_score_bet():
	var bet := _bet("big_hand", 400)
	assert_true(bet.evaluate(_result({"best_hand_score": 400})))
	assert_true(bet.evaluate(_result({"best_hand_score": 999})))
	assert_false(bet.evaluate(_result({"best_hand_score": 399})))

func test_few_dice_bet():
	var bet := _bet("economist")  # <= 15 gewählte Würfel
	assert_true(bet.evaluate(_result({"dice_taken": 15})))
	assert_false(bet.evaluate(_result({"dice_taken": 16})))

func test_no_farkle_bet():
	var bet := _bet("clean_run")
	assert_true(bet.evaluate(_result({"farkled": false})))
	assert_false(bet.evaluate(_result({"farkled": true})))

# --- Bedingungen: neue Sorten -------------------------------------------------

func test_first_hand_bet():
	var bet := _bet("quick_start", 500)  # Faktor 0.6 -> 300
	assert_eq(bet.target, 300)
	assert_true(bet.evaluate(_result({"first_hand_score": 300, "hands_taken": 2})))
	assert_false(bet.evaluate(_result({"first_hand_score": 299, "best_hand_score": 900,
		"hands_taken": 2})), "eine spätere Hand rettet nichts")

func test_first_hand_live_state_decides_after_the_first_hand():
	var bet := _bet("quick_start", 500)
	assert_eq(bet.live_state(_result()), SideBet.Live.PENDING, "vor der ersten Hand offen")
	assert_eq(bet.live_state(_result({"hands_taken": 1, "first_hand_score": 300})),
		SideBet.Live.ON_TRACK)
	assert_eq(bet.live_state(_result({"hands_taken": 1, "first_hand_score": 120})),
		SideBet.Live.FAILED, "zu schwache erste Hand ist endgültig")

func test_overcharge_bet():
	var bet := _bet("overclocker")  # 3 Stufen
	assert_true(bet.evaluate(_result({"stages_cleared": 3})))
	assert_false(bet.evaluate(_result({"stages_cleared": 2})))
	assert_eq(bet.live_state(_result({"stages_cleared": 2})), SideBet.Live.PENDING)
	assert_eq(bet.live_state(_result({"stages_cleared": 4})), SideBet.Live.ON_TRACK)

func test_distinct_combos_bet():
	var bet := _bet("connoisseur")  # 4 Sorten
	assert_true(bet.evaluate(_result({"distinct_combos": 4})))
	assert_false(bet.evaluate(_result({"distinct_combos": 3})))
	assert_eq(bet.live_state(_result({"distinct_combos": 3})), SideBet.Live.PENDING)

func test_a_clean_bet_dies_with_a_fumble():
	var bet := _bet("collector")  # 5 Sorten ohne Fumble
	assert_true(bet.evaluate(_result({"distinct_combos": 5})))
	assert_false(bet.evaluate(_result({"distinct_combos": 5, "farkled": true})))
	assert_eq(bet.live_state(_result({"distinct_combos": 2, "farkled": true})), SideBet.Live.FAILED)
	assert_false(bet.decides_early(), "ein späterer Fumble kann sie noch reißen")

func test_blind_by_hand_bet():
	var bet := _bet("efficiency")  # Blind bis Hand 3
	assert_true(bet.evaluate(_result({"blind_hand": 3, "hands_taken": 5})))
	assert_false(bet.evaluate(_result({"blind_hand": 4, "hands_taken": 5})), "zu spät")
	assert_false(bet.evaluate(_result({"blind_hand": 0})), "nie erreicht")
	assert_eq(bet.live_state(_result({"hands_taken": 2})), SideBet.Live.PENDING)
	assert_eq(bet.live_state(_result({"hands_taken": 2, "blind_hand": 2})), SideBet.Live.ON_TRACK)
	assert_eq(bet.live_state(_result({"hands_taken": 3})), SideBet.Live.FAILED, "dritte Hand ohne Blind")
	assert_true(bet.decides_early())

func test_comeback_bet_needs_a_farkle():
	var bet := _bet("comeback")
	assert_true(bet.evaluate(_result({"farkled": true})))
	assert_false(bet.evaluate(_result({"farkled": false})), "ohne Farkle kein Comeback")
	assert_eq(bet.live_state(_result({"farkled": false})), SideBet.Live.PENDING)
	assert_eq(bet.live_state(_result({"farkled": true})), SideBet.Live.ON_TRACK)

func test_high_dice_bet():
	var bet := _bet("upper_class")
	assert_true(bet.evaluate(_result({"high_hand": true})))
	assert_false(bet.evaluate(_result({"high_hand": false})))
	assert_eq(bet.live_state(_result({"high_hand": false})), SideBet.Live.PENDING)

func test_cleared_bet_only_needs_the_round():
	var bet := _bet("dice_toll")
	assert_true(bet.evaluate(_result()))
	assert_false(bet.evaluate(_result({"cleared": false})))
	assert_eq(bet.live_state(_result()), SideBet.Live.ON_TRACK)

func test_max_hand_dice_bet():
	var bet := _bet("small_fry")  # keine Hand > 3 Würfel
	assert_true(bet.evaluate(_result({"max_hand_dice": 3})))
	assert_false(bet.evaluate(_result({"max_hand_dice": 4})))
	assert_eq(bet.live_state(_result({"max_hand_dice": 4})), SideBet.Live.FAILED)

func test_full_hands_bet():
	var bet := _bet("full_grip")  # 2 Kombinationen aus sechs Würfeln
	assert_true(bet.evaluate(_result({"full_combos": 2})))
	assert_false(bet.evaluate(_result({"full_combos": 1})))
	assert_eq(bet.live_state(_result({"full_combos": 1})), SideBet.Live.PENDING)
	assert_eq(bet.live_state(_result({"full_combos": 2})), SideBet.Live.ON_TRACK)

func test_no_repeat_bet():
	var bet := _bet("variety")
	assert_true(bet.evaluate(_result({"combo_repeated": false})))
	assert_false(bet.evaluate(_result({"combo_repeated": true})))
	assert_eq(bet.live_state(_result({"combo_repeated": true})), SideBet.Live.FAILED)

# --- Anzeige ------------------------------------------------------------------

func test_live_state_combo():
	var bet := _bet("full_house")
	assert_eq(bet.live_state(_counts({DiceScoring.FULL_HOUSE: 1})),
		SideBet.Live.ON_TRACK, "Full House erreicht -> on track")
	assert_eq(bet.live_state(_counts({DiceScoring.FOUR_KIND_AND_PAIR: 1})),
		SideBet.Live.PENDING, "anderes -> noch offen (kann noch kommen)")

func test_live_state_few_dice_fails_when_exceeded():
	var bet := _bet("economist")  # <= 15 Würfel
	assert_eq(bet.live_state(_result({"dice_taken": 15})), SideBet.Live.ON_TRACK)
	assert_eq(bet.live_state(_result({"dice_taken": 16})), SideBet.Live.FAILED, "zu viele Würfel -> verloren")

func test_live_state_no_farkle_fails_on_farkle():
	var bet := _bet("clean_run")
	assert_eq(bet.live_state(_result({"farkled": false})), SideBet.Live.ON_TRACK)
	assert_eq(bet.live_state(_result({"farkled": true})), SideBet.Live.FAILED)

func test_progress_fraction_hand_score():
	var bet := _bet("big_hand", 400)
	assert_almost_eq(bet.progress_fraction(_result({"best_hand_score": 200})), 0.5, 0.01)
	assert_eq(bet.progress_fraction(_result({"best_hand_score": 800})), 1.0, "über Ziel gedeckelt")

func test_progress_fraction_is_binary_for_flag_conditions():
	assert_eq(_bet("variety").progress_fraction(_result({"combo_repeated": true})), 0.0)
	assert_eq(_bet("variety").progress_fraction(_result({"combo_repeated": false})), 1.0)
	assert_eq(_bet("upper_class").progress_fraction(_result({"high_hand": true})), 1.0)

func test_status_label_reads_progress():
	assert_eq(_bet("big_hand", 400).status_label(_result({"best_hand_score": 260})), "260 / 400")
	assert_eq(_bet("economist").status_label(_result({"dice_taken": 6})), "6 / 15 Würfel")
	assert_eq(_bet("clean_run").status_label(_result({"farkled": false})), "sauber")
	assert_eq(_bet("overclocker").status_label(_result({"stages_cleared": 1})), "1 / 3 Stufen")
	assert_eq(_bet("efficiency").status_label(_result({"hands_taken": 2})), "Hand 2 / 3")
	assert_eq(_bet("efficiency").status_label(_result({"hands_taken": 3, "blind_hand": 2})), "Hand 2")

## Eine Wette mit fest gesetzter Ware - die Tests prüfen Mengen, nicht den Wurf.
func _with(id: String, kind: int, pack_type: String = Pack.TYPE_NUMBER) -> SideBet:
	var bet := _bet(id)
	bet.payout_kind = kind
	bet.reward_pack_type = pack_type
	bet._fixed_card = null  # eine beim Auslegen schon gewürfelte Karte gehört der alten Art
	return bet

# --- Der GEWINNWERT -------------------------------------------------------------

func test_every_template_carries_an_odds_class():
	var odds := [SideBet.ODDS_EASY, SideBet.ODDS_MEDIUM, SideBet.ODDS_HARD]
	for t in SideBet.TEMPLATES:
		assert_true(t.has("odds"), "%s nennt seine Quote" % t["id"])
		assert_true(odds.has(float(t["odds"])), "%s: eine der drei Quoten" % t["id"])
		assert_false(t.has("payout_money") or t.has("reward") or t.has("payout_energy"),
			"%s trägt keinen festen Gewinn mehr" % t["id"])

func test_stake_value_per_stake_kind():
	assert_eq(_bet("two_pair").stake_value(), 5, "Geld wie gedruckt")
	assert_eq(_bet("table_fee").stake_value(), 15, "$3 je Hand × 5 Hände")
	assert_eq(_bet("dice_toll").stake_value(), 20, "$1 je Würfel × 20 Würfel")
	assert_eq(_bet("feedback_loop").stake_value(), 40, "4 ⚡ × $10")
	var two := _bet("collateral")
	two.stake_pack_type = Pack.TYPE_MATERIAL
	two.stake_pack_tier = Pack.TIER_GROSS
	assert_eq(two.stake_value(), 26, "zwei Große Material-Stempel zum Ladenpreis")

func test_payout_value_is_stake_times_odds_and_ware_bonus():
	var easy := _with("tinkerer", SideBet.Payout.MONEY)
	assert_eq(easy.payout_value(), 10, "$5 × 2")
	easy.payout_kind = SideBet.Payout.PACKS
	assert_eq(easy.payout_value(), 13, "als Ware × 1,25")
	var medium := _with("economist", SideBet.Payout.MONEY)
	assert_eq(medium.payout_value(), 15, "$6 × 2,5")
	var hard := _with("shipment", SideBet.Payout.MONEY)
	assert_eq(hard.payout_value(), 30, "$10 × 3")
	assert_eq(hard.payout_value(2.0), 60, "der Faktor hebt den Wert")

func test_special_bets_keep_their_fixed_prize():
	for id in ["circuit_contract", "clean_room"]:
		for i in 10:
			var bet := _bet(id)
			assert_eq(bet.payout_kind, SideBet.Payout.SPECIAL, "%s würfelt nichts" % id)
			assert_true(Engraving.is_special_id(bet.special_id))

## Unter jedem Mindestwert bleibt nur Geld.
func test_ware_roll_respects_minimum_values():
	var cheap := {"id": "x", "condition": SideBet.Condition.CLEARED, "stake": 1,
		"odds": SideBet.ODDS_EASY, "name": "x", "desc": "x"}
	for i in 40:
		assert_eq(SideBet._from_template(cheap).payout_kind, SideBet.Payout.MONEY)
	var mid := {"id": "y", "condition": SideBet.Condition.CLEARED, "stake": 4,
		"odds": SideBet.ODDS_EASY, "name": "y", "desc": "y"}
	var kinds := {}
	for i in 400:
		var bet := SideBet._from_template(mid)
		kinds[bet.payout_kind] = true
		if bet.payout_kind == SideBet.Payout.PART:
			assert_true(bet.reward_part().price <= 10, "ein Modul bis zum Wert")
	assert_false(kinds.has(SideBet.Payout.OPERATOR), "Operatoren erst ab $11")
	assert_false(kinds.has(SideBet.Payout.PACK), "Sonderposten erst ab $18")
	assert_true(kinds.has(SideBet.Payout.MONEY) and kinds.has(SideBet.Payout.PACKS))

## Immer genau EIN Stempel (Spieler-Entscheid 2026-12-01), und KLEIN: größere passen nicht
## ins Lesegerät des Tresens (2026-12-13).
func test_card_amount_rule():
	var bet := _with("full_house", SideBet.Payout.PACKS, Pack.TYPE_MATERIAL)  # Ware $13
	assert_eq(bet.reward_tier(), Pack.TIER_NORMAL)
	assert_eq(bet.reward_count(), 1)
	assert_eq(bet.reward_label(), "1 Material-Stempel")
	var runes := _with("two_pair", SideBet.Payout.PACKS, Pack.TYPE_DICE_MOD)  # Ware $16
	assert_eq(runes.reward_label(), "1 Runen-Stempel")
	var ship := _with("shipment", SideBet.Payout.PACKS)  # Ware $38
	assert_eq(ship.reward_label(), "1 Zahlen-Stempel", "klein, was der Wert auch trägt")
	var whale := _with("whale", SideBet.Payout.PACKS)  # Ware $94
	assert_eq(whale.reward_count(), 1, "nie mehr als eine Karte")
	var cards := ship.reward_cards()
	assert_eq(cards.size(), 1)
	for card in cards:
		assert_eq(card.type, Pack.TYPE_NUMBER)
		assert_eq(card.tier, Pack.TIER_NORMAL)

## Die Karten stehen fest: dieselben bei jeder Frage, der Faktor legt nach.
func test_reward_cards_are_rolled_once():
	var bet := _with("full_house", SideBet.Payout.PACKS)
	var first := bet.reward_cards()
	assert_eq(bet.reward_cards(), first, "kein zweiter Wurf")

func test_payout_factor_lifts_every_ware():
	assert_eq(_with("economist", SideBet.Payout.MONEY).reward_label(2.0), "$30")
	var cards := _with("full_house", SideBet.Payout.PACKS)
	assert_eq(cards.reward_label(), "1 Zahlen-Stempel")
	assert_eq(cards.reward_label(2.0), "1 Zahlen-Stempel", "mehr Wert, trotzdem ein Stempel")
	var mats := _with("full_house", SideBet.Payout.PACKS, Pack.TYPE_MATERIAL)
	assert_eq(mats.reward_label(2.0), "1 Material-Stempel", "höchstens klein")
	assert_eq(_with("feedback_loop", SideBet.Payout.ENERGY).reward_label(), "15 ⚡")
	assert_eq(_with("feedback_loop", SideBet.Payout.ENERGY).reward_label(2.0), "31 ⚡")
	assert_eq(_bet("circuit_contract").reward_label(2.0), "1 Pointer")
	assert_eq(_bet("clean_room").reward_label(2.0), "1 Veredelung")
	var patent := _with("patent", SideBet.Payout.PART)
	patent.reward_part_id = ComboPart.RELAY
	assert_eq(patent.reward_label(2.0), "1 Relais")

func test_catalyst_and_operator_labels():
	var cat := _with("full_house", SideBet.Payout.CATALYST)
	cat.reward_item_id = Pack.CATALYST_GROUND
	assert_eq(cat.reward_label(), "1 Erdungsklemme")
	assert_true(cat.reward_cards()[0].is_catalyst())
	var op := _with("shipment", SideBet.Payout.OPERATOR)
	op.reward_item_id = StampNet.OP_MIRROR
	assert_eq(op.reward_label(), "1 Spiegel")
	assert_true(op.pays_cards() and cat.pays_cards())

## Die Seele einer Wett-Seelen-Stempel hängt am Wert.
func test_soul_card_rarity_follows_the_value():
	assert_eq(DiceOffer.bet_soul_rarity(11), -1)
	assert_eq(DiceOffer.bet_soul_rarity(12), Essence.Rarity.RARE)
	assert_eq(DiceOffer.bet_soul_rarity(20), Essence.Rarity.EPIC)
	assert_eq(DiceOffer.bet_soul_rarity(32), Essence.Rarity.LEGENDARY)
	for i in 20:
		var low := DiceOffer.soul_card_of_rarity([], Essence.Rarity.COMMON)
		assert_eq(low.essence_rarity(), int(Essence.Rarity.COMMON))
		var top := DiceOffer.soul_card_of_rarity([], Essence.Rarity.LEGENDARY)
		assert_eq(top.essence_rarity(), int(Essence.Rarity.LEGENDARY))
		assert_false(Essence.by_id(top.essence_id).secret, "nie eine Schwarzmarkt-Seele")

func test_die_payout_is_a_named_soul_card_that_stays():
	var bet := _with("shipment", SideBet.Payout.DIE)  # Ware $38: legendär
	var card := bet.reward_soul_card()
	assert_not_null(card)
	assert_true(card.targets_die())
	assert_eq(card.essence_rarity(), int(Essence.Rarity.LEGENDARY))
	assert_same(bet.reward_soul_card(), card, "eine Karte, einmal gewürfelt")
	assert_eq(bet.reward_label(), "1 %s" % card.display_name)
	assert_true(bet.pays_cards(), "die Grube zeigt sie als Karte")
	assert_eq(bet.reward_cards(), [card] as Array[Pack])

# --- Wett-Sorten und Etiketten --------------------------------------------------

func test_templates_cover_money_and_pack_stakes():
	var seen := {}
	for t in SideBet.TEMPLATES:
		seen[int(t.get("stake_kind", SideBet.Stake.MONEY))] = true
	assert_true(seen.has(SideBet.Stake.MONEY) and seen.has(SideBet.Stake.PACKS))
	assert_true(seen.has(SideBet.Stake.ENERGY) and seen.has(SideBet.Stake.MONEY_PER_HAND))

func test_template_ids_are_unique():
	var ids := {}
	for t in SideBet.TEMPLATES:
		var id: String = t["id"]
		assert_false(ids.has(id), "doppelte Vorlagen-id: %s" % id)
		ids[id] = true

func test_money_stake_label():
	var bet := _bet("two_pair")
	assert_eq(bet.stake_kind, SideBet.Stake.MONEY)
	assert_eq(bet.stake_label(), "$%d" % bet.stake)

## Der Einsatz NENNT seine Ware: Zahl, Größe, Sorte. Aus den EINEN Namensquellen
## (Pack.TYPE_NAMES + tier_adjective) - eine zweite Formulierung gibt es nicht.
func test_pack_stake_label_names_type_and_size():
	var bet := _bet("pawn")  # 1 Paket
	assert_eq(bet.stake_kind, SideBet.Stake.PACKS)
	bet.stake_pack_type = Pack.TYPE_MATERIAL
	bet.stake_pack_tier = Pack.TIER_NORMAL
	assert_eq(bet.stake_label(), "1 Material-Stempel")
	var two := _bet("collateral")  # 2 Pakete
	two.stake_pack_type = Pack.TYPE_MATERIAL
	two.stake_pack_tier = Pack.TIER_GROSS
	assert_eq(two.stake_label(), "2 Große Material-Stempel")
	assert_eq(two.stake_label(),
		Pack.amount_phrase(Pack.TYPE_MATERIAL, Pack.TIER_GROSS, 2),
		"und zwar aus der EINEN Quelle")

func test_tax_and_energy_stake_labels():
	assert_eq(_bet("table_fee").stake_label(), "$3 je Hand")
	assert_eq(_bet("dice_toll").stake_label(), "$1 je Würfel")
	assert_eq(_bet("feedback_loop").stake_label(), "4 ⚡")


## Der Setzen-Knopf nennt die Bedingung KURZ: jede Vorlage hat einen Kern und bleibt knapp.
func test_every_template_has_a_short_goal():
	for t: Dictionary in SideBet.TEMPLATES:
		var bet := SideBet._from_template(t, 3225)
		var parts := bet.goal_parts()
		assert_eq(parts.size(), 3, "%s: davor, Kern, danach" % t["id"])
		assert_ne(parts[1], "", "%s hat einen Kern" % t["id"])
		assert_lte(bet.goal_text().length(), 34, "%s bleibt kurz (%s)" % [t["id"], bet.goal_text()])
		assert_lt(bet.goal_text().length(), bet.description.length() + 1,
			"%s: nie länger als der volle Satz" % t["id"])


## Nebenwetten würfeln keine Pakete aus ihrem Katalog, nur Einzelstücke (Spieler-Entscheid 2026-12-01).
func test_side_bets_never_pay_packs():
	for entry: Dictionary in SideBet.WARES:
		assert_false(int(entry["kind"]) in [SideBet.Payout.CARD_PACK, SideBet.Payout.DICE_PACK],
			"kein Paket im Gewinn-Katalog")
	for i in 200:
		var bet := SideBet._from_template(SideBet.TEMPLATES[i % SideBet.TEMPLATES.size()], 3225)
		assert_lte(bet.reward_cards().size(), 1, "%s: höchstens eine Karte" % bet.id)

# --- Powerbank als Gewinn schwerer Wetten ----------------------------------------

func _powerbank_seen(odds: float, room: bool) -> bool:
	var bet := _bet("blank_check")
	bet.odds = odds
	bet._context = {SideBet.CTX_POWERBANK_ROOM: room}
	for i in 300:
		bet.roll_reward()
		if bet.payout_kind == SideBet.Payout.POWERBANK:
			return true
	return false

func test_hard_bet_can_pay_a_powerbank():
	assert_true(_powerbank_seen(SideBet.ODDS_HARD, true))
	assert_eq(_with("blank_check", SideBet.Payout.POWERBANK).reward_label(), "1 Powerbank")

func test_powerbank_only_on_hard_bets_with_room():
	assert_false(_powerbank_seen(SideBet.ODDS_MEDIUM, true), "nur schwere Wetten")
	assert_false(_powerbank_seen(SideBet.ODDS_HARD, false), "voller Speicher: keine")
