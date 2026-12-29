extends GutTest
## Tier-1-Tests des Charm-Datensatzes und der Registrierung (Charm.all).
## "Meta"-Tests, die die Registrierung selbst absichern: vollständige Anzahl,
## eindeutige ids, gefüllte Anzeigefelder und Konsistenz zwischen id-Konstante
## und Fabrikmethode.

func test_all_returns_all_charms():
	# 72 Charms: die 86 des Obsidian-Katalogs minus die fünf Menü-Charms
	# (Stammgast/Feinschmecker/Mitternachtssnack/Restaurantkritiker/Hausrezept),
	# die mit den Menü-Deals entfielen, minus Wechselgeld, Ausziehtisch,
	# Doppelte Perforation, Doppelte Sechs, Glücksknoten, Großformat,
	# Hausmarke, Legierung und Nachzügler.
	# +11 außerhalb des Katalogs: Beherit, Hochstapler, Prime Time, Vorreiter,
	# Hausjoker, Freigetränk, Rampenlicht, Midashandschuh, Goldader,
	# Blutdiamant, Knochenmark.
	# +3 Verwandler: Zylinderhut, Silberdollar, Achterknoten.
	# −3 mit den Kanten: Rahmenvergolder (wäre ein Doppel des Goldschmieds),
	# Magnetring und Zargenglanz hatten kein Ziel mehr.
	# +23 Essenz-Charms: je einer für jede Essenz ab "selten"
	# (Charm.ESSENCE_REQUIREMENT ist die Liste) - Zündschnur kam mit Knallgas,
	# und die Tarnkappe hängt als erste an einer HÄUFIGEN Essenz (Krypton).
	# +5 Wirkungs-Charms: Quadratur, Sechserpack, Gleichrichter und die beiden
	# ersten Vertrags-Charms Werbetrommel und Winkeladvokat.
	# +3 aus den Playtest-Notizen: Schutzgeld, Wasserfall, Doppelter Boden.
	# +38 der zweiten Welle: 11 Essenz-Charms zu den 11 neuen Essenzen und 27
	# allgemeine (Energie/Pointer, Werkbank, Automat, Auslösungen).
	# −5 im Charm-Rework: Goldener Skarabäus, Leuchtturm, Blackjack, Runde Sache
	# (zu flach oder zu eng) und der Rubinschleifer, dessen Wirkung der Blood
	# Diamond geerbt hat.
	# −2: Politur und Gießkanne hatten keine Stufenleiter mehr.
	# −1 mit der Presse: der Gravierstift schonte einen Verbrauchs-Haushalt, den
	# es nicht mehr gibt.
	# +1 Gleichschliff: der Würfel mit sechs gleichen Seiten.
	# −3 mit dem Essenz-Rework: Sumpflaterne, Sonnenfinsternis und Druckerpresse
	# starben mit Irrlicht, Korona und Ethylen.
	# +3: Zahnlücke, Fallhöhe und Inventur.
	# −3 mit dem Pointer als KOPIE: Zündspule, Rückkopplung und Erdungskabel.
	# +4 mit den Fumbles: Pechvogel, Fumble-Rente, Galgenfrist, Schwarze Katze.
	# +4 mit der Paket-Auswahl: Sammelalbum, Neu gemischt, Glückspilz, Beigabe.
	# −1: die Beigabe (im Paket liegt genau die aufgedruckte Zahl).
	# −1: das Freispiel starb mit den Automaten.
	# −1: der Glückspilz starb mit dem Glück.
	# −3 mit den übrigen Würfeln: Sparschwein, Schmuckkästchen, Zündschnur.
	# −3 mit den Material-Stufen: Stichel, Leuchtfarbe, Glasglocke.
	# −3 ohne Würfel im Laden: Trickdieb-Manschette, Gütesiegel, Mengenrabatt.
	# −10 übertroffene und Füller: Supraleiter, Prime Time, Fallhöhe, Neu gemischt,
	# Kleingedrucktes, Kristallkugel, Equalizer, Pechvogel, Fumble-Rente, Sammelalbum.
	# +13 aus Expansions und Balken: Urlader bis Reservekanister (Kristallkugel zurück).
	assert_eq(Charm.all().size(), 134)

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
