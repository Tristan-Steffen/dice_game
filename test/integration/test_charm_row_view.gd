extends GutTest
## Tier-2-Tests der Charm-Reihe (CharmRowView): sechs LAUFWERKE in einer Reihe, je Charm
## eine Diskette im Schlitz und ein Hologramm über der Linse, der EINE Schreiber
## (set_charms) fährt Körper statt sie neu zu bauen.

var row: CharmRowView

func before_each() -> void:
	row = CharmRowView.new()
	add_child_autofree(row)

func _charms(n: int) -> Array[Charm]:
	var list: Array[Charm] = []
	for i in n:
		list.append(Charm.rabbits_foot())
	return list

# --- set_charms ---------------------------------------------------------------

func test_places_one_model_per_charm():
	row.set_charms(_charms(3))
	assert_eq(row.charm_nodes.size(), 3)

func test_caps_at_six_spots():
	row.set_charms(_charms(10))
	assert_eq(row.charm_nodes.size(), CharmRowView.SPOT_COUNT)

func test_empty_clears_the_row():
	row.set_charms(_charms(4))
	row.set_charms([])
	assert_eq(row.charm_nodes.size(), 0)

func test_rebuild_replaces_previous_models():
	row.set_charms(_charms(5))
	row.set_charms(_charms(2))
	assert_eq(row.charm_nodes.size(), 2, "alte Modelle werden ersetzt, nicht angehängt")

# --- Platz-Geometrie ----------------------------------------------------------

func test_six_readers_stand_in_a_straight_row():
	assert_eq(row.readers.size(), CharmRowView.SPOT_COUNT, "je Platz ein Laufwerk")
	for i in CharmRowView.SPOT_COUNT:
		assert_almost_eq(row.readers[i].position.x, CharmRowView.LINE_X, 0.001)
		assert_almost_eq(row.readers[i].position.y, CharmRowView.SPOT_Y, 0.001,
			"das Laufwerk steht auf dem Filz")

func test_readers_mirror_across_z_axis():
	row.set_projectors(6, true)
	assert_almost_eq(row.readers[0].position.z, -row.readers[5].position.z, 0.001)

func test_readers_evenly_spaced_in_z():
	for i in range(1, CharmRowView.SPOT_COUNT):
		assert_almost_eq(row.readers[i].position.z - row.readers[i - 1].position.z,
			CharmRowView.LINE_SPACING, 0.001)

func test_a_reader_fits_between_its_neighbours():
	assert_lt(CharmReaderView.SIZE.z, CharmRowView.LINE_SPACING, "Laufwerke berühren sich nie")

func test_hologram_hovers_over_the_lens():
	row.set_charms(_charms(2))
	for i in 2:
		var lens := row.spot_global_position(i)
		var holo := row.charm_nodes[i].global_position
		assert_almost_eq(holo.y, lens.y + CharmRowView.HOVER_HEIGHT, 0.001, "über der Linse")
		assert_almost_eq(holo.z, lens.z, 0.001)
		assert_gt(lens.y, CharmReaderView.SIZE.y, "die Linse sitzt auf dem Laufwerk")

func test_the_disk_sits_in_the_slot_and_its_text_stays_outside():
	row.set_charms(_charms(1))
	var disk: CharmDiskView = row.disks[0]
	var reader := row.readers[0]
	var local := reader.to_local(disk.global_position)
	assert_almost_eq(local.x, CharmReaderView.LOADED_X, 0.001, "mitten im Schlitz")
	# Was im Schlitz steckt, endet an der Front; der Text liegt ganz davor.
	var front := -CharmReaderView.SIZE.x * 0.5
	var inside := local.x + CharmDiskView.SIZE.x * 0.5 - front
	assert_almost_eq(inside, CharmDiskView.INSERT_DEPTH, 0.05, "nur Schieber und Bild stecken")
	var text_top := reader.to_local(disk.desc_label.global_position).x
	assert_lt(text_top, front, "die Wirkung liegt vor dem Schlitz")

func test_the_row_front_edge_is_the_disk_front():
	row.set_charms(_charms(1))
	var front := row.to_local(row.disks[0].global_position).x - CharmDiskView.SIZE.x * 0.5
	assert_almost_eq(front, CharmRowView.front_edge_x(), 0.001)

# --- Laufwerke ----------------------------------------------------------------

func test_occupied_readers_glow_and_empty_ones_stay_dark():
	row.set_charms(_charms(2))
	assert_ne(row.readers[0].glow_color(), CharmReaderView.DARK, "belegt leuchtet")
	assert_eq(row.readers[2].glow_color(), CharmReaderView.DARK, "leer bleibt dunkel")

func test_reader_glow_follows_rarity():
	var charms: Array[Charm] = [Charm.rabbits_foot(), Charm.broken_mirror(), Charm.lucky_cigarettes()]
	row.set_charms(charms)
	assert_ne(row.readers[0].glow_color(), row.readers[1].glow_color(),
		"Gewöhnlich und Legendär leuchten verschieden")
	assert_eq(row.readers[0].glow_color(), row.readers[2].glow_color(),
		"gleiche Rarität teilt ihre Farbe")

func test_reader_rests_below_the_bloom_threshold():
	row.set_charms(_charms(1))
	var rest := row.readers[0].glow_color()
	assert_lt(maxf(maxf(rest.r, rest.g), rest.b), 0.95, "Ruhe bleibt unter der Schwelle")

func test_flash_charm_lifts_the_reader_and_falls_back():
	row.set_charms(_charms(1))
	var rest := row.readers[0].glow_color()
	row.flash_charm(0)
	await wait_seconds(0.09)
	assert_gt(row.readers[0].glow_color().b, rest.b, "der Saum steigt")
	await wait_seconds(0.6)
	assert_almost_eq(row.readers[0].glow_color().b, rest.b, 0.02, "und fällt zurück")

func test_flash_charm_tolerates_invalid_index():
	row.set_charms(_charms(1))
	row.flash_charm(-1)
	row.flash_charm(5)  # außerhalb - darf nicht abstürzen
	assert_eq(row.charm_nodes.size(), 1)

func test_one_light_per_occupied_spot_sees_only_models():
	row.set_charms(_charms(2))
	assert_eq(row.spot_lights.size(), 2, "je Platz ein Strahler")
	assert_eq(row.spot_lights[0].light_cull_mask, CharmRowView.MODEL_LIGHT_LAYER,
		"der Filz sieht ihn nicht")

# --- Der EINE Schreiber -------------------------------------------------------

func test_reorder_keeps_the_bodies_and_moves_them():
	var charms := _charms(3)
	row.set_charms(charms)
	var disk: CharmDiskView = row.disks[0]
	var moved: Array[Charm] = [charms[1], charms[2], charms[0]]
	row.set_charms(moved)
	assert_eq(row.disks[2], disk, "dieselbe Diskette, nur ein anderer Platz")
	assert_true(disk.carrying(), "sie fährt im Trage-Bogen")
	row.settle_hard()
	assert_almost_eq(disk.global_position.distance_to(
		row.readers[2].disk_global_transform().origin), 0.0, 0.001, "hart steckt sie")

func test_an_incoming_disk_flies_in_and_its_reader_waits():
	var charm := Charm.rabbits_foot()
	var disk := CharmDiskView.new(charm)
	add_child_autofree(disk)
	disk.global_position = Vector3(0.0, 1.0, 0.0)
	var charms: Array[Charm] = [charm]
	row.set_charms(charms, {charm: disk})
	assert_eq(row.disks[0], disk, "die gekaufte Diskette wird die der Reihe")
	assert_true(row.arriving(), "bis zur Landung fliegt sie")
	assert_eq(row.readers[0].glow_color(), CharmReaderView.DARK, "das Laufwerk zeigt den Platz leer")
	assert_false(row.charm_nodes[0].visible, "kein Hologramm vor der Landung")
	row.settle_hard()
	assert_false(row.arriving())
	assert_ne(row.readers[0].glow_color(), CharmReaderView.DARK, "danach leuchtet es")
	assert_true(row.charm_nodes[0].visible)

func test_release_disk_hands_the_body_over():
	row.set_charms(_charms(2))
	var disk := row.release_disk(0)
	assert_not_null(disk)
	assert_null(disk.get_parent(), "die Reihe gibt ihn frei")
	disk.free()

func test_drag_lifts_the_disk_and_end_drag_returns_it():
	row.set_charms(_charms(2))
	row.begin_drag(1)
	assert_true(row.dragging())
	row.drag_to(Vector3(30.0, 0.0, 0.0))
	assert_almost_eq(row.disks[1].global_position.y, CharmRowView.DRAG_HEIGHT, 0.001)
	assert_eq(row.drop_target(row.readers[0].global_position), 0, "das nächste Laufwerk quer")
	row.end_drag()
	assert_false(row.dragging())
	row.settle_hard()
	assert_almost_eq(row.disks[1].global_position.distance_to(
		row.readers[1].disk_global_transform().origin), 0.0, 0.001)

func test_sale_text_lands_on_the_hovered_reader_only():
	row.set_charms(_charms(3))
	row.set_badges({0: "+2"})
	row.set_sale(1, "VERKAUF $4")
	assert_eq(row.readers[1].display_text(), "VERKAUF $4")
	assert_eq(row.readers[0].display_text(), "+2", "der Nachbar zeigt weiter seinen Zähler")
	row.set_sale(-1, "")
	assert_eq(row.readers[1].display_text(), "")

# --- Lichtgestalt ---------------------------------------------------------------

func _surfaces_of(node: Node, out: Array) -> void:
	if node is MeshInstance3D:
		out.append(node)
	for child in node.get_children():
		_surfaces_of(child, out)

func test_model_wears_the_hologram():
	# Jede Fläche trägt den Hologramm-Shader mit gesättigter Originalfarbe/-textur.
	row.set_charms(_charms(1))
	var meshes: Array = []
	_surfaces_of(row.charm_models[0], meshes)
	assert_gt(meshes.size(), 0, "das Modell bringt Flächen mit")
	var checked := 0
	for mesh_instance: MeshInstance3D in meshes:
		var count := mesh_instance.mesh.get_surface_count() if mesh_instance.mesh != null else 0
		for s in count:
			var material := mesh_instance.get_active_material(s) as ShaderMaterial
			assert_not_null(material, "die Fläche trägt den Hologramm-Shader")
			assert_eq(material.shader, CharmRowView.HOLO_SHADER)
			assert_gt(float(material.get_shader_parameter("saturation")), 1.0,
				"die Farbe wird gesättigt, nicht ausgegraut")
			checked += 1
	assert_gt(checked, 0, "mindestens eine Fläche geprüft")

## Das Modell bleibt MASSIV und beleuchtet: der Effekt liegt darüber, nie additiv
## (der additive Ersatz war viel zu hell).
func test_the_hologram_is_not_additive():
	var code: String = CharmRowView.HOLO_SHADER.code
	assert_false(code.contains("blend_add"), "nicht additiv")
	assert_false(code.contains("unshaded"), "beleuchtet")
	assert_false(code.contains("flicker"), "kein Flackern - clean, nicht CRT")

## Lichtkante plus Kegel (Spieler-Wahl 2026-09-09): je Platz ein kurzer Kegel aus der
## Linse, das Modell schwebt auf und ab, der Saum trägt das Blau.
func test_emitter_cone_and_hover_bob():
	row.set_charms(_charms(2))
	assert_eq(row.cone_nodes.size(), 2, "je Platz ein Kegel")
	var cone := row.cone_nodes[0].mesh as CylinderMesh
	assert_almost_eq(cone.height, CharmRowView.CONE_HEIGHT, 0.001)
	assert_lt(cone.height, 3.0, "kurz - kein Splitter unter der 15°-Kamera")
	var first: ShaderMaterial = row.charm_materials[0][0]
	assert_almost_eq(float(first.get_shader_parameter("rim_gain")), CharmRowView.HOLO_RIM, 0.001)
	var before: float = row.charm_models[0].position.y
	await wait_seconds(0.6)
	assert_ne(row.charm_models[0].position.y, before, "das Modell schwebt auf und ab")
	assert_lte(absf(row.charm_models[0].position.y) * CharmRowView.MODEL_SCALE,
		CharmRowView.BOB_HEIGHT + 0.001, "und bleibt im Hub")

func test_flash_charm_lifts_the_holo_sheen():
	row.set_charms(_charms(1))
	var materials: Array = row.charm_materials[0]
	assert_gt(materials.size(), 0, "die Flächen sind gemerkt")
	var first: ShaderMaterial = materials[0]
	assert_almost_eq(float(first.get_shader_parameter("flash")), 0.0, 0.001)
	row.flash_charm(0)
	await wait_seconds(0.09)
	assert_gt(float(first.get_shader_parameter("flash")), 0.0, "der Schimmer zieht mit")
	await wait_seconds(0.6)
	assert_almost_eq(float(first.get_shader_parameter("flash")), 0.0, 0.02,
		"und fällt zurück")

func test_cached_model_resource_stays_untouched():
	# Die Materialien liegen im geteilten GLB-Cache - die Reihe legt ihren Shader
	# als Flächen-Override DARÜBER, statt die Ressource anzufassen.
	var path := Charm.rabbits_foot().model_path
	var probe: Node3D = autofree(CharmRowView.model_scene(path).instantiate())
	var meshes: Array = []
	_surfaces_of(probe, meshes)
	var first: MeshInstance3D = meshes[0]
	row.set_charms(_charms(1))
	assert_true(first.get_active_material(0) is BaseMaterial3D,
		"die gecachte Ressource bleibt ein Originalmaterial")

func test_headless_starts_no_load_thread():
	# Kopflos ist der Texturspeicher der Renderer-Attrappe nicht fadensicher: kein
	# Ladeauftrag darf laufen, model_scene() liefert trotzdem blockierend.
	assert_false(CharmRowView.threaded_loads(), "die Suite läuft kopflos")
	var path := ""
	for charm in Charm.all():
		if charm.model_path != "" and CharmRowView.cached_model_scene(charm.model_path) == null:
			path = charm.model_path
			break
	assert_ne(path, "", "ein ungeladenes Modell für die Probe")
	CharmRowView.request_model_scene(path)
	assert_eq(CharmRowView.models_in_flight(), 0, "kein Ladethread")
	assert_eq(CharmRowView.models_queued(), 0, "und keine Schlange")
	assert_not_null(CharmRowView.model_scene(path), "geliefert wird trotzdem")

# --- Projektoren an der USB-Leiste ------------------------------------------------

func test_ten_ports_stand_and_only_plugged_ones_glow():
	assert_eq(row.ports.size(), CharmRowView.PORT_COUNT)
	assert_eq(row.reader_ports, [3, 4, 5] as Array[int], "die drei mittleren zuerst")
	assert_eq(row.port_light_color(0), CharmReaderView.DARK, "ein freier Port ist dunkel")
	assert_eq(row.port_light_color(3), CharmReaderView.STANDBY, "angeschlossen glimmt er")
	row.set_projectors(6, true)
	assert_eq(row.reader_ports, [2, 3, 4, 5, 6, 7] as Array[int], "sechs wachsen zur Mitte")

func test_a_new_projector_takes_the_next_port_and_charms_keep_their_order():
	var charms: Array[Charm] = [Charm.rabbits_foot(), Charm.horseshoe()]
	row.set_charms(charms, {}, true)
	row.set_projectors(7, true)
	assert_eq(row.readers.size(), 7)
	assert_eq(row.reader_ports.back(), 8, "der siebte steht rechts außen")
	row.set_projectors(8, true)
	assert_eq(row.reader_ports.front(), 1, "der achte links außen")
	for i in charms.size():
		assert_almost_eq(row.disk_of(i).global_position.distance_to(
			row.readers[i].disk_global_transform().origin), 0.0, 0.001,
			"die Diskette zieht mit an den Projektor ihres Platzes")
	assert_ne(row.port_light_color(1), CharmReaderView.STANDBY, "der Port trägt die Rarität des Charms")

func test_a_projector_lights_its_halo_only_with_a_charm():
	var charms: Array[Charm] = [Charm.rabbits_foot()]
	row.set_charms(charms, {}, true)
	assert_ne(row.readers[0].halo_color(), Color.BLACK, "belegt fällt der Lichthof auf den Filz")
	assert_eq(row.readers[1].halo_color(), Color.BLACK, "leer bleibt er aus")

# --- AUSBAU (CharmWay): Kegel, Totems, Einbau --------------------------------------

func _disk_in_the_shop(charm: Charm) -> CharmDiskView:
	var disk := CharmDiskView.new(charm)
	add_child(disk)
	disk.global_position = Vector3(-20.0, 1.0, 5.0)
	return disk

## Reihe [Hasenpfote, Hausjoker, Papagei]; der Hausjoker bekommt den Krit. Liefert {plain, offer, disk, old}.
func _start_upgrade() -> Dictionary:
	var plain: Array[Charm] = [Charm.rabbits_foot(), Charm.house_joker(), Charm.parrot_totem()]
	row.set_charms(plain, {}, true)
	var offer := Charm.with_way(CharmWay.JOKER_CRIT)
	var disk := _disk_in_the_shop(offer)
	var old: CharmDiskView = row.disks[1]
	row.set_charms(_with(plain, 1, offer), {offer: disk})
	return {"plain": plain, "offer": offer, "disk": disk, "old": old}

func _with(charms: Array[Charm], at: int, charm: Charm) -> Array[Charm]:
	var out := charms.duplicate()
	out[at] = charm
	return out

## Skriptlose Node3D der Reihe: ihre Hologramme und die festen Anker, die schon die leere hat.
func _plain_nodes(of: CharmRowView) -> int:
	if not of.is_inside_tree():
		add_child_autofree(of)
	return of.get_children().filter(func(c: Node) -> bool: return c.get_class() == "Node3D" and c.get_script() == null).size()

## Was die Reihe wirklich in der Szene hält: je Charm eine Diskette, ein Hologramm, ein Strahler.
func _assert_no_leftovers(count: int) -> void:
	await wait_process_frames(2)
	var kinds := {"Diskette": 0, "Hologramm": -_plain_nodes(CharmRowView.new()), "Strahler": 0}
	for child in row.get_children():
		if child is CharmDiskView:
			kinds["Diskette"] += 1
		elif child is SpotLight3D:
			kinds["Strahler"] += 1
	kinds["Hologramm"] += _plain_nodes(row)
	assert_eq(kinds, {"Diskette": count, "Hologramm": count, "Strahler": count})

## Nie liegen zwei Disketten im selben Schlitz: die alte ist fort, sobald die neue hineingleitet.
func test_the_old_disk_is_pulled_in_before_the_new_one_slides():
	var go := _start_upgrade()
	var old: CharmDiskView = go["old"]
	var disk: CharmDiskView = go["disk"]
	var home := row.readers[1].disk_global_transform().origin
	var frames := 0
	while row.arriving() and frames < 200:
		await wait_process_frames(1)
		frames += 1
		if row.arriving() and disk.global_position.distance_to(home) < CharmDiskView.INSERT_DEPTH - 0.01:
			assert_false(old.visible, "Bild %d" % frames)
			assert_true(row.charm_nodes[1].visible, "das Hologramm steht bis zur Landung")
	assert_between(frames, 10, 199)
	await _assert_no_leftovers(3)

## Aus jedem Augenblick des Flugs derselbe Endzustand.
func test_settle_hard_ends_alike_from_any_moment():
	for wait: float in [0.05, 0.2, 0.3, CharmRowView.CARRY_TIME + 0.05, CharmRowView.CARRY_TIME + 0.15]:
		var go := _start_upgrade()
		await wait_seconds(wait)
		row.settle_hard()
		assert_false(row.arriving())
		assert_eq(row.effect_at(1), CharmWay.JOKER_CRIT)
		assert_true((go["disk"] as Node3D).visible)
		assert_almost_eq((go["disk"] as Node3D).global_position.distance_to(row.readers[1].disk_global_transform().origin), 0.0, 0.001)
		await _assert_no_leftovers(3)
		row.set_charms([] as Array[Charm], {}, true)

func test_the_hologram_stays_until_the_upgraded_disk_lands():
	var go := _start_upgrade()
	var old: CharmDiskView = go["old"]
	assert_true(row.arriving())
	assert_eq(row.disks[1], go["disk"], "gebucht ist die neue")
	assert_true(old.visible and not old.is_queued_for_deletion(), "die alte steckt noch")
	assert_almost_eq(old.global_position.distance_to(row.readers[1].disk_global_transform().origin), 0.0, 0.001)
	assert_true(row.charm_nodes[1].visible, "ihr Hologramm steht weiter")
	assert_eq(row.readers[1].name_text(), "HAUSJOKER")
	var before := row.cone_color(1)
	await wait_seconds(CharmRowView.CARRY_TIME + CharmRowView.SLIDE_TIME + 0.12)
	assert_false(row.arriving())
	assert_ne(row.cone_color(1), before, "jetzt trägt der Kegel die Farbe des Krits")
	assert_gt(float((row.charm_materials[1][0] as ShaderMaterial).get_shader_parameter("flash")), 0.0, "und blitzt einmal")
	assert_almost_eq(row.disks[1].global_position.distance_to(row.readers[1].disk_global_transform().origin), 0.0, 0.001)
	await _assert_no_leftovers(3)

func test_without_an_incoming_disk_the_swap_is_immediate():
	var plain: Array[Charm] = [Charm.house_joker()]
	row.set_charms(plain, {}, true)
	var offer := Charm.with_way(CharmWay.JOKER_MULT)
	row.set_charms([offer] as Array[Charm])
	assert_false(row.arriving())
	assert_true(row.disks[0].upgraded())
	assert_eq(row.effect_at(0), CharmWay.JOKER_MULT)
	await _assert_no_leftovers(1)

func test_a_hard_swap_seats_even_an_incoming_disk():
	var plain: Array[Charm] = [Charm.house_joker()]
	row.set_charms(plain, {}, true)
	var offer := Charm.with_way(CharmWay.JOKER_MULT)
	row.set_charms([offer] as Array[Charm], {offer: _disk_in_the_shop(offer)}, true)
	assert_false(row.arriving())
	assert_almost_eq(row.disks[0].global_position.distance_to(row.readers[0].disk_global_transform().origin), 0.0, 0.001)
	await _assert_no_leftovers(1)

func test_settle_hard_ends_the_swap():
	var go := _start_upgrade()
	row.settle_hard()
	assert_false(row.arriving())
	assert_eq(row.effect_at(1), CharmWay.JOKER_CRIT)
	assert_almost_eq((go["disk"] as Node3D).global_position.distance_to(row.readers[1].disk_global_transform().origin), 0.0, 0.001)
	await wait_seconds(0.8)  # kein alter Tween schreibt nach
	assert_almost_eq((go["disk"] as Node3D).global_position.distance_to(row.readers[1].disk_global_transform().origin), 0.0, 0.001)
	await _assert_no_leftovers(3)

func test_another_change_mid_flight_keeps_the_swap_going():
	var go := _start_upgrade()
	row.set_charms(_with(go["plain"], 1, go["offer"]))
	assert_true(row.arriving())
	assert_true(row.charm_nodes[1].visible)
	await wait_seconds(CharmRowView.CARRY_TIME + CharmRowView.SLIDE_TIME + 0.2)
	assert_false(row.arriving())
	await _assert_no_leftovers(3)

func test_moved_mid_flight_it_goes_to_its_new_place():
	var go := _start_upgrade()
	var moved: Array[Charm] = [go["offer"], go["plain"][0], go["plain"][2]]
	row.set_charms(moved)
	assert_false(row.arriving())
	await wait_seconds(CharmRowView.CARRY_TIME + 0.4)
	assert_almost_eq((go["disk"] as Node3D).global_position.distance_to(row.readers[0].disk_global_transform().origin), 0.0, 0.001)
	assert_eq(row.effect_at(0), CharmWay.JOKER_CRIT)
	await _assert_no_leftovers(3)

func test_sold_mid_flight_nothing_is_left_behind():
	var go := _start_upgrade()
	var disk := row.release_disk(1)
	assert_eq(disk, go["disk"])
	row.set_charms([go["plain"][0], go["plain"][2]] as Array[Charm])
	disk.free()
	await wait_seconds(0.8)
	assert_false(row.arriving())
	await _assert_no_leftovers(2)

func test_dragged_mid_flight_the_new_disk_is_simply_there():
	var go := _start_upgrade()
	row.begin_drag(1)
	assert_false(row.arriving())
	assert_eq(row.effect_at(1), CharmWay.JOKER_CRIT)
	row.drag_to(Vector3(10.0, 0.0, 0.0))
	row.end_drag()
	await wait_seconds(CharmRowView.CARRY_TIME + 0.1)
	assert_almost_eq((go["disk"] as Node3D).global_position.distance_to(row.readers[1].disk_global_transform().origin), 0.0, 0.001)
	await _assert_no_leftovers(3)

func test_a_new_run_mid_flight_clears_everything():
	_start_upgrade()
	row.settle_hard()
	row.set_charms([] as Array[Charm], {}, true)
	assert_eq(row.readers[1].glow_color(), CharmReaderView.DARK)
	await wait_seconds(0.8)
	await _assert_no_leftovers(0)

func test_an_upgrade_onto_a_disk_still_in_flight():
	var plain: Array[Charm] = [Charm.house_joker()]
	row.set_charms(plain, {plain[0]: _disk_in_the_shop(plain[0])})
	var offer := Charm.with_way(CharmWay.JOKER_CRIT)
	row.set_charms([offer] as Array[Charm], {offer: _disk_in_the_shop(offer)})
	assert_true(row.charm_nodes[0].visible)
	await wait_seconds(CharmRowView.CARRY_TIME + CharmRowView.SLIDE_TIME + 0.2)
	assert_false(row.arriving())
	assert_eq(row.effect_at(0), CharmWay.JOKER_CRIT)
	await _assert_no_leftovers(1)

func test_the_cone_shows_what_the_way_makes_strong():
	var lights := {CharmWay.DRINK_BIG: TableScreen.TRAIL_BASE_COLOR, CharmWay.JOKER_MULT: TableScreen.TRAIL_MULT_COLOR,
		CharmWay.JOKER_CRIT: TableScreen.CRIT_COLOR, CharmWay.RUSH_ALWAYS: CasinoStyle.MONEY}
	for way: String in lights:
		row.set_charms([Charm.with_way(way)] as Array[Charm], {}, true)
		var cone := row.cone_color(0)
		var want: Color = lights[way]
		assert_almost_eq(cone.h, want.h, 0.01, way)
		assert_almost_eq(cone.a, CharmRowView.WAY_CONE_ALPHA, 0.001)
		assert_almost_eq(row.readers[0].lens_color().h, want.h, 0.01, way)
	row.set_charms([Charm.house_joker()] as Array[Charm], {}, true)
	assert_almost_eq(row.cone_color(0).a, CharmRowView.CONE_ALPHA, 0.001)
	assert_eq(row.readers[0].lens_color(), CharmDiskView.energized(CharmReaderView.LENS_COLOR, 1.4))

func test_a_totem_wears_the_cone_of_the_upgraded_neighbour_it_copies():
	var run := GameRun.new_run()
	run.owned_charms.assign([Charm.with_way(CharmWay.JOKER_CRIT), Charm.parrot_totem(), Charm.rabbits_foot()])
	var effects := {}
	var ids := run.charm_ids()
	for j in ids.size():
		effects[run.charm_slots()[j]] = ids[j]
	row.set_charms(run.owned_charms, {}, true)
	row.set_effects(effects)
	assert_eq(row.cone_color(1), row.cone_color(0))
	assert_eq(row.readers[1].lens_color(), row.readers[0].lens_color())
	assert_eq(row.effect_at(2), "", "der unausgebaute bleibt bei seiner Seltenheit")

func test_a_totem_waits_for_the_landing_of_its_neighbour():
	_start_upgrade()
	row.set_effects({0: Charm.RABBITS_FOOT, 1: CharmWay.JOKER_CRIT, 2: CharmWay.JOKER_CRIT})
	assert_eq(row.effect_at(2), "")
	row.settle_hard()
	assert_eq(row.effect_at(2), CharmWay.JOKER_CRIT)
	assert_eq(row.cone_color(2), row.cone_color(1))

func test_the_shop_calls_one_reader_at_a_time():
	row.set_charms([Charm.house_joker(), Charm.rabbits_foot()] as Array[Charm], {}, true)
	var rest := row.readers[0].glow_color()
	row.set_call(0, "AUSBAU")
	assert_eq(row.readers[0].display_text(), "AUSBAU")
	assert_eq(row.readers[1].display_text(), "")
	row.set_call(1, "AUSBAU")
	assert_eq(row.readers[0].glow_color(), rest)
	row.set_call(-1, "")
	assert_eq(row.readers[1].display_text(), "")

func test_only_the_disk_under_the_pointer_explains_itself():
	row.set_charms([Charm.house_joker(), Charm.free_drink()] as Array[Charm], {}, true)
	row.explain(0)
	assert_eq(row.disks[0].desc_label.text, PathText.charm_hover(row.current_charms[0]))
	assert_eq(row.disks[1].desc_label.text, PathText.charm_text(row.current_charms[1]))
	row.explain(-1)
	assert_eq(row.disks[0].desc_label.text, PathText.charm_text(row.current_charms[0]))
