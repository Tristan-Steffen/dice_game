extends GutTest
## Die Sorten des Topfs: Farbe, Zeichen und Zahlentext; die nächste Überladung am Zielbalken.
## Der Hub trägt keinen Topf mehr.

func test_helpers() -> void:
	assert_eq(PotReadoutView.group_digits(1234567), "1.234.567")
	assert_eq(PotReadoutView.group_digits(-1200), "-1.200")
	assert_eq(PotReadoutView.factor_text(3.0), "×3")
	assert_eq(PotReadoutView.factor_text(1.5), "×1,5")
	assert_eq(PotReadoutView.range_text(Vector2i(10, 25)), "10–25")
	assert_eq(PotReadoutView.range_text(Vector2i(4, 4)), "4")
	assert_eq(PotReadoutView.ware_kind("parts"), PotReadoutView.KIND_GOODS)
	assert_eq(PotReadoutView.ware_kind("mixed"), PotReadoutView.KIND_MIXED)

func test_the_run_state_feeds_counter_and_floor() -> void:
	var run := GameRun.new_run()
	run.apply_round_start_charms()
	var receipts := run.pay_overcharge(0, run.cumulative_threshold(2))
	assert_eq(receipts.size(), 2, "zwei Balken, zwei Einzahlungen")
	var state := run.pot_state()
	var floor_state := PotFloorBody.normalize(state)
	var counts := PotReadoutView.counts_of(state)
	for ware: String in Pot.WARES:
		assert_eq(int(floor_state[ware]), int(state["crystals"][ware]), "der Körper liest denselben Stand")
		assert_eq(int(counts[ware]), int(state["crystals"][ware]), "die Zählleiste auch")

func test_next_ware_view_promises_only_a_range() -> void:
	var state := {"missing_points": 1200, "range": Vector2i(10, 25), "bars_paid": 1}
	assert_eq(NextWareView.ware_text(state), "10–25")
	assert_eq(NextWareView.note_text(state), "noch 1.200")
	var run := GameRun.new_run()
	assert_false(run.pot_state().has("next_ware"), "keine Sorte vorab")

func test_one_colour_per_kind() -> void:
	assert_eq(PotReadoutView.tint("money"), CasinoStyle.MONEY)
	assert_eq(PotReadoutView.tint("energy"), CasinoStyle.ENERGY)
	assert_ne(PotReadoutView.tint("goods"), PotReadoutView.tint("money"))

func test_the_hub_has_no_pot() -> void:
	var hub := HubView.new()
	hub.size = Vector2(1068, 1200)
	add_child_autofree(hub)
	hub.layout()
	await wait_frames(2)
	assert_false(hub.has_method("set_pot_state"))
	assert_null(hub.find_child("PotPanel", true, false))
