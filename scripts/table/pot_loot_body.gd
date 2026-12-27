class_name PotLootBody
extends Node3D
## Die BEUTE des Topfs (docs/plan_ringbus.md): geprägte Stücke als echte Körper, die im KANAL rings um
## die Gems liegen, links und rechts breit, oben und unten schmal (Riegel, Module, Disketten, Powerbanks, Geld als lose Chips, Energie als lose Elkos).
## Neue fliegen aus dem Einlauf hinein und fallen mit Physik (Jolt); Karten liegen immer mit dem Gesicht
## nach oben. Verlorene fliegen über die Lippe in den Abfluß, der Rest sackt nach. Beim Nehmen steigen sie als Reihen aufs
## Glas. seat ist der EINE Schreiber. Lokal = Ursprung des PotFloorBody (y 0 = Glas, x Bild-oben, z Bild-rechts).

const KIND_STICK := "stick"
const KIND_PART := "part"
const KIND_DISK := "disk"
const KIND_CHIPS := "chips"
const KIND_ENERGY := "energy"
const KIND_POWERBANK := "powerbank"
## Auf dem Glas steht Geld als Türme bis zu dieser Höhe (bei sehr viel höher), Energie in Reihen zu so vielen.
const CHIP_COLUMN := 6
const CHIP_COLUMNS_MAX := 4
const CHIP_PITCH := ChipStackView.CHIP_RADIUS * 2.08
const CELLS_ROW := 4
const ENERGY_TINT := Color(CasinoStyle.ENERGY.r / CasinoStyle.ENERGY.b, CasinoStyle.ENERGY.g / CasinoStyle.ENERGY.b, 1.0)

## Prägung: das Licht im Einlauf, der Flug, dann fällt das Stück in den Kanal.
const MINT_TIME := 0.35
const MINT_RADIUS := 0.9
const FLIGHT_TIME := 0.42
const FLIGHT_HUMP := 0.2
const PART_STAGGER := 0.07
const DRAIN_TIME := 0.9
const RISE_TIME := 0.8
const RISE_STAGGER := 0.12
const RISE_HUMP := 1.4
const EJECT_TIME := PotBlobBody.EJECT_TIME
const TAKE_TIME := 0.35
const FOLLOW := 10.0

## Die Körper des Haufens: eigene Ebene, damit sie weder Würfel noch Zeiger treffen.
const PHYS_LAYER := 1 << 12
const FALL_GRAVITY := 3.0
## Dünnere Stücke bekommen eine so dicke Hülle, sonst fallen sie ineinander.
const HULL_MIN := 0.16
## Wände und Boden sind massiv, sonst drücken schwere Haufen Stücke hindurch.
const WALL_THICK := 2.0
const WALL_EVERY := 3
## Kein Stück ragt so nah ans Glas.
const CEILING := -0.25
## Nach so langer Zeit liegt auch ein unruhiger Haufen still.
const SETTLE_MAX := 6.0
## So kräftig dreht sich eine Karte im Fall auf den Rücken.
const RIGHTING := 45.0
## Die gerechnete Lage (harter Weg, Tests): Raster und Versuche je Stück. LANE_SHARE aller kleinen Stücke liegen
## in den schmalen Bahnen oben und unten; so weit dreht sich ein Stück aus dem Lot, damit es lesbar bleibt.
const CELL := 0.25
const TRIES := 12
const LANE_SHARE := 0.2
## Höheres (Module) liegt nie in der schmalen Bahn: dort läge es quer und unlesbar.
const LANE_HIGH := 0.6
const TWIST := 1.1
## So viel Höhe wiegt ein Meter, den eine Ecke über den Rand ragt.
const STICKS_OUT := 3.0
## Hüpfer eines verlorenen Stücks über die Lippe.
const DRAIN_HOP := 1.1

## Die Reihe auf dem Glas: Mitte so weit unter der Grubenmitte, so viel Luft zwischen den Stücken.
const SHELF_X := -3.1
## Eine einzelne Reihe liegt höher: ihre Namen bleiben im Oval.
const SHELF_X_SINGLE := -0.7
const SHELF_GAP := 0.4
const SHELF_PITCH := 4.6
const SHELF_SPAN := 25.0
const SHELF_ROW_STEP := 6.2
## So viele Stücke passen auf einmal aufs Glas (zwei Reihen); mehr kommt in Gruppen.
const SHELF_PAGE := 10

## Aus (Tests) fährt jedes Stück auf seinen gerechneten Platz im Haufen.
var physical := true
## key -> {kind, item, foot: Vector2, place ("heap"|"shelf"), mode, t0, parts: [{node (Unterseite mittig im
## Ursprung), size: Vector3, seed, value, body (nur im Haufen), landed, from, from_basis}]}
var _pieces := {}
var _heap: Array[String] = []
var _plan: Array[String] = []
var _plan_feet: Array[Vector2] = []
var _half := Vector2(5.9, 12.58)
var _inlet := Vector3(5.9, PotFloorBody.INLET_Y, 0.0)
var _eject_from := PotFloorBody.MERGE_POINT
var _clock := 0.0
var _stirred := -100.0
var _basin: StaticBody3D
var _walls_half := Vector2.ZERO
var _glow: MeshInstance3D
var _glow_material: StandardMaterial3D
var _glow_t0 := -100.0
var _seated: Array = []
var _heap_sig: Array = []
var _heap_cache: Array[Transform3D] = []
var _shelf_sig: Array[Vector2] = []
var _shelf_cache: Array[Dictionary] = []

## state: {loot: Array (im Kanal), shelf: Array (auf dem Glas), plan: Array (alles, was auf diese Reihen
## kommt, in Folge; fehlt es, die shelf), half, inlet, eject_from}. Ein Stück mit „from“ (gather) sammelt die
## Körper seiner Quellen ein. Weich: Neues im Kanal fällt aus dem Einlauf, Fortes fliegt in den Abfluß, aus dem
## Kanal aufs Glas steigt es, Neues auf dem Glas fliegt aus eject_from, vom Glas Fortes geht. Hart: alles steht.
func seat(state: Dictionary, hard := false) -> void:
	_half = state.get("half", _half)
	_inlet = state.get("inlet", _inlet)
	_eject_from = state.get("eject_from", _eject_from)
	var loot: Array = state.get("loot", [])
	var shelf: Array = state.get("shelf", [])
	var plan: Array = state.get("plan", shelf)
	var heap_keys: Array[String] = []
	var shelf_keys: Array[String] = []
	var plan_keys: Array[String] = []
	var items := {}
	for item: Dictionary in loot:
		heap_keys.append(key_of(item))
		items[key_of(item)] = item
	for item: Dictionary in shelf:
		shelf_keys.append(key_of(item))
		items[key_of(item)] = item
	for item: Dictionary in plan:
		plan_keys.append(key_of(item))
	var sig := [heap_keys, shelf_keys, plan_keys, _half]
	if not hard and sig == _seated:
		return
	_seated = sig
	_plan = plan_keys.duplicate()
	_plan_feet.clear()
	for item: Dictionary in plan:
		_plan_feet.append(foot_of(item))
	for key: String in shelf_keys:
		if not _plan.has(key):
			_plan.append(key)
			_plan_feet.append(foot_of(items[key]))
	for key: String in shelf_keys:
		_gather_parts(key, items[key])
	var rising := 0
	var left := false
	for key: String in shelf_keys:
		if _pieces.has(key) and String(_pieces[key]["place"]) == "heap" and not _going(key):
			_pieces[key]["place"] = "shelf"
			_start(_pieces[key], "rise", _clock + RISE_STAGGER * float(rising))
			rising += 1
			left = true
	for key: String in _pieces.keys():
		if _going(key) or shelf_keys.has(key) or heap_keys.has(key):
			continue
		var in_heap := String(_pieces[key]["place"]) == "heap"
		_start(_pieces[key], "drain" if in_heap else "take", _clock)
		left = left or in_heap
	for key: String in heap_keys + shelf_keys:
		if _pieces.has(key) and _going(key):
			_drop_piece(key)
	_heap = heap_keys
	for key in heap_keys:
		if not _pieces.has(key):
			_start(_add(key, items[key], "heap"), "mint", _clock)
			_glow_t0 = _clock
			_glow_material.albedo_color = Pack.rarity_color(int(items[key].get("tier", 0)))
	for key in shelf_keys:
		if not _pieces.has(key):
			_start(_add(key, items[key], "shelf"), "eject", _clock)
	if left:
		_stir()
	set_process(true)
	if hard:
		settle_hard()
	else:
		_write()

## Ein Stück eindeutig: seine Art und sein Objekt.
static func key_of(item: Dictionary) -> String:
	var thing: Object = item.get("pack", item.get("part", item.get("charm", null)))
	return "%s:%d" % [String(item.get("kind", "")), thing.get_instance_id() if thing != null else int(item.get("serial", 0))]

static func kind_of(item: Dictionary) -> String:
	match String(item.get("kind", "")):
		PotPrize.ITEM_PART:
			return KIND_PART
		PotPrize.ITEM_CHARM:
			return KIND_DISK
		PotPrize.ITEM_MONEY:
			return KIND_CHIPS
		PotPrize.ITEM_ENERGY:
			return KIND_ENERGY
		PotPrize.ITEM_POWERBANK:
			return KIND_POWERBANK
	return KIND_STICK

## Die Folge fürs Glas: Karten, Charms und Powerbanks, dann alles Geld als EIN Stück und alle Energie als eines (from = ihre
## Quellen), zuletzt die Module, die in der Grube liegen bleiben.
static func gather(loot: Array) -> Array:
	var cards: Array = []
	var disks: Array = []
	var modules: Array = []
	var sums := {PotPrize.ITEM_MONEY: [], PotPrize.ITEM_ENERGY: []}
	for item: Dictionary in loot:
		match kind_of(item):
			KIND_STICK:
				cards.append(item)
			KIND_DISK, KIND_POWERBANK:
				disks.append(item)
			KIND_PART:
				modules.append(item)
			_:
				(sums[String(item["kind"])] as Array).append(item)
	var out := cards + disks
	for kind: String in sums:
		var from: Array = sums[kind]
		if from.size() == 1:
			out.append(from[0])
		elif from.size() > 1:
			var amount := 0
			var tier := 0
			for item: Dictionary in from:
				amount += int(item["amount"])
				tier = maxi(tier, int(item["tier"]))
			out.append({"kind": kind, "tier": tier, "amount": amount, "serial": -int(from[0]["serial"]) - 1, "from": from})
	return out + modules

## Die einzelnen Körper eines Stücks: {chip: Wert}, {cell: true} oder das Stück selbst; Chips absteigend.
static func parts_of(item: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for source: Dictionary in item.get("from", [item]):
		match kind_of(source):
			KIND_CHIPS:
				for value in ChipStackView.split_greedy(int(source["amount"])):
					out.append({"chip": value})
			KIND_ENERGY:
				for i in int(source["amount"]):
					out.append({"cell": true})
			_:
				out.append(source)
	if kind_of(item) == KIND_CHIPS:
		out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["chip"]) > int(b["chip"]))
	return out

## Wo die count Körper eines Stücks auf dem Glas stehen, relativ zu seinem Platz.
static func slots_of(kind: String, count: int) -> Array[Vector3]:
	var out: Array[Vector3] = []
	match kind:
		KIND_CHIPS:
			var columns := clampi(ceili(float(count) / float(CHIP_COLUMN)), 1, CHIP_COLUMNS_MAX)
			var high := ceili(float(count) / float(columns))
			var wide := mini(columns, 2)
			var deep := ceili(float(columns) / float(wide))
			for i in count:
				@warning_ignore("integer_division")
				var column := i / high
				@warning_ignore("integer_division")
				var row := column / wide
				out.append(Vector3((float(deep - 1) * 0.5 - float(row)) * CHIP_PITCH, ChipStackView.CHIP_HEIGHT * float(i % high),
					(float(column % wide) - float(wide - 1) * 0.5) * CHIP_PITCH))
		KIND_ENERGY:
			var wide := mini(count, CELLS_ROW)
			var deep := ceili(float(count) / float(CELLS_ROW))
			for i in count:
				@warning_ignore("integer_division")
				var row := i / CELLS_ROW
				out.append(Vector3((float(deep - 1) * 0.5 - float(row)) * ElkoBody.ROW_PITCH, 0.0,
					(float(i % CELLS_ROW) - float(wide - 1) * 0.5) * ElkoBody.CELL_PITCH))
		_:
			for i in count:
				out.append(Vector3.ZERO)
	return out

## Grundriß (x, z) eines Stücks auf dem Glas in seiner EINEN Größe, längs liegend.
static func foot_of(item: Dictionary) -> Vector2:
	var one := Vector2(StampStick.LENGTH, StampStick.WIDTH)
	match kind_of(item):
		KIND_PART:
			return Vector2(ComboPartBody.HULL.y, ComboPartBody.HULL.x)
		KIND_DISK:
			return Vector2(CharmDiskView.SIZE.x, CharmDiskView.SIZE.z)
		KIND_POWERBANK:
			return SecretShopBody.POWERBANK_FOOT
		KIND_CHIPS:
			one = Vector2.ONE * ChipStackView.CHIP_RADIUS * 2.0
		KIND_ENERGY:
			one = ElkoBody.footprint()
	var reach := Vector2.ZERO
	for slot in slots_of(kind_of(item), parts_of(item).size()):
		reach = reach.max(Vector2(absf(slot.x), absf(slot.z)))
	return one + reach * 2.0

# --- Lage (rein) -----------------------------------------------------------------------------------

## Halbe Maße (x, z) des Kanals: außen und innen.
static func ring_half(half: Vector2) -> Vector2:
	return half * PotFloorBody.RING_OUTER

static func core_half(half: Vector2) -> Vector2:
	return half * PotFloorBody.RING_INNER

## Wo Körper seed im Kanal liegt: x, z und Drehung. Links und rechts beliebig, oben und unten längs; was breiter
## ist als die schmale Bahn, liegt nur links oder rechts.
static func ring_spot(seed: int, size: Vector3, half: Vector2) -> Vector3:
	var outer := ring_half(half)
	var inner := core_half(half)
	var side := 1.0 if _rand(seed, 1) > 0.0 else -1.0
	var narrow := outer.x - inner.x
	if size.y < LANE_HIGH and minf(size.x, size.z) < narrow and _rand(seed, 2) + 0.5 < LANE_SHARE:
		var along := PI * 0.5 if size.x > size.z else 0.0
		return Vector3(side * (inner.x + narrow * 0.5), _rand(seed, 3) * inner.y * 2.0, along + _rand(seed, 5) * 0.12)
	var free := clampf((outer.y - inner.y - maxf(size.x, size.z)) / 3.0, 0.02, 1.0)
	var yaw := _rand(seed, 5) * TWIST * free
	var reach := reach_of(size, yaw)
	var room := (Vector2(outer.x, (outer.y - inner.y) * 0.5) * 0.98 - reach).max(Vector2.ZERO)
	return Vector3(_rand(seed, 3) * 2.0 * room.x, side * ((outer.y + inner.y) * 0.5 + _rand(seed, 4) * 2.0 * room.y), yaw)

## So weit (Meter, die schlimmste Ecke) ragt ein Grundriß über den Kanal.
static func sticks_out(at: Vector2, yaw: float, size: Vector3, half: Vector2) -> float:
	var outer := ring_half(half)
	var inner := core_half(half)
	var turn := Basis(Vector3.UP, yaw)
	var worst := 0.0
	for c: Vector2 in [Vector2(1, 1), Vector2(1, -1), Vector2(-1, 1), Vector2(-1, -1), Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
		var e := turn * Vector3(size.x * 0.5 * c.x, 0.0, size.z * 0.5 * c.y)
		var p := at + Vector2(e.x, e.z)
		worst = maxf(worst, (PotFloorBody.rho_of(p, outer) - 1.0) * outer.x)
		worst = maxf(worst, (1.0 - PotFloorBody.rho_of(p, inner)) * inner.x)
	return worst

## Halbe Ausdehnung (x, z) eines gedrehten Grundrisses.
static func reach_of(size: Vector3, yaw: float) -> Vector2:
	var c := absf(cos(yaw))
	var s := absf(sin(yaw))
	return Vector2(size.x * c + size.z * s, size.x * s + size.z * c) * 0.5

## Die gerechnete Lage: je Körper (Größe, seed) die Lage seiner Unterseite; jeder nimmt von TRIES Plätzen
## den tiefsten und liegt flach auf dem Höchsten unter sich.
static func heap_layout(sizes: Array[Vector3], seeds: Array[int], half: Vector2) -> Array[Transform3D]:
	var out: Array[Transform3D] = []
	var bh := ring_half(half)
	var dims := Vector2i(int(ceil(bh.x * 2.0 / CELL)) + 1, int(ceil(bh.y * 2.0 / CELL)) + 1)
	var heights := PackedFloat32Array()
	heights.resize(dims.x * dims.y)
	for i in sizes.size():
		var best := INF
		var level := 0.0
		var lie := Transform3D()
		var cells := PackedInt32Array()
		for k in TRIES:
			var seed := seeds[i] * TRIES + k
			var spot := ring_spot(seed, sizes[i], half)
			var at := Vector2(spot.x, spot.y)
			var yaw := spot.z
			var under := _cells_under(at, yaw, sizes[i], dims)
			var top := 0.0
			for c in under:
				top = maxf(top, heights[c])
			var cost := top + STICKS_OUT * sticks_out(at, yaw, sizes[i], half)
			if cost < best:
				best = cost
				level = top
				lie = Transform3D(Basis(Vector3.UP, yaw), Vector3(at.x, PotFloorBody.RING_Y + LiftShaftView.FLOOR_CLEAR + top, at.y))
				cells = under
		for c in cells:
			heights[c] = level + sizes[i].y
		out.append(lie)
	return out

static func _cells_under(at: Vector2, yaw: float, size: Vector3, dims: Vector2i) -> PackedInt32Array:
	var out := PackedInt32Array()
	var back := Basis(Vector3.UP, -yaw)
	var reach := reach_of(size, yaw)
	var mid := Vector2(dims - Vector2i.ONE) * 0.5
	var lo := ((at - reach) / CELL + mid).floor()
	var hi := ((at + reach) / CELL + mid).ceil()
	for z in range(maxi(int(lo.y), 0), mini(int(hi.y), dims.y - 1) + 1):
		for x in range(maxi(int(lo.x), 0), mini(int(hi.x), dims.x - 1) + 1):
			var p := (Vector2(x, z) - mid) * CELL - at
			var q := back * Vector3(p.x, 0.0, p.y)
			if absf(q.x) <= size.x * 0.5 + CELL * 0.5 and absf(q.z) <= size.z * 0.5 + CELL * 0.5:
				out.append(z * dims.x + x)
	return out

static func _rand(a: int, b: int) -> float:
	return fposmod(sin(float(a % 100003) * 12.9898 + float(b) * 78.233) * 43758.5453, 1.0) - 0.5

## Plätze (x, z) und Breite auf dem Glas: jedes Stück SHELF_PITCH breit (sein Name steht darunter), Breiteres
## nach seinem Maß, dann rückt die Reihe zusammen; mittig um 0, je volle Reihe eine darüber.
static func shelf_layout(feet: Array[Vector2], span := SHELF_SPAN) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var per_row := maxi(1, floori((span + SHELF_GAP) / (SHELF_PITCH + SHELF_GAP)))
	var rows := ceili(float(feet.size()) / float(per_row))
	var low := SHELF_X_SINGLE if rows <= 1 else SHELF_X
	for r in rows:
		var row: Array[Vector2] = feet.slice(r * per_row, (r + 1) * per_row)
		var room := span - SHELF_GAP * float(row.size() - 1)
		var narrow := 0
		for foot in row:
			if foot.y > SHELF_PITCH:
				room -= foot.y
			else:
				narrow += 1
		var pitch := minf(SHELF_PITCH, room / float(maxi(narrow, 1)))
		var total := -SHELF_GAP
		for foot in row:
			total += (foot.y if foot.y > SHELF_PITCH else pitch) + SHELF_GAP
		var z := -total * 0.5
		for foot in row:
			var wide := foot.y if foot.y > SHELF_PITCH else pitch
			out.append({"at": Vector2(low + SHELF_ROW_STEP * float(r), z + wide * 0.5), "width": wide})
			z += wide + SHELF_GAP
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

## Das oberste Stück des Haufens, das ein Strahl (Welt) trifft ({} = keins).
func piece_at_ray(from: Vector3, direction: Vector3) -> Dictionary:
	var best := INF
	var hit := {}
	for key in _heap:
		if not _pieces.has(key) or _going(key):
			continue
		for part: Dictionary in _pieces[key]["parts"]:
			var node: Node3D = part["node"]
			if not node.visible or not bool(part["landed"]):
				continue
			var size: Vector3 = part["size"]
			var back := node.global_transform.affine_inverse()
			var box := AABB(Vector3(-size.x * 0.5, 0.0, -size.z * 0.5), size)
			var at: Variant = box.intersects_ray(back * from, back.basis * direction)
			if at == null:
				continue
			var far := from.distance_to(node.global_transform * (at as Vector3))
			if far < best:
				best = far
				hit = _pieces[key]["item"]
	return hit

## Die Stücke an einem Ort („heap“, „shelf“), je ihre Körper.
func pieces_in(place: String) -> Array[Array]:
	var out: Array[Array] = []
	for key: String in _pieces:
		if String(_pieces[key]["place"]) == place and not _going(key):
			var nodes: Array[Node3D] = []
			for part: Dictionary in _pieces[key]["parts"]:
				nodes.append(part["node"])
			out.append(nodes)
	return out

func piece_count() -> int:
	return _pieces.size()

## Wie viele Stücke des Haufens gerade einen Körper der Physik haben.
func body_count() -> int:
	return _bodies().size()

func animating() -> bool:
	for key: String in _pieces:
		if String(_pieces[key]["mode"]) != "rest":
			return true
	return _awake()

## Löst die Modul-Körper vom Glas (Reihenfolge der Reihe); der Aufrufer hängt sie um. Meta loot_at = Welt.
func release_parts() -> Array[ComboPartBody]:
	var out: Array[ComboPartBody] = []
	for key in _plan:
		var p: Dictionary = _pieces.get(key, {})
		if p.is_empty() or String(p["kind"]) != KIND_PART or String(p["place"]) != "shelf":
			continue
		var holder: Node3D = p["parts"][0]["node"]
		var body := holder.get_node("PitPart") as ComboPartBody
		var at := body.global_position
		holder.remove_child(body)
		body.set_meta("loot_at", at)
		out.append(body)
		_drop_piece(key)
	return out

## Löst die Körper eines liegenden Stücks aus dem Kanal (der Einsatz einer Wette); der Aufrufer hängt sie um.
## Der nächste Stand muß ohne das Stück kommen. Meta loot_at = Welt.
func release_item(item: Dictionary) -> Array[Node3D]:
	var out: Array[Node3D] = []
	var key := key_of(item)
	if not _pieces.has(key) or _going(key):
		return out
	for part: Dictionary in _pieces[key]["parts"]:
		var node: Node3D = part["node"]
		_free_body(part)
		var at := node.global_transform if node.is_inside_tree() else node.transform
		remove_child(node)
		node.visible = true
		node.set_meta("loot_at", at)
		out.append(node)
	_pieces.erase(key)
	_heap.erase(key)
	_stir()
	set_process(true)
	return out

# --- Lauf --------------------------------------------------------------------------------------------

## Der harte Weg: Fallendes liegt im Haufen, Steigendes auf dem Glas, Gehendes ist fort. Mit Physik sackt der
## gerechnete Haufen danach nur noch zurecht.
func settle_hard() -> void:
	for key: String in _pieces.keys():
		if _going(key):
			_drop_piece(key)
			continue
		_pieces[key]["mode"] = "rest"
	var fresh := _bodies().is_empty()
	var stacked := 0
	for key: String in _pieces:
		var p: Dictionary = _pieces[key]
		var parts: Array = p["parts"]
		for i in parts.size():
			var part: Dictionary = parts[i]
			var node: Node3D = part["node"]
			node.visible = true
			node.scale = Vector3.ONE
			part["landed"] = true
			if part.has("body"):
				continue
			if String(p["place"]) == "heap" and _live() and not fresh:
				node.transform = _release(part)
				node.position.y = minf(node.position.y + 0.3 * float(stacked), CEILING - 0.4)
				stacked += 1
			else:
				node.transform = _goal(key, i)
			if String(p["place"]) == "heap" and _live():
				_spawn(part, Vector3.ZERO)
	_glow_t0 = -100.0
	_write_glow()
	set_process(_awake())

## Alles fort (Laufwechsel).
func clear() -> void:
	for key: String in _pieces.keys():
		_drop_piece(key)
	_heap.clear()
	_plan.clear()
	_plan_feet.clear()
	_seated = []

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
				_tick_fall(key, t)
			"rise":
				if t >= RISE_TIME:
					p["mode"] = "rest"
			"eject":
				if t >= EJECT_TIME:
					p["mode"] = "rest"
			"drain":
				if t >= DRAIN_TIME:
					_drop_piece(key)
			"take":
				if t >= TAKE_TIME:
					_drop_piece(key)
	_tick_bodies(delta)
	_write(delta)
	if not animating() and _clock - _glow_t0 > MINT_TIME + FLIGHT_TIME:
		# Einmal hart nachgeführt: danach steht alles genau auf seinem Platz.
		_write()
		set_process(false)

## Körper für Körper landet; mit Physik übernimmt über dem Kanal der Fall.
func _tick_fall(key: String, t: float) -> void:
	var p: Dictionary = _pieces[key]
	var all := true
	var parts: Array = p["parts"]
	for i in parts.size():
		var part: Dictionary = parts[i]
		if bool(part["landed"]):
			continue
		if t - PART_STAGGER * float(i) < FLIGHT_TIME:
			all = false
			continue
		part["landed"] = true
		if _live():
			var goal: Transform3D = part["goal"]
			(part["node"] as Node3D).transform = goal
			_spawn(part, Vector3((goal.origin.x - _inlet.x) * 0.5, -4.0, goal.origin.z * 0.3))
			_stir()
	if all:
		p["mode"] = "rest"

func _start(p: Dictionary, mode: String, t0: float) -> void:
	p["mode"] = mode
	p["t0"] = t0
	for part: Dictionary in p["parts"]:
		var node: Node3D = part["node"]
		_free_body(part)
		part["from"] = node.position
		part["from_basis"] = node.basis.orthonormalized()
		if mode == "mint":
			part["landed"] = false
		part.erase("goal")

func _going(key: String) -> bool:
	return String(_pieces[key]["mode"]) in ["drain", "take"]

func _drop_piece(key: String) -> void:
	for part: Dictionary in _pieces[key]["parts"]:
		_free_body(part)
		(part["node"] as Node3D).queue_free()
	_pieces.erase(key)

func _add(key: String, item: Dictionary, place: String) -> Dictionary:
	_ensure_glow()
	var parts: Array = []
	for sub in parts_of(item):
		var node := make_piece(sub)
		add_child(node)
		parts.append({"node": node, "size": item_bounds(node).size, "value": int(sub.get("chip", 0)),
			"seed": absi(hash("%s#%d" % [key, parts.size()])) % 1000003, "landed": true,
			"from": Vector3.ZERO, "from_basis": Basis(), "upright": not sub.has("cell")})
	var p := {"kind": kind_of(item), "item": item, "foot": foot_of(item), "place": place, "mode": "rest",
		"t0": _clock, "parts": parts}
	_pieces[key] = p
	return p

## Ein Sammelstück fürs Glas übernimmt die liegenden Körper seiner Quellen.
func _gather_parts(key: String, item: Dictionary) -> void:
	if _pieces.has(key) or not item.has("from"):
		return
	var parts: Array = []
	for source: Dictionary in item["from"]:
		var from := key_of(source)
		if _pieces.has(from) and not _going(from):
			parts.append_array(_pieces[from]["parts"])
			_pieces.erase(from)
	if parts.is_empty():
		return
	parts.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["value"]) > int(b["value"]))
	_pieces[key] = {"kind": kind_of(item), "item": item, "foot": foot_of(item), "place": "heap", "mode": "rest",
		"t0": _clock, "parts": parts}

## Wo Körper i eines Stücks liegen soll (lokal): im gerechneten Haufen oder auf dem Glas.
func _goal(key: String, i: int) -> Transform3D:
	var p: Dictionary = _pieces[key]
	if String(p["place"]) == "shelf":
		return Transform3D(Basis(), shelf_slot(_plan.find(key)) + slots_of(String(p["kind"]), (p["parts"] as Array).size())[i])
	var index := i
	for k in _heap:
		if k == key:
			break
		index += (_pieces[k]["parts"] as Array).size() if _pieces.has(k) else 0
	var lay := _heap_lay()
	return lay[index] if index < lay.size() else (p["parts"][i]["node"] as Node3D).transform

func _heap_lay() -> Array[Transform3D]:
	var sizes: Array[Vector3] = []
	var seeds: Array[int] = []
	for key in _heap:
		if not _pieces.has(key):
			continue
		for part: Dictionary in _pieces[key]["parts"]:
			sizes.append(part["size"])
			seeds.append(int(part["seed"]))
	var sig := [seeds, _half]
	if sig != _heap_sig:
		_heap_sig = sig
		_heap_cache = heap_layout(sizes, seeds, _half)
	return _heap_cache

func _write(delta := 0.0) -> void:
	var share := 1.0 - exp(-FOLLOW * delta) if delta > 0.0 else 1.0
	for key: String in _pieces:
		var p: Dictionary = _pieces[key]
		var parts: Array = p["parts"]
		for i in parts.size():
			_write_part(key, p, i, parts[i], _clock - float(p["t0"]), share)
	_write_glow()

func _write_part(key: String, p: Dictionary, i: int, part: Dictionary, t: float, share: float) -> void:
	var node: Node3D = part["node"]
	var from: Vector3 = part["from"]
	match String(p["mode"]):
		"mint":
			node.visible = false
		"fall":
			if bool(part["landed"]):
				_rest(key, i, part, share)
				return
			var u := (t - PART_STAGGER * float(i)) / FLIGHT_TIME
			node.visible = u > 0.0
			if u <= 0.0:
				return
			if not part.has("goal"):
				part["goal"] = _release(part) if _live() else _goal(key, i)
			var goal: Transform3D = part["goal"] if _live() else _goal(key, i)
			node.position = _inlet.lerp(goal.origin, u) + Vector3.UP * FLIGHT_HUMP * 4.0 * u * (1.0 - u)
			node.basis = Basis(Vector3.UP, PI * 0.5).slerp(goal.basis.orthonormalized(), _ease(u))
			node.scale = Vector3.ONE * maxf(_ease(minf(u * 2.5, 1.0)), 0.001)
		"drain":
			var u := clampf(t / DRAIN_TIME, 0.0, 1.0)
			var at := from.lerp(Vector3(0.0, from.y, 0.0), _ease(minf(u / 0.75, 1.0)))
			at.y = lerpf(from.y, PotFloorBody.BASIN_Y, u * u) + DRAIN_HOP * 4.0 * u * (1.0 - u)
			node.position = at
			node.scale = Vector3.ONE * maxf(1.0 - 0.9 * _ease(maxf(u - 0.5, 0.0) / 0.5), 0.001)
		"rise", "eject":
			var rise := String(p["mode"]) == "rise"
			var start := from if rise else _eject_from
			var goal := _goal(key, i)
			if t < 0.0:
				node.position = start
				return
			var u := _ease(clampf(t / (RISE_TIME if rise else EJECT_TIME), 0.0, 1.0))
			node.visible = true
			node.position = start.lerp(goal.origin, u) + Vector3.UP * (RISE_HUMP if rise else PotBlobBody.EJECT_HUMP) * 4.0 * u * (1.0 - u)
			node.basis = (part["from_basis"] as Basis).slerp(goal.basis, u) if rise else goal.basis
			node.scale = Vector3.ONE * (1.0 if rise else maxf(_ease(minf(t / (EJECT_TIME * 0.4), 1.0)), 0.001))
		"take":
			var u := _ease(clampf(t / TAKE_TIME, 0.0, 1.0))
			node.position = from + Vector3.UP * u
			node.scale = Vector3.ONE * maxf(1.0 - u, 0.001)
		_:
			_rest(key, i, part, share)

## Ein liegender Körper folgt seiner Physik oder seinem gerechneten Platz.
func _rest(key: String, i: int, part: Dictionary, share: float) -> void:
	var node: Node3D = part["node"]
	node.visible = true
	if part.has("body"):
		var body: RigidBody3D = part["body"]
		node.transform = body.transform * Transform3D(Basis(), Vector3(0.0, -(part["size"] as Vector3).y * 0.5, 0.0))
		return
	var goal := _goal(key, i)
	node.scale = Vector3.ONE
	node.position = node.position.lerp(goal.origin, share)
	node.basis = goal.basis

# --- Physik ------------------------------------------------------------------------------------------

func _live() -> bool:
	return physical and is_inside_tree()

func _bodies() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for key: String in _pieces:
		for part: Dictionary in _pieces[key]["parts"]:
			if part.has("body"):
				out.append(part)
	return out

func _awake() -> bool:
	for part in _bodies():
		if not (part["body"] as RigidBody3D).sleeping:
			return true
	return false

## Weckt den ganzen Haufen: etwas kam dazu oder ging.
func _stir() -> void:
	_stirred = _clock
	for part in _bodies():
		(part["body"] as RigidBody3D).sleeping = false

## Wo ein Körper losgelassen wird: dicht über dem, was an seiner Stelle schon liegt.
func _release(part: Dictionary) -> Transform3D:
	var size: Vector3 = part["size"]
	var seed := int(part["seed"])
	var bodies := _bodies()
	var spot := Vector3.ZERO
	var top := PotFloorBody.RING_Y
	var best := INF
	for k in TRIES:
		var next := ring_spot(seed * TRIES + k, size, _half)
		var at := Vector2(next.x, next.y)
		var under := PotFloorBody.RING_Y
		for other in bodies:
			var p := (other["body"] as RigidBody3D).position
			if Vector2(p.x, p.z).distance_to(at) < maxf(2.4, size.x * 0.5):
				under = maxf(under, p.y)
		var cost := under + STICKS_OUT * sticks_out(at, next.z, size, _half)
		if cost < best:
			best = cost
			spot = next
			top = under
	# Ein großes Stück fällt flacher, sonst stößt es ans Glas.
	var lean := minf(1.0, 3.0 / maxf(size.x, size.z)) * 0.6
	var tip := Basis.from_euler(Vector3(_rand(seed, 6) * lean, spot.z, _rand(seed, 7) * lean))
	return Transform3D(tip, Vector3(spot.x, clampf(top + 1.4, PotFloorBody.RING_Y + 1.0, CEILING - 0.9), spot.y))

func _spawn(part: Dictionary, velocity: Vector3) -> void:
	_build_basin()
	var size: Vector3 = part["size"]
	var node: Node3D = part["node"]
	var hull: Shape3D
	if int(part["value"]) > 0:
		var disc := CylinderShape3D.new()
		disc.radius = ChipStackView.CHIP_RADIUS
		disc.height = ChipStackView.CHIP_HEIGHT
		hull = disc
	else:
		var box := BoxShape3D.new()
		box.size = Vector3(size.x, maxf(size.y, HULL_MIN), size.z)
		hull = box
	var body := RigidBody3D.new()
	body.collision_layer = PHYS_LAYER
	body.collision_mask = PHYS_LAYER
	body.gravity_scale = FALL_GRAVITY
	body.linear_damp = 0.4
	body.angular_damp = 1.5
	body.continuous_cd = true
	body.physics_material_override = _grip()
	var shape := CollisionShape3D.new()
	shape.shape = hull
	body.add_child(shape)
	body.transform = node.transform.orthonormalized() * Transform3D(Basis(), Vector3(0.0, size.y * 0.5, 0.0))
	body.linear_velocity = velocity
	add_child(body)
	part["body"] = body
	_stirred = _clock

static var _grip_res: PhysicsMaterial

static func _grip() -> PhysicsMaterial:
	if _grip_res == null:
		_grip_res = PhysicsMaterial.new()
		_grip_res.friction = 0.75
		_grip_res.bounce = 0.05
	return _grip_res

func _free_body(part: Dictionary) -> void:
	if part.has("body"):
		(part["body"] as RigidBody3D).queue_free()
		part.erase("body")

## Solange der Haufen wach ist: Karten drehen das Gesicht nach oben, Ausreißer kommen zurück, Unruhe endet.
func _tick_bodies(delta: float) -> void:
	var bodies := _bodies()
	var outer := ring_half(_half)
	var inner := core_half(_half)
	var over := _clock - _stirred > SETTLE_MAX
	for part in bodies:
		var body: RigidBody3D = part["body"]
		var at := body.position
		var flat := Vector2(at.x, at.z)
		if at.y < PotFloorBody.RING_Y - 0.5 or at.y > 0.5 or PotFloorBody.rho_of(flat, outer) > 1.15 or PotFloorBody.rho_of(flat, inner) < 0.7:
			body.linear_velocity = Vector3.ZERO
			body.angular_velocity = Vector3.ZERO
			body.transform = Transform3D(Basis(), Vector3(0.0, CEILING - 1.0, (outer.y + inner.y) * 0.5 * (1.0 if at.z >= 0.0 else -1.0)))
			continue
		var up := body.basis.y
		if bool(part["upright"]) and up.y < 0.0:
			if body.sleeping or over:
				# Der Quader ist symmetrisch: das Wenden stört den Haufen nicht.
				body.transform = Transform3D(body.basis * Basis(Vector3.RIGHT, PI), at)
			else:
				var turn := up.cross(Vector3.UP)
				body.angular_velocity += (turn.normalized() if turn.length() > 0.05 else body.basis.x) * RIGHTING * delta
		if over and not body.sleeping:
			body.sleeping = true

## Der Kanal der Physik: außen und um die Gems je ein Kranz massiver Quader, Boden und Decke.
func _build_basin() -> void:
	if _basin != null and _walls_half == _half:
		return
	if _basin != null:
		_basin.queue_free()
	_walls_half = _half
	_basin = StaticBody3D.new()
	_basin.name = "Wand"
	_basin.collision_layer = PHYS_LAYER
	_basin.collision_mask = 0
	_basin.physics_material_override = _grip()
	var bh := ring_half(_half)
	var high := -PotFloorBody.RING_Y + WALL_THICK
	for side: float in [1.0, -1.0]:
		var rim := PotFloorBody.rim_points(bh if side > 0.0 else core_half(_half))
		# Innen dürfen die Quader an den Ecken nicht über die Lippe ragen.
		var extra := 0.6 if side > 0.0 else 0.0
		for i in range(0, rim.size(), WALL_EVERY):
			var a := rim[i]
			var b := rim[(i + WALL_EVERY) % rim.size()]
			var along := b - a
			var out := Vector2(along.y, -along.x).normalized()
			if out.dot(a) < 0.0:
				out = -out
			var mid := (a + b) * 0.5 + out * side * WALL_THICK * 0.5
			_solid(Vector3(along.length() + extra, high, WALL_THICK), Transform3D(Basis(Vector3.UP, -atan2(along.y, along.x)),
				Vector3(mid.x, PotFloorBody.RING_Y + high * 0.5 - WALL_THICK * 0.5, mid.y)))
	var plate := Vector3(bh.x * 2.0 + WALL_THICK, WALL_THICK, bh.y * 2.0 + WALL_THICK)
	_solid(plate, Transform3D(Basis(), Vector3(0.0, PotFloorBody.RING_Y - WALL_THICK * 0.5, 0.0)))
	_solid(plate, Transform3D(Basis(), Vector3(0.0, CEILING + WALL_THICK * 0.5, 0.0)))
	add_child(_basin)

func _solid(size: Vector3, at: Transform3D) -> void:
	var box := BoxShape3D.new()
	box.size = size
	var node := CollisionShape3D.new()
	node.shape = box
	node.transform = at
	_basin.add_child(node)

## Das Licht im Einlauf, solange ein Stück geprägt wird.
func _write_glow() -> void:
	if _glow == null:
		return
	var t := _clock - _glow_t0
	var on := t >= 0.0 and t < MINT_TIME + FLIGHT_TIME * 0.6
	_glow.visible = on
	if on:
		var u := t / (MINT_TIME + FLIGHT_TIME * 0.6)
		_glow.position = _inlet + Vector3(-MINT_RADIUS * 0.6, 0.0, 0.0)
		_glow.scale = Vector3.ONE * maxf(sin(PI * u), 0.001)

## Ein Körper aus parts_of, die Unterseite mittig im Ursprung.
static func make_piece(item: Dictionary) -> Node3D:
	var holder := Node3D.new()
	var inner: Node3D
	if item.has("chip"):
		holder.name = "Chip"
		inner = ChipStackView.make_chip(int(item["chip"]), true)
		holder.add_child(inner)
	elif item.has("cell"):
		holder.name = "Elko"
		var cell := ElkoBody.build()
		(cell.material_override as StandardMaterial3D).albedo_color = ENERGY_TINT
		holder.add_child(cell)
		inner = cell
	elif kind_of(item) == KIND_PART:
		holder.name = "Modul"
		var body := ComboPartBody.new()
		body.name = "PitPart"
		holder.add_child(body)
		body.setup(item["part"] as ComboPart)
		inner = body
	elif kind_of(item) == KIND_DISK:
		holder.name = "Diskette"
		var disk := CharmDiskView.new(item["charm"] as Charm)
		disk.name = "Charm"
		holder.add_child(disk)
		disk._ready()  # baut die Meshes schon vor dem Baum, sonst mißt item_bounds nichts
		inner = disk
	elif kind_of(item) == KIND_POWERBANK:
		holder.name = "Speicher"
		inner = SecretShopBody.powerbank_body()
		holder.add_child(inner)
	else:
		holder.name = "Riegel"
		var stick := StampStick.new()
		stick.name = "Stempel"
		holder.add_child(stick)
		stick.setup(item["pack"] as Pack)
		inner = stick
	var box := item_bounds(holder)
	inner.position -= Vector3(box.get_center().x, box.position.y, box.get_center().z)
	return holder

## Die Hülle eines Stücks im Raum seines Elternknotens (Lage ohne Verschiebung), aus seinen Netzen.
static func item_bounds(item: Node3D) -> AABB:
	var out := AABB()
	var first := true
	var stack: Array = [[item, Transform3D(item.transform.basis, Vector3.ZERO)]]
	while not stack.is_empty():
		var entry: Array = stack.pop_back()
		var node: Node3D = entry[0]
		var xf: Transform3D = entry[1]
		var mesh := node as MeshInstance3D
		if mesh != null and mesh.mesh != null and mesh.visible:
			var box: AABB = xf * mesh.mesh.get_aabb()
			out = box if first else out.merge(box)
			first = false
		var multi := node as MultiMeshInstance3D
		if multi != null and multi.multimesh != null and multi.visible \
				and multi.multimesh.instance_count > 0:
			var mbox: AABB = xf * multi.multimesh.get_aabb()
			out = mbox if first else out.merge(mbox)
			first = false
		for child in node.get_children():
			if child is Node3D:
				stack.append([child, xf * (child as Node3D).transform])
	return out

static func _ease(u: float) -> float:
	u = clampf(u, 0.0, 1.0)
	return u * u * (3.0 - 2.0 * u)
