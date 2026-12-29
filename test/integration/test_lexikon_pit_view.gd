extends GutTest
## LexikonPitView: Grube, Körperstrom, Zug, Fach, Verweise und Verlauf.

var pit: LexikonPitView
const LADYBUG := "charm:" + Charm.LADYBUG

func before_each() -> void:
	pit = LexikonPitView.new()
	add_child_autofree(pit)
	await wait_process_frames(1)

## Senkrecht auf einen Punkt des Bodens (Einheiten im Fenster).
func _above(at: Vector2) -> Vector3:
	var rect := LexikonPitView.pit_rect()
	return Vector3(rect.end.x - at.y, 30.0, rect.position.y + at.x)

func _above_rail(at: Vector2) -> Vector3:
	var rect := LexikonPitView.rail_rect()
	return Vector3(rect.end.x - at.y, 30.0, rect.position.y + at.x)

func _click(from: Vector3) -> void:
	assert_true(pit.press(from, Vector3.DOWN, Vector2.ZERO))
	pit.release(Vector2.ZERO)

func test_grundriss_liegt_im_freien_band() -> void:
	assert_true(TableBodyView.free_band().encloses(LexikonPitView.frame_rect()))
	assert_true(LexikonPitView.frame_rect().encloses(LexikonPitView.pit_rect()))
	assert_false(LexikonPitView.pit_rect().intersects(LexikonPitView.rail_rect()))

func test_das_loch_bleibt_beim_aufraeumen_offen() -> void:
	assert_true(TableScreen.PERMANENT_PITS.has(TableScreen.PIT_LEXIKON))

func test_der_deckring_laesst_die_grube_frei() -> void:
	var body := TableBodyView.new()
	add_child_autofree(body)
	var faces := (body.find_child("Deck", true, false) as MeshInstance3D).mesh.get_faces()
	var hole := LexikonPitView.pit_rect().grow(-0.05)
	for i in range(0, faces.size(), 3):
		var middle := (faces[i] + faces[i + 1] + faces[i + 2]) / 3.0
		assert_false(hole.has_point(Vector2(middle.x, middle.z)))
	assert_not_null(body.find_child("Lexikon", true, false))

func test_nur_sichtbare_koerper_stehen_und_ihr_vorrat_ist_gedeckelt() -> void:
	for v: float in [0.0, 100.0, 300.0, 500.0, 600.0, 700.0, 800.0]:
		pit.seat({"offset": v}, true)
		await wait_process_frames(pit.wanted_bodies().size() + 2)
		for spec in pit.wanted_bodies():
			var body := pit.body_of(spec["key"])
			assert_not_null(body, spec["key"])
			assert_almost_eq(body.global_position.x,
				LexikonPitView.pit_rect().end.x - float(spec["v"]) + pit.offset(), 0.01)
		assert_lte(pit.body_count(), LexikonPitView.BODY_CACHE)
	assert_lt(pit.band.shown_count(), 20)

func test_jede_koerperart_laesst_sich_bauen() -> void:
	for id: String in ["essence:" + Essence.all()[0].id, "material:gold", "stamp:normal", "stamp:ground",
			"part:" + ComboPart.RELAY, "pack:module", "pack:" + CardPack.SORT_SOUL, Lexikon.GELD]:
		assert_true(pit.go_to(id, true), id)
		await wait_process_frames(pit.wanted_bodies().size() + 2)
		var found := pit.wanted_bodies().filter(func(spec: Dictionary) -> bool: return spec["id"] == id)
		assert_gt(found.size(), 0, id)
		assert_not_null(pit.body_of(found[0]["key"]), id)

func test_ziehen_fuehrt_das_band_und_ist_kein_klick() -> void:
	pit.seat({"offset": 100.0}, true)
	assert_true(pit.press(_above(Vector2(9.0, 20.0)), Vector3.DOWN, Vector2(0, 0)))
	pit.drag(_above(Vector2(9.0, 19.9)), Vector3.DOWN, Vector2(0, -3), 0.016)
	assert_eq(pit.offset(), 100.0, "unter der Schwelle steht es")
	pit.drag(_above(Vector2(9.0, 19.5)), Vector3.DOWN, Vector2(0, -10), 0.016)
	pit.drag(_above(Vector2(9.0, 14.5)), Vector3.DOWN, Vector2(0, -90), 0.016)
	assert_almost_eq(pit.offset(), 105.0, 0.01, "das Band folgt dem Griff")
	pit.release(Vector2(0, -90))
	assert_false(pit.can_back(), "Ziehen steht nicht im Verlauf")
	assert_true(pit.moving(), "es läuft mit Schwung aus")
	pit.settle_hard()
	assert_false(pit.moving())

func test_schwung_kommt_auf_einer_zeile_zur_ruhe() -> void:
	pit.seat({"offset": 100.0}, true)
	pit.press(_above(Vector2(9.0, 20.0)), Vector3.DOWN, Vector2.ZERO)
	pit.drag(_above(Vector2(9.0, 19.0)), Vector3.DOWN, Vector2(0, -20), 0.016)
	pit.drag(_above(Vector2(9.0, 17.0)), Vector3.DOWN, Vector2(0, -60), 0.016)
	pit.release(Vector2(0, -60))
	for i in 600:
		if not pit.moving():
			break
		await wait_process_frames(1)
	assert_false(pit.moving())
	assert_gt(pit.offset(), 103.0)
	assert_almost_eq(pit.offset(), pit.snap_goal(pit.offset()), 0.01)

func test_klick_auf_eine_diskette_oeffnet_ihr_fach() -> void:
	pit.go_to_chapter(Lexikon.CAT_CHARMS)
	pit.settle_hard()
	pit.seat({"offset": LexikonBand.chapter_start(pit.rows, Lexikon.CAT_CHARMS)}, true)
	var row := pit.rows[LexikonBand.index_of(pit.rows, LADYBUG)]
	pit.seat({"offset": float(row["v"]) - 5.0}, true)
	var at := Vector2(LexikonBand.column_u((row["ids"] as Array).find(LADYBUG)), 5.0 + LexikonBand.DISK_V)
	_click(_above(at))
	assert_eq(pit.open_id, LADYBUG)
	_click(_above(at))
	assert_eq(pit.open_id, "", "der zweite Klick schließt es")

func test_verweise_springen_und_der_verlauf_fuehrt_zurueck() -> void:
	pit.seat({"offset": 50.0}, true)
	assert_true(pit.go_to(LADYBUG))
	pit.settle_hard()
	assert_eq(pit.open_id, LADYBUG, "ein Charm öffnet sein Fach")
	assert_true(pit.go_to(Lexikon.KRIT))
	assert_false(pit.can_forward())
	pit.step_back()
	pit.step_back()
	await wait_seconds(LexikonPitView.JUMP_TIME + 0.2)
	assert_almost_eq(pit.offset(), 50.0, 0.1)
	assert_eq(pit.open_id, "")
	assert_false(pit.can_back())
	pit.step_forward()
	assert_eq(pit.open_id, LADYBUG)
	pit.go_to(Lexikon.MULT)
	assert_false(pit.can_forward(), "ein neuer Sprung löscht das Vor")
	assert_false(pit.go_to("gibtsnicht"))
	pit.reset()
	assert_eq(pit.offset(), 0.0)
	assert_false(pit.can_back() or pit.can_forward())

func test_ein_verweis_wort_ist_ein_klickziel() -> void:
	pit.go_to(Lexikon.MULT, true, false)
	await wait_process_frames(2)
	var hit := Vector2(-1, -1)
	var y := 0.2
	while y < pit.window_height() and hit.x < 0.0:
		var x := 1.0
		while x < LexikonBand.WIDTH and hit.x < 0.0:
			if pit.band.pick(Vector2(x, y))["kind"] == "link":
				hit = Vector2(x, y)
			x += 0.3
		y += 0.25
	assert_gt(hit.x, 0.0, "im Fenster steht ein Verweis")
	_click(_above(hit))
	assert_true(pit.can_back(), "der Klick ist ein Sprung")

func test_leiste_teilt_auf_und_faehrt_zu_kapiteln() -> void:
	var bars := pit.rail.bars()
	assert_eq(bars.size(), 8)
	var last: Dictionary = bars[-1]
	assert_lte(float(last["y"]) + float(last["h"]), LexikonPitView.SIZE.y + 0.01)
	for v: float in [0.0, 120.0, 400.0, 700.0]:
		assert_almost_eq(pit.rail.belt_v(pit.rail.rail_y(v)), v, 0.05)
	var modules: Dictionary = bars.filter(func(b: Dictionary) -> bool: return b["chapter"] == Lexikon.CAT_MODULE)[0]
	_click(_above_rail(Vector2(2.0, float(modules["y"]) + 0.6)))
	pit.settle_hard()
	assert_true(pit.can_back())
	await wait_process_frames(1)
	var charms: Dictionary = bars.filter(func(b: Dictionary) -> bool: return b["chapter"] == Lexikon.CAT_CHARMS)[0]
	var hit := pit.rail.hit_at(Vector2(2.0, float(charms["y"]) + LexikonRailView.TIER_TOP + LexikonRailView.TIER_PITCH * 1.5))
	assert_eq(hit["rarity"], Pack.RARITY_UNCOMMON)

func test_rad_geht_zeile_fuer_zeile() -> void:
	pit.scroll(1)
	await wait_seconds(LexikonPitView.STEP_TIME + 0.1)
	assert_almost_eq(pit.offset(), float(pit.rows[1]["v"]) - LexikonPitView.TOP_AIR, 0.01)
	pit.scroll(-1)
	await wait_seconds(LexikonPitView.STEP_TIME + 0.1)
	assert_almost_eq(pit.offset(), 0.0, 0.01)
