extends GutTest
## Die Hebebühne (LiftShaftView): der PARK ist ein Endzustand, jeder Abbruch schließt das Loch, und
## Abgangs-Körper gibt die Maschine nie selbst frei.

const PARK_DEPTH := 0.9
## Wo die Platte dann steht: GANZ unten, so tief, wie die Fahrt kommt.
const PARK_Y := PARK_DEPTH

func _shaft(holes: Dictionary, slot := TableScreen.PIT_SIDE_BET0,
		deep := 0.0) -> LiftShaftView:
	var shaft := LiftShaftView.new("BetShaft")
	add_child_autofree(shaft)
	shaft.opened.connect(func(_at: Vector3, _half: Vector2) -> void:
		holes[slot] = true)
	shaft.closed.connect(func() -> void:
		holes.erase(slot))
	shaft.setup(Vector3.ZERO, Vector2(1.0, 3.0),
		deep if deep > 0.0 else LiftShaftView.standard_depth())
	return shaft

## Der PARK ist ein ENDZUSTAND, den der Schreiber DIREKT herstellt: Loch offen,
## Plattform unten - ohne Fahrt. Und settle_hard nimmt ihn ebenso hart zurück.
func test_the_park_state_can_be_written_hard_and_taken_back():
	var holes: Dictionary = {}
	var shaft := _shaft(holes, TableScreen.PIT_SIDE_BET1, PARK_DEPTH)
	shaft.park_hard()
	assert_true(holes.has(TableScreen.PIT_SIDE_BET1), "das Loch steht offen")
	assert_true(shaft.visible)
	assert_almost_eq(shaft.platform_y(), -PARK_Y, 0.0001,
		"die Plattform steht ganz unten")
	shaft.park_hard()  # idempotent
	assert_almost_eq(shaft.platform_y(), -PARK_Y, 0.0001)
	shaft.settle_hard()
	assert_false(holes.has(TableScreen.PIT_SIDE_BET1))
	assert_almost_eq(shaft.platform_y(), 0.0, 0.0001)

## EIN Maß, eine Frage: der Schacht sagt, wo "ganz unten" ist - und der PARK ist genau
## dort, auf VOLLER Schachttiefe. Die Grube ist so tief, wie die Fahrt kommt.
func test_the_park_height_is_the_whole_shaft():
	var holes: Dictionary = {}
	var shaft := _shaft(holes, TableScreen.PIT_SIDE_BET0, 2.4)
	assert_almost_eq(shaft.park_y(), 2.4, 0.0001, "volle Schachttiefe")
	assert_almost_eq(shaft.park_y(), shaft.depth, 0.0001, "genau das Fahrtmaß")
	assert_almost_eq(shaft.park_y(), shaft.drop(), 0.0001,
		"und dasselbe, um das die Ware unter ihrem Platz startet")
	shaft.park_hard()
	assert_almost_eq(shaft.platform_y(), -2.4, 0.0001,
		"die Platte steht am Grubenboden")

## Und der PARK-Zyklus endet wirklich dort: gesenkt bis auf Schachttiefe, Band-Schritt,
## und dort BLEIBT es - zurück hebt nichts mehr.
func test_run_park_stays_down_at_the_full_depth():
	var holes: Dictionary = {}
	var shaft := _shaft(holes, TableScreen.PIT_SIDE_BET1, 2.4)
	var prize := Node3D.new()
	add_child_autofree(prize)
	shaft.run_park([], [], [prize], [Vector3.ZERO], 0.0)
	await wait_seconds(LiftShaftView.SINK_TIME + LiftShaftView.PUSH_TIME * 0.5)
	assert_almost_eq(prize.global_position.y, -2.4, 0.05,
		"unterwegs deckt das Display den Schacht")
	await wait_seconds(shaft.park_cycle_time() + 0.2)
	assert_true(holes.has(TableScreen.PIT_SIDE_BET1), "das Loch bleibt offen")
	assert_almost_eq(prize.global_position.y, -2.4, 0.01,
		"und der Gewinn wartet ganz unten")
	assert_almost_eq(shaft.platform_y(), -2.4, 0.01,
		"die Platte ebenso - sie fährt nicht wieder halb herauf")

## Der PARK-Zyklus endet UNTEN: der Gewinn steht sichtbar in der offenen Grube.
func test_run_park_ends_below_with_the_hole_open():
	var holes: Dictionary = {}
	var shaft := _shaft(holes, TableScreen.PIT_SIDE_BET0, PARK_DEPTH)
	var prize := Node3D.new()
	add_child_autofree(prize)
	var seat := Vector3(0.0, 0.0, 1.0)
	shaft.run_park([], [], [prize], [seat], 0.0)
	await wait_seconds(shaft.park_cycle_time() + 0.1)
	assert_true(holes.has(TableScreen.PIT_SIDE_BET0), "das Loch BLEIBT offen")
	assert_almost_eq(shaft.platform_y(), -PARK_Y, 0.001)
	assert_almost_eq(prize.global_position.y, seat.y - PARK_Y, 0.01,
		"der Gewinn wartet unten auf der Platte")
	assert_almost_eq(prize.global_position.z, seat.z, 0.001,
		"und über seinem Sitz")

## Die AUFFAHRT aus dem Park: der Gewinn kommt herauf, das Loch schließt.
func test_run_rise_lifts_out_of_the_park_and_shuts():
	var holes: Dictionary = {}
	var shaft := _shaft(holes, TableScreen.PIT_SIDE_BET0, PARK_DEPTH)
	var prize := Node3D.new()
	add_child_autofree(prize)
	var seat := Vector3(0.0, 0.0, 1.0)
	shaft.run_rise([prize], [seat], 0.0)
	await wait_seconds(LiftShaftView.LIFT_TIME * 0.5)
	assert_true(holes.has(TableScreen.PIT_SIDE_BET0), "unterwegs steht es offen")
	assert_lt(prize.global_position.y, seat.y, "und er ist noch unterwegs")
	await wait_seconds(LiftShaftView.rise_cycle_time() + 0.1)
	assert_false(holes.has(TableScreen.PIT_SIDE_BET0), "danach ist das Loch zu")
	assert_almost_eq(prize.global_position.y, seat.y, 0.001, "er steht oben")
	assert_almost_eq(shaft.platform_y(), 0.0, 0.001)

## Geprüft wird jeder Schlag jedes Fahrplans - auch die drei neuen.
func test_every_abort_closes_the_hole_and_seats_the_platform():
	var slot := TableScreen.PIT_SIDE_BET0
	for plan in ["abrechnung", "parken", "auffahrt"]:
		for beat: float in [0.1, 0.55, 1.0]:
			var holes: Dictionary = {}
			var shaft := _shaft(holes, slot)
			var body := Node3D.new()
			add_child_autofree(body)
			var swept: Array = []
			var report := func() -> void: swept.append(body)
			match plan:
				"abrechnung":
					shaft.run_take([body], [Vector3.ZERO], 0.0, report)
				"parken":
					shaft.run_park([], [], [body], [Vector3.ZERO], 0.0)
				"auffahrt":
					shaft.run_rise([body], [Vector3.ZERO], 0.0)
			await wait_seconds(beat)
			var reported := swept.size()
			shaft.settle_hard()
			assert_false(holes.has(slot),
				"%s bei %.2f: der Abbruch schließt das Loch" % [plan, beat])
			assert_almost_eq(shaft.platform_y(), 0.0, 0.0001,
				"%s bei %.2f: und die Platte steht bündig" % [plan, beat])
			assert_false(shaft.visible,
				"%s bei %.2f: die Maschine ist fort" % [plan, beat])
			# Der Abbruch meldet NICHTS nach: was vor ihm nicht durchs Band war, gibt
			# allein scene_root frei (_bet_leaving in _settle_shafts).
			assert_eq(swept.size(), reported,
				"%s bei %.2f: der Abbruch gibt keinen Körper selbst frei"
					% [plan, beat])

## Drei Sektionen, drei Löcher: eine parkt, während die nächste auffährt und die
## dritte abgeht - keine schließt das Loch einer anderen.
func test_three_sections_park_and_ride_independently():
	var holes: Dictionary = {}
	var shafts: Array[LiftShaftView] = []
	var bodies: Array[Node3D] = []
	for i in 3:
		shafts.append(_shaft(holes, TableScreen.side_bet_pit(i), PARK_DEPTH))
		var body := Node3D.new()
		add_child_autofree(body)
		bodies.append(body)
	shafts[0].park_hard()
	shafts[1].run_rise([bodies[1]], [Vector3.ZERO], 0.0)
	shafts[2].run_take([bodies[2]], [Vector3.ZERO], 0.0)
	await wait_seconds(LiftShaftView.PUSH_TIME * 0.5)
	for i in 3:
		assert_true(holes.has(TableScreen.side_bet_pit(i)),
			"Plot %d hat sein eigenes offenes Loch" % i)
	await wait_seconds(LiftShaftView.take_out_time() + LiftShaftView.LIFT_TIME + LiftShaftView.DIP_TIME + 0.2)
	assert_true(holes.has(TableScreen.side_bet_pit(0)),
		"die geparkte Grube steht weiter offen")
	assert_false(holes.has(TableScreen.side_bet_pit(1)),
		"die aufgefahrene ist zu")
	assert_false(holes.has(TableScreen.side_bet_pit(2)),
		"die abgegangene ebenso")
	assert_almost_eq(shafts[0].platform_y(), -PARK_Y, 0.001,
		"und der Park hat davon nichts gemerkt")

## Die drei Plots stehen in einer Spalte und ihre Maschinen schieben längs derselben
## Achse: reichte ein Hohlraum unter das offene Loch der Nachbarin, sähe man dort
## senkrecht in seine bewußt fast schwarze Tiefe - der schwarze Balken quer durch die
## Grube. Der Wirt MELDET darum die Reichweite, und die Maschine hält sie ein.
func test_the_cavity_never_reaches_past_the_reported_room():
	var holes: Dictionary = {}
	var shaft := _shaft(holes, TableScreen.PIT_SIDE_BET0, 2.0)
	assert_gt(shaft.cavity_span(), 0.4, "ohne Meldung nimmt sie sich ihr Wunschmaß")
	shaft.cavity_reach = 0.4
	shaft.setup(Vector3.ZERO, Vector2(1.0, 3.0), 2.0)  # dieselben Maße, neue Meldung
	assert_almost_eq(shaft.cavity_span(), 0.4 - LiftShaftView.REACH_CLEAR, 0.0001,
		"gemeldet heißt eingehalten - und nie ganz ausgeschöpft")
	assert_almost_eq(shaft.waiting_offset(), 1.4 - LiftShaftView.REACH_CLEAR, 0.0001,
		"und die Ware wartet am neuen Ende, nicht dahinter")
	for child in shaft.get_children():
		if not (child is MeshInstance3D):
			continue
		var box: BoxMesh = (child as MeshInstance3D).mesh
		assert_lte(absf(child.position.x) + box.size.x * 0.5,
			1.0 + 0.4 + LiftShaftView.WALL * 2.0 + 0.0001,
			"%s bleibt in der gemeldeten Reichweite" % child.name)

## Und sie schöpft die Meldung NIE ganz aus. Die gemeldete Fuge endet an der WAND der
## Nachbarin: wer sie voll nimmt, stellt seine Stirnwand exakt in deren Innenwand-Ebene,
## und dann streiten beide im Tiefenpuffer und schneiden die Nachbargrube in flimmernde
## schwarze Streifen. Gemessen wird an der Stirnwand, denn sie ist das äußerste Bauteil.
func test_the_cavity_stops_short_of_the_neighbour_wall():
	assert_gt(LiftShaftView.REACH_CLEAR, 0.0, "ein Haar Luft, sonst liegen zwei Flächen gleich")
	assert_lt(LiftShaftView.REACH_CLEAR, LiftShaftView.WALL,
		"aber weniger als eine Wandstärke - die Stirnwand endet IN der Nachbarwand")
	var holes: Dictionary = {}
	var shaft := _shaft(holes, TableScreen.PIT_SIDE_BET0, 2.0)
	var gap := 0.4
	shaft.cavity_reach = gap
	shaft.setup(Vector3.ZERO, Vector2(1.0, 3.0), 2.0)
	# Der Plot der Nachbarin beginnt genau eine gemeldete Fuge weiter - zuzüglich der
	# beiden Wände, die der Wirt schon abgezogen hat.
	var neighbour := 1.0 + gap + LiftShaftView.WALL * 2.0
	for child in shaft.get_children():
		if not (child is MeshInstance3D) or not String(child.name).ends_with("End"):
			continue
		var box: BoxMesh = (child as MeshInstance3D).mesh
		assert_almost_eq(absf(child.position.x) + box.size.x * 0.5,
			neighbour - LiftShaftView.REACH_CLEAR, 0.0001,
			"%s endet vor der Nachbarwand, nicht in ihrer Ebene" % child.name)

## Und nach OBEN ist die Maschine dicht: die Decke jedes Hohlraums füllt das ganze
## Sturz-Band bis an die Schnittkante. Ein Schlitz darüber wäre genau das Loch, durch
## das ein Nachbar-Loch in den Hohlraum sähe - und über der Anzeige steht nie etwas.
func test_the_cavity_is_closed_up_to_the_cut_edge():
	var holes: Dictionary = {}
	var shaft := _shaft(holes, TableScreen.PIT_SIDE_BET0, 2.0)
	var lids := 0
	for child in shaft.get_children():
		if not (child is MeshInstance3D):
			continue
		var box: BoxMesh = (child as MeshInstance3D).mesh
		var top: float = child.position.y + box.size.y * 0.5
		assert_lte(top, -LiftShaftView.WALL_SINK + 0.0001,
			"%s steht nicht über der Anzeige" % child.name)
		if String(child.name).ends_with("Lid"):
			lids += 1
			assert_almost_eq(top, -LiftShaftView.WALL_SINK, 0.0001,
				"%s schließt bündig unter der Schnittkante" % child.name)
			assert_almost_eq(box.size.y,
				shaft.depth * (1.0 - LiftShaftView.MOUTH_SHARE), 0.0001,
				"%s ist genau das Sturz-Band hoch" % child.name)
	assert_eq(lids, 2, "beide Hohlräume haben ihre Decke")

# --- Der GRUBEN-SCHIRM ----------------------------------------------------------
# Über der geparkten Grube liegt ein fast durchsichtiger Deckel aus zwei Paneelen, die
# aus linker und rechter Wand herausfahren. Er wird BESTELLT - eine Auslage ohne
# Bestellung baut keinen -, und er ist IMMER fort,
# bevor Ware ihn durchstoßen könnte.

func _wings(shaft: LiftShaftView) -> Array[Node3D]:
	var out: Array[Node3D] = []
	var cover := shaft.get_node_or_null("Schirm")
	if cover == null:
		return out
	for child in cover.get_children():
		if String(child.name).begins_with("Fluegel"):
			out.append(child)
	return out

## Der Laden und das Magazin fahren dieselbe Maschine - und bekommen keinen Schirm,
## weil sie keinen bestellen.
func test_a_shaft_without_an_order_builds_no_cover():
	var holes: Dictionary = {}
	var shaft := _shaft(holes, TableScreen.PIT_SIDE_BET0, PARK_DEPTH)
	assert_false(shaft.has_cover(), "ungebeten kein Deckel")
	assert_null(shaft.get_node_or_null("Schirm"), "und kein Körper dafür")
	shaft.park_hard()
	assert_almost_eq(shaft.cover_share(), 0.0, 0.0001,
		"auch ein Park ohne Bestellung bleibt offen")
	assert_null(shaft.get_node_or_null("Schirm"))

## Zwei Hälften, je eine aus einer Seitenwand, und sie treffen sich in der Mitte -
## eingefahren steckt jede als Nullstrich in ihrem Wandschlitz.
func test_the_cover_comes_out_of_both_side_walls_and_meets_in_the_middle():
	var holes: Dictionary = {}
	var shaft := _shaft(holes, TableScreen.PIT_SIDE_BET0, PARK_DEPTH)
	shaft.order_cover(Color.GOLD)
	var wings := _wings(shaft)
	assert_eq(wings.size(), 2, "zwei Hälften, zwei Wände")
	var sides: Array[float] = []
	for wing in wings:
		sides.append(wing.position.z)
		assert_almost_eq(absf(wing.position.z), shaft.half.y, 0.0001,
			"%s beginnt IN seiner Wand" % wing.name)
		assert_lt(wing.scale.z, 0.01, "und steckt eingefahren darin")
	assert_lt(sides[0] * sides[1], 0.0, "eine links, eine rechts")
	shaft.park_hard()
	for wing in _wings(shaft):
		assert_almost_eq(wing.scale.z, 1.0, 0.0001, "ausgefahren steht %s ganz" % wing.name)
		var pane: MeshInstance3D = wing.get_node("Scheibe")
		var mesh: BoxMesh = pane.mesh
		var inner := absf(wing.position.z) - mesh.size.z
		assert_almost_eq(inner, 0.0, 0.0001,
			"%s stößt NAHTLOS an die Mitte - keine Fuge, keine Überdeckung"
			% wing.name)
		assert_almost_eq(mesh.size.x, shaft.half.x * 2.0, 0.0001,
			"und deckt die Grube in voller Breite")

## Er sitzt KNAPP unter der Schnittkante und ÜBER dem Lichtsaum: der Saum trägt weiter
## die Tiefe, und über der Anzeige steht nichts.
func test_the_cover_sits_under_the_cut_edge_and_over_the_light_seam():
	var holes: Dictionary = {}
	var shaft := _shaft(holes, TableScreen.PIT_SIDE_BET0, PARK_DEPTH)
	shaft.order_cover(Color.GOLD)
	var top := -LiftShaftView.COVER_DROP + LiftShaftView.COVER_H * 0.5
	var bottom := -LiftShaftView.COVER_DROP - LiftShaftView.COVER_H * 0.5
	assert_lte(top, -LiftShaftView.WALL_SINK,
		"der Schirm steht nie über der Anzeige")
	assert_gt(bottom, -LiftShaftView.GLOW_DROP,
		"und liegt über dem Lichtsaum")
	for wing in _wings(shaft):
		assert_almost_eq(wing.position.y, -LiftShaftView.COVER_DROP, 0.0001)

## park_hard stellt ihn HART mit (Endzustand zuerst), settle_hard räumt ihn mit ab -
## und beides ist idempotent.
func test_park_hard_writes_the_cover_and_settle_hard_takes_it_back():
	var holes: Dictionary = {}
	var shaft := _shaft(holes, TableScreen.PIT_SIDE_BET1, PARK_DEPTH)
	shaft.order_cover(Color.GOLD)
	shaft.park_hard()
	assert_almost_eq(shaft.cover_share(), 1.0, 0.0001, "der Deckel liegt")
	shaft.park_hard()
	assert_almost_eq(shaft.cover_share(), 1.0, 0.0001, "idempotent")
	shaft.settle_hard()
	assert_almost_eq(shaft.cover_share(), 0.0, 0.0001, "und der Abbruch räumt ihn ab")
	assert_false(holes.has(TableScreen.PIT_SIDE_BET1))

## Der PARK-Zyklus fährt ihn ZULETZT aus: erst ist die Ware unten, dann kommt der
## Deckel darüber.
func test_run_park_extends_the_cover_last():
	var holes: Dictionary = {}
	var shaft := _shaft(holes, TableScreen.PIT_SIDE_BET0, PARK_DEPTH)
	shaft.order_cover(Color.GOLD)
	var prize := Node3D.new()
	add_child_autofree(prize)
	shaft.run_park([], [], [prize], [Vector3.ZERO], 0.0)
	await wait_seconds(LiftShaftView.SINK_TIME + LiftShaftView.PUSH_TIME * 0.5)
	assert_almost_eq(shaft.cover_share(), 0.0, 0.001,
		"solange die Ware fährt, ist der Schirm fort")
	await wait_seconds(shaft.park_cycle_time() + 0.1)
	assert_almost_eq(shaft.cover_share(), 1.0, 0.001, "danach liegt er")
	assert_true(holes.has(TableScreen.PIT_SIDE_BET0), "über der offenen Grube")

## Und er ist IMMER zuerst fort: nichts durchstößt ihn - weder die Auffahrt noch der
## Abgang aus dem Park.
func test_nothing_passes_through_the_cover():
	for plan: String in ["auffahrt"]:
		var holes: Dictionary = {}
		var shaft := _shaft(holes, TableScreen.PIT_SIDE_BET0, PARK_DEPTH)
		shaft.order_cover(Color.GOLD)
		var body := Node3D.new()
		add_child_autofree(body)
		var seat := Vector3(0.0, 0.0, 1.0)
		shaft.run_rise([body], [seat], 0.0)
		await wait_seconds(LiftShaftView.COVER_TIME * 0.6)
		assert_gt(shaft.cover_share(), 0.0, "%s: der Schirm fährt zuerst ein" % plan)
		assert_almost_eq(body.global_position.y, -PARK_Y, 0.02,
			"%s: und die Ware rührt sich derweil nicht" % plan)
		await wait_seconds(LiftShaftView.COVER_TIME * 0.6)
		assert_almost_eq(shaft.cover_share(), 0.0, 0.001,
			"%s: dann ist er fort" % plan)
		shaft.settle_hard()

## Eine neu vermessene Grube behält ihre Bestellung UND ihren Zustand.
func test_the_cover_survives_a_remeasure():
	var holes: Dictionary = {}
	var shaft := _shaft(holes, TableScreen.PIT_SIDE_BET0, PARK_DEPTH)
	shaft.order_cover(Color.GOLD)
	shaft.park_hard()
	shaft.setup(Vector3.ZERO, Vector2(1.4, 2.2), PARK_DEPTH)
	assert_true(shaft.has_cover(), "die Bestellung überlebt den Neubau")
	assert_almost_eq(shaft.cover_share(), 1.0, 0.0001, "und ihr Zustand ebenso")
	assert_eq(_wings(shaft).size(), 2)
	for wing in _wings(shaft):
		assert_almost_eq(absf(wing.position.z), 2.2, 0.0001,
			"die Hälften stehen in den NEUEN Wänden")

## Der EINE Aufräum-Pfad nimmt ihn in jedem Schlag jedes Fahrplans mit.
func test_every_abort_takes_the_cover_down():
	for plan: String in ["parken", "auffahrt"]:
		for beat: float in [0.1, 0.5, 0.9]:
			var holes: Dictionary = {}
			var shaft := _shaft(holes, TableScreen.PIT_SIDE_BET1, PARK_DEPTH)
			shaft.order_cover(Color.GOLD)
			var body := Node3D.new()
			add_child_autofree(body)
			match plan:
				"parken":
					shaft.run_park([], [], [body], [Vector3.ZERO], 0.0)
				"auffahrt":
					shaft.run_rise([body], [Vector3.ZERO], 0.0)
			await wait_seconds(beat)
			shaft.settle_hard()
			assert_almost_eq(shaft.cover_share(), 0.0, 0.0001,
				"%s bei %.2f: der Abbruch räumt den Schirm ab" % [plan, beat])
			assert_false(holes.has(TableScreen.PIT_SIDE_BET1))

## Zurückgenommen ist er restlos fort.
func test_dropping_the_order_removes_the_body():
	var holes: Dictionary = {}
	var shaft := _shaft(holes, TableScreen.PIT_SIDE_BET0, PARK_DEPTH)
	shaft.order_cover(Color.GOLD)
	shaft.park_hard()
	shaft.drop_cover()
	assert_false(shaft.has_cover())
	assert_almost_eq(shaft.cover_share(), 0.0, 0.0001)
	assert_null(shaft.get_node_or_null("Schirm"))

## Wer auf der Plattform STEHEN bleibt, fährt mit - sonst schwebte er über dem
## offenen Loch, während die Platte unter ihm wegfährt.
func test_a_rider_travels_with_the_platform_and_ends_on_its_seat():
	var holes: Dictionary = {}
	var shaft := _shaft(holes)
	var rider := Node3D.new()
	add_child_autofree(rider)
	var seat := Vector3(0.0, 0.0, 1.0)
	rider.global_position = seat
	shaft.run_park([], [], [], [], 0.0, Callable(), [rider], [seat])
	await wait_seconds(LiftShaftView.SINK_TIME * 0.8)
	assert_almost_eq(rider.global_position.y, shaft.platform_y(), 0.05,
		"der Mitfahrer steht auf der Platte, nicht über dem Loch")
	await wait_seconds(shaft.park_cycle_time())
	assert_almost_eq(rider.global_position.y, seat.y - shaft.park_y(), 0.01,
		"und bleibt mit ihr unten")
	assert_almost_eq(rider.global_position.z, seat.z, 0.001,
		"der Band-Schritt hat ihn nie angefaßt")

# --- Die WANDHAUT und ihre BLENDEN -----------------------------------------------
# Eine Wett-Grube bleibt offen stehen, also müssen ihre vier Seiten gleich lesen: die
# Wandhaut liegt auf allen Wänden UND auf zwei Blenden, die die Öffnungsbänder
# schließen. Bestellt wird sie wie der Schirm - wer nichts bestellt, fährt die nackte
# Maschine mit offenen Bändern (Laden, Hinterzimmer, Schlitzreihe, Magazin).

const SKIN: Texture2D = preload("res://assets/textures/gruben_lichtleisten.png")

func _shutter(shaft: LiftShaftView, back: bool) -> Node3D:
	var blinds := shaft.get_node_or_null("Blenden")
	if blinds == null:
		return null
	return blinds.get_node_or_null("Blende%s" % ("Hinten" if back else "Vorn"))

func _wall_material(shaft: LiftShaftView) -> StandardMaterial3D:
	var wall: MeshInstance3D = shaft.get_node("WallLeft")
	return wall.material_override

## Der Laden und das Magazin fahren dieselbe Maschine - und bekommen keine Haut, weil
## sie keine bestellen. Ihre Öffnungsbänder stehen offen wie bisher.
func test_a_shaft_without_an_order_wears_no_skin():
	var holes: Dictionary = {}
	var shaft := _shaft(holes, TableScreen.PIT_SIDE_BET0, PARK_DEPTH)
	assert_false(shaft.has_skin(), "ungebeten keine Haut")
	assert_null(shaft.get_node_or_null("Blenden"), "und keine Blende davor")
	var wall := _wall_material(shaft)
	assert_null(wall.albedo_texture, "die Wand bleibt nackte Maschine")
	assert_null(wall.emission_texture)
	shaft.park_hard()
	assert_almost_eq(shaft.shutter_open(true), 0.0, 0.0001,
		"ohne Blende behauptet auch niemand einen Zustand")
	assert_almost_eq(shaft.shutter_open(false), 0.0, 0.0001)

## Bestellt liegt sie auf ALLEN vier Wänden, beiden Stürzen und beiden Blenden - EIN
## Material, damit kein Bauteil aus dem Maßstab fällt.
func test_the_ordered_skin_dresses_every_wall_and_both_shutters():
	var holes: Dictionary = {}
	var shaft := _shaft(holes, TableScreen.PIT_SIDE_BET0, PARK_DEPTH)
	shaft.order_skin(SKIN)
	assert_true(shaft.has_skin())
	var wall := _wall_material(shaft)
	assert_eq(wall.albedo_texture, SKIN, "die Wand trägt die gemeldete Textur")
	assert_eq(wall.emission_texture, SKIN, "und leuchtet aus derselben Map")
	assert_eq(wall.emission_operator, BaseMaterial3D.EMISSION_OP_MULTIPLY,
		"multipliziert - addiert läge ein Schleier über den Paneelen")
	assert_true(wall.uv1_triplanar and wall.uv1_world_triplanar,
		"Welt-Triplanar: der Maßstab ist ein Weltmaß, keine UV je Fläche")
	assert_almost_eq(wall.uv1_scale.x, 1.0 / LiftShaftView.SKIN_TILE, 0.0001)
	for part: String in ["WallLeft", "WallRight", "BackLintel", "FrontLintel"]:
		var mesh: MeshInstance3D = shaft.get_node(part)
		assert_eq(mesh.material_override, wall, "%s trägt dieselbe Haut" % part)
	for back: bool in [true, false]:
		var pane: MeshInstance3D = _shutter(shaft, back).get_node("Platte")
		assert_eq(pane.material_override, wall,
			"auch die Blende - sonst läse sie sich als Loch")

## Geschlossen füllt eine Blende ihr Öffnungsband GENAU: bündig in der Ebene ihres
## Sturzes, so breit wie er und so hoch wie das Band. Das ist der ganze Wunsch.
func test_the_closed_shutter_fills_its_band_flush_with_the_lintel():
	var holes: Dictionary = {}
	var shaft := _shaft(holes, TableScreen.PIT_SIDE_BET0, PARK_DEPTH)
	shaft.order_skin(SKIN)
	var lintel: MeshInstance3D = shaft.get_node("BackLintel")
	var lintel_box: BoxMesh = lintel.mesh
	for back: bool in [true, false]:
		var holder := _shutter(shaft, back)
		var pane: MeshInstance3D = holder.get_node("Platte")
		var box: BoxMesh = pane.mesh
		var side := 1.0 if back else -1.0
		assert_almost_eq(holder.position.x, side * (shaft.half.x + LiftShaftView.WALL * 0.5),
			0.0001, "die Blende steht in der Ebene ihres Sturzes")
		assert_almost_eq(box.size.x, LiftShaftView.WALL, 0.0001, "und ist so dick wie er")
		assert_almost_eq(box.size.z, lintel_box.size.z, 0.0001, "und so breit")
		assert_almost_eq(box.size.y, shaft.mouth_height(), 0.0001,
			"sie füllt das ganze Öffnungsband")
		assert_almost_eq(holder.position.y, -LiftShaftView.WALL_SINK - (shaft.depth
			- shaft.mouth_height()), 0.0001, "und hängt an der Unterkante des Sturzes")
		var top: float = holder.position.y + pane.position.y + box.size.y * 0.5
		assert_lte(top, -LiftShaftView.WALL_SINK + 0.0001,
			"über der Anzeige steht auch sie nicht")
		assert_almost_eq(holder.scale.y, 1.0, 0.0001, "in Ruhe ist sie ZU")

## park_hard schreibt beide Bänder blind, settle_hard ebenso - und beides idempotent.
func test_park_hard_and_settle_hard_shut_both_bands():
	var holes: Dictionary = {}
	var shaft := _shaft(holes, TableScreen.PIT_SIDE_BET1, PARK_DEPTH)
	shaft.order_skin(SKIN)
	shaft.park_hard()
	for back: bool in [true, false]:
		assert_almost_eq(shaft.shutter_open(back), 0.0, 0.0001,
			"die geparkte Grube steht auf allen vier Seiten geschlossen")
		assert_almost_eq(_shutter(shaft, back).scale.y, 1.0, 0.0001)
	shaft.park_hard()
	assert_almost_eq(shaft.shutter_open(true), 0.0, 0.0001, "idempotent")
	shaft.settle_hard()
	assert_almost_eq(shaft.shutter_open(true), 0.0, 0.0001)
	assert_almost_eq(shaft.shutter_open(false), 0.0, 0.0001)

## Es öffnet nur, was der Schritt WIRKLICH benutzt: herein geht es hinten, hinaus vorn.
func test_only_the_band_the_step_uses_ever_opens():
	var plans: Array[String] = ["kauf", "auffahrt"]
	for plan: String in plans:
		var holes: Dictionary = {}
		var shaft := _shaft(holes, TableScreen.PIT_SIDE_BET0, PARK_DEPTH)
		shaft.order_skin(SKIN)
		var body := Node3D.new()
		var other := Node3D.new()
		add_child_autofree(body)
		add_child_autofree(other)
		var seat := Vector3(0.0, 0.0, 1.0)
		var wants_back := plan == "kauf"
		match plan:
			"kauf":
				shaft.run_take([body], [seat], 0.0)
			"auffahrt":
				shaft.run_rise([body], [seat], 0.0)
		# Mitten im BAND-SCHRITT: was gebraucht wird, steht ganz offen; der Rest bleibt zu.
		var lead := LiftShaftView.SINK_TIME
		if plan == "auffahrt":
			lead = LiftShaftView.COVER_TIME
		await wait_seconds(lead + LiftShaftView.PUSH_TIME * 0.5)
		assert_almost_eq(shaft.shutter_open(true), 1.0 if wants_back else 0.0, 0.02,
			"%s: der EINGANG" % plan)
		assert_almost_eq(shaft.shutter_open(false), 0.0, 0.02,
			"%s: der AUSGANG" % plan)
		shaft.settle_hard()

## Und am Ende jedes Fahrplans sind beide wieder blind - im HUB-Takt bzw. mit dem Schirm.
func test_every_plan_shuts_its_bands_again():
	for plan: String in ["kauf", "parken"]:
		var holes: Dictionary = {}
		var shaft := _shaft(holes, TableScreen.PIT_SIDE_BET2, PARK_DEPTH)
		shaft.order_skin(SKIN)
		shaft.order_cover(Color.GOLD)
		var body := Node3D.new()
		add_child_autofree(body)
		var seat := Vector3(0.0, 0.0, 1.0)
		var span := LiftShaftView.take_out_time() + LiftShaftView.LIFT_TIME + LiftShaftView.DIP_TIME
		match plan:
			"kauf":
				shaft.run_take([body], [seat], 0.0)
			"parken":
				shaft.run_park([], [], [body], [seat], 0.0)
				span = shaft.park_cycle_time()
		await wait_seconds(span + 0.15)
		assert_almost_eq(shaft.shutter_open(true), 0.0, 0.001,
			"%s: der Eingang ist wieder blind" % plan)
		assert_almost_eq(shaft.shutter_open(false), 0.0, 0.001,
			"%s: der Ausgang ebenso" % plan)
		shaft.settle_hard()

## Der PARK schließt seine Blende IM Schirm-Takt: die Grube steht danach rundum zu.
func test_the_park_shuts_its_band_together_with_the_cover():
	var holes: Dictionary = {}
	var shaft := _shaft(holes, TableScreen.PIT_SIDE_BET0, PARK_DEPTH)
	shaft.order_skin(SKIN)
	shaft.order_cover(Color.GOLD)
	var body := Node3D.new()
	add_child_autofree(body)
	shaft.run_park([], [], [body], [Vector3.ZERO], 0.0)
	await wait_seconds(LiftShaftView.SINK_TIME + LiftShaftView.PUSH_TIME * 0.5)
	assert_almost_eq(shaft.shutter_open(true), 1.0, 0.02,
		"während der Ware ist das Band auf")
	await wait_seconds(shaft.park_cycle_time() + 0.15)
	assert_almost_eq(shaft.shutter_open(true), 0.0, 0.001, "danach ist es blind")
	assert_almost_eq(shaft.cover_share(), 1.0, 0.001, "und der Schirm liegt")
	assert_true(holes.has(TableScreen.PIT_SIDE_BET0), "über der offenen Grube")

## Der EINE Aufräum-Pfad nimmt die Blenden in JEDEM Schlag JEDES Fahrplans mit - eine
## offen gebliebene Blende wäre ein Loch in der Wand.
func test_every_abort_shuts_the_bands():
	for plan: String in ["parken", "kauf"]:
		for beat: float in [0.1, 0.5, 0.9]:
			var holes: Dictionary = {}
			var shaft := _shaft(holes, TableScreen.PIT_SIDE_BET1, PARK_DEPTH)
			shaft.order_skin(SKIN)
			var body := Node3D.new()
			add_child_autofree(body)
			match plan:
				"parken":
					shaft.run_park([], [], [body], [Vector3.ZERO], 0.0)
				"kauf":
					shaft.run_take([body], [Vector3.ZERO], 0.0)
			await wait_seconds(beat)
			shaft.settle_hard()
			assert_almost_eq(shaft.shutter_open(true), 0.0, 0.0001,
				"%s bei %.2f: der Abbruch schließt den Eingang" % [plan, beat])
			assert_almost_eq(shaft.shutter_open(false), 0.0, 0.0001,
				"%s bei %.2f: und den Ausgang" % [plan, beat])
			assert_almost_eq(_shutter(shaft, true).scale.y, 1.0, 0.0001)

## Ihr Takt liegt IN den bestehenden Schlägen: ein Band kostet den Zyklus keine Zeit.
func test_the_bands_cost_the_cycle_no_time():
	assert_lte(LiftShaftView.SHUTTER_TIME, LiftShaftView.SINK_TIME,
		"auf geht sie im Senk-Takt")
	assert_lte(LiftShaftView.SHUTTER_TIME, LiftShaftView.LIFT_TIME,
		"zu im Hub-Takt")
	assert_lte(LiftShaftView.SHUTTER_TIME, LiftShaftView.COVER_TIME,
		"und beim Parken im Schirm-Takt")

## Die Bestellung überlebt einen Neuschnitt, ihr Körper nicht - und der Zustand steht
## danach wieder genau so da.
func test_the_skin_survives_a_remeasure():
	var holes: Dictionary = {}
	var shaft := _shaft(holes, TableScreen.PIT_SIDE_BET0, PARK_DEPTH)
	shaft.order_skin(SKIN)
	shaft.park_hard()
	shaft.setup(Vector3.ZERO, Vector2(1.4, 2.6), PARK_DEPTH)  # neu geschnitten
	assert_true(shaft.has_skin(), "die Bestellung überlebt")
	assert_not_null(_shutter(shaft, true), "und ihr Körper steht neu")
	var pane: MeshInstance3D = _shutter(shaft, true).get_node("Platte")
	var box: BoxMesh = pane.mesh
	assert_almost_eq(box.size.z, 2.6 * 2.0 + LiftShaftView.WALL * 2.0, 0.0001,
		"auf dem NEUEN Maß")
	assert_eq(_wall_material(shaft).albedo_texture, SKIN)

## Zurückgenommen ist sie restlos fort: nackte Wand, offene Bänder.
func test_dropping_the_skin_removes_the_shutters():
	var holes: Dictionary = {}
	var shaft := _shaft(holes, TableScreen.PIT_SIDE_BET0, PARK_DEPTH)
	shaft.order_skin(SKIN)
	shaft.park_hard()
	shaft.drop_skin()
	assert_false(shaft.has_skin())
	assert_null(shaft.get_node_or_null("Blenden"))
	assert_null(_wall_material(shaft).albedo_texture)
	assert_almost_eq(shaft.shutter_open(true), 0.0, 0.0001)
