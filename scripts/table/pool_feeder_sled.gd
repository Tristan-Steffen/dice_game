class_name PoolFeederSled
extends Node3D
## Der SCHLITTEN des Vorrats (LADESTREIFEN): je Zeile des Trays eine SCHALE aus Lack mit
## Messing-Lippen (ein Block; gegriffen fährt sie über die anderen), je Sitz
## die KONTAKTLEISTE - ein BETT mit schwachem Lichtgrund in einer Epoxid-WAND mit Goldrand und
## Eck-LEDs -, in der der Würfel SITZT; ruht er, schießen je Wandseite drei FEDERKONTAKTE an
## seine Seiten, und die Innenlippe der Wand (der SPALT) leuchtet. Bett und LEDs tragen die Farbe des Sitz-Zustands. Hinter
## der letzten Zeile ebenso viele LEERE Lamellen. Kind des Pool-Trays: er sinkt, rückt vor und
## steigt mit ihm. Ursprung = Tray-Ursprung, x Bild-oben, z Bild-rechts, y = 0 die Fläche.

enum { LEER, DA, NAECHSTER, GEWAEHLT, ERSATZ, LABOR }

## Die Kontakte schnappen sichtbar zu oder auf (nie beim harten Setzen).
signal latch_moved(seat_index: int, shut: bool)
## Eine Schale hat ihre Lage geändert (die Würfel folgen im selben Bild).
signal row_posed(row: int, pose: Vector2)

const PITCH := DiceTrayView.SPACING.x
const LAMELLA_DEPTH := 2.8
## Luft zwischen Lamelle und Lochkante (je Seite).
const LAMELLA_AIR := 0.03
const PLATE_BOTTOM := 0.004
const PLATE_TOP := 0.07
const LIP_WIDTH := 0.08
const LIP_TOP := 0.15
## Die gegriffene Schale fährt so hoch, daß sie über jeder sitzenden Reihe (Würfel bis 2,014) kreuzt.
const CARRY_HEIGHT := 2.2
## Beim Tausch steigt sie darüber, damit die verdrängte unter ihr heimfahren kann.
const OVER_HEIGHT := 4.4
const CARRY_RISE_TIME := 0.14
const CARRY_SLIDE_TIME := 0.14
## Der Tausch als Zeitplan: je Schritt (Beginn, Dauer) in Sekunden.
const SWAP_HIGH := Vector2(0.0, 0.14)
const SWAP_RISE := Vector2(0.1, 0.14)
const SWAP_MOVE := Vector2(0.24, 0.24)
const SWAP_DOWN := Vector2(0.48, 0.14)
const SWAP_SINK := Vector2(0.52, 0.2)
const SWAP_TIME := 0.72
## Die Würfelseite liegt bei DIE_HALF um die Sitzmitte (Kante 1,92).
const DIE_HALF := DiceTrayView.DIE_SCALE * DieBuilder.HALF_EXTENT
const BED_TOP := 0.09
## Der Würfel steht so weit über dem Bett - Boden und Bett teilten sonst eine Ebene.
const SEAT_CLEAR := 0.004
## Die Sitzfläche, die das Tray des Vorrats tragen muß (DiceTrayView.seat_floor).
const SEAT_FLOOR := BED_TOP + SEAT_CLEAR
## Die WAND: innen WALL_IN, außen WALL_OUT (die Lippe der Lamelle beginnt bei 1,30).
const WALL_IN := 1.13
const WALL_OUT := 1.28
## Niedrig genug, daß die Federn von der Kamera aus über ihr zu sehen sind.
const WALL_TOP := 0.34
const RIM_HEIGHT := 0.02
## Das Bett füllt die Wand bis auf eine Fuge.
const BED_HALF := WALL_IN - 0.01
## Der Lichtgrund im Bett: ein schwacher Abglanz der Zustandsfarbe.
const BED_GLOW := 0.28
const LED_SIZE := 0.1
## Die Innenlippe leuchtet bei Kontakt, der Messingrand liegt außen daneben.
const LIP := 0.055
## Je Wandseite drei Federkontakte: zu reicht die Spitze an die Würfelseite, offen steckt die Feder in der Wand.
const PIN_OFFSETS: Array[float] = [-0.5, 0.0, 0.5]
const PIN_HEIGHT := SEAT_FLOOR + 0.15
const PIN_SIZE := 0.09
const PIN_FROM := DIE_HALF + 0.03
const PIN_TO := 1.155
const TIP_FROM := DIE_HALF + 0.006
const TIP_DEPTH := 0.05
const TIP_SIZE := 0.12
const PIN_TRAVEL := 0.115
const PIN_TIME := 0.14
const SIDES: Array[Vector2] = [Vector2(1.0, 0.0), Vector2(-1.0, 0.0), Vector2(0.0, 1.0), Vector2(0.0, -1.0)]
## Leere Lamellen zeigen sich erst, wenn ihr Überstand vor die Lochkante im Hohlraum bleibt.
const TRAVEL_EPS := 0.001

const PLATE := Color(0.13, 0.14, 0.16)
const EPOXY := Color(0.016, 0.018, 0.022)
## Messing, nicht Gold: Gold heißt am Vorrat GEWÄHLT bzw. NÄCHSTER.
const GOLD := Color(0.42, 0.32, 0.15)
const BED_DARK := Color(0.018, 0.02, 0.024)
const OFF := Color(0.07, 0.085, 0.1)

var rows := 0
var columns := 0
var _palette := {}
var _states: Array = []
var _muted := false
var _writes := 0
var _mat := {}
## Je Sitz: Bett, LEDs, Spalt-Licht, vier Kontakt-Leisten, ihre Spitzen, der Griff (0 offen, 1 zu).
var _beds: Array[MeshInstance3D] = []
var _leds: Array[MultiMeshInstance3D] = []
var _gaps: Array[MultiMeshInstance3D] = []
var _contacts: Array = []
var _tips: Array = []
var _held: Array[bool] = []
var _grip: Array[float] = []
var _grip_tweens := {}
var _lamellae: Array[Node3D] = []
var _travel := Vector2(0.0, -1.0)
## Je Schale ihre Lage gegen den Sitz (x längs der Reihen, y Hub).
var _pose: Array[Vector2] = []
var _carry_row := -1
var _carry_over := -1
var _motion: Tween
var _swapping := false

## Baut neu, wenn sich das Raster geändert hat (ensure_capacity läßt die Spalten wachsen).
func build(tray_rows: int, tray_columns: int) -> void:
	if tray_rows == rows and tray_columns == columns and not _lamellae.is_empty():
		return
	rows = tray_rows
	columns = tray_columns
	for child in get_children():
		remove_child(child)
		child.queue_free()
	_beds.clear()
	_leds.clear()
	_gaps.clear()
	_contacts.clear()
	_tips.clear()
	_held.clear()
	_grip.clear()
	for tween: Tween in _grip_tweens.values():
		tween.kill()
	_grip_tweens.clear()
	_stop_motion()
	_pose.clear()
	_carry_row = -1
	_carry_over = -1
	_lamellae.clear()
	_build_materials()
	for r in rows * 2:
		_build_lamella(r)
	_states.clear()
	_write()
	_place_travel()

func key() -> String:
	return "%dx%d" % [rows, columns]

## Die Farbe je Zustand (gemeldet von scene_root aus den vorhandenen Konstanten).
func set_palette(palette: Dictionary) -> void:
	if palette == _palette:
		return
	_palette = palette.duplicate()
	_build_materials()
	_write()

## Der EINE Schreiber: je Sitz ein Zustand. Nur der Wechsel schreibt; gebaut wird nichts.
func seat(states: Array, hard := false) -> void:
	if states == _states and not hard:
		return
	_states = states.duplicate()
	_write()

## Der EINE Schreiber der Kontakte: je Sitz, ob ein Würfel in der Fassung RUHT. Endzustand zuerst,
## die Federn schnappen nach; hard setzt sie.
func set_held(held: Array, hard := false) -> void:
	for i in _contacts.size():
		var want: bool = i < held.size() and bool(held[i])
		if want == _held[i] and not hard:
			continue
		_held[i] = want
		if _grip_tweens.has(i):
			(_grip_tweens[i] as Tween).kill()
			_grip_tweens.erase(i)
		var to := 1.0 if want else 0.0
		if hard or not is_inside_tree() or not is_visible_in_tree():
			_set_grip(to, i)
			continue
		var tween := create_tween()
		tween.tween_method(_set_grip.bind(i), _grip[i], to, PIN_TIME) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_grip_tweens[i] = tween
		latch_moved.emit(i, want)

## Der EINE Schreiber des Griffs: Schale row schwebt über Reihe over (-1 = keine gegriffen).
## Hinauf geht sie erst hoch, dann quer; heim erst quer, dann hinab.
func carry(row: int, over: int, hard := false) -> void:
	if row < 0 or row >= rows:
		row = -1
	if over < 0 or over >= rows:
		over = row
	if row == _carry_row and over == _carry_over and not hard:
		return
	var was := _carry_row
	_carry_row = row
	_carry_over = over
	_stop_motion()
	if hard or not is_inside_tree() or not is_visible_in_tree():
		_zero_poses()
		if row >= 0:
			_set_pose(Vector2(_row_x(over) - _row_x(row), CARRY_HEIGHT), row)
		return
	if was >= 0 and was != row:
		_glide(was, Vector2.ZERO)
	if row >= 0:
		_glide(row, Vector2(_row_x(over) - _row_x(row), CARRY_HEIGHT))

## Die Schalen a und b sind getauscht (gebucht ist schon): a trägt jetzt, was unter der
## gegriffenen lag, b die gegriffene. Der Weg: die gegriffene steigt über alles, die
## verdrängte hebt sich, fährt unter ihr heim und setzt sich, dann sinkt die gegriffene.
func swap_rows(a: int, b: int, hard := false) -> void:
	if a < 0 or b < 0 or a >= rows or b >= rows or a == b:
		return
	var start_b := Vector2(_row_x(a) + _pose[a].x - _row_x(b), _pose[a].y)
	var start_a := Vector2(_row_x(b) + _pose[b].x - _row_x(a), _pose[b].y)
	_carry_row = -1
	_carry_over = -1
	_stop_motion()
	_zero_poses()
	if hard or not is_inside_tree() or not is_visible_in_tree():
		return
	_swap_step(0.0, a, b, start_a, start_b)
	_motion = create_tween()
	_swapping = true
	_motion.tween_method(_swap_step.bind(a, b, start_a, start_b), 0.0, SWAP_TIME, SWAP_TIME)

## Die Lage einer Schale gegen ihren Sitz: x längs der Reihen (Welt), y der Hub.
func row_pose(row: int) -> Vector2:
	return _pose[row] if row >= 0 and row < _pose.size() else Vector2.ZERO

func carried_row() -> int:
	return _carry_row

## Fährt gerade eine Schale (Griff, Heimweg oder Tausch)?
func moving() -> bool:
	return _motion != null and _motion.is_valid() and _motion.is_running()

## Läuft der Tausch noch (dann nimmt keine Schale einen neuen Griff an)?
func swapping() -> bool:
	return _swapping and moving()

## Irgendeine Schale steht nicht auf ihrem Sitz.
func rows_moved() -> bool:
	if _carry_row >= 0 or moving():
		return true
	for pose in _pose:
		if not pose.is_zero_approx():
			return true
	return false

## Der harte Weg: jede Schale auf ihren Sitz, kein Griff.
func settle_rows_hard() -> void:
	_carry_row = -1
	_carry_over = -1
	_stop_motion()
	_zero_poses()

## Die Lagen des Tauschs zur Zeit t (rein): (a, b) je als (x, Hub).
static func swap_poses(t: float, start_a: Vector2, start_b: Vector2) -> Array[Vector2]:
	var high := _ease((t - SWAP_HIGH.x) / SWAP_HIGH.y)
	var rise := _ease((t - SWAP_RISE.x) / SWAP_RISE.y)
	var move := _ease((t - SWAP_MOVE.x) / SWAP_MOVE.y)
	var down := _ease((t - SWAP_DOWN.x) / SWAP_DOWN.y)
	var sink := _ease((t - SWAP_SINK.x) / SWAP_SINK.y)
	var b_x := lerpf(start_b.x, 0.0, move)
	var b_y := lerpf(lerpf(start_b.y, OVER_HEIGHT, high), 0.0, sink)
	var a_x := lerpf(start_a.x, 0.0, move)
	var a_y := lerpf(lerpf(start_a.y, CARRY_HEIGHT, rise), 0.0, down)
	return [Vector2(a_x, a_y), Vector2(b_x, b_y)]

static func _ease(share: float) -> float:
	var s := clampf(share, 0.0, 1.0)
	return s * s * (3.0 - 2.0 * s)

func _swap_step(t: float, a: int, b: int, start_a: Vector2, start_b: Vector2) -> void:
	var poses := swap_poses(t, start_a, start_b)
	_set_pose(poses[0], a)
	_set_pose(poses[1], b)

## Eine Schale auf ihr Ziel: steigen vor quer, quer vor sinken.
func _glide(row: int, to: Vector2) -> void:
	var from := _pose[row]
	if from.is_equal_approx(to):
		return
	var tween := _motion if moving() else create_tween()
	_motion = tween
	tween.set_parallel(false)
	var at := from
	if to.y > at.y and not is_equal_approx(to.x, at.x):
		tween.tween_method(_set_pose.bind(row), at, Vector2(at.x, to.y), CARRY_RISE_TIME) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		at = Vector2(at.x, to.y)
	if not is_equal_approx(to.x, at.x):
		var time := CARRY_SLIDE_TIME * clampf(absf(to.x - at.x) / PITCH, 1.0, 2.0)
		tween.tween_method(_set_pose.bind(row), at, Vector2(to.x, at.y), time) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		at = Vector2(to.x, at.y)
	if not is_equal_approx(to.y, at.y):
		tween.tween_method(_set_pose.bind(row), at, to, CARRY_RISE_TIME) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

func _stop_motion() -> void:
	if _motion != null:
		_motion.kill()
	_motion = null
	_swapping = false

func _zero_poses() -> void:
	for r in _pose.size():
		_set_pose(Vector2.ZERO, r)

func _set_pose(pose: Vector2, row: int) -> void:
	if row >= _pose.size():
		return
	_pose[row] = pose
	_lamellae[row].position = Vector3(_row_x(row) + pose.x, pose.y, 0.0)
	row_posed.emit(row, pose)

func held(seat_index: int) -> bool:
	return _held[seat_index]

func grip(seat_index: int) -> float:
	return _grip[seat_index]

## Die Leiste einer Wandseite (Federn und Spitzen fahren mit ihr).
func contact(seat_index: int, side: int) -> Node3D:
	return _contacts[seat_index][side]

func tips(seat_index: int, side: int) -> MultiMeshInstance3D:
	return _tips[seat_index][side]

func gap_light(seat_index: int) -> MultiMeshInstance3D:
	return _gaps[seat_index]

func led(seat_index: int) -> MultiMeshInstance3D:
	return _leds[seat_index]

## Wie weit die Leiste einer Seite beim Griff share nach außen steht (0 bei zu).
static func contact_offset(side: int, share: float) -> Vector3:
	var dir := SIDES[side]
	var back := PIN_TRAVEL * (1.0 - share)
	return Vector3(dir.x * back, 0.0, dir.y * back)

## Stumm, solange das Raster liegt: Lichtgrund, LEDs und Spalt dunkel.
func set_muted(muted: bool) -> void:
	if muted == _muted:
		return
	_muted = muted
	_write()

func muted() -> bool:
	return _muted

func writes() -> int:
	return _writes

## Der gefahrene Träger-Stand in Reihen (auch zwischen zwei Reihen): eine Reihe, die ganz vor der
## Mündung ist, ist fort; eine leere Lamelle zeigt sich erst, wenn ihr Überstand hinter der
## Lochkante noch im vorderen Hohlraum liegt (front_span; < 0 = unbegrenzt).
func set_travel(shift: float, front_span: float) -> void:
	var at := Vector2(shift, front_span)
	if at.is_equal_approx(_travel):
		return
	_travel = at
	_place_travel()

static func lamella_shown(index: int, row_count: int, shift: float, front_span: float) -> bool:
	if index < row_count:
		# Reihe index ist ganz über die Mündung, sobald ihre Innenkante die Lochkante passiert.
		return (shift - float(index)) * PITCH < (PITCH + LAMELLA_DEPTH) * 0.5 - TRAVEL_EPS
	var spare := index - row_count
	if shift <= float(spare) + TRAVEL_EPS:
		return false
	if front_span < 0.0:
		return true
	var reach := (float(spare) + 1.0 - shift) * PITCH + (LAMELLA_DEPTH - PITCH) * 0.5
	return reach <= front_span + TRAVEL_EPS

func lamella_count() -> int:
	return _lamellae.size()

func lamella(index: int) -> Node3D:
	return _lamellae[index]

func bed(seat_index: int) -> MeshInstance3D:
	return _beds[seat_index]

func state_color(state: int) -> Color:
	return _palette.get(state, OFF) if state != LEER else OFF

func bed_color(state: int) -> Color:
	return BED_DARK if state == LEER else state_color(state) * BED_GLOW

## Die reine Zustands-Rechnung, ohne scene_root. shown: je Sitz, ob er einen Würfel zeigt;
## marks: Sitz -> GEWAEHLT/ERSATZ/LABOR; live: die Runde läuft (der Vorrat ist Träger);
## shift: die gefahrenen Träger-Reihen. Rückgabe: seats (je Sitz), count, next_seat,
## next_row (die Reihe der Fassung, also um shift versetzt), next_col, lamps (je Reihe der
## Fassung: NAECHSTER, DA oder LEER), cells (je Reihe der Fassung und Spalte der Sitz-Zustand),
## cols (je Spalte der ranghöchste Zustand).
static func feeder_state(row_count: int, column_count: int, shown: Array, marks: Dictionary,
		live: bool, shift: int) -> Dictionary:
	var size := row_count * column_count
	var seats: Array[int] = []
	var count := 0
	var next := -1
	for i in size:
		var has: bool = i < shown.size() and bool(shown[i])
		if has:
			count += 1
			if live and next < 0:
				next = i
		seats.append(DA if has else LEER)
	if next >= 0:
		seats[next] = NAECHSTER
	for key in marks:
		var i := int(key)
		if i >= 0 and i < size:
			var state := int(marks[key])
			if _rank(state) > _rank(seats[i]):
				seats[i] = state
	var lamps: Array[int] = []
	for p in row_count:
		var r := p + shift
		var lamp := LEER
		for c in column_count:
			var i := r * column_count + c
			if r < row_count and i < size and seats[i] != LEER:
				lamp = DA
		lamps.append(lamp)
	var next_row := -1
	var next_col := -1
	if next >= 0:
		next_row = next / maxi(column_count, 1) - shift
		next_col = next % maxi(column_count, 1)
		if next_row >= 0 and next_row < row_count:
			lamps[next_row] = NAECHSTER
		else:
			next_row = -1
	var cells: Array[int] = []
	var cols: Array[int] = []
	cols.resize(column_count)
	cols.fill(LEER)
	for p in row_count:
		for c in column_count:
			var i := (p + shift) * column_count + c
			var cell := seats[i] if p + shift < row_count and i < size else LEER
			cells.append(cell)
			if _rank(cell) > _rank(cols[c]):
				cols[c] = cell
	return {"seats": seats, "count": count, "next_seat": next, "next_row": next_row,
		"next_col": next_col, "lamps": lamps, "cells": cells, "cols": cols}

static func _rank(state: int) -> int:
	return [0, 1, 2, 3, 5, 4][state]

# --- Bau ----------------------------------------------------------------------------------

func _build_materials() -> void:
	var plate: Material = _mat.get("plate")
	var steel: Material = _mat.get("steel")
	_mat = {
		"plate": plate if plate != null else MagazinTrayDress.lacquer(),
		"steel": steel if steel != null else StationParts.steel(ChipFrameView.STEEL, 0.4),
		"epoxy": _mat.get("epoxy", StationParts.lit(EPOXY)),
		"gold": _mat.get("gold", StationParts.steel(GOLD, 0.3)),
	}
	for state in [LEER, DA, NAECHSTER, GEWAEHLT, ERSATZ, LABOR]:
		_mat[state] = StationParts.lit(state_color(state))
		_mat["bed%d" % state] = StationParts.lit(bed_color(state))

func _row_x(r: int) -> float:
	return ((float(rows) - 1.0) * 0.5 - float(r)) * PITCH

func _col_z(c: int) -> float:
	return (float(c) - (float(columns) - 1.0) * 0.5) * PITCH

func _build_lamella(r: int) -> void:
	var node := Node3D.new()
	node.name = "Lamelle%d" % r
	node.position = Vector3(_row_x(r), 0.0, 0.0)
	add_child(node)
	_lamellae.append(node)
	var real := r < rows
	if real:
		_pose.append(Vector2.ZERO)
	var width := float(columns) * PITCH - LAMELLA_AIR * 2.0
	StationParts.box(node, "Platte", Vector3(LAMELLA_DEPTH, PLATE_TOP - PLATE_BOTTOM, width),
		Vector3(0.0, (PLATE_TOP + PLATE_BOTTOM) * 0.5, 0.0), _mat["plate"])
	for side: float in [-1.0, 1.0]:
		StationParts.box(node, "Lippe%s" % ("Vorn" if side < 0.0 else "Hinten"),
			Vector3(LIP_WIDTH, LIP_TOP - PLATE_TOP, width - 0.12),
			Vector3(side * (LAMELLA_DEPTH * 0.5 - 0.06), (LIP_TOP + PLATE_TOP) * 0.5, 0.0), _mat["gold"])
	var walls: Array[Transform3D] = []
	var rims: Array[Transform3D] = []
	for c in columns:
		var z := _col_z(c)
		var bed_node := StationParts.box(node, "Bett%d" % c, Vector3(BED_HALF * 2.0, BED_TOP - PLATE_TOP,
			BED_HALF * 2.0), Vector3(0.0, (BED_TOP + PLATE_TOP) * 0.5, z), _mat["bed%d" % LEER])
		walls.append_array(StationParts.frame_boxes(Vector2(0.0, z), Vector2.ONE * WALL_OUT * 2.0,
			Vector2.ONE * WALL_IN * 2.0, (WALL_TOP + PLATE_TOP) * 0.5, WALL_TOP - PLATE_TOP))
		rims.append_array(StationParts.frame_boxes(Vector2(0.0, z), Vector2.ONE * (WALL_OUT * 2.0 - 0.02),
			Vector2.ONE * (WALL_IN + LIP + 0.01) * 2.0, WALL_TOP + 0.002 + RIM_HEIGHT * 0.5, RIM_HEIGHT))
		if not real:
			continue
		_beds.append(bed_node)
		var corner := WALL_OUT - LED_SIZE
		var leds: Array[Transform3D] = []
		for sx: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]:
				leds.append(StationParts.cube(Vector3(LED_SIZE, 0.03, LED_SIZE),
					Vector3(sx * corner, WALL_TOP + 0.004 + RIM_HEIGHT + 0.015, z + sz * corner)))
		_leds.append(_swarm(node, "Lampen%d" % c, leds, _mat[LEER]))
		var gap := _swarm(node, "Spalt%d" % c, StationParts.frame_boxes(Vector2(0.0, z),
			Vector2.ONE * (WALL_IN + LIP) * 2.0, Vector2.ONE * (WALL_IN * 2.0 + 0.004),
			WALL_TOP + 0.002 + RIM_HEIGHT * 0.5, RIM_HEIGHT), _mat[DA])
		gap.visible = false
		_gaps.append(gap)
		var contacts: Array[Node3D] = []
		var heads: Array[MultiMeshInstance3D] = []
		for side in SIDES.size():
			var dir := SIDES[side]
			var holder := Node3D.new()
			holder.name = "Kontakt%d_%d" % [c, side]
			holder.position = Vector3(0.0, 0.0, z) + contact_offset(side, 0.0)
			node.add_child(holder)
			var pins: Array[Transform3D] = []
			var tops: Array[Transform3D] = []
			for along in PIN_OFFSETS:
				pins.append(_radial(dir, along, (PIN_FROM + PIN_TO) * 0.5, PIN_TO - PIN_FROM, PIN_SIZE))
				tops.append(_radial(dir, along, TIP_FROM + TIP_DEPTH * 0.5, TIP_DEPTH, TIP_SIZE))
			_swarm(holder, "Federn", pins, _mat["steel"])
			heads.append(_swarm(holder, "Spitzen", tops, _mat["gold"]))
			contacts.append(holder)
		_contacts.append(contacts)
		_tips.append(heads)
		_held.append(false)
		_grip.append(0.0)
	_swarm(node, "Wand", walls, _mat["epoxy"])
	_swarm(node, "Goldrand", rims, _mat["gold"])

## Ein Quader längs dir: radial um at, depth tief, quer und hoch je wide.
static func _radial(dir: Vector2, along: float, at: float, depth: float, wide: float) -> Transform3D:
	var size := Vector3(depth, wide, wide) if dir.x != 0.0 else Vector3(wide, wide, depth)
	var center := Vector3(dir.x * at, PIN_HEIGHT, along) if dir.x != 0.0 else Vector3(along, PIN_HEIGHT, dir.y * at)
	return StationParts.cube(size, center)

# --- Zustand ------------------------------------------------------------------------------

func _write() -> void:
	if _beds.is_empty():
		return
	_writes += 1
	for i in _beds.size():
		_apply_seat(i)

## Bett und LEDs nach dem Zustand, Spalt und Spitzen nach Zustand UND Griff.
func _apply_seat(i: int) -> void:
	var state: int = LEER if _muted or i >= _states.size() else int(_states[i])
	_beds[i].material_override = _mat["bed%d" % state]
	_leds[i].material_override = _mat[state]
	var shut := _grip[i] > 0.95 and not _muted
	_gaps[i].visible = shut
	_gaps[i].material_override = _mat[state if state != LEER else DA]
	for side in SIDES.size():
		(_tips[i][side] as MultiMeshInstance3D).material_override = _mat[state] if shut and state != LEER \
			else _mat["gold"]

func _set_grip(share: float, seat_index: int) -> void:
	if seat_index >= _contacts.size():
		return
	_grip[seat_index] = share
	var z := _col_z(seat_index % columns)
	for side in SIDES.size():
		(_contacts[seat_index][side] as Node3D).position = Vector3(0.0, 0.0, z) + contact_offset(side, share)
	_apply_seat(seat_index)

func _place_travel() -> void:
	for r in _lamellae.size():
		_lamellae[r].visible = lamella_shown(r, rows, _travel.x, _travel.y)

## Ein Schwarm, der seine Quader auch als Meta "boxes" trägt (der Kopflos-Renderer liest sie nicht zurück).
func _swarm(host: Node3D, part: String, boxes: Array[Transform3D], material: Material) -> MultiMeshInstance3D:
	var node := StationParts.swarm(host, part, boxes, material)
	node.set_meta("boxes", boxes)
	return node
