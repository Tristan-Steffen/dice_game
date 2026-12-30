extends GutTest
## Der RIEGEL: ein Maß für jeden Stempel, Lampen je Ladung, Mini-Form und EIN Wert, Lagen für
## Leser und Lager, Clip-Ebene, Bogen und Ausbrennen.

func _stick(pack: Pack) -> StampStick:
	var stick := StampStick.new()
	add_child_autofree(stick)
	stick.setup(pack)
	return stick

func _number(value: int, charges: int, shape := BossStamp.LINIE3) -> Pack:
	var pack := Pack.number_pack()
	var cells: Array = []
	for i in (BossStamp.SHAPES[shape] as Array).size():
		cells.append(StampNet.value_cell(value))
	pack.stamp = BossStamp.make(shape, cells)
	pack.charges = charges
	pack.charges_max = 3
	return pack

func test_one_size_for_every_stamp() -> void:
	var small := _stick(_number(2, 1, BossStamp.PUNKT))
	var big := _stick(_number(2, 1, BossStamp.QUADRAT))
	for stick in [small, big]:
		var box := (stick.get_node("Platine") as MeshInstance3D).get_aabb()
		assert_almost_eq(box.size.x, StampStick.LENGTH, 0.001)
		assert_almost_eq(box.size.z, StampStick.WIDTH, 0.001)

func test_lamps_count_the_charges() -> void:
	var pack := _number(2, 2)
	var stick := _stick(pack)
	assert_eq(stick.lamp_count(), 3)
	assert_eq(stick.lit_lamps(), 2)
	pack.charges = 1
	stick.set_pack(pack)
	assert_eq(stick.lit_lamps(), 1, "eine verbrauchte Ladung löscht ihre Lampe")

func test_display_names_the_one_value_and_the_shape() -> void:
	var stick := _stick(_number(4, 1))
	assert_eq(stick.word(), "+4")
	assert_eq(stick.raster_cells().size(), 3)
	assert_eq(StampStick.cells_of(_number(4, 1), 1).size(), 3, "gedreht bleibt die Form")

func test_plugged_pose_points_the_free_end_at_the_viewer() -> void:
	var stick := _stick(_number(2, 1))
	var b := StampStick.basis_plugged()
	var end := Vector3(0.0, 0.5, 3.0)
	stick.global_transform = Transform3D(b, StampStick.origin_for_end(end, b))
	assert_almost_eq(stick.end_point().x, end.x, 0.001)
	assert_almost_eq(stick.global_position.x - stick.end_point().x, StampStick.LENGTH, 0.001,
		"das Steckende liegt eine Länge dahinter")
	assert_gt(stick.global_position.x, stick.end_point().x, "das freie Ende zeigt zum Betrachter")

func test_clip_plane_is_written_into_every_skin() -> void:
	var stick := _stick(_number(2, 1))
	stick.set_state(StampStick.STATE_STORED)
	stick.set_clip(Plane(Vector3.DOWN, -0.15))
	assert_true(stick.clipped())
	stick.set_state(StampStick.STATE_LOOSE)
	assert_false(stick.clipped(), "lose wird nichts abgeschnitten")

func test_arc_lands_on_target_and_burn_out_frees_it() -> void:
	var stick := StampStick.new()
	add_child(stick)
	stick.setup(_number(2, 1))
	var done := [false]
	stick.arc_to(Vector3(2, 1, 3), StampStick.basis_plugged(), 0.0, 1.0, func() -> void: done[0] = true)
	assert_true(done[0])
	assert_almost_eq(stick.global_position.distance_to(Vector3(2, 1, 3)), 0.0, 0.001)
	stick.burn_out()
	assert_true(stick.burning())
	await wait_seconds(StampStick.BURN_TIME + 0.2)
	assert_false(is_instance_valid(stick), "ausgebrannt ist er fort")

func test_a_level_two_stamp_shows_one_terrace_per_cell() -> void:
	var plain := _stick(Pack.material_stamp_pack(DieMaterial.RUBY, 1))
	assert_null(plain.find_child("Terrassen", true, false), "Stufe 1 bleibt flach")
	var raised_pack := Pack.material_stamp_pack(DieMaterial.RUBY, 2)
	assert_eq(StampStick.level_of(raised_pack), 2)
	var raised := _stick(raised_pack)
	var steps := raised.find_child("Terrassen", true, false)
	assert_not_null(steps, "Stufe 2 trägt Terrassen")
	assert_eq(StampStick.level_of(_number(4, 1)), 1, "Zahlen-Stempel haben keine Stufe")
	var parts := StampStick.pixel_boxes(1.0, 0.01, Vector3.ZERO, 2)
	assert_eq((parts[1] as Array).size(), 1, "eine Terrasse je Zelle")
	var step: Transform3D = parts[1][0]
	assert_almost_eq(step.basis.get_scale().x, DieMaterial.TERRACE_EDGES[1], 0.001,
		"dieselben Maße wie am Würfel")

## Die Seltenheit steht als Lampe auf dem Deckel, in der Farbe der Module; die Sortenfarbe bleibt.
func test_the_rarity_lamp_shows_the_rarity() -> void:
	var common := _stick(Pack.number_pack())
	var legend := _stick(Pack.number_pack(null, Pack.RARITY_LEGENDARY))
	for pair in [[common, Pack.RARITY_COMMON], [legend, Pack.RARITY_LEGENDARY]]:
		var lamp: MeshInstance3D = (pair[0] as StampStick).rarity_lamp()
		assert_not_null(lamp)
		var base: Color = (lamp.material_override as ShaderMaterial).get_shader_parameter("base")
		var want := Pack.rarity_color(int(pair[1])) * StampStick.RARITY_GAIN
		assert_almost_eq(base.r, want.r, 0.01)
		assert_almost_eq(base.b, want.b, 0.01)
	assert_eq(common.tint(), legend.tint(), "die Sorte färbt, nicht die Seltenheit")
	var box := (legend.get_node("Platine") as MeshInstance3D).get_aabb()
	assert_almost_eq(box.size.x, StampStick.LENGTH, 0.001, "EINE Größe für jede Seltenheit")

## Die ESSENZ: drei Rohre auf demselben Stecker, das Zeichen auf der Platte; flach genug fürs Maul.
func test_an_essence_is_a_triple_tube_that_fits_the_reader() -> void:
	for essence in Essence.all():
		var pack := Pack.essence_card(essence.id)
		var stick := StampStick.new()
		autofree(stick)
		stick.setup(pack)
		assert_eq(stick.find_children("Rohr*", "MeshInstance3D", true, false).size(), 3)
		assert_eq(stick.word(), Essence.symbol_of(essence.id))
		assert_eq(stick.lit_lamps(), pack.charges, "der Abgleich der Bank liest die Ladung")
		var box := PotLootBody.item_bounds(stick)
		assert_lt(box.end.y, PressBenchBody.MAW.x * 0.5 + StampStick.THICK * 0.5, "paßt durchs Maul")
		assert_lt(StampStick.VIAL_TOP, PressBenchBody.MAW.x * 0.5 + StampStick.THICK * 0.5)
		assert_lte(box.end.x, StampStick.LENGTH + 0.01)

func test_only_an_essence_with_two_charges_wears_lamps() -> void:
	assert_eq(_stick(Pack.essence_card(Essence.HELIUM)).lamp_count(), 0)
	var pack := Pack.essence_card(Essence.HELIUM).lift({}, {ItemPath.essence(Essence.HELIUM): ItemPath.last(ItemPath.essence(Essence.HELIUM))})
	var stick := _stick(pack)
	assert_eq([stick.lamp_count(), stick.lit_lamps()], [2, 2])
	pack.charges = 1
	stick.set_pack(pack)
	assert_eq([stick.lamp_count(), stick.lit_lamps()], [2, 1])

func test_draining_empties_the_tubes() -> void:
	var stick := _stick(Pack.essence_card(Essence.NEON))
	assert_eq(stick.fill(), 1.0)
	stick.drain(0.0)
	assert_eq(stick.fill(), 0.0)
	stick.set_pack(_number(2, 1))
	assert_false(stick.is_vial())
	assert_eq(stick.lamp_count(), 3, "ein Stempel trägt wieder Deckel und Lampen")

## Unter dem Zeiger hebt sich der Riegel aus seinem Bett, die Rohre strömen; danach rastet er ein.
func test_a_bedded_stick_rides_and_settles() -> void:
	var stick := _stick(Pack.essence_card(Essence.NEON))
	stick.lay_in_bed()
	for i in 60:
		stick.ride(StampStick.RIDE_LIFT, true, 0.05)
	assert_almost_eq(stick.position.y, StampStick.BED_H + StampStick.RIDE_LIFT, 0.01)
	assert_gt(float(stick._tubes[0].get_shader_parameter("drift")), 0.0)
	for i in 60:
		stick.ride(0.0, false, 0.05)
	assert_almost_eq(stick.position.y, StampStick.BED_H, 0.01)
