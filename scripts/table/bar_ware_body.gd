class_name BarWareBody
extends Node3D
## Die WANNE unter den Abschnitten des mittleren Balkens: ein verglaster Schacht im Tisch, je Abschnitt ein ROHLING
## (LootBlank) auf seiner Bühne, im letzten zwei. Verdientes rutscht vorn (Welt −X) unter den Tisch zur Grube.
## Lokal: Ursprung = Mitte der Öffnung auf der Tischfläche, +X Bild-oben, +Z Bild-rechts. Nichts ragt darüber.

const AIR := 0.12
## So tief liegt die Oberkante der Ware unter der Fläche.
const GLASS_GAP := 0.14
const GLASS_Y := -0.035
const RIM := 0.07
const FIN := 0.05
const FIN_H := 0.5
const PLATE_H := 0.08
const LEAN_MAX := 1.2

const RISE_TIME := 0.55
const RISE_STAGGER := 0.09
const SINK_TIME := 0.35
const SLIDE_TIME := 0.36
## Vom Ende der Rutsche bis zum Einlauf der Grube, und so viel später folgt das zweite Stück.
const UNDER_TIME := 0.14
const PAIR_GAP := 0.1

const WALL_COLOR := Color(0.12, 0.13, 0.165)
const FLOOR_COLOR := Color(0.03, 0.033, 0.045)
const STEEL_COLOR := Color(0.3, 0.32, 0.37)
const PLATE_COLOR := Color(0.09, 0.1, 0.13)
const LIGHT_COLOR := Color(0.55, 0.72, 0.95)

var half := Vector2.ZERO
var depth := 0.0
var _clock := 0.0
var _open := false
var _cells: Array[Rect2] = []
## Je Abschnitt {} oder {key, kind, count, mode ("rest"|"rise"|"send"|"sent"), t0, plate: {node, home}, blanks: [{node, home}]}.
var _wares: Array[Dictionary] = []
## Was ohne send ging, versinkt.
var _sinking: Array[Dictionary] = []
var _seated: Array = []
var _fins: Node3D
var _plate_skin: ShaderMaterial

## rect_world: die Öffnung (x = Welt-X, y = Welt-Z). Baut nur bei neuem Maß.
func setup(rect_world: Rect2, table_y := 0.0) -> void:
	position = Vector3(rect_world.get_center().x, table_y, rect_world.get_center().y)
	var next := rect_world.size * 0.5
	if next.is_equal_approx(half):
		return
	half = next
	depth = depth_for(half.x * 2.0)
	_wares.clear()
	_sinking.clear()
	_seated = []
	for child in get_children():
		child.free()
	_build_shell()
	visible = _open

# --- Lage (rein) -----------------------------------------------------------------------------------

## So weit richtet sich ein langes Stück auf, damit es in room (Bild-hoch) paßt.
static func lean_for(size: Vector3, room: float) -> float:
	var lean := 0.0
	while lean < LEAN_MAX and size.x * cos(lean) + size.y * sin(lean) > room:
		lean += 0.02
	return lean

static func depth_for(wide: float) -> float:
	var deep := 0.0
	for kind: String in [PotPrize.ITEM_STAMP, PotPrize.ITEM_SOUL, PotPrize.ITEM_PART, PotPrize.ITEM_MONEY, PotPrize.ITEM_ENERGY]:
		var size := LootBlank.size_of(kind)
		if kind == PotPrize.ITEM_STAMP or kind == PotPrize.ITEM_SOUL:
			deep = maxf(deep, size.x * sin(lean_for(size, wide - AIR * 2.0)) + size.y * 2.0)
		else:
			deep = maxf(deep, size.y * 2.0)
	return GLASS_GAP + deep + 0.3

## Die Lagen der count Rohlinge einer Zelle (lokal zu ihrer Mitte), die oberste zuerst.
static func poses(kind: String, count: int, cell: Vector2) -> Array[Transform3D]:
	var size := LootBlank.size_of(kind)
	var room := cell.x - AIR * 2.0
	var turn := Basis()
	var lean := 0.0
	var span := size
	if kind == PotPrize.ITEM_STAMP or kind == PotPrize.ITEM_SOUL:
		lean = lean_for(size, room)
		turn = Basis(Vector3.BACK, lean)
	elif size.x > room:
		turn = Basis(Vector3.UP, -PI * 0.5)
		span = Vector3(size.z, size.y, size.x)
	var out: Array[Transform3D] = []
	var deep := span.x * cos(lean) + span.y * sin(lean)
	var shift := Vector2.ZERO
	var stacked := false
	if count > 1:
		shift.y = clampf(cell.y - AIR - span.z, 0.0, span.z * 1.06)
		if shift.y < span.z:
			# Zu schmal nebeneinander: runde Stapel weichen in die Tiefe aus, alles andere liegt übereinander.
			shift.x = clampf(room - deep, 0.0, deep) if lean <= 0.0 else 0.0
			var apart := shift.length() if kind == PotPrize.ITEM_MONEY else maxf(shift.x / deep, shift.y / span.z) * span.z
			stacked = apart < span.z * 0.94
	for i in count:
		var side := float(i) - float(count - 1) * 0.5
		var at := Vector3(shift.x * side, 0.0, shift.y * side)
		# Bodenmitte so, daß die höchste Kante GLASS_GAP unter der Fläche liegt und die Hülle mittig in der Zelle.
		at += Vector3(span.y * sin(lean) * 0.5, -GLASS_GAP - span.y * cos(lean) - span.x * sin(lean) * 0.5, 0.0)
		if stacked:
			at -= turn.y * span.y * float(i) * 1.04
		out.append(Transform3D(turn, at))
	return out

## Zeit vom Abruf, bis das erste Stück am Einlauf der Grube ist.
static func send_time() -> float:
	return SLIDE_TIME + UNDER_TIME

# --- Schreiber -------------------------------------------------------------------------------------

## state: {open, cells: Array[Rect2] (Welt wie setup), wares: [{key, kind, count}] ({} = leere Stelle)}. Neues steigt von
## unten auf, Fortes versinkt; was send holte, bleibt fort, solange sein key noch dasteht.
func seat(state: Dictionary, hard := false) -> void:
	var open := bool(state.get("open", false))
	var cells: Array = state.get("cells", [])
	var wares: Array = state.get("wares", []) if open else []
	var sig := [open, cells.duplicate(), wares.duplicate(true)]
	if sig == _seated:
		if hard:
			settle_hard()
		return
	_seated = sig
	if not open:
		_open = false
		visible = false
		_drop_all()
		set_process(false)
		return
	_open = true
	visible = true
	var laid: Array[Rect2] = []
	laid.assign(cells)
	var moved := laid != _cells
	if moved:
		_cells = laid
		_build_fins()
	var fresh := 0
	for k in maxi(wares.size(), _wares.size()):
		if k >= _wares.size():
			_wares.append({})
		var next: Dictionary = wares[k] if k < wares.size() and k < _cells.size() else {}
		var old := _wares[k]
		if not old.is_empty() and not next.is_empty() and old["key"] == next["key"]:
			if moved:
				_place(old, k)
			continue
		if not old.is_empty():
			if String(old["mode"]) in ["send", "sent"]:
				_sinking.append(old)
			else:
				old["mode"] = "sink"
				old["t0"] = _clock
				_sinking.append(old)
		_wares[k] = {}
		if not next.is_empty():
			_wares[k] = _make(next, k, _clock + RISE_STAGGER * float(fresh))
			fresh += 1
	_wares.resize(mini(wares.size(), _cells.size()))
	if hard:
		settle_hard()
	else:
		_write()
		set_process(true)

## Die Ware der Zelle k rutscht zur Grube; Rückgabe = Zeit, bis sie am Einlauf ist (0 = da liegt nichts).
func send(k: int) -> float:
	if not _open or k < 0 or k >= _wares.size() or _wares[k].is_empty() or String(_wares[k]["mode"]) in ["send", "sent"]:
		return 0.0
	_wares[k]["mode"] = "send"
	_wares[k]["t0"] = _clock
	set_process(true)
	return send_time()

## Der harte Weg: Steigendes steht, Rutschendes und Sinkendes ist fort.
func settle_hard() -> void:
	for ware in _sinking:
		_free_ware(ware)
	_sinking.clear()
	for ware in _wares:
		if not ware.is_empty():
			ware["mode"] = "sent" if String(ware["mode"]) in ["send", "sent"] else "rest"
	_write()
	set_process(false)

func animating() -> bool:
	if not _sinking.is_empty():
		return true
	for ware in _wares:
		if not ware.is_empty() and not String(ware["mode"]) in ["rest", "sent"]:
			return true
	return false

## Die sichtbaren Rohlinge der Zelle k.
func blanks_in(k: int) -> Array[Node3D]:
	var out: Array[Node3D] = []
	if k >= 0 and k < _wares.size() and not _wares[k].is_empty():
		for blank: Dictionary in _wares[k]["blanks"]:
			if (blank["node"] as Node3D).visible:
				out.append(blank["node"])
	return out

func _process(delta: float) -> void:
	tick(delta)

## Ein Zeitschritt (auch für Tests).
func tick(delta: float) -> void:
	_clock += delta
	for ware in _wares:
		if ware.is_empty():
			continue
		var t := _clock - float(ware["t0"])
		if String(ware["mode"]) == "rise" and t >= RISE_TIME:
			ware["mode"] = "rest"
		elif String(ware["mode"]) == "send" and t >= _send_span(ware):
			ware["mode"] = "sent"
	for ware: Dictionary in _sinking.duplicate():
		var span := SINK_TIME if String(ware["mode"]) == "sink" else _send_span(ware)
		if String(ware["mode"]) == "sent" or _clock - float(ware["t0"]) >= span:
			_free_ware(ware)
			_sinking.erase(ware)
	_write()
	if not animating():
		set_process(false)

static func _send_span(ware: Dictionary) -> float:
	return maxf(SLIDE_TIME + PAIR_GAP * float((ware["blanks"] as Array).size() - 1), SLIDE_TIME * 0.5 + SINK_TIME)

func _write() -> void:
	for ware in _wares:
		if not ware.is_empty():
			_write_ware(ware)
	for ware in _sinking:
		_write_ware(ware)

func _write_ware(ware: Dictionary) -> void:
	var t := _clock - float(ware["t0"])
	var drop := 0.0
	var plate_drop := 0.0
	var mode := String(ware["mode"])
	match mode:
		"rise":
			drop = depth * (1.0 - _out(t / RISE_TIME))
			plate_drop = drop
		"sink":
			drop = depth * _in(t / SINK_TIME)
			plate_drop = drop
		"send":
			plate_drop = depth * _in((t - SLIDE_TIME * 0.5) / SINK_TIME)
	var plate: Dictionary = ware["plate"]
	(plate["node"] as Node3D).transform = (plate["home"] as Transform3D).translated(Vector3.DOWN * plate_drop)
	(plate["node"] as Node3D).visible = mode != "sent" and plate_drop < depth
	var blanks: Array = ware["blanks"]
	for i in blanks.size():
		var node: Node3D = blanks[i]["node"]
		var home: Transform3D = blanks[i]["home"]
		if mode != "send":
			node.visible = mode != "sent" and drop < depth
			node.transform = home.translated(Vector3.DOWN * drop)
			continue
		var u := clampf((t - PAIR_GAP * float(i)) / SLIDE_TIME, 0.0, 1.0)
		node.visible = u < 1.0
		var ahead := _in(u)
		var way := -home.basis.x if home.basis.x.y > 0.05 else Vector3.LEFT
		var size: Vector3 = ware["size"]
		# Flaches senkt sich erst unter die Lippe, dann fährt es hinaus.
		var dip := 0.0 if home.basis.x.y > 0.05 else (size.y * 0.5 + 0.3) * _out(minf(u * 1.8, 1.0))
		node.transform = home.translated(way * ahead * (half.x * 2.0 + maxf(size.x, size.z)) + Vector3.DOWN * dip)

# --- Aufbau ----------------------------------------------------------------------------------------

func _make(next: Dictionary, k: int, t0: float) -> Dictionary:
	var kind := String(next["kind"])
	var ware := {"key": next["key"], "kind": kind, "count": maxi(int(next.get("count", 1)), 1), "mode": "rise", "t0": t0,
		"size": LootBlank.size_of(kind), "blanks": [], "plate": {}}
	for i in int(ware["count"]):
		var node := LootBlank.make(kind)
		add_child(node, true)
		(ware["blanks"] as Array).append({"node": node})
	var plate := MeshInstance3D.new()
	plate.name = "Buehne"
	plate.mesh = BoxMesh.new()
	plate.material_override = _plate_skin
	plate.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(plate)
	ware["plate"] = {"node": plate}
	_place(ware, k)
	return ware

func _place(ware: Dictionary, k: int) -> void:
	var cell := _local_cell(k)
	var mid := Vector3(cell.get_center().x, 0.0, cell.get_center().y)
	var lay := poses(String(ware["kind"]), int(ware["count"]), cell.size)
	var blanks: Array = ware["blanks"]
	for i in blanks.size():
		blanks[i]["home"] = lay[i].translated(mid)
	# Die Bühne trägt das unterste Stück, so breit wie die Zelle.
	var last: Transform3D = lay[lay.size() - 1]
	var tilted := last.basis.x.y > 0.05
	var size: Vector3 = ware["size"]
	var long := size.x if tilted else cell.size.x - AIR
	((ware["plate"]["node"] as MeshInstance3D).mesh as BoxMesh).size = Vector3(long, PLATE_H, cell.size.y - AIR * 2.0)
	var basis_of := last.basis if tilted else Basis()
	var at := Vector3(last.origin.x if tilted else 0.0, last.origin.y, 0.0) - basis_of.y * (PLATE_H * 0.5 + 0.01)
	ware["plate"]["home"] = Transform3D(basis_of, at + mid)

func _local_cell(k: int) -> Rect2:
	return Rect2(_cells[k].position - Vector2(position.x, position.z), _cells[k].size)

func _free_ware(ware: Dictionary) -> void:
	for blank: Dictionary in ware["blanks"]:
		(blank["node"] as Node3D).queue_free()
	(ware["plate"]["node"] as Node3D).queue_free()

func _drop_all() -> void:
	for ware in _wares + _sinking:
		if not ware.is_empty():
			_free_ware(ware)
	_wares.clear()
	_sinking.clear()

static func _skin(finish: int, base: Color, power := 0.0) -> ShaderMaterial:
	var skin := ShaderMaterial.new()
	skin.shader = preload("res://assets/shaders/secret_shop_skin.gdshader")
	skin.set_shader_parameter("finish", finish)
	skin.set_shader_parameter("base", base)
	skin.set_shader_parameter("light", LIGHT_COLOR)
	skin.set_shader_parameter("power", power)
	return skin

## Drei Wände, ein fast schwarzer Boden, vorn nur eine Lippe: darunter ist die Rutsche offen.
func _build_shell() -> void:
	var wall := _skin(3, WALL_COLOR, 0.2)
	wall.set_shader_parameter("rise", Vector2(position.y - depth, position.y))
	var steel := _skin(0, STEEL_COLOR)
	_plate_skin = _skin(0, PLATE_COLOR)
	var top := -LiftShaftView.FLOOR_CLEAR
	var high := depth + top
	var wide := half.y * 2.0
	StationParts.box(self, "WandHinten", Vector3(0.1, high, wide + 0.2), Vector3(half.x + 0.05, top - high * 0.5, 0.0), wall)
	for side: float in [-1.0, 1.0]:
		StationParts.box(self, "WandSeite", Vector3(half.x * 2.0, high, 0.1), Vector3(0.0, top - high * 0.5, side * (half.y + 0.05)), wall)
	StationParts.box(self, "Lippe", Vector3(0.1, 0.3, wide + 0.2), Vector3(-half.x - 0.05, top - 0.15, 0.0), wall)
	StationParts.box(self, "Schlitz", Vector3(0.04, high - 0.3, wide), Vector3(-half.x - 0.1, top - 0.3 - (high - 0.3) * 0.5, 0.0), StationParts.lit(FLOOR_COLOR))
	StationParts.box(self, "Boden", Vector3(half.x * 2.0 + 0.2, 0.1, wide + 0.2), Vector3(0.0, -depth - 0.05, 0.0), StationParts.lit(FLOOR_COLOR))
	StationParts.swarm(self, "Rahmen", StationParts.frame_boxes(Vector2.ZERO, half * 2.0, half * 2.0 - Vector2.ONE * RIM * 2.0,
		top - 0.04, 0.05), steel)
	var glass := MeshInstance3D.new()
	glass.name = "Scheibe"
	var pane := PlaneMesh.new()
	pane.size = half * 2.0
	glass.mesh = pane
	var skin := ShaderMaterial.new()
	skin.shader = preload("res://assets/shaders/bar_well_glass.gdshader")
	skin.set_shader_parameter("size", half * 2.0)
	glass.material_override = skin
	glass.position.y = GLASS_Y + 0.01
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(glass)
	_fins = Node3D.new()
	_fins.name = "Stege"
	add_child(_fins)

## Zwischen zwei Zellen ein schmaler Steg.
func _build_fins() -> void:
	for child in _fins.get_children():
		child.free()
	var bars: Array[Transform3D] = []
	for k in range(1, _cells.size()):
		var z := (_local_cell(k - 1).end.y + _local_cell(k).position.y) * 0.5
		bars.append(StationParts.cube(Vector3(half.x * 2.0 - RIM * 2.0, FIN_H, FIN), Vector3(0.0, -0.06 - FIN_H * 0.5, z)))
	if not bars.is_empty():
		StationParts.swarm(_fins, "Steg", bars, _skin(0, STEEL_COLOR))

static func _in(u: float) -> float:
	u = clampf(u, 0.0, 1.0)
	return u * u

static func _out(u: float) -> float:
	u = 1.0 - clampf(u, 0.0, 1.0)
	return 1.0 - u * u * u
