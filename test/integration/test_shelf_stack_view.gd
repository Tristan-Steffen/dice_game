extends GutTest
## Das SORTEN-MAGAZIN: VIER TRAYS nebeneinander, je Sorte einer in eigenem Schacht, alle
## gleich hoch. Jeder ist ein UMLAUFREGAL: je Reihe eine Lamelle, die am Ende über die Achse
## in den Schacht kippt; die Karten sind Kinder des Faches ihres Trays und folgen ihrer
## Lamelle. Keine Karte ragt je über die Tischkante; Lamellen und Plätze tragen den Lack der Walze.

## Die Grube in Welt: x quer (Bild-hoch, ZWEI Reihen), y längs (Bild-breit, VIER Spalten
## zu je zwei Karten nebeneinander).
const SPAN := Vector2(8.6, 50.0)
const SCALE := PackDrawerView.CASSETTE_SCALE
## Die Invariante der Wurzel: nichts liegt höher als das im Tisch.
const RIM_LIMIT := -0.11
const COLUMNS := PackDrawerView.COLUMNS

var stack: ShelfStackView

func before_each() -> void:
	stack = ShelfStackView.new()
	add_child_autofree(stack)
	stack.setup(Vector3.ZERO, SPAN, SCALE)

## Leere Plätze für so viele Karten (zwei Reihen = vier Plätze).
func _empties(count: int) -> Array[Color]:
	var tints: Array[Color] = []
	for i in count:
		tints.append(ShelfStackView.BAY_EMPTY)
	return tints

func _column_node(column: int) -> Node3D:
	return stack.get_node("Spalte%d" % (column + 1)) as Node3D

func _cell(column: int, x: float) -> DataCellView:
	var cell := DataCellView.new()
	add_child_autofree(cell)
	cell.setup(String(Pack.SHELF_ORDER[column]))
	cell.global_position = Vector3(x, stack.card_seat(column), stack.slot_z(column))
	stack.host_card(cell, column)
	return cell

# --- Spalten und Höhe ----------------------------------------------------------------

func test_vier_spalten_eine_je_sorte() -> void:
	assert_eq(stack.column_count(), Pack.SHELF_ORDER.size())
	for column in COLUMNS:
		assert_not_null(_column_node(column), "Spalte %d steht" % (column + 1))
		assert_ne(stack.fach(column), stack.fach((column + 1) % COLUMNS),
			"jede hat ihr eigenes Fach")

func test_alle_spalten_liegen_gleich_hoch() -> void:
	for column in COLUMNS:
		assert_almost_eq(_column_node(column).position.y, -ShelfStackView.read_drop(SCALE),
			0.0001)
		assert_almost_eq(stack.card_seat(column), stack.card_seat(0), 0.0001)

## Spalte 1 liegt Bild-links (Welt -Z), die nächste rechts daneben.
func test_die_spalten_laufen_von_links_nach_rechts() -> void:
	for column in range(1, COLUMNS):
		assert_gt(stack.lane_z(column), stack.lane_z(column - 1))

func test_das_magazin_ist_flach() -> void:
	assert_almost_eq(ShelfStackView.stack_depth(SCALE),
		ShelfStackView.read_drop(SCALE) + ShelfStackView.PLATE, 0.0001)
	assert_lt(ShelfStackView.stack_depth(SCALE), 1.0, "unter einer Welteinheit tief")

## GEMELDET liegen die Trays auf den genannten Mitten; ihre Platte ist genau ihre Grube.
func test_die_platte_ist_die_grube() -> void:
	var lanes: Array[Vector2] = [Vector2(-9.9, 5.7), Vector2(-3.3, 5.7),
		Vector2(3.3, 5.7), Vector2(9.9, 5.7)]
	stack.setup(Vector3.ZERO, Vector2(SPAN.x, 25.5), SCALE, lanes)
	assert_almost_eq(stack.lane_width(1), 5.7, 0.0001, "die gemeldete Breite")
	for column in COLUMNS:
		assert_almost_eq(stack.plate_bounds(column).x, lanes[column].x - 2.85, 0.0001)
		assert_almost_eq(stack.plate_bounds(column).y, lanes[column].x + 2.85, 0.0001)
	# Fest steht nur die Platte unter der Schiene; die Plätze trägt die Lamelle.
	var plate := stack.get_node("Spalte2/Platte") as MeshInstance3D
	assert_almost_eq((plate.mesh as BoxMesh).size.z, stack.rail_width(1), 0.0001)
	assert_almost_eq(plate.position.z, stack.rail_z(1), 0.0001)
	var own := stack.get_node("Spalte2/Lamellen/Lamelle0/Platte") as MeshInstance3D
	assert_almost_eq((own.mesh as BoxMesh).size.z, stack.slot_width(1), 0.0001)

func test_ohne_meldung_gleiche_streifen() -> void:
	assert_almost_eq(stack.lane_width(), SPAN.y / float(COLUMNS), 0.0001)
	assert_almost_eq(stack.rail_width(), stack.lane_width() * PackDrawerView.RAIL_SHARE,
		0.0001, "und die Schiene nimmt den Anteil, den auch das Fenster freihält")
	assert_almost_eq(stack.slot_z(0) + stack.slot_width(0) * 0.5,
		stack.rail_z(0) - stack.rail_width(0) * 0.5, 0.0001, "die Plätze enden an der Schiene")

# --- Die Invariante: nichts über der Tischkante ------------------------------------

func test_keine_karte_ragt_ueber_die_tischkante() -> void:
	for column in COLUMNS:
		assert_lte(stack.card_top(column), RIM_LIMIT)
		assert_gt(stack.card_top(column), RIM_LIMIT - DataCellView.lying_over(SCALE))

func test_die_karte_liegt_auf_der_trittflaeche() -> void:
	assert_almost_eq(stack.card_seat(0), stack.tray_top(0) + ShelfStackView.PROUD, 0.0001)
	assert_almost_eq(stack.card_top(0) - stack.card_seat(0),
		DataCellView.lying_over(SCALE), 0.0001)

func test_der_griff_zieht_die_karte_ueber_die_kante() -> void:
	var lift := ShelfStackView.hover_lift(SCALE) * DataCellView.STAND_HEIGHT * SCALE
	assert_gt(stack.card_top(0) + lift, 0.0, "gegriffen steht sie über dem Glas")

# --- Die Karten sind Kinder ihres Faches -------------------------------------------

func test_sie_meldet_ob_eine_karte_schon_liegt() -> void:
	var cell := Node3D.new()
	add_child_autofree(cell)
	var at := Vector3(2.0, stack.card_seat(0), stack.slot_z(0))
	assert_false(stack.seated(cell, 0, at), "noch gehört sie nicht dazu")
	cell.global_position = at
	stack.host_card(cell, 0)
	assert_eq(cell.get_parent().name, "Fach")
	assert_almost_eq(cell.position.y, ShelfStackView.PROUD, 0.0001)
	assert_true(stack.seated(cell, 0, at))
	assert_false(stack.seated(cell, 2, at), "und nur in IHRER Spalte")
	assert_false(stack.seated(cell, 0, at + Vector3(1.0, 0.0, 0.0)))

func test_der_umzug_behaelt_den_weltplatz() -> void:
	var cell := Node3D.new()
	add_child_autofree(cell)
	cell.global_position = Vector3(1.0, -2.0, 3.0)
	stack.host_card(cell, 3)
	var host := Node3D.new()
	add_child_autofree(host)
	var at := cell.global_position
	ShelfStackView.rehost(cell, host)
	assert_eq(cell.get_parent(), host)
	assert_almost_eq(cell.global_position.x, at.x, 0.0001)
	assert_almost_eq(cell.global_position.z, at.z, 0.0001)

# --- DIE KIPP-FUNKTION ------------------------------------------------------------------

const PITCH := SPAN.x / 2.0
const HALF := SPAN.x * 0.5
const TOP := 0.54

## Die vier Ecken der flachen Lamelle mit der Mitte x im Seitenschnitt (x, y).
func _corners(x: float) -> Array[Vector3]:
	var out: Array[Vector3] = []
	for dx: float in [-PITCH * 0.5, PITCH * 0.5]:
		for y: float in [-ShelfStackView.PLATE, TOP]:
			out.append(Vector3(x + dx, y, 0.0))
	return out

func _posed(x: float) -> Array[Vector3]:
	var pose := ShelfStackView.lamella_pose(x, HALF, PITCH, TOP)
	var out: Array[Vector3] = []
	for corner in _corners(x):
		out.append((pose["transform"] as Transform3D) * corner)
	return out

func test_im_fenster_liegt_die_lamelle_exakt_flach() -> void:
	for x: float in [PITCH * 0.5, -PITCH * 0.5, 0.0, HALF - PITCH * 0.5]:
		var pose := ShelfStackView.lamella_pose(x, HALF, PITCH, TOP)
		assert_eq(int(pose["state"]), ShelfStackView.LAM_FLAT, "x = %.2f" % x)
		assert_eq(pose["transform"], Transform3D.IDENTITY)

func test_am_ende_kippt_sie_und_jenseits_ist_sie_fort() -> void:
	var tip := ShelfStackView.lamella_pose(PITCH * 0.5 + PITCH * 0.4, HALF, PITCH, TOP)
	assert_eq(int(tip["state"]), ShelfStackView.LAM_TIP)
	assert_gt(float(tip["angle"]), 0.3)
	assert_lt(float(tip["angle"]), PI * 0.5)
	var hang := ShelfStackView.lamella_pose(PITCH * 1.5 + PITCH * 0.4, HALF, PITCH, TOP)
	assert_eq(int(hang["state"]), ShelfStackView.LAM_HANG)
	assert_almost_eq(float(hang["angle"]), PI * 0.5, 0.0001, "sie hängt senkrecht")
	var gone := ShelfStackView.lamella_pose(PITCH * 2.5 + PITCH * 0.1, HALF, PITCH, TOP)
	assert_eq(int(gone["state"]), ShelfStackView.LAM_GONE)

## Oben wie unten dieselbe Bewegung, gespiegelt.
func test_die_kippung_ist_symmetrisch() -> void:
	for share: float in [0.1, 0.5, 0.9, 1.3, 1.8]:
		var x := PITCH * 0.5 + PITCH * share
		var up := _posed(x)
		var down := _posed(-x)
		for i in up.size():
			var mirrored := Vector3(-up[i].x, up[i].y, up[i].z)
			var hit := false
			for p in down:
				hit = hit or p.distance_to(mirrored) < 0.0001
			assert_true(hit, "Anteil %.1f, Ecke %d gespiegelt" % [share, i])

## Stetig über den Versatz: kein Sprung zwischen Flach, Kippen und Hängen.
func test_die_kippung_ist_stetig_und_steigt_nie() -> void:
	var step := PITCH / 400.0
	var x := 0.0
	var last := _posed(x)
	while x < PITCH * 2.4:
		x += step
		var now := _posed(x)
		for i in now.size():
			assert_lt(now[i].distance_to(last[i]), 0.08, "bei x = %.3f" % x)
			assert_lte(now[i].y, TOP + 0.0001, "nichts steigt über die Oberkante")
		last = now

## Ihr Ende reicht nur knapp über die Kante - so weit steht die Schachtwand dahinter.
func test_sie_reicht_nur_knapp_ueber_die_kante() -> void:
	var reach := ShelfStackView.tip_reach(PITCH)
	assert_lt(reach, PITCH * 0.1)
	var x := PITCH * 0.5
	while x < PITCH * 2.5:
		for p in _posed(x):
			assert_lte(p.x, HALF + reach + 0.001, "bei x = %.2f" % x)
		x += PITCH / 50.0
	assert_gt(ShelfStackView.shaft_setback(PITCH), reach)
	assert_gt(ShelfStackView.shaft_depth(SCALE, PITCH),
		PITCH + ShelfStackView.deck_drop(SCALE), "der Schacht faßt die hängende Lamelle")

# --- Die KARTE folgt ihrer Lamelle ------------------------------------------------------

func test_die_karte_kippt_mit_und_ist_erst_unten_weggesteckt() -> void:
	var cell := _cell(0, -PITCH * 0.5)
	assert_eq(cell.carry(), Transform3D.IDENTITY, "im Fenster liegt sie flach")
	assert_false(cell.tucked())
	assert_true(stack.card_flat(cell))
	stack.drag_scroll(0, -PITCH * 0.4)
	assert_ne(cell.carry(), Transform3D.IDENTITY, "sie kippt mit ihrer Lamelle")
	assert_false(cell.tucked(), "und bleibt dabei sichtbar")
	assert_false(stack.card_flat(cell), "kippend ist sie nicht greifbar")
	stack.drag_scroll(0, -PITCH * 1.6)
	assert_false(cell.tucked(), "auch hängend noch")
	stack.drag_scroll(0, -PITCH * 2.2)
	assert_true(cell.tucked(), "ganz unten ist sie weggesteckt")
	assert_true(cell.visible, "visible gehört dem Sitz-Schreiber")
	stack.drag_scroll(0, 0.0)
	assert_false(cell.tucked(), "und kommt zurück")
	assert_eq(cell.carry(), Transform3D.IDENTITY)

## Der Körper liegt genau auf seiner Lamelle (Ursprung der Karte durch das Band geführt).
func test_der_koerper_folgt_der_lamelle() -> void:
	var cell := _cell(0, -PITCH * 0.5)
	stack.drag_scroll(0, -PITCH * 0.3)
	var flat := stack.scroll_offset(0) - PITCH * 0.5
	var pose := stack.pose_at(0, flat)
	var column := stack.get_node("Spalte1") as Node3D
	var expected := column.global_transform * (pose["transform"] as Transform3D) \
		* Vector3(flat, ShelfStackView.PROUD, stack.slot_z(0))
	var body := cell.global_transform * (cell.carry() * Vector3.ZERO)
	assert_almost_eq(body.distance_to(expected), 0.0, 0.001)

func test_wer_das_fach_verlaesst_liegt_flach_und_offen() -> void:
	var cell := _cell(0, -PITCH * 0.5)
	stack.drag_scroll(0, -PITCH * 0.5)
	ShelfStackView.rehost(cell, self)
	assert_false(cell.tucked(), "auf dem Weg zur Walze ist sie sichtbar")
	assert_eq(cell.carry(), Transform3D.IDENTITY)

# --- Die LAMELLEN und ACHSEN -----------------------------------------------------------

## Die Lichtkante des Platzes (Reihe, Querplatz) und ihr Ruhelicht.
func _strip(column: int, row: int, across: int) -> StandardMaterial3D:
	var band := stack.get_node("Spalte%d/Lamellen" % (column + 1))
	for i in band.get_child_count():
		if stack.lamella_row(column, i) == row:
			return stack.strip_material(column, i, across)
	return null

func _empty_strip(column: int) -> Color:
	var tint := MagazinTrayDress.tint(column)
	var e := MagazinTrayDress.STRIP_EMPTY
	return Color(tint.r * e, tint.g * e, tint.b * e, 1.0)

func _lamella_of(column: int, row: int) -> Node3D:
	var band := stack.get_node("Spalte%d/Lamellen" % (column + 1))
	for i in band.get_child_count():
		if stack.lamella_row(column, i) == row:
			return band.get_child(i) as Node3D
	return null

func test_jeder_tray_hat_zwei_achsen_und_keine_taschen() -> void:
	for column in COLUMNS:
		for end in ["AchseOben", "AchseUnten"]:
			var path := "Spalte%d/%s/Rad/" % [column + 1, end]
			assert_not_null(stack.get_node_or_null(path + "Welle"), path)
			assert_not_null(stack.get_node_or_null(path + "Kettenrad1"), path)
	assert_null(stack.get_node_or_null("Wandtaschen"), "die Wandtaschen sind gestorben")
	var top := stack.get_node("Spalte1/AchseOben") as Node3D
	assert_gt(top.position.x, 0.0, "oben an der Kante")
	var wheel := stack.get_node("Spalte1/AchseOben/Rad") as Node3D
	var rest := wheel.rotation.z
	stack.drag_scroll(0, 0.5)
	assert_ne(wheel.rotation.z, rest, "die Räder drehen mit dem Band")

## Über die Enden hinaus kommen LEERE Lamellen herauf.
func test_ueber_das_ende_kommen_leere_lamellen() -> void:
	var tints := _empties(4)
	tints[0] = Color.RED
	stack.set_bay_tints(0, tints)
	stack.drag_scroll(0, -PITCH * 0.6)
	var above := _lamella_of(0, -1)
	assert_not_null(above, "über Reihe 0 läuft eine Lamelle herein")
	assert_true(above.visible)
	assert_eq(_strip(0, -1, 0).albedo_color, _empty_strip(0), "sie ist leer")

# --- Die FASSUNG und die LICHTLEISTE -------------------------------------------------

## Jeder Tray trägt seine Fassung auf dem Filz, und sie bleibt niedrig.
func test_jeder_tray_hat_seine_niedrige_fassung() -> void:
	for column in COLUMNS:
		var frame := stack.get_node("Fassung%d" % (column + 1)) as Node3D
		assert_not_null(frame, "Tray %d trägt seine Fassung" % (column + 1))
		assert_almost_eq(frame.position.z, stack.lane_z(column), 0.0001)
		for node in frame.find_children("*", "MeshInstance3D", true, false):
			var mesh := node as MeshInstance3D
			var box := mesh.global_transform * mesh.get_aabb()
			assert_lte(box.end.y, PackPitView.RIM_H + 0.001, "%s bleibt niedrig" % mesh.name)

## Fassung und Leiste sind Lack mit Stahl-Fase; der Schmuck der alten Geräte ist gestorben.
func test_die_fassung_ist_lack_mit_stahlfase() -> void:
	for column in COLUMNS:
		var frame := stack.get_node("Fassung%d" % (column + 1)) as Node3D
		assert_eq((frame.get_node("FassungOben") as MeshInstance3D).material_override,
			MagazinTrayDress.lacquer(), "Tray %d in Lack" % column)
		assert_eq((frame.get_node("Leiste") as MeshInstance3D).material_override,
			MagazinTrayDress.lacquer())
		for part in ["FaseX0", "FaseZ1", "Lichtlinie", "Aufschrift"]:
			assert_not_null(frame.get_node_or_null(part), "Tray %d: %s" % [column, part])
		for dead in ["HaarlinieX0", "Ziffer0_0", "Wickeldorn0", "Tonkopf", "WulstX0", "Einlage",
				"Kontakt0", "Bolzen0", "Ecke11"]:
			assert_null(frame.get_node_or_null(dead), "Tray %d: %s ist gestorben" % [column, dead])

## Rechts auf der Leiste das Gerät-Detail der Sorte, flach auf dem Lack und rechts der Mitte.
func test_die_leiste_traegt_das_geraet_ihrer_sorte() -> void:
	var signs := ["LeistenLoch9", "LeistenKristall", "LeistenStein2", "LeistenKontakt9"]
	for column in COLUMNS:
		var frame := stack.get_node("Fassung%d" % (column + 1)) as Node3D
		for other in COLUMNS:
			assert_eq(frame.get_node_or_null(signs[other]) != null, other == column,
				"Tray %d, %s" % [column, signs[other]])
		var detail := frame.get_node(signs[column]) as MeshInstance3D
		var leiste := frame.get_node("Leiste") as MeshInstance3D
		assert_gt(detail.position.z, 0.0, "Tray %d: rechts der Mitte" % column)
		var box := detail.transform * detail.get_aabb()
		var bar := leiste.transform * leiste.get_aabb()
		assert_gte(box.position.y, bar.end.y - 0.0001, "auf der Leiste")
		assert_lt(box.end.z, bar.end.z, "und auf ihr")
	var rune := stack.get_node("Fassung3/LeistenZeichen0") as MeshInstance3D
	assert_not_null(rune, "auf jedem Stein ein Futhark-Zeichen")
	assert_gt((rune.material_override as StandardMaterial3D).albedo_color.get_luminance(), 0.0)

## Die Lichtlinie der Grube in der Sortenfarbe bleibt unter der Bloom-Schwelle; die Wand ist dunkel.
func test_die_grube_hat_eine_lichtlinie_in_der_sorte() -> void:
	for column in COLUMNS:
		var glow := MagazinTrayDress.glow_color(column) * PackPitView.GLOW_ENERGY
		assert_lt(maxf(glow.r, maxf(glow.g, glow.b)), 0.95, "Tray %d" % column)
		assert_eq(MagazinTrayDress.wall_color(column), MagazinTrayDress.wall_color(0))

## Die Leiste liegt UNTEN vor dem Loch, nennt Name und Zähler; hervorgehoben leuchten Linie
## und Schrift heller.
func test_die_lichtleiste_nennt_sorte_und_zaehler() -> void:
	for column in COLUMNS:
		var bar := stack.get_node("Fassung%d/Leiste" % (column + 1)) as MeshInstance3D
		var bb := bar.global_transform * bar.get_aabb()
		assert_lt(bb.end.x, -SPAN.x * 0.5, "unter dem Loch, nicht darin")
	stack.set_bar(1, "Material 5")
	var label := stack.get_node("Fassung2/Aufschrift") as Label3D
	assert_eq(label.text, "Material 5")
	assert_eq(stack.bar_text(1), "Material 5")
	assert_eq(label.modulate, MagazinTrayDress.tint(1), "in der Sortenfarbe")
	var rest := stack.bar_energy(1)
	stack.set_highlight(1)
	assert_eq(stack.highlighted(), 1)
	assert_gt(stack.bar_energy(1), rest, "hervorgehoben leuchtet sie heller")
	assert_gt(label.modulate.get_luminance(), MagazinTrayDress.tint(1).get_luminance())
	assert_almost_eq(stack.bar_energy(0), rest, 0.0001, "die anderen nicht")
	stack.set_highlight(-1)
	assert_almost_eq(stack.bar_energy(1), rest, 0.0001)

# --- Die MULDEN -------------------------------------------------------------------------

## Je Reihe ein Stück, darin ACROSS Mulden nebeneinander; Platz i ist Reihe i / ACROSS,
## Querplatz i % ACROSS. Jede trägt die Seite ihrer Sorte, ohne Sortenwort.
func test_je_platz_eine_mulde_mit_der_seite_seiner_sorte() -> void:
	var tints: Array[Color] = [PackDrawerView.COLORS[Engraving.CATEGORY_DICE],
		ShelfStackView.BAY_EMPTY, ShelfStackView.BAY_EMPTY,
		PackDrawerView.COLORS[Engraving.CATEGORY_DICE]]
	stack.set_bay_tints(2, tints)
	assert_eq(stack.bay_count(2), 4)
	assert_eq(stack.bay_tint(2, 0), tints[0])
	assert_eq(stack.bay_tint(2, 1), ShelfStackView.BAY_EMPTY, "leer ist stumpf")
	var first := _lamella_of(2, 0)
	var second := _lamella_of(2, 1)
	assert_gt(first.position.x, second.position.x, "Reihe 0 liegt oben")
	for part in ["Saum", "Boden", "Seitenbild0", "Lichtkante"]:
		assert_not_null(first.get_node_or_null("Platz0/" + part), part)
		assert_not_null(first.get_node_or_null("Platz1/" + part), part)
	assert_null(first.get_node_or_null("Platz0/Sortenwort"), "die Leiste nennt die Sorte")
	assert_gt((first.get_node("Platz1") as Node3D).position.z,
		(first.get_node("Platz0") as Node3D).position.z, "Querplatz 1 rechts daneben")
	assert_gt(_strip(2, 0, 0).albedo_color.get_luminance(),
		_strip(2, 0, 1).albedo_color.get_luminance())
	assert_eq(_strip(2, 1, 1).albedo_color, _strip(2, 0, 0).albedo_color,
		"Platz 3: zweite Reihe, rechts")

## Der Umriß ist der der Walze, ihre Gravur nur leiser; jede Sorte trägt ihren Takt.
func test_die_seite_ist_die_der_walze() -> void:
	var counts := {}
	for column in COLUMNS:
		var place := _lamella_of(column, 0).get_node("Platz0") as Node3D
		var strip := place.get_node("Lichtkante") as MeshInstance3D
		counts[strip.mesh.get_faces().size()] = column
		var geo := stack.face_geometry(stack.bay_size(2, column))
		var bay := stack.bay_size(2, column)
		for p in DrumFaceDress.outline(column, geo["hx"], geo["hy"], geo["k"],
				DrumFaceDress.RING * float(geo["k"])):
			assert_lt(absf(p.x), bay.y * 0.5, "Tray %d: Umriß in der Mulde quer" % column)
			assert_lt(absf(p.y), bay.x * 0.5, "Tray %d: Umriß in der Mulde längs" % column)
		assert_lt(float(geo["hx"]), DataCellView.HEIGHT * SCALE * 0.5, "die Karte deckt sie")
		assert_lt(float(geo["hy"]), DataCellView.WIDTH * SCALE * 0.5)
	assert_eq(counts.size(), COLUMNS, "vier Takte")
	assert_lt(MagazinTrayDress.ETCH_GAIN, 1.0, "die Gravur liegt leiser als auf der Walze")

func test_die_mulde_ist_eine_vertiefung_und_die_karte_buendig() -> void:
	stack.set_bay_tints(0, _empties(4))
	var top := ShelfStackView.PROUD + DataCellView.DEPTH * SCALE
	assert_almost_eq(stack.deck_height(), top, 0.0001)
	for part in ["Lippe0", "RippeO"]:
		var box := _lamella_of(0, 1).get_node(part) as MeshInstance3D
		assert_almost_eq(box.position.y + (box.mesh as BoxMesh).size.y * 0.5, top, 0.0001, part)
	var bed := stack.get_node("Spalte1/Rollschiene/Bett0") as MeshInstance3D
	assert_almost_eq(bed.position.y + (bed.mesh as BoxMesh).size.y * 0.5, top, 0.0001,
		"das Schienenbett ist bündig mit dem Deck")
	var bay := stack.bay_size(2)
	assert_gt(bay.x, DataCellView.WIDTH * SCALE, "längs der Spalte weiter als die Karte breit")
	assert_gt(bay.y, DataCellView.HEIGHT * SCALE, "quer weiter als die Karte lang")
	assert_lt(bay.y * float(ShelfStackView.ACROSS), stack.slot_width(0),
		"und zwei passen mit Lippe nebeneinander")
	assert_lt(bay.x, SPAN.x * 0.5, "und zwei passen mit Lippe untereinander")

## Lippen und Schiene decken die ganze Grube - links bis an die Wand, rechts die Schiene.
func test_lippen_und_schiene_decken_die_grube() -> void:
	stack.set_bay_tints(1, _empties(4))
	var bays := stack.get_node("Spalte2/Lamellen") as Node3D
	var segment := _lamella_of(1, 0)
	var lo := INF
	var hi := -INF
	for child in segment.get_children():
		if not String(child.name).begins_with("Lippe"):
			continue
		var box := child as MeshInstance3D
		var half := (box.mesh as BoxMesh).size.z * 0.5
		lo = minf(lo, bays.position.z + box.position.z - half)
		hi = maxf(hi, bays.position.z + box.position.z + half)
	var bounds := stack.plate_bounds(1)
	assert_almost_eq(lo, bounds.x, 0.001, "links bis an die Grubenwand")
	assert_almost_eq(hi, stack.rail_z(1) - stack.rail_width(1) * 0.5, 0.001, "rechts bis zur Schiene")
	var rail := stack.get_node("Spalte2/Rollschiene") as Node3D
	assert_almost_eq(rail.position.z + stack.rail_width(1) * 0.5, bounds.y, 0.001,
		"die Schiene schließt an der rechten Wand")

## Die Farben kommen je RANG; umgefärbt und umgezählt wird, gebaut nie.
func test_farben_bauen_nichts_neu() -> void:
	stack.set_bay_tints(1, _empties(4))
	var before := _lamella_of(1, 0)
	var gold := _empties(6)
	gold[0] = PackDrawerView.GOLD
	stack.set_bay_tints(1, gold)
	assert_eq(stack.bay_count(1), 6)
	assert_eq(_lamella_of(1, 0), before)

## Die Halterungen sind gestorben; nichts ragt über das Deck oder aus der Lamelle, und unter
## der Karte bleibt alles unter ihrer Unterseite.
func test_nichts_ragt_aus_der_mulde() -> void:
	var bay := stack.bay_size(2)
	var pitch := stack.lamella_length(0)
	for column in COLUMNS:
		var lamella := _lamella_of(column, 0)
		for across in ShelfStackView.ACROSS:
			var place := lamella.get_node("Platz%d" % across) as Node3D
			assert_null(place.get_node_or_null("Halterung"), "Tray %d" % column)
			assert_null(place.get_node_or_null("Lochraster"))
			assert_null(place.get_node_or_null("Aufnahme"))
			for node in place.find_children("*", "MeshInstance3D", true, false):
				var part := node as MeshInstance3D
				var box := place.global_transform.affine_inverse() * part.global_transform \
					* part.get_aabb()
				assert_lt(box.end.y, stack.deck_height() + ShelfStackView.STRIP_LIFT + 0.001,
					"%d %s" % [column, part.name])
				assert_lte(maxf(absf(box.position.z), absf(box.end.z)), bay.y * 0.5 + 0.001,
					"%d %s quer" % [column, part.name])
				assert_lte(maxf(absf(box.position.x), absf(box.end.x)), pitch * 0.5 + 0.001,
					"%d %s längs" % [column, part.name])
				if part.name != "Lichtkante":
					assert_lt(box.end.y, ShelfStackView.PROUD, "%d %s unter der Karte" % [column,
						part.name])
					assert_lte(maxf(absf(box.position.x), absf(box.end.x)), bay.x * 0.5 + 0.001)

## Oben an jeder Lamelle das Stahl-Scharnier, flach auf ihrer Rippe; Platte und Lippen in Lack.
func test_die_lamelle_ist_lack_mit_scharnier() -> void:
	var lamella := _lamella_of(1, 0)
	for part in ["Platte", "Lippe0", "RippeO"]:
		assert_eq((lamella.get_node(part) as MeshInstance3D).material_override,
			MagazinTrayDress.lacquer(), part)
	var hinge := lamella.get_node("Scharnier") as MeshInstance3D
	assert_gt(hinge.position.x, stack.bay_size(2, 1).x * 0.5, "über der oberen Rippe")
	assert_lt(hinge.position.x, stack.lamella_length(1) * 0.5)

# --- Das ROLLEN, je Spalte für sich ------------------------------------------------------

func test_ein_zug_fuehrt_nur_das_fach_seiner_spalte() -> void:
	var cell := _cell(0, 0.0)
	var other := _cell(1, 0.0)
	stack.drag_scroll(0, 0.8)
	assert_true(stack.riding())
	assert_almost_eq(stack.scroll_offset(0), 0.8, 0.0001)
	assert_almost_eq(cell.global_position.x, 0.8, 0.0001, "die Karte reist mit")
	assert_almost_eq(stack.scroll_offset(1), 0.0, 0.0001)
	assert_almost_eq(other.global_position.x, 0.0, 0.0001)

func test_das_einrasten_uebernimmt_den_versatz_in_die_karten() -> void:
	var cell := _cell(2, 0.0)
	var done: Array[int] = []
	stack.drag_scroll(2, 0.5)
	stack.snap_scroll(2, 0.5, 1.0, func() -> void: done.append(1))
	await wait_seconds(ShelfStackView.SNAP_TIME + 0.1)
	assert_eq(done.size(), 1)
	assert_almost_eq(stack.scroll_offset(2), 0.0, 0.0001, "das Fach steht wieder auf 0")
	assert_almost_eq(cell.global_position.x, 1.0, 0.0001, "die Karte liegt einen Platz weiter")
	assert_false(stack.riding())

func test_ein_neuer_zug_beendet_das_einrasten_der_anderen_spalte() -> void:
	var cell := _cell(0, 0.0)
	stack.snap_scroll(0, 0.5, 2.0, func() -> void: pass)
	stack.drag_scroll(3, 0.2)
	assert_almost_eq(cell.global_position.x, 2.0, 0.0001, "sie steht auf dem Ziel")
	await wait_seconds(ShelfStackView.SNAP_TIME_MAX + 0.1)
	assert_almost_eq(cell.global_position.x, 2.0, 0.0001)

# --- Die ROLLSCHIENE --------------------------------------------------------------------

func _thumb(column: int) -> MeshInstance3D:
	return stack.get_node("Spalte%d/Rollschiene/Schieber" % (column + 1)) as MeshInstance3D

## Der Schieber ist so lang wie sichtbare durch alle Reihen und steht, wo gerollt ist.
func test_der_schieber_zeigt_reihen_und_stand() -> void:
	stack.set_rail(0, 2, 2, 0)
	assert_eq(stack.rail_thumb(0), Vector2(0.0, 1.0), "alles sichtbar: er füllt die Schiene")
	var full := _thumb(0).scale.x
	stack.set_rail(0, 4, 2, 0)
	assert_almost_eq(_thumb(0).scale.x, full * 0.5, 0.001, "halb so lang")
	var top := _thumb(0).position.x
	stack.set_rail(0, 4, 2, 2)
	assert_eq(stack.rail_thumb(0), Vector2(0.5, 0.5))
	assert_lt(_thumb(0).position.x, top, "gerollt wandert er nach unten")
	assert_eq(stack.rail_thumb(1), Vector2(0.0, 1.0), "die anderen Trays rühren sich nicht")

## Er folgt dem Zug LIVE und federt mit dem Einrasten; danach steht er auf dem neuen Stand.
func test_der_schieber_folgt_dem_zug_und_dem_einrasten() -> void:
	stack.set_rail(2, 6, 2, 0)
	var pitch := SPAN.x / 2.0
	stack.drag_scroll(2, pitch * 0.5)
	assert_almost_eq(stack.rail_thumb(2).x, 0.5 / 6.0, 0.0001, "eine halbe Reihe gezogen")
	# Losgelassen: gebucht ist schon der neue Stand, das Einrasten fährt auf ihn zu.
	stack.set_rail(2, 6, 2, 1)
	var done: Array[int] = []
	stack.snap_scroll(2, pitch * 0.5, pitch, func() -> void: done.append(1))
	assert_almost_eq(stack.rail_thumb(2).x, 0.5 / 6.0, 0.0001, "kein Sprung beim Buchen")
	await wait_seconds(ShelfStackView.SNAP_TIME + 0.1)
	assert_eq(done.size(), 1)
	assert_almost_eq(stack.rail_thumb(2).x, 1.0 / 6.0, 0.0001, "eingerastet eine Reihe weiter")
	stack.set_rail(2, 6, 2, 1)
	assert_almost_eq(stack.rail_thumb(2).x, 1.0 / 6.0, 0.0001)

func test_ein_weiter_rueckweg_federt_laenger() -> void:
	var pitch := SPAN.x / float(PackDrawerView.PLACES)
	assert_almost_eq(stack.snap_time_for(pitch), ShelfStackView.SNAP_TIME, 0.0001)
	assert_gt(stack.snap_time_for(pitch * 3.0), ShelfStackView.SNAP_TIME)
	assert_almost_eq(stack.snap_time_for(pitch * 100.0), ShelfStackView.SNAP_TIME_MAX, 0.0001)

func test_dieselben_masse_bauen_nichts_neu() -> void:
	var cell := Node3D.new()
	add_child_autofree(cell)
	stack.host_card(cell, 0)
	stack.setup(Vector3.ZERO, SPAN, SCALE)
	assert_eq(cell.get_parent().name, "Fach")
	stack.setup(Vector3.ZERO, SPAN * 1.2, SCALE)
	assert_eq(cell.get_parent().name, "Fach")

## Die Lichtkante leuchtet belegt in der Kartenfarbe, leer schwach in der Sortenfarbe - in
## JEDEM Tray, unter der Bloom-Schwelle.
func test_die_lichtkante_leuchtet_belegt_in_der_kartenfarbe() -> void:
	var green := Color(0.3, 1.0, 0.5)
	for column in COLUMNS:
		var tints := _empties(4)
		tints[0] = green
		stack.set_bay_tints(column, tints)
		var lit := _strip(column, 0, 0).albedo_color
		var on := MagazinTrayDress.STRIP_ON
		assert_eq(lit, Color(green.r * on, green.g * on, green.b * on, 1.0), "Tray %d" % column)
		assert_lt(maxf(lit.r, maxf(lit.g, lit.b)), 0.95)
		assert_eq(_strip(column, 0, 1).albedo_color, _empty_strip(column))
		assert_gt(lit.get_luminance(), _strip(column, 0, 1).albedo_color.get_luminance())

## Die Farbe folgt dem RANG der Karte, nicht dem Platz im Fenster - schon beim Hereinschwenken.
func test_die_lichtkante_folgt_dem_rang() -> void:
	var tints := _empties(8)
	tints[4] = Color.RED      # Reihe 2, links
	tints[7] = Color.BLUE     # Reihe 3, rechts
	stack.set_bay_tints(0, tints)
	stack.set_rail(0, 4, 2, 1)
	var on := MagazinTrayDress.STRIP_ON
	assert_eq(_strip(0, 2, 0).albedo_color, Color(on, 0.0, 0.0, 1.0),
		"gerollt trägt die untere Lamelle Reihe 2")
	stack.drag_scroll(0, PITCH * 0.5)
	var coming := _lamella_of(0, 3)
	assert_not_null(coming, "Reihe 3 schwenkt unten herein")
	assert_true(coming.visible)
	assert_eq(_strip(0, 3, 1).albedo_color, Color(0.0, 0.0, on, 1.0),
		"und leuchtet schon in ihrer Farbe")

## Der Schieber ist ein Knopf mit Griffrillen in zwei Führungsschienen - in JEDEM Tray.
func test_jeder_tray_hat_einen_greifbaren_schieber() -> void:
	for column in COLUMNS:
		var rail := stack.get_node("Spalte%d/Rollschiene" % (column + 1))
		assert_not_null(rail.get_node_or_null("Fuehrung0"))
		assert_not_null(rail.get_node_or_null("Griff/Rille1"))
		stack.set_rail(column, 40, 2, 0)
		assert_gte(_thumb(column).scale.x, MagazinTrayDress.RAIL_THUMB_MIN - 0.001,
			"nie zu kurz zum Greifen")
