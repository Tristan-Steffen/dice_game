extends GutTest
## Der STEMPEL (BossStamp): Formen-Katalog, Drehung, Abrollen über den Würfel, Wurf je Stufe.

const RING := [0, 1, 4, 5]

func _plain(list: Array) -> Array:
	var out := []
	for item in list:
		out.append(item)
	return out

func _sorted(list: Array) -> Array:
	var out := _plain(list)
	out.sort()
	return out

func _line(count: int) -> BossStamp:
	var stamp := BossStamp.new()
	stamp.shape_id = BossStamp.LINIE4
	for i in count:
		stamp.cells.append({"at": Vector2i(i, 0), "cell": StampNet.value_cell(1)})
	return stamp

## Die alte Rechnung auf dem FLACHEN Netz: je Zelle die Seite, leer = neben dem Kreuz.
func _flat_faces(stamp: BossStamp, anchor: Vector2i, turns: int) -> Array:
	var out := []
	for off in stamp.offsets(turns):
		var at := anchor + off
		if at.y < 0 or at.y >= DieNetView.NET_LAYOUT.size() or at.x < 0 or at.x >= DieNetView.NET_LAYOUT[at.y].size():
			return []
		var face: int = DieNetView.NET_LAYOUT[at.y][at.x]
		if face < 0:
			return []
		out.append(face)
	return out

func test_every_shape_fits_everywhere_on_the_cube() -> void:
	for shape: String in BossStamp.SHAPES:
		var stamp := BossStamp.make(shape, [])
		assert_eq(stamp.placements().size(), 24, "%s: sechs Seiten mal vier Drehungen" % shape)

func test_the_frames_match_the_drawn_net() -> void:
	var steps := {Vector2i(1, 0): 1, Vector2i(0, 1): 2, Vector2i(-1, 0): -1, Vector2i(0, -1): -2}
	for row in DieNetView.NET_LAYOUT.size():
		for col in DieNetView.NET_LAYOUT[row].size():
			var face: int = DieNetView.NET_LAYOUT[row][col]
			if face < 0:
				continue
			var frame: Array = BossStamp.FACE_FRAMES[face]
			for step: Vector2i in steps:
				var at := Vector2i(col, row) + step
				if at.y < 0 or at.y >= DieNetView.NET_LAYOUT.size() or at.x < 0 or at.x >= DieNetView.NET_LAYOUT[at.y].size():
					continue
				var neighbour: int = DieNetView.NET_LAYOUT[at.y][at.x]
				if neighbour < 0:
					continue
				var axis: Vector3i = frame[absi(int(steps[step]))]
				var normal: Vector3i = axis if int(steps[step]) > 0 else -axis
				assert_eq(BossStamp.face_of_normal(normal), neighbour, "Seite %d, Schritt %s" % [face, step])

func test_the_frames_match_the_die_definition() -> void:
	assert_eq(BossStamp.FACE_FRAMES.size(), 6)
	for face: int in BossStamp.FACE_FRAMES:
		var frame: Array = BossStamp.FACE_FRAMES[face]
		var n: Vector3i = frame[0]
		var r: Vector3i = frame[1]
		var d: Vector3i = frame[2]
		assert_eq(BossStamp.face_of_normal(-n), DieDefinition.opposite_face(face))
		var around := [BossStamp.face_of_normal(r), BossStamp.face_of_normal(-r),
			BossStamp.face_of_normal(d), BossStamp.face_of_normal(-d)]
		assert_eq(_sorted(around), _sorted(DieDefinition.adjacent_faces(face)), "Nachbarn von %d" % face)
		assert_eq(Vector3(d).cross(Vector3(r)), Vector3(n), "Händigkeit bleibt beim Abrollen")

func test_a_line_of_four_runs_round_the_ring() -> void:
	var line := _line(4)
	for face: int in RING:
		assert_eq(_sorted(line.faces_for(face, 0, 0)), RING, "waagerecht von Seite %d" % face)
		assert_eq(_sorted(line.faces_for(face, 3, 2)), RING)

func test_a_line_of_four_runs_over_top_and_bottom() -> void:
	assert_eq(_sorted(_line(4).faces_for(0, 0, 1)), [0, 2, 3, 5])
	assert_eq(_sorted(_line(4).faces_for(1, 1, 1)), [1, 2, 3, 4])

func test_a_t_piece_on_the_lid_hits_three_ring_faces() -> void:
	var t := BossStamp.make(BossStamp.T4, [])
	for turns in 4:
		var faces := t.faces_for(3, 1, turns)
		assert_eq(faces[1], 3, "die Mitte liegt auf dem Deckel")
		var rest := faces.duplicate()
		rest.erase(3)
		assert_eq(rest.size(), 3)
		for face in rest:
			assert_true(RING.has(face), "Seite %d gehört zum Ring" % face)

func test_no_placement_hits_a_face_twice() -> void:
	for shape: String in BossStamp.SHAPES:
		var stamp := BossStamp.make(shape, [])
		for face in 6:
			for cell in stamp.size():
				for turns in 4:
					var faces := stamp.faces_for(face, cell, turns)
					assert_eq(faces.size(), stamp.size())
					assert_eq(faces[cell], face, "der Anker liegt auf seiner Seite")
					var seen := {}
					for hit in faces:
						assert_false(seen.has(hit), "keine Seite doppelt")
						seen[hit] = true

func test_five_in_a_row_wraps_onto_itself() -> void:
	assert_true(_line(5).faces_for(0, 0, 0).is_empty(), "die fünfte Zelle träfe Seite 0 wieder")
	assert_true(_line(2).faces_for(7, 0, 0).is_empty(), "keine Seite 7")
	assert_true(_line(2).faces_for(0, 2, 0).is_empty(), "keine Zelle 2")

func test_every_flat_placement_stays_and_hits_the_same_faces() -> void:
	var checked := 0
	for shape: String in BossStamp.SHAPES:
		var stamp := BossStamp.make(shape, [])
		for turns in 4:
			for row in range(-3, 4):
				for col in range(-3, 5):
					var flat := _flat_faces(stamp, Vector2i(col, row), turns)
					if flat.is_empty():
						continue
					checked += 1
					assert_eq(_plain(stamp.faces_for(int(flat[0]), 0, turns)), flat,
						"%s gedreht %d an (%d, %d)" % [shape, turns, col, row])
	assert_gt(checked, 40)

func test_rotation_turns_clockwise_and_four_turns_return() -> void:
	var stamp := BossStamp.make(BossStamp.LINIE3, [])
	assert_eq(stamp.offsets(1), [Vector2i(0, 0), Vector2i(0, 1), Vector2i(0, 2)] as Array[Vector2i])
	assert_eq(stamp.offsets(4), stamp.offsets(0))
	var angle := BossStamp.make(BossStamp.WINKEL3, [])
	assert_eq(angle.offsets(1), [Vector2i(1, 0), Vector2i(0, 0), Vector2i(0, 1)] as Array[Vector2i])
	var turned := angle.rotated(1)
	assert_eq(turned.offsets(0), angle.offsets(1))

func test_the_roll_follows_the_recipes() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var specials := {DealClause.Tier.TWO: 0, DealClause.Tier.THREE: 0}
	var seconds := 0
	var rolls := 400
	for tier: int in [DealClause.Tier.ONE, DealClause.Tier.TWO, DealClause.Tier.THREE]:
		var recipe: Dictionary = BossStamp.STAMP_RECIPES[tier]
		for i in rolls:
			var stamp := BossStamp.roll(tier, 1.0, rng)
			assert_between(stamp.size(), recipe["cells"].x, recipe["cells"].y)
			assert_true(BossStamp.SIZE_SHAPES[stamp.size()].has(stamp.shape_id))
			assert_between(stamp.eye_total(), recipe["eyes"].x, recipe["eyes"].y)
			assert_lt(stamp.special_count(), stamp.size(), "mindestens eine Augen-Zelle")
			for c in stamp.size():
				var cell := stamp.cell_at(c)
				var kind := StampNet.kind_of(cell)
				if kind == StampNet.KIND_VALUE:
					assert_gt(int(cell["value"]), 0)
				else:
					assert_true((recipe["kinds"] as Dictionary).has(kind), "%s erlaubt auf Stufe %d" % [kind, tier])
			if tier == DealClause.Tier.ONE:
				assert_eq(stamp.special_count(), 0)
			elif stamp.size() >= 2:
				assert_gte(stamp.special_count(), 1, "ab zwei Zellen eine Sonder-Zelle sicher")
			else:
				assert_eq(stamp.special_count(), 0, "eine einzelne Zelle trägt die Augen")
			if tier == DealClause.Tier.THREE and stamp.special_count() >= 2:
				seconds += 1
			if tier != DealClause.Tier.ONE and stamp.special_count() > 0:
				specials[tier] += 1
	# Risiko: alle ab zwei Zellen (3 von 4 Größen); Knebel: ab drei Zellen mit 75 %.
	assert_between(float(specials[DealClause.Tier.TWO]) / rolls, 0.65, 0.85)
	assert_between(float(seconds) / rolls, 0.35, 0.55)

func test_every_size_appears() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	var sizes := {}
	for i in 300:
		sizes[BossStamp.roll(DealClause.Tier.THREE, 1.0, rng).size()] = true
	assert_eq(_sorted(sizes.keys()), [1, 2, 3, 4, 5], "der Knebel kennt eins bis fünf Zellen")

func test_a_veredelung_needs_a_material_to_find() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	var doped := 0
	for i in 400:
		var stamp := BossStamp.roll(DealClause.Tier.THREE, 1.0, rng, false)
		for c in stamp.size():
			assert_ne(StampNet.kind_of(stamp.cell_at(c)), StampNet.KIND_DOPE, "ohne Material keine Veredelung")
		stamp = BossStamp.roll(DealClause.Tier.THREE, 1.0, rng, true)
		for c in stamp.size():
			if StampNet.kind_of(stamp.cell_at(c)) == StampNet.KIND_DOPE:
				doped += 1
	assert_gt(doped, 0, "mit Material darf sie fallen")

func test_factors_and_pointers_appear_on_big_deals() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 13
	var kinds := {}
	for i in 400:
		var stamp := BossStamp.roll(DealClause.Tier.THREE, 1.0, rng)
		for c in stamp.size():
			kinds[StampNet.kind_of(stamp.cell_at(c))] = true
	assert_true(kinds.has(StampNet.KIND_FACTOR))
	assert_true(kinds.has(StampNet.KIND_POINTER))

func test_a_pointer_turns_with_the_stamp() -> void:
	var stamp := BossStamp.make(BossStamp.PAAR, [StampNet.value_cell(2), BossStamp.pointer_cell(Vector2i(1, 0))])
	for face in 6:
		for turns in 4:
			var faces := stamp.faces_for(face, 0, turns)
			var target := stamp.pointer_target(face, 0, turns, 1)
			assert_true(DieDefinition.adjacent_faces(faces[1]).has(target), "der Pfeil zeigt auf einen Nachbarn")
			assert_ne(target, faces[0], "geradeaus, nicht zurück")
	assert_eq(stamp.pointer_target(0, 0, 0, 0), -1, "Augen-Zellen zeigen nirgends hin")

func test_the_eyes_grow_with_the_frame() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	for i in 50:
		var stamp := BossStamp.roll(DealClause.Tier.ONE, 3.0, rng)
		assert_between(stamp.eye_total(), 9, 15)

func test_the_summary_and_view() -> void:
	var material := DieMaterial.all()[0]
	var stamp := BossStamp.make(BossStamp.LINIE3, [StampNet.value_cell(3), StampNet.value_cell(7),
		StampNet.material_cell(material.id)])
	assert_eq(stamp.summary(), "3 Zellen · +10 Augen · %s" % material.display_name)
	var view := stamp.view()
	assert_eq(int(view["size"]), 3)
	assert_eq((view["cells"] as Array)[2]["material"], material.id)
	assert_eq((view["cells"] as Array)[0]["value"], 3)
	assert_eq(BossStamp.make(BossStamp.PUNKT, [StampNet.dope_cell()]).summary(), "1 Zelle · Veredelung")
