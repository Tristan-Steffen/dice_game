extends GutTest
## Die Anzeige des Topfs auf dem Glas: nur was drin ist, die REIHE unten, „Auszahlen“ nur zwischen
## den Händen samt Kosten, sonst der Grund; dazu die nächste Ware am Zielbalken.

func _view() -> PotGlassView:
	var view := PotGlassView.new()
	add_child_autofree(view)
	view.size = Vector2(1800, 1100)
	return view

func test_shows_only_what_is_there() -> void:
	var view := _view()
	view.show_state({"money": 14820, "energy": 0, "coins": 3, "stamps": [Pack.number_pack()], "parts": []})
	assert_eq(view.entry_text(PotGlassView.KIND_MONEY), "$14.820")
	assert_eq(view.entry_text(PotGlassView.KIND_ENERGY), "")
	assert_eq(view.entry_text(PotGlassView.KIND_COINS), "3")
	assert_eq(view.entry_text(PotGlassView.KIND_STAMPS), "1")
	assert_eq(view.entry_text(PotGlassView.KIND_PARTS), "")

func test_streak_plate_while_dice_lie() -> void:
	var view := _view()
	view.show_state({"money": 186, "streak": 2.4, "steps": 7, "cash_allowed": true, "idle": false})
	assert_eq(view.plate_text(), "REIHE ×2,4")
	assert_false(view.button_shown(), "nie auszahlen, solange Würfel liegen")
	assert_eq(view.button_rect(), Rect2())

func test_cash_button_between_hands_names_its_cost() -> void:
	var view := _view()
	var fired: Array = []
	view.cash_out_pressed.connect(func() -> void: fired.append(true))
	view.show_state({"money": 186, "streak": 2.4, "steps": 7, "cash_allowed": true, "idle": true})
	assert_true(view.button_shown())
	assert_eq(view.cost_text(), "REIHE ×2,4 → ×1,6")
	assert_eq(view.plate_text(), "", "die Kosten nennen die Reihe schon")
	var rect := view.button_rect()
	assert_gt(rect.size.x, 0.0)
	assert_true(Rect2(Vector2.ZERO, view.size).encloses(rect))
	view.press_cash()
	assert_eq(fired.size(), 1)

func test_locked_pot_names_the_reason() -> void:
	var view := _view()
	view.show_state({"money": 50, "streak": 1.4, "steps": 2, "cash_allowed": false, "idle": true,
		"cash_reason": "Erst nach dem nächsten Boss"})
	assert_false(view.button_shown())
	assert_eq(view.reason_text(), "Erst nach dem nächsten Boss")
	assert_eq(view.plate_text(), "REIHE ×1,4")

func test_empty_pot_offers_nothing() -> void:
	var view := _view()
	view.show_state({"streak": 1.0, "cash_allowed": true, "idle": true})
	assert_false(view.button_shown())
	assert_eq(view.plate_text(), "REIHE ×1")

func test_number_formats() -> void:
	assert_eq(PotGlassView.group_digits(1234567), "1.234.567")
	assert_eq(PotGlassView.streak_text(3.0), "×3")
	assert_eq(PotGlassView.streak_text(1.6), "×1,6")
	assert_almost_eq(PotGlassView.streak_after({"steps": 7}), 1.6, 0.001)
	assert_almost_eq(PotGlassView.streak_after({"steps": 7, "streak_after": 1.2}), 1.2, 0.001)

func test_next_ware_texts() -> void:
	var state := {"missing_points": 1200, "ware": "energy", "count": 2, "bars_paid": 1, "bars_total": 5}
	assert_eq(NextWareView.ware_text(state), "2")
	assert_eq(NextWareView.note_text(state), "noch 1.200")
	assert_eq(NextWareView.ware_text({"ware": "money", "money": 7}), "$7")
	assert_eq(NextWareView.ware_kind("goods"), "goods")
	var view := NextWareView.new()
	add_child_autofree(view)
	view.place(Rect2(Vector2(10, 20), Vector2(660, 90)))
	view.show_state(state)
	assert_eq(view.size, Vector2(660, 90 + NextWareView.BAND))

func test_pot_state_feeds_the_glass_and_the_floor() -> void:
	var run := GameRun.new_run()
	var receipts := run.pay_overcharge(0, run.cumulative_threshold(2))
	assert_eq(receipts.size(), 2, "zwei Balken, zwei Belege")
	var state := run.pot_state()
	var view := _view()
	view.show_state(state)
	var floor_state := PotFloorBody.normalize(state)
	assert_eq(int(floor_state["money"]), int(state["money"]), "der Körper liest denselben Stand")
	if int(state["money"]) > 0:
		assert_eq(view.entry_text(PotGlassView.KIND_MONEY), "$%s" % PotGlassView.group_digits(int(state["money"])))
	assert_gt(view.row_bottom(), view.position.y, "die Inhaltszeile hat eine Unterkante für das Grubenschild")

func test_the_pit_sign_moves_below_the_pot_row() -> void:
	var screen := TableScreen.new()
	add_child_autofree(screen)
	await wait_frames(1)
	screen.set_pit_beckon_top(40.0)
	assert_eq(screen.pit_beckon.position.y, 40.0)
	screen.set_pit_beckon_top(0.0)
	assert_eq(screen.pit_beckon.position.y, 0.0)
