extends GutTest
## Das Paket als Körper: Ware nach Sorte und Seltenheit, Lage, Licht, Öffnen, Grundriß.

func _hull(pack_sort: String, rarity := Pack.RARITY_COMMON) -> CardPackView:
	var hull := CardPackView.new()
	add_child_autofree(hull)
	hull.setup_pack(pack_sort, rarity)
	hull.rotation.y = -PI / 2.0
	hull.set_body_scale(CardPackView.BODY_SCALE)
	return hull

func _bag(grade := ModulePack.GRADE_COMMON) -> CardPackView:
	var bag := CardPackView.new()
	add_child_autofree(bag)
	bag.setup_module_bag(grade)
	bag.rotation.y = -PI / 2.0
	bag.set_body_scale(CardPackView.BODY_SCALE)
	return bag

func _box(hull: CardPackView) -> AABB:
	var box := AABB()
	for mesh: MeshInstance3D in hull.goods.get_node("Ware").find_children("*", "MeshInstance3D", true, false):
		var part := mesh.global_transform * mesh.get_aabb()
		box = part if box.size == Vector3.ZERO else box.merge(part)
	return box

func test_every_sort_shows_its_ware_in_its_rarity() -> void:
	var seen := {}
	for pack_sort: String in CardPack.SORTS:
		for rarity in CardPack.rarities_of(pack_sort):
			var hull := _hull(pack_sort, rarity)
			assert_eq(hull.goods.rarity, rarity, pack_sort)
			seen[hull.goods.kind] = true
	seen[_bag().goods.kind] = true
	assert_eq(seen.size(), PackGoodsBody.KINDS.size(), "jede Sorte ihre eigene Ware")
	assert_eq(_hull(CardPack.SORT_SPECIAL).goods.rarity, Pack.RARITY_RARE, "Sonder beginnt bei selten")

func test_it_lies_across_on_its_ground_inside_the_footprint() -> void:
	var foot := Vector2(CardPackView.RAW_WIDTH, CardPackView.RAW_HEIGHT) * CardPackView.FOOT_ROOM * CardPackView.BODY_SCALE
	var hulls: Array[CardPackView] = [_bag()]
	for pack_sort: String in CardPack.SORTS:
		hulls.append(_hull(pack_sort, Pack.RARITY_LEGENDARY))
	for hull in hulls:
		var box := _box(hull)
		assert_almost_eq(box.position.y, 0.0, 0.01, "der Ursprung ist der Grund")
		assert_almost_eq(box.end.y, hull.rise_depth(), 0.01, hull.goods.kind)
		assert_lte(hull.rise_depth(), CardPackView.lying_height(CardPackView.BODY_SCALE) + 0.0001)
		assert_lte(box.size.x, foot.x + 0.02, "Bild-hoch")
		assert_lte(box.size.z, foot.y + 0.02, "Bild-breit")
		assert_gt(box.size.z, box.size.x, "quer im Bild")

func test_the_outline_is_the_footprint() -> void:
	var hull := _hull(CardPack.SORT_SOUL)
	var outline := AABB(hull.global_transform * hull.case_outline_local()[0], Vector3.ZERO)
	for corner in hull.case_outline_local():
		outline = outline.expand(hull.global_transform * corner)
	assert_almost_eq(outline.size.x, CardPackView.max_case_across() * CardPackView.BODY_SCALE, 0.01)
	assert_gt(outline.size.z, outline.size.x)

func test_hover_and_dim_write_one_light() -> void:
	var hull := _hull(CardPack.SORT_NUMBER, Pack.RARITY_EPIC)
	hull.set_hovered(true)
	assert_almost_eq(hull.goods.gain(), CardPackView.HOVER_GAIN, 0.001)
	hull.set_hovered(false)
	hull.set_dimmed(true)
	assert_almost_eq(hull.goods.gain(), CardPackView.DIM_GAIN, 0.001)
	hull.set_dimmed(false)
	assert_almost_eq(hull.goods.gain(), CardPackView.REST_GAIN, 0.001)

func test_a_flare_ends_at_rest() -> void:
	var hull := _hull(CardPack.SORT_NUMBER)
	hull.flare()
	await wait_seconds(CardPackView.FLARE_TIME + 0.1)
	assert_almost_eq(hull.goods.gain(), CardPackView.REST_GAIN, 0.001)

func test_burst_takes_the_hull_away() -> void:
	var hull := _hull(CardPack.SORT_NUMBER)
	hull.burst()
	await wait_seconds(CardPackView.DEMATERIALIZE_TIME + 0.1)
	assert_false(hull.visible, "aufgebrochen ist die Hülle fort")

func test_opening_writes_the_end_state_first() -> void:
	var bag := _bag()
	var lid := bag.find_child("Schale", true, false) as Node3D
	assert_true(lid.visible)
	assert_almost_eq(bag.lid_share(), 0.0, 0.001, "zu")
	assert_gt(bag.tear_open(), 0.0)
	assert_true(bag.torn(), "offen ist es sofort")
	bag.set_torn(true)
	assert_almost_eq(bag.lid_share(), 1.0, 0.001)
	assert_false(lid.visible, "der Deckel ist fort")
	bag.set_torn(false)
	assert_almost_eq(bag.lid_share(), 0.0, 0.001)
	assert_true(lid.visible, "zu sitzt er wieder")
