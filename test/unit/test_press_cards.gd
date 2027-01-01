extends GutTest
## Die PRÄGUNG mit Karten-Stempeln: ein Block auf der Bank, Brett genau, Entladen als Schalter der
## ganzen Prägung, Essenzen, Ladungen.

const Drive := preload("res://test/stage_drive.gd")

var run: GameRun

func before_each() -> void:
	run = GameRun.new_run()
	_fixed_pool(30, 3)
	run.bench_block = 0
	run.energy = 4
	run.rig.add(Expansion.ENTLADER)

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

func _material(charges := 1) -> Pack:
	var pack := Pack.material_pack()
	pack.stamp = BossStamp.make(BossStamp.PUNKT, [StampNet.material_cell(DieMaterial.RUBY)])
	pack.charges = charges
	pack.charges_max = charges
	return run.grant_pack(pack)

## Ein Punkt aufs Brett: Spalte = Pool-Index % 6, Reihe = Seite.
func _precise(pack: Pack, die: int, face: int, slice := -1) -> Dictionary:
	var entry := {"uid": pack.pack_uid,
		"col": die % GameRun.BLOCK_SIZE, "row": face, "cell": 0, "turns": 0}
	if slice >= 0:
		entry["slice"] = slice
	return entry

## Beim Entladen zählt keine Lage.
func _blind(pack: Pack) -> Dictionary:
	return {"uid": pack.pack_uid}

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
	var result := run.press_cards([_precise(card, 1, 0)])
	assert_false(result.is_empty())
	assert_eq(run.owned_pool[1].faces[0], 5, "der Bank-Block")
	assert_eq(run.owned_pool[7].faces[0], 3, "der nächste Block bleibt")
	assert_eq(card.charges, 1, "eine Ladung")
	assert_eq(run.pack_index_of(card.pack_uid) >= 0, true, "eine Ladung bleibt, die Karte auch")
	assert_eq(run.pressed_blocks, [0] as Array[int])
	assert_eq((result["steps"] as Array).size(), 1, "ein Schlag")

func test_blind_spends_every_charge_on_the_block() -> void:
	run.bench_block = 2
	var card := _card(StampNet.value_cell(1), 3)
	var before := _block_sum(2)
	var others := _block_sum(1)
	var result := run.press_cards([_blind(card)], _rng(), true)
	var steps: Array = result["steps"]
	assert_eq(steps.size(), 9, "drei Ladungen = neun Stempelungen")
	for step: Dictionary in steps:
		for hit: Dictionary in step["hits"]:
			assert_true(int(hit["die"]) >= 12 and int(hit["die"]) < 18, "nur der Bank-Block")
		assert_eq(String(step["mode"]), GameRun.PRESS_BLIND)
	assert_eq(_block_sum(2), before + 9)
	assert_eq(_block_sum(3), before, "der nächste Block bleibt")
	assert_eq(_block_sum(1), others, "andere Blöcke bleiben")
	assert_true((result["burned"] as Array).has(card.pack_uid))
	assert_eq(run.pack_index_of(card.pack_uid), -1, "ausgebrannt")

func test_a_card_burns_out_with_its_last_charge() -> void:
	var card := _card(StampNet.value_cell(1), 1)
	var result := run.press_cards([_precise(card, 0, 0)])
	assert_eq((result["burned"] as Array).size(), 1)
	assert_true((result["burned"] as Array).has(card.pack_uid))
	assert_eq(run.pack_index_of(card.pack_uid), -1)

func test_the_clamp_keeps_the_last_charge_with_its_chance() -> void:
	var kept := 0
	var burned := 0
	var rng := _rng(3)
	for i in 40:
		run = GameRun.new_run()
		for k in 3:
			run.owned_charms.append(Charm.bench_clamp())
		var card := _card(StampNet.value_cell(1), 1)
		var result := run.press_cards([_precise(card, 0, 0)], rng)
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
	var pointer := run.grant_pack(Pack.fixed_engraving_pack(Engraving.pointer_engraving()))
	assert_false(mirror.blind_allowed())
	assert_false(pointer.blind_allowed())
	assert_true(Pack.number_pack().blind_allowed())
	assert_eq(run.press_plan_error([_blind(mirror)], true), "blind_forbidden")
	assert_eq(run.press_plan_error([_blind(pointer)], true), "blind_forbidden")
	assert_eq(mirror.charges, 1)

func test_stamps_on_the_board_stack() -> void:
	var before := run.owned_pool[0].faces[DieNet.LINE[0]]
	var eyes := _card(StampNet.value_cell(3), 1)
	var more := _card(StampNet.value_cell(2), 1)
	var plan := [_precise(eyes, 0, 0), _precise(more, 0, 0)]
	assert_eq(run.press_plan_error(plan), "")
	assert_eq(int(run.press_board_fields(plan)[Vector2i(0, 0)]), more.pack_uid, "der oberste gewinnt")
	assert_false(run.press_cards(plan).is_empty())
	assert_eq(run.owned_pool[0].faces[DieNet.LINE[0]], before + 5, "beide wirken, in Planfolge")
	assert_eq(run.owned_pool[6].faces[DieNet.LINE[0]], before, "Block 2 liegt nicht auf der Bank")

func test_explicit_slices_set_the_order() -> void:
	var a := _card(StampNet.value_cell(3), 1)
	var b := _card(StampNet.value_cell(1), 1)
	var steps: Array = run.press_cards([_precise(a, 0, 0, 2), _precise(b, 1, 0, 0)])["steps"]
	assert_eq(int(steps[0]["uid"]), b.pack_uid, "Eintrag 1 vor Eintrag 3")
	assert_eq(int(steps[0]["slice"]), 0)
	assert_eq(int(steps[1]["slice"]), 2)

func test_the_board_books_before_souls() -> void:
	var soul := _soul()
	var board := _card(StampNet.value_cell(2), 1)
	var result := run.press_cards([_soul_entry(soul, 0), _precise(board, 3, 0)], _rng())
	var steps: Array = result["steps"]
	assert_eq(steps.size(), 2, "erst das Brett, dann die Essenz")
	assert_eq(int(steps[0]["uid"]), board.pack_uid)
	assert_eq(String(steps[0]["mode"]), GameRun.PRESS_PRECISE)
	assert_eq(int(steps[1]["uid"]), soul.pack_uid)

func test_each_sort_has_one_slot_and_the_joker_takes_one_more() -> void:
	var plan := [_precise(_card(StampNet.value_cell(1), 1), 0, 0), _precise(_material(), 1, 1), _soul_entry(_soul(), 0),
		_precise(_card(StampNet.value_cell(1), 1), 3, 3)]
	assert_eq(run.press_plan_error(plan), "")
	plan.append(_precise(_material(), 5, 5))
	assert_eq(run.press_plan_error(plan), "slots", "der Joker ist belegt")
	var before := _snapshot()
	assert_true(run.press_cards(plan).is_empty())
	assert_eq(_snapshot(), before, "nichts gebucht")
	plan.pop_back()
	assert_eq((run.press_cards(plan)["steps"] as Array).size(), GameRun.PRESS_READERS)

func test_specials_only_fit_the_joker() -> void:
	var mirror := run.grant_pack(Pack.operator_pack(StampNet.OP_MIRROR))
	var clamp_card := run.grant_pack(Pack.catalyst(Pack.CATALYST_GROUND))
	assert_eq(GameRun.press_sort(mirror), Pack.SHELF_SPECIAL)
	assert_true(GameRun.slots_fit([mirror]))
	assert_false(GameRun.slots_fit([mirror, clamp_card]), "zwei Sonder finden keinen Platz")
	assert_true(GameRun.slots_fit([mirror, _card(StampNet.value_cell(1)), _material(), _soul()]))
	assert_false(GameRun.slots_fit([mirror, _card(StampNet.value_cell(1)), _card(StampNet.value_cell(1))]))

func test_the_store_is_sorted_again_after_a_press() -> void:
	var first := _card(StampNet.value_cell(2), 2)
	var second := _card(StampNet.value_cell(1), 2)
	first.rarity = Pack.RARITY_COMMON
	second.rarity = Pack.RARITY_COMMON
	run.tidy_packs()
	assert_eq(run.owned_packs[0], first)
	run.press_cards([_precise(first, 0, 0)])
	assert_eq(run.owned_packs[0], second, "mit mehr Ladungen steht er nun vorn")

func test_souls_and_the_clamp_fill_slots() -> void:
	var plan := [{"uid": run.grant_pack(Pack.catalyst(Pack.CATALYST_GROUND)).pack_uid},
		_soul_entry(_soul(), 0)]
	plan.append(_precise(_card(StampNet.value_cell(1), 1), 3, 0))
	plan.append(_precise(_material(), 4, 0))
	assert_eq(run.press_plan_error(plan), "", "Klemme im Joker, Essenz, Zahl, Material")
	plan.append(_precise(_card(StampNet.value_cell(1), 1), 5, 0))
	assert_eq(run.press_plan_error(plan), "slots")

func test_the_seat_format_places_board_clamp_and_soul() -> void:
	var board := _card(StampNet.value_cell(2), 2)
	var clamp_card := run.grant_pack(Pack.catalyst(Pack.CATALYST_GROUND))
	var soul := _soul(Essence.NEON)
	var plan := [
		{"uid": board.pack_uid, "seat": GameRun.PRESS_SEAT_BOARD, "col": 1, "row": 0, "cell": 0, "turns": 0},
		{"uid": clamp_card.pack_uid, "seat": GameRun.PRESS_SEAT_CLAMP},
		{"uid": soul.pack_uid, "seat": GameRun.PRESS_SEAT_SOUL, "die": 2}]
	assert_eq(run.press_plan_error(plan), "")
	var result := run.press_cards(plan, _rng())
	assert_eq(run.owned_pool[1].faces[0], 5, "+2 genau")
	assert_eq(board.charges, 1, "das Brett kostet eine Ladung")
	assert_true(bool(result["free"]), "die Klemme läßt die Prägung stehen")
	assert_eq(run.owned_pool[2].essence_id, Essence.NEON)
	var bad := [{"uid": _soul().pack_uid, "seat": GameRun.PRESS_SEAT_BOARD, "col": 0, "row": 0}]
	assert_eq(run.press_plan_error(bad), "seat")
	var clamp_on_board := [{"uid": run.grant_pack(Pack.catalyst(Pack.CATALYST_GROUND)).pack_uid,
		"seat": GameRun.PRESS_SEAT_BOARD}, _precise(_card(StampNet.value_cell(1), 1), 0, 0)]
	assert_eq(run.press_plan_error(clamp_on_board), "seat")

func test_press_fits_and_board_fields() -> void:
	var placed := _card(StampNet.value_cell(1), 1)
	var line := Pack.number_pack()
	line.stamp = BossStamp.make(BossStamp.LINIE3, [StampNet.value_cell(1), StampNet.value_cell(1),
		StampNet.value_cell(1)])
	run.grant_pack(line)
	var plan := [_precise(placed, 2, 3)]
	var fields := run.press_board_fields(plan)
	assert_eq(fields.size(), 1)
	assert_eq(int(fields[Vector2i(2, 3)]), placed.pack_uid)
	assert_true(run.press_fits(plan, line.pack_uid, 0, 3, 0, 0), "stapelt über das belegte Feld")
	assert_true(run.press_fits(plan, line.pack_uid, 3, 3, 0, 0))
	assert_false(run.press_fits(plan, line.pack_uid, 4, 3, 0, 0), "über die Kante")
	assert_true(run.press_fits(plan, placed.pack_uid, 2, 3, 0, 0), "die eigene Lage zählt nicht")
	assert_true(run.press_fits(plan, line.pack_uid, 2, 0, 0, 1), "senkrecht darüber")
	assert_true(run.press_fits(plan, line.pack_uid, 2, 1, 0, 1), "senkrecht darüber gestapelt")

# --- Ungültige Pläne -----------------------------------------------------------------

func test_an_invalid_plan_books_nothing() -> void:
	var card := _card(StampNet.value_cell(2), 2)
	var before := _snapshot()
	var bad_face := _precise(card, 0, 9)
	assert_eq(run.press_plan_error([bad_face]), "placement")
	assert_eq(run.press_cards([bad_face]), {})
	assert_eq(_snapshot(), before)
	assert_eq(card.charges, 2)
	assert_true(run.pressed_blocks.is_empty())
	assert_eq(run.press_plan_error([]), "empty")
	assert_eq(run.press_plan_error([{"uid": 9999}]), "unknown_card")
	assert_eq(run.press_plan_error([_precise(card, 0, 0), _precise(card, 1, 0)]), "duplicate")

func test_discharge_keeps_the_slots() -> void:
	var plan := [_blind(_card(StampNet.value_cell(1), 1)), _blind(_card(StampNet.value_cell(1), 1)), _blind(_material())]
	assert_eq(run.press_plan_error(plan, true), "")
	plan.append(_blind(_card(StampNet.value_cell(1), 1)))
	assert_eq(run.press_plan_error(plan, true), "slots")

func test_discharge_switches_the_whole_press() -> void:
	var card := _card(StampNet.value_cell(1), 2)
	var plan := [_blind(card)]
	assert_eq(run.press_plan_error(plan), "die", "ohne Schalter braucht er eine Lage")
	assert_eq(run.press_plan_error(plan, true), "")
	var clamp_plan := [{"uid": run.grant_pack(Pack.catalyst(Pack.CATALYST_GROUND)).pack_uid}, _blind(card)]
	assert_eq(run.press_plan_error(clamp_plan, true), "blind_forbidden", "die Klemme entlädt nie")
	assert_eq(run.press_plan_error([_soul_entry(_soul(), 0), _blind(card)], true),
		GameRun.PRESS_SOUL_PRECISE_ONLY, "eine Essenz entlädt nie")
	var before := _snapshot()
	assert_true(run.press_cards(clamp_plan, _rng(), true).is_empty())
	assert_eq(_snapshot(), before, "nichts gebucht")
	var placed := _card(StampNet.value_cell(1), 2)
	var result := run.press_cards([_precise(placed, 0, 0)], _rng(), true)
	assert_eq((result["steps"] as Array).size(), 4, "auch mit Lage entlädt er alle Ladungen")
	for step: Dictionary in result["steps"]:
		assert_eq(String(step["mode"]), GameRun.PRESS_BLIND)
	assert_false(run.block_pressable(0), "er verbraucht die Prägung des Blocks")

func test_the_block_is_the_border() -> void:
	var card := _card(StampNet.value_cell(1), 1)
	var off := {"uid": card.pack_uid, "col": 6, "row": 0,
		"cell": 0, "turns": 0}
	assert_eq(run.press_plan_error([off]), "placement", "Spalte 7 gibt es nicht")
	assert_eq(run.press_plan_error([{"uid": card.pack_uid}]),
		"die", "ohne Lage kein Stempel")
	assert_eq(run.press_plan_error([_precise(card, 6, 0)]), "")
	run.owned_pool = [] as Array[DieDefinition]
	assert_eq(run.press_plan_error([_precise(card, 0, 0)]), "row", "ohne Würfel keine Bank")

func test_an_incomplete_block_spreads_over_its_dice() -> void:
	_fixed_pool(8, 3)
	run.bench_block = 1
	var card := _card(StampNet.value_cell(1), 3)
	var steps: Array = run.press_cards([_blind(card)], _rng(), true)["steps"]
	assert_eq(steps.size(), 9)
	for step: Dictionary in steps:
		for hit: Dictionary in step["hits"]:
			assert_true([6, 7].has(int(hit["die"])), "nur Spalten, die Würfel tragen")
	assert_eq(_block_sum(1), 2 * 6 * 3 + 9)

# --- Übrige Prägungen ---------------------------------------------------------------

func test_every_block_takes_one_press() -> void:
	_fixed_pool(24, 3)
	for k in 4:
		assert_eq(run.presses_left(), 4 - k)
		assert_true(run.choose_bench_block(k))
		var plan := [_precise(_card(StampNet.value_cell(1), 1), 0, 0)]
		assert_false(run.press_cards(plan).is_empty(), "Block %d" % (k + 1))
		assert_eq(run.owned_pool[k * GameRun.BLOCK_SIZE].faces[0], 4)
	assert_eq(run.presses_left(), 0)
	assert_false(run.press_allowed())

func test_a_second_press_on_the_same_block_is_refused() -> void:
	run.press_cards([_precise(_card(StampNet.value_cell(1), 3), 0, 0)])
	var next := _card(StampNet.value_cell(1), 3)
	assert_eq(run.press_plan_error([_precise(next, 0, 0)]), "spent")
	assert_eq(run.press_cards([_precise(next, 0, 0)]), {})

func test_the_grounding_clamp_presses_without_using_the_press() -> void:
	run.pressed_blocks = [0] as Array[int]
	var card := _card(StampNet.value_cell(2), 1)
	var clamp_card := run.grant_pack(Pack.catalyst(Pack.CATALYST_GROUND))
	assert_false(clamp_card.needs_placement())
	var plan := [{"uid": clamp_card.pack_uid}, _precise(card, 0, 0)]
	assert_eq(run.press_plan_error(plan), "")
	var result := run.press_cards(plan)
	assert_true(result["free"])
	assert_eq(run.pressed_blocks, [0] as Array[int], "sie braucht keine Prägung")
	assert_eq(run.owned_pool[0].faces[0], 5)
	assert_eq(run.pack_index_of(clamp_card.pack_uid), -1, "die Klemme ist verbraucht")
	assert_eq(run.press_plan_error([{"uid": run.grant_pack(Pack.catalyst(Pack.CATALYST_GROUND)).pack_uid}]),
		"empty", "eine Klemme allein prägt nicht")

# --- Vorschau ---------------------------------------------------------------------------

func test_the_preview_is_the_booking_of_the_precise_slices() -> void:
	var eyes := _card(StampNet.value_cell(3), 2)
	var blind := _card(StampNet.value_cell(1), 2)
	var doubler := run.grant_pack(Pack.operator_pack(StampNet.OP_DOUBLER))
	var plan := [_precise(eyes, 2, 0), _blind(blind), _precise(doubler, 2, 1)]
	var before := _snapshot()
	var preview := run.press_preview(plan)
	assert_eq(_snapshot(), before, "die Vorschau bucht nichts")
	var dice: Array = (preview["boards"] as Array)[0]
	assert_eq(dice.size(), 6)
	assert_eq((dice[2] as DieDefinition).faces[0], 6)
	assert_eq((dice[2] as DieDefinition).faces[1], 6)
	assert_eq((preview["steps"] as Array).size(), 2, "ein Eintrag ohne Lage fällt aus")
	var precise_only := [_precise(eyes, 2, 0), _precise(doubler, 2, 1)]
	var boards: Array = run.press_preview(precise_only)["boards"]
	run.press_cards(precise_only)
	assert_eq(boards.size(), 1)
	for k in 6:
		assert_eq(run.owned_pool[k].faces, (boards[0][k] as DieDefinition).faces, "Würfel %d" % k)

# --- Fabriken ---------------------------------------------------------------------------

func test_every_shelf_card_carries_a_stamp_and_charges() -> void:
	for rarity in Pack.RARITIES:
		for i in 20:
			var pack := Pack.number_pack(null, rarity)
			assert_not_null(pack.stamp)
			assert_false(pack.stamp.is_factor())
			assert_eq(pack.stamp.size(), (BossStamp.SHAPES[pack.stamp.shape_id] as Array).size())
			assert_between(pack.charges_max, 1, 3)
			assert_eq(pack.charges, pack.charges_max)
			assert_string_contains(Pack.stamp_line(pack), "Ladung")

func test_a_card_stamp_carries_its_sort() -> void:
	for cell in BossStamp.roll_card(Engraving.CATEGORY_MATERIAL, Pack.RARITY_RARE).cells:
		assert_eq(StampNet.kind_of(cell["cell"]), StampNet.KIND_MATERIAL)
	for cell in BossStamp.roll_card(Engraving.CATEGORY_NUMBER, Pack.RARITY_RARE).cells:
		assert_eq(StampNet.kind_of(cell["cell"]), StampNet.KIND_VALUE)

## Die Zeile nennt Form, den EINEN Wert und die Ladungen - nicht jede Zelle.
func test_the_stamp_line_names_the_one_value() -> void:
	var pack := Pack.number_pack()
	pack.stamp = BossStamp.filled(StampNet.value_cell(2), 3)
	pack.charges = 2
	pack.charges_max = 2
	assert_eq(Pack.stamp_line(pack), "Linie · 3 Zellen · +2 Augen je Zelle · 2 Ladungen")
	var ruby := DieMaterial.all()[0]
	pack.stamp = BossStamp.filled(StampNet.material_cell(ruby.id), 2)
	assert_eq(Pack.stamp_line(pack), "Paar · 2 Zellen · %s · 2 Ladungen" % ruby.display_name)
	assert_eq(Pack.stamp_line(Pack.operator_pack(StampNet.OP_DOUBLER)), "Punkt · ×2 · 1 Ladung")

func test_the_special_factories_fill_their_stamps() -> void:
	assert_null(Pack.catalyst(Pack.CATALYST_GROUND).stamp)
	assert_null(Pack.operator_pack("blueprint"), "die Blaupause ist gestorben")
	assert_false(Pack.SPECIAL_ROLL_WEIGHTS.has("blueprint"))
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

# --- Essenz-Stempel -----------------------------------------------------------------

func _soul(soul_id := Essence.NEON) -> Pack:
	return run.grant_pack(Pack.essence_card(soul_id))

func _soul_entry(pack: Pack, die: int) -> Dictionary:
	return {"uid": pack.pack_uid, "die": die}

func test_a_soul_card_gives_its_die_the_soul() -> void:
	var soul := _soul(Essence.NEON)
	var result := run.press_cards([_soul_entry(soul, 4)])
	assert_false(result.is_empty())
	assert_eq(run.owned_pool[4].essence_id, Essence.NEON)
	var step: Dictionary = (result["steps"] as Array)[0]
	assert_eq(int(step["die"]), 4)
	assert_eq(String(step["essence"]), Essence.NEON)
	assert_eq(String(step["replaced"]), "")
	assert_true((result["burned"] as Array).has(soul.pack_uid))
	assert_eq(run.pack_index_of(soul.pack_uid), -1, "eine Ladung, dann fort")
	assert_false(run.block_pressable(0), "sie verbraucht eine Prägung")

func test_a_new_soul_replaces_the_old_and_clears_its_state() -> void:
	var die := run.owned_pool[2]
	die.essence_id = Essence.PHOSPHORESCENCE
	run.essence_phosphor_store[die.get_instance_id()] = 40
	run.essence_phosphor_mult[die.get_instance_id()] = 2.0
	var result := run.press_cards([_soul_entry(_soul(Essence.ARGON), 2)])
	assert_eq(die.essence_id, Essence.ARGON)
	assert_eq(String((result["steps"] as Array)[0]["replaced"]), Essence.PHOSPHORESCENCE)
	assert_false(run.essence_phosphor_store.has(die.get_instance_id()), "der Laufzustand ist fort")
	assert_false(run.essence_phosphor_mult.has(die.get_instance_id()))

func test_the_clamp_never_saves_a_soul() -> void:
	for k in 3:
		run.owned_charms.append(Charm.bench_clamp())
	for i in 30:
		var soul := _soul(Essence.NEON)
		run.pressed_blocks.clear()
		var result := run.press_cards([_soul_entry(soul, 0)], _rng(i))
		assert_true((result["burned"] as Array).has(soul.pack_uid))
		assert_false((result["kept"] as Array).has(soul.pack_uid))

func test_one_soul_per_die() -> void:
	var a := _soul(Essence.NEON)
	var b := _soul(Essence.ARGON)
	assert_eq(run.press_plan_error([_soul_entry(a, 0), _soul_entry(b, 0)]), "soul_twice")
	assert_eq(run.press_plan_error([_soul_entry(a, 0), _soul_entry(b, 1)]), "")

func test_a_soul_is_precise_only_and_needs_a_die_of_the_block() -> void:
	var soul := _soul()
	assert_true(soul.targets_die())
	assert_false(soul.blind_allowed())
	assert_eq(run.press_plan_error([_soul_entry(soul, 0)], true),
		GameRun.PRESS_SOUL_PRECISE_ONLY)
	assert_eq(run.press_plan_error([{"uid": soul.pack_uid}]),
		GameRun.PRESS_SOUL_NEEDS_DIE)
	assert_eq(run.press_plan_error([_soul_entry(soul, 20)]), GameRun.PRESS_SOUL_NEEDS_DIE,
		"nur ein Würfel der Bank")
	assert_eq(run.press_plan_error([{"uid": soul.pack_uid, "die": 2, "block": 1}]),
		GameRun.PRESS_SOUL_NEEDS_DIE, "der Würfel gehört zum geklickten Brett")
	assert_eq(run.press_plan_error([_soul_entry(soul, 0)]), "")

func test_the_preview_shows_the_new_soul_without_booking() -> void:
	var soul := _soul(Essence.XENON)
	var card := _card(StampNet.value_cell(2), 1)
	var preview := run.press_preview([_soul_entry(soul, 1), _precise(card, 1, 0)])
	var dice: Array = (preview["boards"] as Array)[0]
	assert_eq((dice[1] as DieDefinition).essence_id, Essence.XENON)
	assert_eq((dice[1] as DieDefinition).faces[0], 5)
	assert_eq(run.owned_pool[1].essence_id, "", "die Vorschau bucht nichts")
	assert_eq(String((preview["steps"] as Array)[1]["essence"]), Essence.XENON, "das Brett vor der Essenz")

# --- Das BRETT --------------------------------------------------------------------------

func test_a_line_books_on_neighbour_dice_of_the_block() -> void:
	var pack := Pack.number_pack()
	pack.stamp = BossStamp.make(BossStamp.LINIE3, [StampNet.value_cell(1), StampNet.value_cell(2),
		StampNet.value_cell(3)])
	pack.charges = 1
	pack.charges_max = 1
	run.grant_pack(pack)
	var entry := {"uid": pack.pack_uid, "col": 3, "row": 4,
		"cell": 0, "turns": 0}
	assert_eq(run.press_plan_error([{"uid": pack.pack_uid,
		"col": 4, "row": 4, "cell": 0, "turns": 0}]), "placement", "über die rechte Kante")
	var result := run.press_cards([entry])
	assert_eq(run.owned_pool[3].faces[4], 4)
	assert_eq(run.owned_pool[4].faces[4], 5)
	assert_eq(run.owned_pool[5].faces[4], 6)
	assert_eq(run.owned_pool[11].faces[4], 3, "Block 2 liegt nicht auf der Bank")
	var hits: Array = (result["steps"] as Array)[0]["hits"]
	assert_eq(hits.size(), 3)
	assert_eq(int(hits[2]["die"]), 5)

func test_discharging_costs_one_energy_per_stamp() -> void:
	var a := _card(StampNet.value_cell(1), 2)
	run.energy = 0
	assert_eq(run.press_plan_error([_blind(a)], true), "energy")
	run.energy = 1
	assert_false(run.press_cards([_blind(a)], _rng(), true).is_empty())
	assert_eq(run.energy, 0)

# --- Der Block auf der Bank -----------------------------------------------------------------

func test_the_bench_carries_the_chosen_block() -> void:
	assert_eq(run.bench_blocks(), [0] as Array[int], "der Lauf beginnt mit Block 1")
	var heard := [0]
	run.press_changed.connect(func() -> void: heard[0] += 1)
	assert_true(run.choose_bench_block(3))
	assert_eq(run.bench_blocks(), [3] as Array[int])
	assert_eq(heard[0], 1, "ein Wechsel meldet sich")
	assert_true(run.choose_bench_block(3), "dieselbe Wahl ist kein Fehler")
	assert_eq(heard[0], 1, "und meldet nichts")

func test_choosing_outside_the_pool_changes_nothing() -> void:
	run.choose_bench_block(2)
	assert_false(run.choose_bench_block(-1))
	assert_false(run.choose_bench_block(run.block_count()))
	assert_eq(run.bench_blocks(), [2] as Array[int])

func test_the_choice_stays_free_after_a_press() -> void:
	run.choose_bench_block(1)
	var card := _card(StampNet.value_cell(1), 1)
	assert_false(run.press_cards([_precise(card, 0, 0)]).is_empty())
	assert_true(run.choose_bench_block(2))
	assert_true(run.block_pressable(2))
	assert_true(run.choose_bench_block(1), "auch ein geprägter Block darf aufliegen")
	assert_false(run.block_pressable(1))
	Drive.begin(run)
	assert_false(run.choose_bench_block(2), "in der Etappe ist die Bank zu")

func test_a_sitting_out_block_can_be_chosen() -> void:
	run.sit_out_block = 4
	assert_eq(run.sitting_out_block(), 4)
	assert_true(run.choose_bench_block(4))
	assert_eq(run.bench_blocks(), [4] as Array[int])

func test_a_short_pool_never_names_an_invalid_row() -> void:
	_fixed_pool(8, 3)
	run.bench_block = 7
	assert_eq(run.bench_blocks(), [1] as Array[int])
	_fixed_pool(4, 3)
	assert_eq(run.bench_blocks(), [0] as Array[int])
	var card := _card(StampNet.value_cell(1), 1)
	assert_false(run.press_cards([_precise(card, 0, 0)]).is_empty())
	assert_eq(run.owned_pool[0].faces[0], 4)
	run.owned_pool = [] as Array[DieDefinition]
	assert_true(run.bench_blocks().is_empty())

func test_the_next_stage_keeps_the_chosen_block() -> void:
	run.choose_bench_block(3)
	Drive.begin(run)
	assert_eq(run.bench_blocks(), [3] as Array[int], "die Wahl bleibt über die Etappe")

func test_the_next_stage_clamps_a_shrunk_pool() -> void:
	run.choose_bench_block(4)
	_fixed_pool(8, 3)
	Drive.begin(run)
	assert_eq(run.bench_block, 1, "nur noch zwei Blöcke")
	assert_eq(run.bench_blocks(), [1] as Array[int])

func test_a_plan_books_only_the_bench_block() -> void:
	run.bench_block = 1
	var line := Pack.number_pack()
	line.stamp = BossStamp.make(BossStamp.LINIE3, [StampNet.value_cell(1), StampNet.value_cell(2),
		StampNet.material_cell(DieMaterial.all()[0].id)])
	line.charges = 2
	line.charges_max = 2
	run.grant_pack(line)
	var doubler := run.grant_pack(Pack.operator_pack(StampNet.OP_DOUBLER))
	var plan := [{"uid": line.pack_uid, "col": 1, "row": 2, "cell": 0, "turns": 0},
		_precise(doubler, 2, 2)]
	run.press_cards(plan)
	assert_gt(_block_sum(1), 6 * 6 * 3, "der Bank-Block ist geprägt")
	assert_eq(line.charges, 1)
	assert_eq(run.pack_index_of(doubler.pack_uid), -1, "der Faktor brennt einmal aus")
	assert_eq(_block_sum(0), 6 * 6 * 3, "Block 1 liegt nicht auf der Bank")
	assert_eq(_block_sum(2), 6 * 6 * 3, "Block 3 auch nicht")

func test_a_soul_lands_on_its_die() -> void:
	run.bench_block = 1
	var soul := _soul(Essence.NEON)
	var result := run.press_cards([{"uid": soul.pack_uid, "die": 9, "block": 0}])
	assert_false(result.is_empty())
	assert_eq(run.owned_pool[9].essence_id, Essence.NEON)
	assert_eq(run.owned_pool[3].essence_id, "")
	var steps: Array = result["steps"]
	assert_eq(steps.size(), 1)
	assert_eq(int(steps[0]["board"]), 0)

func test_a_bad_entry_refuses_the_whole_press() -> void:
	var card := _card(StampNet.value_cell(2), 1)
	var soul := _soul(Essence.NEON)
	var before := _snapshot()
	var plan := [_precise(card, 0, 0), {"uid": soul.pack_uid, "die": 14, "block": 1}]
	assert_eq(run.press_plan_error(plan), GameRun.PRESS_SOUL_NEEDS_DIE)
	assert_eq(run.press_cards(plan), {})
	assert_eq(_snapshot(), before, "kein Block gebucht")
	assert_eq(card.charges, 1)
	assert_true(run.pressed_blocks.is_empty())

func test_presses_open_with_every_shop_and_close_with_the_stage() -> void:
	var all := run.block_count()
	assert_eq(run.presses_left(), all)
	run.press_cards([_precise(_card(StampNet.value_cell(1), 1), 0, 0)])
	Drive.begin(run)
	assert_eq(run.presses_left(), 0)
	var card := _card(StampNet.value_cell(1), 1)
	var clamp_card := run.grant_pack(Pack.catalyst(Pack.CATALYST_GROUND))
	var plan := [_precise(card, 0, 0)]
	assert_eq(run.press_plan_error(plan), "closed", "in der Etappe ist die Werkstatt zu")
	assert_eq(run.press_plan_error([{"uid": clamp_card.pack_uid}] + plan), "closed", "auch für die Klemme")
	assert_true(run.press_cards(plan).is_empty())
	Drive.win(run)
	assert_eq(run.presses_left(), all, "jeder Block wieder eine")
	assert_false(run.press_cards(plan).is_empty())
	assert_eq(run.presses_left(), all - 1)
