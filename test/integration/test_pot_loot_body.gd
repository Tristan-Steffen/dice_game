extends GutTest
## Die Beute auf dem Grubenboden: Lage, Fall aus dem Einlauf, Meldung der Landung, Abfluß beim Fumble,
## Steigen aufs Glas in Gruppen, Module übernimmt der Aufrufer. before_each taktet ohne Physik, den echten
## Fall prüfen eigene Tests.

const HALF := Vector2(5.9, 12.58)

var loot: PotLootBody
var items: Array

func before_each() -> void:
	loot = PotLootBody.new()
	loot.physical = false
	add_child_autofree(loot)
	items = [
		{"kind": PotPrize.ITEM_STAMP, "tier": 0, "pack": Pack.number_pack()},
		{"kind": PotPrize.ITEM_PART, "tier": 1, "part": ComboPart.pool(false)[0].instantiate()},
		{"kind": PotPrize.ITEM_SOUL, "tier": 2, "pack": Pack.essence_card(Essence.tradeable()[0].id)},
	]

func _state(in_basin: Array, shelf := [], plan := []) -> Dictionary:
	return {"loot": in_basin, "shelf": shelf, "plan": plan if not plan.is_empty() else shelf,
		"half": HALF, "inlet": Vector3(5.9, PotFloorBody.INLET_Y, 0.0)}

func _run(seconds: float) -> void:
	for i in ceili(seconds / 0.05) + 2:
		loot.tick(0.05)

func _node(place: String, i := 0) -> Node3D:
	return loot.pieces_in(place)[i][0]

func _many(cards: int) -> Array:
	var out := []
	for i in cards:
		out.append({"kind": PotPrize.ITEM_STAMP, "tier": i % Pack.RARITIES.size(), "pack": Pack.number_pack(null, i % Pack.RARITIES.size())})
	return out

func _assert_in_basin(node: Node3D, what: String) -> void:
	assert_gt(node.position.y, PotFloorBody.FLOOR_Y - 0.3, "%s: über dem Boden" % what)
	assert_lt(node.position.y, -0.2, "%s: unter dem Glas" % what)
	assert_true(PotFloorBody.on_floor(Vector2(node.position.x, node.position.z), HALF), "%s: in der Mulde" % what)

func test_the_computed_heap_stacks_without_overlap_on_the_floor() -> void:
	var sizes: Array[Vector3] = []
	var seeds: Array[int] = []
	for i in 24:
		sizes.append(Vector3(4.4, 0.22, 1.7))
		seeds.append(i * 37 + 5)
	var lay := PotLootBody.heap_layout(sizes, seeds, HALF)
	assert_eq(lay, PotLootBody.heap_layout(sizes, seeds, HALF), "rein")
	var top := -99.0
	for i in lay.size():
		var at := lay[i].origin
		var yaw := lay[i].basis.get_euler().y
		assert_lt(PotLootBody.sticks_out(Vector2(at.x, at.z), yaw, sizes[i], HALF), 0.3, "%d liegt in der Mulde" % i)
		assert_gte(at.y, PotFloorBody.FLOOR_Y)
		top = maxf(top, at.y)
		for j in i:
			if Vector2(at.x, at.z).distance_to(Vector2(lay[j].origin.x, lay[j].origin.z)) < 1.6:
				assert_gte(absf(at.y - lay[j].origin.y), 0.219, "%d und %d liegen aufeinander" % [i, j])
	assert_gt(top, PotFloorBody.FLOOR_Y + 0.2, "sie stapeln sich")
	assert_lt(top, PotFloorBody.FLOOR_Y + 1.6, "weit unter dem Glas")

func test_money_falls_as_loose_chips_and_energy_as_violet_cells() -> void:
	var money := PotPrize.money_piece(Pack.RARITY_LEGENDARY)
	var energy := PotPrize.energy_piece(Pack.RARITY_EPIC)
	assert_ne(PotLootBody.key_of(PotPrize.money_piece(0)), PotLootBody.key_of(PotPrize.money_piece(0)), "gleiche Chips sind zwei Stücke")
	loot.seat(_state([money, energy]), true)
	var heap := loot.pieces_in("heap")
	assert_eq(heap[0].size(), ChipStackView.split_greedy(int(money["amount"])).size(), "je Chip ein Körper")
	assert_eq(heap[1].size(), int(energy["amount"]), "je Energie ein Elko")
	for piece: Array in heap:
		for node: Node3D in piece:
			_assert_in_basin(node, node.name)
	var cell := (heap[1][0] as Node3D).get_child(0) as MeshInstance3D
	var tint := (cell.material_override as StandardMaterial3D).albedo_color
	assert_gt(tint.b, tint.g * 1.5, "violett")
	assert_gt(tint.r, tint.g, "violett")

func test_each_rarity_of_money_falls_in_its_own_chips() -> void:
	var chips := Pack.RARITIES.map(func(tier: int) -> Array:
		return PotLootBody.parts_of(PotPrize.money_piece(tier)).map(func(part: Dictionary) -> int: return part["chip"]))
	assert_eq(chips, [[1, 1, 1], [5, 5], [25], [25, 5, 5, 5, 5], [100]])

func test_every_kind_stands_inside_its_foot_on_the_glass() -> void:
	var goods := [] + items
	goods.append(PotPrize.powerbank_piece())
	goods.append({"kind": PotPrize.ITEM_PROJECTOR, "tier": 3, "serial": 1})
	for tier in Pack.RARITIES:
		goods.append(PotPrize.money_piece(tier))
		goods.append(PotPrize.energy_piece(tier))
	for item: Dictionary in goods:
		var foot := PotLootBody.foot_of(item)
		var slots := PotLootBody.slots_of(PotLootBody.kind_of(item), PotLootBody.parts_of(item).size())
		assert_eq(slots.size(), PotLootBody.parts_of(item).size())
		var alone := PotLootBody.shelf_layout([foot] as Array[Vector2])
		assert_gte(float(alone[0]["width"]), maxf(foot.y, PotLootBody.SHELF_PITCH), "sein Name hat Platz")
		assert_ne(PotPrize.item_name(item), "")
		var node: Node3D = PotLootBody.make_piece(PotLootBody.parts_of(item)[0])
		add_child_autofree(node)
		var box := PotLootBody.item_bounds(node)
		assert_almost_eq(box.position.y, 0.0, 0.02, "liegt auf")
		assert_lte(box.size.x, foot.x + 0.2)
		assert_lte(box.size.z, foot.y + 0.2)

func test_gather_makes_one_pile_of_all_money_and_puts_modules_last() -> void:
	var a := PotPrize.money_piece(1)
	var b := PotPrize.money_piece(2)
	var e := PotPrize.energy_piece(1)
	var out := PotLootBody.gather([items[1], a, items[0], e, b])
	assert_eq(out.size(), 4)
	assert_eq(out[0], items[0])
	assert_eq(int(out[1]["amount"]), int(a["amount"]) + int(b["amount"]))
	assert_eq(int(out[1]["tier"]), 2, "die höchste Seltenheit")
	assert_eq(out[2], e, "ein einzelnes bleibt es selbst")
	assert_eq(out[3], items[1], "Module bleiben in der Grube, also zuletzt")
	assert_eq(PotLootBody.parts_of(out[1]).size(), PotLootBody.parts_of(a).size() + PotLootBody.parts_of(b).size())

func test_gathered_money_rises_with_the_same_bodies() -> void:
	var a := PotPrize.money_piece(2)
	var b := PotPrize.money_piece(3)
	loot.seat(_state([a, b]), true)
	var before := {}
	for piece: Array in loot.pieces_in("heap"):
		for node: Node3D in piece:
			before[node] = true
	var sum := PotLootBody.gather([a, b])
	loot.seat(_state([], sum))
	assert_eq(loot.pieces_in("shelf").size(), 1)
	assert_eq(loot.pieces_in("shelf")[0].size(), before.size())
	for node: Node3D in loot.pieces_in("shelf")[0]:
		assert_true(before.has(node), "dieselben Chips")
	_run(PotLootBody.RISE_TIME)
	assert_false(loot.animating())
	for node: Node3D in loot.pieces_in("shelf")[0]:
		assert_gte(node.position.y, 0.0, "auf dem Glas")
	loot.seat(_state([]))
	_run(PotLootBody.TAKE_TIME)
	assert_eq(loot.piece_count(), 0)

func test_a_new_piece_arrives_as_a_blank_and_reveals_itself_on_the_floor() -> void:
	var seen: Array = []
	loot.revealed.connect(func(item: Dictionary, at: Vector3) -> void: seen.append([item, at]))
	loot.seat(_state([]), true)
	loot.seat(_state([items[0]]))
	assert_true(loot.animating())
	var piece := _node("heap")
	assert_false(piece.visible, "das Stück selbst bleibt verborgen")
	assert_eq(_blanks(), [], "erst das Licht im Einlauf")
	loot.tick(PotLootBody.GLOW_TIME + PotLootBody.FLIGHT_TIME * 0.1)
	assert_eq(_blanks().size(), 1)
	assert_gt(_blanks()[0].position.x, 3.0, "es kommt aus dem Einlauf")
	loot.tick(PotLootBody.FLIGHT_TIME)
	assert_eq(seen, [], "liegt es, ist noch nichts verraten")
	assert_false(piece.visible)
	_run(PotLootBody.climb_time(0) + 0.5)
	assert_false(loot.animating())
	assert_true(piece.visible)
	assert_eq(_blanks(), [])
	_assert_in_basin(piece, "gelandet")
	assert_eq(seen.size(), 1, "gemeldet wird genau einmal")
	assert_eq(seen[0][0], items[0])
	loot.seat(_state([items[0]]))
	loot.settle_hard()
	assert_eq(seen.size(), 1)

func _blanks() -> Array[Node3D]:
	var out: Array[Node3D] = []
	for child in loot.get_children():
		if String(child.name).contains("Rohling") and not child.is_queued_for_deletion() and (child as Node3D).visible:
			out.append(child)
	return out

func test_every_piece_climbs_to_its_own_tier_and_no_further() -> void:
	var goods := _many(Pack.RARITIES.size())
	var steps := {}
	var when := {}
	var clock := [0.0]
	loot.climbed.connect(func(item: Dictionary, tier: int, _at: Vector3) -> void:
		steps[item["tier"]] = steps.get(item["tier"], []) + [tier])
	loot.revealed.connect(func(item: Dictionary, _at: Vector3) -> void: when[item["tier"]] = clock[0])
	loot.seat(_state(goods))
	for i in 180:
		clock[0] += 0.02
		loot.tick(0.02)
	for tier in Pack.RARITIES:
		assert_eq(steps[tier], range(tier + 1), "Schlag für Schlag bis Stufe %d" % tier)
		assert_almost_eq(float(when[tier]), PotLootBody.reveal_time(goods[tier]), 0.05)
	assert_almost_eq(PotLootBody.climb_time(0), 0.5, 0.05, "Gewöhnliches ist schnell")
	assert_almost_eq(PotLootBody.climb_time(Pack.RARITY_LEGENDARY), 1.8, 0.05, "Legendäres nimmt sich Zeit")
	assert_false(loot.animating())

func test_a_double_splits_off_its_base_on_the_way_in() -> void:
	var goods := _many(2)
	var parted: Array = []
	var seen: Array = []
	loot.split.connect(func(item: Dictionary, _at: Vector3) -> void: parted.append(item))
	loot.revealed.connect(func(item: Dictionary, _at: Vector3) -> void: seen.append(item))
	var state := _state(goods)
	state["splits"] = {PotLootBody.key_of(goods[1]): PotLootBody.key_of(goods[0])}
	loot.seat(state)
	loot.tick(PotLootBody.GLOW_TIME + PotLootBody.FLIGHT_TIME * PotLootBody.SPLIT_AT * 0.8)
	assert_eq(_blanks().size(), 1, "noch EIN Rohling")
	loot.tick(PotLootBody.FLIGHT_TIME * PotLootBody.SPLIT_AT * 0.4)
	assert_eq(_blanks().size(), 2, "zwei daraus")
	assert_eq(parted, [goods[1]])
	assert_lt(_blanks()[0].position.distance_to(_blanks()[1].position), 1.5, "sie trennen sich an EINER Stelle")
	_run(PotLootBody.reveal_time(goods[1], 1))
	assert_eq(seen, goods, "jedes für sich, das Doppel danach")

## Ein Doppel, dessen Grundstück schon liegt, springt aus ihm heraus.
func test_a_late_double_leaves_the_lying_base() -> void:
	var goods := _many(2)
	loot.seat(_state([goods[0]]), true)
	var state := _state(goods)
	state["splits"] = {PotLootBody.key_of(goods[1]): PotLootBody.key_of(goods[0])}
	loot.seat(state)
	loot.tick(0.01)
	assert_lt(_blanks()[0].position.distance_to(_node("heap").position), 1.0)
	_run(PotLootBody.reveal_time(goods[1], 1))
	assert_false(loot.animating())

func test_several_chips_scatter_from_one_blank() -> void:
	var money := PotPrize.money_piece(Pack.RARITY_EPIC)
	loot.seat(_state([money]))
	loot.tick(PotLootBody.GLOW_TIME + 0.05)
	assert_eq(_blanks().size(), 1, "ein Stapel fliegt")
	_run(PotLootBody.reveal_time(money) + PotLootBody.SCATTER_TIME)
	assert_false(loot.animating())
	assert_eq(_blanks(), [])
	for node: Node3D in loot.pieces_in("heap")[0]:
		assert_true(node.visible)
		_assert_in_basin(node, "Chip")

## In jedem Augenblick der Enthüllung lassen sich harter Weg, Abfluß, Nehmen, Freigabe und Laufwechsel rufen.
func test_every_exit_works_in_the_middle_of_a_reveal() -> void:
	var goods := items + [PotPrize.money_piece(3), PotPrize.energy_piece(2)]
	var moments := [0.1, PotLootBody.GLOW_TIME + 0.1, PotLootBody.GLOW_TIME + PotLootBody.FLIGHT_TIME + 0.3, 1.5, 2.2]
	for moment: float in moments:
		for way in ["hard", "drain", "rise", "release", "clear"]:
			var tag := "%s bei %.2f" % [way, moment]
			loot.clear()
			loot.seat(_state(goods))
			for i in int(moment / 0.05):
				loot.tick(0.05)
			match way:
				"hard":
					loot.settle_hard()
					assert_eq(loot.pieces_in("heap").size(), goods.size(), tag)
				"drain":
					loot.seat(_state([]))
					_run(PotLootBody.DRAIN_TIME + PotLootBody.AFTER_TIME)
					assert_eq(loot.piece_count(), 0, tag)
				"rise":
					loot.seat(_state([], goods))
					_run(PotLootBody.RISE_TIME + PotLootBody.RISE_STAGGER * 6.0)
					assert_eq(loot.shelf_points().size(), goods.size(), tag)
				"release":
					for node in loot.release_item(goods[3]):
						assert_true(node.visible)
						node.free()
					loot.seat(_state(goods.slice(0, 3) + goods.slice(4)))
					loot.settle_hard()
					assert_eq(loot.piece_count(), goods.size() - 1, tag)
				"clear":
					loot.clear()
					assert_eq(loot.piece_count(), 0, tag)
			assert_false(loot.animating(), tag)
			assert_eq(_blanks(), [], tag)
			for place in ["heap", "shelf"]:
				for piece: Array in loot.pieces_in(place):
					for node: Node3D in piece:
						assert_true(node.visible, tag)
						assert_almost_eq(node.scale.x, 1.0, 0.001, tag)

func test_a_fumble_drains_the_lost_pieces_and_the_rest_settles() -> void:
	loot.seat(_state(items), true)
	loot.seat(_state([items[1]]))
	assert_true(loot.animating())
	_run(PotLootBody.DRAIN_TIME)
	assert_eq(loot.piece_count(), 1, "die verlorenen sind fort")
	assert_almost_eq(_node("heap").position.y, PotFloorBody.FLOOR_Y + LiftShaftView.FLOOR_CLEAR, 0.01, "der Rest liegt am Boden")

func test_taking_raises_the_loot_into_one_row() -> void:
	loot.seat(_state(items), true)
	loot.seat(_state([], items))
	_run(PotLootBody.RISE_TIME + PotLootBody.RISE_STAGGER * 3.0)
	var points := loot.shelf_points()
	assert_eq(points.size(), 3)
	for i in points.size():
		var at: Vector3 = points[i]["at"]
		assert_almost_eq(at.y, LiftShaftView.FLOOR_CLEAR, 0.01, "auf dem Glas")
		if i > 0:
			assert_gt(at.z, (points[i - 1]["at"] as Vector3).z, "von links nach rechts")
	var parts := loot.release_parts()
	assert_eq(parts.size(), 1, "das Modul übernimmt der Aufrufer")
	assert_null(parts[0].get_parent())
	assert_true(parts[0].has_meta("loot_at"))
	parts[0].free()
	loot.seat(_state([], []))
	_run(PotLootBody.TAKE_TIME)
	assert_eq(loot.piece_count(), 0, "die übrigen gehen")

## Der harte Weg mitten im Fall: alles liegt, nichts leuchtet nach, das Sichtbare ist die gebuchte Beute.
func test_hard_cleanup_ends_a_running_reveal() -> void:
	var goods := items + [PotPrize.money_piece(1), PotPrize.energy_piece(2)]
	loot.seat(_state([items[0]]), true)
	loot.seat(_state(goods))
	loot.tick(PotLootBody.GLOW_TIME + 0.05)
	loot.settle_hard()
	assert_false(loot.animating())
	assert_eq(loot.pieces_in("heap").size(), goods.size())
	for piece: Array in loot.pieces_in("heap"):
		for node: Node3D in piece:
			assert_true(node.visible, node.name)
			_assert_in_basin(node, node.name)

func test_the_pointer_names_the_topmost_piece_and_hard_settles() -> void:
	var goods := _many(12)
	loot.seat(_state(goods), true)
	for piece: Array in loot.pieces_in("heap"):
		var node: Node3D = piece[0]
		var top := node
		for other: Array in loot.pieces_in("heap"):
			var o: Node3D = other[0]
			var rel := o.basis.inverse() * (node.position - o.position)
			if absf(rel.x) < StampStick.LENGTH * 0.5 and absf(rel.z) < StampStick.WIDTH * 0.5 and o.position.y > top.position.y:
				top = o
		var hit := loot.piece_at_ray(node.global_position + Vector3.UP * 20.0, Vector3.DOWN)
		assert_eq(hit, goods[loot.pieces_in("heap").find([top] as Array[Node3D])], "das oberste antwortet")
	loot.seat(_state([]))
	loot.settle_hard()
	assert_false(loot.animating())
	assert_eq(loot.piece_count(), 0)

func test_a_full_page_makes_two_rows_with_room_for_names() -> void:
	var feet: Array[Vector2] = []
	for i in PotLootBody.SHELF_PAGE:
		feet.append(Vector2(StampStick.LENGTH, StampStick.WIDTH))
	var lay := PotLootBody.shelf_layout(feet)
	var rows := {}
	for entry in lay:
		rows[(entry["at"] as Vector2).x] = true
		assert_gte(float(entry["width"]), PotLootBody.SHELF_PITCH, "jeder Name hat seine Breite")
		assert_lte(absf((entry["at"] as Vector2).y) + float(entry["width"]) * 0.5,
			PotLootBody.SHELF_SPAN * 0.5 + 0.01, "innerhalb der Spanne")
	assert_eq(rows.size(), 2, "eine Gruppe füllt zwei Reihen")
	assert_almost_eq((lay[0]["at"] as Vector2).x, PotLootBody.SHELF_X, 0.001, "die erste Reihe unten")
	assert_gt(PotLootBody.SHELF_ROW_STEP - StampStick.LENGTH, 1.5, "zwischen den Reihen stehen die Namen der oberen")

func _settle(limit := 480) -> void:
	var waited := 0
	while loot.animating() and waited < limit:
		await wait_physics_frames(10)
		waited += 10

func test_a_big_load_really_falls_and_nothing_gets_lost() -> void:
	loot.physical = true
	var goods := _many(20)
	for i in 6:
		goods.append(PotPrize.money_piece(i % 4))
	loot.seat(_state(goods), true)
	assert_gt(loot.body_count(), 25, "liegende Stücke bleiben Körper der Physik")
	await _settle()
	assert_false(loot.animating(), "der Haufen kommt zur Ruhe")
	for piece: Array in loot.pieces_in("heap"):
		for node: Node3D in piece:
			_assert_in_basin(node, node.name)
			assert_gt(node.basis.y.y, 0.0, "%s zeigt sein Gesicht" % node.name)

func test_a_live_piece_lands_and_the_rest_sags_after_a_fumble() -> void:
	loot.physical = true
	loot.seat(_state([items[0]]), true)
	loot.seat(_state(items))
	await wait_physics_frames(int((PotLootBody.reveal_time(items[2])) * 60.0) + 20)
	assert_eq(loot.body_count(), 3, "verwandelt übernimmt die Physik")
	await _settle()
	assert_false(loot.animating())
	loot.seat(_state([items[2]]))
	assert_eq(loot.body_count(), 1, "Verlorene geben ihren Körper sofort ab")
	await _settle()
	assert_eq(loot.piece_count(), 1)
	assert_lt(_node("heap").position.y, PotFloorBody.FLOOR_Y + 0.6, "der Rest liegt am Boden")

## Der Wett-Einsatz verläßt den Haufen als derselbe Körper; die übrigen bleiben.
func test_a_staked_piece_leaves_as_the_same_body() -> void:
	loot.seat(_state(items), true)
	var node := _node("heap", 0)
	var out := loot.release_item(items[0])
	assert_eq(out, [node] as Array[Node3D])
	assert_null(node.get_parent(), "der Aufrufer besitzt ihn")
	assert_true(node.has_meta("loot_at"))
	loot.seat(_state(items.slice(1)))
	assert_eq(loot.pieces_in("heap").size(), items.size() - 1)
	assert_eq(loot.release_item(items[0]).size(), 0, "zweimal gibt es ihn nicht")
	node.free()

## Eine Powerbank ist breiter als ein Platz: die Reihe rückt zusammen, eine Gruppe bleibt in zwei Reihen.
func test_wide_pieces_never_open_a_third_row() -> void:
	var feet: Array[Vector2] = []
	for i in PotLootBody.SHELF_PAGE:
		feet.append(PotLootBody.foot_of(PotPrize.powerbank_piece() if i % 5 == 1 else items[0]))
	var lay := PotLootBody.shelf_layout(feet)
	var rows := {}
	for i in lay.size():
		var at: Vector2 = lay[i]["at"]
		rows[at.x] = true
		assert_gte(float(lay[i]["width"]), feet[i].y)
		assert_lte(absf(at.y) + float(lay[i]["width"]) * 0.5, PotLootBody.SHELF_SPAN * 0.5 + 0.01)
		if i > 0 and (lay[i - 1]["at"] as Vector2).x == at.x:
			assert_gte(at.y - (lay[i - 1]["at"] as Vector2).y, (feet[i].y + feet[i - 1].y) * 0.5, "kein Stück unter dem andern")
	assert_eq(rows.size(), 2)

func test_a_charm_disk_lies_flat() -> void:
	loot.physical = true
	loot.seat(_state([{"kind": PotPrize.ITEM_CHARM, "tier": 3, "charm": Charm.patchwork_rug()}]), true)
	await _settle()
	var disk := _node("heap")
	_assert_in_basin(disk, "Diskette")
	assert_gt(disk.basis.y.y, 0.8, "sie liegt flach")

## Zwei Dutzend Stücke aller Arten: jedes liegt in der Mulde, und von den Karten bleibt das meiste sichtbar.
func test_many_pieces_use_the_whole_floor_and_stay_visible() -> void:
	var half := Vector2(DicePit.OPEN_HALF_X, DicePit.OPEN_HALF_Z)
	var sizes: Array[Vector3] = []
	var seeds: Array[int] = []
	for i in 24:
		sizes.append([Vector3(StampStick.LENGTH, StampStick.THICK, StampStick.WIDTH), Vector3(ComboPartBody.HULL.y, ComboPartBody.HULL.z, ComboPartBody.HULL.x),
			Vector3(ChipStackView.CHIP_RADIUS * 2.0, ChipStackView.CHIP_HEIGHT, ChipStackView.CHIP_RADIUS * 2.0)][i % 3])
		seeds.append(i * 91 + 17)
	var lay := PotLootBody.heap_layout(sizes, seeds, half)
	var sides := {}
	for i in lay.size():
		var at := Vector2(lay[i].origin.x, lay[i].origin.z)
		assert_lt(PotLootBody.sticks_out(at, lay[i].basis.get_euler().y, sizes[i], half), 0.3, "%d liegt in der Mulde" % i)
		assert_lt(absf(lay[i].basis.get_euler().y), PI * 0.25, "aufrecht genug zum Lesen")
		sides[Vector2(signf(at.x), signf(at.y))] = true
		var buried := false
		for j in lay.size():
			buried = buried or (j != i and lay[j].origin.y > lay[i].origin.y \
				and at.distance_to(Vector2(lay[j].origin.x, lay[j].origin.z)) < 0.4)
		assert_false(buried, "%d liegt nicht mitten unter einem andern" % i)
	assert_eq(sides.size(), 4, "alle Viertel des Bodens")


func _assert_all_there(tag: String) -> void:
	assert_false(loot.animating(), tag)
	assert_eq(_blanks(), [], tag)
	for place in ["heap", "shelf"]:
		for piece: Array in loot.pieces_in(place):
			for node: Node3D in piece:
				assert_true(node.visible, tag)
				assert_almost_eq(node.scale.x, 1.0, 0.001, tag)

func test_above_the_cap_pieces_stay_hidden_and_follow_after_a_fumble() -> void:
	var goods := _many(PotLootBody.MAX_BODIES + 30)
	var seen: Array = []
	loot.revealed.connect(func(item: Dictionary, _at: Vector3) -> void: seen.append(item))
	loot.seat(_state(goods))
	assert_eq(loot.piece_count(), PotLootBody.MAX_BODIES)
	assert_eq(loot.hidden_count(), 30)
	_run(3.0)
	_assert_all_there("angekommen")
	assert_eq(seen.size(), PotLootBody.MAX_BODIES, "Verborgene melden sich nicht")
	loot.seat(_state(goods.slice(10)))
	_run(PotLootBody.DRAIN_TIME + PotLootBody.REFILL_WAIT + PotLootBody.REFILL_STAGGER * 10.0 + PotLootBody.SCATTER_TIME)
	_assert_all_there("nachgerückt")
	assert_eq(loot.piece_count(), PotLootBody.MAX_BODIES)
	assert_eq(loot.hidden_count(), 20)
	assert_eq(seen.size(), PotLootBody.MAX_BODIES, "nachgerückt ist nicht neu verdient")
	loot.seat(_state(goods.slice(0, 60)), true)
	_assert_all_there("hart")
	assert_eq(loot.piece_count() + loot.hidden_count(), 60)
	loot.seat(_state([]))
	_run(PotLootBody.DRAIN_TIME)
	assert_eq(loot.piece_count() + loot.hidden_count(), 0)

func test_a_fumble_can_take_hidden_pieces_and_hit_a_refill() -> void:
	var goods := _many(PotLootBody.MAX_BODIES + 20)
	loot.seat(_state(goods), true)
	loot.seat(_state(goods.slice(0, PotLootBody.MAX_BODIES + 5)))
	assert_eq(loot.hidden_count(), 5)
	assert_eq(loot.piece_count(), PotLootBody.MAX_BODIES)
	loot.seat(_state(goods.slice(10, PotLootBody.MAX_BODIES + 5)))
	loot.tick(0.1)
	loot.seat(_state(goods.slice(20, PotLootBody.MAX_BODIES + 1)))
	_run(2.5)
	_assert_all_there("mitten im Nachrücken")
	assert_eq(loot.piece_count(), PotLootBody.MAX_BODIES - 19)

## Das Nehmen wie in scene_root: Gruppe für Gruppe steigt ALLES aufs Glas, auch Verborgenes.
func test_taking_brings_every_hidden_piece_onto_the_glass() -> void:
	var goods := _many(PotLootBody.MAX_BODIES)
	for i in 12:
		goods.append({"kind": PotPrize.ITEM_PART, "tier": 1, "part": ComboPart.pool(false)[0].instantiate()})
	for i in 30:
		goods.append(PotPrize.money_piece(3))
		goods.append(PotPrize.energy_piece(3))
	loot.seat(_state(goods), true)
	assert_eq(loot.hidden_count(), 72)
	var all := PotLootBody.gather(goods)
	var rest := goods.duplicate()
	var stood := 0
	var parts := 0
	for first in range(0, all.size(), PotLootBody.SHELF_PAGE):
		var page := all.slice(first, first + PotLootBody.SHELF_PAGE)
		for item: Dictionary in page:
			for source: Dictionary in item.get("from", [item]):
				rest.erase(source)
		loot.seat(_state(rest, page))
		_run(PotLootBody.RISE_TIME + PotLootBody.RISE_STAGGER * float(page.size()))
		_assert_all_there("Gruppe ab %d" % first)
		assert_eq(loot.shelf_points().size(), page.size())
		stood += loot.shelf_points().size()
		for piece: Array in loot.pieces_in("shelf"):
			assert_lte(piece.size(), PotLootBody.SUM_MAX)
			for node: Node3D in piece:
				assert_gte(node.position.y, 0.0, "auf dem Glas")
		for body in loot.release_parts():
			parts += 1
			body.free()
		loot.seat(_state(rest, [], page))
		_run(PotLootBody.TAKE_TIME)
	assert_eq(stood, all.size())
	assert_eq(parts, 12, "auch verborgene Module übernimmt der Aufrufer")
	assert_eq(loot.piece_count() + loot.hidden_count(), 0)

func test_a_sum_joins_lying_and_hidden_chips() -> void:
	var goods := [PotPrize.money_piece(0)] + _many(PotLootBody.MAX_BODIES - 1) + [PotPrize.money_piece(0), PotPrize.money_piece(0)]
	loot.seat(_state(goods), true)
	assert_gte(loot.hidden_count(), 2)
	var sum: Dictionary = PotLootBody.gather(goods).back()
	loot.seat(_state(goods.slice(1, 40), [sum]))
	_run(PotLootBody.RISE_TIME)
	assert_eq(loot.pieces_in("shelf")[0].size(), PotLootBody.parts_of(sum).size())
	assert_eq(loot.hidden_count(), 0)

func test_a_sum_of_many_lying_chips_lets_the_spare_ones_go() -> void:
	var goods := []
	while goods.size() < PotLootBody.SUM_MAX + 5:
		goods.append(PotPrize.energy_piece(0))
	loot.seat(_state(goods), true)
	loot.seat(_state([], PotLootBody.gather(goods)))
	_run(PotLootBody.RISE_TIME)
	assert_eq(loot.piece_count(), 1)
	assert_eq(loot.pieces_in("shelf")[0].size(), PotLootBody.SUM_MAX)

func test_many_doubles_peel_off_one_after_another() -> void:
	var goods := _many(1) + _many(6)
	var parted: Array = []
	var seen: Array = []
	loot.split.connect(func(item: Dictionary, _at: Vector3) -> void: parted.append(item))
	loot.revealed.connect(func(item: Dictionary, _at: Vector3) -> void: seen.append(item))
	var state := _state(goods)
	state["splits"] = {}
	for i in range(1, goods.size()):
		state["splits"][PotLootBody.key_of(goods[i])] = PotLootBody.key_of(goods[0])
	loot.seat(state)
	loot.tick(PotLootBody.GLOW_TIME)
	var most := 0
	while parted.size() < 6 and loot.animating():
		var before := parted.size()
		loot.tick(0.01)
		most = maxi(most, parted.size() - before)
	assert_eq(parted, goods.slice(1), "in ihrer Folge")
	assert_eq(most, 1, "einzeln")
	_run(5.0)
	assert_eq(seen.size(), goods.size())
	_assert_all_there("alle verwandelt")

func test_pace_scales_an_arrival_and_stays_with_its_pieces() -> void:
	var goods := _many(Pack.RARITIES.size())
	var clock := [0.0]
	var when := {}
	loot.revealed.connect(func(item: Dictionary, _at: Vector3) -> void: when[item["tier"]] = clock[0])
	loot.pace = 0.3
	var state := _state(goods)
	state["splits"] = {PotLootBody.key_of(goods[1]): PotLootBody.key_of(goods[0])}
	loot.seat(state)
	loot.pace = 1.0
	for i in 150:
		clock[0] += 0.01
		loot.tick(0.01)
	for tier in Pack.RARITIES:
		assert_almost_eq(float(when.get(tier, 99.0)), PotLootBody.reveal_time(goods[tier], 1 if tier == 1 else 0, 0.3), 0.03)
	assert_almost_eq(PotLootBody.reveal_time(goods[3], 2, 0.5), PotLootBody.reveal_time(goods[3], 2) * 0.5, 0.0001)
	assert_false(loot.animating())

## Die volle Zahl Körper fällt wirklich und bleibt unter dem Glas.
func test_a_full_floor_settles_below_the_glass() -> void:
	loot.physical = true
	loot.seat(_state(_many(PotLootBody.MAX_BODIES + 10)), true)
	assert_eq(loot.body_count(), PotLootBody.MAX_BODIES)
	await _settle()
	assert_false(loot.animating())
	for piece: Array in loot.pieces_in("heap"):
		_assert_in_basin(piece[0], piece[0].name)
	loot.seat(_state([]), true)
