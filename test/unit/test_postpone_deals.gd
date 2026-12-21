extends GutTest
## AUFSCHIEBEN trägt Deals (docs/plan_aufschub_deals.md): Vorschuß bucht Gems sofort, Hebel
## vervielfacht die Gems der aufgeschobenen Runde; Cold Storage läßt nur den Vorschuß.

var run: GameRun
var _chance := 0.0

func before_each() -> void:
	run = GameRun.new_run()
	run.money = 0
	_chance = PotPrize.MINT_CHANCE
	PotPrize.MINT_CHANCE = 0.0

func after_each() -> void:
	PotPrize.MINT_CHANCE = _chance

func _rng(s := 3) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = s
	return rng

func _to_offer() -> void:
	for i in GameRun.LEG_ROUNDS:
		run.advance_round()
	assert_true(run.boss_pending())

func test_every_offer_rolls_one_deal_of_each_kind() -> void:
	_to_offer()
	var deals := run.boss_deals()
	assert_eq(deals.size(), GameRun.DEAL_OFFER_COUNT)
	assert_eq(String(deals[0]["kind"]), GameRun.DEAL_ADVANCE, "erst der sichere")
	assert_eq(String(deals[1]["kind"]), GameRun.DEAL_LEVER, "dann der riskante")
	assert_eq(run.leg_state()["offer"]["deals"], deals, "die Karte zeigt die gebuchten Deals")

func test_the_deal_values_grow_with_each_postponement() -> void:
	for postponed in 4:
		run.postponed = postponed
		for i in 40:
			var deals := run.roll_deals(_rng(i))
			var base := float(GameRun.DEAL_GEMS_BASE + GameRun.DEAL_GEMS_STEP * postponed)
			assert_between(int(deals[0]["gems"]), floori(base * 0.9), ceili(base * 1.1), "±10 %")
			assert_eq(int(deals[1]["mult"]), GameRun.DEAL_MULT_BASE + postponed, "×3, ×4, ×5 …")

func test_the_increment_raises_the_advance() -> void:
	run.rig.add(Expansion.BACKUP)
	run.rig.install(Patch.make(Patch.INCREMENT, Patch.Rarity.LEGENDARY))
	var bonus := run.pot_deposit_bonus()
	assert_gt(bonus, 0.0)
	for i in 20:
		var gems := int(run.roll_deals(_rng(i))[0]["gems"])
		assert_between(gems, floori(GameRun.DEAL_GEMS_BASE * 0.9 * (1.0 + bonus)),
			ceili(GameRun.DEAL_GEMS_BASE * 1.1 * (1.0 + bonus)))

func test_the_advance_books_its_gems_with_the_postponement() -> void:
	_to_offer()
	var gems := int(run.boss_deals()[0]["gems"])
	var before := run.pot.value()
	var blind := run.blind_value
	assert_true(run.postpone_boss(0, _rng()))
	assert_eq(run.pot.value(), before + gems, "genau der gezeigte Wert")
	assert_eq(run.postponed, 1)
	assert_gt(run.blind_value, blind, "der Blind wächst")
	assert_eq(run.round_gem_mult, 1, "kein Hebel")
	assert_eq(String(run.last_deal["kind"]), GameRun.DEAL_ADVANCE)
	assert_eq(Pot.value_of((run.last_deal["receipt"] as Dictionary)["added"]), gems, "der Beleg rollt ein")

func test_an_unknown_deal_books_nothing() -> void:
	_to_offer()
	var before := run.pot.value()
	assert_false(run.postpone_boss(2))
	assert_false(run.postpone_boss(-1))
	assert_true(run.boss_pending(), "das Angebot liegt noch")
	assert_eq(run.postponed, 0)
	assert_eq(run.pot.value(), before)

func test_the_lever_multiplies_only_the_postponed_round() -> void:
	_to_offer()
	run.round_goal = 100
	var plain := run.pay_hand_gems(1000.0, _rng(5))
	assert_true(run.postpone_boss(1))
	assert_eq(run.round_gem_mult, GameRun.DEAL_MULT_BASE)
	assert_eq(run.pot.value(), int(plain["value"]), "der Hebel zahlt nichts sofort")
	run.round_goal = 100
	var levered := run.pay_hand_gems(1000.0, _rng(5))
	assert_almost_eq(float(levered["hand"]) / float(plain["hand"]), float(GameRun.DEAL_MULT_BASE), 0.05)
	assert_eq(int(run.pot_state()["gem_mult"]), GameRun.DEAL_MULT_BASE, "die Zählleiste liest den Hebel")
	run.advance_round()
	assert_eq(run.round_gem_mult, 1, "die nächste Runde zahlt wieder einfach")
	assert_true(run.boss_pending())
	assert_true(run.accept_boss())
	assert_eq(run.round_gem_mult, 1, "auch die Boss-Runde nicht")

func test_cold_storage_offers_only_the_advance() -> void:
	run.rig.add(Expansion.BACKUP)
	run.rig.install(Patch.make(Patch.COLD_STORAGE))
	_to_offer()
	var deals := run.boss_deals()
	assert_eq(deals.size(), 1)
	assert_eq(String(deals[0]["kind"]), GameRun.DEAL_ADVANCE)
	assert_false(run.postpone_boss(1), "kein Hebel zu wählen")
	assert_true(run.postpone_boss(0))

func test_release_pays_mult_per_postponement_this_leg() -> void:
	run.rig.add(Expansion.BACKUP)
	run.rig.install(Patch.make(Patch.RELEASE))
	run.postponed = 2
	var facts: Dictionary = run.rig_score_ctx()[DiceScoring.CTX_RIG_FACTS]
	assert_eq(int(facts["postponed"]), 2)
	var mult := 0.0
	for step: Dictionary in run.rig.hand_steps(DiceScoring.HAND_PRIORITY[0], facts):
		if String(step.get("patch", "")) == Patch.RELEASE:
			mult += float(step["mult"])
	assert_almost_eq(mult, 2.0 * float(Patch.CATALOG[Patch.RELEASE]["values"][0]), 0.001)
	_to_offer()
	run.accept_boss()
	run.boss_paid = false
	run.grant_boss_reward()
	run.take_pot()
	run.advance_round()
	assert_eq(run.postponed, 0, "die neue Etappe beginnt ohne Aufschub")
