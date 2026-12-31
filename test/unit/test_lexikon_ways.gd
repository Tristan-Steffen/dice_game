extends GutTest
## Das Lexikon ohne Prestige: der Begriff AUSBAU, die Richtungen im Fach, stumme alte Wege.

func after_each() -> void:
	Prestige.ENABLED = false
	Lexikon.set_paths({})

func test_the_entry_ausbau_says_what_it_is_where_it_is_sold_and_when_it_is_lost() -> void:
	var entry := Lexikon.entry(Lexikon.AUSBAU)
	var body := String(entry["body"])
	for word: String in ["Regal", "nur EINE", "Seltenheit", "◇◇", "◆", "die Hälfte von Charm und Ausbau", "ist der Ausbau weg"]:
		assert_string_contains(body, word)
	for word: String in ["Nach einem Lauf", "Wahlen", "Meister", "▮"]:
		assert_false(body.contains(word), word)
	var linked := Lexikon.linkify(body, Lexikon.AUSBAU)
	for id: String in [Lexikon.LADEN, Lexikon.CHARM, Lexikon.SELTENHEIT]:
		assert_string_contains(linked, "[url=%s]" % id)
	assert_true(Lexikon.CONCEPT_GROUPS.any(func(group: Array) -> bool: return group[0] == "Laden" and Lexikon.AUSBAU in group[1]))
	assert_string_contains(Lexikon.linkify("zwei Richtungen"), "[url=%s]" % Lexikon.AUSBAU)
	assert_string_contains(Lexikon.summary(Lexikon.AUSBAU), "Regal")

func test_no_entry_speaks_of_the_old_paths_without_prestige() -> void:
	var old := RegEx.create_from_string("Meisterschritt|Meister ◆|▮|▯|voll ausgebaut|Nach einem Lauf")
	for id: String in Lexikon.entries():
		var hit := old.search(String(Lexikon.entry(id)["body"]) + " " + Lexikon.summary(id))
		assert_null(hit, "%s: %s" % [id, hit.get_string() if hit != null else ""])
	assert_false(Lexikon.linkify("Die Wahlen.").contains("[url"))
	Prestige.ENABLED = true
	assert_string_contains(String(Lexikon.entry(Lexikon.AUSBAU)["body"]), "Nach einem Lauf")
	assert_string_contains(Lexikon.linkify("Die Wahlen."), "[url=%s]" % Lexikon.AUSBAU)

func test_saved_paths_are_silent_without_prestige() -> void:
	Lexikon.set_paths({"charm:house_joker": 2, "charm:spotlight": 2})
	assert_eq(Lexikon.path_step("charm:house_joker"), 0)
	assert_eq(Lexikon.entry("charm:house_joker")["body"], Charm.house_joker().description)
	assert_string_contains(String(Lexikon.entry(Lexikon.RAMPENLICHT)["body"]), "+5 Basispunkte und +2 Mult")
	Prestige.ENABLED = true
	assert_eq(Lexikon.entry("charm:house_joker")["body"], "+14 Mult.")

## Das Fach eines Charms auf dem Band: [Marken-Labels, alle LexikonText-Quellen].
func _drawer(id: String, owned: Dictionary) -> Dictionary:
	var view := LexikonBandView.new()
	add_child_autofree(view)
	view.size = Vector2(LexikonBand.WIDTH, 30.0) * LexikonBand.PX
	view.set_rows(LexikonBand.rows(id))
	view.set_view(float(view.rows[LexikonBand.index_of(view.rows, id) + 1]["v"]) - 1.0)
	view.set_owned(owned)
	return _read(view)

func _read(view: LexikonBandView) -> Dictionary:
	var marks := {}
	var texts: Array[String] = []
	for index: int in view._shown:
		if view.rows[index]["kind"] != LexikonBand.KIND_DRAWER:
			continue
		for child in (view._shown[index] as Control).get_children():
			if String(child.name).begins_with("Marke_"):
				marks[String(child.name).trim_prefix("Marke_")] = child
			elif child is LexikonText:
				texts.append((child as LexikonText).source)
	return {"marks": marks, "texts": texts, "view": view}

func test_the_drawer_names_both_ways_in_the_colour_of_their_rarity() -> void:
	var drawer := _drawer("charm:house_joker", {"charm:house_joker": true})
	assert_has(drawer["texts"], "+20 Mult (selten)")
	assert_has(drawer["texts"], "Krit ×2 (episch)")
	for key: String in ["mult", "crit"]:
		var mark: Label = drawer["marks"][key]
		assert_eq(mark.text, PathText.MASTER_OPEN)
		assert_ne(mark.modulate, LexikonBandView.OWNED)
	assert_ne((drawer["marks"]["mult"] as Label).modulate, (drawer["marks"]["crit"] as Label).modulate)

func test_the_way_on_the_own_disk_is_full_and_green() -> void:
	var drawer := _drawer("charm:house_joker", {"charm:house_joker": true, CharmWay.JOKER_CRIT: true})
	assert_eq((drawer["marks"]["crit"] as Label).text, PathText.MASTER)
	assert_eq((drawer["marks"]["crit"] as Label).modulate, LexikonBandView.OWNED)
	assert_eq((drawer["marks"]["mult"] as Label).text, PathText.MASTER_OPEN)
	var view: LexikonBandView = drawer["view"]
	view.set_owned({})
	assert_eq((_read(view)["marks"]["crit"] as Label).text, PathText.MASTER_OPEN, "verkauft ist es wieder offen")

func test_a_charm_without_ways_shows_nothing_extra() -> void:
	assert_false(CharmWay.has(Charm.LADYBUG))
	var drawer := _drawer("charm:" + Charm.LADYBUG, {})
	assert_true((drawer["marks"] as Dictionary).is_empty())
	assert_eq((drawer["texts"] as Array).size(), 1)
