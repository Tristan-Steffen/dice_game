extends GutTest
## Die AUSLAGE in der ÖFFNUNGS-ZONE: das Fenster malt keinen Schirm, es meldet Teile und
## Buchten (Sitz, Chip, Netz) und trägt Netze und Auskunft-Display. Würfel- und Karten-Pakete
## und die BLOCK-ANSICHT teilen EINE Rechnung.

const DIE_PX := Vector2(45, 45)
## Die Würfelkante am echten Tisch (Display-px, DIE_SCALE 0,96 bei 37,5 px/Welt).
const DIE_EDGE := 72.0
## Gemessen 1280 × 720: Pool-Reihe, die liegende Karte, die Zelle der Podest-Die-View.
const POOL := Rect2(2916.358, 1994.776, 585.0, 487.5)
const CARD := Vector2(194.4, 129.6)
const PODIUM_CELL := 64.9

func _open_pack(run: GameRun, pack: Resource) -> PackChoice:
	if pack is DicePack:
		return run.purchase_dice_pack(pack as DicePack, 1)
	return run.purchase_card_pack(pack as CardPack, 1)

func _dice_choice(count: int) -> PackChoice:
	var run := GameRun.new_run()
	run.money = 999
	var choice := _open_pack(run, DicePack.make(DicePack.SORT_NORMAL, 6))
	var base: Array = choice.options.duplicate()
	choice.options.clear()
	for i in count:
		choice.options.append((base[i % base.size()] as DieDefinition).instantiate())
	return choice

func _card_choice() -> PackChoice:
	var run := GameRun.new_run()
	run.money = 999
	return _open_pack(run, CardPack.make(CardPack.SORT_NUMBER, CardPack.SIZE_LARGE))

func _card_choice_of(count: int) -> PackChoice:
	var choice := _card_choice()
	var base: Array = choice.options.duplicate()
	choice.options.clear()
	for i in count:
		choice.options.append(base[i % base.size()])
	return choice

func _view() -> PackChoiceView:
	var view := PackChoiceView.new()
	add_child_autofree(view)
	view.position = Vector2(40, 30)
	view.size = Vector2(1040, 530)
	return view

## Das Fenster IST die Zone - so stellt scene_root es für jede Art.
func _zone_view() -> PackChoiceView:
	var view := _view()
	var zone: Rect2 = _zone()["area"]
	view.position = zone.position
	view.size = zone.size
	view.podium_cell = PODIUM_CELL
	return view

func _dice(view: PackChoiceView, count: int, footprint := DIE_PX) -> PackChoice:
	var choice := _dice_choice(count)
	view.open(choice, footprint, 1, 5, false, 2)
	return choice

# --- Die BUCHTEN ------------------------------------------------------------------

## Die Aufstellung mit der größten Zelle gewinnt: eine flache Fläche stellt alle in eine
## Reihe, eine hohe in mehrere; die Karte steht über dem Chip, wo das mehr trägt.
func test_the_bay_layout_takes_the_largest_cell() -> void:
	var seat := Vector2(120, 80)
	var wide := PackChoiceView.bay_layout(Rect2(0, 0, 2000, 400), seat, 5, 5.0, 0.0)
	assert_eq(wide["grid"], Vector2i(5, 1), "flach: eine Reihe")
	assert_true(bool(wide["vertical"]), "die Karte über dem Chip")
	var tall := PackChoiceView.bay_layout(Rect2(0, 0, 700, 900), seat, 4, 5.0, 0.0)
	assert_eq(tall["grid"], Vector2i(2, 2), "hoch: zwei Reihen")

## Block und Sechser-Paket teilen dieselbe Bucht.
func test_block_and_six_dice_share_one_bay() -> void:
	var dice := _zone_view()
	_dice(dice, 6, Vector2.ONE * DIE_EDGE)
	var block := _zone_view()
	block.open_block(_block_dice(), 1, Vector2.ONE * DIE_EDGE)
	assert_eq(block.bay_rect(0), dice.bay_rect(0))
	assert_almost_eq(block.net_cell(), dice.net_cell(), 0.01)

## Die reine Rechnung: jede Bucht in der Fläche, Sitz und Chip darin, keine zwei überlappen,
## das Netz im Chip; die Zelle hält ihren Deckel.
func test_bays_lie_inside_the_area_without_overlap() -> void:
	var area := Rect2(10, 40, 900, 420)
	var seat := Vector2.ONE * DIE_EDGE * PackChoiceView.SEAT_EDGES
	for count in range(1, 7):
		var lay := PackChoiceView.bay_layout(area, seat, count, 9.0, 80.0)
		var bays: Array = lay["bays"]
		assert_eq(bays.size(), count)
		assert_lte(float(lay["cell"]), 80.0, "der Deckel hält")
		for i in count:
			var bay: Rect2 = bays[i]
			assert_true(area.grow(0.01).encloses(bay), "%d: Bucht %d in der Fläche" % [count, i])
			assert_true(bay.grow(0.01).encloses(lay["seats"][i]), "der Sitz in der Bucht")
			assert_true(bay.grow(0.01).encloses(lay["chips"][i]), "der Chip in der Bucht")
			assert_true((lay["chips"][i] as Rect2).encloses(lay["nets"][i]), "das Netz im Chip")
			assert_false((lay["seats"][i] as Rect2).intersects(lay["chips"][i]), "Sitz neben dem Chip")
			for j in range(i + 1, count):
				assert_false(bay.intersects(bays[j]), "Bucht %d und %d überlappen nicht" % [i, j])

## Am echten Tisch: sechs Würfel tragen Netze ab 48 Display-px, eine bis drei ab 65; der
## Deckel ist 1,3 × die Podest-Zelle.
func test_dice_cells_reach_the_targets_in_the_real_zone() -> void:
	for count in range(1, 7):
		var view := _zone_view()
		_dice(view, count, Vector2.ONE * DIE_EDGE)
		var cell := view.net_cell()
		assert_lte(cell, PODIUM_CELL * PackChoiceView.CELL_CAP_GAIN + 0.01, "%d: der Deckel" % count)
		if count <= 3:
			assert_gte(cell, 65.0, "%d Würfel: Zelle %.1f" % [count, cell])
		else:
			assert_gte(cell, 48.0, "%d Würfel: Zelle %.1f" % [count, cell])

## Der Würfel und die Karte schrumpfen nie: nur die Zelle ändert sich.
func test_seats_never_shrink() -> void:
	for count in [2, 6]:
		var view := _zone_view()
		_dice(view, count, Vector2.ONE * DIE_EDGE)
		for i in count:
			assert_almost_eq(view.slot_rect(i).size.x, DIE_EDGE * PackChoiceView.SEAT_EDGES, 0.01)
	for count in [3, 5]:
		var view := _zone_view()
		view.open(_card_choice_of(count), CARD, 1, 5)
		for i in count:
			assert_almost_eq(view.slot_rect(i).size.x, CARD.x * PackChoiceView.CARD_ROOM, 0.01,
				"die Karte schrumpft nie")
		assert_gt(view.net_cell(), 30.0, "%d Karten tragen ein lesbares Netz" % count)

## Würfel und Block: das Display steht als Spalte rechts, die Taste darunter; Karten: unten
## ein Streifen, links die Auskunft, rechts zwei Tasten.
func test_the_info_display_and_keys_have_their_place() -> void:
	var dice := _zone_view()
	_dice(dice, 6, Vector2.ONE * DIE_EDGE)
	var bounds := Rect2(Vector2.ZERO, dice.size).grow(0.01)
	var info := dice.part_rect("info")
	var key := dice.part_rect("key0")
	assert_true(bounds.encloses(info) and bounds.encloses(key))
	assert_gte(key.position.y, info.end.y, "die Taste unter dem Display")
	assert_gte(info.position.x, dice.lineup_area().end.x, "das Display rechts der Buchten")
	assert_eq(dice.part_rect("key1"), Rect2(), "Würfel mischen nicht neu")
	assert_eq(dice.part_rect("plate_energy"), Rect2(), "und zeigen keine Energie")
	var cards := _zone_view()
	cards.open(_card_choice(), CARD, 1, 5)
	var strip := cards.part_rect("info")
	assert_gte(strip.position.y, cards.lineup_area().end.y, "die Auskunft unter den Buchten")
	assert_gte(cards.part_rect("key0").position.x, strip.end.x, "die Tasten rechts daneben")
	assert_gt(cards.part_rect("key1").position.x, cards.part_rect("key0").end.x)
	assert_true(cards.part_rect("plate_energy").size.x > 0.0)

## Die Teile in Display-Pixeln samt Fenstern: Würfel sieben je Chip (Seele und sechs
## Seiten), Karten sechs.
func test_parts_report_display_pixels_and_chip_windows() -> void:
	var view := _zone_view()
	_dice(view, 4, Vector2.ONE * DIE_EDGE)
	var parts := view.parts_px()
	for name in ["frame", "plate_name", "plate_count", "info", "key0", "bay3", "seat3", "chip3"]:
		assert_true(parts.has(name), name)
	assert_eq((parts["frame"] as Rect2).position, view.position)
	var holes: Array = parts["holes"]
	assert_eq(holes.size(), 4)
	assert_eq((holes[0] as Array).size(), 7)
	for hole: Rect2 in holes[2]:
		assert_true((parts["chip2"] as Rect2).encloses(hole), "das Fenster im Chip")
	var cards := _zone_view()
	cards.open(_card_choice_of(3), CARD, 1, 5)
	assert_eq((cards.parts_px()["holes"][0] as Array).size(), 6)
	assert_eq((cards.parts_px()["ranks"] as Array).size(), 3)

func test_dice_report_their_seats_in_display_pixels() -> void:
	var view := _zone_view()
	_dice(view, 6, Vector2.ONE * DIE_EDGE)
	var centers := view.slot_centers()
	assert_eq(centers.size(), 6)
	for i in 6:
		assert_true(centers[i].is_equal_approx(view.position + view.slot_rect(i).get_center()))
		assert_true((_zone()["area"] as Rect2).has_point(centers[i]), "Platz %d liegt in der Zone" % i)

# --- Die BÜHNE ---------------------------------------------------------------------

func test_the_nets_open_with_the_lineup() -> void:
	var view := _zone_view()
	_dice(view, 4)
	for i in 4:
		assert_false(view.net_shown(i), "beim Fall steht kein Netz")
	view.show_lineup()
	for i in 4:
		assert_true(view.net_shown(i), "in der Aufstellung steht jedes Netz sofort")
	view.skip_to_pick()
	assert_true(view.choosing())

func test_the_launch_shows_no_slots_and_no_counter() -> void:
	var view := _zone_view()
	_dice(view, 5)
	assert_eq(view.stage(), PackChoiceView.STAGE_LAUNCH)
	assert_false(view.slots_shown(), "beim Fall zählt niemand mit")
	assert_false(view.choosing())
	assert_eq(view.body_state()["count"], "", "keine Zahl vor dem Wurf")
	view.show_lineup()
	assert_true(view.slots_shown(), "die Aufstellung zeigt ihre Plätze")

## Der Glückswürfel rollt (scene_root), und erst sein Stillstand nennt die Wahlen.
func test_the_opening_waits_for_the_luck_die_then_picks() -> void:
	var view := _zone_view()
	var choice := _dice_choice(4)
	choice.picks = 2
	view.open(choice, DIE_PX, 1, 5, false, 2)
	var events: Array = []
	view.opening_finished.connect(func() -> void: events.append("done"))
	view.show_lineup()
	view.await_roll()
	assert_eq(view.stage(), PackChoiceView.STAGE_ROLL, "es geht direkt zum Wurf")
	assert_true(view.awaiting_roll())
	assert_false(view.choosing(), "vor dem Stillstand keine Wahl")
	view.die_landed()
	assert_eq(events, ["done"])
	assert_eq(view.stage(), PackChoiceView.STAGE_PICK)
	assert_eq(view.body_state()["count"], "WÄHLE 2 VON 4", "das Schild nennt die Wahlen")
	assert_true(view.choosing())
	view.die_landed()
	assert_eq(events, ["done"], "idempotent")

func test_cards_wait_for_the_luck_die_and_a_click_asks_to_skip() -> void:
	var view := _zone_view()
	view.open(_card_choice(), CARD, 1, 5)
	assert_false(view.net_shown(0), "die Netze gehen erst mit dem Wurf auf")
	var asked: Array = []
	view.roll_skip_requested.connect(func() -> void: asked.append(true))
	view.await_roll()
	assert_true(view.awaiting_roll())
	assert_true(view.net_shown(0))
	view.skip_count()
	assert_eq(asked.size(), 1, "der Klick bittet scene_root, den Würfel liegen zu lassen")
	view.die_landed()
	assert_true(view.choosing())
	assert_eq(view.body_state()["count"], view.counter_text().to_upper())

func test_free_hand_names_itself_in_the_counter() -> void:
	var view := _zone_view()
	var choice := _card_choice()
	choice.free_bonus = 1
	choice.picks = 2
	view.open(choice, CARD, 1, 5, true)
	assert_string_contains(view.counter_text(), "Freie Hand +1")

func test_a_net_cell_names_its_face() -> void:
	var view := _zone_view()
	_dice(view, 3)
	var net := view.net_rect(0)
	var cell := view.net_cell()
	var inside := net.position + Vector2(cell * 1.5 * (1.0 + DieNetView.GAP_FACTOR),
		cell * 1.5 * (1.0 + DieNetView.GAP_FACTOR))
	assert_eq(view.net_face_at(0, inside), PackChoiceView.NO_FACE, "verdeckt sagt es nichts")
	view.reveal_net(0)
	assert_gte(view.net_face_at(0, inside), 0, "gelandet nennt die Zelle ihre Seite")
	assert_eq(view.net_face_at(0, net.end + Vector2(5, 5)), PackChoiceView.NO_FACE)

## Der Zeiger über einer Karten-Option nennt die Magazin-Spalte ihrer Sorte.
func test_a_card_option_names_its_shelf_column() -> void:
	var choice := _card_choice()
	var view := _view()
	view.open(choice, CARD, 1, 5)
	for i in choice.option_count():
		assert_eq(view.option_shelf_column(i), Pack.shelf_rank(choice.options[i] as Pack))
	assert_eq(view.option_shelf_column(-1), -1)
	var dice := _zone_view()
	_dice(dice, 3)
	assert_eq(dice.option_shelf_column(0), -1)

## Neu mischen ist eine Taste der Karten, Würfel haben keine.
func test_the_reshuffle_key_belongs_to_cards() -> void:
	var view := _zone_view()
	view.open(_card_choice(), CARD, 2, 7, true)
	var keys := view.key_states()
	assert_eq(keys.size(), 2)
	assert_string_contains(String(keys[1]["text"]), "NEU MISCHEN")
	assert_true(bool(keys[1]["enabled"]))
	assert_eq(view.body_state()["energy"], "ENERGIE 7")
	var dice := _zone_view()
	dice.open(_dice_choice(3), DIE_PX, -1, 7, true, 2)
	assert_eq(dice.key_states().size(), 1)
	assert_eq(dice.body_state()["energy"], "")

# --- Die AUSKUNFT ------------------------------------------------------------------

## Ein Vorrats-Würfel hat kein Netz: er spricht im Display über die Würfel-Auskunft; eine
## überfahrene Option geht vor, ihre Zelle zeigt die Seiten-Auskunft.
func test_the_display_speaks_for_pool_dice_and_options() -> void:
	var view := _zone_view()
	var choice := _dice(view, 3, Vector2.ONE * DIE_EDGE)
	view.skip_to_pick()
	var pool_die := _dice_choice(1).options[0] as DieDefinition
	view.set_pool_die(pool_die)
	assert_same(view.info_die(), pool_die)
	assert_true(view.info_view() is DieCardView, "die Würfel-Auskunft")
	view._on_slot_hover(1, true)
	assert_same(view.info_die(), choice.options[1], "die überfahrene Option geht vor")
	var net := view.net_rect(1)
	var face_px := net.position + DieNetView.cell_position(1, view.net_cell()) \
		+ Vector2.ONE * view.net_cell() * 0.5
	view._hover_face = view.net_face_at(1, face_px)
	view._refresh_info()
	assert_eq(view.info_face(), 1)
	assert_false(view.info_view() is DieCardView, "die Seiten-Auskunft")
	assert_true(view.info_view() is FaceCardView)
	view._on_slot_hover(1, false)
	view.set_pool_die(null)
	assert_eq(String(view.info_view().name), "Tafel", "ohne Würfel die Ruhe-Tafel")
	assert_string_contains(view.info_text(), "Zieh eine Option auf einen Vorrats-Würfel")
	assert_string_contains(view.info_text(), choice.display_name)

## Karten sprechen in Worten: die überfahrene Option, ihre Zelle - kein Text je Seite sonst.
func test_cards_speak_their_name_and_cell() -> void:
	var view := _zone_view()
	var choice := _card_choice_of(3)
	choice.picks = 2
	view.open(choice, CARD, 1, 5, true)
	assert_string_contains(view.info_text(), "Ungewähltes verfällt.")
	assert_string_contains(view.info_text(), "Noch 2 Wahlen")
	assert_string_contains(view.info_text(), choice.display_name)
	view._on_slot_hover(0, true)
	var pack := choice.options[0] as Pack
	assert_string_contains(view.info_text(), String(WorkshopInfoView.pack_info(pack)["title"]))
	var face := 0
	while face < 5 and StampNet.cell_hint(StampNet.cell_at(pack.stamp_net, face)).is_empty():
		face += 1
	view._hover_face = face
	view._refresh_info()
	assert_string_contains(view.info_text(), "Seite %d" % (face + 1))

# --- Die BLOCK-ANSICHT --------------------------------------------------------------

func _block_dice() -> Array:
	var choice := _dice_choice(6)
	var dice: Array = choice.options.duplicate()
	dice[4] = null
	return dice

## Ein Block: sechs Buchten, Schild „BLOCK n“, ein Labor-Sitz leer und als solcher gemeldet,
## im Display die Zusammenfassung, rechts daneben statt der Tasten die Würfel-Karte.
func test_the_block_view_lays_out_six_bays() -> void:
	var view := _zone_view()
	var labor := [false, false, false, false, true, false]
	view.open_block(_block_dice(), 2, Vector2.ONE * DIE_EDGE, labor)
	assert_true(view.block_mode())
	assert_eq(view.mode(), PackChoiceView.MODE_BLOCK)
	assert_eq(view.slot_centers().size(), 6)
	var state := view.body_state()
	assert_eq(state["name"], "BLOCK 2")
	assert_eq(state["count"], "5 WÜRFEL")
	assert_eq(state["bays"][4]["state"], "labor")
	assert_eq(state["bays"][0]["state"], "idle")
	assert_true(view.info_view() is BlockSummaryView, "die Zusammenfassung")
	assert_true(view.key_states().is_empty(), "keine Taste")
	assert_eq(view.part_rect("key0"), Rect2())
	var card := view.part_rect("card")
	assert_gt(card.size.x, 0.0, "die Würfel-Karte hat ihr Display")
	assert_false(card.intersects(view.part_rect("info")))
	assert_eq(view.option_at_px(view.position + view.bay_rect(0).get_center()), -1,
		"im Block wird nichts gewählt")

## Unter dem Zeiger spricht ein Würfel des Blocks in der Karte rechts; die Zusammenfassung
## bleibt stehen.
func test_a_block_die_speaks_under_the_pointer() -> void:
	var view := _zone_view()
	var dice := _block_dice()
	view.open_block(dice, 1, Vector2.ONE * DIE_EDGE)
	view._on_slot_hover(2, true)
	assert_same(view.info_die(), dice[2])
	assert_true(view.card_view() is DieCardView)
	assert_true(view.info_view() is BlockSummaryView)
	view._on_slot_hover(2, false)
	assert_false(view.card_view() is DieCardView, "ohne Zeiger ein Hinweis")
	assert_true(view.info_view() is BlockSummaryView)

## Ein Klick wählt einen Würfel des Blocks (Gold), derselbe wählt ab; ein Vorrats-Würfel ist
## der Kandidat: die Zusammenfassung zeigt den Block nach dem Tausch, die Karte spricht von ihm.
func test_a_picked_die_compares_with_a_pool_die() -> void:
	var view := _zone_view()
	var dice := _block_dice()
	view.open_block(dice, 1, Vector2.ONE * DIE_EDGE)
	view._on_slot_pressed(1)
	assert_eq(view.block_pick(), 1)
	assert_eq(view.body_state()["bays"][1]["state"], "picked")
	assert_true(view.card_view() is DieCardView, "die Karte zeigt den gewählten")
	view._on_slot_pressed(4)
	assert_eq(view.block_pick(), 1, "ein leerer Sitz ist keine Wahl")
	var pool := GameRun.new_run().owned_pool[0]
	view.set_pool_die(pool)
	var summary := view.info_view() as BlockSummaryView
	assert_same(summary.candidate(), pool)
	assert_same(summary.picked(), dice[1])
	assert_same(summary.shown_dice()[1], pool, "der Kandidat ersetzt den gewählten")
	assert_same(view.info_die(), pool)
	assert_not_null(view.candidate_net(), "das Netz des Kandidaten liegt über der Bucht")
	assert_false(view.get_node("Netz1").visible)
	view._on_slot_hover(3, true)
	assert_same(summary.picked(), dice[1], "die Wahl bleibt golden")
	assert_eq(summary.hovered_row(), 3, "der überfahrene Würfel des Blocks hat seine Zeile")
	assert_null(summary.candidate())
	assert_null(view.candidate_net())
	assert_true(view.get_node("Netz1").visible)
	view._on_slot_hover(3, false)
	assert_same(summary.picked(), dice[1])
	view._on_slot_pressed(1)
	assert_null(view.swap_candidate(), "ohne Wahl ersetzt der Kandidat nichts")
	assert_null(view.candidate_net())
	assert_eq(summary.shown_dice().size(), dice.size())
	view._on_slot_pressed(1)
	view.replace_block_die(1, pool)
	assert_same(view.block_dice()[1], pool)
	assert_eq(view.block_pick(), 1, "die Wahl bleibt beim Tausch")
	view._on_slot_pressed(1)
	assert_eq(view.block_pick(), -1)

## Eine überfahrene Ziffer rahmt in allen Netzen die passenden Seiten hell und dimmt die
## übrigen.
func test_a_hovered_digit_marks_the_faces() -> void:
	var view := _zone_view()
	var dice := _block_dice()
	view.open_block(dice, 1, Vector2.ONE * DIE_EDGE)
	var def := dice[0] as DieDefinition
	var digit := absi(def.faces[0]) % 10
	view.set_hover_digit(digit)
	var marks := view.digit_marks(0)
	assert_eq(marks.x, BlockCardView._count(def, digit), "die Treffer gerahmt")
	assert_eq(marks.x + marks.y, 6, "jede Seite markiert")
	assert_eq(view.digit_marks(4), Vector2i.ZERO, "der leere Sitz bleibt leer")
	assert_eq((view.info_view() as BlockSummaryView).hovered_digit(), digit)
	view.set_hover_digit(-1)
	await wait_frames(1)
	assert_eq(view.digit_marks(0), Vector2i.ZERO)

func test_close_leaves_no_block() -> void:
	var view := _zone_view()
	view.open_block(_block_dice(), 1, Vector2.ONE * DIE_EDGE)
	view.close()
	assert_eq(view.mode(), PackChoiceView.MODE_NONE)
	assert_true(view.block_dice().is_empty())

# --- Die ZONE -----------------------------------------------------------------------

## Kragen des Podests plus Schachtwand der Zone (0,4 Welt) und Fuge, Wurfplatz und Luft
## rechts davon - gemessen am echten Tisch (1280 × 720).
const ZONE_CLEAR := 15.0
const ZONE_TAIL := 132.1
const RIGHT_EDGE := 5094.0

## Die ZONE an der echten Kette (1280 × 720, Layout E): ab einer Fuge rechts vom Pool.
func _zone() -> Dictionary:
	var lay := WorkshopView.drum_layout(POOL, CARD, 55.46, 5.042)
	var rows := Rect2(POOL.position, Vector2(POOL.size.x, float(lay["zone_bottom"]) - POOL.position.y))
	return {"lay": lay, "area": PackChoiceView.zone_rect(rows, 5.042 * WorkshopView.DRUM_SHELF_GAP,
		ZONE_CLEAR, DIE_EDGE, ZONE_TAIL, RIGHT_EDGE)}

## Die reine Regel: die Zone beginnt bei left_x, oben bündig mit der Pool-Reihe und so hoch
## wie sie, und endet bei end_x.
func test_the_zone_rule_starts_at_left_x() -> void:
	var area := PackChoiceView.area_beside(POOL, 3835.0, 4822.0)
	assert_almost_eq(area.position.x, 3835.0, 0.01, "links ab left_x")
	assert_almost_eq(area.position.y, POOL.position.y, 0.01, "oben bündig mit dem Pool")
	assert_almost_eq(area.size.y, POOL.size.y, 0.01, "so hoch wie er")
	assert_almost_eq(area.end.x, 4822.0, 0.01, "rechts bis end_x")
	assert_eq(PackChoiceView.area_beside(Rect2(), 3835.0, 4822.0), Rect2(), "ohne Pool keine Zone")
	assert_eq(PackChoiceView.area_beside(POOL, 3835.0, 3835.0), Rect2(), "ohne Breite keine Zone")

## Die Zone beginnt eine Fuge rechts vom Pool, deckt Vorschau, Info-Schirm, Prägen und
## Podest und endet samt Wurfplatz vor dem Rand der Anzeige; UPGRADES und Umschalter liegen
## darunter.
func test_the_zone_starts_beside_the_pool_and_ends_before_the_edge() -> void:
	var zone := _zone()
	var lay: Dictionary = zone["lay"]
	var area: Rect2 = zone["area"]
	assert_almost_eq(area.position.x, POOL.end.x + 5.042 * WorkshopView.DRUM_SHELF_GAP
		+ ZONE_CLEAR, 0.01, "eine Fuge rechts vom Pool")
	# Links bleibt nur die Schachtwand (clear) - der Info-Schirm ist dann ohnehin fort.
	var reach := area.grow_individual(ZONE_CLEAR, 0.0, 0.0, 0.0)
	for key in ["preview", "info", "podium", "podium_stage", "podium_net", "stamp"]:
		# Nach unten endet die Zone über dem "+"-Feld (zone_bottom, am Tisch die Pool-Unterkante).
		var part: Rect2 = lay[key]
		part.size.y = minf(part.size.y, area.end.y - part.position.y)
		assert_true(reach.encloses(part), "die Zone deckt %s: %s in %s" % [key, part, reach])
	# Runde 2: UPGRADES fährt im Schacht unter der Zone, der Umschalter in Zone oder Schacht.
	var lift: Rect2 = lay["lift"]
	assert_false(area.intersects(lay["upgrades"]), "UPGRADES liegt unter der Zone")
	assert_true(lift.intersects(lay["upgrades"]), "im Schacht")
	var sign: Rect2 = (lay["signs"] as Array)[0]
	assert_true(area.intersects(sign) or lift.intersects(sign), "der Umschalter fährt mit")
	assert_false(area.intersects(POOL), "nicht über dem Pool")
	assert_false(area.intersects(lay["bounds"]), "nicht über Band, Walze und Magazin")
	assert_lte(area.end.x + ZONE_TAIL, RIGHT_EDGE + 0.01, "samt Wurfplatz vor dem Rand")

# --- ZUORDNEN: beim Würfel-Paket ist Wählen Einsetzen -------------------------------

func _picking(count: int, picks: int) -> PackChoiceView:
	var view := _zone_view()
	var choice := _dice_choice(count)
	choice.picks = picks
	view.open(choice, DIE_PX, 1, 5, false, 2)
	view.show_lineup()
	view.skip_to_pick()
	return view

func test_a_dice_pack_assigns_instead_of_picking() -> void:
	var view := _picking(5, 2)
	assert_true(view.assigning(), "Würfel-Pakete ordnen zu")
	assert_eq(view.body_state()["count"], "WÄHLE 2 VON 5", "das Schild nennt die Wahlen")
	assert_eq(view.key_states()[0]["text"], "NICHTS NEHMEN")
	assert_true(view.assign(1, 3, "Platz 4"))
	assert_eq(view.assignments(), {1: 3})
	assert_eq(view.assignment_of(1), 3)
	assert_eq(view.assignment_label(1), "Platz 4")
	assert_eq(view.key_states()[0]["text"], "EINSETZEN (1)")
	assert_eq(view.bay_state(1), "assigned")
	assert_string_contains(view.info_text(), "1 von 2 eingesetzt")

## VERGLEICH: mit gewählter Option spricht ein überfahrener Vorrats-Würfel im Display für
## BEIDE - links die Würfel-Karte, rechts die Matrix seines Blocks mit dem Tausch zur Probe.
func test_an_armed_option_compares_with_the_hovered_pool_die() -> void:
	var view := _picking(4, 2)
	view.info_px = Rect2(view.global_position + Vector2(0, view.size.y + 10), Vector2(900, 260))
	view.keys_px = Rect2(view.global_position + Vector2(920, view.size.y + 10), Vector2(120, 260))
	var block: Array = []
	for i in GameRun.BLOCK_SIZE:
		block.append(_dice_choice(1).options[0])
	var pool := block[2] as DieDefinition
	view.set_pool_die(pool, 8, block)
	assert_eq(view.compare_option(), -1, "ohne Wahl kein Vergleich")
	assert_true(view.info_view() is DieCardView)
	view.arm(1)
	assert_eq(view.compare_option(), 1)
	assert_eq(view.compare_seat(), 2, "Pool-Index 8 ist Sitz 2 im Block")
	assert_eq(String(view.info_view().name), "Vergleich")
	var card := view.info_view().get_node("Wuerfel") as DieCardView
	assert_true(card.comparing())
	var summary := view.info_view().get_node("Block") as BlockSummaryView
	assert_true(summary.comparing(), "der neue ersetzt den alten zur Probe")
	assert_same(summary.candidate(), view.choice.options[1])
	assert_same(summary.picked(), pool)
	view.arm(1)
	assert_true(view.info_view() is DieCardView, "abgewählt spricht er allein")
	view.held_option = 3
	assert_eq(view.compare_option(), 3, "die gezogene Option vergleicht auch")
	view.held_option = -1
	assert_true(view.assign(0, 8, "Platz 9"))
	assert_eq(view.compare_option(), 0, "die schon gesetzte Option vergleicht")

func test_cards_do_not_assign() -> void:
	var view := _zone_view()
	view.open(_card_choice(), CARD, 1, 5)
	assert_false(view.assigning())
	assert_false(view.assign(0, 0, "Platz 1"))

func test_assignments_stay_within_the_picks_one_per_seat() -> void:
	var view := _picking(5, 2)
	assert_true(view.assign(0, 1, "Platz 2"))
	assert_true(view.assign(1, 2, "Platz 3"))
	assert_false(view.assign(2, 4, "Platz 5"), "mehr als K gibt es nicht")
	assert_eq(view.assigned_count(), 2)
	# Ein belegter Platz schickt seine Option zurück in die Aufstellung.
	assert_true(view.assign(2, 1, "Platz 2"))
	assert_eq(view.assignments(), {1: 2, 2: 1})
	assert_eq(view.option_on_seat(1), 2)
	assert_eq(view.assignment_of(0), -1)
	# Eine schon eingesetzte Option wechselt den Platz, ohne zu zählen.
	assert_true(view.assign(1, 4, "Platz 5"))
	assert_eq(view.assignments(), {1: 4, 2: 1})
	view.unassign(2)
	assert_eq(view.assignments(), {1: 4})

func test_a_tap_arms_and_an_assignment_disarms() -> void:
	var view := _picking(4, 2)
	view.arm(2)
	assert_eq(view.armed_index(), 2, "getippt wählt aus")
	view.arm(2)
	assert_eq(view.armed_index(), -1, "derselbe Tipp wählt ab")
	view.arm(3)
	assert_true(view.assign(3, 0, "Platz 1"))
	assert_eq(view.armed_index(), -1, "eingesetzt ist nicht mehr ausgewählt")

func test_confirm_reports_the_assigned_options() -> void:
	var view := _picking(5, 3)
	var got: Array = []
	view.confirmed.connect(func(indices: Array) -> void: got.append(indices))
	view.assign(3, 0, "Platz 1")
	view.assign(1, 2, "Platz 3")
	view._on_take_pressed()
	assert_eq(got.size(), 1)
	assert_eq(got[0], [1, 3], "gemeldet wird der Entwurf, sortiert")

func test_the_draft_books_through_game_run() -> void:
	var run := GameRun.new_run()
	run.money = 999
	var choice := run.purchase_dice_pack(DicePack.make(DicePack.SORT_NORMAL, 6), 1)
	var view := _zone_view()
	view.open(choice, DIE_PX, 1, 5, false, 2)
	view.skip_to_pick()
	var target := run.owned_pool[2]
	var option := choice.options[0] as DieDefinition
	assert_true(view.assign(0, 2, "Platz 3"))
	var booked := run.confirm_dice_choice(choice, view.assignments())
	assert_eq(booked.size(), 1)
	assert_same(run.owned_pool[2], target, "become schreibt in dieselbe Instanz")
	assert_eq(run.owned_pool[2].faces, option.faces)
	assert_false(run.pending_pack_choices.has(choice))
	assert_true(run.pending_dice.is_empty(), "Paket-Würfel gehen nicht durch das Ausgabefach")

func test_a_reopen_drops_the_draft() -> void:
	var view := _picking(4, 2)
	view.assign(0, 1, "Platz 2")
	view.arm(2)
	view.open(view.choice, DIE_PX, 1, 5, false, 2)
	assert_true(view.assignments().is_empty(), "ein Neuaufbau verwirft den Entwurf")
	assert_eq(view.armed_index(), -1)

func test_an_option_is_found_under_its_bay() -> void:
	var view := _picking(5, 2)
	await wait_process_frames(1)
	for i in 5:
		assert_eq(view.option_at_px(view.global_position + view.bay_rect(i).get_center()), i)
	assert_eq(view.option_at_px(view.global_position + Vector2(1, view.size.y - 1)), -1,
		"im Rahmen liegt keine Option")
