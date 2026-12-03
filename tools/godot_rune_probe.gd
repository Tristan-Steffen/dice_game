extends SceneTree
## Sichtprobe der vier Futhark-Runen: oben je Rune ein Würfel (die Rune auf allen
## sechs Seiten), darunter das gebackene Zeichen, dann je Rune eine Seiten-Auskunft.
##   Godot --path . --resolution 1300x860 --position 4000,2400 --quit-after 300 \
##     --script tools/godot_rune_probe.gd
## Bilder: E:/Generated Images/Fumble/runen_futhark/wuerfel.png und karten.png

const OUT := "E:/Generated Images/Fumble/runen_futhark/"
const CARD := Vector2(614, 250)

var frames := 0
var card_layer: ColorRect

func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	var world := Node3D.new()
	root.add_child(world)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.05, 0.06, 0.08)
	env.environment.glow_enabled = true
	env.environment.glow_hdr_threshold = 0.95
	world.add_child(env)
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-55, 30, 0)
	world.add_child(light)
	var camera := Camera3D.new()
	camera.position = Vector3(0, 8.5, 9.0)
	camera.look_at_from_position(camera.position, Vector3(0, 0, 0.6))
	camera.fov = 40
	world.add_child(camera)
	var runes := [Rune.ECHO, Rune.SHIELD, Rune.HARVEST, Rune.LOT]
	for i in runes.size():
		var def := DieDefinition.standard()
		for face in 6:
			def.faces[face] = face + 1
			def.set_rune(face, runes[i])
		var ghost := FloatingDie.build_ghost(def)
		ghost.scale = Vector3.ONE * 1.6
		ghost.position = Vector3(-4.5 + i * 3.0, 0, 0)
		ghost.rotation_degrees = Vector3(-20, 30, 0)
		world.add_child(ghost)
	var strip := HBoxContainer.new()
	strip.position = Vector2(150, 560)
	strip.add_theme_constant_override("separation", 120)
	root.add_child(strip)
	for rune_id: String in runes:
		var box := VBoxContainer.new()
		var tex := TextureRect.new()
		tex.texture = RuneTextures.for_glyph(Rune.by_id(rune_id).glyph)
		tex.custom_minimum_size = Vector2(160, 160)
		tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tex.modulate = Rune.by_id(rune_id).normalized_seam()
		box.add_child(tex)
		var label := Label.new()
		label.text = Rune.by_id(rune_id).display_name
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.add_theme_font_size_override("font_size", 24)
		box.add_child(label)
		strip.add_child(box)
	_build_cards(runes)

func _build_cards(runes: Array) -> void:
	card_layer = ColorRect.new()
	card_layer.color = Color(0.05, 0.06, 0.08)
	card_layer.size = Vector2(1300, 860)
	card_layer.visible = false
	root.add_child(card_layer)
	for i in runes.size():
		var def := DieDefinition.standard()
		def.faces[0] = 12
		def.set_rune(0, runes[i])
		var frame := Panel.new()
		frame.add_theme_stylebox_override("panel", TableScreen.window_style())
		frame.position = Vector2(20 + (i % 2) * (CARD.x + 30), 20 + (i / 2) * (CARD.y + 25))
		frame.size = CARD + Vector2(24, 24)
		card_layer.add_child(frame)
		var card := FaceCardView.new()
		card.position = Vector2(12, 12)
		card.size = CARD
		frame.add_child(card)
		card.show_face(def, 0)

func _process(_delta: float) -> bool:
	frames += 1
	if frames == 40:
		root.get_texture().get_image().save_png(OUT + "wuerfel.png")
		card_layer.visible = true
	if frames == 55:
		root.get_texture().get_image().save_png(OUT + "karten.png")
		return true
	return false
