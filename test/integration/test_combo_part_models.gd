extends GutTest
## Der EINE Körper eines Moduls: Hüllmaß, Pins, Wert auf dem Deckel, Farbe der Seltenheit und die
## Zustands-Schreiber.

func _pin(part: ComboPart) -> ComboPartBody:
	var body := ComboPartBody.new()
	add_child_autofree(body)
	body.setup(part)
	return body

func _body(part_id: String, level := 1, counter := 0) -> ComboPartBody:
	var part := ComboPart.make(part_id)
	if part.has_levels():
		part.level = level
	part.counter = counter
	return _pin(part)

func _box_in_body(body: Node3D, mesh: MeshInstance3D) -> AABB:
	var xform := body.global_transform.affine_inverse() * mesh.global_transform
	return xform * mesh.get_aabb()

func _node(body: ComboPartBody, node_name: String) -> MeshInstance3D:
	return body.find_child(node_name, true, false) as MeshInstance3D

func _hue_near(a: Color, b: Color) -> bool:
	var d := absf(a.h - b.h)
	return minf(d, 1.0 - d) < 0.06

func test_every_module_has_its_parts_and_the_empty_place_its_own_look() -> void:
	for part in ComboPart.all():
		var pin := _pin(part)
		for node_name in ["Model", "Korpus", "PinsHell", "Plaettchen", "Rahmen", "Zeichen"]:
			assert_not_null(pin.find_child(node_name, true, false), "%s: %s" % [part.id, node_name])
	var blank := _pin(null)
	assert_not_null(_node(blank, "Gehaeuse"))
	assert_null(_node(blank, "PinsHell"), "ohne Modul keine Pins")
	assert_almost_eq(_box_in_body(blank, _node(blank, "Gehaeuse")).end.y, ComboPartBody.BLANK_TOP, 0.001)

func test_every_body_stays_within_its_hull_around_its_center() -> void:
	var hull := ComboPartBody.HULL
	var bodies: Array[ComboPartBody] = [_pin(null)]
	for part in ComboPart.all():
		for level in ([1, 2, 3, 4, 5] if part.has_levels() else [0]):
			bodies.append(_body(part.id, level, 5))
	for body in bodies:
		var id := body.part.id if body.part != null else "leer"
		for mesh in body.find_children("*", "MeshInstance3D", true, false):
			var box := _box_in_body(body, mesh)
			assert_lte(maxf(absf(box.position.z), absf(box.end.z)), hull.x * 0.5 + 0.006, "%s %s: quer" % [id, mesh.name])
			assert_lte(maxf(absf(box.position.x), absf(box.end.x)), hull.y * 0.5 + 0.006, "%s %s: längs" % [id, mesh.name])
			assert_gte(box.position.y, -0.005, "%s %s: auf dem Tisch" % [id, mesh.name])
			assert_lte(box.end.y, hull.z + 0.006, "%s %s: Höhe" % [id, mesh.name])
		if body.part != null:
			var korpus := _box_in_body(body, _node(body, "Korpus"))
			assert_almost_eq(korpus.size.z, ComboPartBody.CASE_WIDTH, 0.001)
			assert_almost_eq(korpus.size.x, hull.y, 0.001)

## Die Pins eines Netzes, von Bild-unten an gezählt.
func _pairs(node: MeshInstance3D) -> Array:
	var seen := {}
	for p in node.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array:
		seen[roundi(float(ComboPartBody.PIN_PAIRS - 1) * 0.5 - p.z / ComboPartBody.PIN_PITCH)] = true
	var out := seen.keys()
	out.sort()
	return out

func _tint(node: MeshInstance3D) -> Color:
	return (node.material_override as ShaderMaterial).get_shader_parameter("tint")

func _energy(node: MeshInstance3D) -> float:
	return float((node.material_override as ShaderMaterial).get_shader_parameter("energy"))

func test_as_many_pins_shine_as_it_has_levels() -> void:
	for level in [1, 2, 3, 4, 5]:
		var body := _body(ComboPart.RELAY, level)
		assert_eq(body.lit_pins(), level)
		assert_eq(_pairs(_node(body, "PinsHell")), range(level), "von unten an")
		if level < 5:
			assert_eq(_pairs(_node(body, "PinsDunkel")), range(level, 5))
			assert_gt(_energy(_node(body, "PinsHell")), 2.0 * _energy(_node(body, "PinsDunkel")))
		assert_eq(body.moves(), level == 5, "nur V bewegt sich")
	for part in ComboPart.all():
		if part.has_levels():
			continue
		var body := _pin(part)
		assert_eq(_pairs(_node(body, "PinsHell")), range(5), "%s: ohne Stufen leuchten alle" % part.id)
		assert_null(_node(body, "PinsDunkel"))
		assert_false(body.moves(), part.id)

func test_pins_frame_and_sign_wear_the_rarity() -> void:
	for part in ComboPart.all():
		var body := _pin(part)
		assert_eq(body.light_tint(), part.rarity_color(), part.id)
		for node_name in ["PinsHell", "PinsDunkel", "Rahmen", "Zeichen"]:
			var node := _node(body, node_name)
			if node != null:
				assert_eq(_tint(node), part.rarity_color(), "%s: %s" % [part.id, node_name])

func test_the_frame_tells_the_black_market_apart() -> void:
	var square := _node(_body(ComboPart.RELAY, 1), "Rahmen").mesh
	for part in ComboPart.all():
		assert_eq(_node(_pin(part), "Rahmen").mesh == square, part.has_levels(), part.id)

func test_the_lid_names_the_value_of_its_row() -> void:
	var body := _body(ComboPart.SERIES_RESISTOR, 2)
	for factor in [1, 2, 3, 4]:
		body.show_factor(factor)
		assert_eq(body.value_text(), "+%d" % (6 * factor))
	body = _body(ComboPart.AMPLIFIER_TUBE)
	body.set_state({"factor": 4})
	assert_eq(body.value_text(), "×3", "nur der Zuschlag wächst")

func test_every_sign_stays_inside_its_tube() -> void:
	for part in ComboPart.all():
		for level in ([1, 2, 3, 4, 5] if part.has_levels() else [0]):
			var body := _body(part.id, level)
			var sign := _node(body, "Zeichen")
			var edge := ComboPartBody.form_outline(part.has_levels(), ComboPartBody.TUBE_INSET + ComboPartBody.TUBE_WIDTH)
			var out := 0
			for p in sign.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array:
				if not Geometry2D.is_point_in_polygon(Vector2(p.x, p.z + sign.position.z - ComboPartBody.SHAPE_Y), edge):
					out += 1
			assert_eq(out, 0, "%s %d" % [part.id, level])

func test_no_two_modules_share_a_sign() -> void:
	var seen := {}
	for part in ComboPart.all():
		var points := ComboPartBody.symbol_mesh(part.id).surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array
		var key := str(points) + str(part.tint())
		assert_false(seen.has(key), "%s gleicht %s" % [part.id, seen.get(key, "")])
		seen[key] = part.id

func test_the_lid_reads_its_value_from_the_effect_tables() -> void:
	for level in [1, 2, 3, 4, 5]:
		assert_eq(_body(ComboPart.SERIES_RESISTOR, level).value_text(), "+%d" % ComboPart.SERIES_RESISTOR_POINTS[level - 1])
		assert_eq(_body(ComboPart.COIN_VALIDATOR, level).value_text(), "$%d" % ComboPart.COIN_VALIDATOR_MONEY[level - 1])
		assert_eq(_body(ComboPart.RELAY, level).value_text(), "+%d×" % ComboPart.RELAY_RETRIGGERS[level - 1])
		assert_eq(_body(ComboPart.SERIES_TERMINAL, level).value_text(), "+%d +%d" % [
			ComboPart.SERIES_TERMINAL_POINTS[level - 1], ComboPart.SERIES_TERMINAL_MULT[level - 1]])
	assert_eq(_body(ComboPart.SOLDER_JOINT, 3).value_text(), "+2,5", "mit Komma")
	assert_eq(_body(ComboPart.SHUNT, 1).value_text(), "alle")
	assert_eq(_body(ComboPart.HIGH_VOLTAGE_TUBE).value_text(), "×3")
	assert_eq(_body(ComboPart.RESONATOR, 0, 3).value_text(), "×1,4", "sein Stand samt Wachstum")
	for part in ComboPart.all():
		assert_ne(_pin(part).value_text(), "", "%s nennt einen Wert" % part.id)

func test_the_energy_value_is_followed_by_a_drawn_bolt() -> void:
	var body := _body(ComboPart.POWER_PICKUP, 2)
	assert_eq(body.value_text(), "+%d" % ComboPart.POWER_PICKUP_ENERGY[1], "kein Emoji in der Schrift")
	assert_gt(_node(body, "Blitz").position.x, 0.0)

func test_the_tint_speaks_the_score_colours() -> void:
	assert_true(_hue_near(ComboPart.series_resistor().tint(), TableScreen.TRAIL_BASE_COLOR), "Punkte cyan")
	assert_true(_hue_near(ComboPart.solder_joint().tint(), TableScreen.TRAIL_MULT_COLOR), "Mult gold")
	assert_true(_hue_near(ComboPart.amplifier_tube().tint(), TableScreen.CRIT_COLOR), "Krit pink")
	assert_true(_hue_near(ComboPart.make(ComboPart.COIN_VALIDATOR).tint(), CasinoStyle.MONEY), "Geld grün")
	assert_true(_hue_near(ComboPart.make(ComboPart.POWER_PICKUP).tint(), CasinoStyle.ENERGY), "Energie violett")

func test_the_body_is_baked() -> void:
	var korpus := _node(_body(ComboPart.RELAY), "Korpus").material_override as StandardMaterial3D
	assert_true(korpus.vertex_color_use_as_albedo, "das Licht ist eingemalt")

func test_a_resting_module_stays_bright_and_flashes_full() -> void:
	var pin := _body(ComboPart.RELAY)
	pin.set_resting(true)
	assert_almost_eq(pin.light_energy(), ComboPartBody.LIGHT_ENERGY * ComboPartBody.REST_SHARE, 0.001)
	assert_gt(ComboPartBody.REST_SHARE, 0.6, "nicht mehr auf 40 % gedimmt")
	pin.flash(2.0)
	await wait_frames(1)
	assert_gt(pin.light_energy(), ComboPartBody.LIGHT_ENERGY)
	assert_gt(pin.scale.x, 1.0, "der Krit-Schlag poppt")
	assert_lt(ComboPartBody.FLASH_POP, 0.15, "zwischen den Plätzen ist kaum Luft")

func test_a_dimmed_module_loses_its_colour() -> void:
	var pin := _body(ComboPart.RELAY, 3)
	pin.set_dimmed(true)
	assert_almost_eq(pin.light_energy(), ComboPartBody.DIM_ENERGY, 0.0001)
	assert_ne(pin.light_tint(), pin.part.rarity_color())
	pin.set_dimmed(false)
	assert_eq(pin.light_tint(), pin.part.rarity_color())

# --- Zustand am Körper -----------------------------------------------------------------------

func test_the_counter_shows_its_value_as_digits() -> void:
	var pin := _body(ComboPart.COUNTER)
	pin.part.counter = 6
	pin.set_state({})
	assert_eq(pin.digits_text(), str(ComboPartEffects.combo_values(pin.part, 1).y).pad_zeros(3))
	pin.part.counter = 5000
	pin.set_state({})
	assert_eq(pin.digits_text(), "999", "drei Rollen")

func test_the_resonator_lights_one_lamp_per_growth() -> void:
	var pin := _body(ComboPart.RESONATOR)
	var before := pin.value_text()
	pin.part.counter = 3
	pin.set_state({})
	assert_eq(pin.lit_state_parts(), 3)
	assert_ne(pin.value_text(), before, "sein Wert wächst mit")

func test_the_series_terminal_lights_one_lamp_per_module_of_its_row() -> void:
	var pin := _body(ComboPart.SERIES_TERMINAL)
	pin.set_state({"row_parts": 2})
	assert_eq(pin.lit_state_parts(), 2)
	pin.set_state({"row_parts": 5})
	assert_eq(pin.lit_state_parts(), 5, "die oberste Reihe hat fünf Plätze")

func test_the_starter_glows_only_before_the_first_hand() -> void:
	var pin := _body(ComboPart.STARTER)
	pin.set_state({"first_hand": true})
	var on := pin.light_energy()
	pin.set_state({"first_hand": false})
	assert_gt(on, pin.light_energy(), "danach dunkel")
	assert_almost_eq(pin.light_energy(), ComboPartBody.DIM_ENERGY, 0.0001)

func test_the_afterburner_shows_its_flame_only_when_armed() -> void:
	var pin := _body(ComboPart.AFTERBURNER)
	pin.set_state({})
	assert_false(pin.flame_shown())
	pin.part.counter = 1
	pin.set_state({})
	assert_true(pin.flame_shown(), "scharf")

func test_the_coupling_lights_its_field_in_the_copied_colour() -> void:
	var pin := _body(ComboPart.COUPLING)
	pin.set_state({})
	var material := _node(pin, "Abbild").material_override as ShaderMaterial
	assert_eq(pin.copy_id(), "", "kopiert nichts: dunkel")
	assert_almost_eq(float(material.get_shader_parameter("energy")), ComboPartBody.DIM_ENERGY, 0.0001)
	pin.set_state({"copy": ComboPart.relay()})
	assert_eq(pin.copy_id(), ComboPart.RELAY)
	assert_eq(material.get_shader_parameter("tint"), ComboPart.relay().tint(), "das Feld leuchtet in der Farbe der Kopie")
