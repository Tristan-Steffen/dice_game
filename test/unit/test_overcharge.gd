extends GutTest
## Überladungs-Balken (GameRun): Blind, ½, 1, 2, 4 Blinds; kumulative Schwellen,
## gefüllte Balken mit Deckel, Fortschritt mit Übertrag; die Boss-Runde hat einen.

func _run(goal: int = 400) -> GameRun:
	var run := GameRun.new_run()
	run.round_goal = goal
	return run

func test_bar_sizes_are_blind_half_one_two_four() -> void:
	var run := _run(400)
	assert_eq(run.stage_size(1), 400)
	assert_eq(run.stage_size(2), 200)
	assert_eq(run.stage_size(3), 400)
	assert_eq(run.stage_size(4), 800)
	assert_eq(run.stage_size(5), 1600)

func test_cumulative_thresholds() -> void:
	var run := _run(400)
	assert_eq(run.cumulative_threshold(1), 400)
	assert_eq(run.cumulative_threshold(2), 600)
	assert_eq(run.cumulative_threshold(3), 1000)
	assert_eq(run.cumulative_threshold(4), 1800)
	assert_eq(run.cumulative_threshold(5), 3400)

func test_stages_cleared_on_boundaries() -> void:
	var run := _run(400)
	assert_eq(run.stages_cleared(0), 0)
	assert_eq(run.stages_cleared(399), 0)
	assert_eq(run.stages_cleared(400), 1, "genau auf der Schwelle zählt als geräumt")
	assert_eq(run.stages_cleared(599), 1)
	assert_eq(run.stages_cleared(600), 2)
	assert_eq(run.stages_cleared(3400), 5)

func test_stages_have_no_cap() -> void:
	var run := _run(400)
	assert_eq(run.stages_cleared(6600), 6)
	assert_eq(run.stages_cleared(999999), 13)
	assert_eq(run.stages_cleared(0), 0)
	run.round_goal = 0
	assert_eq(run.stages_cleared(10), GameRun.STAGE_GUARD, "ohne Ziel hält nur die Sicherung")

func test_the_boss_round_overcharges_too() -> void:
	var run := _run(400)
	run.in_boss_round = true
	assert_eq(run.stages_cleared(1000), 3)
	assert_eq(run.thresholds_crossed(0, 1000), [400.0, 600.0, 1000.0] as Array[float])

func test_round_energy() -> void:
	var run := _run()
	assert_eq(run.round_energy(0), 0, "nicht geschafft zahlt nichts")
	assert_eq(run.round_energy(1), 1)
	assert_eq(run.round_energy(4), 1 + 3)

func test_round_income() -> void:
	var run := _run(400)
	assert_eq(run.round_income(0), 0, "nicht geschafft zahlt nichts")
	assert_eq(run.round_income(1), GameRun.ROUND_CLEAR_MONEY)
	assert_eq(run.round_income(4), 10 + 3 * 5)
	run.in_boss_round = true
	assert_eq(run.round_income(1), 10)
	assert_eq(run.round_income(4), 10 + 3 * 10, "Boss: jeder Balken über dem Ziel doppelt")

func test_stage_progress_carries_overflow() -> void:
	var run := _run(400)
	# 500 Punkte: Balken 1 voll, 100 tragen in Balken 2 (Größe 200) über.
	var p := run.stage_progress(500)
	assert_eq(p["stage"], 2)
	assert_eq(p["cleared"], 1)
	assert_eq(p["into_stage"], 100)
	assert_eq(p["stage_size"], 200)

func test_stage_progress_at_zero() -> void:
	var p := _run(400).stage_progress(0)
	assert_eq(p["stage"], 1)
	assert_eq(p["cleared"], 0)
	assert_eq(p["into_stage"], 0)
	assert_eq(p["stage_size"], 400)

func test_stage_progress_runs_past_the_fifth_bar() -> void:
	var p := _run(400).stage_progress(5000)
	assert_eq(p["cleared"], 5)
	assert_eq(p["stage"], 6)
	assert_eq(p["into_stage"], 1600)
	assert_eq(p["stage_size"], 3200)

func test_thresholds_crossed() -> void:
	var run := _run(400)
	assert_eq(run.thresholds_crossed(10, 390), [] as Array[float])
	assert_eq(run.thresholds_crossed(100, 500), [400.0] as Array[float])
	assert_eq(run.thresholds_crossed(100, 1200), [400.0, 600.0, 1000.0] as Array[float])
	assert_eq(run.thresholds_crossed(0, 400), [400.0] as Array[float], "genau auf der Schwelle zählt")
	assert_eq(run.thresholds_crossed(400, 500), [] as Array[float], "Untergrenze exklusiv")
	assert_eq(run.thresholds_crossed(0, 99999).size(), 9)

func test_high_flyer_pays_once_per_bar_when_it_fills() -> void:
	var run := _run(400)
	run.money = 0
	run.owned_charms.append(Charm.high_flyer())
	run.pay_overcharge(0, 400)
	assert_eq(run.money, 0, "der Blind ist keine Überladung")
	assert_true(run.last_flyer_payouts.is_empty())
	run.pay_overcharge(400, 600)
	assert_eq(run.money, CharmEffects.HIGH_FLYER_PER_STAGE, "Balken 2")
	assert_eq(run.last_flyer_payouts.size(), 1)
	assert_eq(int(run.last_flyer_payouts[0]["amount"]), 5)
	run.pay_overcharge(600, 700)
	assert_eq(run.money, 5, "kein neuer Balken")
	assert_true(run.last_flyer_payouts.is_empty())
	run.pay_overcharge(400, 600)
	assert_eq(run.money, 5, "nach einem Fumble zahlt derselbe Balken nicht noch einmal")
	run.pay_overcharge(600, 1000)
	assert_eq(run.money, 10)

func test_high_flyer_skips_the_blind_in_one_big_hand() -> void:
	var run := _run(400)
	run.money = 0
	run.owned_charms.append(Charm.high_flyer())
	run.pay_overcharge(0, 600)
	assert_eq(run.money, CharmEffects.HIGH_FLYER_PER_STAGE, "Blind und Balken 2 auf einmal: nur Balken 2")

func test_high_flyer_pays_per_copy_but_not_for_the_boss_goal() -> void:
	var run := _run(400)
	run.money = 0
	run.in_boss_round = true
	run.owned_charms.append(Charm.high_flyer())
	run.owned_charms.append(Charm.high_flyer())
	run.pay_overcharge(0, run.cumulative_threshold(1))
	assert_eq(run.money, 0, "das Boss-Ziel ist keine Überladung")
	run.pay_overcharge(run.cumulative_threshold(1), run.cumulative_threshold(2))
	assert_eq(run.money, 2 * CharmEffects.HIGH_FLYER_PER_STAGE, "je Exemplar, ungewichtet")
	assert_eq(run.last_flyer_payouts.size(), 2)
