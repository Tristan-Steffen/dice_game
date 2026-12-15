extends GutTest
## Der Katalog der STATIONEN (Plan docs/plan_stationen.md, Abschnitt 6).

func test_nine_stations() -> void:
	assert_eq(Station.all().size(), 9)
	assert_eq(Station.IDS.size(), 9)

func test_each_has_name_tint_slots_key_and_text() -> void:
	var names := {}
	var glyphs := {}
	for s in Station.all():
		assert_ne(s.display_name, "", s.id)
		assert_ne(s.key_word, "", s.id)
		assert_ne(s.description, "", s.id)
		assert_ne(s.cost_text, "", s.id)
		assert_eq(s.glyph.length(), 2, s.id)
		assert_true(s.slots >= 0 and s.slots <= Station.MAX_SLOTS, s.id)
		assert_gt(s.tint.a, 0.0)
		assert_false(names.has(s.display_name))
		assert_false(glyphs.has(s.glyph))
		names[s.display_name] = true
		glyphs[s.glyph] = true

func test_slot_counts_follow_the_plan() -> void:
	assert_eq(Station.by_id(Station.FUSER).slots, 3)
	assert_eq(Station.by_id(Station.RESHAPER).slots, 2)
	assert_eq(Station.by_id(Station.DISCHARGER).slots, 3)
	assert_eq(Station.by_id(Station.SOULFORGE).slots, 0)
	assert_eq(Station.by_id(Station.COPIER).slots, 1)

func test_view_is_plain_values() -> void:
	var v := Station.view(Station.COPIER)
	assert_eq(String(v["name"]), "Kopierer")
	assert_eq(int(v["slots"]), 1)
	assert_true(Station.view("").is_empty())
	assert_true(Station.view("gibtsnicht").is_empty())
