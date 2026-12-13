class_name PinGridBody
extends Node3D
## Das STIFTGITTER unter einem Stempel-Tray: je Kreuzung des Zellrasters ein Federstift.
## In Ruhe ein flacher Goldpunkt, oben ein Stahlschaft mit Goldkragen und leuchtendem Kopf in
## der Farbe des Stempels. Ursprung = Mitte des Rasters auf dem Tray-Boden; Kreuzung (cx, cy)
## in Display-Achsen (cx Bild-rechts = lokal +Z, cy Bild-unten = lokal -X).

signal latched(up: bool)

const PIN_TIME := PoolFeederSled.PIN_TIME
const HEIGHT := StampBody.THICK + 0.08
const DOT := 0.18
const DOT_H := 0.012
const SHAFT := 0.12
const COLLAR := 0.24
const COLLAR_H := 0.05
const HEAD := 0.26
const HEAD_H := 0.05
const GOLD := Color(0.95, 0.74, 0.3)

var cols := 0
var rows := 0
var cell := 1.0
var _keys: Array[Vector2i] = []
var _share := {}
var _want := {}
var _color := {}
var _shafts: MultiMeshInstance3D
var _collars: MultiMeshInstance3D
var _heads: MultiMeshInstance3D

func _ready() -> void:
	set_process(false)

func setup(n_cols: int, n_rows: int, cell_world: float) -> void:
	for child in get_children():
		child.free()
	cols = n_cols
	rows = n_rows
	cell = cell_world
	_keys.clear()
	_share.clear()
	_want.clear()
	_color.clear()
	var dots: Array[Transform3D] = []
	for cy in rows + 1:
		for cx in cols + 1:
			var key := Vector2i(cx, cy)
			_keys.append(key)
			_share[key] = 0.0
			_want[key] = false
			dots.append(StationParts.cube(Vector3(DOT, DOT_H, DOT), crossing(key) + Vector3(0, DOT_H * 0.5, 0)))
	StationParts.swarm(self, "Punkte", dots, StationParts.steel(GOLD, 0.25, 0.3))
	_shafts = _multi("Schaefte", StationParts.steel(), false)
	_collars = _multi("Kragen", StationParts.steel(GOLD, 0.25, 0.25), false)
	_heads = _multi("Koepfe", null, true)
	for i in _keys.size():
		_write_pin(i)

func _multi(part: String, material: Material, colored: bool) -> MultiMeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = Vector3.ONE
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.use_colors = colored
	multi.mesh = mesh
	multi.instance_count = _keys.size()
	var node := MultiMeshInstance3D.new()
	node.name = part
	node.multimesh = multi
	if colored:
		var lit := StandardMaterial3D.new()
		lit.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		lit.vertex_color_use_as_albedo = true
		node.material_override = lit
	else:
		node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return node

## Lokaler Fußpunkt einer Kreuzung.
func crossing(key: Vector2i) -> Vector3:
	return Vector3(-(float(key.y) - float(rows) * 0.5), 0.0, float(key.x) - float(cols) * 0.5) * cell

## Die vier Ecken einer Zelle (col, row) als Kreuzungen.
static func corners_of(at: Vector2i) -> Array[Vector2i]:
	return [at, at + Vector2i(1, 0), at + Vector2i(0, 1), at + Vector2i(1, 1)] as Array[Vector2i]

## Der EINE Schreiber: corners = Kreuzung → Farbe des Kopfs; alle übrigen sinken.
## Endzustand zuerst (das Ziel steht), die Fahrt folgt; hart ohne Fahrt und ohne Ton.
func seat(corners: Dictionary, hard := false) -> void:
	var rose := false
	var fell := false
	for key in _keys:
		var up := corners.has(key)
		if up:
			_color[key] = corners[key]
		if up != bool(_want[key]):
			_want[key] = up
			rose = rose or up
			fell = fell or not up
		if hard:
			_share[key] = 1.0 if up else 0.0
	if hard:
		for i in _keys.size():
			_write_pin(i)
		set_process(false)
		return
	if rose or fell:
		set_process(true)
	if rose:
		latched.emit(true)
	elif fell:
		latched.emit(false)
	# Farbwechsel bei stehenden Stiften sofort.
	for i in _keys.size():
		if bool(_want[_keys[i]]):
			_write_pin(i)

func settle_hard() -> void:
	for key in _keys:
		_share[key] = 1.0 if bool(_want[key]) else 0.0
	for i in _keys.size():
		_write_pin(i)
	set_process(false)

func up_count() -> int:
	var n := 0
	for key in _keys:
		if float(_share[key]) > 0.5:
			n += 1
	return n

func wanted(key: Vector2i) -> bool:
	return bool(_want.get(key, false))

func share(key: Vector2i) -> float:
	return float(_share.get(key, 0.0))

func head_color(key: Vector2i) -> Color:
	return _color.get(key, Color.BLACK)

func moving() -> bool:
	return is_processing()

func _process(delta: float) -> void:
	var busy := false
	for i in _keys.size():
		var key := _keys[i]
		var goal := 1.0 if bool(_want[key]) else 0.0
		var now := float(_share[key])
		if is_equal_approx(now, goal):
			continue
		_share[key] = move_toward(now, goal, delta / PIN_TIME)
		_write_pin(i)
		busy = busy or not is_equal_approx(float(_share[key]), goal)
	if not busy:
		set_process(false)

func _write_pin(i: int) -> void:
	var key := _keys[i]
	var s := float(_share[key])
	var foot := crossing(key)
	var top := s * HEIGHT
	var hidden := Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), foot)
	if s <= 0.001:
		_shafts.multimesh.set_instance_transform(i, hidden)
		_collars.multimesh.set_instance_transform(i, hidden)
		_heads.multimesh.set_instance_transform(i, hidden)
		_heads.multimesh.set_instance_color(i, Color.BLACK)
		return
	_shafts.multimesh.set_instance_transform(i, StationParts.cube(Vector3(SHAFT, top, SHAFT), foot + Vector3(0, top * 0.5, 0)))
	_collars.multimesh.set_instance_transform(i, StationParts.cube(Vector3(COLLAR, COLLAR_H, COLLAR),
		foot + Vector3(0, maxf(top - HEAD_H - COLLAR_H * 0.5, COLLAR_H * 0.5), 0)))
	_heads.multimesh.set_instance_transform(i, StationParts.cube(Vector3(HEAD, HEAD_H, HEAD),
		foot + Vector3(0, top - HEAD_H * 0.5, 0)))
	_heads.multimesh.set_instance_color(i, Color(_color.get(key, Color.WHITE), 1.0))

## Lokale Mitte der Zelle (col, row) auf dem Boden.
func cell_center(at: Vector2i) -> Vector3:
	return Vector3(-(float(at.y) + 0.5 - float(rows) * 0.5), 0.0, float(at.x) + 0.5 - float(cols) * 0.5) * cell

## Die Zellen, die ein Stempel mittig auf dem Raster belegt (Drehung 0; leer = paßt nicht).
func centered_cells(offs: Array[Vector2i]) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	if offs.is_empty():
		return out
	var lo := offs[0]
	var hi := offs[0]
	for d in offs:
		lo = Vector2i(mini(lo.x, d.x), mini(lo.y, d.y))
		hi = Vector2i(maxi(hi.x, d.x), maxi(hi.y, d.y))
	var size := hi - lo + Vector2i.ONE
	if size.x > cols or size.y > rows:
		return out
	var start := Vector2i((cols - size.x) / 2, (rows - size.y) / 2)
	for d in offs:
		out.append(start + d - lo)
	return out

## Legt einen Stempel mittig auf das Raster und stellt seine Stifte (Kind des Rasters). Auf
## einem Raster ohne Würfel darunter (Fach, Wanne, Tablett) bleibt er LOSE - große Marken.
func dock(stamp: StampBody, hard := true, look := StampBody.STATE_LOOSE) -> bool:
	var at := centered_cells(StampBody.offsets_of(stamp.pack))
	if at.is_empty():
		return false
	if stamp.get_parent() != self:
		if stamp.get_parent() != null:
			stamp.get_parent().remove_child(stamp)
		add_child(stamp)
	stamp.set_turns(0)
	stamp.position = cell_center(at[0])
	stamp.set_state(look)
	var corners := {}
	for c in at:
		for key in corners_of(c):
			corners[key] = StampBody.tint_of(stamp.pack)
	seat(corners, hard)
	return true
