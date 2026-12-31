class_name StampStoreBody
extends Node3D
## Der Körper des STEMPELLAGERS: die SPEICHERBANK (Plan docs/plan_stempel_riegel.md, 2.4). Ein
## flaches Lack-Pult, je Platz vorn ein FENSTER (Mini-Form links, Wert rechts) und dahinter das
## MAUL eines schrägen Schlitzes; die Riegel (StampStick, gestellt von scene_root) stecken STORE_TILT
## geneigt bis auf ihr Ende darin. Unter dem Zeiger fährt ein Riegel heraus. Gebaut aus dem
## gemeldeten Display-Rechteck (StampStoreView), geschrieben nur über seat().

const TOP := 0.4
## So tief ist die Tasche eines Schlitzes ins Pult eingelassen.
const POCKET := 0.3
const EDGE_H := 0.03
const WINDOW_H := 0.01
const MAW_H := 0.012
const ROW_LINE := 0.04
const STORE_TILT := deg_to_rad(60.0)
## So viel schaut ein gelagerter Riegel heraus; unter dem Zeiger fährt er so weit heraus.
const OUT_REST := 0.7
const OUT_PEEK := 3.0
const OUT_RATE := 12.0
## Das Fenster: Feld der Mini-Form (quer × hoch, auf ihren Umriß zugeschnitten, Teilung höchstens
## MINI_CAP), Abstand von Form und Wert zur Mitte, Schrift.
const MINI_BOX := Vector2(0.86, 0.84)
const MINI_CAP := 0.42
const MINI_SHARE := 0.85
const MINI_OFFSET := 0.5
const VALUE_H := 0.46
## Unter dem Wert je Ladung ein Punkt, verbrauchte dunkel; am Riegel sieht man sie von oben nicht.
const PIP_R := 0.085
const PIP_PITCH := 0.26
const PIP_DROP := -0.35
const PIP_OFF := Color(0.11, 0.12, 0.16)
const AWAY_DIM := 0.35
const RARITY_H := 0.03
## Die Ampulle einer Essenz im Fenster; im Lager strömt sie gedämpft.
const VIAL_LEN := 1.9
const VIAL_HALF := Vector2(0.38, 0.16)
const VIAL_SIGN := 0.74
const VIAL_GAIN := 0.75

## Der Rahmen um den Platz, auf dem die gewählte Option landen wird.
const TARGET_RIM := 0.1
const TARGET_H := 0.05

const SCREEN_COLOR := Color(0.012, 0.016, 0.026)
const MAW_COLOR := Color(0.004, 0.005, 0.007)
const POCKET_WALL := Color(0.2, 0.22, 0.27)
const ROW_COLOR := Color(0.32, 0.36, 0.44)
## Eine leere Reihe tritt zurück: mattes Metall, kaum Licht.
const QUIET_STEEL := Color(0.075, 0.082, 0.1)
const QUIET_ROW := Color(0.06, 0.07, 0.09)

var _built_key := ""
var _to_world := Callable()
var _store_px := Rect2()
var _cell := 72.0
var _rows := StampStoreView.ROWS
var _cols := StampStoreView.COLS
var _windows: Array[Node3D] = []
## Je Reihe ihr Metall [Fensterrand, Maulrand, Licht] und ob sie leuchtet.
var _rails: Array = []
var _lit_rows: Array[bool] = []
var _slot_keys: Array = []
var _out: Array[float] = []
var _want: Array[float] = []
var _writes := 0
var _target: Node3D
var _target_key := ""

## store: das Lager-Rechteck (Display-px), cell die Brettzelle in px; to_world(px) -> Weltpunkt auf
## dem Tisch; rows × cols Plätze (der Verschmelzer hat eine Reihe). Nur ein neuer Grundriß baut.
func setup(store: Rect2, cell: float, to_world: Callable, rows := StampStoreView.ROWS, cols := StampStoreView.COLS) -> void:
	var key := var_to_str([store, cell])
	if key == _built_key:
		return
	_built_key = key
	_store_px = store
	_cell = cell
	_rows = rows
	_cols = cols
	_to_world = to_world
	for child in get_children():
		child.free()
	_windows.clear()
	_rails.clear()
	_lit_rows.clear()
	_slot_keys.clear()
	_out.clear()
	_want.clear()
	if store.size.x <= 0.0:
		return
	var w := _world_rect(store)
	var c := w.get_center()
	var base := TOP - POCKET
	StationParts.box(self, "Pult", Vector3(w.size.x, base, w.size.y), Vector3(c.x, base * 0.5, c.y),
		DrumView.lacquer())
	StationParts.swarm(self, "Pultdecke", _deck_boxes(w), DrumView.lacquer())
	StationParts.swarm(self, "Pultkante", StationParts.frame_boxes(c, w.size, w.size - Vector2.ONE * 0.1,
		TOP + EDGE_H * 0.5, EDGE_H), StationParts.steel())
	var screens: Array[Transform3D] = []
	var maws: Array[Transform3D] = []
	var walls: Array[Transform3D] = []
	for row in _rows:
		var rims: Array[Transform3D] = []
		var maw_rims: Array[Transform3D] = []
		var a := _world_rect(StampStoreView.slot_rect_in(store, cell, row, 0))
		var b := _world_rect(StampStoreView.slot_rect_in(store, cell, row, _cols - 1))
		var span := a.merge(b)
		# Die Reihen-Lichtlinie an der Vorderkante der Reihe (Welt −X).
		var line := StationParts.cube(Vector3(ROW_LINE, 0.01, span.size.y - 0.4),
			Vector3(span.position.x + 0.05, TOP + 0.005, span.get_center().y))
		for col in _cols:
			var win := _world_rect(StampStoreView.window_rect_in(store, cell, row, col))
			var wc := win.get_center()
			screens.append(StationParts.cube(Vector3(win.size.x, WINDOW_H, win.size.y), Vector3(wc.x, TOP + WINDOW_H * 0.5, wc.y)))
			rims.append_array(StationParts.frame_boxes(wc, win.size + Vector2.ONE * 0.04, win.size, TOP + 0.013, 0.006))
			var maw := _world_rect(StampStoreView.maw_rect_in(store, cell, row, col))
			var mc := maw.get_center()
			maws.append(StationParts.cube(Vector3(maw.size.x, MAW_H, maw.size.y), Vector3(mc.x, base + MAW_H * 0.5, mc.y)))
			walls.append_array(StationParts.frame_boxes(mc, maw.size, maw.size - Vector2.ONE * 0.05,
				base + POCKET * 0.5, POCKET - 0.004))
			maw_rims.append_array(StationParts.frame_boxes(mc, maw.size + Vector2.ONE * 0.08, maw.size, TOP + 0.01, 0.02))
			var holder := Node3D.new()
			holder.name = "Fenster%d_%d" % [row, col]
			holder.position = Vector3(wc.x, TOP + WINDOW_H + 0.002, wc.y)
			add_child(holder)
			_windows.append(holder)
			_slot_keys.append(null)
			_out.append(OUT_REST)
			_want.append(OUT_REST)
		_rails.append([StationParts.swarm(self, "Fensterrand%d" % row, rims, StationParts.steel()),
			StationParts.swarm(self, "Maulrand%d" % row, maw_rims, StationParts.steel()),
			StationParts.swarm(self, "Reihenlicht%d" % row, [line] as Array[Transform3D], StationParts.lit(ROW_COLOR))])
		_lit_rows.append(true)
	StationParts.swarm(self, "Schirme", screens, StationParts.lit(SCREEN_COLOR))
	StationParts.swarm(self, "Maeuler", maws, StationParts.lit(MAW_COLOR))
	StationParts.swarm(self, "Taschenwand", walls, StationParts.steel(POCKET_WALL))
	set_process(false)

## Die Decke des Pults: volle Streifen zwischen den Reihen, in der Maul-Zeile nur die Stege.
func _deck_boxes(w: Rect2) -> Array[Transform3D]:
	var out: Array[Transform3D] = []
	var y := TOP - POCKET * 0.5
	var bands: Array = []
	for row in _rows:
		var gaps: Array = []
		var band := Rect2()
		for col in _cols:
			var maw := _world_rect(StampStoreView.maw_rect_in(_store_px, _cell, row, col))
			band = maw if col == 0 else band.merge(maw)
			gaps.append(Vector2(maw.position.y, maw.end.y))
		gaps.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.x < b.x)
		bands.append([band.position.x, band.end.x, gaps])
	bands.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var x := w.position.x
	for band: Array in bands:
		_deck_strip(out, x, band[0], w.position.y, w.end.y, y)
		var z := w.position.y
		for gap: Vector2 in band[2]:
			_deck_strip(out, band[0], band[1], z, gap.x, y)
			z = gap.y
		_deck_strip(out, band[0], band[1], z, w.end.y, y)
		x = band[1]
	_deck_strip(out, x, w.end.x, w.position.y, w.end.y, y)
	return out

func _deck_strip(out: Array[Transform3D], x0: float, x1: float, z0: float, z1: float, y: float) -> void:
	if x1 - x0 > 0.001 and z1 - z0 > 0.001:
		out.append(StationParts.cube(Vector3(x1 - x0, POCKET, z1 - z0), Vector3((x0 + x1) * 0.5, y, (z0 + z1) * 0.5)))

func _world_rect(rect: Rect2) -> Rect2:
	var a: Vector3 = _to_world.call(rect.position)
	var b: Vector3 = _to_world.call(rect.end)
	var lo := Vector2(minf(a.x, b.x), minf(a.z, b.z))
	var hi := Vector2(maxf(a.x, b.x), maxf(a.z, b.z))
	return Rect2(lo, hi - lo)

func built() -> bool:
	return not _windows.is_empty()

func slot_count() -> int:
	return _windows.size()

## Die Mitte des Mauls auf der Pult-Oberseite (Welt).
func slot_point(row: int, col: int) -> Vector3:
	if not built():
		return Vector3.ZERO
	var maw := _world_rect(StampStoreView.maw_rect_in(_store_px, _cell, row, col))
	return Vector3(maw.get_center().x, TOP, maw.get_center().y)

## Die Lage eines Riegels in Platz (row, col), der out Welt weit herausschaut.
func slot_pose(row: int, col: int, out: float) -> Transform3D:
	var b := StampStick.basis_stored(STORE_TILT)
	# Die Mitte der Dicke geht durch das Maul.
	var at := slot_point(row, col) - b * Vector3(0.0, StampStick.THICK * 0.5, 0.0)
	return Transform3D(b, StampStick.origin_for_end(at + b * Vector3(out, 0.0, 0.0), b))

## Die Clip-Ebene eines gelagerten Riegels: unter dem Taschenboden ist er fort.
func clip_plane() -> Plane:
	return Plane(Vector3.DOWN, -(TOP - POCKET))

## So weit schaut der Riegel in (row, col) gerade heraus.
func slot_out(row: int, col: int) -> float:
	var i := row * _cols + col
	return _out[i] if i >= 0 and i < _out.size() else OUT_REST

## state: {slots: [ROWS × COLS StampStoreView.slot_state], awake: leuchtet auch leer}. Der EINE Schreiber: Fenster nur bei
## Wechsel, der überfahrene Platz fährt heraus (Ziel sofort, die Fahrt folgt; hard = sofort).
func seat(state: Dictionary, hard := false) -> void:
	if not built():
		return
	var slots: Array = state.get("slots", [])
	var moving := false
	_light_rows(slots, bool(state.get("awake", false)), hard)
	for i in _windows.size():
		var want: Dictionary = slots[i] if i < slots.size() else {}
		var key := var_to_str([want.get("uid", 0), want.get("cells", []), want.get("level", 1), want.get("word", ""),
			want.get("tint", Color.BLACK), want.get("rarity", Color.BLACK), want.get("away", false), want.get("essence", ""),
			String(want.get("essence", "")) != "" and bool(want.get("hover", false)), want.get("charges", 0), want.get("charges_max", 0)])
		if key != _slot_keys[i] or hard:
			_slot_keys[i] = key
			_writes += 1
			_write_window(i, want)
		var peek := bool(want.get("hover", false)) and int(want.get("uid", 0)) != 0
		_want[i] = OUT_PEEK if peek else OUT_REST
		if hard:
			_out[i] = _want[i]
		moving = moving or not is_equal_approx(_out[i], _want[i])
	set_process(moving)

## Nur Reihen mit einem Stempel tragen helles Metall.
func _light_rows(slots: Array, awake: bool, hard: bool) -> void:
	for row in _rails.size():
		var lit := awake
		for col in _cols:
			var i := row * _cols + col
			lit = lit or (i < slots.size() and int((slots[i] as Dictionary).get("uid", 0)) != 0)
		if lit == _lit_rows[row] and not hard:
			continue
		_lit_rows[row] = lit
		for k in 2:
			(_rails[row][k] as GeometryInstance3D).material_override = StationParts.steel() if lit \
				else StationParts.steel(QUIET_STEEL)
		((_rails[row][2] as GeometryInstance3D).material_override as StandardMaterial3D).albedo_color = \
			ROW_COLOR if lit else QUIET_ROW

func row_lit(row: int) -> bool:
	return _lit_rows[row]

func _process(delta: float) -> void:
	var step := 1.0 - exp(-OUT_RATE * delta)
	var busy := false
	for i in _out.size():
		_out[i] = lerpf(_out[i], _want[i], step)
		if absf(_out[i] - _want[i]) < 0.005:
			_out[i] = _want[i]
		busy = busy or _out[i] != _want[i]
	set_process(busy)

## Rahmt den Platz, auf dem der nächste Stempel landet (row < 0 = keiner). Idempotent.
func mark_target(row: int, col := 0, tint := Color.WHITE) -> void:
	var key := "" if row < 0 or not built() else var_to_str([row, col, tint])
	if key == _target_key and (key == "" or is_instance_valid(_target)):
		return
	_target_key = key
	if is_instance_valid(_target):
		_target.free()
	_target = null
	if key == "":
		return
	var slot := _world_rect(StampStoreView.slot_rect_in(_store_px, _cell, row, col))
	_target = Node3D.new()
	_target.name = "Ziel"
	add_child(_target)
	StationParts.swarm(_target, "Saum", StationParts.frame_boxes(slot.get_center(), slot.size,
		slot.size - Vector2.ONE * TARGET_RIM * 2.0, TOP + TARGET_H * 0.5, TARGET_H),
		StationParts.lit(Color(tint.lerp(Color.WHITE, 0.25), 1.0)))

func target_marked() -> bool:
	return is_instance_valid(_target)

func settle_hard() -> void:
	for i in _out.size():
		_out[i] = _want[i]
	set_process(false)

func writes() -> int:
	return _writes

## Das Fenster eines Platzes: Mini-Form links, der EINE Wert rechts, davor die Seltenheit; leer bleibt es dunkel.
func _write_window(i: int, want: Dictionary) -> void:
	var host := _windows[i]
	for child in host.get_children():
		child.free()
	var uid := int(want.get("uid", 0))
	host.set_meta("uid", uid)
	host.set_meta("word", String(want.get("word", "")))
	if uid == 0:
		return
	var gain := AWAY_DIM if bool(want.get("away", false)) else 1.0
	var tint: Color = want.get("tint", Color.WHITE)
	if want.has("rarity"):
		var bar := _world_rect(StampStoreView.rarity_rect_in(_store_px, _cell, i / _cols, i % _cols))
		var mid := bar.get_center()
		StationParts.box(host, "Seltenheit", Vector3(bar.size.x, RARITY_H, bar.size.y),
			Vector3(mid.x, TOP + RARITY_H * 0.5, mid.y) - host.position, StationParts.lit(Color((want["rarity"] as Color) * gain, 1.0)))
	var essence := String(want.get("essence", ""))
	if essence != "":
		var vial := EssenceVial.lying(host, VIAL_LEN, VIAL_HALF, Vector3.ZERO, VIAL_SIGN)
		EssenceVial.seat(vial, String(want.get("word", "")), tint, EssenceVial.rarity_of(essence), 1.0,
			gain * (1.0 if bool(want.get("hover", false)) else VIAL_GAIN))
		return
	var cells: Array = want.get("cells", [])
	write_mini(host, cells, Vector3(0.0, 0.0, -MINI_OFFSET), tint * gain, int(want.get("level", 1)))
	var pips := int(want.get("charges_max", 0))
	for k in pips:
		StationParts.cyl(host, "Ladung%d" % k, PIP_R, 0.01, Vector3(PIP_DROP, 0.006,
			MINI_OFFSET + (float(k) - float(pips - 1) * 0.5) * PIP_PITCH),
			StationParts.lit(Color(tint.lerp(Color.WHITE, 0.5) * gain if k < int(want.get("charges", 0)) else PIP_OFF, 1.0)), 12)
	var label := StationParts.label(host, "Wert", String(want.get("word", "")), Vector3(0.1 if pips > 0 else 0.0, 0.004, MINI_OFFSET),
		VALUE_H, tint.lerp(Color.WHITE, 0.35) * gain)
	label.font = DieFaceDisplay.NUMBER_FONT

## Eine Mini-Form auf eine Fläche (oben = Welt +X, rechts = Welt +Z), um at zentriert, auf ihren
## Umriß zugeschnitten (MINI_BOX, MINI_CAP); höhere Stufen tragen ihre Terrassen.
static func write_mini(host: Node3D, cells: Array, at: Vector3, tint: Color, level := 1) -> void:
	var pitch := StampStick.fit_pitch(cells, MINI_BOX, MINI_CAP)
	var pixel := pitch * MINI_SHARE
	if cells.is_empty():
		return
	var low := Vector2(1e9, 1e9)
	var high := Vector2(-1e9, -1e9)
	for v: Vector2i in cells:
		low = low.min(Vector2(v))
		high = high.max(Vector2(v))
	var mid := (low + high) * 0.5
	var boxes: Array[Transform3D] = []
	var stacks: Array = []
	for v: Vector2i in cells:
		var d := Vector2(v) - mid
		var parts := StampStick.pixel_boxes(pixel, 0.006, at + Vector3(-d.y * pitch, 0.003, d.x * pitch), level)
		boxes.append(parts[0])
		stacks.append(parts[1])
	StationParts.swarm(host, "Form", boxes, StationParts.lit(Color(tint, 1.0)))
	StampStick.build_terraces(host, stacks, level, func(tier: int) -> Material:
		return StationParts.lit(Color(StampStick.terrace_tint(tint, tier, level), 1.0)))

## Was das Fenster i zeigt (für Tests): {uid, word}.
func window_state(i: int) -> Dictionary:
	if i < 0 or i >= _windows.size():
		return {}
	var host := _windows[i]
	return {"uid": int(host.get_meta("uid", 0)), "word": String(host.get_meta("word", "")),
		"parts": host.get_child_count()}
