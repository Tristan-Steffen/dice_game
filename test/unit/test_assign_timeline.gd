extends GutTest
## Der Zeitplan einer Zuteilung (AssignTimeline).

const Drive := preload("res://test/stage_drive.gd")

func _run(seed_value := 5) -> GameRun:
	seed(seed_value)
	var run := GameRun.new_run()
	Drive.begin(run, 0, false)
	return run

func _of(plan: Dictionary, what: String) -> Array:
	return (plan["events"] as Array).filter(func(e: Dictionary) -> bool: return e["do"] == what)

func _dropped(plan: Dictionary) -> int:
	return _of(plan, AssignTimeline.DROP).reduce(func(n: int, e: Dictionary) -> int: return n + (e["items"] as Array).size(), 0)

func test_points_alone_only_fill() -> void:
	var plan := AssignTimeline.plan([Drive.assign(_run(), Stage.CENTER, 20.0)])
	assert_eq((plan["events"] as Array).map(func(e: Dictionary) -> String: return e["do"]), [AssignTimeline.FILL, AssignTimeline.BOOK])
	assert_almost_eq(float(plan["end"]), StageBarsView.FILL_TIME, 0.001)

func test_each_level_fills_faster_and_every_piece_arrives_once() -> void:
	var receipt := Drive.assign(_run(), Stage.CENTER, 3000.0)
	var plan := AssignTimeline.plan([receipt])
	var fills := _of(plan, AssignTimeline.FILL)
	assert_eq(fills.size(), (receipt["steps"] as Array).size())
	assert_gt(fills.size(), 3)
	for n in range(1, 4):
		assert_lt(float(fills[n]["time"]), float(fills[n - 1]["time"]))
	assert_eq(_dropped(plan), (receipt["pieces"] as Array).size())
	assert_eq(_of(plan, AssignTimeline.SEND).size(), int(receipt["sections"]))
	assert_lt(float(plan["end"]), AssignTimeline.MAX_TIME)
	var last := 0.0
	for event: Dictionary in plan["events"]:
		assert_gte(float(event["at"]), last)
		last = float(event["at"])
	assert_lte(last, float(plan["end"]))

func test_an_endless_hand_stays_bounded_and_loses_nothing() -> void:
	for points: float in [1.0e6, 1.0e12, 1.0e100]:
		var receipt := Drive.assign(_run(), Stage.CENTER, points)
		var plan := AssignTimeline.plan([receipt])
		assert_lte(float(plan["end"]), AssignTimeline.MAX_TIME + 0.5, "%s Punkte" % points)
		assert_eq(_dropped(plan), (receipt["pieces"] as Array).size())
		assert_eq(_of(plan, AssignTimeline.FILL).back()["view"], receipt["steps"].back()["view"], "der letzte Stand ist der gezeigte")

func test_a_full_amount_bar_raises_after_its_light() -> void:
	var plan := AssignTimeline.plan([Drive.fill(_run(), Stage.AMOUNT)])
	var raise: Dictionary = _of(plan, AssignTimeline.RAISE)[0]
	assert_gte(float(raise["at"]), StageBarsView.FILL_TIME)
	assert_eq(float(_of(plan, AssignTimeline.BOOK)[0]["at"]), float(raise["at"]), "vorher zeigt die Wanne sie nicht")

func test_the_word_for_the_goal_comes_once() -> void:
	for points: float in [0.0, 1.0e12]:
		var run := GameRun.new_run()
		Drive.skip_to(run, 3)
		Drive.begin(run, 0, false)
		var plan := AssignTimeline.plan([Drive.assign(run, Stage.CENTER, maxf(points, run.stage.points_needed()))])
		assert_eq(_of(plan, AssignTimeline.GOAL).size(), 1)
	assert_eq(_of(AssignTimeline.plan([Drive.assign(_run(), Stage.CENTER, 1.0e5)]), AssignTimeline.GOAL).size(), 0, "freie Etappen rufen nichts")

## Das Ziel steht im Beleg, in Leveln des Laufs: mit Nachlaß kein Vielfaches von zehn, später über den früheren Vierteln.
func test_the_goal_calls_at_its_own_level() -> void:
	for before: int in [0, 14]:
		var run := GameRun.new_run()
		run.goal_relief = 3
		Drive.skip_to(run, 3 if before == 0 else 6)
		if before > 0:
			run.quarter_levels.assign([before])
		Drive.begin(run, 0, false)
		run.stage.bars[Stage.CENTER]["runs"] = before
		var receipt := Drive.assign(run, Stage.CENTER, 1.0e12)
		assert_eq(int(receipt["target"]), before + 7)
		var steps := AssignTimeline.steps_of([receipt]).filter(func(step: Dictionary) -> bool: return step["goal"])
		assert_eq(steps.map(func(step: Dictionary) -> int: return step["level"]), [before + 6])

func test_the_raised_pieces_split_off_their_base() -> void:
	var run := _run()
	Drive.fill(run, Stage.AMOUNT)
	var receipt := Drive.fill(run, Stage.CENTER)
	var plan := AssignTimeline.plan([receipt])
	var splits := 0
	for event: Dictionary in _of(plan, AssignTimeline.DROP):
		splits += (event["splits"] as Dictionary).size()
	assert_eq(splits, (receipt["pieces"] as Array).filter(func(p: Dictionary) -> bool: return p["extra"]).size())
	assert_eq(splits, 2)

func test_many_pages_of_loot_stay_short() -> void:
	for count: int in [1, 25, 80, 900]:
		var pages := PotLootBody.take_pages(range(count))
		var time := 0.0
		for n in pages.size():
			time += PotLootBody.TAKE_PAGE_TIME * PotLootBody.take_pace_of(n, pages.size())
		assert_lte(time, 13.0, "%d Stücke" % count)
		assert_eq(pages.back().back(), count - 1, "Geld und Module kommen zuletzt immer")
