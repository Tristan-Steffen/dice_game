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

# --- Das Regal der Theke auf jeder Stufe (ShopController) ----------------------

func _shop(tier: int) -> ShopController:
	var run := GameRun.new_run()
	run.money = 999
	run.round_number = 1 + (tier - 1) * GameRun.ROUNDS_PER_TIER
	var shop := ShopController.new()
	add_child_autofree(shop)
	shop.size = SecretShopView.UNITS * 37.5
	shop.run = run
	shop.open()
	return shop

func test_every_tier_lays_out_three_charms_and_four_packs() -> void:
	for tier in [1, 2, 3, 7, 10]:
		var shop := _shop(tier)
		assert_eq(shop.charm_options.size(), 3, "Stufe %d: 3 Charms" % tier)
		assert_eq(shop.packs.size(), 4, "Stufe %d: 4 Pakete" % tier)

func test_restock_is_open_from_round_one() -> void:
	var shop := _shop(1)
	assert_true(shop.restock_allowed(), "Stufe 1: Nachschub frei und bezahlbar")
	assert_true(bool(shop.key_state("key_restock")["enabled"]))

func test_tier_six_spread_contains_a_non_common_charm() -> void:
	# Über mehrere Läufe stabil: der erste Platz ist garantiert nicht-gewöhnlich.
	var shop := _shop(6)
	var has_premium := false
	for charm in shop.charm_options:
		if charm.rarity != Charm.RARITY_COMMON:
			has_premium = true
	assert_true(has_premium, "Stufe 6 garantiert einen besseren Charm")

## Jedes Stück liegt körperlich in seiner Wanne - das Regal malt nichts.
func test_every_offer_has_its_own_tub() -> void:
	var shop := _shop(7)
	assert_eq(shop.charm_seat_rects().size(), shop.charm_options.size(),
		"jeder Charm hat seine Wanne")
	assert_eq(shop.place_stock().size(), shop.place_count(),
		"jedes Paket liegt in seiner Wanne")

# --- Startseite: laufende Runde, Leiter, Boss-Prämie, Laufwerte -------------------

## Eine Liste Laufwerte wie die von scene_root, mit n Einträgen.
func _values(count: int) -> Array:
	var out := []
	for i in count:
		out.append({"key": "v%d" % i, "title": "Wert %d" % i, "text": BigNumber.short(1000 * (i + 1)),
			"sub": "Zusatz", "color": Color.WHITE, "hint": "Hinweis %d." % i})
	return out

func _leg(run: GameRun) -> Dictionary:
	var leg := run.leg_state()
	leg["stops"] = LegStripView.leg_stops(run)
	return leg

func test_the_start_page_is_one_page() -> void:
	var hub := _hub()
	await wait_frames(2)
	var run := GameRun.new_run()
	hub.set_leg_state(_leg(run))
	await wait_frames(2)
	for part: Control in [hub.round_hero, hub.leg_strip, hub.boss_track, hub.values_grid]:
		assert_true(part.is_visible_in_tree(), "%s steht auf der einen Seite" % part.name)
	assert_lt(hub.leg_strip.position.x + hub.leg_strip.size.x, hub.boss_track.position.x + 0.5,
		"Etappe links, die Bosse rechts")
	assert_lt(hub.round_hero.get_global_rect().end.y, hub.leg_strip.get_global_rect().position.y + 0.5,
		"die laufende Runde steht oben")
	assert_eq(hub.leg_strip.stops().size(), GameRun.LEG_ROUNDS + 1)
	assert_eq(hub.boss_track.title_text(), HubView.BossTrack.TITLE % [1, GameRun.BOSS_COUNT])
	assert_string_contains(hub.boss_track.reward_text(), "Expansion")

func test_the_hero_names_points_blind_and_rest() -> void:
	var hub := _hub()
	await wait_frames(2)
	var run := GameRun.new_run()
	hub.set_leg_state(_leg(run))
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

func test_the_hero_names_the_growth_of_the_next_round() -> void:
	var hub := _hub()
	await wait_frames(2)
	var run := GameRun.new_run()
	hub.set_leg_state(_leg(run))
	var growth := int(run.leg_state()["next_growth_percent"])
	assert_eq(hub.round_hero.tier_label.text, RoundHeroView.GROWTH_TEXT % growth)
	assert_eq(hub.round_hero.note_label.text, RoundHeroView.OFFER_IN % (GameRun.LEG_ROUNDS - 1))

func test_the_boss_offer_and_the_boss_round() -> void:
	var hub := _hub()
	await wait_frames(2)
	var run := GameRun.new_run()
	for i in GameRun.LEG_ROUNDS:
		run.advance_round()
	hub.set_leg_state(_leg(run))
	hub.set_run_info(run.leg_state(), run.money)
	assert_eq(hub.round_label.text, HubView.HEADER_WAIT_TEXT % 1)
	assert_eq(hub.round_hero.tier_label.text, RoundHeroView.WAIT_TEXT)
	run.accept_boss()
	hub.set_leg_state(_leg(run))
	hub.set_run_info(run.leg_state(), run.money)
	assert_eq(hub.round_hero.kicker_label.text, RoundHeroView.BOSS_KICKER)
	assert_eq(hub.round_hero.kicker_label.modulate, CasinoStyle.BOSS_COLOR)
	assert_eq(hub.round_hero.tier_label.text, DealClause.find(run.boss_clause).display_name)
	assert_eq(hub.round_label.text, HubView.HEADER_BOSS_TEXT % 1)

func test_the_header_names_leg_and_round() -> void:
	var hub := _hub()
	await wait_frames(2)
	var run := GameRun.new_run()
	run.advance_round()
	run.advance_round()
	hub.set_run_info(run.leg_state(), 12)
	assert_eq(hub.round_label.text, "Etappe 1 · Runde 3")
	assert_eq(hub.money_label.text, "$12")
	hub.set_energy_display(3, 5)
	assert_eq(hub.energy_label.text, "3/5", "der Blitz ist gezeichnet, nicht geschrieben")
	assert_true(hub.energy_bolt.is_visible_in_tree())
	assert_eq(hub.energy_bolt.tint, CasinoStyle.ENERGY)

func test_the_footer_carries_no_emoji() -> void:
	var hub := _hub()
	for button: Button in [hub.lexikon_button, hub.debug_button, hub.settings_button]:
		for c in button.text:
			assert_lt(c.unicode_at(0), 0x2000, "%s: nur Schrift" % button.name)
		assert_not_null(button.get_node_or_null("Glyph"), "das Zeichen ist gezeichnet")

func test_the_stage_parts_never_overlap() -> void:
	var hub := _hub()
	await wait_frames(2)
	hub.set_leg_state(_leg(GameRun.new_run()))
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

func test_the_strip_measures_against_the_blind() -> void:
	assert_eq(LegStripView.margin_text({"score": 139, "blind": 100}), "+39 %")
	assert_eq(LegStripView.margin_text({"score": -1, "blind": 100}), "")
	assert_almost_eq(LegStripView.bar_share(100, 100), LegStripView.LINE_SHARE, 0.001, "der Blind liegt auf der Linie")
	assert_almost_eq(LegStripView.bar_share(100000, 100), 1.0, 0.001, "der Balken bleibt in seiner Bahn")

func test_the_shop_has_no_etage_button() -> void:
	var shop := _shop(1)
	assert_null(shop.find_child("FloorButton", true, false), "der Knopf „Etage“ ist gestorben")
	assert_false(shop.has_signal("floor_requested"))

# --- Klausel-Zeilen -----------------------------------------------------------

func _sides(entries: Array) -> Array[Dictionary]:
	var typed: Array[Dictionary] = []
	typed.assign(entries)
	return typed

## Wie GameRun.active_clause_sides: Bonus/Malus steckt in der Klausel selbst.
func _side(clause_id: String) -> Dictionary:
	var clause := DealClause.find(clause_id)
	return {"id": clause_id, "bonus": clause.kind == DealClause.Kind.BONUS,
		"scope": clause.scope}

func test_the_hero_shows_one_line_per_active_side() -> void:
	var hub := _hub()
	await wait_frames(2)
	hub.set_clause_rows(_sides([_side(DealClause.ALL_IN), _side(DealClause.TILTED_FLOOR)]))
	assert_eq(hub.round_hero.rows().size(), 2)
	assert_eq(hub.round_hero.note_label.text, "")
	hub.set_clause_rows(_sides([]))
	assert_eq(hub.round_hero.rows().size(), 0, "Abrechnung räumt die Zeilen")

func test_a_clause_line_reads_as_text() -> void:
	var hub := _hub()
	await wait_frames(2)
	hub.set_clause_rows(_sides([_side(DealClause.ALL_IN)]))
	var rows := hub.round_hero.rows()
	var malus := rows[0].get_node("Text") as Label
	assert_eq(malus.text, DealClause.find(DealClause.ALL_IN).text)
	assert_eq(malus.modulate, CasinoStyle.CARD_MALUS)
	assert_not_null(rows[0].get_node_or_null("Icon"))
	await wait_frames(2)
	var frame := Rect2(Vector2.ZERO, hub.round_hero.size)
	for row in rows:
		assert_true(frame.encloses(Rect2(row.position, row.size)), "die Zeile liegt in der Karte")

func test_hovering_a_clause_line_explains_that_side() -> void:
	var hub := _hub()
	await wait_frames(2)
	var clause := DealClause.find(DealClause.PENALTY_FEE)
	hub.set_clause_rows(_sides([_side(clause.id)]))
	var row := hub.round_hero.rows()[0]
	row.mouse_entered.emit()
	assert_true(hub.marker_hint.visible)
	assert_eq(hub.marker_hint.title_label.text, clause.display_name)
	assert_string_contains(hub.marker_hint.body_label.text, clause.text)
	row.mouse_exited.emit()
	assert_false(hub.marker_hint.visible)

func test_rebuilding_clause_lines_drops_a_standing_hint() -> void:
	var hub := _hub()
	await wait_frames(2)
	hub.set_clause_rows(_sides([_side(DealClause.ALL_IN)]))
	hub.round_hero.rows()[0].mouse_entered.emit()
	assert_true(hub.marker_hint.visible)
	hub.set_clause_rows(_sides([]))
	assert_false(hub.marker_hint.visible, "kein Geist über der leeren Karte")

func test_the_settlement_sweep_reports_its_duration() -> void:
	var hub := _hub()
	await wait_frames(2)
	assert_eq(hub.sweep_clause_rows(), 0.0, "ohne Zeilen nichts zu wischen")
	hub.set_clause_rows(_sides([_side(DealClause.ALL_IN)]))
	assert_gt(hub.sweep_clause_rows(), 0.0, "der Aufrufer wartet darauf")
