extends GutTest
## Das MODUL-PAKET: die Seltenheits-Stufe steht beim Kauf fest. Der Kauf würfelt drei Module
## nach pending_parts, eines davon darf eingebaut werden - der Rest verfällt mit dem Beutel.

var run: GameRun

func before_each() -> void:
	run = GameRun.new_run()
	run.money = 500

func _rng(seed_value: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return rng

# --- Inhalt ---------------------------------------------------------------------

func test_three_options_one_install() -> void:
	for grade in ModulePack.GRADES:
		var parts := run.purchase_module_pack(ModulePack.make(grade), 0, _rng(grade))
		assert_eq(parts.size(), 3, "Stufe %d: drei Module" % grade)
		assert_eq(run.module_keeps, 1, "eines einbauen")
		run.pending_parts.clear()
		run.module_keeps = 0

## Die Preise Zahl für Zahl: Gewöhnlich, Ungewöhnlich, Selten, Episch.
func test_prices_are_the_table() -> void:
	var expected := [10, 12, 14, 19]
	for grade in ModulePack.GRADES:
		assert_eq(ModulePack.price_of(grade), int(expected[grade]), "Stufe %d" % grade)
		assert_eq(ModulePack.make(grade).price, int(expected[grade]))

func test_one_module_has_the_grade_and_none_is_rarer() -> void:
	for grade in ModulePack.GRADES:
		for seed_value in 40:
			var best := -1
			for part in ModulePack.roll_contents(ModulePack.make(grade), -1, _rng(seed_value)):
				best = maxi(best, ModulePack.rank_of(part))
			assert_eq(best, grade, "Seed %d" % seed_value)

func test_contents_are_shop_modules_without_duplicates_and_own_instances() -> void:
	var rng := _rng(5)
	for i in 30:
		var parts := ModulePack.roll_contents(ModulePack.make(i % 3), -1, rng)
		assert_eq(parts.size(), PackChoice.OPTIONS, "drei Optionen")
		var ids := {}
		for part in parts:
			assert_false(part.secret, "nie ein Schwarzmarkt-Teil")
			assert_false(ids.has(part.id), "keine Dublette")
			ids[part.id] = true
	var a := ModulePack.roll_contents(ModulePack.make(0), 1, _rng(1))
	var b := ModulePack.roll_contents(ModulePack.make(0), 1, _rng(1))
	assert_eq(a[0].id, b[0].id)
	assert_ne(a[0], b[0], "je Wurf eigene Instanzen")

func test_the_shop_grade_weights_climb_with_the_tier() -> void:
	var low := ModulePack.shop_grade_weights(1)
	var high := ModulePack.shop_grade_weights(10)
	assert_eq(low, ModulePack.SHOP_GRADE_WEIGHTS)
	assert_lt(int(high[0]), int(low[0]))
	assert_gt(int(high[ModulePack.GRADE_EPIC]), int(low[ModulePack.GRADE_EPIC]))

func test_name_and_info_say_the_grade_never_the_modules() -> void:
	var bag := ModulePack.make(ModulePack.GRADE_EPIC)
	assert_eq(bag.display_name, "Modul-Paket · Episch")
	assert_eq(ModulePack.make(0).display_name, "Modul-Paket")
	assert_string_contains(ModulePack.info_body(bag), ModulePack.CHOICE_LINE)
	assert_eq(ModulePack.grade_tint(ModulePack.GRADE_RARE),
		ComboPart.RARITY_COLORS[ComboPart.RARITY_RARE], "die Farbe der Seltenheit")

# --- Kauf -------------------------------------------------------------------------

func test_buying_stashes_every_module_and_opens_no_choice() -> void:
	var bag := ModulePack.make(ModulePack.GRADE_RARE)
	var parts := run.purchase_module_pack(bag, 14, _rng(4))
	assert_eq(run.money, 486)
	assert_eq(parts.size(), 3)
	assert_eq(run.pending_parts.size(), 3, "alle liegen in der Grube")
	assert_eq(run.module_keeps, 1)
	for i in parts.size():
		assert_same(run.pending_parts[i], parts[i], "geliefert wird, was wartet")
		assert_true(parts[i].from_pack, "aus dem Paket: sein Einbau darf verdrängen")
	assert_true(run.pending_pack_choices.is_empty(), "keine Auswahl")

func test_two_bags_add_their_installs() -> void:
	run.purchase_module_pack(ModulePack.make(0), 0, _rng(1))
	run.purchase_module_pack(ModulePack.make(0), 0, _rng(2))
	assert_eq(run.module_keeps, 2)

func test_installing_the_kept_module_lapses_the_rest() -> void:
	var parts := run.purchase_module_pack(ModulePack.make(0), 0, _rng(2))
	assert_true(run.install_pending_part_at(0, 0, 0))
	assert_true(run.pending_parts.is_empty(), "die Wahl ist aufgebraucht")
	assert_eq(run.last_lapsed_parts.size(), 2, "zwei verfallen mit dem Beutel")
	for part in run.last_lapsed_parts:
		assert_true(parts.has(part))
	assert_eq(run.module_keeps, 0)

func test_merging_a_pack_module_is_its_one_install() -> void:
	var parts := run.purchase_module_pack(ModulePack.make(0), 0, _rng(2))
	var twin := ComboPart.make(parts[1].id)
	var other := ComboPart.amplifier_tube()
	run.combo_parts[0] = [other, twin]
	assert_true(run.install_pending_part_at(1, 0, 1))
	assert_eq(run.parts_of(0)[1].level, 2)
	assert_eq(run.parts_of(0)[0], other, "nichts wird vernichtet")
	assert_eq(run.module_keeps, 0)
	assert_eq(run.last_lapsed_parts.size(), 2)
	assert_true(run.pending_parts.is_empty())

func test_every_grade_has_three_different_modules() -> void:
	for grade: int in ModulePack.GRADES:
		for i in 20:
			var ids := {}
			for part in ModulePack.roll_contents(ModulePack.make(grade), -1, _rng(i)):
				ids[part.id] = true
				assert_eq(part.level, 1, "der Laden liefert nur Stufe I")
			assert_eq(ids.size(), 3)

func test_discarding_everything_clears_the_keeps() -> void:
	run.purchase_module_pack(ModulePack.make(0), 0, _rng(3))
	while not run.pending_parts.is_empty():
		assert_true(run.discard_pending_part(0))
	assert_eq(run.module_keeps, 0)

func test_bet_modules_never_lapse() -> void:
	run.stash_part(ComboPart.relay())
	run.purchase_module_pack(ModulePack.make(0), 0, _rng(6))
	assert_true(run.install_pending_part_at(1, 0, 0))
	assert_eq(run.pending_parts.size(), 1, "das Wett-Modul bleibt")
	assert_false(run.pending_parts[0].from_pack)

func test_no_free_socket_does_not_block_buying() -> void:
	for row in ComboRows.ROWS:
		var sockets: Array = []
		for slot in run.socket_count(row):
			sockets.append(ComboPart.amplifier_tube())
		run.combo_parts[row] = sockets
	assert_false(run.can_place(ComboPart.relay()))
	assert_false(run.purchase_module_pack(ModulePack.make(0), 1).is_empty(),
		"kaufbar ohne freien Steckplatz")

func test_a_null_pack_books_nothing() -> void:
	assert_true(run.purchase_module_pack(null, 10).is_empty())
	assert_eq(run.money, 500)
	assert_true(run.pending_parts.is_empty())

func test_the_choice_record_knows_no_module_kind() -> void:
	assert_false(PackChoice.new().has_method("is_modules"))

func test_bargain_hunter_cuts_module_packs() -> void:
	var pack := ModulePack.make(0)
	run.owned_charms.append(Charm.bargain_hunter())
	assert_eq(run.module_pack_shop_price(pack), roundi(pack.price * 0.7))
