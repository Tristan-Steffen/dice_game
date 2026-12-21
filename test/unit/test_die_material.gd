extends GutTest
## Tier-1-Tests des DieMaterial-Datensatzes und der Registrierung (all) -
## analog zu test_charm/test_engraving: Vollständigkeit, eindeutige ids, gefüllte
## Anzeigefelder und die Auflösungs-Helfer (by_id/is_valid_id/tint_for).

func test_all_returns_seven_materials():
	# Quarz kam mit den Stufen dazu: es gibt keine Regel „eine je Seite“ mehr.
	assert_eq(DieMaterial.all().size(), 7)
	assert_true(DieMaterial.is_valid_id(DieMaterial.QUARTZ))
	assert_eq(DieMaterial.by_id(DieMaterial.QUARTZ).display_name, "Quarz")

func test_all_ids_are_unique():
	var seen := {}
	for material in DieMaterial.all():
		assert_false(seen.has(material.id), "doppelte id: %s" % material.id)
		seen[material.id] = true

func test_every_material_has_filled_metadata():
	for material in DieMaterial.all():
		assert_ne(material.id, "", "id fehlt")
		assert_ne(material.display_name, "", "display_name fehlt bei %s" % material.id)
		assert_ne(material.description, "", "description fehlt bei %s" % material.id)
		assert_ne(material.short, "", "short fehlt bei %s" % material.id)
		assert_ne(material.tint, Color.WHITE, "eigene Seitenfarbe fehlt bei %s" % material.id)

func test_by_id_resolves_and_rejects():
	assert_eq(DieMaterial.by_id(DieMaterial.RUBY).display_name, "Rubin")
	assert_null(DieMaterial.by_id(""), "NONE ist kein Material")
	assert_null(DieMaterial.by_id("unobtainium"))

func test_is_valid_id():
	assert_true(DieMaterial.is_valid_id(DieMaterial.GLASS))
	assert_false(DieMaterial.is_valid_id(""))
	assert_false(DieMaterial.is_valid_id("chisel"), "Ätzungs-ids sind keine Material-ids")

func test_tint_for_falls_back_to_white():
	assert_eq(DieMaterial.tint_for(""), Color.WHITE, "keine Seite ohne Material wird eingefärbt")
	assert_ne(DieMaterial.tint_for(DieMaterial.GOLD), Color.WHITE)

func test_signature_profiles_reflect_the_material_names():
	assert_gt(DieMaterial.gold().metallic, 0.0, "Gold ist Metall")
	assert_gt(DieMaterial.bone().roughs.x, 0.7, "Knochen bleibt matt")
	assert_lt(DieMaterial.ruby().roughs.z, DieMaterial.ruby().roughs.x, "Rubin wird geschliffen")

# --- Hover-Erklärzeilen ---------------------------------------------------------

func test_face_hint_is_the_short_name_and_effect():
	var amber := DieMaterial.amber()
	var hint := DieMaterial.face_hint(DieMaterial.AMBER)
	assert_eq(hint, "%s: %s" % [amber.display_name, amber.short], "«Name»: Kurzwirkung")
	assert_false(hint.contains(amber.description), "nicht die lange Wirkungszeile")

func test_short_hints_stay_short():
	# Kern der Änderung: die Hover-Zeilen sind knapp (keine langen Sätze mehr).
	for material in DieMaterial.all():
		assert_lt(DieMaterial.face_hint(material.id).length(), 40,
			"Seiten-Kurzhinweis zu lang bei %s" % material.id)

func test_every_material_has_a_text_per_level():
	for material in DieMaterial.all():
		assert_eq(material.shorts.size(), DieMaterial.MAX_LEVEL, "Kurzwirkungen je Stufe bei %s" % material.id)
		assert_eq(material.descriptions.size(), DieMaterial.MAX_LEVEL, "Beschreibungen je Stufe bei %s" % material.id)
		for level in range(1, DieMaterial.MAX_LEVEL + 1):
			assert_ne(material.short_for(level), "", "%s Stufe %d ohne Kurzwirkung" % [material.id, level])
			assert_ne(material.description_for(level), "", "%s Stufe %d ohne Beschreibung" % [material.id, level])
		assert_ne(material.short_for(1), material.short_for(2), "Stufe 2 wirkt anders bei %s" % material.id)
		assert_ne(material.short_for(2), material.short_for(3), "Stufe 3 wirkt anders bei %s" % material.id)

func test_short_for_clamps_to_the_levels():
	var ruby := DieMaterial.ruby()
	assert_eq(ruby.short_for(1), ruby.short)
	assert_eq(ruby.description_for(1), ruby.description)
	assert_eq(ruby.short_for(0), ruby.short, "auch ohne gesetzte Stufe gilt Stufe 1")
	assert_eq(ruby.short_for(2), "+10 Mult")
	assert_eq(ruby.short_for(9), ruby.short_for(DieMaterial.MAX_LEVEL))

func test_names_carry_the_level():
	var ruby := DieMaterial.ruby()
	assert_eq(ruby.name_for(1), "Rubin")
	assert_eq(ruby.name_for(2), "Rubin II")
	assert_eq(ruby.name_for(3), "Rubin III")

func test_face_hint_names_the_level():
	var ruby := DieMaterial.ruby()
	assert_eq(DieMaterial.face_hint(DieMaterial.RUBY, 3), "Rubin III: %s" % ruby.short_for(3))
	assert_eq(DieMaterial.face_hint(DieMaterial.RUBY, 2), "Rubin II: +10 Mult")
	assert_eq(DieMaterial.face_hint(DieMaterial.RUBY, 1), "%s: %s" % [ruby.display_name, ruby.short],
		"Stufe 1 bleibt die schlichte Namenszeile")
	assert_eq(DieMaterial.face_hint("", DieMaterial.MAX_LEVEL), "", "ohne Material nichts")

func test_high_level_hints_stay_short():
	for material in DieMaterial.all():
		for level in [2, 3]:
			assert_lt(DieMaterial.face_hint(material.id, level).length(), 45,
				"Kurzhinweis zu lang bei %s Stufe %d" % [material.id, level])

func test_every_level_has_its_own_colour():
	for material in DieMaterial.all():
		assert_eq(DieMaterial.tint_for(material.id, 1), material.tint)
		assert_ne(material.tint_at(2), material.tint_at(1), "%s: Stufe 2 eigene Farbe" % material.id)
		assert_ne(material.tint_at(3), material.tint_at(2), "%s: Stufe 3 eigene Farbe" % material.id)

func test_hints_are_empty_without_a_material():
	assert_eq(DieMaterial.face_hint(""), "", "keine Seite ohne Material erklärt sich")
	assert_eq(DieMaterial.face_hint("unobtainium"), "")
