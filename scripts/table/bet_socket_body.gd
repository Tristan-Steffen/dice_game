class_name BetSocketBody
extends Node3D
## Die FASSUNG einer laufenden Nebenwette neben der Wurfgrube: oben ein Schacht, dessen Bühne den Gewinn
## in seiner einen Größe hochhält, unten zwei Zeilen (Ziel, Zustand), ringsum Lampen. Ein Rolladen schließt
## den Schacht, solange nichts darin steht. Reine Anzeige; seat ist der EINE Schreiber.
## Lokal: Ursprung = Mitte, +X Bild-oben, +Z Bild-rechts.

const EMPTY := "empty"
const RUNNING := "running"
const WON := "won"
const LOST := "lost"

const TONES := {EMPTY: Color(0.36, 0.34, 0.3), RUNNING: Color("#8be9fd"), WON: Color("#50fa7b"),
	LOST: Color("#ff5555")}
const WORDS := {EMPTY: "", RUNNING: "LÄUFT", WON: "GEWONNEN", LOST: "VERLOREN"}

const FRAME := 0.24
const CORNER := 0.3
const HIGH := 0.3
const STRIP := 1.66
const TOP := 0.24
const DEPTH := 1.5
const LAMP_PITCH := 0.5
const LAMP_RADIUS := 0.085
const LAMP_OFF := Color(0.1, 0.1, 0.11)
const LINE_HIGH := 0.86
## Kleiner schrumpft die Zustandszeile nicht: dann steht der Stand ohne das Wort.
const LINE_FLOOR := 0.7
const LINE_X := [0.45, -0.32]
const FONT := preload("res://assets/fonts/BarlowCondensed-Bold.ttf")
const FONT_PX := 128
const ICON_ROOM := 0.72
## So weit hebt die Bühne einen gewonnenen Preis über die Fassung.
const WON_RISE := 0.45
const LEAN := 0.5
const DISK_LEAN := 1.22
const DISK_SUNK := 0.7

const SHUTTER_TIME := 0.22
const LIFT_TIME := 0.38
const CHASE_TIME := 2.6
const FLASH_TIME := 0.6
const LID := Color(0.022, 0.022, 0.028)
const LID_LOST := Color(0.2, 0.018, 0.024)
const WELL := Color(0.03, 0.033, 0.045)
const SCREEN := Color(0.01, 0.011, 0.016)

var half := Vector2.ZERO
var _state := {}
var _stage: Node3D
var _lid: MeshInstance3D
var _edge: StandardMaterial3D
var _lines: Array[Label3D] = []
var _icons := {}
var _lamps: MultiMesh
var _lamp_paint: PackedColorArray = []
var _prize: Node3D
var _prize_key := ""
var _prize_drop := 0.0
## Der eingetroffene Einsatz: er fährt mit der Bühne hinab.
var _stake: Array[Node3D] = []
var _open := 0.0
var _lift := 0.0
var _rise := 0.0
var _clock := 0.0
var _flash := -100.0

func setup(center: Vector3, size: Vector2) -> void:
	for child in get_children():
		child.free()
	_lines.clear()
	_icons.clear()
	_stake.clear()
	_prize = null
	_prize_key = ""
	position = center
	half = size * 0.5
	_build_frame()
	_build_well()
	_build_strip()
	_build_lamps()
	seat({}, true)

# --- Maße --------------------------------------------------------------------

func _inner() -> Vector2:
	return half - Vector2(FRAME, FRAME)

## Die Öffnung über dem Schacht (Welt), nach ihr schneidet scene_root das Loch.
func hole_center() -> Vector3:
	return global_position + Vector3(_hole_x(), 0.0, 0.0)

func hole_half() -> Vector2:
	return Vector2((_inner().x * 2.0 - STRIP) * 0.5, _inner().y)

func _hole_x() -> float:
	return STRIP * 0.5

func _strip_x() -> float:
	return -_inner().x + STRIP * 0.5

# --- Bau -----------------------------------------------------------------------

func _build_frame() -> void:
	_ring("Rahmen", half, CORNER, ChipFrameView.collar(0.0, FRAME, HIGH, 0.06),
		StationParts.steel(ChipFrameView.STEEL, 0.4))

func _build_well() -> void:
	var at := Vector3(_hole_x(), 0.0, 0.0)
	var hole := hole_half()
	var wall := StationParts.steel(ChipFrameView.STEEL_DARK, 0.2)
	for side: float in [-1.0, 1.0]:
		StationParts.box(self, "WandLang", Vector3(0.06, DEPTH, hole.y * 2.0),
			at + Vector3(side * (hole.x + 0.03), -DEPTH * 0.5, 0.0), wall)
		StationParts.box(self, "WandQuer", Vector3(hole.x * 2.0, DEPTH, 0.06),
			at + Vector3(0.0, -DEPTH * 0.5, side * (hole.y + 0.03)), wall)
	StationParts.box(self, "Boden", Vector3(hole.x * 2.0, 0.06, hole.y * 2.0),
		at + Vector3(0.0, -DEPTH - 0.03, 0.0), StationParts.lit(WELL))
	_stage = Node3D.new()
	_stage.name = "Buehne"
	add_child(_stage)
	StationParts.box(_stage, "Platte", Vector3(hole.x * 2.0 - 0.06, 0.08, hole.y * 2.0 - 0.06),
		Vector3(0.0, -0.04, 0.0), StationParts.lit(WELL))
	_edge = StationParts.lit(LAMP_OFF)
	StationParts.box(_stage, "Seltenheit", Vector3(0.08, 0.03, hole.y * 2.0 - 0.3),
		Vector3(-hole.x + 0.09, 0.015, 0.0), _edge)
	_lid = StationParts.box(self, "Rolladen", Vector3(1.0, 0.05, hole.y * 2.0), Vector3.ZERO, StationParts.steel(LID, 0.3))

func _build_strip() -> void:
	StationParts.box(self, "Schirm", Vector3(STRIP, 0.05, _inner().y * 2.0),
		Vector3(_strip_x(), TOP - 0.025, 0.0), StationParts.lit(SCREEN))
	for x: float in LINE_X:
		var line := StationParts.label(self, "Zeile%d" % _lines.size(), "", Vector3(_strip_x() + x, TOP + 0.01, 0.0),
			LINE_HIGH, Color.WHITE)
		line.font = FONT
		line.font_size = FONT_PX
		_lines.append(line)
	for state: String in [RUNNING, WON, LOST]:
		var icon := Node3D.new()
		icon.name = "Zeichen_" + state
		add_child(icon)
		_icons[state] = icon
		var skin := StationParts.lit(TONES[state])
		match state:
			RUNNING:
				_stroke(icon, Vector2(-0.22, -0.14), Vector2(0.0, 0.12), skin)
				_stroke(icon, Vector2(0.22, -0.14), Vector2(0.0, 0.12), skin)
			WON:
				_stroke(icon, Vector2(-0.02, -0.24), Vector2(-0.2, -0.08), skin)
				_stroke(icon, Vector2(-0.2, -0.08), Vector2(0.24, 0.24), skin)
			LOST:
				_stroke(icon, Vector2(-0.2, -0.2), Vector2(0.2, 0.2), skin)
				_stroke(icon, Vector2(-0.2, 0.2), Vector2(0.2, -0.2), skin)

## Ein Strich zwischen zwei Punkten (x = Bild-oben, y = Bild-rechts).
func _stroke(host: Node3D, a: Vector2, b: Vector2, skin: Material) -> void:
	var way := b - a
	var bar := StationParts.box(host, "Strich", Vector3(way.length() + 0.09, 0.02, 0.11),
		Vector3((a.x + b.x) * 0.5, 0.0, (a.y + b.y) * 0.5), skin)
	bar.rotation.y = -way.angle()

func _build_lamps() -> void:
	var at: Array[Transform3D] = []
	for p in lamp_points():
		at.append(Transform3D(Basis(), Vector3(p.x, HIGH + 0.015, p.y)))
	var mesh := CylinderMesh.new()
	mesh.top_radius = LAMP_RADIUS
	mesh.bottom_radius = LAMP_RADIUS
	mesh.height = 0.04
	mesh.radial_segments = 10
	mesh.rings = 1
	var skin := StationParts.lit(Color.WHITE)
	skin.vertex_color_use_as_albedo = true
	_lamps = MultiMesh.new()
	_lamps.transform_format = MultiMesh.TRANSFORM_3D
	_lamps.use_colors = true
	_lamps.mesh = mesh
	_lamps.instance_count = at.size()
	for i in at.size():
		_lamps.set_instance_transform(i, at[i])
	var node := MultiMeshInstance3D.new()
	node.name = "Lampen"
	node.multimesh = _lamps
	node.material_override = skin
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	_lamp_paint.resize(at.size())

## Die Lampen auf dem Rahmen, im Uhrzeigersinn ab der unteren linken Ecke (x = Bild-oben, y = Bild-rechts).
func lamp_points() -> PackedVector2Array:
	var out := PackedVector2Array()
	var h := half - Vector2(FRAME, FRAME) * 0.5
	var up := int(h.x * 2.0 / LAMP_PITCH)
	var across := int(h.y * 2.0 / LAMP_PITCH)
	for i in up:
		out.append(Vector2(lerpf(-h.x, h.x, (i + 0.5) / up), -h.y))
	for i in across:
		out.append(Vector2(h.x, lerpf(-h.y, h.y, (i + 0.5) / across)))
	for i in up:
		out.append(Vector2(lerpf(h.x, -h.x, (i + 0.5) / up), h.y))
	for i in across:
		out.append(Vector2(-h.x, lerpf(h.y, -h.y, (i + 0.5) / across)))
	return out

func _ring(part: String, ring_half: Vector2, radius: float, profile: Array, material: Material) -> void:
	var body := MeshInstance3D.new()
	body.name = part
	body.mesh = ChipFrameView.ring_mesh(ring_half, radius, profile)
	body.material_override = material
	body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(body)

# --- Schreiber ------------------------------------------------------------------

## state: {state, goal, stand, share, item (leer = nichts auf der Bühne), tint, waits (offen, wartet auf den Einsatz)}.
## hard = sofort im Endzustand, was unterwegs war, ist fort.
func seat(state: Dictionary, hard := false) -> void:
	if state != _state:
		_state = state.duplicate()
		_write_text()
	if hard:
		_drop_stake()
		_swap_prize()
		_open = _open_goal()
		_lift = _lift_goal()
		_rise = 1.0 if mark() == WON else 0.0
	_write_pose()
	_write_lamps()

func mark() -> String:
	return String(_state.get("state", EMPTY))

func _item() -> Dictionary:
	return _state.get("item", {})

## Der Einsatz ist gelandet (Weltlage bleibt): die Bühne nimmt ihn mit hinab.
func take_stake(bodies: Array[Node3D]) -> void:
	for body in bodies:
		if not is_instance_valid(body):
			continue
		if body.get_parent() != null:
			body.reparent(_stage)
		else:
			_stage.add_child(body)
		_stake.append(body)

## Kurzes Aufleuchten der Lampen (ein Anteil ist eingetroffen).
func flash() -> void:
	_flash = _clock

## Steht alles still?
func settled() -> bool:
	return _stake.is_empty() and _prize_key == _want_key() and is_equal_approx(_open, _open_goal()) \
		and is_equal_approx(_lift, _lift_goal())

func _want_key() -> String:
	return PotLootBody.key_of(_item()) if not _item().is_empty() else ""

func _up() -> bool:
	return not _item().is_empty() or bool(_state.get("waits", false))

func _open_goal() -> float:
	return 1.0 if _up() else 0.0

func _lift_goal() -> float:
	return 1.0 if _up() else 0.0

func _process(delta: float) -> void:
	_clock += delta
	# Wechselt der Inhalt, fährt die Bühne erst ganz hinab; der Rolladen schließt zuletzt.
	var changes := not _stake.is_empty() or _prize_key != _want_key()
	if changes and _lift <= 0.0:
		_drop_stake()
		_swap_prize()
		changes = false
	var lift := 0.0 if changes else _lift_goal()
	if lift > 0.0 and _open < 1.0:
		lift = _lift
	_lift = move_toward(_lift, lift, delta / LIFT_TIME)
	var open := 1.0 if _up() or _lift > 0.0 else 0.0
	_open = move_toward(_open, open, delta / SHUTTER_TIME)
	_rise = move_toward(_rise, 1.0 if mark() == WON and not _item().is_empty() else 0.0, delta / LIFT_TIME)
	_write_pose()
	_write_lamps()

func _write_pose() -> void:
	if _stage == null:
		return
	var up := smoothstep(0.0, 1.0, _lift)
	_stage.position = Vector3(_hole_x(), lerpf(-DEPTH + 0.1, TOP, up) + WON_RISE * smoothstep(0.0, 1.0, _rise) * up, 0.0)
	_stage.visible = _open > 0.0
	if _prize != null:
		_prize.position.y = -_prize_drop * (1.0 - up)
	# Der Laden rollt an die Oberkante auf.
	var room := hole_half().x * 2.0
	var shut := room * (1.0 - smoothstep(0.0, 1.0, _open))
	_lid.visible = shut > 0.001
	_lid.scale = Vector3(maxf(shut, 0.001), 1.0, 1.0)
	_lid.position = Vector3(_hole_x() + room * 0.5 - shut * 0.5, TOP - 0.02, 0.0)

func _drop_stake() -> void:
	for body in _stake:
		if is_instance_valid(body):
			body.queue_free()
	_stake.clear()

func _swap_prize() -> void:
	if _prize_key == _want_key():
		return
	if _prize != null:
		_prize.free()
		_prize = null
	_prize_key = _want_key()
	_prize_drop = 0.0
	if _item().is_empty():
		return
	_prize = Node3D.new()
	_prize.name = "Gewinn"
	_stage.add_child(_prize)
	var parts := PotLootBody.parts_of(_item())
	var bodies: Array[Node3D] = []
	for part in parts:
		bodies.append(PotLootBody.make_piece(part))
	var seats := seats_of(_item(), bodies)
	for i in bodies.size():
		_prize.add_child(bodies[i])
		bodies[i].transform = seats[i]
	if PotLootBody.kind_of(_item()) == PotLootBody.KIND_DISK:
		_prize_drop = CharmDiskView.SIZE.x

## Wo die Körper eines Stücks auf der Bühne liegen (Bühnen-lokal, für Körper aus PotLootBody.make_piece): quer
## und zur Kamera gelehnt, eine Diskette steht.
func seats_of(item: Dictionary, bodies: Array[Node3D]) -> Array[Transform3D]:
	var out: Array[Transform3D] = []
	var room := hole_half()
	if PotLootBody.kind_of(item) == PotLootBody.KIND_DISK:
		var basis := Basis(Vector3.BACK, DISK_LEAN)
		var foot := Vector3(-room.x + 0.35, -DISK_SUNK, 0.0)
		out.append(Transform3D(basis, foot + basis.x * CharmDiskView.SIZE.x * 0.5))
		return out
	for i in bodies.size():
		var box := PotLootBody.item_bounds(bodies[i])
		var turn := Basis()
		if box.size.x > box.size.z + 0.01:
			turn = Basis(Vector3.UP, PI * 0.5)
		var deep := minf(box.size.x, box.size.z)
		var wide := maxf(box.size.x, box.size.z)
		var pitch := minf(wide + 0.1, (room.y * 2.0 - 0.3 - wide) / float(maxi(bodies.size() - 1, 1)))
		var lean := minf(LEAN, asin(clampf(1.0 / deep, 0.0, 1.0)))
		out.append(Transform3D(Basis(Vector3.BACK, lean) * turn, Vector3(0.05,
			sin(lean) * deep * 0.5 + 0.02 + 0.025 * float(i), (float(i) - float(bodies.size() - 1) * 0.5) * pitch)))
	return out

## Dieselben Plätze in der Welt bei gehobener Bühne: dorthin fliegt ein verwettetes Beute-Stück.
func landing_of(item: Dictionary, bodies: Array[Node3D]) -> Array[Transform3D]:
	var out: Array[Transform3D] = []
	var stage := Transform3D(Basis(), global_position + Vector3(_hole_x(), TOP, 0.0))
	for seat_at in seats_of(item, bodies):
		out.append(stage * seat_at)
	return out

## Wo Licht ankommt und abgeht (Welt): der linke Rand, zur Grube hin.
func port() -> Vector3:
	return global_position + Vector3(0.0, 0.0, -half.y)

# --- Text und Lampen -------------------------------------------------------------

## Die Zustandszeile: das Wort, läuft die Wette auch ihr Stand.
func state_text() -> String:
	var stand := String(_state.get("stand", ""))
	if mark() == EMPTY:
		return stand
	if mark() != RUNNING or stand == "":
		return WORDS[mark()]
	var both := "%s  %s" % [WORDS[RUNNING], stand]
	return both if _fit(both.to_upper(), _inner().y * 2.0 - 0.3 - ICON_ROOM) >= LINE_FLOOR else stand

func _write_text() -> void:
	if _lines.is_empty():
		return
	var tone: Color = TONES[mark()]
	var goal_tone := tone if mark() == EMPTY else (Color(0.93, 0.92, 0.88) if mark() != LOST else Color(0.6, 0.45, 0.45))
	var icon := _icons.has(mark())
	var room := _inner().y * 2.0 - 0.3
	_write_line(0, String(_state.get("goal", "")).to_upper(), goal_tone, room, 0.0)
	var wide := _write_line(1, state_text().to_upper(), tone, room - (ICON_ROOM if icon else 0.0),
		ICON_ROOM * 0.45 if icon else 0.0)
	for state: String in _icons:
		(_icons[state] as Node3D).visible = state == mark()
		(_icons[state] as Node3D).position = Vector3(_strip_x() + float(LINE_X[1]), TOP + 0.02,
			-wide * 0.5 - 0.05)
	var tint: Color = _state.get("tint", LAMP_OFF)
	_edge.albedo_color = Color(tint.r * 1.2, tint.g * 1.2, tint.b * 1.2)
	_lid.material_override = StationParts.steel(LID_LOST if mark() == LOST else LID, 0.3)

## Schreibt eine Zeile so groß, wie sie in room paßt; liefert ihre Breite.
func _write_line(index: int, text: String, tint: Color, room: float, shift: float) -> float:
	var line := _lines[index]
	line.text = text
	line.modulate = tint
	line.pixel_size = _fit(text, room) / float(FONT_PX)
	line.position.z = shift
	return FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_PX).x * line.pixel_size

## Die Zeilenhöhe, bei der text in room paßt.
static func _fit(text: String, room: float) -> float:
	var px := FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_PX).x
	return minf(LINE_HIGH, room / maxf(px, 1.0) * float(FONT_PX))

func text_height(index: int) -> float:
	return _lines[index].pixel_size * float(FONT_PX)

func line_text(index: int) -> String:
	return _lines[index].text

func lamp_color(index: int) -> Color:
	return _lamp_paint[index]

## Läuft: der Stand leuchtet und ein Licht wandert ringsum. Gewonnen: alle grün. Verloren: alle rot, matt.
func _write_lamps() -> void:
	if _lamps == null:
		return
	var tone: Color = TONES[mark()]
	var n := _lamp_paint.size()
	var glow := clampf(1.0 - (_clock - _flash) / FLASH_TIME, 0.0, 1.0)
	var head := fposmod(_clock / CHASE_TIME, 1.0) * float(n)
	for i in n:
		var c := LAMP_OFF
		match mark():
			WON:
				c = tone
			LOST:
				c = Color(tone.r * 0.7, tone.g * 0.7, tone.b * 0.7)
			RUNNING:
				if (float(i) + 0.5) / float(n) <= float(_state.get("share", 0.0)):
					c = Color(tone.r * 0.6, tone.g * 0.6, tone.b * 0.6)
				var behind := fposmod(head - float(i), float(n))
				c = c.lerp(tone, clampf(1.0 - behind / 5.0, 0.0, 1.0))
		c = c.lerp(Color.WHITE, glow)
		if _lamp_paint[i] != c:
			_lamp_paint[i] = c
			_lamps.set_instance_color(i, c)
