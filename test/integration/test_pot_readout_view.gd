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
	assert_eq(PotReadoutView.tier_of("parts"), PotReadoutView.TIER_PLAIN, "Unbekanntes zählt einfach")
	assert_eq(PotReadoutView.tier_of("mixed"), PotReadoutView.KIND_MIXED)
	assert_eq(PotReadoutView.value_of({Pot.TIER_PLAIN: 2, Pot.TIER_RARE: 1, Pot.TIER_JACKPOT: 1}), 15)

func test_the_run_state_feeds_counter_and_floor() -> void:
	var run := GameRun.new_run()
	run.apply_round_start_charms()
	var receipts := run.pay_overcharge(0, run.cumulative_threshold(2))
	assert_eq(receipts.size(), 2, "zwei Balken, zwei Einzahlungen")
	var state := run.pot_state()
	var floor_state := PotFloorBody.normalize(state)
	var counts := PotReadoutView.counts_of(state)
	for ware: String in Pot.TIERS:
		assert_eq(int(floor_state[ware]), int(state["crystals"][ware]), "der Körper liest denselben Stand")
		assert_eq(int(counts[ware]), int(state["crystals"][ware]), "die Zählleiste auch")

func test_next_ware_view_names_only_the_missing_points() -> void:
	var state := {"missing_points": 1200, "bars_paid": 1}
	assert_false((autofree(NextWareView.new()) as Object).has_method("ware_text"), "die Kristalle je Überladung nennt der Balken nicht")
	assert_eq(NextWareView.note_text(state), "noch 1.200")
	var run := GameRun.new_run()
	assert_false(run.pot_state().has("next_ware"), "keine Sorte vorab")

func test_one_colour_per_tier_by_the_colour_law() -> void:
	assert_eq(PotReadoutView.tint(Pot.TIER_PLAIN), PotReadoutView.FACTOR_TEXT, "einfach ist weiß wie der Faktor")
	var gold := TableScreen.TRAIL_MULT_COLOR
	var pink := TableScreen.CRIT_COLOR
	assert_eq(PotReadoutView.tint(Pot.TIER_RARE), Color(gold.r, gold.g, gold.b, 1.0), "selten ist Mult-Gold")
	assert_eq(PotReadoutView.tint(Pot.TIER_JACKPOT), Color(pink.r, pink.g, pink.b, 1.0), "Hauptgewinn ist Krit-Pink")
	assert_ne(PotReadoutView.tint(Pot.TIER_PLAIN), CasinoStyle.MONEY, "Grün bleibt dem Geld")

func test_the_hub_has_no_pot() -> void:
	var hub := HubView.new()
	hub.size = Vector2(1068, 1200)
	add_child_autofree(hub)
	hub.layout()
	await wait_frames(2)
	assert_false(hub.has_method("set_pot_state"))
	assert_null(hub.find_child("PotPanel", true, false))
