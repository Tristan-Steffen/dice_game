extends GutTest
## Der Verschmelzer: drei Stempel derselben Sorte und Seltenheit werden EIN zufälliger der nächsten.

var run: GameRun
var rng: RandomNumberGenerator

func before_each() -> void:
	run = GameRun.new_run()
	run.owned_packs.clear()
	run.store_waiting.clear()
	rng = RandomNumberGenerator.new()
	rng.seed = 7

func _numbers(rarity: int, n := 3) -> Array[int]:
	var out: Array[int] = []
	for i in n:
		out.append(run.grant_pack(Pack.number_pack(rng, rarity)).pack_uid)
	return out

func _souls(rarity: int, n := 3) -> Array[int]:
	var out: Array[int] = []
	for i in n:
		out.append(run.grant_pack(Pack.essence_card(DiceOffer.roll_tradeable_soul([] as Array[String], rarity, rng))).pack_uid)
	return out

func test_three_numbers_become_one_of_the_next_rarity() -> void:
	for rarity in [Pack.RARITY_COMMON, Pack.RARITY_UNCOMMON, Pack.RARITY_RARE]:
		run.owned_packs.clear()
		var result := run.merge_packs(_numbers(rarity), rng)
		assert_eq(result.rarity, rarity + 1)
		assert_eq(GameRun.merge_sort(result), Engraving.CATEGORY_NUMBER)
		assert_eq(run.owned_packs, [result] as Array[Pack], "die drei sind fort, das Ergebnis liegt im Lager")

func test_material_stays_material_and_essence_stays_essence() -> void:
	var uids: Array[int] = []
	for i in 3:
		uids.append(run.grant_pack(Pack.material_pack(rng, Pack.RARITY_COMMON)).pack_uid)
	assert_eq(GameRun.merge_sort(run.merge_packs(uids, rng)), Engraving.CATEGORY_MATERIAL)
	for rarity in [Pack.RARITY_COMMON, Pack.RARITY_UNCOMMON, Pack.RARITY_RARE]:
		var soul := run.merge_packs(_souls(rarity), rng)
		assert_true(soul.targets_die())
		assert_eq(soul.essence_rarity(), rarity + 1)

func test_mixed_sorts_and_rarities_are_refused_and_nothing_is_booked() -> void:
	var numbers := _numbers(Pack.RARITY_COMMON, 2)
	var other := run.grant_pack(Pack.material_pack(rng, Pack.RARITY_COMMON)).pack_uid
	var higher := _numbers(Pack.RARITY_UNCOMMON, 1)[0]
	var before := run.owned_packs.duplicate()
	assert_null(run.merge_packs([numbers[0], numbers[1], other] as Array[int], rng))
	assert_null(run.merge_packs([numbers[0], numbers[1], higher] as Array[int], rng))
	assert_null(run.merge_packs(numbers, rng), "zwei reichen nicht")
	assert_null(run.merge_packs([numbers[0], numbers[0], numbers[1]] as Array[int], rng), "keiner zählt doppelt")
	assert_eq(run.owned_packs, before)
	assert_eq(run.merge_refusal(other, numbers), "merge_unlike")

func test_special_stamps_and_the_top_are_refused() -> void:
	var special := Pack.number_pack(rng, Pack.RARITY_RARE)
	special.special = true
	assert_eq(run.merge_refusal(run.grant_pack(special).pack_uid), "merge_special")
	for rarity in [Pack.RARITY_EPIC, Pack.RARITY_LEGENDARY]:
		assert_eq(run.merge_refusal(_numbers(rarity, 1)[0]), "merge_top")

func test_the_result_has_one_charge_even_with_the_charge_upgrade() -> void:
	run.perks = {Upgrade.STAMP_CHARGE: 2}
	assert_eq(run.merge_packs(_numbers(Pack.RARITY_COMMON), rng).charges_max, 1)
	var uids: Array[int] = []
	for i in 3:
		uids.append(run.grant_pack(Pack.material_pack(rng, Pack.RARITY_COMMON)).pack_uid)
	assert_eq(run.merge_packs(uids, rng).charges, 1)

func test_the_result_enters_before_waiting_deliveries() -> void:
	var uids := _numbers(Pack.RARITY_COMMON)
	while run.owned_packs.size() < GameRun.STORE_CAPACITY:
		run.grant_pack(Pack.material_pack(rng, Pack.RARITY_COMMON))
	for i in 4:
		run.grant_pack(Pack.material_pack(rng, Pack.RARITY_RARE))
	assert_eq(run.store_waiting.size(), 4)
	var result := run.merge_packs(uids, rng)
	assert_not_null(run.pack_by_uid(result.pack_uid), "nicht in der Schlange")
	assert_eq(run.store_waiting.size(), 2)
	assert_eq(run.owned_packs.size(), GameRun.STORE_CAPACITY)

func test_it_is_closed_during_a_stage() -> void:
	var uids := _numbers(Pack.RARITY_COMMON)
	run.begin_stage()
	assert_eq(run.merge_error(uids), "block")
	assert_null(run.merge_packs(uids, rng))
