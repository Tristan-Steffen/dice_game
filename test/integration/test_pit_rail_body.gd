extends GutTest
## Die Lampen der Wahlen nach dem Lauf auf dem oberen Rahmen der Grube (geparkt).

func test_the_lamps_stand_for_the_choices_and_only_then() -> void:
	var body := PitRailBody.new()
	add_child_autofree(body)
	assert_lt(PitRailBody.LAMP_RADIUS * 2.0, DicePit.RAIL_TOP)
	assert_eq(body.lamps_shown(), 0, "ohne Wahl steht keine")
	var states := [PitRailBody.CHOICE_DONE, PitRailBody.CHOICE_NOW, PitRailBody.CHOICE_WAITS, PitRailBody.CHOICE_MISSED]
	body.seat(range(4).map(func(i: int) -> Dictionary: return {"state": states[i], "at": float(i)}), true)
	assert_eq(body.lamps_shown(), 4)
	assert_eq(body.lamp_color(0), PitRailBody.CHOICE_ON, "genommen")
	assert_gt(body.lamp_color(2).g, PitRailBody.CHOICE_OFF.g, "kommt noch")
	assert_eq(body.lamp_color(3), PitRailBody.CHOICE_OFF, "verfehlt")
	var was := body.lamp_color(1)
	body.tick(PitRailBody.LAMP_PULSE * 0.25)
	assert_ne(body.lamp_color(1), was, "die offene pulsiert")
	body.seat([], true)
	assert_eq(body.lamps_shown(), 0)
