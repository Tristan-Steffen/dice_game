class_name PotLootBody
extends Node3D
## Die BEUTE des Topfs (docs/plan_topf_beute.md): geprägte Stücke als echte Körper (Riegel für Stempel
## und Seelen, Modul, Diskette) still im Schacht auf einem Ring um den Gem-Haufen; sie sinken mit dem
## Boden. Neue fallen aus dem Einlauf, verlorene rutschen zum Abfluß, beim Nehmen steigen sie und liegen
## samt den ausgeworfenen Gewinnen als Reihe auf dem Glas. seat ist der EINE Schreiber.
## Lokal = Ursprung des PotFloorBody (y 0 ist das Glas, x Bild-oben, z Bild-rechts).

const KIND_STICK := "stick"
const KIND_PART := "part"
const KIND_DISK := "disk"
## Der Ring: Anteil der Mulde, auf dem die Mitten liegen (der flache Boden endet bei FLAT_RHO).
const RING_RHO := 0.5
const RING_STEPS := 240
const RING_GAP := 0.4
## Paßt der Ring nicht, legt sich eine zweite Lage versetzt darüber.
const LAYER_LIFT := 0.3
const FOLLOW := 10.0
## Prägung: das Licht im Einlauf, dann der Fall auf den Ring.
const MINT_TIME := 0.35
const MINT_RADIUS := 0.9
const FALL_TIME := 0.85
const FALL_HUMP := 0.8
const DRAIN_TIME := 0.9
const RISE_TIME := 0.8
const RISE_STAGGER := 0.12
const RISE_HUMP := 1.4
const EJECT_TIME := PotBlobBody.EJECT_TIME
const TAKE_TIME := 0.35
## Die Reihe auf dem Glas: Mitte so weit unter der Grubenmitte, so viel Luft zwischen den Stücken.
const SHELF_X := -2.0
const SHELF_GAP := 0.4
const SHELF_PITCH := 4.6
const SHELF_SPAN := 25.0
const SHELF_ROW_STEP := 5.0

## key -> {node, kind, item, foot: Vector2, place ("ring"|"shelf"), mode, t0, from: Vector3}
var _pieces := {}
var _ring: Array[String] = []
var _plan: Array[String] = []
var _plan_feet: Array[Vector2] = []
var _half := Vector2(5.9, 12.58)
var _depth := PotFloorBody.BOWL_DEPTH
## Das Höhenfeld des Gem-Haufens [heights, dims] (PotFloorBody.pile_field): die Beute liegt obenauf.
var _pile: Array = []
var _inlet := Vector3(5.0, PotFloorBody.INLET_Y, 0.0)
var _eject_from := PotFloorBody.MERGE_POINT
var _clock := 0.0
var _glow: MeshInstance3D
var _glow_material: StandardMaterial3D
var _glow_t0 := -100.0
var _ring_sig: Array = []
var _ring_cache: Array[Dictionary] = []
var _shelf_sig: Array[Vector2] = []
var _shelf_cache: Array[Dictionary] = []

## state: {loot: Array (im Schacht), shelf: Array (auf dem Glas), plan: Array (alles, was auf das Glas
## kommt, in Reihenfolge; fehlt es, die shelf), half, depth, pile ([heights, dims]), inlet, eject_from}.
## Weich: Neues im Schacht fällt aus dem Einlauf, Fortes rutscht zum Abfluß, vom Schacht aufs Glas
## steigt es, Neues auf dem Glas fliegt aus eject_from, vom Glas Fortes geht. Hart: alles steht.
func seat(state: Dictionary, hard := false) -> void:
	_half = state.get("half", _half)
	_depth = float(state.get("depth", _depth))
	_pile = state.get("pile", _pile)
	_inlet = state.get("inlet", _inlet)
	_eject_from = state.get("eject_from", _eject_from)
	var loot: Array = state.get("loot", [])
	var shelf: Array = state.get("shelf", [])
	var plan: Array = state.get("plan", shelf)
	var ring_keys: Array[String] = []
	var shelf_keys: Array[String] = []
	var items := {}
	for item: Dictionary in loot:
		ring_keys.append(key_of(item))
		items[key_of(item)] = item
	for item: Dictionary in shelf:
		shelf_keys.append(key_of(item))
		items[key_of(item)] = item
	_plan.clear()
	_plan_feet.clear()
	for item: Dictionary in plan:
		_plan.append(key_of(item))
		_plan_feet.append(foot_of(item))
	for key: String in shelf_keys:
		if not _plan.has(key):
			_plan.append(key)
			_plan_feet.append(foot_of(items[key]))
	var rising := 0
	for key: String in _pieces.keys():
		var p: Dictionary = _pieces[key]
		if String(p["mode"]) in ["drain", "take"]:
			continue
		if shelf_keys.has(key):
			if String(p["place"]) == "ring":
				p["place"] = "shelf"
				_start(p, "rise", _clock + RISE_STAGGER * float(rising))
				rising += 1
		elif not ring_keys.has(key):
			_start(p, "drain" if String(p["place"]) == "ring" else "take", _clock)
	for key: String in ring_keys + shelf_keys:
		if _pieces.has(key) and String(_pieces[key]["mode"]) in ["drain", "take"]:
			(_pieces[key]["node"] as Node3D).queue_free()
			_pieces.erase(key)
	for key in ring_keys:
		if not _pieces.has(key):
			var p := _add(key, items[key], "ring")
			_start(p, "mint", _clock)
			_glow_t0 = _clock
			_glow_material.albedo_color = Pack.rarity_color(int(items[key].get("tier", 0)))
	for key in shelf_keys:
		if not _pieces.has(key):
			_start(_add(key, items[key], "shelf"), "eject", _clock)
	_ring = ring_keys
	if hard:
		settle_hard()
	else:
		set_process(true)
		_write()

## Ein Stück eindeutig: seine Art und sein Objekt.
static func key_of(item: Dictionary) -> String:
	var thing: Object = item.get("pack", item.get("part", item.get("charm", null)))
	return "%s:%d" % [String(item.get("kind", "")), thing.get_instance_id() if thing != null else 0]

static func kind_of(item: Dictionary) -> String:
	match String(item.get("kind", "")):
		PotPrize.ITEM_PART:
			return KIND_PART
		PotPrize.ITEM_CHARM:
			return KIND_DISK
	return KIND_STICK

## Grundriß (x, z) eines Stücks in seiner EINEN Größe, längs liegend.
static func foot_of(item: Dictionary) -> Vector2:
	match kind_of(item):
		KIND_PART:
			return Vector2(ComboPartBody.HULL.x, ComboPartBody.HULL.z)
		KIND_DISK:
			return Vector2(CharmDiskView.SIZE.x, CharmDiskView.SIZE.z)
	return Vector2(StampStick.LENGTH, StampStick.WIDTH)

# --- Lage (rein) -----------------------------------------------------------------------------------

## Der Ring als Punktkette (x, z) auf RING_RHO der Mulde, beginnend rechts (+z), gegen den Uhrzeiger.
static func ring_points(half: Vector2) -> PackedVector2Array:
	var out := PackedVector2Array()
	var power := 2.0 / DicePit.OPEN_POWER
	for i in RING_STEPS:
		var t := PI * 0.5 + TAU * float(i) / float(RING_STEPS)
		var c := cos(t)
		var s := sin(t)
		out.append(Vector2(signf(c) * pow(absf(c), power) * half.x, signf(s) * pow(absf(s), power) * half.y) * RING_RHO)
	return out

## Lagen auf dem Ring: je Stück {at: Vector2 (x, z), yaw, layer}; gleichmäßig verteilt, die lange Seite
## längs des Rings. Was nicht mehr paßt, beginnt eine versetzte Lage darüber.
static func ring_layout(feet: Array[Vector2], half: Vector2) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if feet.is_empty():
		return out
	var points := ring_points(half)
	var lengths := PackedFloat32Array([0.0])
	for i in points.size():
		lengths.append(lengths[i] + points[i].distance_to(points[(i + 1) % points.size()]))
	var around := lengths[lengths.size() - 1]
	var layers: Array = [[]]
	var used := 0.0
	for i in feet.size():
		var long := maxf(feet[i].x, feet[i].y) + RING_GAP
		if used + long > around and not (layers.back() as Array).is_empty():
			layers.append([])
			used = 0.0
		(layers.back() as Array).append(i)
		used += long
	var placed := {}
	for layer in layers.size():
		var members: Array = layers[layer]
		var total := 0.0
		for i: int in members:
			total += maxf(feet[i].x, feet[i].y) + RING_GAP
		var spare := maxf(around - total, 0.0) / float(members.size())
		var s := around * 0.5 / float(layers.size()) * float(layer)
		for i: int in members:
			var long := maxf(feet[i].x, feet[i].y) + RING_GAP + spare
			var mid := fposmod(s + long * 0.5, around)
			var at := _along(points, lengths, mid)
			var ahead := _along(points, lengths, fposmod(mid + 0.2, around))
			var tangent := (ahead - at).normalized()
			# Die lange Seite längs des Rings.
			var yaw := atan2(-tangent.y, tangent.x) if feet[i].x >= feet[i].y else atan2(tangent.x, tangent.y)
			placed[i] = {"at": at, "yaw": yaw, "layer": layer}
			s += long
	for i in feet.size():
		out.append(placed[i])
	return out

static func _along(points: PackedVector2Array, lengths: PackedFloat32Array, s: float) -> Vector2:
	for i in points.size():
		if lengths[i + 1] >= s:
			var span := maxf(lengths[i + 1] - lengths[i], 0.0001)
			return points[i].lerp(points[(i + 1) % points.size()], (s - lengths[i]) / span)
	return points[0]

## Plätze (x, z) und Breite der Reihe auf dem Glas: jedes Stück mindestens SHELF_PITCH breit (sein Name
## steht darunter), mittig um 0; was nicht in span paßt, beginnt eine Reihe darüber.
static func shelf_layout(feet: Array[Vector2], span := SHELF_SPAN) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var rows: Array = [[]]
	var used := 0.0
	for i in feet.size():
		var pitch := maxf(feet[i].y, SHELF_PITCH) + SHELF_GAP
		if used + pitch > span + SHELF_GAP and not (rows.back() as Array).is_empty():
			rows.append([])
			used = 0.0
		(rows.back() as Array).append(i)
		used += pitch
	var placed := {}
	for r in rows.size():
		var members: Array = rows[r]
		var total := -SHELF_GAP
		for i: int in members:
			total += maxf(feet[i].y, SHELF_PITCH) + SHELF_GAP
		var z := -total * 0.5
		for i: int in members:
			var pitch := maxf(feet[i].y, SHELF_PITCH)
			placed[i] = {"at": Vector2(SHELF_X + SHELF_ROW_STEP * float(r), z + pitch * 0.5), "width": pitch}
			z += pitch + SHELF_GAP
	for i in feet.size():
		out.append(placed[i])
	return out

# --- Abfragen ----------------------------------------------------------------------------------------

## Wo ein Stück auf dem Glas liegen wird (lokal), nach seinem Platz in der Reihe.
func shelf_slot(index: int) -> Vector3:
	var lay := _shelf_lay()
	if index < 0 or index >= lay.size():
		return Vector3(SHELF_X, LiftShaftView.FLOOR_CLEAR, 0.0)
	var at: Vector2 = lay[index]["at"]
	return Vector3(at.x, LiftShaftView.FLOOR_CLEAR, at.y)

func _shelf_lay() -> Array[Dictionary]:
	if _plan_feet != _shelf_sig:
		_shelf_sig = _plan_feet.duplicate()
		_shelf_cache = shelf_layout(_plan_feet)
	return _shelf_cache

func shelf_slot_world(index: int) -> Vector3:
	return to_global(shelf_slot(index) + Vector3.UP * 0.3)

## Die Stücke auf dem Glas in Reihenfolge: {item, at (Welt, Platz), foot, width (Platz in z)}.
func shelf_points() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for i in _plan.size():
		var p: Dictionary = _pieces.get(_plan[i], {})
		if p.is_empty() or String(p["place"]) != "shelf" or String(p["mode"]) == "take":
			continue
		out.append({"item": p["item"], "at": to_global(shelf_slot(i)), "foot": p["foot"],
			"width": float(_shelf_lay()[i]["width"])})
	return out

## Höhe der Ringlage (Welt), auf ihr mißt der Zeiger.
func ring_y() -> float:
	return to_global(Vector3(0.0, _ring_floor(), 0.0)).y

## Das liegende Stück im Schacht unter einem Weltpunkt ({} = keins).
func piece_at(world: Vector3) -> Dictionary:
	var at := to_local(world)
	for key in _ring:
		var p: Dictionary = _pieces.get(key, {})
		if p.is_empty() or String(p["mode"]) != "rest":
			continue
		var node: Node3D = p["node"]
		var rel := node.basis.inverse() * (Vector3(at.x, node.position.y, at.z) - node.position)
		var foot: Vector2 = p["foot"]
		if absf(rel.x) <= foot.x * 0.5 and absf(rel.z) <= foot.y * 0.5:
			return p["item"]
	return {}

func pieces_in(place: String) -> Array[Node3D]:
	var out: Array[Node3D] = []
	for key: String in _pieces:
		var p: Dictionary = _pieces[key]
		if String(p["place"]) == place and not String(p["mode"]) in ["drain", "take"]:
			out.append(p["node"])
	return out

func piece_count() -> int:
	return _pieces.size()

func animating() -> bool:
	for key: String in _pieces:
		if String(_pieces[key]["mode"]) != "rest":
			return true
	return false

## Löst die Modul-Körper vom Glas (Reihenfolge der Reihe); der Aufrufer hängt sie um. Meta loot_at = Welt.
func release_parts() -> Array[ComboPartBody]:
	var out: Array[ComboPartBody] = []
	for key in _plan:
		var p: Dictionary = _pieces.get(key, {})
		if p.is_empty() or String(p["kind"]) != KIND_PART or String(p["place"]) != "shelf":
			continue
		var holder: Node3D = p["node"]
		var body := holder.get_node("PitPart") as ComboPartBody
		var at := body.global_position
		holder.remove_child(body)
		holder.queue_free()
		body.set_meta("loot_at", at)
		out.append(body)
		_pieces.erase(key)
	return out

# --- Lauf --------------------------------------------------------------------------------------------

## Der harte Weg: Fallendes liegt, Steigendes liegt auf dem Glas, Gehendes ist fort.
func settle_hard() -> void:
	for key: String in _pieces.keys():
		var p: Dictionary = _pieces[key]
		if String(p["mode"]) in ["drain", "take"]:
			(p["node"] as Node3D).queue_free()
			_pieces.erase(key)
			continue
		p["mode"] = "rest"
		var node: Node3D = p["node"]
		node.visible = true
		node.scale = Vector3.ONE
		node.transform = _goal(key)
	_glow_t0 = -100.0
	_write_glow()
	set_process(false)

## Alles fort (Laufwechsel).
func clear() -> void:
	for key: String in _pieces:
		var node: Node3D = _pieces[key]["node"]
		if is_instance_valid(node):
			node.queue_free()
	_pieces.clear()
	_ring.clear()
	_plan.clear()
	_plan_feet.clear()

func _ready() -> void:
	_ensure_glow()

func _ensure_glow() -> void:
	if _glow != null:
		return
	_glow_material = StandardMaterial3D.new()
	_glow_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_glow_material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_glow_material.no_depth_test = false
	_glow_material.albedo_color = Color.WHITE
	var sphere := SphereMesh.new()
	sphere.radius = MINT_RADIUS
	sphere.height = MINT_RADIUS * 2.0
	sphere.radial_segments = 16
	sphere.rings = 8
	_glow = MeshInstance3D.new()
	_glow.name = "Praegelicht"
	_glow.mesh = sphere
	_glow.material_override = _glow_material
	_glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_glow.visible = false
	add_child(_glow)

func _process(delta: float) -> void:
	tick(delta)

## Ein Zeitschritt (auch für Tests).
func tick(delta: float) -> void:
	_clock += delta
	for key: String in _pieces.keys():
		var p: Dictionary = _pieces[key]
		var t := _clock - float(p["t0"])
		match String(p["mode"]):
			"mint":
				if t >= MINT_TIME:
					_start(p, "fall", _clock)
			"fall":
				if t >= FALL_TIME:
					p["mode"] = "rest"
			"rise":
				if t >= RISE_TIME:
					p["mode"] = "rest"
			"eject":
				if t >= EJECT_TIME:
					p["mode"] = "rest"
			"drain":
				if t >= DRAIN_TIME:
					(p["node"] as Node3D).queue_free()
					_pieces.erase(key)
			"take":
				if t >= TAKE_TIME:
					(p["node"] as Node3D).queue_free()
					_pieces.erase(key)
	_write(delta)

func _start(p: Dictionary, mode: String, t0: float) -> void:
	p["mode"] = mode
	p["t0"] = t0
	p["from"] = (p["node"] as Node3D).position
	p["from_basis"] = (p["node"] as Node3D).basis.orthonormalized()

func _add(key: String, item: Dictionary, place: String) -> Dictionary:
	_ensure_glow()
	var node := _make_piece(item)
	add_child(node)
	var p := {"node": node, "kind": kind_of(item), "item": item, "foot": foot_of(item), "place": place,
		"mode": "rest", "t0": _clock, "from": Vector3.ZERO}
	_pieces[key] = p
	node.transform = _goal(key)
	return p

## Die Ringlage, neu gerechnet nur bei anderen Stücken oder anderer Mulde.
func _ring_lay() -> Array[Dictionary]:
	var sig := [_ring.duplicate(), _half]
	if sig != _ring_sig:
		_ring_sig = sig
		var feet: Array[Vector2] = []
		for k in _ring:
			feet.append((_pieces[k]["foot"] as Vector2) if _pieces.has(k) else Vector2.ONE)
		_ring_cache = ring_layout(feet, _half)
	return _ring_cache

func _ring_floor() -> float:
	return -_depth + LiftShaftView.FLOOR_CLEAR

## Wo ein Stück liegen soll (lokal), auf dem Ring oder in der Reihe.
func _goal(key: String) -> Transform3D:
	var p: Dictionary = _pieces[key]
	if String(p["place"]) == "shelf":
		return Transform3D(Basis(), shelf_slot(_plan.find(key)))
	var index := _ring.find(key)
	if index < 0:
		return (p["node"] as Node3D).transform
	var lay: Dictionary = _ring_lay()[index]
	var at: Vector2 = lay["at"]
	var basis := Basis(Vector3.UP, float(lay["yaw"]))
	return Transform3D(basis, Vector3(at.x, _ring_floor() + _pile_under(at, basis, p["foot"])
		+ LAYER_LIFT * float(lay["layer"]), at.y))

## Wie hoch der Haufen unter einem Stück steht: Mitte und vier Ecken, das höchste zählt.
func _pile_under(at: Vector2, basis: Basis, foot: Vector2) -> float:
	if _pile.size() < 2 or (_pile[0] as PackedFloat32Array).is_empty():
		return 0.0
	var top := 0.0
	for corner: Vector2 in [Vector2.ZERO, Vector2(1, 1), Vector2(1, -1), Vector2(-1, 1), Vector2(-1, -1)]:
		var off := basis * Vector3(corner.x * foot.x * 0.4, 0.0, corner.y * foot.y * 0.4)
		top = maxf(top, PotFloorBody.pile_height(_pile[0], _pile[1], at + Vector2(off.x, off.z)))
	return top

func _write(delta := 0.0) -> void:
	var share := 1.0 - exp(-FOLLOW * delta) if delta > 0.0 else 1.0
	var drain := Vector3(0.0, -_depth + 0.4, 0.0)
	for key: String in _pieces:
		var p: Dictionary = _pieces[key]
		var node: Node3D = p["node"]
		var t := _clock - float(p["t0"])
		var from: Vector3 = p["from"]
		match String(p["mode"]):
			"mint":
				node.visible = false
			"fall":
				var goal := _goal(key)
				var u := _ease(clampf(t / FALL_TIME, 0.0, 1.0))
				node.visible = true
				node.position = _inlet.lerp(goal.origin, u) + Vector3.UP * FALL_HUMP * 4.0 * u * (1.0 - u)
				node.basis = Basis(Vector3.UP, goal.basis.get_euler().y + TAU * (1.0 - u))
				node.scale = Vector3.ONE * maxf(_ease(minf(t / (FALL_TIME * 0.3), 1.0)), 0.001)
			"drain":
				var u := clampf(t / DRAIN_TIME, 0.0, 1.0)
				var at := from.lerp(Vector3(drain.x, from.y, drain.z), _ease(minf(u / 0.75, 1.0)))
				at.y = lerpf(from.y, drain.y - 0.6, u * u)
				node.position = at
				node.scale = Vector3.ONE * maxf(1.0 - 0.9 * _ease(maxf(u - 0.5, 0.0) / 0.5), 0.001)
			"rise", "eject":
				var dur := RISE_TIME if String(p["mode"]) == "rise" else EJECT_TIME
				var start := from if String(p["mode"]) == "rise" else _eject_from
				var goal := _goal(key)
				if t < 0.0:
					node.position = start
					continue
				var u := _ease(clampf(t / dur, 0.0, 1.0))
				var hump := RISE_HUMP if String(p["mode"]) == "rise" else PotBlobBody.EJECT_HUMP
				node.visible = true
				node.position = start.lerp(goal.origin, u) + Vector3.UP * hump * 4.0 * u * (1.0 - u)
				node.basis = (p["from_basis"] as Basis).slerp(goal.basis, u) if String(p["mode"]) == "rise" \
					else goal.basis
				node.scale = Vector3.ONE * (maxf(_ease(minf(t / (dur * 0.4), 1.0)), 0.001)
					if String(p["mode"]) == "eject" else 1.0)
			"take":
				var u := _ease(clampf(t / TAKE_TIME, 0.0, 1.0))
				node.position = from + Vector3.UP * u
				node.scale = Vector3.ONE * maxf(1.0 - u, 0.001)
			_:
				var goal := _goal(key)
				node.visible = true
				node.scale = Vector3.ONE
				node.position = node.position.lerp(goal.origin, share)
				node.basis = goal.basis
	_write_glow()

## Das Licht im Einlauf, solange ein Stück geprägt wird.
func _write_glow() -> void:
	if _glow == null:
		return
	var t := _clock - _glow_t0
	var on := t >= 0.0 and t < MINT_TIME + FALL_TIME * 0.3
	_glow.visible = on
	if on:
		var u := t / (MINT_TIME + FALL_TIME * 0.3)
		_glow.position = _inlet + Vector3(-MINT_RADIUS * 0.6, 0.0, 0.0)
		_glow.scale = Vector3.ONE * maxf(sin(PI * u), 0.001)

## Ein Stück, die Unterseite mittig im Ursprung.
func _make_piece(item: Dictionary) -> Node3D:
	var holder := Node3D.new()
	var inner: Node3D
	match kind_of(item):
		KIND_PART:
			holder.name = "Modul"
			var body := ComboPartBody.new()
			body.name = "PitPart"
			holder.add_child(body)
			body.setup(item["part"] as ComboPart)
			inner = body
		KIND_DISK:
			holder.name = "Diskette"
			var disk := CharmDiskView.new(item["charm"] as Charm)
			disk.name = "Charm"
			holder.add_child(disk)
			disk._ready()  # baut die Meshes schon vor dem Baum, sonst mißt item_bounds nichts
			inner = disk
		_:
			holder.name = "Riegel"
			var stick := StampStick.new()
			stick.name = "Stempel"
			holder.add_child(stick)
			stick.setup(item["pack"] as Pack)
			inner = stick
	var box := BetRewardBody.item_bounds(holder)
	inner.position -= Vector3(box.get_center().x, box.position.y, box.get_center().z)
	return holder

static func _ease(u: float) -> float:
	return u * u * (3.0 - 2.0 * u)
