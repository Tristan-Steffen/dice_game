extends GutTest
## Was der Info-Schirm über den Verschmelzen-Tasten sagt.

const NUMBER := Engraving.CATEGORY_NUMBER

var run: GameRun

func before_each() -> void:
	run = GameRun.new_run()
	run.owned_packs.clear()

func _give(count: int) -> void:
	for i in count:
		var pack := Pack.number_pack()
		pack.stamp = BossStamp.make(BossStamp.PUNKT, [StampNet.value_cell(1)])
		run.grant_pack(pack)

func _info(sorts: Array[String], locked := false) -> Dictionary:
	return MergeText.info(run, sorts, [] as Array[int], locked)

func test_it_names_before_and_after() -> void:
	_give(4)
	var info := _info([NUMBER])
	assert_eq(info["sub"], "4 → 2 Stempel")
	assert_string_contains(info["body"], "Gewöhnlich 4 → 1")
	assert_string_contains(info["body"], "Ungewöhnlich 0 → 1")
	assert_string_contains(info["body"], MergeText.RANDOM)

func test_it_says_why_nothing_happens() -> void:
	_give(2)
	assert_string_contains(_info([NUMBER])["body"], MergeText.TOO_FEW)
	assert_eq(_info([Pack.SHELF_ESSENCE])["body"], MergeText.OFF)
	assert_eq(_info([NUMBER], true)["body"], MergeText.LOCKED)

func test_it_counts_the_kept_and_names_the_sort_that_is_off() -> void:
	_give(4)
	run.toggle_kept(run.owned_packs[0].pack_uid)
	var info := _info(GameRun.MERGE_SORTS.duplicate())
	assert_eq(info["title"], MergeText.TITLE_ALL)
	assert_string_contains(info["body"], "1 behalten")
	assert_string_contains(info["body"], "%s aus" % Pack.shelf_name(Pack.SHELF_ESSENCE))
