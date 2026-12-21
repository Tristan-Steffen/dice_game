extends GutTest
## Die Beute im Schacht (docs/plan_topf_beute.md): Ring um den Haufen, Fall aus dem Einlauf, Abfluß beim
## Fumble, Steigen aufs Glas beim Nehmen, Auswurf der Gewinne, Module übernimmt der Aufrufer.

const HALF := Vector2(5.9, 12.58)
const DEPTH := 9.8

var loot: PotLootBody
var items: Array

func before_each() -> void:
	loot = add_child_autofree(PotLootBody.new())
	items = [
		{"kind": PotPrize.ITEM_STAMP, "tier": 0, "pack": Pack.number_pack()},
		{"kind": PotPrize.ITEM_PART, "tier": 1, "part": ComboPart.pool(false)[0].instantiate()},
		{"kind": PotPrize.ITEM_SOUL, "tier": 2, "pack": Pack.essence_card(Essence.tradeable()[0].id)},
	]

func _state(in_shaft: Array, shelf := [], plan := []) -> Dictionary:
	return {"loot": in_shaft, "shelf": shelf, "plan": plan if not plan.is_empty() else shelf,
		"half": HALF, "depth": DEPTH, "inlet": Vector3(5.0, -2.6, 0.0), "eject_from": Vector3(0, 3.2, 0)}

func _run(seconds: float) -> void:
	for i in ceili(seconds / 0.05) + 2:
		loot.tick(0.05)

func test_the_ring_lies_on_the_flat_floor_and_spreads_evenly() -> void:
	var feet: Array[Vector2] = [Vector2(4.4, 1.7), Vector2(2.3, 1.68), Vector2(4.4, 1.7)]
	var lay := PotLootBody.ring_layout(feet, HALF)
	assert_eq(lay.size(), 3)
	for entry in lay:
		var at: Vector2 = entry["at"]
		assert_lt(PotFloorBody.rho_of(at, HALF), PotFloorBody.FLAT_RHO, "die Mitte liegt auf dem flachen Boden")
		assert_eq(int(entry["layer"]), 0, "drei passen in eine Lage")
	for i in lay.size():
		for j in range(i + 1, lay.size()):
			assert_gt((lay[i]["at"] as Vector2).distance_to(lay[j]["at"]), 2.5, "verteilt, nicht gestapelt")
	var many: Array[Vector2] = []
	for i in 14:
		many.append(Vector2(4.4, 1.7))
	var crowded := PotLootBody.ring_layout(many, HALF)
	assert_gt(int(crowded[crowded.size() - 1]["layer"]), 0, "was nicht paßt, liegt eine Lage höher")

func test_hard_seat_puts_every_piece_on_the_ring_with_the_floor() -> void:
	loot.seat(_state(items), true)
	var pieces := loot.pieces_in("ring")
	assert_eq(pieces.size(), 3, "jedes Stück ein Körper")
	for piece in pieces:
		assert_almost_eq(piece.position.y, -DEPTH + LiftShaftView.FLOOR_CLEAR, 0.01, "auf dem Boden")
	var deeper := _state(items)
	deeper["depth"] = DEPTH + 3.0
	loot.seat(deeper, true)
	assert_almost_eq(loot.pieces_in("ring")[0].position.y, -DEPTH - 3.0 + LiftShaftView.FLOOR_CLEAR, 0.01,
		"sie sinken mit dem Boden")

func test_a_minted_piece_falls_from_the_inlet() -> void:
	loot.seat(_state([]), true)
	loot.seat(_state([items[0]]))
	assert_true(loot.animating())
	var piece := loot.pieces_in("ring")[0]
	loot.tick(PotLootBody.MINT_TIME * 0.5)
	assert_false(piece.visible, "erst das Licht im Einlauf")
	loot.tick(PotLootBody.MINT_TIME * 0.5 + PotLootBody.FALL_TIME * 0.05)
	assert_true(piece.visible)
	assert_gt(piece.position.x, 3.0, "es kommt aus dem Einlauf")
	_run(PotLootBody.FALL_TIME + 0.5)
	assert_false(loot.animating())
	assert_almost_eq(piece.position.y, -DEPTH + LiftShaftView.FLOOR_CLEAR, 0.05, "es liegt")

func test_a_fumble_drains_the_lost_pieces() -> void:
	loot.seat(_state(items), true)
	loot.seat(_state([items[1]]))
	assert_true(loot.animating())
	_run(PotLootBody.DRAIN_TIME)
	await wait_frames(1)
	assert_eq(loot.piece_count(), 1, "die verlorenen sind fort")
	assert_eq(loot.pieces_in("ring").size(), 1)

func test_taking_raises_the_loot_and_ejects_the_prizes_into_one_row() -> void:
	var prize := {"kind": PotPrize.ITEM_STAMP, "tier": 1, "pack": Pack.material_pack(null, 1)}
	var plan := items + [prize]
	loot.seat(_state(items), true)
	loot.seat(_state([], items, plan))
	_run(PotLootBody.RISE_TIME + PotLootBody.RISE_STAGGER * 3.0)
	assert_eq(loot.pieces_in("shelf").size(), 3, "die Beute liegt auf dem Glas")
	loot.seat(_state([], plan, plan))
	_run(PotLootBody.EJECT_TIME)
	var points := loot.shelf_points()
	assert_eq(points.size(), 4, "Beute und Gewinn in einer Reihe")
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
	loot.seat(_state([], [], plan))
	_run(PotLootBody.TAKE_TIME)
	await wait_frames(1)
	assert_eq(loot.piece_count(), 0, "die übrigen gehen")

func test_the_pointer_names_a_lying_piece_and_hard_settles() -> void:
	loot.seat(_state(items), true)
	var piece := loot.pieces_in("ring")[0]
	var hit := loot.piece_at(loot.to_global(piece.position))
	assert_false(hit.is_empty(), "über dem Stück")
	assert_eq(loot.piece_at(loot.to_global(Vector3(0, -DEPTH, 0))), {}, "die Mitte ist frei")
	loot.seat(_state([]))
	loot.settle_hard()
	assert_false(loot.animating())
	await wait_frames(1)
	assert_eq(loot.piece_count(), 0)

func test_the_shelf_wraps_into_a_second_row_with_room_for_names() -> void:
	var feet: Array[Vector2] = []
	for i in 6:
		feet.append(Vector2(StampStick.LENGTH, StampStick.WIDTH))
	var lay := PotLootBody.shelf_layout(feet)
	var rows := {}
	for entry in lay:
		rows[(entry["at"] as Vector2).x] = true
		assert_gte(float(entry["width"]), PotLootBody.SHELF_PITCH, "jeder Name hat seine Breite")
		assert_lte(absf((entry["at"] as Vector2).y) + float(entry["width"]) * 0.5,
			PotLootBody.SHELF_SPAN * 0.5 + 0.01, "innerhalb der Spanne")
	assert_eq(rows.size(), 2, "was nicht paßt, liegt eine Reihe darüber")
	assert_eq((lay[0]["at"] as Vector2).x, PotLootBody.SHELF_X, "die erste Reihe unten")
