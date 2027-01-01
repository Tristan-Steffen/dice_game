class_name StampBlockBody
extends Node3D
## Der BLOCK in der Mitte des Kreuzes (Plan docs/plan_werkstatt_kreuz.md): vier erhabene Viertel aus dunklem Lack, jedes
## außen zu seinem Lager offen; dort liegt im flachen PLATZ der gewählte Riegel, ganz und lesbar. EIN Saum in der Farbe
## der Sorte läuft um Grube, Kerbe und Platz. Innen die Zahlen je Seltenheit und VERSCHMELZEN, in der Fuge drei Linien
## zum Joker, in der Mitte der Riegel ALLES VERSCHMELZEN. Gebaut aus PressBenchView.layout, geschrieben nur über seat().

## Oberseite der Viertel und des Riegels ALLES: dort mißt der Zeiger.
const TOP := 0.4
const ALL_TOP := 0.72
const GAP_TOP := 0.1
const BEVEL := 0.1
const BEVEL_H := 0.03
const SEAM := 0.13
const SEAM_H := 0.04
## Der Saum um die Grube liegt auf dem Tisch.
const RIM_TOP := 0.05
const PLATE_H := 0.03
const TITLE_TEXT := 0.84
const COUNT_TEXT := 0.86
const MERGE_TEXT := 0.64
const JOKER_TEXT := 0.66
const ALL_TEXT := 0.72
const PAD := 0.2
const DOT_R := 0.17
const LINE_W := 0.09
const LIGHT_TIME := 0.28
## Das Bett im Platz, sein Rahmen in der Seltenheit des Stempels, der Weg des Riegels von oben hinein.
const BED_H := 0.03
const BED_RIM := 0.1
const APPROACH := 1.6
const EMPTY_TEXT := 0.66

const INK := Color(0.02, 0.022, 0.03)
const BEVEL_COLOR := Color(0.44, 0.5, 0.7)
const SURFACE := Color(0.1, 0.11, 0.155)
const GOLD := Color(1.15, 0.85, 0.22)
const OFF := Color(0.36, 0.38, 0.46)
const QUIET := Color(0.72, 0.75, 0.85)
const VIOLET := Color(0.68, 0.45, 1.0)
const DENY := Color(1.0, 0.3, 0.3)
const EMPTY_WORD := Color(0.42, 0.45, 0.56)
## Der Saum: leer gedämpft, belegt voll; die Linien zum Joker in Ruhe und scharf.
const SEAM_IDLE := 0.5
const LINE_IDLE := 0.3
const LINE_LIT := 1.0

var _built_key := ""
var _to_world := Callable()
var _parts := {}
## Je Platz: {bed, slot_seam, pit_seam, notes, seat, from}.
var _slots: Array[Dictionary] = []
var _keys: Array = []
var _lines: Array[StandardMaterial3D] = []
var _all: Node3D
var _all_key: Variant = null
## Je Platz das Licht durch die Kerbe: {node, t}.
var _lights := {}
var _shown: Array[int] = []
var _writes := 0

func _ready() -> void:
	set_process(false)

func setup(parts: Dictionary, to_world: Callable) -> void:
	var key := var_to_str([parts.get("cross"), parts.get("quarters"), parts.get("inlets"), parts.get("seats"), parts.get("stores")])
	if key == _built_key:
		return
	_built_key = key
	_to_world = to_world
	_parts = parts
	for child in get_children():
		child.free()
	_slots.clear()
	_keys.clear()
	_lines.clear()
	_lights.clear()
	_shown.clear()
	_all_key = null
	_build_gap()
	for k in (parts["quarters"] as Array).size():
		_slots.append(_build_quarter(k))
		_keys.append(null)
		_shown.append(-1)
	_all = Node3D.new()
	_all.name = "Alles"
	add_child(_all)

func built() -> bool:
	return not _slots.is_empty()

func _w(rect: Rect2) -> Rect2:
	return StationParts.world_rect(rect, _to_world)

## Die Fuge des Kreuzes, der Sockelrand unter den vorderen Vierteln und die drei Linien zum Joker.
func _build_gap() -> void:
	var q: Array = _parts["quarters"]
	var a: Rect2 = q[0]
	var d: Rect2 = q[3]
	var low: Array[Transform3D] = []
	var gap_x := Rect2(a.end.x, a.position.y, d.position.x - a.end.x, d.end.y - a.position.y)
	var gap_y := Rect2(a.position.x, a.end.y, d.end.x - a.position.x, d.position.y - a.end.y)
	for rect: Rect2 in [gap_x, gap_y]:
		low.append(StationParts.slab(_w(rect), StampStoreBody.FLOOR, GAP_TOP))
	for k in [2, 3]:
		var store: Rect2 = _parts["stores"][k]
		var quarter: Rect2 = q[k]
		low.append(StationParts.slab(_w(Rect2(quarter.position.x, quarter.end.y, quarter.size.x, store.end.y - quarter.end.y)), StampStoreBody.FLOOR, 0.03))
	StationParts.swarm(self, "Fuge", low, StationParts.lit(Color(0.025, 0.028, 0.038)))
	var mid := Vector2(gap_x.get_center().x, gap_y.get_center().y)
	var third := gap_y.size.y * 0.28
	for k in 3:
		var y := mid.y + float(k - 1) * third
		var boxes: Array[Transform3D] = []
		var from := a.position.x if k != 1 else mid.x
		boxes.append(_line(Vector2(from, y), Vector2(d.end.x, y)))
		if k == 1:
			boxes.append(_line(Vector2(mid.x, a.position.y), Vector2(mid.x, y)))
		var look := StationParts.lit(Color.BLACK)
		StationParts.swarm(self, "Linie%d" % k, boxes, look)
		_lines.append(look)

func _line(from: Vector2, to: Vector2) -> Transform3D:
	var w := _w(Rect2(from, Vector2.ZERO).expand(to)).grow(LINE_W * 0.5)
	return StationParts.slab(w, GAP_TOP, GAP_TOP + 0.02)

func _build_quarter(k: int) -> Dictionary:
	var node := Node3D.new()
	node.name = "Viertel%d" % k
	add_child(node)
	var q := _w(_parts["quarters"][k])
	var inlet_px: Rect2 = _parts["inlets"][k]
	var inlet := _w(inlet_px)
	var at_left := k % 2 == 0
	var body: Array[Transform3D] = []
	for part in StationParts.around(q, inlet):
		body.append(StationParts.slab(part, StampStoreBody.FLOOR, TOP))
	StationParts.swarm(node, "Koerper", body, StationParts.lit(SURFACE))
	# Die Fase läuft um das Viertel, offen nur an der Kerbe.
	var bevel: Array[Transform3D] = []
	for part in StationParts.around(q, q.grow(-BEVEL)):
		for piece in _without(part, inlet):
			bevel.append(StationParts.slab(piece, TOP, TOP + BEVEL_H))
	StationParts.swarm(node, "Fase", bevel, StationParts.lit(BEVEL_COLOR))
	var seat_px: Rect2 = _parts["seats"][k]
	StationParts.swarm(node, "Bett", [StationParts.slab(_w(seat_px), StampStoreBody.GROOVE, StampStoreBody.GROOVE + BED_H)] as Array[Transform3D],
		StationParts.lit(StampStoreBody.SCREEN_COLOR))
	var bed := Node3D.new()
	bed.name = "Platz"
	node.add_child(bed)
	var slot_seam := StationParts.lit(Color.BLACK)
	StationParts.swarm(node, "Platzsaum", _slot_seam(k, at_left), slot_seam)
	var pit_seam := StationParts.lit(Color.BLACK)
	StationParts.swarm(node, "Grubensaum", _pit_seam(k, inlet), pit_seam)
	var notes := Node3D.new()
	notes.name = "Schrift"
	node.add_child(notes)
	return {"node": node, "bed": bed, "slot_seam": slot_seam, "pit_seam": pit_seam, "notes": notes, "seat": _w(seat_px), "left": at_left}

## Das Rechteck part ohne den Streifen, den hole daraus nimmt.
static func _without(part: Rect2, hole: Rect2) -> Array[Rect2]:
	var cut := part.intersection(hole)
	return [part] as Array[Rect2] if cut.size.x <= 0.001 or cut.size.y <= 0.001 else StationParts.around(part, cut)

## Der Saum um den Platz: drei Seiten auf dem Viertel, und wo der Steg beginnt hinab auf den Tisch.
func _slot_seam(k: int, at_left: bool) -> Array[Transform3D]:
	var inlet := _w(_parts["inlets"][k])
	var flank := _w(StampStoreBody.flank_in(_parts["stores"][k], _parts["inlets"][k]))
	var out: Array[Transform3D] = []
	var inner := inlet.end.y if at_left else inlet.position.y - SEAM
	out.append(StationParts.slab(Rect2(inlet.position.x - SEAM, inner, inlet.size.x + SEAM * 2.0, SEAM), TOP, TOP + SEAM_H))
	for x: float in [inlet.position.x - SEAM, inlet.end.x]:
		out.append(StationParts.slab(Rect2(x, inlet.position.y, SEAM, inlet.size.y), TOP, TOP + SEAM_H))
		out.append(StationParts.slab(Rect2(x, flank.position.y, SEAM, flank.size.y), 0.02, RIM_TOP))
		var face := inlet.position.y - 0.02 if at_left else inlet.end.y
		out.append(StationParts.slab(Rect2(x, face, SEAM, 0.02), 0.0, TOP + SEAM_H))
	return out

## Der Saum um die Grube, innen offen an der Kerbe.
func _pit_seam(k: int, inlet: Rect2) -> Array[Transform3D]:
	var pit := _w(_parts["stores"][k])
	var out: Array[Transform3D] = []
	var notch := Rect2(inlet.position.x, pit.position.y - 1.0, inlet.size.x, pit.size.y + 2.0)
	var middle := pit.get_center().y
	for part in StationParts.around(pit.grow(SEAM), pit):
		var inner := (part.get_center().y > middle) == (k % 2 == 0)
		for piece in (_without(part, notch) if inner and part.size.x > part.size.y else [part] as Array[Rect2]):
			out.append(StationParts.slab(piece, 0.0, RIM_TOP))
	return out

## Wo der Riegel in Platz k liegt (flach, das freie Ende hinten), und wo er darüber wartet.
func slot_pose(k: int) -> Transform3D:
	var c := _w(_parts["seats"][k]).get_center()
	return Transform3D(StampStick.basis_flat(), Vector3(c.x - StampStick.LENGTH * 0.5, StampStoreBody.GROOVE + BED_H + 0.01, c.y))

func slot_approach(k: int) -> Transform3D:
	return slot_pose(k).translated(Vector3.UP * APPROACH)

## state: {slots: [je Platz PressBenchView.reader_state], all (bereit), armed}. Der EINE Schreiber; nur der Wechsel
## schreibt.
func seat(state: Dictionary, hard := false) -> void:
	var slots: Array = state.get("slots", [])
	var armed := bool(state.get("armed", false))
	for k in _slots.size():
		var want: Dictionary = (slots[k] as Dictionary).duplicate() if k < slots.size() else {"uid": -1}
		want["deny"] = snappedf(float(want.get("deny", 0.0)), 0.05)
		want["lit"] = armed
		if want == _keys[k] and not hard:
			continue
		_keys[k] = want
		_writes += 1
		_write_slot(k, want)
		var uid := int(want.get("uid", -1))
		if uid >= 0 and uid != _shown[k] and not hard:
			_run_light(k, want["tint"])
		_shown[k] = uid
	for k in _lines.size():
		_lines[k].albedo_color = Color(StampStoreView.tint_of(PressBenchView.SLOT_SHELVES[k]) * (LINE_LIT if armed else LINE_IDLE), 1.0)
	if state.get("all", false) != _all_key or hard:
		_all_key = state.get("all", false)
		_writes += 1
		_write_all(bool(_all_key))

func _write_slot(k: int, want: Dictionary) -> void:
	var slot := _slots[k]
	var uid := int(want.get("uid", -1))
	var tint: Color = want.get("slot_tint", Color.WHITE)
	var bed: Node3D = slot["bed"]
	for child in bed.get_children():
		child.free()
	var place: Rect2 = slot["seat"]
	var c := place.get_center()
	if uid < 0:
		_text(bed, PressBenchView.SLOT_EMPTY, Vector3(c.x, StampStoreBody.GROOVE + BED_H + 0.01, c.y), EMPTY_TEXT, EMPTY_WORD)
	elif want.has("rarity"):
		StationParts.swarm(bed, "Seltenheit", StationParts.frame_boxes(c, place.size, place.size - Vector2.ONE * BED_RIM * 2.0,
			StampStoreBody.GROOVE + BED_H + 0.02, 0.04), StationParts.lit(Color(want["rarity"], 1.0)))
	# Auswahl ist gold: der scharfe Joker und der Stempel in der Hand.
	var seam := Color(tint * (SEAM_IDLE if uid < 0 else 1.0), 1.0)
	if bool(want.get("discharge", false)):
		seam = VIOLET
	if bool(want.get("next", false)):
		seam = tint.lerp(Color.WHITE, 0.6)
	if bool(want.get("armed", false)) or bool(want.get("active", false)):
		seam = GOLD
	(slot["slot_seam"] as StandardMaterial3D).albedo_color = seam.lerp(DENY, float(want.get("deny", 0.0)))
	var pit := StampStoreView.tint_of(PressBenchView.SLOT_SHELVES[k])
	(slot["pit_seam"] as StandardMaterial3D).albedo_color = Color(pit * (1.0 if bool(want.get("next", false)) or bool(want.get("lit", false)) else SEAM_IDLE + 0.1), 1.0)
	_write_notes(k, want, tint)

## Namensband, Zahlen und Taste eines Viertels; am Joker seine Regel und der Sonderbestand.
func _write_notes(k: int, want: Dictionary, tint: Color) -> void:
	var host: Node3D = _slots[k]["notes"]
	for child in host.get_children():
		child.free()
	var head := _w(_parts["heads"][k])
	StationParts.swarm(host, "Namensband", [StationParts.slab(head, TOP, TOP + PLATE_H)] as Array[Transform3D], StationParts.lit(Color(tint, 1.0)))
	var y := TOP + PLATE_H + 0.012
	var hc := head.get_center()
	_text(host, want.get("name", ""), Vector3(hc.x, y, head.position.y + PAD), TITLE_TEXT, INK, HORIZONTAL_ALIGNMENT_LEFT)
	if k == PressBenchView.JOKER:
		for i in Pack.SHELF_ORDER.size():
			StationParts.cyl(host, "Sorte%d" % i, DOT_R, 0.03, Vector3(hc.x, y,
				head.end.y - PAD - DOT_R - float(Pack.SHELF_ORDER.size() - 1 - i) * DOT_R * 2.6),
				StationParts.lit(Color(StampStoreView.tint_of(Pack.SHELF_ORDER[i]) * 0.8, 1.0)), 20)
		var counts := _w((_parts["counts"][k] as Array)[0].merge(_parts["counts"][k][4]))
		var at := counts.get_center()
		_fit(host, PressBenchView.JOKER_LINE, Vector3(at.x, y, at.y), JOKER_TEXT, counts.size.y, QUIET)
		_fit(host, "%s %d" % [StampStoreView.TITLES[Pack.SHELF_SPECIAL], want.get("count", 0)], Vector3(at.x - JOKER_TEXT * 1.25, y, at.y), JOKER_TEXT,
			counts.size.y, StampStoreView.tint_of(Pack.SHELF_SPECIAL))
		return
	_text(host, str(want.get("count", 0)), Vector3(hc.x, y, head.end.y - PAD), TITLE_TEXT, INK, HORIZONTAL_ALIGNMENT_RIGHT)
	var stop := int(want.get("stop", GameRun.MERGE_OFF))
	for rarity in Pack.RARITIES.size():
		var w := _w(_parts["counts"][k][rarity])
		var c := w.get_center()
		var tone := Pack.rarity_color(rarity)
		_fit(host, str((want["counts"] as Array)[rarity]), Vector3(c.x + 0.08, y, c.y), COUNT_TEXT, w.size.y - 0.14, tone)
		StationParts.swarm(host, "Strich", [StationParts.slab(Rect2(w.position.x + 0.14, w.position.y + 0.14, 0.09, w.size.y - 0.28), TOP, TOP + PLATE_H)] as Array[Transform3D],
			StationParts.lit(Color(tone, 1.0)))
		if rarity == stop:
			StationParts.swarm(host, "Halt", StationParts.frame_boxes(c, w.size - Vector2(0.02, 0.02), w.size - Vector2(0.14, 0.14), TOP + 0.03, 0.05),
				StationParts.lit(StampStoreBody.LOCK_COLOR))
	var ready := bool(want.get("ready", false))
	var tone := OFF if not ready else (tint if stop == GameRun.MERGE_OFF else Pack.rarity_color(stop))
	var key := _w(_parts["merges"][k])
	_plate(host, key, TOP, tone if ready else Color(OFF * 0.5, 1.0))
	var kc := key.get_center()
	var line := PressBenchView.MERGE_OFF_LINE if stop == GameRun.MERGE_OFF else PressBenchView.MERGE_TO % Pack.rarity_name(stop).capitalize()
	_fit(host, PressBenchView.MERGE_TITLE, Vector3(kc.x + key.size.x * 0.21, y + 0.04, kc.y), MERGE_TEXT, key.size.y - 0.3, tone)
	_fit(host, line, Vector3(kc.x - key.size.x * 0.21, y + 0.04, kc.y), MERGE_TEXT, key.size.y - 0.3, tone)

## Eine flache Taste: dunkel mit farbigem Rand.
func _plate(host: Node3D, w: Rect2, base: float, tone: Color) -> void:
	StationParts.swarm(host, "Taste", [StationParts.slab(w, base, base + PLATE_H)] as Array[Transform3D], StationParts.lit(INK))
	StationParts.swarm(host, "Tastenrand", StationParts.frame_boxes(w.get_center(), w.size, w.size - Vector2.ONE * 0.14, base + 0.04, 0.05),
		StationParts.lit(Color(tone, 1.0)))

func _write_all(ready: bool) -> void:
	for child in _all.get_children():
		child.free()
	var w := _w(_parts["all"])
	var tone := GOLD if ready else OFF
	StationParts.swarm(_all, "Riegel", [StationParts.slab(w.grow(0.12), 0.0, ALL_TOP - 0.05)] as Array[Transform3D], StationParts.lit(INK * 0.6))
	StationParts.swarm(_all, "Deckel", [StationParts.slab(w, 0.0, ALL_TOP)] as Array[Transform3D], StationParts.lit(SURFACE))
	StationParts.swarm(_all, "Kante", StationParts.frame_boxes(w.get_center(), w.size, w.size - Vector2.ONE * 0.18, ALL_TOP + 0.01, 0.05),
		StationParts.lit(Color(tone, 1.0)))
	_fit(_all, PressBenchView.MERGE_ALL_TITLE, Vector3(w.get_center().x, ALL_TOP + 0.03, w.get_center().y), ALL_TEXT, w.size.y - 0.5, tone)

static func _text(host: Node3D, text: String, at: Vector3, height: float, tone: Color, align := HORIZONTAL_ALIGNMENT_CENTER) -> Label3D:
	var label := StationParts.label(host, "Text", text, at, height, Color(tone, 1.0), align)
	label.font = DieFaceDisplay.NUMBER_FONT
	return label

## Mittige Schrift, kleiner, wenn sie sonst breiter als wide würde.
static func _fit(host: Node3D, text: String, at: Vector3, height: float, wide: float, tone: Color) -> void:
	var long := DieFaceDisplay.NUMBER_FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, StationParts.FONT_SIZE).x / float(StationParts.FONT_SIZE)
	_text(host, text, at, minf(height, wide / maxf(long, 0.01)), tone)

## Beim Stecken läuft EIN kurzes Licht durch die Kerbe an den Platz.
func _run_light(k: int, tint: Color) -> void:
	_drop_light(k)
	var place: Rect2 = _slots[k]["seat"]
	var node := StationParts.box(self, "Licht%d" % k, Vector3(place.size.x * 0.9, 0.03, 0.35), Vector3.ZERO,
		StationParts.lit(Color(tint.lerp(Color.WHITE, 0.5) * 1.3, 1.0)))
	_lights[k] = {"node": node, "t": 0.0}
	_place_light(k)
	set_process(true)

func _place_light(k: int) -> void:
	var inlet := _w(_parts["inlets"][k])
	var at_left: bool = _slots[k]["left"]
	var from := inlet.position.y - 0.8 if at_left else inlet.end.y + 0.8
	var to := (_slots[k]["seat"] as Rect2).position.y if at_left else (_slots[k]["seat"] as Rect2).end.y
	(_lights[k]["node"] as Node3D).position = Vector3((_slots[k]["seat"] as Rect2).get_center().x, StampStoreBody.GROOVE + 0.06,
		lerpf(from, to, float(_lights[k]["t"])))

func _drop_light(k: int) -> void:
	if _lights.has(k):
		(_lights[k]["node"] as Node).free()
		_lights.erase(k)

func _process(delta: float) -> void:
	for k: int in _lights.keys():
		_lights[k]["t"] = float(_lights[k]["t"]) + delta / LIGHT_TIME
		if float(_lights[k]["t"]) >= 1.0:
			_drop_light(k)
		else:
			_place_light(k)
	set_process(not _lights.is_empty())

## Harter Weg: kein Licht unterwegs, der nächste Stand schreibt alles neu.
func settle_hard() -> void:
	for k: int in _lights.keys():
		_drop_light(k)
	for k in _keys.size():
		_keys[k] = null
	_all_key = null
	set_process(false)

func slot_count() -> int:
	return _slots.size()

func seam_color(k: int) -> Color:
	return (_slots[k]["slot_seam"] as StandardMaterial3D).albedo_color

func line_color(k: int) -> Color:
	return _lines[k].albedo_color

## Der Stempel, den Platz k zeigt (-1 = leer).
func shown(k: int) -> int:
	return _shown[k]

func lights() -> int:
	return _lights.size()

func writes() -> int:
	return _writes
