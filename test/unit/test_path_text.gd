extends GutTest
## Die Texte unter den Wegen eines Laufs: wirkliche Zahl, Marken, Zeile unter dem Zeiger; ohne Wege bleibt alles beim Alten.

## Die Wege gibt es nur mit Prestige; die Richtungen darunter stellen es wieder ab.
func before_each() -> void:
	Prestige.ENABLED = true

func after_each() -> void:
	PathText.paths = {}
	Prestige.ENABLED = false

func test_what_could_be_upgraded_shows_its_open_steps() -> void:
	var joker := Charm.house_joker()
	assert_eq(PathText.charm_text(joker), joker.description + "\n▯▯▯◇")
	assert_eq(PathText.plain_charm(joker), joker.description)
	assert_eq(PathText.charm_hover(joker), joker.description + "\n▯▯▯◇  Ausbau 0 von 4")
	assert_eq(PathText.essence_hover(Essence.HALOGEN), Essence.by_id(Essence.HALOGEN).description + "\n▯▯◇  Ausbau 0 von 3")
	assert_eq(PathText.essence_short(Essence.HALOGEN), Essence.by_id(Essence.HALOGEN).short)
	assert_eq(PathText.part_hover(ComboPart.relay()), ComboPart.relay().description + "\n▯▯◇  Ausbau 0 von 3")
	assert_eq(ModuleCardView.data_of(ComboPart.relay())["marks"], "▯▯◇")
	assert_eq(PathText.part_note(ComboPart.RELAY), "")

func test_without_a_path_there_are_no_marks() -> void:
	var seen := 0
	for charm in Charm.all():
		if not ItemPath.has(ItemPath.charm(charm.id)):
			assert_eq(PathText.charm_text(charm), charm.description, charm.id)
			assert_eq(PathText.charm_hover(charm), charm.description, charm.id)
			seen += 1
	assert_gt(seen, 0)

func test_the_row_repeats_no_word_of_its_start() -> void:
	assert_eq(PathText.step_words("charm:house_joker"), {"start": "+4 Mult", "steps": ["+8", "+14", "+24"] as Array[String]})
	assert_eq(PathText.step_words("charm:echo_chamber"), {"start": "+1 Auslösung", "steps": ["+2", "+3", "+4"] as Array[String]})
	assert_eq(PathText.step_words("part:relay"), {"start": "gefunden in Stufe I", "steps": ["II", "III"] as Array[String]})
	assert_eq(PathText.step_words("essence:krypton"), {"start": "", "steps": [] as Array[String]})
	assert_eq(PathText.step_words("charm:top_hat"), {"start": "", "steps": [] as Array[String]})

func test_two_numbers_and_changing_sentences_stay_readable() -> void:
	var steps := func(id: String) -> Array: return PathText.step_words("charm:" + id)["steps"]
	assert_eq(steps.call("small_fry"), ["+10, +3", "+18, +5", "+30, +8"])
	assert_eq(steps.call("pendulum"), ["+3 (max. 18)", "+4 (max. 24)", "+5 (max. 30)"])
	assert_eq(steps.call("black_cat"), ["−3 % (max. 40 %)", "−4 % (max. 50 %)"])
	assert_eq(steps.call("equal_grind"), ["5", "4"])
	assert_eq(steps.call("twin_ring"), ["×Paare²"])
	assert_eq(steps.call("snake_eyes"), ["Würfelzahl +1", "+2", "+3"])
	assert_eq(PathText.step_words("charm:full_counter"), {"start": "", "steps": ["+10 Basis außerhalb", "+25"] as Array[String]}, "ohne Ausbau zählt nichts dazu")

## Der ganze Katalog, jeder Schritt: jede Zeile steht und rechnet mit ihrer Zahl.
func test_every_step_of_every_path_reads_well() -> void:
	var one := RegEx.create_from_string("\\+1 Auslösungen")
	var many := RegEx.create_from_string("\\+([2-9]|1\\d) Auslösung(?!en)")
	var nothing := RegEx.create_from_string("(\\+|×|−)\\$?0(?![\\d,])")
	for key in ItemPath.keys():
		var words := PathText.step_words(key)
		assert_eq((words["steps"] as Array).size(), ItemPath.steps(key), key)
		var before := ""
		for step in ItemPath.last(key) + 1:
			var text := ItemPath.text(key, step)
			assert_ne(text, "", "%s %d" % [key, step])
			assert_ne(text, before, "%s %d ändert etwas" % [key, step])
			assert_false(text.contains("³"), "auf der Diskette wie ²: " + text)
			before = text
			if step > 0:
				assert_ne(ItemPath.effect_at(key, step), "", "%s %d" % [key, step])
			var lines: Array = [text, ItemPath.effect_at(key, step), PathText.hover_line(key, step), words["start"]] + words["steps"]
			for line: String in lines:
				var where := "%s %d: %s" % [key, step, line]
				assert_false(line.contains("{") or line.contains("}") or line.contains("  "), where)
				assert_eq(line.count("("), line.count(")"), where)
				assert_null(one.search(line), where)
				assert_null(many.search(line), where)
				assert_null(nothing.search(line), where)
			assert_eq(PathText.marks(key, step).length(), ItemPath.last(key), key)
		for text: String in words["steps"]:
			assert_ne(text, "", key)

## Der Flickenteppich nennt am Exemplar seine übrigen Ladungen, darum eigene Worte.
func test_the_catalogue_starts_with_the_words_of_the_charm() -> void:
	for charm in Charm.all():
		var key := ItemPath.charm(charm.id)
		if ItemPath.has(key) and charm.id != Charm.PATCHWORK_RUG:
			assert_eq(ItemPath.text(key, 0), charm.description, charm.id)

func test_an_upgraded_charm_names_its_number_and_marks() -> void:
	PathText.paths = {"charm:house_joker": 2}
	assert_eq(PathText.charm_text(Charm.house_joker()), "+14 Mult.\n▮▮▯◇")
	assert_eq(PathText.charm_hover(Charm.house_joker()), "+14 Mult.\n▮▮▯◇  Ausbau 2 von 4, vorher +4 Mult")
	PathText.paths = {"charm:house_joker": 4}
	assert_eq(PathText.charm_text(Charm.house_joker()), "+24 Mult, dann Krit ×2.\n▮▮▮◆")

func test_a_path_from_nothing_names_no_before() -> void:
	assert_eq(PathText.hover_line("charm:top_hat", 1), "Ausbau 1 von 1")
	assert_eq(PathText.hover_line("charm:full_counter", 2), "Ausbau 2 von 3")
	assert_eq(PathText.hover_line("charm:snake_eyes", 2), "Ausbau 2 von 4, vorher Krit ×Würfelzahl")
	assert_eq(PathText.hover_line("essence:krypton", 1), "Ausbau 1 von 1")
	assert_eq(PathText.marks("essence:krypton", 1), "◆")

func test_the_die_speaks_of_its_essence_with_the_new_number() -> void:
	var want := {Essence.HALOGEN: "+16", Essence.HELIUM: "+10", Essence.ARGON: "+2 Auslösungen", Essence.KRYPTON: "+1 Auslösung"}
	for id: String in want:
		PathText.paths = {ItemPath.essence(id): ItemPath.last(ItemPath.essence(id))}
		assert_string_contains(PathText.essence_short(id), want[id])
		assert_false(PathText.essence_short(id).contains("Ladung"), id)
		var def := DieDefinition.new()
		def.essence_id = id
		assert_eq(DieInfoBand.die_data(def)["short"], PathText.essence_short(id), id)

func test_the_module_card_shows_marks_and_the_master_step() -> void:
	PathText.paths = {"part:relay": 1, "part:starter": 3}
	assert_eq(ModuleCardView.data_of(ComboPart.relay())["marks"], "▮▯◇")
	assert_eq(ModuleCardView.data_of(ComboPart.relay())["note"], "", "die Fundstufe steht schon als Stufe da")
	assert_eq(ModuleCardView.data_of(ComboPart.starter())["note"], "in der ersten Hand jedes Blocks")
	assert_eq(ModuleCardView.data_of(ComboPart.starter(), 0, "Alles voll")["note"], "Alles voll")
	assert_string_contains(PathText.part_hover(ComboPart.starter()), "Ausbau 3 von 3")

func test_every_font_draws_the_marks() -> void:
	for font: Font in [ThemeDB.fallback_font, CharmDiskView.disk_font()]:
		for mark in [PathText.DONE, PathText.OPEN, PathText.MASTER, PathText.MASTER_OPEN, "✦"]:
			assert_true(font.has_char(mark.unicode_at(0)), mark)
		assert_almost_eq(font.get_string_size(PathText.MASTER, HORIZONTAL_ALIGNMENT_LEFT, -1, 100).x,
			font.get_string_size(PathText.MASTER_OPEN, HORIZONTAL_ALIGNMENT_LEFT, -1, 100).x, 0.5, "◆ und ◇ sind gleich groß")
	for mark in [PathText.DONE, PathText.OPEN, PathText.MASTER, PathText.MASTER_OPEN, "✦"]:
		assert_true(PathText.MARK_FONT.has_char(mark.unicode_at(0)), mark)
	assert_false(PathText.MARK_FONT.has_char(" ".unicode_at(0)), "vorangestellt nähme sie sonst jedem Text seine Wortabstände")

## Der längste Text jedes Wegs paßt mit seinen Marken auf die Diskette, ohne an die kleinste Schrift zu stoßen.
func test_every_disk_with_marks_stays_readable() -> void:
	for charm in Charm.all():
		var key := ItemPath.charm(charm.id)
		for step in range(0, ItemPath.last(key) + 1 if ItemPath.has(key) else 0):
			PathText.paths = {key: step}
			assert_gt(CharmDiskView.desc_size(PathText.charm_text(charm)), 42, "%s Schritt %d" % [charm.id, step])

# --- AUSBAU (CharmWay), ohne Prestige ---

func test_without_prestige_only_the_twelve_carry_marks() -> void:
	Prestige.ENABLED = false
	PathText.paths = {}
	for charm in Charm.all():
		var marks := "\n◇◇" if CharmWay.has(charm.id) else ""
		assert_eq(PathText.charm_text(charm), charm.description + marks, charm.id)
		if marks == "":
			assert_eq(PathText.charm_hover(charm), charm.description, charm.id)
	assert_eq(PathText.part_hover(ComboPart.relay()), ComboPart.relay().description)
	assert_eq(PathText.essence_hover(Essence.HALOGEN), Essence.by_id(Essence.HALOGEN).description)
	assert_eq(ModuleCardView.data_of(ComboPart.relay())["marks"], "")

func test_the_hover_names_what_is_open_and_what_is_gone() -> void:
	Prestige.ENABLED = false
	assert_eq(PathText.charm_hover(Charm.house_joker()), "+4 Mult.\nAusbau: ◇ +20 Mult (selten) oder ◇ Krit ×2 (episch)")
	assert_eq(PathText.charm_hover(Charm.with_way(CharmWay.JOKER_MULT)), "+20 Mult.\n◆◇ Ausbau. Nicht mehr möglich: Krit ×2 (episch)")

func test_every_way_stays_readable_on_its_disk() -> void:
	Prestige.ENABLED = false
	for way: String in CharmWay.CATALOG:
		var charm := Charm.with_way(way)
		assert_gt(CharmDiskView.desc_size(PathText.charm_text(charm), true), 42, way)
		assert_gt(CharmDiskView.desc_size(PathText.charm_hover(charm), true), 33, "unter dem Zeiger: " + way)
	for charm in Charm.all():
		assert_gt(CharmDiskView.desc_size(PathText.charm_text(charm)), 42, charm.id)
		if CharmWay.has(charm.id):
			assert_gt(CharmDiskView.desc_size(PathText.charm_hover(charm)), 33, "unter dem Zeiger: " + charm.id)
