class_name LevelWagonsBody
extends Node3D
## Die vier WAGEN des Rads: je Viertel eine schlichte Platte mit seiner Zahl, rings um den Level-Schacht und durch einen breiten
## Graben von ihm getrennt. Nur der laufende ist offen und zeigt seine Plätze; der obere steht gehoben. Die Steine legt LevelShaftBody.
## Ruhe ist die Regel: eine Farbe je Zustand, keine Mechanik, die nichts sagt. Cyan gehört allein dem Schacht.
## Winkel: 0 = Bild-oben, wächst nach rechts; ein Wagen ist bei Winkel 0 gebaut, Höhe 0 seines Korbs ist der Boden der Steine.

const TURN := PI * 0.5
## Halbe Breite eines Wagens (Bogenmaß) und die Innenkante seines Rahmens.
const HALF := 0.672
const INNER := 0.636
const R_IN := 8.86
const R_OUT := 13.25
const HOLE := 13.57
## Zwei Reihen zu zehn: innen die Pflicht, außen, was über zehn hinausgeht.
const ROWS: Array[float] = [9.48, 10.46]
const PITCH := 0.1222
const SEATS_BUILT := 20
## Die Zahl: offen in einer Zeile über den Steinen, zu groß in der Mitte der Platte.
const LINE_R := 12.0
const PLATE_R := 11.05
const LINE_SIZE := 2.25
const PLATE_SIZE := 1.95
const SMALL := 0.60
const COVER_Y := 0.60
## So hoch ist ein Wagen unter seinem Boden; flach, damit der Graben vor dem gehobenen offen bleibt.
const SKIRT := 0.6
const PARK_Y := -1.75
const DOCK_Y := 0.25
const DOCK_TILT := 0.06
const TIP_TILT := 0.20
const BED_Y := -3.9
const STONE_Y := 0.33
const LAYER := 0.52
## So tief taucht alles, bevor der Deckel schließt.
const SINK := 2.9

const COVER_TIME := 0.5
const LIFT_TIME := 0.42
const TINT_TIME := 0.3
const FLASH_TIME := 0.9
## So schnell holt das Gleis das Rad ein, sobald der obere Wagen unten ist (Viertel je Sekunde).
const CHASE := 7.0

const STEEL := Color(0.16, 0.17, 0.27)
const DARK := Color(0.035, 0.035, 0.09)
const GOLD := Color(1.0, 0.80, 0.10)
const MET := Color(0.30, 1.0, 0.63)
const INK := Color("#f4f6ff")
const MUTED := Color("#8b94b8")

var _goal := {"turn": 0.0, "dock": 0, "now": 0, "done": 0, "counts": [0, 0, 0, 0], "needs": [10, 10, 10, 20], "hot": false, "alarm": false,
	"coming": [], "next": [], "share": 0.0}
## Der gezeigte Stand, je Wagen 0 bis 1.
var _turn := 0.0
var _lift: Array[float] = [0.0, 0.0, 0.0, 0.0]
var _open: Array[float] = [0.0, 0.0, 0.0, 0.0]
var _done: Array[float] = [0.0, 0.0, 0.0, 0.0]
var _gold: Array[float] = [0.0, 0.0, 0.0, 0.0]
var _met: Array[float] = [0.0, 0.0, 0.0, 0.0]
var _flash := 0.0

var _wagons: Array[Dictionary] = []

# --- Stand -----------------------------------------------------------------------------------------

## state: {turn (Viertel oben), dock (welcher Wagen gehoben steht, -1 = keiner), now (das laufende Viertel, -1 = keines), done (so viele
## sind geschlossen), counts, needs, hot, alarm, coming (Plätze der gezeigten Hand), next, share (Anteil am nächsten Level)}.
func aim(state: Dictionary) -> void:
	_goal = state

## Ein Schritt auf das Ziel zu; die Reihenfolge ergibt sich: schließen, hinab, rollen, hinauf, öffnen.
func step(delta: float) -> void:
	var up := _up()
	var closing := false
	for i in 4:
		closing = closing or (i != int(_goal["now"]) and _open[i] > 0.0)
		_open[i] = move_toward(_open[i], _gold_of(i), delta / COVER_TIME)
		_done[i] = move_toward(_done[i], float(i < int(_goal["done"])), delta / TINT_TIME)
	for i in 4:
		if i == up or not closing:
			_lift[i] = move_toward(_lift[i], float(i == up), delta / LIFT_TIME)
		_gold[i] = move_toward(_gold[i], _gold_of(i), delta / TINT_TIME)
		var met := _met_of(i)
		if met > 0.0 and _met[i] <= 0.0 and _gold[i] > 0.9:
			_flash = 1.0
		_met[i] = move_toward(_met[i], met, delta / 0.16)
	_flash = move_toward(_flash, 0.0, delta / FLASH_TIME)
	if (_lift.max() as float) < 0.3:
		_turn = move_toward(_turn, _goal["turn"], delta * CHASE)

## Der Wagen, der jetzt gehoben gehört.
func _up() -> int:
	var dock := int(_goal["dock"])
	return dock if dock >= 0 and absf(_turn - float(dock)) < 0.005 else -1

## Golden und offen wird das neue Viertel erst oben, danach bleibt es das auch am Rand.
func _gold_of(i: int) -> float:
	return float(i == int(_goal["now"]) and (_gold[i] > 0.0 or _lift[i] > 0.6))

func _met_of(i: int) -> float:
	return float(i == int(_goal["now"]) and int(_goal["counts"][i]) >= int(_goal["needs"][i]))

func animating() -> bool:
	if _flash > 0.0 or not is_equal_approx(_turn, _goal["turn"]):
		return true
	var up := _up()
	for i in 4:
		if _lift[i] != float(i == up) or _done[i] != float(i < int(_goal["done"])) or _gold[i] != _gold_of(i) or _open[i] != _gold[i] or _met[i] != _met_of(i):
			return true
	return false

func settle() -> void:
	_turn = _goal["turn"]
	var up := _up()
	for i in 4:
		_lift[i] = float(i == up)
		_done[i] = float(i < int(_goal["done"]))
		_gold[i] = float(i == int(_goal["now"]))
		_open[i] = _gold[i]
		_met[i] = _met_of(i)
	_flash = 0.0

## Das Viertel, das gerade oben steht, mit Bruchteil beim Rollen; der Ring des Schachts dreht mit.
func turn_shown() -> float:
	return _turn

func lifted() -> int:
	return _lift.find(1.0)

# --- Plätze ----------------------------------------------------------------------------------------

## [Radius, Winkel, Höhe] eines Sitzes von LevelStack im Korb.
static func slot_of(seat: Vector3i, _need: int) -> Array:
	return [ROWS[seat.x], (float(seat.y) - float(LevelStack.SEATS - 1) * 0.5) * PITCH * ROWS[0] / ROWS[seat.x], STONE_Y + float(seat.z) * LAYER]

## Lage eines Punkts im Korb, in den Maßen des Schachts.
func tray_pose(quarter: int, radius: float, angle: float, y: float) -> Transform3D:
	var wagon := _wagons[quarter]
	return transform * (wagon["yaw"] as Node3D).transform * (wagon["tilt"] as Node3D).transform * (wagon["tray"] as Node3D).transform \
		* Transform3D(turned(angle), LevelShaftBody.around(angle, radius, y))

static func turned(angle: float) -> Basis:
	return Basis(Vector3.UP, -angle)

static func _mix(off: Color, gold: Color, done: Color, g: float, d: float) -> Color:
	return off.lerp(done, d).lerp(gold, g)

static func _tint(skin: ShaderMaterial, tint: Color, glow := Color.BLACK, power := 0.0) -> void:
	skin.set_shader_parameter("tint", tint)
	skin.set_shader_parameter("glow", glow)
	skin.set_shader_parameter("glow_power", power)

static func _soft(share: float) -> float:
	return smoothstep(0.0, 1.0, share)

# --- Schreiber -------------------------------------------------------------------------------------

## tip = der obere Korb kippt zum Schacht, sunk = alles unter dem Deckel (beide 0 bis 1), pop = eben kam ein Stein.
func write(tip: float, sunk: float, pop: float) -> void:
	position.y = -SINK * _soft(sunk)
	var top := clampi(roundi(_turn), 0, 3)
	for i in 4:
		_write_wagon(i, tip if i == top else 0.0, pop if i == int(_goal["now"]) else 0.0)

func _write_wagon(i: int, tip: float, pop: float) -> void:
	var w := _wagons[i]
	var turn := (float(i) - _turn) * TURN
	var lift := _soft(_lift[i])
	var g := _gold[i]
	var d := _done[i]
	var met := _met[i] * g
	var hot := 0.16 * float(bool(_goal["hot"]) and i == int(_goal["dock"]))
	var tilt: Node3D = w["tilt"]
	(w["yaw"] as Node3D).basis = turned(turn)
	tilt.position = Vector3(R_IN, lerpf(PARK_Y, DOCK_Y, lift), 0.0)
	tilt.rotation.z = lerpf(0.0, DOCK_TILT, lift) + (TIP_TILT - DOCK_TILT) * tip
	var shut := 1.0 - _soft(_open[i])
	var cover: MeshInstance3D = w["cover"]
	cover.visible = shut > 0.0
	cover.position.y = lerpf(-COVER_Y, 0.0, shut)
	_tint(w["frame"], _mix(Color(0.20, 0.22, 0.36), Color(0.95, 0.66, 0.12), Color(0.13, 0.36, 0.31), g, d).lightened(hot), MET, _flash * _flash * met * 0.7)
	_tint(w["cover_skin"], _mix(Color(0.13, 0.14, 0.25), Color(0.10, 0.08, 0.07), Color(0.075, 0.20, 0.19), g, d).lightened(hot))
	_tint(w["pad"], Color(0.30, 0.22, 0.09))
	_write_figure(w, i, turn, shut, met, pop)
	_write_seats(w, i, shut)

## Die Zahl dreht gegen den Wagen und bleibt aufrecht: offen „7/10“ in einer Zeile, sonst die Pflicht unter den Leveln.
func _write_figure(w: Dictionary, i: int, turn: float, shut: float, met: float, pop: float) -> void:
	var figure: Node3D = w["figure"]
	figure.position = Vector3(lerpf(LINE_R, PLATE_R, shut), COVER_Y + 0.06, 0.0)
	figure.basis = turned(-turn)
	var big: Label3D = w["big"]
	var small: Label3D = w["small"]
	big.text = str(_goal["counts"][i])
	small.text = "/%d" % int(_goal["needs"][i])
	# Am Rand ist der Streifen über den Steinen schmal, dort steht sie auch offen untereinander.
	var side := absf(sin(turn))
	var stacked := maxf(shut, side)
	var size := lerpf(lerpf(LINE_SIZE, 1.3, side), PLATE_SIZE, shut)
	var wide := _wide(big) * size
	size *= minf(1.0, lerpf(lerpf(5.6, 1.75, side), 3.6, shut) / maxf(wide, 0.01))
	wide = _wide(big) * size
	var narrow := _wide(small) * size * SMALL
	big.scale = Vector3.ONE * size * (1.0 + 0.14 * pop)
	small.scale = Vector3.ONE * size * SMALL
	big.position = Vector3(0.38 * size * stacked, 0.0, -(narrow + 0.12) * 0.5 * (1.0 - stacked))
	small.position = Vector3(lerpf(-0.13, -0.58, stacked) * size, 0.0, (wide + 0.12) * 0.5 * (1.0 - stacked))
	var live := _gold[i]
	big.modulate = _mix(MUTED, INK, MET, live, _done[i])
	var calm := StageBarsView.RED if bool(_goal["alarm"]) and i == int(_goal["now"]) else MUTED.lerp(GOLD, live * 0.75)
	small.modulate = calm.lerp(MET, maxf(met, _done[i]))

static func _wide(label: Label3D) -> float:
	return label.font.get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, label.font_size).x * label.pixel_size

func _write_seats(w: Dictionary, i: int, shut: float) -> void:
	var need := int(_goal["needs"][i])
	var pads: MultiMesh = w["pads"]
	var fills: MultiMesh = w["fills"]
	var shown := 0
	var filled := 0
	if shut < 1.0:
		for row in 2:
			for k in LevelStack.demanded(row, need):
				pads.set_instance_transform(shown, _seat_plate(Vector3i(row, k, 0), need, 1.0))
				shown += 1
		if i == int(_goal["now"]):
			for seat: Vector3i in _goal["coming"]:
				if filled < SEATS_BUILT:
					fills.set_instance_transform(filled, _seat_plate(seat, need, 1.0).translated_local(Vector3(0.0, 0.03, 0.0)))
					filled += 1
			if filled == 0 and float(_goal["share"]) > 0.02 and not (_goal["next"] as Array).is_empty():
				fills.set_instance_transform(0, _seat_plate(_goal["next"][0], need, _goal["share"]).translated_local(Vector3(0.0, 0.03, 0.0)))
				filled = 1
	pads.visible_instance_count = shown
	fills.visible_instance_count = filled

## Die Platte eines Sitzes, von innen nach außen zu share gefüllt.
func _seat_plate(seat: Vector3i, need: int, share: float) -> Transform3D:
	var slot := slot_of(seat, need)
	var angle: float = slot[1]
	return Transform3D(turned(angle).scaled_local(Vector3(share, 1.0, 1.0)), LevelShaftBody.around(angle, float(slot[0]) - 0.45 * (1.0 - share), float(slot[2]) - STONE_Y + 0.02))

# --- Bau -------------------------------------------------------------------------------------------

func build() -> void:
	_part(self, LevelShaftBody.lathe([Vector2(13.52, 0.0), Vector2(13.52, BED_Y), Vector2(7.1, BED_Y)]), metal(Color(0.035, 0.035, 0.085), 0.1, Color.BLACK, 0.0, 0.22))
	for i in 4:
		_wagons.append(_build_wagon())

static func metal(tint := STEEL, gloss := 0.5, glow := Color.BLACK, power := 0.0, depth := 0.10) -> ShaderMaterial:
	var skin := ShaderMaterial.new()
	skin.shader = preload("res://assets/shaders/level_metal.gdshader")
	skin.set_shader_parameter("gloss", gloss)
	skin.set_shader_parameter("depth_dark", depth)
	skin.set_shader_parameter("brush", 0.0)
	_tint(skin, tint, glow, power)
	return skin

static func _part(host: Node3D, mesh: Mesh, skin: Material) -> MeshInstance3D:
	return LevelShaftBody._mesh(mesh, skin, host)

static func _swarm(host: Node3D, mesh: Mesh, skin: Material, count: int) -> MultiMesh:
	var swarm := MultiMesh.new()
	swarm.transform_format = MultiMesh.TRANSFORM_3D
	swarm.mesh = mesh
	swarm.instance_count = count
	swarm.custom_aabb = AABB(Vector3(-15.0, -5.0, -15.0), Vector3(30.0, 8.0, 30.0))
	var node := MultiMeshInstance3D.new()
	node.multimesh = swarm
	node.material_override = skin
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	host.add_child(node)
	return swarm

func _build_wagon() -> Dictionary:
	var yaw := Node3D.new()
	add_child(yaw)
	var tilt := Node3D.new()
	yaw.add_child(tilt)
	var tray := Node3D.new()
	tray.position = Vector3(-R_IN, 0.0, 0.0)
	tilt.add_child(tray)
	var w := {"yaw": yaw, "tilt": tilt, "tray": tray, "frame": metal(STEEL, 0.35), "cover_skin": metal(DARK, 0.2), "pad": metal(DARK, 0.1)}
	var inside := metal(Color(0.060, 0.045, 0.040), 0.15)
	_part(tray, sector(R_IN, R_OUT, -SKIRT, 0.0, -HALF, HALF, 0.1), inside)
	# Der Rahmen: außen und an den Seiten, zum Schacht hin offen, dort rutschen die Steine hinaus.
	_part(tray, sector(13.04, R_OUT, -SKIRT, COVER_Y + 0.1, -HALF, HALF, 0.07), w["frame"])
	_part(tray, sector(R_IN - 0.04, R_IN + 0.10, -SKIRT, 0.05, -HALF, HALF, 0.04), w["frame"])
	for side: float in [-1.0, 1.0]:
		_part(tray, sector(R_IN - 0.04, R_OUT, -SKIRT, COVER_Y + 0.1, minf(side * INNER, side * HALF), maxf(side * INNER, side * HALF), 0.07), w["frame"])
	_part(tray, sector(11.06, 13.06, 0.0, COVER_Y, -INNER, INNER, 0.0), w["cover_skin"])
	w["cover"] = _part(tray, sector(R_IN + 0.02, 11.08, 0.02, COVER_Y, -INNER, INNER, 0.0), w["cover_skin"])
	var pad := BoxMesh.new()
	pad.size = Vector3(0.90, 0.03, 1.06)
	w["pads"] = _swarm(tray, pad, w["pad"], SEATS_BUILT)
	w["fills"] = _swarm(tray, pad, metal(DARK, 0.1, GOLD, 0.6), SEATS_BUILT)
	var figure := Node3D.new()
	tray.add_child(figure)
	w["figure"] = figure
	w["big"] = StationParts.label(figure, "Level", "0", Vector3.ZERO, 1.0, INK)
	w["small"] = StationParts.label(figure, "Pflicht", "/10", Vector3.ZERO, 1.0, MUTED)
	for label: Label3D in [w["big"], w["small"]]:
		label.font = ThemeDB.fallback_font
	return w

## Ein Stück Ring mit gebrochenen Kanten: Radien r0 bis r1, Höhen y0 bis y1, Winkel a0 bis a1.
static func sector(r0: float, r1: float, y0: float, y1: float, a0: float, a1: float, bevel := 0.06) -> ArrayMesh:
	var b := minf(bevel, minf(r1 - r0, y1 - y0) * 0.45)
	var loop: Array[Vector2] = [Vector2(r0 + b, y1), Vector2(r1 - b, y1), Vector2(r1, y1 - b), Vector2(r1, y0 + b), Vector2(r1 - b, y0), Vector2(r0 + b, y0), Vector2(r0, y0 + b), Vector2(r0, y1 - b)]
	var steps := maxi(2, int((a1 - a0) / 0.05))
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var at := func(p: Vector2, k: int, pull: float) -> Vector3:
		var cut := asin(clampf(pull / maxf(p.x, 0.001), 0.0, 0.9))
		return LevelShaftBody.around(lerpf(a0 + cut, a1 - cut, float(k) / float(steps)), p.x, p.y)
	var middle := Vector2((r0 + r1) * 0.5, (y0 + y1) * 0.5)
	for i in loop.size():
		var p := loop[i]
		var q := loop[(i + 1) % loop.size()]
		for k in steps:
			_quad(tool, at.call(p, k, b), at.call(q, k, b), at.call(q, k + 1, b), at.call(p, k + 1, b))
	for end: int in [0, steps]:
		var inner: Array[Vector3] = []
		for i in loop.size():
			var p := loop[i]
			var q := loop[(i + 1) % loop.size()]
			var ps := p + (middle - p).sign() * b * 0.7
			var qs := q + (middle - q).sign() * b * 0.7
			_quad(tool, at.call(p, end, b), at.call(q, end, b), at.call(qs, end, 0.0), at.call(ps, end, 0.0))
			inner.append(at.call(ps, end, 0.0))
		for i in range(1, inner.size() - 1):
			_triangle(tool, inner[0], inner[i], inner[i + 1])
	return tool.commit()

static func _quad(tool: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	_triangle(tool, a, b, c)
	_triangle(tool, a, c, d)

## level_metal ist zweiseitig und dreht die Normale zum Betrachter, der Umlauf ist gleich.
static func _triangle(tool: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
	var out := (b - a).cross(c - a)
	if out.length_squared() < 1e-12:
		return
	tool.set_normal(out.normalized())
	for point: Vector3 in [a, b, c]:
		tool.add_vertex(point)
