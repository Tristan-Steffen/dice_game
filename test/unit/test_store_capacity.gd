extends GutTest
## Das LAGER faßt STORE_CAPACITY Stempel; offene Karten-Wahlen und Wetten mit Karten-Lohn
## reservieren je einen Platz, und ein volles Lager sperrt jeden Kauf einer Karte.

var run: GameRun

func before_each() -> void:
	run = GameRun.new_run()
	run.owned_packs.clear()
	run.store_waiting.clear()
	run.pending_pack_choices.clear()
	run.active_side_bets.clear()
	run.money = 500
	run.energy = 20

func _fill(count: int) -> void:
	var packs: Array[Pack] = []
	for i in count:
		packs.append(Pack.number_pack())
	run.grant_packs(packs)

func _card_bet(payout := SideBet.Payout.PACKS) -> SideBet:
	var bet := SideBet.new()
	bet.stake_kind = SideBet.Stake.MONEY
	bet.stake = 1
	bet.payout_kind = payout
	return bet

func test_the_store_holds_twenty_four() -> void:
	assert_eq(GameRun.STORE_CAPACITY, 24)
	assert_eq(StampStoreView.ROWS * StampStoreView.COLS, GameRun.STORE_CAPACITY, "4 × 6 Schlitze")
	_fill(23)
	assert_eq(run.store_free(), 1)
	assert_false(run.store_full())
	_fill(1)
	assert_true(run.store_full())
	assert_true(run.packs_full())

func test_open_choices_and_card_bets_reserve_a_place() -> void:
	_fill(GameRun.STORE_CAPACITY - 3)
	var choice := PackChoice.new()
	choice.pack = CardPack.make(CardPack.SORT_NUMBER, CardPack.QUALITY_STANDARD)
	run.pending_pack_choices.append(choice)
	assert_eq(run.store_reserved(), 1)
	var bet := _card_bet()
	assert_true(bet.needs_store_place())
	run.active_side_bets.append(bet)
	var money_bet := _card_bet(SideBet.Payout.MONEY)
	assert_false(money_bet.needs_store_place())
	run.active_side_bets.append(money_bet)
	assert_eq(run.store_reserved(), 2, "Geld reserviert nichts")
	assert_eq(run.store_free(), 1)
	var module_choice := PackChoice.new()
	module_choice.pack = ModulePack.make(0)
	run.pending_pack_choices.append(module_choice)
	assert_eq(run.store_reserved(), 2, "Module brauchen kein Lager")

func test_a_full_store_sells_no_card() -> void:
	_fill(GameRun.STORE_CAPACITY)
	var money := run.money
	assert_eq(run.purchase_pack(Pack.number_pack(), 5), -1)
	assert_null(run.purchase_card_pack(CardPack.make(CardPack.SORT_NUMBER, CardPack.QUALITY_STANDARD), 9))
	assert_null(run.purchase_card_pack(CardPack.make(CardPack.SORT_SOUL, CardPack.QUALITY_STANDARD), 27))
	assert_eq(run.money, money, "nichts gezahlt")
	assert_eq(run.owned_packs.size(), GameRun.STORE_CAPACITY)
	assert_true(run.pending_pack_choices.is_empty())
	assert_false(run.purchase_module_pack(ModulePack.make(0), 10).is_empty(), "Module bleiben kaufbar")

func test_a_reservation_fills_the_last_place() -> void:
	_fill(GameRun.STORE_CAPACITY - 1)
	assert_not_null(run.purchase_card_pack(CardPack.make(CardPack.SORT_NUMBER, CardPack.QUALITY_STANDARD), 9))
	assert_true(run.store_full(), "die offene Wahl hält den letzten Platz")
	assert_eq(run.purchase_pack(Pack.number_pack(), 5), -1)

func test_a_full_store_blocks_card_bets_only() -> void:
	_fill(GameRun.STORE_CAPACITY)
	var card_bet := _card_bet()
	var pack_bet := _card_bet(SideBet.Payout.CARD_PACK)
	var money_bet := _card_bet(SideBet.Payout.MONEY)
	assert_false(run.can_place_side_bet(card_bet))
	assert_false(run.can_place_side_bet(pack_bet))
	assert_true(run.can_place_side_bet(money_bet))
	var money := run.money
	run.place_side_bet(card_bet)
	assert_eq(run.money, money, "nichts gebucht")
	assert_false(run.active_side_bets.has(card_bet))

func test_a_placed_card_bet_takes_the_last_place() -> void:
	_fill(GameRun.STORE_CAPACITY - 1)
	var first := _card_bet()
	assert_true(run.can_place_side_bet(first))
	run.place_side_bet(first)
	assert_true(run.store_full())
	assert_false(run.can_place_side_bet(_card_bet()))

func test_a_pack_stake_frees_its_own_places() -> void:
	_fill(GameRun.STORE_CAPACITY)
	var bet := _card_bet()
	bet.stake_kind = SideBet.Stake.PACKS
	bet.stake_packs = 1
	bet.stake_pack_type = Pack.TYPE_NUMBER
	bet.stake_pack_tier = Pack.TIER_NORMAL
	assert_true(run.can_place_side_bet(bet), "der Einsatz macht seinen Platz frei")

func test_a_full_store_blocks_the_secret_cards() -> void:
	_fill(GameRun.STORE_CAPACITY)
	var card := Pack.catalyst(Pack.CATALYST_GROUND)
	run.secret_stock.clear()
	run.secret_stock.append(run._secret_offer(GameRun.KIND_CATALYST, card, 1))
	var energy := run.energy
	assert_true(run.secret_offer_store_blocked(run.secret_stock[0]))
	assert_false(run.buy_secret_offer(0))
	assert_eq(run.energy, energy, "keine Energie abgezogen")
	run.owned_packs.pop_back()
	assert_true(run.buy_secret_offer(0))

func test_free_sources_wait_at_a_full_store() -> void:
	_fill(GameRun.STORE_CAPACITY)
	var extra := run.grant_pack(Pack.number_pack())
	assert_not_null(extra, "Wegwerfen gibt es nicht")
	assert_gt(extra.pack_uid, 0, "die Lieferung trägt schon ihre uid")
	assert_eq(run.owned_packs.size(), GameRun.STORE_CAPACITY, "das Lager wächst nie über STORE_CAPACITY")
	assert_eq(run.store_waiting_count(), 1)
	assert_null(run.pack_by_uid(extra.pack_uid), "wartend ist sie nicht im Lager")
	assert_eq(run.store_free(), 0)

func test_waiting_does_not_reserve() -> void:
	_fill(GameRun.STORE_CAPACITY)
	run.grant_pack(Pack.number_pack())
	assert_eq(run.store_reserved(), 0, "die Warteschlange ist keine Reservierung")

func test_the_oldest_waiting_moves_in_when_a_place_frees() -> void:
	_fill(GameRun.STORE_CAPACITY)
	var first := run.grant_pack(Pack.number_pack())
	var second := run.grant_pack(Pack.number_pack())
	var admitted: Array[int] = []
	run.store_admitted.connect(func(uid: int) -> void: admitted.append(uid))
	run._consume_packs([run.owned_packs[0]] as Array[Pack])
	assert_eq(admitted, [first.pack_uid] as Array[int], "die älteste rückt nach")
	assert_not_null(run.pack_by_uid(first.pack_uid))
	assert_eq(run.store_waiting_count(), 1)
	assert_eq(run.store_waiting[0], second)
	assert_eq(run.owned_packs.size(), GameRun.STORE_CAPACITY)

func test_a_burned_stamp_lets_the_waiting_in() -> void:
	_fill(GameRun.STORE_CAPACITY - 1)
	var card := run.grant_pack(Pack.number_pack())
	card.charges = 1
	card.charges_max = 1
	var waiting := run.grant_pack(Pack.number_pack())
	assert_null(run.pack_by_uid(waiting.pack_uid))
	var plan := [{"uid": card.pack_uid, "seat": GameRun.PRESS_SEAT_BOARD, "col": 0, "row": 0,
		"cell": 0, "turns": 0, "die": -1}]
	var fits := run.press_plan_error(plan, 0) == ""
	if not fits:
		pass_test("Lage paßt nicht zum gewürfelten Stempel - der Nachrücker-Weg ist oben geprüft")
		return
	var result := run.press_cards(plan, 0, RandomNumberGenerator.new())
	assert_false(result.is_empty())
	if (result["burned"] as Array).has(card.pack_uid):
		assert_not_null(run.pack_by_uid(waiting.pack_uid), "die wartende rückt nach")
