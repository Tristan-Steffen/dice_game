extends GutTest
## Die Stempel-Aufwertungen des Prestiges (Upgrade.TAB_STAMPS) und die zweite Ladung ausgebauter Essenzen: Pack.lift, GameRun.lift_pack.

const Drive := preload("res://test/stage_drive.gd")

func _rng(seed_value := 7) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return rng

func _run(perks := {}, paths := {}) -> GameRun:
	var run := GameRun.new_run()
	run.perks = perks
	run.paths = paths
	return run

func _mastered(essence_id: String) -> Dictionary:
	var key := ItemPath.essence(essence_id)
	return {key: ItemPath.last(key)}

## Alles, was man einer Karte ansieht.
func _face(pack: Pack) -> Array:
	return [pack.display_name, pack.price, pack.rarity, pack.charges, pack.charges_max, pack.stamp.shape_id if pack.stamp != null else "",
		pack.stamp.cells if pack.stamp != null else []]

func test_number_stamps_carry_more_eyes_per_cell() -> void:
	for level in range(0, 4):
		for i in 20:
			var plain := Pack.number_pack(_rng(i), i % 5)
			var pack := Pack.number_pack(_rng(i), i % 5).lift({Upgrade.STAMP_VALUE: level}, {})
			assert_eq(pack.stamp.value(), plain.stamp.value() + level)
			assert_true(pack.stamp.uniform())
			assert_eq([pack.stamp.shape_id, pack.charges, pack.price, pack.display_name],
				[plain.stamp.shape_id, plain.charges, plain.price, plain.display_name])
	var material := Pack.material_pack(_rng(), 2)
	assert_eq(_face(Pack.material_pack(_rng(), 2).lift({Upgrade.STAMP_VALUE: 3}, {})), _face(material), "Material bleibt")

func test_more_charge_lifts_only_single_charges() -> void:
	for level in range(0, 3):
		for i in 30:
			for number: bool in [true, false]:
				var plain := Pack.number_pack(_rng(i)) if number else Pack.material_pack(_rng(i))
				var pack := Pack.number_pack(_rng(i)) if number else Pack.material_pack(_rng(i))
				pack.lift({Upgrade.STAMP_CHARGE: level}, {})
				var least := 2 if level >= (1 if number else 2) else 1
				assert_eq([pack.charges, pack.charges_max], [maxi(plain.charges, least), maxi(plain.charges, least)])

func test_material_stamps_grow_into_real_shapes() -> void:
	for level in [1, 2]:
		for rarity in Pack.RARITIES:
			for i in 20:
				var plain := Pack.material_pack(_rng(i), rarity)
				var pack := Pack.material_pack(_rng(i), rarity).lift({Upgrade.STAMP_SIZE: level}, {}, _rng(i))
				var stamp := pack.stamp
				assert_eq(stamp.size(), plain.stamp.size() + level)
				assert_eq(stamp.size(), (BossStamp.SHAPES[stamp.shape_id] as Array).size())
				assert_true(stamp.uniform())
				assert_eq(stamp.cell_at(0), plain.stamp.cell_at(0), "dasselbe Material, dieselbe Stufe")
				assert_eq([pack.charges, pack.price, pack.display_name], [plain.charges, plain.price, plain.display_name],
					"die Ladungen sind für die kleinere Form gewürfelt")
				assert_true(maxi(stamp.bounds().x, stamp.bounds().y) <= BossStamp.MAX_SPAN)
				assert_false(stamp.board_placements().is_empty())
	var number := Pack.number_pack(_rng()).lift({Upgrade.STAMP_SIZE: 2}, {})
	assert_eq(_face(number), _face(Pack.number_pack(_rng())), "Zahlen-Stempel bleiben")

func test_special_stamps_have_two_charges() -> void:
	var perks := {Upgrade.SPECIAL_CHARGE: 1}
	for key: String in Pack.SPECIAL_ROLL_WEIGHTS:
		assert_eq(Pack.special_by_key(key).lift({}, {}).charges, 1, key)
		var pack := Pack.special_by_key(key).lift(perks, {})
		assert_eq([pack.charges, pack.charges_max], [1, 1] if pack.is_catalyst() else [2, 2], key)
	assert_eq(Pack.essence_card(Essence.HELIUM).lift(perks, {}).charges, 1, "Essenzen sind kein Sonder-Stempel")
	assert_eq(_face(Pack.number_pack(_rng()).lift(perks, {})), _face(Pack.number_pack(_rng())))

func test_only_mastered_charge_paths_give_an_essence_two_charges() -> void:
	for essence in Essence.all():
		var key := ItemPath.essence(essence.id)
		var twice := ItemPath.effect_at(key, ItemPath.last(key)) == "2 Ladungen"
		assert_eq(Pack.TWICE_ESSENCES.has(essence.id), twice, essence.id)
		assert_eq(Pack.essence_card(essence.id).lift({}, _mastered(essence.id)).charges, 2 if twice else 1, essence.id)
	assert_eq(Pack.essence_card(Essence.HALOGEN).lift({}, {ItemPath.essence(Essence.HALOGEN): 2}).charges, 1, "vor dem Meisterschritt")

func test_nothing_is_lifted_twice() -> void:
	var perks := {Upgrade.STAMP_VALUE: 2, Upgrade.STAMP_CHARGE: 2, Upgrade.STAMP_SIZE: 1}
	var run := _run(perks)
	for pack: Pack in [Pack.number_pack(_rng()), Pack.material_pack(_rng())]:
		run.lift_pack(pack)
		var once := _face(pack)
		run.lift_pack(pack)
		run.lift_pack(pack.duplicate() as Pack)
		assert_eq(_face(run.grant_pack(pack)), once, "gezeigt ist gebucht")
	assert_null(run.lift_pack(null))

func test_lifting_leaves_a_shared_stamp_alone() -> void:
	var pack := Pack.number_pack(_rng())
	var twin := pack.duplicate() as Pack
	var before := pack.stamp.value()
	twin.lift({Upgrade.STAMP_VALUE: 3}, {})
	assert_eq(pack.stamp.value(), before)

func test_every_source_shows_what_it_books() -> void:
	var run := _run({Upgrade.STAMP_VALUE: 3, Upgrade.STAMP_CHARGE: 2, Upgrade.SPECIAL_CHARGE: 1}, _mastered(Essence.HELIUM))
	for sort: String in [CardPack.SORT_NUMBER, CardPack.SORT_MATERIAL, CardPack.SORT_SPECIAL]:
		var choice := run.purchase_card_pack(CardPack.make(sort, Pack.RARITY_RARE), 0, _rng())
		for card: Pack in choice.options:
			assert_true(card.lifted and (card.charges >= 2 or card.is_catalyst()), sort)
		var shown := _face(choice.options[0])
		assert_eq(_face((run.confirm_pack_choice(choice, [0])["cards"] as Array)[0]), shown, sort)
	assert_true(run.roll_stamp_pack().lifted)
	var grade := run._secret_engraving_offer()
	assert_eq((grade[GameRun.OFFER_ITEM] as Pack).charges, 2, "Schwarzmarkt")
	Drive.begin(run, 0, false)
	run.stage.bars[Stage.CENTER]["kinds"][0] = {"kind": PotPrize.ITEM_STAMP, "big": false, "count": 1, "bonus": 0}
	Drive.fill(run, Stage.CENTER, _rng())
	var stamps := run.pot.loot.filter(func(item: Dictionary) -> bool: return item["kind"] == PotPrize.ITEM_STAMP)
	assert_false(stamps.is_empty())
	for item: Dictionary in stamps:
		assert_true((item["pack"] as Pack).lifted and (item["pack"] as Pack).charges >= 2, "Beute")

func test_without_upgrades_card_and_chance_stay_the_same() -> void:
	var lifted_rng := _rng(3)
	var plain_rng := _rng(3)
	var run := _run()
	for i in 20:
		var lifted := run.lift_pack(Pack.material_pack(lifted_rng, i % 5), lifted_rng)
		assert_eq(_face(lifted), _face(Pack.material_pack(plain_rng, i % 5)))
	assert_eq(lifted_rng.state, plain_rng.state, "kein Zufall verbraucht")

# --- Zweiter Druck -------------------------------------------------------------------

func _press(run: GameRun, k: int) -> Dictionary:
	run.choose_bench_block(k)
	var pack := Pack.number_pack()
	pack.stamp = BossStamp.make(BossStamp.PUNKT, [StampNet.value_cell(1)])
	return run.press_cards([{"uid": run.grant_pack(pack).pack_uid, "col": 0, "row": 0, "cell": 0, "turns": 0}], _rng())

func test_one_block_takes_a_second_press_per_visit() -> void:
	var run := _run({Upgrade.SECOND_PRESS: 1})
	var all := run.block_count()
	assert_eq(run.presses_left(), all + 1)
	assert_false(_press(run, 0).is_empty())
	assert_eq(run.presses_left(), all)
	assert_true(run.block_pressable(0) and run.second_press_open())
	assert_false(_press(run, 1).is_empty())
	assert_false(_press(run, 0).is_empty(), "der zweite Druck, frei gewählt")
	assert_false(run.second_press_open())
	assert_false(run.block_pressable(0) or run.block_pressable(1))
	assert_true(_press(run, 0).is_empty(), "nie ein drittes Mal")
	assert_true(_press(run, 1).is_empty(), "nur EIN Block")
	assert_eq(run.presses_left(), all - 2)
	Drive.begin(run, 0, false)
	assert_false(run.block_pressable(0), "in der Etappe zu")
	assert_true(run.second_press_open(), "der nächste Besuch hat ihn wieder")

func test_a_retired_block_takes_no_second_press() -> void:
	var run := _run({Upgrade.SECOND_PRESS: 1})
	_press(run, 0)
	run.retired_blocks = [0] as Array[int]
	assert_false(run.block_pressable(0))

func test_without_the_upgrade_a_block_is_pressed_once() -> void:
	var run := _run()
	assert_eq(run.presses_left(), run.block_count())
	assert_false(_press(run, 0).is_empty())
	assert_true(_press(run, 0).is_empty())
	assert_eq(run.press_plan_error([{"uid": run.owned_packs[0].pack_uid, "col": 0, "row": 0, "cell": 0, "turns": 0}]), "spent")

# --- Essenz mit zwei Ladungen ---------------------------------------------------------

func test_an_essence_with_two_charges_fills_two_dice() -> void:
	var run := _run({}, _mastered(Essence.ARGON))
	var card := run.grant_pack(Pack.essence_card(Essence.ARGON))
	assert_eq(StampStoreView.window_word(card), "2 Ar")
	var first := run.press_cards([{"uid": card.pack_uid, "die": 2}], _rng())
	assert_eq(first["burned"], [] as Array[int])
	assert_eq([run.owned_pool[2].essence_id, card.charges, card.charges_max], [Essence.ARGON, 1, 2])
	assert_true(run.owned_packs.has(card), "sie bleibt im Lager")
	assert_eq(StampStoreView.window_word(card), "Ar")
	assert_eq(run.owned_essence_ids().count(Essence.ARGON), 1)
	run.choose_bench_block(1)
	var second := run.press_cards([{"uid": card.pack_uid, "die": 8}], _rng())
	assert_eq(second["burned"], [card.pack_uid] as Array[int])
	assert_eq(run.owned_pool[8].essence_id, Essence.ARGON)
	assert_false(run.owned_packs.has(card))
