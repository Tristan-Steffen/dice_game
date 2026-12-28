extends GutTest
## Die Wett-Fassung neben der Grube (BetSocketBody): Zustand an Lampen, Zeile und Rolladen, Gewinn in
## wahrer Größe, der Einsatz fährt mit hinab.

## Wie am Tisch: ein Drittel der Grubenhöhe, BET_DOCK_WIDTH_WORLD breit.
const SIZE := Vector2(3.78, 6.1)

func _socket() -> BetSocketBody:
	var body := BetSocketBody.new()
	add_child_autofree(body)
	body.setup(Vector3(1.0, 0.0, 15.0), SIZE)
	return body

func _state(mark: String, item := {}, more := {}) -> Dictionary:
	var out := {"state": mark, "goal": "Full House", "stand": "", "share": 0.0, "tint": Color.GREEN, "item": item}
	out.merge(more, true)
	return out

func _run(body: BetSocketBody, seconds: float) -> void:
	for i in int(seconds * 60.0):
		body._process(1.0 / 60.0)

func test_every_verdict_has_its_own_word_colour_and_icon() -> void:
	var body := _socket()
	for mark: String in [BetSocketBody.RUNNING, BetSocketBody.WON, BetSocketBody.LOST]:
		body.seat(_state(mark), true)
		assert_eq(body.line_text(1), String(BetSocketBody.WORDS[mark]), mark)
		for other: String in body._icons:
			assert_eq((body._icons[other] as Node3D).visible, other == mark, "%s zeigt nur sein Zeichen" % mark)
		assert_eq(body._lines[1].modulate, BetSocketBody.TONES[mark], "%s in seiner Farbe" % mark)

func test_lamps_run_blue_and_stand_still_once_decided() -> void:
	var body := _socket()
	body.seat(_state(BetSocketBody.RUNNING), true)
	var before := body._lamp_paint.duplicate()
	_run(body, 0.5)
	assert_ne(body._lamp_paint, before, "läuft: ein Licht wandert")
	body.seat(_state(BetSocketBody.WON), true)
	for i in body._lamp_paint.size():
		assert_eq(body.lamp_color(i), BetSocketBody.TONES[BetSocketBody.WON], "gewonnen: alle grün")
	body.seat(_state(BetSocketBody.LOST), true)
	var lost := body._lamp_paint.duplicate()
	_run(body, 0.5)
	assert_eq(body._lamp_paint, lost, "verloren: nichts bewegt sich")
	assert_gt(body.lamp_color(0).r, body.lamp_color(0).g * 2.0, "und alle sind rot")

func test_a_running_bet_reads_its_stand_and_falls_back_to_it_when_narrow() -> void:
	var body := _socket()
	body.seat(_state(BetSocketBody.RUNNING, {}, {"stand": "1 / 2"}), true)
	assert_eq(body.line_text(1), "LÄUFT  1 / 2")
	body.seat(_state(BetSocketBody.RUNNING, {}, {"stand": "123.456 / 200.000"}), true)
	assert_eq(body.line_text(1), "123.456 / 200.000", "zu lang: der Stand geht vor")
	body.seat(_state(BetSocketBody.WON, {}, {"stand": "2 / 2"}), true)
	assert_eq(body.line_text(1), "GEWONNEN", "entschieden zählt nur das Wort")

func test_the_shutter_is_closed_over_an_empty_place() -> void:
	var body := _socket()
	assert_true(body._lid.visible, "leer: zu")
	body.seat(_state(BetSocketBody.RUNNING, PotPrize.money_piece(0)), true)
	assert_false(body._lid.visible, "mit Gewinn: offen")
	body.seat(_state(BetSocketBody.LOST), true)
	assert_true(body._lid.visible, "verloren: zu")
	assert_null(body._prize)

func test_the_hard_state_equals_the_ridden_one() -> void:
	var item := PotPrize.powerbank_piece()
	var hard := _socket()
	hard.seat(_state(BetSocketBody.RUNNING, item), true)
	var ridden := _socket()
	ridden.seat(_state(BetSocketBody.RUNNING, item))
	assert_false(ridden.settled())
	_run(ridden, 1.5)
	assert_true(ridden.settled())
	assert_almost_eq(ridden._stage.position, hard._stage.position, Vector3.ONE * 0.001)
	assert_eq(ridden._prize.get_child_count(), hard._prize.get_child_count())

func test_the_stake_rides_down_before_the_prize_comes_up() -> void:
	var body := _socket()
	body.seat(_state(BetSocketBody.RUNNING, {}, {"waits": true}), true)
	var stake := Node3D.new()
	add_child(stake)
	body.take_stake([stake] as Array[Node3D])
	body.seat(_state(BetSocketBody.RUNNING, PotPrize.money_piece(0)))
	assert_null(body._prize, "erst muß der Einsatz fort sein")
	assert_eq(stake.get_parent(), body._stage)
	_run(body, 1.5)
	assert_true(stake.is_queued_for_deletion())
	assert_not_null(body._prize)
	assert_true(body.settled())

func test_a_won_prize_stands_higher() -> void:
	var body := _socket()
	body.seat(_state(BetSocketBody.RUNNING, PotPrize.money_piece(0)), true)
	var y := body._stage.position.y
	body.seat(_state(BetSocketBody.WON, PotPrize.money_piece(0)), true)
	assert_almost_eq(body._stage.position.y, y + BetSocketBody.WON_RISE, 0.001)

## Jede Art liegt in EINER Größe und innerhalb der Fassung; nur eine Diskette ragt nach oben hinaus.
func test_every_kind_lies_in_true_size_between_the_side_frames() -> void:
	var body := _socket()
	var run := GameRun.new_run()
	var items: Array[Dictionary] = [PotPrize.powerbank_piece()]
	var kinds := {}
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in 200:
		var item := StageRewards.roll_piece(run, i % 4, rng)
		var key := "%s%d" % [item["kind"], i % 4]
		if not kinds.has(key):
			kinds[key] = true
			items.append(item)
	for item in items:
		body.seat(_state(BetSocketBody.RUNNING, item), true)
		for piece: Node3D in body._prize.get_children():
			assert_almost_eq(piece.transform.basis.get_scale(), Vector3.ONE, Vector3.ONE * 0.001)
			var box := piece.transform * PotLootBody.item_bounds(piece)
			var name_of := PotPrize.item_name(item)
			if PotLootBody.kind_of(item) == PotLootBody.KIND_DISK:
				continue
			assert_lt(maxf(absf(box.position.z), absf(box.end.z)), SIZE.y * 0.5 + 0.35, "%s: seitlich" % name_of)

func test_every_short_goal_stays_readable() -> void:
	var body := _socket()
	for t: Dictionary in SideBet.TEMPLATES:
		var bet := SideBet._from_template(t, 200.0)
		body.seat(_state(BetSocketBody.RUNNING, {}, {"goal": bet.short_goal()}), true)
		assert_ne(bet.short_goal(), "")
		assert_gt(body.text_height(0), 0.5, "%s „%s“" % [bet.id, bet.short_goal()])

func _part_piece() -> Dictionary:
	return {"kind": PotPrize.ITEM_PART, "tier": 1, "part": ComboPart.make(ComboPart.SOLDER_JOINT)}

func test_a_module_stands_upright_beside_the_text() -> void:
	var body := _socket()
	for t: Dictionary in SideBet.TEMPLATES:
		var goal := SideBet._from_template(t, 200.0).short_goal()
		body.seat(_state(BetSocketBody.RUNNING, _part_piece(), {"goal": goal, "stand": "400 / 400"}), true)
		var piece := body._prize.get_child(0) as Node3D
		assert_eq(piece.transform.basis, Basis(), "aufrecht und in wahrer Größe")
		var box := (piece.global_transform * PotLootBody.item_bounds(piece)).grow(-0.001)
		var hole := body.hole_center() - body.global_position
		assert_lt(absf(box.end.x - body.global_position.x), hole.x + body.hole_half().x, "%s: im Schacht" % goal)
		assert_gt(box.position.x - body.global_position.x, hole.x - body.hole_half().x, "%s: im Schacht" % goal)
		for i in body._lines.size():
			if body.line_text(i) == "":
				continue
			assert_gt(body.text_height(i), 0.45, "%s „%s“" % [goal, body.line_text(i)])
			var width := BetSocketBody._width(body.line_text(i)) * body._lines[i].pixel_size
			assert_lt(body.global_position.z + body._lines[i].position.z + width * 0.5, box.position.z, "%s: nichts verdeckt" % goal)

func test_the_shaft_turns_only_behind_the_closed_shutter() -> void:
	var body := _socket()
	body.seat(_state(BetSocketBody.RUNNING, {}, {"waits": true, "stake": _part_piece(), "prize": PotPrize.money_piece(0)}))
	assert_true(body._side, "leer und zu: gleich für den Einsatz umgebaut")
	_run(body, 1.0)
	var stake := Node3D.new()
	add_child(stake)
	body.take_stake([stake] as Array[Node3D])
	body.seat(_state(BetSocketBody.RUNNING, PotPrize.money_piece(0)))
	var turned := false
	for i in 150:
		var side := body._side
		var open := body._open
		body._process(1.0 / 60.0)
		if side != body._side:
			turned = true
			assert_almost_eq(open, 0.0, 0.0001, "nur unter dem geschlossenen Laden")
			assert_true(not is_instance_valid(stake) or stake.is_queued_for_deletion())
	assert_true(turned)
	assert_true(body.settled())
	assert_false(body._side)
	assert_not_null(body._prize)

func test_a_lost_module_leaves_the_text_in_its_place() -> void:
	var body := _socket()
	body.seat(_state(BetSocketBody.RUNNING, _part_piece(), {"prize": _part_piece()}), true)
	var at := body._lines[0].position
	body.seat(_state(BetSocketBody.LOST, {}, {"prize": _part_piece()}))
	_run(body, 1.5)
	assert_eq(body._lines[0].position, at)
	assert_true(body._lid.visible, "der Laden ist zu")
