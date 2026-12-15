extends GutTest
## Der Stempel-Gewinn in der Wett-Grube: jeder Stempel einzeln als quer liegender Riegel.

func _stack(count: int, span: float) -> BetCardStack:
	var packs: Array[Pack] = []
	for i in count:
		packs.append(Pack.tiered(Pack.by_type(Pack.TYPE_NUMBER), Pack.TIER_NORMAL))
	var stack := BetCardStack.new()
	add_child_autofree(stack)
	stack.setup(packs, span)
	return stack

func test_sticks_lie_side_by_side_when_there_is_room() -> void:
	var stack := _stack(2, 30.0)
	assert_eq(stack.cards.size(), 2)
	assert_true(stack.side_by_side())
	assert_lt(stack.card_center(0).z, stack.card_center(1).z, "nach Bild-rechts")
	assert_almost_eq(stack.body_height(), StampStick.THICK, 0.0001)

func test_without_room_they_fan_over_each_other() -> void:
	var stack := _stack(3, 1.0)
	assert_false(stack.side_by_side())
	assert_lt(stack.cards[0].position.y, stack.cards[2].position.y, "übereinander")
	assert_gt(stack.body_height(), StampStick.THICK)

func test_every_stick_carries_its_pack_across() -> void:
	var stack := _stack(2, 30.0)
	for i in 2:
		assert_eq(stack.cards[i].pack, stack.packs[i])
		assert_true(stack.cards[i].across, "quer: Wert und Form lesen aufrecht")
		assert_almost_eq(stack.card_center(i).x, 0.0, 0.001, "mittig auf dem Plot")
