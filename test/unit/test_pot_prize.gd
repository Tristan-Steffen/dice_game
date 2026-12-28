extends GutTest
## Die Gewinne des Topfs (docs/plan_topf_beute.md): eine Preisleiter nach Seltenheit, Prägung der Hand,
## Art je Stück, das Beispiel des Plans.

const Drive := preload("res://test/stage_drive.gd")

var run: GameRun
var chance := 0.0

func before_each() -> void:
	chance = PotPrize.MINT_CHANCE
	run = GameRun.new_run()
	run.money = 0

func after_each() -> void:
	PotPrize.MINT_CHANCE = chance

func _rng(seed_value := 7) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return rng

# --- Die Leiter --------------------------------------------------------------------------

func test_the_ladder_and_the_half_hand_price() -> void:
	assert_eq(PotPrize.TIERS, [Pack.RARITY_LEGENDARY, Pack.RARITY_EPIC, Pack.RARITY_RARE,
		Pack.RARITY_COMMON] as Array[int])
	var pot: Array[int] = []
	var hand: Array[int] = []
	for tier in PotPrize.TIERS:
		pot.append(PotPrize.price(tier))
		hand.append(PotPrize.hand_price(tier))
	assert_eq(pot, [5600, 1700, 560, 210] as Array[int])
	assert_eq(hand, [2800, 850, 280, 105] as Array[int])
	assert_almost_eq(PotPrize.HAND_RATE, 0.5, 0.0001)

func test_counts_spend_top_down_and_keep_the_rest() -> void:
	assert_eq(PotPrize.counts(1330), [0, 0, 2, 1] as Array[int], "das Beispiel: 2 selten, 1 gewöhnlich")
	assert_eq(PotPrize.rest_of(1330), 0)
	assert_eq(PotPrize.counts(209), [0, 0, 0, 0] as Array[int])
	assert_eq(PotPrize.rest_of(209), 209, "unter 210 bleibt alles")
	assert_eq(PotPrize.counts(100000), [17, 2, 2, 1] as Array[int])
	assert_eq(PotPrize.rest_of(100000), 70)
	assert_eq(PotPrize.counts(5600 + 1700 + 560 + 210 + 209), [1, 1, 1, 1] as Array[int])

func test_the_hand_tier_is_the_highest_paid_one() -> void:
	assert_eq(PotPrize.hand_tier(104), -1, "um 1 verfehlt")
	assert_eq(PotPrize.hand_tier(105), Pack.RARITY_COMMON, "genau getroffen")
	assert_eq(PotPrize.hand_tier(279), Pack.RARITY_COMMON)
	assert_eq(PotPrize.hand_tier(280), Pack.RARITY_RARE)
	assert_eq(PotPrize.hand_tier(850), Pack.RARITY_EPIC)
	assert_eq(PotPrize.hand_tier(999999), Pack.RARITY_LEGENDARY, "die höchste gewinnt")

# --- Chancen je Stück --------------------------------------------------------------------

func test_type_weights_sum_to_100_with_the_soul_smallest_and_charms_only_legendary() -> void:
	for tier in PotPrize.TIERS:
		var weights: Dictionary = PotPrize.TYPE_WEIGHTS[tier]
		var total := 0
		for type in PotPrize.TYPES:
			total += int(weights[type])
		assert_eq(total, 100, "Stufe %d" % tier)
		var soul := int(weights[PotPrize.TYPE_SOUL])
		for type in PotPrize.TYPES:
			if not type in [PotPrize.TYPE_SOUL, PotPrize.TYPE_POWERBANK] and int(weights[type]) > 0:
				assert_lt(soul, int(weights[type]), "nur die Powerbank ist seltener (Stufe %d)" % tier)
		assert_eq(int(weights[PotPrize.TYPE_POWERBANK]), 6 if tier == Pack.RARITY_EPIC else 0, "Powerbanks nur episch")
		var charm := int(weights[PotPrize.TYPE_CHARM])
		if tier == Pack.RARITY_LEGENDARY:
			assert_gt(charm, 0)
		else:
			assert_eq(charm, 0, "Charms nur legendär")

func _rarity_of(item: Dictionary) -> int:
	match String(item["kind"]):
		PotPrize.ITEM_PART:
			return Pack.RARITY_KEYS.find((item["part"] as ComboPart).rarity)
		PotPrize.ITEM_CHARM:
			return Pack.RARITY_LEGENDARY if (item["charm"] as Charm).rarity == Charm.RARITY_LEGENDARY else -1
		PotPrize.ITEM_SOUL:
			return (item["pack"] as Pack).essence_rarity()
		PotPrize.ITEM_MONEY:
			return PotPrize.MONEY_AMOUNTS.find_key(int(item["amount"]))
		PotPrize.ITEM_ENERGY:
			return PotPrize.ENERGY_AMOUNTS.find_key(int(item["amount"]))
		PotPrize.ITEM_POWERBANK:
			return GameRun.POWERBANK_RARITY
	return (item["pack"] as Pack).rarity

func _powerbanks(rolls: int) -> int:
	var room := PotPrize.room_of(run)
	var count := 0
	var rng := _rng(5)
	for i in rolls:
		count += 1 if String(PotPrize.roll_piece(run, Pack.RARITY_EPIC, rng, room)["kind"]) == PotPrize.ITEM_POWERBANK else 0
	return count

func test_powerbanks_never_outgrow_the_storage() -> void:
	var free := (GameRun.ENERGY_CAP_LIMIT - run.energy_cap()) / GameRun.ENERGY_ROW
	assert_eq(_powerbanks(1500), free, "genau so viele, wie Reihen frei sind")
	run.storage_rows = free - 2
	assert_eq(_powerbanks(500), 2)
	run.pot.add_loot(PotPrize.powerbank_piece())
	assert_eq(_powerbanks(500), 1, "eine liegt schon")
	var bet := SideBet.new()
	bet.prize = PotPrize.powerbank_piece()
	run.active_side_bets.append(bet)
	assert_eq(_powerbanks(300), 0, "die andere ist verwettet")

func test_every_piece_has_a_name() -> void:
	var rng := _rng(12)
	for tier in PotPrize.TIERS:
		for i in 40:
			assert_ne(PotPrize.item_name(PotPrize.roll_piece(run, tier, rng)), "")

func test_the_next_gap_is_the_smallest() -> void:
	assert_eq(PotPrize.next_gap(0), {"tier": Pack.RARITY_COMMON, "gems": 210})
	assert_eq(PotPrize.next_gap(209), {"tier": Pack.RARITY_COMMON, "gems": 1})
	assert_eq(PotPrize.next_gap(210), {"tier": Pack.RARITY_COMMON, "gems": 210}, "genau am Preis beginnt der nächste")
	assert_eq(PotPrize.next_gap(500), {"tier": Pack.RARITY_RARE, "gems": 60}, "die höhere Stufe liegt näher")
	assert_eq(PotPrize.next_gap(1699), {"tier": Pack.RARITY_EPIC, "gems": 1})

func test_every_piece_carries_exactly_the_rarity_of_its_tier() -> void:
	var rng := _rng(3)
	var specials := 0
	var seen := {}
	for tier in PotPrize.TIERS:
		var kinds := {}
		for i in 120:
			var item := PotPrize.roll_piece(run, tier, rng)
			seen[String(item["kind"])] = true
			assert_eq(int(item["tier"]), tier)
			assert_eq(_rarity_of(item), tier, "%s in Stufe %d" % [item["kind"], tier])
			kinds[String(item["kind"])] = true
			if String(item["kind"]) == PotPrize.ITEM_STAMP and not Pack.regular(item["pack"] as Pack):
				specials += 1
				assert_ne(tier, Pack.RARITY_COMMON, "gewöhnlich gibt es keine Sonderstempel")
		assert_true(kinds.has(PotPrize.ITEM_STAMP) and kinds.has(PotPrize.ITEM_PART) and kinds.has(PotPrize.ITEM_SOUL))
		assert_eq(kinds.has(PotPrize.ITEM_CHARM), tier == Pack.RARITY_LEGENDARY)
	assert_true(seen.has(PotPrize.ITEM_MONEY) and seen.has(PotPrize.ITEM_ENERGY), "auch Chips und Energie fallen")
	assert_gt(specials, 0, "ab Selten fallen Sonderstempel")

func test_a_locked_type_drops_out() -> void:
	while not run.charms_full():
		run.owned_charms.append(Charm.all()[run.owned_charms.size()])
	var sockets := run.free_socket_count()
	for i in sockets:
		run.stash_part(ComboPart.amplifier_tube())  # ohne Stufen, also ohne Zwilling
	for essence in Essence.tradeable():
		if int(essence.rarity) == Pack.RARITY_LEGENDARY:
			run.pot.add_loot({"kind": PotPrize.ITEM_SOUL, "tier": 3, "pack": Pack.essence_card(essence.id)})
	run.energy = run.energy_cap()
	var room := PotPrize.room_of(run)
	assert_false(PotPrize.type_open(PotPrize.TYPE_ENERGY, Pack.RARITY_COMMON, room), "ohne Speicher")
	assert_false(PotPrize.type_open(PotPrize.TYPE_CHARM, Pack.RARITY_LEGENDARY, room), "ohne Projektor")
	assert_false(PotPrize.type_open(PotPrize.TYPE_PART, Pack.RARITY_LEGENDARY, room), "ohne Steckplatz")
	assert_false(PotPrize.type_open(PotPrize.TYPE_SOUL, Pack.RARITY_LEGENDARY, room), "ohne freie Essenz")
	var rng := _rng(5)
	for i in 80:
		assert_true(String(PotPrize.roll_piece(run, Pack.RARITY_LEGENDARY, rng)["kind"]) in
			[PotPrize.ITEM_STAMP, PotPrize.ITEM_MONEY], "Stempel und Geld gehen immer")

func test_lying_energy_fills_the_storage() -> void:
	run.energy = run.energy_cap() - 3
	assert_true(PotPrize.type_open(PotPrize.TYPE_ENERGY, Pack.RARITY_RARE, PotPrize.room_of(run)))
	assert_false(PotPrize.type_open(PotPrize.TYPE_ENERGY, Pack.RARITY_EPIC, PotPrize.room_of(run)), "4 passen nicht in 3")
	run.pot.add_loot(PotPrize.energy_piece(Pack.RARITY_RARE))
	assert_false(PotPrize.type_open(PotPrize.TYPE_ENERGY, Pack.RARITY_RARE, PotPrize.room_of(run)), "2 liegen schon")

func test_one_roll_never_grabs_more_than_is_free() -> void:
	var rng := _rng(11)
	for i in 30:
		var prizes := PotPrize.roll(run, 5600 * 12, rng)
		assert_eq(prizes.size(), 12)
		var board := run.part_room()
		var charms: Array[String] = []
		var souls: Array[String] = []
		for item: Dictionary in prizes:
			match String(item["kind"]):
				PotPrize.ITEM_CHARM:
					assert_false(charms.has((item["charm"] as Charm).id), "kein Charm doppelt")
					charms.append((item["charm"] as Charm).id)
				PotPrize.ITEM_SOUL:
					assert_false(souls.has((item["pack"] as Pack).essence_id), "keine Essenz doppelt")
					souls.append((item["pack"] as Pack).essence_id)
			if String(item["kind"]) == PotPrize.ITEM_PART:
				assert_true(ComboRows.claim(board, item["part"]), "jedes Modul findet Platz oder Zwilling")
		assert_lte(charms.size(), run.charm_capacity() - run.owned_charms.size())

# --- Die Hand prägt ----------------------------------------------------------------------

## Punkte, die bei Abschnitt 1 und ohne Zufall genau worth Gems bringen.
func _points_for(worth: float) -> float:
	return pow(10.0, worth / Pot.GEM_SCALE) - 1.0

func _pay(worth: float) -> Dictionary:
	if run.stage == null:
		Drive.begin(run)
	Drive.set_goal(run, Stage.SECTIONS)
	var rng := _rng(1)
	return run.pay_hand_gems(_points_for(worth), rng)

func test_mint_chance_zero_and_one() -> void:
	PotPrize.MINT_CHANCE = 0.0
	var none := _pay(500.0)
	assert_true((none["loot"] as Dictionary).is_empty())
	assert_eq(int(none["value"]), int(none["hand"]), "alles fällt als Gems")
	assert_true(run.pot.loot.is_empty())
	PotPrize.MINT_CHANCE = 1.0
	var minted := _pay(500.0)
	var hand := int(minted["hand"])
	var tier := PotPrize.hand_tier(hand)
	assert_eq(int((minted["loot"] as Dictionary)["tier"]), tier)
	assert_eq(int(minted["minted"]), PotPrize.hand_price(tier))
	assert_eq(int(minted["value"]), hand - PotPrize.hand_price(tier), "nur der Rest fällt als Gems")
	assert_eq(run.pot.loot.size(), 1)

func test_a_hand_below_the_cheapest_hand_price_never_mints() -> void:
	PotPrize.MINT_CHANCE = 1.0
	for i in 20:
		var r := run.pay_hand_gems(0.5, _rng(i))
		assert_lt(int(r["hand"]), PotPrize.hand_price(Pack.RARITY_COMMON))
		assert_true((r["loot"] as Dictionary).is_empty())
	assert_true(run.pot.loot.is_empty())

func test_two_mints_in_one_round() -> void:
	PotPrize.MINT_CHANCE = 1.0
	_pay(500.0)
	_pay(500.0)
	assert_eq(run.pot.loot.size(), 2, "keine Grenze je Runde")

func test_minted_parts_count_as_taken() -> void:
	var free := run.free_socket_count()
	for i in free:
		run.pot.add_loot({"kind": PotPrize.ITEM_PART, "tier": 3, "part": ComboPart.coupling()})
	assert_eq(int(PotPrize.room_of(run)["parts"]["free"]), 0, "liegende Module belegen Steckplätze")

func test_a_full_board_only_yields_twins_and_each_once() -> void:
	for row in ComboRows.ROWS:
		var sockets: Array = []
		for slot in run.socket_count(row):
			sockets.append(ComboPart.amplifier_tube())
		run.combo_parts[row] = sockets
	run.combo_parts[0][3] = ComboPart.relay()
	var room := PotPrize.room_of(run)
	assert_true(PotPrize.type_open(PotPrize.TYPE_PART, Pack.RARITY_RARE, room), "das Relais hat einen Zwilling")
	assert_false(PotPrize.type_open(PotPrize.TYPE_PART, Pack.RARITY_EPIC, room))
	var rng := _rng(3)
	var got := 0
	for i in 60:
		var item := PotPrize.roll_piece(run, Pack.RARITY_RARE, rng, room)
		if String(item["kind"]) == PotPrize.ITEM_PART:
			got += 1
			assert_eq((item["part"] as ComboPart).id, ComboPart.RELAY)
			assert_eq((item["part"] as ComboPart).level, 1)
	assert_eq(got, 1, "der gegriffene Zwilling zählt als belegt")

# --- Das Beispiel des Plans --------------------------------------------------------------

func test_the_plan_example_with_fixed_rolls() -> void:
	run.pot.gems = Pot.split(180, _rng(2))
	# Runde 1: Hand 3 prägt gewöhnlich (151 → 46 Gems), Runde 2: Hand 2 prägt selten (405 → 125 Gems).
	run.pot.deposit_value(20 + 54)
	var first := PotPrize.roll_piece(run, PotPrize.hand_tier(151), _rng(4))
	run.pot.add_loot(first)
	run.pot.deposit_value(151 - PotPrize.hand_price(PotPrize.hand_tier(151)))
	run.pot.deposit_value(34 + 70)
	assert_eq(run.pot.value(), 404)
	assert_eq(int(first["tier"]), Pack.RARITY_COMMON)
	run.pot.deposit_value(72)
	var second := PotPrize.roll_piece(run, PotPrize.hand_tier(405), _rng(5))
	run.pot.add_loot(second)
	run.pot.deposit_value(405 - PotPrize.hand_price(PotPrize.hand_tier(405)))
	assert_eq(run.pot.value(), 601)
	assert_eq(int(second["tier"]), Pack.RARITY_RARE)
	# Der Fumble: die Hälfte der Gems, der gewöhnliche Stempel fällt, das seltene Stück bleibt.
	run.pot.gems = Pot.split(218, _rng(6))
	run.pot.loot.assign([second])
	run.pot.deposit_value(60 + 70 + 143 + 431 + 312 + 96)
	assert_eq(run.pot.value(), 1330, "Boss besiegt: 1 330 Gems")
	run.pot_payout_pending = true
	run.pot_prizes = PotPrize.roll(run, run.pot.value(), _rng(8))
	assert_eq(PotPrize.signature(run.pot_prizes).map(func(e: Array) -> int: return int(e[1])),
		[Pack.RARITY_RARE, Pack.RARITY_RARE, Pack.RARITY_COMMON], "2 selten, 1 gewöhnlich")
	var r := run.take_pot()
	assert_eq((r["loot"] as Array).size(), 1, "die Beute geht ganz an den Spieler")
	assert_eq((r["prizes"] as Array).size(), 3)
	assert_eq(int(r["spent"]), 1330)
	assert_eq(int(r["left"]), 0, "Rest 0")
	assert_eq(run.pot.value(), 0)
