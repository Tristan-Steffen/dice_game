extends GutTest
## PayoutLedgerView: die Auszahlungs-Seite des Rundenendes. Zeilen entstehen bei
## ihrer ERSTEN Meldung (Reihenfolge = Zeremonie), ticken danach hoch, die
## ⚡-Zeile steht getrennt und zählt nicht mit, und der Kassieren-Knopf gibt es
## erst, wenn die Zählerei durch ist.

var view: PayoutLedgerView

func before_each() -> void:
	view = PayoutLedgerView.new()
	view.size = Vector2(900, 950)
	add_child_autofree(view)
	view.layout()

func _rows() -> int:
	return view._rows_box.get_child_count()

func test_a_row_is_born_with_its_first_report() -> void:
	assert_eq(_rows(), 0, "vor der ersten Meldung steht keine Zeile")
	view.add_money("quota", "Quota", 5)
	assert_eq(_rows(), 1, "die erste Meldung legt ihre Zeile an")
	assert_eq(view.money_of("quota"), 5)

func test_a_second_report_counts_the_same_row_up() -> void:
	view.add_money("dice", "Übrige Würfel", 1)
	view.add_money("dice", "Übrige Würfel", 1)
	view.add_money("dice", "Übrige Würfel", 2)
	assert_eq(_rows(), 1, "dieselbe Quelle bleibt EINE Zeile")
	assert_eq(view.money_of("dice"), 4, "die Zeile tickt hoch")

func test_zero_reports_open_no_row() -> void:
	view.add_money("gold_vein", "Goldader", 0)
	assert_eq(_rows(), 0, "wer nichts zahlt, bekommt keine Zeile")
	assert_eq(view.money_total(), 0)

func test_the_total_is_the_sum_of_the_money_reports() -> void:
	view.add_money("quota", "Quota", 5)
	view.add_money("interest", "Zinsen", 3)
	view.add_money("dice", "Übrige Würfel", 2)
	view.add_money("dice", "Übrige Würfel", 2)
	assert_eq(view.money_total(), 12)

func test_energy_stands_apart_and_never_enters_the_total() -> void:
	view.add_money("quota", "Quota", 5)
	view.add_energy(3)
	view.add_energy(2)
	assert_eq(view.energy_total(), 5, "⚡ zählt für sich")
	assert_eq(view.money_total(), 5, "⚡ fließt nicht in die Geld-Summe")
	assert_eq(_rows(), 1, "die ⚡-Zeile ist keine Geld-Zeile")
	assert_true(view._energy_row.visible, "sie erscheint mit der ersten Energie")

func test_the_energy_row_stays_hidden_without_a_report() -> void:
	view.add_money("quota", "Quota", 5)
	assert_false(view._energy_row.visible, "ohne ⚡ keine ⚡-Zeile")

func test_the_row_order_is_the_report_order() -> void:
	view.add_money("quota", "Quota", 5)
	view.add_money("charm_2", "Zinsgroschen", 4)
	view.add_money("dice", "Übrige Würfel", 1)
	view.add_money("quota", "Quota", 1)  # ändert die Reihenfolge nicht
	assert_eq(view.row_ids(), ["quota", "charm_2", "dice"] as Array[String])

func test_reset_empties_everything() -> void:
	view.add_money("quota", "Quota", 5)
	view.add_energy(2)
	view.show_cashout()
	view.reset()
	await wait_frames(2)
	assert_eq(_rows(), 0, "keine Zeile überlebt")
	assert_eq(view.money_total(), 0)
	assert_eq(view.energy_total(), 0)
	assert_eq(view.row_ids(), [] as Array[String])
	assert_false(view._energy_row.visible)
	assert_false(view.cashout_button.visible, "und der Knopf ist wieder fort")

func test_the_cashout_button_shows_only_when_asked() -> void:
	assert_false(view.cashout_button.visible, "solange gezählt wird, gibt es nichts zu klicken")
	view.show_cashout()
	assert_true(view.cashout_button.visible)

func test_cashout_is_requested_only_after_the_press() -> void:
	# Zähler im Array: eine Lambda fängt Zahlen als KOPIE ein.
	var seen: Array[int] = [0]
	view.cashout_pressed.connect(func() -> void: seen[0] += 1)
	view.show_cashout()
	assert_false(view.cashout_requested, "der bloße Knopf verlangt nichts")
	view.cashout_button.pressed.emit()
	assert_true(view.cashout_requested)
	assert_eq(seen[0], 1)
	view.cashout_button.pressed.emit()
	assert_eq(seen[0], 1, "ein zweiter Druck kassiert nicht noch einmal")

func test_reset_reopens_the_button_for_the_next_round() -> void:
	view.show_cashout()
	view.cashout_button.pressed.emit()
	view.reset()
	view.show_cashout()
	assert_false(view.cashout_requested)
	assert_false(view.cashout_button.disabled, "die nächste Runde darf wieder kassieren")

func test_only_scene_root_reports_no_ui_window_knows_the_page() -> void:
	# ui/ malt nur - GEMELDET wird aus scene_root, sonst wüßte ein Fenster von der
	# Buchung. Ein Grep hält das fest.
	var dir := DirAccess.open("res://scripts/ui")
	assert_not_null(dir, "scripts/ui/ ist lesbar")
	for file in dir.get_files():
		if not file.ends_with(".gd") or file == "payout_ledger_view.gd":
			continue
		var text := FileAccess.get_file_as_string("res://scripts/ui/%s" % file)
		assert_false(text.contains("payout_ledger") or text.contains("PayoutLedgerView"),
			"%s greift auf die Auszahlungs-Seite zu" % file)

func test_a_boss_row_names_his_reward() -> void:
	view.set_note("boss_0", "Neon", Color.RED)
	assert_eq(view.note_of("boss_0"), "", "ohne Zeile keine Notiz")
	view.add_money("boss_0", "Gleichgewicht", 20)
	view.set_note("boss_0", "Sternschnuppe", Color.RED)
	view.set_note("boss_0", "Neon", Color.GREEN)
	assert_eq(view.note_of("boss_0"), "Neon")
	assert_eq(view.money_of("boss_0"), 20)
	view.add_money("boss_0", "Gleichgewicht", 5)
	assert_eq((view._rows["boss_0"]["value"] as Label).text, "+25$", "der Betrag bleibt rechts")
