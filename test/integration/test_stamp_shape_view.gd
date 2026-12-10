extends GutTest
## Die KARTEN-FLÄCHE (StampShapeView): die Form mittig im 4 × 3-Feld, EINE Zellgröße,
## die Ladungen als Punkte unten rechts.

const CELL := 30.0

func _area() -> Rect2:
	return Rect2(Vector2.ZERO, StampShapeView.field_size(CELL))

func _face(shape: String, charges := 3, left := 3) -> Dictionary:
	var cells: Array[Dictionary] = []
	for i in BossStamp.SHAPES[shape].size():
		cells.append(StampNet.value_cell(i + 1))
	return StampShapeView.face_from(BossStamp.make(shape, cells), left, charges)

func _union(rects: Array[Rect2]) -> Rect2:
	var out := rects[0]
	for rect in rects:
		out = out.merge(rect)
	return out

func test_jede_form_steht_mittig_im_feld() -> void:
	var area := _area()
	for shape: String in BossStamp.SHAPES:
		var rects := StampShapeView.cell_rects(_face(shape), area)
		assert_eq(rects.size(), BossStamp.SHAPES[shape].size(), shape)
		var hull := _union(rects)
		assert_true(hull.get_center().is_equal_approx(area.get_center()),
			"%s: Mitte des Umrisses %s = Mitte des Felds %s" % [shape, hull.get_center(), area.get_center()])
		assert_true(area.grow(0.01).encloses(hull), "%s bleibt im Feld" % shape)

func test_eine_zellgroesse_fuer_alle_karten() -> void:
	for shape: String in BossStamp.SHAPES:
		for rect in StampShapeView.cell_rects(_face(shape), _area()):
			assert_almost_eq(rect.size.x, CELL, 0.001, shape)
			assert_almost_eq(rect.size.y, CELL, 0.001, shape)

func test_keine_zelle_ueberdeckt_eine_andere() -> void:
	for shape: String in BossStamp.SHAPES:
		var rects := StampShapeView.cell_rects(_face(shape), _area())
		for i in rects.size():
			for j in range(i + 1, rects.size()):
				assert_false(rects[i].intersects(rects[j]), "%s: %d und %d" % [shape, i, j])

func test_die_ladungen_liegen_frei_in_der_ecke_unten_rechts() -> void:
	var area := _area()
	var pips := StampShapeView.pip_rects(3, area)
	assert_eq(pips.size(), 3)
	for pip in pips:
		assert_true(area.encloses(pip), "im Feld")
		assert_gt(pip.position.x, area.size.x * 0.6, "rechts")
		assert_gt(pip.position.y, area.size.y * 0.8, "unten")
	assert_lt(pips[0].position.x, pips[2].position.x, "von links nach rechts")
	for shape: String in BossStamp.SHAPES:
		for rect in StampShapeView.cell_rects(_face(shape), area):
			for pip in pips:
				assert_false(rect.intersects(pip), "%s läßt die Ecke frei" % shape)

func test_gefuellt_ist_uebrig_hohl_ist_verbraucht() -> void:
	var drawing := StampShapeView.build(_face(BossStamp.WINKEL3, 3, 1), CELL, Color.MAGENTA)
	add_child_autofree(drawing)
	assert_eq(StampShapeView.pip_marks(drawing).size(), 3, "gezeigt wird die ursprüngliche Zahl")
	assert_eq(StampShapeView.filled_pips(drawing), 1, "eine übrig")
	assert_eq(drawing.find_children("StampCell*", "Panel", true, false).size(), 3,
		"nur die Zellen der Form, kein Kreuz")

func test_eine_karte_ohne_stempel_behaelt_ihr_zeichen() -> void:
	var ground := StampShapeView.face_of(Pack.catalyst(Pack.CATALYST_GROUND))
	assert_eq(StampShapeView.cell_count(ground), 1, "der Katalysator ist ein Punkt")
	assert_eq(StampNet.kind_of(StampShapeView.entry(ground, 0)), StampShapeView.KIND_CATALYST)
	assert_eq(int(ground["charges_max"]), 1, "mit einer Ladung")
	var blueprint := StampShapeView.face_of(Pack.operator_pack(StampNet.OP_BLUEPRINT))
	assert_eq(StampShapeView.cell_count(blueprint), 1)
	assert_true(StampShapeView.has_operator(blueprint), "die Blaupause zeigt ihre Glyphe")

func test_eine_regal_karte_zeigt_ihren_stempel() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var pack := Pack.tiered(Pack.material_pack(rng), Pack.TIER_KOLOSSAL, rng)
	var face := StampShapeView.face_of(pack)
	assert_eq(StampShapeView.cell_count(face), pack.stamp.size())
	assert_eq(int(face["charges"]), pack.charges)
	assert_eq(int(face["charges_max"]), pack.charges_max)

func test_der_pfeil_zeigt_seine_richtung() -> void:
	var face := StampShapeView.face_from(BossStamp.pointer_card(Vector2i(0, 1)), 1, 1)
	var drawing := StampShapeView.build(face, CELL, Color.CYAN)
	add_child_autofree(drawing)
	var arrow := drawing.find_child("Pfeil", true, false) as DieNetView.PointerArrow
	assert_not_null(arrow)
	assert_eq(arrow.dir, Vector2(0, 1))
	assert_string_contains(StampShapeView.cell_hint(StampShapeView.entry(face, 0)), "Pfeil")

func test_der_hochkante_rahmen_findet_jede_zelle_wieder() -> void:
	var span := StampShapeView.field_size(1.0)
	for shape: String in BossStamp.SHAPES:
		var face := _face(shape)
		var rects := StampShapeView.cell_rects(face, Rect2(Vector2.ZERO, span))
		for i in rects.size():
			var middle := rects[i].get_center()
			var share := Vector2(1.0 - middle.y / span.y, middle.x / span.x)
			assert_eq(StampShapeView.upright_cell_at(face, share), i, "%s Zelle %d" % [shape, i])
	assert_eq(StampShapeView.upright_cell_at(_face(BossStamp.PUNKT), Vector2(0.02, 0.02)), -1,
		"in der leeren Ecke liegt keine Zelle")

func test_die_backung_haengt_an_ladungen_und_stempel() -> void:
	var accent := Color.GREEN
	var a := StampNetOven.face_signature(_face(BossStamp.LINIE3, 3, 3), accent)
	assert_ne(a, StampNetOven.face_signature(_face(BossStamp.LINIE3, 3, 2), accent), "Ladungen")
	assert_ne(a, StampNetOven.face_signature(_face(BossStamp.WINKEL3, 3, 3), accent), "Form")
	var oven := StampNetOven.bake_face(_face(BossStamp.LINIE3), accent, DataCellView.CARRIER_PUNCH)
	add_child_autofree(oven)
	assert_eq(oven.size, StampNetOven.size_px(), "dasselbe Maß wie die alte Backung")
	assert_eq(oven.find_children("Stanzung*", "ColorRect", true, false).size(), 6,
		"die Lochkarte stanzt je Wert (+1, +2, +3)")

## Die SEELEN-KARTE: keine Zellen, mittig die Element-Kachel, eine Ladung.
func test_eine_seelen_karte_zeigt_ihre_kachel() -> void:
	var pack := Pack.essence_card(Essence.ARGON)
	var face := StampShapeView.face_of(pack)
	assert_eq(StampShapeView.soul_id(face), Essence.ARGON)
	assert_true((face["cells"] as Array).is_empty())
	assert_eq(int(face["charges_max"]), 1, "eine Ladung")
	assert_true(StampShapeView.has_content(face))
	assert_false(StampShapeView.has_content(StampShapeView.blank_face()))
	var tile := StampShapeView.soul_rect(_area())
	assert_true(StampShapeView.field_rect(_area()).encloses(tile), "die Kachel im Feld")
	assert_almost_eq(tile.get_center(), StampShapeView.field_rect(_area()).get_center(), Vector2.ONE * 0.01)
	var built := StampShapeView.build(face, CELL, Color.WHITE)
	add_child_autofree(built)
	var kachel := built.find_child("SoulTile", true, false)
	assert_not_null(kachel)
	assert_eq((kachel.find_child("Kuerzel", true, false) as Label).text,
		Essence.symbol_of(Essence.ARGON))
	assert_ne(StampNetOven.face_signature(face, Color.WHITE),
		StampNetOven.face_signature(StampShapeView.soul_face(Essence.OZONE), Color.WHITE),
		"jede Seele backt ihre eigene Fläche")
