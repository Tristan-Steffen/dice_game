extends GutTest
## Die PAKET-AUSWAHL: drei Optionen, eine Wahl, Öffnen beim KAUF, Bestätigen, Neu mischen
## und die Charms - für Karten- und Seelen-Pakete.

var run: GameRun

func before_each() -> void:
	run = GameRun.new_run()
	run.money = 500

func _rng(seed_value: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return rng

## Kauft ein Paket - es öffnet sofort (seit dem 2026-11-17).
func _buy_open(pack: CardPack, price: int, rng: RandomNumberGenerator = null) -> PackChoice:
	return run.purchase_card_pack(pack, price, rng)

func _sign(ids: Array) -> void:
	var typed: Array[String] = []
	typed.assign(ids)
	run.sign_clauses(typed)

# --- Drei Optionen, eine Wahl -----------------------------------------------------------

func test_every_pack_kind_shows_three_options_and_one_pick() -> void:
	assert_eq(PackChoice.OPTIONS, 3)
	assert_eq(PackChoice.PICKS, 1)
	for pack_sort: String in CardPack.SORTS:
		for pack_quality in CardPack.qualities_of(pack_sort):
			var cards := _buy_open(CardPack.make(pack_sort, pack_quality), 0, _rng(pack_quality + 1))
			assert_eq(cards.option_count(), 3, pack_sort)
			assert_eq(cards.picks, 1, pack_sort)
			assert_eq(cards.is_souls(), pack_sort == CardPack.SORT_SOUL)
			run.pending_pack_choices.clear()

# --- Kauf und Optionen ----------------------------------------------------------------

func test_purchase_books_price_options_and_picks() -> void:
	var choice := _buy_open(CardPack.make(CardPack.SORT_MATERIAL), 11, _rng(3))
	assert_eq(run.money, 489, "der Preis ist bezahlt")
	assert_not_null(choice)
	assert_eq(choice.option_count(), 3)
	assert_eq(choice.picks, 1)
	assert_same(run.current_pack_choice(), choice, "die Auswahl wartet")
	assert_eq(run.owned_packs.size(), 0, "gebucht wird erst beim Bestätigen")

# --- Bestätigen -------------------------------------------------------------------

func test_confirm_books_only_the_picks() -> void:
	var choice := _buy_open(CardPack.make(CardPack.SORT_NUMBER), 0, _rng(5))
	var wanted: Object = choice.options[2]
	var result := run.confirm_pack_choice(choice, [2])
	assert_eq((result["cards"] as Array).size(), 1)
	assert_eq(run.owned_packs.size(), 1)
	assert_same(run.owned_packs[0], wanted, "genau die gewählte Karte")
	assert_null(run.current_pack_choice(), "Ungewähltes verfällt")

func test_confirm_with_nothing_forfeits_everything() -> void:
	var choice := _buy_open(CardPack.make(CardPack.SORT_NUMBER), 0, _rng(5))
	run.confirm_pack_choice(choice, [])
	assert_eq(run.owned_packs.size(), 0)
	assert_null(run.current_pack_choice())

func test_confirm_refuses_too_many_picks() -> void:
	var choice := _buy_open(CardPack.make(CardPack.SORT_NUMBER), 0, _rng(5))
	var result := run.confirm_pack_choice(choice, [0, 1])
	assert_eq((result["cards"] as Array).size(), 0)
	assert_same(run.current_pack_choice(), choice, "die Auswahl bleibt offen")

func test_a_soul_pack_books_its_soul_card() -> void:
	var choice := _buy_open(CardPack.make(CardPack.SORT_SOUL), 27, _rng(4))
	assert_eq(run.money, 473)
	assert_eq(choice.option_count(), 3)
	var wanted: Pack = choice.options[0]
	assert_true(wanted.targets_die())
	var result := run.confirm_pack_choice(choice, [0])
	assert_eq((result["cards"] as Array).size(), 1)
	assert_same(run.owned_packs[0], wanted)
	assert_eq(Pack.shelf_of(wanted), Pack.SHELF_SPECIAL)

# --- Neu mischen ----------------------------------------------------------------------

func test_reshuffle_costs_energy_once_per_pack() -> void:
	run.energy = 3
	var choice := _buy_open(CardPack.make(CardPack.SORT_NUMBER), 0, _rng(1))
	var before := choice.options.duplicate()
	var picks := choice.picks
	assert_true(run.reshuffle_pack_choice(choice, _rng(99)))
	assert_eq(run.energy, 2, "1 ⚡")
	assert_ne(choice.options, before, "neue Optionen")
	assert_eq(choice.picks, picks, "die Wahlen bleiben")
	assert_false(run.reshuffle_pack_choice(choice), "einmal je Paket")

func test_reshuffle_needs_energy() -> void:
	run.energy = 0
	var choice := _buy_open(CardPack.make(CardPack.SORT_NUMBER), 0, _rng(1))
	assert_false(run.reshuffle_pack_choice(choice))

func test_reshuffle_charm_is_free_once_per_round() -> void:
	run.energy = 0
	run.owned_charms.append(Charm.reshuffle())
	var first := _buy_open(CardPack.make(CardPack.SORT_NUMBER), 0, _rng(1))
	assert_eq(run.pack_reshuffle_cost(first), 0)
	assert_true(run.reshuffle_pack_choice(first))
	run.confirm_pack_choice(first, [])
	var second := _buy_open(CardPack.make(CardPack.SORT_NUMBER), 0, _rng(2))
	assert_eq(run.pack_reshuffle_cost(second), GameRun.PACK_RESHUFFLE_ENERGY,
		"der Gratis-Neuwurf ist verbraucht")
	run.apply_round_start_charms()
	assert_eq(run.pack_reshuffle_cost(second), 0, "neue Runde, neuer Gratis-Neuwurf")

# --- Charms -----------------------------------------------------------------------------

func test_album_pays_per_opened_pack() -> void:
	run.owned_charms.append(Charm.album())
	_buy_open(CardPack.make(CardPack.SORT_NUMBER), 9)
	assert_eq(run.money, 500 - 9 + GameRun.ALBUM_MONEY)

func test_fine_print_refunds_pack_prices() -> void:
	for i in 4:
		run.owned_charms.append(Charm.fine_print())
	var refunded := false
	var kept := false
	for seed_value in 20:
		var money := run.money
		var choice := run.purchase_card_pack(CardPack.make(CardPack.SORT_NUMBER), 9, _rng(seed_value))
		assert_not_null(choice, "erstattet oder nicht: geöffnet wird immer")
		if run.last_card_pack_refund == 9:
			refunded = true
			assert_eq(run.money, money, "voll zurück")
		else:
			kept = true
			assert_eq(run.money, money - 9)
		run.pending_pack_choices.clear()
	assert_true(refunded, "das Kleingedruckte erstattet den Paketpreis")
	assert_true(kept, "aber nicht immer")

# --- Nebenwetten -------------------------------------------------------------------------

func test_side_bet_pays_one_soul_pack() -> void:
	var bet := SideBet.new()
	bet.stake = 12
	bet.odds = SideBet.ODDS_HARD
	bet.payout_kind = SideBet.Payout.DICE_PACK
	var soul_pack := bet.reward_soul_pack()
	assert_not_null(soul_pack)
	assert_true(soul_pack.is_soul())
	assert_lte(soul_pack.price, bet.payout_value(), "der Preis passt in den Gewinnwert")
	assert_same(bet.reward_soul_pack(), soul_pack, "Knopf und Abrechnung meinen dasselbe")
	assert_eq(bet.reward_label(), "1 %s" % soul_pack.display_name)
	run._pay_side_bet(bet, 1.0)
	assert_not_null(bet.awarded_choice, "der Gewinn öffnet sofort")
	assert_same(run.current_pack_choice(), bet.awarded_choice)
	assert_true(bet.awarded_choice.is_souls())
	assert_true(bet.awarded_choice.from_bet)

func test_side_bet_card_pack_opens_a_choice() -> void:
	var bet := SideBet.new()
	bet.stake = 12
	bet.odds = SideBet.ODDS_HARD
	bet.payout_kind = SideBet.Payout.CARD_PACK
	bet.reward_card_pack_sort = CardPack.SORT_MATERIAL
	run._pay_side_bet(bet, 1.0)
	assert_not_null(bet.awarded_choice, "geöffnet")
	assert_false(bet.awarded_choice.is_souls())
	assert_eq(run.owned_packs.size(), 0, "die Karten kommen erst mit der Wahl")

func test_side_bet_packs_queue_one_after_another() -> void:
	var choices: Array = []
	for i in 2:
		var bet := SideBet.new()
		bet.stake = 12
		bet.odds = SideBet.ODDS_HARD
		bet.payout_kind = SideBet.Payout.CARD_PACK
		bet.reward_card_pack_sort = CardPack.SORT_NUMBER
		run._pay_side_bet(bet, 1.0)
		choices.append(bet.awarded_choice)
	assert_eq(run.pending_pack_choices.size(), 2)
	assert_same(run.current_pack_choice(), choices[0], "das erste zuerst")

# --- Öffnen beim KAUF ---------------------------------------------------------------------

func test_purchase_opens_at_once() -> void:
	var offer := CardPack.make(CardPack.SORT_SOUL, CardPack.QUALITY_FINE)
	var choice := run.purchase_card_pack(offer, 40)
	assert_eq(run.money, 460, "bezahlt")
	assert_not_null(choice)
	assert_same(run.current_pack_choice(), choice, "die Auswahl wartet")
	assert_eq(choice.quality, CardPack.QUALITY_FINE)
	assert_false(choice.from_bet)
	assert_ne(choice.pack, offer, "die Auslage behält ihr Angebot")

func test_purchases_queue_their_choices() -> void:
	var a := run.purchase_card_pack(CardPack.make(CardPack.SORT_NUMBER), 0)
	var b := run.purchase_card_pack(CardPack.make(CardPack.SORT_RUNE), 0)
	assert_eq(run.pending_pack_choices.size(), 2)
	assert_same(run.current_pack_choice(), a)
	run.confirm_pack_choice(a, [])
	assert_same(run.current_pack_choice(), b, "eines nach dem anderen")

func test_a_null_pack_books_nothing() -> void:
	assert_null(run.purchase_card_pack(null, 10))
	assert_eq(run.money, 500)

func test_a_new_run_has_no_open_choice() -> void:
	run.purchase_card_pack(CardPack.make(CardPack.SORT_NUMBER), 0)
	var fresh := GameRun.new_run()
	assert_true(fresh.pending_pack_choices.is_empty())

# --- Seelen-Pakete ------------------------------------------------------------------------

func test_soul_packs_reshuffle_like_card_packs() -> void:
	run.energy = 3
	var choice := _buy_open(CardPack.make(CardPack.SORT_SOUL), 0, _rng(4))
	assert_eq(run.pack_reshuffle_cost(choice), GameRun.PACK_RESHUFFLE_ENERGY)
	assert_true(run.reshuffle_pack_choice(choice, _rng(5)))
	assert_eq(choice.options.size(), 3)
	for card: Pack in choice.options:
		assert_true(card.targets_die())

func test_the_soul_market_lifts_shop_packs_but_not_bet_packs() -> void:
	_sign([DealClause.SOUL_MARKET])
	assert_eq(run.shop_soul_lift(), 1)
	var shop := 0
	var bet := 0
	for seed_value in 80:
		var a := _buy_open(CardPack.make(CardPack.SORT_SOUL), 0, _rng(seed_value))
		for card: Pack in a.options:
			shop += card.essence_rarity()
		var b := run._award_pack(CardPack.make(CardPack.SORT_SOUL), _rng(seed_value))
		for card: Pack in b.options:
			bet += card.essence_rarity()
		run.pending_pack_choices.clear()
	assert_gt(shop, bet, "nur der Laden ist gehoben")

func test_soulless_empties_the_soul_lane() -> void:
	var seat := GameRun.SHOP_PACK_LANES.find(GameRun.LANE_SOULS)
	assert_true(run.shop_seat_offered(seat))
	_sign([DealClause.SOULLESS])
	assert_false(run.shop_seat_offered(seat), "kein Seelen-Paket diese Runde")
	assert_true(run.shop_seat_offered(0), "die Karten-Bahnen bleiben")

func test_shop_quality_weights_shift_with_the_tier() -> void:
	assert_eq(CardPack.shop_quality_weights(1), [65, 27, 8])
	assert_eq(CardPack.shop_quality_weights(3), [55, 33, 12])
	assert_eq(CardPack.shop_quality_weights(10), [20, 54, 26])
	assert_eq(run.shop_card_pack_quality_weights(), [65, 27, 8])

func test_shop_text_names_quality_but_no_odds() -> void:
	var soul_pack := CardPack.make(CardPack.SORT_SOUL, CardPack.QUALITY_FINE)
	assert_eq(soul_pack.display_name, "Seelen-Paket · Edel")
	assert_eq(CardPack.make(CardPack.SORT_SOUL).display_name, "Seelen-Paket")
	var text := CardPack.info_body(soul_pack)
	assert_string_contains(text, CardPack.CHOICE_LINE)
	assert_false(text.contains("%"), "keine Chancen")

func test_side_bet_takes_the_dearest_affordable_quality() -> void:
	assert_eq(SideBet.reward_card_quality(CardPack.SORT_SOUL, 80), CardPack.QUALITY_ROYAL,
		"76 ist das teuerste bis 80")
	assert_eq(SideBet.reward_card_quality(CardPack.SORT_SOUL, 50), CardPack.QUALITY_FINE)
	assert_eq(SideBet.reward_card_quality(CardPack.SORT_SOUL, 5), CardPack.QUALITY_STANDARD,
		"nichts bezahlbar: Standard")
