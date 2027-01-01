extends GutTest
## Tests der Ladungs-Ökonomie (⚡) und des Schwarzmarkts in GameRun: Börsendeckel,
## Aufteilung in Börse und Überlauf, erste Auslage samt Ausschlüssen,
## Neuwurf-Preise und Kauf.

## Ohne Projektor, Powerbank und Charm: beide Fächer tragen Essenz-Paket oder Sonderbestand.
const Drive := preload("res://test/stage_drive.gd")

func _run() -> GameRun:
	GameRun.secret_projector_chance = 0.0
	GameRun.secret_powerbank_chance = 0.0
	GameRun.secret_charm_chance = 0.0
	return GameRun.new_run()

## Fach 0 trägt einen Charm.
func _charm_run() -> GameRun:
	var run := _run()
	GameRun.secret_charm_chance = 1.0
	run._roll_secret_stock()
	GameRun.secret_charm_chance = 0.0
	return run

## Bis zu einem Fünftel um den Grundpreis.
func _assert_near(price: int, base: int) -> void:
	assert_between(float(price), base * 0.8 - 0.001, base * 1.2 + 0.001)

func _charm_price(run: GameRun) -> int:
	return int(run.secret_stock[0][GameRun.OFFER_PRICE])

func after_all() -> void:
	GameRun.secret_powerbank_chance = GameRun.SECRET_POWERBANK_CHANCE
	GameRun.secret_projector_chance = GameRun.SECRET_PROJECTOR_CHANCE
	GameRun.secret_charm_chance = GameRun.SECRET_CHARM_CHANCE

# --- Der Projektor als Angebot ---------------------------------------------------

func _projector_run() -> GameRun:
	GameRun.secret_projector_chance = 1.0
	var run := GameRun.new_run()
	GameRun.secret_projector_chance = 0.0
	return run

func test_a_projector_takes_one_bay_never_both() -> void:
	var run := _projector_run()
	assert_eq(run.secret_stock.size(), GameRun.SECRET_BAYS)
	assert_eq(run.secret_stock[0][GameRun.OFFER_KIND], GameRun.KIND_PROJECTOR)
	assert_ne(run.secret_stock[1][GameRun.OFFER_KIND], GameRun.KIND_PROJECTOR, "nie zwei zugleich")
	_assert_near(int(run.secret_stock[0][GameRun.OFFER_PRICE]), GameRun.PROJECTOR_PRICE_STEP)

func test_a_reroll_can_bring_the_projector_into_either_bay() -> void:
	var run := _run()
	run.energy = 99
	GameRun.secret_projector_chance = 1.0
	assert_true(run.reroll_secret_offer(1))
	assert_eq(run.secret_stock[1][GameRun.OFFER_KIND], GameRun.KIND_PROJECTOR)
	assert_true(run.reroll_secret_offer(0))
	assert_ne(run.secret_stock[0][GameRun.OFFER_KIND], GameRun.KIND_PROJECTOR, "nie zwei zugleich")
	assert_true(run.reroll_secret_offer(1))
	assert_eq(run.secret_stock[1][GameRun.OFFER_KIND], GameRun.KIND_PROJECTOR, "das eigene Fach sperrt nicht")
	GameRun.secret_projector_chance = 0.0

func test_buying_the_projector_adds_a_charm_place() -> void:
	var run := _projector_run()
	watch_signals(run)
	run.energy = int(run.secret_stock[0][GameRun.OFFER_PRICE])
	assert_true(run.buy_secret_offer(0))
	assert_eq(run.energy, 0, "der Preis ist abgebucht")
	assert_eq(run.charm_capacity(), GameRun.START_PROJECTORS + 1)
	assert_true(bool(run.secret_stock[0][GameRun.OFFER_SOLD]))
	assert_signal_emitted(run, "projectors_changed")
	assert_false(run.buy_secret_offer(0), "je Auslage einmal")

func test_the_projector_needs_its_energy() -> void:
	var run := _projector_run()
	run.energy = int(run.secret_stock[0][GameRun.OFFER_PRICE]) - 1
	assert_false(run.buy_secret_offer(0))
	assert_eq(run.projectors, GameRun.START_PROJECTORS)

func test_the_projector_price_climbs_with_every_purchase() -> void:
	var run := _projector_run()
	for n in 2:
		run._add_projector()
	assert_eq(run.projector_price(), GameRun.PROJECTOR_PRICE_STEP * 3)

func test_no_projector_lies_out_once_all_ports_are_taken() -> void:
	var run := _projector_run()
	run.projectors = GameRun.MAX_PROJECTORS
	GameRun.secret_projector_chance = 1.0
	run._roll_secret_stock()
	GameRun.secret_projector_chance = 0.0
	assert_eq(run.projector_price(), -1)
	for offer in run.secret_stock:
		assert_ne(offer[GameRun.OFFER_KIND], GameRun.KIND_PROJECTOR)

## Hebt die Ladenstufe auf mindestens tier.
func _at_tier(run: GameRun, tier: int) -> void:
	run.stages_won = ceili((tier - 1) / float(GameRun.SHOP_TIERS_PER_STAGE))

## Die seltenen und legendären Charms, die ein frischer Lauf überhaupt angeboten bekommt -
## Essenz-Charms fallen raus, solange ihre Essenz nicht im Pool steckt.
func _secret_charms() -> Array[Charm]:
	var no_souls: Array[String] = []
	var out: Array[Charm] = []
	for charm in Charm.offerable(Charm.all(), no_souls):
		if GameRun.SECRET_CHARM_PRICES.has(charm.rarity):
			out.append(charm)
	return out

# --- Der TRESOR -----------------------------------------------------------------

func _reach_goal(run: GameRun) -> void:
	for n in Stage.STAGES_PER_GOAL:
		Drive.win(run)

func test_the_first_goal_opens_the_vault_with_a_projector() -> void:
	var run := _run()
	assert_eq(run.secret_bays(), GameRun.SECRET_BAYS)
	_reach_goal(run)
	assert_eq(run.secret_stock.size(), GameRun.SECRET_BAYS_MAX)
	var offer: Dictionary = run.secret_stock.back()
	assert_eq(offer[GameRun.OFFER_KIND], GameRun.KIND_PROJECTOR)
	_assert_near(int(offer[GameRun.OFFER_PRICE]), run.projector_price())
	_reach_goal(run)
	assert_eq(run.secret_stock.size(), GameRun.SECRET_BAYS_MAX, "nur einmal")

func test_a_listed_projector_is_not_doubled_by_the_vault() -> void:
	var run := _projector_run()
	_reach_goal(run)
	var kinds := run.secret_stock.map(func(o: Dictionary) -> String: return o[GameRun.OFFER_KIND])
	assert_eq(kinds.count(GameRun.KIND_PROJECTOR), 1)
	assert_eq(run.secret_stock.size(), GameRun.SECRET_BAYS_MAX)

# --- Börse ---------------------------------------------------------------------

func test_fresh_run_starts_with_an_empty_wallet() -> void:
	var run := _run()
	assert_eq(run.energy, 0)
	assert_eq(run.secret_rerolls, 0)

func test_energy_cap_grows_only_with_storage_rows() -> void:
	var run := _run()
	assert_eq(run.energy_cap(), 20, "zu Beginn vier Fünfergruppen")
	_at_tier(run, GameRun.TIER_MAX)
	assert_eq(run.energy_cap(), 20, "die Stufe hebt ihn nicht")
	run.storage_rows = 30
	assert_eq(run.energy_cap(), GameRun.ENERGY_CAP_LIMIT, "die Bank faßt nicht mehr")
	assert_eq(run.powerbank_price(), -1)

# --- Die Powerbank als Angebot ---------------------------------------------------

func _powerbank_run() -> GameRun:
	var run := _run()
	GameRun.secret_powerbank_chance = 1.0
	run._roll_secret_stock()
	GameRun.secret_powerbank_chance = 0.0
	return run

func test_the_powerbank_takes_one_bay_never_both() -> void:
	var run := _powerbank_run()
	assert_eq(run.secret_stock.size(), GameRun.SECRET_BAYS)
	assert_eq(run.secret_stock[0][GameRun.OFFER_KIND], GameRun.KIND_POWERBANK)
	_assert_near(int(run.secret_stock[0][GameRun.OFFER_PRICE]), GameRun.POWERBANK_PRICE_BASE)
	assert_ne(run.secret_stock[1][GameRun.OFFER_KIND], GameRun.KIND_POWERBANK, "nie zwei zugleich")

func test_buying_the_powerbank_lifts_the_cap_by_one_row() -> void:
	var run := _powerbank_run()
	run.energy = int(run.secret_stock[0][GameRun.OFFER_PRICE])
	assert_true(run.buy_secret_offer(0))
	assert_eq(run.energy, 0, "der Preis ist abgebucht")
	assert_eq(run.energy_cap(), GameRun.ENERGY_ROW * (GameRun.START_ENERGY_ROWS + 1))
	assert_eq(run.powerbank_price(), GameRun.POWERBANK_PRICE_BASE + 1, "die nächste kostet mehr")
	assert_false(run.buy_secret_offer(0), "je Auslage einmal")

func test_a_sold_powerbank_does_not_block_the_other_bay() -> void:
	var run := _powerbank_run()
	run.energy = 99
	assert_true(run.buy_secret_offer(0))
	GameRun.secret_powerbank_chance = 1.0
	assert_true(run.reroll_secret_offer(1))
	GameRun.secret_powerbank_chance = 0.0
	assert_eq(run.secret_stock[1][GameRun.OFFER_KIND], GameRun.KIND_POWERBANK)
	_assert_near(int(run.secret_stock[1][GameRun.OFFER_PRICE]), GameRun.POWERBANK_PRICE_BASE + 1)

func test_the_powerbank_price_always_fits_the_wallet() -> void:
	var run := _run()
	while run.powerbank_price() >= 0:
		assert_lte(run.powerbank_price(), run.energy_cap(), "sonst wäre sie nie kaufbar")
		run.storage_rows += 1

func test_no_powerbank_lies_out_at_the_limit() -> void:
	var run := _run()
	run.storage_rows = 30
	GameRun.secret_powerbank_chance = 1.0
	run._roll_secret_stock()
	GameRun.secret_powerbank_chance = 0.0
	for offer in run.secret_stock:
		assert_ne(offer[GameRun.OFFER_KIND], GameRun.KIND_POWERBANK, "der Speicher ist voll ausgebaut")

func test_add_energy_stores_to_cap_and_returns_overflow() -> void:
	var run := _run()  # Deckel 10 (zwei Reihen)
	assert_eq(run.add_energy(8), 0)
	assert_eq(run.energy, 8)
	assert_eq(run.add_energy(15), 3, "12 passen noch, 3 laufen über")
	assert_eq(run.energy, 20)
	assert_eq(run.add_energy(3), 3, "volle Börse nimmt nichts mehr")
	assert_eq(run.energy, 20)

func test_add_energy_emits_new_value() -> void:
	var run := _run()
	var seen: Array[int] = []
	run.energy_changed.connect(func(value: int) -> void: seen.append(value))
	run.add_energy(3)
	run.add_energy(20)
	assert_eq(seen.size(), 2)
	assert_eq(seen[0], 3)
	assert_eq(seen[1], 20, "beim zweiten Mal bis zum Deckel")

func test_spend_energy_clamps_at_zero_and_emits() -> void:
	var run := _run()
	run.energy = 3
	var seen: Array[int] = []
	run.energy_changed.connect(func(value: int) -> void: seen.append(value))
	run.spend_energy(5)
	assert_eq(run.energy, 0)
	assert_eq(seen.size(), 1)
	assert_eq(seen[0], 0)

# --- Offen ab Runde 1 ---------------------------------------------------------

func test_a_fresh_run_lays_out_its_first_stock_for_free() -> void:
	var run := _run()
	assert_eq(run.secret_stock.size(), GameRun.SECRET_BAYS, "die erste Auslage liegt ab Runde 1")
	assert_eq(run.energy, 0, "und sie hat nichts gekostet")

# --- Auslage -------------------------------------------------------------------

## Setzt den Sonderposten-Platz auf ein GRAVUR-Angebot: er führt seit den
## Katalysatoren beide Familien des Sonderbestands, und ein Test, der die Gravur-
## Karte meint, braucht sie.
func _force_engraving_slot(run: GameRun) -> void:
	run.secret_stock[1] = run._secret_engraving_offer()

func test_without_charms_both_bays_carry_ware() -> void:
	var run := _run()
	assert_eq(run.secret_stock.size(), GameRun.SECRET_BAYS)
	for offer in run.secret_stock:
		var kind: String = offer[GameRun.OFFER_KIND]
		assert_true(kind in [GameRun.KIND_ENGRAVING, GameRun.KIND_CATALYST, GameRun.KIND_PART,
			GameRun.KIND_SOUL_PACK], "unbekannte Ware: %s" % kind)

func test_a_charm_bay_lists_a_rare_or_legendary_at_its_price() -> void:
	var run := _charm_run()
	assert_eq(run.secret_stock[0][GameRun.OFFER_KIND], GameRun.KIND_CHARM)
	var charm: Charm = run.secret_stock[0][GameRun.OFFER_ITEM]
	assert_true(GameRun.SECRET_CHARM_PRICES.has(charm.rarity), "selten oder legendär")
	_assert_near(_charm_price(run), GameRun.secret_charm_price(charm))
	assert_ne(run.secret_stock[1][GameRun.OFFER_KIND], GameRun.KIND_CHARM, "nie zwei zugleich")

func test_every_high_rarity_turns_up_and_legendaries_are_rarer() -> void:
	var run := _run()
	var counts := {Charm.RARITY_RARE: 0, Charm.RARITY_EPIC: 0, Charm.RARITY_LEGENDARY: 0}
	GameRun.secret_charm_chance = 1.0
	for i in 300:
		run._roll_secret_stock()
		var charm: Charm = run.secret_stock[0][GameRun.OFFER_ITEM]
		counts[charm.rarity] += 1
	GameRun.secret_charm_chance = 0.0
	assert_gt(int(counts[Charm.RARITY_EPIC]), 0)
	assert_gt(int(counts[Charm.RARITY_LEGENDARY]), 0)
	assert_gt(int(counts[Charm.RARITY_RARE]), int(counts[Charm.RARITY_LEGENDARY]))

func test_no_charm_is_guaranteed() -> void:
	var run := _run()
	GameRun.secret_charm_chance = GameRun.SECRET_CHARM_CHANCE
	var without := 0
	for i in 60:
		run._roll_secret_stock()
		if _charm_count(run) == 0:
			without += 1
	GameRun.secret_charm_chance = 0.0
	assert_gt(without, 0, "manche Auslage führt keinen Charm")

func test_a_special_engraving_pairs_strength_and_price() -> void:
	var run := _run()
	_force_engraving_slot(run)
	var card: Pack = run.secret_stock[1][GameRun.OFFER_ITEM]
	assert_true(Engraving.is_special_id(card.fixed_engraving.id), "Sonderbestand statt Regalware")
	assert_true(_is_grade_price(int(run.secret_stock[1][GameRun.OFFER_PRICE]),
		_grade_cells(card)), "Stärke und Preis kommen als Paar")
	assert_false(bool(run.secret_stock[0][GameRun.OFFER_SOLD]))

# --- Katalysatoren im Hinterzimmer ---------------------------------------------

## Sie kommen wirklich vor, und dann als fertige Kassette zu ihrem eigenen ⚡-Preis.
func test_the_special_slot_also_lists_catalysts() -> void:
	var seen := {}
	for i in 60:
		var run := _run()
		for offer in run.secret_stock:
			if offer[GameRun.OFFER_KIND] != GameRun.KIND_CATALYST:
				continue
			var pack: Pack = offer[GameRun.OFFER_ITEM]
			assert_true(pack.is_catalyst())
			_assert_near(int(offer[GameRun.OFFER_PRICE]), GameRun.secret_energy_price(Pack.catalyst_price(pack.catalyst_id)))
			seen[pack.catalyst_id] = true
	assert_gt(seen.size(), 0, "das Hinterzimmer führt sie")

## Zwei gleiche Katalysator-Plätze lesen sich als Fehler - genau wie zwei gleiche
## Sonderposten.
func test_the_stock_never_lists_a_catalyst_twice() -> void:
	for i in 40:
		var run := _run()
		var ids: Array[String] = []
		for offer in run.secret_stock:
			if offer[GameRun.OFFER_KIND] != GameRun.KIND_CATALYST:
				continue
			var pack: Pack = offer[GameRun.OFFER_ITEM]
			assert_false(ids.has(pack.catalyst_id), "kein Katalysator doppelt")
			ids.append(pack.catalyst_id)

func test_buying_a_catalyst_stocks_the_sealed_cassette() -> void:
	var run := _run()
	# Liegt der eine Katalysator schon aus, gäbe es keinen zweiten.
	run.secret_stock[0] = run._secret_engraving_offer()
	run.secret_stock[1] = run._secret_engraving_offer()
	run.secret_stock[1] = run._secret_catalyst_offer()
	run.energy = 99
	var pack: Pack = run.secret_stock[1][GameRun.OFFER_ITEM]
	var price := run.secret_offer_price(run.secret_stock[1])
	assert_true(run.buy_secret_offer(1))
	assert_eq(run.energy, 99 - price)
	assert_eq(run.owned_packs.size(), 1)
	assert_eq(run.owned_packs[0].catalyst_id, pack.catalyst_id)
	assert_eq(Pack.shelf_of(run.owned_packs[0]), Pack.SHELF_SPECIAL)

## Der Kurs ist EINER: aufgerundet, nie unter 1 ⚡.
func test_the_energy_price_follows_the_house_rate() -> void:
	assert_eq(GameRun.secret_energy_price(30), 3, "$30 = 3 ⚡")
	assert_eq(GameRun.secret_energy_price(14), 2)
	assert_eq(GameRun.secret_energy_price(8), 1)
	assert_eq(GameRun.secret_energy_price(0), 1, "nie geschenkt")

func test_stock_never_lists_a_charm_twice() -> void:
	for i in 10:
		var run := _charm_run()
		var ids: Array[String] = []
		for offer in run.secret_stock:
			if offer[GameRun.OFFER_KIND] == GameRun.KIND_CHARM:
				var charm: Charm = offer[GameRun.OFFER_ITEM]
				assert_false(ids.has(charm.id), "kein Charm doppelt in der Auslage")
				ids.append(charm.id)

func test_stock_never_lists_a_special_twice() -> void:
	# Zwei gleiche Sonderposten zum selben Preis lesen sich als Fehler. Nur wenn
	# mehr Plätze als Sonderposten da sind, sind Wiederholungen erlaubt.
	var specials := 0
	for engraving in Engraving.all():
		if Engraving.is_special_id(engraving.id):
			specials += 1
	for i in 20:
		var run := _run()
		var ids: Array[String] = []
		for offer in run.secret_stock:
			if offer[GameRun.OFFER_KIND] != GameRun.KIND_ENGRAVING:
				continue
			var engraving: Engraving = (offer[GameRun.OFFER_ITEM] as Pack).fixed_engraving
			if ids.size() < specials:
				assert_false(ids.has(engraving.id), "kein Sonderposten doppelt in der Auslage")
			ids.append(engraving.id)

func test_owned_charms_are_excluded_from_the_roll() -> void:
	var run := _run()
	var pool := _secret_charms()
	var spared: Charm = pool.pop_back()
	for charm in pool:
		run.owned_charms.append(charm)
	GameRun.secret_charm_chance = 1.0
	run._roll_secret_stock()
	GameRun.secret_charm_chance = 0.0
	var offered: Charm = run.secret_stock[0][GameRun.OFFER_ITEM]
	assert_eq(offered.id, spared.id, "nur der noch nicht besessene bleibt übrig")

func _charm_count(run: GameRun) -> int:
	var seen := 0
	for offer in run.secret_stock:
		if offer[GameRun.OFFER_KIND] == GameRun.KIND_CHARM:
			seen += 1
	return seen

func test_a_stock_never_lays_out_two_charms() -> void:
	var run := _run()
	GameRun.secret_charm_chance = 1.0
	for i in 60:
		run._roll_secret_stock()
		assert_eq(_charm_count(run), 1, "Wurf %d" % i)
	GameRun.secret_charm_chance = 0.0

func test_an_exhausted_charm_pool_falls_back_to_ware() -> void:
	var run := _run()
	for charm in _secret_charms():
		run.owned_charms.append(charm)
	GameRun.secret_charm_chance = 1.0
	for i in 20:
		run._roll_secret_stock()
		assert_eq(_charm_count(run), 0, "keine Karte mehr zu vergeben")
		assert_eq(run.secret_stock.size(), GameRun.SECRET_BAYS, "die Plätze bleiben trotzdem besetzt")
	GameRun.secret_charm_chance = 0.0

# --- Neuwurf je Fach -----------------------------------------------------------

func test_the_reroll_costs_one_energy_every_time() -> void:
	var run := _run()
	_at_tier(run, GameRun.TIER_MAX)
	run.energy = 5
	assert_eq(run.secret_reroll_cost(), 1)
	for i in 3:
		assert_true(run.reroll_secret_offer(i % GameRun.SECRET_BAYS))
	assert_eq(run.energy, 2)
	assert_eq(run.secret_reroll_cost(), 1, "der Preis steigt nicht")
	assert_eq(run.secret_rerolls, 3, "der Zähler läuft weiter")

func test_a_reroll_touches_only_its_bay() -> void:
	var run := _run()
	run.energy = 1
	var other: Dictionary = run.secret_stock[0]
	var before: Dictionary = run.secret_stock[1]
	var fired: Array = []
	run.secret_stock_changed.connect(func() -> void: fired.append(true))
	assert_true(run.reroll_secret_offer(1))
	assert_eq(run.secret_stock.size(), GameRun.SECRET_BAYS)
	assert_ne(run.secret_stock[1], before, "frisch gewürfelt")
	assert_same(run.secret_stock[0], other, "das andere bleibt")
	assert_eq(fired.size(), 1)

func test_a_reroll_restocks_a_sold_bay() -> void:
	var run := _charm_run()
	run.energy = _charm_price(run) + 1
	assert_true(run.buy_secret_offer(0))
	assert_true(bool(run.secret_stock[0][GameRun.OFFER_SOLD]))
	assert_true(run.reroll_secret_offer(0))
	assert_false(bool(run.secret_stock[0][GameRun.OFFER_SOLD]), "der Platz trägt frische Ware")

func test_a_charm_reroll_brings_another_charm() -> void:
	var run := _charm_run()
	run.energy = 1
	var before: Charm = run.secret_stock[0][GameRun.OFFER_ITEM]
	GameRun.secret_charm_chance = 1.0
	assert_true(run.reroll_secret_offer(0))
	GameRun.secret_charm_chance = 0.0
	assert_eq(run.secret_stock[0][GameRun.OFFER_KIND], GameRun.KIND_CHARM)
	assert_ne((run.secret_stock[0][GameRun.OFFER_ITEM] as Charm).id, before.id, "ein anderer")

func test_reroll_without_energy_changes_nothing() -> void:
	var run := _run()
	run.energy = 0
	var before: Dictionary = run.secret_stock[1]
	assert_false(run.reroll_secret_offer(1))
	assert_false(run.reroll_secret_offer(7), "kein Platz 7")
	assert_eq(run.secret_rerolls, 0)
	assert_same(run.secret_stock[1], before, "Auslage unverändert")

# --- Kauf ----------------------------------------------------------------------

func test_buying_a_charm_spends_energy_and_docks_it() -> void:
	var run := _charm_run()
	run.energy = _charm_price(run)
	var charm: Charm = run.secret_stock[0][GameRun.OFFER_ITEM]
	assert_true(run.buy_secret_offer(0))
	assert_eq(run.energy, 0)
	assert_true(run.owned_charm_ids().has(charm.id))
	assert_true(bool(run.secret_stock[0][GameRun.OFFER_SOLD]))

## Stärke und Preis eines Angebots stammen aus DERSELBEN Zeile der Tabelle - eine
## Vierer-Karte zum Zweier-Preis wäre ein stiller Fehler.
## Die Stärke steht in der Aufschrift ("auf n Seiten"); der Pointer prägt als Punkt.
func _grade_cells(card: Pack) -> int:
	var at := card.description.find(" auf ")
	if at < 0:
		return 1
	return int(card.description.substr(at + 5).get_slice(" ", 0))

func _is_grade_price(price: int, cells: int) -> bool:
	for grade: Dictionary in GameRun.SECRET_SPECIAL_GRADES + GameRun.SECRET_POINTER_GRADES:
		if int(grade["cells"]) == cells and absf(price - int(grade["price"])) <= int(grade["price"]) * 0.2 + 0.001:
			return true
	return false

## Der Schwarzmarkt verkauft nie mehr als EINE Karte auf einmal (Spieler-Entscheid
## 2026-10-29): statt eines Bündels eine starke Karte mit mehreren Zellen.
func test_buying_a_special_engraving_stocks_one_strong_card() -> void:
	var run := _run()
	_force_engraving_slot(run)
	run.energy = 99
	var shown: Pack = run.secret_stock[1][GameRun.OFFER_ITEM]
	var price := run.secret_offer_price(run.secret_stock[1])
	assert_true(run.buy_secret_offer(1))
	assert_eq(run.energy, 99 - price)
	assert_eq(run.owned_packs.size(), 1, "genau EINE Karte im Lager")
	var pack: Pack = run.owned_packs[0]
	assert_eq(pack, shown, "gekauft wird die Karte, die ausliegt - samt ihrem Netz")
	assert_eq(pack.count, 1)
	if pack.fixed_engraving.id != Engraving.POINTER:
		assert_gt(_grade_cells(pack), 1, "und sie ist STARK: mehrere Seiten")

## Der Pointer kopiert eine ganze Seite: fast immer nur EIN Pfeil.
func test_pointer_is_mostly_single_arrow() -> void:
	var single: Dictionary = GameRun.SECRET_POINTER_GRADES[0]
	assert_eq(int(single["cells"]), 1)
	for grade: Dictionary in GameRun.SECRET_POINTER_GRADES.slice(1):
		assert_lt(int(grade["weight"]), int(single["weight"]))
	assert_eq(Engraving.roll_special_id(), Engraving.POINTER, "der einzige Sonderposten")

func test_every_grade_is_one_card_with_distinct_faces() -> void:
	for grade: Dictionary in GameRun.SECRET_SPECIAL_GRADES + GameRun.SECRET_POINTER_GRADES:
		for engraving in [Engraving.pointer_engraving()]:
			var card := Pack.fixed_engraving_pack(engraving, 1, 0, null, int(grade["cells"]))
			assert_eq(_grade_cells(card), int(grade["cells"]), "die Aufschrift nennt die Stärke")

func test_sold_slot_cannot_be_bought_twice() -> void:
	var run := _run()
	_at_tier(run, GameRun.TIER_MAX)
	run.energy = 99  # reicht für jede Stärke
	_force_engraving_slot(run)
	assert_true(run.buy_secret_offer(1))
	var energy_after := run.energy
	var owned := run.owned_packs.size()
	assert_false(run.buy_secret_offer(1), "der Platz ist leer")
	assert_eq(run.energy, energy_after, "kein zweiter Abzug")
	assert_eq(run.owned_packs.size(), owned)

func test_buying_without_energy_is_rejected() -> void:
	var run := _charm_run()
	run.energy = _charm_price(run) - 1
	assert_false(run.buy_secret_offer(0))
	assert_eq(run.owned_charms.size(), 0)
	assert_false(bool(run.secret_stock[0][GameRun.OFFER_SOLD]))

func test_invalid_index_is_rejected() -> void:
	var run := _charm_run()
	run.energy = 5
	assert_false(run.buy_secret_offer(-1))
	assert_false(run.buy_secret_offer(run.secret_stock.size()))
	assert_eq(run.energy, 5)

func test_buy_emits_stock_changed() -> void:
	var run := _charm_run()
	run.energy = _charm_price(run)
	var fired: Array = []
	run.secret_stock_changed.connect(func() -> void: fired.append(true))
	assert_true(run.buy_secret_offer(0))
	assert_eq(fired.size(), 1)

## Beide Kaufwege gehen durch _grant_charm - der Lumpensammler würfelt seine
## Glückszahl also auch auf dem Schwarzmarkt sofort.
func test_rag_collector_rolls_its_number_on_either_path() -> void:
	var shop := _run()
	shop.purchase_charm(Charm.rag_collector(), 0)
	assert_between(shop.lumpensammler_value, 1, 6)

	var market := _run()
	market.energy = 8
	market.secret_stock.clear()
	market.secret_stock.append({
		GameRun.OFFER_KIND: GameRun.KIND_CHARM,
		GameRun.OFFER_ITEM: Charm.rag_collector(),
		GameRun.OFFER_PRICE: 8,
		GameRun.OFFER_SOLD: false,
	})
	assert_true(market.buy_secret_offer(0))
	assert_between(market.lumpensammler_value, 1, 6)

# --- Essenz-Paket „Hinterzimmer“: der einzige Weg an eine Schwarzmarkt-Essenz ------

func test_a_bay_can_offer_a_back_room_soul_pack() -> void:
	var run := _run()
	var seen := false
	for i in 50:
		run._roll_secret_stock()
		var packs := 0
		for offer in run.secret_stock:
			if offer[GameRun.OFFER_KIND] != GameRun.KIND_SOUL_PACK:
				continue
			seen = true
			packs += 1
			var card_pack: CardPack = offer[GameRun.OFFER_ITEM]
			assert_true(card_pack.is_soul())
			assert_true(card_pack.secret, "das Hinterzimmer-Paket")
			_assert_near(int(offer[GameRun.OFFER_PRICE]), int(GameRun.SECRET_SOUL_PACK_PRICES[card_pack.rarity]))
		assert_lte(packs, 1, "nie zwei zugleich")
	assert_true(seen, "die Fächer zeigen auch das Essenz-Paket")

func _run_with_soul_pack() -> GameRun:
	var run := _run()
	run.energy = 40
	run._roll_secret_stock()
	run.secret_stock[1] = {
		GameRun.OFFER_KIND: GameRun.KIND_SOUL_PACK, GameRun.OFFER_ITEM: CardPack.secret_soul_pack(),
		GameRun.OFFER_PRICE: 10, GameRun.OFFER_SOLD: false,
	}
	return run

func test_buying_the_soul_pack_opens_it_at_once() -> void:
	var run := _run_with_soul_pack()
	var before := run.energy
	assert_true(run.buy_secret_offer(1))
	assert_eq(run.energy, before - 10, "der Preis ist abgebucht")
	assert_true(bool(run.secret_stock[1][GameRun.OFFER_SOLD]), "der Platz bleibt leer")
	var choice := run.current_pack_choice()
	assert_not_null(choice, "es öffnet sofort")
	assert_true(choice.is_souls())
	assert_eq(choice.option_count(), 3)
	assert_eq(choice.picks, 1)
	for card: Pack in choice.options:
		assert_true(card.essence_rarity() >= int(Essence.Rarity.RARE), "ab selten")
	assert_eq(run.owned_packs.size(), 0, "gebucht wird erst mit der Wahl")

func test_an_owned_unique_never_returns_from_the_back_room() -> void:
	var run := _run_with_soul_pack()
	run.owned_pool[0].essence_id = Essence.ANTIMATTER
	for i in 60:
		var cards := DiceOffer.roll_soul_cards(CardPack.secret_soul_pack(), run.owned_essence_ids())
		for card in cards:
			assert_ne(card.essence_id, Essence.ANTIMATTER, "Unikat schon im Besitz")

## Der gezeigte Preis gilt, auch wenn mit dem weichenden Charm sein Nachlaß geht.
func test_a_charm_swap_pays_energy_and_returns_money() -> void:
	var run := _run()
	var charm := Charm.spotlight()
	run.secret_stock[0] = run._secret_offer(GameRun.KIND_CHARM, charm, 10)
	run.owned_charms = [Charm.fenced_goods()] as Array[Charm]
	while not run.charms_full():
		run.owned_charms.append(Charm.rabbits_foot())
	var price := run.secret_offer_price(run.secret_stock[0])
	assert_lt(price, 10)
	run.energy = price - 1
	assert_false(run.buy_secret_offer(0, false, 0), "zu wenig Energie")
	run.energy = price
	assert_false(run.buy_secret_offer(0), "niemand weicht")
	assert_false(run.buy_secret_offer(0, false, run.owned_charms.size()), "den gibt es nicht")
	assert_eq(run.energy, price)
	var money := run.money
	var worth := run.charm_sell_value(0)
	assert_true(run.buy_secret_offer(0, false, 0))
	assert_eq([run.energy, run.money], [0, money + worth])
	assert_eq([run.owned_charms.size(), run.owned_charms.back()], [run.charm_capacity(), charm])
	assert_false(run.charm_ids().has(Charm.FENCED_GOODS))
