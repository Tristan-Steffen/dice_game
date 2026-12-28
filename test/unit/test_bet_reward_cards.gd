extends GutTest
## Der Gewinn einer Wette steht ab dem Auslegen fest: das gezeigte Stück ist das gebuchte.

const CLEAN := {"cleared": true, "farkled": false}

func before_each() -> void:
	SideBet.ENABLED = true

func after_each() -> void:
	SideBet.ENABLED = false

func test_the_shown_piece_is_the_booked_piece() -> void:
	var checked := 0
	for i in 40:
		var run := GameRun.new_run()
		for tier in [Pack.RARITY_COMMON, Pack.RARITY_RARE, Pack.RARITY_LEGENDARY]:
			run.pot.add_loot(PotPrize.money_piece(tier))
		var rng := RandomNumberGenerator.new()
		rng.seed = i
		for bet in SideBet.roll_offers(3, 10, 400, run, rng):
			var shown := bet.prize
			var label := bet.reward_label()
			assert_ne(label, "")
			assert_true(run.place_side_bet(bet), "jedes ausgelegte Angebot ist bezahlbar")
			bet.condition = SideBet.Condition.NO_FARKLE
			bet.clean = false
			var lying := run.pot.loot.size()
			assert_eq(run.resolve_side_bets(CLEAN, rng), [bet] as Array[SideBet])
			assert_same(bet.awarded[0], shown)
			assert_eq(run.pot.loot.size(), lying + (2 if bet.returns_stake else 1))
			assert_true(run.pot.has_loot(shown))
			assert_eq(bet.reward_label(), label)
			checked += 1
	assert_eq(checked, 120)
