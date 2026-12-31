extends GutTest
## Der Topf (docs/plan_drei_akte.md): Beute liegen lassen, zerstören, nehmen.

const Drive := preload("res://test/stage_drive.gd")

var run: GameRun

func before_each() -> void:
	run = GameRun.new_run()
	run.money = 0
	run.energy = 0
	Drive.begin(run)

func _rng(seed_value := 7) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return rng

## Der Topf wartet mit genau diesen Stücken.
func _open_take(items: Array) -> void:
	run.pot.loot.assign(items)
	run.pot_payout_pending = true

func _piece(tier := Pack.RARITY_COMMON) -> Dictionary:
	return {"kind": PotPrize.ITEM_STAMP, "tier": tier, "pack": Pack.number_pack(_rng(), tier)}

func test_loot_shatters_by_count() -> void:
	var pot := Pot.new()
	for i in 4:
		pot.add_loot(_piece())
	assert_true(pot.shatter_loot(0, _rng()).is_empty(), "keines")
	assert_eq(pot.loot.size(), 4)
	var lost := pot.shatter_loot(3, _rng())
	assert_eq(lost.size(), 3)
	assert_eq(pot.loot.size(), 1)
	assert_false(pot.has_loot(lost[0]), "das gefallene liegt nicht mehr")
	assert_eq(pot.shatter_loot(5, _rng()).size(), 1, "liegen weniger, fallen alle")
	assert_true(pot.loot.is_empty())
	var first := 0
	for i in 200:
		var two := Pot.new()
		var a := _piece()
		two.add_loot(a)
		two.add_loot(_piece())
		two.shatter_loot(1, _rng(i))
		first += 0 if two.has_loot(a) else 1
	assert_between(first, 70, 130, "welches fällt, ist Zufall")

func test_take_loot_takes_exactly_this_piece() -> void:
	var pot := Pot.new()
	pot.add_loot(PotPrize.money_piece(0))
	var wanted := PotPrize.money_piece(0)
	pot.add_loot(wanted)
	assert_true(pot.take_loot(wanted))
	assert_eq(pot.loot.size(), 1)
	assert_false(pot.take_loot(wanted), "nur einmal")
	assert_eq(pot.loot.size(), 1)

func test_clear_loot_empties_it() -> void:
	var pot := Pot.new()
	pot.add_loot(_piece())
	pot.add_loot({})
	assert_eq(pot.clear_loot().size(), 1)
	assert_true(pot.loot.is_empty())

# --- Nehmen im Lauf ---------------------------------------------------------------------

func test_no_win_no_take() -> void:
	run.pot.add_loot(_piece())
	assert_false(run.pot_payout_pending)
	assert_true(run.take_pot().is_empty())
	assert_eq(run.pot.loot.size(), 1, "nichts gebucht")

func test_an_empty_pot_can_be_taken() -> void:
	_open_take([])
	var r := run.take_pot()
	assert_eq([r["loot"], int(r["money"]), run.pot_payout_pending], [[], 0, false])

# --- Powerbank --------------------------------------------------------------------------

func test_a_powerbank_is_booked_before_the_energy() -> void:
	run.energy = run.energy_cap()
	var cap := run.energy_cap()
	run.pot.add_loot(PotPrize.energy_piece(Pack.RARITY_COMMON))
	run.pot.add_loot(PotPrize.powerbank_piece())
	run.pot_payout_pending = true
	var r := run.take_pot()
	assert_eq(run.energy_cap(), cap + GameRun.ENERGY_ROW)
	assert_eq(int(r["powerbanks"]), 1)
	var amount := mini(GameRun.ENERGY_ROW, int(PotPrize.ENERGY_AMOUNTS[Pack.RARITY_COMMON]))
	assert_eq(int(r["energy"]), amount, "die Energie paßt in die neue Reihe")

func test_a_powerbank_on_a_full_storage_pays_energy() -> void:
	run.storage_rows = GameRun.ENERGY_CAP_LIMIT / GameRun.ENERGY_ROW - GameRun.START_ENERGY_ROWS
	run.energy = 0
	run.pot.add_loot(PotPrize.powerbank_piece())
	run.pot_payout_pending = true
	var r := run.take_pot()
	assert_eq(run.energy_cap(), GameRun.ENERGY_CAP_LIMIT)
	assert_eq(int(r["powerbanks"]), 0)
	assert_eq(run.energy, int(PotPrize.ENERGY_AMOUNTS[Pack.RARITY_EPIC]))

func test_take_books_the_loot_once() -> void:
	var loot := _piece(Pack.RARITY_RARE)
	_open_take([loot])
	var r := run.take_pot()
	assert_false(run.pot_payout_pending)
	assert_true(run.pot.loot.is_empty(), "die Beute ist genommen")
	assert_same(r["loot"][0], loot)
	assert_true(run.owned_packs.has(loot["pack"]), "das gezeigte Stück ist das gebuchte")
	assert_true(run.take_pot().is_empty(), "nur einmal je Etappe")

func _legendary_charm() -> Charm:
	return Charm.all().filter(func(c: Charm) -> bool: return c.rarity == Charm.RARITY_LEGENDARY)[0] as Charm

func test_take_grants_charms_into_free_projectors_else_money() -> void:
	var charm := _legendary_charm()
	_open_take([{"kind": PotPrize.ITEM_CHARM, "tier": Pack.RARITY_LEGENDARY, "charm": charm}])
	var before := run.owned_charms.size()
	var r := run.take_pot()
	assert_eq(run.owned_charms.size(), before + 1, "der Charm steckt im Projektor")
	assert_eq((r["charms"] as Array), [charm.id])
	while not run.charms_full():
		run.owned_charms.append(Charm.all()[run.owned_charms.size()])
	_open_take([{"kind": PotPrize.ITEM_CHARM, "tier": Pack.RARITY_LEGENDARY, "charm": charm}])
	var money := run.money
	var full := run.take_pot()
	assert_true((full["charms"] as Array).is_empty())
	assert_eq(run.money - money, charm.price, "ohne Projektor zahlt der Ladenpreis")

func test_take_turns_chips_into_money_and_charges_the_storage() -> void:
	run.energy = run.energy_cap() - 1
	_open_take([PotPrize.money_piece(Pack.RARITY_RARE), PotPrize.energy_piece(Pack.RARITY_RARE), PotPrize.money_piece(Pack.RARITY_COMMON)])
	var money := run.money
	var r := run.take_pot()
	var paid := int(PotPrize.MONEY_AMOUNTS[Pack.RARITY_RARE]) + int(PotPrize.MONEY_AMOUNTS[Pack.RARITY_COMMON])
	assert_eq(run.money - money, paid)
	assert_eq(int(r["money"]), paid)
	assert_eq(int(r["energy"]), 1, "der Überlauf verfällt")
	assert_eq(run.energy, run.energy_cap())
	assert_true(run.pot.loot.is_empty())

func test_pot_modules_wait_in_the_pit_and_are_all_kept() -> void:
	var parts_in: Array[Dictionary] = []
	for i in 2:
		parts_in.append({"kind": PotPrize.ITEM_PART, "tier": 0, "part": ComboPart.pool(false)[i].instantiate()})
	_open_take(parts_in)
	var r := run.take_pot()
	var parts: Array = r["parts"]
	assert_eq(parts.size(), 2)
	assert_eq(run.pending_parts.size(), parts.size())
	for part: ComboPart in parts:
		assert_true(run.pending_parts.has(part), "der Beleg nennt die wartenden Instanzen")
		assert_true(part.from_pot)
		assert_false(part.from_pack, "kein Paket: kein Verfall, kein Wurf")
	assert_eq(run.module_keeps, 0)
	assert_false(run.discard_pending_part(0), "Topf-Module werden nie verworfen")
	assert_false(run.install_loses_displaced(0))
	assert_true(run.install_pending_part_at(0, 0, run.first_free_socket(0)))
	assert_eq(run.pending_parts.size(), parts.size() - 1, "ein Einbau läßt die übrigen liegen")
	assert_false((parts[0] as ComboPart).from_pot)

## Volles Brett mit EINEM Relais: das erste Topf-Relais findet seinen Zwilling, das zweite zahlt.
func test_a_pot_module_takes_its_twin_on_a_full_board_or_pays() -> void:
	for row in ComboRows.ROWS:
		var sockets: Array = []
		for slot in run.socket_count(row):
			sockets.append(ComboPart.amplifier_tube())
		run.combo_parts[row] = sockets
	run.combo_parts[2][1] = ComboPart.relay()
	_open_take([
		{"kind": PotPrize.ITEM_PART, "tier": 1, "part": ComboPart.relay()},
		{"kind": PotPrize.ITEM_PART, "tier": 1, "part": ComboPart.relay()}])
	var r := run.take_pot()
	assert_eq((r["parts"] as Array).size(), 1)
	assert_eq(int(r["money"]), ComboPart.relay().price)

func test_a_full_store_lets_stamps_wait() -> void:
	for i in GameRun.STORE_CAPACITY:
		run.grant_pack(Pack.number_pack(_rng(i)))
	_open_take([_piece()])
	var r := run.take_pot()
	assert_false(r.is_empty(), "ein volles Lager sperrt nichts")
	assert_eq(run.owned_packs.size(), GameRun.STORE_CAPACITY)
	assert_eq(run.store_waiting.size(), 1)

func test_a_cleared_stage_pays_its_income_once() -> void:
	var r := run.round_cleared_income()
	assert_eq([r["money"], r["base"], r["keep"]], [GameRun.STAGE_INCOME, GameRun.STAGE_INCOME, 0])
	assert_eq(run.money, GameRun.STAGE_INCOME)
	assert_true(run.round_cleared_income().is_empty(), "einmal je Etappe")
	assert_eq(run.money, GameRun.STAGE_INCOME)
	Drive.win(run)
	Drive.begin(run)
	assert_eq(run.stage_number, 2)
	assert_false(run.round_cleared_income().is_empty(), "die nächste Etappe zahlt wieder")

func test_an_untaken_pot_is_taken_before_the_next_stage() -> void:
	run.pot.add_loot(_piece())
	Drive.win(run, 1, _rng())
	assert_true(run.pot_payout_pending)
	Drive.begin(run)
	assert_false(run.pot_payout_pending)
	assert_true(run.pot.loot.is_empty(), "nichts verfällt")
	assert_false(run.owned_packs.is_empty())

func test_the_win_pays_nothing_by_itself() -> void:
	run.pot.add_loot(_piece())
	assert_true(run.take_pot().is_empty(), "nie während der Etappe")
	var won := Drive.win(run, 2, _rng())
	assert_eq(won, {"number": 1, "goal_stage": false, "target": 10, "level": 2, "quarter": 1, "run_level": 2, "run_goal": 50, "run_won": false, "levels": 2, "hands": 6, "energy": 6,
		"loot": run.pot.loot, "mended": []})
	assert_eq([run.money, run.pot_payout_pending], [0, true])
	assert_true(run.owned_packs.is_empty())

func test_the_pot_state() -> void:
	var item := _piece()
	run.pot.add_loot(item)
	assert_eq(run.pot_state(), {"loot": [item], "fumbles": 0, "next_fumble": {"n": 1, "items": 1}, "payout": false})

func test_a_projector_piece_adds_a_port_or_pays() -> void:
	var before := run.projectors
	var r := run._book_items([PotPrize.projector_piece()] as Array[Dictionary])
	assert_eq(int(r["projectors"]), 1)
	assert_eq(run.projectors, before + 1)
	run.projectors = GameRun.MAX_PROJECTORS
	r = run._book_items([PotPrize.projector_piece()] as Array[Dictionary])
	assert_eq(int(r["projectors"]), 0)
	assert_eq(int(r["money"]), int(PotPrize.MONEY_AMOUNTS[Pack.RARITY_EPIC]))

## Ein verkauftes Modul verschiebt die Zuordnung nicht: jedes gebuchte kennt sein Stück der Beute.
func test_booked_modules_name_the_piece_they_came_from() -> void:
	var run := GameRun.new_run()
	for row in ComboRows.ROWS:
		var sockets: Array = []
		for slot in run.socket_count(row):
			sockets.append(ComboPart.amplifier_tube())
		run.combo_parts[row] = sockets
	var there := ComboPart.relay()
	there.level = 2
	run.combo_parts[3][0] = there
	var goods: Array[Dictionary] = []
	for level in [1, 3, 2]:
		var part := ComboPart.relay()
		part.level = level
		goods.append({"kind": PotPrize.ITEM_PART, "tier": 1, "part": part})
	var r := run._book_items(goods)
	assert_eq((r["parts"] as Array).size(), 1, "nur der Zwilling findet Platz")
	assert_same(r["part_sources"][0], goods[2]["part"])
	assert_eq((r["parts"][0] as ComboPart).level, 2)
