extends GutTest
## Die WAHLEN nach dem Lauf: Zahl, Rollen, Auffüllen, NEU MISCHEN, Nehmen, Datei. Immer mit eigenem Pfad.

const PATH := "user://test_run_choices.cfg"
const JOKER := "charm:house_joker"
const LADYBUG := "charm:ladybug"
const RELAY := "part:relay"
const HALOGEN := "essence:halogen"
const MUSICIAN := "charm:street_musician"

func before_all() -> void:
	Prestige.ENABLED = true

func after_all() -> void:
	Prestige.ENABLED = false

func before_each() -> void:
	_clean()

func after_each() -> void:
	_clean()

func _clean() -> void:
	var dir := DirAccess.open("user://")
	for file in dir.get_files():
		if file.begins_with("test_run_choices."):
			dir.remove(file)

func _run(lamps: int, stages_won := 3) -> GameRun:
	var run := GameRun.new_run()
	run.stage = Stage.new(stages_won + 1)
	run.bits = lamps * GameRun.BITS_PER_LAMP
	run.stages_won = stages_won
	run.bosses_beaten = stages_won / Stage.PER_QUARTER
	return run

func _use(run: GameRun, key: String, hands: int, share: float) -> void:
	run.usage.see(key)
	for i in hands:
		run.usage.note(key, share)

## Ein Lauf mit drei Trägern, einem Ding ohne Punkte und einem, das zu selten wirkte.
func _used_run(lamps: int) -> GameRun:
	var run := _run(lamps)
	_use(run, JOKER, 10, 0.4)
	_use(run, LADYBUG, 4, 0.5)
	_use(run, RELAY, 5, 0.1)
	_use(run, MUSICIAN, 9, 0.0)
	_use(run, HALOGEN, 2, 0.9)
	return run

func _roll(run: GameRun, choices: int, paths := {}, rng_seed := 7) -> Array[Dictionary]:
	var rng := RandomNumberGenerator.new()
	rng.seed = rng_seed
	return RunChoices.roll(run, paths, choices, rng)

func _cards(choices: Array[Dictionary]) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for choice in choices:
		for card: Dictionary in choice["cards"]:
			out.append(card)
	return out

func _keys(cards: Array) -> Array:
	return cards.map(func(card: Dictionary) -> String: return card["key"])

func _of_role(cards: Array, role: String) -> Array:
	return _keys(cards.filter(func(card: Dictionary) -> bool: return card["role"] == role))

## Ohne den Anteil: die Datei rundet ihn in der letzten Stelle.
func _bare(choices: Array[Dictionary]) -> Array:
	return _cards(choices).map(func(card: Dictionary) -> Array: return [card["key"], card["role"], card["hands"], card["from"], card["to"]])

func _is_unique(keys: Array) -> bool:
	var seen := {}
	for key: String in keys:
		seen[key] = true
	return seen.size() == keys.size()

## Alles ist fertig ausgebaut, außer den genannten.
func _finished_but(open: Array) -> Dictionary:
	var paths := {}
	for key in ItemPath.keys():
		if not open.has(key):
			paths[key] = ItemPath.last(key)
	return paths

# --- Wie viele ----------------------------------------------------------------------

func test_every_mark_reached_brings_one() -> void:
	assert_eq(RunChoices.earned(9), [] as Array[int])
	assert_eq(RunChoices.earned(10), [10] as Array[int])
	assert_eq(RunChoices.earned(29), [10] as Array[int])
	assert_eq(RunChoices.earned(34), [10, 30] as Array[int])
	assert_eq(RunChoices.earned(400), RunChoices.MARKS)
	assert_eq(RunChoices.earned(7, true), [RunChoices.FIRST_RUN] as Array[int], "der allererste Lauf immer")
	assert_eq(RunChoices.earned(12, true), [10] as Array[int], "aber nicht zusätzlich")

func test_booking_rolls_the_choices() -> void:
	var prestige := Prestige.new()
	assert_eq(prestige.book_run(_run(7, 2), false)["choices"], 1)
	assert_eq([prestige.choice_level, prestige.choice_points], [7, 5.0])
	assert_eq(prestige.choices_open(), 1)
	prestige.take_choice(0)
	assert_eq(prestige.book_run(_run(8, 2), false)["choices"], 0)
	assert_eq(prestige.choices, [] as Array[Dictionary], "genommene des alten Laufs sind fort")
	assert_eq(prestige.book_run(_run(34), true)["choices"], 2, "aufgegeben nach dem ersten Boss: dieselben")
	assert_eq(prestige.choices.map(func(choice: Dictionary) -> int: return choice["mark"]), [10, 30], "jede kennt ihre Marke")

func test_giving_up_before_the_first_boss_gives_none() -> void:
	var prestige := Prestige.new()
	assert_eq(prestige.book_run(_run(25, 2), true)["choices"], 0)
	assert_eq(prestige.current_choice(), -1)

# --- Welche Karten ------------------------------------------------------------------

func test_roles_follow_the_usage() -> void:
	var choices := _roll(_used_run(20), 2)
	assert_eq(choices.size(), 2)
	assert_eq(_of_role(choices[1]["cards"], RunChoices.CARRIER), [JOKER], "der stärkste zuletzt")
	assert_eq(_of_role(choices[0]["cards"], RunChoices.CARRIER), [LADYBUG])
	var joker: Dictionary = choices[1]["cards"][0]
	assert_eq(joker["hands"], 10)
	assert_almost_eq(float(joker["share"]), 0.4, 1.0e-9)
	assert_eq([joker["from"], joker["to"]], [0, 2])
	var helpers := _of_role(_cards(choices), RunChoices.HELPER)
	helpers.sort()
	assert_eq(helpers, [MUSICIAN, RELAY])
	for choice in choices:
		assert_eq((choice["cards"] as Array).size(), 3)
		assert_eq(choice["done"], -1)
	assert_false(_keys(_cards(choices)).has(HALOGEN), "zu selten für einen HELFER, gesehen für einen NEULING")

func test_what_paid_no_points_never_carries() -> void:
	var run := _run(10)
	_use(run, MUSICIAN, 9, 0.0)
	assert_eq(_of_role(_cards(_roll(run, 2)), RunChoices.CARRIER), [])

func test_nothing_lies_out_twice() -> void:
	for rng_seed in 40:
		var choices := _roll(_used_run(50), 5, {LADYBUG: 2}, rng_seed)
		assert_true(_is_unique(_keys(_cards(choices))), "Seed %d" % rng_seed)
		for choice in choices:
			assert_true(_is_unique(_keys(choice["spare"])), "Ersatz, Seed %d" % rng_seed)

func test_newcomers_are_new_and_not_from_the_black_market() -> void:
	var run := _used_run(50)
	for id: String in [Charm.HORSESHOE, Charm.FOX_TAIL]:
		run.usage.see(ItemPath.charm(id))
	for rng_seed in 40:
		for key: String in _of_role(_cards(_roll(run, 5, {"part:starter": 1}, rng_seed)), RunChoices.NEWCOMER):
			assert_false(run.usage.seen.has(key), key)
			assert_ne(key, "part:starter", "schon ausgebaut")
			match ItemPath.kind_of(key):
				ItemPath.PART:
					assert_false(ComboPart.make(ItemPath.id_of(key)).secret, key)
				ItemPath.ESSENCE:
					assert_false(Essence.by_id(ItemPath.id_of(key)).secret, key)

func test_finished_things_stay_away_and_the_rest_fills_up() -> void:
	var run := _used_run(20)
	var choices := _roll(run, 2, _finished_but([JOKER, MUSICIAN, "charm:free_drink"]))
	assert_eq(choices.size(), 2)
	var keys := _keys(_cards(choices))
	keys.sort()
	assert_eq(keys, ["charm:free_drink", JOKER, MUSICIAN], "weniger als drei je Wahl")
	assert_eq(_roll(run, 2, _finished_but([JOKER])).size(), 1, "eine Wahl ohne Karten entfällt")
	assert_eq(_roll(run, 2, _finished_but([])).size(), 0)

func test_no_card_passes_the_master_step() -> void:
	var card: Dictionary = _roll(_used_run(10), 1, {JOKER: 3})[0]["cards"][0]
	assert_eq([card["key"], card["from"], card["to"]], [JOKER, 3, 4])
	for start in 4:
		for one in _cards(_roll(_used_run(50), 5, {JOKER: start, RELAY: mini(start, 2)})):
			assert_lte(int(one["to"]), ItemPath.last(one["key"]))

func test_the_same_seed_gives_the_same_cards() -> void:
	assert_eq(_roll(_used_run(30), 3), _roll(_used_run(30), 3))
	assert_ne(_roll(_used_run(30), 3), _roll(_used_run(30), 3, {}, 8))

# --- Nehmen und mischen --------------------------------------------------------------

func _booked(lamps := 60) -> Prestige:
	seed(11)
	var prestige := Prestige.new()
	prestige.book_run(_used_run(lamps), false)
	return prestige

func test_taking_books_the_step_and_promises_the_first() -> void:
	var prestige := _booked()
	prestige.paths = {}
	watch_signals(prestige)
	assert_false(prestige.take_choice(3))
	assert_false(prestige.take_choice(-1))
	var card: Dictionary = prestige.choices[0]["cards"][0]
	assert_true(prestige.take_choice(0))
	assert_eq(prestige.paths, {card["key"]: card["to"]})
	assert_eq(prestige.promised, [card["key"]] as Array[String])
	assert_eq(prestige.choices[0]["done"], 0)
	assert_eq(prestige.current_choice(), 1)
	assert_true(prestige.take_choice(1))
	assert_true(prestige.take_choice(2))
	assert_eq(prestige.choices_open(), 0)
	assert_false(prestige.take_choice(0))
	assert_signal_emit_count(prestige, "changed", 3)
	assert_true(prestige.redeem_promises())
	assert_eq(prestige.promised, [] as Array[String])
	assert_false(prestige.redeem_promises())

func test_a_later_step_promises_nothing() -> void:
	var prestige := Prestige.new()
	prestige.paths = {JOKER: 2}
	prestige.book_run(_used_run(7), false)
	assert_eq(prestige.choices[0]["cards"][0]["key"], JOKER)
	prestige.take_choice(0)
	assert_eq(prestige.paths[JOKER], 3)
	assert_eq(prestige.promised, [] as Array[String])

func test_remixing_brings_new_cards_once_per_run() -> void:
	var prestige := _booked()
	var shown := _keys(_cards(prestige.choices))
	assert_true(prestige.can_remix())
	assert_true(prestige.remix_choice())
	var cards: Array = prestige.choices[0]["cards"]
	assert_eq(cards.size(), 3)
	for key: String in _keys(cards):
		assert_false(shown.has(key), key)
	assert_true(_is_unique(_keys(_cards(prestige.choices))))
	assert_false(prestige.remix_choice())
	prestige.take_choice(0)
	assert_false(prestige.can_remix(), "auch nicht in der nächsten Wahl")

func test_remixing_is_the_same_after_a_reload() -> void:
	var prestige := _booked()
	prestige.take_choice(1)
	assert_true(prestige.save(PATH))
	var read := Prestige.load_saved(PATH)
	assert_eq(_bare(read.choices), _bare(prestige.choices))
	assert_eq(read.choices.map(func(choice: Dictionary) -> int: return choice["mark"]), [10, 30, 60])
	assert_eq([read.choice_seed, read.choice_level, read.choice_points], [prestige.choice_seed, prestige.choice_level, prestige.choice_points])
	assert_true(prestige.remix_choice())
	assert_true(read.remix_choice())
	assert_eq(_bare(read.choices), _bare(prestige.choices))
	read.save(PATH)
	assert_false(Prestige.load_saved(PATH).can_remix())

func test_without_anything_new_there_is_no_remix() -> void:
	var prestige := Prestige.new()
	prestige.paths = _finished_but([JOKER, MUSICIAN])
	prestige.book_run(_used_run(7), false)
	assert_eq((prestige.choices[0]["cards"] as Array).size(), 2)
	assert_false(prestige.can_remix())
	assert_false(prestige.remix_choice())

func test_open_choices_of_an_older_run_stay_in_front() -> void:
	var prestige := _booked()
	prestige.take_choice(0)
	var old := prestige.choices.slice(1)
	prestige.book_run(_used_run(30), false)
	assert_eq(prestige.choices.slice(0, 2), old)
	assert_eq(prestige.choices_open(), 4)
	assert_true(_is_unique(_keys(_cards(prestige.choices))))
