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
	ts.ask_pit_total({"question": StageText.ASK_BAR, "tone": StageText.TONE_ASK}, 270.0)
	assert_true(ts.pit_total.visible)
	assert_eq(ts.pit_total.number_text(), "270 PUNKTE")
	assert_eq(ts.pit_total.question, StageText.ASK_BAR)
	ts.ask_pit_total({}, 0.0)
	assert_false(ts.pit_total.visible)

## Der Schacht um das Fenster der Grube.
const WELL := Rect2(1776, 1286, 1128, 588)

func _table() -> TableScreen:
	var ts: TableScreen = add_child_autofree(TableScreen.new())
	ts._z_span = TableScreen.RESOLUTION.x / TableScreen.COMBO_NOMINAL_PPW  # das Maß des echten Tisches
	var pit := Rect2(Vector2(1840, 1350), Vector2(1000, 460))
	ts.place_stage_bars(pit, 1068.0)
	ts.place_combo_cluster(Vector2(700, 1500))
	ts.place_hub(Vector2(2340, 2436), Vector2(1068, 1252), true)
	ts.place_pit_window(pit, 0.0, true)
	ts.place_pit_counters(WELL)
	ts.link_score_strips()
	return ts

## Die Zähler stehen in den oberen Ecken der Grube, und jedes Licht endet auf ihrer Zahl.
func test_the_light_runs_into_the_pit_corners() -> void:
	var ts := _table()
	for source in ["pit", "charm", "combos"]:
		for target in ["base", "mult"]:
			var counter := ts.base_counter if target == "base" else ts.mult_counter
			assert_true(WELL.encloses(Rect2(counter.position, counter.size)))
			var path := ts.score_route(Vector2(2300, 1500), source, target)
			var end := path[path.size() - 1]
			assert_almost_eq(end, counter.position + counter.value_anchor(), Vector2.ONE)
			assert_lt(end.y, WELL.position.y + WELL.size.y * 0.15, "auf dem oberen Rahmen")
			assert_eq(end.x < WELL.get_center().x, target == "base")
			for k in path.size() - 1:
				var d := path[k + 1] - path[k]
				assert_true(is_zero_approx(d.x) or is_zero_approx(d.y), "%s, Stück %d" % [source, k])

## Auch riesige Zahlen bleiben in ihrem Feld, bündig zur Ecke, und lassen den Lampen Platz.
func test_huge_counters_stay_in_their_corner() -> void:
	var ts := _table()
	ts.update_pit_score(123456789.0, 98765432.0)
	for counter: PitScoreView in [ts.base_counter, ts.mult_counter]:
		var wide := counter._wide(counter.number_text(), counter.fitted_px())
		assert_lte(wide, counter.size.x + 1.0)
		assert_almost_eq(counter.value_anchor().x, wide * 0.5 if counter == ts.base_counter else counter.size.x - wide * 0.5, 1.0)
	assert_lt(ts.base_counter.position.x + ts.base_counter.size.x, WELL.get_center().x)
	assert_gt(ts.mult_counter.position.x, WELL.get_center().x)

## Deckt etwas die Grube, sind sie fort und kehren mit ihrem Stand zurück.
func test_the_counters_leave_with_the_pit_screen() -> void:
	var ts := _table()
	ts.update_pit_score(120, 6)
	ts.set_counters_shown(false)
	assert_false(ts.base_counter.is_visible_in_tree())
	ts.set_counters_shown(true)
	assert_true(ts.base_counter.is_visible_in_tree())
	assert_eq(ts.base_counter.value, 120.0)

func test_the_bar_well_opens_and_closes_its_hole() -> void:
	var ts := _table()
	ts.set_bar_well(true)
	assert_eq(ts.pit_rect(TableScreen.PIT_BAR), ts.stage_bars.well_rect())
	ts.clear_lift_pits()
	assert_true(ts.pit_open(TableScreen.PIT_BAR), "ein Möbel bleibt offen")
	ts.set_bar_well(false)
	assert_false(ts.pit_open(TableScreen.PIT_BAR))
