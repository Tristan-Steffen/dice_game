class_name TableBodyView
extends Node3D
## Der Tischkörper: eine CRAPS-WANNE in der Fassung NOIR um den Inhalt der Anzeige
## (Spieler-Wahl 2026-11-22, Plan docs/plan_tisch_noir.md). Prozedural, weil die Wanne dem
## Layout folgt: ein Profil (Versatz nach außen, Höhe) wird am Innen-Umriß entlanggezogen.
## Ebene (x, z): x = Bild-oben, z = Bild-rechts.

## Teppich, Deck und das Tablett der Bank.
const SHADER := preload("res://assets/shaders/table_body.gdshader")
## Die Wanne selbst: ihr Licht kommt aus Lippe und Fuge.
const TUB_SHADER := preload("res://assets/shaders/table_tub.gdshader")
const GLOW_SHADER := preload("res://assets/shaders/table_seam_glow.gdshader")

## Die Anzeige in Welt.
const DISPLAY := Rect2(-42.4, -62.4, 84.8, 135.84)
## Was auf der Anzeige belegt ist (gemessen: Fenster, Chip-Rahmen, Wurfplatz); hinten endet
## es an der PORT-EBENE der Charm-Reihe (gemessen 27,51) - dort steht die Rückwand.
const CONTENT := Rect2(-41.7, -43.68, 69.21, 112.85)
## Die Wurfgrube ist die waagerechte Mitte des Tischs.
const PIT_Z := -0.08
const MARGIN := 8.0
## Die Rückwand steht direkt hinter den USB-Ports.
const BACK_MARGIN := 0.0
## Der Wandfuß ist die senkrechte Leiste der USB-Ports (CharmRowView.RAIL_HEIGHT), rundum.
const FOOT_HEIGHT := 2.0
## So weit reicht der Wandkörper nach außen (Zarge).
const WALL_REACH := 14.2
const RADIUS := 9.0 + MARGIN
const FLOOR_Y := -40.0
## Die Spielerwand steht auf halber Höhe.
const NEAR_HEIGHT := 0.5

const LACQUER := Color(0.02, 0.02, 0.028)
const LEATHER := Color(0.2, 0.06, 0.15)
## Grundton der Pyramidenwand in der Wanne; SMOKE trägt die Jukebox-Vorlage.
const WALL := Color(0.115, 0.105, 0.15)
const SMOKE := Color(0.075, 0.065, 0.095)
const GOLD := Color(0.86, 0.64, 0.24)
const DARK := Color(0.012, 0.012, 0.018)
const AMBER := Color(1.0, 0.66, 0.24)
## Das Licht der FUGE zwischen Wand und Platte: Ruhe, Boss-Runde, Gewinn.
const SEAM := Color(0.1, 0.75, 1.0)
const SEAM_BOSS := Color(1.0, 0.12, 0.1)
const SEAM_WIN := Color(1.0, 0.7, 0.2)
## Der Atem der Fuge (Anteil, rad/s) und wie schnell sie die Farbe wechselt bzw. ein Gewinn verklingt.
const SEAM_BREATH := 0.1
const SEAM_BREATH_RATE := 0.8
const SEAM_TURN := 2.5
const SEAM_WIN_FADE := 0.45
## So weit liegt ihr Schein auf der Platte.
const SEAM_REACH := 3.4
## Zwischen zwei Messing-Rippen (gerundet, damit der Umlauf aufgeht); Rippe: halbe Breite, Vorsprung.
const BAY := 13.0
const RIB_HALF := 0.26
const RIB_PROUD := 0.34
const VIOLET := Color(0.62, 0.3, 1.0)
const CARPET := Color(0.075, 0.025, 0.08)

const STYLE_PLAIN := 0
const STYLE_CARPET := 3
## Die Stile von table_tub.gdshader.
const TUB_LACQUER := 0
const TUB_PYRAMID := 1
const TUB_LEATHER := 2
const TUB_BRASS := 3
const TUB_LAMP := 4
const TUB_SEAM := 5

var _seam_materials: Array[ShaderMaterial] = []
var _tub_materials := {}
var _boss := false
var _seam_color := SEAM
var _win := 0.0
var _clock := 0.0

static func inner_center() -> Vector2:
	return inner_rect().get_center()

static func inner_half() -> Vector2:
	return inner_rect().size * 0.5

## Vorn und seitlich MARGIN Luft, hinten die Wand an den Ports; waagerecht um die Grube gespiegelt.
static func inner_rect() -> Rect2:
	var half_z := maxf(CONTENT.end.y - PIT_Z, PIT_Z - CONTENT.position.y) + MARGIN
	var x0 := CONTENT.position.x - MARGIN
	return Rect2(x0, PIT_Z - half_z, CONTENT.end.x + BACK_MARGIN - x0, half_z * 2.0)

## Hinter dieser Linie (Welt-x) liegt die Anzeige ungenutzt im Wandkörper und wird nicht gezeichnet.
static func display_cut_x() -> float:
	return inner_rect().end.x + 1.0

static func inner_outline() -> PackedVector2Array:
	var c := inner_center()
	var half := inner_half()
	return rounded_rect(c.x, c.y, half.x, half.y, RADIUS, 24)

## Das freie Band links der Fenster (der Inhalt liegt um die Grube schief).
static func free_band() -> Rect2:
	var inner := inner_rect()
	var z0 := inner.position.y + MARGIN * 0.5
	return Rect2(inner.position.x + MARGIN, z0, inner.size.x - MARGIN * 2.0,
		CONTENT.position.y - MARGIN * 0.5 - z0)

static func rounded_rect(cx: float, cz: float, hx: float, hz: float, r: float,
		seg := 12) -> PackedVector2Array:
	var out := PackedVector2Array()
	var corners: Array[Vector2] = [Vector2(1, 1), Vector2(-1, 1), Vector2(-1, -1), Vector2(1, -1)]
	for c in 4:
		var mid := Vector2(cx + corners[c].x * (hx - r), cz + corners[c].y * (hz - r))
		for i in seg + 1:
			var a := PI * 0.5 * (c + float(i) / seg)
			var p := mid + Vector2(cos(a), sin(a)) * r
			if out.is_empty() or (out[-1].distance_to(p) > 0.01 and out[0].distance_to(p) > 0.01):
				out.append(p)
	return out

func _ready() -> void:
	var c := inner_center()
	var half := inner_half()
	var inner := inner_outline()
	_build_floor(c)
	_build_deck(inner)
	_build_wall(inner, c, half)
	_build_back_rail(c, half)
	_build_legs(c, half)
	var bank := TableBankView.new()
	bank.name = "Bank"
	add_child(bank)
	var jukebox := JukeboxView.new()
	jukebox.name = "Jukebox"
	jukebox.position = jukebox_corner()
	add_child(jukebox)
	_write_seam()

## Steht eine Boss-Runde an? Die Fuge glüht dann rot.
func set_boss(on: bool) -> void:
	_boss = on

## Ein Gewinn läuft golden durch die Fuge (0..1) und verklingt.
func celebrate(strength: float) -> void:
	_win = maxf(_win, clampf(strength, 0.0, 1.0))
	_write_seam()

func settle_hard() -> void:
	_win = 0.0
	_seam_color = SEAM_BOSS if _boss else SEAM
	_write_seam()

func seam_color() -> Color:
	return _seam_color.lerp(SEAM_WIN, minf(_win * 1.6, 1.0))

func _process(delta: float) -> void:
	_clock = fmod(_clock + delta * SEAM_BREATH_RATE, TAU)
	_seam_color = _seam_color.lerp(SEAM_BOSS if _boss else SEAM, 1.0 - exp(-SEAM_TURN * delta))
	_win = maxf(_win - SEAM_WIN_FADE * delta, 0.0)
	_write_seam()

func _write_seam() -> void:
	var color := seam_color()
	var level := 1.0 + SEAM_BREATH * sin(_clock) + _win * 1.4
	for m in _seam_materials:
		m.set_shader_parameter("seam_tint", color)
		m.set_shader_parameter("seam_level", level)

## Die scharfe Innenecke oben rechts: dort steht die JUKEBOX, ihr Körper IST der Eckbogen.
static func jukebox_corner() -> Vector3:
	var inner := inner_rect()
	return Vector3(inner.end.x, 0.0, inner.end.y)

## Liegt ein Umrißpunkt im Eckbogen oben rechts? Dort trägt die Wanne keine Wand.
static func in_jukebox_corner(p: Vector2) -> bool:
	var inner := inner_rect()
	return p.x >= inner.end.x - RADIUS - 0.01 and p.y >= inner.end.y - RADIUS - 0.01

# --- Teile -------------------------------------------------------------------------

func _build_floor(c: Vector2) -> void:
	var mesh := PlaneMesh.new()
	mesh.size = Vector2(900, 900)
	var carpet := _mat(CARPET, 0.0, STYLE_CARPET)
	carpet.set_shader_parameter("carpet_center", c)
	_add("Teppich", mesh, carpet).position = Vector3(c.x, FLOOR_Y, c.y)

## Deck-Ring um die Anzeige, darauf die eine goldene Layout-Linie.
func _build_deck(inner: PackedVector2Array) -> void:
	# Leuchtet wie die Anzeige (Massefläche × Glas-Energie), bündig mit ihr: der Tisch ist EINE Fläche.
	var deck := _light(PcbDeckView.POUR * TableScreen.EMISSION_ENERGY / 1.5)
	var hole := _rect_poly(DISPLAY)
	var outline := inner.duplicate()
	if Geometry2D.is_polygon_clockwise(outline):
		outline.reverse()
	# In zwei Hälften geschnitten bleibt jedes Stück ein einfaches Polygon.
	var mid := DISPLAY.get_center().y
	var verts := PackedVector3Array()
	for span: Vector2 in [Vector2(-900.0, mid), Vector2(mid, 900.0)]:
		var cut := _rect_poly(Rect2(-900.0, span.x, 1800.0, span.y - span.x))
		for part: PackedVector2Array in Geometry2D.intersect_polygons(outline, cut):
			for piece: PackedVector2Array in Geometry2D.clip_polygons(part, hole):
				for i in Geometry2D.triangulate_polygon(piece):
					verts.append(Vector3(piece[i].x, 0.0, piece[i].y))
	if not verts.is_empty():
		_add("Deck", _tri_mesh(verts), deck)
	_sweep("Layoutlinie", inner, [-1.5, 0.09, -2.0, 0.09], _gold())

func _build_wall(inner: PackedVector2Array, c: Vector2, half: Vector2) -> void:
	var low := func(p: Vector2) -> float:
		return lerpf(NEAR_HEIGHT, 1.0, smoothstep(c.x - half.x * 0.67, c.x + half.x * 0.55, p.x))
	var lacquer := _tub(LACQUER, 0.95, TUB_LACQUER)
	var brass := _brass()
	# Die FUGE: ein schmaler Lichtstab im Winkel, sein Schein auf der Platte, darüber die Fußleiste.
	_sweep("Fuge", inner, [-0.2, 0.0, -0.19, 0.1, -0.13, 0.18, 0.0, 0.22], _tub(SEAM, 0.0, TUB_SEAM, 1.5), low, true)
	_sweep("FugenSchein", inner, [0.0, 0.08, -SEAM_REACH, 0.08], _glow_material())
	_sweep("Fussleiste", inner, [0.0, 0.22, 0.0, FOOT_HEIGHT], lacquer, low)
	_sweep("FussKante", inner, [0.0, 0.22, -0.07, 0.25, -0.07, 0.36, 0.0, 0.39], brass, low)
	_sweep("FussKappe", inner, [0.0, FOOT_HEIGHT - 0.12, -0.12, FOOT_HEIGHT - 0.09, -0.12, FOOT_HEIGHT + 0.05,
		0.3, FOOT_HEIGHT + 0.1], brass, low)
	_sweep("Pyramidenwand", inner, [0.3, FOOT_HEIGHT, 1.6, 8.6], _tub(WALL, 0.5, TUB_PYRAMID), low)
	_build_ribs(inner, low, brass)
	# Die LIPPE: ein Neonstab in einer Messingrinne.
	_sweep("LippeUnten", inner, [1.6, 8.5, 0.86, 8.56, 0.86, 8.68, 1.3, 8.74], brass, low)
	_sweep("Lichtlippe", inner, _tube_profile(Vector2(1.14, 8.97), 0.2), _tub(AMBER, 0.0, TUB_LAMP, 1.3), low, true)
	_sweep("LippeOben", inner, [1.3, 9.19, 1.06, 9.22, 1.06, 9.36, 1.2, 9.42], brass, low)
	_sweep("Ablage", inner, [1.2, 9.4, 1.2, 9.9, 5.6, 9.9], lacquer, low)
	_sweep("Reling", inner, _bolster_profile(), _tub(LEATHER, 0.6, TUB_LEATHER), low, true)
	_sweep("RelingNaht", inner, [5.35, 9.9, 5.35, 10.08, 5.75, 10.12], brass, low)
	_sweep("Keder", inner, [14.7, 9.4, 15.1, 9.0, 14.7, 8.6], brass, low, true)
	_sweep("Zarge", inner, [14.7, 8.6, WALL_REACH, -9.0], lacquer, low)
	_sweep("Messingband", inner, [WALL_REACH, -9.0, 14.5, -10.0, 14.0, -11.0], brass)
	_sweep("Unterseite", inner, [14.0, -11.0, 2.0, -12.0], _mat(DARK))
	_sweep("Unterlicht", inner, [13.6, -11.2, 12.4, -11.6], _light(VIOLET))

## Halbrund eines Leuchtstabs, zum Tisch hin offen.
static func _tube_profile(center: Vector2, radius: float) -> Array:
	var out := []
	for i in 9:
		var a := deg_to_rad(lerpf(-100.0, 100.0, i / 8.0))
		out.append_array([center.x - cos(a) * radius, center.y + sin(a) * radius])
	return out

## Der gepolsterte Wulst der Reling: ein flacher Bogen von der Ablage bis zum Keder.
static func _bolster_profile() -> Array:
	var out := []
	for i in 15:
		var a := PI * (1.0 - i / 14.0)
		var x := cos(a)
		out.append_array([10.15 + x * 4.55, 9.65 + 2.65 * pow(maxf(sin(a), 0.0), 0.62)])
	return out

## Umlauf der Wand ohne den Eckbogen der Jukebox: Umrißpunkte in Folge und ihr Weg in Feldern.
static func wall_run(outline: PackedVector2Array) -> Dictionary:
	var n := outline.size()
	var first := 0
	while in_jukebox_corner(outline[first]) and in_jukebox_corner(outline[(first + 1) % n]):
		first += 1
	var points := PackedInt32Array([first])
	var way := PackedFloat32Array([0.0])
	var i := first
	while not (in_jukebox_corner(outline[i]) and in_jukebox_corner(outline[(i + 1) % n])):
		var next := (i + 1) % n
		way.append(way[-1] + outline[i].distance_to(outline[next]))
		points.append(next)
		i = next
	var bays := roundi(way[-1] / BAY)
	var pitch := way[-1] / bays
	for k in way.size():
		way[k] /= pitch
	return {"points": points, "way": way, "bays": bays, "pitch": pitch}

## Messing-Rippen teilen die Wand in Felder; an der Jukebox steht keine.
func _build_ribs(outline: PackedVector2Array, height: Callable, material: Material) -> void:
	var run := wall_run(outline)
	var points: PackedInt32Array = run["points"]
	var way: PackedFloat32Array = run["way"]
	var nrm := outline_normals(outline)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Schnitt der Rippe: (quer, Vorsprung), abgekantet.
	var cut := [Vector2(-RIB_HALF, -0.05), Vector2(-RIB_HALF, RIB_PROUD * 0.6), Vector2(-RIB_HALF * 0.5, RIB_PROUD),
		Vector2(RIB_HALF * 0.5, RIB_PROUD), Vector2(RIB_HALF, RIB_PROUD * 0.6), Vector2(RIB_HALF, -0.05)]
	var seg := 0
	for k in range(1, int(run["bays"])):
		while way[seg + 1] < k:
			seg += 1
		var t := (k - way[seg]) / (way[seg + 1] - way[seg])
		var a := points[seg]
		var b := points[seg + 1]
		var at := outline[a].lerp(outline[b], t)
		var out := nrm[a].lerp(nrm[b], t).normalized()
		var squash: float = lerpf(height.call(outline[a]), height.call(outline[b]), t)
		var side := Vector3(-out.y, 0.0, out.x)
		var away := Vector3(out.x, 0.0, out.y)
		var foot := Vector3(at.x, (FOOT_HEIGHT + 0.05) * squash, at.y) + away * 0.3
		var head := Vector3(at.x, 8.56 * squash, at.y) + away * 1.6
		st.set_uv2(Vector2(squash, 0.0))
		st.set_uv(Vector2(k, 0.0))
		for j in cut.size() - 1:
			var c0: Vector2 = cut[j]
			var c1: Vector2 = cut[j + 1]
			var flat := Vector2(c0.y - c1.y, c1.x - c0.x).normalized()
			st.set_normal((side * flat.x - away * flat.y).normalized())
			var o0 := side * c0.x - away * c0.y
			var o1 := side * c1.x - away * c1.y
			for p: Vector3 in [foot + o0, foot + o1, head + o1, foot + o0, head + o1, head + o0]:
				st.add_vertex(p)
	_add("Rippen", st.commit(), material)

## Messingstange auf der hinteren Ablage.
func _build_back_rail(c: Vector2, half: Vector2) -> void:
	var span := half.y - RADIUS
	var x := c.x + half.x + 3.4
	_bar("Stange", Vector3(x, 10.7, c.y - span), Vector3(x, 10.7, c.y + span), 0.45, _brass())
	for k in 7:
		var z := c.y - span + span * 2.0 * k / 6.0
		_bar("Stuetze%d" % k, Vector3(x, 9.9, z), Vector3(x, 10.7, z), 0.3, _brass())

func _build_legs(c: Vector2, half: Vector2) -> void:
	var lacquer := _tub(LACQUER, 0.95, TUB_LACQUER)
	var height := -11.0 - FLOOR_Y
	for sz: float in [-1.0, 1.0]:
		for sx: float in [-1.0, 1.0]:
			var p := c + Vector2(sx * (half.x - 14.0), sz * (half.y - 18.0))
			_box("Bein", Vector3(13.0, height, 13.0), Vector3(p.x, FLOOR_Y + height * 0.5, p.y), lacquer)
			_box("Beinschuh", Vector3(14.2, 1.6, 14.2), Vector3(p.x, FLOOR_Y + 0.8, p.y), _brass())

# --- Bausteine ---------------------------------------------------------------------

func _mat(color: Color, gloss := 0.25, style := STYLE_PLAIN) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = SHADER
	m.set_shader_parameter("tint", color)
	m.set_shader_parameter("gloss", gloss)
	m.set_shader_parameter("style", style)
	return m

func _gold() -> ShaderMaterial:
	return _mat(GOLD, 0.8)

func _tub(color: Color, gloss: float, style: int, power := 1.0) -> ShaderMaterial:
	var key := "%s|%s|%d" % [color, gloss, style]
	if _tub_materials.has(key):
		return _tub_materials[key]
	var m := ShaderMaterial.new()
	m.shader = TUB_SHADER
	m.set_shader_parameter("tint", color)
	m.set_shader_parameter("gloss", gloss)
	m.set_shader_parameter("style", style)
	m.set_shader_parameter("power", power)
	m.set_shader_parameter("bay", wall_run(inner_outline())["pitch"])
	_tub_materials[key] = m
	_seam_materials.append(m)
	return m

func _brass() -> ShaderMaterial:
	return _tub(GOLD, 0.8, TUB_BRASS)

func _glow_material() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = GLOW_SHADER
	m.set_shader_parameter("bays", float(wall_run(inner_outline())["bays"]))
	_seam_materials.append(m)
	return m

func _light(color: Color) -> ShaderMaterial:
	var m := _mat(color, 0.0)
	m.set_shader_parameter("glow", 1.0)
	return m

func _add(part: String, mesh: Mesh, material: Material) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.name = part
	node.mesh = mesh
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return node

func _tri_mesh(verts: PackedVector3Array) -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh

func _rect_poly(rect: Rect2) -> PackedVector2Array:
	return PackedVector2Array([rect.position, Vector2(rect.end.x, rect.position.y), rect.end,
		Vector2(rect.position.x, rect.end.y)])

static func _area(poly: PackedVector2Array) -> float:
	var sum := 0.0
	for i in poly.size():
		var a := poly[i]
		var b := poly[(i + 1) % poly.size()]
		sum += a.x * b.y - b.x * a.y
	return sum * 0.5

## Außen-Normalen je Umrißpunkt, auf Gehrung verlängert.
static func outline_normals(outline: PackedVector2Array) -> PackedVector2Array:
	var n := outline.size()
	var side := signf(_area(outline))
	var out := PackedVector2Array()
	for i in n:
		var e1 := (outline[i] - outline[(i - 1 + n) % n]).normalized()
		var e2 := (outline[(i + 1) % n] - outline[i]).normalized()
		var n1 := Vector2(e1.y, -e1.x)
		var m := (n1 + Vector2(e2.y, -e2.x)).normalized()
		out.append(m / maxf(m.dot(n1), 0.5) * side)
	return out

## Zieht ein Profil (Paare Versatz nach außen, Höhe) am Umriß entlang; height staucht alles über 0,
## smooth rundet die Normalen über das Profil. UV: Feld längs, Profil-Länge; UV2.x: Stauchung.
func _sweep(part: String, outline: PackedVector2Array, profile: Array, material: Material,
		height := Callable(), smooth := false) -> void:
	var nrm := outline_normals(outline)
	# Der Eckbogen oben rechts ist die Jukebox (die Layout-Linie läuft durch).
	var points := PackedInt32Array()
	var way := PackedFloat32Array()
	if part == "Layoutlinie":
		for i in outline.size() + 1:
			points.append(i % outline.size())
			way.append(0.0)
	else:
		var run := wall_run(outline)
		points = run["points"]
		way = run["way"]
	var cut := PackedVector2Array()
	for j in range(0, profile.size(), 2):
		cut.append(Vector2(profile[j], profile[j + 1]))
	var length := PackedFloat32Array([0.0])
	var flats := PackedVector2Array()
	for j in cut.size() - 1:
		length.append(length[-1] + cut[j].distance_to(cut[j + 1]))
		var d := (cut[j + 1] - cut[j]).normalized()
		flats.append(Vector2(-d.y, d.x))
	var glow := part == "FugenSchein"
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var uv2s := PackedVector2Array()
	for i in points.size() - 1:
		for j in cut.size() - 1:
			for c: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				var at := points[i + c.x]
				var k := j + c.y
				var squash: float = height.call(outline[at]) if height.is_valid() else 1.0
				var q := outline[at] + nrm[at] * cut[k].x
				var y := cut[k].y
				verts.append(Vector3(q.x, y * (squash if y > 0.0 else 1.0), q.y))
				var flat := flats[j]
				if smooth:
					flat = (flats[maxi(k - 1, 0)] + flats[mini(k, flats.size() - 1)]).normalized()
				var out := nrm[at].normalized() * flat.x
				normals.append(Vector3(out.x, flat.y, out.y).normalized())
				uvs.append(Vector2(way[i + c.x], length[k] / (length[-1] if glow else 1.0)))
				uv2s.append(Vector2(squash, 0.0))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_TEX_UV2] = uv2s
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	_add(part, mesh, material)

func _box(part: String, size: Vector3, pos: Vector3, material: Material) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	_add(part, mesh, material).position = pos

func _cyl(part: String, radius: float, length: float, pos: Vector3, material: Material) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = length
	mesh.radial_segments = 16
	var node := _add(part, mesh, material)
	node.position = pos
	return node

func _bar(part: String, a: Vector3, b: Vector3, radius: float, material: Material) -> void:
	var node := _cyl(part, radius, a.distance_to(b), (a + b) * 0.5, material)
	var y := (b - a).normalized()
	var x := y.cross(Vector3.UP if absf(y.y) < 0.9 else Vector3.RIGHT).normalized()
	node.basis = Basis(x, y, x.cross(y))
