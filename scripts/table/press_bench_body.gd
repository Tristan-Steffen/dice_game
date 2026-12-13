class_name PressBenchBody
extends Node3D
## Der Körper der PRÄGEBANK (Pläne docs/plan_wuerfel_abwicklung.md, docs/plan_block_brett.md):
## ein Träger mit Stahlkante nur unter dem BRETT (kein Rahmen um die Bank), je Würfel eine
## SPALTE als KONTAKTBETT, darüber die Fassung der Seele, darunter die STECKLEISTE mit
## Goldfingern und Nummer (dort münden die Leiterbahnen der Walze), links je Reihe ein
## Kontakt-Pad, rechts die drei TASTEN als eigene Körper. Die aufgeklappten Würfel (DieBloom)
## liegen darauf; sie gehören scene_root. Gebaut aus den gemeldeten Display-Rechtecken der
## PressBenchView, geschrieben nur über seat(). Unbeleuchtet, unter der Bloom-Schwelle.

## Oberkante des Betts über dem Tisch - darauf ruht die Unterseite der Platten.
const BED_TOP := 0.05
const BEVEL := 0.06
const FINGERS := 7
const FINGER_HEIGHT := 0.03
## Fassung einer Taste: Breite und Höhe des Stahlrings, die Schutzbügel von PRÄGEN höher.
const KEY_BEZEL := 0.12
const KEY_HEIGHT := 0.16
const GUARD_HEIGHT := 0.3
const KEYS: Array[String] = ["mode", "press", "digits"]
const FIELD_INSET := 0.06
const SEAM := 0.035
const SEAM_HEIGHT := 0.056
const PIN_SIZE := 0.07
const PIN_HEIGHT := 0.018
const PIN_GRID := 3
const SOCKET_SHARE := 0.36

const BED_COLOR := Color(0.05, 0.055, 0.07)
const FIELD_COLOR := Color(0.085, 0.09, 0.11)
const BRASS := Color(0.78, 0.6, 0.3)
const PIN_COLOR := Color(0.7, 0.56, 0.3)
const SEAM_IDLE := Color(0.12, 0.3, 0.36)
const SEAM_ON := Color(0.3, 0.75, 0.88)
const SEAM_DISCHARGE := Color(0.62, 0.4, 1.0)
const SEAM_EMPTY := Color(0.05, 0.06, 0.08)
const SOCKET_DARK := Color(0.12, 0.12, 0.14)
const INK := Color(0.75, 0.78, 0.86)
const MUTED := Color(0.4, 0.42, 0.5)
## Der Würfel-Geist einer Seelen-Karte: angeheftet voll, unter dem Zeiger gedämpft.
const SOUL_PREVIEW_PINNED := 1.0
const SOUL_PREVIEW_HOVER := 0.6
const IGNITE_TIME := 0.5
const IGNITE_FLASH := Color(1.0, 0.97, 0.85)

var _built_key := ""
var _bays: Array[Dictionary] = []
var _key_rects := {}
var _state: Array = []
var _writes := 0
## Je Bucht die vorgeführte Seele {essence, pinned}; {} = keine.
var _soul_preview: Array = []
## Je Bucht der Rest des Zünd-Blitzes (1 → 0).
var _ignite: Array = []

func _ready() -> void:
	set_process(false)

## parts: {bench, bays[6], nets[6] (die sechs Zellen einer Spalte), sockets[6], plates[6],
## cell} in Display-Pixeln; to_world(px) ->
## Weltpunkt auf dem Tisch. Nur ein neuer Grundriß baut.
func setup(parts: Dictionary, to_world: Callable) -> void:
	var key := var_to_str([parts.get("bench"), parts.get("nets"), parts.get("cell"),
		parts.get("mode"), parts.get("press"), parts.get("digits")])
	if key == _built_key:
		return
	_built_key = key
	_key_rects.clear()
	for child in get_children():
		child.free()
	_bays.clear()
	_state.clear()
	_soul_preview.clear()
	_ignite.clear()
	var bench: Rect2 = parts.get("bench", Rect2())
	if bench.size.x <= 0.0:
		return
	var steel := StationParts.steel()
	var brass := StationParts.steel(BRASS, 0.25, 0.15)
	var frame := Node3D.new()
	frame.name = "Rahmen"
	add_child(frame)
	# Der Grund deckt nur die Buchten: eine Hinweis-Zeile in der Bank bleibt Anzeige.
	var bay_rects: Array = parts.get("bays", [])
	if not bay_rects.is_empty():
		var area: Rect2 = bay_rects[0]
		for rect: Rect2 in bay_rects:
			area = area.merge(rect)
		var g := _world_rect(area, to_world)
		StationParts.box(frame, "Grund", Vector3(g.size.x, 0.02, g.size.y),
			Vector3(g.get_center().x, 0.01, g.get_center().y), StationParts.lit(BED_COLOR))
		StationParts.swarm(frame, "Kante", StationParts.frame_boxes(g.get_center(),
			g.size + Vector2.ONE * BEVEL * 2.0, g.size, 0.02, 0.04), steel)
	# Je Reihe ein Kontakt-Pad am linken Rand ihrer Marke: dort kommt der Reihen-Abgriff an.
	var pads: Array[Transform3D] = []
	for mark: Rect2 in parts.get("marks", []):
		var m := _world_rect(mark, to_world)
		pads.append(StationParts.cube(Vector3(m.size.x * 0.34, FINGER_HEIGHT, 0.1),
			Vector3(m.get_center().x, FINGER_HEIGHT * 0.5, m.position.y + 0.05)))
	if not pads.is_empty():
		StationParts.swarm(frame, "Reihenpads", pads, brass)
	for name: String in KEYS:
		if parts.has(name):
			_build_key(name, _world_rect(parts[name], to_world), steel, brass)
	var beds: Array = parts.get("nets", parts.get("beds", []))
	var sockets: Array = parts.get("sockets", [])
	var plates: Array = parts.get("plates", [])
	var cell_px := float(parts.get("cell", 0.0))
	for i in beds.size():
		_bays.append(_build_bay(i, beds[i], sockets[i] if i < sockets.size() else Rect2(),
			plates[i] if i < plates.size() else Rect2(), cell_px, to_world, brass))
		_state.append({})
		_soul_preview.append({})
		_ignite.append(0.0)

## Display-Rechteck -> Welt-Rechteck (x = Welt-X, y = Welt-Z).
static func _world_rect(rect: Rect2, to_world: Callable) -> Rect2:
	var a: Vector3 = to_world.call(rect.position)
	var b: Vector3 = to_world.call(rect.end)
	var lo := Vector2(minf(a.x, b.x), minf(a.z, b.z))
	var hi := Vector2(maxf(a.x, b.x), maxf(a.z, b.z))
	return Rect2(lo, hi - lo)

func _build_bay(i: int, bed: Rect2, socket: Rect2, plate: Rect2, cell_px: float,
		to_world: Callable, brass: Material) -> Dictionary:
	var node := Node3D.new()
	node.name = "Bucht%d" % i
	add_child(node)
	var field := StationParts.lit(FIELD_COLOR)
	var pins: Array[Transform3D] = []
	var seams: Array[Transform3D] = []
	var cell_w := 0.0
	for face in 6:
		var at := Vector2i(0, DieNet.LINE.find(face))
		var px := Rect2(bed.position + Vector2(at) * cell_px, Vector2.ONE * cell_px)
		var r := _world_rect(px, to_world)
		cell_w = r.size.x
		var c := r.get_center()
		StationParts.box(node, "Feld%d" % face, Vector3(r.size.x - FIELD_INSET * 2.0, BED_TOP,
			r.size.y - FIELD_INSET * 2.0), Vector3(c.x, BED_TOP * 0.5, c.y), field)
		var step := (r.size.x - FIELD_INSET * 4.0) / float(PIN_GRID)
		for gx in PIN_GRID:
			for gz in PIN_GRID:
				pins.append(StationParts.cube(Vector3(PIN_SIZE, PIN_HEIGHT, PIN_SIZE),
					Vector3(c.x + (float(gx) - 1.0) * step, BED_TOP - PIN_HEIGHT * 0.25,
						c.y + (float(gz) - 1.0) * step)))
		# Lichtfuge: wo die Spalte an ein Nicht-Feld grenzt.
		for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var next := at + d
			if next.x == 0 and next.y >= 0 and next.y < DieNet.LINE.size():
				continue
			# Display +x = Welt +Z, Display +y = Welt -X.
			var off := Vector3(-float(d.y) * r.size.x * 0.5, SEAM_HEIGHT * 0.5, float(d.x) * r.size.y * 0.5)
			var size := Vector3(SEAM, SEAM_HEIGHT, r.size.y) if d.y != 0 else Vector3(r.size.x, SEAM_HEIGHT, SEAM)
			if d.y != 0:
				size.z = r.size.y + SEAM
			else:
				size.x = r.size.x + SEAM
			seams.append(StationParts.cube(size, Vector3(c.x, 0.0, c.y) + off))
	StationParts.swarm(node, "Kontakte", pins, StationParts.steel(PIN_COLOR, 0.2, 0.1))
	var seam_material := StationParts.lit(SEAM_IDLE)
	StationParts.swarm(node, "Lichtfuge", seams, seam_material)
	var s := _world_rect(socket, to_world)
	var sc := s.get_center()
	var ring_material := StationParts.lit(SOCKET_DARK)
	StationParts.cyl(node, "Fassung", s.size.x * SOCKET_SHARE + 0.05, BED_TOP,
		Vector3(sc.x, BED_TOP * 0.5, sc.y), StationParts.lit(BED_COLOR))
	StationParts.ring(node, "FassungRing", s.size.x * SOCKET_SHARE, 0.07,
		Vector3(sc.x, BED_TOP, sc.y), ring_material)
	var engrave := StationParts.label(node, "Gravur", "", Vector3(sc.x - s.size.x * 0.4, BED_TOP + 0.01, sc.y),
		s.size.x * 0.16, MUTED)
	var p := _world_rect(plate, to_world)
	var pc := p.get_center()
	# Display +y = Welt -X: die Goldfinger liegen in der unteren Hälfte, die Nummer darüber.
	StationParts.box(node, "Schild", Vector3(p.size.x * 0.9, 0.02, p.size.y - FIELD_INSET * 2.0),
		Vector3(pc.x, 0.01, pc.y), StationParts.lit(BED_COLOR))
	var fingers: Array[Transform3D] = []
	var pitch := (p.size.y - FIELD_INSET * 4.0) / float(FINGERS)
	for f in FINGERS:
		fingers.append(StationParts.cube(Vector3(p.size.x * 0.38, FINGER_HEIGHT, pitch * 0.5),
			Vector3(pc.x - p.size.x * 0.24, FINGER_HEIGHT * 0.5,
				pc.y + (float(f) - float(FINGERS - 1) * 0.5) * pitch)))
	StationParts.swarm(node, "Goldfinger", fingers, brass)
	var number := StationParts.label(node, "Nummer", "", Vector3(pc.x + p.size.x * 0.2, 0.026, pc.y),
		p.size.x * 0.42, INK)
	return {"node": node, "seam": seam_material, "ring": ring_material, "engrave": engrave,
		"number": number, "cell": cell_w}

## Eine Taste als Körper: Stahlfassung um ihr Feld der Anzeige; PRÄGEN trägt zwei Schutzbügel.
func _build_key(part: String, w: Rect2, steel: Material, brass: Material) -> void:
	if w.size.x <= 0.0:
		return
	var node := Node3D.new()
	node.name = "Taste_%s" % part
	add_child(node)
	var c := w.get_center()
	StationParts.swarm(node, "Fassung", StationParts.frame_boxes(c,
		w.size + Vector2.ONE * KEY_BEZEL * 2.0, w.size, KEY_HEIGHT * 0.5, KEY_HEIGHT), steel)
	StationParts.swarm(node, "Sockel", StationParts.frame_boxes(c,
		w.size + Vector2.ONE * (KEY_BEZEL * 2.0 + 0.1), w.size + Vector2.ONE * KEY_BEZEL * 2.0,
		0.02, 0.04), brass)
	if part == "press":
		var bars: Array[Transform3D] = []
		for side: float in [-1.0, 1.0]:
			bars.append(StationParts.cube(Vector3(w.size.x + KEY_BEZEL, GUARD_HEIGHT, KEY_BEZEL * 0.6),
				Vector3(c.x, GUARD_HEIGHT * 0.5, c.y + side * (w.size.y * 0.5 + KEY_BEZEL * 0.5))))
		StationParts.swarm(node, "Buegel", bars, brass)
	_key_rects[part] = w

## Die Fassung einer Taste in Welt (x = Welt-X, y = Welt-Z); leer = nicht gebaut.
func key_rect(part: String) -> Rect2:
	return _key_rects.get(part, Rect2())

func bay_count() -> int:
	return _bays.size()

## state: {bays: [{exists, number, soul_tint (Color oder null), symbol, lit}]} - der EINE
## Schreiber; nur der Wechsel schreibt.
func seat(state: Dictionary, _hard := false) -> void:
	var bays: Array = state.get("bays", [])
	for i in _bays.size():
		var want: Dictionary = bays[i] if i < bays.size() else {}
		if want == _state[i]:
			continue
		_state[i] = want.duplicate()
		_writes += 1
		_write_bay(i, want)

func _write_bay(i: int, want: Dictionary) -> void:
	var bay := _bays[i]
	var exists := bool(want.get("exists", false))
	var seam: StandardMaterial3D = bay["seam"]
	var on := SEAM_DISCHARGE if bool(want.get("discharge", false)) else SEAM_ON
	seam.albedo_color = SEAM_EMPTY if not exists else (on if bool(want.get("lit", false)) else SEAM_IDLE)
	_write_socket(i)
	var number: Label3D = bay["number"]
	number.text = str(want.get("number", ""))
	number.modulate = INK if exists else MUTED

## Fassung und Gravur der Seele: die vorgeführte Seele schlägt die gebuchte, der Zünd-Blitz
## liegt obenauf.
func _write_socket(i: int) -> void:
	var bay := _bays[i]
	var want: Dictionary = _state[i]
	var exists := bool(want.get("exists", false))
	var tint: Variant = want.get("soul_tint")
	var symbol := str(want.get("symbol", ""))
	var share := 0.85
	var preview: Dictionary = _soul_preview[i]
	if exists and not preview.is_empty():
		var essence := String(preview["essence"])
		tint = StampShapeView.soul_glow(essence)
		symbol = Essence.symbol_of(essence)
		share = SOUL_PREVIEW_PINNED if bool(preview["pinned"]) else SOUL_PREVIEW_HOVER
	var ring: StandardMaterial3D = bay["ring"]
	var color := (tint as Color) * share if tint is Color and exists else SOCKET_DARK
	ring.albedo_color = Color(color, 1.0).lerp(IGNITE_FLASH, clampf(float(_ignite[i]), 0.0, 1.0))
	var engrave: Label3D = bay["engrave"]
	engrave.text = symbol if exists else ""
	engrave.modulate = (tint as Color).lerp(INK, 0.35) if tint is Color else MUTED

## Der Würfel-Geist einer Seelen-Karte über Bucht slot ("" = fort). Der EINE Schreiber der
## Vorschau; nur der Wechsel schreibt.
func set_soul_preview(slot: int, essence_id: String, pinned: bool) -> void:
	if slot < 0 or slot >= _bays.size():
		return
	var want := {} if essence_id == "" else {"essence": essence_id, "pinned": pinned}
	if want == _soul_preview[slot]:
		return
	_soul_preview[slot] = want
	_writes += 1
	_write_socket(slot)

func soul_preview(slot: int) -> Dictionary:
	return _soul_preview[slot] if slot >= 0 and slot < _soul_preview.size() else {}

## Der ZÜND-MOMENT: die neue Seele steht sofort in der Fassung (Endzustand zuerst), ein
## Blitz klingt darüber aus.
func ignite_soul(slot: int, essence_id: String) -> void:
	if slot < 0 or slot >= _bays.size():
		return
	_soul_preview[slot] = {}
	var want: Dictionary = (_state[slot] as Dictionary).duplicate()
	want["soul_tint"] = StampShapeView.soul_glow(essence_id)
	want["symbol"] = Essence.symbol_of(essence_id)
	_state[slot] = want
	_ignite[slot] = 1.0
	_writes += 1
	_write_socket(slot)
	set_process(true)

func igniting(slot: int) -> bool:
	return slot >= 0 and slot < _ignite.size() and float(_ignite[slot]) > 0.0

func _process(delta: float) -> void:
	var busy := false
	for i in _ignite.size():
		if float(_ignite[i]) <= 0.0:
			continue
		_ignite[i] = maxf(0.0, float(_ignite[i]) - delta / IGNITE_TIME)
		_write_socket(i)
		busy = busy or float(_ignite[i]) > 0.0
	if not busy:
		set_process(false)

func seam_color(i: int) -> Color:
	return (_bays[i]["seam"] as StandardMaterial3D).albedo_color

func ring_color(i: int) -> Color:
	return (_bays[i]["ring"] as StandardMaterial3D).albedo_color

func engraving(i: int) -> String:
	return (_bays[i]["engrave"] as Label3D).text

func number_text(i: int) -> String:
	return (_bays[i]["number"] as Label3D).text

func writes() -> int:
	return _writes

## Harter Weg: nichts fährt, also nur die Zustände vergessen und neu schreiben lassen.
func settle_hard() -> void:
	for i in _state.size():
		_state[i] = {"_": true}
		_soul_preview[i] = {}
		_ignite[i] = 0.0
	set_process(false)
