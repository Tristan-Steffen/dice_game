extends GutTest
## VERSCHMELZEN: je drei gleicher Sorte und Seltenheit werden eines der nächsten, in Kette bis unter den Halt.

const NUMBER := Engraving.CATEGORY_NUMBER
const MATERIAL := Engraving.CATEGORY_MATERIAL
const ESSENCE := Pack.SHELF_ESSENCE

var run: GameRun
var rng: RandomNumberGenerator

func before_each() -> void:
	run = GameRun.new_run()
	run.owned_packs.clear()
	rng = RandomNumberGenerator.new()
	rng.seed = 7

func _numbers(rarity: int, n := 3) -> Array[Pack]:
	var out: Array[Pack] = []
	for i in n:
		out.append(Pack.number_pack(rng, rarity))
	return run.grant_packs(out)

func _points(eyes: Array, charges := 1) -> Array[Pack]:
	var out: Array[Pack] = []
	for value: int in eyes:
		var pack := Pack.number_pack(rng, Pack.RARITY_COMMON)
		pack.stamp = BossStamp.make(BossStamp.PUNKT, [StampNet.value_cell(value)])
		pack.charges = charges
		pack.charges_max = charges
		out.append(pack)
	return run.grant_packs(out)

func _counts(sort: String) -> Array:
	var out := [0, 0, 0, 0, 0]
	for pack in run.owned_packs:
		if GameRun.press_sort(pack) == sort:
			out[pack.rarity] += 1
	return out

func _only(sort: String) -> Array[String]:
	return [sort] as Array[String]

func test_it_starts_with_epic_rare_and_off() -> void:
	assert_eq([run.merge_stop_of(NUMBER), run.merge_stop_of(MATERIAL), run.merge_stop_of(ESSENCE)],
		[Pack.RARITY_EPIC, Pack.RARITY_RARE, GameRun.MERGE_OFF])

func test_the_chain_runs_up_to_the_stop_and_the_plan_says_the_same() -> void:
	for rarity in 5:
		_numbers(rarity, [60, 30, 18, 10, 2][rarity])
	var plan := run.merge_plan(_only(NUMBER))
	assert_eq(plan["before"], [60, 30, 18, 10, 2])
	assert_eq(plan["after"], [0, 2, 1, 21, 2])
	var receipt := run.merge_all(_only(NUMBER), [] as Array[int], rng)
	assert_eq(_counts(NUMBER), [0, 2, 1, 21, 2])
	assert_eq(receipt["merges"], plan["merges"])
	var charges := 0
	for pack in run.owned_packs:
		charges += pack.charges
	assert_eq(charges, plan["charges_after"])

func test_the_stop_is_made_but_never_used_up() -> void:
	_numbers(Pack.RARITY_COMMON, 9)
	var rare := _numbers(Pack.RARITY_UNCOMMON, 6)
	run.merge_stop[NUMBER] = Pack.RARITY_UNCOMMON
	run.merge_all(_only(NUMBER), [] as Array[int], rng)
	assert_eq(_counts(NUMBER), [0, 9, 0, 0, 0])
	for pack in rare:
		assert_not_null(run.pack_by_uid(pack.pack_uid))

func test_toggling_the_same_stop_turns_it_off() -> void:
	assert_true(run.toggle_merge_stop(MATERIAL, Pack.RARITY_EPIC))
	assert_eq(run.merge_stop_of(MATERIAL), Pack.RARITY_EPIC)
	assert_true(run.toggle_merge_stop(MATERIAL, Pack.RARITY_EPIC))
	assert_eq(run.merge_stop_of(MATERIAL), GameRun.MERGE_OFF)
	assert_false(run.toggle_merge_stop(MATERIAL, Pack.RARITY_LEGENDARY))
	assert_false(run.toggle_merge_stop(Pack.SHELF_SPECIAL, Pack.RARITY_EPIC))

func test_the_weakest_go_first_then_the_fewest_charges() -> void:
	var strong := _points([9])[0]
	var full := _points([1], 3)[0]
	_points([1, 1, 1])
	run.merge_all(_only(NUMBER), [] as Array[int], rng)
	assert_not_null(run.pack_by_uid(strong.pack_uid))
	assert_not_null(run.pack_by_uid(full.pack_uid))
	assert_eq(run.owned_packs.size(), 3)

func test_kept_and_excluded_stay() -> void:
	var packs := _numbers(Pack.RARITY_COMMON, 4)
	run.toggle_kept(packs[0].pack_uid)
	assert_eq(run.merge_plan(_only(NUMBER), [packs[1].pack_uid] as Array[int])["merges"], 0)
	assert_eq(run.merge_plan(_only(NUMBER))["kept"], 1)
	assert_eq(run.merge_all(_only(NUMBER), [packs[1].pack_uid] as Array[int], rng), {})
	assert_eq(run.owned_packs.size(), 4, "nichts gebucht")
	run.merge_all(_only(NUMBER), [] as Array[int], rng)
	assert_not_null(run.pack_by_uid(packs[0].pack_uid), "behalten")
	assert_eq(run.owned_packs.size(), 2)

func test_all_sorts_at_once_and_what_is_off_stays() -> void:
	_numbers(Pack.RARITY_COMMON)
	run.grant_packs([Pack.material_pack(rng), Pack.material_pack(rng), Pack.material_pack(rng)] as Array[Pack])
	for i in 3:
		run.grant_pack(Pack.essence_card(DiceOffer.roll_tradeable_soul([] as Array[String], Pack.RARITY_COMMON, rng)))
	var special := run.grant_pack(Pack.operator_pack(StampNet.OP_MIRROR))
	assert_eq(run.merge_plan(GameRun.MERGE_SORTS)["off"], _only(ESSENCE))
	watch_signals(run)
	var receipt := run.merge_all(GameRun.MERGE_SORTS, [] as Array[int], rng)
	assert_signal_emit_count(run, "packs_changed", 1)
	assert_eq([receipt["merges"], (receipt["victims"] as Array).size(), (receipt["results"] as Array).size()], [2, 6, 2])
	assert_eq([_counts(NUMBER), _counts(MATERIAL), _counts(ESSENCE)], [[0, 1, 0, 0, 0], [0, 1, 0, 0, 0], [3, 0, 0, 0, 0]])
	assert_not_null(run.pack_by_uid(special.pack_uid))

func test_essences_stay_essences() -> void:
	run.merge_stop[ESSENCE] = Pack.RARITY_EPIC
	for rarity in [Pack.RARITY_COMMON, Pack.RARITY_UNCOMMON, Pack.RARITY_RARE]:
		run.owned_packs.clear()
		for i in 3:
			run.grant_pack(Pack.essence_card(DiceOffer.roll_tradeable_soul([] as Array[String], rarity, rng)))
		run.merge_all(_only(ESSENCE), [] as Array[int], rng)
		assert_eq(run.owned_packs.size(), 1)
		assert_true(run.owned_packs[0].targets_die())
		assert_eq(run.owned_packs[0].essence_rarity(), rarity + 1)

func test_the_result_has_one_charge_even_with_the_charge_upgrade() -> void:
	run.perks = {Upgrade.STAMP_CHARGE: 2}
	_numbers(Pack.RARITY_COMMON)
	run.merge_all(_only(NUMBER), [] as Array[int], rng)
	assert_eq([run.owned_packs[0].charges, run.owned_packs[0].charges_max], [1, 1])

func test_it_is_closed_during_a_stage() -> void:
	_numbers(Pack.RARITY_COMMON)
	run.begin_stage()
	assert_eq(run.merge_all(_only(NUMBER), [] as Array[int], rng), {})
	assert_eq(run.owned_packs.size(), 3)
