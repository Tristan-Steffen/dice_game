extends GutTest
## Stations-Münzen: eine Münze öffnet die Bucht für EINE Benutzung, drei Stationen mit Ziel.

var run: GameRun

func before_each() -> void:
	run = GameRun.new_run()
	run.owned_packs.clear()
	run.store_waiting.clear()

func _rng(seed_value := 4) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return rng

func _stamp(charges := 1) -> Pack:
	var pack := Pack.number_pack()
	pack.stamp = BossStamp.make(BossStamp.PUNKT, [StampNet.value_cell(2)])
	pack.charges = charges
	pack.charges_max = charges
	return run.grant_pack(pack)

func test_no_coin_no_offer() -> void:
	_stamp()
	assert_true(run.insert_station_coin(_rng()).is_empty())

func test_a_coin_lays_out_three_offerable_stations() -> void:
	for i in 4:
		_stamp()
	run.station_coins = 1
	var offers := run.insert_station_coin(_rng())
	assert_eq(offers.size(), GameRun.STATION_OFFER_COUNT)
	assert_eq(run.station_coins, 0)
	for id in offers:
		assert_true(run.station_offerable(id), id)
	assert_true(run.insert_station_coin(_rng()).is_empty(), "eine Wahl ist offen")

func test_choosing_opens_the_station_until_it_is_used() -> void:
	_stamp()
	_stamp()
	run.station_coins = 2
	var offers := run.insert_station_coin(_rng())
	assert_false(run.choose_station("nope"))
	var chosen := offers[0]
	assert_true(run.choose_station(chosen))
	assert_eq(run.station, chosen)
	assert_true(run.station_offers.is_empty())
	run.apply_round_start_charms()
	run.advance_round()
	assert_eq(run.station, chosen, "sie wartet über Runden")
	assert_true(run.insert_station_coin(_rng()).is_empty(), "keine zweite, solange eine wartet")
	assert_eq(run.station_coins, 1)

func test_an_empty_store_offers_no_stamp_station() -> void:
	assert_false(run.station_offerable(Station.CHARGER))
	assert_false(run.station_offerable(Station.MILL))
	_stamp(3)
	assert_false(run.station_offerable(Station.CHARGER), "voll geladen")
	assert_true(run.station_offerable(Station.MILL))
