extends GutTest
## Der ENTLADER: Taste ENTLADEN, Energie je Stempel, sechs Patches und zwei Firmwares.

var run: GameRun

func before_each() -> void:
	run = GameRun.new_run()
	var pool: Array[DieDefinition] = []
	for i in 30:
		pool.append(DieDefinition.fixed(3, "fest %d" % i))
	run.owned_pool = pool
	run.energy = 4
	run.rig.add(Expansion.ENTLADER)

func _card(charges := 1, value := 1) -> Pack:
	var pack := Pack.number_pack()
	pack.stamp = BossStamp.make(BossStamp.PUNKT, [StampNet.value_cell(value)])
	pack.charges = charges
	pack.charges_max = charges
	return run.grant_pack(pack)

func _patch(id: String, rarity := Patch.Rarity.LEGENDARY, copies := 1) -> void:
	for i in copies:
		run.rig.install(Patch.make(id, rarity))

func _rng(seed_value := 5) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return rng

func _snapshot() -> Array:
	var out := []
	for die in run.owned_pool:
		out.append([die.faces.duplicate(), die.discharge_hits.duplicate()])
	return out

func _steps_on(steps: Array, board: int) -> Array:
	return steps.filter(func(s: Dictionary) -> bool: return int(s["board"]) == board)

func test_without_the_expansion_nothing_discharges() -> void:
	run.rig = ExpansionRig.new()
	var card := _card(2)
	var before := _snapshot()
	assert_eq(run.press_plan_error([{"uid": card.pack_uid}], true), "no_discharge")
	assert_true(run.press_cards([{"uid": card.pack_uid}], _rng(), true).is_empty())
	assert_eq(_snapshot(), before)
	assert_eq(card.charges, 2)

func test_each_stamp_costs_one_energy() -> void:
	var a := _card(1)
	var b := _card(1)
	run.energy = 2
	var result := run.press_cards([{"uid": a.pack_uid}, {"uid": b.pack_uid}], _rng(), true)
	assert_false(result.is_empty())
	assert_eq(run.energy, 0)
	assert_eq(int(result["energy"]), 2)

func test_short_of_energy_books_nothing() -> void:
	var a := _card(2)
	var b := _card(2)
	run.energy = 1
	var plan := [{"uid": a.pack_uid}, {"uid": b.pack_uid}]
	var before := _snapshot()
	assert_eq(run.press_plan_error(plan, true), "energy")
	assert_true(run.press_cards(plan, _rng(), true).is_empty())
	assert_eq(_snapshot(), before, "kein Würfel gebucht")
	assert_eq([a.charges, b.charges], [2, 2])
	assert_eq(run.energy, 1)
	assert_eq(run.presses_this_round, 0)

func test_the_capacitor_adds_shots() -> void:
	_patch(Patch.CAPACITOR, Patch.Rarity.COMMON)
	var card := _card(2)
	assert_eq(run.discharge_shots(card), 5, "2² + 1")
	var steps: Array = run.press_cards([{"uid": card.pack_uid}], _rng(), true)["steps"]
	assert_eq(steps.size(), 10, "je Bank-Block fünf")

func test_residual_charge_keeps_one() -> void:
	_patch(Patch.RESIDUAL, Patch.Rarity.LEGENDARY, 3)
	var card := _card(2)
	var result := run.press_cards([{"uid": card.pack_uid}], _rng(), true)
	assert_true((result["residual"] as Array).has(card.pack_uid))
	assert_false((result["burned"] as Array).has(card.pack_uid))
	assert_eq(card.charges, 1)
	assert_true(run.pack_index_of(card.pack_uid) >= 0)

func test_recovery_pays_per_stamp() -> void:
	_patch(Patch.RECOVERY, Patch.Rarity.EPIC)
	var money := run.money
	var result := run.press_cards([{"uid": _card(1).pack_uid}, {"uid": _card(1).pack_uid}], _rng(), true)
	assert_eq(int(result["money"]), 8)
	assert_eq(run.money, money + 8)

func test_flashover_hits_a_block_off_the_bench_at_the_same_placement() -> void:
	_patch(Patch.FLASHOVER, Patch.Rarity.LEGENDARY, 2)
	var card := _card(2)
	var steps: Array = run.press_cards([{"uid": card.pack_uid}], _rng(), true)["steps"]
	var extra := _steps_on(steps, -1)
	assert_eq(extra.size(), 4, "jede Prägung trifft einen dritten Block")
	var bench := _steps_on(steps, 0)
	for step: Dictionary in extra:
		assert_true([2, 3, 4].has(int(step["block"])), "nie ein Bank-Block")
		var twin: Dictionary = bench[int(step["shot"])]
		assert_eq([step["col"], step["row"], step["turns"]], [twin["col"], twin["row"], twin["turns"]])
		for hit: Dictionary in step["hits"]:
			assert_eq(GameRun.block_of(int(hit["die"])), int(step["block"]))

func test_flashover_without_a_third_block_does_nothing() -> void:
	var pool: Array[DieDefinition] = []
	for i in 12:
		pool.append(DieDefinition.fixed(3, "fest %d" % i))
	run.owned_pool = pool
	_patch(Patch.FLASHOVER, Patch.Rarity.LEGENDARY, 2)
	var steps: Array = run.press_cards([{"uid": _card(2).pack_uid}], _rng(), true)["steps"]
	assert_eq(_steps_on(steps, -1).size(), 0)

func test_afterglow_raises_by_v_per_earlier_hit() -> void:
	_patch(Patch.AFTERGLOW, Patch.Rarity.LEGENDARY)
	var die := run.owned_pool[0]
	var seen := []
	for i in 4:
		run._count_discharge_hit(die, 0, 2)
		seen.append(die.faces[2])
	assert_eq(seen, [3, 9, 21, 39], "0, v, 2v, 3v")
	assert_eq(die.discharge_hits[2], 4)

func test_hits_count_without_the_patch_and_only_from_discharges() -> void:
	var card := _card(1)
	run.press_cards([{"uid": card.pack_uid, "col": 0, "row": 0, "cell": 0, "turns": 0}])
	var total := 0
	for die in run.owned_pool:
		for n in die.discharge_hits:
			total += n
	assert_eq(total, 0, "genaue Prägungen zählen nie")
	run.presses_this_round = 0
	run.press_cards([{"uid": _card(2).pack_uid}], _rng(), true)
	for die in run.owned_pool:
		for n in die.discharge_hits:
			total += n
	assert_eq(total, 8, "vier Prägungen auf zwei Blöcken, ohne Patch gezählt")

func test_the_hit_counter_lives_with_the_die() -> void:
	var die := run.owned_pool[0]
	die.discharge_hits[3] = 2
	assert_eq(die.instantiate().discharge_hits[3], 2)
	var other := DieDefinition.standard()
	other.become(die)
	assert_eq(other.discharge_hits[3], 2)

func test_reignition_adds_without_chaining() -> void:
	_patch(Patch.REIGNITION, Patch.Rarity.LEGENDARY, 3)
	var steps: Array = run.press_cards([{"uid": _card(2).pack_uid}], _rng(), true)["steps"]
	var bench := _steps_on(steps, 0)
	assert_eq(bench.size(), 8, "vier Prägungen, jede genau eine weitere")

func test_wildfire_hits_every_block_with_charges_times_two() -> void:
	_patch(Patch.FLASHOVER, Patch.Rarity.LEGENDARY, 2)
	run.rig.install(Patch.make(Patch.WILDFIRE))
	assert_false(run.rig.patch_offerable(Patch.FLASHOVER), "Überschlag liegt nicht mehr aus")
	var card := _card(3)
	assert_eq(run.discharge_shots(card), 6)
	var steps: Array = run.press_cards([{"uid": card.pack_uid}], _rng(), true)["steps"]
	assert_eq(_steps_on(steps, 0).size(), 6)
	var extra := _steps_on(steps, -1)
	assert_eq(extra.size(), 18, "drei weitere Blöcke je Prägung, kein Überschlag obendrauf")
	for shot in 6:
		var blocks := []
		for step: Dictionary in extra:
			if int(step["shot"]) == shot:
				blocks.append(int(step["block"]))
		blocks.sort()
		assert_eq(blocks, [2, 3, 4])

func test_overvoltage_cubes_and_sits_out_the_next_round() -> void:
	run.rig.install(Patch.make(Patch.OVERVOLTAGE))
	run.round_number = 2
	var card := _card(2)
	assert_eq(run.discharge_shots(card), 8)
	var result := run.press_cards([{"uid": card.pack_uid}], _rng(), true)
	assert_eq(int(result["sit_out"]), 1, "der erste Bank-Block")
	assert_eq(run.sitting_out_block(), -1, "die laufende Runde spielt noch voll")
	assert_eq(run.round_blocks().size(), 5)
	run.apply_round_start_charms()
	assert_eq(run.sitting_out_block(), 1)
	assert_eq(run.round_blocks().size(), 4, "eine Hand weniger")
	assert_eq(run.round_blocks(true).size(), 5, "der Vorrat zeigt ihn noch")
	assert_false(run.round_blocks().has(run.block_dice(1)))
	run.swap_blocks(1, 3)
	assert_eq(run.sitting_out_block(), 3, "er reist mit seinen Würfeln")
	run.advance_round()
	assert_eq(run.sitting_out_block(), -1, "nur eine Runde")
	run.apply_round_start_charms()
	assert_eq(run.sitting_out_block(), -1)

func test_the_rig_explains_the_shot_count() -> void:
	var lines := run.rig.explain(Expansion.ENTLADER)
	assert_true(lines[1].contains("9"), "3 Ladungen = 9 Prägungen")
