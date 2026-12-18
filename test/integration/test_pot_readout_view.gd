extends GutTest
## Die Auskunft des Topfs in der Kopfzeile der Grube: Faktor, je Sorte die Kristalle, Münzen; die
## nächste Überladung am Zielbalken. Der Hub trägt keinen Topf mehr.

func _view(size := Vector2(1200, 60)) -> PotReadoutView:
	var view := PotReadoutView.new()
	add_child_autofree(view)
	view.size = size
	return view

func _pot(crystals: Dictionary, extra := {}) -> Dictionary:
	var state := {"crystals": crystals, "prices": Pot.PRICE.duplicate(), "factor": 1.0}
	var pieces := {}
	for ware: String in crystals:
		pieces[ware] = floori(float(crystals[ware]) / float(Pot.PRICE[ware]))
	state["pieces"] = pieces
	state.merge(extra, true)
	return state

func test_each_kind_names_only_its_count() -> void:
	var view := _view()
	view.show_state(_pot({Pot.WARE_MONEY: 13, Pot.WARE_ENERGY: 9, Pot.WARE_GOODS: 5}, {"coins": 2, "factor": 1.5}))
	assert_eq(view.factor_label(), "FAKTOR ×1,5")
	assert_eq(view.entry_text(PotReadoutView.KIND_MONEY), "13", "den Wert nennt erst die Karte")
	assert_eq(view.entry_text(PotReadoutView.KIND_ENERGY), "9")
	assert_eq(view.entry_text(PotReadoutView.KIND_GOODS), "5")
	assert_eq(view.entry_text(PotReadoutView.KIND_COIN), "2", "Münzen sind ganz")

func test_empty_kinds_are_left_out_and_an_empty_pot_says_so() -> void:
	var view := _view()
	view.show_state(_pot({Pot.WARE_MONEY: 4}))
	assert_eq(view.entry_text(PotReadoutView.KIND_ENERGY), "")
	assert_eq(view.entry_text(PotReadoutView.KIND_COIN), "")
	view.show_state(_pot({}))
	assert_eq(view.texts(), ["FAKTOR ×1", PotReadoutView.EMPTY])

func test_the_font_shrinks_to_fit_but_not_below_the_floor() -> void:
	var view := _view(Vector2(2400, 60))
	view.show_state(_pot({Pot.WARE_MONEY: 12345, Pot.WARE_ENERGY: 678, Pot.WARE_GOODS: 77}, {"coins": 9, "factor": 3.0}))
	var roomy := view.font_px()
	assert_eq(roomy, int(60 * PotReadoutView.FONT_SHARE), "mit Platz aus der Höhe")
	view.size = Vector2(500, 60)
	assert_lt(view.font_px(), roomy)
	assert_gte(view.font_px(), PotReadoutView.FONT_MIN)
	assert_gte(PotReadoutView.FONT_MIN, 11 * PotReadoutView.SS, "≈ 11 Bildschirm-px an der Grube")
	view.size = Vector2(2400, 60)
	assert_lt(view.needed_width(), 1200.0, "kompakt: bleibt rechts in der Kopfzeile")

func test_helpers() -> void:
	assert_eq(PotReadoutView.group_digits(1234567), "1.234.567")
	assert_eq(PotReadoutView.group_digits(-1200), "-1.200")
	assert_eq(PotReadoutView.factor_text(3.0), "×3")
	assert_eq(PotReadoutView.factor_text(1.5), "×1,5")
	assert_eq(PotReadoutView.range_text(Vector2i(10, 25)), "10–25")
	assert_eq(PotReadoutView.range_text(Vector2i(4, 4)), "4")
	assert_eq(PotReadoutView.ware_kind("coins"), PotReadoutView.KIND_COIN)
	assert_eq(PotReadoutView.ware_kind("mixed"), PotReadoutView.KIND_MIXED)

func test_the_run_state_feeds_readout_and_floor() -> void:
	var run := GameRun.new_run()
	run.apply_round_start_charms()
	var receipts := run.pay_overcharge(0, run.cumulative_threshold(2))
	assert_eq(receipts.size(), 2, "zwei Balken, zwei Einzahlungen")
	run.pot.coins = 1
	var state := run.pot_state()
	var view := _view()
	view.show_state(state)
	var floor_state := PotFloorBody.normalize(state)
	for ware: String in Pot.WARES:
		assert_eq(int(floor_state[ware]), int(state["crystals"][ware]), "der Körper liest denselben Stand")
	assert_eq(int(floor_state[PotFloorBody.KIND_COIN]), 1, "die Münze liegt im Haufen")
	assert_eq(view.entry_text(PotReadoutView.KIND_COIN), "1")

func test_next_ware_view_promises_only_a_range() -> void:
	var state := {"missing_points": 1200, "range": Vector2i(10, 25), "bars_paid": 1, "bars_total": 5}
	assert_eq(NextWareView.ware_text(state), "10–25")
	assert_eq(NextWareView.note_text(state), "noch 1.200")
	var run := GameRun.new_run()
	assert_false(run.pot_state().has("next_ware"), "keine Sorte vorab")

func test_one_colour_per_kind() -> void:
	assert_eq(PotReadoutView.tint("money"), CasinoStyle.MONEY)
	assert_eq(PotReadoutView.tint("energy"), CasinoStyle.ENERGY)
	assert_ne(PotReadoutView.tint("goods"), PotReadoutView.tint("coin"))

func test_the_hub_has_no_pot() -> void:
	var hub := HubView.new()
	hub.size = Vector2(1068, 1200)
	add_child_autofree(hub)
	hub.layout()
	await wait_frames(2)
	assert_false(hub.has_method("set_pot_state"))
	assert_null(hub.find_child("PotPanel", true, false))
