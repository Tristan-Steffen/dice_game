extends GutTest
## Gruben, Schächte und Reihen auf der Tischfläche: ihre Maße sind gerechnet, nicht
## getippt (die Vitrine selbst ist am 2026-12-07 gestorben).

func test_das_loch_liegt_in_der_fassung() -> void:
	# pit_rect_in ist die eine Rechnung, die Magazin UND Auslage teilen.
	var strip := Rect2(120.0, 40.0, 800.0, 400.0)
	var unit := 10.0
	var hole := PackDrawerView.pit_rect_in(strip, unit)
	var inset := PackDrawerView.rim_inset(unit)
	assert_true(strip.encloses(hole), "das Feld bleibt im Streifen")
	assert_almost_eq(hole.position.x - strip.position.x, inset, 0.0001)
	assert_almost_eq(strip.end.y - hole.end.y, inset, 0.0001)
	assert_almost_eq(hole.size.x, strip.size.x - inset * 2.0, 0.0001)

func test_das_glas_fuehrt_die_loecherliste() -> void:
	var glass: String = load("res://assets/shaders/screen_glass.gdshader").code
	assert_true(glass.contains("pit_rects[MAX_PITS]"), "das Glas kennt die Liste")
	assert_true(glass.contains("pit_count") and glass.contains("discard"))
	assert_true(glass.contains("const int MAX_PITS = %d" % TableScreen.MAX_PITS),
		"auf demselben Deckel wie TableScreen")
	assert_false(glass.contains("uniform float pit_radius"),
		"und das Glas keinen einzelnen Radius")

func test_die_magazin_grube_bleibt_auf_platz_null() -> void:
	# Sie ist Möbel, kein Auftritt: ihr Platz wird nie geräumt.
	assert_eq(TableScreen.PIT_MAGAZIN, 0)
	assert_gt(TableScreen.PIT_SHOP_PACK0, TableScreen.PIT_MAGAZIN)
	var slots := [
		TableScreen.PIT_SIDE_BET0, TableScreen.PIT_SIDE_BET1,
		TableScreen.PIT_SIDE_BET2, TableScreen.PIT_PAYOUT]
	for i in TableScreen.QUEUE_PIT_COUNT:
		slots.append(TableScreen.queue_pit(i))
	slots.append(TableScreen.PIT_POOL)
	for lane in TableScreen.SWALLOW_PIT_COUNT:
		slots.append(TableScreen.swallow_pit(lane))
	slots.append(TableScreen.PIT_DRUM)
	slots.append(TableScreen.PIT_CHAMBER)
	for i in TableScreen.SHOP_BAY_PIT_COUNT:
		slots.append(TableScreen.SHOP_BAY_PITS[i])
	for pit: int in TableScreen.SHOP_PACK_PITS:
		slots.append(pit)
	slots.append(TableScreen.PIT_TRAY)
	slots.append(TableScreen.PIT_OPENING)
	slots.append(TableScreen.PIT_BAG)
	slots.append(TableScreen.PIT_CHARM)
	for column in range(1, PackDrawerView.COLUMNS):
		slots.append(TableScreen.magazin_pit(column))
	slots.append(TableScreen.PIT_SOCKET)
	for i in TableScreen.AUSLAGE_SEAT_PIT_COUNT:
		slots.append(TableScreen.PIT_AUSLAGE_SEAT0 + i)
	slots.append(TableScreen.PIT_INFO_SHAFT)
	for slot: int in slots:
		assert_lt(slot, TableScreen.MAX_PITS, "jeder Schacht hat seinen Platz")
	assert_eq(slots.size(), TableScreen.MAX_PITS - 10,
		"und mehr gibt es nicht (3, 4, 9, 28-30 und 33-35 frei)")
	# Die KAMMER haengt hinter den Schluck-Bahnen an (der Platz der toten Tischsektion).
	assert_eq(TableScreen.PIT_CHAMBER,
		TableScreen.swallow_pit(TableScreen.SWALLOW_PIT_COUNT - 1) + 1)
	# Die Würfel-Hebebühnen hängen ans ENDE, damit kein bestehender Platz
	# umnummeriert wird - und keine teilt ihr Loch mit einer anderen: die
	# Warteschlange fährt je Platz eine eigene Maschine (Fahrten überlappen),
	# der Schluck je Grubenwürfel eine Bahn.
	assert_gt(TableScreen.PIT_QUEUE0, TableScreen.PIT_PAYOUT)
	assert_eq(TableScreen.PIT_QUEUE0, 10)
	assert_eq(TableScreen.queue_pit(TableScreen.QUEUE_PIT_COUNT - 1) + 1,
		TableScreen.PIT_POOL, "die Warteschlangen-Plätze liegen am Stück")
	assert_eq(TableScreen.PIT_SWALLOW0, TableScreen.PIT_POOL + 1)
	# Die TURM-BUCHT hängt ganz hinten dran - die vier toten Aufspann-Plätze sind
	# mit der Bühnen-Fahrt gestorben (Welle Y).
	assert_eq(TableScreen.PIT_DRUM, TableScreen.swallow_pit(2) + 1)
	# Die Bahnen 3-5 hängen hinter der Bucht an (Spieler-Wunsch 2026-10-25: alle zugleich).
	assert_eq(TableScreen.swallow_pit(3), TableScreen.PIT_DRUM + 1)
	assert_eq(TableScreen.swallow_pit(TableScreen.SWALLOW_PIT_COUNT - 1),
		TableScreen.PIT_CHAMBER - 1)
	# Die Mulden der Kassetten-Plätze hängen ganz hinten an (2026-10-29).
	assert_eq(TableScreen.SHOP_BAY_PITS[0], TableScreen.PIT_CHAMBER + 1)
	# Die vierte Mulde nimmt den frei gewordenen Platz 2, die letzten zwei hängen hinten an.
	assert_eq(TableScreen.SHOP_BAY_PITS[3], 2)
	assert_eq(TableScreen.SHOP_BAY_PITS[4], TableScreen.PIT_OPENING + 1)
	assert_eq(TableScreen.PIT_CHARM, 31, "Platz 31 zieht seit 2026-11-18 die ausgeworfene Diskette ein")
	assert_eq(TableScreen.PIT_CHARM + 1, TableScreen.PIT_TRAY)
	assert_false(TableScreen.PERMANENT_PITS.has(TableScreen.PIT_CHARM), "ein Einzug ist kein Möbel")
	assert_eq(TableScreen.PIT_TRAY + 4, TableScreen.PIT_OPENING, "33-35 sind frei")
	assert_eq(TableScreen.SHOP_PACK_PITS[1], TableScreen.SHOP_BAY_PITS[TableScreen.SHOP_BAY_PIT_COUNT - 1] + 1,
		"dahinter die Sektionen der Paket-Fläche")
	assert_eq(TableScreen.SHOP_PACK_PITS[5] + 1, TableScreen.PIT_BAG, "dahinter der Beutel-Einzug")
	assert_eq(TableScreen.PIT_BAG + 1, TableScreen.PIT_MAGAZIN_TAIL0,
		"dahinter die Trays 2-4 des Magazins")
	assert_eq(TableScreen.magazin_pit(0), TableScreen.PIT_MAGAZIN, "Tray 1 bleibt Platz null")
	assert_eq(TableScreen.magazin_pit(PackDrawerView.COLUMNS - 1) + 1, TableScreen.PIT_SOCKET,
		"dahinter das Dauer-Loch der Wurfgrube")
	assert_eq(TableScreen.PIT_SOCKET + 1, TableScreen.PIT_AUSLAGE_SEAT0,
		"dahinter die versenkten Würfel-Sitze der Auslage")
	assert_eq(TableScreen.PIT_AUSLAGE_SEAT0 + TableScreen.AUSLAGE_SEAT_PIT_COUNT,
		TableScreen.PIT_INFO_SHAFT, "dahinter der Schacht des Auslage-Displays")
	assert_eq(TableScreen.PIT_INFO_SHAFT + 1, TableScreen.MAX_PITS, "und er zuletzt")
	for column in PackDrawerView.COLUMNS:
		assert_true(TableScreen.PERMANENT_PITS.has(TableScreen.magazin_pit(column)),
			"Tray %d ist Möbel" % (column + 1))
	assert_false(TableScreen.PERMANENT_PITS.has(TableScreen.PIT_BAG), "ein Einzug ist kein Möbel")
	for pit: int in TableScreen.SHOP_PACK_PITS:
		assert_false(TableScreen.PERMANENT_PITS.has(pit), "eine Sektion ist kein Möbel")
	for i in TableScreen.SHOP_BAY_PIT_COUNT:
		assert_true(TableScreen.PERMANENT_PITS.has(TableScreen.SHOP_BAY_PITS[i]), "Mulde %d ist Möbel" % i)
	assert_true(TableScreen.PERMANENT_PITS.has(TableScreen.PIT_OPENING), "sie ist Möbel")
	assert_true(TableScreen.PERMANENT_PITS.has(TableScreen.PIT_TRAY), "sie ist Möbel")
	assert_eq(TableScreen.SWALLOW_PIT_COUNT, TableScreen.QUEUE_PIT_COUNT, "je Grubenwürfel eine Bahn")
	var source: String = load("res://scripts/table/table_screen.gd").source_code
	assert_false(source.contains("clamp_pit"), "clamp_pit ist tot")
	# Jeder Warteschlangen-Platz und jede Schluck-Bahn hat SEIN Loch.
	assert_eq(TableScreen.queue_pit(0), TableScreen.PIT_QUEUE0)
	assert_eq(TableScreen.queue_pit(99), TableScreen.PIT_QUEUE0 + 5, "geklemmt")
	assert_eq(TableScreen.swallow_pit(99), TableScreen.PIT_CHAMBER - 1, "geklemmt")
	# Die Ablage der Auszahlungs-Seite ist EINE Plattform, also EIN Loch - und ein
	# eigenes: die drei Wett-Gruben dürfen derweil offen stehen.
	for i in SideBetPanel.OFFER_COUNT:
		assert_ne(TableScreen.PIT_PAYOUT, TableScreen.side_bet_pit(i),
			"die Ablage teilt keinen Platz mit dem Tresen")
	# Jeder Wett-Plot hat SEINEN Platz: drei Gruben können gleichzeitig offen stehen.
	var seen: Array[int] = []
	for i in SideBetPanel.OFFER_COUNT:
		var slot := TableScreen.side_bet_pit(i)
		assert_false(seen.has(slot), "Plot %d bekommt ein eigenes Loch" % i)
		seen.append(slot)
	assert_eq(seen, [TableScreen.PIT_SIDE_BET0, TableScreen.PIT_SIDE_BET1,
		TableScreen.PIT_SIDE_BET2])
	# Der Schwarzmarkt schneidet seit den Schubfächern (2026-11-26) kein Loch mehr.
	assert_false(source.contains("PIT_SECRET"), "seine Plätze sind frei")

# --- Die Plätze der Ware (reine Mathematik, keine Körper) ----------------------

func test_eine_reihe_steht_mittig_und_in_fester_teilung() -> void:
	var spots := TableProps.row_spots(3, 100.0, 10.0)
	assert_eq(spots.size(), 3)
	assert_almost_eq(spots[0] + spots[2], 0.0, 0.0001, "mittig um die Feldmitte")
	assert_almost_eq(spots[1], 0.0, 0.0001)
	assert_almost_eq(spots[1] - spots[0], 10.0, 0.0001, "feste Teilung, solange sie passt")

func test_eine_volle_reihe_rueckt_zusammen_statt_ueberzulaufen() -> void:
	var span := 30.0
	var spots := TableProps.row_spots(6, span, 10.0)
	assert_eq(spots.size(), 6)
	assert_lte(spots[5] - spots[0], span, "die Reihe bleibt im Feld")
	assert_lt(spots[1] - spots[0], 10.0, "sie rückt zusammen")

func test_eine_leere_reihe_hat_keine_plaetze() -> void:
	assert_eq(TableProps.row_spots(0, 100.0, 10.0).size(), 0)
	assert_eq(TableProps.row_spots(3, 0.0, 10.0).size(), 0)

func test_was_liegt_bleibt_liegen_alles_andere_steigt() -> void:
	assert_eq(ShopController.grade_for(true), ShopController.GRADE_STAND,
		"was schon in der Auslage steht, bleibt liegen")
	assert_eq(ShopController.grade_for(false), ShopController.GRADE_RISE,
		"alles andere kommt durch die Fläche herauf")

func test_der_lautere_grad_gewinnt() -> void:
	# Sammeln sich Meldungen an, bis wirklich gestellt wird, darf die leiseste die
	# lauteste nicht verschlucken.
	assert_eq(ShopController.louder_grade(
		ShopController.GRADE_STAND, ShopController.GRADE_RISE),
		ShopController.GRADE_RISE)
	assert_eq(ShopController.louder_grade(
		ShopController.GRADE_RISE, ShopController.GRADE_STAND),
		ShopController.GRADE_RISE)
	assert_eq(ShopController.louder_grade(
		ShopController.GRADE_STAND, ShopController.GRADE_STAND),
		ShopController.GRADE_STAND)

func test_der_schacht_ist_tiefer_als_das_hoechste_stueck() -> void:
	# Sonst stünde ein Würfel auf der gesenkten Plattform noch über der Fläche.
	assert_gt(LiftShaftView.standard_depth(), LiftShaftView.content_depth(),
		"über dem höchsten Stück bleibt Kopffreiheit")
	assert_gt(LiftShaftView.standard_depth(), LiftShaftView.content_depth(),
		"und der Würfel verschwindet ganz darin")
	# Und die Öffnungsbänder müssen das höchste Stück durchlassen, sonst schöbe es
	# sich am Sturz fest - vorn wie hinten, denn der Schacht ist symmetrisch.
	assert_gt(LiftShaftView.standard_depth() * LiftShaftView.MOUTH_SHARE,
		LiftShaftView.content_depth(), "die Öffnungsbänder lassen das höchste Stück durch")
	assert_lt(LiftShaftView.MOUTH_SHARE, 1.0, "und darüber bleibt ein Sturz stehen")
	# Die Ware wartet am ENDE des Hohlraums, nicht knapp hinter dem Sturz - sonst
	# läge sie im Blickwinkel durch das Öffnungsband.
	assert_gte(LiftShaftView.CAVITY_SHARE, 1.0,
		"der Hohlraum ist so tief wie der Schacht")

## Wer KEINE Reichweite meldet, merkt vom Sicherheitsabstand nichts: Laden, Hinterzimmer,
## Schlitzreihe und Magazin fahren dieselbe Maschine wie zuvor.
func test_ohne_gemeldete_reichweite_bleibt_der_hohlraum_unveraendert() -> void:
	var shaft: LiftShaftView = autofree(LiftShaftView.new())
	shaft.depth = 2.0
	assert_almost_eq(shaft.cavity_span(), 2.0 * LiftShaftView.CAVITY_SHARE, 0.0001,
		"ohne Meldung nimmt der Hohlraum sein volles Wunschmaß")
	shaft.cavity_reach = 0.4
	assert_almost_eq(shaft.cavity_span(), 0.4 - LiftShaftView.REACH_CLEAR, 0.0001,
		"gemeldet heißt eingehalten - und nie ganz bis an die Nachbarwand")

## Der Pool-Schacht meldet NUR VORN: dort beginnt eine Naht unter ihm die Turm-Bucht,
## hinten schiebt die Ablage herein und braucht die volle Länge.
func test_die_vordere_meldung_kuerzt_nur_die_vordere_seite() -> void:
	var shaft := LiftShaftView.new()
	add_child_autofree(shaft)
	shaft.front_cavity_reach = 0.5
	shaft.setup(Vector3.ZERO, Vector2(1.0, 3.0), 2.0)
	var wanted := 2.0 * LiftShaftView.CAVITY_SHARE
	assert_almost_eq(shaft.cavity_span(1.0), wanted, 0.0001,
		"hinten bleibt der Hohlraum unbegrenzt")
	assert_almost_eq(shaft.cavity_span(-1.0), 0.5 - LiftShaftView.REACH_CLEAR, 0.0001,
		"vorn hält er die Meldung ein")
	assert_almost_eq(shaft.exit_offset(), 1.5 - LiftShaftView.REACH_CLEAR, 0.0001,
		"und das abgehende Stück fährt nur bis an das neue Ende")
	# Kein Bauteil - Hohlraum wie Sohle - reicht VORN über Wand plus Meldung hinaus.
	var front_limit := 1.0 + 0.5 + LiftShaftView.WALL * 2.0
	var back_reach := 0.0
	for child in shaft.get_children():
		if not (child is MeshInstance3D) or not ((child as MeshInstance3D).mesh is BoxMesh):
			continue
		var box: BoxMesh = (child as MeshInstance3D).mesh
		var near: float = -(child.position.x - box.size.x * 0.5)
		assert_lte(near, front_limit + 0.0001,
			"%s bleibt vorn in der gemeldeten Reichweite" % child.name)
		back_reach = maxf(back_reach, child.position.x + box.size.x * 0.5)
	assert_almost_eq(back_reach, 1.0 + LiftShaftView.WALL * 2.0 + wanted, 0.0001,
		"hinten steht die Stirnwand am vollen Wunschmaß")

## Ohne die vordere Meldung ist der Schacht symmetrisch wie eh und je.
func test_ohne_vordere_meldung_bleibt_der_schacht_symmetrisch() -> void:
	var shaft := LiftShaftView.new()
	add_child_autofree(shaft)
	shaft.setup(Vector3.ZERO, Vector2(1.0, 3.0), 2.0)
	assert_almost_eq(shaft.cavity_span(-1.0), shaft.cavity_span(1.0), 0.0001,
		"beide Hohlräume sind gleich tief")
	var sole: MeshInstance3D = shaft.get_node("Sole")
	assert_almost_eq(sole.position.x, 0.0, 0.0001, "und die Sohle steht mittig")

func test_die_charm_zeile_blaettert_mit_der_ware() -> void:
	# ui/ greift nicht in table/ - also spiegelt der Laden die Zahl, und dieser
	# Test hält die beiden gleich.
	assert_almost_eq(ShopController.FLIP_DELAY, LiftShaftView.SINK_TIME, 0.0001,
		"die neuen Karten erscheinen im Augenblick des Band-Schritts")
	assert_lt(ShopController.FLIP_DELAY, LiftShaftView.swap_cycle_time(),
		"und die Seite ist gewechselt, bevor der Umschlag steht")

# --- Die Ankunft --------------------------------------------------------------

func test_ankommen_darf_sich_setzen() -> void:
	assert_gt(LiftShaftView.LIFT_TIME, LiftShaftView.SINK_TIME,
		"Aufsteigen dauert länger als Absinken - die Ankunft ist die Aussage")
	assert_gt(LiftShaftView.DIP, 0.0, "und sie rastet mit einem Setz-Dip ein")
	# Die alte Morph-Hebebühne der Zelle ist ersetzt: es gibt nur noch die Maschine.
	var cell: DataCellView = autofree(DataCellView.new())
	assert_false(cell.has_method("lift_through_glass"),
		"eine Kassette steigt nicht mehr von selbst durch die Fläche")
	assert_false(cell.has_method("sink_through_glass"),
		"und sie sinkt auch nicht mehr von selbst hindurch - sie fährt")

# --- Die PHYSISCHE Regel des Ankunfts-Grades -----------------------------------

func test_eine_bucht_ohne_koerper_zeigt_ware_immer_als_ankunft() -> void:
	# Die Seite mag glauben, sie liege noch da - seit dem Abgang ist sie körperlich
	# fort. Der Wiedereintritt über den Laden-Knopf hängt genau daran.
	assert_eq(ShopController.grade_on_stand(ShopController.GRADE_STAND, false),
		ShopController.GRADE_RISE, "leere Bucht: die Ware kommt an")
	assert_eq(ShopController.grade_on_stand(ShopController.GRADE_STAND, true),
		ShopController.GRADE_STAND, "was wirklich liegt, bleibt liegen")
	assert_eq(ShopController.grade_on_stand(ShopController.GRADE_RISE, true),
		ShopController.GRADE_RISE, "und ein lauter Grad bleibt laut")
	assert_eq(ShopController.grade_on_stand(ShopController.GRADE_RISE, false),
		ShopController.GRADE_RISE)

# --- Die Plattform trägt das Bild der Anzeige ----------------------------------

func test_die_deckhaut_bildet_die_welt_genau_wie_world_to_pixel_ab() -> void:
	# Der Shader rechnet Weltposition -> Display-UV. Die Abbildung MUSS die von
	# world_to_pixel sein, sonst zeigte die Platte ein verschobenes Bild.
	var code: String = load("res://assets/shaders/display_skin.gdshader").code
	assert_true(code.contains("render_mode unshaded"), "unbeleuchtet wie das Glas")
	assert_true(code.contains("(world_position.z - display_map.x) / display_map.y"),
		"u = (z - z_min) / z_span")
	assert_true(code.contains("(display_map.z - world_position.x) / display_map.w"),
		"v = (x_max - x) / x_span - die Tiefenachse ist gespiegelt")
	assert_true(code.contains("MODEL_MATRIX"),
		"gerechnet wird aus der Weltposition, nicht aus einer UV")
	# Die gemessenen Farbton-Konstanten sind tot - der bündige Stand ist jetzt per
	# Konstruktion pixelidentisch.
	assert_false((LiftShaftView as GDScript).get_script_constant_map().has("DECK_TOP"),
		"kein gemessener Deckel-Ton mehr")
	for gone: String in ["BAY_GROUND"]:
		assert_false((ShopController as GDScript).get_script_constant_map().has(gone),
			"der Laden mißt keinen Buchtgrund mehr")
		assert_false((SecretShopView as GDScript).get_script_constant_map().has(gone),
			"das Hinterzimmer ebenso wenig")

# --- Kein Rahmen mehr: weder Lichtfuge noch Kragen -----------------------------

func test_die_lichtfuge_und_der_kragen_sind_restlos_fort() -> void:
	# Die Schnittkante steht nackt: kein Kragen auf der Fläche, keine Fuge davor.
	# Was den Schacht lesbar macht, liegt IN ihm.
	var shaft := (LiftShaftView as GDScript).get_script_constant_map()
	for gone: String in ["RIM_IN", "RIM_OUT", "RIM_H", "RIM_SINK", "RIM_ALBEDO",
			"RIM_EMISSION", "RIM_EMISSION_ENERGY"]:
		assert_false(shaft.has(gone), "%s gehört keinem Schacht mehr" % gone)
	assert_true(shaft.has("GLOW_H"), "der innere Lichtsaum bleibt")
	for source: String in ["res://scripts/table/lift_shaft_view.gd",
			"res://scripts/ui/shop_controller.gd",
			"res://scripts/ui/secret_shop_view.gd"]:
		var code: String = FileAccess.get_file_as_string(source)
		assert_false(code.contains("lift_seam"), "%s kennt keine Lichtfuge" % source)
		assert_false(code.contains("SEAM_"), "%s trägt kein SEAM_-Symbol" % source)
	var machine: String = FileAccess.get_file_as_string(
		"res://scripts/table/lift_shaft_view.gd")
	assert_false(machine.contains("RIM_"), "und der Schacht kein RIM_-Symbol")
	assert_false(machine.contains("_rim_material"), "auch kein Kragen-Material")
	# Der Takt der Fugen ist mit ihnen gestorben.
	var root: String = FileAccess.get_file_as_string("res://scripts/scene_root.gd")
	for gone: String in ["_play_shop_seams", "_play_secret_seam", "_seam_token",
			"_secret_seam_token", "set_lift_seam", "hide_lift_seam"]:
		assert_false(root.contains(gone), "scene_root taktet kein %s mehr" % gone)

# --- Der PARK ist die VOLLE Tiefe, und die halbe Parkung ist restlos fort ---------

func test_die_halbe_parkhoehe_ist_tot() -> void:
	var shaft := (LiftShaftView as GDScript).get_script_constant_map()
	assert_false(shaft.has("PARK_SHARE"),
		"es gibt keinen Anteil mehr - der Park IST die Fahrstrecke")
	var code: String = FileAccess.get_file_as_string(
		"res://scripts/table/lift_shaft_view.gd")
	assert_false(code.contains("PARK_SHARE"), "auch nicht als Wort")
	# Die Restlogik der halben Parkung: ein Stück zurück heben bzw. vor dem Band-Schritt
	# noch nachsenken. Beides ist bei voller Tiefe die Strecke NULL.
	assert_false(code.contains("depth - park_y()"),
		"kein Rest-Hub zwischen Parkhöhe und Sohle mehr")
	# scene_root bestellt seit dem 2026-12-01 (Spieler-Wunsch) für die Wett-Gruben einen
	# flacheren Park (BET_PARK_SHARE → LiftShaftView.park_depth) - das ist ein eigener,
	# bestellter Stand, nicht die alte halbe Parkung des Schachts.
	assert_false(FileAccess.get_file_as_string(
		"res://test/integration/test_side_bet_counter.gd").contains("PARK_SHARE"))

func test_ein_bestellter_flacherer_park_laesst_fahrt_und_baender_stehen() -> void:
	var shaft := LiftShaftView.new()
	autofree(shaft)
	shaft.depth = 3.0
	shaft.travel_share = 2.0
	shaft.park_depth = 1.5
	assert_almost_eq(shaft.park_y(), 1.5, 0.0001, "die Ware wartet höher")
	assert_almost_eq(shaft.drop(), 6.0, 0.0001, "die Band-Ebene bleibt, wo sie war")
	assert_almost_eq(shaft.park_rise(), 4.5, 0.0001, "dazwischen fährt der Hub")
	shaft.park_depth = 5.0
	assert_almost_eq(shaft.park_y(), 3.0, 0.0001, "nie tiefer als der Schacht")
	shaft.park_depth = 0.0
	assert_almost_eq(shaft.park_y(), 3.0, 0.0001, "ohne Bestellung die volle Tiefe")

func test_der_park_endet_auf_der_anzeigetiefe() -> void:
	var shaft := LiftShaftView.new()
	autofree(shaft)
	shaft.depth = 2.4
	assert_almost_eq(shaft.park_y(), shaft.depth, 0.0001,
		"geparkt wird auf der ANZEIGE-Tiefe - das ist das Gruben-Bild")
	assert_almost_eq(shaft.drop(), shaft.depth, 0.0001,
		"ohne bestellte Tieffahrt fällt die Band-Ebene damit zusammen")
	assert_almost_eq(shaft.park_rise(), 0.0, 0.0001, "und es gibt keinen Weg dazwischen")

## Die Takte, ehrlich nachgerechnet: ohne Tieffahrt hebt der Park nichts mehr zurück,
## dafür fährt der SCHIRM - und jede Fahrt aus dem Park beginnt damit, ihn einzuziehen.
func test_die_takte_des_parkens_rechnen_den_schirm_mit() -> void:
	var shaft := LiftShaftView.new()
	autofree(shaft)
	shaft.depth = 2.4
	assert_almost_eq(shaft.park_cycle_time(),
		LiftShaftView.SINK_TIME + LiftShaftView.PUSH_TIME + LiftShaftView.COVER_TIME,
		0.0001, "senken, Band-Schritt, Schirm - kein Rest-Hub")
	assert_almost_eq(LiftShaftView.rise_cycle_time(),
		LiftShaftView.COVER_TIME + LiftShaftView.LIFT_TIME + LiftShaftView.DIP_TIME,
		0.0001, "Schirm ein, dann hebt die Ware")
	assert_almost_eq(shaft.leave_park_time(),
		LiftShaftView.COVER_TIME + LiftShaftView.PUSH_TIME + LiftShaftView.LIFT_TIME
			+ LiftShaftView.DIP_TIME, 0.0001,
		"Schirm ein, Band-Schritt, leere Platte herauf - kein Vor-Senken mehr")
	assert_lt(shaft.leave_park_time(), LiftShaftView.swap_cycle_time(),
		"und der Abgang aus dem Park bleibt unter dem Deckel der Abrechnung")
	# Mit Tieffahrt liegen Park und Band-Ebene auseinander: der Weg dazwischen ist ein
	# eigener Schlag, und die beiden Deckel rechnen ihn ehrlich mit.
	shaft.travel_share = 2.0
	assert_almost_eq(shaft.park_cycle_time(),
		LiftShaftView.SINK_TIME + LiftShaftView.PUSH_TIME + LiftShaftView.LIFT_TIME
			+ LiftShaftView.COVER_TIME, 0.0001, "der Park hebt aus der Tiefe zurück")
	assert_almost_eq(shaft.leave_park_time(),
		LiftShaftView.COVER_TIME + LiftShaftView.SINK_TIME + LiftShaftView.PUSH_TIME
			+ LiftShaftView.LIFT_TIME + LiftShaftView.DIP_TIME, 0.0001,
		"und der Abgang sinkt erst auf sie hinunter")
	assert_almost_eq(LiftShaftView.rise_cycle_time(),
		LiftShaftView.COVER_TIME + LiftShaftView.LIFT_TIME + LiftShaftView.DIP_TIME,
		0.0001, "die AUFFAHRT kennt nur den Parkstand und bleibt, wie sie war")

## Der Schirm hat EINE Textquelle: die Gewinn-Beschriftung der Wette. Sie wird genau
## einmal formuliert - der Setzen-Knopf und der Deckel lesen dieselbe Zeile.
func test_die_gewinn_beschriftung_hat_genau_eine_quelle() -> void:
	var panel: String = FileAccess.get_file_as_string(
		"res://scripts/ui/side_bet_panel.gd")
	assert_eq(panel.count("reward_label("), 1,
		"das Fenster formuliert den Gewinn an EINER Stelle (prize_label)")
	for foreign: String in ["res://scripts/scene_root.gd",
			"res://scripts/table/lift_shaft_view.gd",
			"res://scripts/table/bet_prize_view.gd"]:
		var code: String = FileAccess.get_file_as_string(foreign)
		assert_false(code.contains("reward_label"),
			"%s formuliert keinen Gewinn - er bekommt ihn gemeldet" % foreign)
	# Und die Maschine kennt keine Wetten: sie nimmt eine fertige Zeile entgegen.
	var machine: String = FileAccess.get_file_as_string(
		"res://scripts/table/lift_shaft_view.gd")
	for foreign: String in ["SideBet", "side_bet"]:
		assert_false(machine.contains(foreign),
			"der Schacht weiß nichts von %s" % foreign)

# --- Die WANDHAUT wird BESTELLT, und nur der Tresen bestellt ----------------------

## JEDE Grube des Tisches trägt dieselbe Wand, und die Textur hat EINE Quelle:
## scene_root nennt sie, alle anderen bekommen sie GEMELDET.
func test_die_wandhaut_hat_eine_quelle_und_deckt_jede_grube() -> void:
	var root: String = FileAccess.get_file_as_string("res://scripts/scene_root.gd")
	assert_true(root.contains("shaft.order_skin(PIT_SKIN)"),
		"die Paket-Fläche des Ladens trägt sie")
	assert_true(root.contains("pit.wall_color = MagazinTrayDress.wall_color(column)"),
		"die Trays selbst tragen die Wand ihres Geräts (Plan magazin_trays)")
	assert_true(root.contains("shaft.order_skin(PIT_SKIN)"),
		"und die Sektion eines Wett-Plots ebenso")
	for foreign: String in ["res://scripts/table/pack_pit_view.gd",
			"res://scripts/table/lift_shaft_view.gd"]:
		var code: String = FileAccess.get_file_as_string(foreign)
		assert_false(code.contains("gruben_lichtleisten"),
			"%s greift nicht selbst nach der Textur - sie wird gemeldet" % foreign)

## Und die TIEFFAHRT ebenso: nur eine Grube, die OFFEN stehen bleibt, hat eine
## Nachbarin, in deren Loch die wartende Ware erschiene. Alle anderen fahren flach.
func test_die_tieffahrt_hat_genau_einen_besteller() -> void:
	var root: String = FileAccess.get_file_as_string("res://scripts/scene_root.gd")
	assert_eq(root.count("travel_share"), 1,
		"scene_root bestellt die Tieffahrt an EINER Stelle (_bet_shaft_on)")
	assert_eq(root.count("BET_PIT_DIVE"), 2,
		"eine Quelle für das Maß - Deklaration und die eine Bestellung")
	for foreign: String in ["res://scripts/table/pack_pit_view.gd",
			"res://scripts/ui/shop_controller.gd",
			"res://scripts/ui/secret_shop_view.gd",
			"res://scripts/ui/pack_drawer_view.gd"]:
		var code: String = FileAccess.get_file_as_string(foreign)
		assert_false(code.contains("travel_share"),
			"%s fährt flach - seine Grube steht nie offen" % foreign)
	# Ungebeten ist die Fahrt genau die Anzeige-Tiefe: kein Laden merkt etwas davon.
	var shaft := LiftShaftView.new()
	autofree(shaft)
	shaft.depth = LiftShaftView.standard_depth()
	assert_almost_eq(shaft.travel_share, 1.0, 0.0001)
	assert_almost_eq(shaft.drop(), LiftShaftView.standard_depth(), 0.0001)

## Der Takt der Blenden liegt IN den bestehenden Schlägen: die Zyklus-Deckel bleiben
## Zahl für Zahl dieselben, ein Öffnungsband kostet keine Zeit.
func test_die_blenden_verlaengern_keinen_takt() -> void:
	var shaft := LiftShaftView.new()
	autofree(shaft)
	assert_almost_eq(LiftShaftView.cycle_time(),
		LiftShaftView.SINK_TIME + LiftShaftView.PUSH_TIME + LiftShaftView.LIFT_TIME
			+ LiftShaftView.DIP_TIME, 0.0001)
	assert_almost_eq(shaft.park_cycle_time(),
		LiftShaftView.SINK_TIME + LiftShaftView.PUSH_TIME + LiftShaftView.COVER_TIME,
		0.0001)
	for takt: float in [LiftShaftView.SINK_TIME, LiftShaftView.LIFT_TIME,
			LiftShaftView.COVER_TIME]:
		assert_lte(LiftShaftView.SHUTTER_TIME, takt,
			"eine Blende paßt in jeden Schlag, neben dem sie fährt")

# --- Der Rundenend-Takt der Wuerfel-Buehne --------------------------------------

func test_das_rundenende_laesst_die_pool_ordnung_stehen() -> void:
	var root: String = FileAccess.get_file_as_string("res://scripts/scene_root.gd")
	var takt := root.find("func _play_tray_return")
	assert_gt(takt, 0, "die Zeremonie steht im Koordinator")
	var flush_at := root.find("_flush_ablage_tail(", takt)
	var exit_at := root.find("await exit.finished", takt)
	var rise_at := root.find("run_rise", takt)
	assert_gt(flush_at, takt, "erst fährt die letzte Ablage-Reihe ein")
	assert_lt(flush_at, exit_at, "dann geht die Warteschlange ab")
	assert_lt(exit_at, rise_at, "und erst danach fährt der Träger herauf")
	assert_false(root.contains("reorder_pool_full"), "das Spiel ordnet den Vorrat nie um")

func test_das_blinde_glas_und_der_tausch_dahinter_sind_tot() -> void:
	var root: String = FileAccess.get_file_as_string("res://scripts/scene_root.gd")
	var shaft: String = FileAccess.get_file_as_string("res://scripts/table/lift_shaft_view.gd")
	for dead: String in ["KUHLE", "fade_cover_opacity", "set_cover_opacity",
			"run_cover_hatch"]:
		assert_false(root.contains(dead), "%s ist im Koordinator fort" % dead)
		assert_false(shaft.contains(dead), "%s ist in der Maschine fort" % dead)

func test_im_koordinator_wird_nichts_gemischt() -> void:
	var root: String = FileAccess.get_file_as_string("res://scripts/scene_root.gd")
	assert_false(root.contains("round_pool_kinds.shuffle()"), "der Stapel wird nie gemischt")
	assert_false(root.contains("shuffle_row("), "und die Ablage auch nicht")
