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
## Dieselben Farben wie ja.SONGS im Blender-Entwurf: Taste, Karte und Etikett je Platz.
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
## Das Schild vor dem Bühnenrand nennt den Song (bzw. was der Zeiger trifft).
const PLAQUE_OUT := 14.2
## Die Platten sind code-gebaut (die Blender-Scheiben lasen klumpig): Rillen, Glanz und Cover im Shader.
const VINYL_SHADER := preload("res://assets/shaders/vinyl_record.gdshader")
const COVER_DIR := "res://assets/textures/jukebox/"
const RECORD_SEGMENTS := 96
## Der COVER-SCHIRM: ein Kegelband um die Ringmitte, nach hinten geneigt, über SCREEN_SPAN.
const SCREEN_RADIUS := 12.47
const SCREEN_SPAN := 130.0
const SCREEN_HEIGHT := 5.4
const SCREEN_LEAN := 28.0
const SCREEN_BASE := 0.25
const SCREEN_STEPS := 48
const RIM_WIDE := 0.14
## Die Blätter-Tasten neben dem Schild: halbe Fläche (Zeile, Diagonale), Höhe der Oberseite.
const ARROW_OUT := 14.47
const ARROW_SIDE := 6.5
const ARROW_HALF := Vector2(0.8, 0.6)
const ARROW_TOP := 0.3
const ARROW_ON := 0.6
const ARROW_HOVER := 0.95
const ARROW_OFF := 0.12
const SCROLL_STEP := 1
const PLAQUE_FONT := 80
const PLAQUE_PIXEL := 0.01

## Die Station: Mitte so weit vor der Ringmitte, halbe Ausmaße samt Platz für die hohe Front.
const STAGE_SHIFT := 5.0
const STAGE_HALF := 19.0
## Die Kamera der Station blickt die Front GERADE an: längs der Diagonale zur Ecke, um
## EYE_PITCH geneigt, auf einen Punkt EYE_SHIFT vor der Ringmitte in EYE_HEIGHT Höhe.
const EYE_PITCH := 38.0
const EYE_DISTANCE := 17.0
const EYE_SHIFT := 5.5
const EYE_HEIGHT := 2.2

static var _materials := {}

var _model: Node3D
var _drum: Node3D
var _record: Node3D
var _records: Array[Node3D] = []
var _plaque: Label3D
var _names: Array[String] = []
var _playing := -1
var _hover := Vector2i(KIND_NONE, -1)
var _disabled: Array[int] = []
var _drum_angle := 0.0
var _changer: JukeboxChanger
var _discs: Array[MeshInstance3D] = []
var _playing_disc: MeshInstance3D
var _screen: JukeboxScreenView
var _screen_port: SubViewport
var _arrows: Array[MeshInstance3D] = []
var _covers: Array[Texture2D] = []

func _ready() -> void:
	var scene := load(SCENE) as PackedScene
	if scene == null:
		return
	_model = scene.instantiate() as Node3D
	_model.name = "Modell"
	# glTF legt Blender-XY als (x, -y) ab; die Vierteldrehung macht daraus Bild-oben/Bild-rechts.
	_model.rotation = Vector3(0.0, -PI * 0.5, 0.0)
	add_child(_model)
	_dress(_model)
	_drum = _model.find_child("Trommel", true, false) as Node3D
	_record = _model.find_child("Laeuft", true, false) as Node3D
	_playing_disc = _build_disc(_record)
	for k in SLOTS:
		_records.append(_model.find_child("Platte%d" % k, true, false) as Node3D)
		_discs.append(_build_disc(_records[k]))
		# Lichter und Karten des alten Bühnenrands sind vom Cover-Schirm abgelöst.
		for old in ["Taste%d" % k, "Wahl%d" % k]:
			var node := _model.find_child(old, true, false) as Node3D
			if node != null:
				node.visible = false
	_build_plaque()
	_build_screen()
	_build_arrows()
	_changer = JukeboxChanger.new()
	_changer.name = "Wechsler"
	add_child(_changer)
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
		m = light(c, clampf(float(parts[4]) / 4.0, 0.3, 0.9))
	else:
		match blender_name:
			"Tisch_Gold":
				m = body(TableBodyView.GOLD, 0.8)
			"Tisch_Leder":
				m = body(TableBodyView.LEATHER, 0.4, TableBodyView.STYLE_QUILT)
			"Tisch_Rauch":
				m = body(TableBodyView.SMOKE, 0.5, TableBodyView.STYLE_PYRAMID)
			"Tisch_Lack":
				m = body(TableBodyView.LACQUER, 0.95)
			"Chrom":
				m = body(Color(0.55, 0.56, 0.6), 0.9)
			"Vinyl":
				m = body(Color(0.015, 0.015, 0.02), 0.9)
			"Rille":
				m = body(Color(0.07, 0.07, 0.08), 0.5)
			"Buehne":
				m = body(Color(0.012, 0.01, 0.018), 0.8)
			"Glas":
				var glass := StandardMaterial3D.new()
				glass.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
				glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				glass.albedo_color = Color(0.6, 0.75, 0.95, 0.12)
				m = glass
			_:
				m = body(TableBodyView.DARK, 0.3)
	_materials[blender_name] = m
	return m

static func body(color: Color, gloss := 0.25, style := TableBodyView.STYLE_PLAIN) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = TableBodyView.SHADER
	m.set_shader_parameter("tint", color)
	m.set_shader_parameter("gloss", gloss)
	m.set_shader_parameter("style", style)
	return m

static func light(color: Color, level: float) -> ShaderMaterial:
	var m := body(color * level, 0.0)
	m.set_shader_parameter("glow", 1.0)
	return m

static func song_color(slot: int) -> Color:
	return SONG_COLORS[posmod(slot, SONG_COLORS.size())]

## Lokale Lage eines Blender-Punkts (XY = Bild-rechts/Bild-oben, Z = Höhe).
static func from_blender(v: Vector3) -> Vector3:
	return Vector3(v.y, v.z, v.x)

func _build_plaque() -> void:
	_plaque = _flat_label("Schild", PLAQUE_FONT, PLAQUE_PIXEL)
	_plaque.basis = _row_basis()
	_plaque.position = RING_AT + OUT * PLAQUE_OUT + Vector3(0.0, 0.08, 0.0)
	add_child(_plaque)

## Lage einer Zeile vor dem Bühnenrand: liest quer zur Diagonale, Bild-oben ist hinten.
static func _row_basis() -> Basis:
	return Basis(ROW, -OUT, Vector3.UP)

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
	# Goldkanten oben und unten, eine Spur vor dem Bild.
	var share := RIM_WIDE / SCREEN_HEIGHT
	for edge in [[-share * 0.5, share * 0.5], [1.0 - share * 0.5, 1.0 + share * 0.5]]:
		var rim := MeshInstance3D.new()
		rim.name = "Schirmkante"
		rim.mesh = _band_mesh(edge[0], edge[1], 0.03)
		rim.material_override = body(TableBodyView.GOLD, 0.8)
		rim.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(rim)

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

## Die zwei Blätter-Tasten links und rechts vom Schild.
func _build_arrows() -> void:
	for side in 2:
		var sign := -1.0 if side == 0 else 1.0
		var key := MeshInstance3D.new()
		key.name = "Blaettern%d" % side
		var box := BoxMesh.new()
		box.size = Vector3(ARROW_HALF.x * 2.0, ARROW_TOP, ARROW_HALF.y * 2.0)
		key.mesh = box
		key.basis = Basis(ROW, Vector3.UP, ROW.cross(Vector3.UP))
		key.position = RING_AT + OUT * ARROW_OUT + ROW * sign * ARROW_SIDE + Vector3.UP * ARROW_TOP * 0.5
		key.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(key)
		var glyph := _flat_label("Pfeil", 120, 0.01)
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
	for k in SLOTS:
		_write_disc(_discs[k], k)
		if _records[k] != null:
			_records[k].visible = k != _playing
	_write_arrows()
	_write_plaque()
	_redraw()

## Die abgeschalteten Songs; schreibt nur den Wechsel.
func set_disabled(off: Array[int]) -> void:
	if off == _disabled:
		return
	_disabled = off.duplicate()
	if _screen != null:
		_screen.set_disabled(_disabled)
		_redraw()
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
	var y := node.global_position.y + top
	if absf(dir.y) < 0.0001:
		return false
	var t := (y - origin.y) / dir.y
	if t <= 0.0:
		return false
	var local := node.global_transform.affine_inverse() * (origin + dir * t)
	return absf(local.x) <= half.x and absf(local.z) <= half.y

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
	_arrows[side].material_override = light(TableBodyView.GOLD, level)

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
		KIND_COVER when k < _names.size():
			text = "%s\n%s" % [_names[k].to_upper(), "LÄUFT" if k == _playing else ("JETZT SPIELEN" if is_on(k) else "AUSGESCHALTET")]
		_:
			accent = true
			if _playing >= 0 and _playing < _names.size():
				text = "%s\n%d VON %d SONGS AN" % [_names[_playing].to_upper(), _names.size() - _disabled.size(), _names.size()]
	_plaque.text = text
	_plaque.modulate = Color(1.0, 0.85, 0.55) if accent else Color(0.8, 0.8, 0.88)

## Welche Songs der Schirm zeigt: „SONGS 1–18 VON 24“.
func _range_text() -> String:
	var n := _names.size()
	var rows := _screen.rows() if _screen != null else 1
	var first := scroll_target() * rows
	var last := mini(n, first + JukeboxScreenView.visible_columns() * rows)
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
