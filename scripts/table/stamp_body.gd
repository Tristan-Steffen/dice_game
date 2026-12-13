class_name StampBody
extends Node3D
## Der STEMPEL als Körper (Plan docs/plan_stempel_koerper.md): je Zelle ein Glasblock in der
## Sortenfarbe, Zelle = Würfelkante, quadratische Kerben an jeder Zellecke mit Gold-Pad (dort
## greifen die Federstifte), Stahlbrücken zwischen Zellen, Leuchtkontur am Außenumriß, die
## Ladungslampen auf Zelle 0 und je Zelle ihre Wirkungsmarke. Ursprung = Mitte von Zelle 0 auf
## der Unterseite; Display +x = lokal +Z, Display +y = lokal -X. Wenige Draw-Calls (MultiMesh).

const STATE_LOOSE := 0
const STATE_HELD := 1
const STATE_DOCKED := 2

const THICK := 0.24
const NOTCH := 0.15
const PAD_H := 0.014
const BRIDGE_LEN := 0.42
const BRIDGE_W := 0.12
const BRIDGE_H := 0.03
const CONTOUR_W := 0.07
const CONTOUR_H := 0.016
const DOCK_LINE_W := 0.06
## Das Glas liest als getönter BLOCK: kräftige Tönung, helle Kante oben, sichtbare Seiten.
const GLASS_ALPHA := 0.5
## Angedockt liegt das Ergebnis darunter: das Glas tritt zurück, Material und Rune lesen durch.
const GLASS_ALPHA_DOCKED := 0.2
const GLASS_GLOW := 0.72
const CONTOUR_ENERGY := 0.95
const SIDE_W := 0.035
const SIDE_SHARE := 0.62
## Gehalten: ein weicher Schein unter dem Körper hebt ihn vom Brett ab.
const HALO_GROW := 0.34
const HALO_DROP := 0.03
const HALO_ALPHA := 0.32
const LAMP := 0.15
const LAMP_PITCH := 0.24
## Marke: lose groß mittig, gehalten/angedockt klein oben links.
const MARK_SMALL := 0.48
const MARK_CORNER := 0.25
const MARK_LIFT := 0.006
const INVALID := Color(1.0, 0.3, 0.3)
const GOLD := Color(0.95, 0.74, 0.3)
const LAMP_OFF := Color(0.08, 0.08, 0.1)
const MATERIALIZE_FROM := 0.05
const MATERIALIZE_TIME := 0.3
const DEMATERIALIZE_TIME := 0.3
## Überfahren leuchtet die Kontur so viel heller (gedeckelt unter der Bloom-Schwelle).
const HOVER_GAIN := 1.7
const FLARE_GAIN := 1.9
const FLARE_TIME := 0.5
## Die FERTIGUNG: Zelle für Zelle wächst der Stempel aus seinem Raster.
const FABRICATE_TIME := 0.55
const FAB_FROM := 0.05

var pack: Pack
var cell := 1.92
var _offs: Array[Vector2i] = []
var _face: Dictionary = {}
var _state := STATE_LOOSE
var _turns := 0
var _valid := true
var _hovered := false
var _growing := false
var _tint := Color.WHITE
var _marks: Array[Node3D] = []
var _dock_lines: Node3D
var _glass: StandardMaterial3D
var _contour: StandardMaterial3D
var _lamps: MultiMeshInstance3D
var _built := false
var _lit := 0
var _arc_from := Vector3.ZERO
var _arc_to := Vector3.ZERO
var _arc_hump := 0.0
var _move: Tween
var _scale_tween: Tween
var _flare_tween: Tween
var _flare := 0.0
var _halo: Node3D
## Je MultiMesh der Zellen: {node, xfs, cells} - die Fertigung schreibt sie zellweise.
var _fab_parts: Array[Dictionary] = []
var _fab := 1.0
var _fab_tween: Tween

## Die EINE Zellgröße: die Würfelkante (= Brettzelle der Prägebank).
static func default_cell() -> float:
	return DieBuilder.HALF_EXTENT * 2.0 * DiceTrayView.DIE_SCALE

## Die Zellen einer Karte in Ausgangslage (Drehung 0); Seelen-Karte und Katalysator: eine.
static func offsets_of(p: Pack) -> Array[Vector2i]:
	if p != null and p.stamp != null:
		return p.stamp.offsets(0)
	return [Vector2i.ZERO] as Array[Vector2i]

func setup(p: Pack, cell_world := -1.0) -> void:
	pack = p
	cell = cell_world if cell_world > 0.0 else default_cell()
	_offs = offsets_of(p)
	_face = StampShapeView.face_of(p)
	_tint = tint_of(p)
	_build()

## Sortenfarbe samt Stufe (wie die Data-Card).
static func tint_of(p: Pack) -> Color:
	if p == null:
		return Color.WHITE
	return StampStoreView.tier_shade(StampStoreView.pack_tint(p), p.tier)

func cell_count() -> int:
	return _offs.size()

## Lokale Mitte einer Zelle (Drehung 0) relativ zu Zelle 0, auf der Unterseite.
func cell_local(i: int) -> Vector3:
	if i < 0 or i >= _offs.size():
		return Vector3.ZERO
	var d := _offs[i] - _offs[0]
	return Vector3(-float(d.y), 0.0, float(d.x)) * cell

func cell_world(i: int) -> Vector3:
	return global_transform * cell_local(i)

## Die Zelle unter einem lokalen Punkt (-1 = keine).
func cell_at(local: Vector3) -> int:
	for i in _offs.size():
		var c := cell_local(i)
		if absf(local.x - c.x) <= cell * 0.5 and absf(local.z - c.z) <= cell * 0.5:
			return i
	return -1

static func turn_basis(turns: int) -> Basis:
	return Basis(Vector3.UP, -PI * 0.5 * float(posmod(turns, 4)))

func set_turns(n: int) -> void:
	_turns = posmod(n, 4)
	var s := scale
	basis = turn_basis(_turns).scaled(s)

func turns() -> int:
	return _turns

## Wo der Ursprung stehen muß, damit Zelle anchor in dieser Drehung auf world_center liegt.
func origin_for(world_center: Vector3, anchor: int, n_turns: int) -> Vector3:
	return world_center - turn_basis(n_turns) * cell_local(anchor)

## Hart: Zelle anchor auf world_center, gedreht.
func place(world_center: Vector3, anchor: int, n_turns: int) -> void:
	_kill(_move)
	set_turns(n_turns)
	global_position = origin_for(world_center, anchor, n_turns)

# --- Zustand -------------------------------------------------------------------------------

## Der EINE Schreiber des Aussehens: lose, gehalten oder angedockt.
func set_state(state: int) -> void:
	_state = clampi(state, STATE_LOOSE, STATE_DOCKED)
	var small := _state != STATE_LOOSE
	for i in _marks.size():
		var mark := _marks[i]
		var c := cell_local(i)
		if small:
			mark.position = c + Vector3(cell * MARK_CORNER, THICK + MARK_LIFT, -cell * MARK_CORNER)
			mark.scale = Vector3.ONE * MARK_SMALL
		else:
			mark.position = c + Vector3(0.0, THICK + MARK_LIFT, 0.0)
			mark.scale = Vector3.ONE
	if _dock_lines != null:
		_dock_lines.visible = _state == STATE_DOCKED
	if _glass != null:
		_glass.albedo_color.a = GLASS_ALPHA_DOCKED if _state == STATE_DOCKED else GLASS_ALPHA
	if _halo != null:
		_halo.visible = _state == STATE_HELD
	_write_contour()

func state() -> int:
	return _state

func set_valid(ok: bool) -> void:
	if ok == _valid:
		return
	_valid = ok
	_write_contour()

func valid() -> bool:
	return _valid

func contour_color() -> Color:
	return _contour.albedo_color if _contour != null else Color.BLACK

func mark_scale(i: int) -> float:
	return _marks[i].scale.x if i >= 0 and i < _marks.size() else 0.0

## Überfahren (im Lager): die Kontur leuchtet heller.
func set_hovered(on: bool) -> void:
	if on == _hovered:
		return
	_hovered = on
	_write_contour()

func hovered() -> bool:
	return _hovered

func _write_contour() -> void:
	if _contour == null:
		return
	var gain := CONTOUR_ENERGY * (HOVER_GAIN if _hovered else 1.0) * lerpf(1.0, FLARE_GAIN, _flare)
	_contour.albedo_color = INVALID if not _valid else _tint * gain
	_contour.albedo_color.a = 1.0

## Der Lese-Moment: die Kontur blitzt auf und klingt zurück.
func flare() -> void:
	_kill(_flare_tween)
	if not is_inside_tree():
		return
	_flare_tween = create_tween()
	_flare_tween.tween_method(_set_flare, 1.0, 0.0, FLARE_TIME)

func _set_flare(share: float) -> void:
	_flare = share
	_write_contour()

## Ladungen neu lesen (nach dem Prägen).
func set_pack(p: Pack) -> void:
	pack = p
	_write_lamps()

## Kopflos liest eine MultiMesh nichts zurück: gezählt wird der geschriebene Stand.
func lit_lamps() -> int:
	return _lit

func lamp_count() -> int:
	return _lamps.multimesh.instance_count if _lamps != null else 0

# --- Bewegung ------------------------------------------------------------------------------

## Der größte Hub, mit dem der Bogen sein Versprechen hält (schräge Sehne: Scheitel zur hohen
## Seite); die größte Wurzel von 16h² + 8h(d-2k) + d² = 0.
static func arc_hump_cap(from_y: float, to_y: float, peak: float) -> float:
	var d := to_y - from_y
	var k := maxf(from_y, to_y) + maxf(peak, 0.0) - from_y
	if k <= 0.0:
		return absf(d) * 0.25
	return maxf((2.0 * k - d + 2.0 * sqrt(k * (k - d))) * 0.25, 0.0)

## DER TRAGE-BOGEN: XZ gerade, Y als Parabel.
func arc_to(target: Vector3, time: float, peak: float, on_done := Callable()) -> void:
	_kill(_move)
	_arc_from = global_position
	_arc_to = target
	var chord := (_arc_from.y + target.y) * 0.5
	var high := maxf(_arc_from.y, target.y) + maxf(peak, 0.0)
	_arc_hump = minf(maxf(high - chord, 0.0),
		arc_hump_cap(_arc_from.y, target.y, maxf(peak, 0.0)))
	if time <= 0.0 or not is_inside_tree():
		global_position = target
		if on_done.is_valid():
			on_done.call()
		return
	_move = create_tween()
	var fly := _move.tween_method(_set_arc_share, 0.0, 1.0, time)
	fly.set_trans(Tween.TRANS_CUBIC)
	fly.set_ease(Tween.EASE_IN_OUT)
	if on_done.is_valid():
		_move.tween_callback(on_done)

func _set_arc_share(share: float) -> void:
	var at := _arc_from.lerp(_arc_to, share)
	at.y += 4.0 * _arc_hump * share * (1.0 - share)
	global_position = at

## Gleitet auf ein Ziel (Zeiger-Folgen, Andocken).
func glide_to(target: Vector3, time: float) -> void:
	_kill(_move)
	if time <= 0.0 or not is_inside_tree():
		global_position = target
		return
	_move = create_tween()
	var go := _move.tween_property(self, "global_position", target, time)
	go.set_trans(Tween.TRANS_SINE)
	go.set_ease(Tween.EASE_OUT)

func moving() -> bool:
	return _move != null and _move.is_valid() and _move.is_running()

## Hart ans Ende der laufenden Fahrt.
func settle() -> void:
	if moving():
		_move.custom_step(1000.0)
	_kill(_move)

## Erscheint an Ort: wächst aus einem Punkt (die Ankunft im Lager); delay: nur das Wachsen wartet.
func materialize(delay := 0.0) -> void:
	_kill(_scale_tween)
	visible = true
	if not is_inside_tree():
		return
	var full := Vector3.ONE
	scale = full * MATERIALIZE_FROM
	_growing = true
	_scale_tween = create_tween()
	if delay > 0.0:
		_scale_tween.tween_interval(delay)
	var grow := _scale_tween.tween_property(self, "scale", full, MATERIALIZE_TIME)
	grow.set_trans(Tween.TRANS_BACK)
	grow.set_ease(Tween.EASE_OUT)

## Hart ans Ende eines Erscheinens (ein Ausbrennen bleibt, wie es ist).
func settle_scale() -> void:
	if _growing and _scale_tween != null and _scale_tween.is_valid():
		_scale_tween.custom_step(1000.0)
		_kill(_scale_tween)
	_growing = false

func materializing() -> bool:
	return _growing and _scale_tween != null and _scale_tween.is_valid()

## Brennt an Ort aus und gibt sich frei.
func dematerialize() -> void:
	_kill(_scale_tween)
	_growing = false
	if not is_inside_tree():
		queue_free()
		return
	_scale_tween = create_tween()
	var shrink := _scale_tween.tween_property(self, "scale", Vector3.ONE * MATERIALIZE_FROM,
		DEMATERIALIZE_TIME)
	shrink.set_trans(Tween.TRANS_QUAD)
	shrink.set_ease(Tween.EASE_IN)
	_scale_tween.tween_callback(queue_free)

func dematerializing() -> bool:
	return _scale_tween != null and _scale_tween.is_valid()

func _kill(tween: Tween) -> void:
	if tween != null and tween.is_valid():
		tween.kill()

# --- Lage auf einem Platz ------------------------------------------------------------------

## Der Umriß in Ausgangslage (lokal, x = Welt-X, y = Welt-Z), relativ zum Ursprung.
func footprint_local() -> Rect2:
	var out := Rect2()
	for i in _offs.size():
		var c := cell_local(i)
		var r := Rect2(Vector2(c.x, c.z) - Vector2.ONE * cell * 0.5, Vector2.ONE * cell)
		out = r if i == 0 else out.merge(r)
	return out

## Die Mitte des Umrisses (lokal, auf der Unterseite).
func center_local() -> Vector3:
	var c := footprint_local().get_center()
	return Vector3(c.x, 0.0, c.y)

## Das Maß des Umrisses in Welt (x = Welt-X, y = Welt-Z) in der jetzigen Drehung.
func footprint_world() -> Vector2:
	var f := footprint_local().size
	return f if _turns % 2 == 0 else Vector2(f.y, f.x)

## Der EINE harte Schreiber eines Liegeplatzes: die MITTE des Umrisses auf at, Unterseite auf at.y.
func lie_on_glass(at: Vector3) -> void:
	_kill(_move)
	global_position = at - turn_basis(_turns) * center_local()

## Wo die Mitte gerade liegt (Unterseite).
func glass_position() -> Vector3:
	return global_position + turn_basis(_turns) * center_local()

## Wohin der Ursprung muß, damit die Mitte auf at liegt.
func origin_centered(at: Vector3) -> Vector3:
	return at - turn_basis(_turns) * center_local()

func busy() -> bool:
	return moving()

## So hoch ragt er über seine Auflage.
static func body_height() -> float:
	return THICK + CONTOUR_H + MARK_LIFT

# --- Die FERTIGUNG ---------------------------------------------------------------------

## Zelle für Zelle wächst der Stempel (Zelle 0 zuerst). Endzustand zuerst: wer settle_fabricate
## ruft, hat ihn fertig. delay wartet, time ist die ganze Fertigung.
func fabricate(delay := 0.0, time := FABRICATE_TIME) -> void:
	_kill(_fab_tween)
	visible = true
	_set_fab(0.0)
	if not is_inside_tree() or time <= 0.0:
		_set_fab(1.0)
		return
	_fab_tween = create_tween()
	if delay > 0.0:
		_fab_tween.tween_interval(delay)
	_fab_tween.tween_method(_set_fab, 0.0, 1.0, time)

func settle_fabricate() -> void:
	_kill(_fab_tween)
	_set_fab(1.0)

func fabricating() -> bool:
	return _fab_tween != null and _fab_tween.is_valid() and _fab < 1.0

## Wie weit die Fertigung ist (0..1).
func fab_share() -> float:
	return _fab

## Wie viele Zellen schon ganz stehen.
func cells_built() -> int:
	return floori(_fab * float(_offs.size()) + 0.0001)

func _set_fab(share: float) -> void:
	_fab = clampf(share, 0.0, 1.0)
	var n := float(maxi(_offs.size(), 1))
	for part: Dictionary in _fab_parts:
		var node: MultiMeshInstance3D = part["node"]
		if not is_instance_valid(node):
			continue
		var xfs: Array = part["xfs"]
		var cells: Array = part["cells"]
		for k in xfs.size():
			var grow := clampf(_fab * n - float(int(cells[k])), 0.0, 1.0)
			var xf: Transform3D = xfs[k]
			if grow >= 1.0:
				node.multimesh.set_instance_transform(k, xf)
			else:
				var s := lerpf(FAB_FROM, 1.0, grow) if grow > 0.0 else 0.0001
				node.multimesh.set_instance_transform(k, Transform3D(xf.basis.scaled_local(Vector3.ONE * s), xf.origin))
	for i in _marks.size():
		_marks[i].visible = _fab * n >= float(i) + 0.999
	if _lamps != null:
		_lamps.visible = _fab >= 0.999

# --- Bau -----------------------------------------------------------------------------------

func _build() -> void:
	for child in get_children():
		child.free()
	_marks.clear()
	var at_set := {}
	for i in _offs.size():
		at_set[_offs[i]] = i
	_glass = StandardMaterial3D.new()
	_glass.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_glass.albedo_color = Color(_tint * GLASS_GLOW, GLASS_ALPHA)
	_glass.cull_mode = BaseMaterial3D.CULL_BACK
	_contour = StationParts.lit(_tint)
	var glass: Array[Transform3D] = []
	var pads: Array[Transform3D] = []
	var contour: Array[Transform3D] = []
	var sides: Array[Transform3D] = []
	var bridges: Array[Transform3D] = []
	var lines: Array[Transform3D] = []
	var halo: Array[Transform3D] = []
	var owners := {"glass": [], "pads": [], "contour": [], "sides": [], "bridges": []}
	var inner := cell - NOTCH * 2.0
	var half := cell * 0.5
	for i in _offs.size():
		var c := cell_local(i)
		var mid := c + Vector3(0.0, THICK * 0.5, 0.0)
		# Kreuzform: Mittelband und zwei Seitenbänder, die Ecken bleiben frei (Kerben).
		glass.append(StationParts.cube(Vector3(inner, THICK, cell), mid))
		halo.append(StationParts.cube(Vector3(cell + HALO_GROW, 0.002, cell + HALO_GROW),
			c + Vector3(0.0, -HALO_DROP, 0.0)))
		for side: float in [-1.0, 1.0]:
			glass.append(StationParts.cube(Vector3(NOTCH, THICK, inner),
				mid + Vector3(side * (half - NOTCH * 0.5), 0.0, 0.0)))
			for side_z: float in [-1.0, 1.0]:
				pads.append(StationParts.cube(Vector3(NOTCH * 0.86, PAD_H, NOTCH * 0.86),
					c + Vector3(side * (half - NOTCH * 0.5), PAD_H * 0.5, side_z * (half - NOTCH * 0.5))))
				owners["pads"].append(i)
		for k in 3:
			owners["glass"].append(i)
		# Kontur dort, wo kein Nachbar ist; Brücke zum rechten und unteren Nachbarn.
		for d: Vector2i in BossStamp.DIRECTIONS:
			var local_d := Vector3(-float(d.y), 0.0, float(d.x))
			var edge := c + local_d * (half - CONTOUR_W * 0.5) + Vector3(0.0, THICK + CONTOUR_H * 0.5, 0.0)
			var along_z := d.y != 0
			if not at_set.has(_offs[i] + d):
				var size := Vector3(CONTOUR_W, CONTOUR_H, inner) if along_z else Vector3(inner, CONTOUR_H, CONTOUR_W)
				contour.append(StationParts.cube(size, edge))
				owners["contour"].append(i)
				# Die Seitenwand: ein schmales Lichtband über die ganze Dicke, eine Spur außen.
				var wall := c + local_d * (half - SIDE_W * 0.5) + Vector3(0.0, THICK * 0.5, 0.0)
				var wsize := Vector3(SIDE_W, THICK, inner) if along_z else Vector3(inner, THICK, SIDE_W)
				sides.append(StationParts.cube(wsize, wall))
				owners["sides"].append(i)
			elif d == Vector2i(1, 0) or d == Vector2i(0, 1):
				var seam := c + local_d * half + Vector3(0.0, THICK + BRIDGE_H * 0.5, 0.0)
				var bsize := Vector3(BRIDGE_LEN, BRIDGE_H, BRIDGE_W) if along_z else Vector3(BRIDGE_W, BRIDGE_H, BRIDGE_LEN)
				bridges.append(StationParts.cube(bsize, seam))
				owners["bridges"].append(i)
		lines.append(StationParts.cube(Vector3(DOCK_LINE_W, CONTOUR_H, inner * 0.8),
			c + Vector3(-half + NOTCH + DOCK_LINE_W, THICK + CONTOUR_H * 0.5, 0.0)))
		var mark := _build_mark(entry_of(i))
		mark.name = "Marke%d" % i
		add_child(mark)
		_marks.append(mark)
	_fab_parts.clear()
	var halo_mat := StandardMaterial3D.new()
	halo_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	halo_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	halo_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	halo_mat.albedo_color = Color(_tint * 0.7, HALO_ALPHA)
	_halo = StationParts.swarm(self, "Schein", halo, halo_mat)
	_halo.visible = false
	var g := StationParts.swarm(self, "Glas", glass, _glass)
	g.sorting_offset = -0.1
	_note_fab(g, glass, owners["glass"])
	_note_fab(StationParts.swarm(self, "Pads", pads, StationParts.steel(GOLD, 0.25, 0.25)), pads, owners["pads"])
	_note_fab(StationParts.swarm(self, "Kontur", contour, _contour), contour, owners["contour"])
	var side_mat := StandardMaterial3D.new()
	side_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	side_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	side_mat.albedo_color = Color(_tint * SIDE_SHARE, 0.85)
	_note_fab(StationParts.swarm(self, "Seiten", sides, side_mat), sides, owners["sides"])
	if not bridges.is_empty():
		_note_fab(StationParts.swarm(self, "Bruecken", bridges, StationParts.steel()), bridges, owners["bridges"])
	_dock_lines = StationParts.swarm(self, "Docklinie", lines, StationParts.lit(_tint * 0.8))
	_build_lamps()
	_built = true
	set_turns(_turns)
	set_state(_state)
	_set_fab(_fab)

func _note_fab(node: MultiMeshInstance3D, xfs: Array[Transform3D], cells: Array) -> void:
	if node != null:
		_fab_parts.append({"node": node, "xfs": xfs.duplicate(), "cells": cells})

## Die Zelle i der Fläche ({} bei Seele/Katalysator ohne Zelle).
func entry_of(i: int) -> Dictionary:
	var cells: Array = _face.get("cells", [])
	return (cells[i] as Dictionary).get("cell", {}) if i < cells.size() else {}

func _build_mark(entry: Dictionary) -> Node3D:
	var node := Node3D.new()
	var soul := StampShapeView.soul_id(_face)
	var side := cell * 0.62
	if soul != "":
		var glow := StampShapeView.soul_glow(soul)
		StationParts.box(node, "Seele", Vector3(side, 0.01, side), Vector3(0, 0.005, 0), StationParts.lit(glow * 0.55))
		_text(node, Essence.symbol_of(soul), side * 0.6, glow.lerp(Color.WHITE, 0.4))
		return node
	match StampNet.kind_of(entry):
		StampNet.KIND_VALUE:
			_text(node, "+%d" % int(entry.get("value", 0)), side * 0.62, PressNetView.VALUE_TINT)
		StampNet.KIND_FACTOR:
			_text(node, StampNet.factor_glyph(int(entry.get("value", 1))), side * 0.62,
				StampStoreView.MULTIPLIER_TINT.lightened(0.35))
		StampNet.KIND_OPERATOR:
			_text(node, StampNet.operator_cell_glyph(entry), side * 0.62, PressNetView.OPERATOR_TINT)
		StampNet.KIND_MATERIAL:
			var color := DieMaterial.tint_for(String(entry.get("id", "")), 1)
			StationParts.box(node, "Material", Vector3(side, 0.012, side), Vector3(0, 0.006, 0), StationParts.lit(color))
		StampNet.KIND_RUNE:
			var rune := Rune.by_id(String(entry.get("id", "")))
			if rune != null:
				var mesh := MeshInstance3D.new()
				mesh.name = "Rune"
				mesh.mesh = DrumFaceDress.glyph_mesh(rune.glyph, side, side * 0.09, 0.004)
				mesh.material_override = StationParts.lit(rune.tint)
				node.add_child(mesh)
		StampNet.KIND_DOPE:
			var gem := StationParts.box(node, "Veredelung", Vector3(side * 0.5, 0.012, side * 0.5),
				Vector3(0, 0.006, 0), StationParts.lit(Color("#9be7ff")))
			gem.rotation.y = PI * 0.25
		StampNet.KIND_POINTER:
			_arrow(node, entry.get("dir", Vector2i(1, 0)), side)
		StampShapeView.KIND_CATALYST:
			_text(node, "KAT", side * 0.4, StampShapeView.CATALYST_TINT)
	return node

func _text(host: Node3D, text: String, height: float, color: Color) -> void:
	var label := StationParts.label(host, "Text", text, Vector3(0, 0.004, 0), height, color)
	label.font = DieFaceDisplay.NUMBER_FONT

## Ein Pfeil in Richtung dir (Display-Achsen), dreht mit dem Körper.
func _arrow(host: Node3D, dir: Variant, side: float) -> void:
	var d: Vector2i = dir if dir is Vector2i else Vector2i(1, 0)
	var axis := Vector3(-float(d.y), 0.0, float(d.x))
	var arrow := Node3D.new()
	arrow.name = "Pfeil"
	# looking_at richtet -Z auf das Ziel: die Spitze liegt bei -Z.
	arrow.basis = Basis.looking_at(axis, Vector3.UP)
	host.add_child(arrow)
	var mat := StationParts.lit(DieNetView.POINTER_COLOR)
	StationParts.box(arrow, "Schaft", Vector3(side * 0.12, 0.012, side * 0.5), Vector3(0, 0.006, side * 0.08), mat)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_normal(Vector3.UP)
	var w := side * 0.28
	for v: Vector3 in [Vector3(-w, 0.012, -side * 0.12), Vector3(0, 0.012, -side * 0.42), Vector3(w, 0.012, -side * 0.12)]:
		tool.add_vertex(v)
	var head := MeshInstance3D.new()
	head.name = "Spitze"
	head.mesh = tool.commit()
	var head_mat := StationParts.lit(DieNetView.POINTER_COLOR)
	head_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	head.material_override = head_mat
	arrow.add_child(head)

func _build_lamps() -> void:
	var total := maxi(pack.charges_max if pack != null else 0, 0)
	var mesh := BoxMesh.new()
	mesh.size = Vector3(LAMP, 0.02, LAMP)
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.use_colors = true
	multi.mesh = mesh
	multi.instance_count = total
	var c := cell_local(0)
	for k in total:
		var at := c + Vector3(-cell * 0.5 + NOTCH + LAMP, THICK + 0.01,
			cell * 0.5 - NOTCH - LAMP - float(k) * LAMP_PITCH)
		multi.set_instance_transform(k, Transform3D(Basis(), at))
	_lamps = MultiMeshInstance3D.new()
	_lamps.name = "Lampen"
	_lamps.multimesh = multi
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	_lamps.material_override = mat
	_lamps.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_lamps)
	_write_lamps()

func _write_lamps() -> void:
	if _lamps == null:
		return
	var lit := pack.charges if pack != null else 0
	_lit = mini(lit, _lamps.multimesh.instance_count)
	for k in _lamps.multimesh.instance_count:
		_lamps.multimesh.set_instance_color(k, GOLD if k < lit else LAMP_OFF)
