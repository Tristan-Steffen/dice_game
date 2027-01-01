extends GutTest
## Die Angebots-Seite: Lage und Ziel, Karten mit GIBT und NIMMT, die Frage nach dem Block, gemeldete Wahl, nichts beschnitten.

const PAGE := Vector2(1068, 1252)

var view: OfferView
var seen: Array = []

func before_each() -> void:
	seen = []
	view = OfferView.new()
	view.size = PAGE
	add_child_autofree(view)
	view.picked.connect(func(index: int, block: int) -> void: seen.append([index, block]))
	view.declined.connect(func() -> void: seen.append("nein"))

func after_each() -> void:
	RunOffer.ENABLED = false

static func card(id: String, gives: String, takes := "", more := {}) -> Dictionary:
	var out := {"id": id, "gives": gives, "takes": takes, "essence": "", "needs_charm": false, "needs_block": false, "pack": null}
	out.merge(more, true)
	return out

func _ahead() -> Dictionary:
	return {"kind": RunOffer.AHEAD, "of": RunOffer.OF_RUN, "quarter": 2, "lead": 8, "shift": 4, "goal": 50, "goal_after": 54, "cards": [
		card(RunOffer.ESSENCE, "Legendäre Essenz: Antimaterie", "", {"essence": Essence.ANTIMATTER}),
		card(RunOffer.PROJECTOR, "1 Projektor"), card(RunOffer.PRESTIGE, "Prestige ×1,5")]}

func _on_track() -> Dictionary:
	return {"kind": RunOffer.ON_TRACK, "of": RunOffer.OF_QUARTER, "quarter": 2, "lead": 3, "shift": 0, "goal": 10, "goal_after": 10, "cards": [
		card(RunOffer.SWAP_PROJECTOR_ESSENCE, "Legendäre Essenz: Strahlungsdruck", "1 Projektor", {"essence": Essence.QUINTESSENCE, "needs_charm": true}),
		card(RunOffer.SWAP_BLOCK_PROJECTOR, "1 Projektor", "1 Block", {"needs_block": true}),
		card(RunOffer.SWAP_ENERGY_STAMP, "Legendärer Material-Stempel", "Die ganze Energie (14)", {"pack": Pack.essence_card(Essence.AURORA)})]}

func _behind(quarter := 2) -> Dictionary:
	return {"kind": RunOffer.BEHIND, "of": RunOffer.OF_QUARTER, "quarter": quarter, "lead": -4, "shift": -3, "goal": 10, "goal_after": 7, "cards": [
		card(RunOffer.RELIEF_PROJECTOR, "Viertelziel 10 → 7", "1 Projektor", {"needs_charm": true}),
		card(RunOffer.RELIEF_BLOCK, "Viertelziel 10 → 7", "1 Block", {"needs_block": true})]}

func _open(offer: Dictionary, blocks := [true, false, true]) -> void:
	view.set_offer(offer, {"blocks": blocks})

func _texts() -> String:
	return "\n".join(view.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text))

func test_ahead_shows_the_lead_and_the_raise_on_every_card() -> void:
	_open(_ahead())
	assert_eq(view.title_label.text, "VORSPRUNG")
	assert_eq(view.lead_label.text, "8 Level voraus")
	assert_eq(view.goal_label.text, "50 → 54")
	assert_eq(_texts().count("Laufziel +4 Level"), 3)
	assert_string_contains(_texts(), "Zählt nach dem nächsten Viertel")
	assert_has(_texts().split("\n"), OfferView.RUN_WORD)
	assert_eq(view.goal_note.text, OfferView.RAISE_NOTE)
	view.take_buttons[2].pressed.emit()
	assert_eq(seen, [[2, -1]])

func test_on_track_leaves_the_goal_alone() -> void:
	_open(_on_track())
	assert_eq(view.title_label.text, "IM PLAN")
	assert_null(view.goal_label, "unverändert steht nichts da")
	view.take_buttons[0].pressed.emit()
	assert_eq(seen, [[0, -1]], "den Charm fragt scene_root")

func test_behind_names_the_distance_and_the_relief() -> void:
	_open(_behind())
	assert_eq(view.title_label.text, "RÜCKSTAND")
	assert_eq(view.lead_label.text, "4 Level zurück")
	assert_eq(view.goal_label.text, "10 → 7")
	assert_eq(view.goal_note.text, OfferView.RELIEF_NOTE)
	assert_has(_texts().split("\n"), OfferView.QUARTER_WORD)
	assert_eq(view.take_buttons.size(), 2)

## Im letzten Viertel sinkt das Laufziel mit; der echte Handel und die Seite sagen dasselbe.
func test_the_last_quarter_lowers_both_goals() -> void:
	var run := GameRun.new_run()
	run.quarter_levels = [10, 11, 12] as Array[int]
	run.stages_won = Stage.LAST_STAGE - 2
	run.stage_number = Stage.LAST_STAGE - 1
	run.begin_stage()
	run.stage.bars[Stage.CENTER]["runs"] = 34
	run.finish_stage()
	RunOffer.ENABLED = true
	run.offer = RunOffer.roll(run)
	assert_eq(run.offer["kind"], RunOffer.BEHIND)
	_open(run.offer)
	assert_eq(view.goal_label.text, "17 → 14")
	assert_eq(view.goal_note.text, OfferView.RELIEF_BOTH_NOTE)
	var ids: Array = run.offer["cards"].map(func(each: Dictionary) -> String: return each["id"])
	view.point_at(view._cards[ids.find(RunOffer.RELIEF_BLOCK)].position + Vector2(4, 4))
	assert_string_contains(view.hint_label.text, "Viertelziel und Laufziel sinken um 3.")
	run.book_offer(ids.find(RunOffer.RELIEF_BLOCK), -1, 0)
	assert_eq([run.goal_level(), run.run_goal()], [14, 47])

func test_a_block_card_asks_warns_and_waits_for_the_confirmation() -> void:
	_open(_on_track())
	assert_false(view.back(), "bei den Karten führt nichts zurück")
	view.take_buttons[1].pressed.emit()
	assert_true(view.asks_block())
	assert_eq(seen, [], "noch ist nichts gewählt")
	assert_eq(view.block_buttons.map(func(b: Button) -> bool: return b.disabled), [false, true, false])
	assert_eq(view.warning_label.text, OfferView.BLOCK_WARNING)
	assert_true(view.confirm_button.disabled)
	view.block_buttons[2].pressed.emit()
	assert_eq(view.confirm_button.text, "BLOCK 3 HERGEBEN")
	view.confirm_button.pressed.emit()
	assert_eq(seen, [[1, 2]])

func test_the_way_back_from_the_blocks_forgets_the_choice() -> void:
	_open(_on_track())
	view.take_buttons[1].pressed.emit()
	view.block_buttons[0].pressed.emit()
	assert_true(view.back())
	assert_false(view.asks_block())
	view.take_buttons[1].pressed.emit()
	assert_true(view.confirm_button.disabled)
	view.back_button.pressed.emit()
	assert_false(view.asks_block())
	assert_eq(seen, [])

func test_declining_and_clearing() -> void:
	_open(_ahead())
	view.decline_button.pressed.emit()
	assert_eq(seen, ["nein"])
	view.clear()
	assert_eq(view.offer(), {})
	assert_eq(_texts(), "")

func test_cards_explain_themselves_under_the_pointer() -> void:
	_open(_ahead())
	assert_eq(view.hint_label.text, "")
	var plan := OfferView.plan_of(view.size, 3, true)
	view.point_at((plan["cards"][0] as Rect2).get_center())
	assert_eq(view.hint_label.text, Essence.by_id(Essence.ANTIMATTER).description)
	view.point_at(Vector2(-1, -1))
	assert_eq(view.hint_label.text, "")

func test_legendary_goods_are_gold() -> void:
	var gold := Pack.rarity_color(Pack.RARITY_LEGENDARY)
	assert_eq(OfferView.tint_of(_ahead()["cards"][0]), gold)
	assert_eq(OfferView.tint_of(_on_track()["cards"][2]), gold)
	assert_eq(OfferView.tint_of(_ahead()["cards"][2]), PrestigeView.PRESTIGE_COLOR)
	assert_eq(OfferView.tint_of(card(RunOffer.ESSENCE, "$300")), CasinoStyle.MONEY)

func test_nothing_is_clipped() -> void:
	for offer: Dictionary in [_ahead(), _on_track(), _behind(), _behind(Stage.QUARTERS)]:
		_open(offer)
		await _check("%s" % offer["kind"])
		for i in view.take_buttons.size():
			view.point_at(view._cards[i].position + Vector2(4, 4))
			assert_true(PrestigeView.fits(view.hint_label), view.hint_label.text)
	_open(_behind())
	view.take_buttons[1].pressed.emit()
	view.block_buttons[2].pressed.emit()
	await _check("Block")

func test_every_legendary_essence_fits() -> void:
	for essence in Essence.all():
		if essence.rarity != Essence.Rarity.LEGENDARY:
			continue
		var offer := _ahead()
		offer["cards"][0] = card(RunOffer.ESSENCE, "Legendäre Essenz: " + essence.display_name, "", {"essence": essence.id})
		_open(offer)
		view.point_at(view._cards[0].position + Vector2(4, 4))
		assert_true(PrestigeView.fits(view.hint_label), view.hint_label.text)
		await _check(essence.id)

func _check(what: String) -> void:
	await wait_frames(2)
	var page := view.get_global_rect()
	for node in view.find_children("*", "", true, false):
		var control := node as Control
		if control == null:
			continue
		assert_true(page.grow(1.0).encloses(control.get_global_rect()), "%s: %s ragt hinaus" % [what, control])
		if control is Label:
			assert_true(PrestigeView.fits(control), "%s: „%s“ paßt nicht" % [what, control.text])
			assert_gt(control.get_theme_font_size("font_size"), 20, "%s: „%s“ ist unlesbar klein" % [what, control.text])
