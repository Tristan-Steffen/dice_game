class_name JukeboxView
extends Node3D
## Die JUKEBOX in der Ecke oben rechts (Spieler-Wahl „Kathedrale“ 2026-12-04, Modell aus
## tools/blender_jukebox_export.py): sie IST die Ecke der Wanne. In der Nische liegt die TROMMEL
## mit je Song einer Platte, die laufende steht hoch auf dem Teller; gewählt wird am gebogenen
## COVER-SCHIRM im Bühnenrand. Ursprung = die scharfe Innenecke, lokal +X Bild-oben, +Z Bild-rechts.

## Die Nadel liegt auf dem neuen Song: erst jetzt soll er klingen.
signal needle_down(slot: int)
## Ein Klang des Plattenwechslers (Name in der SfxBank, Tonhöhe).
signal sound(sfx: StringName, pitch: float)

const SCENE := "res://assets/models/hardware/jukebox.glb"
const SLOTS := 13
## Dieselben Farben wie ja.SONGS im Blender-Entwurf: Lampe und Etikett je Platz.
const SONG_COLORS: Array[Color] = [
	Color(0.05, 0.85, 1.0), Color(0.55, 0.2, 1.0), Color(1.0, 0.62, 0.12), Color(1.0, 0.08, 0.55),
	Color(0.25, 1.0, 0.45), Color(1.0, 0.35, 0.1), Color(0.2, 0.4, 1.0), Color(0.95, 0.95, 1.0),
	Color(1.0, 0.9, 0.2), Color(0.6, 1.0, 0.95),
]
## Die Ringmitte im Entwurf (Blender-XY), gespiegelt auf beide Achsen.
const RING_AT := Vector3(-5.3327, 0.0, -5.3327)
## Was der Zeiger trifft (pick): die Lampe schaltet ihren Song, das Cover spielt ihn sofort,
## die Tasten blättern.
const KIND_NONE := 0
const KIND_LAMP := JukeboxScreenView.KIND_LAMP
const KIND_COVER := JukeboxScreenView.KIND_COVER
const KIND_PREV := 3
const KIND_NEXT := 4
## Die Diagonale zum Spieler und die Zeile quer dazu (liest von links nach rechts).
const OUT := Vector3(-0.70710678, 0.0, -0.70710678)
const ROW := Vector3(-0.70710678, 0.0, 0.70710678)
## Die Platten sind code-gebaut (die Blender-Scheiben lasen klumpig): Rillen, Glanz und Cover im Shader.
const VINYL_SHADER := preload("res://assets/shaders/vinyl_record.gdshader")
const COVER_DIR := "res://assets/textures/jukebox/"
const RECORD_SEGMENTS := 96
## Die Stile von jukebox_body.gdshader.
const STYLE_PLAIN := 0
const STYLE_APSE := 1
const STYLE_QUILT := 2
const STYLE_METAL := 3
const STYLE_FLOOR := 4
const STYLE_LAMP := 5
const STYLE_KEY := 6
const APSE_TINT := Color(0.165, 0.15, 0.18)
const AMBER := Color(1.0, 0.62, 0.12)
## Der COVER-SCHIRM: ein Kegelband um die Ringmitte, nach hinten geneigt, über SCREEN_SPAN.
const SCREEN_RADIUS := 12.47
const SCREEN_SPAN := 122.0
const SCREEN_HEIGHT := 3.8
const SCREEN_LEAN := 20.0
const SCREEN_BASE := 1.3
const SCREEN_STEPS := 48
const RIM_WIDE := 0.14
## Das GEHÄUSE reicht von Wange zu Wange (WALL_GAP vor den Wandebenen, dort stehen die Säulen):
## Lack-Rücken, Blende mit Goldkanten, darunter das PULT mit Schattenfuge, Laufschrift und Tasten.
const WALL_GAP := 1.3
const BEZEL_TOP := 0.35
const BEZEL_BOTTOM := 0.5
const BEZEL_PROUD := 0.12
const SHELL_DEPTH := 0.45
const END_TRIM := 0.1
## Pult im Schnitt (Radius um die Ringmitte, Höhe): Ablage unter dem Schirm, dann die Schräge.
const SHELF_R := Vector2(11.9, 12.9)
const DESK_FRONT := 14.7
const DESK_LOW := 0.42
const TOE_HEIGHT := 0.1
const TOE_INSET := 0.16
const STRUT_US: Array[float] = [0.18, 0.5, 0.82]
const STRUT_V := 0.78
const STRUT_RADIUS := 0.09
const STRUT_SPREAD := 0.8
## Die LAUFSCHRIFT auf der Schräge nennt den Song (bzw. was der Zeiger trifft).
const TICKER_DEG := 14.0
const TICKER_L := Vector2(0.14, 0.86)
const TICKER_SIZE := Vector2i(1600, 320)
const TICKER_FONT := 112
## Die Blätter-Tasten auf der Schräge neben der Laufschrift: halbe Fläche (quer, längs), Höhe.
const ARROW_DEG := 19.0
const ARROW_HALF := Vector2(0.8, 0.55)
const ARROW_TOP := 0.22
const ARROW_ON := 0.6
const ARROW_HOVER := 0.95
const ARROW_OFF := 0.12
const SCROLL_STEP := 1
## Der Übergang in die Säulen (Spieler-Wahl „B · Hohlkehle“ 2026-12-05): das Gehäuse weitet sich
## über FLARE_REACH in einer Kehle vom Radius FLARE_RADIUS in den SÄULENFUSS, der die Säule trägt.
const FLARE_REACH := 1.3
const FLARE_RADIUS := 0.75
## Der Säulenfuß: so breit wie die Säule (Wand-z), bis PLINTH_TOP hoch; die Blasenröhren stehen darauf.
const PILLAR_Z := Vector2(-17.1, -12.95)
const PLINTH_TOP := 6.6
const PLINTH_CAP := 0.14
## Der Flügel des Fußes: der Gehäuse-Umriß, um so viel gewachsen, reicht über die Säule hinaus.
const PLINTH_GROW := 0.3

## Die Station: Mitte so weit vor der Ringmitte, halbe Ausmaße samt Platz für die hohe Front.
const STAGE_SHIFT := 5.0
const STAGE_HALF := 19.0
## Die Kamera der Station blickt die Front GERADE an: längs der Diagonale zur Ecke, um
## EYE_PITCH geneigt, auf einen Punkt EYE_SHIFT vor der Ringmitte in EYE_HEIGHT Höhe. So flach
## und weit, daß Bogen, Rosette, Platten und Cover zusammen im Bild stehen.
const EYE_PITCH := 18.0
const EYE_DISTANCE := 20.0
const EYE_SHIFT := 5.0
const EYE_HEIGHT := 6.3
## Der Messing-Halter eines Platzes: ein Bogen unter dem Plattenrand (Einheiten der Trommel).
const CRADLE_RADIUS := 0.625
const CRADLE_HALF := 62.0
const CRADLE_WIRE := 0.02

static var _materials := {}

var _model: Node3D
var _drum: Node3D
var _record: Node3D
var _records: Array[Node3D] = []
var _plaque: Label
var _ticker_port: SubViewport
var _names: Array[String] = []
var _playing := -1
var _hover := Vector2i(KIND_NONE, -1)
var _disabled: Array[int] = []
var _drum_angle := 0.0
var _changer: JukeboxChanger
var _light: JukeboxLight
## _places[song] = Platz in der Trommel: wenige Songs verteilen sich rundum.
var _places: Array[int] = []
var _discs: Array[MeshInstance3D] = []
var _playing_disc: MeshInstance3D
var _screen: JukeboxScreenView
var _screen_port: SubViewport
var _arrows: Array[MeshInstance3D] = []
var _covers: Array[Texture2D] = []
var _order: Array[int] = []

func _ready() -> void:
	var scene := load(SCENE) as PackedScene
	if scene == null:
		return
	_model = scene.instantiate() as Node3D
	_model.name = "Modell"
	# glTF legt Blender-XY als (x, -y) ab; die Vierteldrehung macht daraus Bild-oben/Bild-rechts.
	_model.rotation = Vector3(0.0, -PI * 0.5, 0.0)
	add_child(_model)
	_light = JukeboxLight.new()
	_light.name = "Licht"
	add_child(_light)
	_dress(_model)
	_drum = _model.find_child("Trommel", true, false) as Node3D
	_record = _model.find_child("Laeuft", true, false) as Node3D
	_playing_disc = _build_disc(_record)
	for k in SLOTS:
		_records.append(_model.find_child("Platte%d" % k, true, false) as Node3D)
		_discs.append(_build_disc(_records[k]))
		_places.append(k)
	_build_cradles()
	_build_plaque()
	_build_screen()
	_build_housing()
	_build_arrows()
	_changer = JukeboxChanger.new()
	_changer.name = "Wechsler"
	add_child(_changer)
	(_playing_disc.material_override as ShaderMaterial).set_shader_parameter("spot", 1.0)
	_changer.setup(_drum, _record, _records, _discs, _playing_disc, _write_disc)
	_changer.needle_down.connect(func(slot: int) -> void: needle_down.emit(slot))
	_changer.sound.connect(func(sfx: StringName, pitch: float) -> void: sound.emit(sfx, pitch))
	set_tracks(_names)

## Jede Fläche bekommt das Material des Tischkörpers, nach dem Namen ihres Blender-Materials.
func _dress(node: Node) -> void:
	for child in node.get_children():
		if child is MeshInstance3D:
			var mesh := (child as MeshInstance3D).mesh
			var source := mesh.surface_get_material(0) if mesh != null and mesh.get_surface_count() > 0 else null
			(child as MeshInstance3D).material_override = material_for(source.resource_name if source != null else "")
			(child as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_dress(child)

static func material_for(blender_name: String) -> Material:
	if _materials.has(blender_name):
		return _materials[blender_name]
	var m: Material
	if blender_name.begins_with("Licht_"):
		var parts := blender_name.split("_")
		var c := Color(float(parts[1]), float(parts[2]), float(parts[3]))
		# Rangordnung: Bogen und Krone vorn, Teller und Felge dahinter, die Leisten zuletzt.
		match parts[4]:
			"3.6", "3.2":
				m = lamp(c, 1.9, Vector3(0.5, 0.0, 0.0))
			"3.4":
				m = lamp(c, 1.6, Vector3(0.25, 0.0, 0.1))
			"3.0":
				m = lamp(c, 1.2, Vector3(0.2, 0.0, 0.0))
			_:
				m = lamp(c, 0.95, Vector3(0.0, 0.35, 0.0))
	else:
		match blender_name:
			"Tisch_Gold":
				m = body(TableBodyView.GOLD, 0.8, STYLE_METAL)
			"Tisch_Leder":
				m = body(TableBodyView.LEATHER, 0.4, STYLE_QUILT)
			"Tisch_Rauch":
				m = body(APSE_TINT, 0.5, STYLE_APSE)
			"Tisch_Lack":
				m = body(TableBodyView.LACQUER, 0.95)
			"Chrom":
				m = body(Color(0.8, 0.82, 0.88), 0.9, STYLE_METAL)
			"Buehne":
				m = body(Color(0.03, 0.024, 0.04), 0.8, STYLE_FLOOR)
			_:
				m = body(Color(0.03, 0.028, 0.04), 0.5)
	_materials[blender_name] = m
	return m

static func body(color: Color, gloss := 0.25, style := STYLE_PLAIN) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = JukeboxLight.LAMP_SHADER
	m.set_shader_parameter("tint", color)
	m.set_shader_parameter("gloss", gloss)
	m.set_shader_parameter("style", style)
	return JukeboxLight.share(m)

## Eine Neonlampe: power über 1 blüht; beat = wie stark Baß, Mitten und Höhen sie bewegen.
static func lamp(color: Color, power: float, beat := Vector3.ZERO) -> ShaderMaterial:
	var m := body(color, 0.0, STYLE_LAMP)
	m.set_shader_parameter("power", power)
	m.set_shader_parameter("beat", beat)
	return m

## Eine beleuchtete Taste: flach, ohne Neonkern.
static func key_light(color: Color, level: float) -> ShaderMaterial:
	var id := "Taste_%s_%.2f" % [color.to_html(), level]
	if not _materials.has(id):
		var m := body(color, 0.0, STYLE_KEY)
		m.set_shader_parameter("power", level)
		_materials[id] = m
	return _materials[id]

static func song_color(slot: int) -> Color:
	return SONG_COLORS[posmod(slot, SONG_COLORS.size())]

## Lokale Lage eines Blender-Punkts (XY = Bild-rechts/Bild-oben, Z = Höhe).
static func from_blender(v: Vector3) -> Vector3:
	return Vector3(v.y, v.z, v.x)

func _build_plaque() -> void:
	_ticker_port = SubViewport.new()
	_ticker_port.name = "LaufschriftBild"
	_ticker_port.size = TICKER_SIZE
	_ticker_port.transparent_bg = false
	_ticker_port.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(_ticker_port)
	var back := ColorRect.new()
	back.color = JukeboxScreenView.BACK
	back.size = Vector2(TICKER_SIZE)
	_ticker_port.add_child(back)
	_plaque = Label.new()
	_plaque.name = "Schild"
	_plaque.size = Vector2(TICKER_SIZE)
	_plaque.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_plaque.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_plaque.add_theme_font_size_override("font_size", TICKER_FONT)
	_plaque.add_theme_constant_override("line_spacing", -12)
	_ticker_port.add_child(_plaque)

func _flat_label(label_name: String, font: int, pixel: float) -> Label3D:
	var label := Label3D.new()
	label.name = label_name
	label.font_size = font
	label.pixel_size = pixel
	label.outline_size = 0
	label.double_sided = false
	label.shaded = false
	return label

## Der Cover-Schirm: sein Bild malt ein eigener SubViewport, der Körper ist ein Kegelband.
func _build_screen() -> void:
	_screen_port = SubViewport.new()
	_screen_port.name = "SchirmBild"
	_screen_port.size = JukeboxScreenView.SIZE
	_screen_port.transparent_bg = false
	_screen_port.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(_screen_port)
	_screen = JukeboxScreenView.new()
	_screen_port.add_child(_screen)
	var face := MeshInstance3D.new()
	face.name = "Schirm"
	face.mesh = _band_mesh(0.0, 1.0, 0.0)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_texture = _screen_port.get_texture()
	face.material_override = m
	face.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(face)

## Winkel (rad) um die Ringmitte, bei dem ein Kreis vom Radius r die Ebene der Säulen trifft.
static func wall_angle(r: float) -> float:
	return deg_to_rad(45.0) + asin(clampf((-RING_AT.x - WALL_GAP) / r, -1.0, 1.0))

## Punkt (u, v, l) eines Körpers, dessen Schnitt section(v, l) → (Radius, Höhe) ist und dessen
## Winkel-Spanne span(r) → (von, bis) in rad mit dem Radius wandert.
static func _spanned(section: Callable, span: Callable) -> Callable:
	return func(u: float, v: float, l: float) -> Vector3:
		var cut: Vector2 = section.call(v, l)
		var arc: Vector2 = span.call(cut.x)
		var phi := lerpf(arc.x, arc.y, u)
		return RING_AT + (OUT * cos(phi) + ROW * sin(phi)) * cut.x + Vector3.UP * cut.y

static func _ring_dir(phi: float) -> Vector3:
	return OUT * cos(phi) + ROW * sin(phi)

## Schnitt des Pults: Ablage (l < 0) flach auf Schirmfuß-Höhe, die Schräge fällt nach vorn.
static func desk_top(r: float) -> float:
	var share := clampf((r - SHELF_R.y) / (DESK_FRONT - SHELF_R.y), 0.0, 1.0)
	return lerpf(SCREEN_BASE, DESK_LOW, share)

## Lokaler Punkt auf der Schräge des Pults: Winkel phi (rad), Anteil l der Schräge, lift darüber.
static func desk_point(phi: float, l: float, lift := 0.0) -> Vector3:
	var r := lerpf(SHELF_R.y, DESK_FRONT, l)
	var n := desk_normal(phi)
	return RING_AT + _ring_dir(phi) * r + Vector3.UP * desk_top(r) + n * lift

static func desk_normal(phi: float) -> Vector3:
	var run := DESK_FRONT - SHELF_R.y
	var fall := SCREEN_BASE - DESK_LOW
	return (_ring_dir(phi) * fall + Vector3.UP * run).normalized()

## Das Gehäuse um den Schirm, von Säule zu Säule, auf dem Pult; hinten lehnt es auf Streben.
func _build_housing() -> void:
	var case := Node3D.new()
	case.name = "Gehaeuse"
	add_child(case)
	var top := 1.0 + BEZEL_TOP / SCREEN_HEIGHT
	var bottom := -BEZEL_BOTTOM / SCREEN_HEIGHT
	var half := deg_to_rad(SCREEN_SPAN * 0.5)
	var lacquer := material_for("Tisch_Lack")
	var leather := material_for("Tisch_Leder")
	var gold := material_for("Tisch_Gold")
	var dark := body(Color(0.006, 0.005, 0.01), 0.2)
	var amber := lamp(AMBER, 1.1, Vector3(0.3, 0.0, 0.0))
	var full := func(r: float) -> Vector2: return Vector2(-wall_angle(r), wall_angle(r))
	var trims := [func(r: float) -> Vector2: return Vector2(-wall_angle(r), -wall_angle(r) + END_TRIM / r),
		func(r: float) -> Vector2: return Vector2(wall_angle(r) - END_TRIM / r, wall_angle(r))]
	# Schnitt des Schirms: Höhe v (0..1 = Bildfuß..Oberkante), Abstand l längs der Normalen.
	var face := func(v: float, l: float) -> Vector2:
		var p := screen_point(0.5, v, l) - RING_AT
		return Vector2(p.dot(OUT), p.y)
	var whole := Rect2(0.0, 0.0, 1.0, 1.0)
	var frame := func(v0: float, v1: float, l0: float, l1: float) -> Callable:
		return func(v: float, l: float) -> Vector2: return face.call(lerpf(v0, v1, v), lerpf(l0, l1, l))
	_solid(case, "Ruecken", _spanned(frame.call(bottom, top, -SHELL_DEPTH, -0.02), full), whole, Vector2(0.0, 1.0), lacquer)
	_solid(case, "BlendeOben", _spanned(frame.call(1.0, top, -0.02, BEZEL_PROUD), full), whole, Vector2(0.0, 1.0), leather)
	_solid(case, "BlendeUnten", _spanned(frame.call(bottom, 0.0, -0.02, BEZEL_PROUD), full), whole, Vector2(0.0, 1.0), leather)
	var sides := [func(r: float) -> Vector2: return Vector2(-wall_angle(r), -half),
		func(r: float) -> Vector2: return Vector2(half, wall_angle(r))]
	for k in 2:
		_solid(case, "Blende" + ["Links", "Rechts"][k], _spanned(frame.call(0.0, 1.0, -0.02, BEZEL_PROUD), sides[k]),
			whole, Vector2(0.0, 1.0), leather)
		# Goldene Anschlußleiste, wo das Gehäuse an die Säule stößt.
		_solid(case, "Anschluss", _spanned(frame.call(bottom, top, -SHELL_DEPTH, BEZEL_PROUD + 0.03), trims[k]),
			whole, Vector2(0.0, 1.0), gold)
	# Goldkanten innen an der Blende rings um das Bild.
	var rim := RIM_WIDE / SCREEN_HEIGHT
	var gilt := func(v0: float, v1: float) -> Callable: return frame.call(v0, v1, BEZEL_PROUD, BEZEL_PROUD + 0.03)
	for edge in [[-rim, 0.0], [1.0, 1.0 + rim]]:
		_solid(case, "Schirmkante", _spanned(gilt.call(edge[0], edge[1]), func(r: float) -> Vector2:
			return Vector2(-half - RIM_WIDE / r, half + RIM_WIDE / r)), whole, Vector2(0.0, 1.0), gold)
	for k in 2:
		var s := -1.0 if k == 0 else 1.0
		_solid(case, "Schirmkante", _spanned(gilt.call(0.0, 1.0), func(r: float) -> Vector2:
			return Vector2(s * half, s * (half + RIM_WIDE / r))), whole, Vector2(0.0, 1.0), gold)
	# Das PULT: Ablage unter dem Schirm, Schräge nach vorn, beide über einer dunklen Schattenfuge.
	var shelf := func(v: float, l: float) -> Vector2:
		return Vector2(lerpf(SHELF_R.x, SHELF_R.y, l), lerpf(TOE_HEIGHT, SCREEN_BASE, v))
	var slope := func(v: float, l: float) -> Vector2:
		var r := lerpf(SHELF_R.y, DESK_FRONT, l)
		return Vector2(r, lerpf(TOE_HEIGHT, desk_top(r), v))
	_solid(case, "Ablage", _spanned(shelf, full), whole, Vector2(0.0, 1.0), lacquer)
	_solid(case, "Pult", _spanned(slope, full), whole, Vector2(0.0, 1.0), lacquer)
	var toe := func(v: float, l: float) -> Vector2:
		return Vector2(lerpf(SHELF_R.x + TOE_INSET, DESK_FRONT - TOE_INSET, l), lerpf(0.0, TOE_HEIGHT, v))
	_solid(case, "Fuge", _spanned(toe, full), whole, Vector2(0.0, 1.0), dark)
	var glow := func(v: float, l: float) -> Vector2:
		return Vector2(lerpf(DESK_FRONT - TOE_INSET, DESK_FRONT - TOE_INSET + 0.02, l), lerpf(0.02, 0.07, v))
	_solid(case, "FugenLicht", _spanned(glow, full), whole, Vector2(0.0, 1.0), amber)
	var edge_band := func(v: float, l: float) -> Vector2:
		return Vector2(lerpf(DESK_FRONT - 0.06, DESK_FRONT + 0.05, l), lerpf(DESK_LOW - 0.1, DESK_LOW + 0.03, v))
	_solid(case, "Pultkante", _spanned(edge_band, full), whole, Vector2(0.0, 1.0), gold)
	var seam := func(v: float, l: float) -> Vector2:
		return Vector2(lerpf(SHELF_R.y - 0.03, SHELF_R.y + 0.05, l), lerpf(SCREEN_BASE - 0.01, SCREEN_BASE + 0.025, v))
	_solid(case, "Pultnaht", _spanned(seam, full), whole, Vector2(0.0, 1.0), gold)
	for k in 2:
		var end_band := func(v: float, l: float) -> Vector2:
			var r := lerpf(SHELF_R.x, DESK_FRONT + 0.05, l)
			return Vector2(r, lerpf(0.0, desk_top(r) + 0.03, v))
		_solid(case, "PultAnschluss", _spanned(end_band, trims[k]), whole, Vector2(0.0, 1.0), gold)
	_build_ticker(case, gold)
	# Hinten lehnt der Schirm auf Streben, die schräg auf den Boden fallen.
	for u in STRUT_US:
		var high := screen_point(u, STRUT_V, -SHELL_DEPTH)
		var foot := high - OUT.rotated(Vector3.UP, (u - 0.5) * deg_to_rad(SCREEN_SPAN)) * STRUT_SPREAD
		foot.y = 0.0
		_rod(case, "Strebe", high, foot, STRUT_RADIUS, gold)
		var pad := MeshInstance3D.new()
		pad.name = "StrebenFuss"
		var disc := CylinderMesh.new()
		disc.top_radius = STRUT_RADIUS * 2.2
		disc.bottom_radius = disc.top_radius
		disc.height = 0.06
		pad.mesh = disc
		pad.position = foot + Vector3.UP * 0.03
		pad.material_override = gold
		case.add_child(pad)
	for side in [-1.0, 1.0]:
		_build_junction(case, side, gold, leather)

## Die Laufschrift: ein dunkles Feld in Goldfassung auf der Schräge, ihr Bild malt LaufschriftBild.
func _build_ticker(host: Node3D, gold: Material) -> void:
	var t := deg_to_rad(TICKER_DEG)
	var rim := 0.12
	var plate := func(u: float, v: float, l: float) -> Vector3:
		var r0 := lerpf(SHELF_R.y, DESK_FRONT, TICKER_L.x)
		var r1 := lerpf(SHELF_R.y, DESK_FRONT, TICKER_L.y)
		var r := lerpf(r0 - rim, r1 + rim, v)
		var phi := lerpf(-t - rim / r, t + rim / r, u)
		return desk_point(phi, (r - SHELF_R.y) / (DESK_FRONT - SHELF_R.y), lerpf(-0.01, 0.025, l))
	_solid(host, "LaufschriftFassung", plate, Rect2(0.0, 0.0, 1.0, 1.0), Vector2(0.0, 1.0), gold)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var steps := 24
	for i in steps:
		var a := float(i) / steps
		var b := float(i + 1) / steps
		for c in [[a, 0.0], [b, 0.0], [b, 1.0], [a, 0.0], [b, 1.0], [a, 1.0]]:
			st.set_uv(Vector2(c[0], c[1]))
			st.add_vertex(desk_point(lerpf(-t, t, c[0]), lerpf(TICKER_L.x, TICKER_L.y, c[1]), 0.03))
	var face := MeshInstance3D.new()
	face.name = "Laufschrift"
	face.mesh = st.commit()
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_texture = _ticker_port.get_texture()
	face.material_override = m
	face.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	host.add_child(face)

## Schnitt des Gehäuse-Endes als Umriß (Radius, Höhe), gegen den Uhrzeigersinn.
static func end_section() -> PackedVector2Array:
	var lean := deg_to_rad(SCREEN_LEAN)
	var top := SCREEN_HEIGHT + BEZEL_TOP
	var cut := func(l: float, h: float) -> Vector2:
		return Vector2(SCREEN_RADIUS - sin(lean) * h + cos(lean) * l, SCREEN_BASE + cos(lean) * h + sin(lean) * l)
	# Wo Vorder- und Rückseite die Ablage treffen: dort ist die Höhe genau SCREEN_BASE.
	var front: Vector2 = cut.call(BEZEL_PROUD, -tan(lean) * BEZEL_PROUD)
	var back: Vector2 = cut.call(-SHELL_DEPTH, tan(lean) * SHELL_DEPTH)
	return PackedVector2Array([Vector2(SHELF_R.x, 0.0), Vector2(DESK_FRONT + 0.05, 0.0),
		Vector2(DESK_FRONT + 0.05, DESK_LOW + 0.03), Vector2(SHELF_R.y, SCREEN_BASE), front,
		cut.call(BEZEL_PROUD, top), cut.call(-SHELL_DEPTH, top), back, Vector2(SHELF_R.x, SCREEN_BASE)])

## Der Umriß um d nach außen versetzt (Gehrung, gedeckelt), nie unter den Tisch.
static func offset_section(poly: PackedVector2Array, d: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	var n := poly.size()
	for i in n:
		var a := poly[(i + n - 1) % n]
		var b := poly[i]
		var c := poly[(i + 1) % n]
		var n1 := Vector2((b - a).y, -(b - a).x).normalized()
		var n2 := Vector2((c - b).y, -(c - b).x).normalized()
		var mid := (n1 + n2).normalized()
		var k := d / maxf(mid.dot(n1), 0.35)
		var p := b + mid * k
		p.y = maxf(p.y, 0.0)
		out.append(p)
	return out

## Punkt (Radius, Höhe) in der Ebene gap vor der Wand; side -1 links, +1 rechts.
static func plane_point(cut: Vector2, gap: float, side: float) -> Vector3:
	var phi := side * (deg_to_rad(45.0) + asin(clampf((-RING_AT.x - gap) / cut.x, -1.0, 1.0)))
	return RING_AT + _ring_dir(phi) * cut.x + Vector3.UP * cut.y

## Wand-Koordinaten (vor der Wand -x, längs der Wand z) auf die Seite gespiegelt.
static func wall_point(p: Vector3, side: float) -> Vector3:
	return p if side < 0.0 else Vector3(p.z, p.y, p.x)

## Ein Körper aus Schnitt-Schleifen gleicher Punktzahl, jede geschlossen; ring = auch letzte an erste.
func _sweep(host: Node3D, part: String, loops: Array, material: Material, ring: bool) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var count: int = (loops[0] as PackedVector3Array).size()
	var centers: Array[Vector3] = []
	for j in count:
		var c := Vector3.ZERO
		for loop in loops:
			c += (loop as PackedVector3Array)[j]
		centers.append(c / loops.size())
	var axis := Vector3.ZERO
	for c in centers:
		axis += c
	axis /= count
	var spans := loops.size() if ring else loops.size() - 1
	for i in spans:
		var a: PackedVector3Array = loops[i]
		var b: PackedVector3Array = loops[(i + 1) % loops.size()]
		for j in count:
			var k := (j + 1) % count
			var inside := (centers[j] + centers[k]) * 0.5 if ring else axis
			_quad(st, i + 1, inside, [a[j], a[k], b[k], b[j]])
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.name = part
	mi.mesh = st.commit()
	mi.material_override = material
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	host.add_child(mi)

## Ein Rahmen um den Umriß: von Versatz d0 bis d1, in den Ebenen g0 bis g1.
func _section_frame(host: Node3D, part: String, d: Vector2, g: Vector2, side: float, material: Material) -> void:
	var poly := end_section()
	var inner := offset_section(poly, d.x)
	var outer := offset_section(poly, d.y)
	var loops := []
	for pair in [[inner, g.x], [outer, g.x], [outer, g.y], [inner, g.y]]:
		var loop := PackedVector3Array()
		for c in pair[0]:
			loop.append(plane_point(c, pair[1], side))
		loops.append(loop)
	_sweep(host, part, loops, material, true)

## Ein Quader in Wand-Koordinaten (x vor der Wand, y Höhe, z längs der Wand).
func _wall_box(host: Node3D, part: String, lo: Vector3, hi: Vector3, side: float, material: Material) -> void:
	_solid(host, part, func(u: float, v: float, l: float) -> Vector3:
		return wall_point(Vector3(lerpf(lo.x, hi.x, l), lerpf(lo.y, hi.y, v), lerpf(lo.z, hi.z, u)), side),
		Rect2(0.0, 0.0, 1.0, 1.0), Vector2(0.0, 1.0), material)

## Der Übergang vom Gehäuse in die Säule: Hohlkehle, Lichtring, Goldrand und der Säulenfuß.
func _build_junction(host: Node3D, side: float, gold: Material, leather: Material) -> void:
	var node := Node3D.new()
	node.name = "Uebergang" + ("Links" if side < 0.0 else "Rechts")
	host.add_child(node)
	var amber := lamp(AMBER, 1.2, Vector3(0.3, 0.0, 0.0))
	var poly := end_section()
	var loops := []
	var steps := 10
	for i in steps + 1:
		var dist := FLARE_REACH * (1.0 - float(i) / steps)
		var loop := PackedVector3Array()
		for c in offset_section(poly, flare_grow(dist)):
			loop.append(plane_point(c, WALL_GAP + dist, side))
		loops.append(loop)
	_sweep(node, "Hohlkehle", loops, leather, false)
	var r := FLARE_RADIUS
	_section_frame(node, "KehlenRand", Vector2(r - 0.02, r + 0.14), Vector2(WALL_GAP + 0.04, WALL_GAP - 0.25), side, gold)
	var ring_at := 0.42
	var ring := flare_grow(ring_at) + 0.015
	_section_frame(node, "KehlenLicht", Vector2(ring - 0.01, ring + 0.03), Vector2(WALL_GAP + ring_at + 0.05, WALL_GAP + ring_at - 0.05), side, amber)
	# Der Säulenfuß: säulenbreiter Block bis PLINTH_TOP, davor der Flügel im Umriß des Gehäuses.
	var grow := r + PLINTH_GROW
	var wing := offset_section(poly, grow)
	var front := WALL_GAP
	_sweep(node, "Saeulenfuss", [_plane_loop(wing, front, side), _plane_loop(wing, -0.05, side)], leather, false)
	_cap(node, "Saeulenfuss", wing, front, side, leather)
	_wall_box(node, "Saeulenfuss", Vector3(-front, 0.0, PILLAR_Z.x), Vector3(0.05, PLINTH_TOP, PILLAR_Z.y), side, leather)
	_section_frame(node, "FussKante", Vector2(grow - 0.06, grow + 0.02), Vector2(front + 0.02, front - 0.1), side, gold)
	_wall_box(node, "FussKappe", Vector3(-front - 0.1, PLINTH_TOP, PILLAR_Z.x - 0.1),
		Vector3(0.05, PLINTH_TOP + PLINTH_CAP, PILLAR_Z.y + 0.1), side, gold)
	_wall_box(node, "FussLicht", Vector3(-front - 0.02, PLINTH_TOP - 0.08, PILLAR_Z.x - 0.02),
		Vector3(0.05, PLINTH_TOP - 0.03, PILLAR_Z.y + 0.02), side, amber)
	_wall_box(node, "FussSockel", Vector3(-front - 0.06, 0.0, PILLAR_Z.x - 0.06),
		Vector3(0.05, 0.12, PILLAR_Z.y + 0.06), side, gold)

## Wie weit die Hohlkehle dist vor der Säule über den Umriß hinaus wächst (Viertelkreis).
static func flare_grow(dist: float) -> float:
	var r := FLARE_RADIUS
	return 0.02 + r - sqrt(maxf(r * r - pow(maxf(r - dist, 0.0), 2.0), 0.0))

func _plane_loop(poly: PackedVector2Array, gap: float, side: float) -> PackedVector3Array:
	var loop := PackedVector3Array()
	for c in poly:
		loop.append(plane_point(c, gap, side))
	return loop

## Die Stirnfläche eines Umrisses in der Ebene gap, zum Spieler gewandt.
func _cap(host: Node3D, part: String, poly: PackedVector2Array, gap: float, side: float, material: Material) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var behind := wall_point(Vector3(10.0, 0.0, 0.0), side)
	var tris := Geometry2D.triangulate_polygon(poly)
	for t in range(0, tris.size(), 3):
		var q := [plane_point(poly[tris[t]], gap, side), plane_point(poly[tris[t + 1]], gap, side),
			plane_point(poly[tris[t + 2]], gap, side)]
		var a: Vector3 = q[0]
		var b: Vector3 = q[1]
		var c: Vector3 = q[2]
		var center := (a + b + c) / 3.0
		if (b - a).cross(c - a).dot(center - (center + (behind - center).normalized())) > 0.0:
			var tmp := b
			b = c
			c = tmp
		for p in [a, b, c]:
			st.add_vertex(p)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.name = part + "Stirn"
	mi.mesh = st.commit()
	mi.material_override = material
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	host.add_child(mi)

## Ein geschlossener Körper über point(u, v, l) für u, v im Rechteck und l zwischen depth.x..y.
func _solid(host: Node3D, part: String, point: Callable, area: Rect2, depth: Vector2, material: Material) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var u0 := area.position.x
	var u1 := area.end.x
	var v0 := area.position.y
	var v1 := area.end.y
	var l0 := depth.x
	var l1 := depth.y
	var vm := (v0 + v1) * 0.5
	var lm := (l0 + l1) * 0.5
	for i in SCREEN_STEPS:
		var a := lerpf(u0, u1, float(i) / SCREEN_STEPS)
		var b := lerpf(u0, u1, float(i + 1) / SCREEN_STEPS)
		var core: Vector3 = point.call((a + b) * 0.5, vm, lm)
		_quad(st, 1, core, [point.call(a, v0, l1), point.call(b, v0, l1), point.call(b, v1, l1), point.call(a, v1, l1)])
		_quad(st, 2, core, [point.call(a, v0, l0), point.call(b, v0, l0), point.call(b, v1, l0), point.call(a, v1, l0)])
		_quad(st, 3, core, [point.call(a, v0, l0), point.call(b, v0, l0), point.call(b, v0, l1), point.call(a, v0, l1)])
		_quad(st, 4, core, [point.call(a, v1, l0), point.call(b, v1, l0), point.call(b, v1, l1), point.call(a, v1, l1)])
	var center: Vector3 = point.call((u0 + u1) * 0.5, vm, lm)
	for u in [u0, u1]:
		_quad(st, 5 if u == u0 else 6, center,
			[point.call(u, v0, l0), point.call(u, v1, l0), point.call(u, v1, l1), point.call(u, v0, l1)])
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.name = part
	mi.mesh = st.commit()
	mi.material_override = material
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	host.add_child(mi)

## Ein Viereck, so gewendet, daß es von inside weg zeigt (Godot: im Uhrzeigersinn vorn).
static func _quad(st: SurfaceTool, group: int, inside: Vector3, q: Array) -> void:
	var a: Vector3 = q[0]
	var b: Vector3 = q[1]
	var c: Vector3 = q[2]
	var d: Vector3 = q[3]
	var outward := (a + b + c + d) * 0.25 - inside
	if (b - a).cross(c - a).dot(outward) > 0.0:
		var t := b
		b = d
		d = t
	st.set_smooth_group(group)
	for p in [a, b, c, a, c, d]:
		st.add_vertex(p)

func _rod(host: Node3D, part: String, from: Vector3, to: Vector3, radius: float, material: Material) -> void:
	var mi := MeshInstance3D.new()
	mi.name = part
	var cyl := CylinderMesh.new()
	cyl.top_radius = radius
	cyl.bottom_radius = radius
	cyl.height = from.distance_to(to)
	cyl.radial_segments = 16
	mi.mesh = cyl
	var up := (to - from).normalized()
	var side := up.cross(Vector3.FORWARD if absf(up.dot(Vector3.FORWARD)) < 0.9 else Vector3.RIGHT).normalized()
	mi.transform = Transform3D(Basis(side, up, side.cross(up)), (from + to) * 0.5)
	mi.material_override = material
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	host.add_child(mi)

## Das Band zwischen den Höhenanteilen v0..v1 (0 = Fuß, 1 = Oberkante), um lift nach außen versetzt.
func _band_mesh(v0: float, v1: float, lift: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in SCREEN_STEPS:
		var u0 := float(i) / SCREEN_STEPS
		var u1 := float(i + 1) / SCREEN_STEPS
		var quad := [[u0, v0], [u1, v0], [u1, v1], [u0, v0], [u1, v1], [u0, v1]]
		for c in quad:
			st.set_uv(Vector2(c[0], 1.0 - clampf(c[1], 0.0, 1.0)))
			st.add_vertex(screen_point(c[0], c[1], lift))
	st.generate_normals()
	return st.commit()

## Lokaler Punkt des Schirms: u 0..1 von Bild-links nach Bild-rechts, v 0..1 vom Fuß nach oben.
static func screen_point(u: float, v: float, lift := 0.0) -> Vector3:
	var phi := (u - 0.5) * deg_to_rad(SCREEN_SPAN)
	var dir := (OUT * cos(phi) + ROW * sin(phi)).normalized()
	var lean := deg_to_rad(SCREEN_LEAN)
	var h := v * SCREEN_HEIGHT
	var out := dir * (SCREEN_RADIUS - sin(lean) * h) + (dir * cos(lean) + Vector3.UP * sin(lean)) * lift
	return RING_AT + out + Vector3.UP * (SCREEN_BASE + cos(lean) * h)

## Wo ein Strahl (Welt) den Schirm trifft, als UV (0..1, oben = 0); (-1, -1) = vorbei.
func screen_uv(origin: Vector3, dir: Vector3) -> Vector2:
	var inv := global_transform.affine_inverse()
	var o := inv * origin
	var d := inv.basis * dir
	var k := tan(deg_to_rad(SCREEN_LEAN))
	var q := Vector2(o.x - RING_AT.x, o.z - RING_AT.z)
	var w := Vector2(d.x, d.z)
	var a := SCREEN_RADIUS - k * (o.y - SCREEN_BASE)
	var b := -k * d.y
	var qa := w.dot(w) - b * b
	var qb := 2.0 * (q.dot(w) - a * b)
	var qc := q.dot(q) - a * a
	var hits: Array[float] = []
	if absf(qa) < 0.000001:
		if absf(qb) > 0.000001:
			hits.append(-qc / qb)
	else:
		var disc := qb * qb - 4.0 * qa * qc
		if disc < 0.0:
			return Vector2(-1, -1)
		hits.append((-qb - sqrt(disc)) / (2.0 * qa))
		hits.append((-qb + sqrt(disc)) / (2.0 * qa))
		hits.sort()
	var top := cos(deg_to_rad(SCREEN_LEAN)) * SCREEN_HEIGHT
	for t in hits:
		if t <= 0.0:
			continue
		var p := o + d * t
		var rise := p.y - SCREEN_BASE
		if rise < 0.0 or rise > top:
			continue
		var rel := p - RING_AT
		var phi := atan2(rel.dot(ROW), rel.dot(OUT))
		var u := 0.5 + phi / deg_to_rad(SCREEN_SPAN)
		if u < 0.0 or u > 1.0:
			continue
		return Vector2(u, 1.0 - rise / top)
	return Vector2(-1, -1)

## Die zwei Blätter-Tasten links und rechts der Laufschrift, eingelassen in die Schräge.
func _build_arrows() -> void:
	for side in 2:
		var sign := -1.0 if side == 0 else 1.0
		var key := MeshInstance3D.new()
		key.name = "Blaettern%d" % side
		var box := BoxMesh.new()
		box.size = Vector3(ARROW_HALF.x * 2.0, ARROW_TOP, ARROW_HALF.y * 2.0)
		key.mesh = box
		var phi := deg_to_rad(ARROW_DEG) * sign
		var n := desk_normal(phi)
		var across := (-OUT * sin(phi) + ROW * cos(phi)).normalized()
		key.basis = Basis(across, n, across.cross(n))
		key.position = desk_point(phi, 0.5, ARROW_TOP * 0.5 - 0.06)
		key.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(key)
		var collar := MeshInstance3D.new()
		collar.name = "Fassung"
		var ring := BoxMesh.new()
		ring.size = Vector3(ARROW_HALF.x * 2.0 + 0.2, 0.1, ARROW_HALF.y * 2.0 + 0.2)
		collar.mesh = ring
		collar.position = Vector3(0.0, -ARROW_TOP * 0.5 + 0.08, 0.0)
		collar.material_override = material_for("Tisch_Gold")
		key.add_child(collar)
		var glyph := _flat_label("Pfeil", 110, 0.01)
		glyph.text = "◀" if side == 0 else "▶"
		glyph.basis = Basis(Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(0, 1, 0))
		glyph.position = Vector3(0.0, ARROW_TOP * 0.5 + 0.02, 0.0)
		glyph.modulate = Color(0.1, 0.07, 0.03)
		key.add_child(glyph)
		_arrows.append(key)
		_write_arrow(side)

## Die Titel der Songs (Platz i = Song i); Plätze ohne Song bleiben dunkel und taub.
func set_tracks(names: Array[String]) -> void:
	_names = names.duplicate()
	_covers.clear()
	for title in _names:
		_covers.append(cover_of(title))
	if _model == null:
		return
	var colors: Array[Color] = []
	for k in _names.size():
		colors.append(song_color(k))
	_screen.set_songs(_names, _covers, colors)
	_spread_songs()
	for k in SLOTS:
		_write_disc(_discs[k], k)
		if _records[k] != null:
			_records[k].visible = k != _playing and k < _names.size()
	_write_arrows()
	_write_plaque()
	_redraw()

## Welcher Trommel-Platz welchem Song gehört: n Songs in gleichen Abständen, der Rest bleibt leer.
static func spread(songs: int) -> Array[int]:
	var out: Array[int] = []
	var n := clampi(songs, 0, SLOTS)
	for k in n:
		out.append(roundi(float(k) * SLOTS / n) % SLOTS)
	for p in SLOTS:
		if not out.has(p):
			out.append(p)
	return out

func _spread_songs() -> void:
	var places := spread(_names.size())
	if places == _places:
		return
	if _changer != null:
		_changer.settle()
	var records: Array[Node3D] = []
	var discs: Array[MeshInstance3D] = []
	records.resize(SLOTS)
	discs.resize(SLOTS)
	for k in SLOTS:
		var was := _places.find(places[k])
		records[k] = _records[was]
		discs[k] = _discs[was]
	_places = places
	_records = records
	_discs = discs
	if _changer != null:
		_changer.set_places(_records, _discs, _places)
		_drum_angle = _changer.drum_angle()

## Die Platte eines Songs in der Trommel.
func record_of(slot: int) -> Node3D:
	return _records[slot]

## Die Messing-Halter: jeder Platz trägt einen, leer oder besetzt.
func _build_cradles() -> void:
	if _drum == null:
		return
	for k in _records.size():
		var record := _records[k]
		if record == null or _discs[k] == null:
			continue
		var at := _drum.to_local(_discs[k].global_position)
		var out := Vector3(at.x, 0.0, at.z).normalized()
		var points := PackedVector3Array()
		for i in 25:
			var a := deg_to_rad(lerpf(-CRADLE_HALF, CRADLE_HALF, i / 24.0))
			points.append(at + (out * sin(a) - Vector3.UP * cos(a)) * CRADLE_RADIUS)
		var cradle := MeshInstance3D.new()
		cradle.name = "Halter%d" % k
		cradle.mesh = JukeboxLight.tube_mesh(points, CRADLE_WIRE, 8)
		cradle.material_override = material_for("Tisch_Gold")
		cradle.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_drum.add_child(cradle)

## Baß, Mitten, Höhen der Musik: das Licht der Kathedrale geht mit.
func set_levels(levels: Vector3) -> void:
	if _light != null:
		_light.set_levels(levels)

## Die abgeschalteten Songs; schreibt nur den Wechsel.
func set_disabled(off: Array[int]) -> void:
	if off == _disabled:
		return
	_disabled = off.duplicate()
	if _screen != null:
		_screen.set_disabled(_disabled)
		_redraw()
	_write_plaque()

## Die Spielreihenfolge (order[p] = Song auf Platz p); schreibt nur den Wechsel.
func set_order(order: Array[int]) -> void:
	if order == _order:
		return
	_order = order.duplicate()
	if _screen != null:
		_screen.set_order(_order)
		_redraw()

## Ein gezogenes Cover folgt dem Schirmpixel at; slot -1 = keins.
func set_drag(slot: int, at: Vector2) -> void:
	if _screen == null:
		return
	var was := _screen.dragging()
	if _screen.set_drag(slot, at):
		_redraw()
	if was != slot:
		_write_plaque()

func is_on(slot: int) -> bool:
	return slot < _names.size() and not _disabled.has(slot)

func track_count() -> int:
	return _names.size()

func playing() -> int:
	return _playing

func hover() -> Vector2i:
	return _hover

## Der EINE Schreiber: der Wechsler holt den Song auf den Teller (hart = sofort dort).
func set_playing(index: int, playing_now := true, hard := false) -> void:
	if _changer != null:
		_changer.set_spinning(playing_now and index >= 0)
		_light.set_turning(playing_now and index >= 0)
	if index == _playing or _model == null:
		return
	_playing = index
	if index >= 0 and _changer != null:
		_drum_angle = _changer.drum_angle_for(index)
	_screen.set_playing(index)
	_redraw()
	_write_arrows()
	_write_plaque()
	# Die Trommel faßt SLOTS Platten; ein Song dahinter spielt ohne Wechsel.
	if _changer != null and index < SLOTS:
		_changer.request(index, hard)

## Ob der Wechsler gerade Platten tauscht.
func changing() -> bool:
	return _changer != null and _changer.busy()

## Der Song auf dem Teller (während eines Wechsels der alte, dann keiner, dann der neue).
func on_platter() -> int:
	return _changer.on_platter() if _changer != null else _playing

## Wie weit der laufende Song ist (0..1): die Nadel folgt ihm von außen nach innen.
func set_progress(share: float) -> void:
	if _changer != null:
		_changer.set_progress(share)

func settle() -> void:
	if _changer != null:
		_changer.settle()
		_sync_light()
		_light.settle()
	if _screen != null:
		_screen.settle()
		_redraw()

## Blättert den Schirm um n Spalten; false = schon am Rand.
func scroll(n: int) -> bool:
	if _screen == null or not _screen.scroll_by(n):
		return false
	sound.emit(&"juke_grip", 1.5)
	_write_arrows()
	_write_plaque()
	return true

func scroll_target() -> int:
	return _screen.scroll_target() if _screen != null else 0

func screen_view() -> JukeboxScreenView:
	return _screen

func _process(delta: float) -> void:
	if _screen != null and _screen.advance(delta):
		_redraw()
	if _changer != null:
		_sync_light()

## Das Licht folgt dem Teller: gedämpft, bis die Nadel liegt, der Schacht in der Songfarbe.
func _sync_light() -> void:
	_light.set_dimmed(_changer.busy())
	_light.set_song(_changer.on_platter())

func light_view() -> JukeboxLight:
	return _light

## Das Bild des Schirms neu malen (er rendert nur auf Bestellung).
func _redraw() -> void:
	if _screen_port != null:
		_screen.queue_redraw()
		_screen_port.render_target_update_mode = SubViewport.UPDATE_ONCE

## Das Cover eines Songs nach seinem Titel („Neon Lounge“ → neon_lounge.png); null = keins.
static func cover_of(title: String) -> Texture2D:
	var path := COVER_DIR + title.to_lower().replace(" ", "_") + ".png"
	return load(path) as Texture2D if ResourceLoader.exists(path) else null

func cover(slot: int) -> Texture2D:
	return _covers[slot] if slot >= 0 and slot < _covers.size() else null

## Ersetzt die Blender-Scheiben unter einer Platte durch die gerechnete: gleiche Lage, gleiches Maß.
func _build_disc(host: Node3D) -> MeshInstance3D:
	if host == null:
		return null
	var box := AABB()
	var first := true
	for child in host.get_children():
		if child is MeshInstance3D:
			var mi := child as MeshInstance3D
			var b := mi.transform * mi.get_aabb()
			box = b if first else box.merge(b)
			first = false
			mi.visible = false
	if first:
		return null
	var size := box.size
	var axis := 0 if size.x <= size.y and size.x <= size.z else (1 if size.y <= size.z else 2)
	var cyl := CylinderMesh.new()
	cyl.top_radius = maxf(size[(axis + 1) % 3], size[(axis + 2) % 3]) * 0.5
	cyl.bottom_radius = cyl.top_radius
	cyl.height = size[axis]
	cyl.radial_segments = RECORD_SEGMENTS
	cyl.rings = 1
	var disc := MeshInstance3D.new()
	disc.name = "Scheibe"
	disc.mesh = cyl
	disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var up := Vector3.ZERO
	up[axis] = 1.0
	var side := Vector3.ZERO
	side[(axis + 1) % 3] = 1.0
	disc.transform = Transform3D(Basis(side, up, side.cross(up)).orthonormalized(), box.get_center())
	var m := ShaderMaterial.new()
	m.shader = VINYL_SHADER
	JukeboxLight.share(m)
	m.set_shader_parameter("radius", cyl.top_radius)
	disc.material_override = m
	host.add_child(disc)
	return disc

## Etikett einer Platte: das Cover ihres Songs, sonst die Songfarbe; ohne Song gedämpft.
func _write_disc(disc: MeshInstance3D, slot: int) -> void:
	if disc == null or slot < 0:
		return
	var m := disc.material_override as ShaderMaterial
	var art := cover(slot)
	m.set_shader_parameter("has_cover", art != null)
	if art != null:
		m.set_shader_parameter("cover", art)
	m.set_shader_parameter("label_color", song_color(slot))
	m.set_shader_parameter("level", 1.0 if slot < _names.size() else 0.45)

func disc_cover(slot: int) -> Texture2D:
	var disc := _discs[slot] if slot < _discs.size() else null
	if disc == null:
		return null
	var m := disc.material_override as ShaderMaterial
	return m.get_shader_parameter("cover") if m.get_shader_parameter("has_cover") else null

func drum_angle() -> float:
	return _drum_angle

func record_shown(slot: int) -> bool:
	return _records[slot] != null and _records[slot].visible

## Pixel des Schirmbilds unter dem Strahl; (-1, -1) = vorbei.
func screen_pixel(origin: Vector3, dir: Vector3) -> Vector2:
	var uv := screen_uv(origin, dir)
	return uv * Vector2(JukeboxScreenView.SIZE) if uv.x >= 0.0 else Vector2(-1, -1)

## Was unter dem Strahl liegt: (Art, Song) - Lampe oder Cover, oder eine Blätter-Taste (Song -1).
func pick(origin: Vector3, dir: Vector3) -> Vector2i:
	for side in _arrows.size():
		if _hits_box(_arrows[side], ARROW_TOP * 0.5, ARROW_HALF, origin, dir):
			return Vector2i(KIND_PREV if side == 0 else KIND_NEXT, -1)
	if _screen == null:
		return Vector2i(KIND_NONE, -1)
	var px := screen_pixel(origin, dir)
	return _screen.hit(px) if px.x >= 0.0 else Vector2i(KIND_NONE, -1)

## Trifft der Strahl die Oberseite (Höhe top über dem Knoten) im lokalen Rechteck ±half (x, z)?
static func _hits_box(node: Node3D, top: float, half: Vector2, origin: Vector3, dir: Vector3) -> bool:
	var inv := node.global_transform.affine_inverse()
	var o := inv * origin
	var d := inv.basis * dir
	if absf(d.y) < 0.0001:
		return false
	var t := (top - o.y) / d.y
	if t <= 0.0:
		return false
	var hit := o + d * t
	return absf(hit.x) <= half.x and absf(hit.z) <= half.y

## Der EINE Schreiber des Zeigers: der Schirm hebt Lampe bzw. Cover hervor, das Schild spricht.
func set_hover(target: Vector2i) -> void:
	if target == _hover:
		return
	_hover = target
	if _screen != null:
		_screen.set_hover(target if target.x == KIND_LAMP or target.x == KIND_COVER else Vector2i(KIND_NONE, -1))
		_redraw()
	_write_arrows()
	_write_plaque()

func can_scroll(side: int) -> bool:
	if _screen == null:
		return false
	return _screen.scroll_target() > 0 if side == 0 else _screen.scroll_target() < _screen.max_scroll()

func _write_arrows() -> void:
	for side in _arrows.size():
		_write_arrow(side)

## Taste: golden, wenn sie blättern kann, unter dem Zeiger heller, sonst fast dunkel.
func _write_arrow(side: int) -> void:
	var hovered_now := _hover.x == (KIND_PREV if side == 0 else KIND_NEXT)
	var level := ARROW_OFF
	if can_scroll(side):
		level = ARROW_HOVER if hovered_now else ARROW_ON
	_arrows[side].material_override = key_light(TableBodyView.GOLD, level)

func _write_plaque() -> void:
	if _plaque == null:
		return
	var k := _hover.y
	var text := ""
	var accent := false
	match _hover.x:
		KIND_LAMP when k < _names.size():
			text = "%s\n%s" % [_names[k].to_upper(), "AN · KLICK SCHALTET AUS" if is_on(k) else "AUS · KLICK SCHALTET AN"]
		KIND_PREV, KIND_NEXT:
			text = "%s\n%s" % ["ZURÜCK" if _hover.x == KIND_PREV else "WEITER", _range_text()]
		KIND_COVER when _screen != null and _screen.dragging() >= 0 and k != _screen.dragging():
			text = "%s\nTAUSCHT MIT %s" % [_names[_screen.dragging()].to_upper(), _names[k].to_upper()]
		KIND_COVER when k < _names.size():
			text = "%s\n%s" % [_names[k].to_upper(), "LÄUFT · ZIEHEN TAUSCHT" if k == _playing else ("KLICK SPIELT · ZIEHEN TAUSCHT" if is_on(k) else "AUS · ZIEHEN TAUSCHT")]
		_:
			accent = true
			if _playing >= 0 and _playing < _names.size():
				text = "%s\n%d VON %d SONGS AN" % [_names[_playing].to_upper(), _names.size() - _disabled.size(), _names.size()]
	if text == _plaque.text and _plaque.modulate == (Color(1.0, 0.85, 0.55) if accent else Color(0.8, 0.8, 0.88)):
		return
	_plaque.text = text
	_plaque.modulate = Color(1.0, 0.85, 0.55) if accent else Color(0.8, 0.8, 0.88)
	_ticker_port.render_target_update_mode = SubViewport.UPDATE_ONCE

## Welche Songs der Schirm zeigt: „SONGS 1–18 VON 24“.
func _range_text() -> String:
	var n := _names.size()
	var first := scroll_target()
	var last := mini(n, first + JukeboxScreenView.visible_columns())
	return "SONGS %d–%d VON %d" % [mini(first + 1, n), last, n]

func plaque_text() -> String:
	return _plaque.text if _plaque != null else ""

## Grundriß samt Höhe in Welt, für Klickzone und Station.
func bounds() -> AABB:
	var box := AABB()
	var first := true
	for node in find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		var b := mi.global_transform * mi.get_aabb()
		box = b if first else box.merge(b)
		first = false
	return box

## Die Bühne vor der Nische: Mitte und halbe Ausmaße (Welt-Z, Welt-X) für die Station.
func stage_frame() -> Array:
	var near := to_global(RING_AT + Vector3(-1.0, 0.0, -1.0).normalized() * STAGE_SHIFT)
	return [near, Vector2(STAGE_HALF, STAGE_HALF)]

## Lage der Station-Kamera in Welt (Blick = -Z der Basis).
func station_eye() -> Transform3D:
	var pitch := deg_to_rad(EYE_PITCH)
	var forward := (-OUT * cos(pitch) + Vector3.DOWN * sin(pitch)).normalized()
	var focus := to_global(RING_AT + OUT * EYE_SHIFT + Vector3.UP * EYE_HEIGHT)
	var eye := focus - forward * EYE_DISTANCE
	return Transform3D(Basis.looking_at(forward, Vector3.UP), eye)
