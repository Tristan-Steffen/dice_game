extends GutTest
## Expansions in der Wertung: jede Expansion und jeder Patch durch RoundEngine (feste Würfel,
## feste Seeds), dazu Schrittliste == score_category für zufällige Hände mit zufälligen Rigs.

const LEG := Patch.Rarity.LEGENDARY
const SEED := 4242
## Würfe ohne jede Kombination: vor einem Neuwurf eingesetzt, ist jeder Neuwurf sicher.
const JUNK := [1, 2, 3, 4, 6, 8]

const Drive := preload("res://test/stage_drive.gd")

var run: GameRun
var engine: RoundEngine
var log_lines: Array = []
var calls: Array = [DiceScoring.TWO_PAIR, DiceScoring.TWO_KIND, DiceScoring.THREE_KIND]
var mono_key := DiceScoring.FOUR_KIND

func before_each() -> void:
	ExpansionRig.ENABLED = true

func after_each() -> void:
	ExpansionRig.ENABLED = false

func _s(list: Array) -> Array[int]:
	var out: Array[int] = []
	out.assign(list)
	return out

func _die(value: int, material := "", essence := "") -> DieDefinition:
	var d := DieDefinition.fixed(value, "t%d" % value)
	for f in 6:
		if material != "":
			d.set_face_material(f, material)
	d.essence_id = essence
	return d

func _block(values: Array, materials: Array = []) -> Array:
	var out: Array = []
	for i in values.size():
		out.append(_die(int(values[i]), String(materials[i]) if i < materials.size() else ""))
	return out

## Patch id → Rig mit n Exemplaren (Firmware einmal), die Expansion kommt mit.
static func install(rig: ExpansionRig, patch_id: String, n := 5, rarity := LEG) -> void:
	var exp_id: String = Patch.CATALOG[patch_id]["exp"]
	if not rig.has(exp_id):
		rig.add(exp_id)
	var copies := 1 if Patch.is_firmware_id(patch_id) else n
	for i in copies:
		rig.install(Patch.make(patch_id, rarity))

func _new_run(blocks: Array, setup: Callable, charms: Array = []) -> void:
	run = GameRun.new_run()
	run.money = 0
	var pool: Array[DieDefinition] = []
	for block: Array in blocks:
		for d: DieDefinition in block:
			pool.append(d)
	run.owned_pool = pool
	for c: Charm in charms:
		run.owned_charms.append(c)
	setup.call(run.rig)
	engine = RoundEngine.new(run)
	log_lines = []

func _begin(goal: int) -> void:
	_open_stage(goal)
	if run.call_pending():
		run.announce(calls.slice(0, run.call_needed()))
	if run.monochrome_pending():
		run.choose_monochrome(mono_key)
	log_lines.append(["begin", run.money, run.energy, run.rig_round_begin])

func _open_stage(goal: int) -> void:
	engine.begin_stage()
	Drive.strip(run)
	Drive.set_goal(run, goal * 3)

## Blöcke der Reihe nach, wie sie im Szenario stehen.
func _next_block() -> void:
	if engine.has_rolled or not run.can_start_hand():
		return
	var most := -1
	for k in run.block_count():
		if run.uses_left(k) > 0 and (most < 0 or run.uses_left(k) > run.uses_left(most)):
			most = k
	engine.choose_block(most)

func _throw(keep: Array = [], safe := false) -> Dictionary:
	if safe:
		for i in RoundEngine.SLOT_COUNT:
			if engine.lying[i]:
				engine.values[i] = JUNK[i]
	_next_block()
	var r := engine.throw(_s(keep))
	log_lines.append(["throw", r.get("reason", "-"), r.get("fumble", false), engine.last_swap.get("booking", {}),
		r.get("rig", {}).get("kind", "")])
	return r

func _take() -> Dictionary:
	if not engine.has_rolled or engine.stage_over():
		return {}
	var r := engine.take(engine.best_selection(), Stage.CENTER)
	log_lines.append(["take", r.get("total", -1), r.get("key", ""), engine.last_take_rig])
	return r

func _hand(count: int) -> void:
	for i in count:
		_throw()
		_take()

func _finish() -> void:
	if engine.has_rolled:
		_take()
	Drive.win(run)
	var r := engine.finish()
	log_lines.append(["finish", r.get("money", 0), engine.last_rig_income, run.hands_left(), r.get("cleared_income", {}), engine.take_pot().get("money", 0)])

func _observe() -> String:
	var faces := 0
	var materials := []
	for d in run.owned_pool:
		for f in 6:
			faces += d.faces[f]
		materials.append(d.materials)
	return str([log_lines, run.money, run.energy, run.stage_points, run.pot.loot.size(), faces, materials,
		run.combo_growth, run.shader_growth, run.shop_price(100), run.credit_limit(), run.pot_payout_pending,
		run.hands_left(), run.rig.version_charge, run.rig.loop_count, run.rig.training_rounds])

# --- Szenarien je Expansion -----------------------------------------------------------

func _sc_rollback(setup: Callable) -> String:
	var blocks: Array = []
	for b in 5:
		blocks.append(_block([5, 5, 5, 5, 5, 5]))
	_new_run(blocks, setup)
	_begin(100000)
	_throw()
	_throw([0], true)
	log_lines.append(["undo", engine.undo()])
	_take()
	for h in 2:
		_throw()
		_throw([0, 1, 2, 3])
		_take()
	_finish()
	_begin(100000)
	_hand(1)
	_finish()
	return _observe()

func _sc_backup(setup: Callable) -> String:
	var blocks: Array = []
	for b in 5:
		blocks.append(_block([5, 5, 1, 2, 4, 8]))
	_new_run(blocks, setup)
	_begin(40)
	_hand(1)
	for i in 3:
		run.pot.add_loot(PotPrize.money_piece(Pack.RARITY_COMMON))
	for i in 2:
		_throw()
		_throw([0, 1])
	_finish()
	_begin(40)
	_hand(1)
	_finish()
	return _observe()

func _sc_bootloader(setup: Callable) -> String:
	var blocks: Array = []
	for b in 5:
		blocks.append(_block([5, 5, 1, 2, 4, 8]))
	_new_run(blocks, setup)
	_begin(100000)
	_hand(4)
	_finish()
	return _observe()

func _sc_overflow(setup: Callable) -> String:
	var blocks: Array = []
	for b in 5:
		blocks.append(_block([5, 5, 1, 2, 4, 8]))
	_new_run(blocks, setup)
	run.money = -40
	_begin(100000)
	log_lines.append(["debt", run.money, run.shop_price(100), run.can_afford(15)])
	_hand(1)
	run.add_money(-(run.money + run.credit_limit()))
	log_lines.append(["limit", run.money, run.last_wraparound])
	_hand(1)
	_finish()
	run.money = 30
	_begin(100000)
	_hand(1)
	_finish()
	return _observe()

func _sc_prognose(setup: Callable) -> String:
	var two_pair := [5, 5, 3, 3, 1, 8]
	_new_run([_block(two_pair), _block(two_pair), _block([5, 5, 1, 2, 4, 8]), _block([5, 5, 5, 1, 2, 8]),
		_block(two_pair)], setup)
	_begin(100000)
	_hand(5)
	_finish()
	_begin(100000)
	_hand(2)
	_finish()
	return _observe()

func _sc_shader(setup: Callable) -> String:
	var blocks: Array = []
	for b in 5:
		var block := _block([5, 5, 5, 5, 1, 8], [DieMaterial.RUBY, DieMaterial.RUBY, DieMaterial.RUBY, DieMaterial.AMBER])
		for f in 6:
			(block[0] as DieDefinition).set_face_material(f, DieMaterial.RUBY, 3)
		blocks.append(block)
	_new_run(blocks, setup)
	_begin(100000)
	_hand(3)
	_finish()
	_begin(100000)
	_hand(2)
	_finish()
	return _observe()

func _sc_hot_swap(setup: Callable) -> String:
	var blocks: Array = []
	for b in 5:
		blocks.append(_block([5, 5, 5, 5, 5, 5], [DieMaterial.GOLD, DieMaterial.GOLD, DieMaterial.COPPER]))
	_new_run(blocks, setup)
	_begin(100000)
	_throw()
	_throw([0], true)
	_throw([0, 1, 2], true)
	_take()
	_hand(1)
	_throw()
	_throw([0, 1])
	_finish()
	return _observe()

func _sc_runtime(setup: Callable) -> String:
	var blocks: Array = []
	for b in 5:
		blocks.append(_block([5, 5, 5, 5, 5, 5], [DieMaterial.QUARTZ, "", DieMaterial.GLASS, DieMaterial.QUARTZ,
			DieMaterial.GLASS]))
	_new_run(blocks, setup)
	_begin(100000)
	_hand(2)
	_finish()
	return _observe()

func _sc_recursion(setup: Callable) -> String:
	var blocks: Array = []
	for b in 5:
		blocks.append(_block([6, 6, 6, 6, 6, 6], [DieMaterial.QUARTZ, DieMaterial.QUARTZ, DieMaterial.QUARTZ,
			DieMaterial.QUARTZ, DieMaterial.QUARTZ, DieMaterial.QUARTZ]))
	_new_run(blocks, setup, [Charm.rabbits_foot()])
	_begin(100000)
	_hand(3)
	_finish()
	_begin(100000)
	_hand(3)
	_finish()
	return _observe()

## Der Entlader wertet nicht: zwei Entladungen an der Bank, dann der nächste Rundenbeginn.
func _sc_entlader(setup: Callable) -> String:
	var blocks: Array = []
	for b in 5:
		blocks.append(_block([3, 3, 3, 3, 3, 3]))
	_new_run(blocks, setup)
	run.energy = 9
	var out := []
	for k in 2:
		var pack := Pack.number_pack()
		pack.stamp = BossStamp.make(BossStamp.PUNKT, [StampNet.value_cell(1)])
		pack.charges = 3
		pack.charges_max = 3
		run.grant_pack(pack)
		run.pressed_blocks.clear()
		var rng := RandomNumberGenerator.new()
		rng.seed = 11 + k
		var result := run.press_cards([{"uid": pack.pack_uid}], rng, true)
		out.append([(result.get("steps", []) as Array).size(), pack.charges, run.money])
	run.begin_stage()
	for die in run.owned_pool:
		out.append(die.faces)
	out.append(run.hands_left())
	return var_to_str(out)

const SCENARIOS := {
	Expansion.ROLLBACK: "_sc_rollback", Expansion.BACKUP: "_sc_backup", Expansion.BOOTLOADER: "_sc_bootloader",
	Expansion.OVERFLOW: "_sc_overflow", Expansion.PROGNOSE: "_sc_prognose", Expansion.SHADER: "_sc_shader",
	Expansion.HOT_SWAP: "_sc_hot_swap", Expansion.RUNTIME: "_sc_runtime", Expansion.RECURSION: "_sc_recursion",
	Expansion.ENTLADER: "_sc_entlader",
}
## UNUSED: geparkte Patches, deren Regel (Aufschub, Punktverlust beim Fumble,
## voller Topf beim Etappenbeginn) es in Etappen nicht gibt.
## HELPERS: Patches, die erst neben anderen etwas zu tun bekommen: [patch, Exemplare].
const UNUSED := [Patch.RELEASE, Patch.FALLBACK, Patch.BUFFER]
const HELPERS := {
	Patch.RETURN_VALUE: [[Patch.BRANCHING, 4]],
}

func _play(scenario: String, setup: Callable) -> String:
	seed(SEED)
	return call(scenario, setup)

func _sweep(expansion_id: String) -> void:
	var scenario: String = SCENARIOS[expansion_id]
	var bare := _play(scenario, func(_r: ExpansionRig) -> void: pass)
	var plain := _play(scenario, func(r: ExpansionRig) -> void: r.add(expansion_id))
	assert_ne(plain, bare, "%s ändert das Spiel" % expansion_id)
	assert_eq(_play(scenario, func(r: ExpansionRig) -> void: r.add(expansion_id)), plain, "%s ist wiederholbar" % expansion_id)
	var ids := Patch.ids_for(expansion_id)
	ids.append_array(Patch.firmware_for(expansion_id))
	for patch_id in ids:
		if UNUSED.has(patch_id):
			continue
		var helpers: Array = HELPERS.get(patch_id, [])
		var n := 1 if not helpers.is_empty() else 5
		var base_setup := func(r: ExpansionRig) -> void:
			r.add(expansion_id)
			for h: Array in helpers:
				install(r, h[0], h[1])
		var patched_setup := func(r: ExpansionRig) -> void:
			base_setup.call(r)
			install(r, patch_id, n)
		var base := plain if helpers.is_empty() else _play(scenario, base_setup)
		assert_ne(_play(scenario, patched_setup), base, "Patch %s wirkt im Spiel" % patch_id)

func test_rollback_and_its_patches() -> void:
	_sweep(Expansion.ROLLBACK)

func test_backup_and_its_patches() -> void:
	_sweep(Expansion.BACKUP)

func test_bootloader_and_its_patches() -> void:
	_sweep(Expansion.BOOTLOADER)

func test_overflow_and_its_patches() -> void:
	_sweep(Expansion.OVERFLOW)

func test_prognose_and_its_patches() -> void:
	_sweep(Expansion.PROGNOSE)

func test_shader_and_its_patches() -> void:
	_sweep(Expansion.SHADER)

func test_hot_swap_and_its_patches() -> void:
	_sweep(Expansion.HOT_SWAP)

func test_runtime_and_its_patches() -> void:
	_sweep(Expansion.RUNTIME)

func test_recursion_and_its_patches() -> void:
	_sweep(Expansion.RECURSION)

func test_entlader_and_its_patches() -> void:
	_sweep(Expansion.ENTLADER)

func test_every_patch_is_swept() -> void:
	var swept := 0
	for e in Expansion.IDS:
		assert_true(SCENARIOS.has(e))
		swept += Patch.ids_for(e).size() + Patch.firmware_for(e).size()
	assert_eq(swept, Patch.CATALOG.size(), "jeder Patch und jede Firmware hat ein Szenario")

# --- Gezielte Regeln ---------------------------------------------------------------

func _pairs_run(setup: Callable) -> void:
	var blocks: Array = []
	for b in 5:
		blocks.append(_block([5, 5, 1, 2, 4, 8]))
	_new_run(blocks, setup)

func test_bootloader_first_hand_scores_nothing_but_is_taken() -> void:
	_pairs_run(func(r: ExpansionRig) -> void: r.add(Expansion.BOOTLOADER))
	_begin(100000)
	_throw()
	var preview := engine.preview(engine.best_selection())
	assert_eq(int(preview["total"]), 0, "die Vorschau zeigt die Null")
	var first := _take()
	assert_false(first.is_empty(), "die Hand bleibt nehmbar")
	assert_eq(int(first["total"]), 0)
	assert_eq(engine.hands_taken, 1)
	var second := _take_hand()
	assert_gt(int(second["total"]), 40, "die zweite Hand bekommt den Mult der ersten dazu")

func _take_hand() -> Dictionary:
	_throw()
	return _take()

func test_preview_exposes_the_final_factor() -> void:
	var rig := ExpansionRig.new()
	rig.add(Expansion.BOOTLOADER)
	var ctx := {DiceScoring.CTX_RIG: rig}
	var dice := _s([5, 5, 1, 2, 4, 8])
	var v := DiceScoring.base_mult_final(DiceScoring.TWO_KIND, dice, [] as Array[String], [] as Array[String], {}, ctx)
	assert_eq(v[2], 0.0, "Bootloader: erste Hand ×0")
	assert_eq(v[0], 20.0)
	assert_eq(DiceScoring.score_category(DiceScoring.TWO_KIND, dice, [] as Array[String], false, [] as Array[String], {}, ctx), 0)
	assert_eq(DiceScoring.best_hand(dice, [] as Array[String], false, [] as Array[String], {}, ctx)["key"], DiceScoring.TWO_KIND,
		"die Hand bleibt erkannt")

func test_fumble_compare_ignores_expansion_steps_and_finals() -> void:
	var rig := ExpansionRig.new()
	rig.add(Expansion.PROGNOSE)
	rig.set_calls([DiceScoring.SIX_KIND])
	var ctx := {DiceScoring.CTX_RIG: rig}
	var none: Array[String] = []
	var old := _s([5, 5, 1, 2, 4, 8])
	var better := _s([5, 5, 5, 2, 4, 8])
	assert_true(DiceScoring.is_strictly_better(better, old, none, none, none, {}, ctx), "ein höherer Rang bleibt sicher")
	rig = ExpansionRig.new()
	rig.add(Expansion.BOOTLOADER)
	ctx = {DiceScoring.CTX_RIG: rig}
	assert_true(DiceScoring.is_strictly_better(_s([8, 8, 1, 2, 4, 5]), old, none, none, none, {}, ctx),
		"die Null der ersten Hand macht keinen Neuwurf zum Fumble")
	var odds := RerollOdds.new(old, ["", "", "", "", "", ""] as Array[String],
		{4: {"values": [1, 2, 3, 4, 5, 6], "materials": []}}, none, {}, ctx)
	odds.step(100)
	assert_lt(odds.risk(), 1.0, "die Chance rechnet ohne Schluß-Faktoren")

func test_prognose_call_blocks_the_first_throw() -> void:
	_pairs_run(func(r: ExpansionRig) -> void: r.add(Expansion.PROGNOSE))
	_open_stage(100000)
	assert_true(run.call_pending())
	_next_block()
	assert_true(engine.throw().is_empty(), "ohne Ansage kein Wurf")
	assert_true(engine.announce([DiceScoring.TWO_PAIR]))
	assert_true(engine.announce([DiceScoring.THREE_KIND]), "änderbar bis zum ersten Wurf")
	assert_false(engine.throw().is_empty())
	assert_false(engine.announce([DiceScoring.TWO_PAIR]), "nach dem ersten Wurf steht sie")

func test_autopilot_calls_per_block() -> void:
	_pairs_run(func(r: ExpansionRig) -> void: install(r, Patch.AUTOPILOT))
	_open_stage(100000)
	assert_false(run.call_pending(), "der Autopilot sagt selbst an")
	assert_eq(run.rig.autopilot_calls.size(), ExpansionRig.AUTOPILOT_BLOCKS)
	_throw()
	assert_eq(run.autopilot_call(), run.rig.autopilot_calls[0])
	_take()
	_throw()
	assert_eq(run.autopilot_call(), run.rig.autopilot_calls[1], "der zweite Block hat seine eigene Ansage")

func test_shader_grows_the_running_hand_and_books_on_take() -> void:
	var blocks: Array = []
	for b in 5:
		blocks.append(_block([5, 5, 5, 5, 1, 8], [DieMaterial.RUBY, DieMaterial.RUBY]))
	_new_run(blocks, func(r: ExpansionRig) -> void: r.add(Expansion.SHADER))
	_begin(100000)
	_throw()
	var preview := engine.preview(engine.best_selection())
	var combo: Dictionary = preview["breakdown"]["combo"]
	assert_eq(int(combo["base_add"]), 25 + 8, "zwei Materialien: +8 Basis schon in dieser Hand")
	assert_almost_eq(float(combo["mult_add"]), 4.0 + 1.0, 0.001)
	_take()
	assert_eq(run.shader_growth_of(DiceScoring.FOUR_KIND), Vector2(8, 1), "dauerhaft gebucht")

func test_hot_swap_fires_the_given_up_face() -> void:
	var blocks: Array = []
	for b in 5:
		blocks.append(_block([5, 5, 5, 5, 5, 5], [DieMaterial.GOLD]))
	_new_run(blocks, func(r: ExpansionRig) -> void: r.add(Expansion.HOT_SWAP))
	_begin(100000)
	_throw()
	assert_true(engine.last_swap["fires"].is_empty(), "der erste Wurf löst ohne Plug and Play nichts aus")
	var money := run.money
	_throw([1, 2, 3, 4, 5], true)
	var fires: Array = engine.last_swap["fires"]
	assert_eq(fires.size(), 1)
	assert_eq(int(fires[0]["slot"]), 0)
	assert_eq(int(fires[0]["value"]), 5)
	assert_gt(run.money, money, "Gold zahlt sofort")
	assert_almost_eq(float(run.rig.carry["base"]), 5.0, 0.001, "die Augen gehen ins Guthaben der Hand")
	var taken := _take()
	var found := false
	for step: Dictionary in taken["breakdown"]["expansion_steps"]:
		found = found or step["expansion"] == Expansion.HOT_SWAP
	assert_true(found, "das Guthaben steht als Schritt in der Wertung")

func test_hot_swap_is_silent_under_the_anchor_and_plug_and_play_fires_the_landing() -> void:
	var blocks: Array = []
	for b in 5:
		blocks.append(_block([5, 5, 5, 5, 5, 5]))
	_new_run(blocks, func(r: ExpansionRig) -> void: install(r, Patch.PLUG_AND_PLAY), [Charm.anchor()])
	_begin(100000)
	_throw()
	assert_eq(engine.last_swap["fires"].size(), 6, "alle sechs lösen beim Landen aus")
	_throw([0])
	assert_eq(engine.last_swap["fires"].size(), 0, "unter dem Anker löst nichts aus")

func test_runtime_passes_quartz_without_changing_dice() -> void:
	var blocks: Array = []
	for b in 5:
		blocks.append(_block([5, 5, 5, 5, 5, 5], [DieMaterial.QUARTZ]))
	_new_run(blocks, func(r: ExpansionRig) -> void: r.add(Expansion.RUNTIME))
	_begin(100000)
	_throw()
	var taken := _take()
	var groups: Array = []
	for step: Dictionary in taken["breakdown"]["die_steps"]:
		if int(step["slot"]) == 1:
			groups = step["die_triggers"]
	assert_eq(groups[0]["firings"].size(), 2, "das Quarz von links zündet den rechten Nachbarn zweimal")
	for f in 6:
		assert_eq(run.owned_pool[1].materials[f], "", "der Würfel selbst trägt kein Quarz")

func test_recursion_plan_is_mirrored_by_every_run() -> void:
	var blocks: Array = []
	for b in 5:
		blocks.append(_block([6, 6, 6, 6, 6, 6], [DieMaterial.QUARTZ, DieMaterial.BONE]))
	_new_run(blocks, func(r: ExpansionRig) -> void:
		r.add(Expansion.RUNTIME)
		install(r, Patch.BRANCHING, 5), [Charm.rabbits_foot()])
	seed(SEED)
	_begin(100000)
	_throw()
	var before := run.owned_pool[1].faces.duplicate()
	var taken := _take()
	var breakdown: Dictionary = taken["breakdown"]
	assert_false(breakdown["rig"]["chain"].is_empty(), "die Kette ist beim Nehmen gewürfelt")
	var bone_step: Dictionary = {}
	for step: Dictionary in breakdown["die_steps"]:
		if int(step["slot"]) == 1:
			bone_step = step
	var last_value := -1
	var firings := 0
	for group: Dictionary in bone_step["die_triggers"]:
		for firing: Dictionary in group["firings"]:
			last_value = int(firing["value_after"])
			firings += 1
	assert_gte(firings, 3)
	assert_gt(int(breakdown["rig"]["chain"]["links"]), 0, "die Kette zündet weiter")
	var changed := -1
	for f in 6:
		if run.owned_pool[1].faces[f] != before[f]:
			changed = run.owned_pool[1].faces[f]
	assert_eq(changed, last_value, "Schrittliste und Würfel enden auf derselben Zahl")

# --- Deckung: Schrittliste == Wertung für zufällige Rigs ---------------------------

const SWEEP_CHARMS := [Charm.RABBITS_FOOT, Charm.ECHO_CHAMBER, Charm.WATERFALL, Charm.DOUBLE_BOTTOM,
	Charm.FULL_COUNTER, Charm.METRONOME, Charm.SIX_PACK, Charm.PROTECTION_MONEY]
const SWEEP_SOULS := [Essence.ARGON, Essence.XENON, Essence.OXYGEN, Essence.FIREDAMP, Essence.NITROGEN,
	Essence.QUINTESSENCE, Essence.VARNISH]
const SWEEP_PARTS: Array[String] = [ComboPart.RELAY, ComboPart.OUTPUT_STAGE, ComboPart.SHUNT,
	ComboPart.SOLDER_JOINT, ComboPart.COUNTER, ComboPart.COUPLING, ComboPart.STARTER]
const SWEEP_MATERIALS := ["", "", DieMaterial.RUBY, DieMaterial.AMBER, DieMaterial.GLASS, DieMaterial.BONE,
	DieMaterial.GOLD, DieMaterial.COPPER, DieMaterial.QUARTZ, DieMaterial.QUARTZ]

func _random_rig(rng: RandomNumberGenerator) -> ExpansionRig:
	var rig := ExpansionRig.new()
	var pool: Array = Expansion.IDS.duplicate()
	for i in rng.randi_range(1, 3):
		rig.add(pool.pop_at(rng.randi_range(0, pool.size() - 1)))
	for e in rig.owned:
		var ids := Patch.ids_for(e.id)
		ids.append_array(Patch.firmware_for(e.id))
		for k in rng.randi_range(0, 5):
			var p := Patch.make(ids[rng.randi_range(0, ids.size() - 1)], rng.randi_range(0, LEG))
			if rig.install_error(p) == "":
				rig.install(p)
	rig.carry = {"base": float(rng.randi_range(0, 30)), "mult": float(rng.randi_range(0, 6)),
		"crits": [1.5] if rng.randf() < 0.3 else []}
	rig.crash_mult = float(rng.randi_range(0, 8))
	rig.diff_base = float(rng.randi_range(0, 20))
	rig.debt_streak = rng.randi_range(0, 3)
	rig.training_rounds = rng.randi_range(0, 2)
	rig.memo_longest = rng.randi_range(0, 3)
	if rng.randf() < 0.5:
		rig.boot_sources = [{"key": DiceScoring.TWO_KIND, "base": 30.0, "mult": 4.0, "index": 0}] as Array[Dictionary]
		rig.boot_hands = rng.randi_range(1, 3)
	if rig.call_needed() > 0:
		rig.set_calls(calls.slice(0, rig.call_needed()))
	if rig.firmware(Patch.MONOCHROME):
		rig.set_mono(DiceScoring.HAND_PRIORITY[rng.randi_range(0, 11)])
	if rig.firmware(Patch.AUTOPILOT):
		rig.begin_round({}, rng)
	return rig

func test_breakdown_total_matches_scoring_for_random_rigs() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 99
	var mismatches: Array[String] = []
	var checked := 0
	for case in 240:
		var game := GameRun.new_run()
		game.rig = _random_rig(rng)
		var ids: Array[String] = []
		for k in rng.randi_range(0, 3):
			ids.append(SWEEP_CHARMS[rng.randi_range(0, SWEEP_CHARMS.size() - 1)])
		var dice: Array[int] = []
		var mats: Array[String] = []
		var essences := {}
		var defs: Array[DieDefinition] = []
		var faces: Array[int] = []
		for i in 6:
			var v := rng.randi_range(1, 6) if rng.randf() < 0.7 else 5
			dice.append(v)
			mats.append(SWEEP_MATERIALS[rng.randi_range(0, SWEEP_MATERIALS.size() - 1)])
			var d := _die(v, mats[i])
			if rng.randf() < 0.15:
				d.essence_id = SWEEP_SOULS[rng.randi_range(0, SWEEP_SOULS.size() - 1)]
				essences[i] = d.essence_id
			defs.append(d)
			faces.append(0)
		var parts := {}
		if rng.randf() < 0.5:
			for row in ComboRows.ROWS:
				var sockets: Array = []
				for slot in ComboRows.slots_of(row):
					var part := ComboPart.make(SWEEP_PARTS[rng.randi_range(0, SWEEP_PARTS.size() - 1)])
					if part.has_levels():
						part.level = rng.randi_range(1, ComboPart.MAX_LEVEL)
					sockets.append(part)
				parts[row] = sockets
		var ctx := {DiceScoring.CTX_ESSENCES: essences,
			DiceScoring.CTX_BLOCK_HANDS: rng.randi_range(0, 2), DiceScoring.CTX_FIRST_HAND: rng.randf() < 0.5,
			DiceScoring.CTX_SHUNTED: ComboPartEffects.shunted_keys(parts)}
		ctx.merge(game.rig_score_ctx())
		var key: String = DiceScoring.best_hand(dice, ids, false, mats, parts, ctx)["key"]
		if key == DiceScoring.NO_HAND:
			continue
		for id in ids:
			game.owned_charms.append(Charm._make(id, id, ""))
		var plan := game.roll_hand_chance(key, dice, mats, ctx, rng)
		if not plan.is_empty() and rng.randf() < 0.8:
			ctx[DiceScoring.CTX_RIG_PLAN] = plan
		checked += 1
		var bd := ScoreBreakdown.build(key, dice, ids, false, mats, parts, ctx)
		var final_x := 1.0
		for step: Dictionary in bd["final_steps"]:
			final_x *= float(step["x"])
		var own := ceili(float(bd["base"]) * float(bd["mult"]) * final_x)
		var expected := DiceScoring.score_category(key, dice, ids, false, mats, parts, ctx)
		if own != expected or float(bd["total"]) != float(expected):
			mismatches.append("#%d %s %s: %d, %d≠%d" % [case, key, str(game.rig.owned_ids()), own, int(bd["total"]), expected])
			continue
		# Dieselbe Verschachtelung im Nehmen: Zündungs-Plan und Würfel enden wie die Schrittliste.
		var shape := DiceScoring.hand_shape(key, dice, ids, ctx)
		var chip := ComboPartEffects.merged_chip(ComboPartEffects.chip(parts, key), ComboRows.factor_of(ComboRows.row_of(key)), 0)
		var sets := DiceScoring.counted_essences(ctx, shape["order"], ids)
		var money_plan := MaterialEffects.plan_activation_money(defs, faces, mats, shape["scored"], ids,
			int(shape["echo_slot"]), sets, shape["order"], false, int(ctx[DiceScoring.CTX_BLOCK_HANDS]),
			shape["participating"], chip, bd["rig"], 0)
		MaterialEffects.apply_take_effects(defs, faces, mats, shape["scored"], ids, int(shape["echo_slot"]), sets,
			shape["order"], false, _s([0, 1, 2, 3, 4, 5]), int(ctx[DiceScoring.CTX_BLOCK_HANDS]), 0, [] as Array[DieDefinition],
			shape["participating"], 0, chip, bd["rig"])
		for step: Dictionary in bd["die_steps"]:
			var slot := int(step["slot"])
			var groups: Array = step["die_triggers"]
			var planned: Array = money_plan[slot]["groups"] if money_plan.has(slot) else []
			if planned.size() != groups.size():
				mismatches.append("#%d Gruppen %d: %d≠%d" % [case, slot, planned.size(), groups.size()])
				continue
			var last := -1
			for g in groups.size():
				if (planned[g]["firings"] as Array).size() != (groups[g]["firings"] as Array).size():
					mismatches.append("#%d Zündungen %d/%d" % [case, slot, g])
				for firing: Dictionary in groups[g]["firings"]:
					last = int(firing["value_after"])
			if last >= 0 and essences.is_empty() and defs[slot].faces[0] != last:
				mismatches.append("#%d Würfel %d: %d≠%d" % [case, slot, defs[slot].faces[0], last])
	assert_gt(checked, 150)
	assert_eq(mismatches, [] as Array[String], "%d Abweichungen: %s" % [mismatches.size(), ", ".join(mismatches.slice(0, 8))])
