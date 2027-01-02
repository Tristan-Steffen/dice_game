extends GutTest
## Der Turm in der Grube: Endzustand zuerst, EIN Schreiber, Belege als Licht, die Kette des Bosses und die Wahl der Breite.

var tower: TowerBody

func before_each() -> void:
	tower = TowerBody.new()
	add_child_autofree(tower)

func _prizes(tier: int, pieces := 2) -> Array:
	var out := []
	for k in pieces:
		out.append({"kind": PotPrize.ITEM_STAMP, "tier": tier})
	return out

func _tower(width: int, value: float, torn := 0, pieces := 2) -> Dictionary:
	var rows := []
	for i in 16:
		rows.append({"prizes": _prizes((torn + i) % 5, pieces)})
	return {"width": width, "pieces": pieces, "value": value, "torn": torn, "rows": rows}

func _step(row: int, width: int, from: float, to: float, tears: bool) -> Dictionary:
	return {"row": row, "width": width, "from": from, "to": to, "tears": tears,
		"lit": TowerBody.BitMath.digits_of(to, width).count(1), "prizes": _prizes(row % 5)}

## 271 + 432 = 703 an einer Reihe zu zehn: sie reißt, die nächste ist leer.
func _tearing(row := 0) -> Dictionary:
	return {"points": 432.0, "before": 271.0, "after": 0.0, "torn": 1, "steps": [_step(row, 10, 271.0, 703.0, true)]}

func _run(seconds: float) -> void:
	for i in ceili(seconds / 0.02) + 1:
		tower.tick(0.02)

func test_the_widest_row_fits_the_well() -> void:
	assert_lt(TowerBody.span_of(22, 3) * 0.5 + 0.27, DicePit.OPEN_HALF_Z, "22 Lampen und drei Stücke samt Führung")
	assert_gt(TowerBody.lamp_z(0, 22, 3), TowerBody.lamp_z(1, 22, 3), "Lampe 0 liegt rechts")
	assert_lt(TowerBody.prize_z(0, 22, 3), TowerBody.lamp_z(21, 22, 3), "die Beute am Ziel links")
	assert_lt(tower.row_x(0.0) - TowerBody.DEEP * 0.5, 0.0)
	assert_gt(tower.row_x(0.0) - TowerBody.DEEP * 0.5, -tower.half.x)

func test_the_lowest_row_shows_the_number() -> void:
	tower.seat({"tower": _tower(10, 271.0)}, true)
	assert_eq(tower.drawn[0]["burns"], PackedByteArray([1, 1, 1, 1, 0, 0, 0, 0, 1, 0]))
	assert_eq((tower.drawn[1]["burns"] as PackedByteArray).count(1), 0)
	assert_almost_eq(tower.drawn[1]["at"].x - tower.drawn[0]["at"].x, TowerBody.ROW, 0.001)

func test_the_preview_outlines_and_names_the_money() -> void:
	tower.seat({"tower": _tower(10, 271.0), "preview": _tearing()}, true)
	assert_eq(tower.drawn[0]["ghosts"], TowerBody.BitMath.digits_of(703.0, 10))
	assert_eq(tower.drawn[0]["burns"], TowerBody.BitMath.digits_of(271.0, 10), "gebucht ist nichts")
	assert_true(tower._said_text().has("+$%d" % TowerBody.BitMath.digits_of(703.0, 10).count(1)))

func test_a_receipt_flips_tears_and_moves_down() -> void:
	tower.seat({"tower": _tower(10, 271.0)}, true)
	watch_signals(tower)
	var told := tower.play(_tearing())
	assert_lte(told, TowerBody.PLAY_MAX)
	assert_true(tower.animating())
	_run(told)
	assert_false(tower.animating())
	assert_signal_emit_count(tower, "row_torn", 1)
	var said: Array = get_signal_parameters(tower, "row_torn")
	assert_eq(said[1].size(), 10)
	assert_eq(said[2], TowerBody.BitMath.digits_of(703.0, 10))
	assert_eq(said[3].size(), 2)
	assert_eq(tower.drawn[0]["number"], 1, "die nächste Reihe ist die unterste")
	assert_almost_eq(tower.drawn[0]["at"].x, tower.row_x(0.0), 0.001)

## Hart und weich enden gleich, und der gebuchte Stand danach ändert nichts mehr.
func test_hard_ends_where_the_light_would() -> void:
	tower.seat({"tower": _tower(10, 271.0)}, true)
	_run(tower.play(_tearing()))
	var soft := tower.drawn.duplicate(true)
	tower.seat({"tower": _tower(10, 271.0)}, true)
	tower.play(_tearing())
	tower.tick(0.3)
	tower.settle_hard()
	assert_eq(tower.drawn, soft)
	tower.seat({"tower": _tower(10, 0.0, 1)})
	assert_eq(tower.drawn, soft)

## Der Stand darf vor oder nach play() kommen: der Beleg nennt selbst, wo er beginnt.
func test_the_receipt_plays_even_when_the_state_is_already_new() -> void:
	tower.seat({"tower": _tower(10, 0.0, 1)}, true)
	tower.play(_tearing())
	assert_eq(tower.drawn[0]["number"], 0)
	assert_eq(tower.drawn[0]["burns"], TowerBody.BitMath.digits_of(271.0, 10))

func test_many_rows_stay_short() -> void:
	tower.seat({"tower": _tower(8, 0.0)}, true)
	var steps := []
	for i in 30:
		steps.append(_step(i, 8, 0.0, 255.0, true))
	steps.append(_step(30, 8, 0.0, 5.0, false))
	watch_signals(tower)
	var told := tower.play({"points": 1.0, "before": 0.0, "after": 5.0, "torn": 30, "steps": steps})
	assert_lte(told, TowerBody.PLAY_MAX + 0.001)
	_run(told)
	assert_signal_emit_count(tower, "row_torn", 30)
	assert_eq(tower.drawn[0]["number"], 30)

func test_a_fumble_lets_the_lost_lamps_glow_and_ends() -> void:
	tower.seat({"tower": _tower(10, 271.0)}, true)
	tower.seat({"tower": _tower(10, 0.0)})
	assert_true(tower.is_processing())
	_run(TowerBody.LOSS_TIME)
	assert_false(tower.is_processing())

func test_the_chain_is_one_string_and_falls() -> void:
	for lamp in range(1, 90):
		var far := tower.chain_at(lamp, 90).distance_to(tower.chain_at(lamp - 1, 90))
		assert_lt(far, TowerBody.CHAIN_ROW + 0.001, "Lampe %d hängt an der vorigen" % lamp)
	assert_lt(tower.chain_at(89, 90).x, tower.half.x - 4.0, "90 Lampen bleiben unter den Würfeln")
	tower.seat({"chain": {"length": 64, "gold": 43, "value": 689013.0, "beaten": false}}, true)
	assert_true(tower._said_text().has("BOSS · 64"))
	watch_signals(tower)
	_run(tower.play({"points": 893200.0, "before": 689013.0, "after": 1582213.0, "length": 64, "gold": 43, "beaten": true, "steps": [], "prizes": _prizes(3, 3)}))
	assert_signal_emitted(tower, "boss_beaten")
	assert_eq(get_signal_parameters(tower, "row_torn")[1].size(), 64)
	assert_eq(get_signal_parameters(tower, "row_torn")[3].size(), 3)

func test_the_widths_stand_as_three_single_rows_and_answer_the_pointer() -> void:
	var offer := [{"width": 18, "pieces": 1}, {"width": 20, "pieces": 2}, {"width": 22, "pieces": 3}]
	tower.seat({"tower": {}, "chain": {}, "offer": offer, "choice": 1, "measure": 9}, true)
	assert_eq(tower.drawn.map(func(row: Dictionary) -> int: return row["width"]), [18, 20, 22])
	for i in 3:
		var above := Vector3(tower.offer_x(i, 3), 10.0, 0.0)
		assert_eq(tower.hit(above, Vector3.DOWN), {"offer": i})
	assert_eq(tower.hit(Vector3(0.0, 10.0, 40.0), Vector3.DOWN), {})
	assert_true(tower._said_text().has("deine beste Hand: 9 Lampen"))

func test_the_pointer_finds_a_prize() -> void:
	tower.seat({"tower": _tower(12, 0.0)}, true)
	assert_eq(tower.hit(Vector3(tower.row_x(2.0), 10.0, TowerBody.prize_z(1, 12, 2)), Vector3.DOWN), {"row": 2, "prize": 1})
	assert_eq(tower.hit(Vector3(tower.row_x(2.0), 10.0, TowerBody.lamp_z(0, 12, 2)), Vector3.DOWN), {})
