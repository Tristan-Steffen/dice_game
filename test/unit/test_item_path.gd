extends GutTest
## Der Katalog der Wege: Zahlen, Längen, echte Dinge, Texte.

## Die Zahlen der Pläne (plan_aufwertungskarten_prestige.md 1.5, plan_ausbau_wege_welle1.md); die erste ist der Grundwert.
const NUMBERS := {
	"charm:house_joker": [4, 8, 14, 24], "charm:ladybug": [4, 10, 18, 30], "charm:pearl_necklace": [6, 12, 20, 32],
	"charm:horseshoe": [8, 14, 22, 34], "charm:rainbow_trout": [8, 14, 22, 34], "charm:hermit_crab": [6, 12, 20, 32],
	"charm:even_company": [8, 16, 28], "charm:free_drink": [30, 60, 100, 160], "charm:broadband": [5, 10, 17, 28],
	"charm:street_musician": [1, 2, 3, 4], "charm:interest_penny": [10, 15, 20],
	"charm:lucky_cigarettes": [], "charm:pencil_stub": [], "charm:fox_tail": [], "charm:top_hat": [],
	"charm:silver_dollar": [], "charm:eight_knot": [], "charm:rabbits_foot": [1, 2], "charm:echo_chamber": [1, 2, 3, 4],
	"charm:pendulum": [2, 3, 4, 5], "charm:all_or_nothing": [15, 25, 40, 60], "charm:twin_ring": [1, 2], "charm:street_sweeper": [15, 25, 40],
	"charm:small_fry": [5, 10, 18, 30], "charm:equal_grind": [6, 5, 4], "charm:beherit": [5, 4, 3], "charm:high_stacker": [1, 2, 3, 5],
	"charm:front_runner": [1, 2, 3, 4], "charm:quadrature": [4, 3], "charm:six_pack": [1, 2, 3], "charm:protection_money": [10, 20, 30],
	"charm:spotlight": [5, 8, 12], "charm:full_counter": [0, 10, 25], "charm:momentum": [2, 3, 5], "charm:after_work_beer": [4, 6, 8],
	"charm:odd_path": [8, 16, 28], "charm:snake_eyes": [0, 1, 2, 3], "charm:double_bottom": [3, 5, 7, 10], "charm:broken_mirror": [1, 2, 3, 5],
	"charm:shard_court": [2, 3, 5], "charm:gallows_humor": [4, 6, 8, 10], "charm:patchwork_rug": [3, 4, 5],
	"charm:gallows_reprieve": [50, 60, 70], "charm:black_cat": [2, 3, 4],
	"part:solder_joint": [1, 2, 3], "part:series_resistor": [1, 2, 3], "part:coin_validator": [1, 2, 3], "part:relay": [1, 2, 3],
	"part:output_stage": [1, 2, 3], "part:starter": [1, 2, 3],
	"essence:halogen": [5, 9, 16], "essence:helium": [3, 6, 10], "essence:argon": [1, 2], "essence:krypton": [],
}

const CAPS := {"charm:interest_penny": [20, 40, 80], "charm:pendulum": [12, 18, 24, 30], "charm:small_fry": [2, 3, 5, 8],
	"charm:spotlight": [2, 3, 4], "charm:black_cat": [30, 40, 50]}
## Eigene Zahl des Meisterschritts; sonst bleibt die letzte.
const MASTERS := {"charm:echo_chamber": 3, "charm:twin_ring": 3, "charm:six_pack": 6, "charm:gallows_reprieve": 100}
## Diese verlangen je Ausbau weniger statt mehr zu zahlen.
const FALLING := ["charm:equal_grind", "charm:beherit", "charm:quadrature"]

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
			assert_gt((ItemPath.value(key, step) - ItemPath.value(key, step - 1)) * (-1 if FALLING.has(key) else 1), 0, key)
		assert_eq((ItemPath.CATALOG[key] as Dictionary).get("caps", []), CAPS.get(key, []), key)
		var last: int = 0 if (NUMBERS[key] as Array).is_empty() else NUMBERS[key][-1]
		assert_eq(ItemPath.value(key, ItemPath.last(key)), MASTERS.get(key, last), key)
	assert_eq(total, 163)
	assert_eq([0, 1, 2, 3].map(func(step: int) -> int: return ItemPath.cap("charm:interest_penny", step)), [20, 40, 80, 80])
	assert_eq(ItemPath.second({"charm:black_cat": 1}, "charm:black_cat"), 40)

func test_every_key_is_a_real_thing_with_its_length() -> void:
	for key in ItemPath.keys():
		var id := ItemPath.id_of(key)
		match ItemPath.kind_of(key):
			ItemPath.CHARM:
				assert_not_null(_charm(id), key)
				assert_between(ItemPath.last(key), 1, 4, key)
			ItemPath.PART:
				assert_not_null(ComboPart.make(id), key)
				assert_eq(ItemPath.steps(key), 2, key)
			ItemPath.ESSENCE:
				assert_true(Essence.is_valid_id(id), key)

## Die Sätze der Charms vergleicht test_path_text Wort für Wort.
func test_step_zero_is_what_the_essence_says_today() -> void:
	for key in ItemPath.keys(ItemPath.ESSENCE):
		if ItemPath.steps(key) > 0:
			assert_true(Essence.by_id(ItemPath.id_of(key)).description.contains(str(ItemPath.value(key, 0))), key)

func test_the_first_upgrade_counts_twice_but_never_reaches_the_master() -> void:
	assert_eq(ItemPath.next_step("charm:house_joker", 0), 2)
	assert_eq(ItemPath.next_step("charm:house_joker", 2), 3)
	assert_eq(ItemPath.next_step("charm:house_joker", 4), 4)
	assert_eq(ItemPath.next_step("charm:rabbits_foot", 0), 1)
	assert_eq(ItemPath.next_step("essence:krypton", 0), 1, "sie hat nur den Meisterschritt")
	assert_true(ItemPath.is_master("charm:top_hat", ItemPath.next_step("charm:top_hat", 0)))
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
