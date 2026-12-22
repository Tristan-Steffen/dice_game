extends GutTest
## Die PAKET-WAREN: je Sorte ein Modell in einem Grundriß, die Seltenheit in Beschlag und Licht.

func _goods(kind: String, rarity: int) -> PackGoodsBody:
	var body := PackGoodsBody.new()
	add_child_autofree(body)
	body.setup(kind, rarity)
	return body

func _part(body: PackGoodsBody, part: String) -> MeshInstance3D:
	return body.find_child(part, true, false) as MeshInstance3D

func _meshes(body: PackGoodsBody) -> Array:
	return body.get_node("Ware").find_children("*", "MeshInstance3D", true, false)

func test_every_kind_fits_the_foot_and_stands_on_the_glass() -> void:
	for kind: String in PackGoodsBody.KINDS:
		var body := _goods(kind, Pack.RARITY_LEGENDARY)
		var box := AABB()
		for mesh: MeshInstance3D in _meshes(body):
			var part := mesh.global_transform * mesh.get_aabb()
			box = part if box.size == Vector3.ZERO else box.merge(part)
		assert_lte(box.size.x, PackGoodsBody.FOOT.x + 0.001, kind + " Bild-hoch")
		assert_lte(box.size.z, PackGoodsBody.FOOT.y + 0.001, kind + " Bild-breit")
		assert_gt(box.size.z, box.size.x, kind + " liegt quer")
		assert_almost_eq(box.position.y, 0.0, 0.03, kind + " steht auf dem Glas")
		assert_lte(box.end.y, float(PackGoodsBody.HEIGHTS[kind]) + 0.001, kind + " Höhe")

func test_every_part_has_its_own_skin() -> void:
	var fittings := ["Beschlag", "Lichtkante", "Siegel", "Schein"]
	for kind: String in PackGoodsBody.KINDS:
		for mesh: MeshInstance3D in _meshes(_goods(kind, Pack.RARITY_RARE)):
			var part := String(mesh.name)
			assert_true(fittings.has(part) or PackGoodsBody.SKINS.has(part) or PackGoodsBody.GLASSES.has(part),
				"%s: %s ohne Haut" % [kind, part])

func test_rarity_colors_the_fittings_and_common_stays_dark() -> void:
	for kind: String in PackGoodsBody.KINDS:
		for rarity in PackGoodsBody.METALS.size():
			var body := _goods(kind, rarity)
			var metal := _part(body, "Beschlag").material_override as ShaderMaterial
			assert_eq(metal.get_shader_parameter("base"), PackGoodsBody.METALS[rarity])
			assert_eq(_part(body, "Schein").visible, rarity > Pack.RARITY_COMMON)
			assert_eq(body.get_node_or_null("Hof") != null, rarity > Pack.RARITY_COMMON)

func test_setup_twice_leaves_one_body() -> void:
	var body := _goods(PackGoodsBody.KIND_SOUL, Pack.RARITY_LEGENDARY)
	body.setup(PackGoodsBody.KIND_NUMBER, Pack.RARITY_COMMON)
	assert_eq(body.get_child_count(), 1)
	assert_not_null(_part(body, "Deck"))

func test_the_gain_scales_every_skin() -> void:
	var body := _goods(PackGoodsBody.KIND_MODULE, Pack.RARITY_EPIC)
	var metal := _part(body, "Beschlag").material_override as ShaderMaterial
	var rest: float = metal.get_shader_parameter("gain")
	body.set_gain(1.5)
	assert_almost_eq(float(metal.get_shader_parameter("gain")), rest * 1.5, 0.001)
	body.set_gain(1.0)
	assert_almost_eq(float(metal.get_shader_parameter("gain")), rest, 0.001)
