extends GutTest
## Welle 5/6 der Stationen: ENTLADER und SEELENSCHMIEDE; die Münze ist der Preis.

var run: GameRun

func before_each() -> void:
	run = GameRun.new_run()
	run.owned_packs.clear()
	run.store_waiting.clear()
	run.pending_pack_choices.clear()
	run.active_side_bets.clear()
	run.money = 200
	run.energy = 10

func _card(charges := 1) -> Pack:
	var pack := Pack.number_pack()
	pack.stamp = BossStamp.make(BossStamp.PUNKT, [StampNet.value_cell(1)])
	pack.charges = charges
	pack.charges_max = charges
	return run.grant_pack(pack)

func _blind(pack: Pack) -> Dictionary:
	return {"uid": pack.pack_uid, "mode": GameRun.PRESS_BLIND}

func _open(station_id: String) -> void:
	run.station = station_id
	run.clear_station_options()

func _rng(seed_value := 5) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return rng

## Eine Seele der Seltenheit, für die es mindestens eine Alternative gibt.
func _soul_of(rarity: int) -> String:
	for essence in Essence.all():
		if int(essence.rarity) == rarity and not essence.unique and not essence.secret:
			return essence.id
	return ""

func _souled_die(index: int, rarity := 0) -> String:
	var id := _soul_of(rarity)
	run.owned_pool[index].essence_id = id
	return id

# --- Kosten (fest) ---------------------------------------------------------------------

func test_station_numbers_are_pinned() -> void:
	assert_eq(GameRun.STATION_CHARGE_CAP, 3)
	assert_eq(GameRun.STATION_SOUL_OPTIONS, 3)
	assert_eq(GameRun.PRESS_DOCK_SLOTS, 3)
	for station in Station.all():
		assert_true(station.cost_text.begins_with(Station.COIN_COST), station.id)
	assert_eq(GameRun.PRESS_READERS, 4)

# --- Entlader --------------------------------------------------------------------------

func test_entlader_slot_refusals() -> void:
	assert_eq(GameRun.discharge_refusal(_card()), "")
	assert_eq(GameRun.discharge_refusal(run.grant_pack(Pack.essence_card(Essence.ARGON))), "soul")
	assert_eq(GameRun.discharge_refusal(run.grant_pack(Pack.operator_pack(StampNet.OP_MIRROR))), "blind_forbidden")
	assert_eq(GameRun.discharge_refusal(run.grant_pack(Pack.catalyst(Pack.CATALYST_GROUND))), "blind_forbidden")

func test_entlader_preview_names_the_shots() -> void:
	_open(Station.DISCHARGER)
	var a := _card(2)
	var b := _card(1)
	var out := run.station_preview([a.pack_uid, b.pack_uid], {})
	assert_true(bool(out["ok"]), String(out["error"]))
	assert_eq(int(out["gain"]), run.discharge_shots(a) + run.discharge_shots(b))
	assert_true(run.station_book([a.pack_uid], {}, _rng()).is_empty(), "die Taste bucht nichts")

func test_entlader_press_burns_for_free_and_closes() -> void:
	_open(Station.DISCHARGER)
	var a := _card(2)
	var energy := run.energy
	var result := run.press_cards([_blind(a)], 0, _rng())
	assert_false(result.is_empty())
	assert_eq(run.energy, energy)
	assert_eq(run.station, "", "der Entlader ist verbraucht")
	assert_eq(run.pack_index_of(a.pack_uid), -1, "alle Ladungen entladen")
	assert_eq((result["steps"] as Array).size(), GameRun.blind_count(2))
	assert_false(run.press_allowed())

func test_no_station_no_discharge() -> void:
	_open(Station.CHARGER)
	assert_eq(run.press_plan_error([_blind(_card())], 0), "no_station")

# --- Seelenschmiede --------------------------------------------------------------------

func test_soulforge_refuses_soulless_and_missing_die() -> void:
	_open(Station.SOULFORGE)
	run.owned_pool[0].essence_id = ""
	assert_eq(String(run.station_preview([], {"die": 0})["error"]), "soulless")
	assert_eq(String(run.station_preview([], {"die": -1})["error"]), "die")
	assert_eq(String(run.station_preview([], {})["error"]), "die")

func test_soulforge_rolls_same_rarity_without_old_and_owned_uniques() -> void:
	_open(Station.SOULFORGE)
	var old := _souled_die(0, 0)
	var candidates := run.soulforge_candidates(0)
	assert_false(candidates.is_empty())
	var owned := run.owned_essence_ids()
	for id in candidates:
		assert_ne(id, old, "nie die alte")
		var essence := Essence.by_id(id)
		assert_eq(int(essence.rarity), 0, "gleiche Seltenheit")
		if essence.unique:
			assert_false(owned.has(id), "kein Unikat, das schon im Vorrat steckt")

func test_soulforge_rolls_free_and_once() -> void:
	_open(Station.SOULFORGE)
	_souled_die(3, 0)
	_souled_die(4, 0)
	var energy := run.energy
	var rolled := run.station_book([], {"die": 3}, _rng())
	assert_false(rolled.is_empty())
	assert_eq(run.energy, energy, "die Münze war der Preis")
	assert_eq(run.station, Station.SOULFORGE, "offen bis zur Wahl")
	assert_between((rolled["options"] as Array).size(), 1, GameRun.STATION_SOUL_OPTIONS)
	assert_eq(String(run.station_preview([], {"die": 4})["error"]) != "", true,
		"ein anderer Würfel nach dem Würfeln: verbraucht")

func test_soulforge_pick_replaces_the_soul_and_reports_pool_change() -> void:
	_open(Station.SOULFORGE)
	var old := _souled_die(2, 0)
	run.station_book([], {"die": 2}, _rng())
	var wanted := String(run.station_options[0]["essence"])
	var changes := [0]
	run.pool_changed.connect(func() -> void: changes[0] += 1)
	var energy := run.energy
	var picked := run.station_book([], {"die": 2, "option": 0}, _rng())
	assert_false(picked.is_empty())
	assert_eq(run.owned_pool[2].essence_id, wanted)
	assert_ne(run.owned_pool[2].essence_id, old)
	assert_eq(run.energy, energy, "die Wahl ist frei")
	assert_gt(changes[0], 0, "pool_changed")
	assert_eq((picked["soul"] as Dictionary)["new"], wanted)
	assert_true(run.station_options.is_empty())
	assert_eq(run.station, "", "die Wahl schließt die Station")

func test_soulforge_unpicked_options_wait_across_rounds() -> void:
	_open(Station.SOULFORGE)
	var old := _souled_die(1, 0)
	run.station_book([], {"die": 1}, _rng())
	assert_false(run.station_options.is_empty())
	run.apply_round_start_charms()
	assert_false(run.station_options.is_empty(), "sie warten")
	assert_eq(run.owned_pool[1].essence_id, old, "die Seele bleibt")

func test_soulforge_bad_pick_books_nothing() -> void:
	_open(Station.SOULFORGE)
	_souled_die(1, 0)
	run.station_book([], {"die": 1}, _rng())
	assert_true(run.station_book([], {"die": 1, "option": 9}, _rng()).is_empty())
