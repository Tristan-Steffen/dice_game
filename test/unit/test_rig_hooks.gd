extends GutTest
## Neutrale Haken für das Rig und die Wetten im Lauf.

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
	assert_eq(run.rig.loot_loss(2), 2)
	assert_eq(run.credit_limit(), 0)

func test_can_afford_reads_the_credit_limit() -> void:
	run.money = 5
	assert_true(run.can_afford(5))
	assert_false(run.can_afford(6))

func test_bets_stay_when_the_bar_restarts() -> void:
	Drive.begin(run)
	var stake := PotPrize.money_piece(Pack.RARITY_COMMON)
	run.pot.add_loot(stake)
	var bet := SideBet._from_template(_template("overclocker"))
	bet.stake_loot(stake)
	assert_true(run.place_side_bet(bet))
	Drive.fill_center(run)
	assert_eq(run.active_side_bets, [bet] as Array[SideBet])
	assert_true(run.pot.loot.is_empty())
