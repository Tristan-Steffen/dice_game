class_name PressBenchBody
extends Node3D
## Der Körper der PRÄGEBANK (Plan docs/plan_block_brett.md): ein
## SOCKEL, SOCKEL Welt hoch, trägt das BRETT - je Würfel eine SPALTE als KONTAKTBETT (Bucht =
## Brett × 6 + Spalte), darüber die Fassung der Essenz und ganz oben das Nummernschild. Vorn am
## Sockel das BAND: vier LESER (Fenster
## mit Mini-Form und Wert, darunter Schlitz, Lampe, Klemme und Lippe); die TASTEN (PRÄGEN,
## ENDZIFFER, ENTLADEN nur mit dem Entlader, FERTIG) stehen auf dem Tisch. Die
## aufgeklappten Würfel und die Riegel gehören scene_root. Gebaut aus den gemeldeten
## Display-Rechtecken der PressBenchView, geschrieben nur über seat(). Unbeleuchtet.

## Der Sockel: so hoch steht das Brett, auf dieser Höhe liegt der Schlitz eines Lesers.
const SOCKEL := 1.0
const WALL_PROUD := 0.008
const WALL_RIB := 0.06
const WALL_RIB_PITCH := 1.92
const WALL_LINE := 0.035
const WALL_COLOR := Color(0.34, 0.37, 0.44)
const WALL_GLOW := Color(0.16, 0.6, 0.62)
const SLOT_Y := 0.5
## Oberkante des Betts über dem Sockel - darauf ruht die Unterseite der Platten.
const BED_TOP := 0.05
## Was auf dem Brett steht, steht so hoch über dem Tisch.
const BOARD_TOP := SOCKEL + BED_TOP
const MAW := Vector2(0.34, 1.86)
const LAMP_R := 0.11
const LIP_H := 0.05
const RAIL_W := 0.08
const READER_EMPTY := Color(0.23, 0.27, 0.44)
const WINDOW_COLOR := Color(0.012, 0.016, 0.026)
const VALUE_H := 0.42
const BEVEL := 0.06
## Fassung einer Taste: Breite und Höhe des Stahlrings, die Schutzbügel von PRÄGEN höher.
const KEY_BEZEL := 0.12
const KEY_HEIGHT := 0.16
const GUARD_HEIGHT := 0.3
const KEYS: Array[String] = ["press", "digits", "discharge", "done", "merge"]
## ENTLADEN: Saum am Ring, violett wie Energie, solange es an ist.
const DISCHARGE_IDLE := Color(0.12, 0.1, 0.18)
const DISCHARGE_ON := Color(0.6, 0.38, 0.95)
## FERTIG ruft: Goldsaum am Ring; ANWENDEN ohne Plan trägt mattes Metall statt Messing.
const DONE_CALL := Color(1.0, 0.72, 0.15)
const KEY_DULL := Color(0.16, 0.17, 0.2)
const TAG_SPENT := Color(0.34, 0.37, 0.45)
## Der Verschmelzer ruht.
const KEY_ASLEEP := Color(0.075, 0.082, 0.1)
const DOCK_EDGE := Color(0.68, 0.45, 1.0)
const DENY_COLOR := Color(1.0, 0.3, 0.3)
const FIELD_INSET := 0.06
const SEAM := 0.035
const SEAM_HEIGHT := 0.056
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
const WINDOW_VIAL_LEN := 1.9
const WINDOW_VIAL_HALF := Vector2(0.38, 0.16)
const WINDOW_VIAL_SIGN := 0.74

const BED_COLOR := Color(0.05, 0.055, 0.07)
const FIELD_COLOR := Color(0.085, 0.09, 0.11)
const BRASS := Color(0.78, 0.6, 0.3)
const PIN_COLOR := Color(0.7, 0.56, 0.3)
const SEAM_IDLE := Color(0.12, 0.3, 0.36)
const SEAM_ON := Color(0.3, 0.75, 0.88)
const NEXT_FILL := 0.7
const SEAM_DISCHARGE := Color(0.62, 0.4, 1.0)
const SEAM_EMPTY := Color(0.05, 0.06, 0.08)
const SOCKET_DARK := Color(0.12, 0.12, 0.14)
const INK := Color(0.75, 0.78, 0.86)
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
var _merge_seam: MultiMeshInstance3D
var _merge_want := {}
var _merge_metal: Array[GeometryInstance3D] = []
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
## Je Leser: {window (Node3D), lamp, maw, center}.
var _readers: Array[Dictionary] = []
var _reader_keys: Array = []
var _front_x := 0.0
var _ghost_node: Node3D
var _ghost_key: Variant = null
var _pins_node: Node3D
var _pins_want: Array = []
var _ghost_fill: StandardMaterial3D
var _ghost_edge: StandardMaterial3D
var _ghost_tint := Color.WHITE

func _ready() -> void:
	set_process(false)

## parts: PressBenchView.layout in Display-Pixeln; to_world(px) -> Weltpunkt auf dem Tisch. Nur ein
## neuer Grundriß baut.
func setup(parts: Dictionary, to_world: Callable) -> void:
	var key := var_to_str([parts.get("bench"), parts.get("nets"), parts.get("cell"),
		parts.get("press"), parts.get("digits"), parts.get("discharge"), parts.get("windows"), parts.get("sockel"),
		parts.get("done"), parts.get("merge")])
	if key == _built_key:
		return
	_built_key = key
	_key_rects.clear()
	_discharge_key = {}
	_discharge_want = {}
	_press_metal.clear()
	_press_dull = StationParts.steel(KEY_DULL, 0.25, 0.0)
	_done_seam = null
	_merge_seam = null
	_merge_want = {}
	_merge_metal.clear()
	_tag = {}
	_tag_want = {}
	_calls = {}
	for child in get_children():
		child.free()
	_bays.clear()
	_state.clear()
	_soul_preview.clear()
	_ignite.clear()
	_readers.clear()
	_reader_keys.clear()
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
	for name: String in KEYS:
		if parts.has(name):
			_build_key(name, _world_rect(parts[name], to_world), steel, brass)
	var sockel_px: Rect2 = parts.get("sockel", Rect2())
	if sockel_px.size.x <= 0.0:
		return
	var s := _world_rect(sockel_px, to_world)
	_front_x = s.position.x
	StationParts.box(self, "Sockel", Vector3(s.size.x, SOCKEL, s.size.y),
		Vector3(s.get_center().x, SOCKEL * 0.5, s.get_center().y), DrumView.lacquer())
	StationParts.swarm(self, "Sockelkante", StationParts.frame_boxes(s.get_center(),
		s.size + Vector2.ONE * BEVEL * 2.0, s.size, SOCKEL + 0.01, 0.04), steel)
	_build_walls(s)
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
	var windows: Array = parts.get("windows", [])
	var lips: Array = parts.get("lips", [])
	for k in windows.size():
		_readers.append(_build_reader(k, windows[k], lips[k] if k < lips.size() else Rect2(),
			to_world, steel))
		_reader_keys.append(null)

## Das TÄFELCHEN links am Brett nennt den Block, der aufliegt: golden, solange er eine Prägung
## nimmt, sonst grau.
func _build_tag(px: Rect2, to_world: Callable) -> void:
	if px.size.x <= 0.0:
		return
	var w := _world_rect(px, to_world)
	var c := w.get_center()
	StationParts.box(self, "Taefelchen", Vector3(w.size.x, SOCKEL, w.size.y), Vector3(c.x, SOCKEL * 0.5, c.y), DrumView.lacquer())
	var rim := StationParts.lit(TAG_SPENT)
	StationParts.swarm(self, "Taefelchenrand", StationParts.frame_boxes(c, w.size, w.size - Vector2.ONE * 0.12,
		SOCKEL + 0.02, 0.04), rim)
	_tag = {"rim": rim, "label": StationParts.label(self, "Blocknummer", "", Vector3(c.x, SOCKEL + 0.01, c.y),
		w.size.x * 0.72, TAG_SPENT)}

func _write_tag(want: Dictionary, hard: bool) -> void:
	if _tag.is_empty() or (want == _tag_want and not hard):
		return
	_tag_want = want.duplicate()
	_writes += 1
	var tone := DONE_CALL if bool(want.get("free", false)) else TAG_SPENT
	(_tag["rim"] as StandardMaterial3D).albedo_color = tone
	(_tag["label"] as Label3D).text = String(want.get("text", ""))
	(_tag["label"] as Label3D).modulate = tone

## Die vier Wände des Sockels: gebürstete Paneele mit Rippen und einer Lichtlinie am Fuß - der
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
		# Die Front trägt die Leser, nur die Rückwand bekommt Rippen.
		if side > 0.0:
			var across := maxi(1, int(round(s.size.y / WALL_RIB_PITCH)))
			for i in range(1, across):
				ribs.append(StationParts.cube(Vector3(WALL_PROUD + 0.012, h, WALL_RIB),
					Vector3(x, h * 0.5, s.position.y + s.size.y * float(i) / float(across))))
	StationParts.swarm(self, "Sockelwand", panels, StationParts.steel(WALL_COLOR, 0.55))
	StationParts.swarm(self, "Sockelrippen", ribs, StationParts.steel())
	StationParts.swarm(self, "Sockellicht", lines, StationParts.lit(WALL_GLOW))

## Ein LESER: Fenster auf dem Band, darunter in der Sockelfront Schlitz mit Stahlrand, Lampe,
## Klemme, davor die Lippe mit zwei Schienen.
func _build_reader(k: int, window_px: Rect2, lip_px: Rect2, to_world: Callable, steel: Material) -> Dictionary:
	var node := Node3D.new()
	node.name = "Leser%d" % k
	add_child(node)
	var w := _world_rect(window_px, to_world)
	var wc := w.get_center()
	var edge := READER_EMPTY
	var glass := StationParts.lit(WINDOW_COLOR)
	StationParts.box(node, "Fenster", Vector3(w.size.x, 0.01, w.size.y), Vector3(wc.x, SOCKEL + 0.005, wc.y), glass)
	var rim := StationParts.lit(edge * 0.55)
	StationParts.swarm(node, "Fensterrand", StationParts.frame_boxes(wc, w.size + Vector2.ONE * 0.05, w.size,
		SOCKEL + 0.012, 0.012), rim)
	var shown := Node3D.new()
	shown.name = "Anzeige"
	shown.position = Vector3(wc.x, SOCKEL + 0.016, wc.y)
	node.add_child(shown)
	# Die Sockelfront zeigt zum Betrachter (Welt −X).
	var mouth := Vector3(_front_x, SLOT_Y, wc.y)
	StationParts.box(node, "Maul", Vector3(0.02, MAW.x, MAW.y), mouth + Vector3(-0.01, 0.0, 0.0),
		StationParts.lit(Color(0.01, 0.01, 0.014)))
	StationParts.swarm(node, "Maulrand", [
		StationParts.cube(Vector3(0.05, 0.05, MAW.y + 0.1), mouth + Vector3(-0.02, MAW.x * 0.5 + 0.025, 0.0)),
		StationParts.cube(Vector3(0.05, 0.05, MAW.y + 0.1), mouth + Vector3(-0.02, -MAW.x * 0.5 - 0.025, 0.0)),
	] as Array[Transform3D], steel)
	var lamp := StationParts.lit(edge * 0.5)
	StationParts.box(node, "Lampe", Vector3(0.03, LAMP_R, LAMP_R * 2.0),
		Vector3(_front_x - 0.015, SLOT_Y + MAW.x * 0.5 + 0.17, wc.y + MAW.y * 0.5 - 0.15), lamp)
	StationParts.box(node, "Klemme", Vector3(0.12, 0.08, 0.3),
		Vector3(_front_x - 0.06, SLOT_Y + MAW.x * 0.5 + 0.06, wc.y - MAW.y * 0.5 + 0.25), steel)
	var l := _world_rect(lip_px, to_world)
	var lip_y := SLOT_Y - StampStick.THICK * 0.5 - LIP_H * 0.5
	StationParts.box(node, "Lippe", Vector3(l.size.x, LIP_H, l.size.y * 0.92),
		Vector3(_front_x - l.size.x * 0.5, lip_y, wc.y), DrumView.lacquer())
	var rails: Array[Transform3D] = []
	for side: float in [-1.0, 1.0]:
		rails.append(StationParts.cube(Vector3(l.size.x, 0.06, RAIL_W),
			Vector3(_front_x - l.size.x * 0.5, lip_y + LIP_H * 0.5 + 0.03,
				wc.y + side * (StampStick.WIDTH * 0.5 + RAIL_W * 0.5 + 0.02))))
	StationParts.swarm(node, "Schienen", rails, steel)
	return {"node": node, "window": shown, "glass": glass, "lamp": lamp, "rim": rim, "center": wc,
		"edge": edge}

## Display-Rechteck -> Welt-Rechteck (x = Welt-X, y = Welt-Z).
static func _world_rect(rect: Rect2, to_world: Callable) -> Rect2:
	var a: Vector3 = to_world.call(rect.position)
	var b: Vector3 = to_world.call(rect.end)
	var lo := Vector2(minf(a.x, b.x), minf(a.z, b.z))
	var hi := Vector2(maxf(a.x, b.x), maxf(a.z, b.z))
	return Rect2(lo, hi - lo)

func _build_bay(i: int, bed: Rect2, socket: Rect2, plate: Rect2, cell_px: float,
		to_world: Callable) -> Dictionary:
	var node := Node3D.new()
	node.name = "Bucht%d" % i
	_sockel.add_child(node)
	var field := StationParts.lit(FIELD_COLOR)
	var pins: Array[Transform3D] = []
	var seams: Array[Transform3D] = []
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
	StationParts.box(node, "Schild", Vector3(p.size.x * 0.9, 0.02, p.size.y - FIELD_INSET * 2.0),
		Vector3(pc.x, 0.01, pc.y), StationParts.lit(BED_COLOR))
	# Die Ziffer füllt das Schild fast ganz (die Ziffernhöhe ist rund 0,75 des Grads).
	var number := StationParts.label(node, "Nummer", "", Vector3(pc.x, 0.026, pc.y),
		minf(p.size.x * 0.62, (p.size.y - FIELD_INSET * 2.0) * 1.25), INK)
	return {"node": node, "seam": seam_material, "vial": vial, "spouts": spout_material, "tone": SOCKET_DARK,
		"number": number, "cell": cell_w, "cells": cells}

## Eine Taste als Körper: Stahlfassung um ihr Feld der Anzeige; PRÄGEN trägt zwei Schutzbügel.
func _build_key(part: String, w: Rect2, steel: Material, brass: Material) -> void:
	if w.size.x <= 0.0:
		return
	var node := Node3D.new()
	node.name = "Taste_%s" % part
	add_child(node)
	var c := w.get_center()
	var bezel := StationParts.swarm(node, "Fassung", StationParts.frame_boxes(c,
		w.size + Vector2.ONE * KEY_BEZEL * 2.0, w.size, KEY_HEIGHT * 0.5, KEY_HEIGHT), steel)
	var foot := StationParts.swarm(node, "Sockel", StationParts.frame_boxes(c,
		w.size + Vector2.ONE * (KEY_BEZEL * 2.0 + 0.1), w.size + Vector2.ONE * KEY_BEZEL * 2.0,
		0.02, 0.04), brass)
	if part == "press":
		var bars: Array[Transform3D] = []
		for side: float in [-1.0, 1.0]:
			bars.append(StationParts.cube(Vector3(w.size.x + KEY_BEZEL, GUARD_HEIGHT, KEY_BEZEL * 0.6),
				Vector3(c.x, GUARD_HEIGHT * 0.5, c.y + side * (w.size.y * 0.5 + KEY_BEZEL * 0.5))))
		_press_brass = brass
		_press_metal = [foot, StationParts.swarm(node, "Buegel", bars, brass)]
	if part == "done":
		_done_seam = StationParts.swarm(node, "Saum", StationParts.frame_boxes(c, w.size,
			w.size - Vector2.ONE * 0.16, 0.03, 0.06), StationParts.lit(DONE_CALL))
		_done_seam.visible = false
	if part == "merge":
		_merge_seam = StationParts.swarm(node, "Saum", StationParts.frame_boxes(c, w.size,
			w.size - Vector2.ONE * 0.16, 0.03, 0.06), StationParts.lit(Color.BLACK))
		_merge_seam.visible = false
		_merge_metal = [bezel, foot]
	if part == "discharge":
		# Ein Leuchtsaum innen am Ring; die Schrift malt die Anzeige darunter.
		var field := StationParts.lit(DISCHARGE_IDLE)
		StationParts.swarm(node, "Saum", StationParts.frame_boxes(c, w.size, w.size - Vector2.ONE * 0.16,
			0.03, 0.06), field)
		node.visible = false
		_discharge_key = {"node": node, "field": field}
	_key_rects[part] = w

## Die Fassung einer Taste in Welt (x = Welt-X, y = Welt-Z); leer = nicht gebaut.
func key_rect(part: String) -> Rect2:
	return _key_rects.get(part, Rect2())

func bay_count() -> int:
	return _bays.size()

func reader_count() -> int:
	return _readers.size()

## Der Mund von Leser k in Welt (Mitte des Schlitzes in der Sockelfront).
func reader_mouth(k: int) -> Vector3:
	if k < 0 or k >= _readers.size():
		return Vector3.ZERO
	var c: Vector2 = _readers[k]["center"]
	return Vector3(_front_x, SLOT_Y, c.y)

## Wo ein gesteckter Riegel liegt: flach, Steckende im Sockel, der Stummel STUB vor der Front.
func reader_pose(k: int) -> Transform3D:
	var b := StampStick.basis_plugged()
	var end := reader_mouth(k) + Vector3(-StampStick.STUB, -StampStick.THICK * 0.5, 0.0)
	return Transform3D(b, StampStick.origin_for_end(end, b))

## Wo ein Riegel vor dem Einschieben wartet: ganz vor dem Schlitz.
func reader_approach(k: int) -> Transform3D:
	var b := StampStick.basis_plugged()
	var end := reader_mouth(k) + Vector3(-StampStick.LENGTH - 0.15, -StampStick.THICK * 0.5, 0.0)
	return Transform3D(b, StampStick.origin_for_end(end, b))

## Die Oberkante des Bretts in Welt-Y (Platten, Essenzen, Geister stehen darauf).
func board_top() -> float:
	return BOARD_TOP

func reader_lamp(k: int) -> Color:
	return (_readers[k]["lamp"] as StandardMaterial3D).albedo_color if k >= 0 and k < _readers.size() else Color.BLACK

func reader_glass(k: int) -> Color:
	return (_readers[k]["glass"] as StandardMaterial3D).albedo_color

## Was das Fenster von Leser k zeigt: {uid, word, parts}.
func reader_window(k: int) -> Dictionary:
	if k < 0 or k >= _readers.size():
		return {}
	var shown: Node3D = _readers[k]["window"]
	var word := ""
	for child in shown.get_children():
		if child is Label3D:
			word = (child as Label3D).text
	var key: Variant = _reader_keys[k]
	return {"uid": int((key as Dictionary).get("uid", -1)) if key is Dictionary else -1, "word": word,
		"parts": shown.get_child_count()}

## state: {bays: [{exists, number, soul_tint (Color oder null), symbol, lit}], readers: [je Leser
## PressBenchView.reader_state], marks: [6 Farben]} - der EINE Schreiber; nur der Wechsel schreibt.
func seat(state: Dictionary, hard := false) -> void:
	_write_discharge_key(state.get("discharge_key", {}), hard)
	_write_calls(state.get("keys", {}), hard)
	_write_merge_key(state.get("merge_key", {}), hard)
	_write_tag(state.get("tag", {}), hard)
	_write_pins(state.get("pins", []), hard)
	_write_ghost(state.get("ghost", {}), hard)
	var readers: Array = state.get("readers", [])
	for k in _readers.size():
		var want: Dictionary = readers[k] if k < readers.size() else {"uid": -1}
		var key := {"uid": want.get("uid", -1), "cells": want.get("cells", []), "level": want.get("level", 1),
			"word": want.get("word", ""), "essence": want.get("essence", ""),
			"tint": want.get("tint", Color.BLACK), "active": want.get("active", false),
			"pinned": want.get("pinned", false), "discharge": want.get("discharge", false),
			"next": want.get("next", false), "deny": snappedf(float(want.get("deny", 0.0)), 0.05)}
		if not hard and key == _reader_keys[k]:
			continue
		_reader_keys[k] = key
		_writes += 1
		_write_reader(k, key)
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

## VERSCHMELZEN: ohne drei gleiche im Lager ruht das Metall dunkel; bereit leuchtet der Saum in der Farbe der nächsten Seltenheit.
func _write_merge_key(want: Dictionary, hard: bool) -> void:
	if _merge_seam == null or (want == _merge_want and not hard):
		return
	_merge_want = want.duplicate()
	_writes += 1
	_merge_seam.visible = bool(want.get("ready", false))
	(_merge_seam.material_override as StandardMaterial3D).albedo_color = want.get("tint", Color.BLACK)
	for k in _merge_metal.size():
		_merge_metal[k].material_override = StationParts.steel(KEY_ASLEEP) if not bool(want.get("awake", true)) \
			else (StationParts.steel() if k == 0 else StationParts.steel(BRASS, 0.25, 0.15))

func merge_key_lit() -> bool:
	return _merge_seam != null and _merge_seam.visible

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

## Fenster und Lampe eines Lesers: Mini-Form wie auf dem Brett gedreht, dazu der Wert; aktiv hell,
## geheftet gedämpft, leer dunkel; eine Abweisung färbt rot.
func _write_reader(k: int, key: Dictionary) -> void:
	var reader := _readers[k]
	var shown: Node3D = reader["window"]
	for child in shown.get_children():
		child.free()
	var uid := int(key["uid"])
	# Entlädt die Zeremonie, leuchtet jeder Leser violett.
	var edge: Color = DOCK_EDGE if bool(key.get("discharge", false)) else reader["edge"]
	var lamp: StandardMaterial3D = reader["lamp"]
	var rim: StandardMaterial3D = reader["rim"]
	var deny := float(key.get("deny", 0.0))
	# Ein Saum allein fiele nicht auf: das ganze Fenster des nächsten Lesers leuchtet.
	(reader["glass"] as StandardMaterial3D).albedo_color = Color(SEAM_ON * NEXT_FILL, 1.0) \
		if uid < 0 and bool(key.get("next", false)) else WINDOW_COLOR
	if uid < 0:
		if bool(key.get("next", false)):
			lamp.albedo_color = SEAM_ON
			rim.albedo_color = SEAM_ON
			return
		lamp.albedo_color = Color(edge * 0.35, 1.0).lerp(DENY_COLOR, deny)
		rim.albedo_color = Color(edge * 0.45, 1.0).lerp(DENY_COLOR, deny)
		return
	var tint: Color = key["tint"]
	var share := 1.0 if bool(key["active"]) else (0.8 if bool(key["pinned"]) else 0.55)
	var glow: Color = edge if bool(key.get("discharge", false)) else tint
	lamp.albedo_color = Color(glow * share, 1.0).lerp(DENY_COLOR, deny)
	rim.albedo_color = Color(glow * share, 1.0).lerp(DENY_COLOR, deny)
	var cells: Array = key["cells"]
	var word := String(key["word"])
	var essence := String(key.get("essence", ""))
	if essence != "":
		var vial := EssenceVial.lying(shown, WINDOW_VIAL_LEN, WINDOW_VIAL_HALF, Vector3.ZERO, WINDOW_VIAL_SIGN)
		EssenceVial.seat(vial, word, tint, EssenceVial.rarity_of(essence), 1.0, share)
		return
	# Die Form links im Fenster, der Wert rechts (Display +x = Welt +Z).
	var form_at := Vector3(0.0, 0.0, -0.42 if word != "" else 0.0)
	StampStoreBody.write_mini(shown, cells, form_at, tint * share, int(key.get("level", 1)))
	if word != "":
		StationParts.label(shown, "Wert", word, Vector3(0.0, 0.004, 0.55), VALUE_H, Color(tint, 1.0).lerp(INK, 0.4))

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

func seam_color(i: int) -> Color:
	return (_bays[i]["seam"] as StandardMaterial3D).albedo_color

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
	for k in _reader_keys.size():
		_reader_keys[k] = null
	_discharge_want = {"_": true}
	_calls = {"_": true}
	for i in _state.size():
		_state[i] = {"_": true}
		_soul_preview[i] = {}
		_ignite[i] = 0.0
	set_process(false)
