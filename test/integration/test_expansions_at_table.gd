extends GutTest
## Expansions am Tisch: Wahl nach dem Boss, Platzwahl der Firmware, Ansage, Undo/Rollback,
## Schritte der Zählung bis zur Summe, Schulden und gedecktes Glas.

var run: GameRun

func before_each() -> void:
	run = GameRun.new_run()
	run.money = 0

func _s(list: Array) -> Array[int]:
	var out: Array[int] = []
	out.assign(list)
	return out

func _win_boss() -> void:
	run.in_boss_round = true
	run.boss_paid = false
	run.grant_boss_reward()

func _choice_view(count: int, firmware := false) -> ExpansionChoiceView:
	var view := ExpansionChoiceView.new()
	add_child_autofree(view)
	view.size = Vector2(1500, 800)
	var entries: Array = []
	for i in count:
		entries.append({"title": "Name %d" % i, "text": Expansion.RULES[Expansion.IDS[i]]})
	view.open(entries, 280.0, firmware, 1)
	return view

# --- Wahl nach dem Boss ---

func test_choice_layout_keeps_bodies_and_texts_inside_their_columns() -> void:
	var lay := ExpansionChoiceView.layout(Vector2(1500, 800), 3, 280.0)
	assert_eq((lay["columns"] as Array).size(), 3)
	for i in 3:
		var col: Rect2 = lay["columns"][i]
		assert_true(col.encloses(lay["bodies"][i]), "der Körper steht in seiner Spalte")
		assert_true(col.encloses(lay["texts"][i]), "der Text steht in seiner Spalte")
		assert_lt((lay["names"][i] as Rect2).end.y, (lay["bodies"][i] as Rect2).position.y, "Name über dem Körper")
		assert_gt((lay["texts"][i] as Rect2).size.y, 0.0, "unter dem Körper bleibt Platz für die Regel")
	for col: Rect2 in lay["columns"]:
		assert_false(col.intersects(lay["button"]), "EINSTECKEN liegt über keiner Spalte")
	assert_false((lay["kicker"] as Rect2).intersects(lay["button"]))
	assert_eq(lay, ExpansionChoiceView.layout(Vector2(1500, 800), 3, 280.0), "die Lage ist rein")

## Zwei Expansions zur Wahl: Name oben, links die Maschine, rechts die Regel über die volle Höhe.
func test_expansion_cards_put_the_rule_beside_the_machine() -> void:
	var lay := ExpansionChoiceView.layout(Vector2(1010, 460), ExpansionRig.OFFER_COUNT, 110.0, true)
	assert_eq((lay["columns"] as Array).size(), 2)
	for i in 2:
		var col: Rect2 = lay["columns"][i]
		var body: Rect2 = lay["bodies"][i]
		var text: Rect2 = lay["texts"][i]
		assert_true(col.encloses(body) and col.encloses(text), "Karte %d hält Körper und Regel" % i)
		assert_lt(body.end.x, text.position.x, "die Regel steht neben der Maschine")
		assert_lt((lay["names"][i] as Rect2).end.y, body.position.y, "der Name darüber")
		assert_gt(text.size.x * text.size.y, col.size.x * col.size.y * 0.45, "die Regel nimmt den größten Teil der Karte")

## Gemessen 1280 × 720 an der Grubenkamera (tools/godot_grube_wahl_probe.gd): die Karte mit liegenden Würfeln oben,
## Höhe des Sockels und Bildschirm-px je Display-px.
const PIT_CHOICE := Vector2(1028.0, 389.0)
const CORE_PX := 112.5
const SCREEN_PER_DISPLAY := 0.6

## Jede Regel liest mit mindestens 14 Bildschirm-px; die Karte nennt nur Name und Regel.
func test_every_rule_reads_large_without_slot_line() -> void:
	var ids: Array = Expansion.IDS
	for k in range(0, ids.size(), 2):
		var view := ExpansionChoiceView.new()
		add_child_autofree(view)
		view.size = PIT_CHOICE
		var entries: Array = []
		for id in [ids[k], ids[(k + 1) % ids.size()]]:
			entries.append({"title": Expansion.name_of(id), "text": Expansion.RULES[id]})
		view.open(entries, CORE_PX, false, 1)
		for i in 2:
			var card := view.get_node("Card%d" % i)
			assert_null(card.find_child("Sub", true, false), "keine Steckplatz-Zeile")
			assert_gte(view.text_px(i) * SCREEN_PER_DISPLAY, 14.0, "Regel von %s lesbar" % entries[i]["title"])
			var t := card.find_child("Text", true, false) as Label
			var area: Rect2 = view.current_layout()["texts"][i]
			var h := ShopController.wrapped_height(t.get_theme_font("font"), t.text, area.size.x, view.text_px(i), 0)
			assert_lte(h, area.size.y + 1.0, "Regel von %s paßt" % entries[i]["title"])

## Auf der Karte steht nur der Sockel: die Betten der Patches fehlen, im Feld bleiben sie.
func test_the_choice_body_shows_the_core_only() -> void:
	var body := ExpansionBody.new()
	add_child_autofree(body)
	body.core_only = true
	body.seat({"id": Expansion.ROLLBACK}, true)
	var mesh := body.find_children("*", "MeshInstance3D", true, false).filter(
		func(m: Node) -> bool: return (m as MeshInstance3D).material_override is ShaderMaterial \
			and ((m as MeshInstance3D).material_override as ShaderMaterial).get_shader_parameter("core_only") == true)
	assert_false(mesh.is_empty(), "das Modell trägt den Schalter")
	var core := ExpansionBody.core_bounds()
	assert_almost_eq(core.size.x, ExpansionBody.CORE * 2.0, 0.001)
	assert_lt(core.size.y, ExpansionFieldBody.wabe_bounds().size.y, "schmaler als die Wabe")
	var field := ExpansionBody.new()
	add_child_autofree(field)
	assert_false(field.core_only, "im Feld trägt sie ihre Plätze")

func test_bosses_offer_two_expansions() -> void:
	assert_eq(ExpansionRig.OFFER_COUNT, 2)
	_win_boss()
	assert_eq(run.expansion_offers.size(), 2)

func test_the_kicker_names_what_the_boss_gives() -> void:
	var view := _choice_view(3)
	assert_eq(view.kicker_text(), "BOSS 1 BESIEGT · WÄHLE EINE EXPANSION")
	view.open(view.entries, 280.0, true, 3)
	assert_eq(view.kicker_text(), "BOSS 3 BESIEGT · WÄHLE EINEN PATCH")
	view.open(view.entries, 280.0, true, 4)
	assert_eq(view.kicker_text(), "BOSS 4 BESIEGT · WÄHLE EINE FIRMWARE")

func test_choice_picks_then_confirms_once_selected() -> void:
	var view := _choice_view(3)
	var confirmed: Array = []
	view.confirmed.connect(func(i: int) -> void: confirmed.append(i))
	view.confirm()
	assert_eq(confirmed, [], "ohne Wahl steckt nichts ein")
	assert_false(view.confirm_enabled())
	var center := view.body_center_px(1)
	assert_eq(view.column_at(center), 1, "die Mitte der Wabe gehört ihrer Spalte")
	view.pick(view.column_at(center))
	assert_true(view.confirm_enabled())
	view.confirm()
	assert_eq(confirmed, [1])
	assert_eq(view.text_of(1), Expansion.RULES[Expansion.IDS[1]], "die Regel steht unter der Wabe")

func test_choice_books_first_and_the_field_shows_the_machine() -> void:
	_win_boss()
	assert_false(run.expansion_offers.is_empty())
	var pick := run.expansion_offers[0]
	var before := run.expansion_field_state()
	assert_eq(String(before[0]["id"]), "", "vor dem Einstecken liegt der Deckel")
	assert_true(run.take_expansion(pick))
	assert_eq(String(run.expansion_field_state()[0]["id"]), pick)
	var field := ExpansionFieldBody.new()
	add_child_autofree(field)
	field.seat(before, true)
	field.open_lid(0)
	assert_false(field.places[0].is_open(), "der Deckel fährt auf, der Zustand bleibt bis zur Landung")
	field.seat(run.expansion_field_state(), true)
	assert_eq(field.pose()[0]["id"], pick, "gelandet steht die Maschine")

# --- Firmware: der Patch, der weicht ---

func test_firmware_on_a_full_expansion_needs_the_slot_that_yields() -> void:
	run.rig.add(Expansion.ROLLBACK)
	for i in Expansion.SLOTS:
		run.rig.install(Patch.make(Patch.CRASHDUMP))
	run.firmware_offers.assign([Patch.make(Patch.UNDO)])
	var patch := run.firmware_offers[0]
	assert_ne(run.patch_refusal(patch, -1), "", "voll: ohne Platz kein Einstecken")
	assert_false(run.take_firmware(0, -1))
	assert_true(run.take_firmware(0, 2))
	assert_eq(run.rig.get_expansion(Expansion.ROLLBACK).slots[2].id, Patch.UNDO)
	assert_eq(RigTable.patch_slot(run.rig, Expansion.ROLLBACK, Patch.UNDO), 2)

func test_firmware_choice_warns_about_abolished_patches() -> void:
	for fw in Patch.firmware_for(Expansion.SHADER) + Patch.firmware_for(Expansion.PROGNOSE):
		var gone := Patch.abolished_by(fw)
		if gone.is_empty():
			continue
		var r := ExpansionRig.new()
		r.add(Patch.make(fw).expansion)
		r.install(Patch.make(gone[0]))
		assert_eq(r.firmware_conflicts(fw), [gone[0]] as Array[String])
		return
	pass_test("keine Firmware schafft hier etwas ab")

# --- Ansage ---

func test_call_draft_replaces_one_and_toggles_three() -> void:
	assert_eq(RigTable.toggle_call([], DiceScoring.TWO_KIND, 1), [DiceScoring.TWO_KIND] as Array[String])
	assert_eq(RigTable.toggle_call([DiceScoring.TWO_KIND], DiceScoring.FULL_HOUSE, 1), [DiceScoring.FULL_HOUSE] as Array[String])
	var three := RigTable.toggle_call([DiceScoring.TWO_KIND, DiceScoring.TWO_PAIR], DiceScoring.FULL_HOUSE, 3)
	assert_eq(three.size(), 3)
	assert_eq(RigTable.toggle_call(three, DiceScoring.TWO_PAIR, 3).size(), 2, "ein zweiter Klick nimmt sie zurück")
	var four := RigTable.toggle_call(three, DiceScoring.SIX_KIND, 3)
	assert_eq(four.size(), 3, "eine vierte verdrängt die älteste")
	assert_false(four.has(DiceScoring.TWO_KIND))

func test_call_blocks_until_announced_and_marks_the_chip() -> void:
	run.rig.add(Expansion.PROGNOSE)
	run.apply_round_start_charms()
	assert_true(run.call_pending(), "ohne Ansage fällt der erste Wurf nicht")
	var draft := RigTable.toggle_call([], DiceScoring.FULL_HOUSE, run.call_needed())
	assert_true(run.announce(draft))
	assert_false(run.call_pending())
	var marks := RigTable.call_marks(run, draft)
	assert_eq(String(marks[DiceScoring.FULL_HOUSE]["text"]), "ANSAGE ×3")
	assert_ne(marks[DiceScoring.FULL_HOUSE]["color"], CasinoStyle.GOLD, "eigene Marke, nicht die Auswahl")
	assert_true(run.announce([DiceScoring.TWO_KIND]), "änderbar bis zum ersten Wurf")
	run.rig_round_thrown = true
	assert_false(run.announce([DiceScoring.FULL_HOUSE]), "nach dem ersten Wurf steht sie")
	assert_true(RigTable.call_marks(run, []).has(DiceScoring.TWO_KIND), "danach zeigt die Marke die Ansage")

func test_autopilot_and_monochrome_mark_by_themselves() -> void:
	run.rig.add(Expansion.PROGNOSE)
	run.rig.install(Patch.make(Patch.AUTOPILOT))
	run.apply_round_start_charms()
	run.rig_block = 0
	assert_eq(run.call_needed(), 0, "der Autopilot sagt selbst an")
	var marks := RigTable.call_marks(run, [])
	assert_true(marks.has(run.autopilot_call()))
	run.rig.add(Expansion.SHADER)
	run.rig.install(Patch.make(Patch.MONOCHROME))
	assert_true(run.monochrome_pending())
	assert_true(run.choose_monochrome(DiceScoring.FIVE_KIND))
	assert_false(run.choose_monochrome(DiceScoring.TWO_KIND), "Monochrom wählt einmal")
	assert_string_contains(String(RigTable.call_marks(run, [])[DiceScoring.FIVE_KIND]["text"]), "MONOCHROM")

# --- Undo und Rollback ---

func test_manual_undo_restores_the_hot_swap_credit_and_spends_the_undo() -> void:
	run.rig.add(Expansion.HOT_SWAP)
	run.rig.add(Expansion.ROLLBACK)
	run.rig.install(Patch.make(Patch.UNDO))
	var defs: Array = []
	for i in 6:
		defs.append(DieDefinition.fixed(i + 1, "t"))
	run.begin_hand()
	run.note_throw({"defs": defs, "faces": [0, 0, 0, 0, 0, 0], "thrown": _s([0, 1, 2, 3, 4, 5]), "kept": _s([]),
		"first_throw": true})
	assert_false(run.undo_available(), "nach dem ersten Wurf gibt es nichts zurückzunehmen")
	var fires := run.note_throw({"defs": defs, "faces_before": [0, 0, 0, 0, 0, 0], "faces": [1, 1, 0, 0, 0, 0],
		"thrown": _s([0, 1]), "kept": _s([2, 3, 4, 5])})
	assert_eq((fires["fires"] as Array).size(), 2, "Hot-Swap feuert je neu geworfenem Würfel")
	assert_gt(float(run.rig.carry["base"]), 0.0)
	assert_true(run.undo_available())
	var undone := run.undo_reroll()
	assert_eq(String(undone["kind"]), "undo")
	assert_eq(float(run.rig.carry["base"]), 0.0, "das Guthaben steht wie vor dem Neuwurf")
	assert_false(run.undo_available(), "einmal je Hand")

func test_rollback_books_diff_and_crashdump_for_the_ceremony() -> void:
	run.rig.add(Expansion.ROLLBACK)
	run.rig.install(Patch.make(Patch.CRASHDUMP))
	run.rig.install(Patch.make(Patch.DIFF))
	run.pot.crystals[Pot.WARE_MONEY] = 10
	run.pot.keeps = 2
	run.begin_hand()
	run.note_throw({"defs": [], "thrown": _s([]), "kept": _s([]), "first_throw": true})
	run.note_throw({"defs": [], "thrown": _s([0]), "kept": _s([])})
	var booking := run.resolve_failed_reroll(false, {"thrown_eyes": 8})
	assert_eq(String(booking["kind"]), "rollback")
	assert_gt(float(booking["mult"]), 0.0, "Crashdump")
	assert_gt(float(booking["base"]), 0.0, "Diff")
	assert_eq(int(booking["pot_lost"][Pot.WARE_MONEY]), 5, "die Kristalle halbieren sich")
	assert_almost_eq(float(booking["factor"]), float(booking["factor_before"]), 0.001, "der Faktor bleibt")
	var floor := PotFloorBody.new()
	add_child_autofree(floor)
	floor.setup(Vector2(7.6, 14.28))
	floor.seat({"crystals": {Pot.WARE_MONEY: 10}}, true)
	floor.seat(run.pot_state())
	floor.shatter(booking["pot_lost"])
	floor.tick(0.5)
	assert_gt(floor.shard_count(), 0, "die Hälfte zerspringt am Tisch")

# --- Zählung: Schritte bis genau zur Summe ---

func test_expansion_and_final_steps_end_exactly_at_the_total() -> void:
	var rig := ExpansionRig.new()
	rig.add(Expansion.PROGNOSE)
	rig.add(Expansion.HOT_SWAP)
	rig.owned.append(Expansion.make(Expansion.BOOTLOADER))  # drei nur für die Rechnung, der Lauf hält zwei
	rig.set_calls([DiceScoring.TWO_KIND])
	rig.carry = {"base": 7.0, "mult": 2.5, "crits": [1.5]}
	var ctx := {DiceScoring.CTX_RIG: rig, DiceScoring.CTX_RIG_FACTS: {"block": 0}}
	var dice := _s([5, 5, 1, 2, 4, 8])
	for first_hand in [true, false]:
		rig.boot_hands = 0 if first_hand else 1
		var b := ScoreBreakdown.build(DiceScoring.TWO_KIND, dice, [] as Array[String], false, [] as Array[String], {}, ctx)
		var steps: Array = b["expansion_steps"]
		assert_false(steps.is_empty(), "Hot-Swap und Prognose geben Schritte")
		var last: Dictionary = steps[steps.size() - 1]
		assert_eq(int(last["base_after"]), int(b["base"]), "der letzte Schritt steht auf der Basis")
		assert_almost_eq(float(last["mult_after"]), float(b["mult"]), 0.0001)
		var finals: Array = b["final_steps"]
		assert_false(finals.is_empty())
		assert_eq(int(finals[finals.size() - 1]["total_after"]), int(b["total"]), "die Anzeige endet auf der Summe")
		assert_eq(int(b["total"]), DiceScoring.score_category(DiceScoring.TWO_KIND, dice, [] as Array[String], false,
			[] as Array[String], {}, ctx))
	assert_eq(RigTable.factor_tint(0.0), CasinoStyle.RED, "Verlust rot")
	assert_eq(RigTable.factor_tint(3.0), CasinoStyle.GREEN, "Gewinn grün")

# --- Schulden, Glas (das Datenblatt prüfen test_rig_table_sheet und test_expansion_sheet_view) ---

func test_debt_reads_red_with_its_limit_and_round_notes_name_it() -> void:
	assert_eq(HubView.money_text(12), "$12")
	assert_eq(HubView.money_text(-35, 50), "−$35 / −$50")
	assert_eq(HubView.money_text(-35), "−$35")
	var notes := RigTable.round_begin_notes({"forgiven": 7, "energy": 1, "pot_added": 2}, {"from": -50, "to": 50})
	assert_eq(notes.size(), 4)
	assert_string_contains(notes[0], "$7")
	assert_string_contains(notes[3], "Wraparound")
	run.rig.add(Expansion.OVERFLOW)
	run.money = -40
	assert_true(run.can_afford(10), "bis zum Rahmen ist alles bezahlbar")
	assert_false(run.can_afford(11))

func test_pot_glass_covers_fully_while_a_card_lies() -> void:
	var floor := PotFloorBody.new()
	add_child_autofree(floor)
	floor.setup(Vector2(7.0, 14.0))
	floor.set_cover(true)
	floor.settle_hard()
	assert_eq(floor.veil(), 1.0, "undurchsichtig unter Karte und Wahl")
	floor.set_cover(false)
	floor.settle_hard()
	assert_lt(floor.veil(), 0.5)
