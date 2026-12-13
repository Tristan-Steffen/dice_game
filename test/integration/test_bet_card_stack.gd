extends GutTest
## Der Stempel-Gewinn in der Wett-Grube: jeder Stempel einzeln, 1:1.

func _stack(count: int, span: float) -> BetCardStack:
	var packs: Array[Pack] = []
	for i in count:
		packs.append(Pack.tiered(Pack.by_type(Pack.TYPE_NUMBER), Pack.TIER_NORMAL))
	var stack := BetCardStack.new()
	add_child_autofree(stack)
	stack.setup(packs, span)
	return stack

func test_stamps_lie_side_by_side_when_there_is_room() -> void:
	var stack := _stack(2, 30.0)
	assert_eq(stack.cards.size(), 2)
	assert_true(stack.side_by_side())
	assert_lt(stack.cards[0].glass_position().z, stack.cards[1].glass_position().z, "nach Bild-rechts")
	assert_almost_eq(stack.body_height(), StampBody.body_height(), 0.0001)

func test_without_room_they_fan_over_each_other() -> void:
	var stack := _stack(3, 1.0)
	assert_false(stack.side_by_side())
	assert_lt(stack.cards[0].position.y, stack.cards[2].position.y, "übereinander")
	assert_gt(stack.body_height(), StampBody.body_height())

func test_every_stamp_is_one_to_one() -> void:
	var stack := _stack(2, 30.0)
	for i in 2:
		assert_eq(stack.cards[i].pack, stack.packs[i])
		assert_almost_eq(stack.cards[i].cell, StampBody.default_cell(), 0.0001)
		assert_eq(stack.cards[i].cell_count(), StampBody.offsets_of(stack.packs[i]).size())
