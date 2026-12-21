extends GutTest
## Würfelnetz (DieNetView): Kreuz-Layout, Materialfarben, Kanten-Rahmen,
## Gold-Rahmen der oben liegenden Seite und die Erklärzeilen.

func _def_with_materials() -> DieDefinition:
	var def := DieDefinition.new()
	def.faces = [1, 2, 3, 4, 5, 6]
	def.materials = [DieMaterial.AMBER, "", DieMaterial.AMBER, "", DieMaterial.RUBY, ""]
	def.essence_id = Essence.NEON
	return def

## Eine Seiten-Zelle ist eine PLATTE mit ihrer Ziffer darin - so bleibt sie bei
## jeder Größe quadratisch (ein Label als Zelle klemmt sich an seiner Schrift hoch).
func _cells(net: Control) -> Array:
	var cells := []
	for child in net.get_children():
		if child is Panel and child.get_child_count() >= 1 \
				and child.get_child(0) is Label:
			cells.append(child)
	return cells

func _digit(cell: Control) -> String:
	return (cell.get_child(0) as Label).text

## Die Ziffer liegt über den Terrassen der Zelle.
func test_die_ziffer_liegt_oben() -> void:
	var net := DieNetView.build(_def_with_materials(), -1, 40.0)
	add_child_autofree(net)
	for cell in _cells(net):
		assert_eq((cell.get_child(0) as Label).z_index, 1, "die Ziffer zeichnet zuletzt")

func test_net_zeigt_alle_sechs_seiten_im_kreuz() -> void:
	var def := _def_with_materials()
	var net := DieNetView.build(def, -1, 40.0)
	add_child_autofree(net)
	var cells := _cells(net)
	assert_eq(cells.size(), 6, "6 Seiten-Zellen")
	# Jede Zelle trägt den Wert ihres Face-Index laut NET_LAYOUT.
	var texts := []
	for cell in cells:
		texts.append(_digit(cell))
	texts.sort()
	assert_eq(texts, ["1", "2", "3", "4", "5", "6"], "alle Seitenwerte einmal")

func test_zellfarben_folgen_material_und_kanten() -> void:
	var def := _def_with_materials()
	var net := DieNetView.build(def, -1, 40.0)
	add_child_autofree(net)
	var amber := DieMaterial.tint_for(DieMaterial.AMBER)
	var glow := Essence.glow_for(Essence.NEON)
	var amber_cells := 0
	for cell in _cells(net):
		var box: StyleBoxFlat = cell.get_theme_stylebox("panel")
		if box.bg_color == amber:
			amber_cells += 1
		assert_eq(box.border_color, glow, "das Essenzglühen färbt jeden Zellrahmen")
	assert_eq(amber_cells, 2, "zwei Bernstein-Seiten")

func test_gold_rahmen_markiert_oben_liegende_seite() -> void:
	var def := _def_with_materials()
	var net := DieNetView.build(def, 3, 40.0)
	add_child_autofree(net)
	assert_eq(_up_frames(net).size(), 1, "genau ein Oben-Rahmen")
	# Ohne up_face kein Rahmen (der gedrehte Kanten-Chip zählt nicht).
	var bare := DieNetView.build(def, -1, 40.0)
	add_child_autofree(bare)
	assert_eq(_up_frames(bare).size(), 0, "kein Rahmen ohne up_face")

## Oben-Rahmen = ungedrehte, LEERE Panels (der Kanten-Chip ist um 45° gedreht, und
## eine Seiten-Zelle trägt ihre Ziffer als Kind).
func _up_frames(net: Control) -> Array:
	var frames := []
	for child in net.get_children():
		if child is Panel and is_equal_approx(child.rotation, 0.0) \
				and child.get_child_count() == 0:
			frames.append(child)
	return frames

func test_face_at_findet_zellen_kanten_chip_und_luecken() -> void:
	var cell := 40.0
	var step := cell * (1.0 + DieNetView.GAP_FACTOR)
	# Zellmitten: (Spalte 1, Zeile 0) = OBEN = Face 3; Mittelzeile 0..3 = 1,0,4,5.
	assert_eq(DieNetView.face_at(Vector2(step + cell / 2.0, cell / 2.0), cell), 3)
	assert_eq(DieNetView.face_at(Vector2(cell / 2.0, step + cell / 2.0), cell), 1)
	assert_eq(DieNetView.face_at(Vector2(3.0 * step + cell / 2.0, step + cell / 2.0), cell), 5)
	# Obere linke Kreuz-Ecke = Kanten-Chip.
	assert_eq(DieNetView.face_at(Vector2(cell / 2.0, cell / 2.0), cell), DieNetView.EDGE)
	# Andere leere Kreuz-Ecke, Lücke zwischen Zellen, außerhalb.
	assert_eq(DieNetView.face_at(Vector2(2.0 * step + cell / 2.0, cell / 2.0), cell), -1)
	assert_eq(DieNetView.face_at(Vector2(cell + cell * 0.05, step + cell / 2.0), cell), -1)
	assert_eq(DieNetView.face_at(Vector2(-5.0, 10.0), cell), -1)

func test_kanten_chip_traegt_die_kanten_materialfarbe() -> void:
	var def := _def_with_materials()  # essence_id = Neon
	var net := DieNetView.build(def, -1, 40.0)
	add_child_autofree(net)
	# Der Kanten-Chip ist eine GEDREHTE Raute - die Seiten-Zellen stehen gerade.
	var chip: Panel = null
	for child in net.get_children():
		if child is Panel and not is_equal_approx(child.rotation, 0.0):
			chip = child
	assert_not_null(chip, "Essenz-Chip als gedrehte Raute vorhanden")
	var box: StyleBoxFlat = chip.get_theme_stylebox("panel")
	assert_eq(box.bg_color, Essence.glow_for(Essence.NEON), "Chip im Essenzglühen")


func test_ohne_zeiger_keine_pfeile() -> void:
	var net := DieNetView.build(DieDefinition.new(), -1, 40.0)
	add_child_autofree(net)
	for child in net.get_children():
		assert_false(child is DieNetView.PointerArrow, "kein Pfeil ohne Pointer")

# --- Sättigung: Stufen-Plakette in der Zellecke ----------------------------------

func _terraces(net: Node) -> Array:
	return net.find_children("Terrassen", "", true, false).filter(func(n): return n is TerraceMark)

func test_gehobene_seiten_tragen_ihre_terrassen() -> void:
	var def := _def_with_materials()
	def.levels[0] = 2
	def.levels[4] = 3
	var net := DieNetView.build(def, -1, 40.0)
	add_child_autofree(net)
	var marks := _terraces(net)
	assert_eq(marks.size(), 2, "je gehobener Seite eine Marke")
	var levels := marks.map(func(m): return (m as TerraceMark).level)
	levels.sort()
	assert_eq(levels, [2, 3], "die Marke zählt die Stufe ab")

func test_stufe_eins_bleibt_flach() -> void:
	var def := _def_with_materials()
	var net := DieNetView.build(def, -1, 40.0)
	add_child_autofree(net)
	assert_eq(_terraces(net).size(), 0)

func test_die_terrassen_liegen_in_ihrer_zelle_unter_der_ziffer() -> void:
	var def := _def_with_materials()
	def.levels[4] = 3  # Rubin
	for cell: float in [17.0, 40.0]:
		var net := DieNetView.build(def, -1, cell)
		add_child_autofree(net)
		var mark: TerraceMark = _terraces(net)[0]
		var chip := mark.get_parent() as Panel
		assert_eq((chip.get_child(0) as Label).z_index, 1, "die Ziffer liegt darüber")
		assert_true(Rect2(Vector2.ZERO, chip.size).encloses(Rect2(mark.position, mark.size)))
		assert_eq(mark.colors, DieMaterial.ruby().tints, "in den Farben der Stufen")

# --- Sättigung im Netz --------------------------------------------------------------

func _cell_for(net: Control, value: String) -> Panel:
	for cell in _cells(net):
		if _digit(cell) == value:
			return cell
	return null

func test_die_zelle_traegt_stufe_eins_und_die_terrasse_den_rest() -> void:
	var def := _def_with_materials()
	def.raise(0)  # Bernstein II
	var net := DieNetView.build(def, -1, 40.0)
	add_child_autofree(net)
	var box: StyleBoxFlat = _cell_for(net, "1").get_theme_stylebox("panel")
	assert_eq(box.bg_color, DieMaterial.tint_for(DieMaterial.AMBER), "der Grund bleibt Stufe 1")
	assert_eq((_terraces(_cell_for(net, "1"))[0] as TerraceMark).level, 2)
	assert_eq(_terraces(_cell_for(net, "3")).size(), 0)

# --- Jede Seiten-Zelle ist ein QUADRAT --------------------------------------------
# Vorher war die Zelle selbst ein Label: sein MINDESTMASS (Theme-Schrift, gesetzt
# bevor der eigene Grad stand) klemmte sie hochkant - am echten Gruben-Glas gemessen
# 12,82 breit gegen 23,00 hoch. Jetzt traegt eine Platte das Mass.

func test_jede_seiten_zelle_ist_quadratisch() -> void:
	var def := _def_with_materials()
	for cell_size in [8.0, 12.82, 17.0, 24.0, 40.0]:
		var net := DieNetView.build(def, -1, cell_size)
		add_child_autofree(net)
		await wait_frames(2)
		var cells := _cells(net)
		assert_eq(cells.size(), 6, "sechs Zellen bei %.2f" % cell_size)
		for cell in cells:
			assert_almost_eq(cell.size.x, cell_size, 0.01,
				"Zellbreite bei %.2f" % cell_size)
			assert_almost_eq(cell.size.y, cell_size, 0.01,
				"Zellhoehe bei %.2f - eine Seiten-Zelle ist ein QUADRAT" % cell_size)

func test_das_gebaute_netz_bleibt_in_seinem_gemeldeten_mass() -> void:
	var def := _def_with_materials()
	for cell_size in [12.82, 40.0]:
		var net := DieNetView.build(def, -1, cell_size)
		add_child_autofree(net)
		await wait_frames(2)
		var span := DieNetView.net_size(cell_size)
		for child in net.get_children():
			var control := child as Control
			if control == null:
				continue
			assert_lte(control.position.y + control.size.y, span.y + 0.01,
				"nichts steht unter dem Netz hinaus (Zelle %.2f)" % cell_size)

func test_der_schriftgrad_der_ziffer_passt_in_ihre_zelle() -> void:
	# Der Grad ist gedeckelt, damit die Ziffer nicht groesser wird als ihr Quadrat.
	assert_lte(float(DieNetView.face_font_size(12.82)) * 1.5, 12.82 + 0.01)
	assert_eq(DieNetView.face_font_size(40.0), 20, "sonst gilt die halbe Zelle")
