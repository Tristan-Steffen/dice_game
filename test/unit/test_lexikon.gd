extends GutTest
## Lexikon: Vollständigkeit des Katalogs, Ziel-Treue der Oberflächenformen und
## der Matcher (Flexion, Längste-zuerst, Wortgrenzen, Selbstverweis).

## Der Katalog wird mit allen Mechaniken geprüft, auch den geparkten.
func before_each() -> void:
	BarRule.ENABLED = true
	SideBet.ENABLED = true
	ExpansionRig.ENABLED = true
	Prestige.ENABLED = true
	RunOffer.ENABLED = true

func after_each() -> void:
	Prestige.ENABLED = false
	RunOffer.ENABLED = false
	BarRule.ENABLED = false
	SideBet.ENABLED = false
	ExpansionRig.ENABLED = false

## Geparkte Mechaniken haben weder Eintrag noch Verweis.
func test_parked_mechanics_are_silent() -> void:
	BarRule.ENABLED = false
	SideBet.ENABLED = false
	ExpansionRig.ENABLED = false
	Prestige.ENABLED = false
	RunOffer.ENABLED = false
	assert_true(Lexikon.ids_in_category(Lexikon.CAT_REGELN).is_empty())
	for id in [Lexikon.REGEL, Lexikon.EXPANSION, Lexikon.PATCH, Lexikon.ANSAGE, Lexikon.NEBENWETTE,
			Lexikon.PRESTIGE, Lexikon.FREIWURF, Lexikon.VERSICHERUNG, Lexikon.ZUGABE]:
		assert_true(Lexikon.parked(id))
		assert_false(Lexikon.has_entry(id), id)
	assert_true(Lexikon.ids_in_category(Lexikon.CAT_EXPANSIONS).is_empty())
	assert_false(Lexikon.linkify("Expansions und Nebenwetten").contains("[url"))
	assert_true(Lexikon.has_entry(Lexikon.ETAPPE))
	ExpansionRig.ENABLED = true
	assert_true(Lexikon.has_entry(Lexikon.EXPANSION), "der Schalter baut den Katalog neu")

# --- Vollständigkeit ---------------------------------------------------------

func test_every_concept_has_entry() -> void:
	for id in Lexikon.CONCEPT_IDS:
		assert_true(Lexikon.has_entry(id), "Konzept ohne Eintrag: %s" % id)


func test_every_begriff_entry_is_listed_concept() -> void:
	for id in Lexikon.ids_in_category(Lexikon.CAT_BEGRIFFE):
		assert_true(Lexikon.CONCEPT_IDS.has(id),
			"Begriff fehlt in CONCEPT_IDS: %s" % id)


func test_every_charm_has_entry() -> void:
	for charm in Charm.all():
		assert_true(Lexikon.has_entry("charm:%s" % charm.id), charm.id)


func test_every_essence_has_entry() -> void:
	for essence in Essence.all():
		assert_true(Lexikon.has_entry("essence:%s" % essence.id), essence.id)


func test_every_material_has_entry() -> void:
	for material in DieMaterial.all():
		assert_true(Lexikon.has_entry("material:%s" % material.id), material.id)


func test_every_engraving_has_entry() -> void:
	# Spiegel-Gravuren (Material/Sonderposten) lösen als Alias auf.
	for engraving in Engraving.all():
		assert_true(Lexikon.has_entry("engraving:%s" % engraving.id), engraving.id)


func test_every_rule_has_entry() -> void:
	for rule in BarRule.all():
		assert_true(Lexikon.has_entry("rule:%s" % rule.id), rule.id)


func test_entries_carry_title_body_and_known_category() -> void:
	var all: Dictionary = Lexikon.entries()
	for id: String in all:
		var e: Dictionary = all[id]
		var title: String = e["title"]
		var body: String = e["body"]
		var category: String = e["category"]
		assert_false(title.is_empty(), "Titel leer: %s" % id)
		assert_false(body.is_empty(), "Text leer: %s" % id)
		assert_true(Lexikon.CATEGORIES.has(category), "Fremde Kategorie: %s" % id)


func test_mirror_engravings_alias_their_target() -> void:
	var gold: Dictionary = Lexikon.entry("engraving:%s" % DieMaterial.GOLD)
	assert_eq(gold["id"], "material:%s" % DieMaterial.GOLD)
	assert_eq(Lexikon.entry("engraving:%s" % Engraving.POINTER)["id"], Lexikon.POINTER)
	assert_eq(Lexikon.entry(Lexikon.STUFE)["id"], Lexikon.STUFE, "die Stufe ist ein eigener Begriff")


# --- Verweis-Integrität ------------------------------------------------------

func test_every_extra_surface_targets_real_entry() -> void:
	for surface: String in Lexikon.EXTRA_SURFACES:
		var target: String = Lexikon.EXTRA_SURFACES[surface]
		assert_true(Lexikon.has_entry(target),
			"Totes Verweisziel: %s -> %s" % [surface, target])


# --- Matcher -----------------------------------------------------------------

func test_inflections_link_krit() -> void:
	for form in ["Krit", "Krits", "kritet"]:
		var marked := Lexikon.linkify("Ein %s zählt." % form)
		assert_string_contains(marked, "[url=krit]", form)


func test_longest_form_wins() -> void:
	var marked := Lexikon.linkify("Tscherenkow-Krits kosten keine Energie.")
	assert_string_contains(marked, "[url=essence:cherenkov]")
	assert_false(marked.contains("[url=krit]"), "Suffix-Treffer trotz Voll-Kompositum")


func test_word_boundary_blocks_partial_match() -> void:
	var marked := Lexikon.linkify("Der Multiplikator wächst.")
	assert_false(marked.contains("[url=mult]"), "Mult zündet mitten im Wort")


func test_hyphen_compound_links_suffix() -> void:
	# Der Bindestrich ist keine Wortgrenze: "Gold-Seite" trifft das Gold.
	var marked := Lexikon.linkify("+$1 je ausgelöster Gold-Seite dieser Nahme.")
	assert_string_contains(marked, "[url=material:gold]")


func test_no_self_link_on_own_page() -> void:
	var body: String = Lexikon.entry(Lexikon.KRIT)["body"]
	var marked := Lexikon.linkify(body, Lexikon.KRIT)
	assert_false(marked.contains("[url=krit]"), "Selbstverweis auf eigener Seite")
	# Fremde Verweise bleiben - der Krit-Text nennt den Mult mit Absicht.
	assert_string_contains(marked, "[url=mult]")


func test_decorate_colors_without_links() -> void:
	var marked := Lexikon.decorate("Jede Gravur zahlt Energie.")
	assert_string_contains(marked, "[color=#")
	assert_false(marked.contains("[url="), "decorate darf keine Klicks anbieten")


func test_url_tags_balanced() -> void:
	for id in [Lexikon.ENERGIE, Lexikon.GRAVUR, Lexikon.REGEL]:
		var body: String = Lexikon.entry(id)["body"]
		var marked := Lexikon.linkify(body)
		assert_eq(marked.count("[url="), marked.count("[/url]"), id)


## Ein Wort mit Bindestrich verlinkt trotzdem: der Bindestrich ist keine
## Wortgrenze, sonst bliebe die halbe Klauselprosa stumm.
func test_a_hyphenated_keyword_still_links() -> void:
	assert_true(Lexikon.has_entry(Lexikon.SERIE))
	assert_string_contains(Lexikon.linkify("Zwei Operatoren-Stempel"), "[url=operator]")
	assert_string_contains(Lexikon.linkify("Etappen-Ende"), "[url=etappe]")


func test_glyph_surface_links_energie() -> void:
	var marked := Lexikon.linkify("Kostet 1 ⚡ je Stufe.")
	assert_string_contains(marked, "[url=energie]")


func test_bracket_armored_before_tagging() -> void:
	var marked := Lexikon.linkify("Ein [Test] mit Energie.")
	assert_string_contains(marked, "[lb]Test]")


func test_every_part_has_entry_with_its_effect_and_meta() -> void:
	for part in ComboPart.all():
		var e := Lexikon.entry("part:%s" % part.id)
		assert_false(e.is_empty(), part.id)
		assert_eq(e.get("category", ""), Lexikon.CAT_MODULE)
		var body := String(e.get("body", ""))
		assert_string_contains(body, part.description)
		assert_false(body.contains("Phase:"), part.id)
		assert_false(body.contains("Erhältlich:"), part.id)
		assert_eq(body.contains("Stufe I bis V:"), part.has_levels(), part.id)
		var meta := String(e.get("meta", ""))
		assert_string_starts_with(meta, part.rarity_name())
		assert_eq(meta.contains("Schwarzmarkt"), part.secret, part.id)
	assert_eq(Lexikon.ids_in_category(Lexikon.CAT_MODULE).size(), ComboPart.all().size())


func test_part_names_link_to_their_entry() -> void:
	assert_string_contains(Lexikon.linkify("Ein Relais."), "[url=part:%s]" % ComboPart.RELAY)


func test_every_concept_has_a_one_sentence_summary() -> void:
	for id in Lexikon.CONCEPT_IDS:
		var s := Lexikon.summary(id)
		assert_ne(s, "", "Hover-Satz fehlt: %s" % id)
		assert_false(s.contains("\n"), "ein Satz, keine Zeilen: %s" % id)

func test_item_summary_is_its_effect_line() -> void:
	var charm := Charm.spotlight()
	assert_eq(Lexikon.summary("charm:%s" % charm.id), charm.description)

func test_rampenlicht_in_the_charm_text_links_the_concept() -> void:
	assert_string_contains(Lexikon.linkify(Charm.spotlight().description),
		"[url=%s]" % Lexikon.RAMPENLICHT)


func test_the_run_terms_have_entries() -> void:
	for id in [Lexikon.ETAPPE, Lexikon.BALKEN, Lexikon.ABSCHNITT, Lexikon.MENGE, Lexikon.AUFSTIEG, Lexikon.LEVEL, Lexikon.ZIEL, Lexikon.LAUFZIEL, Lexikon.ANGEBOT, Lexikon.AUSBAU, Lexikon.PRESTIGE, Lexikon.STARTKOSTEN, Lexikon.STARTSATZ, Lexikon.FREIWURF, Lexikon.VERSICHERUNG, Lexikon.ZUGABE, Lexikon.REGEL, Lexikon.BEENDEN, Lexikon.TRESOR,
			Lexikon.BEUTE,
			Lexikon.EXPANSION, Lexikon.PATCH, Lexikon.FIRMWARE, Lexikon.SELTENHEIT, Lexikon.PATCH_FELD,
			Lexikon.SCHULDEN, Lexikon.ANSAGE]:
		assert_true(Lexikon.has_entry(id), id)

## Seit den Vierteln hat der Lauf ein Ende, und kein erstes Ziel öffnet mehr etwas.
func test_no_entry_speaks_of_the_endless_run() -> void:
	for id in Lexikon.CONCEPT_IDS:
		var text := Lexikon.summary(id) + String(Lexikon.entry(id)["body"])
		for dead: String in ["ohne Ende", "erste Ziel", "ersten erreichten Ziel", "spätere Ziel", "Nächstes Ziel"]:
			assert_false(text.contains(dead), "%s: „%s“" % [id, dead])

func test_every_expansion_has_an_entry_with_its_rule() -> void:
	for e in Expansion.all():
		var entry := Lexikon.entry("expansion:%s" % e.id)
		assert_false(entry.is_empty(), e.id)
		assert_string_contains(String(entry["body"]), e.rule)
		assert_string_contains(String(entry["body"]), "Firmware:")
	assert_eq(Lexikon.ids_in_category(Lexikon.CAT_EXPANSIONS).size(), Expansion.IDS.size())
	assert_string_contains(Lexikon.linkify("Mit Prognose."), "[url=expansion:prognose]")

func test_the_station_is_gone_from_the_lexikon() -> void:
	assert_false(Lexikon.has_entry("station"))
	assert_false(Lexikon.has_entry("muenze"))
	assert_false(Lexikon.CATEGORIES.has("Stationen"))
	assert_false(String(Lexikon.entry(Lexikon.PRESSE).get("body", "")).contains("Dock"),
		"die Presse kennt kein Dock")

func test_the_loot_entries_link_their_words() -> void:
	assert_string_contains(Lexikon.linkify("In der Ziel-Etappe."), "[url=%s]" % Lexikon.ZIEL)
	assert_string_contains(Lexikon.linkify("Die Beute liegt in der Grube."), "[url=%s]" % Lexikon.BEUTE)
	for word: String in ["Viertel", "Vierteln", "Viertelziel", "Ziel"]:
		assert_string_contains(Lexikon.linkify("Das %s zählt." % word), "[url=%s]%s" % [Lexikon.ZIEL, ""], word)
	assert_string_contains(Lexikon.linkify("Das Laufziel zählt."), "[url=%s]" % Lexikon.LAUFZIEL)
	var quarter := String(Lexikon.entry(Lexikon.ZIEL)["body"])
	assert_string_contains(quarter, "%d Viertel zu je %d Etappen" % [Stage.QUARTERS, Stage.STAGES_PER_GOAL])
	assert_string_contains(quarter, "Level %d" % Stage.LEVELS_PER_GOAL)
	for factor in Stage.QUARTER_FACTOR:
		assert_string_contains(quarter, BigNumber.factor(factor, 2))
	assert_string_starts_with(String(Lexikon.entry(Lexikon.LAUFZIEL)["body"]), "%d Level" % Stage.RUN_GOAL)
	assert_string_contains(String(Lexikon.entry(Lexikon.ETAPPE)["body"]), "nach Etappe %d ist der Lauf zu Ende" % Stage.LAST_STAGE)
	assert_string_contains(String(Lexikon.entry(Lexikon.STARTKOSTEN)["body"]), BigNumber.factor(Prestige.start_scale(1)))
	assert_string_contains(String(Lexikon.entry(Lexikon.PRESTIGE)["body"]), "Level 20 gibt 40")
	for set_id in StartSet.ids():
		assert_string_contains(String(Lexikon.entry(Lexikon.STARTSATZ)["body"]), String(StartSet.CATALOG[set_id]["text"]))
	assert_string_contains(String(Lexikon.entry(Lexikon.ABSCHNITT)["body"]), "höchstens %d" % Stage.MAX_SECTIONS)
	assert_string_contains(String(Lexikon.entry(Lexikon.AUFSTIEG)["body"]), StageText.percent(Stage.rise_at(1)))

## Die Einträge nennen die Zahl des gespeicherten Wegs; ihre id ist der Schlüssel des Wegs.
func test_an_upgraded_thing_speaks_with_its_own_number() -> void:
	for key in ItemPath.keys():
		assert_true(Lexikon.has_entry(key), key)
	assert_true(Lexikon.set_paths({"charm:house_joker": 2, "essence:halogen": 1}))
	assert_eq(Lexikon.entry("charm:house_joker")["body"], "+14 Mult.")
	assert_eq(Lexikon.entry("essence:halogen")["body"], "+9 Mult.")
	assert_false(Lexikon.set_paths({"charm:house_joker": 2, "essence:halogen": 1}), "derselbe Stand baut nichts neu")
	Lexikon.set_paths({"charm:spotlight": 2})
	assert_string_contains(String(Lexikon.entry(Lexikon.RAMPENLICHT)["body"]), "+12 Basispunkte und +4 Mult")
	Lexikon.set_paths({})
	assert_eq(Lexikon.entry("charm:house_joker")["body"], Charm.house_joker().description)
	assert_string_contains(String(Lexikon.entry(Lexikon.RAMPENLICHT)["body"]), "+5 Basispunkte und +2 Mult")

## Gestorbene Mechaniken stehen in keinem Eintrag.
func test_no_entry_names_dead_mechanics() -> void:
	var dead := RegEx.create_from_string("(?i)\\b(gems?|boss(e|en|es)?|akte?|endlos|sieg|topf|hebung(en)?|sofortgewinn|gewinntafel|durchgang|ein doppel|balken-regel|chance auf ein)\\b")
	for id: String in Lexikon.entries():
		var hit := dead.search(String(Lexikon.entry(id)["body"]) + " " + Lexikon.summary(id))
		assert_null(hit, "%s nennt %s" % [id, hit.get_string() if hit != null else ""])

func test_no_entry_names_the_dead_bundles() -> void:
	for id: String in Lexikon.entries():
		var body := String(Lexikon.entry(id)["body"])
		for word in ["Bündel", "KASSE", "HAUPTGEWINN", "Kolossal"]:
			assert_false(body.contains(word), "%s nennt %s" % [id, word])

# --- Kapitel des Bandes --------------------------------------------------------

func _assert_chapters_complete() -> void:
	var seen := {}
	for category in Lexikon.CATEGORIES:
		for id in Lexikon.chapter_ids(category):
			assert_false(seen.has(id), "doppelt: %s" % id)
			assert_eq(String(Lexikon.entries()[id]["category"]), category, id)
			seen[id] = true
	for id: String in Lexikon.entries():
		assert_true(seen.has(id), "fehlt auf dem Band: %s" % id)

func test_every_entry_is_in_exactly_one_chapter() -> void:
	_assert_chapters_complete()
	BarRule.ENABLED = false
	SideBet.ENABLED = false
	ExpansionRig.ENABLED = false
	_assert_chapters_complete()
	assert_true(Lexikon.chapter_ids(Lexikon.CAT_EXPANSIONS).is_empty())
	assert_false(Lexikon.chapter_ids(Lexikon.CAT_BEGRIFFE).has(Lexikon.PATCH))

func test_groups_cover_every_concept_once() -> void:
	var grouped: Array[String] = []
	for group: Array in Lexikon.CONCEPT_GROUPS:
		for id: String in group[1]:
			assert_false(grouped.has(id), "doppelt: %s" % id)
			grouped.append(id)
	for id in Lexikon.CONCEPT_IDS:
		assert_true(grouped.has(id), "ohne Gruppe: %s" % id)
	assert_eq(grouped.size(), Lexikon.CONCEPT_IDS.size())

func test_goods_are_ordered_by_rarity_then_title() -> void:
	for category in [Lexikon.CAT_CHARMS, Lexikon.CAT_ESSENZEN, Lexikon.CAT_MODULE]:
		var ids := Lexikon.chapter_ids(category)
		for i in range(1, ids.size()):
			var a := Lexikon.entry(ids[i - 1])
			var b := Lexikon.entry(ids[i])
			assert_true(a["rarity"] < b["rarity"] or (a["rarity"] == b["rarity"] and a["title"] <= b["title"]),
				"%s vor %s" % [ids[i - 1], ids[i]])

func test_entries_carry_meta_and_rarity() -> void:
	var goods := [Lexikon.CAT_CHARMS, Lexikon.CAT_ESSENZEN, Lexikon.CAT_MODULE]
	for id: String in Lexikon.entries():
		var e := Lexikon.entry(id)
		assert_ne(String(e["meta"]), "", id)
		assert_between(int(e["rarity"]), 0 if e["category"] in goods else -1, Pack.RARITY_LEGENDARY, id)
		if int(e["rarity"]) >= 0:
			assert_string_starts_with(String(e["meta"]), Pack.rarity_name(e["rarity"]))
		for word in ["Seltenheit:", "Schwarzmarktware", "Phase:", "Erhältlich:", "Zahl-Gravur,", "Regel."]:
			assert_false(String(e["body"]).contains(word), "%s: %s" % [id, word])

# --- Stempel, Pakete, Geld ------------------------------------------------------

func test_the_stamps_stand_in_belt_order() -> void:
	var want: Array[String] = ["stamp:normal", "stamp:breit", "stamp:hoch", "stamp:material"]
	for key: String in Pack.SPECIAL_ROLL_WEIGHTS:
		want.append("stamp:pointer" if key == Pack.SPECIAL_ENGRAVING else "stamp:%s" % key)
	want.append("stamp:formen")
	assert_eq(Lexikon.chapter_ids(Lexikon.CAT_STEMPEL), want)

func test_every_stamp_has_a_deterministic_sample() -> void:
	for id in Lexikon.chapter_ids(Lexikon.CAT_STEMPEL):
		var a := Lexikon.stamp_pack(id)
		if id == "stamp:formen":
			assert_null(a)
			continue
		assert_not_null(a, id)
		var b := Lexikon.stamp_pack(id)
		assert_eq(Pack.info_body(a), Pack.info_body(b), id)
		assert_eq(a.charges, b.charges, id)
		if a.stamp != null:
			assert_eq(a.stamp.shape_id, b.stamp.shape_id, id)
			assert_eq(a.stamp.cells, b.stamp.cells, id)
		else:
			assert_true(a.is_catalyst(), id)
		var rarity := int(Lexikon.entry(id)["rarity"])
		if rarity >= 0:
			assert_eq(a.rarity, rarity, id)
	for id in ["", "engraving", "stamp:engraving", "stamp:quatsch", Pack.CATALYST_GROUND, "charm:pendulum"]:
		assert_null(Lexikon.stamp_pack(id), id)

func test_stamp_texts_carry_no_open_placeholder() -> void:
	for category in [Lexikon.CAT_STEMPEL, Lexikon.CAT_PAKETE]:
		for id in Lexikon.chapter_ids(category):
			var body := String(Lexikon.entry(id)["body"])
			assert_false(body.contains("%"), "%s: %s" % [id, body])
			assert_false(body.contains(".."), "%s: %s" % [id, body])

func test_the_packs_stand_in_sort_order() -> void:
	var want: Array[String] = []
	for sort: String in CardPack.SORTS:
		want.append("pack:%s" % sort)
	want.append("pack:module")
	assert_eq(Lexikon.chapter_ids(Lexikon.CAT_PAKETE), want)
	assert_string_contains(String(Lexikon.entry("pack:special")["body"]), "von selten bis legendär")
	assert_string_contains(String(Lexikon.entry("pack:module")["body"]), "von gewöhnlich bis episch")

func test_ordinary_words_do_not_link() -> void:
	for word in ["Normal", "Breit", "Hoch", "Formen", "Zahlen", "Zwilling", "Spiegel", "Raster"]:
		assert_false(Lexikon.linkify("Das Wort %s steht hier." % word).contains("[url"), word)
	assert_string_contains(Lexikon.linkify("Ein Stempel."), "[url=%s]" % Lexikon.KARTE)
	assert_string_contains(Lexikon.linkify("Ein Paket."), "[url=%s]" % Lexikon.PAKET)
	assert_string_contains(Lexikon.linkify("Ein Pointer."), "[url=%s]" % Lexikon.POINTER)
	assert_string_contains(Lexikon.linkify("Ein Material."), "[url=%s]" % Lexikon.MATERIAL)
	assert_string_contains(Lexikon.linkify("Der Verdoppler."), "[url=stamp:%s]" % StampNet.OP_DOUBLER)
	assert_string_contains(Lexikon.linkify("Zwei Essenz-Pakete."), "[url=pack:%s]" % CardPack.SORT_SOUL)

func test_money_is_a_concept() -> void:
	assert_string_contains(Lexikon.linkify("Etappenende: Geld +20 %."), "[url=%s]" % Lexikon.GELD)
	assert_string_contains(String(Lexikon.entry(Lexikon.GELD)["body"]), "$%d" % GameRun.START_MONEY)
