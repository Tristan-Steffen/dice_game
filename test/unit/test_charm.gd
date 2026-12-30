extends GutTest
## Tier-1-Tests des Charm-Datensatzes und der Registrierung (Charm.all).
## "Meta"-Tests, die die Registrierung selbst absichern: vollständige Anzahl,
## eindeutige ids, gefüllte Anzeigefelder und Konsistenz zwischen id-Konstante
## und Fabrikmethode.

func test_all_returns_all_charms():
	assert_eq(Charm.all().size(), 128)

func test_all_ids_are_unique():
	var seen := {}
	for charm in Charm.all():
		assert_false(seen.has(charm.id), "doppelte id: %s" % charm.id)
		seen[charm.id] = true

func test_every_charm_has_filled_metadata():
	for charm in Charm.all():
		assert_ne(charm.id, "", "id fehlt")
		assert_ne(charm.display_name, "", "display_name fehlt bei %s" % charm.id)
		assert_ne(charm.description, "", "description fehlt bei %s" % charm.id)

func test_factory_id_matches_constant():
	# Stichproben: die Fabrikmethode setzt genau die zugehörige id-Konstante.
	assert_eq(Charm.rabbits_foot().id, Charm.RABBITS_FOOT)
	assert_eq(Charm.collectors_amulet().id, Charm.COLLECTORS_AMULET)

func test_model_path_follows_the_file_on_disk():
	# _make verdrahtet ein Modell GENAU DANN, wenn MODEL_DIR + id + ".glb" da ist;
	# sonst bleibt model_path leer und CharmRowView zeigt die Platzhalter-Karte.
	# Kein Charm wird namentlich als modelllos festgeschrieben - die Datei entscheidet.
	for charm in Charm.all():
		var expected := Charm.MODEL_DIR + charm.id + ".glb"
		assert_eq(charm.model_path != "", FileAccess.file_exists(expected),
			"model_path folgt der Datei: %s" % charm.id)
	assert_ne(Charm.rabbits_foot().model_path, "", "Hasenpfote hat ihr Modell")

func test_placeholder_model_is_a_colored_card():
	var model: Node3D = autofree(CharmRowView.placeholder_model(Charm.PENDULUM))
	var mesh_instance: MeshInstance3D = model.get_child(0)
	assert_true(mesh_instance.mesh is BoxMesh, "Platzhalter ist ein flacher Kasten")
	var other: Node3D = autofree(CharmRowView.placeholder_model(Charm.LADYBUG))
	var color_a: Color = mesh_instance.material_override.albedo_color
	var color_b: Color = (other.get_child(0) as MeshInstance3D).material_override.albedo_color
	assert_ne(color_a, color_b, "verschiedene Charms bekommen verschiedene Kartenfarben")

func test_instantiate_is_independent_copy():
	# DieDefinition ist eine geteilte Resource - hier stellvertretend der Vertrag,
	# dass ein Charm ein reiner Datencontainer mit stabiler id bleibt.
	var a := Charm.rabbits_foot()
	var b := Charm.rabbits_foot()
	assert_eq(a.id, b.id)
	assert_ne(a.get_instance_id(), b.get_instance_id(), "jede Fabrik liefert eine neue Instanz")
