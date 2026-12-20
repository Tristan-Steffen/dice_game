extends GutTest
## Die Farben der Gems und die Zahlentexte des Topfs; am Zielbalken nur die fehlenden Punkte.
## Der Hub trägt keinen Topf mehr.

func test_helpers() -> void:
	assert_eq(PotReadoutView.group_digits(1234567), "1.234.567")
	assert_eq(PotReadoutView.group_digits(-1200), "-1.200")
	assert_eq(PotReadoutView.factor_text(3.0), "×3")
	assert_eq(PotReadoutView.factor_text(1.5), "×1,5")
	assert_eq(PotReadoutView.value_of({1: 2, 2: 1, 10: 1}), 14)
	assert_eq(Pot.count_of(PotReadoutView.counts_of({"parts": 3, "7": 2})), 0, "Unbekanntes fällt weg")
	assert_eq(int(PotReadoutView.counts_of({"5": 2})[5]), 2, "Schlüssel als Text zählen")

func test_the_run_state_feeds_counter_and_floor() -> void:
	var run := GameRun.new_run()
	run.apply_round_start_charms()
	run.pay_hand_gems(float(run.effective_goal()) * 10.0)
	var state := run.pot_state()
	var floor_state := PotFloorBody.normalize(state)
	var counts := PotReadoutView.counts_of(state)
	assert_gt(Pot.count_of(counts), 0)
	for d: int in Pot.DENOMS:
		assert_eq(int(floor_state[d]), int(state["gems"][d]), "der Körper liest denselben Stand")
		assert_eq(int(counts[d]), int(state["gems"][d]), "die Zählleiste auch")

func test_next_ware_view_names_only_the_missing_points() -> void:
	var state := {"missing_points": 1200, "bars_paid": 1}
	assert_false((autofree(NextWareView.new()) as Object).has_method("ware_text"), "die Gems einer Hand nennt der Balken nicht")
	assert_eq(NextWareView.note_text(state), "noch 1.200")
	var run := GameRun.new_run()
	assert_false(run.pot_state().has("next_ware"), "keine Sorte vorab")

func test_one_colour_per_digit_by_the_colour_law() -> void:
	assert_eq(PotReadoutView.tint(1), PotReadoutView.FACTOR_TEXT, "weiß wie der Faktor")
	var gold := TableScreen.TRAIL_MULT_COLOR
	var pink := TableScreen.CRIT_COLOR
	assert_eq(PotReadoutView.tint(50), Color(gold.r, gold.g, gold.b, 1.0), "die Fünf ist Mult-Gold")
	assert_eq(PotReadoutView.tint(1000), Color(pink.r, pink.g, pink.b, 1.0), "die Zehn ist Krit-Pink")
	assert_eq(PotReadoutView.tint(200), PotReadoutView.SAPPHIRE, "die Zwei ist Saphir")
	assert_ne(PotReadoutView.tint(1), CasinoStyle.MONEY, "Grün bleibt dem Geld")

func test_sapphire_is_deep_and_far_from_call_and_base() -> void:
	var s := PotReadoutView.SAPPHIRE
	var call := RigTable.CALL_COLOR
	var base := TableScreen.TRAIL_BASE_COLOR
	assert_lt(s.get_luminance(), call.get_luminance() - 0.15, "deutlich dunkler als die Ansage")
	assert_gt(Vector3(s.r - base.r, s.g - base.g, s.b - base.b).length(), 0.5, "weit weg vom Basis-Cyan")
	assert_gt(s.b, s.r + s.g, "ein Blau")

func test_the_hub_has_no_pot() -> void:
	var hub := HubView.new()
	hub.size = Vector2(1068, 1200)
	add_child_autofree(hub)
	hub.layout()
	await wait_frames(2)
	assert_false(hub.has_method("set_pot_state"))
	assert_null(hub.find_child("PotPanel", true, false))
