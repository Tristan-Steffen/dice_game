extends GutTest
## Der Katalog der Wege: Zahlen, Längen, echte Dinge, Texte.

const DIGITS := [0, 15, 30, 50]
## Die Zahlen des Plans (1.5); die erste ist die heutige.
const NUMBERS := {
	"charm:house_joker": [4, 8, 14, 24], "charm:ladybug": [4, 10, 18, 30], "charm:pearl_necklace": [6, 12, 20, 32],
	"charm:horseshoe": [8, 14, 22, 34], "charm:rainbow_trout": [8, 14, 22, 34], "charm:hermit_crab": [6, 12, 20, 32],
	"charm:even_company": [8, 16, 28], "charm:free_drink": [30, 60, 100, 160], "charm:broadband": [5, 10, 17, 28],
	"charm:street_musician": [1, 2, 3, 4], "charm:interest_penny": [10, 15, 20],
	"charm:lucky_cigarettes": DIGITS, "charm:pencil_stub": DIGITS, "charm:fox_tail": DIGITS, "charm:top_hat": DIGITS,
	"charm:silver_dollar": DIGITS, "charm:eight_knot": DIGITS, "charm:rabbits_foot": [1, 2], "charm:echo_chamber": [1, 2],
	"part:solder_joint": [1, 2, 3], "part:series_resistor": [1, 2, 3], "part:coin_validator": [1, 2, 3], "part:relay": [1, 2, 3],
	"part:output_stage": [1, 2, 3], "part:starter": [1, 2, 3],
	"essence:halogen": [5, 9, 16], "essence:helium": [3, 6, 10], "essence:argon": [1, 2], "essence:krypton": [],
}

func _charm(id: String) -> Charm:
	for charm in Charm.all():
		if charm.id == id:
			return charm
	return null

func test_the_numbers_are_those_of_the_plan() -> void:
	assert_eq(ItemPath.keys().size(), NUMBERS.size())
	var total := 0
	for key: String in NUMBERS:
		assert_eq(ItemPath.CATALOG[key]["values"], NUMBERS[key], key)
		total += ItemPath.last(key)
		for step in range(1, ItemPath.steps(key) + 1):
			assert_gt(ItemPath.value(key, step), ItemPath.value(key, step - 1), key)
	assert_eq(total, 97)
	assert_eq([0, 1, 2, 3].map(func(step: int) -> int: return ItemPath.cap("charm:interest_penny", step)), [20, 40, 80, 80])

func test_every_key_is_a_real_thing_with_its_length() -> void:
	for key in ItemPath.keys():
		var id := ItemPath.id_of(key)
		match ItemPath.kind_of(key):
			ItemPath.CHARM:
				var charm := _charm(id)
				assert_not_null(charm, key)
				var long := 3 if charm.rarity == Charm.RARITY_COMMON else 2
				assert_eq(ItemPath.steps(key), 1 if id in [Charm.RABBITS_FOOT, Charm.ECHO_CHAMBER] else long, key)
			ItemPath.PART:
				assert_not_null(ComboPart.make(id), key)
				assert_eq(ItemPath.steps(key), 2, key)
			ItemPath.ESSENCE:
				assert_true(Essence.is_valid_id(id), key)

func test_step_zero_is_what_the_thing_says_today() -> void:
	for key in ItemPath.keys(ItemPath.CHARM):
		var number := ItemPath.value(key, 0)
		if number > 0:
			assert_true(_charm(ItemPath.id_of(key)).description.contains(str(number)), key)
	for key in ItemPath.keys(ItemPath.ESSENCE):
		if ItemPath.steps(key) > 0:
			assert_true(Essence.by_id(ItemPath.id_of(key)).description.contains(str(ItemPath.value(key, 0))), key)

func test_the_first_upgrade_counts_twice_but_never_reaches_the_master() -> void:
	assert_eq(ItemPath.next_step("charm:house_joker", 0), 2)
	assert_eq(ItemPath.next_step("charm:house_joker", 2), 3)
	assert_eq(ItemPath.next_step("charm:house_joker", 4), 4)
	assert_eq(ItemPath.next_step("charm:rabbits_foot", 0), 1)
	assert_eq(ItemPath.next_step("essence:krypton", 0), 1, "sie hat nur den Meisterschritt")
	for key in ItemPath.keys():
		if ItemPath.steps(key) > 0:
			assert_false(ItemPath.is_master(key, ItemPath.next_step(key, 0)), key)

func test_texts_carry_every_number() -> void:
	for key in ItemPath.keys():
		for step in ItemPath.last(key) + 1:
			for text: String in [ItemPath.text(key, step), ItemPath.effect_at(key, step)]:
				assert_false(text.contains("{"), "%s %d: %s" % [key, step, text])
	assert_eq(ItemPath.text("charm:house_joker", 2), "+14 Mult.")
	assert_eq(ItemPath.effect_at("charm:house_joker", 4), "dazu Krit ×2")
	assert_eq(ItemPath.effect_at("part:relay", 2), "gefunden in Stufe III")
	assert_eq(ItemPath.text("essence:argon", 1), "+2 Auslösungen.")
	assert_eq(ItemPath.text("charm:fremd", 1), "")
