extends GutTest
## Die Wahlen nach dem Lauf: reiner Stand, reine Lage, erster Klick wählt an, zweiter nimmt.

const AREA := Vector2(2850.0, 1500.0)
const PPW := 100.0

func before_all() -> void:
	Prestige.ENABLED = true

func after_all() -> void:
	Prestige.ENABLED = false

func _card(key: String, role: String, from: int, hands := 0, share := 0.0) -> Dictionary:
	return {"key": key, "role": role, "hands": hands, "share": share, "from": from, "to": ItemPath.next_step(key, from)}

func _prestige() -> Prestige:
	var prestige := Prestige.new()
	prestige.choice_level = 37
	prestige.choice_points = 73.0
	prestige.choices = [
		{"cards": [_card("charm:house_joker", RunChoices.CARRIER, 2, 14, 0.384), _card("part:relay", RunChoices.HELPER, 0, 9),
			_card("essence:halogen", RunChoices.NEWCOMER, 0)], "done": -1, "spare": [], "mark": 10},
		{"cards": [_card("charm:ladybug", RunChoices.CARRIER, 3, 5, 0.2)], "done": -1, "spare": [], "mark": 30}] as Array[Dictionary]
	return prestige

func _view() -> RunChoiceView:
	var view := RunChoiceView.new()
	add_child_autofree(view)
	view.size = AREA
	view.ppw = PPW
	view.visible = true
	view.set_state(RunChoiceView.state_of(_prestige()))
	return view

func test_the_state_names_reason_marks_and_change() -> void:
	var state := RunChoiceView.state_of(_prestige())
	assert_eq([state["level"], state["count"], state["current"]], [37, 2, 0])
	var cards: Array = state["cards"]
	assert_eq(cards[0]["reason"], "14 Hände, im Schnitt 38 % der Punkte")
	assert_eq(cards[1]["reason"], "9 Hände dabei")
	assert_eq(cards[2]["reason"], RunChoiceView.NEW_TEXT)
	assert_eq(RunChoiceView.change_plain(cards[0]["change"]), "+14 → +24 Mult")
	assert_eq(cards[0]["tag"], "", "nur der erste Ausbau trägt die Zusage")
	assert_eq(cards[2]["tag"], "ZÄHLT DOPPELT · LIEGT IM NÄCHSTEN LADEN")
	assert_eq(cards[0]["steps"], ["+8", "+14", "+24", "◇"] as Array[String])
	assert_eq([cards[0]["from"], cards[0]["to"], cards[0]["count"]], [2, 3, "3 von 4"])
	assert_eq(cards[0]["last"], "◇ Meister: dazu Krit ×2")

func test_every_path_has_one_field_per_upgrade() -> void:
	for key in ItemPath.keys():
		assert_eq(RunChoiceView.steps_of(key).size(), ItemPath.last(key), key)
	assert_eq(RunChoiceView.steps_of("charm:echo_chamber"), ["+2", "+3", "+4", "◇"] as Array[String])
	assert_eq(RunChoiceView.steps_of("charm:pendulum"), ["+3", "+4", "+5", "◇"] as Array[String])
	assert_eq(RunChoiceView.steps_of("charm:top_hat"), ["◇"] as Array[String])
	assert_eq(RunChoiceView.steps_of("charm:interest_penny"), ["+15 %", "+20 %", "◇"] as Array[String])
	assert_eq(RunChoiceView.steps_of("part:relay"), ["II", "III", "◇"] as Array[String])
	assert_eq(RunChoiceView.steps_of("essence:krypton"), ["◇"] as Array[String])

func test_the_lamps_name_the_marks_reached_and_missed() -> void:
	var say := func(prestige: Prestige) -> Array:
		return RunChoiceView.lamps_of(prestige).map(func(lamp: Dictionary) -> Array: return [lamp["label"], lamp["state"]])
	var prestige := _prestige()
	assert_eq(say.call(prestige), [["10 LAMPEN", PitRailBody.CHOICE_NOW], ["30", PitRailBody.CHOICE_WAITS], ["60", PitRailBody.CHOICE_MISSED]])
	prestige.choices[0]["done"] = 0
	assert_eq(say.call(prestige).slice(0, 2), [["10 LAMPEN", PitRailBody.CHOICE_DONE], ["30", PitRailBody.CHOICE_NOW]])
	var lamps := RunChoiceView.lamps_of(prestige)
	for i in lamps.size() - 1:
		assert_gt(float(lamps[i + 1]["at"]), float(lamps[i]["at"]) + PitRailBody.LAMP_RADIUS * 2.0)
	prestige.choice_level = 7
	prestige.choices = [prestige.choices[1]] as Array[Dictionary]
	prestige.choices[0]["mark"] = RunChoices.FIRST_RUN
	assert_eq(say.call(prestige)[0], [RunChoiceView.FIRST_RUN_TEXT, PitRailBody.CHOICE_NOW])
	assert_eq(say.call(prestige)[1], ["10 LAMPEN", PitRailBody.CHOICE_MISSED])
	assert_eq(say.call(prestige).size(), 4)

func test_choices_of_an_older_file_stay_without_a_mark() -> void:
	var prestige := _prestige()
	prestige.choice_level = 65
	for choice in prestige.choices:
		choice.erase("mark")
	var lamps := RunChoiceView.lamps_of(prestige)
	assert_eq(lamps.map(func(lamp: Dictionary) -> String: return lamp["label"]), ["", ""])

func test_a_failed_save_is_told_in_the_head_line() -> void:
	var view := _view()
	view.set_state(RunChoiceView.state_of(_prestige(), true))
	var texts := view.get_node("Head").find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text)
	assert_has(texts, RunChoiceView.UNSAVED_TEXT)

func test_a_finished_round_of_choices_shows_no_cards() -> void:
	var prestige := _prestige()
	for choice in prestige.choices:
		choice["done"] = 0
	var state := RunChoiceView.state_of(prestige)
	assert_eq([state["current"], (state["cards"] as Array).size()], [-1, 0])

func test_the_change_repeats_no_word() -> void:
	var say := func(key: String, from: int) -> String:
		return RunChoiceView.change_plain(RunChoiceView.change_of(key, from, ItemPath.next_step(key, from)))
	assert_eq(say.call("part:relay", 0), "Stufe I → III")
	assert_eq(say.call("charm:echo_chamber", 0), "+1 → +3 Auslösungen")
	assert_eq(say.call("charm:equal_grind", 0), "ab 6 → 4 gleichen Seiten")
	assert_eq(say.call("charm:twin_ring", 0), "Krit ×(1+Paare) → ×Paare²")
	assert_eq(say.call("charm:small_fry", 0), "+5 Basis, +2 Mult → +18 Basis, +5 Mult")
	assert_eq(say.call("charm:black_cat", 0), "−2 % (max. 30 %) → −4 % (max. 50 %)")
	assert_eq(say.call("charm:full_counter", 0), "+25 Basis außerhalb")
	assert_eq(say.call("charm:top_hat", 0), "die 5 bleibt")
	assert_eq(say.call("charm:six_pack", 2), "+6 Auslösungen", "der Meisterschritt nennt nur das Neue")
	assert_eq(say.call("charm:street_musician", 0), "+$1 → +$3 je Würfel")
	assert_eq(say.call("charm:house_joker", 3), "dazu Krit ×2")
	assert_eq(RunChoiceView.tag_text(0, 1), RunChoiceView.SHOP_TEXT, "ein einzelner Schritt zählt nicht doppelt")

func test_every_step_of_every_path_fits_its_card() -> void:
	var view := _view()
	for key in ItemPath.keys():
		for from in ItemPath.last(key):
			var prestige := _prestige()
			prestige.choices[0]["cards"] = [_card(key, RunChoices.CARRIER, from, 28, 0.38)]
			view.set_state(RunChoiceView.state_of(prestige))
			var panel := view.find_child("Card0", true, false)
			for label: String in ["Name", "Reason", "Detail", "Last", "Tag"]:
				var node := panel.get_node_or_null(label) as Label
				if node != null:
					assert_true(PrestigeView.fits(node), "%s ab Schritt %d: %s" % [key, from, label])
					assert_gt(node.get_theme_font_size("font_size"), int(PPW * 0.3), "%s: %s bleibt lesbar" % [key, label])
			var steps := panel.get_node("Steps") as RunChoiceView.StepRow
			assert_lte(steps.row_wide(steps.fitting()), steps.size.x, key)
			assert_gt(steps.fitting(), int(PPW * 0.35), "%s: die Reihe bleibt lesbar" % key)
			var change := panel.get_node("Change") as RichTextLabel
			assert_gt(change.get_theme_font_size("normal_font_size"), int(PPW * 0.55), "%s ab Schritt %d" % [key, from])

func test_the_layout_holds_a_disk_and_clears_the_lamps() -> void:
	var row := RunChoiceView.lamps_of(_prestige())
	var lay := RunChoiceView.layout(AREA, PPW, [ItemPath.CHARM, ItemPath.PART, ItemPath.ESSENCE], row)
	var body: Rect2 = lay["cards"][0]["body"]
	assert_gte(body.size.x, CharmDiskView.SIZE.z * PPW)
	assert_gte(body.size.y, CharmDiskView.SIZE.x * PPW)
	var half := RunChoiceView.lamps_half(row) * PPW
	assert_gt(half, 0.0)
	assert_lte((lay["head"] as Rect2).end.x, AREA.x * 0.5 - half)
	assert_gt((lay["button"] as Rect2).position.x, AREA.x * 0.5 + half)
	for card: Dictionary in lay["cards"]:
		assert_lte((card["card"] as Rect2).end.y, AREA.y)
		assert_gt((card["change"] as Rect2).size.y, PPW, "die Änderung hat Platz")
	var alone := RunChoiceView.layout(AREA, PPW, [ItemPath.CHARM])
	assert_almost_eq((alone["cards"][0]["card"] as Rect2).get_center().x, AREA.x * 0.5, 0.5)
	assert_almost_eq((alone["cards"][0]["card"] as Rect2).size.x, (lay["cards"][0]["card"] as Rect2).size.x, 0.5)

func test_the_first_click_marks_and_the_second_takes() -> void:
	var view := _view()
	watch_signals(view)
	view.press(1)
	assert_signal_emitted_with_parameters(view, "marked", [1])
	assert_signal_not_emitted(view, "picked")
	view.press(2)
	assert_eq(view.chosen, 2, "ein anderer Klick wählt um")
	assert_signal_not_emitted(view, "picked")
	view.press(2)
	assert_signal_emitted_with_parameters(view, "picked", [2])
	view.accepting = false
	view.press(0)
	assert_eq(view.chosen, 2, "solange etwas geht, nimmt sie nichts an")

func test_new_steps_shine_and_open_ones_rest() -> void:
	var view := _view()
	var steps := view.find_child("Card0", true, false).get_node("Steps") as RunChoiceView.StepRow
	assert_eq(steps.tint_of(1), PrestigeView.INK)
	assert_eq(steps.tint_of(3), CasinoStyle.CARD_BONUS, "der neue Schritt")
	assert_eq(steps.tint_of(4), PrestigeView.MUTED, "der Meisterschritt ist noch offen")
	steps.from = 3
	steps.to = 4
	assert_eq(steps.tint_of(4), PrestigeView.PRESTIGE_COLOR)
