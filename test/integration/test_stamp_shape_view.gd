extends GutTest
## Die FLÄCHE einer Karte als reine Daten (StampShapeView): Zellen samt Ladungen oder die Seele.

func _face(shape: String, charges := 3, left := 3) -> Dictionary:
	var cells: Array[Dictionary] = []
	for i in BossStamp.SHAPES[shape].size():
		cells.append(StampNet.value_cell(i + 1))
	return StampShapeView.face_from(BossStamp.make(shape, cells), left, charges)

func test_jede_form_traegt_ihre_zellen_und_ladungen() -> void:
	for shape: String in BossStamp.SHAPES:
		var face := _face(shape, 3, 2)
		assert_eq(StampShapeView.cell_count(face), BossStamp.SHAPES[shape].size(), shape)
		assert_eq(int(face["charges"]), 2, shape)
		assert_eq(int(face["charges_max"]), 3, shape)

func test_eine_karte_ohne_stempel_behaelt_ihr_zeichen() -> void:
	var ground := StampShapeView.face_of(Pack.catalyst(Pack.CATALYST_GROUND))
	assert_eq(StampShapeView.cell_count(ground), 1, "der Katalysator ist ein Punkt")
	assert_eq(StampNet.kind_of(StampShapeView.entry(ground, 0)), StampShapeView.KIND_CATALYST)
	assert_eq(int(ground["charges_max"]), 1, "mit einer Ladung")

func test_eine_regal_karte_zeigt_ihren_stempel() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var pack := Pack.tiered(Pack.material_pack(rng), Pack.TIER_KOLOSSAL, rng)
	var face := StampShapeView.face_of(pack)
	assert_eq(StampShapeView.cell_count(face), pack.stamp.size())
	assert_eq(int(face["charges"]), pack.charges)
	assert_eq(int(face["charges_max"]), pack.charges_max)

## Die SEELEN-KARTE: keine Zellen, die Seele, eine Ladung.
func test_eine_seelen_karte_traegt_ihre_seele() -> void:
	var pack := Pack.essence_card(Essence.ARGON)
	var face := StampShapeView.face_of(pack)
	assert_eq(StampShapeView.soul_id(face), Essence.ARGON)
	assert_true((face["cells"] as Array).is_empty())
	assert_eq(int(face["charges_max"]), 1, "eine Ladung")
	assert_true(StampShapeView.has_content(face))
	assert_false(StampShapeView.has_content(StampShapeView.blank_face()))
