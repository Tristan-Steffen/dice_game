class_name DrumView
extends Node3D
## Die WALZE der Werkstatt als LACK-ROTOR (Spieler-Wahl 2026-12-04, docs/archive/plan_walze_lack_rotor.md):
## drei SCHEIBEN entlang Welt-Z (Bild-links → Bild-rechts), Scheibe 1 links. Jede ist ein
## Vierkant aus Klavierlack um diese Achse, gemessen an der KURZEN Kartenseite; jede der
## vier Seiten sagt ihre SORTE (Spieler-Wahl „F“, DrumFaceDress): gekeyte Mulde im Umriß
## des Datenträgers, Gravur, Sortenwort und eine Lichtkante mit eigenem Takt. Belegt liegt
## die Seite ihrer Sorte oben, leer Seite 0 (EMPTY_ANGLE 0). Die Scheibe trägt keinen Klick.

const SLICES := GameRun.PRESS_SLICES
## Eine Vierteldrehung dauert so lange.
const QUARTER_TIME := 0.25
## Leer liegt die Mulde oben (Spieler-Wunsch) - keine Scheibe steht mehr auf Kante.
const EMPTY_ANGLE := 0.0
## Die Scheibe ist so lang wie ihre Teilung mal diesem Anteil - länger als die Karte.
const SLICE_SHARE := 0.97
## Luft der Mulde um die Karte (Welt).
const WELL_AIR := 0.012
## Die runden Längskanten: Radius je Kante (0,2 bei Kante 3,88), nie breiter als der Holm.
const EDGE_ROUND := 0.052
const EDGE_SEGMENTS := 8
const LACQUER_SHADER := preload("res://assets/shaders/drum_lacquer.gdshader")
const GROUND := Color(0.018, 0.019, 0.024)
## Die LICHTKANTE: die obere Seite belegt hell, leer gedämpft, die übrigen Seiten schwach.
const EDGE_ON := 0.92
const EDGE_IDLE := 0.125
const EDGE_EMPTY := 0.5
const EDGE_FLASH := 1.6
## Distanzscheiben und Achse in Stahl, die Scheibe mit feinem cyan Saum.
const SPACER_SHARE := 0.53
const SPACER_SEAM := Color(0.3, 0.75, 0.85)
const AXLE_SHARE := 0.12
const BEARING_SHARE := 0.22
const STEEL := Color(0.5, 0.52, 0.57)
## STROMLOS (die Prägung der Runde ist verbraucht): Lichtkanten auf diesen Anteil.
const POWER_OFF := 0.08
const POWER_TIME := 0.5

## Der Blitz einer Scheibe, wenn sie verriegelt.
const FLASH_TIME := 0.3

var _pivots: Array[Node3D] = []
## Ziel-Winkel je Scheibe - der Endzustand, nicht der gerade gezeigte.
var _target: Array[float] = []
var _tweens: Array[Tween] = []
## Je Scheibe je Seite (Sorten-Rang) das Material der Lichtkante und des Grunds.
var _edges: Array = []
var _grounds: Array = []
var _flash: Array[float] = []
var _flashes: Array[Tween] = []
## Je Scheibe der Rang der belegten Seite (-1 = leer).
var _rank: Array[int] = []
var _powered := true
var _power := 1.0
var _power_tween: Tween
var _side := 1.0
var _pitch := 1.0

## Stellt die Walze auf: je Scheibe ihre Mitte AUF dem Glas (Welt, Y = 0), die Kante des
## Vierkants (Welt-X und -Y) und die Teilung längs der Achse (Welt-Z).
func setup(centers: Array[Vector3], side: float, pitch: float) -> void:
	if _same_geometry(centers, side, pitch):
		return  # dieselben Maße bauen nichts neu
	for child in get_children():
		remove_child(child)
		child.queue_free()
	_pivots.clear()
	_target.clear()
	_tweens.clear()
	_edges.clear()
	_grounds.clear()
	_flash.clear()
	_flashes.clear()
	_rank.clear()
	_side = side
	_pitch = pitch
	var lacquer := ShaderMaterial.new()
	lacquer.shader = LACQUER_SHADER
	var length := pitch * SLICE_SHARE
	var body := _body_mesh(side, length)
	for i in centers.size():
		var pivot := Node3D.new()
		pivot.name = "Scheibe%d" % (i + 1)
		add_child(pivot)
		pivot.global_position = centers[i] + Vector3.DOWN * side * 0.5
		_build_slice(pivot, body, lacquer, side, length)
		_pivots.append(pivot)
		_rank.append(-1)
		_target.append(EMPTY_ANGLE)
		_flash.append(0.0)
		_tweens.append(null)
		_flashes.append(null)
		pivot.rotation.z = EMPTY_ANGLE
		_write_faces(i)
	_build_spacers(centers, side, pitch)

func _same_geometry(centers: Array[Vector3], side: float, pitch: float) -> bool:
	if centers.size() != _pivots.size() or not is_equal_approx(side, _side) \
			or not is_equal_approx(pitch, _pitch):
		return false
	for i in centers.size():
		if not top_point(i).is_equal_approx(centers[i]):
			return false
	return true

## Der Winkel, unter dem die Seite der Sorte rank oben liegt.
static func face_angle(rank: int) -> float:
	return float(posmod(rank, 4)) * PI * 0.5

## Der Winkel für eine Scheibe: belegt die Seite ihrer Sorte, leer die Mulde oben.
static func angle_for(pack: Pack) -> float:
	return EMPTY_ANGLE if pack == null else face_angle(Pack.shelf_rank(pack))

## Der EINE Schreiber: packs[i] liegt auf Scheibe i (null = leer). Endzustand zuerst,
## die Drehung ist nur die Fahrt dorthin; ein gleicher Stand fährt nichts.
func seat(packs: Array) -> void:
	for i in _pivots.size():
		var pack: Pack = packs[i] if i < packs.size() else null
		var rank := -1 if pack == null else Pack.shelf_rank(pack)
		var want := angle_for(pack)
		if is_equal_approx(_target[i], want) and rank == _rank[i]:
			continue
		_set_rank(i, rank)
		if is_equal_approx(_target[i], want):
			continue
		_target[i] = want
		_turn(i, want)

## Wie seat, aber ohne Fahrt.
func seat_hard(packs: Array) -> void:
	for i in _pivots.size():
		var pack: Pack = packs[i] if i < packs.size() else null
		_target[i] = angle_for(pack)
		_set_rank(i, -1 if pack == null else Pack.shelf_rank(pack))
		_write_faces(i)
		_kill(i)
		_pivots[i].rotation.z = _target[i]

func rank_of(index: int) -> int:
	return _rank[index] if index >= 0 and index < _rank.size() else -1

func _set_rank(index: int, rank: int) -> void:
	if _rank[index] == rank:
		return
	_rank[index] = rank
	_write_faces(index)

# --- Das freie Drehen der leeren Scheibe -------------------------------------------------------

func side() -> float:
	return _side

# --- STROM: nach der Prägung der Runde steht die Walze dunkel ---------------------------------

func powered() -> bool:
	return _powered

## Der EINE Schreiber des Stroms. Aus: die Lichtkanten dimmen. Idempotent, je Bild gefragt.
func set_powered(on: bool, hard := false) -> void:
	if _powered == on:
		return
	_powered = on
	_kill_tween(_power_tween)
	_power_tween = null
	var want := 1.0 if on else POWER_OFF
	if hard or not is_inside_tree():
		_write_power(want)
		return
	_power_tween = create_tween()
	_power_tween.tween_method(_write_power, _power, want, POWER_TIME)

func _write_power(share: float) -> void:
	_power = share
	for i in _pivots.size():
		_write_faces(i)

## Die Farbe einer Seite: ihre Sortenfarbe.
static func rank_tint(rank: int) -> Color:
	return PackDrawerView.COLORS.get(Pack.SHELF_ORDER[posmod(rank, 4)], Color.WHITE)

## Die Lichtkante der Seite rank auf Scheibe index (die Farbe ist das Licht).
func edge_color(index: int, rank: int) -> Color:
	return ((_edges[index] as Array)[rank] as StandardMaterial3D).albedo_color

func ground_color(index: int, rank: int) -> Color:
	return ((_grounds[index] as Array)[rank] as StandardMaterial3D).albedo_color

## Welche Seite oben liegt: belegt die der Sorte, leer die von Hand gedrehte (Endstand).
func up_face(index: int) -> int:
	if index < 0 or index >= _rank.size():
		return 0
	if _rank[index] >= 0:
		return _rank[index]
	return posmod(roundi((_target[index] - EMPTY_ANGLE) / (PI * 0.5)), 4)

## Der EINE Schreiber des Lichts einer Scheibe: die Lichtkanten aus Rang, oberer Seite,
## Strom und Blitz.
func _write_faces(index: int) -> void:
	if index < 0 or index >= _edges.size():
		return
	var rank := _rank[index]
	var up := up_face(index)
	for face in 4:
		var tint := rank_tint(face)
		var energy := 0.0
		if face == up:
			energy = (EDGE_ON if rank >= 0 else EDGE_EMPTY) * _power + _flash[index] * EDGE_FLASH
		else:
			energy = EDGE_IDLE * _power
		((_edges[index] as Array)[face] as StandardMaterial3D).albedo_color = _lit(tint, energy)

func target_angle(index: int) -> float:
	return _target[index] if index >= 0 and index < _target.size() else EMPTY_ANGLE

func shown_angle(index: int) -> float:
	return _pivots[index].rotation.z if index >= 0 and index < _pivots.size() else EMPTY_ANGLE

func turning(index: int) -> bool:
	return index >= 0 and index < _tweens.size() and _tweens[index] != null \
		and _tweens[index].is_valid() and _tweens[index].is_running()


## Wo eine Karte auf Scheibe index liegt: ihre Mitte auf der Oberseite (Y = 0).
func top_point(index: int) -> Vector3:
	if index < 0 or index >= _pivots.size():
		return global_position
	return _pivots[index].global_position + Vector3.UP * _side * 0.5

## Wo die Karte auf Scheibe index liegt: in der Halterung ihrer Mulde.
func seat_point(index: int) -> Vector3:
	return top_point(index) - Vector3.UP * card_sink(_side)


# --- DIE ÜBERTRAGUNG ----------------------------------------------------------

## Die Scheibe index blitzt auf (sie verriegelt): ihre Lichtkante und ihr Fenster.
func flash(index: int) -> void:
	if index < 0 or index >= _pivots.size():
		return
	_kill_tween(_flashes[index])
	_flashes[index] = null
	if not is_inside_tree():
		return
	var tween := create_tween()
	_flashes[index] = tween
	tween.tween_method(func(share: float) -> void:
		_flash[index] = share
		_write_faces(index), 1.0, 0.0, FLASH_TIME)

# --- DIE LESEKOPF-LEISTE ---------------------------------------------------------------------

func _kill_tween(tween: Tween) -> void:
	if tween != null and tween.is_valid():
		tween.kill()

func _turn(index: int, want: float) -> void:
	_kill(index)
	var pivot := _pivots[index]
	if not pivot.is_inside_tree():
		pivot.rotation.z = want
		return
	var from := pivot.rotation.z
	var time := QUARTER_TIME * absf(want - from) / (PI * 0.5)
	if time <= 0.001:
		pivot.rotation.z = want
		return
	var tween := pivot.create_tween()
	tween.tween_property(pivot, "rotation:z", want, time) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_tweens[index] = tween

func _kill(index: int) -> void:
	if _tweens[index] != null and _tweens[index].is_valid():
		_tweens[index].kill()
	_tweens[index] = null


# --- Der KÖRPER ------------------------------------------------------------------------------

## So tief ist die Mulde - und so breit ihre Wand längs der Kanten: tiefer brächen die
## Mulden zweier Nachbarseiten an der Kante ineinander.
static func well_depth(side: float) -> float:
	return (side - side / (1.0 + WorkshopView.DRUM_SIDE_AIR)) * 0.5 - WELL_AIR

## So tief liegt die Unterseite der Karte unter der Seite: wie im Magazin um PROUD über
## dem Muldenboden.
static func card_sink(side: float) -> float:
	return well_depth(side) - ShelfStackView.PROUD

## Der Radius der runden Längskanten - er bleibt im Holm neben der Mulde.
static func edge_radius(side: float) -> float:
	return minf(side * EDGE_ROUND, well_depth(side) * 0.85)

## Wie lang die Mulde längs ist: die Karte samt Luft.
static func well_length(length: float) -> float:
	return length / (1.0 + WorkshopView.DRUM_AIR) + WELL_AIR * 2.0

## Der Lack-Vierkant als EIN Netz: runde Längskanten, in der Mitte je Seite die Mulde,
## an den Enden der volle Querschnitt (er ist die Stirnwand der Mulden).
func _body_mesh(side: float, length: float) -> ArrayMesh:
	var r := edge_radius(side)
	var w := well_depth(side)
	var wx := side * 0.5 - w
	var lw := minf(well_length(length), length - 0.02)
	var full := _profile(side, r, w, wx, false)
	var notched := _profile(side, r, w, wx, true)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	_extrude(tool, full, -length * 0.5, -lw * 0.5, true, true)
	_extrude(tool, notched, -lw * 0.5, lw * 0.5, false, false)
	_extrude(tool, full, lw * 0.5, length * 0.5, true, true)
	return tool.commit()

## Der Querschnitt gegen den Uhrzeigersinn: je Ecke ein Viertelkreis, je Seite gerade oder
## mit Mulde. Einträge [Punkt, Normale, glatt].
static func _profile(side: float, r: float, w: float, wx: float, notched: bool) -> Array:
	var points: Array = []
	var c := side * 0.5 - r
	for k in 4:
		var turn := Transform2D(float(k) * PI * 0.5, Vector2.ZERO)
		for j in EDGE_SEGMENTS + 1:
			var a := float(j) / float(EDGE_SEGMENTS) * PI * 0.5
			var n := Vector2(cos(a), sin(a))
			points.append([turn * (Vector2(c, c) + n * r), turn.basis_xform(n), true])
		if notched:
			for p: Vector2 in [Vector2(wx, side * 0.5), Vector2(wx, side * 0.5 - w),
					Vector2(-wx, side * 0.5 - w), Vector2(-wx, side * 0.5)]:
				points.append([turn * p, turn.basis_xform(Vector2.UP), false])
	return points

## Wände des Querschnitts von z0 bis z1, auf Wunsch mit Deckeln (Fächer um die Mitte).
static func _extrude(tool: SurfaceTool, profile: Array, z0: float, z1: float,
		cap0: bool, cap1: bool) -> void:
	var count := profile.size()
	for i in count:
		var a: Array = profile[i]
		var b: Array = profile[(i + 1) % count]
		var pa: Vector2 = a[0]
		var pb: Vector2 = b[0]
		if pa.is_equal_approx(pb):
			continue
		var edge := (pb - pa).normalized()
		var flat := Vector2(edge.y, -edge.x)
		var smooth: bool = a[2] and b[2]
		var na: Vector2 = a[1] if smooth else flat
		var nb: Vector2 = b[1] if smooth else flat
		var va := [Vector3(pa.x, pa.y, z0), Vector3(pb.x, pb.y, z0), Vector3(pb.x, pb.y, z1),
			Vector3(pa.x, pa.y, z1)]
		var ns := [Vector3(na.x, na.y, 0.0), Vector3(nb.x, nb.y, 0.0), Vector3(nb.x, nb.y, 0.0),
			Vector3(na.x, na.y, 0.0)]
		for k: int in [0, 2, 1, 0, 3, 2]:
			tool.set_normal(ns[k])
			tool.add_vertex(va[k])
	for cap: Array in [[cap0, z0, -1.0], [cap1, z1, 1.0]]:
		if not cap[0]:
			continue
		var z: float = cap[1]
		var facing: float = cap[2]
		for i in count:
			var pa: Vector2 = (profile[i] as Array)[0]
			var pb: Vector2 = (profile[(i + 1) % count] as Array)[0]
			var tri := [Vector3(0.0, 0.0, z), Vector3(pa.x, pa.y, z), Vector3(pb.x, pb.y, z)]
			var order: Array = [0, 1, 2] if facing < 0.0 else [0, 2, 1]
			for k: int in order:
				tool.set_normal(Vector3(0.0, 0.0, facing))
				tool.add_vertex(tri[k])

## Eine Scheibe: der Lack-Körper und je Seite Grund und Seitenbild (DrumFaceDress) -
## Seite k liegt oben bei face_angle(k).
func _build_slice(pivot: Node3D, body: ArrayMesh, lacquer: Material, side: float,
		length: float) -> void:
	var node := MeshInstance3D.new()
	node.name = "Koerper"
	node.mesh = body
	node.material_override = lacquer
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pivot.add_child(node)
	var w := well_depth(side)
	var wx := side * 0.5 - w
	var lw := minf(well_length(length), length - 0.02)
	var top := side * 0.5
	var k := side / DrumFaceDress.BLEND_SIDE
	var inset := DrumFaceDress.POCKET_INSET * k
	var geo := {
		"k": k,
		"hx": length / (1.0 + WorkshopView.DRUM_AIR) * 0.5 - inset,
		"hy": side / (1.0 + WorkshopView.DRUM_SIDE_AIR) * 0.5 - inset,
		"floor_y": top - w + 0.004,
		"top": top,
		"radius": edge_radius(side),
		"strip_len": length - 0.76 * k,
	}
	var edges: Array = []
	var grounds: Array = []
	for rank in 4:
		var face := Node3D.new()
		face.name = "Seite%d" % rank
		# Rückwärts gedreht: die Pivot-Drehung um face_angle bringt sie nach oben.
		face.basis = Basis(Vector3.BACK, -face_angle(rank))
		pivot.add_child(face)
		var ground := StationParts.lit(GROUND)
		TableProps.box(face, "Grund", Vector3(wx * 2.0 - 0.004, 0.004, lw - 0.004),
			Vector3(0.0, top - w + 0.002, 0.0), ground)
		grounds.append(ground)
		edges.append(DrumFaceDress.build(face, rank, geo))
	_edges.append(edges)
	_grounds.append(grounds)

## Zwischen den Scheiben je eine Stahl-Distanzscheibe mit cyan Saum, an den Enden die
## blanke Achse im Lager.
func _build_spacers(centers: Array[Vector3], side: float, pitch: float) -> void:
	if centers.is_empty():
		return
	var steel := StationParts.steel(STEEL, 0.5)
	var seam := StationParts.lit(SPACER_SEAM)
	var gap := pitch * (1.0 - SLICE_SHARE)
	var axis_y := -side * 0.5
	for i in range(1, centers.size()):
		var mid := (centers[i - 1] + centers[i]) * 0.5 + Vector3.UP * axis_y
		_disc(self, "Distanz%d" % i, side * SPACER_SHARE, gap * 0.9, mid, steel)
		_disc(self, "Saum%d" % i, side * SPACER_SHARE + 0.012, minf(gap * 0.3, 0.04), mid, seam)
	var last := centers.size() - 1
	var stub := pitch * (1.0 - SLICE_SHARE) * 0.5
	for end: Array in [[centers[0], -1.0], [centers[last], 1.0]]:
		var at: Vector3 = end[0] + Vector3.UP * axis_y
		var dir: float = end[1]
		var face_z := at.z + dir * pitch * SLICE_SHARE * 0.5
		var wall_z := at.z + dir * pitch * 0.5
		_disc(self, "Achse%s" % ("L" if dir < 0.0 else "R"), side * AXLE_SHARE,
			absf(wall_z - face_z) + stub, Vector3(at.x, at.y, (face_z + wall_z) * 0.5), steel)
		_disc(self, "Lager%s" % ("L" if dir < 0.0 else "R"), side * BEARING_SHARE, 0.05,
			Vector3(at.x, at.y, wall_z - dir * 0.025), steel)

func _disc(host: Node3D, part: String, radius: float, thick: float, at: Vector3,
		material: Material) -> void:
	var node := StationParts.cyl(host, part, radius, maxf(thick, 0.005), at, material, 40)
	node.rotation.x = PI * 0.5

static func _lit(tint: Color, energy: float) -> Color:
	return Color(tint.r * energy, tint.g * energy, tint.b * energy, 1.0)
