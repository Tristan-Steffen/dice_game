extends GutTest
## Die Texte unter den Wegen eines Laufs: wirkliche Zahl, Marken, Zeile unter dem Zeiger; ohne Wege bleibt alles beim Alten.

func after_each() -> void:
	PathText.paths = {}

func test_without_a_path_nothing_changes() -> void:
	var joker := Charm.house_joker()
	assert_eq(PathText.charm_text(joker), joker.description)
	assert_eq(PathText.charm_hover(joker), joker.description)
	assert_eq(PathText.essence_hover(Essence.HALOGEN), Essence.by_id(Essence.HALOGEN).description)
	assert_eq(PathText.essence_short(Essence.HALOGEN), Essence.by_id(Essence.HALOGEN).short)
	assert_eq(PathText.part_hover(ComboPart.relay()), ComboPart.relay().description)
	assert_eq(PathText.part_note(ComboPart.RELAY), "")

func test_an_upgraded_charm_names_its_number_and_marks() -> void:
	PathText.paths = {"charm:house_joker": 2}
	assert_eq(PathText.charm_text(Charm.house_joker()), "+14 Mult.\n▮▮▯◇")
	assert_eq(PathText.charm_hover(Charm.house_joker()), "+14 Mult.\n▮▮▯◇  Ausbau 2 von 4, vorher +4 Mult")
	PathText.paths = {"charm:house_joker": 4}
	assert_eq(PathText.charm_text(Charm.house_joker()), "+24 Mult, dann Krit ×2.\n▮▮▮◆")

func test_a_path_from_nothing_names_no_before() -> void:
	assert_eq(PathText.hover_line("charm:top_hat", 1), "Ausbau 1 von 4")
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
		assert_true(font.fallbacks.has(PathText.MARK_FONT))
	for mark in [PathText.DONE, PathText.OPEN, PathText.MASTER, PathText.MASTER_OPEN, "✦"]:
		assert_true(PathText.MARK_FONT.has_char(mark.unicode_at(0)), mark)

## Der längste Text jedes Wegs paßt mit seinen Marken auf die Diskette, ohne an die kleinste Schrift zu stoßen.
func test_every_upgraded_disk_stays_readable() -> void:
	for charm in Charm.all():
		var key := ItemPath.charm(charm.id)
		for step in range(1, ItemPath.last(key) + 1):
			PathText.paths = {key: step}
			assert_gt(CharmDiskView.desc_size(PathText.charm_text(charm)), 45, "%s Schritt %d" % [charm.id, step])
