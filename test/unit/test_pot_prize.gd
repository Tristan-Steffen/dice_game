extends GutTest
## Die Stücke der Mitte (PotPrize): Namen, Preise, und was gerade Platz hat.

var run: GameRun

func before_each() -> void:
	run = GameRun.new_run()
	run.money = 0

func _rng(seed_value := 7) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return rng

func _kinds_of(tier: int, rolls: int, room := {}) -> Dictionary:
	var kinds := {}
	var rng := _rng(5)
	for i in rolls:
		var kind := String(StageRewards.roll_piece(run, tier, rng, room)["kind"])
		kinds[kind] = int(kinds.get(kind, 0)) + 1
	return kinds

func _rarity_of(item: Dictionary) -> int:
	match String(item["kind"]):
		PotPrize.ITEM_PART:
			return Pack.RARITY_KEYS.find((item["part"] as ComboPart).rarity)
		PotPrize.ITEM_CHARM:
			return StageRewards.CHARM_TIERS[(item["charm"] as Charm).rarity]
		PotPrize.ITEM_SOUL:
			return (item["pack"] as Pack).essence_rarity()
		PotPrize.ITEM_MONEY:
			return PotPrize.MONEY_AMOUNTS.find_key(int(item["amount"]))
		PotPrize.ITEM_ENERGY:
			return PotPrize.ENERGY_AMOUNTS.find_key(int(item["amount"]))
	return (item["pack"] as Pack).rarity

func test_every_piece_carries_its_rarity_and_a_name() -> void:
	var rng := _rng(3)
	for tier in Pack.RARITIES:
		var kinds := {}
		for i in 120:
			var item := StageRewards.roll_piece(run, tier, rng)
			assert_eq([int(item["tier"]), _rarity_of(item)], [tier, tier], String(item["kind"]))
			assert_ne(PotPrize.item_name(item), "")
			kinds[String(item["kind"])] = true
		assert_eq(kinds.size(), 5 if tier == Pack.RARITY_EPIC else 6, "epische Charms gibt es nicht")

func test_every_kind_has_a_name() -> void:
	for kind in StageRewards.SECTION_KINDS + StageRewards.FIXED_KINDS:
		assert_ne(String(PotPrize.KIND_NAMES[kind]), "")

func test_a_locked_kind_drops_out() -> void:
	while not run.charms_full():
		run.owned_charms.append(Charm.all()[run.owned_charms.size()])
	for i in run.free_socket_count():
		run.stash_part(ComboPart.amplifier_tube())  # ohne Stufen, also ohne Zwilling
	for essence in Essence.tradeable():
		run.pot.add_loot({"kind": PotPrize.ITEM_SOUL, "tier": 3, "pack": Pack.essence_card(essence.id)})
	run.storage_rows = 99
	run.energy = run.energy_cap()
	run.projectors = GameRun.MAX_PROJECTORS
	while not run.charms_full():
		run.owned_charms.append(Charm.high_flyer())
	var room := PotPrize.room_of(run)
	for kind in StageRewards.SECTION_KINDS + StageRewards.FIXED_KINDS:
		assert_eq(StageRewards.kind_open(kind, room), kind in [PotPrize.ITEM_STAMP, PotPrize.ITEM_MONEY], kind)
	for kind: String in _kinds_of(Pack.RARITY_LEGENDARY, 80):
		assert_true(kind in [PotPrize.ITEM_STAMP, PotPrize.ITEM_MONEY], "Stempel und Geld gehen immer")

func test_lying_loot_takes_its_place() -> void:
	var before := PotPrize.room_of(run)
	run.pot.add_loot(PotPrize.powerbank_piece())
	run.pot.add_loot(PotPrize.projector_piece())
	run.pot.add_loot({"kind": PotPrize.ITEM_CHARM, "tier": 0, "charm": Charm.high_flyer()})
	run.pot.add_loot({"kind": PotPrize.ITEM_PART, "tier": 3, "part": ComboPart.coupling()})
	run.energy = run.energy_cap() - 3
	run.pot.add_loot(PotPrize.energy_piece(Pack.RARITY_RARE))
	var room := PotPrize.room_of(run)
	assert_eq([before["rows"] - room["rows"], before["ports"] - room["ports"], before["projectors"] - room["projectors"]], [1, 1, 1])
	assert_true((room["charms"] as Array).has(Charm.HIGH_FLYER))
	assert_eq(int(before["parts"]["free"]) - int(room["parts"]["free"]), 1, "liegende Module belegen Steckplätze")
	assert_eq(int(room["energy"]), 1)

func test_a_full_board_only_yields_twins_and_each_once() -> void:
	for row in ComboRows.ROWS:
		var sockets: Array = []
		for slot in run.socket_count(row):
			sockets.append(ComboPart.amplifier_tube())
		run.combo_parts[row] = sockets
	run.combo_parts[0][3] = ComboPart.relay()
	var room := PotPrize.room_of(run)
	var rng := _rng(3)
	var got := 0
	for i in 60:
		var item := StageRewards.roll_piece(run, Pack.RARITY_RARE, rng, room)
		if String(item["kind"]) == PotPrize.ITEM_PART:
			got += 1
			assert_eq((item["part"] as ComboPart).id, ComboPart.RELAY)
			assert_eq((item["part"] as ComboPart).level, 1)
	assert_eq(got, 1, "der gegriffene Zwilling zählt als belegt")
