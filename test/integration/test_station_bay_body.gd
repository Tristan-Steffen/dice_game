extends GutTest
## Die BUCHT der Station als Körper (StationBayBody): Rahmen, Rollgitter, Einsatz.

const BAY := Rect2(4190.0, 2400.0, 430.0, 640.0)
const CELL := 72.0

var body: StationBayBody
var view: StationView

func _to_world(px: Vector2) -> Vector3:
	return Vector3(-px.y / 37.5, 0.0, px.x / 37.5)

func _state() -> Dictionary:
	var state := view.body_state()
	state["parts"] = view.parts()
	return state

func before_each() -> void:
	view = add_child_autofree(StationView.new())
	view.place(BAY, CELL)
	body = StationBayBody.new()
	add_child_autofree(body)
	body.setup(BAY, _to_world)

func test_it_builds_frame_grille_and_sign() -> void:
	assert_true(body.built())
	for part: String in ["Boden", "Rahmen", "Gitterkasten", "Gitter", "Schild"]:
		assert_not_null(body.get_node_or_null(part), part)
	var w := body.bay_world()
	assert_almost_eq(w.size.y, BAY.size.x / 37.5, 0.01)

func test_closed_without_station() -> void:
	body.seat(_state(), true)
	assert_eq(body.bay_state(), StationBayBody.STATE_CLOSED)
	assert_eq(body.shut(), 1.0)
	assert_gt(body.slats_shown(), 3, "das Gitter deckt die Bucht")
	assert_true(body.sign_shown())
	assert_eq(body.sign_text(), StationView.CLOSED_TEXT)
	assert_null(body.get_node_or_null("Einsatz"))

func test_the_sign_counts_coins_and_the_gate_rises_over_the_offers() -> void:
	view.set_coins(2, [] as Array[String])
	body.seat(_state(), true)
	var coins := body.get_node("Schild/Muenzen") as Label3D
	assert_eq(coins.text, "2 Stations-Münzen")
	view.set_coins(1, [Station.FUSER, Station.COPIER, Station.MILL] as Array[String])
	body.seat(_state(), true)
	assert_eq(body.bay_state(), StationBayBody.STATE_OPEN, "das Gitter hebt sich über der Wahl")
	assert_eq(body.offer_names().size(), 3)
	assert_true(body.offer_names().has("VERSCHMELZER"), str(body.offer_names()))

func test_open_with_a_station_shows_its_insert() -> void:
	view.set_station(Station.FUSER)
	body.seat(_state(), true)
	assert_eq(body.bay_state(), StationBayBody.STATE_OPEN)
	assert_eq(body.shut(), 0.0)
	assert_eq(body.slats_shown(), 0)
	assert_false(body.sign_shown())
	assert_not_null(body.get_node_or_null("Einsatz/Namensschild"))
	assert_eq(body.slot_count(), 3)
	var name := body.get_node("Einsatz/Name") as Label3D
	assert_eq(name.text, "VERSCHMELZER")

func test_a_change_closes_swaps_and_opens() -> void:
	view.set_station(Station.FUSER)
	body.seat(_state(), true)
	view.set_station(Station.COPIER)
	body.seat(_state())
	assert_eq(body.bay_state(), StationBayBody.STATE_CHANGE)
	assert_eq(body.target_station(), Station.COPIER, "Endzustand zuerst")
	await wait_seconds(StationBayBody.SHUT_TIME * 2.0 + StationBayBody.HOLD_TIME + 0.3)
	assert_eq(body.bay_state(), StationBayBody.STATE_OPEN)
	assert_eq(body.shown_station(), Station.COPIER)
	assert_eq(body.slot_count(), 1)
	assert_almost_eq(body.shut(), 0.0, 0.001)

func test_settle_hard_ends_a_change_on_its_target() -> void:
	view.set_station(Station.FUSER)
	body.seat(_state(), true)
	view.set_station(Station.MILL)
	body.seat(_state())
	body.settle_hard()
	assert_eq(body.bay_state(), StationBayBody.STATE_OPEN)
	assert_eq(body.shown_station(), Station.MILL)
	assert_eq(body.shut(), 0.0)

func test_a_slot_pose_lies_across_inside_its_slot() -> void:
	view.set_station(Station.RESHAPER)
	body.seat(_state(), true)
	for k in 2:
		var pose := body.slot_pose(k)
		var mid := pose.origin + pose.basis * Vector3(StampStick.LENGTH * 0.5, 0.0, 0.0)
		var px := view.slot_rect(k).get_center()
		var want := _to_world(px)
		assert_almost_eq(mid.x, want.x, 0.01)
		assert_almost_eq(mid.z, want.z, 0.01)

func test_the_armed_slot_lights_its_rim() -> void:
	view.set_station(Station.RESHAPER)
	body.seat(_state(), true)
	view.arm(1)
	body.seat(_state())
	var lit := (body.get_node("Einsatz/Schlitz1/Fuge") as MultiMeshInstance3D).material_override as StandardMaterial3D
	var dim := (body.get_node("Einsatz/Schlitz0/Fuge") as MultiMeshInstance3D).material_override as StandardMaterial3D
	assert_gt(lit.albedo_color.get_luminance(), dim.albedo_color.get_luminance())

func test_the_screen_shows_the_preview_and_the_lamp_the_state() -> void:
	view.set_station(Station.CONVERTER)
	view.put(7)
	var pack := Pack.number_pack()
	pack.stamp = BossStamp.of_offsets(BossStamp.SHAPES[BossStamp.PAAR], StampNet.value_cell(4))
	pack.pack_uid = 7
	view.set_packs([pack])
	view.set_preview({"ok": false, "error": "pick",
		"options": [StampNet.value_cell(3), StampNet.value_cell(5), StampNet.value_cell(6)]})
	body.seat(_state(), true)
	var texts := body.screen_texts()
	assert_true(texts.has("+5 Augen je Zelle"), str(texts))
	assert_true(texts.has(StationView._line_of(pack)), str(texts))
	var label := body.get_node("Einsatz/Lampentext") as Label3D
	assert_eq(label.text, StationView.READY_TEXT)

func test_the_key_names_no_cost_only_a_gain() -> void:
	view.set_station(Station.CHARGER)
	view.set_preview({"ok": true, "error": "", "energy": 2, "money": 12})
	body.seat(_state(), true)
	assert_eq(body.price_text(), "", "die Münze ist der Preis")
	view.set_station(Station.SHREDDER)
	view.set_preview({"ok": true, "error": "", "gain": 3})
	body.seat(_state(), true)
	assert_eq(body.price_text(), "+3 Energie")

func test_discharger_and_soulforge_build_their_inserts() -> void:
	view.set_station(Station.DISCHARGER)
	body.seat(_state(), true)
	assert_eq(body.price_text(), "", "der Entlader zahlt beim PRÄGEN")
	view.set_station(Station.SOULFORGE)
	body.seat(_state(), true)
	assert_eq(body.shown_station(), Station.SOULFORGE)
	var die := DieDefinition.fixed(3, "Test")
	die.essence_id = Essence.ARGON
	view.set_soul_target(1, die)
	view.set_preview({"ok": false, "error": "pick", "repick": true,
		"options": [{"essence": Essence.NEON}, {"essence": Essence.XENON}]})
	body.seat(_state())
	var texts := body.screen_texts()
	assert_true(texts.has(StationView.option_word({"essence": Essence.NEON})), str(texts))
