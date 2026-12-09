extends GutTest
## Tests der Ladungs-Ökonomie (⚡) und des Schwarzmarkts in GameRun: Börsendeckel,
## Aufteilung in Börse und Überlauf, erste Auslage samt Ausschlüssen,
## Neuwurf-Preise und Kauf.

func _run() -> GameRun:
	GameRun.secret_projector_chance = 0.0  # die Auslage bleibt bei drei Plätzen
	GameRun.secret_powerbank_chance = 0.0
	return GameRun.new_run()

func after_all() -> void:
	GameRun.secret_powerbank_chance = GameRun.SECRET_POWERBANK_CHANCE
	GameRun.secret_projector_chance = GameRun.SECRET_PROJECTOR_CHANCE

# --- Der Projektor als Angebot ---------------------------------------------------

func _projector_run() -> GameRun:
	GameRun.secret_projector_chance = 1.0
	var run := GameRun.new_run()
	GameRun.secret_projector_chance = 0.0
	return run

func test_a_projector_takes_one_bay_and_the_stock_stays_three() -> void:
	var run := _projector_run()
	assert_eq(run.secret_stock.size(), 3, "der Projektor ist Ware wie jede andere")
	assert_eq(run.secret_stock[1][GameRun.OFFER_KIND], GameRun.KIND_PROJECTOR)
	assert_ne(run.secret_stock[2][GameRun.OFFER_KIND], GameRun.KIND_PROJECTOR, "nie zwei zugleich")
	assert_eq(int(run.secret_stock[1][GameRun.OFFER_PRICE]), GameRun.PROJECTOR_PRICE_STEP)

func test_the_projector_never_lies_in_the_charm_bay() -> void:
	var run := _run()
	run.energy = 99
	GameRun.secret_projector_chance = 1.0
	for i in 10:
		assert_true(run.reroll_secret_offer(0))
		assert_ne(run.secret_stock[0][GameRun.OFFER_KIND], GameRun.KIND_PROJECTOR)
	GameRun.secret_projector_chance = 0.0

func test_a_reroll_of_bay_two_can_bring_the_projector() -> void:
	var run := _run()
	run.energy = 99
	GameRun.secret_projector_chance = 1.0
	assert_true(run.reroll_secret_offer(2))
	assert_eq(run.secret_stock[2][GameRun.OFFER_KIND], GameRun.KIND_PROJECTOR)
	assert_true(run.reroll_secret_offer(1))
	assert_ne(run.secret_stock[1][GameRun.OFFER_KIND], GameRun.KIND_PROJECTOR, "nie zwei zugleich")
	GameRun.secret_projector_chance = 0.0

func test_buying_the_projector_adds_a_charm_place() -> void:
	var run := _projector_run()
	watch_signals(run)
	run.energy = GameRun.PROJECTOR_PRICE_STEP
	assert_true(run.buy_secret_offer(1))
	assert_eq(run.energy, 0, "der Preis ist abgebucht")
	assert_eq(run.charm_capacity(), GameRun.START_PROJECTORS + 1)
	assert_true(bool(run.secret_stock[1][GameRun.OFFER_SOLD]))
	assert_signal_emitted(run, "projectors_changed")
	assert_false(run.buy_secret_offer(1), "je Auslage einmal")

func test_the_projector_needs_its_energy() -> void:
	var run := _projector_run()
	run.energy = GameRun.PROJECTOR_PRICE_STEP - 1
	assert_false(run.buy_secret_offer(1))
	assert_eq(run.projectors, GameRun.START_PROJECTORS)

func test_the_projector_price_climbs_with_every_purchase() -> void:
	var run := _projector_run()
	run.projectors = GameRun.START_PROJECTORS + 2
	assert_eq(run.projector_price(), GameRun.PROJECTOR_PRICE_STEP * 3)

func test_no_projector_lies_out_once_all_ports_are_taken() -> void:
	var run := _projector_run()
	run.projectors = GameRun.MAX_PROJECTORS
	GameRun.secret_projector_chance = 1.0
	run._roll_secret_stock()
	GameRun.secret_projector_chance = 0.0
	assert_eq(run.projector_price(), -1)
	assert_eq(run.secret_stock.size(), 3, "die gewohnte Auslage")

## Erste Runde der gewünschten Fortschrittsstufe.
func _at_tier(run: GameRun, tier: int) -> void:
	run.luck = (tier - 1) * GameRun.LUCK_PER_TIER

## Die legendären Charms, die ein frischer Lauf überhaupt angeboten bekommt -
## Essenz-Charms fallen raus, solange ihre Seele nicht im Pool steckt.
func _legendaries() -> Array[Charm]:
	var no_souls: Array[String] = []
	var out: Array[Charm] = []
	for charm in Charm.offerable(Charm.all(), no_souls):
		if charm.rarity == Charm.RARITY_LEGENDARY:
			out.append(charm)
	return out

# --- Börse ---------------------------------------------------------------------

func test_fresh_run_starts_with_an_empty_wallet() -> void:
	var run := _run()
	assert_eq(run.energy, 0)
	assert_eq(run.secret_rerolls, 0)

func test_energy_cap_grows_only_with_storage_rows() -> void:
	var run := _run()
	assert_eq(run.energy_cap(), GameRun.ENERGY_ROW, "zu Beginn eine Fünfergruppe")
	_at_tier(run, GameRun.TIER_MAX)
	run.grant_stress_reward()
	assert_eq(run.energy_cap(), GameRun.ENERGY_ROW, "weder Stufe noch Stresstest heben ihn")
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

func test_the_powerbank_takes_the_wildcard_seat() -> void:
	var run := _powerbank_run()
	assert_eq(run.secret_stock.size(), 3)
	assert_eq(run.secret_stock[2][GameRun.OFFER_KIND], GameRun.KIND_POWERBANK)
	assert_eq(int(run.secret_stock[2][GameRun.OFFER_PRICE]), GameRun.POWERBANK_PRICE_BASE)

func test_buying_the_powerbank_lifts_the_cap_by_one_row() -> void:
	var run := _powerbank_run()
	run.energy = GameRun.POWERBANK_PRICE_BASE
	assert_true(run.buy_secret_offer(2))
	assert_eq(run.energy, 0, "der Preis ist abgebucht")
	assert_eq(run.energy_cap(), GameRun.ENERGY_ROW * 2)
	assert_eq(run.powerbank_price(), GameRun.POWERBANK_PRICE_BASE + 1, "die nächste kostet mehr")
	assert_false(run.buy_secret_offer(2), "je Auslage einmal")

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
	assert_ne(run.secret_stock[2][GameRun.OFFER_KIND], GameRun.KIND_POWERBANK)

func test_add_energy_stores_to_cap_and_returns_overflow() -> void:
	var run := _run()  # Deckel 5 (eine Reihe)
	assert_eq(run.add_energy(3), 0)
	assert_eq(run.energy, 3)
	assert_eq(run.add_energy(5), 3, "2 passen noch, 3 laufen über")
	assert_eq(run.energy, 5)
	assert_eq(run.add_energy(3), 3, "volle Börse nimmt nichts mehr")
	assert_eq(run.energy, 5)

func test_add_energy_emits_new_value() -> void:
	var run := _run()
	var seen: Array[int] = []
	run.energy_changed.connect(func(value: int) -> void: seen.append(value))
	run.add_energy(3)
	run.add_energy(9)
	assert_eq(seen.size(), 2)
	assert_eq(seen[0], 3)
	assert_eq(seen[1], 5, "beim zweiten Mal bis zum Deckel")

func test_spend_energy_clamps_at_zero_and_emits() -> void:
	var run := _run()
	run.energy = 3
	var seen: Array[int] = []
	run.energy_changed.connect(func(value: int) -> void: seen.append(value))
	run.spend_energy(5)
	assert_eq(run.energy, 0)
	assert_eq(seen.size(), 1)
	assert_eq(seen[0], 0)

func test_energy_split_previews_without_mutating() -> void:
	var run := _run()  # Deckel 5
	run.energy = 3
	var split := run.energy_split(5)
	var stored: int = split["stored"]
	var overflow: int = split["overflow"]
	assert_eq(stored, 2)
	assert_eq(overflow, 3)
	assert_eq(run.energy, 3, "Vorschau ändert den Stand nicht")

func test_energy_split_on_empty_wallet_stores_everything() -> void:
	var run := _run()
	var split := run.energy_split(5)
	var stored: int = split["stored"]
	var overflow: int = split["overflow"]
	assert_eq(stored, 5)
	assert_eq(overflow, 0)

# --- Offen ab Runde 1 ---------------------------------------------------------

func test_a_fresh_run_lays_out_its_first_stock_for_free() -> void:
	var run := _run()
	assert_eq(run.secret_stock.size(), 3, "die erste Auslage liegt ab Runde 1")
	assert_eq(run.energy, 0, "und sie hat nichts gekostet")

# --- Auslage -------------------------------------------------------------------

## Setzt den Sonderposten-Platz auf ein GRAVUR-Angebot: er führt seit den
## Katalysatoren beide Familien des Sonderbestands, und ein Test, der die Gravur-
## Karte meint, braucht sie.
func _force_engraving_slot(run: GameRun) -> void:
	run.secret_stock[1] = run._secret_engraving_offer()

func test_stock_slots_are_charm_special_wildcard() -> void:
	var run := _run()
	assert_eq(run.secret_stock[0][GameRun.OFFER_KIND], GameRun.KIND_CHARM)
	var special: String = run.secret_stock[1][GameRun.OFFER_KIND]
	assert_true(special == GameRun.KIND_ENGRAVING or special == GameRun.KIND_CATALYST
		or special == GameRun.KIND_PART,
		"unbekannte Sonderbestands-Ware: %s" % special)
	# Der dritte Platz ist die Wildcard - und sie würfelt nur noch WARE.
	var wildcard: String = run.secret_stock[2][GameRun.OFFER_KIND]
	assert_true(wildcard == GameRun.KIND_ENGRAVING or wildcard == GameRun.KIND_CATALYST
		or wildcard == GameRun.KIND_DIE
		or wildcard == GameRun.KIND_PART,
		"unbekannte Wildcard-Ware: %s" % wildcard)

	var charm: Charm = run.secret_stock[0][GameRun.OFFER_ITEM]
	assert_eq(charm.rarity, Charm.RARITY_LEGENDARY)
	assert_eq(int(run.secret_stock[0][GameRun.OFFER_PRICE]), GameRun.SECRET_CHARM_PRICE)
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
			assert_eq(int(offer[GameRun.OFFER_PRICE]),
				GameRun.secret_energy_price(Pack.catalyst_price(pack.catalyst_id)),
				"der ⚡-Preis kommt aus dem Kurs, nicht aus einer zweiten Tabelle")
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
	run.secret_stock[1] = run._secret_engraving_offer()
	run.secret_stock[2] = run._secret_engraving_offer()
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
		var run := _run()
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

func test_owned_legendaries_are_excluded_from_the_roll() -> void:
	var run := _run()
	var pool := _legendaries()
	var spared: Charm = pool.pop_back()
	for charm in pool:
		run.owned_charms.append(charm)
	run._roll_secret_stock()
	var offered: Charm = run.secret_stock[0][GameRun.OFFER_ITEM]
	assert_eq(offered.id, spared.id, "nur der noch nicht besessene Legendäre bleibt übrig")
	assert_ne(run.secret_stock[2][GameRun.OFFER_KIND], GameRun.KIND_CHARM,
		"die Wildcard führt ohnehin keine Karte mehr")

# --- Genau EINE Karte je Auslage -----------------------------------------------
# Das Hinterzimmer hat EINEN Karten-Sitz; die übrige Auslage liegt körperlich in
# der Vitrine. Also darf nie eine zweite Karte gewürfelt werden - und solange der
# legendäre Topf trägt, fehlt auch nie eine.

func _charm_count(run: GameRun) -> int:
	var seen := 0
	for offer in run.secret_stock:
		if offer[GameRun.OFFER_KIND] == GameRun.KIND_CHARM:
			seen += 1
	return seen

func test_every_stock_lays_out_exactly_one_card() -> void:
	var run := _run()
	for i in 120:
		run._roll_secret_stock()
		assert_eq(_charm_count(run), 1,
			"ein Sitz, eine Karte - nie zwei, nie null (Wurf %d)" % i)

func test_the_wildcard_never_deals_a_card() -> void:
	# Der Charm-Zweig der Wildcard ist tot: der dritte Platz würfelt nur Ware.
	var run := _run()
	for i in 120:
		run._roll_secret_stock()
		assert_ne(run.secret_stock[2][GameRun.OFFER_KIND], GameRun.KIND_CHARM,
			"der Wildcard-Platz trägt Ware, keine Karte")

func test_an_exhausted_legendary_pot_leaves_the_seat_empty() -> void:
	# Der EINE erlaubte Ausfall: ist der Topf leer, rückt eine Sonder-Gravur nach -
	# deren Kassette steht dann in der Vitrine und der Sitz bleibt leer.
	var run := _run()
	for charm in _legendaries():
		run.owned_charms.append(charm)
	run._roll_secret_stock()
	for i in 20:
		run._roll_secret_stock()
		assert_eq(_charm_count(run), 0, "keine Karte mehr zu vergeben")
		assert_eq(run.secret_stock.size(), 3, "die Plätze bleiben trotzdem besetzt")

func test_all_legendaries_owned_falls_back_to_specials() -> void:
	var run := _run()
	for charm in _legendaries():
		run.owned_charms.append(charm)
	run._roll_secret_stock()
	assert_eq(run.secret_stock.size(), 3)
	for offer in run.secret_stock:
		# Ohne Charms bleiben Sonderposten und Essenzwürfel - tot wird die
		# Auslage nie.
		assert_ne(offer[GameRun.OFFER_KIND], GameRun.KIND_CHARM, "die Auslage kann nie tot sein")

# --- Neuwurf je Fach -----------------------------------------------------------

func test_the_reroll_costs_one_energy_every_time() -> void:
	var run := _run()
	_at_tier(run, GameRun.TIER_MAX)
	run.energy = 5
	assert_eq(run.secret_reroll_cost(), 1)
	for i in 3:
		assert_true(run.reroll_secret_offer(i))
	assert_eq(run.energy, 2)
	assert_eq(run.secret_reroll_cost(), 1, "der Preis steigt nicht")
	assert_eq(run.secret_rerolls, 3, "der Zähler läuft weiter")

func test_a_reroll_touches_only_its_bay() -> void:
	var run := _run()
	run.energy = 1
	var others: Array = [run.secret_stock[0], run.secret_stock[2]]
	var before: Dictionary = run.secret_stock[1]
	var fired: Array = []
	run.secret_stock_changed.connect(func() -> void: fired.append(true))
	assert_true(run.reroll_secret_offer(1))
	assert_eq(run.secret_stock.size(), 3)
	assert_ne(run.secret_stock[1], before, "frisch gewürfelt")
	assert_same(run.secret_stock[0], others[0], "die übrigen bleiben")
	assert_same(run.secret_stock[2], others[1])
	assert_eq(fired.size(), 1)

func test_a_reroll_restocks_a_sold_bay() -> void:
	var run := _run()
	run.energy = GameRun.SECRET_CHARM_PRICE + 1
	assert_true(run.buy_secret_offer(0))
	assert_true(bool(run.secret_stock[0][GameRun.OFFER_SOLD]))
	assert_true(run.reroll_secret_offer(0))
	assert_false(bool(run.secret_stock[0][GameRun.OFFER_SOLD]), "der Platz trägt frische Ware")

func test_the_charm_bay_rerolls_a_charm() -> void:
	var run := _run()
	run.energy = 1
	var before: Charm = run.secret_stock[0][GameRun.OFFER_ITEM]
	assert_true(run.reroll_secret_offer(0))
	assert_eq(run.secret_stock[0][GameRun.OFFER_KIND], GameRun.KIND_CHARM)
	assert_ne((run.secret_stock[0][GameRun.OFFER_ITEM] as Charm).id, before.id, "ein anderer Legendärer")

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
	var run := _run()
	run.energy = GameRun.SECRET_CHARM_PRICE
	var charm: Charm = run.secret_stock[0][GameRun.OFFER_ITEM]
	assert_true(run.buy_secret_offer(0))
	assert_eq(run.energy, 0)
	assert_true(run.owned_charm_ids().has(charm.id))
	assert_true(bool(run.secret_stock[0][GameRun.OFFER_SOLD]))

## Stärke und Preis eines Angebots stammen aus DERSELBEN Zeile der Tabelle - eine
## Vierer-Karte zum Zweier-Preis wäre ein stiller Fehler.
## Die Stärke steht in der Aufschrift ("auf n Seiten"); Veredelung und Pointer prägen als Punkt.
func _grade_cells(card: Pack) -> int:
	var at := card.description.find(" auf ")
	if at < 0:
		return 1
	return int(card.description.substr(at + 5).get_slice(" ", 0))

func _is_grade_price(price: int, cells: int) -> bool:
	for grade: Dictionary in GameRun.SECRET_SPECIAL_GRADES + GameRun.SECRET_POINTER_GRADES:
		if int(grade["cells"]) == cells and int(grade["price"]) == price:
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

## Der Pointer kopiert eine ganze Seite: selten, und fast immer nur EIN Pfeil.
func test_pointer_is_rare_and_mostly_single_arrow() -> void:
	assert_lt(int(Engraving.SPECIAL_WEIGHTS[Engraving.POINTER]),
		int(Engraving.SPECIAL_WEIGHTS[Engraving.DOPING]))
	var single: Dictionary = GameRun.SECRET_POINTER_GRADES[0]
	assert_eq(int(single["cells"]), 1)
	for grade: Dictionary in GameRun.SECRET_POINTER_GRADES.slice(1):
		assert_lt(int(grade["weight"]), int(single["weight"]))
	var pointers := 0
	for i in 400:
		if Engraving.roll_special_id() == Engraving.POINTER:
			pointers += 1
	assert_lt(pointers, 100, "deutlich seltener als die Veredelung")

func test_every_grade_is_one_card_with_distinct_faces() -> void:
	for grade: Dictionary in GameRun.SECRET_SPECIAL_GRADES + GameRun.SECRET_POINTER_GRADES:
		for engraving in [Engraving.pointer_engraving(), Engraving.doping()]:
			var card := Pack.fixed_engraving_pack(engraving, 1, 0, null, int(grade["cells"]))
			assert_eq(_grade_cells(card), int(grade["cells"]), "die Aufschrift nennt die Stärke")

func test_sold_slot_cannot_be_bought_twice() -> void:
	var run := _run()
	_at_tier(run, GameRun.TIER_MAX)
	run.energy = 99  # reicht für jede Stärke
	assert_true(run.buy_secret_offer(1))
	var energy_after := run.energy
	var owned := run.owned_packs.size()
	assert_false(run.buy_secret_offer(1), "der Platz ist leer")
	assert_eq(run.energy, energy_after, "kein zweiter Abzug")
	assert_eq(run.owned_packs.size(), owned)

func test_buying_without_energy_is_rejected() -> void:
	var run := _run()
	run.energy = GameRun.SECRET_CHARM_PRICE - 1
	assert_false(run.buy_secret_offer(0))
	assert_eq(run.owned_charms.size(), 0)
	assert_false(bool(run.secret_stock[0][GameRun.OFFER_SOLD]))

func test_invalid_index_is_rejected() -> void:
	var run := _run()
	run.energy = GameRun.SECRET_CHARM_PRICE
	assert_false(run.buy_secret_offer(-1))
	assert_false(run.buy_secret_offer(run.secret_stock.size()))
	assert_eq(run.energy, GameRun.SECRET_CHARM_PRICE)

func test_buy_emits_stock_changed() -> void:
	var run := _run()
	run.energy = GameRun.SECRET_CHARM_PRICE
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

# --- Essenzwürfel: der einzige Weg an eine Schwarzmarkt-Seele --------------------

func test_the_wildcard_can_offer_an_essence_die() -> void:
	# Über viele Auslagen muss der Würfel-Platz vorkommen - er ist die einzige
	# Quelle der geheimen Essenzen. 50 Würfe verfehlen bei 34 % nur mit ~1e-9.
	var run := _run()
	run._roll_secret_stock()
	var seen_die := false
	for i in 50:
		run._roll_secret_stock()
		if run.secret_stock[2][GameRun.OFFER_KIND] == GameRun.KIND_DIE:
			seen_die = true
			var die: DieDefinition = run.secret_stock[2][GameRun.OFFER_ITEM]
			var essence := Essence.by_id(die.essence_id)
			assert_not_null(essence, "der Würfel trägt eine echte Seele")
			assert_true(essence.secret, "und zwar eine, die es nur hier gibt")
			assert_gt(int(run.secret_stock[2][GameRun.OFFER_PRICE]), 0, "und sie kostet ⚡")
	assert_true(seen_die, "der Wildcard-Platz zeigt auch Essenzwürfel")

func test_the_die_price_climbs_with_the_rarity() -> void:
	assert_lt(int(GameRun.SECRET_DIE_PRICES[Essence.Rarity.RARE]),
		int(GameRun.SECRET_DIE_PRICES[Essence.Rarity.EPIC]))
	assert_lt(int(GameRun.SECRET_DIE_PRICES[Essence.Rarity.EPIC]),
		int(GameRun.SECRET_DIE_PRICES[Essence.Rarity.LEGENDARY]))

## Der gekaufte Würfel geht als WARE ins Ausgabefach - dort sucht der Spieler den
## Platz selbst, statt dass der Laden still einen überschreibt.
func _run_with_secret_die() -> GameRun:
	var run := _run()
	run.energy = 40
	run._roll_secret_stock()
	var die := DiceOffer.make_die(DiceOffer.TEMPLATES[0])
	die.essence_id = Essence.RADON
	run.secret_stock[2] = {
		GameRun.OFFER_KIND: GameRun.KIND_DIE, GameRun.OFFER_ITEM: die,
		GameRun.OFFER_PRICE: 6, GameRun.OFFER_SOLD: false,
	}
	return run

func test_buying_an_essence_die_stashes_it_in_the_tray() -> void:
	var run := _run_with_secret_die()
	var before := run.energy
	var pool_souls: Array[String] = []
	for pool_die in run.owned_pool:
		pool_souls.append(pool_die.essence_id)
	assert_true(run.buy_secret_offer(2))
	assert_eq(run.pending_dice.size(), 1, "die Ware liegt im Ausgabefach")
	assert_eq(run.owned_packs.size(), 0, "ein Würfel wird nie versiegelt")
	assert_eq(run.energy, before - 6, "der Preis ist abgebucht")
	assert_true(bool(run.secret_stock[2][GameRun.OFFER_SOLD]), "der Platz bleibt leer")
	for i in run.owned_pool.size():
		assert_eq(run.owned_pool[i].essence_id, pool_souls[i], "der Pool bleibt unangetastet")

func test_the_stashed_secret_die_is_exactly_the_bought_die() -> void:
	var run := _run_with_secret_die()
	var bought: DieDefinition = run.secret_stock[2][GameRun.OFFER_ITEM]
	assert_true(run.buy_secret_offer(2))
	var stashed := run.pending_dice[0]
	assert_eq(stashed.essence_id, Essence.RADON, "die gesehene Seele wird geliefert")
	assert_eq(stashed.faces, bought.faces)
	assert_ne(stashed, bought, "eine eigene Instanz, kein geteilter Datensatz")

func test_buying_the_secret_die_reports_the_tray() -> void:
	var run := _run_with_secret_die()
	var fired: Array = []
	run.pending_dice_changed.connect(func() -> void: fired.append(true))
	assert_true(run.buy_secret_offer(2))
	assert_eq(fired.size(), 1)

func test_an_owned_unique_never_returns_to_the_black_market() -> void:
	var run := _run()
	run._roll_secret_stock()
	run.owned_pool[0].essence_id = Essence.ANTIMATTER
	for i in 50:
		run._roll_secret_stock()
		if run.secret_stock[2][GameRun.OFFER_KIND] != GameRun.KIND_DIE:
			continue
		var die: DieDefinition = run.secret_stock[2][GameRun.OFFER_ITEM]
		assert_ne(die.essence_id, Essence.ANTIMATTER, "Unikat schon im Besitz")
