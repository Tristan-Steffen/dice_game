extends SceneTree
## Zeitprobe der Fumble-Chance (RerollOdds) mit typischer Ausstattung: Charms, Module, Materialien,
## eine Expansion. Je 1 bis 6 neu geworfene Würfel die Zeit bis done() und die Stufe. Aufruf:
##   Godot --headless --path . --quit-after 2000 --script tools/godot_reroll_odds_probe.gd

const TRIALS := 12

func _initialize() -> void:
	seed(4242)
	var run := GameRun.new_run()
	for charm in [Charm.rabbits_foot(), Charm.horseshoe(), Charm.echo_totem(), Charm.parrot_totem()]:
		run.owned_charms.append(charm)
	for k in 3:
		run.owned_pool[k].set_face_material(k, DieMaterial.RUBY)
		run.owned_pool[k + 3].set_face_material(k, DieMaterial.AMBER)
	run.stash_part(ComboPart.make(ComboPart.SERIES_RESISTOR))
	run.install_pending_part_at(0, ComboRows.row_of(DiceScoring.TWO_KIND), 0)
	run.stash_part(ComboPart.make(ComboPart.AMPLIFIER_TUBE))
	run.install_pending_part_at(0, ComboRows.row_of(DiceScoring.THREE_KIND), 1)
	run.rig.add(Expansion.SHADER)
	var engine := RoundEngine.new(run)
	engine.begin_round()
	engine.throw()
	var defs := engine.slot_defs
	var mats := engine.rolled_materials()
	var ctx := DiceScoring.safe_ctx(engine.score_ctx())
	print("CTX keys ", ctx.keys())
	var sample: Array[int] = []
	for i in 6:
		sample.append(int(defs[i].faces[i % defs[i].faces.size()]))
	var t0 := Time.get_ticks_usec()
	for r in 50:
		DiceScoring.shown_values(sample, run.charm_ids(), ctx)
	var t1 := Time.get_ticks_usec()
	var shown := DiceScoring.shown_values(sample, run.charm_ids(), ctx)
	for r in 50:
		for key in DiceScoring.HAND_PRIORITY:
			DiceScoring.qualifies(key, shown, ctx, run.charm_ids())
	var t2 := Time.get_ticks_usec()
	for r in 50:
		DiceScoring.score_category(DiceScoring.TWO_KIND, sample, run.charm_ids(), false, mats, run.scoring_parts(), ctx)
	var t3 := Time.get_ticks_usec()
	for r in 50:
		run.charm_ids()
	var t4 := Time.get_ticks_usec()
	var keys := DiceScoring.qualifying_keys(shown, ctx, run.charm_ids())
	var t5 := Time.get_ticks_usec()
	for r in 50:
		DiceScoring.qualifying_keys(shown, ctx, run.charm_ids())
	var t6 := Time.get_ticks_usec()
	for r in 50:
		for key in keys:
			DiceScoring.score_qualified(key, sample, shown, run.charm_ids(), mats, run.scoring_parts(), ctx)
	var t7 := Time.get_ticks_usec()
	print("TEIL qualifying_keys %.0f µs, score_qualified je Kombination %.0f µs (%s)" % [(t6 - t5) / 50.0,
		(t7 - t6) / 50.0 / maxf(1.0, keys.size()), keys])
	print("TEIL shown %.0f µs, qualifies (alle) %.0f µs, score_category %.0f µs, charm_ids %.0f µs" % [
		(t1 - t0) / 50.0, (t2 - t1) / 50.0, (t3 - t2) / 50.0, (t4 - t3) / 50.0])
	for n in range(1, 7):
		var total_ms := 0.0
		var worst := 0.0
		var steps: Array[int] = []
		var exact_steps: Array[int] = []
		var outcomes := 0
		for trial in TRIALS:
			var values: Array[int] = []
			for i in 6:
				values.append(int(defs[i].faces[randi() % defs[i].faces.size()]))
			var reroll := {}
			for slot in n:
				reroll[slot] = {"values": defs[slot].faces, "materials": defs[slot].materials}
			var start := Time.get_ticks_usec()
			var odds := RerollOdds.new(values, mats, reroll, run.charm_ids(), run.scoring_parts(), ctx, false, trial)
			while not odds.done():
				odds.step(64)
			var ms := float(Time.get_ticks_usec() - start) / 1000.0
			total_ms += ms
			worst = maxf(worst, ms)
			outcomes += odds.total
			steps.append(RerollOdds.risk_step(odds.risk()))
			if n <= 3:
				var exact := RerollOdds.new(values, mats, reroll, run.charm_ids(), run.scoring_parts(), ctx, false, trial, true)
				while not exact.done():
					exact.step(256)
				exact_steps.append(RerollOdds.risk_step(exact.risk()))
		print("REROLL %d Würfel: Schnitt %.1f ms, schlimmster %.1f ms, Ausgänge je Lauf %d, Stufen %s, genau %s" % [
			n, total_ms / TRIALS, worst, outcomes / TRIALS, steps, exact_steps])
	quit()
