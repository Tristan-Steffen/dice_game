extends GutTest
## Stage: Plan der Etappen, Breiten, Chancen, Ende.

func test_the_plan_of_twelve_stages() -> void:
	assert_eq(Stage.LAST_STAGE, 12)
	assert_eq(range(1, 13).map(Stage.quarter_of), [1, 1, 1, 2, 2, 2, 3, 3, 3, 4, 4, 4])
	assert_eq(range(1, 13).filter(Stage.is_boss), [3, 6, 9, 12])
	for n in range(1, 13):
		var offer := Stage.offer_of(n)
		assert_eq(offer.size(), 0 if Stage.is_boss(n) else (1 if n == 1 else 3), str(n))
	assert_eq(Stage.offer_of(13), [])
	assert_eq(Stage.offer_of(5)[2], {"width": 14, "pieces": 3})

func test_every_quarter_is_wider_and_nothing_is_too_wide() -> void:
	for q in Stage.QUARTERS - 1:
		for i in 3:
			assert_gt(Stage.WIDTHS[q + 1][i], Stage.WIDTHS[q][i])
	assert_lte(int(Stage.WIDTHS.back()[2]), 22)
	assert_eq(Stage.boss_length(4, 3), 64 + 3 * Stage.BOSS_PER_STEP)

func test_no_rarity_is_more_common_than_the_one_before() -> void:
	for rise in 80:
		var odds := Stage.odds_at(rise)
		var sum := 0.0
		for tier in Pack.RARITIES:
			sum += odds[tier]
			if tier > 0:
				assert_lte(float(odds[tier]), float(odds[tier - 1]))
		assert_almost_eq(sum, 1.0, 0.0001)
		if rise > 0:
			assert_lt(float(odds[0]), float(Stage.odds_at(rise - 1)[0]), "höher hängt Selteneres")

func test_an_ordinary_stage_cannot_be_lost() -> void:
	var stage := Stage.new(1)
	assert_true(stage.can_finish())
	assert_eq(stage.conclude(0), "")
	assert_eq(stage.phase, Stage.Phase.WON)
	assert_eq(stage.write(5.0), {}, "danach schreibt nichts mehr")

func test_the_boss_wins_at_once_or_ends_the_run() -> void:
	var stage := Stage.new(3, null, BossString.new(16, 4))
	assert_false(stage.can_finish())
	stage.write(100.0)
	assert_eq(stage.conclude(1), "")
	assert_true(stage.is_running())
	var won := stage.copy()
	won.write(pow(2.0, 11))
	won.conclude(4)
	assert_eq(won.phase, Stage.Phase.WON)
	assert_eq(stage.conclude(0), Stage.LOST_BOSS)
	assert_eq([stage.phase, stage.lost_reason(0)], [Stage.Phase.LOST, Stage.LOST_BOSS])
