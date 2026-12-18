class_name PotFloorBody
extends Node3D
## Der TOPF unter dem GLASBODEN der Wurfgrube (Plan docs/plan_apparate_und_topf.md, Abschnitt 3):
## das Glas trägt das Bild der Anzeige (sunk_floor_skin), darunter ein Hohlraum mit geteilter
## Stahlplatte und der Ware. Lokal: Ursprung = Mitte der Glasfläche, +X Bild-oben, +Z Bild-rechts.
## Die Ware ist eine reine Funktion des Zustands (layout), nur ihr Weg dorthin ist Zeremonie.

## Die Ware hebt beim Auszahlen ab: jetzt starten die Lichter (item_world).
signal released

const KIND_MONEY := "money"
const KIND_ENERGY := "energy"
const KIND_COINS := "coins"
const KIND_STAMPS := "stamps"
const KIND_PARTS := "parts"

## Gruppen: je Stückelung ein Schwarm, dazu Elkos, Münzen, Riegel (Knoten), Module (Knoten).
const G_ENERGY := "e"
const G_COIN := "k"
const G_STAMP := "s"
const G_PART := "p"
## Reihenfolge der Spirale: Seltenes zuerst, es liegt in der Mitte.
const GROUPS: Array[String] = ["s", "p", "k", "e", "c10000", "c2500", "c500", "c100", "c25", "c5", "c1"]
## Je Rinne höchstens so viele Chips, erst darüber wird getauscht (wie das Chip-Tray, nur kleiner).
const CHIP_CAP := 12
const CAP := 250
const NODE_CAP := 12

## Haufen: Mitte zwischen Würfelreihe und Knöpfen, flach gestreckt in Bild-rechts.
const PILE_CENTER := Vector2(-0.6, 0.0)
const PILE_STRETCH := Vector2(0.5, 1.15)
const SPACING := 0.62
const GOLDEN := 2.39996323
const EDGE_MARGIN := 1.0
const CELL := 0.35
## Platte: die oberste Lage bleibt GAP unter dem Glas, nie flacher als MIN_DEPTH.
const GAP := 0.3
const MIN_DEPTH := 1.1
const CHAMBER := 12.0
const PLATE := 0.3
const RING_PITCH := 1.3
## Übervoll ab so vielen sichtbaren Stücken (dimmt stärker).
const OVERFULL := 160

const VEIL_IDLE := 0.0
const VEIL_DICE := 0.4
const VEIL_FULL := 0.5
const DIM_RATE := 4.0
const DECK_RATE := 5.0

const PENDING_HOLD := 3.0
const LEAVE_HOLD := 3.0
const POP_TIME := 0.25
const MOVE_TIME := 0.35
const FALL_TIME := 0.5
const PIECE_STAGGER := 0.022
const DROP_STAGGER := 0.45
const PANE_OPEN := 0.14
const PANE_SIZE := Vector2(2.6, 3.4)
const GRAVITY := 38.0
## Neue Ware erscheint so hoch über dem Glas und fällt durch die Scheibe.
const FALL_FROM := 1.6

const CASH_GLASS := 0.5
const CASH_LIFT := Vector2(0.25, 0.95)
const CASH_RELEASE := 1.25
const CASH_SINK := Vector2(1.45, 1.95)
const CASH_END := 2.15
## Die gehobene Platte steht knapp über dem Glas.
const LIFT_DECK := 0.15

const SPILL_FLAP := Vector2(0.15, 0.45)
const SPILL_CLOSE := Vector2(1.2, 1.5)
const SPILL_RESEAT := Vector2(1.35, 1.75)
const SPILL_END := 1.85
const FLAP_ANGLE := 1.3

const PLATE_COLOR := Color(0.15, 0.18, 0.26)
const WALL_COLOR := Color(0.1, 0.11, 0.14)
const SEAM_COLOR := Color(0.85, 0.64, 0.26)
const RING_COLOR := Color(0.95, 0.78, 0.2)
const ALARM := Color(1.0, 0.25, 0.3)
const ELKO_LIGHT := Color(0.62, 0.42, 0.98)

var half := Vector2(7.6, 14.28)
var _glass: MeshInstance3D
var _glass_skin: ShaderMaterial
var _state: Dictionary = {}
var _layout: Dictionary = {}
## key -> {group, kind, to (Deck-lokal), from (Körper-lokal), mode, t0, dur, since}
var _visuals: Dictionary = {}
var _clock := 0.0
var _deck_y := -MIN_DEPTH
var _deck_to := -MIN_DEPTH
var _multis: Dictionary = {}
var _nodes: Dictionary = {}
var _flaps: Array[Node3D] = []
var _flap_angle := [0.0, 0.0]
var _ring_material: StandardMaterial3D
var _seam_material: StandardMaterial3D
var _dim := 0.0
var _dim_to := 0.0
var _cover := 0.0
var _cover_to := 0.0
var _last_drop := -100.0
var _pane := {}
var _cash := {}
var _spill := {}
var _lift_points: Dictionary = {}
var _reseat_until := -1.0
var _busy := false
## Solange Fortes noch liegt, sinkt die Platte nicht höher als für den alten Haufen.
var _hold_deck := 0.0

# --- Aufbau --------------------------------------------------------------------------------

## half_size = halbe Fläche der Grube (x Bild-oben, z Bild-rechts); skin = sunk_floor_skin().
func setup(half_size: Vector2, skin: ShaderMaterial = null) -> void:
	half = half_size
	_glass_skin = skin
	for child in get_children():
		child.free()
	_multis.clear()
	_nodes.clear()
	_flaps.clear()
	_visuals.clear()
	_glass = MeshInstance3D.new()
	_glass.name = "PitFloor"
	var plane := PlaneMesh.new()
	plane.size = Vector2(half.x, half.y) * 2.0 + Vector2.ONE * 0.2
	_glass.mesh = plane
	_glass.material_override = skin
	_glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_glass)
	_build_chamber()
	_build_platform()
	for group in GROUPS:
		if group != G_STAMP and group != G_PART:
			_multis[group] = _make_multi(group)
	_deck_y = -MIN_DEPTH
	_deck_to = _deck_y
	_state = normalize({})
	_layout = layout(_state, half)
	_write_glass()
	_write_all()

func _ready() -> void:
	if _glass == null:
		setup(half)

func _build_chamber() -> void:
	var wall := StationParts.steel(WALL_COLOR, 0.5)
	var inner := half + Vector2.ONE * 0.02
	for side: float in [-1.0, 1.0]:
		StationParts.box(self, "Kammerwand", Vector3(0.1, CHAMBER, inner.y * 2.0),
			Vector3(side * (inner.x + 0.05), -CHAMBER * 0.5, 0.0), wall)
		StationParts.box(self, "Kammerwand", Vector3(inner.x * 2.0, CHAMBER, 0.1),
			Vector3(0.0, -CHAMBER * 0.5, side * (inner.y + 0.05)), wall)
	StationParts.box(self, "Kammerboden", Vector3(inner.x * 2.0, 0.1, inner.y * 2.0),
		Vector3(0.0, -CHAMBER, 0.0), StationParts.lit(Color(0.006, 0.006, 0.009)))
	_ring_material = StationParts.lit(RING_COLOR * 0.75)
	var rings: Array[Transform3D] = []
	var y := -0.55
	while y > -CHAMBER + 0.5:
		rings.append_array(StationParts.frame_boxes(Vector2.ZERO, (inner - Vector2.ONE * 0.03) * 2.0,
			(inner - Vector2.ONE * 0.09) * 2.0, y, 0.07))
		y -= RING_PITCH
	StationParts.swarm(self, "Ringe", rings, _ring_material)

func _build_platform() -> void:
	var plate := StationParts.steel(PLATE_COLOR, 0.45)
	_seam_material = StationParts.lit(SEAM_COLOR * 0.8)
	var dark := StationParts.lit(Color(0.03, 0.035, 0.05))
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		var pivot := Node3D.new()
		pivot.name = "Klappe%d" % i
		add_child(pivot)
		pivot.position = Vector3(0.0, _deck_y, side * half.y)
		var w := half.y - 0.04
		StationParts.box(pivot, "Platte", Vector3(half.x * 2.0, PLATE, w), Vector3(0.0, -PLATE * 0.5, -side * w * 0.5), plate)
		StationParts.box(pivot, "Naht", Vector3(half.x * 2.0 - 0.4, 0.02, 0.12),
			Vector3(0.0, 0.006, -side * (w - 0.08)), _seam_material)
		var grooves: Array[Transform3D] = []
		for gx: float in [-half.x * 0.5, 0.0, half.x * 0.5]:
			grooves.append(StationParts.cube(Vector3(0.06, 0.012, w - 2.0), Vector3(gx, 0.004, -side * w * 0.5)))
		StationParts.swarm(pivot, "Rillen", grooves, dark)
		_flaps.append(pivot)

func _make_multi(group: String) -> MultiMeshInstance3D:
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	var node := MultiMeshInstance3D.new()
	node.name = "Ware_" + group
	if group.begins_with("c"):
		ChipStackView._ensure_resources()
		multi.mesh = ChipStackView._chip_mesh
		node.material_override = ChipStackView._materials.get(int(group.substr(1)), ChipStackView._materials[1])
	elif group == G_COIN:
		multi.mesh = StationCoinBody.coin_mesh()
	else:
		multi.mesh = elko_mesh()
	multi.instance_count = 0
	node.multimesh = multi
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return node

static var _elko: ArrayMesh

## Ein liegender Elko (Maße von ElkoBody) in Energie-Violett, als EIN Netz; Achse längs +Z.
static func elko_mesh() -> ArrayMesh:
	if _elko != null:
		return _elko
	var lit := StationParts.lit(ELKO_LIGHT)
	var crimp := StationParts.steel(Color(0.16, 0.17, 0.22), 0.3)
	var legs := StationParts.steel(Color(0.5, 0.53, 0.6), 0.2)
	var along := Basis(Vector3.RIGHT, PI * 0.5)
	var r := ElkoBody.CRIMP_DIAMETER * 0.5
	var parts: Array = [
		[StationCoinBody._cyl(ElkoBody.CAN_DIAMETER * 0.5, ElkoBody.CAN_LENGTH, 12), Transform3D(along, Vector3(0, r, 0)), lit],
		[StationCoinBody._cyl(r, ElkoBody.CRIMP_HEIGHT, 12),
			Transform3D(along, Vector3(0, r, ElkoBody.CAN_LENGTH * 0.5 - ElkoBody.CRIMP_HEIGHT * 0.5 + ElkoBody.CRIMP_PROUD)), crimp]]
	for side: float in [-1.0, 1.0]:
		parts.append([StationCoinBody._cyl(ElkoBody.LEG_RADIUS, ElkoBody.LEG_REACH, 6),
			Transform3D(along, Vector3(side * ElkoBody.LEG_SPREAD * 0.5, r - 0.05, ElkoBody.CAN_LENGTH * 0.5 + ElkoBody.LEG_REACH * 0.5)), legs])
	_elko = StationCoinBody.merged(parts)
	return _elko

# --- Zustand und Lage (rein) ---------------------------------------------------------------------

static func normalize(state: Dictionary) -> Dictionary:
	var stamps: Array = state.get("stamps", state.get("packs", []))
	return {
		"money": maxi(int(state.get("money", 0)), 0),
		"energy": maxi(int(state.get("energy", 0)), 0),
		"coins": maxi(int(state.get("coins", 0)), 0),
		"stamps": stamps.duplicate(),
		"parts": (state.get("parts", []) as Array).duplicate(),
	}

## Die lose Stückelung: je Rinne bis CHIP_CAP, erst der Überschuß wird zum größeren Chip.
static func chip_counts(money: int) -> Dictionary:
	var out := {}
	var units := maxi(money, 0)
	for r in ChipTrayView.TOP:
		var k := ChipTrayView.ratio(r)
		var residue := units % k
		@warning_ignore("integer_division")
		var count := residue + k * ((mini(CHIP_CAP, units) - residue) / k)
		out[ChipTrayView.VALUES[r]] = count
		@warning_ignore("integer_division")
		units = (units - count) / k
	out[ChipTrayView.VALUES[ChipTrayView.TOP]] = units
	return out

## Wie viele Stücke je Gruppe es gibt (ohne Deckel).
static func group_counts(state: Dictionary) -> Dictionary:
	var counts := {}
	var chips := chip_counts(int(state["money"]))
	for value: int in chips:
		counts["c%d" % value] = int(chips[value])
	counts[G_ENERGY] = int(state["energy"])
	counts[G_COIN] = int(state["coins"])
	counts[G_STAMP] = (state["stamps"] as Array).size()
	counts[G_PART] = (state["parts"] as Array).size()
	return counts

## Sichtbare Stücke je Gruppe: Riegel und Module bis NODE_CAP, der Rest teilt CAP anteilig.
static func shown_counts(counts: Dictionary) -> Dictionary:
	var shown := {}
	var budget := CAP
	var rest := 0
	for group: String in counts:
		if group == G_STAMP or group == G_PART:
			shown[group] = mini(int(counts[group]), NODE_CAP)
			budget -= int(shown[group])
		else:
			rest += int(counts[group])
	for group: String in counts:
		if group == G_STAMP or group == G_PART:
			continue
		var n := int(counts[group])
		if rest <= budget:
			shown[group] = n
		else:
			shown[group] = maxi(mini(n, 1), int(floor(float(n) * float(budget) / float(rest))))
	return shown

static func kind_of(group: String) -> String:
	if group.begins_with("c"):
		return KIND_MONEY
	match group:
		G_ENERGY:
			return KIND_ENERGY
		G_COIN:
			return KIND_COINS
		G_STAMP:
			return KIND_STAMPS
	return KIND_PARTS

## Fußabdruck: [Radius, Dicke, Kreise längs der eigenen Achse].
static func _shape(group: String) -> Array:
	if group.begins_with("c"):
		return [ChipStackView.CHIP_RADIUS, ChipStackView.CHIP_HEIGHT, [0.0]]
	match group:
		G_ENERGY:
			return [0.3, ElkoBody.CRIMP_DIAMETER, [-0.2, 0.2]]
		G_COIN:
			return [StationCoinBody.RADIUS, StationCoinBody.THICK + 0.07, [0.0]]
		G_STAMP:
			return [StampStick.WIDTH * 0.5, StampStick.THICK, [-1.4, 0.0, 1.4]]
	return [0.75, ComboPartBody.HULL.y, [-0.65, 0.65]]

## Die ganze Lage: {pieces: key -> {group, kind, xf (Deck-lokal)}, top, shown, total, overfull}.
static func layout(state: Dictionary, half_size: Vector2) -> Dictionary:
	var counts := group_counts(state)
	var shown := shown_counts(counts)
	var cols := int(ceil(half_size.x * 2.0 / CELL))
	var rows := int(ceil(half_size.y * 2.0 / CELL))
	var heights := PackedFloat32Array()
	heights.resize(cols * rows)
	heights.fill(0.0)
	var order: Array = []
	for rank in GROUPS.size():
		var group: String = GROUPS[rank]
		for j in int(shown.get(group, 0)):
			var late := 1 if group in [G_STAMP, G_PART] else 0
			order.append([late, j * GROUPS.size() + rank, group, j])
	order.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0] or (a[0] == b[0] and a[1] < b[1]))
	var pieces := {}
	var top := 0.0
	var total := 0
	for entry: Array in order:
		var group: String = entry[2]
		var j: int = entry[3]
		var g: int = entry[1]
		var key := "%s:%d" % [group, j]
		# Ohne Streuung bildete jede Gruppe einen Spiralarm.
		var r := SPACING * sqrt(float(g) + 0.5) * (1.0 + _rand(g, 8) * 0.35)
		var a := float(g) * GOLDEN + _rand(g, 9) * 2.6
		var at := PILE_CENTER + Vector2(cos(a) * PILE_STRETCH.x, sin(a) * PILE_STRETCH.y) * r
		at.x = _fold(at.x, half_size.x - EDGE_MARGIN)
		at.y = _fold(at.y, half_size.y - EDGE_MARGIN)
		var yaw := _rand(g, 1) * TAU
		var shape := _shape(group)
		var radius: float = shape[0]
		var thick: float = shape[1]
		var axis := Vector2(cos(yaw), -sin(yaw)) if group == G_STAMP else Vector2(sin(yaw), cos(yaw))
		var base := 0.0
		for along: float in shape[2]:
			base = maxf(base, _peak(heights, cols, rows, half_size, at + axis * along, radius * 0.7))
		var tilt := (0.05 + (0.32 if base > 0.05 else 0.0)) * _rand(g, 2)
		var lean := Basis(Vector3(cos(yaw), 0.0, -sin(yaw)), tilt)
		var xf := Transform3D(lean * Basis(Vector3.UP, yaw), Vector3(at.x, base, at.y))
		match group:
			G_STAMP:
				xf = xf * Transform3D(Basis(), Vector3(-StampStick.LENGTH * 0.5, 0.0, 0.0))
			G_PART:
				# Auf der Seite, Deckel zur Kamera (Bild-unten).
				xf = xf * Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(ComboPartBody.HULL.z * 0.5, ComboPartBody.HULL.y * 0.5, 0.0))
			G_ENERGY:
				pass
			_:
				xf = xf * Transform3D(Basis(), Vector3(0.0, thick * 0.5, 0.0))
		for along: float in shape[2]:
			_stamp(heights, cols, rows, half_size, at + axis * along, radius, base + thick)
		top = maxf(top, base + thick)
		pieces[key] = {"group": group, "kind": kind_of(group), "xf": xf}
		total += 1
	var all := 0
	for group: String in counts:
		all += int(counts[group])
	return {"pieces": pieces, "top": top, "shown": total, "total": all, "overfull": total >= OVERFULL,
		"depth": maxf(MIN_DEPTH, top + GAP)}

## Spiegelt in [-limit, limit] zurück (Ping-Pong), so füllt ein übervoller Haufen die Fläche.
static func _fold(v: float, limit: float) -> float:
	if limit <= 0.0:
		return 0.0
	var span := limit * 4.0
	var t := fposmod(v + limit, span)
	return t - limit if t <= limit * 2.0 else limit * 3.0 - t

static func _cell_range(c: float, r: float, size: float, count: int) -> Vector2i:
	return Vector2i(clampi(int(floor((c - r + size) / CELL)), 0, count - 1),
		clampi(int(floor((c + r + size) / CELL)), 0, count - 1))

static func _peak(heights: PackedFloat32Array, cols: int, rows: int, half_size: Vector2, at: Vector2, r: float) -> float:
	var xs := _cell_range(at.x, r, half_size.x, cols)
	var zs := _cell_range(at.y, r, half_size.y, rows)
	var best := 0.0
	for i in range(xs.x, xs.y + 1):
		for k in range(zs.x, zs.y + 1):
			var p := Vector2((float(i) + 0.5) * CELL - half_size.x, (float(k) + 0.5) * CELL - half_size.y)
			if p.distance_squared_to(at) <= r * r:
				best = maxf(best, heights[i * rows + k])
	return best

static func _stamp(heights: PackedFloat32Array, cols: int, rows: int, half_size: Vector2, at: Vector2, r: float, h: float) -> void:
	var xs := _cell_range(at.x, r, half_size.x, cols)
	var zs := _cell_range(at.y, r, half_size.y, rows)
	for i in range(xs.x, xs.y + 1):
		for k in range(zs.x, zs.y + 1):
			var p := Vector2((float(i) + 0.5) * CELL - half_size.x, (float(k) + 0.5) * CELL - half_size.y)
			if p.distance_squared_to(at) <= r * r:
				heights[i * rows + k] = maxf(heights[i * rows + k], h)

## Fester Pseudo-Zufall (-0.5..0.5) aus Index und Kanal.
static func _rand(a: int, b: int) -> float:
	return fposmod(sin(float(a) * 12.9898 + float(b) * 78.233) * 43758.5453, 1.0) - 0.5

## Ein Topf mit etwa n sichtbaren Stücken (Proben, Tests).
static func sample_state(n: int) -> Dictionary:
	if n <= 0:
		return {}
	var stamps: Array = []
	var parts: Array = []
	for i in clampi(int(n / 30.0), 0, 8):
		stamps.append(Pack.all_engraving_packs()[i % 3])
	for i in clampi(int(n / 45.0), 0, 6):
		parts.append(ComboPart.all()[i % ComboPart.all().size()].id)
	var money := int(n * n * 0.8) + 7
	var coins := int(n / 22.0)
	var energy := maxi(int(n / 8.0), n - _chip_total(chip_counts(money)) - coins - stamps.size() - parts.size())
	return {"money": money, "energy": energy, "coins": coins, "stamps": stamps, "parts": parts}

# --- Schreiber ---------------------------------------------------------------------------------

## Der EINE Schreiber: setzt die neue Lage. Weich: Neues wartet auf drop (sonst taucht es auf),
## Fortes wartet auf cash_out/spill (sonst vergeht es), Gebliebenes gleitet.
func seat(state: Dictionary, hard := false) -> void:
	var next := normalize(state)
	if not hard and _same(next, _state):
		return
	_state = next
	_layout = layout(_state, half)
	if _held().is_empty():
		_hold_deck = 0.0
	_hold_deck = minf(_hold_deck, _deck_to)
	_deck_to = -float(_layout["depth"])
	var pieces: Dictionary = _layout["pieces"]
	if hard:
		settle_hard()
		return
	for key: String in _visuals.keys():
		var v: Dictionary = _visuals[key]
		if v["mode"] in ["fall", "lift", "gone"]:
			continue
		if not pieces.has(key):
			v["mode"] = "hold"
			v["since"] = _clock
	for key: String in pieces:
		var p: Dictionary = pieces[key]
		if _visuals.has(key) and _visuals[key]["mode"] not in ["fall", "lift", "gone", "hold"]:
			var v: Dictionary = _visuals[key]
			var moved := not (v["to"] as Transform3D).is_equal_approx(p["xf"])
			v["to"] = p["xf"]
			if moved and v["mode"] == "rest":
				_start_move(v, _clock)
			continue
		if _visuals.has(key):
			_visuals.erase(key)
		var fresh := {"group": p["group"], "kind": p["kind"], "to": p["xf"], "from": Transform3D(),
			"mode": "pending", "t0": _clock, "dur": 0.0, "since": _clock}
		if _clock < _reseat_until:
			fresh["mode"] = "pop"
		_visuals[key] = fresh
	_busy = true
	_write_all()

func _same(a: Dictionary, b: Dictionary) -> bool:
	if b.is_empty():
		return false
	for k: String in ["money", "energy", "coins"]:
		if int(a[k]) != int(b[k]):
			return false
	return a["stamps"] == b["stamps"] and a["parts"] == b["parts"]

func _start_move(v: Dictionary, t0: float) -> void:
	v["from"] = _eval(v)
	v["mode"] = "move"
	v["t0"] = t0
	v["dur"] = MOVE_TIME

## Der harte Weg: alles steht im Endzustand, keine Fahrt schuldet etwas.
func settle_hard() -> void:
	var pieces: Dictionary = _layout.get("pieces", {})
	_visuals.clear()
	for key: String in pieces:
		var p: Dictionary = pieces[key]
		_visuals[key] = {"group": p["group"], "kind": p["kind"], "to": p["xf"], "from": Transform3D(),
			"mode": "rest", "t0": 0.0, "dur": 0.0, "since": 0.0}
	_deck_to = -float(_layout.get("depth", MIN_DEPTH))
	_deck_y = _deck_to
	_flap_angle = [0.0, 0.0]
	_pane = {}
	_cash = {}
	_spill = {}
	_reseat_until = -1.0
	_dim = _dim_to
	_cover = _cover_to
	_busy = false
	_write_all()
	_write_glass()

## Ein Schub Ware je Beleg: die Scheibe öffnet kurz, die neuen Stücke fallen auf den Haufen.
## Mehrere Rufe hintereinander staffeln sich. Rückgabe = Dauer bis zum letzten Aufschlag.
func drop(receipt: Dictionary = {}) -> float:
	var start := maxf(_clock, _last_drop + DROP_STAGGER)
	_last_drop = start
	var claimed := _claim(receipt)
	var slot := _pile_center()
	var end := start + PANE_OPEN
	for i in claimed.size():
		var v: Dictionary = _visuals[claimed[i]]
		var seed := hash(claimed[i])
		var jitter := Vector3(_rand(seed, 3) * PANE_SIZE.x * 0.6, FALL_FROM, _rand(seed, 4) * PANE_SIZE.y * 0.6)
		var spin := Basis(Vector3(_rand(seed, 5), 0.4, _rand(seed, 6)).normalized(), _rand(seed, 7) * 3.0)
		v["from"] = Transform3D(spin * (v["to"] as Transform3D).basis, Vector3(slot.x, 0.0, slot.y) + jitter)
		v["mode"] = "fall"
		v["t0"] = start + PANE_OPEN * 0.6 + PIECE_STAGGER * float(i)
		v["dur"] = FALL_TIME
		end = maxf(end, float(v["t0"]) + FALL_TIME)
	_pane = {"from": start, "until": end - FALL_TIME * 0.5, "at": slot}
	_busy = true
	return end - _clock

## Welche wartenden Stücke dieser Beleg bringt (leerer Beleg: alle).
func _claim(receipt: Dictionary) -> Array[String]:
	var pending: Array[String] = []
	for key: String in _visuals:
		if _visuals[key]["mode"] == "pending":
			pending.append(key)
	pending.sort()
	if receipt.is_empty():
		return pending
	var quota := {
		KIND_MONEY: _chip_total(chip_counts(int(receipt.get("money", 0)))),
		KIND_ENERGY: int(receipt.get("energy", 0)),
		KIND_COINS: int(receipt.get("coins", 0)),
		KIND_STAMPS: (receipt.get("packs", receipt.get("stamps", [])) as Array).size(),
		KIND_PARTS: (receipt.get("parts", []) as Array).size(),
	}
	var out: Array[String] = []
	for key in pending:
		var kind: String = _visuals[key]["kind"]
		if int(quota.get(kind, 0)) > 0:
			quota[kind] = int(quota[kind]) - 1
			out.append(key)
	return out if not out.is_empty() else pending

static func _chip_total(counts: Dictionary) -> int:
	var n := 0
	for value: int in counts:
		n += int(counts[value])
	return n

## Auszahlen: das Glas fährt auseinander, die Platte hebt die Ware heraus (Signal released, dann
## Lichter ab item_world), danach ist der Topf leer. Rückgabe = Dauer.
func cash_out() -> float:
	var leavers := _take_leavers(false)
	var t0 := _clock
	_lift_points.clear()
	var rise := LIFT_DECK - _deck_y
	for key in leavers:
		var v: Dictionary = _visuals[key]
		v["mode"] = "lift"
		v["t0"] = t0
		var at := (v["to"] as Transform3D).origin + Vector3(0.0, LIFT_DECK, 0.0)
		var kind: String = v["kind"]
		var acc: Array = _lift_points.get(kind, [Vector3.ZERO, 0])
		_lift_points[kind] = [acc[0] + at, int(acc[1]) + 1]
	_cash = {"t0": t0, "deck_from": _deck_y, "released": false, "rise": rise}
	_busy = true
	return CASH_END

## Fumble: Randlicht rot, die Platte klappt an der Naht auf, die Ware stürzt weg. half = nur eine
## Klappe (Backup), der Rest setzt sich neu. Rückgabe = Dauer.
func spill(half_only := false) -> float:
	var t0 := _clock
	var leavers := _take_leavers(half_only)
	for key in leavers:
		var v: Dictionary = _visuals[key]
		v["from"] = _eval(v)
		v["mode"] = "fall_out"
		var z := (v["from"] as Transform3D).origin.z
		v["t0"] = t0 + SPILL_FLAP.x + 0.08 + clampf(absf(z) / half.y, 0.0, 1.0) * 0.3
		v["dur"] = 0.9
		v["drift"] = -signf(z) * (2.0 if half_only and z < 0.0 else 0.6)
	# Der Rest setzt sich erst, wenn die Klappe wieder zu ist.
	for key: String in _visuals:
		var v: Dictionary = _visuals[key]
		if v["mode"] in ["move", "pop"]:
			v["t0"] = t0 + SPILL_RESEAT.x
			v["dur"] = SPILL_RESEAT.y - SPILL_RESEAT.x
	_spill = {"t0": t0, "half": half_only}
	_reseat_until = t0 + SPILL_END
	_busy = true
	return SPILL_END

## Die Stücke, die gehen: was seat schon als fort gemeldet hat, sonst alles (bzw. die Klappenseite).
func _take_leavers(half_only: bool) -> Array[String]:
	var out := _held()
	if not out.is_empty():
		return out
	for key: String in _visuals:
		var v: Dictionary = _visuals[key]
		if v["mode"] in ["fall", "lift", "fall_out", "gone"]:
			continue
		if half_only and (v["to"] as Transform3D).origin.z < 0.0:
			continue
		out.append(key)
	if not half_only:
		_state = normalize({})
		_layout = layout(_state, half)
	_deck_to = -float(_layout["depth"]) if not half_only else _deck_to
	return out

func _held() -> Array[String]:
	var out: Array[String] = []
	for key: String in _visuals:
		if _visuals[key]["mode"] == "hold":
			out.append(key)
	return out

## Gedimmt, solange Würfel liegen (0..1); übervoll dunkler. Weich nachgeführt.
func set_dim(amount: float) -> void:
	_dim_to = clampf(amount, 0.0, 1.0)
	if not is_equal_approx(_dim, _dim_to):
		_busy = true

## Liegt eine Karte oder Wahl auf dem Boden, deckt das Glas ganz (1 = undurchsichtig dunkel).
func set_cover(on: bool) -> void:
	_cover_to = 1.0 if on else 0.0
	if not is_equal_approx(_cover, _cover_to):
		_busy = true

func cover() -> float:
	return _cover

## Wo die Lichter einer Ware starten (Welt): beim Auszahlen die gehobene Ware, sonst der Haufen.
func item_world(kind: String) -> Vector3:
	if _lift_points.has(kind):
		var acc: Array = _lift_points[kind]
		var local: Vector3 = acc[0] / float(acc[1])
		return to_global(local + Vector3(0.0, 0.3, 0.0))
	var sum := Vector3.ZERO
	var n := 0
	for key: String in _visuals:
		var v: Dictionary = _visuals[key]
		if v["kind"] == kind and v["mode"] not in ["gone", "fall_out"]:
			sum += _eval(v).origin
			n += 1
	if n > 0:
		return to_global(sum / float(n))
	var c := _pile_center()
	return to_global(Vector3(c.x, _deck_y, c.y))

# --- Abfragen (Tests) ---------------------------------------------------------------------------

func state() -> Dictionary:
	return _state.duplicate()

func shown_count() -> int:
	var n := 0
	for key: String in _visuals:
		if _visuals[key]["mode"] not in ["gone", "fall_out", "lift", "hold"]:
			n += 1
	return n

## key -> Körper-lokale Lage, wie sie gerade steht.
func pieces() -> Dictionary:
	var out := {}
	for key: String in _visuals:
		var v: Dictionary = _visuals[key]
		if v["mode"] not in ["gone"]:
			out[key] = _eval(v)
	return out

func target_pieces() -> Dictionary:
	var out := {}
	var pieces_now: Dictionary = _layout.get("pieces", {})
	for key: String in pieces_now:
		out[key] = Transform3D(Basis(), Vector3(0, _deck_to, 0)) * (pieces_now[key]["xf"] as Transform3D)
	return out

func deck_y() -> float:
	return _deck_y

func animating() -> bool:
	return _busy

func veil() -> float:
	return _veil()

func flap_angles() -> Array:
	return _flap_angle.duplicate()

func glass_gap() -> Rect2:
	var r := _gap_rect()
	return Rect2(r.x, r.y, r.z - r.x, r.w - r.y)

func node_count(group: String) -> int:
	var n := 0
	for key: String in _nodes:
		if (key as String).begins_with(group + ":"):
			n += 1
	return n

# --- Lauf ---------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	if _busy:
		tick(delta)

## Ein Zeitschritt (auch für Tests).
func tick(delta: float) -> void:
	_clock += delta
	_dim = move_toward(_dim, _dim_to, delta * DIM_RATE)
	_cover = move_toward(_cover, _cover_to, delta * DIM_RATE)
	var still := is_equal_approx(_dim, _dim_to) and is_equal_approx(_cover, _cover_to)
	if not _cash.is_empty():
		still = _tick_cash() and still
	elif not _spill.is_empty():
		still = _tick_spill() and still
	else:
		var target := _deck_to if _held().is_empty() else minf(_deck_to, _hold_deck)
		_deck_y = lerpf(_deck_y, target, 1.0 - exp(-delta * DECK_RATE))
		if absf(_deck_y - target) < 0.002:
			_deck_y = target
		else:
			still = false
	for key: String in _visuals.keys():
		var v: Dictionary = _visuals[key]
		match v["mode"]:
			"pending":
				still = false
				if _clock - float(v["since"]) > PENDING_HOLD:
					v["mode"] = "pop"
					v["t0"] = _clock
			"hold":
				still = false
				if _clock - float(v["since"]) > LEAVE_HOLD:
					_visuals.erase(key)
			"pop", "move", "fall":
				still = false
				if _clock >= float(v["t0"]) + maxf(float(v["dur"]), POP_TIME if v["mode"] == "pop" else 0.0):
					v["mode"] = "rest"
			"fall_out":
				still = false
				if _clock >= float(v["t0"]) + float(v["dur"]):
					_visuals.erase(key)
			"lift":
				still = false
				if _clock >= float(_cash.get("t0", 0.0)) + CASH_RELEASE + 0.2 or _cash.is_empty():
					_visuals.erase(key)
	if not _pane.is_empty():
		if _clock > float(_pane["until"]) + PANE_OPEN:
			_pane = {}
		else:
			still = false
	_write_all()
	_write_glass()
	if still:
		_busy = false

func _tick_cash() -> bool:
	var t := _clock - float(_cash["t0"])
	var lift := _ease(inverse_lerp(CASH_LIFT.x, CASH_LIFT.y, t))
	var sink := _ease(inverse_lerp(CASH_SINK.x, CASH_SINK.y, t))
	var from := float(_cash["deck_from"])
	_deck_y = lerpf(lerpf(from, LIFT_DECK, lift), _deck_to, sink)
	if t >= CASH_RELEASE and not bool(_cash["released"]):
		_cash["released"] = true
		released.emit()
	if t >= CASH_END:
		_cash = {}
		_lift_points.clear()
		_deck_y = _deck_to
		return true
	return false

func _tick_spill() -> bool:
	var t := _clock - float(_spill["t0"])
	var open := _ease(inverse_lerp(SPILL_FLAP.x, SPILL_FLAP.y, t)) * (1.0 - _ease(inverse_lerp(SPILL_CLOSE.x, SPILL_CLOSE.y, t)))
	_flap_angle = [0.0 if bool(_spill["half"]) else open * FLAP_ANGLE, open * FLAP_ANGLE]
	if t > SPILL_CLOSE.y:
		_deck_y = lerpf(_deck_y, _deck_to, 0.25)
	if t >= SPILL_END:
		_spill = {}
		_flap_angle = [0.0, 0.0]
		_deck_y = _deck_to
		return true
	return false

static func _ease(u: float) -> float:
	u = clampf(u, 0.0, 1.0)
	return u * u * (3.0 - 2.0 * u)

func _on_deck(xf: Transform3D) -> Transform3D:
	return Transform3D(xf.basis, xf.origin + Vector3(0.0, _deck_y, 0.0))

## Wo ein Stück JETZT steht (Körper-lokal); verborgen = winzig.
func _eval(v: Dictionary) -> Transform3D:
	var to := _on_deck(v["to"])
	var t := _clock - float(v["t0"])
	match v["mode"]:
		"rest", "hold":
			return to
		"pending", "gone":
			return _hidden(to)
		"pop":
			var s := lerpf(0.2, 1.0, _ease(t / POP_TIME))
			return Transform3D(to.basis.scaled_local(Vector3.ONE * s), to.origin)
		"move":
			var from: Transform3D = v["from"]
			return from.interpolate_with(to, _ease(t / float(v["dur"])))
		"fall":
			if t < 0.0:
				return _hidden(to)
			var from: Transform3D = v["from"]
			var u := clampf(t / float(v["dur"]), 0.0, 1.0)
			var at := from.origin.lerp(to.origin, u)
			at.y = lerpf(from.origin.y, to.origin.y, u * u)
			var s := lerpf(0.55, 1.0, clampf(u * 3.0, 0.0, 1.0))
			var basis := from.basis.orthonormalized().slerp(to.basis.orthonormalized(), u)
			return Transform3D(basis.scaled_local(Vector3.ONE * s), at)
		"fall_out":
			var from: Transform3D = v["from"]
			if t < 0.0:
				return from
			var at := from.origin + Vector3(0.0, -0.5 * GRAVITY * t * t, float(v.get("drift", 0.0)) * t)
			var spin := Basis(Vector3(1, 0, 0.3).normalized(), t * 4.0 * signf(float(v.get("drift", 1.0))))
			return Transform3D(spin * from.basis, at)
		"lift":
			var tt := _clock - float(_cash.get("t0", _clock))
			var s := 1.0 - _ease(inverse_lerp(CASH_RELEASE, CASH_RELEASE + 0.2, tt))
			return Transform3D(to.basis.scaled_local(Vector3.ONE * maxf(s, 0.001)), to.origin)
	return to

static func _hidden(xf: Transform3D) -> Transform3D:
	return Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), xf.origin)

func _pile_center() -> Vector2:
	return PILE_CENTER

func _veil() -> float:
	var full := VEIL_FULL if bool(_layout.get("overfull", false)) else VEIL_DICE
	return lerpf(lerpf(VEIL_IDLE, full, _dim), 1.0, _cover)

## Offene Scheibe (Körper-lokal x0, z0, x1, z1): beim Auszahlen von der Naht aus, beim Einzahlen ein Schlitz.
func _gap_rect() -> Vector4:
	if not _cash.is_empty():
		var t := _clock - float(_cash["t0"])
		var w := half.y * _ease(t / CASH_GLASS) * (1.0 - _ease(inverse_lerp(CASH_SINK.y - 0.25, CASH_END, t)))
		if w > 0.01:
			return Vector4(-half.x - 0.2, -w, half.x + 0.2, w)
		return Vector4()
	if not _pane.is_empty():
		var t := _clock
		var open := _ease(inverse_lerp(float(_pane["from"]), float(_pane["from"]) + PANE_OPEN, t)) \
			* (1.0 - _ease(inverse_lerp(float(_pane["until"]), float(_pane["until"]) + PANE_OPEN, t)))
		if open > 0.01:
			var c: Vector2 = _pane["at"]
			var h := PANE_SIZE * 0.5 * Vector2(1.0, open)
			return Vector4(c.x - h.x, c.y - h.y, c.x + h.x, c.y + h.y)
	return Vector4()

func _write_glass() -> void:
	var alarm := 0.0
	if not _spill.is_empty():
		var t := _clock - float(_spill["t0"])
		alarm = _ease(t / 0.15) * (1.0 - _ease(inverse_lerp(SPILL_CLOSE.y, SPILL_END, t)))
	_ring_material.albedo_color = (RING_COLOR * 0.75).lerp(ALARM, alarm)
	_seam_material.albedo_color = (SEAM_COLOR * 0.8).lerp(ALARM, alarm)
	if _glass_skin == null:
		return
	_glass_skin.set_shader_parameter("veil", _veil())
	var g := _gap_rect()
	if g.z > g.x:
		var a := to_global(Vector3(g.x, 0.0, g.y))
		var b := to_global(Vector3(g.z, 0.0, g.w))
		g = Vector4(minf(a.x, b.x), minf(a.z, b.z), maxf(a.x, b.x), maxf(a.z, b.z))
	_glass_skin.set_shader_parameter("gap_rect", g)
	var lo := to_global(Vector3(-half.x, 0.0, -half.y))
	var hi := to_global(Vector3(half.x, 0.0, half.y))
	_glass_skin.set_shader_parameter("well_rect", Vector4(lo.x, lo.z, hi.x, hi.z))
	_glass_skin.set_shader_parameter("rim_color", Color(ALARM.r, ALARM.g, ALARM.b, alarm * 0.65))

## Schwärme, Knoten und Klappen aus _visuals.
func _write_all() -> void:
	for i in _flaps.size():
		var side := -1.0 if i == 0 else 1.0
		_flaps[i].position = Vector3(0.0, _deck_y, side * half.y)
		# Das freie Ende an der Naht fällt nach unten.
		_flaps[i].rotation = Vector3(-side * float(_flap_angle[i]), 0.0, 0.0)
	var per_group := {}
	for key: String in _visuals:
		var v: Dictionary = _visuals[key]
		var group: String = v["group"]
		if not per_group.has(group):
			per_group[group] = []
		(per_group[group] as Array).append(key)
	for group: String in _multis:
		var multi: MultiMesh = (_multis[group] as MultiMeshInstance3D).multimesh
		var keys: Array = per_group.get(group, [])
		if multi.instance_count < keys.size():
			multi.instance_count = keys.size() + 16
		for i in keys.size():
			multi.set_instance_transform(i, _eval(_visuals[keys[i]]))
		multi.visible_instance_count = keys.size()
	_write_nodes(per_group)

func _write_nodes(per_group: Dictionary) -> void:
	var alive := {}
	for group: String in [G_STAMP, G_PART]:
		for key: String in per_group.get(group, []):
			alive[key] = true
			var node: Node3D = _nodes.get(key)
			if node == null:
				node = _make_node(key, group)
				_nodes[key] = node
			_dress_node(node, key, group)
			node.transform = _eval(_visuals[key])
	for key: String in _nodes.keys():
		if not alive.has(key):
			(_nodes[key] as Node3D).queue_free()
			_nodes.erase(key)

func _item_for(key: String, group: String) -> Variant:
	var list: Array = _state["stamps"] if group == G_STAMP else _state["parts"]
	var j := int(key.get_slice(":", 1))
	return list[j] if j < list.size() else null

func _make_node(key: String, group: String) -> Node3D:
	var node: Node3D
	if group == G_STAMP:
		node = StampStick.new()
	else:
		node = ComboPartBody.new()
	node.name = key.replace(":", "_")
	node.set_meta("item", "<none>")
	add_child(node)
	return node

## Stellt Riegel bzw. Modul auf sein Stück ein (nur bei Wechsel).
func _dress_node(node: Node3D, key: String, group: String) -> void:
	var item: Variant = _item_for(key, group)
	if item == null or is_same(node.get_meta("item"), item):
		return
	node.set_meta("item", item)
	if group == G_STAMP:
		var stick := node as StampStick
		if item is Pack:
			stick.setup(item)
		else:
			var d: Dictionary = item if item is Dictionary else {}
			stick.pack = null
			stick._tint = d.get("tint", Color.WHITE)
			stick._build()
	else:
		var part: ComboPart = item if item is ComboPart else ComboPart.make(String(item))
		(node as ComboPartBody).setup(part)
