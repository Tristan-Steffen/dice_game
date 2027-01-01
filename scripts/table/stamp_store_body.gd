class_name StampStoreBody
extends Node3D
## Der Körper EINES LAGERS (Plan docs/plan_werkstatt_kreuz.md): eine GRUBE im Tisch, darin das BAND mit zwei Reihen. Je
## Platz vorn ein FENSTER (Mini-Form links, Wert rechts) und dahinter das MAUL eines schrägen Schlitzes; die Riegel
## (StampStick, gestellt von scene_root) stecken STORE_TILT geneigt darin. Gezogen läuft das Band links und rechts UNTER
## den Tisch, darum liegt alles darauf unter null. Eine flache KERBE führt zum Platz im Block (StampBlockBody). Gebaut
## aus dem gemeldeten Display-Rechteck (StampStoreView), geschrieben nur über seat().

## Die Höhen: Oberseite des Pults (dort mißt der Zeiger), Tasche eines Schlitzes darunter, Boden der Grube.
const DESK := -0.8
const POCKET := 0.3
const FLOOR := -1.2
## Der Boden von Kerbe und Platz: darunter läuft das Band ungesehen durch.
const GROOVE := -0.1
const WALL := 0.12
const WINDOW_H := 0.01
const MAW_H := 0.012
const STORE_TILT := deg_to_rad(60.0)
## So viel schaut ein gelagerter Riegel heraus; unter dem Zeiger fährt er so weit heraus.
const OUT_REST := 0.7
const OUT_PEEK := 1.6
const OUT_RATE := 12.0
## Gesunken steckt ein Riegel, bevor er nach einer neuen Auswahl herausgleitet.
const OUT_SUNK := -0.5
## Das Fenster: Feld der Mini-Form (quer × hoch, auf ihren Umriß zugeschnitten, Teilung höchstens
## MINI_CAP), Abstand von Form und Wert zur Mitte, Schrift.
const MINI_BOX := Vector2(1.05, 1.08)
const MINI_CAP := 0.5
const MINI_SHARE := 0.85
const MINI_OFFSET := 0.6
const VALUE_H := 0.78
## Unter dem Wert je Ladung ein Punkt, verbrauchte dunkel; am Riegel sieht man sie von oben nicht.
const PIP_R := 0.1
const PIP_PITCH := 0.31
const PIP_DROP := -0.47
const PIP_OFF := Color(0.11, 0.12, 0.16)
const AWAY_DIM := 0.35
const RARITY_H := 0.03
## Die Ampulle einer Essenz im Fenster; im Lager strömt sie gedämpft.
const VIAL_LEN := 2.3
const VIAL_HALF := Vector2(0.5, 0.16)
const VIAL_SIGN := 0.86
## So weit rückt das Zeichen nach hinten, bis es mittig im Glas sitzt.
const VIAL_SIGN_BACK := 0.14
const VIAL_GAIN := 0.75
## Der Rahmen um den Platz, auf dem die gewählte Option landen wird.
const TARGET_RIM := 0.1
const TARGET_H := 0.05
## Der Farbton der Sorte: am Pult nur ein Hauch, am Boden und an den Wänden dunkel.
const DECK_SHARE := 0.11
const FLOOR_SHARE := 0.1
const NOTCH_SHARE := 0.26
const WALL_SHARE := 0.2
## Der Abschluß des Bands links und rechts, hinter dem schon die Wand liegt.
const BAND_END := 0.4
const KEY_H := 0.05
const KEY_TEXT := 0.66
const KEY_RIM := 0.08
## Eine nicht gewählte Taste: dunkel in ihrer Farbe; ohne Stempel fast aus.
const KEY_IDLE := 0.26
const KEY_EMPTY := 0.3
const HEAD_DARK := Color(0.02, 0.022, 0.03)
## Auf dunkleren Feldern steht die Schrift weiß.
const DARK_INK_FROM := 0.3
const CHOSEN := Color(1.15, 0.85, 0.22)
## Das DIMMEN eines Lagers, dessen Platz voll ist: ein Schleier über allem außer den Leisten der Seltenheit.
const VEIL := 0.5
const VEIL_Y := 0.95
const VEIL_PRIORITY := 20
## Das Schloß eines behaltenen Stempels, unten in der Mitte seines golden gerahmten Fensters.
const LOCK := Vector2(0.32, 0.44)
const LOCK_AT := -0.47
const LOCK_COLOR := Color(1.0, 0.8, 0.2)
const FRESH_COLOR := Color(1.0, 0.98, 0.85)
const FRESH_RIM := 0.09

const SCREEN_COLOR := Color(0.012, 0.016, 0.026)
const MAW_COLOR := Color(0.004, 0.005, 0.007)
const POCKET_WALL := Color(0.2, 0.22, 0.27)
## Eine leere Reihe tritt zurück: mattes Metall, kaum Licht.
const QUIET_STEEL := Color(0.075, 0.082, 0.1)

var _built_key := ""
var _to_world := Callable()
var _store_px := Rect2()
var _cell := 72.0
var _shelf := ""
## Was jede Spalte gleich trägt (Decke, Mäuler, Rahmen): es rückt nur um den Bruchteil einer Spalte.
var _rail: Node3D
## Je Halter: Fenster, geschriebener Stand, seine Spalte, Auszug und sein Ziel. Eine Spalte mehr als sichtbar; wer links
## hinausläuft, kommt rechts wieder herein.
var _windows: Array[Node3D] = []
var _keys: Array = []
var _cols: Array[int] = []
var _out: Array[float] = []
var _want: Array[float] = []
var _rims: Array = []
var _lit: Array[bool] = []
var _offset := 0.0
var _view: Variant = null
var _head: Node3D
var _head_key := ""
var _handle: Node3D
var _veil: Node3D
var _writes := 0
## Der zuletzt geschriebene Stand: dasselbe Dictionary heißt nichts Neues.
var _seen: Variant = null
var _target: Node3D
var _target_key := ""

## store: die Grube (Display-px), inlet der offene Platz im Block, cell die Würfelkante in px; to_world(px) -> Weltpunkt
## auf dem Tisch. Nur ein neuer Grundriß baut.
func setup(store: Rect2, inlet: Rect2, cell: float, shelf: String, to_world: Callable) -> void:
	var key := var_to_str([store, inlet, cell, shelf])
	if key == _built_key:
		return
	_built_key = key
	_store_px = store
	_cell = cell
	_shelf = shelf
	_to_world = to_world
	for child in get_children():
		child.free()
	for list: Array in [_windows, _keys, _cols, _out, _want, _rims, _lit]:
		list.clear()
	_offset = 0.0
	_view = null
	_handle = null
	_head_key = ""
	_seen = null
	if store.size.x <= 0.0:
		return
	_build_pit(store, inlet)
	_build_band()
	_head = Node3D.new()
	_head.name = "Kopf"
	add_child(_head)
	set_process(false)

## Die Wanne: Boden, Wände, innen links und rechts der Kerbe der Steg, gemalte Schatten; die Kerbe ist ein flacher Steg
## in der Farbe der Sorte bis in den Platz.
func _build_pit(store: Rect2, inlet: Rect2) -> void:
	var tint := StampStoreView.tint_of(_shelf)
	var w := _world_rect(store)
	var c := w.get_center()
	var edge := store.end.x if store.get_center().x < inlet.get_center().x else store.position.x
	var notch := _world_rect(inlet.expand(Vector2(edge, inlet.position.y)))
	StationParts.swarm(self, "Boden", [StationParts.slab(w, FLOOR - 0.05, FLOOR)] as Array[Transform3D], StationParts.lit(Color(tint * FLOOR_SHARE, 1.0)))
	StationParts.swarm(self, "Kerbe", [StationParts.slab(notch, FLOOR, GROOVE)] as Array[Transform3D], StationParts.lit(Color(tint * NOTCH_SHARE, 1.0)))
	var walls: Array[Transform3D] = []
	for side: float in [-1.0, 1.0]:
		walls.append(StationParts.slab(Rect2(c.x + side * (w.size.x + WALL) * 0.5 - WALL * 0.5, w.position.y, WALL, w.size.y), FLOOR, 0.0))
	var outer := w.position.y if StampStoreView.outer_left(_shelf) else w.end.y
	walls.append(StationParts.slab(Rect2(w.position.x - WALL, outer - (WALL if StampStoreView.outer_left(_shelf) else 0.0), w.size.x + WALL * 2.0, WALL), FLOOR, 0.0))
	StationParts.swarm(self, "Waende", walls, StationParts.lit(Color(tint * WALL_SHARE, 1.0)))
	# Der Steg zum Block ist die innere Wand, offen nur an der Kerbe.
	var flank := _world_rect(flank_in(store, inlet))
	var web: Array[Transform3D] = []
	for part in StationParts.around(flank, Rect2(notch.position.x, flank.position.y, notch.size.x, flank.size.y)):
		web.append(StationParts.slab(part, FLOOR, 0.02))
	StationParts.swarm(self, "Steg", web, DrumView.lacquer())
	# Vorn (Welt −X) und außen sieht man die Wand: unten dunkel, und ein Streifen auf dem Boden.
	var deep := -FLOOR
	StationParts.shade(self, "WandschattenVorn", Vector2(w.size.y, deep), Vector3(w.position.x + 0.01, FLOOR * 0.5, c.y),
		Basis(Vector3.BACK, Vector3.UP, Vector3.LEFT), PackedFloat32Array([0.0, 0.25, 0.75]), Color.BLACK, -1)
	StationParts.shade(self, "WandschattenSeite", Vector2(w.size.x, deep), Vector3(c.x, FLOOR * 0.5,
		outer + (0.01 if StampStoreView.outer_left(_shelf) else -0.01)), Basis(Vector3.RIGHT, Vector3.UP, Vector3.BACK),
		PackedFloat32Array([0.0, 0.25, 0.75]), Color.BLACK, -1)

## Der Streifen zwischen Grube und Block.
static func flank_in(store: Rect2, inlet: Rect2) -> Rect2:
	var left := store.get_center().x < inlet.get_center().x
	var x := store.end.x if left else inlet.end.x
	return Rect2(x, store.position.y, (inlet.position.x if left else store.position.x) - x, store.size.y)

func _build_band() -> void:
	var tint := StampStoreView.tint_of(_shelf)
	var field := _world_rect(StampStoreView.field_in(_store_px, _cell, _shelf))
	StationParts.swarm(self, "Pult", [StationParts.slab(Rect2(field.position.x, _world_rect(_store_px).position.y, field.size.x, _world_rect(_store_px).size.y),
		FLOOR, DESK - POCKET)] as Array[Transform3D], DrumView.lacquer())
	_rail = Node3D.new()
	_rail.name = "Band"
	add_child(_rail)
	var deck: Array = []
	var screens: Array[Transform3D] = []
	var maws: Array[Transform3D] = []
	var walls: Array[Transform3D] = []
	for row in StampStoreView.ROWS:
		var rims: Array[Transform3D] = []
		for col in StampStoreView.COLS + 1:
			deck.append(_slot_px(row, col))
			_seat_boxes(_slot_px(row, col), screens, maws, walls, rims)
		_rims.append(StationParts.swarm(_rail, "Rand%d" % row, rims, StationParts.steel()))
		_lit.append(true)
	var top := _deck_boxes(deck)
	var pitch := _pitch()
	for z: float in [field.position.y - BAND_END, field.position.y + pitch * (StampStoreView.COLS + 1)]:
		top.append(StationParts.slab(Rect2(field.position.x, z, field.size.x, BAND_END), DESK - POCKET, DESK))
	StationParts.swarm(_rail, "Decke", top, StationParts.steel(Color(tint * DECK_SHARE, 1.0)))
	StationParts.swarm(_rail, "Schirme", screens, StationParts.lit(SCREEN_COLOR))
	StationParts.swarm(_rail, "Maeuler", maws, StationParts.lit(MAW_COLOR))
	StationParts.swarm(_rail, "Taschenwand", walls, StationParts.steel(POCKET_WALL))
	for i in StampStoreView.ROWS * (StampStoreView.COLS + 1):
		var holder := Node3D.new()
		holder.name = "Fenster%d" % i
		holder.visible = false
		add_child(holder)
		_windows.append(holder)
		_keys.append(null)
		_cols.append(-1)
		_out.append(OUT_REST)
		_want.append(OUT_REST)
	var veil := QuadMesh.new()
	veil.size = Vector2(field.size.y, field.size.x)
	var look := StationParts.lit(Color(0.0, 0.0, 0.0, VEIL))
	look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	look.render_priority = VEIL_PRIORITY
	var node := MeshInstance3D.new()
	node.name = "Schleier"
	node.mesh = veil
	node.material_override = look
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.transform = Transform3D(StationParts.FLAT, Vector3(field.get_center().x, DESK + VEIL_Y, field.get_center().y))
	node.visible = false
	add_child(node)
	_veil = node

func _slot_px(row: int, col: int, offset := 0.0) -> Rect2:
	return StampStoreView.slot_rect_in(_store_px, _cell, _shelf, row, col, offset)

## Die Breite einer Spalte in Welt.
func _pitch() -> float:
	return _world_rect(_slot_px(0, 0)).size.y

## Schirm, Maul, Tasche und Rahmen EINES Platzes an die Listen.
func _seat_boxes(slot: Rect2, screens: Array[Transform3D], maws: Array[Transform3D], walls: Array[Transform3D], rims: Array[Transform3D]) -> void:
	var base := DESK - POCKET
	var win := _world_rect(StampStoreView.window_in(slot, _cell))
	screens.append(StationParts.slab(win, DESK, DESK + WINDOW_H))
	rims.append_array(StationParts.frame_boxes(win.get_center(), win.size + Vector2.ONE * 0.04, win.size, DESK + 0.013, 0.006))
	var maw := _world_rect(StampStoreView.maw_in(slot, _cell))
	var mc := maw.get_center()
	maws.append(StationParts.slab(maw, base, base + MAW_H))
	walls.append_array(StationParts.frame_boxes(mc, maw.size, maw.size - Vector2.ONE * 0.05, base + POCKET * 0.5, POCKET - 0.004))
	rims.append_array(StationParts.frame_boxes(mc, maw.size + Vector2.ONE * 0.08, maw.size, DESK + 0.01, 0.02))

## Die Oberseite über den Plätzen, offen nur an den Mäulern.
func _deck_boxes(slots: Array) -> Array[Transform3D]:
	var out: Array[Transform3D] = []
	for slot: Rect2 in slots:
		for part in StationParts.around(_world_rect(slot), _world_rect(StampStoreView.maw_in(slot, _cell))):
			out.append(StationParts.slab(part, DESK - POCKET, DESK))
	return out

func _world_rect(rect: Rect2) -> Rect2:
	return StationParts.world_rect(rect, _to_world)

func built() -> bool:
	return not _windows.is_empty()

func slot_count() -> int:
	return _windows.size()

## Die Lage eines Riegels in (row, col) des Bands, der out Welt weit herausschaut.
func slot_pose(row: int, col: int, out: float) -> Transform3D:
	if not built():
		return Transform3D.IDENTITY
	var maw: Vector3 = _to_world.call(StampStoreView.maw_in(_slot_px(row, col, _offset), _cell).get_center())
	var b := StampStick.basis_stored(STORE_TILT)
	# Die Mitte der Dicke geht durch das Maul.
	var at := Vector3(maw.x, DESK, maw.z) - b * Vector3(0.0, StampStick.THICK * 0.5, 0.0)
	return Transform3D(b, StampStick.origin_for_end(at + b * Vector3(out, 0.0, 0.0), b))

## Wo ein Riegel landet, dessen Platz man nicht sieht: versunken vor der Leiste des Bands.
func hidden_pose() -> Transform3D:
	var pose := slot_pose(StampStoreView.ROWS - 1, 0, OUT_SUNK)
	pose.origin.z = (_to_world.call(StampStoreView.bar_rect_in(_store_px, _cell, _shelf).get_center()) as Vector3).z
	return pose

## Die Clip-Ebene eines gelagerten Riegels: unter dem Taschenboden ist er fort.
static func clip_plane() -> Plane:
	return Plane(Vector3.DOWN, -(DESK - POCKET))

func _holder(row: int, col: int) -> int:
	return posmod(col, StampStoreView.COLS + 1) * StampStoreView.ROWS + row

## So weit schaut der Riegel in (row, col) gerade heraus.
func slot_out(row: int, col: int) -> float:
	var i := _holder(row, col)
	return _out[i] if i < _out.size() and _cols[i] == col else OUT_REST

## state: StampStoreView.body_state(), offset: wo das Band steht; dim = sein Platz ist voll. Der EINE Schreiber: Fenster
## nur bei Wechsel, der überfahrene Platz fährt heraus; nach einer neuen Auswahl gleiten die Riegel aus den Mäulern (Ziel
## sofort, hard = ohne Fahrt).
func seat(state: Dictionary, offset := 0.0, dim := false, hard := false) -> void:
	if not built():
		return
	_veil.visible = dim
	var fresh := hard or not is_same(state, _seen)
	if not fresh and offset == _offset:
		return
	if fresh:
		_seen = state
		_write_slots(state, hard)
	_offset = offset
	var pitch := _pitch()
	_rail.position.z = -(offset - floorf(offset)) * pitch
	for i in _windows.size():
		if _windows[i].visible:
			var at := _world_rect(StampStoreView.window_in(_slot_px(i % StampStoreView.ROWS, _cols[i], offset), _cell)).get_center()
			_windows[i].position = Vector3(at.x, DESK + WINDOW_H + 0.002, at.y)
	_write_head(state)
	if _handle != null:
		_handle.position.z = offset * float(_handle.get_meta("step"))

func _write_slots(state: Dictionary, hard: bool) -> void:
	var slots: Array = state.get("slots", [])
	_light_rows(slots, hard)
	var view: Variant = state.get("view", "")
	if view != _view:
		if _view != null and not hard:
			_out.fill(OUT_SUNK)
		_view = view
	var used := {}
	var moving := false
	for want: Dictionary in slots:
		var i := _holder(int(want["row"]), int(want["col"]))
		used[i] = true
		if _cols[i] != int(want["col"]):
			_cols[i] = int(want["col"])
			_out[i] = minf(_out[i], OUT_REST)
		_windows[i].visible = true
		var key := window_key(want)
		if key != _keys[i] or hard:
			_keys[i] = key
			_writes += 1
			write_window(_windows[i], want)
		_want[i] = OUT_PEEK if bool(want.get("hover", false)) and int(want.get("uid", 0)) != 0 else OUT_REST
		if hard:
			_out[i] = _want[i]
		moving = moving or not is_equal_approx(_out[i], _want[i])
	for i in _windows.size():
		if not used.has(i):
			_windows[i].visible = false
	set_process(moving)

func dimmed() -> bool:
	return _veil != null and _veil.visible

## Nur Reihen mit einem Stempel tragen helles Metall.
func _light_rows(slots: Array, hard: bool) -> void:
	for row in StampStoreView.ROWS:
		var lit := slots.any(func(slot: Dictionary) -> bool: return int(slot["row"]) == row and int(slot.get("uid", 0)) != 0)
		if lit == _lit[row] and not hard:
			continue
		_lit[row] = lit
		(_rims[row] as GeometryInstance3D).material_override = StationParts.steel() if lit else StationParts.steel(QUIET_STEEL)

func row_lit(row: int) -> bool:
	return _lit[row]

## Die Tasten der Auswahl und die Leiste des Bands; nur bei Wechsel.
func _write_head(state: Dictionary) -> void:
	var filters: Array = state.get("filters", [])
	var cols := int(state.get("cols", 0))
	var key := var_to_str([filters, cols])
	if key == _head_key:
		return
	_head_key = key
	_handle = null
	for child in _head.get_children():
		child.free()
	for i in filters.size():
		_write_filter(_world_rect(StampStoreView.filter_rect_in(_store_px, _cell, _shelf, i)), filters[i])
	if cols > StampStoreView.COLS:
		_write_bar(cols)

## Eine Taste: gewählt voll in ihrer Farbe und golden gerahmt, sonst dunkel mit farbiger Schrift.
func _write_filter(w: Rect2, want: Dictionary) -> void:
	var tint: Color = want["tint"]
	var on: bool = want["on"]
	var key := Rect2(w.position + Vector2(0.06, 0.08), w.size - Vector2(0.14, 0.16))
	StationParts.swarm(_head, "Taste", [StationParts.slab(key, FLOOR, DESK + KEY_H)] as Array[Transform3D],
		StationParts.lit(Color(tint * (0.95 if on else KEY_IDLE), 1.0)))
	if on:
		StationParts.swarm(_head, "Gewaehlt", StationParts.frame_boxes(key.get_center(), key.size, key.size - Vector2.ONE * KEY_RIM * 2.0,
			DESK + KEY_H + 0.01, 0.03), StationParts.lit(CHOSEN))
	var ink := HEAD_DARK if tint.get_luminance() > DARK_INK_FROM else Color.WHITE
	if not on:
		ink = Color(tint.lerp(Color.WHITE, 0.25) * (1.0 if int(want["count"]) > 0 else KEY_EMPTY), 1.0)
	var c := key.get_center()
	var label := StationParts.label(_head, "Schrift", want["text"], Vector3(c.x, DESK + KEY_H + 0.03, c.y), KEY_TEXT, ink)
	label.font = DieFaceDisplay.NUMBER_FONT

## Die Leiste mit dem Griff: so breit wie der sichtbare Anteil des Bands.
func _write_bar(cols: int) -> void:
	var bar := _world_rect(StampStoreView.bar_rect_in(_store_px, _cell, _shelf))
	StationParts.swarm(_head, "Leiste", [StationParts.slab(bar, FLOOR, DESK)] as Array[Transform3D], StationParts.lit(HEAD_DARK))
	_handle = StationParts.swarm(_head, "Griff", [StationParts.slab(Rect2(bar.position, Vector2(bar.size.x, bar.size.y * StampStoreView.COLS / float(cols))),
		DESK, DESK + KEY_H)] as Array[Transform3D], StationParts.lit(Color(StampStoreView.tint_of(_shelf), 1.0)))
	_handle.set_meta("step", bar.size.y / float(cols))

func _process(delta: float) -> void:
	var step := 1.0 - exp(-OUT_RATE * delta)
	var busy := false
	for i in _out.size():
		_out[i] = lerpf(_out[i], _want[i], step)
		if absf(_out[i] - _want[i]) < 0.005:
			_out[i] = _want[i]
		busy = busy or _out[i] != _want[i]
	set_process(busy)

## Rahmt die Stelle (Display-px), an der der nächste Stempel ankommt: seinen Platz oder, ungesehen, die Leiste des Bands.
## Ein leeres Rechteck rahmt nichts. Idempotent.
func mark_target(rect: Rect2, tint := Color.WHITE) -> void:
	var key := "" if rect.size.x <= 0.0 or not built() else var_to_str([rect, tint])
	if key == _target_key and (key == "" or is_instance_valid(_target)):
		return
	_target_key = key
	if is_instance_valid(_target):
		_target.free()
	_target = null
	if key == "":
		return
	var w := _world_rect(rect)
	_target = Node3D.new()
	_target.name = "Ziel"
	add_child(_target)
	StationParts.swarm(_target, "Saum", StationParts.frame_boxes(w.get_center(), w.size,
		w.size - Vector2.ONE * TARGET_RIM * 2.0, DESK + TARGET_H * 0.5, TARGET_H),
		StationParts.lit(Color(tint.lerp(Color.WHITE, 0.25), 1.0)))

func target_marked() -> bool:
	return is_instance_valid(_target)

func settle_hard() -> void:
	_out = _want.duplicate()
	set_process(false)

func writes() -> int:
	return _writes

## Was ein Fenster neu schreiben läßt.
static func window_key(want: Dictionary) -> String:
	return var_to_str([want.get("uid", 0), want.get("cells", []), want.get("level", 1), want.get("word", ""), want.get("share", 1.0),
		want.get("tint", Color.BLACK), want.get("rarity", Color.BLACK), want.get("away", false), want.get("essence", ""),
		String(want.get("essence", "")) != "" and bool(want.get("hover", false)), want.get("charges", 0), want.get("charges_max", 0),
		want.get("kept", false), want.get("fresh", false)])

## Das Fenster eines Platzes: Mini-Form links, der EINE Wert rechts, davor die Seltenheit; leer bleibt es dunkel.
static func write_window(host: Node3D, want: Dictionary) -> void:
	for child in host.get_children():
		child.free()
	var uid := int(want.get("uid", 0))
	host.set_meta("uid", uid)
	host.set_meta("word", String(want.get("word", "")))
	if uid <= 0:
		return
	var gain := float(want.get("share", 1.0)) * (AWAY_DIM if bool(want.get("away", false)) else 1.0)
	var tint: Color = want.get("tint", Color.WHITE)
	if want.has("rarity"):
		var bar := StampStoreView.RARITY_BAR
		var look := StationParts.lit(Color((want["rarity"] as Color) * (AWAY_DIM if bool(want.get("away", false)) else 1.0), 1.0))
		# Durchsichtig gezeichnet, damit sie NACH dem Schleier kommt: sie bleibt hell.
		look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		look.render_priority = VEIL_PRIORITY + 1
		StationParts.box(host, "Seltenheit", Vector3(bar.y, RARITY_H, bar.x), Vector3(StampStoreView.WINDOW_AT - StampStoreView.RARITY_AT, 0.0, 0.0), look)
	var size := Vector2(StampStoreView.WINDOW.y, StampStoreView.WINDOW.x)
	if bool(want.get("kept", false)):
		_write_lock(host)
		StationParts.swarm(host, "Behalten", StationParts.frame_boxes(Vector2.ZERO, size, size - Vector2.ONE * 0.1, 0.012, 0.02),
			StationParts.lit(LOCK_COLOR))
	if bool(want.get("fresh", false)):
		StationParts.swarm(host, "Neu", StationParts.frame_boxes(Vector2.ZERO, size + Vector2.ONE * 0.06,
			size - Vector2.ONE * FRESH_RIM, 0.02, 0.03), StationParts.lit(FRESH_COLOR))
	var essence := String(want.get("essence", ""))
	if essence != "":
		var vial := EssenceVial.lying(host, VIAL_LEN, VIAL_HALF, Vector3.ZERO, VIAL_SIGN, -VIAL_SIGN_BACK)
		EssenceVial.seat(vial, String(want.get("word", "")), tint, EssenceVial.rarity_of(essence), 1.0,
			gain * (1.0 if bool(want.get("hover", false)) else VIAL_GAIN))
		return
	write_mini(host, want.get("cells", []), Vector3(0.0, 0.0, -MINI_OFFSET), (want.get("form_tint", tint) as Color) * gain, int(want.get("level", 1)))
	var pips := int(want.get("charges_max", 0))
	var full := mini(int(want.get("charges", 0)), pips)
	for part: Array in [["Ladung", 0, full, Color(tint.lerp(Color.WHITE, 0.5) * gain, 1.0)], ["Verbraucht", full, pips, PIP_OFF]]:
		var dots: Array[Transform3D] = []
		for k in range(part[1], part[2]):
			dots.append(StationParts.cube(Vector3(PIP_R * 1.8, 0.01, PIP_R * 1.8), Vector3(PIP_DROP, 0.006,
				MINI_OFFSET + (float(k) - float(pips - 1) * 0.5) * PIP_PITCH)))
		if not dots.is_empty():
			StationParts.swarm(host, part[0], dots, StationParts.lit(part[3]))
	var label := StationParts.label(host, "Wert", String(want.get("word", "")), Vector3(0.1 if pips > 0 else 0.0, 0.004, MINI_OFFSET),
		VALUE_H, tint.lerp(Color.WHITE, 0.35) * gain)
	label.font = DieFaceDisplay.NUMBER_FONT

static func _write_lock(host: Node3D) -> void:
	StationParts.box(host, "Schloss", Vector3(LOCK.x, 0.06, LOCK.y), Vector3(LOCK_AT, 0.07, 0.0), StationParts.lit(LOCK_COLOR))
	StationParts.swarm(host, "Buegel", StationParts.frame_boxes(Vector2(LOCK_AT + LOCK.x * 0.5 + 0.07, 0.0),
		Vector2(0.18, LOCK.y * 0.7), Vector2(0.06, LOCK.y * 0.7 - 0.12), 0.07, 0.05), StationParts.lit(LOCK_COLOR))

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

func window_at(row: int, col: int) -> Node3D:
	var i := _holder(row, col)
	return _windows[i] if _cols[i] == col and _windows[i].visible else null

## Was das Fenster an (row, col) zeigt (für Tests): {uid, word, parts}; {} = es gibt dort keines.
func window_state(row: int, col: int) -> Dictionary:
	var host := window_at(row, col)
	return {} if host == null else {"uid": int(host.get_meta("uid", 0)), "word": String(host.get_meta("word", "")), "parts": host.get_child_count()}
