extends GutTest
## Die Datenzelle (DataCellView): die Werkstatt-Karte als DATENTRÄGER ihrer Sorte.
## Geprüft wird, was der Bauplan festlegt - eine Farbquelle, EINE Größe für alle vier
## Träger, der Deckel des Stapels, die Leuchtzustände und das Netz auf jedem Träger.
## Die Tween-Zeit selbst ist nie Gegenstand: geprüft werden Zielwerte.

func _cell(sort: String, pack: Pack = null, tier := Pack.TIER_NORMAL) -> DataCellView:
	var cell := DataCellView.new()
	# Erst in den Baum, dann bauen: der Siegel-Ofen ist ein SubViewport.
	add_child_autofree(cell)
	cell.setup(sort, tier, pack)
	return cell

func test_every_shelf_sort_builds() -> void:
	for sort: String in Pack.SHELF_ORDER:
		var cell := _cell(sort)
		assert_eq(cell.sort, sort)
		assert_eq(cell.stack_size(), 1, "%s steht als eine Karte da" % sort)
		assert_eq(cell.carrier(), Pack.SHELF_ORDER.find(sort), "%s trägt seinen Träger" % sort)
		assert_not_null(cell.get_node_or_null("Body/Cell0/Huelle"),
			"%s hat seine Hülle" % sort)

func test_the_tint_comes_from_the_single_shelf_table() -> void:
	for sort: String in Pack.SHELF_ORDER:
		var cell := _cell(sort, null, Pack.TIER_KOLOSSAL)
		var expected: Color = PackDrawerView.COLORS[sort]
		assert_eq(cell.tint, expected, "%s trägt die Regal-Farbe" % sort)
		# Kolossal ist die volle Sättigung - dort steht die Sortenfarbe unverändert.
		var glow := cell.glow_color()
		assert_almost_eq(glow.r, expected.r, 0.001)
		assert_almost_eq(glow.g, expected.g, 0.001)
		assert_almost_eq(glow.b, expected.b, 0.001)

## Die Hülle des Trägers im Rahmen der Karte: alle Teile, gemessen in Karten-Koordinaten.
func _hull_box(cell: DataCellView) -> AABB:
	var host: Node3D = cell.get_node("Body/Cell0")
	var hull: Node3D = cell.get_node("Body/Cell0/Huelle")
	var reach := AABB()
	var first := true
	for node in hull.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		var into := host.global_transform.affine_inverse() * mesh.global_transform
		var box: AABB = into * mesh.get_aabb()
		reach = box if first else reach.merge(box)
		first = false
	return reach

## EINE GRÖSSE: jeder Träger füllt den Umriß der liegenden Karte, liegt mit der Grundfläche
## auf ihrer Unterkante und bleibt dünner als die alte Karte - nichts ragt aus einer Fassung.
func test_every_carrier_fills_the_one_outline() -> void:
	for sort: String in Pack.SHELF_ORDER:
		var cell := _cell(sort)
		var box := _hull_box(cell)
		assert_almost_eq(box.size.x, DataCellView.WIDTH, 0.02, "%s: so breit wie die Karte" % sort)
		assert_almost_eq(box.size.y, DataCellView.HEIGHT, 0.02, "%s: so lang wie die Karte" % sort)
		assert_lte(maxf(-box.position.x, box.end.x), DataCellView.WIDTH * 0.5 + 0.001,
			"%s: nicht breiter" % sort)
		assert_lte(maxf(-box.position.y, box.end.y), DataCellView.HEIGHT * 0.5 + 0.001,
			"%s: nicht länger" % sort)
		assert_almost_eq(box.position.z, -DataCellView.DEPTH * 0.5, 0.001,
			"%s liegt auf der Unterkante der Karte" % sort)
		assert_lte(box.end.z, DataCellView.DEPTH * 0.5 + 0.001, "%s: nie dicker als die Karte" % sort)

## Die leuchtenden Teile tragen die Farbe der Karte, die neutralen sind geteilt.
func test_the_hull_is_dressed_by_role() -> void:
	var punch := _cell(Engraving.CATEGORY_NUMBER)
	var kern := (punch.get_node("Body/Cell0/Huelle") as Node3D).find_child("Kern", true,
		false) as MeshInstance3D
	assert_eq(kern.material_override, punch.glow_material(), "der Kern ist das Leuchten")
	var cell := _cell(Engraving.CATEGORY_MATERIAL)
	var hull: Node3D = cell.get_node("Body/Cell0/Huelle")
	var saum := hull.find_child("Saum", true, false) as MeshInstance3D
	assert_almost_eq((saum.material_override as StandardMaterial3D).emission_energy_multiplier,
		cell.edge_energy(), 0.0001, "der Saum ist die Kante")
	var koerper := (_cell(Engraving.CATEGORY_DICE).get_node("Body/Cell0/Huelle") as Node3D) 		.find_child("Koerper", true, false) as MeshInstance3D
	assert_eq((koerper.material_override as StandardMaterial3D).transparency,
		BaseMaterial3D.TRANSPARENCY_DISABLED, "die Hülle ist deckend")
	var rose := hull.find_child("Rose", true, false) as MeshInstance3D
	var other := _cell(Engraving.CATEGORY_MATERIAL)
	var other_rose := (other.get_node("Body/Cell0/Huelle") as Node3D).find_child("Rose",
		true, false) as MeshInstance3D
	assert_eq(rose.material_override, other_rose.material_override, "Roségold ist geteilt")

## Das Modell wird EINMAL je Träger geladen: zwei Karten teilen dasselbe Mesh.
func test_the_carrier_models_are_loaded_once() -> void:
	var first := _cell(Engraving.CATEGORY_DICE)
	var second := _cell(Engraving.CATEGORY_DICE)
	var a := (first.get_node("Body/Cell0/Huelle") as Node3D).find_child("Koerper", true,
		false) as MeshInstance3D
	var b := (second.get_node("Body/Cell0/Huelle") as Node3D).find_child("Koerper", true,
		false) as MeshInstance3D
	assert_eq(a.mesh, b.mesh, "dasselbe Mesh, kein Neuladen je Karte")

## Das NETZ liegt auf jedem Träger an DERSELBEN Stelle in DERSELBEN Größe - auf seiner
## Oberseite, eine Spur darüber.
func test_the_net_lies_at_the_same_spot_on_every_carrier() -> void:
	var plain := _cell(Engraving.CATEGORY_NUMBER, _number_pack())
	var at := (plain.get_node("Body/Cell0/StampNet") as Node3D).position
	for sort: String in Pack.SHELF_ORDER:
		var cell := _cell(sort, _number_pack())
		var plate: Node3D = cell.get_node("Body/Cell0/StampNet")
		assert_eq(cell.net_size(), plain.net_size(), "%s: dieselbe Größe" % sort)
		assert_almost_eq(plate.position.x, at.x, 0.0001, "%s: dieselbe Stelle" % sort)
		assert_almost_eq(plate.position.y, at.y, 0.0001)
		assert_almost_eq(plate.position.z, -DataCellView.DEPTH * 0.5
			+ float(DataCellView.CARRIER_TOPS[cell.carrier()]) + DataCellView.NET_PROUD,
			0.0001, "%s: auf der Oberseite" % sort)

## Das SERVICE-MODUL trägt sein Netz wie jeder andere Träger: immer sichtbar, flach auf der
## Platine - im Magazin, auf dem Leser und im Griff (der Holo-Emitter ist gestorben).
func test_the_service_module_always_shows_its_net_on_the_board() -> void:
	var cell := _cell(Pack.SHELF_SPECIAL, _number_pack())
	var plate: Node3D = cell.get_node("Body/Cell0/StampNet")
	var flat := -DataCellView.DEPTH * 0.5 + float(
		DataCellView.CARRIER_TOPS[DataCellView.CARRIER_MODULE]) + DataCellView.NET_PROUD
	assert_true(plate.visible, "liegend: das Netz steht")
	cell.set_socketed(true)
	assert_true(plate.visible)
	assert_almost_eq(plate.position.z, flat, 0.0001, "auf dem Leser schwebt nichts")
	cell.set_socketed(false)
	cell.set_hovered(true)
	assert_almost_eq(plate.position.z, flat, 0.0001, "im Griff schwebt nichts")
	assert_null(cell.get_node_or_null("Body/Cell0/Lichtsaeule"), "keine Lichtsäule mehr")

func test_the_physical_stack_is_capped_and_the_badge_carries_the_rest() -> void:
	var cell := _cell(Engraving.CATEGORY_MATERIAL)
	cell.set_count(3)
	assert_eq(cell.stack_size(), 3, "unter dem Deckel steht jede Kassette da")
	assert_eq(cell.badge_text(), "×3")
	cell.set_count(9)
	assert_eq(cell.stack_size(), DataCellView.STACK_CAP, "darüber deckelt der Körper")
	assert_eq(cell.count(), 9, "gezählt wird trotzdem voll")
	assert_eq(cell.badge_text(), "×9", "die Marke sagt die genaue Zahl")
	cell.set_count(1)
	assert_eq(cell.stack_size(), 1)
	assert_eq(cell.badge_text(), "", "eine einzelne Zelle braucht keine Marke")

func test_the_rest_glow_stays_under_the_bloom_threshold() -> void:
	# Dieselbe Ruheregel wie bei den Runen: Ruhelicht ja, Ruhe-Bloom nein - und die
	# Größen-Leiter dämpft nur, sie hebt nie über die Schwelle.
	assert_lt(DataCellView.REST_ENERGY, Rune.IDLE_CEILING)
	assert_gt(DataCellView.FLARE_ENERGY, Rune.IDLE_CEILING, "der Ausbruch SOLL blühen")
	assert_lt(DataCellView.DIM_ENERGY, DataCellView.REST_ENERGY)
	for tier: int in [Pack.TIER_NORMAL, Pack.TIER_GROSS, Pack.TIER_KOLOSSAL]:
		var cell := _cell(Engraving.CATEGORY_DICE, null, tier)
		assert_almost_eq(cell.glow_energy(),
			DataCellView.REST_ENERGY * cell.tier_energy(), 0.001)
		assert_lt(cell.glow_energy(), Rune.IDLE_CEILING, "Stufe %d bleibt darunter" % tier)

func test_dimming_lowers_the_core_but_keeps_the_body() -> void:
	var cell := _cell(Engraving.CATEGORY_NUMBER)
	cell.set_count(2)
	cell.set_dimmed(true)
	assert_true(cell.dimmed())
	assert_almost_eq(cell.glow_energy(), DataCellView.DIM_ENERGY, 0.001)
	assert_eq(cell.stack_size(), 2, "gedimmt wird das Licht, nicht der Körper")
	assert_true(cell.visible)
	cell.set_dimmed(false)
	assert_almost_eq(cell.glow_energy(), cell.rest_energy(), 0.001)

func test_the_flare_peaks_and_returns_to_the_rest_cap() -> void:
	var cell := _cell(Engraving.CATEGORY_MATERIAL)
	cell.flare()
	assert_almost_eq(cell.glow_energy(), DataCellView.FLARE_ENERGY, 0.001,
		"der Lesemoment schlägt sofort aus")
	await wait_seconds(DataCellView.FLARE_TIME + 0.15)
	assert_almost_eq(cell.glow_energy(), cell.rest_energy(), 0.001,
		"und klingt auf das Ruhelicht zurück")

func test_a_dimmed_cell_flares_back_to_its_own_rest() -> void:
	# Der Ausklang zielt auf das AKTUELLE Ruhelicht - sonst leuchtete eine
	# gesperrte Zelle nach jedem Ausbruch wieder hell.
	var cell := _cell(Engraving.CATEGORY_NUMBER)
	cell.set_dimmed(true)
	cell.flare()
	await wait_seconds(DataCellView.FLARE_TIME + 0.15)
	assert_almost_eq(cell.glow_energy(), DataCellView.DIM_ENERGY, 0.001)

func test_the_cell_lies_by_default() -> void:
	# Die Tischkameras blicken fast senkrecht nach unten - liegend ist die Lage.
	var cell := _cell(Engraving.CATEGORY_NUMBER)
	var body: Node3D = cell.get_node("Body")
	assert_almost_eq(body.position.y, DataCellView.DEPTH * 0.5, 0.001,
		"liegend hebt der Ursprung auf halbe Dicke")

func test_the_standing_height_grows_out_of_the_old_die_edge() -> void:
	# Sie bleibt Möbel neben den Würfeln - nur ein Drittel größer, damit sie im
	# Regal auf Bankdistanz liest. Alles andere hängt an dieser einen Zahl.
	var edge := DieBuilder.HALF_EXTENT * 2.0 * 0.6  # Würfelkante vor der Vergrößerung 2026-11-18
	assert_almost_eq(DataCellView.HEIGHT, edge * DataCellView.SIZE_FACTOR, 0.001)
	assert_gt(DataCellView.SIZE_FACTOR, 1.0, "gewachsen, nicht geschrumpft")
	assert_almost_eq(DataCellView.UNIT, DataCellView.HEIGHT / 3.0, 0.001,
		"Breite, Tiefe, Stapel und Marke leiten sich weiter aus der Höhe ab")
	assert_lt(DataCellView.WIDTH, DataCellView.HEIGHT, "Streichholzschachtel, kein Quadrat")
	assert_lt(DataCellView.DEPTH, DataCellView.WIDTH)
	assert_almost_eq(DataCellView.STAND_HEIGHT, DataCellView.HEIGHT, 0.001,
		"ihr aufrechtes Maß ist ihre Höhe")

# --- Die leuchtende Kopfkante -----------------------------------------------------
# Tief im Leseschlitz steht NUR sie über dem Glas - sie ist dort die ganze Anzeige.

func test_every_carrier_carries_its_glow_parts() -> void:
	for sort: String in Pack.SHELF_ORDER:
		var hull: Node3D = _cell(sort).get_node("Body/Cell0/Huelle")
		# Die Onyx-Karte leuchtet nur im Kern zwischen ihren Lagen.
		if DataCellView.carrier_of(sort) == DataCellView.CARRIER_PUNCH:
			assert_not_null(hull.find_child("Kern", true, false), "die Lochkarte hat ihren Kern")
			continue
		# Der Kristall: Saum der Netzplatte, Gitter als Kern, Glas und Facetten-Grat.
		if DataCellView.carrier_of(sort) == DataCellView.CARRIER_CRYSTAL:
			for role: String in ["Saum", "Kern", "Glas", "Facette", "Spiegel"]:
				assert_not_null(hull.find_child(role, true, false), "der Kristall hat %s" % role)
			continue
		# Der Runenstein glimmt nur in Fuge und Zeichen: polierter Basalt, kein Kern.
		if DataCellView.carrier_of(sort) == DataCellView.CARRIER_STONE:
			assert_not_null(hull.find_child("Druck", true, false), "der Runenstein hat seinen Druck")
			continue
		assert_not_null(hull.find_child("Kern", true, false), "%s hat seinen Kern" % sort)
		assert_not_null(hull.find_child("Saum", true, false), "%s hat seinen Saum" % sort)

## Die Onyx-Karte: außer dem Kern leuchtet an ihr nichts, die Ziffern sind Goldfolie.
func test_the_punch_card_glows_only_in_its_core() -> void:
	var hull: Node3D = _cell(Engraving.CATEGORY_NUMBER).get_node("Body/Cell0/Huelle")
	assert_not_null(hull.find_child("Koerper", true, false))
	assert_not_null(hull.find_child("Gold", true, false), "die Ziffern sind Goldfolie")
	for role: String in ["Saum", "Druck"]:
		assert_null(hull.find_child(role, true, false), "die Lochkarte hat kein Teil %s" % role)

## Der Kristall: halb durchsichtiges Quarzglas, das in jeder Stapel-Ebene unter seinem Netz sortiert.
func test_the_crystal_glass_sorts_below_its_net() -> void:
	var cell := _cell(Engraving.CATEGORY_MATERIAL)
	cell.set_count(3)
	for level in 2:
		cell.set_layer_depth(level)
		var glass := cell.get_node("Body/Cell0/Huelle").find_child("Glas", true, false) \
			as MeshInstance3D
		var material := glass.material_override as ShaderMaterial
		assert_not_null(material, "das Glas trägt seinen Shader")
		assert_eq(material.shader, DataCellView.CRYSTAL_GLASS)
		var net := cell.get_node("Body/Cell0/StampNet") as MeshInstance3D
		assert_lt(material.render_priority,
			(net.material_override as StandardMaterial3D).render_priority, "Ebene %d" % level)
	assert_null(_cell(Engraving.CATEGORY_NUMBER).get_node("Body/Cell0/Huelle") \
		.find_child("Glas", true, false), "nur der Kristall ist aus Glas")

## Die Kreuz-Platte des Kristalls (Saum, Dunkel) steht nur ohne Stempel.
func test_the_crystal_hides_its_cross_plates_under_a_stamp() -> void:
	var blank := _cell(Engraving.CATEGORY_MATERIAL)
	var stamped := _cell(Engraving.CATEGORY_MATERIAL, Pack.material_pack())
	assert_true(stamped.stamped())
	for role: String in ["Saum", "Dunkel"]:
		var plate := blank.get_node("Body/Cell0/Huelle").find_child(role, true, false) 			as MeshInstance3D
		if plate == null:
			continue
		assert_true(plate.visible, "leer: %s steht" % role)
		var gone := stamped.get_node("Body/Cell0/Huelle").find_child(role, true, false) 			as MeshInstance3D
		assert_false(gone.visible, "gestempelt: %s fort" % role)

func test_the_edge_rests_below_the_bloom_and_burns_only_when_socketed() -> void:
	# Die volle Stufe (Kolossal) trägt die authored Energien - dort binden die
	# beiden Deckel, und die kleineren Größen bleiben darunter.
	var cell := _cell(Engraving.CATEGORY_NUMBER, null, Pack.TIER_KOLOSSAL)
	assert_almost_eq(cell.tier_energy(), 1.0, 0.0001)
	assert_lt(DataCellView.EDGE_REST_ENERGY, Rune.IDLE_CEILING, "im Regal kein Ruhe-Bloom")
	assert_gt(DataCellView.EDGE_LIVE_ENERGY, DataCellView.EDGE_REST_ENERGY)
	assert_lt(DataCellView.EDGE_LIVE_ENERGY, 1.5,
		"darüber clippen alle Kanäle und die Sortenfarbe geht verloren")
	assert_almost_eq(cell.edge_energy(), DataCellView.EDGE_REST_ENERGY, 0.001)
	cell.set_socketed(true)
	assert_true(cell.socketed())
	assert_almost_eq(cell.edge_energy(), DataCellView.EDGE_LIVE_ENERGY, 0.001)
	cell.set_socketed(false)
	assert_almost_eq(cell.edge_energy(), DataCellView.EDGE_REST_ENERGY, 0.001)

func test_a_locked_bench_darkens_the_edge_too() -> void:
	var cell := _cell(Engraving.CATEGORY_MATERIAL)
	cell.set_socketed(true)
	cell.set_dimmed(true)
	assert_almost_eq(cell.edge_energy(), DataCellView.EDGE_DIM_ENERGY, 0.001,
		"gesperrt verglimmt auch die Kante")
	cell.set_dimmed(false)
	assert_almost_eq(cell.edge_energy(), cell.edge_rest_energy(), 0.001)

func test_the_edge_is_pulled_along_by_a_flare_and_falls_back() -> void:
	# Ein gesunkener Sliver zeigt keinen Kern mehr - ohne das Mitreißen bliebe der
	# Lesemoment im Schlitz unsichtbar.
	var cell := _cell(Engraving.CATEGORY_DICE)
	cell.set_socketed(true)
	cell.flare()
	assert_gt(cell.edge_energy(), cell.edge_rest_energy(), "sie reißt mit")
	await wait_seconds(DataCellView.FLARE_TIME + 0.15)
	assert_almost_eq(cell.edge_energy(), cell.edge_rest_energy(), 0.001)

# --- Der Anzeige-Maßstab des Regals ------------------------------------------------
# Die Bucht ist das untere Viertel der Bank; die Kassette wächst darin mit. REINE
# Anzeige: ihr Ursprung liegt weiter auf dem Glas, der Schlitz bleibt bei 1.

func test_the_body_scale_lifts_the_body_and_leaves_the_seat_alone() -> void:
	var cell := _cell(Engraving.CATEGORY_NUMBER)
	cell.global_position = Vector3(1.5, 0.0, -2.0)
	assert_almost_eq(cell.body_scale(), 1.0, 0.001, "so wird sie geboren")
	var lying_lift: float = cell.get_node("Body").position.y
	cell.set_body_scale(1.34)
	assert_almost_eq(cell.body_scale(), 1.34, 0.001)
	assert_almost_eq(cell.get_node("Body").scale.x, 1.34, 0.001, "der KÖRPER wächst")
	assert_almost_eq(cell.get_node("Body").position.y, lying_lift * 1.34, 0.001,
		"und hebt genau so weit ab, dass sie weiter auf dem Glas liegt")
	assert_almost_eq(cell.global_position.x, 1.5, 0.001, "ihr Platz ändert sich nicht")
	assert_almost_eq(cell.global_position.y, 0.0, 0.001)
	assert_almost_eq(cell.global_position.z, -2.0, 0.001)

func test_a_full_stack_stays_a_flat_pile() -> void:
	# Wofür die Zelle dünn ist: fünf davon sollen als Haufen lesen, nicht als Turm -
	# der volle Stapel bleibt flacher als eine einzelne Kassette lang ist.
	var pile := DataCellView.STACK_PITCH * float(DataCellView.STACK_CAP - 1) + DataCellView.DEPTH
	assert_lt(pile, DataCellView.HEIGHT * 0.6, "%f ist kein Turm" % pile)

func test_the_body_grows_in_and_shrinks_out_without_being_freed() -> void:
	var cell := _cell(Engraving.CATEGORY_MATERIAL)
	cell.dematerialize()
	await wait_seconds(DataCellView.DEMATERIALIZE_TIME + 0.1)
	assert_false(cell.visible, "abgetreten - aber derselbe Körper steht noch da")
	assert_eq(cell.stack_size(), 1)
	cell.materialize()
	await wait_seconds(DataCellView.MATERIALIZE_TIME + 0.1)
	assert_true(cell.visible)
	assert_almost_eq(cell.scale.x, 1.0, 0.01, "und wieder in voller Größe")

## Die Ankunft AUF der Fläche - so kommt Ware in einem Laden an, wo es kein Loch
## gibt. Geprüft wird nur der Endzustand - er ist derselbe wie lie_on_glass.
func test_the_arrival_rises_onto_the_exact_lying_spot() -> void:
	var cell := _cell(Engraving.CATEGORY_NUMBER)
	var spot := Vector3(2.0, 0.0, -1.5)
	cell.lie_on_glass(spot)
	var lying := cell.global_position
	cell.rise_through_glass(spot)
	assert_lt(cell.global_position.y, lying.y - cell.rise_depth() * 0.99,
		"sie startet unter der Fläche")
	assert_true(cell.gliding(), "und ist unterwegs - der Abgleich lässt sie in Ruhe")
	await wait_seconds(DataCellView.RISE_TIME + 0.2)
	assert_true(cell.global_position.is_equal_approx(lying),
		"am Ende liegt sie genau da, wo lie_on_glass sie hingelegt hätte")
	assert_true(cell.glass_position().is_equal_approx(spot), "auf ihrem Glaspunkt")

## Der Aufstiegsweg ist ihr EIGENES Körpermaß: darunter ist nichts von ihr mehr
## über dem Glas, und das opake Display testet sie weg.
func test_the_rise_depth_is_the_cells_own_body() -> void:
	var cell := _cell(Engraving.CATEGORY_NUMBER)
	cell.lie_on_glass(Vector3.ZERO)
	assert_almost_eq(cell.rise_depth(), DataCellView.lying_over(1.0), 0.001,
		"liegend nur, was sie über der Fläche einnimmt")
	cell.set_body_scale(2.0)
	assert_almost_eq(cell.rise_depth(), DataCellView.lying_over(2.0), 0.001,
		"und der Anzeige-Maßstab fährt mit")

func test_an_arrival_without_time_lands_hard() -> void:
	# Ein übersprungener Tween darf nichts schuldig bleiben (harter End-Schreiber).
	var cell := _cell(Engraving.CATEGORY_MATERIAL)
	var spot := Vector3(-1.0, 0.0, 4.0)
	cell.lie_on_glass(spot)
	var lying := cell.global_position
	cell.rise_through_glass(spot, 0.0, 0.0)
	assert_eq(cell.global_position, lying, "byteweise dieselbe Lage")
	assert_false(cell.gliding())
	assert_true(cell.visible)

func test_a_glide_without_time_seats_the_cell_hard() -> void:
	# Die Richtigkeit hängt an keinem Tween: Zeit 0 setzt sie sofort.
	var cell := _cell(Engraving.CATEGORY_DICE)
	cell.glide_to(Vector3(3.0, 0.0, -2.0), 0.0)
	assert_eq(cell.global_position, Vector3(3.0, 0.0, -2.0))
	assert_false(cell.gliding())

## Die SORTE sagt die FARBE (Welle R): das Zeichen auf der Kappe ist mit ihr
## gestorben, vier Sorten liefern vier Töne aus der EINEN Farbquelle.
func test_die_sorte_sagt_die_farbe() -> void:
	var seen: Array[Color] = []
	for sort: String in Pack.SHELF_ORDER:
		var cell := _cell(sort, null, Pack.TIER_KOLOSSAL)
		assert_eq(cell.tint, PackDrawerView.COLORS[sort] as Color,
			"%s aus PackDrawerView.COLORS" % sort)
		assert_false(seen.has(cell.tier_tint()), "%s hat einen eigenen Ton" % sort)
		seen.append(cell.tier_tint())
	assert_eq(seen.size(), Pack.SHELF_ORDER.size(), "vier Sorten, vier Töne")
	# Die eine Farbtrennung der Serie: eine Operator-Karte rechnet und liest amber.
	var op := _cell(Engraving.CATEGORY_NUMBER,
		Pack.operator_pack(StampNet.OP_MIRROR), Pack.TIER_KOLOSSAL)
	assert_eq(op.tier_tint(), PressNetView.OPERATOR_TINT)

## Und die GRÖSSE ihre INTENSITÄT: derselbe Farbton, steigende Sättigung UND
## steigendes Glühen - Standard blaß und schwach, Kolossal voll.
func test_die_groesse_sagt_die_intensitaet() -> void:
	var sort := Engraving.CATEGORY_MATERIAL
	var base: Color = PackDrawerView.COLORS[sort]
	var last_sat := -1.0
	var last_gain := -1.0
	for tier: int in [Pack.TIER_NORMAL, Pack.TIER_GROSS, Pack.TIER_KOLOSSAL]:
		var cell := _cell(sort, null, tier)
		var shade := cell.tier_tint()
		assert_almost_eq(shade.h, base.h, 0.002, "Stufe %d: derselbe Farbton" % tier)
		assert_gt(shade.s, last_sat, "Stufe %d: satter als die kleinere" % tier)
		assert_gt(cell.tier_energy(), last_gain, "Stufe %d: heller" % tier)
		assert_lte(cell.tier_energy(), 1.0, "aber nie über die authored Energie")
		last_sat = shade.s
		last_gain = cell.tier_energy()
	assert_almost_eq(last_gain, 1.0, 0.0001, "das Kolossale bekommt sie ganz")

# --- Der Stand im MAGAZIN (die Grube) ---------------------------------------------
# Die Kassetten STEHEN in einem echten Loch im Tisch (Welle O), versenkt bis zur
# Kappe; nichts ruht über dem Rand. AUF der Fläche liegt sie nur dort, wo es kein
# Loch gibt - in den Läden.

func test_lying_on_the_glass_puts_the_whole_body_above_it() -> void:
	var cell := _cell(Engraving.CATEGORY_NUMBER)
	cell.lie_on_glass(Vector3(3.0, 0.0, -1.5))
	assert_false(cell.socketed(), "sie steckt in keinem Kontakt")
	assert_almost_eq(cell.global_position.x, 3.0, 0.001)
	assert_almost_eq(cell.global_position.z, -1.5, 0.001)
	assert_almost_eq(cell.global_position.y, 0.0, 0.001,
		"ihr Ursprung IST der genannte Platz")
	assert_true(cell.glass_position().is_equal_approx(cell.global_position),
		"und zugleich ihr Glaspunkt")
	cell.set_body_scale(1.8)
	assert_almost_eq(cell.global_position.y, 0.0, 0.001,
		"der Anzeige-Maßstab wächst nach oben - der Platz bleibt")

## Ein Bündel liegt als Stapel da, und in einer Auslage trägt seine FLÄCHE die
## Zahl - die Kappe, die sie früher trug, gibt es nicht mehr.
func test_a_bundle_carries_its_count_on_the_face() -> void:
	var cell := _cell(Engraving.CATEGORY_MATERIAL)
	var badge: Label3D = cell.get_node("Body/CountBadge")
	cell.set_count(4)
	assert_eq(cell.stack_size(), 4, "liegend liegt der Stapel da")
	assert_eq(cell.badge_text(), "×4")
	assert_gt(badge.position.y, DataCellView.HEIGHT * 0.5, "frei: über dem Stapel")
	cell.badge_on_face = true
	cell.lie_on_glass(Vector3.ZERO)
	assert_gt(badge.position.z, DataCellView.DEPTH * 0.5, "in der Auslage AUF der Fläche")
	assert_true(badge.visible)
	cell.set_count(1)
	assert_eq(cell.badge_text(), "", "ein Einzelstück zählt nichts")

func test_no_cell_carries_a_cap_any_more() -> void:
	# Die KAPPE ist am 2026-09-04 gestorben: ihr Zeichen sagte nur die Sorte, und
	# die sagt jetzt die Farbe. Über dem Blech steht nur noch die Kopfkante.
	for sort: String in Pack.SHELF_ORDER:
		var cell := _cell(sort, null, Pack.TIER_KOLOSSAL)
		for gone in ["Cap", "CapGlyph", "TierStripe0", "Glass", "Back", "EdgeStrip",
				"Connector"]:
			assert_null(cell.get_node_or_null("Body/Cell0/%s" % gone),
				"%s: kein %s mehr" % [sort, gone])
		assert_null(cell.get_node_or_null("Body/CapBadge"))
	# Das GRIFFMASS überlebt als reine Rechnung: Reihe und Magazin teilen danach,
	# und es ist byteweise das alte Kappenmaß - die Teilung bleibt dieselbe.
	assert_gt(DataCellView.GRIP_DEPTH, DataCellView.DEPTH,
		"die Griff-Zelle ist breiter als die Karte dick - sonst fände der Zeiger sie nie")
	assert_almost_eq(DataCellView.GRIP_DEPTH, DataCellView.DEPTH * 2.9, 0.000001)

func test_hovering_lifts_the_cell_and_lets_it_sink_back() -> void:
	var cell := _cell(Engraving.CATEGORY_NUMBER)
	cell.lie_on_glass(Vector3.ZERO)
	var body: Node3D = cell.get_node("Body")
	var resting: float = body.position.y
	cell.set_hovered(true)
	assert_true(cell.hovered())
	await wait_seconds(DataCellView.HOVER_TIME + 0.1)
	assert_almost_eq(body.position.y,
		resting + DataCellView.STAND_HEIGHT * DataCellView.HOVER_LIFT, 0.01,
		"sie hebt sich um einen Teil ihrer Standhöhe")
	assert_almost_eq(cell.glow_energy(), DataCellView.HOVER_ENERGY, 0.001,
		"und hellt auf")
	assert_lt(DataCellView.HOVER_ENERGY, DataCellView.FLARE_ENERGY,
		"greifen ist kein Lesen")
	cell.set_hovered(false)
	await wait_seconds(DataCellView.HOVER_TIME + 0.1)
	assert_almost_eq(body.position.y, resting, 0.01, "und sinkt zurück")
	assert_almost_eq(cell.glow_energy(), cell.rest_energy(), 0.001)

## Und im FACH einer Auslage hebt derselbe Griff die LIEGENDE Karte weiter AN - der
## Hub gilt in BEIDEN Lagen, gemessen an ihrer Standhöhe.
func test_hovering_lifts_the_lying_cell_in_its_fach() -> void:
	var cell := _cell(Engraving.CATEGORY_NUMBER)
	cell.set_body_scale(PackDrawerView.CASSETTE_SCALE)
	cell.lie_on_glass(Vector3.ZERO)
	var body: Node3D = cell.get_node("Body")
	var resting: float = body.position.y
	cell.set_hovered(true)
	await wait_seconds(DataCellView.HOVER_TIME + 0.1)
	assert_almost_eq(body.position.y, resting + DataCellView.STAND_HEIGHT
		* DataCellView.HOVER_LIFT * PackDrawerView.CASSETTE_SCALE, 0.01,
		"sie hebt sich aus ihrem Fach")
	cell.set_hovered(false)
	await wait_seconds(DataCellView.HOVER_TIME + 0.1)
	assert_almost_eq(body.position.y, resting, 0.01, "und legt sich zurück")

func test_a_lying_cell_is_deliberately_not_mirrored() -> void:
	# Dieselbe Regel wie beim Phantomwürfel: sie LIEGT auf dem Glas, ihr
	# Spiegelbild fiele neben sie und schmierte Stapel und Marke zu.
	for sort: String in Pack.SHELF_ORDER:
		var cell := _cell(sort)
		for node in cell.find_children("*", "MeshInstance3D", true, false):
			assert_eq((node as MeshInstance3D).layers & ScreenReflection.LAYER, 0,
				"%s: kein zweites ×n neben dem echten" % sort)

# --- Das PRÄGENETZ auf der Fläche -------------------------------------------------
# Die Karte trägt ihr Netz, der Rahmen ihre Sorte und dessen Stärke ihre Größe.

func _number_pack(amount := 2) -> Pack:
	var pack := Pack.number_pack()
	var cells: Array[Dictionary] = [StampNet.value_cell(amount), StampNet.value_cell(amount)]
	pack.stamp = BossStamp.make(BossStamp.PAAR, cells)
	pack.charges_max = 2
	pack.charges = 2
	return pack

func test_die_flaeche_traegt_das_praegenetz_ihres_pakets() -> void:
	var cell := _cell(Engraving.CATEGORY_NUMBER, _number_pack())
	var plate: MeshInstance3D = cell.get_node_or_null("Body/Cell0/StampNet")
	assert_not_null(plate, "das Netz liegt auf der Karte")
	assert_not_null(cell.net_texture(), "und ist gebacken")
	var quad: QuadMesh = plate.mesh
	assert_almost_eq(quad.size.x, cell.net_size().x, 0.0001)
	assert_almost_eq(quad.size.y, cell.net_size().y, 0.0001)
	var span := StampNetOven.span()
	assert_almost_eq(quad.size.x / quad.size.y, span.x / span.y, 0.001,
		"unverzerrt: Quad und Backung teilen ihr Seitenverhältnis")
	assert_almost_eq(quad.size.x, DataCellView.opening_size().x, 0.0001,
		"und füllt den Fensterausschnitt ganz aus - ohne Rand")

func test_gleiche_netze_teilen_EINE_backung() -> void:
	# Das Netz steht ab der Erzeugung fest - gebacken wird EINMAL, je Inhalt.
	var first := _cell(Engraving.CATEGORY_NUMBER, _number_pack())
	var second := _cell(Engraving.CATEGORY_NUMBER, _number_pack())
	assert_eq(first.net_texture(), second.net_texture(), "dasselbe Bild, EIN Ofen")
	var other := _cell(Engraving.CATEGORY_NUMBER, _number_pack(5))
	assert_ne(other.net_texture(), first.net_texture(), "ein anderes Netz backt neu")

func test_der_aufgenommene_zustand_dunkelt_die_zellen_und_kehrt_zurueck() -> void:
	# Der Block nimmt Zellen auf: sie verglimmen, sie verschwinden nicht.
	var cell := _cell(Engraving.CATEGORY_NUMBER, _number_pack())
	var resting := cell.net_texture()
	cell.set_net_drained(true)
	var drained := cell.net_texture()
	assert_ne(drained, resting, "abgedunkelt ist ein anderes Bild")
	assert_true(cell.net_drained())
	cell.set_net_drained(true)
	assert_eq(cell.net_texture(), drained, "derselbe Ruf schreibt nichts (idempotent)")
	cell.clear_net_drained()
	assert_eq(cell.net_texture(), resting, "und der Ruhestand ist wieder der geteilte")
	assert_false(cell.net_drained())

func test_eine_kassette_ohne_paket_zeigt_eine_leere_flaeche_ihrer_sorte() -> void:
	# Der Wett-Gewinn kennt Sorte und Größe, aber noch keinen Inhalt: kein Kreuz mehr.
	var cell := _cell(Engraving.CATEGORY_MATERIAL)
	assert_false(cell.stamped(), "eine leere Fläche ohne Stempel")
	assert_eq(StampShapeView.cell_count(cell.card_face()), 0, "ohne Zellen")
	assert_not_null(cell.get_node_or_null("Body/Cell0/StampNet"))
	assert_not_null(cell.net_texture(), "die Fläche steht trotzdem da")
	assert_eq(cell.net_accent(), PackDrawerView.COLORS[Engraving.CATEGORY_MATERIAL],
		"und trägt die Sortenfarbe")

func test_eine_operator_karte_liest_amber() -> void:
	# Die eine Farbtrennung der Serie: Wert cyan, Operator amber.
	var cell := _cell(Pack.SHELF_SPECIAL, Pack.operator_pack(StampNet.OP_MIRROR))
	assert_true(cell.has_operator())
	assert_eq(cell.net_accent(), PressNetView.OPERATOR_TINT)
	var plain := _cell(Pack.SHELF_SPECIAL, _number_pack())
	assert_false(plain.has_operator())
	assert_eq(plain.net_accent(), PackDrawerView.COLORS[Pack.SHELF_SPECIAL])

## Der Backschlüssel kennt den TRÄGER: dasselbe Netz auf zwei Trägern sind zwei Bilder.
func test_dasselbe_netz_auf_zwei_traegern_backt_zweimal() -> void:
	var face := StampShapeView.face_of(_number_pack())
	var accent := PackDrawerView.COLORS[Engraving.CATEGORY_NUMBER] as Color
	assert_ne(StampNetOven.face_signature(face, accent, DataCellView.CARRIER_PUNCH),
		StampNetOven.face_signature(face, accent, DataCellView.CARRIER_MODULE))
	var oven := StampNetOven.bake_face(face, accent, DataCellView.CARRIER_PUNCH)
	add_child_autofree(oven)
	var holes := oven.find_children("Stanzung*", "ColorRect", true, false)
	assert_eq(holes.size(), 4, "die Lochkarte stanzt je Wert so viele Löcher (+2, +2)")
	var plain := StampNetOven.bake_face(face, accent, DataCellView.CARRIER_MODULE)
	add_child_autofree(plain)
	assert_eq(plain.find_children("Stanzung*", "ColorRect", true, false).size(), 0,
		"das Service-Modul stanzt nicht")

# --- KORREKTUR-WELLE K: die Karte im SCHACHT liegt QUER ----------------------------

func _quad(cell: DataCellView) -> QuadMesh:
	return (cell.get_node("Body/Cell0/StampNet") as MeshInstance3D).mesh as QuadMesh

# --- WELLE O/P: ROLL und YAW folgen der LAGE --------------------------------------

## LIEGEND ist die Karte quer gerollt und flach gekippt: ihre Breite zeigt nach
## Bild-oben (lokal -Z), ihre Fläche nach oben. Die EINE hochkante Backung bleibt.
func test_liegend_quer() -> void:
	var cell := _cell(Engraving.CATEGORY_NUMBER, _number_pack())
	var body: Node3D = cell.get_node("Body")
	cell.lie_on_glass(Vector3.ZERO)
	assert_almost_eq(body.transform.basis.x.normalized().z, -1.0, 0.001,
		"lie_on_glass: quer gerollt und flach gelegt")
	assert_almost_eq(body.transform.basis.z.normalized().y, 1.0, 0.001,
		"ihre Fläche zeigt nach oben")
	assert_gt(_quad(cell).size.y, _quad(cell).size.x,
		"die EINE Backung bleibt hochkant - liegend liest sie darum aufrecht")

## Die Bündelzahl schaut MIT der Fläche: sie ist ein Kind des Körpers und dreht mit
## ihm, also liegt sie in der Auslage richtig herum auf der Karte - und liest von
## hinten durchs Glas gespiegelt mit.
func test_die_marke_schaut_mit_der_flaeche() -> void:
	var cell := _cell(Engraving.CATEGORY_NUMBER, _number_pack())
	cell.set_count(3)
	cell.badge_on_face = true
	cell.lie_on_glass(Vector3.ZERO)
	var badge: Node3D = cell.get_node("Body/CountBadge")
	var plate: Node3D = cell.get_node("Body/Cell0/StampNet")
	var into := cell.global_transform.affine_inverse()
	var badge_normal := (into.basis * badge.global_transform.basis).z.normalized()
	var plate_normal := (into.basis * plate.global_transform.basis).z.normalized()
	assert_almost_eq(badge_normal.dot(plate_normal), 1.0, 0.001,
		"sie schaut in dieselbe Richtung wie das Netz")
	assert_lt(badge.position.y, 0.0, "auf der Fußhälfte der Karte")
	assert_gt(badge.position.z, DataCellView.DEPTH * 0.5, "und VOR ihrer Fläche")

## DER TRAGE-BOGEN: was der SPIELER bewegt, fliegt ÜBER dem Tisch. Er endet exakt
## auf dem genannten Glaspunkt und unterschreitet das Glas nie.
func test_der_trage_bogen_endet_auf_dem_glaspunkt_und_bleibt_ueber_dem_glas() -> void:
	var cell := _cell(Engraving.CATEGORY_NUMBER)
	cell.lie_on_glass(Vector3.ZERO)
	var target := Vector3(4.0, 0.0, -2.0)
	cell.arc_to(target, 0.3, 1.0)
	assert_true(cell.busy(), "während des Bogens hält sie jeden Schreiber fern")
	var lowest := cell.global_position.y
	var highest := cell.global_position.y
	for step in 5:
		await wait_seconds(0.05)
		lowest = minf(lowest, cell.global_position.y)
		highest = maxf(highest, cell.global_position.y)
	await wait_seconds(0.15)
	assert_gte(lowest, -0.001, "kein Punkt des Bogens liegt unter dem Glas")
	assert_gt(highest, 0.2, "und er ist wirklich ein Bogen, keine Gerade")
	assert_true(cell.global_position.is_equal_approx(target),
		"am Ende steht sie auf dem Punkt")
	assert_true(cell.glass_position().is_equal_approx(target),
		"und ihr Glaspunkt IST das genannte Ziel")

## Und er hält sein Versprechen auch bei SCHRÄGER Sehne: der höchste Punkt liegt
## `peak` über dem HÖHEREN Ende, nie darüber hinaus - sonst stiege eine Karte auf
## dem Weg vom Magazin in die unterste Turm-Etage über die Tischkante (gemessen
## 0,31 Welt, bevor der Hub gekappt wurde).
func test_der_trage_bogen_steigt_nie_ueber_sein_hoeheres_ende() -> void:
	# Die reine Rechnung, für jede Neigung und beide Richtungen.
	for pair in [[-0.55, -4.35], [-4.35, -0.55], [-0.55, -0.55], [0.0, -2.0]]:
		var a: float = pair[0]
		var b: float = pair[1]
		for peak in [0.0, 0.4]:
			var hump := minf(maxf(maxf(a, b) + peak - (a + b) * 0.5, 0.0),
				DataCellView.arc_hump_cap(a, b, peak))
			var top := -99.0
			for i in 201:
				var s := float(i) / 200.0
				top = maxf(top, lerpf(a, b, s) + 4.0 * hump * s * (1.0 - s))
			assert_lte(top, maxf(a, b) + peak + 0.001,
				"%.2f -> %.2f, Scheitel %.2f: hoechster Punkt %.3f" % [a, b, peak, top])
	# ... und die FAHRT selbst: aus dem Magazin tief in den Turm bleibt sie unter
	# ihrem Startpunkt.
	var cell := _cell(Engraving.CATEGORY_NUMBER)
	cell.lie_on_glass(Vector3(0.0, -0.55, 0.0))
	cell.arc_to(Vector3(2.0, -4.35, 0.0), 0.3, 0.0)
	var highest := cell.global_position.y
	for step in 6:
		await wait_seconds(0.05)
		highest = maxf(highest, cell.global_position.y)
	assert_lte(highest, -0.55 + 0.001, "sie steigt auf dem Weg nach unten nicht")

func test_ein_trage_bogen_ohne_zeit_landet_hart() -> void:
	var cell := _cell(Engraving.CATEGORY_MATERIAL)
	cell.lie_on_glass(Vector3.ZERO)
	cell.arc_to(Vector3(1.0, 0.0, 2.0), 0.0, 1.0)
	assert_false(cell.gliding(), "kein Tween, der etwas schuldig bliebe")
	assert_true(cell.glass_position().is_equal_approx(Vector3(1.0, 0.0, 2.0)))

## Und das gedrehte Netz füllt die Karte fast ganz - dafür ist es gedreht.
func test_das_gedrehte_netz_fuellt_die_karte_fast_ganz() -> void:
	var cell := _cell(Engraving.CATEGORY_NUMBER, _number_pack())
	var opening := DataCellView.opening_size()
	var net := cell.net_size()
	assert_gt(net.y / opening.y, 0.9, "es deckt die Karte fast ganz")
	assert_almost_eq(net.x, opening.x * DataCellView.NET_WIDTH_SHARE, 0.0001,
		"und bleibt an der Kartenbreite")
	assert_eq(_quad(cell).size, net, "die Fläche folgt dem Maß")

func test_ein_sonderbestands_stueck_fuellt_sein_fenster_wie_jedes_andere() -> void:
	var cell := _cell(Pack.SHELF_SPECIAL, _number_pack())
	var opening := DataCellView.opening_size()
	assert_lte(cell.net_size().y * 0.5, opening.y * 0.5 + 0.001, "es bleibt im Fenster")
	assert_gt(cell.net_size().y / opening.y, 0.9, "und deckt es fast ganz")

# --- Die Karte beantwortet den Zeiger SELBST (2026-09-04) -------------------------
# Sie schneidet den Zeigerstrahl gegen die Ebene ihrer Netz-Platte, statt dass
# irgendwer ihre Projektion nachrechnet - so antwortet sie in JEDER Lage.

func _aim(camera: Camera3D, at: Vector3) -> Vector2:
	return camera.unproject_position(at)

func _net_plate(cell: DataCellView) -> MeshInstance3D:
	return cell.get_node("Body/Cell0/StampNet") as MeshInstance3D

# --- Die KARTEN-FLÄCHE: Stempel und Ladungen (Welle 2a) ----------------------------

func _pack_cell(pack: Pack) -> DataCellView:
	var cell := DataCellView.new()
	add_child_autofree(cell)
	cell.setup(Pack.shelf_of(pack), pack.tier, pack)
	return cell

func _stamped_pack(shape: String, charges := 3) -> Pack:
	var pack := Pack.number_pack()
	var cells: Array[Dictionary] = []
	for i in BossStamp.SHAPES[shape].size():
		cells.append(StampNet.value_cell(i + 1))
	pack.stamp = BossStamp.make(shape, cells)
	pack.charges_max = charges
	pack.charges = charges
	return pack

func test_eine_karte_mit_paket_zeigt_ihren_stempel() -> void:
	var cell := _pack_cell(_stamped_pack(BossStamp.KREUZ))
	assert_true(cell.stamped())
	assert_eq(StampShapeView.cell_count(cell.card_face()), 5, "fünf Zellen, kein Kreuz aus sechs Seiten")
	assert_not_null(cell.net_texture())

func test_eine_verbrauchte_ladung_backt_die_flaeche_neu() -> void:
	var pack := _stamped_pack(BossStamp.LINIE3, 3)
	var cell := _pack_cell(pack)
	var full := cell.net_texture()
	assert_false(cell.set_pack(pack), "derselbe Stand schreibt nichts")
	pack.charges = 2
	assert_true(cell.set_pack(pack), "eine Ladung weniger ist eine neue Fläche")
	assert_ne(cell.net_texture(), full, "und ein neues Bild")
	assert_eq(int(cell.card_face()["charges"]), 2)
	var twin := _pack_cell(pack)
	assert_eq(twin.net_texture(), cell.net_texture(), "gleiche Flächen teilen EINE Backung")

func test_die_karte_nennt_die_stempel_zelle_unter_dem_zeiger() -> void:
	var cell := _pack_cell(_stamped_pack(BossStamp.T4))
	cell.lie_on_glass(Vector3.ZERO)
	var camera := Camera3D.new()
	add_child_autofree(camera)
	camera.global_position = Vector3(0.0, 6.0, 0.0)
	camera.look_at(Vector3.ZERO, Vector3.FORWARD)
	await wait_frames(1)
	var plate := _net_plate(cell)
	var span: Vector2 = (plate.mesh as QuadMesh).size
	var flat := StampShapeView.field_size(1.0)
	var rects := StampShapeView.cell_rects(cell.card_face(), Rect2(Vector2.ZERO, flat))
	for i in rects.size():
		var middle := rects[i].get_center()
		var share := Vector2((flat.y - middle.y) / flat.y, middle.x / flat.x)
		var local := Vector3((share.x - 0.5) * span.x, (0.5 - share.y) * span.y, 0.0)
		var at := _aim(camera, plate.global_transform * local)
		assert_eq(cell.stamp_cell_at(camera, at), i, "Zelle %d unter dem Zeiger" % i)
		assert_eq(cell.cell_hint_at(camera, at), "Zahl: +%d auf diese Seite" % (i + 1))
