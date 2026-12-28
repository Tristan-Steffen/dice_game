extends GutTest
## Tests der Orb-Zustandswechsel im TableScreen: Zähler-Orbs vs. Gesamt-Orb,
## Wertsetzung und Ziel-Blitz, Reset auf Ruhe. Baut einen echten TableScreen.

func _screen() -> TableScreen:
	var ts: TableScreen = add_child_autofree(TableScreen.new())
	ts.configure_pit_score(Vector2(600, 600), Vector2(1800, 600), Vector2(400, 400))
	return ts

func test_update_pit_score_shows_side_orbs_and_hides_total() -> void:
	var ts := _screen()
	ts.pit_total.visible = true
	ts.update_pit_score(120, 6)
	assert_true(ts.base_counter.visible, "Basis-Orb sichtbar")
	assert_true(ts.mult_counter.visible, "Mult-Orb sichtbar")
	assert_false(ts.pit_total.visible, "Gesamt-Orb ausgeblendet")
	assert_eq(ts.base_counter.value, 120)
	assert_eq(ts.mult_counter.value, 6)

func test_update_pit_total_sets_value() -> void:
	var ts := _screen()
	watch_signals(ts)
	ts.update_pit_total(900)
	assert_eq(ts.pit_total.value, 900.0)
	assert_signal_emitted(ts, "pit_total_raised")

func test_reset_collapses_to_dormant_side_orbs() -> void:
	var ts := _screen()
	ts.update_pit_score(120, 6)
	ts.reset_pit_score()
	assert_false(ts.pit_total.visible, "Gesamt-Orb weg")
	assert_true(ts.base_counter.visible)
	assert_true(ts.mult_counter.visible)
	assert_eq(ts.base_counter.value, 0, "Basis auf 0")
	assert_eq(ts.mult_counter.value, 0, "Mult auf 0")

func test_merge_orbs_returns_full_ceremony_duration() -> void:
	var ts := _screen()
	ts.update_pit_score(240, 12)
	var dur: float = ts.merge_orbs(2880, false)
	var expected := TableScreen.MERGE_CHARGE_TIME + TableScreen.MERGE_ORBIT_TIME \
		+ TableScreen.MERGE_HITSTOP + TableScreen.MERGE_HOLD
	assert_almost_eq(dur, expected, 0.001, "Gesamtdauer = Summe der vier Takte")

func test_merge_orbs_slams_after_energy_orbit_hitstop() -> void:
	var ts := _screen()
	ts.update_pit_score(240, 12)
	ts.merge_orbs(2880, false)
	# Einschlag nach Aufladen + Umkreisen + Hit-Stop (vor dem Halten).
	await wait_seconds(TableScreen.MERGE_CHARGE_TIME + TableScreen.MERGE_ORBIT_TIME \
		+ TableScreen.MERGE_HITSTOP + 0.15)
	assert_true(ts.pit_total.visible, "nach dem Einschlag trägt der Gesamt-Orb")
	assert_eq(ts.pit_total.value, 2880.0)
	assert_false(ts.base_counter.visible, "Seiten-Orbs verschmolzen")
	assert_false(ts.mult_counter.visible)

func test_crit_slams_the_mult_after_the_hitstop() -> void:
	var ts := _screen()
	ts.update_pit_score(120, 6)
	var dur: float = ts.crit_pit_mult(120, 24, 4)
	await wait_frames(2)
	assert_eq(ts.mult_counter.value, 6, "während des Hit-Stops steht der alte Mult")
	assert_true(ts.mult_counter.overbright, "der Orb spannt sich überhell an")
	await wait_seconds(TableScreen.CRIT_HITSTOP + 0.15)
	assert_eq(ts.mult_counter.value, 24, "nach dem Hit-Stop slammt der neue Mult")
	assert_eq(ts.base_counter.value, 120, "die Basis zieht normal nach")
	await wait_seconds(dur)
	assert_false(ts.mult_counter.overbright, "nach dem Beben wieder normal")
	assert_eq(ts.mult_counter.position, ts._mult_home, "Ruheplatz exakt wiederhergestellt")

func test_reset_aborts_a_running_crit() -> void:
	var ts := _screen()
	ts.update_pit_score(120, 6)
	ts.crit_pit_mult(120, 24, 4)
	ts.reset_pit_score()
	assert_eq(ts.mult_counter.value, 0, "Reset gewinnt")
	assert_false(ts.mult_counter.overbright)
	await wait_seconds(0.7)
	assert_eq(ts.mult_counter.value, 0, "der abgebrochene Krit setzt keinen Wert mehr")

## Die Gesamtzahl steht mit ihrer Frage auf dem Grubenboden; ohne Karte ist sie fort.
func test_the_total_asks_on_the_pit_floor() -> void:
	var ts := _screen()
	ts.ask_pit_total(StageText.pit_card({"phase": "fight"}, 270.0), 270.0)
	assert_true(ts.pit_total.visible)
	assert_eq(ts.pit_total.number_text(), "270 PUNKTE")
	assert_eq(ts.pit_total.question, StageText.ASK_BOSS)
	ts.ask_pit_total(StageText.pit_card({"phase": "fight"}, 0.0), 0.0)
	assert_false(ts.pit_total.visible)
