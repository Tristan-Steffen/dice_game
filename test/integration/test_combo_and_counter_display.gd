extends GutTest
## Zwei Anzeige-Regeln: eine Zeile zeigt sofort den sicheren Wert der Module
## ihrer Reihe (die Anzeige selbst: test_combo_row_view), und ein Zähler-Charm zeigt seinen laufenden Stand dauerhaft am
## Dock-Pad.

# --- Kombinations-Zelle: sie rechnet, die Zeile spiegelt --------------------------------

func _cell(key: String) -> ComboCellView:
	var cell := ComboCellView.new()
	cell.combo_name = DiceScoring.label_for(key)
	add_child_autofree(cell)
	return cell

func test_fixed_combo_parts_raise_the_shown_values() -> void:
	var key: String = DiceScoring.HAND_PRIORITY[0]
	var flat := ComboPartEffects.display_values({}, key)
	var raised := ComboPartEffects.display_values({0: [ComboPart.series_terminal()]}, key)
	assert_eq(raised.x, flat.x + ComboPart.SERIES_TERMINAL_POINTS[0] * ComboRows.factor_of(0), "die Reihenklemme hebt die Basispunkte")
	assert_eq(raised.y, flat.y + ComboPart.SERIES_TERMINAL_MULT[0] * ComboRows.factor_of(0))

func test_die_and_crit_parts_do_not_show_on_the_line() -> void:
	# Die Zeile zeigt, was die Kombination SICHER bringt - nicht das Würfelglück.
	var key: String = DiceScoring.HAND_PRIORITY[0]
	var parts := {0: [ComboPart.relay(), ComboPart.amplifier_tube()]}
	assert_eq(ComboPartEffects.display_values(parts, key), ComboPartEffects.display_values({}, key))

func test_the_cell_reports_what_was_written_into_it() -> void:
	var key: String = DiceScoring.HAND_PRIORITY[0]
	var cell := _cell(key)
	var values := ComboPartEffects.display_values({0: [ComboPart.series_terminal()]}, key)
	cell.set_score(values.x, values.y)
	assert_eq(cell.points, values.x)
	assert_eq(cell.mult, values.y)

func test_the_spotlight_redemption_grows_the_combo() -> void:
	# claim_spotlight ist die Buchung hinter der Zeremonie - je Runde einmal.
	var run := GameRun.new_run()
	var key: String = DiceScoring.HAND_PRIORITY[0]
	run.spotlight_combo = key
	run.spotlight_claimed = false
	assert_true(run.claim_spotlight(key), "das Rampenlicht wird eingelöst")
	assert_eq(run.growth_of(key), Vector2i(GameRun.SPOTLIGHT_POINTS, GameRun.SPOTLIGHT_MULT))
	assert_false(run.claim_spotlight(key), "und nur einmal")

func test_a_clause_spotlight_is_redeemable_without_any_charm() -> void:
	var run := GameRun.new_run()
	run.owned_charms.clear()
	var key: String = DiceScoring.HAND_PRIORITY[1]
	run.spotlight_combo = key
	run.spotlight_claimed = false
	assert_true(run.claim_spotlight(key), "ohne Charm genauso einlösbar")
	assert_eq(run.growth_of(key), Vector2i(GameRun.SPOTLIGHT_POINTS, GameRun.SPOTLIGHT_MULT))

# --- Zähler-Charms am FRONT-DISPLAY ------------------------------------------------

func _row(count: int) -> CharmRowView:
	var row := CharmRowView.new()
	add_child_autofree(row)
	var charms: Array[Charm] = []
	for i in count:
		charms.append(Charm.rabbits_foot())
	row.set_charms(charms)
	return row

func test_the_old_penny_payout_is_one_formula() -> void:
	# Die Zeile zeigt, was die Abrechnung später bucht - eine Formel, zwei Leser.
	assert_eq(CharmEffects.old_penny_payout(0), 8, "erste Auszahlung: $8")
	assert_eq(CharmEffects.old_penny_payout(4), 20, "nach vier Auszahlungen: $20")
	assert_eq(CharmEffects.old_penny_payout(-2), 8, "kein negativer Zähler")

func test_the_payout_formula_matches_the_booking() -> void:
	var ids: Array[String] = [Charm.OLD_PENNY]
	for payouts in [0, 1, 5, 12]:
		var count: int = payouts
		var entries := CharmEffects.stage_end_income_entries(0, 0, ids, count)
		assert_eq(int(entries[0]["amount"]), CharmEffects.old_penny_payout(count),
			"Chip und Buchung sagen dasselbe (%d)" % count)

func test_setting_a_badge_shows_it_on_the_display_and_clearing_hides_it() -> void:
	var row := _row(2)
	row.set_badges({0: "$7"})
	assert_eq(row.readers[0].display_text(), "$7", "das Display trägt den Stand")
	row.set_badges({})
	assert_eq(row.readers[0].display_text(), "", "ohne Zähler bleibt es leer")

func test_badges_are_rebuilt_wholesale_not_patched() -> void:
	# Umsortieren und Käufe stellen die Reihe neu - set_badges setzt IMMER alle Plätze.
	var row := _row(3)
	row.set_badges({0: "+3", 2: "$5"})
	row.set_badges({1: "+9"})
	assert_eq(row.readers[0].display_text(), "", "der alte Platz ist geräumt")
	assert_eq(row.readers[1].display_text(), "+9", "und der neue gesetzt")

func test_an_empty_reader_shows_no_badge() -> void:
	var row := _row(1)
	row.set_badges({2: "+4"})
	assert_eq(row.readers[2].display_text(), "", "ein leeres Laufwerk zählt nichts")

func test_the_broken_mirror_counter_grows_with_farkles() -> void:
	var run := GameRun.new_run()
	assert_eq(run.farkle_count, 0, "ein frischer Lauf hat nichts zerbrochen")
	run.farkle_count += 1
	run.farkle_count += 1
	assert_eq(run.farkle_count, 2, "der Zähler wächst und bleibt")
