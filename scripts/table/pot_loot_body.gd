class_name PotLootBody
extends Node3D
## Die BEUTE der Etappe: verdiente Stücke als echte Körper auf dem Boden der Grube (Riegel, Module, Disketten,
## Powerbanks, Projektoren, Geld als lose Chips, Energie als lose Elkos), nebeneinander, solange Platz ist.
## Neue fliegen als ROHLING (LootBlank) aus dem Einlauf, steigen am Boden die Treppe der Seltenheit und werden dann das
## Stück; ab da gilt die Physik (Jolt), Karten liegen immer mit dem Gesicht nach oben.
## Verlorene fliegen in den Abfluß, der Rest sackt nach. Beim Nehmen steigen sie als Reihen aufs Glas. seat ist der EINE
## Schreiber. Lokal = Ursprung des PotFloorBody (y 0 = Glas, x Bild-oben, z Bild-rechts).

## Ein Rohling hat sich verwandelt (nie im harten Weg): jetzt sind Seltenheit und Stück bekannt.
signal revealed(item: Dictionary, at: Vector3)
## Ein Rohling teilt sich im Flug: item ist das Doppel, das dabei entsteht.
signal split(item: Dictionary, at: Vector3)
## Ein Rohling erreicht eine Stufe der Treppe (für Ton und Licht).
signal climbed(item: Dictionary, tier: int, at: Vector3)

const KIND_STICK := "stick"
const KIND_PART := "part"
const KIND_DISK := "disk"
const KIND_CHIPS := "chips"
const KIND_ENERGY := "energy"
const KIND_POWERBANK := "powerbank"
const KIND_PROJECTOR := "projector"
## So viele Körper liegen höchstens auf dem Boden; Stücke darüber sind gebucht, aber verborgen.
const MAX_BODIES := 48
## Mehr Körper zeigt alles Geld bzw. alle Energie auf dem Glas nicht; die Summe nennt der Name.
const SUM_MAX := CHIP_COLUMN * CHIP_COLUMNS_MAX
## Auf dem Glas steht Geld als Türme bis zu dieser Höhe, Energie in Reihen zu so vielen.
const CHIP_COLUMN := 6
const CHIP_COLUMNS_MAX := 4
const CHIP_PITCH := ChipStackView.CHIP_RADIUS * 2.08
const CELLS_ROW := 4
const ENERGY_TINT := Color(CasinoStyle.ENERGY.r / CasinoStyle.ENERGY.b, CasinoStyle.ENERGY.g / CasinoStyle.ENERGY.b, 1.0)

## Ankunft: das Licht im Einlauf, der Flug, dann fällt das Stück auf den Boden.
const GLOW_TIME := 0.35
const GLOW_RADIUS := 0.9
const GLOW_COLOR := Color(0.75, 0.95, 1.0)
const FLIGHT_TIME := 0.42
const FLIGHT_HUMP := 0.2
## Die TREPPE: kurz liegen, je Stufe ein Schlag (Dauer, Hüpfer, Glut), dann der Blitz der Verwandlung; mehrere Chips
## streuen danach auseinander.
const LAND_HOLD := 0.08
const BEAT_TIMES: Array[float] = [0.24, 0.22, 0.27, 0.34, 0.5]
const BEAT_HOPS: Array[float] = [0.12, 0.2, 0.3, 0.46, 0.7]
const BEAT_GLOWS: Array[float] = [0.7, 0.8, 0.9, 1.0, 1.1]
const BEAT_FLASH := 0.4
const HOP_SHARE := 0.6
const TURN_TIME := 0.18
const AFTER_TIME := 0.35
const SCATTER_TIME := 0.26
## Hier im Flug teilt sich das erste Doppel ab, jedes weitere etwas später; auf der Treppe folgt jedes um so viel.
const SPLIT_AT := 0.3
const SPLIT_STEP := 0.1
const SPLIT_LAST := 0.8
const SPLIT_POP := 0.35
const DOUBLE_LAG := 0.12
const DOUBLE_LAG_MAX := 0.96
const HALO_SPAN := 1.9
const DRAIN_TIME := 0.9
const RISE_TIME := 0.8
const RISE_STAGGER := 0.12
const RISE_HUMP := 1.4
const TAKE_TIME := 0.35
const FOLLOW := 10.0
## Nach einem Fumble kommen Verborgene aus dem Einlauf nach: so lange später, so weit auseinander.
const REFILL_WAIT := 0.5
const REFILL_STAGGER := 0.07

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
## Die gerechnete Lage: Raster und Versuche je Stück; so weit dreht sich ein Stück aus dem Lot, damit es lesbar bleibt.
const CELL := 0.4
const TRIES := 48
const GOALS_PER_TICK := 2
const TWIST := 0.9
## Was ein Platz kostet: je Meter Höhe darunter, je Meter über dem Rand; dazu der verdeckte Anteil.
const HIGH_COST := 0.6
const STICKS_OUT := 3.0
## Hüpfer eines verlorenen Stücks.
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
## So viele Gruppen gehen in Ruhe, danach teilen sich alle übrigen TAKE_BUDGET; schneller als TAKE_PACE_MIN wird keine.
const TAKE_CALM_PAGES := 2
const TAKE_BUDGET := 5.0
const TAKE_PAGE_TIME := 3.6
const TAKE_PACE_MIN := 0.2

## Aus (Tests) fährt jedes Stück auf seinen gerechneten Platz im Haufen.
var physical := true
## Tempo der Ankünfte, die ab jetzt beginnen: Flug, Treppe, Teilung (1 = normal, kleiner = schneller).
var pace := 1.0
## Tempo des Nehmens: Aufsteigen und Abgang der Gruppe, die ab jetzt geht.
var take_pace := 1.0
## key -> {kind, item, foot: Vector2, place ("heap"|"shelf"), mode, t0, pace, parts: [{node (Unterseite mittig im
## Ursprung), size: Vector3, seed, value, body (nur im Haufen), landed, from, from_basis}],
## blank (nur bis zur Verwandlung): {node, kind, size, from, goal, parent (Schlüssel des Grundstücks), nth (als
## wievieltes Doppel), tier}}
var _pieces := {}
## Schlüssel der Stücke am Boden, für die kein Körper frei war.
var _hidden := {}
var _heap: Array[String] = []
var _plan: Array[String] = []
var _plan_feet: Array[Vector2] = []
var _half := Vector2(5.9, 12.58)
var _inlet := Vector3(5.9, PotFloorBody.INLET_Y, 0.0)
var _clock := 0.0
var _stirred := -100.0
var _basin: StaticBody3D
var _walls_half := Vector2.ZERO
var _glow: MeshInstance3D
var _glow_material: StandardMaterial3D
var _glow_t0 := -100.0
var _glow_pace := 1.0
## Nachglühen verwandelter Stücke: {node, tier, t0, pace}.
var _halos: Array[Dictionary] = []
var _seated: Array = []
var _heap_sig: Array = []
var _heap_cache: Array[Transform3D] = []
var _shelf_sig: Array[Vector2] = []
var _shelf_cache: Array[Dictionary] = []

## state: {loot: Array (auf dem Boden), shelf: Array (auf dem Glas), plan: Array (alles, was auf diese Reihen
## kommt, in Folge; fehlt es, die shelf), half, inlet, splits ({Schlüssel des Doppels: Schlüssel des Grundstücks})}. Ein
## Stück mit „from“ (gather) sammelt die Körper seiner
## Quellen ein. Weich: Neues fällt aus dem Einlauf, Fortes fliegt in den Abfluß, vom Boden aufs Glas steigt es, vom Glas
## Fortes geht. Hart: alles steht. Über MAX_BODIES bleibt Neues verborgen: ohne Körper, split und revealed; geht etwas in
## den Abfluß, rückt es nach, beim Nehmen steigt es vom Boden mit auf.
func seat(state: Dictionary, hard := false) -> void:
	_half = state.get("half", _half)
	_inlet = state.get("inlet", _inlet)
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
		if _hidden.has(key) and not _pieces.has(key):
			_from_floor(_add(key, items[key], "heap")["parts"])
	var rising := 0
	var left := false
	for key: String in shelf_keys:
		if _pieces.has(key) and String(_pieces[key]["place"]) == "heap" and not _going(key):
			_pieces[key]["place"] = "shelf"
			_start(_pieces[key], "rise", _clock + RISE_STAGGER * take_pace * float(rising), take_pace)
			rising += 1
			left = true
	for key: String in _pieces.keys():
		if _going(key) or shelf_keys.has(key) or heap_keys.has(key):
			continue
		var in_heap := String(_pieces[key]["place"]) == "heap"
		_start(_pieces[key], "drain" if in_heap else "take", _clock, 1.0 if in_heap else take_pace)
		left = left or in_heap
	for key: String in heap_keys + shelf_keys:
		if _pieces.has(key) and _going(key):
			_drop_piece(key)
	_heap = heap_keys
	var splits: Dictionary = state.get("splits", {})
	var known := _hidden
	_hidden = {}
	var taking := not _plan.is_empty()
	var used := 0
	for key in heap_keys:
		used += (_pieces[key]["parts"] as Array).size() if _pieces.has(key) else 0
	var full := false
	var refilled := 0
	for key in heap_keys:
		if _pieces.has(key):
			continue
		var need := parts_of(items[key]).size()
		full = full or used + need > MAX_BODIES
		if full or (taking and known.has(key)):
			_hidden[key] = true
			continue
		used += need
		var p := _add(key, items[key], "heap")
		if hard:
			continue
		if known.has(key):
			_refill(p, _clock + REFILL_WAIT + REFILL_STAGGER * float(refilled))
			if refilled == 0:
				_light_inlet(_clock + REFILL_WAIT)
			refilled += 1
		else:
			_begin(p, String(splits.get(key, "")))
	for key in shelf_keys:
		if not _pieces.has(key):
			_add(key, items[key], "shelf")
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

# --- Lage (rein) -----------------------------------------------------------------------------------

## Platzvorschlag seed für einen Körper: x, z und Drehung, irgendwo auf dem Boden.
static func floor_spot(seed: int, size: Vector3, half: Vector2) -> Vector3:
	var yaw := _rand(seed, 5) * TWIST
	var room := (half * PotFloorBody.FLOOR_SHARE - reach_of(size, yaw)).max(Vector2.ZERO) * 2.0
	return Vector3(_rand(seed, 3) * room.x, _rand(seed, 4) * room.y, yaw)

## So weit (Meter, die schlimmste Ecke) ragt ein Grundriß über den Boden.
static func sticks_out(at: Vector2, yaw: float, size: Vector3, half: Vector2) -> float:
	var outer := half * PotFloorBody.FLOOR_SHARE
	var turn := Basis(Vector3.UP, yaw)
	var worst := 0.0
	for c: Vector2 in [Vector2(1, 1), Vector2(1, -1), Vector2(-1, 1), Vector2(-1, -1)]:
		var e := turn * Vector3(size.x * 0.5 * c.x, 0.0, size.z * 0.5 * c.y)
		worst = maxf(worst, (PotFloorBody.rho_of(at + Vector2(e.x, e.z), outer) - 1.0) * outer.x)
	return worst

static func grid_dims(half: Vector2) -> Vector2i:
	var wide := half * PotFloorBody.FLOOR_SHARE * 2.0
	return Vector2i(int(ceil(wide.x / CELL)) + 1, int(ceil(wide.y / CELL)) + 1)

## Der beste von TRIES Plätzen über dem, was heights (Höhe je Rasterpunkt) schon trägt: {at, yaw, level, cells}.
static func best_spot(seed: int, size: Vector3, half: Vector2, heights: PackedFloat32Array, dims: Vector2i) -> Dictionary:
	var best := INF
	var out := {}
	for k in TRIES:
		var spot := floor_spot(seed * TRIES + k, size, half)
		var at := Vector2(spot.x, spot.y)
		var cost := STICKS_OUT * sticks_out(at, spot.z, size, half)
		if cost >= best:
			continue
		var cells := _cells_under(at, spot.z, size, dims)
		var top := 0.0
		var covered := 0
		for c in cells:
			if heights[c] > 0.0:
				covered += 1
				top = maxf(top, heights[c])
		cost += float(covered) / maxf(float(cells.size()), 1.0) + HIGH_COST * top
		if cost < best:
			best = cost
			out = {"at": at, "yaw": spot.z, "level": top, "cells": cells}
			if cost <= 0.0:
				break
	return out

## Halbe Ausdehnung (x, z) eines gedrehten Grundrisses.
static func reach_of(size: Vector3, yaw: float) -> Vector2:
	var c := absf(cos(yaw))
	var s := absf(sin(yaw))
	return Vector2(size.x * c + size.z * s, size.x * s + size.z * c) * 0.5

## Die gerechnete Lage: je Körper (Größe, seed) die Lage seiner Unterseite; er liegt flach auf dem Höchsten unter sich.
static func heap_layout(sizes: Array[Vector3], seeds: Array[int], half: Vector2) -> Array[Transform3D]:
	var out: Array[Transform3D] = []
	var dims := grid_dims(half)
	var heights := PackedFloat32Array()
	heights.resize(dims.x * dims.y)
	for i in sizes.size():
		var spot := best_spot(seeds[i], sizes[i], half, heights, dims)
		var at: Vector2 = spot["at"]
		for c: int in spot["cells"]:
			heights[c] = float(spot["level"]) + sizes[i].y
		out.append(Transform3D(Basis(Vector3.UP, float(spot["yaw"])),
			Vector3(at.x, PotFloorBody.FLOOR_Y + LiftShaftView.FLOOR_CLEAR + float(spot["level"]), at.y)))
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

## Wie viele gebuchte Stücke am Boden keinen Körper haben.
func hidden_count() -> int:
	return _hidden.size()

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
		_drop_blank(p)
		var body := holder.get_node("PitPart") as ComboPartBody
		var at := body.global_position
		holder.remove_child(body)
		body.set_meta("loot_at", at)
		out.append(body)
		_drop_piece(key)
	return out

## Löst die Körper eines liegenden Stücks (Einsatz einer Wette, Projektor vom Glas); der Aufrufer hängt sie um.
## Der nächste Stand muß ohne das Stück kommen. Meta loot_at = Welt.
func release_item(item: Dictionary) -> Array[Node3D]:
	var out: Array[Node3D] = []
	var key := key_of(item)
	_hidden.erase(key)
	if not _pieces.has(key) or _going(key):
		return out
	_drop_blank(_pieces[key])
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

## Der harte Weg: jeder Rohling ist sein Stück, Fallendes liegt im Haufen, Steigendes auf dem Glas, Gehendes ist fort. Mit Physik sackt der
## gerechnete Haufen danach nur noch zurecht.
func settle_hard() -> void:
	for key: String in _pieces.keys():
		if _going(key):
			_drop_piece(key)
			continue
		_drop_blank(_pieces[key])
		_pieces[key]["mode"] = "rest"
	_drop_halos()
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
			part.erase("goal")
			part.erase("grow")
			if part.has("body"):
				continue
			if String(p["place"]) == "heap" and _live() and not fresh:
				node.transform = _release(part)
				node.position.y = minf(node.position.y + 0.3 * float(stacked), minf(CEILING - 0.4, _ceiling_for(part["size"])))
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
	_hidden.clear()
	_seated = []
	_drop_halos()

func _ready() -> void:
	_ensure_glow()

func _ensure_glow() -> void:
	if _glow != null:
		return
	_glow_material = StandardMaterial3D.new()
	_glow_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_glow_material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_glow_material.no_depth_test = false
	_glow_material.albedo_color = GLOW_COLOR
	var sphere := SphereMesh.new()
	sphere.radius = GLOW_RADIUS
	sphere.height = GLOW_RADIUS * 2.0
	sphere.radial_segments = 16
	sphere.rings = 8
	_glow = MeshInstance3D.new()
	_glow.name = "Einlauflicht"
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
		var t := _age(p)
		match String(p["mode"]):
			"glow":
				if t >= GLOW_TIME:
					_enter(p, "fall", float(p["t0"]) + GLOW_TIME * float(p["pace"]))
			"fall":
				if t >= FLIGHT_TIME:
					_enter(p, "climb", float(p["t0"]) + (FLIGHT_TIME + lag_of(int(p["blank"]["nth"]))) * float(p["pace"]))
			"climb":
				_tick_climb(p, t)
			"scatter":
				_tick_scatter(p, t)
			"rise":
				if t >= RISE_TIME:
					p["mode"] = "rest"
			"drain":
				if t >= DRAIN_TIME:
					_drop_piece(key)
			"take":
				if t >= TAKE_TIME:
					_drop_piece(key)
	_plan_goals()
	_tick_splits()
	_tick_halos()
	_tick_bodies(delta)
	_write(delta)
	if not animating() and _halos.is_empty() and _clock - _glow_t0 > (GLOW_TIME + FLIGHT_TIME) * _glow_pace:
		# Einmal hart nachgeführt: danach steht alles genau auf seinem Platz.
		_write()
		set_process(false)

# --- Der Rohling -------------------------------------------------------------------------------------

## Von der Freigabe eines Stücks bis revealed; doubles = als wievieltes Doppel es sich abspaltet.
static func reveal_time(item: Dictionary, doubles := 0, with_pace := 1.0) -> float:
	return (GLOW_TIME + FLIGHT_TIME + climb_time(tier_of(item)) + lag_of(doubles)) * with_pace

## So viel später als sein Grundstück steigt das nth-te Doppel.
static func lag_of(nth: int) -> float:
	return minf(DOUBLE_LAG * float(nth), DOUBLE_LAG_MAX)

## In diesem Anteil des Flugs teilt sich das nth-te Doppel ab.
static func split_at(nth: int) -> float:
	return minf(SPLIT_AT + SPLIT_STEP * float(nth - 1), SPLIT_LAST)

## Sekunden im laufenden Zustand, im Tempo des Stücks gezählt.
func _age(p: Dictionary) -> float:
	return (_clock - float(p["t0"])) / float(p["pace"])

## Von der Landung bis zur Verwandlung.
static func climb_time(tier: int) -> float:
	var out := LAND_HOLD + TURN_TIME
	for i in tier + 1:
		out += BEAT_TIMES[i]
	return out

static func tier_of(item: Dictionary) -> int:
	return clampi(int(item.get("tier", Pack.RARITY_COMMON)), Pack.RARITY_COMMON, Pack.RARITY_LEGENDARY)

## Wo die Treppe t Sekunden nach der Landung steht: {tier (−1 = noch nicht), u (0..1 im Schlag), turn (0..1)}.
static func climb_at(tier: int, t: float) -> Dictionary:
	t -= LAND_HOLD
	if t < 0.0:
		return {"tier": -1, "u": 0.0, "turn": 0.0}
	for i in tier + 1:
		if t < BEAT_TIMES[i]:
			return {"tier": i, "u": t / BEAT_TIMES[i], "turn": 0.0}
		t -= BEAT_TIMES[i]
	return {"tier": tier, "u": 1.0, "turn": clampf(t / TURN_TIME, 0.0, 1.0)}

## Ein neues Stück beginnt als Rohling im Einlauf, ein Doppel in seinem Grundstück.
func _begin(p: Dictionary, parent: String) -> void:
	var item: Dictionary = p["item"]
	var kind := String(item.get("kind", ""))
	var node := LootBlank.make(kind)
	node.visible = false
	add_child(node, true)
	var halo := _make_halo(LootBlank.size_of(kind))
	p["blank"] = {"node": node, "halo": halo, "size": LootBlank.size_of(kind), "from": _inlet, "parent": "", "nth": 0, "tier": -1}
	p["pace"] = pace
	for part: Dictionary in p["parts"]:
		(part["node"] as Node3D).visible = false
		part["landed"] = false
	var base: Dictionary = _pieces.get(parent, {})
	if base.is_empty() or _going(parent):
		_enter(p, "glow", _clock)
		_light_inlet(_clock)
		return
	var before := 0
	for key: String in _pieces:
		var other: Dictionary = _pieces[key]
		if not is_same(other, p) and other.has("blank") and String(other["blank"]["parent"]) == parent:
			before += 1
	p["blank"]["parent"] = parent
	p["blank"]["nth"] = before + 1
	if String(base["mode"]) == "glow" or (String(base["mode"]) == "fall" and _age(base) < FLIGHT_TIME * SPLIT_AT):
		p["pace"] = base["pace"]
		_enter(p, String(base["mode"]), float(base["t0"]))
		return
	# Das Grundstück liegt schon: das Doppel springt aus ihm heraus.
	p["blank"]["from"] = (base["blank"]["node"] if base.has("blank") else base["parts"][0]["node"] as Node3D).position
	p["blank"]["parted"] = true
	_enter(p, "fall", _clock)

func _enter(p: Dictionary, mode: String, t0: float) -> void:
	p["mode"] = mode
	p["t0"] = t0

## Wo ein Rohling liegen wird: flach auf dem Höchsten an seiner Stelle.
func _blank_goal(p: Dictionary) -> Transform3D:
	var blank: Dictionary = p["blank"]
	if not _live() and (p["parts"] as Array).size() == 1:
		return _goal(key_of(p["item"]), 0)
	if not blank.has("goal"):
		var first: Dictionary = p["parts"][0]
		var size: Vector3 = blank["size"]
		var spot := best_spot(int(first["seed"]), size, _half, _heights(p), grid_dims(_half))
		var at: Vector2 = spot["at"]
		blank["goal"] = Transform3D(Basis(Vector3.UP, float(spot["yaw"])), Vector3(at.x,
			minf(PotFloorBody.FLOOR_Y + LiftShaftView.FLOOR_CLEAR + float(spot["level"]), _ceiling_for(size)), at.y))
	return blank["goal"]

## Wer noch im Einlauf wartet, sucht schon seinen Platz, je Bild nur wenige: alle auf einmal ruckelten.
func _plan_goals() -> void:
	var left := GOALS_PER_TICK
	for key: String in _pieces:
		var p: Dictionary = _pieces[key]
		if String(p["mode"]) == "glow" and not p["blank"].has("goal"):
			_blank_goal(p)
			left -= 1
			if left <= 0:
				return

## Der Augenblick der Teilung, einmal je Doppel.
func _tick_splits() -> void:
	for key: String in _pieces.keys():
		var p: Dictionary = _pieces[key]
		if String(p["mode"]) != "fall" or String(p["blank"]["parent"]) == "" or p["blank"].has("told"):
			continue
		if p["blank"].has("parted") or _age(p) >= FLIGHT_TIME * split_at(int(p["blank"]["nth"])):
			p["blank"]["told"] = true
			_write_blank(p, _age(p))
			split.emit(p["item"], _out_of(p["blank"]["node"]))

func _tick_climb(p: Dictionary, t: float) -> void:
	var blank: Dictionary = p["blank"]
	var tier := tier_of(p["item"])
	var now := climb_at(tier, t)
	while int(blank["tier"]) < int(now["tier"]):
		blank["tier"] = int(blank["tier"]) + 1
		climbed.emit(p["item"], int(blank["tier"]), _out_of(blank["node"]))
	if float(now["turn"]) >= 1.0:
		_turn(p)

## Die Verwandlung: im Blitz weicht der Rohling dem Stück. Eines liegt schon richtig, mehrere streuen auf ihre Plätze.
func _turn(p: Dictionary) -> void:
	var blank: Dictionary = p["blank"]
	var at := _out_of(blank["node"])
	_halos.append({"node": blank["halo"], "tier": tier_of(p["item"]), "t0": _clock, "pace": p["pace"]})
	blank.erase("halo")
	_drop_blank(p)
	var parts: Array = p["parts"]
	for part: Dictionary in parts:
		var node: Node3D = part["node"]
		part["from"] = node.position
		part["from_basis"] = node.basis
	if parts.size() == 1:
		parts[0]["landed"] = true
		p["mode"] = "rest"
		if _live():
			_spawn(parts[0], Vector3.ZERO)
			_stir()
	else:
		_enter(p, "scatter", _clock)
	revealed.emit(p["item"], at)

func _tick_scatter(p: Dictionary, t: float) -> void:
	if t < SCATTER_TIME:
		return
	p["mode"] = "rest"
	for part: Dictionary in p["parts"]:
		part["landed"] = true
		if _live():
			(part["node"] as Node3D).transform = part["goal"]
			_spawn(part, Vector3(0.0, -2.0, 0.0))
			_stir()
		part.erase("goal")

## Nimmt den Rohling fort; das Stück steht, wo er war, sichtbar, wenn er es war. Idempotent.
func _drop_blank(p: Dictionary) -> void:
	if not p.has("blank"):
		return
	var blank: Dictionary = p["blank"]
	var node: Node3D = blank["node"]
	var parts: Array = p["parts"]
	var slots := slots_of(String(p["kind"]), parts.size())
	var stand := node.transform if node.visible else Transform3D(Basis(), _inlet)
	stand = stand.orthonormalized()
	for i in parts.size():
		var body: Node3D = parts[i]["node"]
		# Hohe Türme enden unter dem Glas.
		var at := stand * (slots[i] * 0.5)
		body.transform = Transform3D(stand.basis, Vector3(at.x, minf(at.y, maxf(stand.origin.y, _ceiling_for(parts[i]["size"]))), at.z))
		body.visible = node.visible
		parts[i]["landed"] = true
	node.queue_free()
	if blank.has("halo"):
		(blank["halo"] as Node3D).queue_free()
	p.erase("blank")

func _out_of(node: Node3D) -> Vector3:
	return to_global(node.position) if is_inside_tree() else node.position

func _write_blank(p: Dictionary, t: float) -> void:
	var blank: Dictionary = p["blank"]
	var node: Node3D = blank["node"]
	var halo: MeshInstance3D = blank["halo"]
	match String(p["mode"]):
		"glow":
			node.visible = false
		"fall":
			var u := clampf(t / FLIGHT_TIME, 0.0, 1.0)
			var at := split_at(int(blank["nth"]))
			var joined := String(blank["parent"]) != "" and not blank.has("parted")
			var parted := (u - at) / (1.0 - at) if joined else u
			node.visible = u > 0.0 and parted > 0.0
			if not node.visible:
				return
			var goal := _blank_goal(p)
			var from: Vector3 = blank["from"]
			var base: Dictionary = _pieces.get(String(blank["parent"]), {})
			if joined and not base.is_empty() and base.has("blank"):
				# Bis zur Teilung ist es EIN Rohling: der Weg beginnt auf dem des Grundstücks.
				from = _flight(_inlet, _blank_goal(base).origin, at)
				node.position = _flight(from, goal.origin, parted)
			else:
				node.position = _flight(from, goal.origin, u)
			node.basis = Basis(Vector3.UP, PI * 0.5).slerp(goal.basis, _ease(u))
			var grown := 1.0 if String(blank["parent"]) != "" else _ease(minf(u * 2.5, 1.0))
			node.scale = Vector3.ONE * maxf(grown, 0.001)
			# Beide Hälften blitzen im Augenblick der Teilung.
			LootBlank.tint(node, GLOW_COLOR, 0.9 * (_split_light(parted) if String(blank["parent"]) != "" else _base_light(p, u)))
		"climb":
			var goal := _blank_goal(p)
			var now := climb_at(tier_of(p["item"]), t)
			var tier := int(now["tier"])
			node.visible = true
			node.transform = goal
			if tier < 0:
				LootBlank.tint(node, GLOW_COLOR, 0.0)
				return
			var u := float(now["u"])
			var turn := float(now["turn"])
			var hop := clampf(u / HOP_SHARE, 0.0, 1.0)
			node.position.y = minf(goal.origin.y + BEAT_HOPS[tier] * 4.0 * hop * (1.0 - hop), CEILING - (blank["size"] as Vector3).y)
			node.position.y = maxf(node.position.y, goal.origin.y)
			var swell := sin(PI * hop) * (0.02 + 0.015 * float(tier)) + 0.06 * turn
			node.scale = Vector3.ONE * (1.0 + swell)
			var was := Pack.rarity_color(tier - 1) if tier > 0 else GLOW_COLOR
			var tint := was.lerp(Pack.rarity_color(tier), _ease(u * 5.0))
			var glow := BEAT_GLOWS[tier] * (_ease(u * 6.0) if tier == 0 else 1.0)
			glow += BEAT_FLASH * (0.6 + 0.25 * float(tier)) * _ease(u * 8.0) * pow(1.0 - u, 2.0)
			LootBlank.tint(node, tint, glow + turn * turn * 0.9)
			_write_halo(halo, goal.origin, tint, (0.35 + 0.18 * float(tier)) * _ease(u * 4.0) + 0.5 * turn, minf(u * 1.3, 1.0))

static func _split_light(since: float) -> float:
	return 1.0 - since / SPLIT_POP if since > 0.0 and since < SPLIT_POP else 0.0

## Das Grundstück blitzt bei jedem Doppel, das es verläßt.
func _base_light(p: Dictionary, u: float) -> float:
	var out := 0.0
	var own := key_of(p["item"])
	for key: String in _pieces:
		var other: Dictionary = _pieces[key]
		if other.has("blank") and String(other["blank"]["parent"]) == own and not other["blank"].has("parted"):
			var at := split_at(int(other["blank"]["nth"]))
			out = maxf(out, _split_light((u - at) / (1.0 - at)))
	return out

static func _flight(from: Vector3, to: Vector3, u: float) -> Vector3:
	return from.lerp(to, u) + Vector3.UP * FLIGHT_HUMP * 4.0 * u * (1.0 - u)

static var _halo_mesh: PlaneMesh

func _make_halo(size: Vector3) -> MeshInstance3D:
	if _halo_mesh == null:
		_halo_mesh = PlaneMesh.new()
		_halo_mesh.size = Vector2.ONE
	var halo := MeshInstance3D.new()
	halo.name = "Lichthof"
	halo.mesh = _halo_mesh
	var skin := ShaderMaterial.new()
	skin.shader = preload("res://assets/shaders/loot_halo.gdshader")
	halo.material_override = skin
	halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	halo.scale = Vector3.ONE * (maxf(size.x, size.z) + 1.0) * HALO_SPAN
	halo.visible = false
	add_child(halo)
	return halo

func _write_halo(halo: MeshInstance3D, at: Vector3, tint: Color, glow: float, wave: float) -> void:
	halo.visible = true
	halo.position = at + Vector3.UP * 0.01
	var skin := halo.material_override as ShaderMaterial
	skin.set_shader_parameter("tint", tint)
	skin.set_shader_parameter("glow", glow)
	skin.set_shader_parameter("wave", wave)

## Der Schein einer Verwandlung klingt nach.
func _tick_halos() -> void:
	for halo: Dictionary in _halos.duplicate():
		var u := _age(halo) / AFTER_TIME
		var node: MeshInstance3D = halo["node"]
		if u >= 1.0:
			node.queue_free()
			_halos.erase(halo)
			continue
		var tier := int(halo["tier"])
		_write_halo(node, node.position - Vector3.UP * 0.01, Pack.rarity_color(tier), (0.85 + 0.18 * float(tier)) * (1.0 - u) * (1.0 - u), u)

func _drop_halos() -> void:
	for halo in _halos:
		(halo["node"] as Node3D).queue_free()
	_halos.clear()

func _start(p: Dictionary, mode: String, t0: float, with_pace := 1.0) -> void:
	_drop_blank(p)
	p["mode"] = mode
	p["t0"] = t0
	p["pace"] = with_pace
	for part: Dictionary in p["parts"]:
		var node: Node3D = part["node"]
		_free_body(part)
		part["from"] = node.position
		part["from_basis"] = node.basis.orthonormalized()
		part.erase("goal")

func _going(key: String) -> bool:
	return String(_pieces[key]["mode"]) in ["drain", "take"]

func _drop_piece(key: String) -> void:
	_drop_blank(_pieces[key])
	for part: Dictionary in _pieces[key]["parts"]:
		_free_body(part)
		(part["node"] as Node3D).queue_free()
	_pieces.erase(key)

func _add(key: String, item: Dictionary, place: String) -> Dictionary:
	_ensure_glow()
	var parts: Array = []
	for sub in parts_of(item):
		parts.append(_add_part(key, sub, parts.size()))
	var p := {"kind": kind_of(item), "item": item, "foot": foot_of(item), "place": place, "mode": "rest",
		"t0": _clock, "pace": 1.0, "parts": parts}
	_pieces[key] = p
	return p

func _add_part(key: String, sub: Dictionary, nth: int) -> Dictionary:
	var node := make_piece(sub)
	add_child(node)
	return {"node": node, "size": item_bounds(node).size, "value": int(sub.get("chip", 0)),
		"seed": absi(hash("%s#%d" % [key, nth])) % 1000003, "landed": true,
		"from": Vector3.ZERO, "from_basis": Basis(), "upright": not sub.has("cell")}

## Ein bisher Verborgenes kommt ab t0 als fertiges Stück aus dem Einlauf.
func _refill(p: Dictionary, t0: float) -> void:
	for part: Dictionary in p["parts"]:
		var node: Node3D = part["node"]
		node.position = _inlet
		node.visible = false
		part["from"] = _inlet
		part["landed"] = false
	_enter(p, "scatter", t0)

## Körper verborgener Stücke beginnen flach am Boden und wachsen beim Aufsteigen heran.
func _from_floor(parts: Array) -> void:
	for part: Dictionary in parts:
		var node: Node3D = part["node"]
		var spot := floor_spot(int(part["seed"]), part["size"], _half)
		node.transform = Transform3D(Basis(Vector3.UP, spot.z), Vector3(spot.x, PotFloorBody.FLOOR_Y + LiftShaftView.FLOOR_CLEAR, spot.y))
		node.visible = false
		part["grow"] = true

## Ein Sammelstück fürs Glas übernimmt die liegenden Körper seiner Quellen; was verborgenen Quellen fehlt, kommt dazu,
## was über SUM_MAX liegt, vergeht.
func _gather_parts(key: String, item: Dictionary) -> void:
	if _pieces.has(key) or not item.has("from"):
		return
	var parts: Array = []
	var missing := false
	for source: Dictionary in item["from"]:
		var from := key_of(source)
		missing = missing or _hidden.has(from)
		if _pieces.has(from) and not _going(from):
			_drop_blank(_pieces[from])
			parts.append_array(_pieces[from]["parts"])
			_pieces.erase(from)
	if parts.is_empty() and not missing:
		return
	if missing and parts.size() < SUM_MAX:
		var lying := parts.map(func(part: Dictionary) -> int: return int(part["value"]))
		var extra: Array = []
		for sub in _all_parts(item):
			var at := lying.find(int(sub.get("chip", 0)))
			if at >= 0:
				lying.remove_at(at)
			elif parts.size() + extra.size() < SUM_MAX:
				extra.append(_add_part(key, sub, extra.size()))
		_from_floor(extra)
		parts.append_array(extra)
	parts.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["value"]) > int(b["value"]))
	var p := {"kind": kind_of(item), "item": item, "foot": foot_of(item), "place": "heap", "mode": "rest",
		"t0": _clock, "pace": 1.0, "parts": parts}
	if parts.size() > SUM_MAX:
		var spare := p.duplicate()
		spare["parts"] = parts.slice(SUM_MAX)
		p["parts"] = parts.slice(0, SUM_MAX)
		_pieces[key + "#"] = spare
		_start(spare, "take", _clock)
	_pieces[key] = p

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
		if p.has("blank"):
			_write_blank(p, _age(p))
			continue
		var parts: Array = p["parts"]
		for i in parts.size():
			_write_part(key, p, i, parts[i], _age(p), share)
	_write_glow()

func _write_part(key: String, p: Dictionary, i: int, part: Dictionary, t: float, share: float) -> void:
	var node: Node3D = part["node"]
	var from: Vector3 = part["from"]
	match String(p["mode"]):
		"scatter":
			if t < 0.0:
				node.visible = false
				return
			if not part.has("goal"):
				part["goal"] = _release(part) if _live() else _goal(key, i)
			var goal: Transform3D = part["goal"]
			var u := clampf(t / SCATTER_TIME, 0.0, 1.0)
			node.visible = true
			node.position = from.lerp(goal.origin, _ease(u)) + Vector3.UP * FLIGHT_HUMP * 4.0 * u * (1.0 - u)
			node.basis = (part["from_basis"] as Basis).slerp(goal.basis.orthonormalized(), _ease(u))
			node.scale = Vector3.ONE
		"drain":
			var u := clampf(t / DRAIN_TIME, 0.0, 1.0)
			var at := from.lerp(Vector3(0.0, from.y, 0.0), _ease(minf(u / 0.75, 1.0)))
			at.y = lerpf(from.y, PotFloorBody.FLOOR_Y, u * u) + DRAIN_HOP * 4.0 * u * (1.0 - u)
			node.position = at
			node.scale = Vector3.ONE * maxf(1.0 - 0.9 * _ease(maxf(u - 0.5, 0.0) / 0.5), 0.001)
		"rise":
			var goal := _goal(key, i)
			if t < 0.0:
				node.position = from
				node.visible = not part.has("grow")
				return
			var u := _ease(clampf(t / RISE_TIME, 0.0, 1.0))
			node.visible = true
			node.position = from.lerp(goal.origin, u) + Vector3.UP * RISE_HUMP * 4.0 * u * (1.0 - u)
			node.basis = (part["from_basis"] as Basis).slerp(goal.basis, u)
			node.scale = Vector3.ONE * (maxf(_ease(u * 3.0), 0.001) if part.has("grow") else 1.0)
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
	var spot := best_spot(seed, size, _half, _heights(), grid_dims(_half))
	var at: Vector2 = spot["at"]
	# Ein großes Stück fällt flacher, sonst stößt es ans Glas.
	var lean := minf(1.0, 3.0 / maxf(size.x, size.z)) * 0.6
	var tip := Basis.from_euler(Vector3(_rand(seed, 6) * lean, float(spot["yaw"]), _rand(seed, 7) * lean))
	return Transform3D(tip, Vector3(at.x, clampf(PotFloorBody.FLOOR_Y + float(spot["level"]) + 1.4, PotFloorBody.FLOOR_Y + 1.0, _ceiling_for(size)), at.y))

## Wie hoch die Beute je Rasterpunkt schon steht: liegende Körper und die Plätze der übrigen Rohlinge.
func _heights(own := {}) -> PackedFloat32Array:
	var dims := grid_dims(_half)
	var heights := PackedFloat32Array()
	heights.resize(dims.x * dims.y)
	var stands: Array = []
	for key: String in _pieces:
		var p: Dictionary = _pieces[key]
		if String(p["place"]) != "heap" or is_same(p, own):
			continue
		if p.has("blank"):
			if p["blank"].has("goal"):
				stands.append([p["blank"]["goal"], p["blank"]["size"]])
			continue
		for part: Dictionary in p["parts"]:
			if part.has("goal") and not part.has("body"):
				stands.append([part["goal"], part["size"]])
			elif part.has("body"):
				stands.append([(part["node"] as Node3D).transform, part["size"]])
	for stand: Array in stands:
		var at: Transform3D = stand[0]
		var size: Vector3 = stand[1]
		for c in _cells_under(Vector2(at.origin.x, at.origin.z), at.basis.get_euler().y, size, dims):
			heights[c] = maxf(heights[c], at.origin.y - PotFloorBody.FLOOR_Y + size.y)
	return heights

## Höher darf die Unterseite eines Körpers beim Loslassen nicht stehen.
static func _ceiling_for(size: Vector3) -> float:
	return minf(CEILING - 0.9, CEILING - size.y - 0.15)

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
	var outer := _half * PotFloorBody.FLOOR_SHARE
	var over := _clock - _stirred > SETTLE_MAX
	for part in bodies:
		var body: RigidBody3D = part["body"]
		var at := body.position
		var flat := Vector2(at.x, at.z)
		if at.y < PotFloorBody.FLOOR_Y - 0.5 or at.y > 0.5 or PotFloorBody.rho_of(flat, outer) > 1.15:
			body.linear_velocity = Vector3.ZERO
			body.angular_velocity = Vector3.ZERO
			body.transform = Transform3D(Basis(), Vector3(0.0, CEILING - 1.2, outer.y * (0.5 if at.z >= 0.0 else -0.5)))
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

## Die Grube der Physik: außen ein Kranz massiver Quader, Boden und Decke.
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
	var bh := _half * PotFloorBody.FLOOR_SHARE
	var high := -PotFloorBody.FLOOR_Y + WALL_THICK
	var rim := PotFloorBody.rim_points(bh)
	for i in range(0, rim.size(), WALL_EVERY):
		var a := rim[i]
		var b := rim[(i + WALL_EVERY) % rim.size()]
		var along := b - a
		var out := Vector2(along.y, -along.x).normalized()
		if out.dot(a) < 0.0:
			out = -out
		var mid := (a + b) * 0.5 + out * WALL_THICK * 0.5
		_solid(Vector3(along.length() + 0.6, high, WALL_THICK), Transform3D(Basis(Vector3.UP, -atan2(along.y, along.x)),
			Vector3(mid.x, PotFloorBody.FLOOR_Y + high * 0.5 - WALL_THICK * 0.5, mid.y)))
	var plate := Vector3(bh.x * 2.0 + WALL_THICK, WALL_THICK, bh.y * 2.0 + WALL_THICK)
	_solid(plate, Transform3D(Basis(), Vector3(0.0, PotFloorBody.FLOOR_Y - WALL_THICK * 0.5, 0.0)))
	_solid(plate, Transform3D(Basis(), Vector3(0.0, CEILING + WALL_THICK * 0.5, 0.0)))
	add_child(_basin)

func _solid(size: Vector3, at: Transform3D) -> void:
	var box := BoxShape3D.new()
	box.size = size
	var node := CollisionShape3D.new()
	node.shape = box
	node.transform = at
	_basin.add_child(node)

## Das Licht im Einlauf, bevor ein Stück herausfliegt. Brennt es noch, hält es seine Helligkeit und schwillt von dort neu.
func _light_inlet(t0: float) -> void:
	var u := _glow_share()
	_glow_pace = pace
	_glow_t0 = t0 - (minf(u, 1.0 - u) * _glow_span() if u > 0.0 and u < 1.0 else 0.0)

func _glow_span() -> float:
	return (GLOW_TIME + FLIGHT_TIME * 0.6) * _glow_pace

func _glow_share() -> float:
	return (_clock - _glow_t0) / _glow_span()

func _write_glow() -> void:
	if _glow == null:
		return
	var u := _glow_share()
	_glow.visible = u >= 0.0 and u < 1.0
	if _glow.visible:
		_glow.position = _inlet + Vector3(-GLOW_RADIUS * 0.6, 0.0, 0.0)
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
