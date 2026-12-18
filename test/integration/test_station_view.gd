extends GutTest
## Die STATION als Fenster (StationView): Teile in der Bucht, Schlitze je Station, Stecken,
## Auswerfen und das Ziel des nächsten Lager-Tipps.

## Die Bucht im Spiel: so hoch wie das Lager.
const BAY := Rect2(4248.3, 2742.9, 382.5, 403.1)
const CELL := 72.0

var view: StationView

func before_each() -> void:
	view = add_child_autofree(StationView.new())
	view.place(BAY, CELL)

func test_closed_without_station() -> void:
	assert_false(view.is_open())
	assert_eq(view.slot_count(), 0)
	assert_eq(view.slots(), [] as Array[int])
	assert_eq(String(view.hit_at(BAY.get_center()).get("part", "")), "coin")
	assert_eq(String(view.body_state()["sign"]), StationView.CLOSED_TEXT)
	assert_eq(String(view.body_state()["coins"]), StationView.NO_COIN_TEXT)

func test_without_target_the_coin_stays_and_the_sign_says_so() -> void:
	var pressed := [0]
	view.coin_pressed.connect(func() -> void: pressed[0] += 1)
	view.set_coins(2, [] as Array[String], false)
	assert_false(view.takes_coin())
	assert_false(view.click(BAY.get_center()), "ohne Ziel nimmt die Bucht keine Münze")
	assert_eq(pressed[0], 0)
	assert_eq(String(view.body_state()["sign"]), StationView.NO_TARGET_TEXT)
	assert_eq(String(view.body_state()["coins"]), StationView.NO_TARGET_LINES % 2)

func test_fewer_offers_lay_fewer_plates_each_with_one_line() -> void:
	view.set_coins(0, [Station.MILL, Station.COPIER] as Array[String])
	var wahl: Array = view.body_state()["offers"]
	assert_eq(wahl.size(), 2)
	for offer: Dictionary in wahl:
		assert_eq(String(offer["text"]), StationView.OFFER_LINES[String(offer["id"])])
		assert_lt(String(offer["text"]).length(), 28, "eine kurze Zeile")

func test_a_coin_click_reports_only_with_a_coin() -> void:
	var pressed := [0]
	view.coin_pressed.connect(func() -> void: pressed[0] += 1)
	assert_false(view.click(BAY.get_center()), "ohne Münze nimmt die Bucht nichts")
	view.set_coins(1, [] as Array[String])
	assert_true(view.click(BAY.get_center()))
	assert_eq(pressed[0], 1)

func test_the_offers_are_three_plates_and_a_click_chooses() -> void:
	view.set_coins(0, [Station.FUSER, Station.COPIER, Station.MILL] as Array[String])
	var chosen: Array[String] = []
	view.offer_chosen.connect(func(id: String) -> void: chosen.append(id))
	assert_eq(String(view.body_state()["station"]), StationView.OFFER_ID)
	assert_eq(String(view.body_state()["sign"]), StationView.OFFER_TEXT)
	for k in 3:
		var r := view.offer_rect(k)
		assert_true(BAY.encloses(r), "Platte %d in der Bucht" % k)
		assert_eq(String(view.hit_at(r.get_center()).get("part", "")), "offer")
	assert_true(view.click(view.offer_rect(1).get_center()))
	assert_eq(chosen, [Station.COPIER] as Array[String])
	assert_false(view.takes_coin(), "eine offene Wahl nimmt keine Münze")

func test_every_part_lies_inside_the_bay() -> void:
	for id in Station.IDS:
		view.set_station(id)
		var parts := view.parts()
		for key: String in ["plate", "screen", "key", "lamp", "output", "inner"]:
			var r: Rect2 = parts[key]
			if key == "output" and Station.by_id(id).slots == 0:
				assert_eq(r, Rect2(), "ohne Schlitze keine Ausgabe")
				continue
			assert_true(BAY.encloses(r), "%s: %s" % [id, key])
			assert_gt(r.size.x, 0.0)
		var slots: Array = parts["slots"]
		assert_eq(slots.size(), Station.by_id(id).slots, id)
		for r: Rect2 in slots:
			assert_true(BAY.encloses(r), "%s: Schlitz" % id)
			for other in ["screen", "key", "lamp", "output"]:
				assert_false(r.intersects(parts[other]), "%s: Schlitz auf %s" % [id, other])
		for i in slots.size():
			for j in range(i + 1, slots.size()):
				assert_false((slots[i] as Rect2).intersects(slots[j]))

func test_the_bay_in_the_game_keeps_the_stick_at_full_size() -> void:
	for id in Station.IDS:
		view.set_station(id)
		assert_gt(float(view.parts()["scale"]), StationView.px_per_world(CELL) * 0.99, id)
		assert_false(view.part_rect("key").intersects(view.part_rect("lamp")), id)
		assert_false(view.part_rect("key").intersects(view.part_rect("output")), id)

func test_the_screen_content_stays_inside_the_screen() -> void:
	for id in Station.IDS:
		view.set_station(id)
		var screen := view.part_rect("screen")
		var last := screen.position.y
		for item in view.screen_items():
			var r: Rect2 = item["rect"]
			assert_true(screen.encloses(r), "%s: %s" % [id, item["text"]])
			assert_gte(r.position.y, last - 0.01, "untereinander")
			last = r.end.y

func test_a_slot_carries_a_stick_lying_across() -> void:
	view.set_station(Station.FUSER)
	var slot := view.slot_rect(0)
	var s := StationView.px_per_world(CELL)
	assert_gte(slot.size.x + 0.01, StampStick.LENGTH * minf(s, view.parts()["scale"]), "lang genug")
	assert_gte(slot.size.y + 0.01, StampStick.WIDTH * float(view.parts()["scale"]))

func test_put_and_eject() -> void:
	view.set_station(Station.FUSER)
	assert_eq(view.put(11), 0)
	assert_eq(view.put(12), 1)
	assert_eq(view.put(11), -1, "schon drin")
	assert_eq(view.slots(), [11, 12, -1] as Array[int])
	assert_eq(view.uids(), [11, 12] as Array[int])
	var ejected := []
	view.slot_ejected.connect(func(k: int, uid: int) -> void: ejected.append([k, uid]))
	assert_eq(view.eject(0), 11)
	assert_eq(ejected, [[0, 11]])
	assert_eq(view.slots(), [-1, 12, -1] as Array[int])
	assert_eq(view.eject(0), -1, "leer")
	assert_eq(view.put(13), 0, "der erste freie")
	assert_eq(view.put(14), 2)
	assert_eq(view.put(15), -1, "voll")

func test_arming_a_free_slot_makes_the_station_the_tap_target() -> void:
	view.set_station(Station.RESHAPER)
	assert_false(view.is_tap_target())
	assert_true(view.click(view.slot_rect(1).get_center()))
	assert_eq(view.armed_slot(), 1)
	assert_true(view.is_tap_target())
	assert_eq(view.put(7), 1, "der Tipp steckt in den Ziel-Schlitz")
	assert_eq(view.armed_slot(), 0, "das Ziel rückt auf den nächsten freien")
	assert_eq(view.put(8), 0)
	assert_false(view.is_tap_target(), "voll: kein Ziel mehr")

func test_right_click_ejects_or_disarms() -> void:
	view.set_station(Station.RESHAPER)
	view.arm(0)
	assert_true(view.right_click(view.slot_rect(0).get_center()))
	assert_eq(view.armed_slot(), -1)
	view.put(5)
	assert_true(view.right_click(view.slot_rect(0).get_center()))
	assert_eq(view.slots(), [-1, -1] as Array[int])
	assert_false(view.right_click(view.part_rect("screen").get_center()))

func test_locked_takes_nothing() -> void:
	view.set_station(Station.COPIER)
	view.set_locked(true)
	assert_false(view.arm(0))
	assert_eq(view.put(3), -1)

func test_changing_the_station_ejects_everything() -> void:
	view.set_station(Station.FUSER)
	view.put(1)
	view.put(2)
	var ejected := []
	view.slot_ejected.connect(func(_k: int, uid: int) -> void: ejected.append(uid))
	view.set_station(Station.COPIER)
	assert_eq(ejected, [1, 2])
	assert_eq(view.slots(), [-1] as Array[int])

func test_the_key_follows_key_enabled() -> void:
	view.set_station(Station.COPIER)
	var pressed := []
	view.key_pressed.connect(func() -> void: pressed.append(true))
	assert_false(view.click(view.part_rect("key").get_center()), "noch ohne Handlung")
	view.key_enabled = true
	assert_true(view.click(view.part_rect("key").get_center()))
	assert_eq(pressed.size(), 1)
	assert_true(bool(view.body_state()["key_lit"]))

func test_the_screen_tells_the_station() -> void:
	view.set_station(Station.SHREDDER)
	assert_eq(view.screen_text(), Station.by_id(Station.SHREDDER).description)
	assert_eq(String(view.body_state()["view"]["name"]), "Schredder")

func _pack(shape: String, value: int, charges := 1) -> Pack:
	var pack := Pack.number_pack()
	pack.stamp = BossStamp.of_offsets(BossStamp.SHAPES[shape], StampNet.value_cell(value))
	pack.charges = charges
	pack.charges_max = charges
	pack.pack_uid = 7
	return pack

func test_preview_arms_the_key_and_names_no_cost() -> void:
	view.set_station(Station.COPIER)
	view.put(7)
	var pack := _pack(BossStamp.PAAR, 3)
	view.set_packs([pack])
	var copy := Pack.copied(pack)
	view.set_preview({"ok": true, "error": "", "money": 6, "energy": 0, "result": copy, "consumes": []})
	assert_true(view.key_enabled)
	assert_true(bool(view.body_state()["key_lit"]))
	assert_eq(view.price_text(), "", "die Münze ist der Preis")
	assert_lte(view.screen_lines().size(), 3, "höchstens drei Zeilen")
	view.set_preview({"ok": false, "error": "money", "money": 6})
	assert_false(view.key_enabled)
	assert_false(view.click(view.part_rect("key").get_center()), "ungültig drückt nicht")
	var refusal: Dictionary = view.screen_lines().back()
	assert_eq(refusal["color"], CasinoStyle.RED)
	assert_eq(String(refusal["text"]), StationView.REFUSALS["money"])

func test_a_gain_is_violet() -> void:
	view.set_station(Station.SHREDDER)
	view.put(7)
	view.set_packs([_pack(BossStamp.PUNKT, 2)])
	view.set_preview({"ok": true, "error": "", "gain": 2})
	assert_eq(view.price_text(), "+2 Energie")
	assert_eq(StationBayBody._cost_tint(view.price_text()), CasinoStyle.ENERGY, "Energie violett")

func test_converter_options_are_hit_and_picked() -> void:
	view.set_station(Station.CONVERTER)
	view.put(7)
	view.set_packs([_pack(BossStamp.PAAR, 4)])
	var options := [StampNet.value_cell(3), StampNet.value_cell(5), StampNet.value_cell(6)]
	view.set_preview({"ok": false, "error": "pick", "options": options})
	var boxes := view.screen_items().filter(func(i: Dictionary) -> bool: return String(i["kind"]) == "option")
	assert_eq(boxes.size(), 3)
	var changed := []
	view.choice_changed.connect(func() -> void: changed.append(true))
	var r: Rect2 = boxes[2]["rect"]
	assert_eq(String(view.hit_at(r.get_center()).get("part", "")), "option")
	assert_true(view.click(r.get_center()))
	assert_eq(view.option_pick, 2)
	assert_eq(view.action_arg(), {"option": 2})
	assert_eq(changed.size(), 1)
	var hint := view.hint_info(r.get_center())
	assert_eq(String(hint["title"]), "+6 Augen je Zelle")

func test_mill_grid_picks_cells() -> void:
	view.set_station(Station.MILL)
	view.put(7)
	var pack := _pack(BossStamp.LINIE3, 2)
	view.set_packs([pack])
	view.set_preview({"ok": false, "error": "cell"})
	var cells := view.screen_items().filter(func(i: Dictionary) -> bool: return String(i["kind"]) == "cell")
	assert_eq(cells.size(), 3 + pack.stamp.add_spots().size())
	var middle: Array = cells.filter(func(i: Dictionary) -> bool: return i["cell"] == Vector2i(1, 0))
	assert_false(bool(middle[0]["pickable"]), "die Mitte trennt")
	var free: Dictionary = cells.filter(func(i: Dictionary) -> bool: return bool(i["add"]))[0]
	assert_true(view.click((free["rect"] as Rect2).get_center()))
	assert_eq(view.action_arg(), {"cell": free["cell"], "add": true})
	var end: Dictionary = cells.filter(func(i: Dictionary) -> bool: return i["cell"] == Vector2i(0, 0))[0]
	assert_true(view.click((end["rect"] as Rect2).get_center()))
	assert_eq(view.action_arg(), {"cell": Vector2i(0, 0), "add": false})
	view.forget(7)
	view.set_packs([null])
	assert_eq(view.action_arg(), {}, "ein anderer Stempel setzt die Wahl zurück")

# --- Entlader -------------------------------------------------------------------------

func test_discharger_key_is_display_only() -> void:
	view.set_station(Station.DISCHARGER)
	view.put(7)
	view.set_packs([_pack(BossStamp.PUNKT, 2, 2)])
	view.set_preview({"ok": true, "error": "", "energy": 1, "gain": 4})
	assert_false(view.key_enabled, "entladen wird mit PRÄGEN")
	assert_false(view.click(view.part_rect("key").get_center()))
	var texts := view.screen_lines().map(func(l: Dictionary) -> String: return String(l["text"]))
	assert_true(texts.has("→ 4 zufällig"), str(texts))
	assert_lte(texts.size(), 3)

func test_discharger_slot_refusal_flashes_its_reason() -> void:
	view.set_station(Station.DISCHARGER)
	view.deny("soul")
	assert_eq(view.deny_reason(), "soul")
	assert_ne(String(StationView.REFUSALS.get("soul", "")), "")
	assert_ne(String(StationView.REFUSALS.get("blind_forbidden", "")), "")

# --- Seelenschmiede -------------------------------------------------------------------

func _souled() -> DieDefinition:
	var die := DieDefinition.fixed(3, "Test")
	die.essence_id = Essence.ARGON
	return die

func test_soulforge_targets_a_bench_die_and_lists_options() -> void:
	view.set_station(Station.SOULFORGE)
	assert_eq(view.slot_count(), 0)
	assert_eq(view.price_text(), "", "ohne Ziel kein Preis")
	var texts := view.screen_lines().map(func(l: Dictionary) -> String: return String(l["text"]))
	assert_true(texts.has(StationView.PROMPTS["die"]), str(texts))
	view.set_soul_target(4, _souled())
	assert_eq(view.soul_die, 4)
	view.set_preview({"ok": true, "error": "", "energy": 2})
	assert_eq(view.price_text(), "")
	assert_eq(view.action_arg(), {"die": 4, "option": -1})
	view.set_preview({"ok": false, "error": "pick", "repick": true,
		"options": [{"essence": Essence.NEON}, {"essence": Essence.ARGON}, {"essence": Essence.XENON}]})
	var boxes := view.screen_items().filter(func(i: Dictionary) -> bool: return String(i["kind"]) == "option")
	assert_eq(boxes.size(), 3)
	assert_true(view.click((boxes[0]["rect"] as Rect2).get_center()))
	assert_eq(view.action_arg(), {"die": 4, "option": 0})
	var hint := view.hint_info((boxes[0]["rect"] as Rect2).get_center())
	assert_true(hint.has("compare_new"), "Vorher/Nachher im Info-Schirm")
	view.clear_soul_target()
	assert_eq(view.soul_die, -1)

func test_soulforge_refuses_a_soulless_die() -> void:
	view.set_station(Station.SOULFORGE)
	view.set_soul_target(2, DieDefinition.fixed(3, "Leer"))
	view.set_preview({"ok": false, "error": "soulless"})
	var lines := view.screen_lines()
	assert_eq(String(lines.back()["text"]), StationView.REFUSALS["soulless"])
	assert_eq(lines.back()["color"], CasinoStyle.RED)
	assert_false(view.key_enabled)
