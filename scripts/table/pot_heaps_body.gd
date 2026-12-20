class_name PotHeapsBody
extends Node3D
## Die drei HAUFEN nach dem Boss-Sieg auf dem Glas der Grube (docs/plan_topf_haufen.md): je Feld
## (Kasse, Ware, Hauptgewinn) der Inhalt als echte Körper: Chips, Energie-Zellen, Riegel für
## Stempel und Seelen, Module. Sie wachsen aus dem Licht, die nicht gewählten fallen durch das Glas
## in den Abfluß, die gewählten gehen (Module übernimmt scene_root). seat ist der EINE Schreiber.
## Lokal = Welt (der Körper steht im Ursprung).

const KIND_CHIPS := "chips"
const KIND_CELLS := "cells"
const KIND_STICK := "stick"
const KIND_PART := "part"
const KIND_DISK := "disk"
## Luft zwischen Stücken; eine Lage, die nicht mehr paßt, legt sich versetzt darüber.
const GAP := 0.35
const LAYER_LIFT := 0.32
const LAYER_SHIFT := Vector2(0.45, 0.55)
const CELL_CAP := 12
const CELL_RADIUS := 0.16
const CELL_LENGTH := 1.3
const CELL_PITCH := 0.5
const ENERGY := Color(0.66, 0.44, 1.0)
const GROW_TIME := 0.45
## Staffel je Stück; ein großer Haufen wächst trotzdem in GROW_SPREAD.
const GROW_STAGGER := 0.04
const GROW_SPREAD := 0.5
const HOVER_LIFT := 0.35
const FOLLOW := 12.0
const FALL_TIME := 1.15
const FALL_STAGGER := 0.35
const TAKE_TIME := 0.3

## field -> Array[{node, kind, item, rest: Vector3, mode, t0, from}]
var _pieces := {}
var _signature: Array = []
var _hover := -1
var _clock := 0.0
var _drain := Vector3.ZERO

## state: {bundles: Array wie pot_offers, fields: Array[Vector3] Mitten auf dem Glas, half: Vector2
## (x, z) eines Felds, hover: Feld}. Gleiche Bündel bauen nichts neu.
func seat(state: Dictionary, hard := false) -> void:
	_hover = int(state.get("hover", -1))
	var bundles: Array = state.get("bundles", [])
	var fields: Array = state.get("fields", [])
	var sig := [bundles.size(), fields]
	for bundle: Dictionary in bundles:
		sig.append(PotBundle.signature(bundle))
	if sig != _signature:
		_signature = sig
		_rebuild(bundles, fields, state.get("half", Vector2(4.0, 3.0)))
	if hard:
		settle_hard()

## Pure Lage der Stücke eines Bündels in einem Feld: [{kind, item, size: Vector2 (x, z), at: Vector3}]
## relativ zur Feldmitte; ohne Körper berechnet aus size_of.
static func layout(bundle: Dictionary, half: Vector2, sizes: Array = []) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var entries := entries_of(bundle)
	var x := half.x
	var z := -half.y
	var row_h := 0.0
	var layer := 0
	for i in entries.size():
		var entry: Dictionary = entries[i]
		var foot: Vector2 = sizes[i] if i < sizes.size() else size_of(entry)
		if z + foot.y > half.y + 0.001 and z > -half.y + 0.001:
			z = -half.y
			x -= row_h + GAP
			row_h = 0.0
		if x - foot.x < -half.x - 0.001 and x < half.x - 0.001:
			layer += 1
			x = half.x
			z = -half.y
			row_h = 0.0
		var shift := LAYER_SHIFT * float(layer % 2)
		entry["size"] = foot
		entry["at"] = Vector3(x - foot.x * 0.5 - shift.x, float(layer) * LAYER_LIFT, z + foot.y * 0.5 + shift.y)
		out.append(entry)
		z += foot.y + GAP
		row_h = maxf(row_h, foot.x)
	# Der Haufen steht mittig im Feld.
	if not out.is_empty():
		var lo := Vector2(INF, INF)
		var hi := Vector2(-INF, -INF)
		for entry in out:
			var at: Vector3 = entry["at"]
			var s: Vector2 = entry["size"]
			lo = Vector2(minf(lo.x, at.x - s.x * 0.5), minf(lo.y, at.z - s.y * 0.5))
			hi = Vector2(maxf(hi.x, at.x + s.x * 0.5), maxf(hi.y, at.z + s.y * 0.5))
		var mid := (lo + hi) * 0.5
		for entry in out:
			entry["at"] = (entry["at"] as Vector3) - Vector3(mid.x, 0.0, mid.y)
	return out

## Stücke in Legefolge: Riegel, Module, Geld, Energie.
static func entries_of(bundle: Dictionary) -> Array[Dictionary]:
	var sticks: Array[Dictionary] = []
	var parts: Array[Dictionary] = []
	var rest: Array[Dictionary] = []
	for item: Dictionary in bundle.get("items", []):
		match String(item["kind"]):
			PotBundle.ITEM_STAMP, PotBundle.ITEM_SOUL:
				sticks.append({"kind": KIND_STICK, "item": item})
			PotBundle.ITEM_PART:
				parts.append({"kind": KIND_PART, "item": item})
			PotBundle.ITEM_CHARM:
				sticks.append({"kind": KIND_DISK, "item": item})
			PotBundle.ITEM_MONEY:
				rest.push_front({"kind": KIND_CHIPS, "item": item})
			PotBundle.ITEM_ENERGY:
				rest.append({"kind": KIND_CELLS, "item": item})
	return sticks + parts + rest

## Grundriß (x, z) eines Stücks ohne Körper.
static func size_of(entry: Dictionary) -> Vector2:
	match String(entry["kind"]):
		KIND_STICK:
			return Vector2(StampStick.LENGTH, StampStick.WIDTH)
		KIND_PART:
			return Vector2(ComboPartBody.HULL.y, ComboPartBody.HULL.x)
		KIND_DISK:
			return Vector2(CharmDiskView.SIZE.x, CharmDiskView.SIZE.z)
		KIND_CELLS:
			var n := mini(int(entry["item"]["amount"]), CELL_CAP)
			return Vector2(CELL_LENGTH, float(n) * CELL_PITCH)
	return Vector2(ChipStackView.CHIP_RADIUS * 2.0, ChipStackView.CHIP_RADIUS * 2.0)

func _rebuild(bundles: Array, fields: Array, half: Vector2) -> void:
	_clear()
	for bundle: Dictionary in bundles:
		var field := PotBundleView.field_of(bundle)
		if field < 0 or field >= fields.size():
			continue
		var holders: Array[Node3D] = []
		var sizes: Array = []
		for entry in entries_of(bundle):
			var holder := _make_piece(entry)
			holders.append(holder)
			var box := BetRewardBody.item_bounds(holder)
			sizes.append(Vector2(box.size.x, box.size.z))
		var lay := layout(bundle, half, sizes)
		var list: Array[Dictionary] = []
		var center: Vector3 = fields[field]
		for i in lay.size():
			var holder := holders[i]
			add_child(holder)
			var rest := center + (lay[i]["at"] as Vector3)
			holder.position = rest
			list.append({"node": holder, "kind": lay[i]["kind"], "item": lay[i]["item"], "rest": rest,
				"mode": "rest", "t0": 0.0, "from": rest})
		_pieces[field] = list

## Ein Stück, die Unterseite mittig im Ursprung.
func _make_piece(entry: Dictionary) -> Node3D:
	var holder := Node3D.new()
	var item: Dictionary = entry["item"]
	var inner: Node3D
	match String(entry["kind"]):
		KIND_STICK:
			holder.name = "Riegel"
			var stick := StampStick.new()
			stick.name = "Stempel"
			holder.add_child(stick)
			stick.setup(item["pack"] as Pack)
			inner = stick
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
		KIND_CELLS:
			holder.name = "Energie"
			inner = Node3D.new()
			holder.add_child(inner)
			var n := mini(int(item["amount"]), CELL_CAP)
			for i in n:
				var core := StationParts.cyl(inner, "Zellkern", CELL_RADIUS, CELL_LENGTH,
					Vector3(0.0, CELL_RADIUS, float(i) * CELL_PITCH), StationParts.lit(ENERGY.lightened(0.3)), 12)
				core.rotation = Vector3(0.0, 0.0, PI * 0.5)
		_:
			holder.name = "Chips"
			var pile := ChipStackView.new()
			holder.add_child(pile)
			pile.show_amount(int(item["amount"]))
			inner = pile
	var box := BetRewardBody.item_bounds(holder)
	inner.position -= Vector3(box.get_center().x, box.position.y, box.get_center().z)
	return holder

## Die Haufen wachsen aus dem Licht (Mitte ihres Felds).
func grow() -> float:
	var t0 := _clock
	var longest := 0.0
	for field: int in _pieces:
		var list: Array = _pieces[field]
		var step := minf(GROW_STAGGER, GROW_SPREAD / float(maxi(list.size(), 1)))
		for i in list.size():
			var p: Dictionary = list[i]
			p["mode"] = "grow"
			p["t0"] = t0 + step * float(i)
			longest = maxf(longest, step * float(i) + GROW_TIME)
	_write()
	return longest

## Die Felder fields fallen durch das Glas zum Abfluß drain (Welt). Rückgabe = Dauer.
func fall(fields: Array, drain: Vector3) -> float:
	_drain = drain
	var t0 := _clock
	for field: int in fields:
		for p: Dictionary in _pieces.get(field, []):
			p["mode"] = "fall"
			p["from"] = (p["node"] as Node3D).position
			p["t0"] = t0 + randf() * FALL_STAGGER
	return FALL_TIME + FALL_STAGGER

## Das gewählte Feld geht: Module löst scene_root vorher (take_parts), der Rest vergeht.
func take(field: int) -> void:
	for p: Dictionary in _pieces.get(field, []):
		p["mode"] = "take"
		p["from"] = (p["node"] as Node3D).position
		p["t0"] = _clock

## Löst die Modul-Körper des Felds heraus (Reihenfolge wie im Bündel); der Aufrufer hängt sie um.
func take_parts(field: int) -> Array[ComboPartBody]:
	var out: Array[ComboPartBody] = []
	var keep: Array[Dictionary] = []
	for p: Dictionary in _pieces.get(field, []):
		if String(p["kind"]) != KIND_PART:
			keep.append(p)
			continue
		var holder: Node3D = p["node"]
		var body := holder.get_node("PitPart") as ComboPartBody
		var at := body.global_position
		holder.remove_child(body)
		holder.queue_free()
		body.set_meta("heap_at", at)
		out.append(body)
	if _pieces.has(field):
		_pieces[field] = keep
	return out

## Weltmitte der Stücke eines Felds, die ins Lager fliegen (Riegel), in Bündelfolge.
func stick_points(field: int) -> Array[Vector3]:
	var out: Array[Vector3] = []
	for p: Dictionary in _pieces.get(field, []):
		if String(p["kind"]) == KIND_STICK:
			out.append((p["node"] as Node3D).global_position)
	return out

func pieces_of(field: int) -> Array[Node3D]:
	var out: Array[Node3D] = []
	for p: Dictionary in _pieces.get(field, []):
		out.append(p["node"] as Node3D)
	return out

func animating() -> bool:
	for field: int in _pieces:
		for p: Dictionary in _pieces[field]:
			if String(p["mode"]) != "rest":
				return true
	return false

func has_pieces() -> bool:
	for field: int in _pieces:
		if not (_pieces[field] as Array).is_empty():
			return true
	return false

## Der harte Weg: Wachsen endet, Gefallene und Genommene sind fort.
func settle_hard() -> void:
	for field: int in _pieces.keys():
		var keep: Array[Dictionary] = []
		for p: Dictionary in _pieces[field]:
			if String(p["mode"]) in ["fall", "take"]:
				(p["node"] as Node3D).queue_free()
				continue
			p["mode"] = "rest"
			keep.append(p)
		_pieces[field] = keep
	_write()

## Alles fort (Wahl vorbei, Laufwechsel).
func clear() -> void:
	_clear()
	_signature = []

func _clear() -> void:
	for field: int in _pieces:
		for p: Dictionary in _pieces[field]:
			var node: Node3D = p["node"]
			if is_instance_valid(node):
				node.queue_free()
	_pieces.clear()

func _process(delta: float) -> void:
	tick(delta)

## Ein Zeitschritt (auch für Tests).
func tick(delta: float) -> void:
	_clock += delta
	for field: int in _pieces.keys():
		var keep: Array[Dictionary] = []
		for p: Dictionary in _pieces[field]:
			var t := _clock - float(p["t0"])
			match String(p["mode"]):
				"grow":
					if t >= GROW_TIME:
						p["mode"] = "rest"
				"fall":
					if t >= FALL_TIME:
						(p["node"] as Node3D).queue_free()
						continue
				"take":
					if t >= TAKE_TIME:
						(p["node"] as Node3D).queue_free()
						continue
			keep.append(p)
		_pieces[field] = keep
	_write(delta)

func _write(delta := 0.0) -> void:
	var share := 1.0 - exp(-FOLLOW * delta) if delta > 0.0 else 1.0
	for field: int in _pieces:
		for p: Dictionary in _pieces[field]:
			var node: Node3D = p["node"]
			var rest: Vector3 = p["rest"]
			var t := _clock - float(p["t0"])
			match String(p["mode"]):
				"grow":
					var u := _ease(clampf(t / GROW_TIME, 0.0, 1.0))
					node.position = rest
					node.scale = Vector3.ONE * maxf(u, 0.001)
				"fall":
					var from: Vector3 = p["from"]
					var u := clampf(t / FALL_TIME, 0.0, 1.0)
					if t < 0.0:
						node.position = from
						continue
					var slide := _ease(minf(u / 0.75, 1.0))
					var at := from.lerp(Vector3(_drain.x, from.y, _drain.z), slide)
					at.y = lerpf(from.y, _drain.y, u * u)
					node.position = at
					node.rotation = Vector3(u * 1.4, u * 2.2, 0.0)
					node.scale = Vector3.ONE * maxf(1.0 - 0.85 * _ease(maxf(u - 0.6, 0.0) / 0.4), 0.001)
				"take":
					var u := _ease(clampf(t / TAKE_TIME, 0.0, 1.0))
					node.position = (p["from"] as Vector3) + Vector3.UP * u
					node.scale = Vector3.ONE * maxf(1.0 - u, 0.001)
				_:
					var goal := rest + (Vector3.UP * HOVER_LIFT if field == _hover else Vector3.ZERO)
					node.position = node.position.lerp(goal, share)
					node.scale = Vector3.ONE

static func _ease(u: float) -> float:
	return u * u * (3.0 - 2.0 * u)
