extends GutTest
## Prestige.ENABLED aus: nichts zahlt, nichts wirkt, nichts wird gewürfelt, und was der Spieler früher verdient hat, bleibt in seiner
## Datei stehen. Immer mit eigenem Pfad.

const Drive := preload("res://test/stage_drive.gd")
const PATH := "user://test_prestige_off_unit.cfg"
## Was ein Lauf ohne Prestige noch schreiben darf.
const WRITTEN := ["best", "wins", "cleared", "runs", "way_stats"]

func before_each() -> void:
	Prestige.ENABLED = false
	_clean()

func after_each() -> void:
	Prestige.ENABLED = false
	_clean()

func _clean() -> void:
	var dir := DirAccess.open("user://")
	for file in dir.get_files():
		if file.begins_with("test_prestige_off_unit."):
			dir.remove(file)

func _run(level: int, stages_won: int, prestige: Prestige = null) -> GameRun:
	var run := GameRun.new_run(prestige)
	run.stage = Stage.new()
	run.stage.bars[Stage.CENTER]["runs"] = level
	run.stages_won = stages_won
	return run

## Ein Stand voller Dinge von früher, samt zwei offener Wahlen.
func _rich() -> Prestige:
	Prestige.ENABLED = true
	var prestige := Prestige.new()
	prestige.points = 5000.0
	for id: String in [Upgrade.START_SET, Upgrade.PROJECTOR, Upgrade.FREE_THROW, Upgrade.ENCORE, Upgrade.OPENING_PACK]:
		assert_true(prestige.buy(id), id)
	prestige.start_set = StartSet.EVEN
	prestige.book_run(_run(30, 6), false)
	assert_gt(prestige.choices_open(), 1)
	assert_true(prestige.take_choice(0))
	assert_gt(prestige.choices_open(), 0)
	assert_false(prestige.paths.is_empty())
	assert_false(prestige.promised.is_empty())
	Prestige.ENABLED = false
	return prestige

func _fields(path: String) -> Dictionary:
	var config := ConfigFile.new()
	assert_eq(config.load(path), OK)
	var out := {}
	for key in config.get_section_keys(Prestige.SECTION):
		out[key] = config.get_value(Prestige.SECTION, key)
	return out

# --- Die Datei ------------------------------------------------------------------------

func test_a_whole_run_leaves_the_old_file_alone() -> void:
	assert_true(_rich().save(PATH))
	assert_true(Prestige.load_saved(PATH).save(PATH), "schon das Lesen räumt den Ersatz genommener Wahlen, an wie aus")
	var before := _fields(PATH)
	var prestige := Prestige.load_saved(PATH)
	var run := GameRun.new_run(prestige)
	run.note_way_seen(CharmWay.JOKER_MULT)
	Drive.win(run)
	prestige.redeem_promises()  # so ruft scene_root zur ersten Etappe
	Drive.begin(run)
	run.stage.bars[Stage.CENTER]["runs"] = 44
	run.stages_won = 7
	assert_false(prestige.book_run(run, true).is_empty())
	assert_true(prestige.save(PATH))
	var after := _fields(PATH)
	assert_eq(after.keys(), before.keys(), "kein Feld fehlt")
	for key: String in before:
		if key in WRITTEN:
			continue
		else:
			assert_eq(after[key], before[key], key)
	assert_eq([after["best"], after["runs"], after["way_stats"]], [{0: 44}, 2, {CharmWay.JOKER_MULT: [1, 0]}])
	Prestige.ENABLED = true
	var again := Prestige.load_saved(PATH)
	assert_gt(again.choices_open(), 0, "wieder an steht alles da")
	assert_eq(again.level_of(Upgrade.ENCORE), 1)
	assert_eq(again.start_set, StartSet.EVEN)
	assert_eq(again.best[0], 44)

func test_a_free_start_set_survives_the_file() -> void:
	var prestige := Prestige.new()
	assert_true(prestige.choose_start_set(StartSet.RUBY), "ohne Aufwertung")
	assert_false(prestige.choose_start_set("fremd"))
	assert_true(prestige.save(PATH))
	assert_eq(Prestige.load_saved(PATH).start_set, StartSet.RUBY)
	Prestige.ENABLED = true
	assert_eq(Prestige.load_saved(PATH).start_set, StartSet.NORMAL, "mit Prestige fehlt ihm die Aufwertung")

func test_wiping_keeps_what_the_player_cannot_see() -> void:
	var prestige := _rich()
	prestige.way_stats = {CharmWay.JOKER_MULT: [3, 1]}
	prestige.step = 1
	prestige.wins = {0: 55}
	var points := prestige.points
	prestige.wipe()
	assert_eq([prestige.best, prestige.wins, prestige.cleared, prestige.runs, prestige.step, prestige.start_set, prestige.way_stats],
		[{}, {}, {}, 0, 0, StartSet.NORMAL, {}])
	assert_eq(prestige.points, points)
	assert_false(prestige.levels.is_empty())
	assert_false(prestige.choices.is_empty())
	Prestige.ENABLED = true
	prestige.wipe()
	assert_eq([prestige.points, prestige.levels, prestige.choices], [0.0, {}, [] as Array[Dictionary]])

# --- Der Lauf -------------------------------------------------------------------------

func test_the_run_gets_only_costs_and_start_set() -> void:
	var prestige := _rich()
	prestige.step = 1
	var run := GameRun.new_run(prestige)
	assert_eq([run.perks, run.paths, run.promised], [{}, {}, [] as Array[String]])
	assert_false(run.opening_free_pack)
	assert_eq(run.cost_step, 1)
	assert_eq(run.start_set, StartSet.EVEN)
	assert_eq(run.projectors, GameRun.START_PROJECTORS - 1, "nur der Nachteil des Satzes")
	assert_eq(run.free_throws_left(), -1)
	assert_eq(run.hands_per_stage(), GameRun.BLOCK_COUNT * GameRun.USES_PER_BLOCK)

func test_every_start_set_is_free() -> void:
	for id in StartSet.ids():
		var prestige := Prestige.new()
		assert_true(prestige.choose_start_set(id), id)
		var run := GameRun.new_run(prestige)
		assert_eq(run.start_set, id)
		assert_eq(Array(run.owned_pool[0].faces), StartSet.CATALOG[id]["faces"])

# --- Das Ende -------------------------------------------------------------------------

func test_the_end_pays_nothing_but_keeps_the_record() -> void:
	var prestige := Prestige.new()
	assert_eq(Prestige.worth_of(_run(30, 6), false), 0.0)
	var first := _run(12, 3)
	first.quarter_levels = [11] as Array[int]
	var receipt := prestige.book_run(first, false)
	assert_eq([receipt["level"], receipt["step"], receipt["quarters"], receipt["step_best"], receipt["best"], receipt["won"], receipt["total"], receipt["choices"]],
		[12, 0, [11] as Array[int], 12, true, false, 0.0, 0])
	first.quarter_levels.append(7)
	assert_eq(receipt["quarters"], [11] as Array[int], "der Beleg überlebt den Lauf")
	assert_eq([prestige.points, prestige.choices.size(), prestige.runs], [0.0, 0, 1])
	assert_eq(prestige.open_steps(), 0, "die nächste Stufe öffnet erst ein Sieg")
	receipt = prestige.book_run(_run(8, 7), true)
	assert_eq([receipt["best"], receipt["step_best"], receipt["given_up"]], [false, 12, true])
	var run := _run(3, 0)
	assert_false(prestige.book_run(run, false).is_empty())
	assert_eq(prestige.book_run(run, false), {}, "jeder Lauf einmal")

func test_old_choices_rest() -> void:
	var prestige := _rich()
	assert_eq([prestige.choices_open(), prestige.current_choice()], [0, -1])
	assert_false(prestige.take_choice(0))
	assert_false(prestige.remix_choice())
	assert_false(prestige.redeem_promises())
	assert_false(prestige.promised.is_empty())
	var levels := prestige.levels.duplicate()
	assert_false(prestige.buy(Upgrade.RESTOCK))
	assert_eq(prestige.refund_all(), 0.0)
	assert_eq(prestige.levels, levels)

func test_no_hand_is_measured() -> void:
	var run := GameRun.new_run()
	run.owned_charms.append(Charm.house_joker())
	run.measure_hand(DiceScoring.TWO_KIND, [2, 2] as Array[int], ["", ""] as Array[String], {}, 40.0)
	assert_true(run.usage.entries.is_empty())
	Prestige.ENABLED = true
	run.measure_hand(DiceScoring.TWO_KIND, [2, 2] as Array[int], ["", ""] as Array[String], {}, 40.0)
	assert_false(run.usage.entries.is_empty(), "derselbe Zug zählte mit Prestige")

func test_the_ahead_offer_has_no_prestige() -> void:
	var run := GameRun.new_run()
	Drive.skip_to(run, Stage.STAGES_PER_GOAL)
	Drive.begin(run)
	run.stage.bars[Stage.CENTER]["runs"] = run.goal_level() + RunOffer.AHEAD_FROM
	assert_false(run.finish_stage().is_empty())
	run.take_pot()
	assert_eq(run.offer["kind"], RunOffer.AHEAD)
	assert_eq((run.offer["cards"] as Array).map(func(card: Dictionary) -> String: return card["id"]), [RunOffer.ESSENCE, RunOffer.PROJECTOR])
	assert_false(RunOffer.can_fulfil(run, RunOffer.PRESTIGE))

# --- Der Zähler der Ausbauten ----------------------------------------------------------

func test_each_way_counts_once_per_run() -> void:
	for on: bool in [false, true]:
		Prestige.ENABLED = on
		var prestige := Prestige.new()
		var run := _run(5, 1)
		for i in 2:
			run.note_way_seen(CharmWay.JOKER_MULT)
			run.note_way_seen(CharmWay.JOKER_CRIT)
			run.ways_bought.append(CharmWay.JOKER_CRIT)
		run.ways_seen.append("fremd")
		assert_eq(prestige.book_run(run, false)["ways"], [CharmWay.JOKER_CRIT] as Array[String])
		assert_eq(prestige.way_stats, {CharmWay.JOKER_MULT: [1, 0], CharmWay.JOKER_CRIT: [1, 1]})
		prestige.book_run(run, false)
		assert_eq(prestige.way_stats[CharmWay.JOKER_CRIT], [1, 1], "ein Lauf zählt einmal")
		var next := _run(5, 1)
		next.note_way_seen(CharmWay.JOKER_CRIT)
		prestige.book_run(next, false)
		assert_eq(prestige.way_stats[CharmWay.JOKER_CRIT], [2, 1])
		assert_true(prestige.save(PATH))
		assert_eq(Prestige.load_saved(PATH).way_stats, prestige.way_stats)

func test_broken_way_stats_are_dropped() -> void:
	var config := Prestige.new()._config()
	config.set_value(Prestige.SECTION, "way_stats", {"fremd": [1, 1], CharmWay.JOKER_MULT: "drei", CharmWay.JOKER_CRIT: [4], CharmWay.DRINK_BIG: [2, 1],
		CharmWay.DRINK_LEVEL: [-3, NAN], CharmWay.TROUT_MULT: [0, 0]})
	config.save(PATH)
	assert_eq(Prestige.load_saved(PATH).way_stats, {CharmWay.DRINK_BIG: [2, 1]})
	config.set_value(Prestige.SECTION, "way_stats", 7)
	config.save(PATH)
	assert_eq(Prestige.load_saved(PATH).way_stats, {})

# --- Was zu lesen ist -------------------------------------------------------------------

## Ein Eintrag von Prestige.records ohne Sieg.
func _lost(level: int) -> Dictionary:
	return {"level": level, "won": false}

func test_the_hub_knows_a_record_instead_of_prestige() -> void:
	var run := _run(12, 3)
	var state := run.stage_state()
	assert_eq([StageText.prestige_card(state), StageText.peek_prestige(state), StageText.choice_marks(state), StageText.peek_choices(state)],
		[{}, {}, [] as Array[Dictionary], {}])
	assert_eq(StageText.record_card(state, {0: _lost(29), 1: _lost(40)}), {"value": "29", "note": "auf Stufe 1", "tone": StageText.TONE_CALM})
	assert_eq(StageText.record_card(state, {0: _lost(9)})["value"], "12", "der Lauf ist vorbeigezogen")
	assert_eq(StageText.record_card(state, {0: {"level": 9, "won": true}})["value"], "9", "ein geschaffter steht davor")
	assert_eq(StageText.record_card(state, {0: _lost(9)})["tone"], StageText.TONE_GOOD)
	assert_eq(StageText.record_card(GameRun.new_run().stage_state(), {})["value"], "–")
	Prestige.ENABLED = true
	assert_eq(StageText.record_card(state, {0: _lost(29)}), {})
	assert_eq(StageText.choice_marks(state).size(), RunChoices.MARKS.size())

const DEAD_WORDS := ["Prestige", "Freiwurf", "Versicherung", "Zugabe", "Zweiter Druck", "Zusage", "Wahlen"]

func test_the_lexikon_forgets_prestige() -> void:
	for id in Lexikon.PRESTIGE_CONCEPTS:
		assert_true(Lexikon.parked(id))
		assert_false(Lexikon.has_entry(id), id)
	for id: String in Lexikon.entries():
		var entry: Dictionary = Lexikon.entry(id)
		for word: String in DEAD_WORDS:
			for text: String in [entry["title"], entry["body"], Lexikon.summary(id)]:
				assert_false(text.contains(word), "„%s“ in %s" % [word, id])
	assert_false(Lexikon.linkify("Prestige, Freiwürfe, Versicherung und Zugabe").contains("[url"))
	assert_true(Lexikon.has_entry(Lexikon.STARTKOSTEN))
	assert_true(Lexikon.has_entry(Lexikon.STARTSATZ))
	Prestige.ENABLED = true
	assert_true(Lexikon.has_entry(Lexikon.PRESTIGE), "der Schalter baut den Katalog neu")
	assert_string_contains(String(Lexikon.entry(Lexikon.STARTKOSTEN)["body"]), "Prestige")
