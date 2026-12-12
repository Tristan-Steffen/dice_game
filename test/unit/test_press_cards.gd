extends GutTest
## Die PRÄGUNG mit Karten-Stempeln: Plan je Scheibe, genau oder blind, Ladungen.

var run: GameRun

func before_each() -> void:
	run = GameRun.new_run()
	run.route_offers.clear()
	_fixed_pool(30, 3)
	run.energy = 3

func _fixed_pool(count: int, value: int) -> void:
	var pool: Array[DieDefinition] = []
	for i in count:
		pool.append(DieDefinition.fixed(value, "fest %d" % i))
	run.owned_pool = pool

func _card(cell: Dictionary, charges := 1) -> Pack:
	var pack := Pack.number_pack()
	pack.stamp = BossStamp.make(BossStamp.PUNKT, [cell])
	pack.charges = charges
	pack.charges_max = charges
	return run.grant_pack(pack)

## Ein Punkt aufs Brett: Spalte = Würfel des Blocks (Pool-Index % 6), Reihe = Seite.
func _precise(pack: Pack, die: int, face: int, slice := -1) -> Dictionary:
	var entry := {"uid": pack.pack_uid, "mode": GameRun.PRESS_PRECISE,
		"col": die % GameRun.BLOCK_SIZE, "row": face, "cell": 0, "turns": 0}
	if slice >= 0:
		entry["slice"] = slice
	return entry

func _blind(pack: Pack) -> Dictionary:
	return {"uid": pack.pack_uid, "mode": GameRun.PRESS_BLIND}

func _rng(seed_value := 7) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return rng

func _block_sum(row: int) -> int:
	var total := 0
	for die in run.block_dice(row):
		for v in die.faces:
			total += v
	return total

func _snapshot() -> Array:
	var out := []
	for die in run.owned_pool:
		out.append(die.faces.duplicate())
	return out

# --- Ladungen ------------------------------------------------------------------------

func test_blind_stamps_charges_squared() -> void:
	assert_eq(GameRun.blind_count(1), 1)
	assert_eq(GameRun.blind_count(2), 4)
	assert_eq(GameRun.blind_count(3), 9)

func test_a_precise_stamp_costs_one_charge_and_the_card_stays() -> void:
	var card := _card(StampNet.value_cell(2), 2)
	var result := run.press_cards([_precise(card, 7, 0)], 1)
	assert_false(result.is_empty())
	assert_eq(run.owned_pool[7].faces[0], 5)
	assert_eq(card.charges, 1)
	assert_eq(run.pack_index_of(card.pack_uid) >= 0, true, "eine Ladung bleibt, die Karte auch")
	assert_eq(run.presses_this_round, 1)
	assert_eq((result["steps"] as Array).size(), 1)

func test_blind_spends_every_charge_on_the_block() -> void:
	var card := _card(StampNet.value_cell(1), 3)
	var before := _block_sum(2)
	var others := _block_sum(1)
	var result := run.press_cards([_blind(card)], 2, _rng())
	var steps: Array = result["steps"]
	assert_eq(steps.size(), 9, "drei Ladungen = neun Stempelungen")
	for step: Dictionary in steps:
		for hit: Dictionary in step["hits"]:
			assert_true(int(hit["die"]) >= 12 and int(hit["die"]) < 18, "nur der Block")
		assert_eq(String(step["mode"]), GameRun.PRESS_BLIND)
	assert_eq(_block_sum(2), before + 9)
	assert_eq(_block_sum(1), others, "andere Blöcke bleiben")
	assert_true((result["burned"] as Array).has(card.pack_uid))
	assert_eq(run.pack_index_of(card.pack_uid), -1, "ausgebrannt")

func test_a_card_burns_out_with_its_last_charge() -> void:
	var card := _card(StampNet.value_cell(1), 1)
	var result := run.press_cards([_precise(card, 0, 0)], 0)
	assert_eq((result["burned"] as Array).size(), 1)
	assert_true((result["burned"] as Array).has(card.pack_uid))
	assert_eq(run.pack_index_of(card.pack_uid), -1)

func test_the_clamp_keeps_the_last_charge_with_its_chance() -> void:
	var kept := 0
	var burned := 0
	var rng := _rng(3)
	for i in 40:
		run = GameRun.new_run()
		run.route_offers.clear()
		for k in 3:
			run.owned_charms.append(Charm.bench_clamp())
		var card := _card(StampNet.value_cell(1), 1)
		var result := run.press_cards([_precise(card, 0, 0)], 0, rng)
		if (result["kept"] as Array).has(card.pack_uid):
			kept += 1
			assert_eq(card.charges, 1, "die letzte Ladung bleibt")
			assert_true(run.pack_index_of(card.pack_uid) >= 0)
		else:
			burned += 1
	assert_gt(kept, 0)
	assert_gt(burned, 0)

# --- Sonderbestand -----------------------------------------------------------------

func test_special_cards_never_go_blind() -> void:
	var mirror := run.grant_pack(Pack.operator_pack(StampNet.OP_MIRROR))
	var dope := run.grant_pack(Pack.fixed_engraving_pack(Engraving.by_id(Engraving.DOPING)))
	assert_false(mirror.blind_allowed())
	assert_false(dope.blind_allowed())
	assert_true(Pack.number_pack().blind_allowed())
	assert_eq(run.press_plan_error([_blind(mirror)], 0), "blind_forbidden")
	assert_eq(run.press_plan_error([_blind(dope)], 0), "blind_forbidden")
	assert_eq(mirror.charges, 1)

func test_the_order_of_the_slices_counts() -> void:
	var eyes := _card(StampNet.value_cell(3), 1)
	var doubler := run.grant_pack(Pack.operator_pack(StampNet.OP_DOUBLER))
	run.press_cards([_precise(eyes, 0, 0), _precise(doubler, 0, 0)], 0)
	assert_eq(run.owned_pool[0].faces[0], 12, "erst Augen, dann ×2")
	before_each()
	eyes = _card(StampNet.value_cell(3), 1)
	doubler = run.grant_pack(Pack.operator_pack(StampNet.OP_DOUBLER))
	run.press_cards([_precise(doubler, 0, 0), _precise(eyes, 0, 0)], 0)
	assert_eq(run.owned_pool[0].faces[0], 9, "erst ×2, dann Augen")

func test_explicit_slices_set_the_order() -> void:
	var eyes := _card(StampNet.value_cell(3), 1)
	var doubler := run.grant_pack(Pack.operator_pack(StampNet.OP_DOUBLER))
	run.press_cards([_precise(eyes, 0, 0, 2), _precise(doubler, 0, 0, 0)], 0)
	assert_eq(run.owned_pool[0].faces[0], 9, "Scheibe 1 vor Scheibe 3")

# --- Ungültige Pläne -----------------------------------------------------------------

func test_an_invalid_plan_books_nothing() -> void:
	var card := _card(StampNet.value_cell(2), 2)
	var before := _snapshot()
	var bad_face := _precise(card, 0, 9)
	assert_eq(run.press_plan_error([bad_face], 0), "placement")
	assert_eq(run.press_cards([bad_face], 0), {})
	assert_eq(_snapshot(), before)
	assert_eq(card.charges, 2)
	assert_eq(run.presses_this_round, 0)
	assert_eq(run.press_plan_error([], 0), "empty")
	assert_eq(run.press_plan_error([{"uid": 9999}], 0), "unknown_card")
	assert_eq(run.press_plan_error([_precise(card, 0, 0), _precise(card, 1, 0)], 0), "duplicate")
	assert_eq(run.press_plan_error([{"uid": card.pack_uid, "mode": "quer"}], 0), "mode")

func test_more_than_three_slices_are_refused() -> void:
	var plan := []
	for i in 4:
		plan.append(_precise(_card(StampNet.value_cell(1), 1), 0, 0))
	assert_eq(run.press_plan_error(plan, 0), "too_many")

func test_the_block_is_the_border() -> void:
	var card := _card(StampNet.value_cell(1), 1)
	var off := {"uid": card.pack_uid, "mode": GameRun.PRESS_PRECISE, "col": 6, "row": 0,
		"cell": 0, "turns": 0}
	assert_eq(run.press_plan_error([off], 0), "placement", "Spalte 7 gibt es nicht")
	assert_eq(run.press_plan_error([{"uid": card.pack_uid, "mode": GameRun.PRESS_PRECISE}], 0),
		"die", "ohne Lage kein Stempel")
	assert_eq(run.press_plan_error([_precise(card, 0, 0)], 5), "row")
	assert_eq(run.press_plan_error([_precise(card, 0, 0)], -1), "row")
	assert_eq(run.press_plan_error([_precise(card, 6, 0)], 1), "")

func test_an_incomplete_block_spreads_over_its_dice() -> void:
	_fixed_pool(8, 3)
	var card := _card(StampNet.value_cell(1), 3)
	var steps: Array = run.press_cards([_blind(card)], 1, _rng())["steps"]
	assert_eq(steps.size(), 9)
	for step: Dictionary in steps:
		for hit: Dictionary in step["hits"]:
			assert_true(int(hit["die"]) == 6 or int(hit["die"]) == 7)
	assert_eq(_block_sum(1), 2 * 6 * 3 + 9)

# --- Prägung der Runde ---------------------------------------------------------------

func test_a_second_press_needs_a_free_one() -> void:
	run.press_cards([_precise(_card(StampNet.value_cell(1), 3), 0, 0)], 0)
	var next := _card(StampNet.value_cell(1), 3)
	assert_eq(run.press_plan_error([_precise(next, 0, 0)], 0), "spent")
	assert_eq(run.press_cards([_precise(next, 0, 0)], 0), {})

func test_the_grounding_clamp_presses_without_using_the_press() -> void:
	run.presses_this_round = run.press_limit()
	var card := _card(StampNet.value_cell(2), 1)
	var clamp_card := run.grant_pack(Pack.catalyst(Pack.CATALYST_GROUND))
	assert_false(clamp_card.needs_placement())
	var plan := [{"uid": clamp_card.pack_uid}, _precise(card, 0, 0)]
	assert_eq(run.press_plan_error(plan, 0), "")
	var result := run.press_cards(plan, 0)
	assert_true(result["free"])
	assert_eq(run.presses_this_round, run.press_limit(), "die Prägung der Runde bleibt")
	assert_eq(run.owned_pool[0].faces[0], 5)
	assert_eq(run.pack_index_of(clamp_card.pack_uid), -1, "die Klemme ist verbraucht")
	assert_eq(run.press_plan_error([{"uid": run.grant_pack(Pack.catalyst(Pack.CATALYST_GROUND)).pack_uid}], 0),
		"empty", "eine Klemme allein prägt nicht")

func test_the_workshop_ban_stops_even_the_clamp() -> void:
	var ban: Array[String] = [DealClause.WORKSHOP_BAN]
	run.sign_clauses(ban)
	var clamp_card := run.grant_pack(Pack.catalyst(Pack.CATALYST_GROUND))
	var card := _card(StampNet.value_cell(1), 1)
	assert_eq(run.press_plan_error([{"uid": clamp_card.pack_uid}, _precise(card, 0, 0)], 0), "banned")

func test_the_master_press_allows_more_presses() -> void:
	var master: Array[String] = [DealClause.MASTER_PRESS]
	run.sign_clauses(master)
	assert_false(run.press_cards([_precise(_card(StampNet.value_cell(1), 1), 0, 0)], 0).is_empty())
	assert_false(run.press_cards([_precise(_card(StampNet.value_cell(1), 1), 0, 0)], 0).is_empty())

# --- Blaupause -------------------------------------------------------------------------

func test_the_blueprint_repeats_the_precise_slice_before_it() -> void:
	var card := _card(StampNet.value_cell(2), 2)
	var blueprint := run.grant_pack(Pack.operator_pack(StampNet.OP_BLUEPRINT))
	assert_false(blueprint.needs_placement())
	var result := run.press_cards([_precise(card, 3, 1), {"uid": blueprint.pack_uid}], 0)
	assert_eq(run.owned_pool[3].faces[1], 7, "zweimal +2")
	assert_eq((result["steps"] as Array).size(), 2)
	assert_eq(card.charges, 1, "die Blaupause kostet die Karte vor ihr nichts")
	assert_eq(run.pack_index_of(blueprint.pack_uid), -1)

func test_the_blueprint_after_blind_adds_one_more_stamping() -> void:
	var card := _card(StampNet.value_cell(1), 2)
	var blueprint := run.grant_pack(Pack.operator_pack(StampNet.OP_BLUEPRINT))
	var before := _block_sum(0)
	var result := run.press_cards([_blind(card), {"uid": blueprint.pack_uid}], 0, _rng())
	assert_eq((result["steps"] as Array).size(), 5, "vier blind und eine dazu")
	assert_eq(_block_sum(0), before + 5)

func test_a_blueprint_without_a_card_before_it_is_refused() -> void:
	var blueprint := run.grant_pack(Pack.operator_pack(StampNet.OP_BLUEPRINT))
	var card := _card(StampNet.value_cell(1), 1)
	assert_eq(run.press_plan_error([{"uid": blueprint.pack_uid}, _precise(card, 0, 0)], 0),
		"blueprint_nothing")

# --- Vorschau ---------------------------------------------------------------------------

func test_the_preview_is_the_booking_of_the_precise_slices() -> void:
	var eyes := _card(StampNet.value_cell(3), 2)
	var blind := _card(StampNet.value_cell(1), 2)
	var doubler := run.grant_pack(Pack.operator_pack(StampNet.OP_DOUBLER))
	var plan := [_precise(eyes, 2, 0), _blind(blind), _precise(doubler, 2, 0)]
	var before := _snapshot()
	var preview := run.press_preview(plan, 0)
	assert_eq(_snapshot(), before, "die Vorschau bucht nichts")
	var dice: Array = preview["dice"]
	assert_eq(dice.size(), 6)
	assert_eq((dice[2] as DieDefinition).faces[0], 12)
	assert_eq((preview["steps"] as Array).size(), 2, "die blinde Scheibe fehlt")
	var precise_only := [_precise(eyes, 2, 0), _precise(doubler, 2, 0)]
	var expected: Array = run.press_preview(precise_only, 0)["dice"]
	run.press_cards(precise_only, 0)
	for k in 6:
		assert_eq(run.owned_pool[k].faces, (expected[k] as DieDefinition).faces, "Würfel %d" % k)

# --- Fabriken ---------------------------------------------------------------------------

func test_every_shelf_card_carries_a_stamp_and_charges() -> void:
	for tier in [Pack.TIER_NORMAL, Pack.TIER_GROSS, Pack.TIER_KOLOSSAL]:
		var recipe: Dictionary = BossStamp.CARD_RECIPES[tier]
		for i in 20:
			var pack := Pack.roll_engraving_pack(tier)
			assert_not_null(pack.stamp)
			assert_between(pack.stamp.size(), recipe["cells"].x, recipe["cells"].y)
			assert_between(pack.charges_max, 1, 3)
			assert_eq(pack.charges, pack.charges_max)
			assert_string_contains(Pack.stamp_line(pack), "Ladung")

func test_a_card_stamp_carries_its_sort() -> void:
	for cell in BossStamp.roll_card(Engraving.CATEGORY_MATERIAL, Pack.TIER_GROSS).cells:
		assert_eq(StampNet.kind_of(cell["cell"]), StampNet.KIND_MATERIAL)
	for cell in BossStamp.roll_card(Engraving.CATEGORY_DICE, Pack.TIER_GROSS).cells:
		assert_eq(StampNet.kind_of(cell["cell"]), StampNet.KIND_RUNE)
	for cell in BossStamp.roll_card(Engraving.CATEGORY_NUMBER, Pack.TIER_KOLOSSAL).cells:
		assert_eq(StampNet.kind_of(cell["cell"]), StampNet.KIND_VALUE)

func test_the_special_factories_fill_their_stamps() -> void:
	assert_null(Pack.catalyst(Pack.CATALYST_GROUND).stamp)
	assert_null(Pack.operator_pack(StampNet.OP_BLUEPRINT).stamp)
	assert_eq(StampNet.kind_of(Pack.operator_pack(StampNet.OP_DOUBLER).stamp.cell_at(0)), StampNet.KIND_FACTOR)
	var raster := Pack.operator_pack(StampNet.OP_RASTER, null, 4)
	assert_eq(int(raster.stamp.cell_at(0).get("value", 0)), 4)
	var pointer := Pack.fixed_engraving_pack(Engraving.by_id(Engraving.POINTER))
	assert_eq(StampNet.kind_of(pointer.stamp.cell_at(0)), StampNet.KIND_POINTER)
	assert_eq(pointer.charges_max, 1)
	assert_true(pointer.needs_placement())

func test_the_charges_travel_with_a_duplicate() -> void:
	var pack := Pack.number_pack()
	pack.charges = 2
	pack.charges_max = 3
	var copy: Pack = pack.duplicate()
	assert_eq(copy.charges, 2)
	assert_eq(copy.charges_max, 3)
	assert_same(copy.stamp, pack.stamp)

# --- Gruppe und Energie --------------------------------------------------------------------

func test_cards_press_as_one_group() -> void:
	var a := _card(StampNet.value_cell(1), 2)
	var b := _card(StampNet.value_cell(2), 2)
	assert_eq(run.press_plan_error([_precise(a, 0, 0), _blind(b)], 0), "mixed")
	assert_true(run.press_cards([_precise(a, 0, 0), _blind(b)], 0, _rng()).is_empty())
	assert_eq(a.charges, 2, "nichts gebucht")
	assert_eq(run.press_plan_error([_blind(a), _blind(b)], 0), "")

func test_discharge_costs_one_energy_per_card() -> void:
	var a := _card(StampNet.value_cell(1), 2)
	var b := _card(StampNet.value_cell(2), 1)
	assert_eq(run.discharge_cost([_precise(a, 0, 0)]), 0, "genau ist frei")
	assert_eq(run.discharge_cost([_blind(a), _blind(b)]), 2 * GameRun.PRESS_DISCHARGE_ENERGY)
	var result := run.press_cards([_blind(a), _blind(b)], 0, _rng())
	assert_eq(int(result["energy"]), 2)
	assert_eq(run.energy, 1)

func test_discharge_needs_its_energy() -> void:
	var a := _card(StampNet.value_cell(1), 2)
	run.energy = 0
	assert_eq(run.press_plan_error([_blind(a)], 0), "energy")
	assert_true(run.press_cards([_blind(a)], 0, _rng()).is_empty())
	assert_eq(a.charges, 2)
	assert_eq(run.press_plan_error([_precise(a, 0, 0)], 0), "", "genau geht ohne Energie")

# --- Seelen-Karten -----------------------------------------------------------------

func _soul(soul_id := Essence.NEON) -> Pack:
	return run.grant_pack(Pack.essence_card(soul_id))

func _soul_entry(pack: Pack, die: int, mode := GameRun.PRESS_PRECISE) -> Dictionary:
	return {"uid": pack.pack_uid, "mode": mode, "die": die}

func test_a_soul_card_gives_its_die_the_soul() -> void:
	var soul := _soul(Essence.NEON)
	var result := run.press_cards([_soul_entry(soul, 4)], 0)
	assert_false(result.is_empty())
	assert_eq(run.owned_pool[4].essence_id, Essence.NEON)
	var step: Dictionary = (result["steps"] as Array)[0]
	assert_eq(int(step["die"]), 4)
	assert_eq(String(step["essence"]), Essence.NEON)
	assert_eq(String(step["replaced"]), "")
	assert_true((result["burned"] as Array).has(soul.pack_uid))
	assert_eq(run.pack_index_of(soul.pack_uid), -1, "eine Ladung, dann fort")
	assert_eq(run.presses_this_round, 1, "sie verbraucht die Prägung der Runde")

func test_a_new_soul_replaces_the_old_and_clears_its_state() -> void:
	var die := run.owned_pool[2]
	die.essence_id = Essence.PHOSPHORESCENCE
	run.essence_phosphor_store[die.get_instance_id()] = 40
	run.essence_phosphor_mult[die.get_instance_id()] = 2.0
	var result := run.press_cards([_soul_entry(_soul(Essence.ARGON), 2)], 0)
	assert_eq(die.essence_id, Essence.ARGON)
	assert_eq(String((result["steps"] as Array)[0]["replaced"]), Essence.PHOSPHORESCENCE)
	assert_false(run.essence_phosphor_store.has(die.get_instance_id()), "der Laufzustand ist fort")
	assert_false(run.essence_phosphor_mult.has(die.get_instance_id()))

func test_the_clamp_never_saves_a_soul() -> void:
	for k in 3:
		run.owned_charms.append(Charm.bench_clamp())
	for i in 30:
		var soul := _soul(Essence.NEON)
		run.presses_this_round = 0
		var result := run.press_cards([_soul_entry(soul, 0)], 0, _rng(i))
		assert_true((result["burned"] as Array).has(soul.pack_uid))
		assert_false((result["kept"] as Array).has(soul.pack_uid))

func test_the_blueprint_does_not_repeat_a_soul() -> void:
	var soul := _soul()
	var blueprint := run.grant_pack(Pack.operator_pack(StampNet.OP_BLUEPRINT))
	assert_eq(run.press_plan_error([_soul_entry(soul, 0), {"uid": blueprint.pack_uid}], 0),
		"blueprint_nothing")

func test_a_soul_is_precise_only_and_needs_a_die_of_the_block() -> void:
	var soul := _soul()
	assert_true(soul.targets_die())
	assert_false(soul.blind_allowed())
	assert_eq(run.press_plan_error([_soul_entry(soul, 0, GameRun.PRESS_BLIND)], 0),
		GameRun.PRESS_SOUL_PRECISE_ONLY)
	assert_eq(run.press_plan_error([{"uid": soul.pack_uid, "mode": GameRun.PRESS_PRECISE}], 0),
		GameRun.PRESS_SOUL_NEEDS_DIE)
	assert_eq(run.press_plan_error([_soul_entry(soul, 9)], 0), GameRun.PRESS_SOUL_NEEDS_DIE,
		"nur ein Würfel des Blocks")
	assert_eq(run.press_plan_error([_soul_entry(soul, 0)], 0), "")

func test_a_soul_on_the_drum_blocks_discharge() -> void:
	var soul := _soul()
	var card := _card(StampNet.value_cell(1), 2)
	assert_eq(run.press_plan_error([_soul_entry(soul, 0), _blind(card)], 0), "mixed",
		"Entladen ist gesperrt, solange eine Seele auf der Walze liegt")
	assert_eq(run.discharge_cost([_soul_entry(soul, 0)]), 0)

func test_the_preview_shows_the_new_soul_without_booking() -> void:
	var soul := _soul(Essence.XENON)
	var card := _card(StampNet.value_cell(2), 1)
	var preview := run.press_preview([_soul_entry(soul, 1), _precise(card, 1, 0)], 0)
	var dice: Array = preview["dice"]
	assert_eq((dice[1] as DieDefinition).essence_id, Essence.XENON)
	assert_eq((dice[1] as DieDefinition).faces[0], 5)
	assert_eq(run.owned_pool[1].essence_id, "", "die Vorschau bucht nichts")
	assert_eq(String((preview["steps"] as Array)[0]["essence"]), Essence.XENON)

# --- Das BRETT --------------------------------------------------------------------------

func test_a_line_books_on_neighbour_dice_of_the_block() -> void:
	var pack := Pack.number_pack()
	pack.stamp = BossStamp.make(BossStamp.LINIE3, [StampNet.value_cell(1), StampNet.value_cell(2),
		StampNet.value_cell(3)])
	pack.charges = 1
	pack.charges_max = 1
	run.grant_pack(pack)
	var entry := {"uid": pack.pack_uid, "mode": GameRun.PRESS_PRECISE, "col": 3, "row": 4,
		"cell": 0, "turns": 0}
	assert_eq(run.press_plan_error([{"uid": pack.pack_uid, "mode": GameRun.PRESS_PRECISE,
		"col": 4, "row": 4, "cell": 0, "turns": 0}], 1), "placement", "über die rechte Kante")
	var result := run.press_cards([entry], 1)
	assert_eq(run.owned_pool[9].faces[4], 4)
	assert_eq(run.owned_pool[10].faces[4], 5)
	assert_eq(run.owned_pool[11].faces[4], 6)
	var hits: Array = (result["steps"] as Array)[0]["hits"]
	assert_eq(hits.size(), 3)
	assert_eq(int(hits[2]["die"]), 11)
