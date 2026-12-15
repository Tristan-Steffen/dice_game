extends GutTest
## Die LEITERBAHN: je Akt 5 × 3 Knoten, Wege ohne Kreuzung, jede Schaltung einmal.

func _rng(seed_value: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return rng

func _path_run() -> GameRun:
	return GameRun.new_run()

func test_the_map_has_five_rows_of_three() -> void:
	var run := _path_run()
	var nodes: Array = run.path_map["nodes"]
	assert_eq(nodes.size(), GameRun.PATH_ROWS)
	for row in nodes.size():
		var line: Array = nodes[row]
		assert_eq(line.size(), GameRun.PATH_LANES)
		if row == GameRun.STATION_ROW:
			continue
		for node: Dictionary in line:
			assert_true(Circuit.is_valid_id(String(node["circuit"])), "Schaltung %s" % node["circuit"])

func test_every_lane_draws_its_own_klass() -> void:
	for s in 20:
		var run := GameRun.new()
		run.path_enabled = true
		run.roll_path_map(_rng(s))
		var nodes: Array = run.path_map["nodes"]
		for row in nodes.size():
			if row == GameRun.STATION_ROW:
				continue
			for lane in GameRun.PATH_LANES:
				assert_eq(Circuit.by_id(String(nodes[row][lane]["circuit"])).klass, lane)

func test_straight_up_always_and_no_crossing() -> void:
	for s in 200:
		var run := GameRun.new()
		run.roll_path_map(_rng(s))
		var nodes: Array = run.path_map["nodes"]
		for row in GameRun.PATH_ROWS - 1:
			for lane in GameRun.PATH_LANES:
				var links: Array = nodes[row][lane]["links"]
				assert_true(links.has(lane), "geradeaus")
				for to: int in links:
					assert_true(absi(to - lane) <= 1, "nur zum Nachbarn")
			for lane in GameRun.PATH_LANES - 1:
				var crossing: bool = (nodes[row][lane]["links"] as Array).has(lane + 1) \
					and (nodes[row][lane + 1]["links"] as Array).has(lane)
				assert_false(crossing, "Seed %d Reihe %d kreuzt" % [s, row])
		for lane in GameRun.PATH_LANES:
			assert_true((nodes[GameRun.PATH_ROWS - 1][lane]["links"] as Array).is_empty(), "Reihe 5 führt zum Boss")

func test_diagonals_appear_at_all() -> void:
	var diagonals := 0
	for s in 30:
		var run := GameRun.new()
		run.roll_path_map(_rng(s))
		for line: Array in run.path_map["nodes"]:
			for node: Dictionary in line:
				diagonals += (node["links"] as Array).size() - (1 if not (node["links"] as Array).is_empty() else 0)
	assert_gt(diagonals, 0)

func test_every_node_is_reachable_from_below() -> void:
	for s in 50:
		var run := GameRun.new()
		run.roll_path_map(_rng(s))
		var nodes: Array = run.path_map["nodes"]
		var reached := {}
		for lane in GameRun.PATH_LANES:
			reached[Vector2i(0, lane)] = true
		for row in GameRun.PATH_ROWS - 1:
			for lane in GameRun.PATH_LANES:
				if reached.has(Vector2i(row, lane)):
					for to: int in nodes[row][lane]["links"]:
						reached[Vector2i(row + 1, to)] = true
		assert_eq(reached.size(), GameRun.PATH_ROWS * GameRun.PATH_LANES, "Seed %d" % s)

func test_no_circuit_twice_on_one_map() -> void:
	for s in 50:
		var run := GameRun.new()
		run.roll_path_map(_rng(s))
		var seen := {}
		for line: Array in run.path_map["nodes"]:
			for node: Dictionary in line:
				var id := String(node["circuit"])
				if id == "":
					continue
				assert_false(seen.has(id), "Seed %d: %s doppelt" % [s, id])
				seen[id] = true

func test_soldered_circuits_never_lie_out() -> void:
	var run := GameRun.new()
	run.permanent_circuits = [Circuit.SECOND_PRESS, Circuit.ASH_PAYS, Circuit.BLOCK_TWICE, ""] as Array[String]
	for s in 50:
		run.roll_path_map(_rng(s))
		for line: Array in run.path_map["nodes"]:
			for node: Dictionary in line:
				if String(node["circuit"]) != "":
					assert_false(run.permanent_circuits.has(String(node["circuit"])))

func test_the_malus_strength_spreads_within_its_lane() -> void:
	var counts := [[0, 0, 0], [0, 0, 0], [0, 0, 0]]
	var repeats := 0
	for s in 200:
		var run := GameRun.new()
		run.roll_path_map(_rng(s))
		var seen := {}
		for line: Array in run.path_map["nodes"]:
			for lane in GameRun.PATH_LANES:
				var malus := String(line[lane]["malus"])
				var level := GameRun.malus_level_of(malus)
				assert_between(level, 1, 3)
				counts[lane][level - 1] += 1
				repeats += 1 if seen.has(malus) else 0
				seen[malus] = true
	assert_eq(repeats, 0, "kein Malus zweimal auf einer Karte")
	# 1000 Knoten je Bahn: jede Stufe nah an ihrem Gewicht (leergezogene geben ab), ausgeschlossene nie.
	for lane in GameRun.PATH_LANES:
		assert_eq((GameRun.PATH_MALUS_WEIGHTS[lane] as Array).reduce(func(a: int, b: int) -> int: return a + b), 100)
		for i in 3:
			var weight: int = GameRun.PATH_MALUS_WEIGHTS[lane][i]
			if weight == 0:
				assert_eq(counts[lane][i], 0, "Bahn %d nie Stufe %d" % [lane, i + 1])
			else:
				assert_almost_eq(counts[lane][i] / 10.0, float(weight), 8.0, "Bahn %d Stufe %d" % [lane, i + 1])

func test_view_state_names_the_strength_of_the_malus_itself() -> void:
	var run := _path_run()
	run.path_map["nodes"][1][2]["malus"] = DealClause.ids_for(DealClause.Tier.TWO)[0]
	run.path_map["nodes"][1][0]["malus"] = ""
	var rows: Array = run.path_view_state()["rows"]
	assert_eq(int(rows[1][2]["malus_level"]), 2)
	assert_eq(int(rows[1][2]["tier"]), int(DealClause.Tier.THREE), "der Vertrag bleibt der der Bahn")
	assert_eq(int(rows[1][0]["malus_level"]), 0)

func test_start_reaches_all_three_and_then_follows_links() -> void:
	var run := _path_run()
	assert_true(run.path_pending())
	assert_eq(run.path_reachable(), [0, 1, 2] as Array[int])
	assert_true(run.take_path(1))
	assert_eq(run.path_at, Vector2i(0, 1))
	assert_false(run.path_pending(), "die Runde hat ihren Knoten")
	var links: Array = run.path_map["nodes"][0][1]["links"]
	assert_eq(run.path_reachable(), links)

func test_view_state_marks_taken_reachable_locked_ahead() -> void:
	var run := _path_run()
	run.path_map["nodes"][0][0]["links"] = [0] as Array[int]
	assert_true(run.take_path(0))
	run.advance_round()
	var state := run.path_view_state()
	var rows: Array = state["rows"]
	assert_eq(String(rows[0][0]["state"]), GameRun.PATH_TAKEN)
	assert_eq(String(rows[0][1]["state"]), GameRun.PATH_LOCKED)
	assert_eq(String(rows[1][0]["state"]), GameRun.PATH_REACHABLE)
	assert_eq(String(rows[1][2]["state"]), GameRun.PATH_LOCKED)
	assert_eq(int(state["row"]), 1)
	var node: Dictionary = rows[1][0]
	assert_false((node["circuit"] as Dictionary).is_empty())
	assert_eq((node["malus"] as Array).size(), 1)
	assert_gt(int(node["blind_after"]), 0)

func test_a_new_akt_rolls_a_new_map() -> void:
	var run := _path_run()
	var first: Dictionary = run.path_map
	for r in 5:
		assert_true(run.take_path(run.path_reachable()[0]))
		run.advance_round()
	assert_true(run.is_boss_round())
	assert_false(run.path_pending(), "die Boss-Runde hat keinen Knoten")
	assert_eq(run.route_offers.size(), GameRun.ROUTE_OFFER_COUNT, "Boss-Konditionen wie immer")
	run.advance_round()
	assert_ne(run.path_map, first)
	assert_eq(int(run.path_map["akt"]), 1)
	assert_eq(run.path_at, Vector2i(-1, -1))
	assert_true(run.path_pending())

func _combo_count(run: GameRun) -> Dictionary:
	var keys := {}
	var count := 0
	for line: Array in run.path_map["nodes"]:
		for node: Dictionary in line:
			var id := String(node["circuit"])
			if Circuit.is_combo(id):
				count += 1
				var key := Circuit.param_of(id)
				keys[key] = int(keys.get(key, 0)) + 1
	return {"count": count, "keys": keys}

func test_at_most_five_combos_and_one_per_combination() -> void:
	var seen_any := false
	for s in 200:
		var run := GameRun.new()
		run.roll_path_map(_rng(s))
		var tally := _combo_count(run)
		assert_lte(int(tally["count"]), Circuit.MAX_COMBOS_PER_MAP, "Seed %d" % s)
		seen_any = seen_any or int(tally["count"]) > 0
		for key: String in tally["keys"]:
			assert_eq(int(tally["keys"][key]), 1, "Seed %d: %s zweimal" % [s, key])
	assert_true(seen_any, "Kombinationen liegen überhaupt aus")

func test_combo_limit_holds_with_soldered_fixed_circuits() -> void:
	var run := GameRun.new()
	run.permanent_circuits = [Circuit.SECOND_PRESS, Circuit.ASH_PAYS, Circuit.OVERSHOOT, Circuit.OVERLOAD] as Array[String]
	for s in 100:
		run.roll_path_map(_rng(s))
		assert_lte(int(_combo_count(run)["count"]), Circuit.MAX_COMBOS_PER_MAP, "Seed %d" % s)
		var nodes: Array = run.path_map["nodes"]
		for row in nodes.size():
			if row == GameRun.STATION_ROW:
				continue
			for node: Dictionary in nodes[row]:
				assert_ne(String(node["circuit"]), "", "Seed %d: leerer Knoten" % s)

func test_the_fixed_pot_fills_ten_nodes() -> void:
	var fixed := 0
	for k in Circuit.KLASSES:
		fixed += Circuit.fixed_ids_for_klass(k).size()
	# 10 feste Knoten je Karte, auch wenn vier feste schon gelötet sind.
	assert_gte(fixed, GameRun.PATH_ROWS * GameRun.PATH_LANES - Circuit.MAX_COMBOS_PER_MAP + 4)

# --- Die STATIONEN in Reihe 4 (Plan docs/plan_stationen.md) ------------------------------

func test_row_four_carries_stations_and_no_circuit() -> void:
	for s in 40:
		var run := GameRun.new()
		run.roll_path_map(_rng(s))
		var seen := {}
		for lane in GameRun.PATH_LANES:
			var node: Dictionary = run.path_map["nodes"][GameRun.STATION_ROW][lane]
			assert_eq(String(node["circuit"]), "", "Seed %d: keine Schaltung" % s)
			var id := String(node["station"])
			assert_true(Station.is_valid_id(id), "Seed %d: Station %s" % [s, id])
			assert_false(seen.has(id), "Seed %d: %s doppelt" % [s, id])
			seen[id] = true
			assert_ne(String(node["malus"]), "", "Malus der Bahn")
		assert_eq(run.station_offers.size(), GameRun.PATH_LANES)

func test_other_rows_carry_no_station() -> void:
	var run := _path_run()
	var nodes: Array = run.path_map["nodes"]
	for row in nodes.size():
		if row == GameRun.STATION_ROW:
			continue
		for node: Dictionary in nodes[row]:
			assert_eq(String(node.get("station", "")), "")

func test_row_four_leads_only_straight_up() -> void:
	for s in 100:
		var run := GameRun.new()
		run.roll_path_map(_rng(s))
		for lane in GameRun.PATH_LANES:
			assert_eq(run.path_map["nodes"][GameRun.STATION_ROW][lane]["links"], [lane] as Array[int],
				"Seed %d" % s)

func test_the_standing_station_is_always_offered() -> void:
	for s in 40:
		var run := GameRun.new()
		run.station = Station.COPIER
		run.roll_path_map(_rng(s))
		assert_true(run.station_offers.has(Station.COPIER), "Seed %d" % s)

func test_lanes_are_shuffled_per_akt() -> void:
	var lanes := {}
	for s in 40:
		var run := GameRun.new()
		run.station = Station.COPIER
		run.roll_path_map(_rng(s))
		lanes[run.station_offers.find(Station.COPIER)] = true
	assert_gt(lanes.size(), 1, "die stehende Station wandert über die Bahnen")

func _walk_to_station_row(run: GameRun, lane: int) -> void:
	for row in GameRun.STATION_ROW:
		for l in GameRun.PATH_LANES:
			run.path_map["nodes"][row][l]["links"] = [lane] as Array[int]
	for row in GameRun.STATION_ROW:
		assert_true(run.take_path(lane))
		run.advance_round()

func test_take_path_sets_the_station() -> void:
	var run := _path_run()
	var changes := []
	run.station_changed.connect(func() -> void: changes.append(run.station))
	_walk_to_station_row(run, 1)
	assert_eq(run.station, "", "vor Reihe 4 keine Station")
	var offered := String(run.path_map["nodes"][GameRun.STATION_ROW][1]["station"])
	assert_true(run.take_path(1))
	assert_eq(run.station, offered)
	assert_eq(changes, [offered])
	assert_eq(run.akt_circuits[GameRun.STATION_ROW], "", "keine Schaltung gelegt")

func test_the_station_survives_the_boss_round_and_the_akt_change() -> void:
	var run := _path_run()
	_walk_to_station_row(run, 0)
	assert_true(run.take_path(0))
	var station := run.station
	run.advance_round()
	assert_true(run.take_path(run.path_reachable()[0]))
	run.advance_round()
	assert_true(run.is_boss_round())
	assert_eq(run.station, station)
	run.advance_round()
	assert_eq(int(run.path_map["akt"]), 1)
	assert_eq(run.station, station, "bis zur nächsten Unterschrift in Reihe 4")
	assert_true(run.station_offers.has(station))

func test_view_state_names_the_station() -> void:
	var run := _path_run()
	var rows: Array = run.path_view_state()["rows"]
	var node: Dictionary = rows[GameRun.STATION_ROW][0]
	assert_false((node["station"] as Dictionary).is_empty())
	assert_true((node["circuit"] as Dictionary).is_empty())
	assert_true((rows[0][0]["station"] as Dictionary).is_empty())

func test_station_used_resets_at_round_start() -> void:
	var run := _path_run()
	run.station_used_this_round = true
	run.apply_round_start_charms()
	assert_false(run.station_used_this_round)

func test_overload_lies_out_only_with_the_entlader_in_the_act() -> void:
	var run := GameRun.new()
	assert_eq(Circuit.needed_station(Circuit.OVERLOAD), Station.DISCHARGER)
	for s in 60:
		run.station = ""
		run.roll_path_map(_rng(s))
		var ready := run.station == Station.DISCHARGER or run.station_offers.has(Station.DISCHARGER)
		var found := false
		for line: Array in run.path_map["nodes"]:
			for node: Dictionary in line:
				found = found or String(node["circuit"]) == Circuit.OVERLOAD
		if not ready:
			assert_false(found, "Seed %d: Überspannung ohne Entlader" % s)
	run.station = Station.DISCHARGER
	assert_true(run.circuit_station_ready(Circuit.OVERLOAD))
	run.station = Station.CHARGER
	run.station_offers = [Station.CHARGER, Station.MILL, Station.COPIER] as Array[String]
	assert_false(run.circuit_station_ready(Circuit.OVERLOAD))

# --- Vorher und nachher (path_calc) ------------------------------------------------------

func test_calc_names_what_signing_really_does() -> void:
	var run := _path_run()
	run.money = 25
	run.energy = 5
	var nodes: Array = run.path_map["nodes"]
	nodes[0][0]["circuit"] = Circuit.family_id(Circuit.COMBO_MULT, "three_pairs")
	nodes[0][0]["malus"] = DealClause.FUSE_FAILURE
	nodes[0][1]["malus"] = DealClause.QUOTA_SURCHARGE_II
	nodes[0][2]["malus"] = DealClause.SEIZURE
	var calc := run.path_calc(0, 0)
	assert_eq(calc["combo"], [32, 5, 32, 9])
	assert_eq(run.path_calc(0, 1)["blind"], [run.effective_goal(), run.blind_after_path(0, 1)])
	assert_eq(run.path_calc(0, 2)["money"], [25, 13])
	var before := run.cumulative_threshold(2)
	assert_true(run.take_path(0))
	assert_eq(calc["stage"], [before, run.cumulative_threshold(2)], "die Vorschau rechnet wie die Runde")
	assert_eq(run.combo_bonus_of("three_pairs"), Vector2i(0, 4))
	assert_true(run.path_calc(0, 0).is_empty(), "unterschrieben gibt es kein Vorher mehr")

func test_calc_of_seizure_and_discharge_matches_the_booking() -> void:
	for id: String in [DealClause.SEIZURE, DealClause.DISCHARGE]:
		var run := _path_run()
		run.money = 25
		run.energy = 1
		run.path_map["nodes"][0][0]["malus"] = id
		var calc := run.path_calc(0, 0)
		assert_true(run.take_path(0))
		if id == DealClause.SEIZURE:
			assert_eq(run.money, int(calc["money"][1]))
		else:
			assert_eq(run.energy, int(calc["energy"][1]))

func test_calc_keeps_a_malus_ahead_to_itself() -> void:
	var run := _path_run()
	run.path_map["nodes"][2][1]["malus"] = DealClause.USURY_CLAUSE
	assert_false(run.path_calc(2, 1).has("blind"))
