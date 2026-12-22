extends GutTest
## Die PAKET-AUSWAHL: drei Optionen, eine Wahl, Öffnen beim KAUF, Bestätigen, Neu mischen
## und die Charms - für Karten- und Essenz-Pakete.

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
		for rarity in CardPack.rarities_of(pack_sort):
			var cards := _buy_open(CardPack.make(pack_sort, rarity), 0, _rng(rarity + 1))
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

# --- Öffnen beim KAUF ---------------------------------------------------------------------

func test_purchase_opens_at_once() -> void:
	var offer := CardPack.make(CardPack.SORT_SOUL, Pack.RARITY_RARE)
	var choice := run.purchase_card_pack(offer, 40)
	assert_eq(run.money, 460, "bezahlt")
	assert_not_null(choice)
	assert_same(run.current_pack_choice(), choice, "die Auswahl wartet")
	assert_eq(choice.rarity, Pack.RARITY_RARE)
	assert_ne(choice.pack, offer, "die Auslage behält ihr Angebot")

func test_purchases_queue_their_choices() -> void:
	var a := run.purchase_card_pack(CardPack.make(CardPack.SORT_NUMBER), 0)
	var b := run.purchase_card_pack(CardPack.make(CardPack.SORT_MATERIAL), 0)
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

# --- Essenz-Pakete ------------------------------------------------------------------------

func test_soul_packs_reshuffle_like_card_packs() -> void:
	run.energy = 3
	var choice := _buy_open(CardPack.make(CardPack.SORT_SOUL), 0, _rng(4))
	assert_eq(run.pack_reshuffle_cost(choice), GameRun.PACK_RESHUFFLE_ENERGY)
	assert_true(run.reshuffle_pack_choice(choice, _rng(5)))
	assert_eq(choice.options.size(), 3)
	for card: Pack in choice.options:
		assert_true(card.targets_die())
