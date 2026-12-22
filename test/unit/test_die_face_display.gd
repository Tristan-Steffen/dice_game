extends GutTest
## Tier-1-Tests der Würfel-Anzeige (DieFaceDisplay) auf einem echten
## DieBuilder-Würfel: Seitenwerte, Material-Tints von Seiten und Kanten-Rahmen,
## Eigenleuchten (Material-Flächen überhell) und das Umgebungslicht des Würfels
## (Farbe/Stärke folgen den Materialien).

## Bloom-Schwelle der Szene (WorldEnvironment.glow_hdr_threshold in
## scene_root.tscn) - darüber blüht eine Farbe auf, darunter bleibt sie Linie.
const BLOOM_THRESHOLD := 0.95

func _peak(color: Color) -> float:
	return maxf(color.r, maxf(color.g, color.b))

func _display() -> DieFaceDisplay:
	var die: Node3D = autofree(DieBuilder.build())
	return die.get_node("RigidBody3D/Faces")

func _axis_for(face_index: int) -> String:
	for axis in DiceController.AXIS_FACE_INDEX:
		if DiceController.AXIS_FACE_INDEX[axis] == face_index:
			return axis
	return ""

func _face_material(display: DieFaceDisplay, face_index: int) -> StandardMaterial3D:
	return display.quads[_axis_for(face_index)].get_surface_override_material(0)

# --- Seitenwerte & Grundfarben ------------------------------------------------

func test_apply_definition_sets_face_values():
	var display := _display()
	display.apply_definition(DieDefinition.fixed(9, "Neun"))
	for axis in display.labels:
		assert_eq(display.labels[axis].text, "9")

func test_plain_die_uses_neutral_edge_neon():
	var display := _display()
	display.apply_definition(DieDefinition.standard())
	assert_eq(display.edge_base, DieFaceDisplay.EDGE_COLOR)
	# Körper überall dunkles Glas; das Neon liegt in der Emission der Kanten.
	assert_eq(display.edge_material_res.albedo_color, DieFaceDisplay.BODY_COLOR * Color.WHITE)
	assert_eq(display.edge_material_res.emission,
		DieFaceDisplay.intense(DieFaceDisplay.EDGE_NEON) * DieFaceDisplay.EDGE_GLOW * Color.WHITE)

func test_the_essence_tints_the_frame():
	var def := DieDefinition.standard()
	def.essence_id = Essence.NEON
	var display := _display()
	display.apply_definition(def)
	assert_eq(display.edge_base, Essence.glow_for(Essence.NEON), "die Kanten glühen in Essenzfarbe")

func test_set_edge_tint_highlights_and_set_tint_restores():
	# Rahmen-Auswahl in der Gravur-Station: set_edge_tint übersteuert ihn,
	# set_tint stellt danach den normalen Rahmen wieder her.
	var def := DieDefinition.standard()
	def.essence_id = Essence.NEON
	var display := _display()
	display.apply_definition(def)
	display.set_edge_tint(Color(0.66, 0.22, 1.0))
	assert_eq(display.edge_material_res.albedo_color, Color(0.66, 0.22, 1.0))
	# Unschattiert, damit der Rahmen die FLACHE Auswahl-Farbe zeigt (wie die 2D-Chips
	# und die Ziffern) - nicht beleuchtet+leuchtend nach Pink klemmend.
	assert_eq(display.edge_material_res.shading_mode, BaseMaterial3D.SHADING_MODE_UNSHADED,
		"der hervorgehobene Rahmen wird unschattiert gezeigt")
	display.set_tint(Color.WHITE)
	# Die Kanten tragen kein Material mehr - der Körper bleibt dunkles Glas, das
	# Licht liegt allein in der Emission der Essenz.
	assert_eq(display.edge_material_res.albedo_color, DieFaceDisplay.BODY_COLOR * Color.WHITE,
		"der Glaskörper des Rahmens kehrt zurück")
	assert_almost_eq(display.edge_material_res.emission.r,
		DieFaceDisplay.intense(Essence.glow_for(Essence.NEON)).r * DieFaceDisplay.MATERIAL_EDGE_GLOW_FLOOR, 0.001,
		"das Essenzglühen kehrt zurück")
	assert_eq(display.edge_material_res.shading_mode, BaseMaterial3D.SHADING_MODE_PER_PIXEL,
		"set_tint nimmt die unschattierte Auswahl wieder zurück")

func test_set_face_number_tint_colors_only_that_digit_and_leaves_the_body():
	# Seiten-Auswahl in der Gravur-Station: nur die ZIFFER der gewählten Seite
	# leuchtet (set_face_number_tint), der Würfelkörper bleibt neutral.
	var display := _display()
	display.apply_definition(DieDefinition.standard())
	display.set_face_number_tint(2, Color(0.66, 0.22, 1.0))
	assert_eq(display.labels[_axis_for(2)].modulate, Color(0.66, 0.22, 1.0),
		"die gewählte Ziffer leuchtet in der Auswahlfarbe")
	assert_eq(display.labels[_axis_for(3)].modulate, DieFaceDisplay.NUMBER_COLOR,
		"andere Ziffern behalten ihr Neutral-Neon")
	assert_eq(_face_material(display, 2).albedo_color, DieFaceDisplay.BODY_COLOR,
		"der Körper der gewählten Seite bleibt neutral")

func test_reset_number_tints_restores_all_digits():
	var display := _display()
	display.apply_definition(DieDefinition.standard())
	display.set_face_number_tint(2, Color(0.66, 0.22, 1.0))
	display.reset_number_tints()
	assert_eq(display.labels[_axis_for(2)].modulate, DieFaceDisplay.NUMBER_COLOR)

# --- Material-Einlage (Terrassen je Stufe) ------------------------------------------

func _inlay(display: DieFaceDisplay, face_index: int) -> ShaderMaterial:
	return display.quads[_axis_for(face_index)].get_surface_override_material(0) as ShaderMaterial

func _leveled(face_index: int, material_id: String, level: int) -> DieDefinition:
	var def := DieDefinition.standard()
	def.set_face_material(face_index, material_id, level)
	return def

func test_a_material_face_hangs_the_inlay_and_a_bare_one_stays_glass():
	var display := _display()
	display.apply_definition(_leveled(0, DieMaterial.AMBER, 1))
	assert_not_null(_inlay(display, 0), "die Material-Seite trägt die Einlage")
	assert_eq(_inlay(display, 0).shader, DieFaceDisplay.INLAY_SHADER)
	assert_true(_face_material(display, 1) is StandardMaterial3D, "die blanke Seite bleibt schwarzes Glas")
	assert_eq(_face_material(display, 1).albedo_color, DieFaceDisplay.BODY_COLOR)
	display.apply_definition(DieDefinition.standard())
	assert_true(_face_material(display, 0) is StandardMaterial3D, "und wieder zurück")

func test_the_inlay_reads_its_look_from_die_material():
	var display := _display()
	for material in DieMaterial.all():
		for level in range(1, DieMaterial.MAX_LEVEL + 1):
			display.apply_definition(_leveled(0, material.id, level))
			var inlay := _inlay(display, 0)
			assert_eq(int(inlay.get_shader_parameter("look")), DieMaterial.LOOKS.find(material.id))
			assert_eq(int(inlay.get_shader_parameter("level")), level)
			var top := material.surface_at(3)
			assert_eq(inlay.get_shader_parameter("surface3"), Vector3(top.r, top.g, top.b))
			assert_eq(inlay.get_shader_parameter("glows"), material.glows)

func test_every_material_has_a_look_in_the_shader():
	for material in DieMaterial.all():
		assert_gte(material.look(), 0, "%s fehlt in LOOKS" % material.id)
	assert_eq(DieMaterial.LOOKS.size(), DieMaterial.all().size())

func test_body_tint_reaches_the_inlay():
	var display := _display()
	display.apply_definition(_leveled(0, DieMaterial.RUBY, 2))
	display.set_tint(Color(0.5, 0.5, 0.5))
	assert_eq(_inlay(display, 0).get_shader_parameter("tint"), Vector3(0.5, 0.5, 0.5))

func test_only_level_three_moves():
	var display := _display()
	for level in range(1, DieMaterial.MAX_LEVEL + 1):
		display.apply_definition(_leveled(0, DieMaterial.GOLD, level))
		assert_eq(DieFaceDisplay.inlay_moves(_inlay(display, 0)), level == DieMaterial.MAX_LEVEL,
			"Stufe %d" % level)
	# Im Shader rechnet allein die Stufe 3 mit der Zeit: ihr Kreis, dessen Saum und Schein.
	var code := DieFaceDisplay.INLAY_SHADER.code
	assert_eq(code.count("TIME"), 1, "die Zeit liest nur eine Stelle")
	assert_eq(code.count("moving(uv"), 1, "das bewegte Programm hat einen Aufruf")
	assert_true(code.contains("if (tier == 3) {\n\t\tcol = moving(uv"), "und der hängt an Stufe 3")
	assert_true(code.contains("if (level >= 3) {\n\t\tlight = medal_light("), "Saum und Schein ebenso")

func test_every_inlay_is_opaque():
	assert_false(DieFaceDisplay.INLAY_SHADER.code.contains("ALPHA"), "auch Glas deckt")

func test_the_terrace_measures_come_from_one_place():
	var display := _display()
	display.apply_definition(_leveled(0, DieMaterial.QUARTZ, 3))
	var halves := DieFaceDisplay.terrace_halves()
	var inlay_rect := DieMaterial.inlay_rect(Rect2(0.0, 0.0, 1.0, 1.0))
	assert_almost_eq(halves.x, 0.5 - DieMaterial.INLAY_GAP, 0.0001)
	assert_almost_eq(halves.y, inlay_rect.size.x * DieMaterial.TERRACE_EDGES[1] * 0.5, 0.0001)
	assert_almost_eq(halves.z, inlay_rect.size.x * DieMaterial.TERRACE_EDGES[2] * 0.5, 0.0001)
	var inlay := _inlay(display, 0)
	assert_almost_eq(float(inlay.get_shader_parameter("inlay_half")), halves.x, 0.0001)
	assert_eq(inlay.get_shader_parameter("terrace_half"), Vector2(halves.y, halves.z))

func test_the_terraces_have_the_decided_size():
	var inlay := Rect2(0.0, 0.0, 1.0, 1.0)
	var top := DieMaterial.terrace_rect(inlay, 3)
	var mid := DieMaterial.terrace_rect(inlay, 2)
	assert_almost_eq(top.size.x, 0.75, 0.001, "der Kreis trägt drei Stellen")
	assert_almost_eq(mid.size.x, 0.96, 0.001, "das Achteck reicht fast bis an den Rand")
	var shapes := [4, 8, 32]
	for tier in range(1, DieMaterial.MAX_LEVEL + 1):
		var outline := DieMaterial.terrace_outline(inlay, tier)
		assert_eq(outline.size(), shapes[tier - 1], "jede Stufe hat ihre eigene Form")
		var box := Rect2(outline[0], Vector2.ZERO)
		for point in outline:
			box = box.expand(point)
		assert_almost_eq(box.size.x, DieMaterial.terrace_rect(inlay, tier).size.x, 0.01, "so breit wie ihr Rahmen")
	for material in DieMaterial.all():
		var plate := material.tint_at(2)
		assert_lt(DieMaterial.tier_color(plate, 2, 3, material.under).v, plate.v, "unter dem Kreis liegt das Achteck dunkel")
		assert_eq(DieMaterial.tier_color(plate, 2, 2, material.under), plate)
	assert_eq(top.get_center(), inlay.get_center(), "mittig")
	assert_eq(DieMaterial.terrace_rect(inlay, 1), inlay, "Stufe 1 ist die ganze Einlage")

func test_the_level_reaches_the_pool_through_face_base():
	var display := _display()
	display.apply_definition(_leveled(0, DieMaterial.RUBY, DieMaterial.MAX_LEVEL))
	assert_eq(display.face_base[_axis_for(0)], DieMaterial.tint_for(DieMaterial.RUBY, DieMaterial.MAX_LEVEL))

func test_glass_edges_stay_opaque():
	# Der Füllkörper hinter dem Rahmen IST die Würfelmasse - Alpha würde ihn aushöhlen.
	var def := DieDefinition.standard()
	def.essence_id = Essence.XENON
	var display := _display()
	display.apply_definition(def)
	assert_eq(display.edge_material_res.transparency, BaseMaterial3D.TRANSPARENCY_DISABLED)

# --- Distanz-Signale (Ziffernfarbe, Leucht-Rahmen, Kanten-Floor, Eck-Kappen) ------

func test_material_face_digit_stays_neutral_white():
	# Ziffern bleiben unabhängig vom Material neutral-weiß - Materialfarben
	# machten die Zahl schwer lesbar. Identität tragen Fläche/Rahmen/Kanten.
	var def := DieDefinition.standard()
	def.materials[0] = DieMaterial.RUBY
	var display := _display()
	display.apply_definition(def)
	assert_eq(display.labels[_axis_for(0)].modulate, DieFaceDisplay.NUMBER_COLOR,
		"Material-Ziffer bleibt weiß")
	assert_eq(display.labels[_axis_for(1)].modulate, DieFaceDisplay.NUMBER_COLOR,
		"neutrale Ziffern ebenso")

func test_reset_number_tints_restores_neutral_white():
	var def := DieDefinition.standard()
	def.materials[0] = DieMaterial.RUBY
	var display := _display()
	display.apply_definition(def)
	display.set_face_number_tint(0, Color(0.66, 0.22, 1.0))
	display.reset_number_tints()
	assert_eq(display.labels[_axis_for(0)].modulate, DieFaceDisplay.NUMBER_COLOR,
		"nach der Auswahl kehrt das Neutral-Weiß zurück")

func test_material_edges_glow_at_least_the_distance_floor():
	var def := DieDefinition.standard()
	def.essence_id = Essence.NEON
	var display := _display()
	display.apply_definition(def)
	var gold := DieMaterial.gold()
	assert_almost_eq(display.edge_material_res.emission.r,
		DieFaceDisplay.intense(gold.tint).r * DieFaceDisplay.MATERIAL_EDGE_GLOW_FLOOR, 0.001,
		"Gold-Kanten glühen mindestens auf Floor-Stärke (dünne Linien brauchen Emission)")

func test_essence_less_edges_keep_the_neutral_neon():
	# Ohne Essenz glüht der Würfel nicht in einer Essenzfarbe, sondern im
	# neutralen Kanten-Neon.
	var display := _display()
	display.apply_definition(DieDefinition.standard())
	assert_eq(display.edge_base, DieFaceDisplay.EDGE_COLOR, "kein Essenzglühen")

func test_corner_caps_only_with_an_essence():
	var display := _display()
	display.apply_definition(DieDefinition.standard())
	assert_false(display.corner_caps.visible, "ohne Essenz keine Kappen")
	var def := DieDefinition.standard()
	def.essence_id = Essence.NEON
	display.apply_definition(def)
	assert_true(display.corner_caps.visible, "Kanten-Material beschlägt die Ecken")

# --- Boden-Lache ---------------------------------------------------------------

func test_every_die_pools_by_default():
	# Jeder Würfel wirft seinen Schein auf den Tisch - Grube, Tray, Werkstatt.
	var display := _display()
	display.apply_definition(DieDefinition.standard())
	assert_true(display.glow_pool.visible, "die Lache läuft von Haus aus mit")

func test_plain_die_pools_in_the_bare_edge_tone():
	var display := _display()
	display.apply_definition(DieDefinition.standard())
	assert_true(display.glow_pool.visible)
	var pool: Color = display._pool_color
	assert_almost_eq(pool.a,
		DieFaceDisplay.POOL_ALPHA_PER_STRENGTH * DieFaceDisplay.POOL_BASE_STRENGTH, 0.001)
	var expected := DieFaceDisplay.intense(DieFaceDisplay.POOL_BASE_COLOR)
	assert_almost_eq(pool.g, expected.g, 0.001,
		"die kahle Lache trägt genau den Ton, den die Kanten zeigen")

func test_material_die_pools_stronger_in_material_color():
	var def := DieDefinition.standard()
	def.essence_id = Essence.NEON
	var display := _display()
	display.apply_definition(def)
	assert_almost_eq(display._pool_color.a,
		DieFaceDisplay.POOL_ALPHA_PER_STRENGTH * DieFaceDisplay.POOL_EDGE_STRENGTH, 0.001)
	var gold_tint := DieFaceDisplay.intense(DieMaterial.tint_for(DieMaterial.GOLD))
	assert_almost_eq(display._pool_color.r, gold_tint.r, 0.001)
	assert_almost_eq(display._pool_color.b, gold_tint.b, 0.001)

func test_the_essence_alone_decides_the_pool_color():
	# Die Essenz IST die Quelle: sie wirft den Schein allein, die Seitenfarbe
	# mischt sich nicht ein.
	var def := DieDefinition.standard()
	def.essence_id = Essence.NEON
	def.materials[0] = DieMaterial.RUBY
	var display := _display()
	display.apply_definition(def)
	var expected := DieFaceDisplay.intense(Essence.glow_for(Essence.NEON))
	assert_almost_eq(display._pool_color.r, expected.r, 0.001)
	assert_almost_eq(display._pool_color.g, expected.g, 0.001)
	assert_almost_eq(display._pool_color.b, expected.b, 0.001)

func test_faces_alone_still_tint_the_pool():
	var def := DieDefinition.standard()
	def.materials[0] = DieMaterial.RUBY
	var display := _display()
	display.apply_definition(def)
	assert_almost_eq(display._pool_color.a,
		DieFaceDisplay.POOL_ALPHA_PER_STRENGTH * DieFaceDisplay.POOL_MATERIAL_STRENGTH, 0.001,
		"ohne Kanten-Material bleibt es beim schwächeren Seiten-Schein")
	var expected := DieFaceDisplay.intense(DieMaterial.tint_for(DieMaterial.RUBY))
	assert_almost_eq(display._pool_color.b, expected.b, 0.001)

func test_body_tint_colors_the_pool():
	var def := DieDefinition.standard()
	def.essence_id = Essence.NEON
	var display := _display()
	display.apply_definition(def)
	display.set_tint(Color(0.5, 0.5, 0.5))
	var expected := DieFaceDisplay.intense(DieMaterial.tint_for(DieMaterial.GOLD)) * Color(0.5, 0.5, 0.5)
	assert_almost_eq(display._pool_color.r, expected.r, 0.001)

func test_pool_can_be_switched_off_where_no_table_lies_below():
	var display := _display()
	display.apply_definition(DieDefinition.standard())
	display.set_pool_enabled(false)
	assert_false(display.glow_pool.visible)

func test_a_die_looks_the_same_wherever_it_lies():
	# Kernregel: das Aussehen eines Würfels hängt NICHT daran, ob er in der Grube
	# liegt. Es gibt kein Würfellicht mehr - Grube, Tray und Werkstatt zeigen
	# dieselbe Emission. Nur die Lache am Boden ist der Grube vorbehalten.
	var def := DieDefinition.standard()
	def.essence_id = Essence.NEON
	var in_pit := _display()
	in_pit.apply_definition(def)
	var on_tray := _display()
	on_tray.apply_definition(def)
	assert_eq(in_pit.edge_material_res.emission, on_tray.edge_material_res.emission,
		"gleiche Kanten-Emission in Grube und Tray")
	assert_eq(_face_material(in_pit, 0).emission, _face_material(on_tray, 0).emission,
		"gleiche Flächen-Emission")
	assert_eq(in_pit.edge_material_res.albedo_color, on_tray.edge_material_res.albedo_color,
		"gleiche Albedo")

func test_edges_outshine_the_faces_by_far() -> void:
	# Kernregel der Würfel-Beleuchtung: das Licht kommt aus den Kanten, die
	# breiten Flächen glimmen nur - sonst verschwimmt die Kanten-Identität.
	var display := _display()
	display.apply_definition(DieDefinition.standard())
	# Hellster Kanal, nicht Rot - Kanten und Flächen sind nicht rein rot.
	var e: Color = display.edge_material_res.emission
	var f: Color = _face_material(display, 0).emission
	assert_gt(_peak(e), _peak(f) * 8.0, "Kanten sind die Lichtquelle, nicht die Flächen")

func test_bare_dice_stay_below_the_bloom_threshold() -> void:
	# Der blanke Würfel soll NICHT strahlen: seine weißen Kanten bleiben unter
	# der Bloom-Schwelle der Szene (glow_hdr_threshold 0.95), erst ein Material
	# hebt ihn darüber. Sonst leuchtet der Grundwürfel wie einer mit Material-Kante.
	var display := _display()
	display.apply_definition(DieDefinition.standard())
	assert_lt(_peak(display.edge_material_res.emission), BLOOM_THRESHOLD,
		"kahle Kanten glühen nicht über")
	var def := DieDefinition.standard()
	def.essence_id = Essence.NEON
	display.apply_definition(def)
	assert_gt(_peak(display.edge_material_res.emission), BLOOM_THRESHOLD,
		"eine Material-Kante glüht sehr wohl")

func test_intense_saturates_without_leaving_the_hue():
	var tint := DieMaterial.tint_for(DieMaterial.RUBY)
	var hot := DieFaceDisplay.intense(tint)
	assert_gt(hot.s, tint.s, "kräftiger gesättigt als der UI-Tint")
	assert_almost_eq(hot.h, tint.h, 0.001, "der Farbton bleibt derselbe")
	assert_eq(DieMaterial.tint_for(DieMaterial.RUBY), tint, "die UI-Quelle bleibt unberührt")

func test_material_edges_outshine_bare_ones() -> void:
	# Rangfolge: eine Material-Kante muss die kahle überstrahlen, sonst wirkt
	# der blanke Würfel aufgeladener als der mit Material.
	assert_gt(DieFaceDisplay.MATERIAL_EDGE_GLOW_FLOOR, DieFaceDisplay.EDGE_GLOW,
		"Material-Kanten brennen heller als kahle")

func test_bare_light_matches_the_bare_edges() -> void:
	# Das Licht muss dieselbe Quelle haben, die man sieht: kahle Kanten leuchten
	# mintgrün, also ist auch ihr Schein mintgrün und kein warmes Weiß.
	assert_eq(DieFaceDisplay.POOL_BASE_COLOR, DieFaceDisplay.EDGE_NEON)

func test_pool_reaches_far_and_stays_calm() -> void:
	# Der Charakter des Würfelscheins: weit und ruhig. Er kommt aus der Lache,
	# nicht aus einem Strahler - ein weiter OmniLight-Verlauf bandet in
	# gl_compatibility in sichtbare Ringe.
	assert_gt(DieFaceDisplay.POOL_SPAN * 0.5, DicePit.PIT_HALF_X,
		"der Schein trägt über die halbe Grubenbreite hinaus")
	assert_lt(DieFaceDisplay.POOL_ALPHA_PER_STRENGTH * DieFaceDisplay.POOL_EDGE_STRENGTH, 0.35,
		"dabei bleibt er gedämpft - sechs Würfel dürfen sich addieren, ohne auszuwaschen")

func test_the_essence_alone_decides_the_radiated_color():
	# Seit dem Wegfall der Fresnel-Hülle trägt der KANTENRAHMEN die Abstrahlung.
	# Ein Seiten-Material darf ihre Farbe nicht mitbestimmen - die Essenz allein.
	var def := DieDefinition.standard()
	def.essence_id = Essence.NEON
	def.materials[0] = DieMaterial.RUBY
	var display := _display()
	display.apply_definition(def)
	var soul := DieFaceDisplay.intense(Essence.glow_for(Essence.NEON)) \
		* DieFaceDisplay.MATERIAL_EDGE_GLOW_FLOOR
	var emission := display.edge_material_res.emission
	assert_almost_eq(emission.r, soul.r, 0.001, "die Kante gibt die Abstrahlfarbe allein vor")
	assert_almost_eq(emission.b, soul.b, 0.001)

func test_an_essence_radiates_more_than_a_bare_die():
	# Rangfolge kahl < Essenz: das Gas glüht dauernd, und zwar heller.
	var plain := _display()
	plain.apply_definition(DieDefinition.standard())
	var def := DieDefinition.standard()
	def.essence_id = Essence.NITROGEN
	var souled := _display()
	souled.apply_definition(def)
	assert_gt(souled.edge_material_res.emission.get_luminance(),
		plain.edge_material_res.emission.get_luminance(), "die Essenz strahlt am stärksten")

func test_pool_follows_the_die_size():
	# glow_pool ist top_level und erbt keine Skalierung: ein kleiner Tray-Würfel
	# muss trotzdem eine kleine Lache werfen, sonst waschen 30 Stück im Raster
	# den Tisch aus.
	var display := _display()
	add_child_autofree(display.get_parent().get_parent())
	display.apply_definition(DieDefinition.standard())
	display.scale = Vector3.ONE * 0.5
	display._process(0.016)
	assert_almost_eq(display.glow_pool.scale.x, 0.5, 0.05,
		"halb so großer Würfel, halb so große Lache")
