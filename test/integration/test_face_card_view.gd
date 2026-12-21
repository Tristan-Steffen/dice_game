extends GutTest
## Die SEITEN-AUSKUNFT: zwei Fächer - Zahl und Material - und jede Wertungsart in
## ihrer Grubenfarbe.

var card: FaceCardView

func before_each() -> void:
	card = FaceCardView.new()
	card.size = Vector2(600, 250)
	add_child_autofree(card)

func _die(value: int, material_id := "", level := 1) -> DieDefinition:
	var def := DieDefinition.standard()
	def.faces[0] = value
	if material_id != "":
		def.set_face_material(0, material_id)
		def.levels[0] = level
	return def

func test_every_material_has_its_effect() -> void:
	for material in DieMaterial.all():
		assert_true(FaceCardView.MATERIAL_EFFECTS.has(material.id), material.display_name)

func test_each_scoring_kind_has_its_own_colour() -> void:
	var kinds := [FaceCardView.KIND_BASE, FaceCardView.KIND_MULT, FaceCardView.KIND_CRIT,
		FaceCardView.KIND_MONEY, FaceCardView.KIND_ENERGY]
	for i in kinds.size():
		for j in range(i + 1, kinds.size()):
			var a := FaceCardView.kind_color(kinds[i])
			var b := FaceCardView.kind_color(kinds[j])
			var apart := Vector3(a.r - b.r, a.g - b.g, a.b - b.b).length()
			assert_gt(apart, 0.35, "%s gegen %s" % [kinds[i], kinds[j]])

func test_every_material_has_one_row_per_level() -> void:
	for material in DieMaterial.all():
		assert_eq((FaceCardView.MATERIAL_EFFECTS[material.id] as Array).size(), DieMaterial.MAX_LEVEL,
			material.display_name)

func test_the_rows_read_the_eyes_of_their_face() -> void:
	assert_eq(FaceCardView.material_effect(DieMaterial.GLASS, 1, 193)[0], "×2")
	assert_eq(FaceCardView.material_effect(DieMaterial.GLASS, 3, 193)[0], "×9", "höchste Ziffer")
	assert_eq(FaceCardView.material_effect(DieMaterial.GOLD, 2, 59)[0], "+$14")
	assert_eq(FaceCardView.material_effect(DieMaterial.GOLD, 3, 9999)[0], "+$36")
	assert_eq(FaceCardView.material_effect(DieMaterial.RUBY, 3, 40)[0], "+40")
	assert_eq(FaceCardView.material_effect(DieMaterial.BONE, 2, 100)[0], "+10")
	assert_eq(FaceCardView.material_effect(DieMaterial.AMBER, 3, 40)[0], "+1600")
	assert_true(FaceCardView.material_effect("", 0, 3).is_empty())

func test_two_slots_for_a_full_face() -> void:
	card.show_face(_die(560, DieMaterial.AMBER, 2), 0)
	assert_eq((card.get_node("Zahl/Wert") as Label).text, "560", "die ganze Zahl")
	assert_not_null(card.get_node_or_null("Material/Seite"), "die Würfelseite als Grund")
	assert_eq((card.get_node("Material/Platte/Wert") as Label).text, "+5600", "10 × 560")
	assert_eq((card.get_node("Material/Name") as Label).text, "Bernstein II")
	assert_eq((card.get_node("Material/Platte/Wert") as Label).get_theme_color("font_color"),
		FaceCardView.kind_color(FaceCardView.KIND_BASE), "Bernstein in der Basis-Farbe")
	assert_gt((card.get_node("Material") as Control).position.x, 0.0)

func test_a_plain_face_says_what_is_missing() -> void:
	card.show_face(_die(3), 0)
	assert_not_null(card.get_node_or_null("Material/Ohne"))

func test_only_a_change_rebuilds() -> void:
	var def := _die(5, DieMaterial.RUBY)
	card.show_face(def, 0)
	var slot := card.get_node("Zahl")
	card.show_face(def, 0)
	assert_same(card.get_node("Zahl"), slot)
	card.show_face(null, -1)
	assert_eq(card.get_child_count(), 0, "ohne Seite leer")

func test_a_tall_card_stacks_its_slots_as_rows() -> void:
	card.size = Vector2(358, 507)
	card.show_face(_die(1154, DieMaterial.GLASS, 1), 0)
	var last := 0.0
	for slot_name in ["Zahl", "Material"]:
		var slot := card.get_node(slot_name) as Control
		assert_almost_eq(slot.size.x, card.size.x, 0.01, "%s über die volle Breite" % slot_name)
		assert_gte(slot.position.y, last, "%s darunter" % slot_name)
		last = slot.position.y + slot.size.y
	assert_lte(last, card.size.y + 0.01)
	assert_eq((card.get_node("Material/Wert") as Label).text, "×2")

func test_every_material_has_a_baked_face_per_level() -> void:
	for material in DieMaterial.all():
		for level in range(1, DieMaterial.MAX_LEVEL + 1):
			assert_not_null(FaceCardView.face_texture(material.id, level), "%s Stufe %d" % [material.id, level])
		assert_ne(FaceCardView.face_texture(material.id, 1), FaceCardView.face_texture(material.id, 3))
