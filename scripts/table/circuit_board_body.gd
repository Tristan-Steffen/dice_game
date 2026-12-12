class_name CircuitBoardBody
extends Node3D
## Der Körper des SCHALTFELDS (Plan docs/plan_leiterbahn.md, Abschnitt 5): Lackplatte mit
## Stahl-Fase und Messingkante, Kopf-Schriften, Trennlicht, je Sockel Stahlrahmen, dunkles
## Bett, Goldkontakte, Zustandslicht und Nummer, unten rechts Auskunft und Kontaktleiste; in
## den Sockeln die Kartuschen (CircuitCartBody). Gebaut aus CircuitBoardView.PARTS, geschrieben
## nur über seat(). Ursprung = Stationsmitte auf dem Tisch, x Bild-oben, z Bild-rechts.

const BASE := 0.35
const BED := 0.02
const FRAME_HEIGHT := 0.1
const SOCKET_INNER := Vector2(2.28, 3.28)
const PALE := CasinoStyle.DEAL_TEXT
const GOLD := Color(1.0, 0.8, 0.25)
const EMPTY_LIGHT := Color(0.16, 0.17, 0.2)
const EMPTY_NUMBER := Color(0.42, 0.45, 0.52)
const BED_COLOR := Color(0.03, 0.033, 0.042)
const BRASS := Color(0.8, 0.62, 0.3)
const CONTACT := Color(0.83, 0.62, 0.25)
const MUTED := Color(0.62, 0.66, 0.74)
## Die Fahrten (Sekunden) und die Höhe des Trage-Bogens beim Löten (Welt).
const RISE_TIME := 0.45
const SINK_TIME := 0.35
const CARRY_TIME := 0.6
const CARRY_PEAK := 1.6
const CLAMP_TIME := 0.25
const INFO_TITLE := 0.42
const INFO_TEXT := 0.27

var _built_key := ""
var _scale := 1.0
## Sockel-Schlüssel ("r0".."r4", "b0".."b3") -> {center: Vector3, light, number}.
var _sockets: Dictionary = {}
## Was die Sockel zeigen: Schlüssel -> CircuitCartBody (Endzustand, sofort geschrieben).
var _carts: Dictionary = {}
## Laufende Fahrten: Kartusche -> Tween; sinkende stehen nur hier.
var _rides: Dictionary = {}
var _shown: Dictionary = {}
var _writes := 0
var _info_key := "-"
var _info_title: Label3D
var _info_text: Label3D

func _ready() -> void:
	set_process(false)

## parts = CircuitBoardView.PARTS (Stations-Einheiten), k = Welt je Einheit. Nur ein neuer
## Grundriß baut; die Kartuschen bleiben stehen.
func setup(parts: Dictionary, k := 1.0) -> void:
	var key := var_to_str([parts.get("plate"), k])
	if key == _built_key:
		return
	_built_key = key
	_scale = k
	for child in get_children():
		if not child is CircuitCartBody:
			child.free()
	_sockets.clear()
	var lacquer := MagazinTrayDress.lacquer()
	var steel := StationParts.steel()
	var brass := StationParts.steel(BRASS, 0.25, 0.15)
	var gold := StationParts.steel(CONTACT, 0.25, 0.2)
	var plate := _size(parts["plate"])
	StationParts.box(self, "Feld", Vector3(plate.x, BASE, plate.y), Vector3(0.0, BASE * 0.5, 0.0),
		lacquer)
	var inner := plate - Vector2.ONE * 0.3
	StationParts.swarm(self, "Fase", StationParts.frame_boxes(Vector2.ZERO, plate, inner,
		BASE + 0.015, 0.03), steel)
	StationParts.swarm(self, "Messingkante", StationParts.frame_boxes(Vector2.ZERO,
		plate + Vector2.ONE * 0.12, plate, 0.06, 0.12), brass)
	StationParts.label(self, "KopfAkt", CircuitBoardView.AKT_HEAD, _top(parts["head_akt"], 0.012),
		0.46 * k, CircuitCartBody.light_of(PALE))
	StationParts.label(self, "KopfDauerhaft", CircuitBoardView.PERM_HEAD,
		_top(parts["head_perm"], 0.012), 0.46 * k, CircuitCartBody.light_of(GOLD))
	_flat_box("Kopflicht", parts["head_light"], 0.02, StationParts.lit(CircuitCartBody.light_of(PALE) * 0.7))
	_flat_box("Trennlicht", parts["divider"], 0.02, StationParts.lit(CircuitCartBody.light_of(GOLD)))
	var frames: Array[Transform3D] = []
	var beds: Array[Transform3D] = []
	var contacts: Array[Transform3D] = []
	for permanent: bool in [false, true]:
		var count := CircuitBoardView.PERMANENT_SLOTS if permanent else CircuitBoardView.AKT_SLOTS
		for i in count:
			var socket_key := CircuitBoardView.socket_key(i, permanent)
			var center := _top(parts[socket_key], 0.0)
			var c := Vector2(center.x, center.z)
			var outer := _size(parts[socket_key])
			var bed := SOCKET_INNER * k
			frames.append_array(StationParts.frame_boxes(c, outer, bed, BASE + FRAME_HEIGHT * 0.5,
				FRAME_HEIGHT))
			beds.append(StationParts.cube(Vector3(bed.x, BED, bed.y), Vector3(c.x, BASE + BED * 0.5, c.y)))
			for sz: float in [-1.0, 1.0]:
				for row in 3:
					contacts.append(StationParts.cube(Vector3(0.2, 0.02, 0.3),
						Vector3(c.x + (float(row) - 1.0) * 0.55 * k, BASE + 0.03,
							c.y + sz * (CircuitCartBody.WIDTH * 0.5 - 0.25) * k)))
			var tag := ("b%d" if permanent else "r%d") % i
			var light_key := ("light_b%d" if permanent else "light_r%d") % i
			var number_key := ("number_b%d" if permanent else "number_r%d") % i
			var light := _flat_box("Licht_" + tag, parts[light_key], 0.05, StationParts.lit(EMPTY_LIGHT))
			var number := StationParts.label(self, "Nummer_" + tag,
				CircuitBoardView.socket_number(i, permanent), _top(parts[number_key], 0.012),
				0.5 * k, EMPTY_NUMBER)
			_sockets[tag] = {"center": Vector3(center.x, BASE + BED, center.z), "light": light,
				"number": number}
	StationParts.swarm(self, "Sockelrahmen", frames, steel)
	StationParts.swarm(self, "Sockelbett", beds, StationParts.lit(BED_COLOR))
	StationParts.swarm(self, "Kontakte", contacts, gold)
	var bar: Rect2 = parts["contacts"]
	var pins: Array[Transform3D] = []
	for n in 8:
		var at := _top(Rect2(bar.position.x + (float(n) - 3.5) * 0.5, bar.position.y, 0.3,
			bar.size.y), 0.015)
		pins.append(StationParts.cube(Vector3(bar.size.y * k, 0.03, 0.3 * k), at))
	StationParts.swarm(self, "Kontaktleiste", pins, gold)
	var info: Rect2 = parts["info"]
	_info_title = StationParts.label(self, "AuskunftTitel", CircuitBoardView.IDLE_TITLE,
		_top(Rect2(info.position.x, info.position.y + info.size.y * 0.27, info.size.x, 0.4), 0.012),
		INFO_TITLE * k, CircuitCartBody.light_of(PALE))
	_info_text = StationParts.label(self, "AuskunftText", CircuitBoardView.IDLE_TEXT,
		_top(Rect2(info.position.x, info.position.y + info.size.y * 0.1, info.size.x, 0.4), 0.012),
		INFO_TEXT * k, MUTED)
	_info_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_info_text.width = info.size.x * k / _info_text.pixel_size
	_info_text.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	_info_key = "-"
	# Die Kartuschen kennen ihren Sockel erst jetzt: hart an den neuen Ort.
	settle_hard()

## Zustand = GameRun.circuit_board_state() (zurückgehaltene Lieferungen schon geleert). Der EINE
## Schreiber: nur der Wechsel schreibt. hard = ohne Fahrt (ungesehen, Laufwechsel).
func seat(state: Dictionary, hard := false) -> void:
	var wanted := _wanted(state)
	if wanted == _shown and not hard:
		return
	if wanted == _shown:
		settle_hard()
		return
	_writes += 1
	var before := _shown
	_shown = wanted
	var views := _views(state)
	var moved: Dictionary = {}
	# Löten: eine Akt-Kartusche wandert auf ihren B-Sockel.
	for tag: String in wanted:
		if not tag.begins_with("b") or before.get(tag, "") == wanted[tag]:
			continue
		for from: String in before:
			if from.begins_with("r") and before[from] == wanted[tag] and _carts.has(from) \
					and not moved.has(from):
				moved[from] = tag
				break
	var leaving: Array[CircuitCartBody] = []
	for tag: String in before:
		if moved.has(tag):
			continue
		if before[tag] != wanted.get(tag, "") and _carts.has(tag):
			leaving.append(_carts[tag])
			_carts.erase(tag)
	var arriving: Dictionary = {}
	for from: String in moved:
		arriving[moved[from]] = _carts[from]
		_carts.erase(from)
	for tag: String in wanted:
		var circuit_id: String = wanted[tag]
		if circuit_id == "" or before.get(tag, "") == circuit_id:
			continue
		if arriving.has(tag):
			var cart: CircuitCartBody = arriving[tag]
			cart.name = "Kartusche_" + tag
			_carts[tag] = cart
			_solder(cart, _socket_of(_tag_from(moved, tag)), _socket_of(tag), views[tag], hard)
		else:
			var cart := CircuitCartBody.new()
			cart.name = "Kartusche_" + tag
			cart.scale = Vector3.ONE * _scale
			add_child(cart)
			cart.setup(views[tag], tag.begins_with("b"))
			_carts[tag] = cart
			_rise(cart, _socket_of(tag), hard)
	for cart in leaving:
		_sink(cart, hard)
	if hard:
		settle_hard()
	_write_lights()

## Der harte Weg: jede Fahrt am Ziel, Sinkende fort.
func settle_hard() -> void:
	var kept := _carts.values()
	for cart: Variant in _rides.keys():
		var tween: Tween = _rides[cart]
		if tween != null and tween.is_valid():
			tween.kill()
		if is_instance_valid(cart) and not kept.has(cart):
			(cart as Node).free()
	_rides.clear()
	for tag: String in _carts:
		var cart: CircuitCartBody = _carts[tag]
		cart.position = _socket_of(tag)
		cart.set_clamp(1.0)
		cart.settle_hard()
	_write_lights()

## Läuft noch eine Fahrt?
func riding() -> bool:
	for cart: Variant in _rides:
		var tween: Tween = _rides[cart]
		if tween != null and tween.is_valid() and tween.is_running():
			return true
	return false

## Wie lange das Löten dauert: Bogen, Klammern, ein Blitz.
static func solder_time() -> float:
	return CARRY_TIME + CLAMP_TIME + 0.15

func writes() -> int:
	return _writes

func cart_at(row: int, permanent: bool) -> CircuitCartBody:
	return _carts.get(("b%d" if permanent else "r%d") % row)

func cart_count() -> int:
	return _carts.size()

## Mitte des Sockelbetts (lokal) - dort ruht die Kartusche.
func socket_center(row: int, permanent: bool) -> Vector3:
	return _socket_of(("b%d" if permanent else "r%d") % row)

## Die Auskunft über der Kontaktleiste: {name, text, kind} oder {} (Ruhe). Nur der Wechsel schreibt.
func set_info(info: Dictionary) -> void:
	var key := "" if info.is_empty() else "%s|%s|%s" % [info.get("name", ""), info.get("text", ""),
		info.get("kind", "")]
	if key == _info_key or _info_title == null:
		return
	_info_key = key
	if info.is_empty():
		_info_title.text = CircuitBoardView.IDLE_TITLE
		_info_title.modulate = CircuitCartBody.light_of(PALE)
		_info_text.text = CircuitBoardView.IDLE_TEXT
		return
	_info_title.text = String(info.get("name", ""))
	_info_title.modulate = CircuitCartBody.light_of(CircuitCartBody.tint_of(String(info.get("kind", ""))))
	_info_text.text = String(info.get("text", ""))

func info_title() -> String:
	return _info_title.text if _info_title != null else ""

func info_text() -> String:
	return _info_text.text if _info_text != null else ""

## Licht und Nummer eines Sockels (Test).
func socket_light(row: int, permanent: bool) -> Color:
	var socket: Dictionary = _sockets.get(("b%d" if permanent else "r%d") % row, {})
	if socket.is_empty():
		return Color.BLACK
	return ((socket["light"] as MeshInstance3D).material_override as StandardMaterial3D).albedo_color

# --- Fahrten ------------------------------------------------------------------------------

func _rise(cart: CircuitCartBody, at: Vector3, hard: bool) -> void:
	var low := at - Vector3.UP * (CircuitCartBody.HEIGHT + BED + 0.05) * _scale
	cart.position = at if hard else low
	if hard:
		return
	_ride(cart, func(s: float) -> void:
		cart.position = low.lerp(at, s), RISE_TIME, Tween.EASE_OUT)

func _sink(cart: CircuitCartBody, hard: bool) -> void:
	if hard or not is_inside_tree():
		_drop_ride(cart)
		cart.free()
		return
	var from := cart.position
	var low := from - Vector3.UP * (CircuitCartBody.HEIGHT + BED + 0.05) * _scale
	var tween := _ride(cart, func(s: float) -> void:
		cart.position = from.lerp(low, s), SINK_TIME, Tween.EASE_IN)
	tween.finished.connect(func() -> void:
		_rides.erase(cart)
		if is_instance_valid(cart):
			cart.queue_free())

## Im Trage-Bogen vom R- auf den B-Sockel, dann schließen die Klammern und die Lötpunkte blitzen.
func _solder(cart: CircuitCartBody, from: Vector3, to: Vector3, view: Dictionary,
		hard: bool) -> void:
	var start := cart.position if _rides.has(cart) else from
	cart.setup(view, true)
	cart.set_clamp(0.0 if not hard else 1.0)
	if hard or not is_inside_tree():
		cart.position = to
		cart.set_clamp(1.0)
		return
	_drop_ride(cart)
	var peak := CARRY_PEAK * _scale
	var tween := create_tween()
	_rides[cart] = tween
	tween.tween_method(func(s: float) -> void:
		cart.position = start.lerp(to, s) + Vector3.UP * peak * sin(PI * s),
		0.0, 1.0, CARRY_TIME).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_method(cart.set_clamp, 0.0, 1.0, CLAMP_TIME).set_trans(Tween.TRANS_BACK) \
		.set_ease(Tween.EASE_OUT)
	tween.tween_callback(cart.flash_solder)
	tween.finished.connect(func() -> void: _rides.erase(cart))

func _ride(cart: CircuitCartBody, step: Callable, time: float, ease: Tween.EaseType) -> Tween:
	_drop_ride(cart)
	var tween := create_tween()
	_rides[cart] = tween
	tween.tween_method(step, 0.0, 1.0, time).set_trans(Tween.TRANS_SINE).set_ease(ease)
	tween.finished.connect(_on_ride_done.bind(cart))
	return tween

func _drop_ride(cart: CircuitCartBody) -> void:
	var old: Tween = _rides.get(cart)
	if old != null and old.is_valid():
		old.kill()
	_rides.erase(cart)

func _on_ride_done(cart: CircuitCartBody) -> void:
	if _carts.values().has(cart):
		_rides.erase(cart)

# --- Zustand ------------------------------------------------------------------------------

## Je Sockel die Schaltung, die er tragen soll ("" = leer).
static func _wanted(state: Dictionary) -> Dictionary:
	var out := {}
	var akt: Array = state.get("akt", [])
	var permanent: Array = state.get("permanent", [])
	for i in CircuitBoardView.AKT_SLOTS:
		var view: Dictionary = akt[i] if i < akt.size() else {}
		out["r%d" % i] = String(view.get("id", ""))
	for i in CircuitBoardView.PERMANENT_SLOTS:
		var view: Dictionary = permanent[i] if i < permanent.size() else {}
		out["b%d" % i] = String(view.get("id", ""))
	return out

static func _views(state: Dictionary) -> Dictionary:
	var out := {}
	var akt: Array = state.get("akt", [])
	var permanent: Array = state.get("permanent", [])
	for i in akt.size():
		out["r%d" % i] = akt[i]
	for i in permanent.size():
		out["b%d" % i] = permanent[i]
	return out

static func _tag_from(moved: Dictionary, to: String) -> String:
	for from: String in moved:
		if moved[from] == to:
			return from
	return to

func _socket_of(tag: String) -> Vector3:
	var socket: Dictionary = _sockets.get(tag, {})
	return socket.get("center", Vector3.ZERO)

## Zustandslicht und Nummer je Sockel: die Farbe der Schaltung, leer schwach.
func _write_lights() -> void:
	for tag: String in _sockets:
		var socket: Dictionary = _sockets[tag]
		var cart: CircuitCartBody = _carts.get(tag)
		var color := CircuitCartBody.light_of(cart.tint()) if cart != null else EMPTY_LIGHT
		((socket["light"] as MeshInstance3D).material_override as StandardMaterial3D).albedo_color = color
		(socket["number"] as Label3D).modulate = color if cart != null else EMPTY_NUMBER

# --- Grundriß -----------------------------------------------------------------------------

## Teil (Mitte x Bild-rechts, Mitte y Bild-oben) -> lokaler Punkt in Höhe BASE + lift.
func _top(part: Rect2, lift: float) -> Vector3:
	return Vector3(part.position.y * _scale, BASE + lift, part.position.x * _scale)

## Teil-Maß (Breite Bild-rechts, Höhe Bild-oben) -> (Welt-X, Welt-Z).
func _size(part: Rect2) -> Vector2:
	return Vector2(part.size.y, part.size.x) * _scale

func _flat_box(part: String, rect: Rect2, height: float, material: Material) -> MeshInstance3D:
	var size := _size(rect)
	return StationParts.box(self, part, Vector3(size.x, height, size.y),
		_top(rect, height * 0.5), material)
