extends GutTest
## VERSCHMELZEN: zwei gleiche Module derselben Stufe werden eines der nächsten.

const ROW := 3
const UPPER := 2

var run: GameRun

func before_each() -> void:
	run = GameRun.new_run()

func _at(part: ComboPart, level: int, counter := 0) -> ComboPart:
	part.level = level
	part.counter = counter
	return part

func _fill_board() -> void:
	for row in ComboRows.ROWS:
		var sockets: Array = []
		for slot in run.socket_count(row):
			sockets.append(ComboPart.amplifier_tube())
		run.combo_parts[row] = sockets

# --- Stufen ----------------------------------------------------------------------

func test_shop_modules_have_five_levels_secret_ones_none() -> void:
	for part in ComboPart.all():
		assert_eq(part.has_levels(), not part.secret, part.id)
		assert_eq(part.level, 1)
		assert_ne(part.description, "")
		if part.has_levels():
			for table: Array in ComboPart.VALUES[part.id]:
				assert_eq(table.size(), ComboPart.MAX_LEVEL, part.id)

func test_the_name_carries_the_level_from_two_on() -> void:
	assert_eq(ComboPart.solder_joint().display_name, "Lötpunkt")
	assert_eq(_at(ComboPart.solder_joint(), 2).display_name, "Lötpunkt II")
	assert_eq(_at(ComboPart.solder_joint(), 3).display_name, "Lötpunkt III")
	assert_eq(_at(ComboPart.solder_joint(), 5).display_name, "Lötpunkt V")
	assert_eq(_at(ComboPart.output_stage(), 2).with_dative(), "der Endstufe II")

## Die Texte nennen genau die Zahlen, mit denen gerechnet wird.
func test_the_texts_name_the_numbers_of_the_effects() -> void:
	var tables := {
		ComboPart.SERIES_RESISTOR: [ComboPart.SERIES_RESISTOR_POINTS, "+%s Punkte"],
		ComboPart.SOLDER_JOINT: [ComboPart.SOLDER_JOINT_MULT, "+%s Mult"],
		ComboPart.COIN_VALIDATOR: [ComboPart.COIN_VALIDATOR_MONEY, "+$%s "],
		ComboPart.STARTER: [ComboPart.STARTER_MULT, "+%s Mult je Kombinationswürfel"],
		ComboPart.RELAY: [ComboPart.RELAY_RETRIGGERS, " %s× zusätzlich"],
		ComboPart.OUTPUT_STAGE: [ComboPart.OUTPUT_STAGE_RETRIGGERS, " %s× zusätzlich"],
		ComboPart.SERIES_TERMINAL: [ComboPart.SERIES_TERMINAL_POINTS, "+%s Punkte"],
		ComboPart.POWER_PICKUP: [ComboPart.POWER_PICKUP_ENERGY, "+%s ⚡"],
		ComboPart.COUNTER: [ComboPart.COUNTER_GROWTH, "um +%s bei"],
	}
	for id: String in tables:
		for level in [1, 2, 3, 4, 5]:
			var needle: String = tables[id][1] % ScoreBreakdown.format_add(float(tables[id][0][level - 1]))
			assert_string_contains(_at(ComboPart.make(id), level).description, needle)
	for level in [1, 2, 3, 4, 5]:
		assert_string_contains(_at(ComboPart.series_terminal(), level).description,
			"+%d Mult" % ComboPart.SERIES_TERMINAL_MULT[level - 1])
		var shunt := _at(ComboPart.shunt(), level).description
		assert_eq(shunt.contains("%d× zusätzlich" % ComboPart.SHUNT_RETRIGGERS[level - 1]), level > 1)

func test_format_add_writes_a_german_comma() -> void:
	assert_eq(ScoreBreakdown.format_add(2.5), "2,5")
	assert_eq(ScoreBreakdown.format_add(5.0), "5")
	assert_eq(ScoreBreakdown.format_add(7), "7")

# --- Wer verschmilzt --------------------------------------------------------------

func test_only_true_twins_merge() -> void:
	var a := ComboPart.relay()
	assert_true(a.merges_with(ComboPart.relay()))
	assert_false(a.merges_with(a), "nie mit sich selbst")
	assert_false(a.merges_with(ComboPart.output_stage()))
	assert_false(a.merges_with(_at(ComboPart.relay(), 2)), "andere Stufe")
	assert_false(a.merges_with(null))
	assert_false(_at(ComboPart.relay(), 5).merges_with(_at(ComboPart.relay(), 5)), "V ist das Ende")
	assert_false(ComboPart.resonator().merges_with(ComboPart.resonator()), "ohne Stufen")

func test_counters_add_up() -> void:
	var out := _at(ComboPart.counter_part(), 1, 4).merged(_at(ComboPart.counter_part(), 1, 7))
	assert_eq(out.level, 2)
	assert_eq(out.counter, 11)

# --- Umstecken --------------------------------------------------------------------

func test_moving_onto_a_twin_merges_at_the_target() -> void:
	run.combo_parts[UPPER] = [_at(ComboPart.counter_part(), 1, 3), null, null]
	run.combo_parts[ROW] = [null, _at(ComboPart.counter_part(), 1, 2)]
	assert_true(run.move_part(UPPER, 0, ROW, 1))
	assert_null(run.parts_of(UPPER)[0], "die Quelle ist frei")
	assert_eq(run.parts_of(ROW)[1].level, 2)
	assert_eq(run.parts_of(ROW)[1].counter, 5)
	assert_true(run.pending_parts.is_empty())

func test_moving_onto_a_twin_in_the_same_row() -> void:
	run.combo_parts[ROW] = [ComboPart.relay(), ComboPart.relay()]
	assert_true(run.move_part(ROW, 0, ROW, 1))
	assert_null(run.parts_of(ROW)[0])
	assert_eq(run.parts_of(ROW)[1].level, 2)

func test_the_edit_window_guards_the_merge() -> void:
	run.combo_parts[ROW] = [ComboPart.relay(), ComboPart.relay()]
	assert_false(run.move_part(ROW, 0, ROW, 1, false))
	assert_eq(run.parts_of(ROW)[1].level, 1)
	run.stash_part(ComboPart.relay())
	assert_eq(run.install_target(ROW, 0, false), -1, "verschmelzen wie tauschen nur im Fenster")
	assert_eq(run.install_target(ROW, 0, true), 0)

func test_two_fives_only_swap() -> void:
	var a := _at(ComboPart.relay(), 5)
	var b := _at(ComboPart.relay(), 5)
	run.combo_parts[ROW] = [a, b]
	assert_true(run.move_part(ROW, 0, ROW, 1))
	assert_same(run.parts_of(ROW)[0], b)
	assert_same(run.parts_of(ROW)[1], a)

# --- Einbau -----------------------------------------------------------------------

func test_the_query_tells_the_result_and_changes_nothing() -> void:
	run.combo_parts[ROW] = [_at(ComboPart.counter_part(), 2, 6), ComboPart.relay()]
	var waiting := _at(ComboPart.counter_part(), 2, 1)
	var result := run.merge_result(waiting, ROW, 0)
	assert_eq(result.display_name, "Zählwerk III")
	assert_eq(result.counter, 7)
	assert_null(run.merge_result(waiting, ROW, 1))
	assert_null(run.merge_result(waiting, 0, 0), "ein leerer Platz verschmilzt nichts")
	assert_null(run.merge_result(waiting, ROW, 9))
	assert_eq(run.merge_targets(waiting), [Vector2i(ROW, 0)] as Array[Vector2i])
	assert_eq(run.parts_of(ROW)[0].level, 2)
	assert_eq(waiting.level, 2)

func test_installing_onto_a_twin_consumes_it_and_displaces_nothing() -> void:
	run.combo_parts[ROW] = [ComboPart.relay(), null]
	run.stash_part(ComboPart.relay())
	assert_null(run.install_displaces(ROW, 0), "nichts wird verdrängt")
	assert_true(run.install_pending_part(ROW, 0))
	assert_eq(run.parts_of(ROW)[0].level, 2)
	assert_null(run.parts_of(ROW)[1])
	assert_true(run.pending_parts.is_empty())

func test_a_full_board_still_places_a_twin() -> void:
	_fill_board()
	run.combo_parts[UPPER][1] = ComboPart.relay()
	assert_true(run.can_place(ComboPart.relay()))
	assert_false(run.can_place(ComboPart.starter()))
	run.stash_part(ComboPart.relay())
	assert_false(run.can_place(ComboPart.relay()), "der wartende hat den Zwilling schon")
	assert_true(run.install_pending_part(UPPER, 1))
	assert_eq(run.parts_of(UPPER)[1].level, 2)

func test_a_secret_offer_never_finds_a_twin() -> void:
	_fill_board()
	assert_true(run.secret_part_blocked({GameRun.OFFER_KIND: GameRun.KIND_PART, GameRun.OFFER_ITEM: ComboPart.amplifier_tube()}))

func test_four_ones_reach_a_three() -> void:
	run.combo_parts[UPPER] = [ComboPart.relay(), ComboPart.relay(), null]
	run.combo_parts[ROW] = [ComboPart.relay(), ComboPart.relay()]
	run.move_part(UPPER, 0, UPPER, 1)
	run.move_part(ROW, 0, ROW, 1)
	assert_true(run.move_part(ROW, 1, UPPER, 1))
	assert_eq(run.parts_of(UPPER)[1].display_name, "Relais III")
	assert_eq(ComboPartEffects.part_count(run.parts_of(UPPER)) + ComboPartEffects.part_count(run.parts_of(ROW)), 1)

func test_threes_and_fours_go_on_to_a_five() -> void:
	run.combo_parts[ROW] = [_at(ComboPart.relay(), 3), _at(ComboPart.relay(), 3), _at(ComboPart.relay(), 4)]
	assert_true(run.move_part(ROW, 0, ROW, 1))
	assert_eq(run.parts_of(ROW)[1].level, 4)
	assert_true(run.move_part(ROW, 1, ROW, 2))
	assert_eq(run.parts_of(ROW)[2].display_name, "Relais V")
