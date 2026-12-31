extends GutTest
## Zugabe: sind alle Einsätze gespielt, folgt einmal je Etappe noch eine Hand mit einem Block nach Wahl; erst danach fällt das Urteil.

const Drive := preload("res://test/stage_drive.gd")
const HANDS := GameRun.BLOCK_COUNT * GameRun.USES_PER_BLOCK

var run: GameRun

func before_all() -> void:
	Prestige.ENABLED = true

func after_all() -> void:
	Prestige.ENABLED = false

func before_each() -> void:
	var prestige := Prestige.new()
	prestige.levels = {Upgrade.ENCORE: 1}
	run = GameRun.new_run(prestige)

func _begin(number := 1) -> void:
	Drive.skip_to(run, number)
	Drive.begin(run)
	Drive.set_goal(run, 1000000000)

func _next_block() -> void:
	for k in run.block_count():
		if run.choose_block(k):
			return

func _spend(hands: int) -> void:
	for i in hands:
		_next_block()
		run.book_hand(10.0, DiceScoring.TWO_KIND, Stage.CENTER)

func test_the_stage_counts_one_hand_more() -> void:
	assert_eq(run.hands_per_stage(), HANDS + 1)
	assert_eq(run.stage_state()["encore"], GameRun.ENCORE_AHEAD)
	_begin()
	assert_eq(run.hands_left(), HANDS, "die Zugabe zählt erst, wenn sie offen ist")
	assert_eq(run.stage_state()["encore"], GameRun.ENCORE_AHEAD)
	assert_eq(GameRun.new_run().stage_state()["encore"], "")

func test_the_last_hand_opens_it_for_every_block() -> void:
	_begin()
	_spend(HANDS)
	assert_true(run.encore_open)
	assert_true(run.stage_running(), "auch die freie Etappe wartet noch")
	assert_eq([run.hands_left(), run.block_uses, run.chosen_block], [1, [1, 1, 1] as Array[int], -1])
	for k in run.block_count():
		assert_true(run.choose_block(k), "Block %d" % k)
	assert_true(run.last_use())
	assert_eq(run.stage_state()["encore"], GameRun.ENCORE_OPEN)
	run.book_hand(10.0, DiceScoring.TWO_KIND, Stage.CENTER)
	assert_eq([run.encore_open, run.hands_left(), run.block_uses], [false, 0, [0, 0, 0] as Array[int]])
	assert_eq(run.stage.phase, Stage.Phase.WON)
	assert_eq(run.stage_state()["encore"], "")
	Drive.begin(run)
	assert_eq([run.encore_open, run.hands_left()], [false, HANDS])

func test_a_fumble_opens_and_ends_it_too() -> void:
	_begin(3)
	_spend(HANDS - 1)
	_next_block()
	assert_eq(String(run.book_fumble(false)["lost"]), "", "das Ziel ist noch nicht verfehlt")
	assert_true(run.encore_open)
	_next_block()
	assert_eq(String(run.book_fumble(false)["lost"]), Stage.LOST_NO_GOAL)

func test_the_goal_can_still_be_reached_in_it() -> void:
	_begin(3)
	_spend(HANDS)
	_next_block()
	var booking := run.book_hand(1.0e30, DiceScoring.TWO_KIND, Stage.CENTER)
	assert_eq([booking["lost"], booking["won"]], ["", true])

func test_finishing_brings_no_energy_for_it() -> void:
	_begin()
	_spend(HANDS)
	assert_true(run.can_finish_stage())
	assert_eq(run.stage_state()["finish_energy"], 0)
	var before := run.energy
	var win := run.finish_stage()
	assert_eq([int(win["hands"]), int(win["energy"]), run.energy - before], [0, 0, 0])
	assert_eq([run.encore_open, run.hands_left()], [false, 0])

func test_finishing_before_it_pays_only_the_normal_hands() -> void:
	_begin()
	_spend(HANDS - 2)
	assert_eq(run.stage_state()["finish_energy"], 2)
	assert_eq(int(run.finish_stage()["hands"]), 2)

func test_no_refund_reopens_it() -> void:
	run.owned_charms.append_array([Charm.recycling(), Charm.perpetual_motion()] as Array[Charm])
	_begin()
	for i in HANDS:
		_next_block()
		run.book_fumble(false)
	Drive.set_goal(run, 10)
	run.choose_block(1)
	var shown := run.preview_assign(Stage.AMOUNT, 50.0, {"combo": DiceScoring.TWO_KIND})
	assert_eq([shown["refunded_by"], shown["state"]["hands_left"]], ["", 0])
	var booking := run.book_hand(50.0, DiceScoring.TWO_KIND, Stage.AMOUNT)
	assert_eq([booking["refunded_by"], run.hands_left(), booking["won"]], ["", 0, true])

func test_a_refund_before_it_only_delays_it() -> void:
	run.owned_charms.append(Charm.recycling())
	_begin()
	_spend(HANDS)
	assert_eq([run.encore_open, run.hands_left()], [false, 1], "der Bumerang gab einen Einsatz zurück")
	_spend(1)
	assert_true(run.encore_open)

func test_the_preview_of_the_last_hand_shows_it() -> void:
	_begin(3)
	_spend(HANDS - 1)
	_next_block()
	var shown := run.preview_assign(Stage.CENTER, 10.0, {"combo": DiceScoring.TWO_KIND})
	assert_eq([shown["lost_reason"], shown["state"]["hands_left"], shown["state"]["encore"]], ["", 1, GameRun.ENCORE_OPEN])
	run.book_hand(10.0, DiceScoring.TWO_KIND, Stage.CENTER)
	for key: String in ["hands_left", "uses_left", "encore", "needed_per_hand", "finish_energy"]:
		assert_eq(run.stage_state()[key], shown["state"][key], key)

func test_the_need_counts_it_before_and_while_it_is_open() -> void:
	_begin(3)
	var state := run.stage_state()
	assert_almost_eq(float(state["needed_per_hand"]) * (HANDS + 1), float(state["points_needed"]), 1.0)
	_spend(HANDS)
	state = run.stage_state()
	assert_almost_eq(float(state["needed_per_hand"]), float(state["points_needed"]), 1.0)

func test_given_blocks_stay_out() -> void:
	run.retired_blocks = [1] as Array[int]
	_begin()
	_spend(4)
	assert_eq([run.encore_open, run.block_uses], [true, [1, 0, 1] as Array[int]])
	assert_false(run.choose_block(1))

func test_the_engine_plays_it() -> void:
	for i in run.owned_pool.size():
		run.owned_pool[i] = DieDefinition.fixed(6, "fest")
	var engine := RoundEngine.new(run)
	engine.begin_stage()
	Drive.strip(run)
	Drive.set_goal(run, 1000000000)
	var blocks: Array[int] = []
	while not engine.stage_over():
		var k := 2 if run.encore_open else blocks.size() % GameRun.BLOCK_COUNT
		assert_true(engine.choose_block(k))
		engine.throw()
		engine.take(engine.best_selection(), Stage.CENTER)
		blocks.append(k)
	assert_eq(blocks, [0, 1, 2, 0, 1, 2, 2] as Array[int])
	assert_true(engine.finish()["won"])

func test_the_words() -> void:
	_begin()
	_spend(HANDS)
	var state := run.stage_state()
	assert_eq(StageText.hands_figure(state).slice(0, 2), ["1", "Zugabe"])
	assert_string_contains(String(StageText.finish_card(state)["question"]), "Zugabe")
	assert_eq([StageText.log_card(state)["columns"], StageText.log_card(state)["left"]], [HANDS + 1, 1])
	for key in BlockPickerBody.model(state):
		assert_eq([key["encore"], key["live"], key["left"]], [true, true, 1])
