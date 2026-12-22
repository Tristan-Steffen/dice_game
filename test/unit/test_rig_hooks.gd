extends GutTest
## Neutrale Haken für das Rig und die Wett-Regel der Boss-Runde.

var run: GameRun

func before_each() -> void:
	run = GameRun.new_run()

func _template(id: String) -> Dictionary:
	for t in SideBet.TEMPLATES:
		if t["id"] == id:
			return t
	return {}

func test_the_hooks_are_neutral() -> void:
	assert_almost_eq(run.pot_deposit_bonus(), 0.0, 0.0001)
	assert_almost_eq(float(run.next_fumble_cost()["share"]), ExpansionRig.FUMBLE_GEM_STEP, 0.0001)
	assert_almost_eq(run.fumble_loss(), 0.5, 0.0001)
	assert_true(run.rig.lever_deal_allowed())
	assert_eq(run.rig.take_bonus(), 0.0)
	assert_eq(run.credit_limit(), 0)

func test_can_afford_reads_the_credit_limit() -> void:
	run.money = 5
	assert_true(run.can_afford(5))
	assert_false(run.can_afford(6))

func test_overcharge_bets_stand_in_the_boss_round() -> void:
	for i in GameRun.LEG_ROUNDS:
		run.advance_round()
	var bet := SideBet._from_template(_template("overclocker"))
	bet.stake_gem(Pack.RARITY_COMMON)
	run.pot.gems[100] = 5
	assert_true(run.place_side_bet(bet))
	var after_stake := run.pot.value()
	run.accept_boss()
	assert_eq(run.active_side_bets.size(), 1, "auch der Boss läßt sich überladen")
	assert_eq(run.pot.value(), after_stake)
	assert_true(run.can_place_side_bet(SideBet._from_template(_template("overclocker"))))
