class_name JukeboxView
extends Node3D
## Die JUKEBOX in der Ecke oben rechts (Spieler-Wahl „Kathedrale“ 2026-12-04, Modell aus
## tools/blender_jukebox_export.py): sie IST die Ecke der Wanne. In der Nische liegt die TROMMEL
## mit je Song einer Platte, die laufende steht hoch auf dem Teller; die Song-Tasten liegen als
## Bühnenrand auf dem Tisch. Ursprung = die scharfe Innenecke, lokal +X Bild-oben, +Z Bild-rechts.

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
const KEY_RADIUS := 0.58
const KEY_LIFT := 0.12
const DRUM_TIME := 0.9
## Der Hüpfer der laufenden Platte, in Einheiten des Spielers (der steht 4-fach skaliert).
const HOP := 0.15
const SPIN := 1.6
## Leuchtkraft der Lichter: an, unter dem Zeiger, läuft, aus, ohne Song.
const KEY_REST := 0.55
const KEY_HOVER := 0.85
const KEY_PLAYING := 0.9
const KEY_OFF := 0.12
const KEY_EMPTY := 0.04
## Was der Zeiger trifft (pick): ein Licht schaltet seinen Song, eine Karte spielt ihn sofort.
const KIND_NONE := 0
const KIND_KEY := 1
const KIND_CARD := 2
## Die Diagonale zum Spieler und die Zeile quer dazu (liest von links nach rechts).
const OUT := Vector3(-0.70710678, 0.0, -0.70710678)
const ROW := Vector3(-0.70710678, 0.0, 0.70710678)
## Karten: Oberseite über dem Knoten und halbe Fläche (lokal x, z), dazu der Name darauf.
const CARD_TOP := 0.06
const CARD_HALF := Vector2(0.75, 0.6)
const CARD_FACE := Color(0.95, 0.9, 0.8)
const CARD_PLAYING := 0.75
const CARD_HOVER := 0.6
const CARD_FONT := 32
const CARD_PIXEL := 0.0042
const CARD_TEXT_WIDTH := 1.35
## Das Schild vor dem Bühnenrand nennt den Song (bzw. was der Zeiger trifft).
const PLAQUE_OUT := 14.2
## Die Platten sind code-gebaut (die Blender-Scheiben lasen klumpig): Rillen, Glanz und Cover im Shader.
const VINYL_SHADER := preload("res://assets/shaders/vinyl_record.gdshader")
const COVER_DIR := "res://assets/textures/jukebox/"
const RECORD_SEGMENTS := 96
## Das Cover auf der Karte: Kante und Mitte (lokal z, Bild-oben = zur Trommel); der Name darunter.
const CARD_COVER := 0.74
const CARD_COVER_Z := 0.17
const CARD_NAME_Z := -0.42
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
var _keys: Array[MeshInstance3D] = []
var _key_rest: Array[float] = []
var _cards: Array[Node3D] = []
var _plaque: Label3D
var _names: Array[String] = []
var _playing := -1
var _hover := Vector2i(KIND_NONE, -1)
var _disabled: Array[int] = []
var _card_names: Array[Label3D] = []
var _drum_angle := 0.0
var _drum_tween: Tween
var _hop_tween: Tween
var _spinning := false
var _record_rest := 0.0
var _discs: Array[MeshInstance3D] = []
var _playing_disc: MeshInstance3D
var _card_covers: Array[MeshInstance3D] = []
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
	if _record != null:
		_record_rest = _record.position.y
	_playing_disc = _build_disc(_record)
	for k in SLOTS:
		_records.append(_model.find_child("Platte%d" % k, true, false) as Node3D)
		_discs.append(_build_disc(_records[k]))
		var key := _model.find_child("Taste%d" % k, true, false) as MeshInstance3D
		_keys.append(key)
		_key_rest.append(key.position.y if key != null else 0.0)
		_cards.append(_model.find_child("Wahl%d" % k, true, false) as Node3D)
	_build_plaque()
	_build_card_names()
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

static func _dark_card() -> Material:
	return material_for("Karte_leer")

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

## Der Name jedes Songs auf seiner Karte, lesbar vom Spieler aus (oben = zur Trommel).
func _build_card_names() -> void:
	for k in SLOTS:
		var label := _flat_label("Name", CARD_FONT, CARD_PIXEL)
		label.basis = Basis(Vector3(-1, 0, 0), Vector3(0, 0, 1), Vector3(0, 1, 0))
		label.position = Vector3(0.0, CARD_TOP + 0.02, CARD_NAME_Z)
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.width = CARD_TEXT_WIDTH / CARD_PIXEL
		label.modulate = Color(0.08, 0.06, 0.05)
		var cover := MeshInstance3D.new()
		cover.name = "Cover"
		var quad := QuadMesh.new()
		quad.size = Vector2(CARD_COVER, CARD_COVER)
		cover.mesh = quad
		cover.basis = label.basis
		cover.position = Vector3(0.0, CARD_TOP + 0.015, CARD_COVER_Z)
		cover.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if _cards[k] != null:
			_cards[k].add_child(label)
			_cards[k].add_child(cover)
		_card_names.append(label)
		_card_covers.append(cover)

## Die Titel der Songs (Platz i = Song i); Plätze ohne Song bleiben dunkel und taub.
func set_tracks(names: Array[String]) -> void:
	_names = names.duplicate()
	_covers.clear()
	for title in _names:
		_covers.append(cover_of(title))
	if _keys.is_empty():
		return
	for k in SLOTS:
		_write_disc(_discs[k], k)
		_write_key(k)
		_write_card(k)
		if _records[k] != null:
			_records[k].visible = k != _playing
	_write_plaque()

## Die abgeschalteten Songs; schreibt nur den Wechsel.
func set_disabled(off: Array[int]) -> void:
	if off == _disabled:
		return
	_disabled = off.duplicate()
	for k in SLOTS:
		_write_key(k)
		_write_card(k)
	_write_plaque()

func is_on(slot: int) -> bool:
	return slot < _names.size() and not _disabled.has(slot)

func track_count() -> int:
	return _names.size()

func playing() -> int:
	return _playing

func hovered() -> int:
	return _hover.y if _hover.x == KIND_KEY else -1

func hover() -> Vector2i:
	return _hover

func card_name(slot: int) -> String:
	return _card_names[slot].text if slot < _card_names.size() else ""

## Der EINE Schreiber des laufenden Songs: Endzustand zuerst (Platte aus der Trommel, Etikett
## in Songfarbe, Trommel-Winkel), dann fährt die Trommel die Lücke nach vorn und die Platte hüpft.
func set_playing(index: int, playing_now := true, hard := false) -> void:
	_spinning = playing_now and index >= 0
	if index == _playing or _keys.is_empty():
		return
	_playing = index
	var target := -TAU * float(index) / SLOTS if index >= 0 else 0.0
	for k in SLOTS:
		if _records[k] != null:
			_records[k].visible = k != index
		_write_key(k)
	_write_disc(_playing_disc, index)
	_write_plaque()
	if _drum == null:
		return
	if _drum_tween != null and _drum_tween.is_valid():
		_drum_tween.kill()
	var from := _drum_angle
	_drum_angle = target
	# Der kürzere Weg: nie mehr als eine halbe Drehung.
	var delta := wrapf(target - from, -PI, PI)
	if hard or not is_inside_tree():
		_drum.rotation.y = target
		if _record != null:
			_record.position.y = _record_rest
		return
	_drum.rotation.y = from
	_drum_tween = create_tween()
	_drum_tween.tween_property(_drum, "rotation:y", from + delta, DRUM_TIME) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	if _record != null:
		if _hop_tween != null and _hop_tween.is_valid():
			_hop_tween.kill()
		_record.position.y = _record_rest
		_hop_tween = create_tween()
		_hop_tween.tween_property(_record, "position:y", _record_rest + HOP, DRUM_TIME * 0.4) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		_hop_tween.tween_property(_record, "position:y", _record_rest, DRUM_TIME * 0.4) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)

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

## Die Taste unter dem Strahl (Welt); -1 = keine.
func key_at(origin: Vector3, dir: Vector3) -> int:
	if absf(dir.y) < 0.0001:
		return -1
	for k in _keys.size():
		var key := _keys[k]
		if key == null or k >= _names.size():
			continue
		var top := key.global_position.y + 0.13
		var t := (top - origin.y) / dir.y
		if t <= 0.0:
			continue
		var hit := origin + dir * t
		var centre := key.global_position
		if Vector2(hit.x - centre.x, hit.z - centre.z).length() <= KEY_RADIUS:
			return k
	return -1

func key_global_position(slot: int) -> Vector3:
	return _keys[slot].global_position if slot < _keys.size() and _keys[slot] != null else global_position

## Was unter dem Strahl liegt: (Art, Platz) - Licht oder Karte; (KIND_NONE, -1) sonst.
func pick(origin: Vector3, dir: Vector3) -> Vector2i:
	var key := key_at(origin, dir)
	if key >= 0:
		return Vector2i(KIND_KEY, key)
	for k in mini(_cards.size(), _names.size()):
		if _cards[k] != null and _hits_box(_cards[k], CARD_TOP, CARD_HALF, origin, dir):
			return Vector2i(KIND_CARD, k)
	return Vector2i(KIND_NONE, -1)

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

func set_hovered(slot: int) -> void:
	set_hover(Vector2i(KIND_KEY, slot) if slot >= 0 else Vector2i(KIND_NONE, -1))

## Der EINE Schreiber des Zeigers: hebt das Licht, hellt die Karte auf, das Schild spricht.
func set_hover(target: Vector2i) -> void:
	if target == _hover:
		return
	var old := _hover
	_hover = target
	for h: Vector2i in [old, target]:
		if h.x != KIND_NONE:
			_write_key(h.y)
			_write_card(h.y)
	_write_plaque()

## Licht: an in seiner Songfarbe, der laufende am hellsten, aus fast dunkel, ohne Song schwarz.
func _write_key(k: int) -> void:
	var key := _keys[k] if k < _keys.size() else null
	if key == null:
		return
	var hovered_now := _hover == Vector2i(KIND_KEY, k) and k < _names.size()
	var level := KEY_EMPTY
	if k < _names.size():
		if not is_on(k):
			level = KEY_OFF * (2.0 if hovered_now else 1.0)
		else:
			level = KEY_PLAYING if k == _playing else (KEY_HOVER if hovered_now else KEY_REST)
	key.material_override = light(song_color(k), level)
	key.position.y = _key_rest[k] + (KEY_LIFT if hovered_now else 0.0)

## Karte: trägt den Namen; der laufende Song hell, ein abgeschalteter dunkel.
func _write_card(k: int) -> void:
	var card := _cards[k] if k < _cards.size() else null
	if card == null:
		return
	var hovered_now := _hover == Vector2i(KIND_CARD, k)
	for part in card.get_children():
		if not part is MeshInstance3D:
			continue
		var mi := part as MeshInstance3D
		if not mi.has_meta("lit"):
			mi.set_meta("lit", mi.material_override)
		var face := String(mi.name).contains("0_95_0_90_0_80")
		if not is_on(k):
			mi.material_override = _dark_card()
		elif face and (k == _playing or hovered_now):
			mi.material_override = light(CARD_FACE, CARD_PLAYING if k == _playing else CARD_HOVER)
		else:
			mi.material_override = mi.get_meta("lit")
	if k < _card_covers.size():
		var art := cover(k)
		_card_covers[k].visible = art != null
		if art != null:
			var mat := _card_covers[k].material_override as StandardMaterial3D
			if mat == null:
				mat = StandardMaterial3D.new()
				mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			mat.albedo_texture = art
			var lit := 1.0 if is_on(k) else 0.3
			mat.albedo_color = Color(lit, lit, lit)
			_card_covers[k].material_override = mat
	if k < _card_names.size():
		_card_names[k].text = _names[k] if k < _names.size() else ""
		_card_names[k].modulate = Color(0.08, 0.06, 0.05) if is_on(k) else Color(0.4, 0.4, 0.45)

func _write_plaque() -> void:
	if _plaque == null:
		return
	var k := _hover.y
	var text := ""
	var accent := false
	match _hover.x:
		KIND_KEY when k < _names.size():
			text = "%s
%s" % [_names[k].to_upper(), "AN · KLICK SCHALTET AUS" if is_on(k) else "AUS · KLICK SCHALTET AN"]
		KIND_CARD when k < _names.size():
			text = "%s
%s" % [_names[k].to_upper(), "LÄUFT" if k == _playing else ("JETZT SPIELEN" if is_on(k) else "AUSGESCHALTET")]
		_:
			accent = true
			if _playing >= 0 and _playing < _names.size():
				text = "%s
%d VON %d SONGS AN" % [_names[_playing].to_upper(), _names.size() - _disabled.size(), _names.size()]
	_plaque.text = text
	_plaque.modulate = Color(1.0, 0.85, 0.55) if accent else Color(0.8, 0.8, 0.88)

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

func _process(delta: float) -> void:
	if _record != null and _spinning:
		_record.rotate_object_local(Vector3.UP, -SPIN * delta)
