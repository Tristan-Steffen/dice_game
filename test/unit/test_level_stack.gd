extends GutTest
## Die Level als Blöcke: ihr Platz im Fach, das Verschmelzen und der Umzug in den Schacht.

const NEEDS: Array[int] = [3, 7, 10, 13, 17, 20, 21, 29, 34, 60]

func _sum(pieces: Array[Dictionary]) -> int:
	return pieces.reduce(func(sum: int, piece: Dictionary) -> int: return sum + int(piece["value"]), 0)

func _key(piece: Dictionary) -> String:
	return "%d@%s" % [piece["value"], piece["seat"]]

func _keys(pieces: Array[Dictionary]) -> Array:
	var out := pieces.map(_key)
	out.sort()
	return out

func test_the_blocks_add_up_and_never_share_a_seat() -> void:
	for need in NEEDS:
		for n in 420:
			var pieces := LevelStack.rest(n, need)
			var seats := {}
			for piece in pieces:
				seats[piece["seat"]] = true
			if _sum(pieces) != n or seats.size() != pieces.size():
				fail_test("Pflicht %d, %d Level: %s" % [need, n, _keys(pieces)])
				return
	pass_test("alle Stände stimmen")

func test_nothing_floats() -> void:
	for need in NEEDS:
		for n in 420:
			var seats := {}
			for piece in LevelStack.rest(n, need):
				seats[piece["seat"]] = true
			for seat: Vector3i in seats:
				if seat.y < 0 or seat.y >= LevelStack.SEATS or (seat.z > 0 and not seats.has(seat - Vector3i(0, 0, 1))):
					fail_test("Pflicht %d, %d Level: %s schwebt" % [need, n, seat])
					return
	pass_test("jeder Block liegt auf")

func test_the_duty_fills_exactly_its_seats() -> void:
	for need in NEEDS:
		var filled := {}
		for piece in LevelStack.rest(need, need):
			filled[piece["seat"]] = true
		var wanted := {}
		for row in 2:
			for i in LevelStack.demanded(row, need):
				wanted[Vector3i(row, i, 0)] = true
		assert_eq(filled.size(), wanted.size(), "Pflicht %d" % need)
		assert_true(filled.has_all(wanted.keys()), "Pflicht %d" % need)

## Was wächst, endet genau dort, wo es in Ruhe läge.
func test_growing_ends_at_rest() -> void:
	for need in NEEDS:
		for step: Array in [[0, 1], [0, 18], [9, 10], [need - 1, need + 1], [4, 37], [17, 95], [0, 119], [40, 300]]:
			var left: Array[Dictionary] = []
			left.assign(LevelStack.grow(step[0], step[1], need).filter(func(piece: Dictionary) -> bool: return is_inf(piece["dies"])))
			if _keys(left) != _keys(LevelStack.rest(step[1], need)):
				fail_test("Pflicht %d, %s: %s statt %s" % [need, step, _keys(left), _keys(LevelStack.rest(step[1], need))])
				return
			assert_lte(LevelStack.grow_time(LevelStack.grow(step[0], step[1], need)), 3.0)
	pass_test("jeder Weg endet richtig")

func test_ten_loose_blocks_become_one() -> void:
	assert_eq(_keys(LevelStack.rest(20, 10)).filter(func(key: String) -> bool: return key.begins_with("10@")).size(), 1)
	assert_eq(LevelStack.rest(60, 10).back()["value"], LevelStack.FIFTY)

func test_every_level_lands_once_and_in_order() -> void:
	for row: Array in [[0, 18, 10], [49, 38, 10], [50, 1, 10], [87, 43, 20], [30, 33, 29], [120, 610, 10]]:
		var move := LevelStack.move(row[0], row[1], row[2])
		var stones: Array = move["stones"]
		assert_eq(stones.size(), row[1])
		var last := 0.0
		for k in stones.size():
			if int(stones[k]["mark"]) != int(row[0]) + k + 1 or float(stones[k]["land"]) < last - 0.21:
				fail_test("%s, Stein %d" % [row, k])
				return
			last = maxf(last, stones[k]["land"])
		assert_eq((move["sinks"] as Array).size(), LevelStack.storeys_full(int(row[0]) + int(row[1])) - LevelStack.storeys_full(row[0]))
		assert_between(float(move["end"]), last, 8.0, "%s" % [row])

## Kein Block landet, während sein Stockwerk noch sinkt.
func test_a_storey_sinks_before_the_next_block() -> void:
	var move := LevelStack.move(49, 38, 10)
	var sink: Array = move["sinks"][0]
	assert_lte(float(move["stones"][0]["land"]), float(sink[0]))
	assert_gte(float(move["stones"][1]["land"]), float(sink[1]) - 0.001)

func test_no_or_absurdly_many_levels_do_not_travel() -> void:
	for levels: int in [0, LevelStack.SHOWN_MOVE + 1]:
		assert_eq(LevelStack.move_time(12, levels, 10), 0.0)

func test_fifty_places_fill_a_storey() -> void:
	assert_eq(LevelStack.places().size(), LevelStack.STOREY)
	assert_eq([0, 1, 50, 51, 100, 101].map(LevelStack.storeys_full), [0, 0, 0, 1, 1, 2], "ein volles bleibt oben, bis das nächste Level kommt")

func test_the_shaft_never_runs_out_of_depth() -> void:
	for sunk: float in [0.0, 0.5, 1.0, 3.0, 9.0, 10.5, 40.0, 200.0]:
		var deep := LevelStack.depths(sunk, 19.0, 3.2)
		assert_eq(deep.size(), ceili(sunk) + 1)
		assert_eq(deep[deep.size() - 1], 0.0, "das offene liegt oben")
		for j in deep.size() - 1:
			if deep[j] <= deep[j + 1]:
				fail_test("%s: Stockwerk %d liegt nicht tiefer" % [sunk, j])
				return
		if sunk <= 40.0:
			assert_lte(deep[0], 26.0)
