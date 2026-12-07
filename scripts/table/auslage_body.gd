class_name AuslageBody
extends Node3D
## Die AUSLAGE als Bauteil (docs/archive/plan_werkstatt_auslage.md): Lackrahmen mit Stahl-Fase innen
## und Messingkante außen, dunkle Epoxid-Grundplatte, oben die Kopfleiste mit zwei bzw. drei
## eingelassenen Schild-Fenstern, je Bucht ein Stahl-Halter mit Sitz (Würfel: Kontaktleiste im
## Kleinen; Karte: Lackmulde mit der Seite ihrer Sorte), Bus und Die-View-Chip, dazu das
## eingelassene Auskunft-Display und die Tasten als Körper. Gebaut aus den gemeldeten
## Display-Rechtecken der PackChoiceView (setup), geschrieben von seat - nur der Wechsel.
## Steht nur, solange die Zone die Auslage trägt, und fährt mit ihrer Hebebühne.

## Höhen (Welt): Grundplatte, Rahmen, Halter, Sitz, Chip, Tasten.
const BASE_TOP := 0.03
const FRAME_TOP := 0.2
const FRAME_BRASS := 0.012
const STEEL_LIP := 0.025
const MOUNT_TOP := 0.045
const SEAT_BED := 0.055
const CHIP_TOP := 0.14
const PLATE_TOP := 0.06
const KEY_TOP := 0.12
const KEY_LIFT := 0.04
const DISPLAY_RIM := 0.07
## Der Würfel SITZT VERSENKT (RUNDE 2): so tief liegt der Boden seiner Mulde unter dem Tisch -
## seine Oberseite ragt dann gut ein Fünftel Kante heraus und deckt kein Netz.
const SEAT_SINK := DieBuilder.HALF_EXTENT * 2.0 * DiceTrayView.DIE_SCALE * 0.82
const SEAT_LIP := 0.03
## Breiten (Welt).
const BRASS_W := 0.06
const STEEL_W := 0.05
const MOUNT_RIM := 0.05
const HALTER_LIFT := 0.002
## Der Saum einer Bucht: breit genug, daß der Zeiger ihn von weitem sieht.
const RIM_W := 0.16
const SEAT_RIM := 0.1
const EDGE_W := 0.05
const LED := 0.09
const LEG_PITCH := 0.38
const BUS_W := 0.05
const BUS_PITCH := 0.16

const EPOXY := Color(0.05, 0.054, 0.064)
const EPOXY_TOP := Color(0.085, 0.09, 0.104)
const GLASS := Color(0.012, 0.014, 0.02)
const BRASS := Color(0.62, 0.46, 0.2)
const PAD_GOLD := Color(0.42, 0.32, 0.15)
const BED_DARK := Color(0.018, 0.02, 0.024)
const INK := Color(0.82, 0.84, 0.88)
const INK_DIM := Color(0.36, 0.38, 0.44)
const COUNT_INK := Color(0.9, 0.72, 0.18)
const ENERGY_INK := Color(0.62, 0.42, 0.9)
## Die Lichtkante einer Bucht je Zustand (unter der Bloom-Schwelle).
const EDGE_IDLE := Color(0.08, 0.1, 0.12)
const EDGE_HOVER := Color(0.55, 0.93, 0.93)
const EDGE_PICKED := Color(0.9, 0.74, 0.1)
const EDGE_ASSIGNED := Color(0.25, 0.8, 0.55)
const EDGE_SPENT := Color(0.04, 0.045, 0.05)
const EDGE_LABOR := Color(0.55, 0.3, 0.85)
const KEY_PRIMARY := Color(0.72, 0.55, 0.16)
const KEY_SECONDARY := Color(0.1, 0.11, 0.14)
const KEY_DISABLED := Color(0.06, 0.065, 0.075)
const KEY_TEXT_DARK := Color(0.06, 0.05, 0.03)

var _to_world: Callable
var _k := 1.0
var _layout_key: Array = []
var _state_key: Array = []
var _writes := 0
var _shell: Node3D
var _edges: Array[StandardMaterial3D] = []
## Je Bucht der Saum um den Halter: leuchtet in der Zustandsfarbe, ruhig dunkel.
var _rims: Array[StandardMaterial3D] = []
var _leds: Array[StandardMaterial3D] = []
var _bay_labels: Array[Label3D] = []
var _caps: Array[Node3D] = []
var _cap_skins: Array[StandardMaterial3D] = []
var _cap_labels: Array[Label3D] = []
var _plates := {}
var _boxes: Array = []
var _mode := ""
var _host: Node3D

## Baut die Auslage aus den Teilen der PackChoiceView (Display-Pixel, parts_px) - nur ein
## Wechsel baut neu. to_world rechnet einen Display-Pixel in Welt.
func setup(parts: Dictionary, to_world: Callable) -> void:
	var key := [parts]
	if key == _layout_key and _shell != null and is_instance_valid(_shell):
		return
	_layout_key = [parts.duplicate(true)]
	_state_key = []
	_to_world = to_world
	_k = absf(_w(Vector2(100, 0)).z - _w(Vector2.ZERO).z) / 100.0
	if _shell != null and is_instance_valid(_shell):
		remove_child(_shell)
		_shell.queue_free()
	_shell = Node3D.new()
	_shell.name = "Auslage"
	add_child(_shell)
	_host = _shell
	_edges.clear()
	_rims.clear()
	_leds.clear()
	_bay_labels.clear()
	_caps.clear()
	_cap_skins.clear()
	_cap_labels.clear()
	_plates.clear()
	_boxes.clear()
	_mode = String(parts.get("mode", ""))
	if not parts.has("frame"):
		return
	_build_frame(parts)
	var count := 0
	while parts.has("bay%d" % count):
		count += 1
	var holes: Array = parts.get("holes", [])
	for i in count:
		_build_bay(i, parts["bay%d" % i], parts["seat%d" % i], parts["chip%d" % i],
			holes[i] if i < holes.size() else [])
	for plate: String in ["plate_name", "plate_count", "plate_energy"]:
		if parts.has(plate):
			_build_plate(plate, parts[plate])
	if parts.has("panel"):
		_build_panel(parts)
	_build_display(parts["info"])
	if parts.has("card"):
		_build_display(parts["card"], "Kartendisplay")
	for k in 2:
		if parts.has("key%d" % k):
			_build_key(k, parts["key%d" % k])

## Der EINE Schreiber des Zustands (PackChoiceView.body_state): Schilder, Lichtkanten,
## Tasten. Nur der Wechsel schreibt; hard setzt ohne Übergang (es gibt keinen).
func seat(state: Dictionary, _hard := false) -> void:
	var key := [state]
	if key == _state_key or _shell == null:
		return
	_state_key = [state.duplicate(true)]
	_writes += 1
	_write_plate("plate_name", String(state.get("name", "")))
	_write_plate("plate_count", String(state.get("count", "")))
	_write_plate("plate_energy", String(state.get("energy", "")))
	var bays: Array = state.get("bays", [])
	for i in _edges.size():
		var bay: Dictionary = bays[i] if i < bays.size() else {}
		var state_name := String(bay.get("state", "idle"))
		var color := edge_color(state_name, bay.get("tint", Color(0, 0, 0, 0)))
		_edges[i].albedo_color = color
		if i < _rims.size():
			_rims[i].albedo_color = EDGE_IDLE if state_name == "idle" else color
		if i < _leds.size():
			_leds[i].albedo_color = color
		if i < _bay_labels.size():
			_bay_labels[i].visible = String(bay.get("state", "")) == "labor"
	var keys: Array = state.get("keys", [])
	for k in _caps.size():
		var spec: Dictionary = keys[k] if k < keys.size() else {}
		_caps[k].visible = not spec.is_empty()
		var enabled := bool(spec.get("enabled", false))
		var primary := bool(spec.get("primary", false))
		var hovered := enabled and bool(spec.get("hovered", false))
		var skin := KEY_PRIMARY if primary else KEY_SECONDARY
		if not enabled:
			skin = KEY_DISABLED
		elif hovered:
			skin = skin.lightened(0.18)
		_cap_skins[k].albedo_color = skin
		_caps[k].position.y = KEY_LIFT if hovered else 0.0
		_fit(_cap_labels[k], String(spec.get("text", "")))
		_cap_labels[k].modulate = (KEY_TEXT_DARK if primary else INK) if enabled else INK_DIM

## Die Farbe einer Lichtkante (Karten tragen im Ruhezustand ihre Sorte, gedämpft).
static func edge_color(state: String, tint: Color) -> Color:
	var sort := tint.a > 0.0
	match state:
		"hover":
			return _cap(tint) if sort else EDGE_HOVER
		"picked":
			return EDGE_PICKED
		"assigned":
			return EDGE_ASSIGNED
		"spent", "empty":
			return EDGE_SPENT
		"labor":
			return EDGE_LABOR
	return _cap(tint).darkened(0.55) if sort else EDGE_IDLE

static func _cap(color: Color) -> Color:
	var top := maxf(color.r, maxf(color.g, color.b))
	return Color(color, 1.0) * (0.9 / top) if top > 0.9 else Color(color, 1.0)

func writes() -> int:
	return _writes

## Der harte Weg: kein Übergang offen - der Zustand steht, die Tasten sitzen.
func settle_hard() -> void:
	for cap in _caps:
		if is_instance_valid(cap):
			cap.position.y = 0.0
	_state_key = []

## Die Lichtfarbe einer Bucht (prüfbar).
func edge_of(index: int) -> Color:
	return _edges[index].albedo_color if index >= 0 and index < _edges.size() else Color.BLACK

func key_lifted(index: int) -> bool:
	return index >= 0 and index < _caps.size() and _caps[index].position.y > 0.001

func plate_text(part: String) -> String:
	var label := _plates.get(part) as Label3D
	return label.text if label != null else ""

func bay_count() -> int:
	return _edges.size()

## Alle Quader des Körpers mit ihrem lokalen Hüllkasten: [Teil, AABB].
func boxes() -> Array:
	return _boxes.duplicate()

## Die höchste Oberkante (Welt, gehobene Tasten eingerechnet).
func top_height() -> float:
	var top := 0.0
	for entry: Array in _boxes:
		top = maxf(top, (entry[1] as AABB).end.y)
	return top + KEY_LIFT

# --- Bau --------------------------------------------------------------------------

func _build_frame(parts: Dictionary) -> void:
	var frame: Rect2 = parts["frame"]
	var inset: float = (parts["plate_name"] as Rect2).position.x - frame.position.x
	var inner := frame.grow(-inset)
	# Grundplatte: Epoxid, offen nur unter dem Display, den Chip-Fenstern und den Sitzen.
	var holes: Array[Rect2] = []
	for part: String in ["info", "card"]:
		if parts.has(part) and inner.encloses(parts[part]):
			holes.append(parts[part])
	for list: Array in parts.get("holes", []):
		for hole: Rect2 in list:
			holes.append(hole)
	var i := 0
	while parts.has("seat%d" % i):
		# Um eine Würfel-Mulde liegt der Messingrand dort, wo sonst die Platte läge.
		var seat: Rect2 = parts["seat%d" % i]
		holes.append(seat if _mode == "cards" else seat.grow(SEAT_RIM / _k * 0.6))
		i += 1
	var plate: Array[Transform3D] = []
	for piece in DieViewDress.cut_plate(inner, holes):
		plate.append(_cube(piece, BASE_TOP, 0.0))
	_swarm("Grundplatte", plate, _ink(EPOXY))
	_ring_boxes("Rahmen", frame, inner, 0.0, FRAME_TOP, MagazinTrayDress.lacquer())
	_ring_boxes("Messingkante", frame, frame.grow(-BRASS_W / _k), FRAME_TOP,
		FRAME_BRASS, _ink(BRASS))
	_ring_boxes("StahlFase", inner.grow(STEEL_W / _k), inner, FRAME_TOP + 0.001, STEEL_LIP,
		StationParts.steel())

func _build_bay(i: int, bay: Rect2, seat: Rect2, chip: Rect2, holes: Array) -> void:
	var host := Node3D.new()
	host.name = "Bucht%d" % i
	_shell.add_child(host)
	var keep := _host
	_host = host
	# Der flache Stahl-Halter, darin vorn die Lichtkante.
	# Eine Spur über der Grundplatte: Beinchen und Mulde reichen bei knappem Rand unter ihn.
	_ring_boxes("Halter", bay, bay.grow(-MOUNT_RIM / _k), BASE_TOP + HALTER_LIFT,
		MOUNT_TOP - BASE_TOP - HALTER_LIFT,
		StationParts.steel(ChipFrameView.STEEL_DARK, 0.5))
	var edge := StationParts.lit(EDGE_IDLE)
	_edges.append(edge)
	var rim := StationParts.lit(EDGE_IDLE)
	_rims.append(rim)
	_ring_boxes("Saum", bay, bay.grow(-RIM_W / _k), MOUNT_TOP, 0.008, rim)
	if _mode == "cards":
		var ranks: Array = _layout_key[0].get("ranks", [])
		_build_card_seat(int(ranks[i]) if i < ranks.size() else 0, seat, edge)
	else:
		var strip := Rect2(Vector2(bay.position.x + MOUNT_RIM / _k * 2.0,
			bay.end.y - MOUNT_RIM / _k - EDGE_W / _k * 1.5),
			Vector2(bay.size.x - MOUNT_RIM / _k * 4.0, EDGE_W / _k))
		_solid("Lichtkante", strip, 0.006, BASE_TOP + 0.004, edge)
		_build_die_seat(i, seat)
	var plain: Array[Rect2] = []
	for hole: Rect2 in holes:
		plain.append(hole)
	_build_chip(chip, plain)
	_build_bus(seat, chip)
	_host = keep

## Die VERSENKTE Mulde (RUNDE 2): das Loch in der Anzeige ist der Sitz, darunter Epoxid-
## Wände bis auf das schwach leuchtende Bett, oben ein Messingrand um die Lochkante und vier
## Eck-LEDs in der Zustandsfarbe; am Boden die Bettkante in derselben Farbe.
func _build_die_seat(_i: int, seat: Rect2) -> void:
	var rim := SEAT_RIM / _k
	var floor_y := -SEAT_SINK
	_solid("Bett", seat.grow(-rim), SEAT_BED, floor_y, _ink(BED_DARK))
	_ring_boxes("Wand", seat, seat.grow(-rim), floor_y, SEAT_SINK - 0.004, _ink(EPOXY))
	_ring_boxes("Messingrand", seat.grow(rim * 0.6), seat, 0.0, SEAT_LIP, _ink(PoolFeederSled.GOLD))
	var led := StationParts.lit(EDGE_IDLE)
	_leds.append(led)
	_ring_boxes("Bettkante", seat.grow(-rim), seat.grow(-rim * 1.5), floor_y + SEAT_BED, 0.006, led)
	var corners: Array[Transform3D] = []
	var outer := seat.grow(rim * 0.3)
	for at: Vector2 in [outer.position, Vector2(outer.end.x, outer.position.y),
			Vector2(outer.position.x, outer.end.y), outer.end]:
		corners.append(_cube(Rect2(at - Vector2.ONE * LED / _k * 0.5, Vector2.ONE * LED / _k),
			0.012, SEAT_LIP))
	_swarm("EckLEDs", corners, led)
	var label := StationParts.label(_host, "ImLabor", "IM LABOR",
		_w(seat.get_center()) + Vector3.UP * (floor_y + SEAT_BED + 0.02), seat.size.y * _k * 0.16,
		EDGE_LABOR)
	label.visible = false
	_bay_labels.append(label)

## Die Lackmulde einer Karte: Lackrand, darin die Seite ihrer Sorte (vorn die Lichtkante).
func _build_card_seat(rank: int, seat: Rect2, edge: StandardMaterial3D) -> void:
	var rim := SEAT_RIM / _k
	_ring_boxes("Mulde", seat.grow(rim), seat, BASE_TOP, 0.05, MagazinTrayDress.lacquer())
	_solid("Muldengrund", seat, 0.004, 0.0, _ink(BED_DARK))
	var face := Node3D.new()
	face.name = "Seite"
	face.position = _w(seat.get_center())
	_host.add_child(face)
	var card := Vector2(seat.size.x, seat.size.y) * _k / PackChoiceView.CARD_ROOM
	var k := card.y * (1.0 + WorkshopView.DRUM_SIDE_AIR) / DrumFaceDress.BLEND_SIDE
	var inset := DrumFaceDress.POCKET_INSET * k
	var geo := {"k": k, "hx": card.x * 0.5 - inset, "hy": card.y * 0.5 - inset,
		"floor_y": 0.004, "strip_len": seat.size.x * _k - 0.6 * k,
		"strip_v": -seat.size.y * _k * 0.5 - rim * _k * 0.5, "strip_y": BASE_TOP + 0.05 + 0.002}
	var strip := DrumFaceDress.build(face, clampi(rank, 0, 3), geo,
		MagazinTrayDress.ETCH_GAIN, false)
	_edges[_edges.find(edge)] = strip

## Der Chip: Epoxid mit hellerem Spiegel, Fenster auf das Bild der Anzeige, Beinchen.
func _build_chip(rect: Rect2, holes: Array[Rect2]) -> void:
	var body: Array[Transform3D] = []
	for piece in DieViewDress.cut_plate(rect, holes):
		body.append(_cube(piece, CHIP_TOP - BASE_TOP, BASE_TOP))
	_swarm("Chip", body, _ink(EPOXY))
	var mirror: Array[Transform3D] = []
	for piece in DieViewDress.cut_plate(rect.grow(-0.08 / _k), holes):
		mirror.append(_cube(piece, 0.01, CHIP_TOP))
	_swarm("Spiegel", mirror, _ink(EPOXY_TOP))
	var c := _w(rect.get_center())
	var half := Vector2(rect.size.y, rect.size.x) * 0.5 * _k
	var legs: Array[Transform3D] = []
	for way: float in [-1.0, 1.0]:
		var nx := int(floor((half.y * 2.0 - 0.4) / LEG_PITCH))
		for n in nx + 1:
			var z := c.z + (float(n) - float(nx) * 0.5) * LEG_PITCH
			legs.append(StationParts.cube(Vector3(0.1, 0.04, 0.12),
				Vector3(c.x + way * (half.x + 0.05), BASE_TOP + 0.025, z)))
		var ny := int(floor((half.x * 2.0 - 0.4) / LEG_PITCH))
		for n in ny + 1:
			var x := c.x + (float(n) - float(ny) * 0.5) * LEG_PITCH
			legs.append(StationParts.cube(Vector3(0.12, 0.04, 0.1),
				Vector3(x, BASE_TOP + 0.027, c.z + way * (half.y + 0.05))))
	_swarm("Beine", legs, StationParts.steel())

## Der Bus vom Sitz zum Chip: drei Stege mit Gold-Pads an den Enden.
func _build_bus(seat: Rect2, chip: Rect2) -> void:
	var gold := _ink(PAD_GOLD)
	var bars: Array[Transform3D] = []
	var pads: Array[Transform3D] = []
	var leg := 0.14 / _k
	var beside := chip.position.x >= seat.end.x
	for n in 3:
		var shift := (float(n) - 1.0) * BUS_PITCH / _k
		var run: Rect2
		if beside:
			run = Rect2(Vector2(seat.end.x, seat.get_center().y + shift - BUS_W / _k * 0.5),
				Vector2(chip.position.x - leg - seat.end.x, BUS_W / _k))
		else:
			run = Rect2(Vector2(seat.get_center().x + shift - BUS_W / _k * 0.5, seat.end.y),
				Vector2(BUS_W / _k, chip.position.y - leg - seat.end.y))
		if run.size.x <= 0.0 or run.size.y <= 0.0:
			continue
		bars.append(_cube(run, 0.008, BASE_TOP + 0.002))
		for end in 2:
			var at := run.position if end == 0 else run.end - Vector2.ONE * BUS_W / _k
			pads.append(_cube(Rect2(at - Vector2.ONE * BUS_W / _k * 0.3,
				Vector2.ONE * BUS_W / _k * 1.6), 0.004, BASE_TOP + 0.011))
	_swarm("Bus", bars, _ink(Color(0.16, 0.2, 0.22)))
	_swarm("BusPads", pads, gold)

## Ein eingelassenes Schild-Fenster der Kopfleiste mit Stahlrahmen und Schrift.
func _build_plate(part: String, rect: Rect2) -> void:
	_solid(part + "Glas", rect, PLATE_TOP - BASE_TOP, BASE_TOP, _ink(GLASS))
	_ring_boxes(part + "Rahmen", rect.grow(STEEL_W / _k), rect, BASE_TOP, PLATE_TOP + 0.012 - BASE_TOP,
		StationParts.steel())
	var color := INK
	if part == "plate_count":
		color = COUNT_INK
	elif part == "plate_energy":
		color = ENERGY_INK
	var label := StationParts.label(_shell, part, "",
		_w(rect.get_center()) + Vector3.UP * (PLATE_TOP + 0.004), rect.size.y * _k * 0.62, color)
	label.set_meta("room", Vector2(rect.size.x * _k * 0.9, rect.size.y * _k * 0.62))
	_plates[part] = label

func _write_plate(part: String, text: String) -> void:
	var label := _plates.get(part) as Label3D
	if label != null:
		_fit(label, text)

## Schreibt eine Zeile; zu lange werden kleiner, nie abgeschnitten (room = Breite, Grad).
## Eine Taste (Meta "wrap") bricht in zwei Zeilen um, wenn die Schrift so größer wird.
static func _fit(label: Label3D, text: String) -> void:
	if label.get_meta("source", "") == text and label.has_meta("fitted"):
		return
	label.set_meta("source", text)
	label.set_meta("fitted", true)
	var room: Vector2 = label.get_meta("room", Vector2.ONE)
	var one := room.y * minf(1.0, room.x / maxf(_text_width(text, room.y), 0.001))
	var shown := text
	var grade := one
	var cut := text.find(" ", text.length() / 2 - 1)
	if cut < 0:
		cut = text.rfind(" ")
	if bool(label.get_meta("wrap", false)) and cut > 0:
		var split := text.substr(0, cut) + "\n" + text.substr(cut + 1)
		var wide := maxf(_text_width(text.substr(0, cut), 1.0),
			_text_width(text.substr(cut + 1), 1.0))
		var two := minf(room.y * WRAP_GRADE, room.x / maxf(wide, 0.001))
		if two > one * 1.1:
			shown = split
			grade = two
	label.text = shown
	label.pixel_size = grade / float(StationParts.FONT_SIZE)

## Zwei Tastenzeilen stehen höchstens in diesem Anteil des einzeiligen Grads.
const WRAP_GRADE := 0.78

static func _text_width(text: String, grade: float) -> float:
	return CharmDiskView.disk_font().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1,
		StationParts.FONT_SIZE).x / float(StationParts.FONT_SIZE) * grade

## Die PLATTE des Displays unter der Zone (RUNDE 2): im Stil der Auslage - Lackrahmen,
## Messingkante, Epoxid offen unter dem Display - und ein kurzer Bus von der Auslage herab.
func _build_panel(parts: Dictionary) -> void:
	var panel: Rect2 = parts["panel"]
	var info: Rect2 = parts["info"]
	var ring := minf(maxf(info.position.y - panel.position.y, 1.0) * 0.45,
		maxf(info.position.x - panel.position.x, 1.0) * 0.8)
	var inner := panel.grow(-ring)
	var windows: Array[Rect2] = [info]
	if parts.has("card"):
		windows.append(parts["card"])
	_swarm("PanelPlatte", _plate_pieces(inner, windows), _ink(EPOXY))
	_ring_boxes("PanelRahmen", panel, inner, 0.0, FRAME_TOP, MagazinTrayDress.lacquer())
	_ring_boxes("PanelMessing", panel, panel.grow(-BRASS_W / _k), FRAME_TOP, FRAME_BRASS,
		_ink(BRASS))
	# Der Bus: drei Stege von der Unterkante der Buchten-Fläche über beide Rahmen ins Display.
	var frame: Rect2 = parts["frame"]
	var from_y := frame.end.y - ((parts["plate_name"] as Rect2).position.x - frame.position.x)
	var bars: Array[Transform3D] = []
	var pads: Array[Transform3D] = []
	for n in 3:
		var x := info.get_center().x + (float(n) - 1.0) * BUS_PITCH * 1.6 / _k
		var run := Rect2(Vector2(x - BUS_W / _k * 0.5, from_y),
			Vector2(BUS_W / _k, info.position.y - from_y))
		bars.append(_cube(run, 0.01, FRAME_TOP + FRAME_BRASS))
		for at: float in [run.position.y, run.end.y]:
			pads.append(_cube(Rect2(Vector2(x - BUS_W / _k, at - BUS_W / _k),
				Vector2.ONE * BUS_W / _k * 2.0), 0.006, FRAME_TOP + FRAME_BRASS + 0.004))
	_swarm("DisplayBus", bars, _ink(Color(0.16, 0.2, 0.22)))
	_swarm("DisplayBusPads", pads, _ink(PAD_GOLD))

func _plate_pieces(rect: Rect2, holes: Array[Rect2]) -> Array[Transform3D]:
	var out: Array[Transform3D] = []
	for piece in DieViewDress.cut_plate(rect, holes):
		out.append(_cube(piece, BASE_TOP, 0.0))
	return out

## Das Auskunft-Display: ein Stahlrahmen um das Fenster der Grundplatte.
func _build_display(rect: Rect2, part := "Display") -> void:
	_ring_boxes(part, rect.grow(STEEL_W * 1.4 / _k), rect, BASE_TOP,
		DISPLAY_RIM - BASE_TOP, StationParts.steel())

## Eine Taste: Stahlgehäuse, darin die Kappe (hebt sich unter dem Zeiger) mit Schrift.
func _build_key(k: int, rect: Rect2) -> void:
	var rim := STEEL_W * 1.2 / _k
	_ring_boxes("Tastengehaeuse%d" % k, rect, rect.grow(-rim), BASE_TOP, KEY_TOP - BASE_TOP,
		StationParts.steel(ChipFrameView.STEEL_DARK, 0.5))
	var cap := Node3D.new()
	cap.name = "Taste%d" % k
	_shell.add_child(cap)
	var keep := _host
	_host = cap
	var skin := StationParts.lit(KEY_SECONDARY)
	var face := rect.grow(-rim * 1.6)
	_solid("Kappe", face, KEY_TOP - BASE_TOP - 0.01, BASE_TOP + 0.004, skin)
	var label := StationParts.label(cap, "Schrift", "", _w(face.get_center())
		+ Vector3.UP * (KEY_TOP + 0.002), face.size.y * _k * 0.56, INK)
	label.set_meta("room", Vector2(face.size.x * _k * 0.9, face.size.y * _k * 0.56))
	label.set_meta("wrap", true)
	_host = keep
	_caps.append(cap)
	_cap_skins.append(skin)
	_cap_labels.append(label)

# --- Helfer -----------------------------------------------------------------------

func _w(p: Vector2) -> Vector3:
	var at: Vector3 = _to_world.call(p)
	return Vector3(at.x, 0.0, at.z)

func _cube(rect: Rect2, height: float, base: float) -> Transform3D:
	return StationParts.cube(Vector3(rect.size.y * _k, height, rect.size.x * _k),
		_w(rect.get_center()) + Vector3.UP * (base + height * 0.5))

func _swarm(part: String, boxes: Array[Transform3D], material: Material) -> void:
	if boxes.is_empty():
		return
	StationParts.swarm(_host, part, boxes, material)
	for box in boxes:
		_note(part, box)

func _solid(part: String, rect: Rect2, height: float, base: float, material: Material) -> void:
	var t := _cube(rect, height, base)
	StationParts.box(_host, part, t.basis.get_scale(), t.origin, material)
	_note(part, t)

func _note(part: String, box: Transform3D) -> void:
	var scale := box.basis.get_scale()
	_boxes.append([_host.name + "/" + part, AABB(box.origin - scale * 0.5, scale)])

## Die vier Stege zwischen outer und inner (Display-Pixel), height hoch auf base.
func _ring_boxes(part: String, outer: Rect2, inner: Rect2, base: float, height: float,
		material: Material) -> void:
	var bars: Array[Transform3D] = []
	for piece in DieViewDress.cut_plate(outer, [inner] as Array[Rect2]):
		bars.append(_cube(piece, height, base))
	_swarm(part, bars, material)

static var _inks := {}

static func _ink(color: Color) -> StandardMaterial3D:
	var key := color.to_html(false)
	if not _inks.has(key):
		_inks[key] = StationParts.lit(color)
	return _inks[key]
