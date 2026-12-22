extends GutTest
## Die Gewinntafel rechts der Grube: vier Bögen in den Farben der Seltenheit, der Leiterzug füllt
## sich bis zum Preis; die Stückzahl zählt sichtbar, eine Prägung blitzt, Klicks gehen durch.

var table: PotPayTableView

func before_each() -> void:
	table = add_child_autofree(PotPayTableView.new())
	table.size = Vector2(412, 442)

func _state(worth: int) -> Dictionary:
	return {"counts": PotPrize.counts(worth), "take_value": worth}

func _price(row: int) -> int:
	return PotPrize.price(PotPrize.TIERS[row])

func _bright(c: Color) -> float:
	return c.r + c.g + c.b

func test_each_row_names_its_tier_and_price() -> void:
	for row in PotPrize.TIERS.size():
		var tier := PotPrize.TIERS[row]
		assert_eq(PotPayTableView.name_text(row), Pack.rarity_name(tier).to_upper())
		assert_eq(PotPayTableView.price_text(row), PotReadoutView.group_digits(PotPrize.price(tier)))

func test_names_prices_and_the_rule_do_not_collide() -> void:
	for row in PotPrize.TIERS.size():
		var name_end := PotPayTableView.NAME_X + PotPayTableView.text_width(PotPayTableView.name_text(row),
			PotPayTableView.ROW_PX, PotPayTableView.NAME_TRACK)
		var price_start := PotPayTableView.PRICE_END - PotPayTableView.text_width(PotPayTableView.price_text(row),
			PotPayTableView.ROW_PX, PotPayTableView.PRICE_TRACK)
		assert_gt(price_start - name_end, 10.0, "Zeile %d" % row)
	assert_lt(PotPayTableView.text_width(PotPayTableView.RULE, PotPayTableView.RULE_PX, PotPayTableView.RULE_TRACK),
		PotPayTableView.BASE.x)
	var last := PotPrize.TIERS.size() - 1
	assert_lt(PotPayTableView.ROW_BASE + PotPayTableView.ROW_STEP * last + PotPayTableView.TRACE_DROP
		+ PotPayTableView.RADIUS - sqrt(PotPayTableView.RADIUS ** 2 - (PotPayTableView.BASE.x * 0.5) ** 2) + 7.0,
		PotPayTableView.BASE.y, "der unterste Bogen bleibt in der Tafel")

func test_the_count_fits_its_pad() -> void:
	assert_eq(PotPayTableView.count_text(0), "", "keins: das Auge bleibt leer")
	for count: int in [1, 12, 178, 999, 123456]:
		var text := PotPayTableView.count_text(count)
		assert_lte(PotPayTableView.text_width(text, PotPayTableView.count_px(text), 0.0),
			PotPayTableView.COUNT_ROOM + 0.5, text)

func test_a_full_trace_means_a_lit_row() -> void:
	for worth: int in [0, _price(3) - 1, _price(3), _price(1) + _price(3), _price(0), _price(0) * 3 - 1]:
		table.seat(_state(worth))
		table.settle_hard()
		for row in PotPrize.TIERS.size():
			assert_eq(table.shown_fills()[row] >= 1.0, table.is_lit(row), "Wert %d, Zeile %d" % [worth, row])

func test_the_trace_shows_the_way_to_the_price() -> void:
	table.seat(_state(_price(0) / 2))
	table.settle_hard()
	assert_almost_eq(table.shown_fills()[0], 0.5, 0.001)

func test_a_locked_pot_buys_nothing() -> void:
	table.seat({"counts": [0, 0, 0, 0], "take_value": _price(0), "locked": "gesperrt"})
	table.settle_hard()
	assert_eq(table.shown_fills(), [0.0, 0.0, 0.0, 0.0] as Array[float])

func test_the_trace_runs_and_comes_to_rest() -> void:
	table.seat(_state(_price(0) / 2))
	table.tick(0.05)
	assert_between(table.shown_fills()[0], 0.001, 0.49, "noch unterwegs")
	for i in 40:
		table.tick(0.1)
	assert_almost_eq(table.shown_fills()[0], 0.5, 0.001)
	assert_eq(table.shown_counts(), PotPrize.counts(_price(0) / 2))
	assert_false(table.is_processing(), "in Ruhe malt sie nicht neu")

func test_the_count_falls_visibly_and_a_mint_flashes() -> void:
	table.seat({"counts": [0, 0, 0, 3]})
	table.settle_hard()
	table.seat({"counts": [0, 0, 0, 1]})
	assert_eq(table.shown_counts()[3], 3, "noch nicht gesprungen")
	table.tick(0.01)
	assert_eq(table.shown_counts()[3], 2, "ein Stück je Takt")
	assert_ne(table.count_color(3), table.row_color(3), "der Rückgang leuchtet")
	for i in 20:
		table.tick(PotPayTableView.TICK_TIME)
	assert_eq(table.shown_counts()[3], 1)
	assert_eq(table.count_color(3), table.row_color(3))
	var calm := table.row_color(2)
	table.flash(Pack.RARITY_RARE)
	table.tick(0.01)
	assert_gt(_bright(table.row_color(2)), _bright(Pack.rarity_color(Pack.RARITY_RARE)), "die Zeile blitzt")
	for i in 20:
		table.tick(0.1)
	assert_eq(table.row_color(2), calm, "danach steht sie wieder matt")

func test_taking_flashes_instead_of_red() -> void:
	table.seat(_state(_price(1)))
	table.settle_hard()
	table.seat({"counts": [0, 0, 0, 0], "take_value": 0, "spend": true})
	table.tick(0.01)
	assert_false(table.is_lit(1))
	assert_eq(table.count_color(1), table.row_color(1), "kein Rot")
	assert_gt(_bright(table.row_color(1)), _bright(Pack.rarity_color(PotPrize.TIERS[1])))

func test_it_takes_no_clicks() -> void:
	assert_eq(table.mouse_filter, Control.MOUSE_FILTER_IGNORE)
	assert_eq(table.get_child_count(), 0, "gemalt, keine Knoten")

## Die Abstandszeile unter den Stufen: wie viele Gems zum nächsten Gewinn fehlen.
func test_the_distance_line_names_the_next_prize() -> void:
	assert_eq(PotPayTableView.gap_text({}), "")
	var state := _state(173)
	state["next_gap"] = PotPrize.next_gap(173)
	table.seat(state)
	assert_eq(table.shown_gap(), "NOCH %d BIS GEWÖHNLICH" % (_price(PotPrize.TIERS.size() - 1) - 173))
	table.seat(_state(173))
	assert_eq(table.shown_gap(), "", "ohne Meldung schweigt sie")

func test_the_distance_line_fits_the_table() -> void:
	for tier in PotPrize.TIERS:
		var text := PotPayTableView.gap_text({"tier": tier, "gems": 5599})
		assert_lt(PotPayTableView.text_width(text, PotPayTableView.GAP_PX, PotPayTableView.GAP_TRACK),
			PotPayTableView.BASE.x - 20.0, text)
	var sag := PotPayTableView.RADIUS - sqrt(PotPayTableView.RADIUS ** 2 - (PotPayTableView.BASE.x * 0.5) ** 2)
	assert_lt(PotPayTableView.GAP_BASE, PotPayTableView.BASE.y, "sie bleibt in der Tafel")
	assert_gt(PotPayTableView.GAP_BASE - PotPayTableView.GAP_PX, PotPayTableView.ROW_BASE
		+ PotPayTableView.ROW_STEP * (PotPrize.TIERS.size() - 1) + PotPayTableView.TRACE_DROP - sag, "unter dem letzten Bogen")
