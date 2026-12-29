extends GutTest
## Die Chancentafel: Anteile je Seltenheit, der Aufstieg, die Vorschau am rechten Balken und der Blitz einer Zeile.

func _view() -> RarityOddsView:
	var view := RarityOddsView.new()
	add_child_autofree(view)
	view.size = RarityOddsView.BASE
	return view

func _seat(view: RarityOddsView, fulls: int, preview := -1, hard := false) -> void:
	view.seat(Stage.odds_at(fulls), Stage.rise_at(fulls),
		{} if preview < 0 else {"odds": Stage.odds_at(preview), "rise": Stage.rise_at(preview)}, hard)

func test_the_start_reads_down_to_the_legendary_percent() -> void:
	var view := _view()
	_seat(view, 0, -1, true)
	assert_eq(range(5).map(view.shown_text), ["1 %", "2,2 %", "6,8 %", "22 %", "68 %"])
	assert_eq(view.rise_text(), "32 % AUFSTIEG JE STÜCK")
	assert_eq(view.mouse_filter, Control.MOUSE_FILTER_IGNORE)

func test_the_shares_fill_the_hundred() -> void:
	for s in 12:
		var sum := 0.0
		for share: float in Stage.odds_at(s).values():
			sum += share
		assert_almost_eq(sum, 1.0, 0.0001)

func test_new_odds_count_up_in_green() -> void:
	var view := _view()
	_seat(view, 0, -1, true)
	_seat(view, 2)
	assert_true(view.is_better(0), "legendär steigt")
	assert_false(view.is_better(4), "weniger Gewöhnliches ist keine grüne Zahl")
	assert_true(view.is_better(5), "der Aufstieg steigt")
	view.tick(RarityOddsView.COUNT_TIME * 0.3)
	var mid := view.values()[2]
	assert_gt(mid, float(Stage.odds_at(0)[Pack.RARITY_RARE]))
	assert_lt(mid, float(Stage.odds_at(2)[Pack.RARITY_RARE]))
	view.tick(RarityOddsView.COUNT_TIME)
	view.tick(RarityOddsView.GREEN_HOLD)
	assert_almost_eq(view.values()[2], float(Stage.odds_at(2)[Pack.RARITY_RARE]), 0.0001)
	assert_false(view.is_better(0))
	assert_false(view.is_processing(), "danach ruht sie")

func test_the_preview_shows_the_odds_after_the_hand() -> void:
	var view := _view()
	_seat(view, 0, 1, true)
	assert_true(view.previews())
	assert_eq(view.rise_text(), "%d %% AUFSTIEG JE STÜCK" % roundi(Stage.rise_at(1) * 100.0))
	assert_true(view.is_better(1))
	_seat(view, 0)
	assert_false(view.previews())
	assert_eq(view.shown_text(0), "1 %")
	_seat(view, 0, 0)
	assert_false(view.previews(), "eine Hand, die den Balken nicht füllt, ändert nichts")

func test_a_fallen_piece_flashes_its_row() -> void:
	var view := _view()
	view.flash(Pack.RARITY_EPIC)
	assert_true(view.flashing(1))
	assert_false(view.flashing(0))
	view.settle_hard()
	assert_false(view.flashing(1))

func test_every_row_fits_its_line() -> void:
	for row in RarityOddsView.TIERS.size():
		var name := Pack.rarity_name(RarityOddsView.TIERS[row]).to_upper()
		var used := RarityOddsView.text_width(name, RarityOddsView.ROW_PX, RarityOddsView.NAME_TRACK) \
			+ RarityOddsView.text_width("99,9 %", RarityOddsView.ROW_PX, RarityOddsView.SHARE_TRACK)
		assert_lt(used, RarityOddsView.BASE.x - 40.0, name)
	assert_lt(RarityOddsView.text_width("100 % " + RarityOddsView.RISE_WORD, RarityOddsView.RISE_PX, RarityOddsView.RISE_TRACK), RarityOddsView.BASE.x)
