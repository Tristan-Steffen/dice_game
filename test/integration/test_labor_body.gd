extends GutTest
## Der Körper des LABORS (LaborBody): Teile im Grundriß, Felder je Zustand, je Station ihr
## Arbeitsbereich, der harte Weg schuldet nichts, EIN Schreiber, der Einsatz in echter Größe.

var view: LaborView
var body: LaborBody

func before_each() -> void:
	view = LaborView.new()
	add_child_autofree(view)
	view.size = LaborView.UNITS * 37.5
	body = LaborBody.new()
	add_child_autofree(body)
	body.setup(_parts())

func _parts() -> Dictionary:
	var parts := {}
	var center := view.size * 0.5
	for key: String in LaborView.PARTS:
		var rect := view.part_rect(key)
		parts[key] = Rect2((rect.position - center) / 37.5, rect.size / 37.5)
	return parts

func _seat(phase: String, die_value := 0, rounds_left := 0, hard := true, extra := {}) -> void:
	var state := {"open": true, "station": "seele", "phase": phase, "die_value": die_value,
		"rounds_left": rounds_left, "price": 1, "affordable": true}
	state.merge(extra, true)
	view.set_state(state)
	body.seat(view.body_state(), hard)

## Jedes sichtbare Teil liegt im Grundriß 28 × 10,6 (lokal x = Bild-oben, z = Bild-rechts).
func test_every_part_lies_inside_the_footprint() -> void:
	_seat("laeuft", 2, 3)
	var half := LaborView.UNITS * 0.5
	var box := _footprint()
	assert_gte(box.position.z, -half.x - 0.001, "links im Grundriß")
	assert_lte(box.end.z, half.x + 0.001, "rechts im Grundriß")
	assert_gte(box.position.x, -half.y - 0.001, "unten im Grundriß")
	assert_lte(box.end.x, half.y + 0.001, "oben im Grundriß")
	assert_gt(box.size.z, half.x * 1.85, "es füllt ihn auch")
	print("LABOR footprint ", box)

func _footprint() -> AABB:
	var box := AABB()
	var first := true
	for child in body.find_children("*", "GeometryInstance3D", true, false):
		var mesh := child as GeometryInstance3D
		if not mesh.is_visible_in_tree():
			continue
		var local := body.global_transform.affine_inverse() * mesh.global_transform * mesh.get_aabb()
		box = local if first else box.merge(local)
		first = false
	return box

func test_fields_per_state() -> void:
	_seat("laeuft", 2, 3)
	var want := ["wurf", "wurf", "runde", "aus", "aus", "aus"]
	for i in LaborView.FIELDS:
		assert_eq(body.field_state(i), want[i], "Feld %d" % i)
	assert_eq(body.field_color(0), LaborBody.GOLD_LIT, "Gold = Wurf")
	assert_eq(body.field_color(2), LaborBody.VIOLET, "Violett = Runde")
	assert_eq(body.field_color(5), LaborBody.FIELD_DIM)
	var dim := body.field_color(5)
	assert_gt(maxf(dim.r, maxf(dim.g, dim.b)), 0.15, "ein Feld ohne Licht liest noch als Feld")
	_seat("fertig", 6)
	for i in LaborView.FIELDS:
		assert_eq(body.field_color(i), LaborBody.GOLD_LIT, "eine 6: alles gold")
	assert_eq(body.status_shown(), "FERTIG")
	assert_eq(body.status_color(), LaborBody.GREEN)

## Je Station steht ein anderer Arbeitsbereich, und er baut nur beim Wechsel neu.
func test_each_station_builds_its_own_work_area() -> void:
	var marks := {"seele": "Leitung", "charm": "Linse", "modul": "Platine", "karten": "Magazin"}
	for station: String in marks:
		_seat("bereit", 0, 0, true, {"station": station})
		var work := body.get_node("Arbeitsbereich")
		assert_not_null(work.get_node_or_null(String(marks[station])), "%s zeigt %s" % [station, marks[station]])
		for other: String in marks:
			if other != station:
				assert_null(work.get_node_or_null(String(marks[other])), "%s zeigt kein %s" % [station, marks[other]])
	var key := body.work_key()
	_seat("bereit", 0, 0, true, {"station": "karten", "price": 5})
	assert_eq(body.work_key(), key, "ein anderer Preis baut den Arbeitsbereich nicht neu")
	_seat("laeuft", 2, 3, true, {"station": "karten"})
	assert_ne(body.work_key(), key, "der Lauf schon")

func test_settle_hard_owes_nothing() -> void:
	_seat("bereit")
	_seat("laeuft", 4, 2, false)
	assert_true(body.riding())
	body.settle_hard()
	assert_false(body.riding(), "keine Fahrt läuft mehr")
	for i in 4:
		assert_eq(body.field_color(i), LaborBody.GOLD_LIT, "die Felder stehen auf ihrem Ziel")

func test_the_writer_writes_only_on_change() -> void:
	_seat("laeuft", 2, 3)
	var writes := body.writes()
	_seat("laeuft", 2, 3, false)
	_seat("laeuft", 2, 3, false)
	assert_eq(body.writes(), writes, "derselbe Stand schreibt nichts")
	_seat("laeuft", 2, 2, false)
	assert_eq(body.writes(), writes + 1)

func test_labels_follow_the_state() -> void:
	_seat("bereit", 0, 0, true, {"station": "modul", "price": 3})
	assert_eq(body.name_shown(), "MODUL-KOPIERER")
	assert_eq(body.start_shown(), "START")
	assert_eq(body.price_shown(), "3")
	assert_true(body.start_lit())
	_seat("bereit", 0, 0, true, {"station": "modul", "price": 3, "affordable": false})
	assert_false(body.start_lit(), "ohne Energie gedimmt")
	_seat("laeuft", 2, 3, true, {"station": "modul"})
	assert_eq(body.start_shown(), "LÄUFT")
	assert_eq(body.price_shown(), "", "im Lauf kein Preis")
	assert_eq(body.status_shown(), "NOCH 3")

func test_soul_dice_sit_in_their_cradles() -> void:
	_seat("laeuft", 2, 3)
	var run := GameRun.new_run()
	body.set_items([{"kind": GameRun.KIND_DIE, "item": run.owned_pool[0]},
		{"kind": GameRun.KIND_DIE, "item": run.owned_pool[1]}])
	assert_eq(body.items().size(), 2)
	for i in 2:
		assert_almost_eq(body.items()[i].global_position, body.seat_point(i), Vector3.ONE * 0.001, "Würfel %d in seiner Wiege" % i)
		assert_almost_eq(body.items()[i].position.z, LaborBody.SOUL_SEATS[i].x, 0.001)
	assert_lt(body.items()[0].position.z, body.items()[1].position.z, "Quelle links, Ziel rechts")
	var pad: Rect2 = LaborView.PARTS["pad"]
	assert_almost_eq(body.lid_point().z, pad.position.x, 0.001, "der Wurf liegt auf dem Wurfplatz der Konsole")

func _cards(count: int) -> Array:
	var run := GameRun.new_run()
	var items: Array = []
	for k in count:
		items.append({"kind": GameRun.KIND_ENGRAVING, "item": run._secret_engraving_offer()[GameRun.OFFER_ITEM]})
	return items

## Die Karten stehen in ihren Schlitzen: senkrecht, Langseite quer, ein Stück ragt heraus,
## und je Schlitz halten zwei Klemmbacken sie.
func test_cards_stand_held_in_their_slots() -> void:
	_seat("laeuft", 1, 5, true, {"station": "karten"})
	body.set_items(_cards(6))
	assert_eq(body.items().size(), 6)
	assert_eq(body.cards_left(), 5, "ein Sechstel ist gepreßt")
	var work: Rect2 = LaborView.PARTS["chamber"]
	var top := LaborBody.DECK + LaborBody.SLOT_TOP
	for i in 6:
		var cell := body.items()[i] as DataCellView
		assert_not_null(cell, "eine echte Karte")
		assert_almost_eq(absf(cell.basis.x.z), 1.0, 0.001, "die Langseite steht im Schlitz")
		assert_almost_eq(cell.basis.y.y, 0.0, 0.001, "sie steht senkrecht")
		assert_almost_eq(cell.position.y + LaborBody.CARD.y * 0.5, top + LaborBody.CARD_PROUD, 0.001,
			"sie ragt CARD_PROUD heraus")
		assert_eq(cell.visible, i < 5, "die gepreßte ist fort")
		if i > 0:
			assert_almost_eq(cell.position.x - body.items()[i - 1].position.x, LaborBody.SLOT_PITCH, 0.001,
				"eine Schlitz-Teilung weiter hinten")
		assert_almost_eq(cell.position.z, LaborBody.SLOT_X, 0.001, "alle in einer Flucht")
		assert_lt(absf(cell.position.x - work.position.y), work.size.y * 0.5, "Karte %d bleibt im Arbeitsbereich" % i)
	var work_node := body.get_node("Arbeitsbereich")
	for i in 6:
		assert_not_null(work_node.get_node_or_null("Klemmbacken%d" % i), "Schlitz %d hat Klemmbacken" % i)
	# Gezeigt steht sie über dem Magazin, zur Kamera gelehnt.
	var shown := LaborBody.card_pose(3, 1.0)
	assert_gt(shown.origin.y - LaborBody.CARD.y * 0.5 * sin(LaborBody.CARD_LEAN), top, "ganz heraus")
	assert_almost_eq(absf(shown.basis.x.z), 1.0, 0.001, "die Langseite bleibt quer")
	_seat("fertig", 1, 0, true, {"station": "karten"})
	assert_eq(body.cards_left(), 0, "fertig steht keine mehr im Magazin")

## Der Zeiger über einem Riegel zeigt dessen Karte; über ihr selbst bleibt sie stehen.
func test_hovering_a_clip_shows_its_card() -> void:
	_seat("bereit", 0, 0, true, {"station": "karten"})
	body.set_items(_cards(4))
	var row := Vector3(LaborBody.SLOT_Y + 2.0 * LaborBody.SLOT_PITCH, 5.0, LaborBody.SLOT_X + 2.9)
	assert_eq(body.card_under_ray(body.to_global(row), Vector3.DOWN), 2, "der Riegel von Schlitz 3")
	assert_eq(body.card_under_ray(body.to_global(Vector3(-3.0, 5.0, 0.0)), Vector3.DOWN), -1, "daneben keine")
	body.set_hover_card(2)
	await wait_seconds(LaborBody.SHOW_TIME + 0.1)
	assert_almost_eq(body.card_shown(2), 1.0, 0.001, "sie ist heraus")
	assert_almost_eq(body.card_shown(1), 0.0, 0.001, "die anderen stecken")
	var pose := body.items()[2].transform
	assert_eq(body.card_under_ray(body.to_global(pose.origin + Vector3.UP * 5.0), Vector3.DOWN), 2,
		"über der gezeigten Karte bleibt sie")

## Die Ausgabe ist das Ergebnis: ihre Zellen antworten dem Zeiger, die Auskunft nennt die Seite.
func test_the_output_shows_the_result_and_the_info_names_the_face() -> void:
	var net := StampNet.empty_net()
	net[0] = StampNet.compound_cell(4, 9)
	var info := {"count": 3, "net": net,
		"faces": [{"rows": [{"value": "x4", "word": "Multiplikator", "color": Color(0.5, 0.3, 0.9)}]},
			{}, {}, {}, {}, {}]}
	_seat("laeuft", 2, 3, true, {"station": "karten", "info": info})
	var work := body.get_node("Arbeitsbereich")
	assert_not_null(work.get_node_or_null("Ergebnisnetz"), "das Netz steht schon im Lauf")
	assert_eq(body.net_texture_key(), str(net), "gebacken wie jedes Würfelnetz")
	assert_not_null(work.get_node_or_null("InfoKopf"), "ohne Zeiger die Zusammenfassung")
	var cell := LaborBody._net_cell_center(0)
	var world := body.to_global(Vector3(cell.y, 0.6, cell.x))
	assert_eq(body.result_face_at(world), 0)
	assert_eq(body.result_face_at(body.to_global(Vector3(0.0, 0.6, -12.0))), -1, "daneben keine")
	body.set_hover_face(0)
	work = body.get_node("Arbeitsbereich")
	assert_eq((work.get_node("InfoSeite") as Label3D).text, "SEITE 1")
	assert_not_null(work.get_node_or_null("Zelle0"), "die Seite trägt den Gold-Saum")
	assert_eq((work.get_node("InfoZahl0") as Label3D).text, "x4")
	_seat("bereit", 0, 0, true, {"station": "karten"})
	assert_null(body.get_node("Arbeitsbereich").get_node_or_null("Ergebnisnetz"), "ohne Karten kein Ergebnis")
	assert_eq(body.result_face_at(world), -1)

func test_charm_and_module_sit_in_the_original_seat() -> void:
	var run := GameRun.new_run()
	_seat("bereit", 0, 0, true, {"station": "charm"})
	body.set_items([{"kind": GameRun.KIND_CHARM, "item": run._secret_charm_offer()[GameRun.OFFER_ITEM]}])
	assert_true(body.items()[0] is CharmDiskView, "die nackte Diskette")
	assert_almost_eq(body.items()[0].position.z, LaborBody.DISK_SEATS[0].x, 0.001, "im Original-Laufwerk")
	_seat("bereit", 0, 0, true, {"station": "modul"})
	body.set_items([{"kind": GameRun.KIND_PART, "item": run._secret_part_offer()[GameRun.OFFER_ITEM]}])
	assert_true(body.items()[0] is ComboPartBody, "das Modul als Pin")
	assert_almost_eq(body.items()[0].position.y, LaborBody.DECK + LaborBody.SOCKET_TOP, 0.001, "auf seinem Sockel")
	assert_almost_eq(body.items()[0].position.z, LaborBody.SOCKETS[0].x, 0.001)

## Die Kopie wächst mit dem Fortschritt: die Röhre ab der Hälfte, die Seltenheit am Ende.
func test_the_module_copy_grows_with_the_progress() -> void:
	var info := {"name": "Relais", "color": Color(0.9, 0.6, 0.2), "rarity": "Selten", "origin": "Aus: Paar · Platz 2"}
	_seat("laeuft", 1, 5, true, {"station": "modul", "info": info})
	var work := body.get_node("Arbeitsbereich")
	assert_not_null(work.get_node_or_null("RohBlock"))
	assert_null(work.get_node_or_null("RohGluehen"), "vor der Hälfte noch keine Röhre")
	_seat("laeuft", 2, 2, true, {"station": "modul", "info": info})
	assert_not_null(body.get_node("Arbeitsbereich").get_node_or_null("RohGluehen"))
	_seat("fertig", 2, 0, true, {"station": "modul", "info": info})
	assert_not_null(body.get_node("Arbeitsbereich").get_node_or_null("RohSeltenheit"))
	assert_eq((body.get_node("Arbeitsbereich/ModulText") as Label3D).text, "RELAIS")

## Das Ziel trägt seine Seele durchgestrichen, bis der Auftrag fertig ist.
func test_soul_tiles_show_source_and_what_the_target_loses() -> void:
	var argon := {"name": "Argon", "symbol": "Ar", "number": 18, "rarity": "selten", "color": Color(0.3, 0.8, 0.9), "text": "x"}
	var krypton := {"name": "Krypton", "symbol": "Kr", "number": 36, "rarity": "selten", "color": Color(0.5, 0.9, 0.5), "text": "y"}
	_seat("laeuft", 2, 3, true, {"info": {"source": argon, "target": krypton}})
	var work := body.get_node("Arbeitsbereich")
	assert_eq((work.get_node("KachelQuelleKuerzel") as Label3D).text, "Ar")
	assert_eq((work.get_node("KachelZielKuerzel") as Label3D).text, "Kr")
	assert_not_null(work.get_node_or_null("KachelZielStrich"), "durchgestrichen")
	assert_string_contains((work.get_node("Folge") as Label3D).text, "KRYPTON")
	_seat("fertig", 2, 0, true, {"info": {"source": argon, "target": krypton}})
	work = body.get_node("Arbeitsbereich")
	assert_eq((work.get_node("KachelZielKuerzel") as Label3D).text, "Ar", "fertig trägt das Ziel die neue Seele")
	assert_null(work.get_node_or_null("KachelZielStrich"))

## Der Flug in die Kammer endet auf dem Platz, und der harte Weg legt ihn sofort dorthin.
func test_a_stake_flies_in_and_the_hard_path_owes_nothing() -> void:
	_seat("laeuft", 2, 3)
	var run := GameRun.new_run()
	body.set_items([{"kind": GameRun.KIND_DIE, "item": run.owned_pool[0]},
		{"kind": GameRun.KIND_DIE, "item": run.owned_pool[1]}])
	var seat := body.items()[0].global_position
	body.fly_in(0, seat + Vector3(20.0, 0.0, -5.0))
	assert_true(body.flying())
	await wait_seconds(LaborBody.FLY_TIME * 0.4)
	assert_gt(body.items()[0].global_position.distance_to(seat), 0.5, "unterwegs")
	body.settle_hard()
	assert_false(body.flying())
	assert_almost_eq(body.items()[0].global_position, seat, Vector3.ONE * 0.001, "hart auf dem Platz")
	body.fly_in(1, body.items()[1].global_position + Vector3(5.0, 0.0, 5.0))
	await wait_seconds(LaborBody.FLY_TIME + 0.2)
	assert_almost_eq(body.items()[1].global_position, body.seat_point(1), Vector3.ONE * 0.001, "gelandet")

func test_appear_grows_and_the_hard_path_ends_it() -> void:
	_seat("bereit")
	body.appear()
	assert_true(body.appearing())
	assert_lt(body.scale.y, 0.5, "es wächst aus dem Tisch")
	body.settle_hard()
	assert_false(body.appearing())
	assert_almost_eq(body.scale, Vector3.ONE, Vector3.ONE * 0.001)

func test_hover_lifts_the_key() -> void:
	body.set_hovered("start")
	assert_eq(body.hovered(), "start")
	assert_almost_eq((body.get_node("StartKappe") as Node3D).position.y, LaborBody.KEY_LIFT, 0.001)
	body.set_hovered("")
	assert_almost_eq((body.get_node("StartKappe") as Node3D).position.y, 0.0, 0.001)

## Hell, aber unter der Bloom-Schwelle.
func test_the_light_stays_under_the_bloom_threshold() -> void:
	for color: Color in [LaborBody.VIOLET, LaborBody.GOLD_LIT, LaborBody.SOUL, LaborBody.GREEN, LaborBody.AMBER,
			LaborBody.RED, LaborBody.BLUE, LaborBody.STEEL_BLUE, LaborBody.LABEL]:
		assert_lt(maxf(color.r, maxf(color.g, color.b)), 0.95)
