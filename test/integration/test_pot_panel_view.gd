extends GutTest
## Der Topf im Hub: FAKTOR, je Sorte „Kristalle / Preis · Stücke“, nächste Überladung mit Sorte und
## Spanne; keine Taste mehr. Dazu die nächste Überladung am Zielbalken.

func _view() -> PotPanelView:
	var view := PotPanelView.new()
	add_child_autofree(view)
	view.size = Vector2(420, 330)
	return view

func _pot(crystals: Dictionary, extra := {}) -> Dictionary:
	var state := {"crystals": crystals, "prices": Pot.PRICE.duplicate(), "factor": 1.0}
	var pieces := {}
	for ware: String in crystals:
		pieces[ware] = floori(float(crystals[ware]) / float(Pot.PRICE[ware]))
	state["pieces"] = pieces
	state.merge(extra, true)
	return state

func test_each_kind_names_crystals_price_and_whole_pieces() -> void:
	var view := _view()
	view.show_state(_pot({Pot.WARE_MONEY: 38, Pot.WARE_ENERGY: 0, Pot.WARE_COIN: 21, Pot.WARE_GOODS: 5}))
	var sep := PotPanelView.SEP
	assert_eq(view.entry_text(PotPanelView.KIND_COIN), "21/%d%s1" % [Pot.PRICE[Pot.WARE_COIN], sep])
	assert_eq(view.entry_text(PotPanelView.KIND_MONEY), "38/%d%s$19" % [Pot.PRICE[Pot.WARE_MONEY], sep])
	assert_eq(view.entry_text(PotPanelView.KIND_GOODS), "5/%d%s0" % [Pot.PRICE[Pot.WARE_GOODS], sep])
	assert_eq(view.total_label(), "64 Kristalle")

func test_factor_reads_white_with_comma() -> void:
	var view := _view()
	view.show_state(_pot({Pot.WARE_MONEY: 4}, {"factor": 2.5}))
	assert_eq(view.factor_label(), "FAKTOR ×2,5")
	view.show_state(_pot({}, {"factor": 1.0}))
	assert_eq(view.factor_label(), "FAKTOR ×1")
	assert_eq(view.total_label(), "", "leer nennt keine Summe")

func test_next_overcharge_names_kind_and_range() -> void:
	assert_eq(PotPanelView.next_text({"next_ware": Pot.WARE_ENERGY, "next_range": Vector2i(10, 25)}), "Energie 10–25")
	assert_eq(PotPanelView.next_text({"next_ware": Pot.WARE_COIN, "next_range": Vector2i(4, 4)}), "Münze 4")
	assert_eq(PotPanelView.next_text({"boss_round": true, "boss_number": 7}), PotPanelView.BOSS_NEXT % 7)
	assert_eq(PotPanelView.next_text({}), "–")

func test_the_note_tells_when_to_decide() -> void:
	assert_eq(PotPanelView.note_text({}), PotPanelView.NOTE_IDLE)
	assert_eq(PotPanelView.note_text({"decision": true}), PotPanelView.NOTE_DECIDE)
	assert_eq(PotPanelView.note_text({"take_refusal": "no_decision"}), PotPanelView.NOTE_IDLE, "kein Schlüssel im Bild")
	var rig := ExpansionRig.new()
	rig.add(Expansion.BACKUP)
	rig.install(Patch.make(Patch.COLD_STORAGE))
	assert_eq(PotPanelView.note_text({"take_refusal": rig.pot_locked(false)}), rig.pot_locked(false))

func test_no_cash_out_button_is_left() -> void:
	var view := _view()
	view.show_state(_pot({Pot.WARE_MONEY: 40}))
	for child in view.get_children():
		assert_false(child is Button, "AUSZAHLEN ist fort")
	assert_false(view.has_signal("cash_out_pressed"))

func test_texts_stay_inside_a_small_band() -> void:
	var view := _view()
	view.size = Vector2(300, 150)
	view.show_state(_pot({Pot.WARE_MONEY: 12345, Pot.WARE_ENERGY: 678, Pot.WARE_COIN: 99, Pot.WARE_GOODS: 77},
		{"next_ware": Pot.WARE_GOODS, "next_range": Vector2i(1234, 3085), "factor": 3.0}))
	for r in view.label_rects():
		assert_lte(r.end.y, view.size.y + 0.5, "nichts ragt unten heraus")
		assert_lte(r.end.x, view.size.x + 0.5)

func test_number_formats() -> void:
	assert_eq(PotPanelView.group_digits(1234567), "1.234.567")
	assert_eq(PotPanelView.group_digits(-1200), "-1.200")
	assert_eq(PotPanelView.factor_text(3.0), "×3")
	assert_eq(PotPanelView.factor_text(1.5), "×1,5")
	assert_eq(PotPanelView.range_text(Vector2i(10, 25)), "10–25")

func test_the_run_state_feeds_panel_and_floor() -> void:
	var run := GameRun.new_run()
	run.apply_round_start_charms()
	var receipts := run.pay_overcharge(0, run.cumulative_threshold(2))
	assert_eq(receipts.size(), 2, "zwei Balken, zwei Einzahlungen")
	var state := run.pot_state()
	var view := _view()
	view.show_state(state)
	var floor_state := PotFloorBody.normalize(state)
	for ware: String in Pot.WARES:
		assert_eq(int(floor_state[ware]), int(state["crystals"][ware]), "der Körper liest denselben Stand")
	assert_eq(view.total_label(), "%s Kristalle" % PotPanelView.group_digits(run.pot.total()))
	assert_ne(view.next_label(), "–")

func test_next_ware_view_at_the_goal_bar() -> void:
	var state := {"missing_points": 1200, "ware": "energy", "range": Vector2i(10, 25), "bars_paid": 1, "bars_total": 5}
	assert_eq(NextWareView.ware_text(state), "10–25")
	assert_eq(NextWareView.note_text(state), "noch 1.200")
	assert_eq(NextWareView.ware_kind("coin"), "coin")
	assert_eq(NextWareView._tint("goods"), PotPanelView.tint("goods"), "EINE Farbe je Sorte")

func test_the_hub_carries_the_pot_where_the_score_stood() -> void:
	var hub := HubView.new()
	hub.size = Vector2(1068, 1200)
	add_child_autofree(hub)
	hub.layout()
	await wait_frames(2)
	assert_true(hub.pot_panel.visible)
	hub.set_pot_state(_pot({Pot.WARE_MONEY: 40}, {"factor": 1.5}))
	assert_eq(hub.pot_panel.factor_label(), "FAKTOR ×1,5")
	assert_lt(hub.pot_panel.get_global_rect().end.x, hub.round_hero.tier_label.get_global_rect().position.x + 1.0,
		"der Topf läßt die Boss-Zeilen frei")
	assert_gt(hub.pot_panel.size.y, 60.0)
	for r in hub.pot_panel.label_rects():
		assert_lte(r.end.y, hub.pot_panel.size.y + 0.5, "%s paßt ins Band" % r)
