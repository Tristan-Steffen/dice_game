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
	for line: Array in nodes:
		assert_eq(line.size(), GameRun.PATH_LANES)
		for node: Dictionary in line:
			assert_true(Circuit.is_valid_id(String(node["circuit"])), "Schaltung %s" % node["circuit"])

func test_every_lane_draws_its_own_klass() -> void:
	for s in 20:
		var run := GameRun.new()
		run.path_enabled = true
		run.roll_path_map(_rng(s))
		for line: Array in run.path_map["nodes"]:
			for lane in GameRun.PATH_LANES:
				assert_eq(Circuit.by_id(String(line[lane]["circuit"])).klass, lane)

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
				assert_false(seen.has(id), "Seed %d: %s doppelt" % [s, id])
				seen[id] = true

func test_soldered_circuits_never_lie_out() -> void:
	var run := GameRun.new()
	run.permanent_circuits = [Circuit.SECOND_PRESS, Circuit.ASH_PAYS, Circuit.BLOCK_TWICE, ""] as Array[String]
	for s in 50:
		run.roll_path_map(_rng(s))
		for line: Array in run.path_map["nodes"]:
			for node: Dictionary in line:
				assert_false(run.permanent_circuits.has(String(node["circuit"])))

func test_every_node_carries_a_malus_of_its_tier() -> void:
	var run := _path_run()
	for line: Array in run.path_map["nodes"]:
		for lane in GameRun.PATH_LANES:
			var malus := String(line[lane]["malus"])
			assert_ne(malus, "")
			assert_eq(DealClause.find(malus).tier, GameRun.OFFER_TIERS[lane])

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
		for line: Array in run.path_map["nodes"]:
			for node: Dictionary in line:
				assert_ne(String(node["circuit"]), "", "Seed %d: leerer Knoten" % s)

func test_the_fixed_pot_fills_ten_nodes() -> void:
	var fixed := 0
	for k in Circuit.KLASSES:
		fixed += Circuit.fixed_ids_for_klass(k).size()
	# 10 feste Knoten je Karte, auch wenn vier feste schon gelötet sind.
	assert_gte(fixed, GameRun.PATH_ROWS * GameRun.PATH_LANES - Circuit.MAX_COMBOS_PER_MAP + 4)
