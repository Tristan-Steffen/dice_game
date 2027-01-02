class_name PotLootBody
extends Node3D
## Die BEUTE beim KASSIEREN: bis dahin war sie ein Lichtzeichen (LootGlyph). Die Zeichen steigen aus dem Schacht übers
## offene Glas, drehen sich dort einmal, blitzen und sind dann das Stück selbst (Riegel, Module, Disketten, Powerbanks,
## Projektoren, Chips, Elkos), in Reihen auf dem Glas; von da fliegt jedes an seinen Platz. seat ist der EINE Schreiber.
## Lokal = Ursprung des PotFloorBody (y 0 = Glas, x Bild-oben, z Bild-rechts).

const KIND_STICK := "stick"
const KIND_PART := "part"
const KIND_DISK := "disk"
const KIND_CHIPS := "chips"
const KIND_ENERGY := "energy"
const KIND_POWERBANK := "powerbank"
const KIND_PROJECTOR := "projector"
## Mehr Körper zeigt alles Geld bzw. alle Energie auf dem Glas nicht; die Summe nennt der Name.
const SUM_MAX := CHIP_COLUMN * CHIP_COLUMNS_MAX
## Auf dem Glas steht Geld als Türme bis zu dieser Höhe, Energie in Reihen zu so vielen.
const CHIP_COLUMN := 6
const CHIP_COLUMNS_MAX := 4
const CHIP_PITCH := ChipStackView.CHIP_RADIUS * 2.08
const CELLS_ROW := 4
const ENERGY_TINT := Color(CasinoStyle.ENERGY.r / CasinoStyle.ENERGY.b, CasinoStyle.ENERGY.g / CasinoStyle.ENERGY.b, 1.0)

## Ein Zeichen steigt, dreht sich und wird zum Stück.
const LIFT_TIME := 0.55
const TURN_TIME := 0.28
const RISE_TIME := LIFT_TIME + TURN_TIME
const RISE_STAGGER := 0.12
const RISE_HUMP := 1.1
## Aus dieser Tiefe unter dem Glas kommen sie.
const RISE_FROM := -2.2
const HOVER := 1.2
const ICON_SIDE := 1.9
## So lange klingt der Blitz der Verwandlung am Stück nach.
const POP_TIME := 0.22
const TAKE_TIME := 0.35
const FOLLOW := 10.0
## Unterste Reihe auf dem Glas und eine einzelne in der Mitte.
const SHELF_X := -3.1
const SHELF_X_SINGLE := -0.7
const SHELF_GAP := 0.4
const SHELF_PITCH := 4.6
const SHELF_SPAN := 25.0
const SHELF_ROW_STEP := 6.2
## So viele Stücke passen auf einmal aufs Glas (zwei Reihen); mehr kommt in Gruppen.
const SHELF_PAGE := 10
## So viele Gruppen gehen in Ruhe, danach teilen sich alle übrigen TAKE_BUDGET; schneller als TAKE_PACE_MIN wird keine.
const TAKE_CALM_PAGES := 2
const TAKE_BUDGET := 5.0
const TAKE_PAGE_TIME := 3.6
const TAKE_PACE_MIN := 0.2

## Faktor auf das Steigen und Gehen (Gruppen des Nehmens).
var take_pace := 1.0

## Schlüssel -> {kind, item, foot, mode (rest, rise, take), t0, pace, parts: [{node, from}]}.
var _pieces := {}
var _plan: Array[String] = []
var _plan_feet: Array[Vector2] = []
var _half := Vector2(DicePit.OPEN_HALF_X, DicePit.OPEN_HALF_Z)
var _clock := 0.0
var _seated: Array = []
var _shelf_sig: Array[Vector2] = []
var _shelf_cache: Array[Dictionary] = []
var _icons: MultiMesh
## Zeichen, die gerade zu sehen sind, zur Kontrolle.
var _icons_shown := 0

func _ready() -> void:
	set_process(animating())

## Der EINE Schreiber. state: {half, plan (alle Stücke dieser Gruppe in Folge, legt die Plätze fest), shelf (die davon oben
## sind)}. Was in shelf neu ist, steigt; was fehlt, geht.
func seat(state: Dictionary, hard := false) -> void:
	_half = state.get("half", _half)
	var shelf: Array = state.get("shelf", [])
	var plan: Array = state.get("plan", shelf)
	var sig := [shelf.map(key_of), plan.map(key_of)]
	if sig != _seated:
		_seated = sig
		if not plan.is_empty():
			_plan.assign(plan.map(key_of))
			_plan_feet.assign(plan.map(foot_of))
		var wanted := {}
		var nth := 0
		for item: Dictionary in shelf:
			var key := key_of(item)
			wanted[key] = true
			if not _pieces.has(key):
				_add(key, item, _clock + RISE_STAGGER * float(nth) * take_pace)
				nth += 1
		for key: String in _pieces:
			if not wanted.has(key) and String(_pieces[key]["mode"]) != "take":
				_leave(_pieces[key])
		set_process(true)
		_write()
	if hard:
		settle_hard()

## So lange steigen count Stücke bei take_pace 1, bis das letzte liegt.
static func rise_time(count: int) -> float:
	return RISE_TIME + POP_TIME + RISE_STAGGER * float(maxi(count - 1, 0))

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
		PotPrize.ITEM_PROJECTOR:
			return KIND_PROJECTOR
	return KIND_STICK

## Die Folge fürs Glas: Karten, dann Charms, Powerbanks und Projektoren, dann alles Geld als EIN Stück und alle Energie als eines (from = ihre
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
			KIND_DISK, KIND_POWERBANK, KIND_PROJECTOR:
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

## Die Gruppen fürs Glas; sind es mehr, als die Zeit trägt, fehlen welche vor der letzten (Geld, Energie, Module).
static func take_pages(all: Array) -> Array[Array]:
	var pages: Array[Array] = []
	for first in range(0, all.size(), SHELF_PAGE):
		pages.append(all.slice(first, first + SHELF_PAGE))
	var most := TAKE_CALM_PAGES + int(TAKE_BUDGET / (TAKE_PAGE_TIME * TAKE_PACE_MIN))
	if pages.size() > most:
		var last: Array = pages.back()
		pages.resize(most - 1)
		pages.append(last)
	return pages

static func take_pace_of(page: int, pages: int) -> float:
	if page < TAKE_CALM_PAGES:
		return 1.0
	return clampf(TAKE_BUDGET / (TAKE_PAGE_TIME * float(pages - TAKE_CALM_PAGES)), TAKE_PACE_MIN, 1.0)

## Die einzelnen Körper eines Stücks: {chip: Wert}, {cell: true} oder das Stück selbst; Chips absteigend,
## eine Summe höchstens SUM_MAX.
static func parts_of(item: Dictionary) -> Array[Dictionary]:
	var all := _all_parts(item)
	return all.slice(0, SUM_MAX) if item.has("from") else all

static func _all_parts(item: Dictionary) -> Array[Dictionary]:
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
		KIND_PROJECTOR:
			var box := CharmReaderView.local_bounds().size
			return Vector2(box.x, box.z)
		KIND_CHIPS:
			one = Vector2.ONE * ChipStackView.CHIP_RADIUS * 2.0
		KIND_ENERGY:
			one = ElkoBody.footprint()
	var reach := Vector2.ZERO
	for slot in slots_of(kind_of(item), parts_of(item).size()):
		reach = reach.max(Vector2(absf(slot.x), absf(slot.z)))
	return one + reach * 2.0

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
		if p.is_empty() or String(p["mode"]) == "take":
			continue
		out.append({"item": p["item"], "at": to_global(shelf_slot(i)), "foot": p["foot"],
			"width": float(_shelf_lay()[i]["width"])})
	return out

func piece_count() -> int:
	return _pieces.size()

func icons_shown() -> int:
	return _icons_shown

func animating() -> bool:
	return _pieces.values().any(func(p: Dictionary) -> bool: return String(p["mode"]) != "rest")

## Löst die Modul-Körper vom Glas (Reihenfolge der Reihe); der Aufrufer hängt sie um. Meta loot_at = Welt.
func release_parts() -> Array[ComboPartBody]:
	var out: Array[ComboPartBody] = []
	for key in _plan:
		var p: Dictionary = _pieces.get(key, {})
		if p.is_empty() or String(p["kind"]) != KIND_PART or String(p["mode"]) == "take":
			continue
		_land(p, key)
		var holder: Node3D = p["parts"][0]["node"]
		var body := holder.get_node("PitPart") as ComboPartBody
		var at := body.global_position
		holder.remove_child(body)
		body.set_meta("loot_at", at)
		out.append(body)
		_drop_piece(key)
	return out

## Löst die Körper eines Stücks vom Glas; der Aufrufer hängt sie um. Der nächste Stand muß ohne das Stück kommen.
## Meta loot_at = Welt.
func release_item(item: Dictionary) -> Array[Node3D]:
	var out: Array[Node3D] = []
	var key := key_of(item)
	if not _pieces.has(key) or String(_pieces[key]["mode"]) == "take":
		return out
	_land(_pieces[key], key)
	for part: Dictionary in _pieces[key]["parts"]:
		var node: Node3D = part["node"]
		var at := node.global_transform if node.is_inside_tree() else node.transform
		remove_child(node)
		node.set_meta("loot_at", at)
		out.append(node)
	_pieces.erase(key)
	return out

# --- Lauf --------------------------------------------------------------------------------------------

## Der harte Weg: Steigendes liegt auf dem Glas, Gehendes ist fort.
func settle_hard() -> void:
	for key: String in _pieces.keys():
		if String(_pieces[key]["mode"]) == "take":
			_drop_piece(key)
		else:
			_land(_pieces[key], key)
	_write()
	set_process(false)

## Alles fort (Laufwechsel).
func clear() -> void:
	for key: String in _pieces.keys():
		_drop_piece(key)
	_plan.clear()
	_plan_feet.clear()
	_seated = []
	_write()

func _process(delta: float) -> void:
	tick(delta)

func tick(delta: float) -> void:
	_clock += delta
	for key: String in _pieces.keys():
		var p: Dictionary = _pieces[key]
		match String(p["mode"]):
			"rise":
				if _age(p) >= RISE_TIME + POP_TIME:
					p["mode"] = "rest"
			"take":
				if _age(p) >= TAKE_TIME:
					_drop_piece(key)
	_write(delta)
	set_process(animating())

func _age(p: Dictionary) -> float:
	return (_clock - float(p["t0"])) / maxf(float(p["pace"]), 0.001)

func _add(key: String, item: Dictionary, t0: float) -> void:
	var parts: Array = []
	for sub in parts_of(item):
		var node := make_piece(sub)
		node.visible = false
		add_child(node)
		parts.append({"node": node, "from": Vector3.ZERO})
	_pieces[key] = {"kind": kind_of(item), "item": item, "foot": foot_of(item), "mode": "rise", "t0": t0, "pace": take_pace, "parts": parts}

func _leave(p: Dictionary) -> void:
	p["mode"] = "take"
	p["t0"] = _clock
	p["pace"] = take_pace
	for part: Dictionary in p["parts"]:
		part["from"] = (part["node"] as Node3D).position

func _land(p: Dictionary, key: String) -> void:
	p["mode"] = "rest"
	for i in (p["parts"] as Array).size():
		var node: Node3D = p["parts"][i]["node"]
		node.visible = true
		node.scale = Vector3.ONE
		node.position = _goal(key, i)

func _drop_piece(key: String) -> void:
	for part: Dictionary in _pieces[key]["parts"]:
		(part["node"] as Node3D).queue_free()
	_pieces.erase(key)

## Wo Körper i eines Stücks auf dem Glas liegt (lokal).
func _goal(key: String, i: int) -> Vector3:
	var p: Dictionary = _pieces[key]
	return shelf_slot(_plan.find(key)) + slots_of(String(p["kind"]), (p["parts"] as Array).size())[i]

func _write(delta := 0.0) -> void:
	var share := 1.0 - exp(-FOLLOW * delta) if delta > 0.0 else 1.0
	var icons: Array[Array] = []
	for key: String in _pieces:
		var p: Dictionary = _pieces[key]
		var t := _age(p)
		match String(p["mode"]):
			"rise":
				_write_rise(key, p, t, icons)
			"take":
				var u := _ease(clampf(t / TAKE_TIME, 0.0, 1.0))
				for part: Dictionary in p["parts"]:
					(part["node"] as Node3D).position = (part["from"] as Vector3) + Vector3.UP * u
					(part["node"] as Node3D).scale = Vector3.ONE * maxf(1.0 - u, 0.001)
			_:
				for i in (p["parts"] as Array).size():
					var node: Node3D = p["parts"][i]["node"]
					node.visible = true
					node.scale = Vector3.ONE
					node.position = node.position.lerp(_goal(key, i), share)
	_write_icons(icons)

## Das Zeichen steigt im Bogen und überschlägt sich einmal; im Blitz danach ist es das Stück, das sich auf den Platz senkt.
func _write_rise(key: String, p: Dictionary, t: float, icons: Array[Array]) -> void:
	var here := t >= RISE_TIME
	for i in (p["parts"] as Array).size():
		var node: Node3D = p["parts"][i]["node"]
		node.visible = here
		if here:
			var u := _ease((t - RISE_TIME) / POP_TIME)
			node.position = _goal(key, i) + Vector3.UP * HOVER * 0.5 * (1.0 - u)
			node.scale = Vector3.ONE * lerpf(0.7, 1.0, u)
	if t < 0.0:
		return
	var rest := shelf_slot(_plan.find(key)) + Vector3.UP * HOVER
	var lift := _ease(t / LIFT_TIME)
	var at := Vector3(rest.x - 1.5, RISE_FROM, rest.z).lerp(rest, lift) + Vector3.UP * RISE_HUMP * sin(lift * PI)
	var turn := clampf((t - LIFT_TIME) / TURN_TIME, 0.0, 1.0)
	var glow := 1.0 + 1.6 * turn * turn
	var side := ICON_SIDE * lerpf(0.55, 1.0, lift)
	if here:
		var u := (t - RISE_TIME) / POP_TIME
		if u > 0.35:
			return
		side *= 1.0 + 0.5 * u
		glow = 2.6 * (1.0 - u)
	icons.append([Transform3D(Basis(Vector3.RIGHT, turn * TAU) * BitFlight.TURN * Basis.from_scale(Vector3.ONE * side), at), p["item"], glow])

func _write_icons(icons: Array[Array]) -> void:
	_icons_shown = icons.size()
	if _icons == null:
		if icons.is_empty():
			return
		var quad := PlaneMesh.new()
		quad.size = Vector2.ONE
		_icons = MultiMesh.new()
		_icons.transform_format = MultiMesh.TRANSFORM_3D
		_icons.use_colors = true
		_icons.use_custom_data = true
		_icons.mesh = quad
		var node := MultiMeshInstance3D.new()
		node.name = "Zeichen"
		node.multimesh = _icons
		node.material_override = LootGlyph.skin()
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.custom_aabb = AABB(Vector3(-_half.x, -4.0, -_half.y), Vector3(_half.x * 2.0, 12.0, _half.y * 2.0))
		add_child(node)
	if _icons.instance_count < icons.size():
		_icons.instance_count = icons.size()
	_icons.visible_instance_count = icons.size()
	for i in icons.size():
		var item: Dictionary = icons[i][1]
		_icons.set_instance_transform(i, icons[i][0])
		_icons.set_instance_color(i, LootGlyph.tint_of(int(item.get("tier", 0))))
		_icons.set_instance_custom_data(i, LootGlyph.custom_of(String(item.get("kind", "")), icons[i][2]))

# --- Körper ------------------------------------------------------------------------------------------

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
	elif kind_of(item) == KIND_PROJECTOR:
		holder.name = "Projektor"
		var reader := CharmReaderView.new()
		holder.add_child(reader)
		reader._ready()  # baut die Meshes schon vor dem Baum
		reader.set_charm(null)
		(reader.get_node("Lichthof") as Node3D).visible = false
		inner = reader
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
