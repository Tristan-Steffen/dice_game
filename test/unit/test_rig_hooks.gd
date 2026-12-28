extends GutTest
## Neutrale Haken für das Rig und die Wett-Regel der Boss-Runde.

const Drive := preload("res://test/stage_drive.gd")

var run: GameRun

func after_each() -> void:
	SideBet.ENABLED = false

func before_each() -> void:
	SideBet.ENABLED = true
	run = GameRun.new_run()

func _template(id: String) -> Dictionary:
	for t in SideBet.TEMPLATES:
		if t["id"] == id:
			return t
	return {}

func test_the_hooks_are_neutral() -> void:
	assert_almost_eq(run.pot_deposit_bonus(), 0.0, 0.0001)
	assert_almost_eq(float(run.next_fumble_cost()["share"]), ExpansionRig.FUMBLE_GEM_STEP, 0.0001)
	assert_eq(run.rig.take_bonus(), 0.0)
	assert_eq(run.credit_limit(), 0)

func test_can_afford_reads_the_credit_limit() -> void:
	run.money = 5
	assert_true(run.can_afford(5))
	assert_false(run.can_afford(6))

func test_bets_stay_when_the_bosses_come() -> void:
	Drive.begin(run)
	var bet := SideBet._from_template(_template("overclocker"))
	bet.stake_gem(Pack.RARITY_COMMON)
	run.pot.gems[100] = 5
	assert_true(run.place_side_bet(bet))
	var after_stake := run.pot.value()
	Drive.fight(run)
	assert_eq(run.active_side_bets.size(), 1, "der Ruf räumt keine Wette ab")
	assert_eq(run.pot.value(), after_stake)
	assert_true(run.can_place_side_bet(SideBet._from_template(_template("overclocker"))))
