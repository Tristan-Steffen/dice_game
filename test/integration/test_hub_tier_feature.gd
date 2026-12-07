extends GutTest
## Integrationstests der Fortschrittsstufe über die Ansichten: HubView-Plakette +
## Rahmen-Stufe, TableScreen.set_side_bet_installed (Fenster + Fork), und der
## Laden, der mit der Stufe wächst.

# --- HubView-Plakette ----------------------------------------------------------

func _hub() -> HubView:
	var hub: HubView = add_child_autofree(HubView.new())
	hub.size = Vector2(1068, 1125)  # das Maß des echten Hubs
	hub.layout()
	return hub

func test_hub_frame_thickens_with_the_tier() -> void:
	var hub := _hub()
	hub.set_progress_tier(1)
	var thin: int = hub._frame_style.border_width_left
	hub.set_progress_tier(10)
	var thick: int = hub._frame_style.border_width_left
	assert_gt(thick, thin, "höhere Stufe -> dickerer Rahmen")

func test_hub_frame_recolors_per_tier() -> void:
	var hub := _hub()
	hub.set_progress_tier(1)
	var low: Color = hub._frame_style.border_color
	hub.set_progress_tier(6)
	var high: Color = hub._frame_style.border_color
	assert_ne(low, high, "jede Stufe hat eine eigene Signaturfarbe")

# --- Nebenwetten-Installation (TableScreen) ----------------------------------

func _screen() -> TableScreen:
	var ts: TableScreen = add_child_autofree(TableScreen.new())
	ts.configure_pit_score(Vector2(1500, 650), Vector2(3180, 650), Vector2(900, 400))
	ts.place_goal_bar(Vector2(2340, 650))
	ts.place_combo_cluster(Vector2(700, 650))
	ts.place_score_screen()
	ts.place_hub(Vector2(2340, 2500), Vector2(1700, 520))
	ts.place_pit_window(Rect2(Vector2(1640, 1150), Vector2(1400, 760)), 60.0)
	ts.place_treasure_window(Rect2(Vector2(3400, 1600), Vector2(700, 430)))
	ts.place_side_bet_window(Rect2(Vector2(3400, 1150), Vector2(700, 430)))
	ts.link_hub_to_treasure()
	return ts

func test_side_bet_window_always_visible() -> void:
	var ts := _screen()
	# Das Fenster steht immer.
	assert_true(ts.side_bet_window.visible, "Fenster immer sichtbar")
	ts.set_side_bet_installed(false)
	assert_true(ts.side_bet_window.visible, "auch nach false bleibt es sichtbar")

func test_side_bet_fork_always_present() -> void:
	var ts := _screen()
	# Der Fork liegt immer, weil das Fenster immer sichtbar ist.
	assert_true(ts.treasure_strip.branch_path.size() >= 2, "Fork immer vorhanden")

# --- Der Laden wächst mit der Stufe (ShopController) ---------------------------

const ShopPanelScene := preload("res://scenes/shop_panel.tscn")

func _shop(tier: int) -> ShopController:
	var run := GameRun.new_run()
	run.money = 999
	run.luck = (tier - 1) * GameRun.LUCK_PER_TIER
	var shop: ShopController = ShopPanelScene.instantiate()
	add_child_autofree(shop)
	shop.run = run
	shop.open()
	return shop

func test_every_tier_lays_out_three_of_each() -> void:
	# Drei Charms und sechs Paket-Plätze, auf jeder Stufe.
	for tier in [1, 2, 3, 7, 10]:
		var shop := _shop(tier)
		assert_eq(shop.charm_options.size(), 3, "Stufe %d: 3 Charms" % tier)
		assert_eq(shop.packs.size(), 6, "Stufe %d: 6 Pakete" % tier)

func test_flipping_is_open_from_round_one() -> void:
	var shop := _shop(1)
	assert_true(shop.page_next_button.visible, "Stufe 1: Blättern frei")
	assert_false(shop.page_next_button.disabled, "und bezahlbar")
	assert_string_contains(shop.page_next_button.text, "›")

func test_tier_six_spread_contains_a_non_common_charm() -> void:
	# Über mehrere Läufe stabil: der erste Platz ist garantiert nicht-gewöhnlich.
	var shop := _shop(6)
	var has_premium := false
	for charm in shop.charm_options:
		if charm.rarity != Charm.RARITY_COMMON:
			has_premium = true
	assert_true(has_premium, "Stufe 6 garantiert einen besseren Charm")

# --- Elastisches Layout (wenige, große Karten -> viele, kleine) --------------

## Jedes Paket liegt körperlich auf seinem Platz - der Bildschirm führt allein die
## Charm-Karten.
func test_every_offer_has_its_own_charm_card() -> void:
	var shop := _shop(7)
	assert_eq(shop.charm_buttons.size(), shop.charm_options.size(),
		"jeder Charm im Regal ist eine Karte")
	assert_eq(shop.place_stock().size(), shop.place_count(),
		"jedes Paket liegt auf seinem Platz, nicht auf dem Bildschirm")

## Die Karte füllt ihren Platz - zwischen den Karten bleibt nur die Spaltenfuge.
func test_charm_cards_fill_their_column() -> void:
	var shop := _shop(1)
	shop.size = Vector2(1068, 1125)
	assert_almost_eq(shop._charm_card_width(), shop.column_width(), 0.01)

# --- Startseite: laufende Runde, Leiter, Boss-Prämie, Laufwerte -------------------

## Eine Liste Laufwerte wie die von scene_root, mit n Einträgen.
func _values(count: int) -> Array:
	var out := []
	for i in count:
		out.append({"key": "v%d" % i, "title": "Wert %d" % i, "text": BigNumber.short(1000 * (i + 1)),
			"sub": "Zusatz", "color": Color.WHITE, "hint": "Hinweis %d." % i})
	return out

func test_the_start_page_is_one_page() -> void:
	var hub := _hub()
	await wait_frames(2)
	var run := GameRun.new_run()
	hub.set_block_state(run.block_strip_state())
	hub.set_boss_die(run.boss_die_state())
	await wait_frames(2)
	for part: Control in [hub.round_hero, hub.block_strip, hub.boss_die, hub.values_grid]:
		assert_true(part.is_visible_in_tree(), "%s steht auf der einen Seite" % part.name)
	assert_null(hub.find_child("RoundTab", true, false), "kein Umschalter mehr")
	assert_null(hub.find_child("RunChart", true, false), "das Diagramm steckt in der Leiter")
	assert_lt(hub.block_strip.position.x + hub.block_strip.size.x, hub.boss_die.position.x + 0.5,
		"Leiter links, Boss-Prämie rechts")
	assert_lt(hub.round_hero.get_global_rect().end.y, hub.block_strip.get_global_rect().position.y + 0.5,
		"die laufende Runde steht oben")
	assert_eq(hub.block_strip.stops().size(), GameRun.GOAL_BLOCK)

func test_the_hero_names_points_blind_and_rest() -> void:
	var hub := _hub()
	await wait_frames(2)
	var run := GameRun.new_run()
	hub.set_block_state(run.block_strip_state())
	var blind := run.effective_goal()
	var hero := hub.round_hero
	assert_eq(hero.score_label.text, "0 / %s" % BigNumber.short(blind))
	hub.set_round_progress(60)
	assert_eq(hero.score_label.text, "60 / %s" % BigNumber.short(blind))
	assert_eq(hero.rest_label.text, "noch %s" % BigNumber.short(blind - 60))
	assert_almost_eq(hero.bar_share(), 60.0 / float(blind), 0.001)
	hub.set_round_progress(blind + 40)
	assert_eq(hero.bar_share(), 1.0)
	assert_string_contains(hero.rest_label.text, "geschafft")
	assert_eq(hero.kicker_label.text, RoundHeroView.ROUND_KICKER)

func test_the_hero_names_the_deal_tier() -> void:
	var hub := _hub()
	await wait_frames(2)
	var run := GameRun.new_run()
	hub.set_block_state(run.block_strip_state())
	assert_eq(hub.round_hero.tier_label.text, RoundHeroView.NO_DEAL)
	assert_eq(hub.round_hero.note_label.text, RoundHeroView.NO_DEAL_HINT)
	run.take_route(1, 0, 0, 0)
	hub.set_block_state(run.block_strip_state())
	assert_eq(hub.round_hero.tier_label.text, "Risikovertrag")
	assert_eq(hub.round_hero.tier_label.modulate, CasinoStyle.contract_tier_color(DealClause.Tier.TWO))

func test_the_sixth_round_names_the_boss_round() -> void:
	var hub := _hub()
	await wait_frames(2)
	var run := GameRun.new_run()
	for i in GameRun.GOAL_BLOCK - 1:
		run.advance_round()
	hub.set_block_state(run.block_strip_state())
	hub.set_run_info(run.round_number, run.money, GameRun.STRESS_NAME)
	assert_eq(hub.round_hero.kicker_label.text, RoundHeroView.BOSS_KICKER)
	assert_eq(hub.round_hero.kicker_label.modulate, CasinoStyle.BOSS_COLOR)
	assert_eq(hub.round_label.text, "Block 1 · Boss-Runde")

func test_the_header_names_block_and_round() -> void:
	var hub := _hub()
	await wait_frames(2)
	hub.set_run_info(3, 12)
	assert_eq(hub.round_label.text, "Block 1 · Runde 3 von 6")
	assert_eq(hub.money_label.text, "$12")
	hub.set_run_info(8, 12)
	assert_eq(hub.round_label.text, "Block 2 · Runde 2 von 6")
	hub.set_energy_display(3, 5)
	assert_eq(hub.energy_label.text, "3/5", "der Blitz ist gezeichnet, nicht geschrieben")
	assert_true(hub.energy_bolt.is_visible_in_tree())
	assert_eq(hub.energy_bolt.tint, CasinoStyle.ENERGY)

func test_the_footer_carries_no_emoji() -> void:
	var hub := _hub()
	hub.set_shop_reopen_visible(true)
	for button: Button in [hub.lexikon_button, hub.shop_button, hub.debug_button, hub.settings_button]:
		for c in button.text:
			assert_lt(c.unicode_at(0), 0x2000, "%s: nur Schrift" % button.name)
		assert_not_null(button.get_node_or_null("Glyph"), "das Zeichen ist gezeichnet")

func test_the_stage_parts_never_overlap() -> void:
	var hub := _hub()
	await wait_frames(2)
	hub.set_block_state(GameRun.new_run().block_strip_state())
	hub.set_run_values(_values(4))
	await wait_frames(2)
	var hub_rect := Rect2(Vector2.ZERO, hub.size)
	var rects := hub.stage_rects()
	var keys := rects.keys()
	for i in keys.size():
		var a: Rect2 = rects[keys[i]]
		assert_gt(a.size.y, 10.0, "%s hat Höhe" % keys[i])
		var global := Rect2(hub.roadmap_stage.get_global_rect().position - hub.get_global_rect().position
			+ a.position, a.size)
		assert_true(hub_rect.encloses(global), "%s liegt im Hub" % keys[i])
		for j in range(i + 1, keys.size()):
			assert_false(a.intersects(rects[keys[j]]), "%s überdeckt %s" % [keys[i], keys[j]])
	assert_gt((rects["strip"] as Rect2).size.y, hub.size.x / 100.0 * 15.0, "die Leiter hat Platz")
	assert_almost_eq(hub.content_root.size.x, hub.size.x, 0.5, "nichts drückt die Seite über den Rahmen")

func test_the_boss_prize_says_what_it_is() -> void:
	var hub := _hub()
	await wait_frames(2)
	var run := GameRun.new_run()
	hub.set_boss_die(run.boss_die_state())
	assert_eq(BossDieView.TITLE, "Boss-Prämie")
	assert_eq(hub.boss_die.progress_text(), "0 von 5 Stempeln · Summe 6")
	assert_string_contains(hub.boss_die.soul_text(), "Boss-Runde")
	run.take_route(0, 0, 0, 0)
	hub.set_boss_die(run.boss_die_state())
	assert_string_contains(hub.boss_die.progress_text(), "1 von 5 Stempeln")

func test_the_values_row_holds_four_tiles() -> void:
	var hub := _hub()
	await wait_frames(2)
	assert_true(hub.values_note.visible, "ohne Wert steht der Hinweis")
	hub.set_run_values(_values(4))
	await wait_frames(1)
	var grid := hub.values_grid
	assert_false(hub.values_note.visible)
	assert_eq(grid.entries.size(), 4)
	assert_eq(grid.rows(), 1, "vier Kacheln in einer Reihe")
	assert_eq(grid.max_scroll(), 0.0)
	var a := grid.tile_rect(0)
	for i in range(1, 4):
		assert_eq(grid.tile_rect(i).size, a.size, "gleich große Kacheln")
		assert_false(grid.tile_rect(i).intersects(grid.tile_rect(i - 1)))
	hub.set_run_values(_values(5))
	assert_not_null(grid.tile("v4"), "ein weiterer Wert ist ein weiterer Eintrag")
	assert_gt(grid.max_scroll(), 0.0, "über eine Reihe rollt das Raster")
	var pixel := grid.get_global_rect().get_center()
	assert_true(hub.wheel_at(pixel, false))
	assert_gt(grid.scroll, 0.0)
	assert_eq(((grid.tile("v0") as Panel).get_node("Value") as Label).text, BigNumber.short(1000))

func test_a_tile_explains_itself_on_hover() -> void:
	var hub := _hub()
	await wait_frames(2)
	hub.set_run_values(_values(2))
	(hub.values_grid.tile("v1") as Panel).mouse_entered.emit()
	assert_true(hub.marker_hint.visible)
	assert_eq(hub.marker_hint.title_label.text, "Wert 1")
	assert_string_contains(hub.marker_hint.body_label.text, "Hinweis 1.")

func test_the_ladder_carries_the_score_of_finished_rounds() -> void:
	var run := GameRun.new_run()
	var first_blind := run.effective_goal()
	run.round_points = first_blind * 2
	run.advance_round()
	var stops: Array = run.block_strip_state()["stops"]
	assert_eq(int(stops[0]["score"]), first_blind * 2)
	assert_eq(int(stops[1]["score"]), -1, "die laufende Runde hat noch keinen Stand")
	assert_eq(BlockStripView.margin_text({"score": 139, "blind": 100}), "+39 %")
	assert_eq(BlockStripView.margin_text({"score": -1, "blind": 100}), "")
	assert_almost_eq(BlockStripView.bar_share(100, 100), BlockStripView.LINE_SHARE, 0.001, "der Blind liegt auf der Linie")
	assert_almost_eq(BlockStripView.bar_share(100000, 100), 1.0, 0.001, "der Balken bleibt in seiner Bahn")

func test_the_shop_has_no_etage_button() -> void:
	var shop := _shop(1)
	assert_null(shop.find_child("FloorButton", true, false), "der Knopf „Etage“ ist gestorben")
	assert_false(shop.has_signal("floor_requested"))

# --- Klausel-Zeilen -----------------------------------------------------------

func _sides(entries: Array) -> Array[Dictionary]:
	var typed: Array[Dictionary] = []
	typed.assign(entries)
	return typed

## Wie GameRun.active_deal_sides: Bonus/Malus steckt in der Klausel selbst.
func _side(clause_id: String) -> Dictionary:
	var clause := DealClause.find(clause_id)
	return {"id": clause_id, "bonus": clause.kind == DealClause.Kind.BONUS,
		"scope": clause.scope}

func test_the_hero_shows_one_line_per_active_side() -> void:
	var hub := _hub()
	await wait_frames(2)
	hub.set_deal_tokens(_sides([
		_side(DealClause.SAVINGS_BONUS), _side(DealClause.EMPTIES),
		_side(DealClause.HAPPY_HOUR)]))
	assert_eq(hub.round_hero.rows().size(), 3)
	assert_eq(hub.round_hero.note_label.text, "")
	hub.set_deal_tokens(_sides([]))
	assert_eq(hub.round_hero.rows().size(), 0, "Abrechnung räumt die Zeilen")

func test_a_clause_line_reads_as_text() -> void:
	var hub := _hub()
	await wait_frames(2)
	var long_side := _side(DealClause.SAVINGS_BONUS)
	long_side["scope"] = DealClause.Scope.BLOCK
	hub.set_deal_tokens(_sides([long_side, _side(DealClause.EMPTIES)]))
	var rows := hub.round_hero.rows()
	var bonus := rows[0].get_node("Text") as Label
	var malus := rows[1].get_node("Text") as Label
	assert_string_contains(bonus.text, DealClause.find(DealClause.SAVINGS_BONUS).text)
	assert_true(bonus.text.ends_with(RoundHeroView.BLOCK_MARK), "eine Block-Klausel sagt es")
	assert_eq(malus.text, DealClause.empties().text)
	assert_eq(bonus.modulate, CasinoStyle.DEAL_BONUS)
	assert_eq(malus.modulate, CasinoStyle.DEAL_MALUS)
	assert_not_null(rows[0].get_node_or_null("Icon"))
	await wait_frames(2)
	var frame := Rect2(Vector2.ZERO, hub.round_hero.size)
	for row in rows:
		assert_true(frame.encloses(Rect2(row.position, row.size)), "die Zeile liegt in der Karte")

func test_hovering_a_clause_line_explains_that_side() -> void:
	var hub := _hub()
	await wait_frames(2)
	hub.set_deal_tokens(_sides([_side(DealClause.EMPTIES)]))
	var row := hub.round_hero.rows()[0]
	row.mouse_entered.emit()
	assert_true(hub.marker_hint.visible)
	assert_eq(hub.marker_hint.title_label.text, DealClause.empties().display_name)
	assert_string_contains(hub.marker_hint.body_label.text, DealClause.empties().text)
	assert_string_contains(hub.marker_hint.body_label.text,
		DealClause.scope_label(DealClause.empties().scope), "die Laufzeit steht dabei")
	row.mouse_exited.emit()
	assert_false(hub.marker_hint.visible)

func test_rebuilding_clause_lines_drops_a_standing_hint() -> void:
	var hub := _hub()
	await wait_frames(2)
	hub.set_deal_tokens(_sides([_side(DealClause.SAVINGS_BONUS)]))
	hub.round_hero.rows()[0].mouse_entered.emit()
	assert_true(hub.marker_hint.visible)
	hub.set_deal_tokens(_sides([]))
	assert_false(hub.marker_hint.visible, "kein Geist über der leeren Karte")

func test_the_settlement_sweep_reports_its_duration() -> void:
	var hub := _hub()
	await wait_frames(2)
	assert_eq(hub.sweep_deal_tokens(), 0.0, "ohne Zeilen nichts zu wischen")
	hub.set_deal_tokens(_sides([
		_side(DealClause.SAVINGS_BONUS), _side(DealClause.EMPTIES)]))
	assert_gt(hub.sweep_deal_tokens(), 0.0, "der Aufrufer wartet darauf")

func test_a_fresh_block_restores_swept_lines() -> void:
	var hub := _hub()
	await wait_frames(2)
	hub.set_deal_tokens(_sides([_side(DealClause.SAVINGS_BONUS)]))
	hub.sweep_deal_tokens()
	hub.set_deal_tokens(_sides([_side(DealClause.HAPPY_HOUR)]))
	assert_eq(hub.round_hero.rows()[0].modulate.a, 1.0)

func test_a_quota_deal_lifts_only_the_current_blind() -> void:
	# Der Aufschlag gilt nur seiner Runde: der nächste Blind bleibt, wo er war.
	var run := GameRun.new_run()
	var now := run.effective_goal()
	var next := run.projected_blind(2)
	run.sign_clauses([DealClause.QUOTA_SHOCK] as Array[String])
	assert_gt(run.effective_goal(), now)
	assert_eq(run.projected_blind(2), next)
