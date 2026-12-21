extends GutTest
## Tier-1-Tests des Gravur-Datensatzes (Kategorien, Materialien, Sonderposten).

func test_all_returns_specials_and_materials():
	# Pointer + 7 Material-Gravuren.
	assert_eq(Engraving.all().size(), 8)

## Die sechs Zahl-Verben sind mit der Serienschaltung gestorben: eine Zahl-Zelle
## im Prägenetz ist ein nackter Bonus, kein Archetyp.
func test_no_number_archetype_is_left():
	for engraving in Engraving.all():
		assert_ne(engraving.category, Engraving.CATEGORY_NUMBER,
			"toter Zahl-Archetyp lebt noch: %s" % engraving.id)

func test_the_dead_archetypes_are_gone():
	var dead := ["file_down", "averaging", "straighten", "sandpaper", "punch",
		"blueprint", "notch", "overpressure", "polish", "chisel", "grindstone",
		"growth"]
	for engraving in Engraving.all():
		assert_false(dead.has(engraving.id), "toter Archetyp lebt noch: %s" % engraving.id)

func test_no_engraving_targets_the_edges_anymore():
	for engraving in Engraving.all():
		assert_false(engraving.id.begins_with("edge_"), "keine Kanten-Gravur mehr: %s" % engraving.id)
	var dice_ids: Array[String] = []
	for engraving in Engraving.all():
		if engraving.category == Engraving.CATEGORY_DICE:
			dice_ids.append(engraving.id)
	assert_eq(dice_ids, [Engraving.POINTER] as Array[String], "nur der Pointer")

func test_all_ids_are_unique():
	var seen := {}
	for engraving in Engraving.all():
		assert_false(seen.has(engraving.id), "doppelte id: %s" % engraving.id)
		seen[engraving.id] = true

func test_every_engraving_has_filled_metadata():
	for engraving in Engraving.all():
		assert_ne(engraving.id, "", "id fehlt")
		assert_ne(engraving.display_name, "", "display_name fehlt bei %s" % engraving.id)
		assert_ne(engraving.description, "", "description fehlt bei %s" % engraving.id)
		assert_true(engraving.category in [Engraving.CATEGORY_NUMBER, Engraving.CATEGORY_MATERIAL, Engraving.CATEGORY_DICE],
			"bekannter kind bei %s" % engraving.id)

func test_material_engravings_use_the_material_id():
	var material_ids := {}
	for engraving in Engraving.all():
		if engraving.category == Engraving.CATEGORY_MATERIAL and not Engraving.is_special_id(engraving.id):
			assert_true(DieMaterial.is_valid_id(engraving.id), "%s ist eine Material-id" % engraving.id)
			material_ids[engraving.id] = true
	assert_eq(material_ids.size(), DieMaterial.all().size(), "je Material genau ein Engraving")

func test_factory_id_matches_constant():
	assert_eq(Engraving.pointer_engraving().id, Engraving.POINTER)

func test_by_id_finds_every_archetype():
	for engraving in Engraving.all():
		assert_not_null(Engraving.by_id(engraving.id), "by_id findet %s" % engraving.id)
	assert_null(Engraving.by_id("gibt_es_nicht"))

func test_the_only_special_is_the_pointer():
	assert_eq(Engraving.SPECIAL_IDS, [Engraving.POINTER], "der einzige Gravur-Sonderposten")
	assert_eq(Engraving.pointer_engraving().material_id(), "", "der Pointer belegt kein Material")
	assert_null(Engraving.by_id("doping"))

func test_quartz_is_rare():
	assert_eq(Engraving.MATERIAL_RARITY[DieMaterial.QUARTZ], Engraving.Rarity.RARE)

func test_rarity_name_is_german():
	assert_eq(Engraving.rarity_name(Engraving.Rarity.COMMON), "häufig")
	assert_eq(Engraving.rarity_name(Engraving.Rarity.UNCOMMON), "ungewöhnlich")
	assert_eq(Engraving.rarity_name(Engraving.Rarity.RARE), "selten")
	assert_eq(Engraving.rarity_name(Engraving.Rarity.EPIC), "episch")
	assert_eq(Engraving.rarity_name(Engraving.Rarity.LEGENDARY), "legendär")

func test_every_material_has_a_rarity_entry():
	# Eine fehlende Zeile ist ein stiller Fallback - der Lichtsaum läge falsch.
	for material in DieMaterial.all():
		assert_true(Engraving.MATERIAL_RARITY.has(material.id),
			"MATERIAL_RARITY kennt %s" % material.id)
