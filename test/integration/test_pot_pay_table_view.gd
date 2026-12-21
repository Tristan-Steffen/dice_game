extends GutTest
## Die Gewinntafel rechts der Grube: vier Zeilen, drei Spalten, ungeschnitten, in den Farben der
## Seltenheit; JETZT zählt sichtbar, eine Prägung blitzt, Klicks gehen durch.

var table: PotPayTableView

func before_each() -> void:
	table = add_child_autofree(PotPayTableView.new())
	table.size = Vector2(412, 442)

func _state(counts: Array) -> Dictionary:
	return {"counts": counts}

func _uncut() -> void:
	for r in PotPayTableView.ROWS:
		for c in PotPayTableView.COLS:
			var label := table.cell(r, c)
			var font := label.get_theme_font("font")
			var px := label.get_theme_font_size("font_size")
			var w := font.get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
			assert_lte(w, label.size.x + 0.5, "Zelle %d/%d „%s“ paßt" % [r, c, label.text])
			assert_lte(label.position.x + label.size.x, table.size.x + 0.5, "innerhalb der Tafel")
			assert_lte(label.position.y + label.size.y, table.size.y + 0.5)

func test_four_rows_three_columns_in_their_rarity() -> void:
	table.seat(_state([0, 0, 1, 2]))
	table.settle_hard()
	assert_eq(table.cell(0, 0).text, "TOPF ZAHLT")
	assert_eq(table.cell(0, 1).text, "PREIS")
	assert_eq(table.cell(0, 2).text, "JETZT")
	for i in PotPrize.TIERS.size():
		var tier := PotPrize.TIERS[i]
		assert_eq(table.cell(i + 1, 0).text, Pack.rarity_name(tier).to_upper())
		assert_eq(table.cell(i + 1, 1).text, PotReadoutView.group_digits(PotPrize.price(tier)))
		assert_eq(table.cell(i + 1, 0).modulate, Pack.rarity_color(tier), "die Zeile trägt ihre Seltenheit")
	assert_eq(table.cell(3, 2).text, "1")
	assert_eq(table.cell(4, 2).text, "2")
	assert_eq(table.get_child_count(), PotPayTableView.ROWS * PotPayTableView.COLS, "sonst nichts")
	_uncut()

func test_six_digits_still_fit_uncut() -> void:
	table.seat(_state([123456, 99999, 0, 1]))
	table.settle_hard()
	assert_eq(table.cell(1, 2).text, PotReadoutView.group_digits(123456))
	_uncut()
	table.size = Vector2(300, 260)
	await wait_frames(1)
	_uncut()

func test_now_counts_down_visibly_and_a_mint_flashes() -> void:
	table.seat(_state([0, 0, 0, 3]))
	table.settle_hard()
	table.seat(_state([0, 0, 0, 1]))
	assert_eq(table.shown_counts()[3], 3, "noch nicht gesprungen")
	table.tick(0.01)
	assert_eq(table.shown_counts()[3], 2, "ein Stück je Takt")
	assert_ne(table.cell(4, 2).modulate, Pack.rarity_color(Pack.RARITY_COMMON), "der Rückgang leuchtet")
	for i in 20:
		table.tick(PotPayTableView.TICK_TIME)
	assert_eq(table.shown_counts()[3], 1)
	table.flash(Pack.RARITY_RARE)
	table.tick(0.01)
	assert_gt(table.cell(3, 0).modulate.r + table.cell(3, 0).modulate.b,
		Pack.rarity_color(Pack.RARITY_RARE).r + Pack.rarity_color(Pack.RARITY_RARE).b, "die Zeile blitzt")

func test_it_takes_no_clicks() -> void:
	assert_eq(table.mouse_filter, Control.MOUSE_FILTER_IGNORE)
	for label in table.get_children():
		assert_eq((label as Control).mouse_filter, Control.MOUSE_FILTER_IGNORE)
