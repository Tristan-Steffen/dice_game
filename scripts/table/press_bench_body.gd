class_name PressBenchBody
extends Node3D
## Das GEHÄUSE der PRÄGEBANK (Pläne docs/plan_block_brett.md, docs/plan_werkstatt_kreuz.md): EIN Körper, SOCKEL Welt
## hoch. Links das BRETT als Wanne mit Metallkante, darin je Würfel eine SCHIENE mit Kontaktbett (Bucht = Brett × 6 +
## Spalte), darüber die Ampulle der Essenz und die Nummer mit dem Strich des Würfelrahmens; die Blocknummer steht als
## Plakette im Rand. Rechts daneben die Öffnung der Matrix (DigitMatrixBody), der INFO-SCHIRM im erhabenen Rahmen und die
## TASTEN. Schirm und Tasten tragen das Bild der Anzeige auf ihrer Oberseite. Die aufgeklappten Würfel gehören
## scene_root. Gebaut aus den gemeldeten Display-Rechtecken der PressBenchView, geschrieben nur über seat().

## Oberseite des Gehäuses und Boden des Bretts.
const SOCKEL := 1.0
## Oberseite der Tasten und des Schirms (dort mißt der Zeiger), ihr Rahmen.
const KEY_TOP := 1.14
const INFO_TOP := 1.03
const INFO_FRAME := Vector2(0.16, 0.14)
const INFO_ACCENT := Color(1.0, 0.8, 0.24)
const SURFACE := Color(0.13, 0.145, 0.2)
const TUB := Color(0.03, 0.033, 0.045)
## Die Schiene eines Würfels: Breite als Anteil der Zelle, Metall, und matt, wenn der Block geprägt ist.
const RAIL_SHARE := 0.93
const RAIL_H := 0.02
const RAIL_COLOR := Color(0.17, 0.185, 0.24)
const RAIL_SPENT := Color(0.07, 0.075, 0.095)
const TUB_EDGE := Color(0.44, 0.5, 0.7)
const TUB_EDGE_SPENT := Color(0.13, 0.14, 0.17)
const WALL_PROUD := 0.008
const WALL_RIB := 0.06
const WALL_RIB_PITCH := 1.92
const WALL_LINE := 0.035
const WALL_COLOR := Color(0.34, 0.37, 0.44)
const WALL_GLOW := Color(0.16, 0.6, 0.62)
## Oberkante des Betts über dem Sockel - darauf ruht die Unterseite der Platten.
const BED_TOP := 0.05
## Was auf dem Brett steht, steht so hoch über dem Tisch.
const BOARD_TOP := SOCKEL + BED_TOP
const BEVEL := 0.06
## Der Stahlring einer Taste.
const KEY_BEZEL := 0.12
const KEYS: Array[String] = ["press", "digits", "discharge", "done"]
## ENTLADEN: Saum am Ring, violett wie Energie, solange es an ist.
const DISCHARGE_IDLE := Color(0.12, 0.1, 0.18)
const DISCHARGE_ON := Color(0.6, 0.38, 0.95)
## FERTIG ruft: Goldsaum am Ring; ANWENDEN ohne Plan trägt mattes Metall statt Messing.
const DONE_CALL := Color(1.0, 0.72, 0.15)
const KEY_DULL := Color(0.16, 0.17, 0.2)
const TAG_SPENT := Color(0.34, 0.37, 0.45)
const DENY_COLOR := Color(1.0, 0.3, 0.3)
const FIELD_INSET := 0.06
## Der Strich unter der Nummer, in der Farbe des Würfelrahmens.
const STROKE := Vector2(0.09, 0.72)
const PIN_SIZE := 0.07
const PIN_HEIGHT := 0.018
const PIN_GRID := 3
## Die AMPULLE über der Spalte: Länge, halbe Tiefe und Höhe, Zeichen; ihre zwei STUTZEN laufen in
## den Kantenrahmen der ersten Seite (SPOUT_AT = Mitte des Rahmenbalkens).
const VIAL_LEN := 1.96
const VIAL_HALF := Vector2(0.52, 0.3)
const VIAL_SIGN := 0.95
const VIAL_SIGN_LEAN := 0.22
const SPOUT := Vector2(0.09, 0.12)
const SPOUT_AT := 0.88
const SPOUT_REACH := 0.24
const SPOUT_GAIN := 0.9

const BED_COLOR := Color(0.05, 0.055, 0.07)
const FIELD_COLOR := Color(0.085, 0.09, 0.11)
const BRASS := Color(0.78, 0.6, 0.3)
const PIN_COLOR := Color(0.7, 0.56, 0.3)
const STROKE_PLAIN := Color(0.62, 0.66, 0.78)
const STROKE_DARK := Color(0.14, 0.15, 0.19)
const STROKE_DISCHARGE := Color(0.62, 0.4, 1.0)
const SOCKET_DARK := Color(0.12, 0.12, 0.14)
const INK := Color(0.9, 0.92, 1.0)
const MUTED := Color(0.4, 0.42, 0.5)
## Der Würfel-Geist einer Essenz-Karte: angeheftet voll, unter dem Zeiger gedämpft; so viel steht
## schon in der Ampulle.
const SOUL_PREVIEW_FILL := 0.2
const SOUL_PREVIEW_PINNED := 1.0
const SOUL_PREVIEW_HOVER := 0.6
## So lange steigt die Flüssigkeit in der Ampulle; danach laufen die Kanten (DieBloom.pour).
const IGNITE_TIME := 0.45
## Der GEIST des Stempels in der Hand: deckende Fläche über alle Felder samt Fugen, Saum um die Form.
const GHOST_FILL_Y := 0.062
const GHOST_FILL_H := 0.008
const GHOST_FILL := 0.5
const GHOST_EDGE_W := 0.13
const GHOST_EDGE_H := 0.05
const GHOST_EDGE := 3.0
const GHOST_PULSE_SPEED := 5.0
const GHOST_PULSE := 0.25
## Die HEFTUNG: dieselbe Form knapp unter dem Geist, ohne Puls.
const PINS_Y := 0.056
const PINS_STEP := 0.0015
const PINS_FILL := 0.4
const PINS_EDGE := 2.2

var _built_key := ""
var _bays: Array[Dictionary] = []
var _key_rects := {}
## ENTLADEN: {node, field}; {} = nicht gebaut.
var _discharge_key := {}
var _discharge_want := {}
## ANWENDEN: seine Messingteile; FERTIG: sein Saum.
var _press_metal: Array[GeometryInstance3D] = []
var _press_brass: Material
var _press_dull: Material
var _done_seam: Node3D
var _tag := {}
var _tag_want := {}
var _calls := {}
var _state: Array = []
var _writes := 0
## Je Bucht die vorgeführte Essenz {essence, pinned}; {} = keine.
var _soul_preview: Array = []
## Je Bucht, was der Ampulle noch fehlt (1 → 0).
var _ignite: Array = []
var _sockel: Node3D
var _tub_edge: GeometryInstance3D
var _spent: Variant = null
var _ghost_node: Node3D
var _ghost_key: Variant = null
var _pins_node: Node3D
var _pins_want: Array = []
var _ghost_fill: StandardMaterial3D
var _ghost_edge: StandardMaterial3D
var _ghost_tint := Color.WHITE

func _ready() -> void:
	set_process(false)

## parts: PressBenchView.layout in Display-Pixeln; to_world(px) -> Weltpunkt auf dem Tisch; skin trägt das Bild der
## Anzeige (null = dunkel). Nur ein neuer Grundriß baut.
func setup(parts: Dictionary, to_world: Callable, skin: Material = null) -> void:
	var key := var_to_str([parts.get("bench"), parts.get("nets"), parts.get("cell"), parts.get("press"), parts.get("matrix"), parts.get("discharge")])
	if key == _built_key:
		return
	_built_key = key
	_key_rects.clear()
	_discharge_key = {}
	_discharge_want = {}
	_press_metal.clear()
	_press_dull = StationParts.steel(KEY_DULL, 0.25, 0.0)
	_done_seam = null
	_tag = {}
	_tag_want = {}
	_calls = {}
	for child in get_children():
		child.free()
	_bays.clear()
	_state.clear()
	_soul_preview.clear()
	_ignite.clear()
	_tub_edge = null
	_spent = null
	_sockel = null
	_ghost_node = null
	_ghost_key = null
	_pins_node = null
	_pins_want = []
	var bench: Rect2 = parts.get("bench", Rect2())
	if bench.size.x <= 0.0:
		return
	var steel := StationParts.steel()
	var brass := StationParts.steel(BRASS, 0.25, 0.15)
	var face: Material = skin if skin != null else StationParts.lit(TUB)
	for name: String in KEYS:
		if parts.has(name):
			_build_key(name, _world_rect(parts[name], to_world), steel, brass, face)
	var s := _world_rect(bench, to_world)
	var tub := _world_rect(parts.get("board", Rect2()), to_world)
	var body: Array[Transform3D] = []
	for part in StationParts.around(s, _world_rect(parts.get("matrix", Rect2(bench.end, Vector2.ZERO)), to_world)):
		body.append(StationParts.slab(part, 0.0, SOCKEL))
	StationParts.swarm(self, "Gehaeuse", body, StationParts.lit(SURFACE))
	StationParts.swarm(self, "Gehaeusekante", StationParts.frame_boxes(s.get_center(), s.size, s.size - Vector2.ONE * BEVEL * 2.0,
		SOCKEL + 0.01, 0.04), steel)
	_build_walls(s)
	StationParts.swarm(self, "Wanne", [StationParts.slab(tub, SOCKEL, SOCKEL + 0.004)] as Array[Transform3D], StationParts.lit(TUB))
	_tub_edge = StationParts.swarm(self, "Wannenkante", StationParts.frame_boxes(tub.get_center(), tub.size + Vector2.ONE * BEVEL * 2.0, tub.size,
		SOCKEL + 0.02, 0.06), StationParts.lit(TUB_EDGE))
	_build_info(_world_rect(parts.get("info", Rect2()), to_world), steel, face)
	_build_tag(parts.get("tag", Rect2()), to_world)
	_sockel = Node3D.new()
	_sockel.name = "Brett"
	_sockel.position.y = SOCKEL
	add_child(_sockel)
	var beds: Array = parts.get("nets", parts.get("beds", []))
	var sockets: Array = parts.get("sockets", [])
	var plates: Array = parts.get("plates", [])
	var cell_px := float(parts.get("cell", 0.0))
	for i in beds.size():
		_bays.append(_build_bay(i, beds[i], sockets[i] if i < sockets.size() else Rect2(),
			plates[i] if i < plates.size() else Rect2(), cell_px, to_world))
		_state.append({})
		_soul_preview.append({})
		_ignite.append(0.0)

## Der INFO-SCHIRM: erhabener Rahmen, links der goldene Strich, darin das Bild der Anzeige.
func _build_info(w: Rect2, steel: Material, face: Material) -> void:
	if w.size.x <= 0.0:
		return
	StationParts.swarm(self, "Schirm", [StationParts.slab(w, SOCKEL, INFO_TOP)] as Array[Transform3D], face)
	StationParts.swarm(self, "Schirmrahmen", StationParts.frame_boxes(w.get_center(), w.size + Vector2.ONE * INFO_FRAME.x * 2.0, w.size,
		SOCKEL + INFO_FRAME.y * 0.5, INFO_FRAME.y), steel)
	StationParts.swarm(self, "Schirmstrich", [StationParts.slab(Rect2(w.position, Vector2(w.size.x, 0.14)), SOCKEL, INFO_TOP + 0.05)] as Array[Transform3D],
		StationParts.lit(INFO_ACCENT))

## Die PLAKETTE im Rand links am Brett nennt den Block, der aufliegt: golden, solange er eine Prägung
## nimmt, sonst grau.
func _build_tag(px: Rect2, to_world: Callable) -> void:
	if px.size.x <= 0.0:
		return
	var w := _world_rect(px, to_world)
	var c := w.get_center()
	StationParts.swarm(self, "Plakette", [StationParts.slab(w, SOCKEL, SOCKEL + 0.02)] as Array[Transform3D], StationParts.lit(TUB))
	var rim := StationParts.lit(TAG_SPENT)
	StationParts.swarm(self, "Plakettenrand", StationParts.frame_boxes(c, w.size, w.size - Vector2.ONE * 0.12,
		SOCKEL + 0.03, 0.04), rim)
	_tag = {"rim": rim, "label": StationParts.label(self, "Blocknummer", "", Vector3(c.x, SOCKEL + 0.03, c.y),
		w.size.x * 0.8, TAG_SPENT)}

func _write_tag(want: Dictionary, hard: bool) -> void:
	if _tag.is_empty() or (want == _tag_want and not hard):
		return
	_tag_want = want.duplicate()
	_writes += 1
	var tone := DONE_CALL if bool(want.get("free", false)) else TAG_SPENT
	(_tag["rim"] as StandardMaterial3D).albedo_color = tone
	(_tag["label"] as Label3D).text = String(want.get("text", ""))
	(_tag["label"] as Label3D).modulate = tone

## Die vier Wände des Gehäuses: gebürstete Paneele mit Rippen und einer Lichtlinie am Fuß - der
## Lack allein liest als schwarzes Loch.
func _build_walls(s: Rect2) -> void:
	var c := s.get_center()
	var h := SOCKEL - 0.02
	var panels: Array[Transform3D] = []
	var ribs: Array[Transform3D] = []
	var lines: Array[Transform3D] = []
	for side: float in [-1.0, 1.0]:
		var x := c.x + side * (s.size.x * 0.5 + WALL_PROUD * 0.5)
		panels.append(StationParts.cube(Vector3(WALL_PROUD, h, s.size.y), Vector3(x, h * 0.5, c.y)))
		lines.append(StationParts.cube(Vector3(WALL_PROUD + 0.01, WALL_LINE, s.size.y - 0.2), Vector3(x, 0.07, c.y)))
		var z := c.y + side * (s.size.y * 0.5 + WALL_PROUD * 0.5)
		panels.append(StationParts.cube(Vector3(s.size.x, h, WALL_PROUD), Vector3(c.x, h * 0.5, z)))
		lines.append(StationParts.cube(Vector3(s.size.x - 0.2, WALL_LINE, WALL_PROUD + 0.01), Vector3(c.x, 0.07, z)))
		var count := maxi(1, int(round(s.size.x / WALL_RIB_PITCH)))
		for i in range(1, count):
			ribs.append(StationParts.cube(Vector3(WALL_RIB, h, WALL_PROUD + 0.012),
				Vector3(s.position.x + s.size.x * float(i) / float(count), h * 0.5, z)))
		var across := maxi(1, int(round(s.size.y / WALL_RIB_PITCH)))
		for i in range(1, across):
			ribs.append(StationParts.cube(Vector3(WALL_PROUD + 0.012, h, WALL_RIB),
				Vector3(x, h * 0.5, s.position.y + s.size.y * float(i) / float(across))))
	StationParts.swarm(self, "Sockelwand", panels, StationParts.steel(WALL_COLOR, 0.55))
	StationParts.swarm(self, "Sockelrippen", ribs, StationParts.steel())
	StationParts.swarm(self, "Sockellicht", lines, StationParts.lit(WALL_GLOW))

## Display-Rechteck -> Welt-Rechteck (x = Welt-X, y = Welt-Z).
static func _world_rect(rect: Rect2, to_world: Callable) -> Rect2:
	return StationParts.world_rect(rect, to_world)

func _build_bay(i: int, bed: Rect2, socket: Rect2, plate: Rect2, cell_px: float,
		to_world: Callable) -> Dictionary:
	var node := Node3D.new()
	node.name = "Bucht%d" % i
	_sockel.add_child(node)
	var field := StationParts.lit(FIELD_COLOR)
	var pins: Array[Transform3D] = []
	var cell_w := 0.0
	var cells: Array[Rect2] = []
	cells.resize(DieNet.LINE.size())
	for face in 6:
		var at := Vector2i(0, DieNet.LINE.find(face))
		var px := Rect2(bed.position + Vector2(at) * cell_px, Vector2.ONE * cell_px)
		var r := _world_rect(px, to_world)
		cells[at.y] = r
		cell_w = r.size.x
		var c := r.get_center()
		# Das Feld trägt nur die Platte; die Luft der Teilung bleibt dunkel.
		var inner := r.size / DieBloom.LINE_PITCH - Vector2.ONE * FIELD_INSET * 2.0
		StationParts.box(node, "Feld%d" % face, Vector3(inner.x, BED_TOP, inner.y),
			Vector3(c.x, BED_TOP * 0.5, c.y), field)
		var step := (inner.x - FIELD_INSET * 2.0) / float(PIN_GRID)
		for gx in PIN_GRID:
			for gz in PIN_GRID:
				pins.append(StationParts.cube(Vector3(PIN_SIZE, PIN_HEIGHT, PIN_SIZE),
					Vector3(c.x + (float(gx) - 1.0) * step, BED_TOP - PIN_HEIGHT * 0.25,
						c.y + (float(gz) - 1.0) * step)))
	StationParts.swarm(node, "Kontakte", pins, StationParts.steel(PIN_COLOR, 0.2, 0.1))
	# Die Schiene trägt alles, was zu diesem Würfel gehört.
	var whole := _world_rect(bed.merge(plate), to_world)
	var wide := whole.size.y * RAIL_SHARE
	var rail := StationParts.swarm(node, "Schiene", [StationParts.slab(Rect2(whole.position.x, whole.get_center().y - wide * 0.5, whole.size.x, wide), 0.0, RAIL_H)] as Array[Transform3D],
		StationParts.steel(RAIL_COLOR, 0.3))
	var s := _world_rect(socket, to_world)
	var sc := s.get_center()
	StationParts.box(node, "Fassung", Vector3(VIAL_HALF.x * 2.0 + 0.3, BED_TOP, VIAL_LEN + 0.16),
		Vector3(sc.x, BED_TOP * 0.5, sc.y), StationParts.lit(BED_COLOR))
	var vial := EssenceVial.lying(node, VIAL_LEN, VIAL_HALF, Vector3(sc.x, BED_TOP, sc.y), VIAL_SIGN,
		VIAL_SIGN_LEAN)
	var spout_material := StationParts.lit(SOCKET_DARK)
	var spouts: Array[Transform3D] = []
	var spout_from := s.position.x - SPOUT_REACH
	for side: float in [-1.0, 1.0]:
		spouts.append(StationParts.cube(Vector3(sc.x - spout_from, SPOUT.y, SPOUT.x),
			Vector3((sc.x + spout_from) * 0.5, BED_TOP + SPOUT.y * 0.5, sc.y + side * SPOUT_AT)))
	StationParts.swarm(node, "Stutzen", spouts, spout_material)
	var p := _world_rect(plate, to_world)
	var pc := p.get_center()
	var stroke := StationParts.lit(STROKE_DARK)
	StationParts.swarm(node, "Strich", [StationParts.slab(Rect2(p.position.x + 0.03, pc.y - wide * STROKE.y * 0.5, STROKE.x, wide * STROKE.y), 0.0, 0.05)] as Array[Transform3D], stroke)
	var number := StationParts.label(node, "Nummer", "", Vector3(pc.x + 0.06, 0.03, pc.y), p.size.x * 0.84, INK)
	number.font = DieFaceDisplay.NUMBER_FONT
	return {"node": node, "stroke": stroke, "rail": rail, "vial": vial, "spouts": spout_material, "tone": SOCKET_DARK,
		"number": number, "cell": cell_w, "cells": cells}

## Eine Taste als Körper: ein Block mit Stahlring, oben das Bild der Anzeige; ANWENDEN trägt einen Messingring.
func _build_key(part: String, w: Rect2, steel: Material, brass: Material, face: Material) -> void:
	if w.size.x <= 0.0:
		return
	var node := Node3D.new()
	node.name = "Taste_%s" % part
	add_child(node)
	var c := w.get_center()
	StationParts.swarm(node, "Flaeche", [StationParts.slab(w, SOCKEL, KEY_TOP)] as Array[Transform3D], face)
	var ring := StationParts.swarm(node, "Fassung", StationParts.frame_boxes(c, w.size + Vector2.ONE * KEY_BEZEL * 2.0, w.size,
		(SOCKEL + KEY_TOP) * 0.5 + 0.02, KEY_TOP - SOCKEL + 0.04), steel)
	if part == "press":
		_press_brass = brass
		_press_metal = [ring]
	if part == "done":
		_done_seam = StationParts.swarm(node, "Saum", StationParts.frame_boxes(c, w.size,
			w.size - Vector2.ONE * 0.16, KEY_TOP + 0.01, 0.04), StationParts.lit(DONE_CALL))
		_done_seam.visible = false
	if part == "discharge":
		# Ein Leuchtsaum innen am Ring; die Schrift malt die Anzeige darunter.
		var field := StationParts.lit(DISCHARGE_IDLE)
		StationParts.swarm(node, "Saum", StationParts.frame_boxes(c, w.size, w.size - Vector2.ONE * 0.16,
			KEY_TOP + 0.01, 0.04), field)
		node.visible = false
		_discharge_key = {"node": node, "field": field}
	_key_rects[part] = w

## Die Fassung einer Taste in Welt (x = Welt-X, y = Welt-Z); leer = nicht gebaut.
func key_rect(part: String) -> Rect2:
	return _key_rects.get(part, Rect2())

func bay_count() -> int:
	return _bays.size()

## state: {bays: [{exists, number, soul_tint (Color oder null), symbol, rarity, lit, discharge}], spent (der Block ist
## geprägt), ghost, pins, keys, tag, discharge_key} - der EINE Schreiber; nur der Wechsel schreibt.
func seat(state: Dictionary, hard := false) -> void:
	_write_discharge_key(state.get("discharge_key", {}), hard)
	_write_calls(state.get("keys", {}), hard)
	_write_tag(state.get("tag", {}), hard)
	_write_pins(state.get("pins", []), hard)
	_write_ghost(state.get("ghost", {}), hard)
	var spent := bool(state.get("spent", false))
	if _tub_edge != null and (hard or spent != _spent):
		_spent = spent
		_writes += 1
		_tub_edge.material_override = StationParts.lit(TUB_EDGE_SPENT if spent else TUB_EDGE)
		for i in _bays.size():
			(_bays[i]["rail"] as GeometryInstance3D).material_override = StationParts.steel(RAIL_SPENT if spent else RAIL_COLOR, 0.3)
			_write_bay(i, _state[i])
	var bays: Array = state.get("bays", [])
	for i in _bays.size():
		var want: Dictionary = bays[i] if i < bays.size() else {}
		if want == _state[i]:
			continue
		# Der Würfel hat sich aufgeklappt: seine Kugel taucht ein, die Ampulle füllt sich.
		if not hard and bool(want.get("lit", false)) and want.get("soul_tint") is Color \
				and (_state[i] as Dictionary).get("lit") == false:
			_ignite[i] = 1.0
			set_process(true)
		_state[i] = want.duplicate()
		_writes += 1
		_write_bay(i, want)

## ghost {cells: [Vector2i(Spalte, Reihe)], tint, valid}: nur ein Wechsel der Form baut, der Puls läuft je Bild.
func _write_ghost(want: Dictionary, hard: bool) -> void:
	if _sockel == null:
		return
	var key: Variant = null if want.is_empty() else [want.get("cells", []), want.get("tint"), want.get("valid")]
	if hard or key != _ghost_key:
		_ghost_key = key
		_writes += 1
		_build_ghost(want)
	if _ghost_node != null:
		var beat := 1.0 + GHOST_PULSE * sin(Time.get_ticks_msec() * 0.001 * GHOST_PULSE_SPEED)
		_ghost_fill.albedo_color = Color(_ghost_tint * GHOST_FILL * beat, 1.0)
		_ghost_edge.albedo_color = Color(_ghost_tint * GHOST_EDGE * beat, 1.0)

func _build_ghost(want: Dictionary) -> void:
	if _ghost_node != null:
		_ghost_node.free()
		_ghost_node = null
	var cells: Array = want.get("cells", [])
	if cells.is_empty():
		return
	_ghost_tint = want.get("tint", Color.WHITE) if bool(want.get("valid", false)) else DENY_COLOR
	var boxes := _shape_boxes(cells, GHOST_FILL_Y)
	var fills: Array[Transform3D] = boxes["fills"]
	var edges: Array[Transform3D] = boxes["edges"]
	if fills.is_empty():
		return
	_ghost_node = Node3D.new()
	_ghost_node.name = "Geist"
	_sockel.add_child(_ghost_node)
	_ghost_fill = StationParts.lit(_ghost_tint * GHOST_FILL)
	_ghost_edge = StationParts.lit(_ghost_tint * GHOST_EDGE)
	StationParts.swarm(_ghost_node, "Flaeche", fills, _ghost_fill)
	var seam := StationParts.swarm(_ghost_node, "Saum", edges, _ghost_edge)
	seam.set_meta("boxes", edges.size())

## Flächen und Außensaum einer Form auf dem Brett, ab Höhe base.
func _shape_boxes(cells: Array, base: float) -> Dictionary:
	var fills: Array[Transform3D] = []
	var edges: Array[Transform3D] = []
	for at: Vector2i in cells:
		if at.x < 0 or at.x >= _bays.size():
			continue
		var rects: Array = _bays[at.x].get("cells", [])
		if at.y < 0 or at.y >= rects.size():
			continue
		var r: Rect2 = rects[at.y]
		var c := r.get_center()
		fills.append(StationParts.cube(Vector3(r.size.x, GHOST_FILL_H, r.size.y), Vector3(c.x, base, c.y)))
		# Saum nur, wo die Form endet; Display +x = Welt +Z, Display +y = Welt -X.
		var y := base + GHOST_EDGE_H * 0.5
		if not cells.has(at + Vector2i(1, 0)):
			edges.append(StationParts.cube(Vector3(r.size.x + GHOST_EDGE_W, GHOST_EDGE_H, GHOST_EDGE_W), Vector3(c.x, y, r.end.y)))
		if not cells.has(at + Vector2i(-1, 0)):
			edges.append(StationParts.cube(Vector3(r.size.x + GHOST_EDGE_W, GHOST_EDGE_H, GHOST_EDGE_W), Vector3(c.x, y, r.position.y)))
		if not cells.has(at + Vector2i(0, 1)):
			edges.append(StationParts.cube(Vector3(GHOST_EDGE_W, GHOST_EDGE_H, r.size.y + GHOST_EDGE_W), Vector3(r.position.x, y, c.y)))
		if not cells.has(at + Vector2i(0, -1)):
			edges.append(StationParts.cube(Vector3(GHOST_EDGE_W, GHOST_EDGE_H, r.size.y + GHOST_EDGE_W), Vector3(r.end.x, y, c.y)))
	return {"fills": fills, "edges": edges}

## Je GEHEFTETEM Stempel {cells, tint} derselbe Umriß wie der Geist, ruhig; der spätere liegt obenauf.
func _write_pins(want: Array, hard: bool) -> void:
	if _sockel == null or (want == _pins_want and not hard):
		return
	_pins_want = want.duplicate(true)
	_writes += 1
	if _pins_node != null:
		_pins_node.free()
		_pins_node = null
	if want.is_empty():
		return
	_pins_node = Node3D.new()
	_pins_node.name = "Heftungen"
	_sockel.add_child(_pins_node)
	for k in want.size():
		var boxes := _shape_boxes(want[k]["cells"], PINS_Y + PINS_STEP * float(k))
		var tint: Color = want[k]["tint"]
		StationParts.swarm(_pins_node, "Flaeche%d" % k, boxes["fills"], StationParts.lit(Color(tint * PINS_FILL, 1.0)))
		StationParts.swarm(_pins_node, "Saum%d" % k, boxes["edges"], StationParts.lit(Color(tint * PINS_EDGE, 1.0)))

## So viele Heftungen stehen umrissen auf dem Brett.
func pin_count() -> int:
	return _pins_want.size() if _pins_node != null else 0

## Die Felder des Geists (Spalte, Reihe); leer = keiner.
func ghost_cells() -> Array:
	return (_ghost_key as Array)[0] if _ghost_key is Array and _ghost_node != null else []

## ENTLADEN {shown, on}: steht nur mit dem Entlader, leuchtet violett, solange es an ist.
func _write_discharge_key(want: Dictionary, hard: bool) -> void:
	if _discharge_key.is_empty() or (want == _discharge_want and not hard):
		return
	_discharge_want = want.duplicate()
	_writes += 1
	(_discharge_key["node"] as Node3D).visible = bool(want.get("shown", false))
	(_discharge_key["field"] as StandardMaterial3D).albedo_color = DISCHARGE_ON if bool(want.get("on", false)) \
		else DISCHARGE_IDLE

## keys {press, done}: welche Taste ruft (PressBenchView.key_state).
func _write_calls(want: Dictionary, hard: bool) -> void:
	if _done_seam == null or (want == _calls and not hard):
		return
	_calls = want.duplicate()
	_writes += 1
	_done_seam.visible = bool(want.get("done", false))
	for part in _press_metal:
		part.material_override = _press_brass if bool(want.get("press", false)) else _press_dull

## Was gerade ruft: {press, done}.
func key_calls() -> Dictionary:
	return {"press": not _press_metal.is_empty() and _press_metal[0].material_override == _press_brass,
		"done": _done_seam != null and _done_seam.visible}

## Steht die Taste ENTLADEN, und ist sie an? {shown, on}.
func discharge_key_state() -> Dictionary:
	if _discharge_key.is_empty():
		return {"shown": false, "on": false}
	return {"shown": (_discharge_key["node"] as Node3D).visible,
		"on": (_discharge_key["field"] as StandardMaterial3D).albedo_color == DISCHARGE_ON}

func _write_bay(i: int, want: Dictionary) -> void:
	var bay := _bays[i]
	var exists := bool(want.get("exists", false))
	var tint: Variant = want.get("soul_tint")
	var tone: Color = tint if tint is Color else STROKE_PLAIN
	if bool(want.get("discharge", false)):
		tone = STROKE_DISCHARGE
	(bay["stroke"] as StandardMaterial3D).albedo_color = Color(tone, 1.0) if exists and not bool(_spent) else STROKE_DARK
	_write_socket(i)
	var number: Label3D = bay["number"]
	number.text = str(want.get("number", ""))
	number.modulate = INK if exists and not bool(_spent) else MUTED

## Ampulle und Stutzen: die vorgeführte Essenz schlägt die gebuchte und steht erst am Boden der
## Ampulle; die Stutzen leuchten, sobald sie voll ist.
func _write_socket(i: int) -> void:
	var bay := _bays[i]
	var want: Dictionary = _state[i]
	var exists := bool(want.get("exists", false))
	var tint: Variant = want.get("soul_tint")
	var symbol := str(want.get("symbol", ""))
	var share := 0.85
	var rarity := int(want.get("rarity", 0))
	var level := 1.0 - clampf(float(_ignite[i]), 0.0, 1.0)
	var preview: Dictionary = _soul_preview[i]
	if exists and not preview.is_empty():
		var essence := String(preview["essence"])
		tint = StampShapeView.soul_glow(essence)
		symbol = Essence.symbol_of(essence)
		rarity = EssenceVial.rarity_of(essence)
		level = SOUL_PREVIEW_FILL
		share = SOUL_PREVIEW_PINNED if bool(preview["pinned"]) else SOUL_PREVIEW_HOVER
	var filled: bool = exists and tint is Color
	var glow: Color = tint if tint is Color else SOCKET_DARK
	bay["tone"] = Color(glow * share, 1.0) if filled else SOCKET_DARK
	EssenceVial.seat(bay["vial"], symbol if filled else "", glow, rarity, level, share / 0.85)
	var spouts: StandardMaterial3D = bay["spouts"]
	spouts.albedo_color = Color(DieFaceDisplay.intense(glow) * SPOUT_GAIN, 1.0) if filled and level >= 1.0 else SOCKET_DARK

## Der Würfel-Geist einer Essenz-Karte über Bucht slot ("" = fort). Der EINE Schreiber der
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

## Der ZÜND-MOMENT: die neue Essenz ist sofort gesetzt (Endzustand zuerst), dann steigt sie in
## ihrer Ampulle.
func ignite_soul(slot: int, essence_id: String) -> void:
	if slot < 0 or slot >= _bays.size():
		return
	_soul_preview[slot] = {}
	var want: Dictionary = (_state[slot] as Dictionary).duplicate()
	want["soul_tint"] = StampShapeView.soul_glow(essence_id)
	want["symbol"] = Essence.symbol_of(essence_id)
	want["rarity"] = EssenceVial.rarity_of(essence_id)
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

func stroke_color(i: int) -> Color:
	return (_bays[i]["stroke"] as StandardMaterial3D).albedo_color

func spent() -> bool:
	return bool(_spent)

## Der Ton der Ampulle (SOCKET_DARK = leer), ihr Zeichen und ihr Füllstand.
func vial_color(i: int) -> Color:
	return _bays[i]["tone"]

func vial_sign(i: int) -> String:
	return (_bays[i]["vial"]["sign"] as Label3D).text

func vial_fill(i: int) -> float:
	return float((_bays[i]["vial"]["skin"] as ShaderMaterial).get_shader_parameter("fill"))

func number_text(i: int) -> String:
	return (_bays[i]["number"] as Label3D).text

func writes() -> int:
	return _writes

## Harter Weg: nichts fährt, also nur die Zustände vergessen und neu schreiben lassen.
func settle_hard() -> void:
	_spent = null
	_discharge_want = {"_": true}
	_calls = {"_": true}
	for i in _state.size():
		_state[i] = {"_": true}
		_soul_preview[i] = {}
		_ignite[i] = 0.0
	set_process(false)
