extends GutTest
## Die LEITERBAHN-Seite (PathMapView): reine Lage der Knoten und Bahnen, Wahl nur erreichbarer
## Knoten, Unterschrift nur mit Wahl, und das LÖTEN nach der Boss-Runde.

const AREA := Vector2(1000, 1180)

var view: PathMapView
var run: GameRun

func before_each() -> void:
	view = add_child_autofree(PathMapView.new())
	view.size = AREA
	run = GameRun.new_run()

func _open() -> void:
	view.open(run.path_view_state(), run.circuit_board_state())

# --- Reine Lage ---------------------------------------------------------------------

func test_rows_climb_from_start_to_boss() -> void:
	var l := PathMapView.layout(AREA)
	var boss: Rect2 = l["boss"]
	var start: Rect2 = l["start"]
	for current in range(-1, GameRun.PATH_ROWS):
		for row in GameRun.PATH_ROWS:
			for lane in GameRun.PATH_LANES:
				for r: Rect2 in [PathMapView.icon_rect(AREA, row, lane, current), PathMapView.card_rect(AREA, row, lane),
						PathMapView.field_rect(AREA, row, lane, current)]:
					assert_gt(r.position.y, boss.end.y - 0.01, "unter dem Boss")
					assert_lt(r.end.y, start.position.y + 0.01, "über dem Start")
					assert_true((l["lanes"] as Rect2).encloses(r), "in den Bahnen")
			if row > 0:
				assert_lt(PathMapView.row_band(AREA, row, current).x, PathMapView.row_band(AREA, row - 1, current).x,
					"Reihe %d steht über der vorigen" % row)

func test_icons_keep_one_size_in_every_row() -> void:
	var side := PathMapView.icon_rect(AREA, 0, 0, 0).size
	for row in GameRun.PATH_ROWS:
		assert_almost_eq(PathMapView.icon_rect(AREA, row, 1, 0).size, side, Vector2.ONE * 0.01)

func test_nodes_never_overlap() -> void:
	for step in GameRun.PATH_ROWS:
		_open()
		var rects: Array[Rect2] = []
		for row in GameRun.PATH_ROWS:
			for lane in GameRun.PATH_LANES:
				rects.append(view.node_rect(row, lane))
		for i in rects.size():
			for j in range(i + 1, rects.size()):
				assert_false(rects[i].intersects(rects[j]), "Runde %d: Knoten %d und %d" % [step + 1, i, j])
		assert_true(run.take_path(run.path_reachable()[0]))
		run.advance_round()

func test_node_at_finds_every_node_and_nothing_between() -> void:
	_open()
	for row in GameRun.PATH_ROWS:
		for lane in GameRun.PATH_LANES:
			assert_eq(view.node_at(view.node_rect(row, lane).get_center()), Vector2i(row, lane))
	assert_eq(view.node_at(Vector2(-5, -5)), Vector2i(-1, -1))
	assert_eq(view.node_at((PathMapView.layout(AREA)["info"] as Rect2).get_center()), Vector2i(-1, -1))

func test_traces_run_up_with_45_degree_chamfers() -> void:
	_open()
	for row in 2:
		for from in GameRun.PATH_LANES:
			for to in GameRun.PATH_LANES:
				var points := view.link_points(row, from, to)
				assert_almost_eq(points[0].y, view.node_rect(row, from).position.y, 0.01, "an der Oberkante")
				assert_almost_eq(points[-1].y, view.node_rect(row + 1, to).end.y, 0.01, "an der Unterkante")
				for i in range(1, points.size()):
					var d := points[i] - points[i - 1]
					assert_lte(d.y, 0.001, "nie abwärts")
					var straight := absf(d.x) < 0.01 or absf(d.y) < 0.01
					var diagonal := absf(absf(d.x) - absf(d.y)) < 0.01
					assert_true(straight or diagonal, "%d -> %d: Segment %s" % [from, to, d])

func test_left_and_right_traces_use_two_tracks() -> void:
	_open()
	assert_ne(view.link_points(1, 0, 1)[2].y, view.link_points(1, 1, 0)[2].y, "zwei Spuren, keine Kreuzung auf einer Linie")

# --- Text nur an der Wahl -------------------------------------------------------------

func test_only_the_current_choice_names_its_malus() -> void:
	assert_true(run.take_path(run.path_reachable()[0]))
	run.advance_round()
	_open()
	await wait_frames(1)
	for row in GameRun.PATH_ROWS:
		for lane in GameRun.PATH_LANES:
			var holder := view.find_child("Node_%d_%d" % [row, lane], true, false)
			var at := "%d/%d" % [row, lane]
			var card := row == 1 and run.path_reachable().has(lane)
			var ahead := String(view.node(row, lane)["state"]) == GameRun.PATH_AHEAD
			assert_eq(view.is_card(row, lane), card)
			assert_eq(view.is_field(row, lane), ahead)
			assert_eq(holder.has_node("Name"), card or ahead, "Bonus " + at)
			assert_eq(holder.has_node("Malus"), card, "Malus " + at)
			assert_eq(holder.has_node("Level"), ahead and view.malus_level(row, lane) > 0, "Stärke " + at)
			assert_true(holder.has_node("Icon"))

func test_the_meter_fills_with_the_tier_of_the_malus() -> void:
	# Gegen die Bahnen gelegt: der Messer liest den Malus, nicht die Spalte.
	var levels := [2, 3, 1]
	for lane in GameRun.PATH_LANES:
		run.path_map["nodes"][2][lane]["malus"] = DealClause.ids_for(GameRun.OFFER_TIERS[levels[lane] - 1])[0]
	run.path_map["nodes"][3][1]["malus"] = ""
	_open()
	await wait_frames(1)
	for lane in GameRun.PATH_LANES:
		assert_eq(view.malus_level(2, lane), levels[lane])
		var lit := 0
		for bar: ColorRect in view.find_child("Node_2_%d" % lane, true, false).get_node("Level").get_children():
			if bar.color == CasinoStyle.DEAL_MALUS:
				lit += 1
		assert_eq(lit, levels[lane])
	assert_eq(view.malus_level(3, 1), 0, "ohne Malus kein Messer")
	assert_false(view.find_child("Node_3_1", true, false).has_node("Level"))

func test_the_pointer_never_reveals_a_malus_ahead() -> void:
	_open()
	for row in range(1, GameRun.PATH_ROWS):
		for lane in GameRun.PATH_LANES:
			view.hover_at(view.node_rect(row, lane).get_center())
			var malus: Dictionary = view.info_parts()["malus"]
			var hidden: Dictionary = view.node(row, lane)["malus"][0]
			assert_eq(String(malus["value"]), PathMapView.LEVEL_NAMES[view.malus_level(row, lane)])
			assert_eq(int(malus["level"]), view.malus_level(row, lane))
			assert_eq(String(malus["calc"]), "")
			assert_false(view.info_text().contains(String(hidden["name"])), "Malus %d/%d" % [row, lane])
			assert_eq((view.info_parts()["foot"] as Array).size(), 1, "der Blind verriete ihn")
	view.hover_at(view.node_rect(0, 0).get_center())
	var known: Dictionary = view.node(0, 0)["malus"][0]
	assert_eq(view.info_parts()["malus"]["words"], PathEffectText.malus(String(known["id"]))["words"])

# --- Das Info-Feld: zwei Hälften -------------------------------------------------------

func test_every_effect_is_worded_and_fits_its_half() -> void:
	view.size = Vector2(1068.8, 1252.5)
	var half := PathMapView.info_halves(view.size)[0].size
	for circuit in Circuit.all():
		var text := PathEffectText.circuit(circuit.id)
		assert_false(text.is_empty(), "Klartext fehlt: %s" % circuit.id)
		var calc := "12,5K × 999 → 12,5K × 999" if Circuit.is_combo(circuit.id) else ""
		var part := PathMapView._part("", "", "", text["value"], text["words"], calc)
		assert_true(bool(view.half_plan(half, part)["fits"]), "%s: %s %s" % [circuit.id, text["value"], text["words"]])
	for tier in GameRun.OFFER_TIERS:
		for id in DealClause.ids_for(tier):
			var text := PathEffectText.malus(id)
			assert_false(text.is_empty(), "Klartext fehlt: %s" % id)
			var part := PathMapView._part("", "", "", text["value"], text["words"], "Stufe 2 ab 99,9K statt 99,9K")
			assert_true(bool(view.half_plan(half, part)["fits"]), "%s: %s %s" % [id, text["value"], text["words"]])
	for station in Station.all():
		var part := PathMapView._part("", "", "", station.glyph, station.description, PathMapView.COST_TEXT % station.cost_text)
		assert_true(bool(view.half_plan(half, part)["fits"]), station.display_name)

func test_the_halves_stand_side_by_side_above_the_button() -> void:
	var l := PathMapView.layout(AREA)
	var halves := PathMapView.info_halves(AREA)
	assert_false(halves[0].intersects(halves[1]))
	for half in halves:
		assert_true((l["info"] as Rect2).encloses(half))
		assert_false(half.intersects(l["sign"]))

func test_the_info_says_how_long_bonus_and_malus_last() -> void:
	run.path_map["nodes"][0][0]["malus"] = DealClause.QUOTA_SURCHARGE
	run.path_map["nodes"][0][1]["malus"] = DealClause.DISCHARGE
	_open()
	view.select(0)
	var parts := view.info_parts()
	assert_eq(String(parts["bonus"]["span"]), PathMapView.BONUS_SPAN % 1)
	assert_eq(String(parts["malus"]["span"]), PathMapView.MALUS_SPAN % 1)
	view.select(1)
	assert_eq(String(view.info_parts()["malus"]["span"]), PathMapView.MALUS_ONCE)

func test_every_bonus_fits_its_field() -> void:
	view.size = Vector2(1068.8, 1252.5)
	var field := PathMapView.field_rect(view.size, 2, 0, 0).size
	for circuit in Circuit.all():
		assert_true(bool(view.field_text_plan(field, circuit.short_name())["fits"]), circuit.short_name())
	for station in Station.all():
		assert_true(bool(view.field_text_plan(field, station.display_name)["fits"]), station.display_name)

func test_lanes_are_titled_once() -> void:
	_open()
	for lane in GameRun.PATH_LANES:
		assert_eq((view.find_child("Lane_%d" % lane, true, false) as Label).text, ["Standard", "Risiko", "Knebel"][lane])

func test_a_choice_lights_its_route_and_dims_the_rest() -> void:
	_open()
	assert_true(view.route().is_empty())
	var lane: int = run.path_reachable()[0]
	assert_true(view.select(lane))
	var on_route := view.route()
	assert_true(on_route.has(Vector2i(0, lane)))
	for to: int in view.node(0, lane)["links"]:
		assert_true(on_route.has(Vector2i(1, to)))
		assert_eq((view.find_child("Node_1_%d" % to, true, false) as Control).modulate.a, 1.0)
	for other in GameRun.PATH_LANES:
		if not on_route.has(Vector2i(1, other)):
			assert_almost_eq((view.find_child("Node_1_%d" % other, true, false) as Control).modulate.a,
				PathMapView.ALPHA_ASIDE, 0.001)

func test_the_blind_stands_only_at_the_current_round_and_follows_the_choice() -> void:
	_open()
	assert_eq(view.find_children("Blind", "Label", true, false).size(), 1)
	for lane in run.path_reachable():
		view.select(lane)
		assert_eq((view.find_child("Blind", true, false) as Label).text,
			PathMapView.BLIND_TEXT % BigNumber.short(run.blind_after_path(0, lane)))

# --- Wahl und Unterschrift ----------------------------------------------------------

func test_only_reachable_nodes_can_be_selected() -> void:
	_open()
	var reach := run.path_reachable()
	for lane in GameRun.PATH_LANES:
		assert_eq(view.select(lane), reach.has(lane), "Bahn %d" % lane)

func test_sign_needs_a_selection_and_reports_the_lane() -> void:
	_open()
	var signed: Array[int] = []
	view.node_signed.connect(func(lane: int) -> void: signed.append(lane))
	assert_false(view.can_sign())
	assert_false(view.sign_node())
	var lane: int = run.path_reachable()[0]
	assert_true(view.select(lane))
	assert_true(view.can_sign())
	assert_true(view.sign_node())
	assert_eq(signed, [lane] as Array[int])

func test_a_locked_node_stays_unsignable_after_a_step() -> void:
	assert_true(run.take_path(0))
	run.advance_round()
	_open()
	for lane in GameRun.PATH_LANES:
		if not run.path_reachable().has(lane):
			assert_false(view.select(lane), "gesperrt: %d" % lane)
			assert_false(view.can_sign())

func test_click_on_the_current_row_selects() -> void:
	_open()
	var lane: int = run.path_reachable()[0]
	view.click_at(view.node_rect(0, lane).get_center())
	assert_eq(view.selected_lane, lane)
	view.click_at(view.node_rect(2, 0).get_center())
	assert_eq(view.selected_lane, lane, "eine spätere Reihe wählt nichts")

func test_hover_names_the_node_in_the_info() -> void:
	_open()
	view.hover_at(view.node_rect(2, 1).get_center())
	var data := view.node(2, 1)
	assert_string_contains(view.info_text(), String(PathEffectText.circuit(String(data["circuit"]["id"]))["words"]))
	view.hover_at(Vector2(-1, -1))
	assert_string_contains(view.info_text(), PathMapView.PICK_HINT)

func test_reopening_the_same_round_keeps_the_selection() -> void:
	_open()
	var lane: int = run.path_reachable()[0]
	view.select(lane)
	_open()
	assert_eq(view.selected_lane, lane)

func test_the_page_builds_nodes_and_title() -> void:
	assert_true(run.take_path(run.path_reachable()[0]))
	_open()
	await wait_frames(2)
	assert_not_null(view.find_child("Node_4_2", true, false))
	assert_eq((view.find_child("Title", true, false) as Label).text, PathMapView.TITLE % 1)
	assert_gt(view.min_font_px(), 0.0)

func test_every_name_and_malus_fits_a_node_uncut() -> void:
	# Das gemessene Maß der Seite im Spiel (1280 × 720).
	view.size = Vector2(1068.8, 1252.5)
	var card := PathMapView.card_rect(view.size, 0, 0).size
	var longest := ""
	for tier in [DealClause.Tier.ONE, DealClause.Tier.TWO, DealClause.Tier.THREE]:
		for id in DealClause.ids_for(tier):
			var text := DealClause.text_for(id)
			var plan := view.node_text_plan(card, "Paar +2 Mult", text)
			assert_true(bool(plan["fits"]), "Malus „%s“" % text)
			if text.length() > longest.length():
				longest = text
	for c in Circuit.all():
		var plan := view.node_text_plan(card, c.short_name(), longest)
		assert_true(bool(plan["fits"]), "Name „%s“" % c.short_name())
		assert_gte(float(plan["name_units"]), PathMapView.NODE_FONT_MIN)
		assert_gte(float(plan["malus_units"]), PathMapView.MALUS_FONT_MIN)

func test_family_nodes_show_the_short_name() -> void:
	var id := Circuit.family_id(Circuit.COMBO_BASE, "full_house")
	run.path_map["nodes"][0][1]["circuit"] = id
	_open()
	await wait_frames(1)
	var holder := view.find_child("Node_0_1", true, false)
	assert_eq((holder.find_child("Name", true, false) as Label).text, Circuit.by_id(id).short_name())
	assert_string_contains(Circuit.by_id(id).short_name(), "+")

# --- Löten ---------------------------------------------------------------------------

func test_solder_selects_only_candidates() -> void:
	for i in 5:
		assert_true(run.take_path(run.path_reachable()[0]))
		run.advance_round()
	var board := run.circuit_board_state()
	view.open_solder(board, [1, 3], 1)
	assert_true(view.is_solder())
	assert_false(view.solder_select(0))
	assert_false(view.can_solder())
	var chosen: Array[int] = []
	view.solder_chosen.connect(func(row: int) -> void: chosen.append(row))
	assert_true(view.solder_select(3))
	assert_true(view.solder())
	assert_eq(chosen, [3] as Array[int])
	assert_eq(view.node_at(view.node_rect(0, 0).get_center()), Vector2i(-1, -1),
		"im Löten trägt die Bahn nichts")

func test_solder_rects_answer_the_pointer() -> void:
	view.open_solder(run.circuit_board_state(), [0, 1, 2, 3, 4], 1)
	for row in GameRun.PATH_ROWS:
		assert_eq(view.solder_at(PathMapView.solder_rect(AREA, row).get_center()), row)
	assert_eq(view.solder_at(Vector2(-3, -3)), -1)

# --- Die STATIONEN in Reihe 4 -------------------------------------------------------------

func test_row_four_nodes_show_their_station() -> void:
	_open()
	await wait_frames(2)
	for lane in GameRun.PATH_LANES:
		var station: Dictionary = view.node(GameRun.STATION_ROW, lane)["station"]
		assert_false(station.is_empty())
		var holder := view.find_child("Node_%d_%d" % [GameRun.STATION_ROW, lane], true, false)
		assert_eq((holder.get_node("Icon") as Label).text, String(station["glyph"]), "das Kürzel als Zeichen")
		assert_eq((holder.get_node("Name") as Label).text, String(station["name"]))
	for i in GameRun.STATION_ROW:
		assert_true(run.take_path(run.path_reachable()[0]))
		run.advance_round()
	_open()
	await wait_frames(1)
	for lane in run.path_reachable():
		var station: Dictionary = view.node(GameRun.STATION_ROW, lane)["station"]
		var name_label := view.find_child("Node_%d_%d" % [GameRun.STATION_ROW, lane], true, false).get_node("Name") as Label
		assert_eq(name_label.text, String(station["name"]))
		assert_eq(name_label.modulate, station["tint"] as Color, "der Name in der Farbe der Station")

func test_info_names_a_hovered_station() -> void:
	_open()
	await wait_frames(2)
	view.hover_at(view.node_rect(GameRun.STATION_ROW, 0).get_center())
	var station: Dictionary = view.node(GameRun.STATION_ROW, 0)["station"]
	assert_string_contains(view.info_text(), String(station["name"]))
	assert_string_contains(view.info_text(), String(station["text"]))
