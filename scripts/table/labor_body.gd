class_name LaborBody
extends Node3D
## Der Körper des LABORS (Spieler-Wahl 2026-12-02, tools/blender_labor_bench_variants.py): rechts
## die gemeinsame KONSOLE (Namens-Schild, Rundenzähler, Wurfplatz des Glückswürfels, Status,
## START), links in einer Messing-Wanne der ARBEITSBEREICH der Station - Seelen-Transfer: zwei
## Wiegen an einer Glasleitung; Charm-Kopierer: Doppel-Laufwerk mit Linse; Modul-Kopierer: zwei
## Sockel unter einer Abtast-Brücke; Karten-Presse: sechs Schlitze mit stehenden Karten, die
## Ausgabe als Ergebnis, darüber die Seiten-Auskunft. Ursprung = Stationsmitte auf dem Tisch,
## lokal +X = Bild-oben, +Z = Bild-rechts. Alles Eigenlicht unter der Bloom-Schwelle.

const DECK := 0.3
const KEY_LIFT := 0.05
## Der Trage-Bogen eines Einsatzes in den Arbeitsbereich.
const FLY_TIME := 0.55
const FLY_PEAK := 3.0
const APPEAR_TIME := 0.5
const FIELD_STAGGER := 0.12
const FIELD_FADE := 0.3

## Seelen-Transfer: die Wiegen (Ebene um die Stationsmitte) und die Höhe ihres Bodens.
const SOUL_SEATS := [Vector2(-10.6, -1.25), Vector2(2.0, -1.25)]
const CRADLE_TOP := 0.29
## Charm-Kopierer: Mitte der Diskette im Original-Laufwerk und der Kopie.
const DISK_SEATS := [Vector2(-9.6, -1.3), Vector2(1.0, -1.3)]
const LENS := Vector2(-4.3, -0.9)
## Modul-Kopierer: die zwei Sockel und ihre Oberkante über dem Deck.
const SOCKETS := [Vector2(-8.9, -1.0), Vector2(0.3, -1.0)]
const SOCKET_TOP := 0.45
## Karten-Presse: das Magazin links (Mitte, vorderster Schlitz, Teilung, Oberkante über dem Deck).
## Die Karte steht senkrecht im Schlitz (Langseite quer) und ragt CARD_PROUD heraus; an beiden
## Enden hält sie eine KLEMMBACKE, die in ihrer Sortenfarbe leuchtet. Unter dem Zeiger steigt sie
## heraus, gleitet über die vorderste Reihe und lehnt sich lesbar zur Kamera.
const SLOT_X := -9.3
const SLOT_Y := -3.85
const SLOT_PITCH := 1.0
const SLOT_TOP := 0.4
const CARD_PROUD := 1.6
const CARD_LEAN := deg_to_rad(40.0)
## Gezeigt steht ihre Unterkante über den Klemmbacken.
const SHOW_LIFT := 1.9
## Gezeigt rückt sie zur Bildmitte: gehoben drängt die Perspektive sie sonst über den Rand.
const SHOW_SHIFT := 2.4
const SHOW_TIME := 0.18
## Die Klemmbacke: Abstand ihrer Mitte von der Schlitzmitte, wie weit sie über die Kartenkante greift.
const JAW_Z := CARD.x * 0.5 + 0.12
const JAW_GRIP := 0.3
## Die Ausgabe (Platte 5,9 × 4,2) und die Seiten-Auskunft darüber.
const OUTPUT := Vector2(0.9, -2.0)
const OUTPUT_PLATE := Vector2(5.9, 4.2)
const OUTPUT_FLOOR := Vector2(5.4, 3.7)
## Das Netz füllt den Boden der Ausgabe bis auf diesen Rand.
const NET_ROOM := Vector2(5.2, 3.5)
## Die Backung des Netzes: Pixel je Zelle.
const NET_PX := 96.0
const INFO := Vector2(0.1, 2.55)
const INFO_SIZE := Vector2(8.8, 3.4)
## Die liegende Karte (Welt).
const CARD := Vector2(1.62, 1.08) * PackDrawerView.CASSETTE_SCALE

const VIOLET := Color(CasinoStyle.ENERGY.r / CasinoStyle.ENERGY.b * 0.92,
	CasinoStyle.ENERGY.g / CasinoStyle.ENERGY.b * 0.92, 0.92)
const GOLD_LIT := Color(CasinoStyle.GOLD.r * 0.92, CasinoStyle.GOLD.g * 0.92, CasinoStyle.GOLD.b * 0.92)
const FIELD_DIM := Color(VIOLET.r * 0.3, VIOLET.g * 0.3, VIOLET.b * 0.3)
const BRASS := Color(0.84, 0.62, 0.24)
const SOUL := Color(0.25, 0.85, 0.92)
const GREEN := Color(0.31, 0.92, 0.48)
const AMBER := Color(0.92, 0.66, 0.24)
const RED := Color(0.92, 0.3, 0.37)
const BLUE := Color(0.29, 0.66, 0.92)
const STEEL_BLUE := Color(0.37, 0.66, 0.78)
const LABEL := Color(0.92, 0.91, 0.92)
const LABEL_DIM := Color(0.42, 0.4, 0.5)
const GLASS := Color(0.012, 0.012, 0.02)
const LACQUER := Color(0.05, 0.05, 0.06)
const DECK_COLOR := Color(0.035, 0.035, 0.045)
const CONSOLE_COLOR := Color(0.2, 0.21, 0.24)
const EPOXY := Color(0.08, 0.085, 0.095)
const PCB := Color(0.02, 0.07, 0.045)
const BRIGHT_STEEL := Color(0.78, 0.8, 0.85)
const SILK := Color(0.6, 0.64, 0.62)
const TUBE_TINT := Color(0.62, 0.68, 0.88, 0.16)

var _built := false
var _writes := 0
var _key := ""
var _state := {}
var _parts := {}
var _mat := {}
var _field_mats: Array[StandardMaterial3D] = []
var _field_states: Array[String] = []
var _field_tween: Tween
var _pad_ring: StandardMaterial3D
## Je fliegendem Einsatz sein Tween; solange legt der Schreiber ihn nicht neu.
var _flights := {}
var _appear_tween: Tween
var _work: Node3D
var _work_key := ""
var _items_host: Node3D
var _items: Array[Node3D] = []
var _item_kinds: Array[String] = []
var _item_keys: Array[String] = []
var _items_key := ""
var _name_label: Label3D
var _key_cap: Node3D
var _key_rim_mat: StandardMaterial3D
var _start_label: Label3D
var _price_label: Label3D
var _price_glass: MeshInstance3D
var _bolt: MeshInstance3D
var _status_label: Label3D
var _hovered := ""
var _hover_face := -1
## Die gezeigte Karte (Index im Einsatz, -1 = keine) und je Karten-Körper sein Anteil 0 (steckt) .. 1 (gezeigt).
var _hover_card := -1
var _shown := {}
var _show_tweens := {}
var _clip_lamps: Array[StandardMaterial3D] = []
var _clip_tints: Array[Color] = []
## Die Backung des Ergebnis-Netzes: sie überlebt den Neubau des Arbeitsbereichs.
var _net_oven: SubViewport
var _net_key := ""

## parts: je Teil ein Rechteck in der Ebene (x = Bild-rechts, y = Bild-unten, Welt-Einheiten,
## um die Stationsmitte) - die Schlüssel von LaborView.PARTS.
func setup(parts: Dictionary) -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	_field_mats.clear()
	_field_states.clear()
	_items.clear()
	_item_kinds.clear()
	_item_keys.clear()
	_flights.clear()
	_items_key = ""
	_work = null
	_work_key = ""
	_key = ""
	_parts = {}
	for key: String in parts:
		var r: Rect2 = parts[key]
		# Intern: Mitte und Größe, y Bild-OBEN.
		_parts[key] = Rect2(Vector2(r.get_center().x, -r.get_center().y), r.size)
	_build_materials()
	_build_chassis()
	_build_console()
	_items_host = Node3D.new()
	_items_host.name = "Einsatz"
	add_child(_items_host)
	_built = true
	if not _state.is_empty():
		var state := _state
		_state = {}
		seat(state, true)

## Ebene (rechts, oben) -> lokal (x = Bild-oben, z = Bild-rechts).
static func _v(p: Vector2, y: float) -> Vector3:
	return Vector3(p.y, y, p.x)

# --- Der EINE Schreiber -----------------------------------------------------------------

## state: LaborView.body_state(). hard = ungesehen: ohne Aufleuchten.
func seat(state: Dictionary, hard := false) -> void:
	if not _built:
		_state = state.duplicate()
		return
	var key := str(state)
	if key == _key:
		if hard:
			settle_hard()
		return
	_key = key
	_writes += 1
	_state = state.duplicate()
	_write_fields(state.get("fields", []), hard)
	_write_labels(state)
	_write_work()
	if hard:
		settle_hard()
	else:
		_lay_items()

## Der harte Weg: Felder ohne Aufleuchten, kein Flug, kein Wachsen.
func settle_hard() -> void:
	if _field_tween != null and _field_tween.is_valid():
		_field_tween.kill()
	_field_tween = null
	for i in _field_mats.size():
		_field_mats[i].albedo_color = _field_color(_field_states[i])
	_kill_flights()
	_lay_items()
	if _appear_tween != null and _appear_tween.is_valid():
		_appear_tween.kill()
		_set_appear(1.0)
	_appear_tween = null

## Das erste Erscheinen: das Labor wächst aus dem Tisch.
func appear() -> void:
	if _appear_tween != null and _appear_tween.is_valid():
		_appear_tween.kill()
	_set_appear(0.0)
	_appear_tween = create_tween()
	_appear_tween.tween_method(_set_appear, 0.0, 1.0, APPEAR_TIME) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

func _set_appear(share: float) -> void:
	scale = Vector3(1.0, maxf(share, 0.02), 1.0)

func appearing() -> bool:
	return _appear_tween != null and _appear_tween.is_valid()

func riding() -> bool:
	return _field_tween != null and _field_tween.is_valid()

func writes() -> int:
	return _writes

func station() -> String:
	return String(_state.get("station", "seele"))

# --- Felder -----------------------------------------------------------------------------

func _field_color(state: String) -> Color:
	match state:
		LaborView.FIELD_ROLL:
			return GOLD_LIT
		LaborView.FIELD_ROUND:
			return VIOLET
	return FIELD_DIM

## Endzustand zuerst; neu entflammte Felder leuchten danach nacheinander auf.
func _write_fields(fields: Array, hard: bool) -> void:
	if _field_tween != null and _field_tween.is_valid():
		_field_tween.kill()
	_field_tween = null
	var fresh: Array[int] = []
	for i in _field_mats.size():
		var want := String(fields[i]) if i < fields.size() else LaborView.FIELD_OFF
		if want != LaborView.FIELD_OFF and want != _field_states[i]:
			fresh.append(i)
		_field_states[i] = want
		_field_mats[i].albedo_color = _field_color(want)
	if hard or fresh.is_empty():
		return
	_field_tween = create_tween().set_parallel(true)
	for k in fresh.size():
		var i := fresh[k]
		_field_mats[i].albedo_color = FIELD_DIM
		_field_tween.tween_property(_field_mats[i], "albedo_color", _field_color(_field_states[i]),
			FIELD_FADE).set_delay(float(k) * FIELD_STAGGER)

func field_state(i: int) -> String:
	return _field_states[i]

func field_color(i: int) -> Color:
	return _field_mats[i].albedo_color

# --- Schrift der Konsole ----------------------------------------------------------------

func _write_labels(state: Dictionary) -> void:
	_name_label.text = String(state.get("name", ""))
	_name_label.font_size = _fit(_name_label, float(_name_label.get_meta(&"room")))
	var phase := String(state.get("phase", LaborView.PHASE_READY))
	var lit := bool(state.get("start_lit", false))
	var ready := phase == LaborView.PHASE_READY
	var affordable := bool(state.get("affordable", true))
	_start_label.text = String(state.get("start_text", "START"))
	var start_at: Vector3 = _start_label.get_meta(&"left") if ready else _start_label.get_meta(&"mid")
	_start_label.position = start_at
	_start_label.modulate = LABEL if ready and affordable else (GREEN if phase == LaborView.PHASE_DONE
		else LABEL_DIM)
	_price_label.visible = ready
	_price_glass.visible = ready
	var price_text := String(state.get("price_text", ""))
	_price_label.text = price_text
	_price_label.font_size = _fit(_price_label, float(_price_label.get_meta(&"room")))
	var energy := VIOLET if affordable else VIOLET.darkened(0.6)
	_price_label.modulate = energy
	_bolt.visible = ready and price_text != "FREI" and price_text != ""
	(_bolt.material_override as StandardMaterial3D).albedo_color = energy
	_key_rim_mat.albedo_color = VIOLET if lit else (GREEN if phase == LaborView.PHASE_DONE
		else FIELD_DIM)
	_status_label.text = String(state.get("status", ""))
	_status_label.font_size = _fit(_status_label, float(_status_label.get_meta(&"room")))
	match String(state.get("status_kind", "")):
		LaborView.STATUS_DONE:
			_status_label.modulate = GREEN
		LaborView.STATUS_BLOCKED:
			_status_label.modulate = AMBER
		LaborView.STATUS_STAGING:
			_status_label.modulate = GOLD_LIT
		_:
			_status_label.modulate = VIOLET
	_pad_ring.albedo_color = GOLD_LIT if String(state.get("status", "")) == "WÜRFELT" else GREEN.darkened(0.45)

## Eine Zeile so groß wie die Breite (Welt) erlaubt, höchstens die gebaute Größe.
static func _fit(label: Label3D, width: float) -> int:
	return CharmDiskView.fit_line(label.text, width / label.pixel_size, StationParts.FONT_SIZE, 16)

func name_shown() -> String:
	return _name_label.text

func start_shown() -> String:
	return _start_label.text

func price_shown() -> String:
	return _price_label.text if _price_label.visible else ""

func status_shown() -> String:
	return _status_label.text

func status_color() -> Color:
	return _status_label.modulate

func start_lit() -> bool:
	return _key_rim_mat.albedo_color == VIOLET

# --- Zeiger -----------------------------------------------------------------------------

## Das Teil unter dem Zeiger ("chamber", "start", ... oder ""): die Taste hebt sich ab.
func set_hovered(part: String) -> void:
	if part == _hovered:
		return
	_hovered = part
	if _key_cap != null:
		_key_cap.position.y = KEY_LIFT if part == "start" else 0.0

func hovered() -> String:
	return _hovered

## Die Seite der Ergebnis-Karte unter einem Weltpunkt (-1 = keine; nur die Karten-Presse).
func result_face_at(world: Vector3) -> int:
	if station() != Labor.KARTEN or (_info().get("net", []) as Array).is_empty():
		return -1
	var local := to_local(world)
	var p := Vector2(local.z, local.x)
	var cell := net_cell()
	for face in StampNet.FACES:
		if Rect2(_net_cell_center(face) - Vector2.ONE * cell * 0.5, Vector2.ONE * cell).has_point(p):
			return face
	return -1

## Die überfahrene Seite der Ergebnis-Karte: die Seiten-Auskunft nennt sie.
func set_hover_face(face: int) -> void:
	if face == _hover_face:
		return
	_hover_face = face
	if _built and not _state.is_empty():
		_write_work()

func hover_face() -> int:
	return _hover_face

## Die Zelle des Netzes (Welt): so groß, wie der Boden der Ausgabe hergibt.
static func net_cell() -> float:
	var span := DieNetView.net_size(1.0)
	return minf(NET_ROOM.x / span.x, NET_ROOM.y / span.y)

## Die Mitte einer Seite im Netz der Ausgabe - dieselbe Lage wie in jedem Würfelnetz.
static func _net_cell_center(face: int) -> Vector2:
	var cell := net_cell()
	var span := DieNetView.net_size(cell)
	var p := DieNetView.cell_position(face, cell) + Vector2.ONE * cell * 0.5
	return OUTPUT + Vector2(p.x - span.x * 0.5, span.y * 0.5 - p.y)

# --- Einsatz ----------------------------------------------------------------------------

## items: je Einsatz {kind, item} wie ein Schwarzmarkt-Fach (GameRun.KIND_*; eine Karte als Pack),
## gebaut in echter Größe über SecretShopBody.spawn_ware, der Charm als nackte Diskette. Ein Ding,
## das bleibt, behält seinen Körper (und seinen Flug); nur Neues wird gebaut.
func set_items(items: Array) -> void:
	var key := ""
	for entry in items:
		key += _item_key(entry) + "|"
	if key == _items_key:
		return
	_items_key = key
	var old_bodies := _items.duplicate()
	var old_keys := _item_keys.duplicate()
	_items.clear()
	_item_kinds.clear()
	_item_keys.clear()
	if _items_host == null:
		return
	for entry in items:
		var data: Dictionary = entry
		var kind := String(data.get("kind", ""))
		var item_key := _item_key(data)
		var body: Node3D = null
		var at := old_keys.find(item_key)
		if at >= 0:
			body = old_bodies[at]
			old_keys[at] = ""
			old_bodies[at] = null
		elif kind == GameRun.KIND_CHARM:
			var disk := CharmDiskView.new(data.get("item") as Charm)
			disk.name = "Diskette"
			_items_host.add_child(disk)
			body = disk
		else:
			body = SecretShopBody.spawn_ware(kind, data.get("item"), _items_host)
		if body == null or not is_instance_valid(body):
			continue
		_items.append(body)
		_item_kinds.append(kind)
		_item_keys.append(item_key)
	# Die Indizes können wandern: der Zeiger fragt im nächsten Bild neu.
	_hover_card = -2
	set_hover_card(-1)
	for body: Node3D in old_bodies:
		_forget_shown(body)
		if body != null and is_instance_valid(body):
			_kill_flight(body)
			body.get_parent().remove_child(body)
			body.queue_free()
	_lay_items()

static func _item_key(entry: Dictionary) -> String:
	var item: Variant = entry.get("item")
	return "%s:%d" % [String(entry.get("kind", "")), (item as Object).get_instance_id() if item is Object else 0]

func items() -> Array[Node3D]:
	return _items

## Gibt Einsatz i frei: er verläßt das Labor (Welt-Lage bleibt) und gehört danach host.
func release_item(i: int, host: Node) -> Node3D:
	if i < 0 or i >= _items.size():
		return null
	var body := _items[i]
	_kill_flight(body)
	_forget_shown(body)
	if i == _hover_card:
		_hover_card = -1
	_items.remove_at(i)
	_item_kinds.remove_at(i)
	_item_keys.remove_at(i)
	_items_key = ""
	for key in _item_keys:
		_items_key += key + "|"
	if body == null or not is_instance_valid(body):
		return null
	var at := body.global_transform
	body.get_parent().remove_child(body)
	host.add_child(body)
	body.global_transform = at
	_lay_items()
	return body

## Wie viele Karten noch im Magazin stehen: die Presse nimmt sie Runde um Runde.
func cards_left() -> int:
	var count := 0
	for body in _items:
		if body is DataCellView:
			count += 1
	if String(_state.get("phase", "")) == LaborView.PHASE_DONE:
		return 0
	return count - int(round(float(count) * float(_state.get("progress", 0.0))))

## Die Lage jedes Einsatzes im Arbeitsbereich (Endzustand); wer fliegt, landet selbst dort.
func _lay_items() -> void:
	if _items_host == null:
		return
	var left := cards_left()
	var card := 0
	for i in _items.size():
		var body := _items[i]
		if body is DataCellView:
			var cell := body as DataCellView
			cell.set_body_scale(PackDrawerView.CASSETTE_SCALE)
			cell.visible = card < left
			card += 1
		if _flights.has(body):
			continue
		_place_item(i)

## Schreibt Einsatz i hart auf seinen Platz.
func _place_item(i: int) -> void:
	var body := _items[i]
	var pose := item_pose(i)
	if body is DataCellView and body.is_inside_tree():
		(body as DataCellView).lie_on_glass(to_global(pose.origin))
		body.basis = pose.basis
	else:
		body.transform = pose

## Die Lage von Einsatz i (lokal); eine Karte nach ihrem Zeige-Anteil.
func item_pose(i: int) -> Transform3D:
	if i < 0 or i >= _items.size() or not (_items[i] is DataCellView):
		return Transform3D(Basis.IDENTITY, seat_local(i))
	var k := 0
	for j in i:
		if _items[j] is DataCellView:
			k += 1
	return card_pose(k, float(_shown.get(_items[i], 0.0)))

## Karte k: share 0 steht sie senkrecht im Schlitz (CARD_PROUD ragt heraus), 1 lehnt sie über
## der vordersten Reihe.
## Gedreht wird um ihre Unterkante; erst die Vierteldrehung jeder Magazin-Karte (Langseite quer).
static func card_pose(k: int, share: float) -> Transform3D:
	var s := clampf(share, 0.0, 1.0)
	var angle := lerpf(PI * 0.5, CARD_LEAN, s)
	var top := DECK + SLOT_TOP
	var row := lerpf(SLOT_Y + float(k) * SLOT_PITCH, SLOT_Y, s)
	var bottom := lerpf(top + CARD_PROUD - CARD.y, top + SHOW_LIFT, s)
	var half := CARD.y * 0.5
	var basis := Basis(Vector3(0.0, 0.0, 1.0), angle) * Basis(Vector3.UP, -PI * 0.5)
	var x := SLOT_X + SHOW_SHIFT * s
	return Transform3D(basis, _v(Vector2(x, row + half * cos(angle)), bottom + half * sin(angle)))

## Die Karte unter einem Weltstrahl (Index im Einsatz, -1 = keine): die nächste getroffene
## Kartenfläche, sonst der Schlitz samt Klemmbacken, in dem eine steckt.
func card_under_ray(from: Vector3, dir: Vector3) -> int:
	if station() != Labor.KARTEN:
		return -1
	var o := to_local(from)
	var d := (global_basis.inverse() * dir).normalized()
	var best := -1
	var near := INF
	for i in _items.size():
		if not (_items[i] is DataCellView) or not _items[i].visible:
			continue
		var pose := item_pose(i)
		var denom := d.dot(pose.basis.y)
		if absf(denom) < 0.0001:
			continue
		var t := (pose.origin - o).dot(pose.basis.y) / denom
		var hit := o + d * t - pose.origin
		if t > 0.0 and t < near and absf(hit.dot(pose.basis.x)) <= CARD.x * 0.5 				and absf(hit.dot(pose.basis.z)) <= CARD.y * 0.5:
			near = t
			best = i
	if best >= 0 or absf(d.y) < 0.0001:
		return best
	var t := (DECK + SLOT_TOP - o.y) / d.y
	if t <= 0.0:
		return -1
	var at := o + d * t
	var p := Vector2(at.z, at.x)
	var k := 0
	for i in _items.size():
		if not (_items[i] is DataCellView):
			continue
		var row := Rect2(Vector2(SLOT_X - JAW_Z - 0.4, SLOT_Y + float(k) * SLOT_PITCH - SLOT_PITCH * 0.5),
			Vector2((JAW_Z + 0.4) * 2.0, SLOT_PITCH))
		k += 1
		if _items[i].visible and row.has_point(p):
			return i
	return -1

## Die Karte unter dem Zeiger steigt heraus, jede andere steckt wieder.
func set_hover_card(i: int) -> void:
	if i == _hover_card:
		return
	_hover_card = i
	for j in _items.size():
		var body := _items[j]
		if not (body is DataCellView):
			continue
		var want := 1.0 if j == i else 0.0
		var tween: Tween = _show_tweens.get(body)
		if tween != null and tween.is_valid():
			tween.kill()
		var from := float(_shown.get(body, 0.0))
		if is_equal_approx(from, want):
			continue
		var next := create_tween()
		next.tween_method(func(share: float) -> void:
			if not is_instance_valid(body):
				return
			_shown[body] = share
			var at := _items.find(body)
			if at >= 0 and not _flights.has(body):
				_place_item(at), from, want, SHOW_TIME * absf(want - from)) \
			.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		_show_tweens[body] = next
	_write_clip_lamps()

func hover_card() -> int:
	return _hover_card

func card_shown(i: int) -> float:
	return float(_shown.get(_items[i], 0.0)) if i >= 0 and i < _items.size() else 0.0

## Die Riegel-Lampen: Sortenfarbe, der Schlitz der gezeigten Karte gold.
func _write_clip_lamps() -> void:
	for k in _clip_lamps.size():
		var hot := false
		var n := 0
		for i in _items.size():
			if _items[i] is DataCellView:
				if n == k:
					hot = i == _hover_card
				n += 1
		var tint: Color = GOLD_LIT if hot else _clip_tints[k]
		_clip_lamps[k].albedo_color = tint
		_clip_lamps[k].emission = tint

## Der Platz von Einsatz i im Arbeitsbereich (lokal).
func seat_local(i: int) -> Vector3:
	match station():
		Labor.SEELE:
			return _v(SOUL_SEATS[clampi(i, 0, 1)], DECK + CRADLE_TOP + DieBuilder.HALF_EXTENT * DiceTrayView.DIE_SCALE)
		Labor.CHARM:
			return _v(DISK_SEATS[0], DECK + 0.02)
		Labor.MODUL:
			return _v(SOCKETS[0], DECK + SOCKET_TOP)
	return card_pose(i, 0.0).origin

func seat_point(i: int) -> Vector3:
	return to_global(seat_local(i))

## Einsatz i fliegt im Trage-Bogen von from (Weltpunkt oder Welt-Transform) auf seinen Platz;
## das Ziel wird je Schritt neu gefragt, rückt er auf, landet er am neuen Platz. settle_hard
## legt ihn hart dorthin.
func fly_in(i: int, from: Variant, time := FLY_TIME, peak := FLY_PEAK) -> void:
	if i < 0 or i >= _items.size() or not _items[i].is_inside_tree():
		return
	var body := _items[i]
	_kill_flight(body)
	_place_item(i)
	var start: Transform3D = from if from is Transform3D \
		else Transform3D(body.global_basis, from as Vector3)
	var turn_from := Quaternion(start.basis.orthonormalized())
	body.global_position = start.origin
	if body is DataCellView:
		body.global_basis = Basis(turn_from)
	var tween := create_tween()
	tween.tween_method(func(share: float) -> void:
		var at := _items.find(body)
		if at < 0 or not is_instance_valid(body):
			return
		var end := global_transform * item_pose(at)
		var hump := maxf(start.origin.y, end.origin.y) + peak - (start.origin.y + end.origin.y) * 0.5
		var spot := start.origin.lerp(end.origin, share)
		spot.y += 4.0 * hump * share * (1.0 - share)
		body.global_position = spot
		if body is DataCellView:
			body.global_basis = Basis(turn_from.slerp(Quaternion(end.basis.orthonormalized()), share)), \
		0.0, 1.0, time).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tween.finished.connect(func() -> void:
		_flights.erase(body)
		var at := _items.find(body)
		if at >= 0 and is_instance_valid(body):
			_place_item(at))
	_flights[body] = tween

func _forget_shown(body: Node3D) -> void:
	var tween: Tween = _show_tweens.get(body)
	if tween != null and tween.is_valid():
		tween.kill()
	_show_tweens.erase(body)
	_shown.erase(body)

## Fliegt noch ein Einsatz in den Arbeitsbereich?
func flying() -> bool:
	return not _flights.is_empty()

func _kill_flight(body: Node3D) -> void:
	var tween: Tween = _flights.get(body)
	if tween != null and tween.is_valid():
		tween.kill()
	_flights.erase(body)

func _kill_flights() -> void:
	for body: Node3D in _flights.keys():
		_kill_flight(body)
	_flights.clear()

## Wo der Glückswürfel würfelt: auf dem Wurfplatz der Konsole.
func lid_point() -> Vector3:
	var pad: Rect2 = _parts.get("pad", Rect2())
	return to_global(_v(pad.position, DECK + 0.32))

func start_point() -> Vector3:
	var key: Rect2 = _parts.get("start", Rect2())
	return to_global(_v(key.position, 0.5))

## Wo das Ergebnis den Arbeitsbereich verläßt (Welt).
func output_point() -> Vector3:
	match station():
		Labor.KARTEN:
			return to_global(_v(OUTPUT, DECK + 0.3))
		Labor.CHARM:
			return to_global(_v(DISK_SEATS[1], DECK + 0.02))
		Labor.MODUL:
			return to_global(_v(SOCKETS[1], DECK + SOCKET_TOP))
	return to_global(_v(SOUL_SEATS[1], DECK + CRADLE_TOP))

# --- Bau: Gehäuse und Konsole -----------------------------------------------------------

func _build_materials() -> void:
	_mat = {
		"brass": StationParts.steel(BRASS, 0.3, 0.06),
		"steel": StationParts.steel(ChipFrameView.STEEL, 0.4, 0.1),
		"bright": StationParts.steel(BRIGHT_STEEL, 0.6, 0.05),
		"dark": StationParts.steel(CONSOLE_COLOR, 0.3, 0.0),
		"lacquer": StationParts.steel(LACQUER, 0.1, 0.0),
		"epoxy": StationParts.steel(EPOXY, 0.2, 0.0),
		"deck": StationParts.lit(DECK_COLOR),
		"pcb": StationParts.lit(PCB),
		"glass": StationParts.lit(GLASS),
		"silk": StationParts.lit(SILK),
	}

## Ein Quader über einem Rechteck der Ebene (c = Mitte, size = Breite Bild-rechts, Höhe Bild-oben).
func _slab(host: Node3D, part: String, c: Vector2, size: Vector2, y0: float, y1: float,
		material: Material) -> MeshInstance3D:
	return StationParts.box(host, part, Vector3(size.y, y1 - y0, size.x), _v(c, (y0 + y1) * 0.5), material)

func _glow(color: Color, energy := 1.0) -> StandardMaterial3D:
	return StationParts.lit(Color(color.r * energy, color.g * energy, color.b * energy))

static func _dim(color: Color) -> Color:
	return Color(color.r * 0.16, color.g * 0.16, color.b * 0.16)

## Ein Anzeige-Fenster: Stahlrahmen und Rauchglas; liefert die Höhe seiner Glasfläche.
func _window(host: Node3D, part: String, c: Vector2, size: Vector2, y := DECK) -> float:
	_slab(host, part + "Rahmen", c, size, y, y + 0.16, _mat["steel"])
	_slab(host, part + "Glas", c, size - Vector2(0.3, 0.3), y + 0.16, y + 0.18, _mat["glass"])
	return y + 0.185

## Eine Zeile flacher Schrift, auf room (Welt) eingepaßt.
func _text(host: Node3D, part: String, text: String, c: Vector2, y: float, height: float, color: Color,
		room := 0.0) -> Label3D:
	var label := StationParts.label(host, part, text, _v(c, y), height, color)
	if room > 0.0:
		label.font_size = _fit(label, room)
	return label

func _frame(host: Node3D, part: String, c: Vector2, outer: Vector2, band: float, y: float, height: float,
		material: Material) -> void:
	StationParts.swarm(host, part, StationParts.frame_boxes(Vector2(c.y, c.x), Vector2(outer.y, outer.x),
		Vector2(outer.y - band * 2.0, outer.x - band * 2.0), y, height), material)

func _build_chassis() -> void:
	var dish: Rect2 = _parts["dish"]
	var work: Rect2 = _parts["chamber"]
	var console: Rect2 = _parts["console"]
	_slab(self, "Wanne", dish.position, dish.size, 0.0, DECK - 0.04, _mat["brass"])
	_slab(self, "Deck", work.position, work.size, DECK - 0.04, DECK, _mat["deck"])
	_slab(self, "Konsole", console.position, console.size, 0.0, DECK, _mat["dark"])
	# Der Bus zwischen Arbeitsbereich und Konsole.
	var x0 := dish.position.x + dish.size.x * 0.5
	var x1 := console.position.x - console.size.x * 0.5
	var bus: Array[Transform3D] = []
	for y in [-0.6, -0.2, 0.2, 0.6]:
		bus.append(StationParts.cube(Vector3(0.22, 0.1, maxf(x1 - x0, 0.05)), _v(Vector2((x0 + x1) * 0.5, y), 0.05)))
	StationParts.swarm(self, "Bus", bus, _mat["brass"])
	var screws: Array[Transform3D] = []
	for sx in [-1.0, 1.0]:
		for sy in [-1.0, 1.0]:
			screws.append(StationParts.cube(Vector3(0.26, 0.04, 0.26),
				_v(work.position + Vector2(sx * (work.size.x * 0.5 - 0.4), sy * (work.size.y * 0.5 - 0.4)), DECK + 0.02)))
			screws.append(StationParts.cube(Vector3(0.26, 0.04, 0.26),
				_v(console.position + Vector2(sx * (console.size.x * 0.5 - 0.4), sy * (console.size.y * 0.5 - 0.4)), DECK + 0.02)))
	StationParts.swarm(self, "Schrauben", screws, _mat["bright"])
	# Bestückungs-Winkel an den Ecken des Grundrisses.
	var half := LaborView.UNITS * 0.5
	var k := 0.9
	var corners: Array[Transform3D] = []
	for sx in [-1.0, 1.0]:
		for sy in [-1.0, 1.0]:
			var corner := Vector2(sx * (half.x - 0.035), sy * (half.y - 0.035))
			corners.append(StationParts.cube(Vector3(0.07, 0.004, k), _v(corner - Vector2(sx * k * 0.5, 0.0), 0.003)))
			corners.append(StationParts.cube(Vector3(k, 0.004, 0.07), _v(corner - Vector2(0.0, sy * k * 0.5), 0.003)))
	StationParts.swarm(self, "Ecken", corners, _mat["silk"])

func _build_console() -> void:
	var name_rect: Rect2 = _parts["name"]
	var z := _window(self, "Name", name_rect.position, name_rect.size)
	_name_label = _text(self, "NameText", "", name_rect.position, z, 0.6, LABEL)
	_name_label.set_meta(&"room", name_rect.size.x - 0.7)
	var counter: Rect2 = _parts["counter"]
	z = _window(self, "Zaehler", counter.position, counter.size)
	for i in LaborView.FIELDS:
		var field: Rect2 = _parts["field%d" % i]
		var material := StationParts.lit(FIELD_DIM)
		_field_mats.append(material)
		_field_states.append(LaborView.FIELD_OFF)
		_slab(self, "Runde%d" % i, field.position, field.size, z, z + 0.02, material)
	_text(self, "RundenDruck", "RUNDEN", counter.position + Vector2(-counter.size.x * 0.5 + 0.8, counter.size.y * 0.5 + 0.22),
		DECK + 0.004, 0.26, SILK)
	_text(self, "Druck", "LABOR", counter.position + Vector2(counter.size.x * 0.5 - 0.8, -counter.size.y * 0.5 - 0.35),
		DECK + 0.004, 0.36, SILK)
	_build_pad(_parts["pad"])
	_build_status(_parts["status"])
	_build_key(_parts["start"])

func _build_pad(rect: Rect2) -> void:
	var c := rect.position
	_slab(self, "WurfSockel", c, rect.size, DECK, DECK + 0.3, _mat["brass"])
	_slab(self, "WurfMulde", c, rect.size - Vector2(0.7, 0.7), DECK + 0.3, DECK + 0.32, _mat["glass"])
	_pad_ring = StationParts.lit(GREEN.darkened(0.45))
	_frame(self, "WurfRing", c, rect.size - Vector2(0.7, 0.7), 0.13, DECK + 0.325, 0.012, _pad_ring)
	_text(self, "WurfDruck", "WURF", c + Vector2(0.0, -rect.size.y * 0.5 - 0.35), DECK + 0.004, 0.3, SILK)

func _build_status(rect: Rect2) -> void:
	var c := rect.position
	_slab(self, "StatusChip", c, rect.size, DECK, DECK + 0.3, _mat["bright"])
	_slab(self, "StatusGlas", c, rect.size - Vector2(0.4, 0.4), DECK + 0.3, DECK + 0.32, _mat["glass"])
	_status_label = _text(self, "Status", "", c, DECK + 0.325, 0.66, VIOLET)
	_status_label.set_meta(&"room", rect.size.x - 0.7)

func _build_key(rect: Rect2) -> void:
	var c := rect.position
	_slab(self, "StartSockel", c, rect.size, DECK, DECK + 0.3, _mat["steel"])
	_key_cap = Node3D.new()
	_key_cap.name = "StartKappe"
	add_child(_key_cap)
	var cap := rect.size - Vector2(0.5, 0.5)
	_slab(_key_cap, "Kappe", c, cap, DECK + 0.3, DECK + 0.5, _mat["lacquer"])
	_key_rim_mat = StationParts.lit(FIELD_DIM)
	_frame(_key_cap, "KappenRahmen", c, cap, 0.06, DECK + 0.505, 0.01, _key_rim_mat)
	var top := DECK + 0.51
	_start_label = _text(_key_cap, "StartText", "START", c + Vector2(-1.3, 0.0), top, 0.62, LABEL)
	_start_label.set_meta(&"left", _v(c + Vector2(-1.3, 0.0), top))
	_start_label.set_meta(&"mid", _v(c, top))
	var price_at := c + Vector2(1.15, 0.0)
	_price_glass = _slab(_key_cap, "PreisGlas", price_at, Vector2(1.7, 0.95), top - 0.01, top + 0.01, _mat["glass"])
	_price_label = _text(_key_cap, "Preis", "", price_at, top + 0.012, 0.66, VIOLET)
	_price_label.set_meta(&"room", 1.55)
	_bolt = _bolt_mesh(_key_cap, "Blitz", c + Vector2(2.35, 0.0), top + 0.01, 0.95)

## Ein Blitz aus drei schrägen Stegen - das Zeichen der Energie.
func _bolt_mesh(host: Node3D, part: String, at: Vector2, y: float, size: float) -> MeshInstance3D:
	var pts := PackedVector2Array([Vector2(0.15, -0.5), Vector2(-0.25, 0.05), Vector2(0.0, 0.05),
		Vector2(-0.15, 0.5), Vector2(0.25, -0.05), Vector2(0.0, -0.05)])
	var verts := PackedVector3Array()
	for tri in [[0, 1, 5], [1, 2, 5], [5, 2, 4], [2, 3, 4]]:
		for k: int in tri:
			verts.append(Vector3(-pts[k].y * size, 0.0, pts[k].x * size))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var node := MeshInstance3D.new()
	node.name = part
	node.mesh = mesh
	node.position = _v(at, y)
	var material := StationParts.lit(VIOLET)
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	host.add_child(node)
	return node

# --- Bau: der ARBEITSBEREICH ------------------------------------------------------------

func _info() -> Dictionary:
	var info: Variant = _state.get("info", {})
	return info if info is Dictionary else {}

func _phase() -> String:
	return String(_state.get("phase", LaborView.PHASE_READY))

func _progress() -> float:
	return float(_state.get("progress", 0.0))

## Der Arbeitsbereich baut neu, sobald sich ändert, was er zeigt (Station, Phase, Fortschritt,
## Auskunft, überfahrene Seite) - sonst nie.
func _write_work() -> void:
	var key := "%s|%s|%.3f|%d|%s" % [station(), _phase(), _progress(), _hover_face, str(_info())]
	if key == _work_key and _work != null:
		return
	_work_key = key
	if _work != null:
		remove_child(_work)
		_work.queue_free()
	_work = Node3D.new()
	_work.name = "Arbeitsbereich"
	add_child(_work)
	match station():
		Labor.CHARM:
			_build_charm()
		Labor.MODUL:
			_build_modul()
		Labor.KARTEN:
			_build_karten()
		_:
			_build_seele()

func work_key() -> String:
	return _work_key

## Ein liegender Zylinder längs Bild-rechts.
func _tube(part: String, c: Vector2, y: float, radius: float, length: float, material: Material) -> MeshInstance3D:
	var node := StationParts.cyl(_work, part, radius, length, _v(c, y), material, 20)
	node.rotation.x = PI * 0.5
	return node

func _busy() -> bool:
	return _phase() != LaborView.PHASE_READY or int(_state.get("staged", 0)) > 0

# SEELEN-TRANSFER: zwei Wiegen, die Glasleitung mit sechs Kammern, je Wiege die Seele als Kachel.

func _build_seele() -> void:
	var info := _info()
	var source: Dictionary = info.get("source", {})
	var target: Dictionary = info.get("target", {})
	var running := _phase() == LaborView.PHASE_RUNNING
	var done := _phase() == LaborView.PHASE_DONE
	var tint: Color = source.get("color", SOUL)
	for i in 2:
		var c: Vector2 = SOUL_SEATS[i]
		var on := (not source.is_empty()) if i == 0 else done
		StationParts.cyl(_work, "Sockel%d" % i, 2.3, 0.16, _v(c, DECK + 0.08), _mat["brass"], 40)
		StationParts.cyl(_work, "Stufe%d" % i, 1.95, 0.12, _v(c, DECK + 0.22), _mat["bright"], 40)
		StationParts.cyl(_work, "Boden%d" % i, 1.7, 0.01, _v(c, DECK + 0.285), _glow(tint, 0.5 if on else 0.1), 40)
		StationParts.ring(_work, "Ring%d" % i, 1.36, 0.12, _v(c, DECK + 0.3), _glow(tint, 1.0 if on else 0.25))
		var claws: Array[Transform3D] = []
		for sx in [-1.0, 1.0]:
			for sy in [-1.0, 1.0]:
				claws.append(StationParts.cube(Vector3(0.26, 0.5, 0.26), _v(c + Vector2(sx, sy) * 1.3, DECK + 0.53)))
		StationParts.swarm(_work, "Klauen%d" % i, claws, _mat["steel"])
		_text(_work, "Wiege%d" % i, "QUELLE" if i == 0 else "ZIEL", c + Vector2(0.0, -2.85), DECK + 0.004, 0.42, SILK)
	# Die Glasleitung: je vergangener Runde eine Kammer.
	var y: float = SOUL_SEATS[0].y
	var x0: float = SOUL_SEATS[0].x + 2.45
	var x1: float = SOUL_SEATS[1].x - 2.45
	var zt := DECK + 0.85
	for x in [x0, x1]:
		_slab(_work, "Flansch", Vector2(x, y), Vector2(0.55, 1.6), DECK, DECK + 1.4, _mat["brass"])
	var glass := StandardMaterial3D.new()
	glass.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.albedo_color = TUBE_TINT
	_tube("Leitung", Vector2((x0 + x1) * 0.5, y), zt, 0.5, x1 - x0, glass)
	var seg := (x1 - x0 - 0.7) / 6.0
	var filled := 6 if done else (int(round(_progress() * 6.0)) if running else 0)
	var posts: Array[Transform3D] = []
	for i in 6:
		_tube("Kammer%d" % i, Vector2(x0 + 0.35 + (float(i) + 0.5) * seg, y), zt, 0.28, seg - 0.26,
			_glow(tint, 1.0 if i < filled else 0.14))
	for i in 7:
		_tube("Rippe%d" % i, Vector2(x0 + 0.35 + float(i) * seg, y), zt, 0.56, 0.12, _mat["brass"])
		posts.append(StationParts.cube(Vector3(1.0, 0.34, 0.2), _v(Vector2(x0 + 0.35 + float(i) * seg, y), DECK + 0.17)))
	StationParts.swarm(_work, "Stuetzen", posts, _mat["steel"])
	if running and filled > 0 and filled < 6:
		StationParts.cyl(_work, "Kopf", 0.34, 0.5, _v(Vector2(x0 + 0.35 + float(filled) * seg, y), zt), _glow(LABEL), 16)
	# Die Kacheln über den Wiegen und die Auskunft dazwischen.
	var ty := 2.95
	_soul_tile("KachelQuelle", Vector2(SOUL_SEATS[0].x, ty), source, false)
	_soul_tile("KachelZiel", Vector2(SOUL_SEATS[1].x, ty), source if done else target, not done and not target.is_empty()
		and not source.is_empty())
	var mid := Vector2(_parts["chamber"].position.x, ty + 0.1)
	var z := _window(_work, "Auskunft", mid, Vector2(8.6, 3.0))
	if source.is_empty():
		_text(_work, "Leer", "ZWEI WÜRFEL WÄHLEN", mid + Vector2(0.0, 0.45), z, 0.46, LABEL_DIM, 8.0)
		_text(_work, "Leer2", "QUELLE MIT SEELE, DANN DAS ZIEL", mid + Vector2(0.0, -0.4), z, 0.32, LABEL_DIM, 8.0)
		return
	_text(_work, "Name", String(source.get("name", "")).to_upper(), mid + Vector2(-1.6, 0.95), z, 0.58, tint, 4.6)
	_text(_work, "Rang", String(source.get("rarity", "")).to_upper(), mid + Vector2(2.7, 0.95), z, 0.36, LABEL, 2.6)
	_text(_work, "Wirkung", String(source.get("text", "")), mid + Vector2(0.0, 0.1), z, 0.34, LABEL, 8.0)
	var fate := "ZIEL WÄHLEN"
	var fate_color := LABEL_DIM
	if done:
		fate = "ZIEL TRÄGT %s" % String(source.get("name", "")).to_upper()
		fate_color = GREEN
	elif not target.is_empty():
		var lost := String(target.get("name", ""))
		fate = "ZIEL VERLIERT %s" % lost.to_upper() if lost != "" else "ZIEL IST NOCH OHNE SEELE"
		fate_color = RED if lost != "" else LABEL
	_text(_work, "Folge", fate, mid + Vector2(0.0, -0.8), z, 0.38, fate_color, 8.0)

## Eine ELEMENT-KACHEL: Kürzel groß, Ordnungszahl klein; struck streicht sie durch.
func _soul_tile(part: String, c: Vector2, soul: Dictionary, struck: bool) -> void:
	var z := _window(_work, part, c, Vector2(2.7, 2.7))
	var symbol := String(soul.get("symbol", ""))
	var tint: Color = RED if struck else soul.get("color", SOUL)
	if soul.is_empty() or symbol == "":
		_text(_work, part + "Kuerzel", "–" if not soul.is_empty() else "?", c, z, 1.0, LABEL_DIM)
		return
	_frame(_work, part + "Saum", c, Vector2(2.3, 2.3), 0.07, z + 0.004, 0.012, _glow(tint))
	_text(_work, part + "Kuerzel", symbol, c + Vector2(0.0, -0.12), z + 0.006, 1.1, tint, 2.0)
	_text(_work, part + "Ordnung", str(int(soul.get("number", 0))), c + Vector2(-0.68, 0.78), z + 0.006, 0.3, LABEL)
	if struck:
		var bar := StationParts.box(_work, part + "Strich", Vector3(0.12, 0.012, 2.7), _v(c, z + 0.02), _glow(RED))
		bar.rotation.y = deg_to_rad(45.0)

# CHARM-KOPIERER: zwei Laufwerke, dazwischen die Linse, unten der Fortschritt.

func _build_charm() -> void:
	var info := _info()
	var has := not info.is_empty()
	var running := _phase() == LaborView.PHASE_RUNNING
	var done := _phase() == LaborView.PHASE_DONE
	var job := running or done
	var tint: Color = info.get("color", BLUE)
	for i in 2:
		var c: Vector2 = DISK_SEATS[i]
		var yb := c.y + 3.3
		var on := job if i == 0 else running
		_slab(_work, "Bruecke%d" % i, Vector2(c.x, yb), Vector2(7.3, 2.6), DECK, DECK + 1.1, _mat["lacquer"])
		_slab(_work, "Platte%d" % i, Vector2(c.x, yb + 0.1), Vector2(6.6, 1.9), DECK + 1.1, DECK + 1.14, _mat["steel"])
		_slab(_work, "Lippe%d" % i, Vector2(c.x, yb - 1.32), Vector2(6.6, 0.05), DECK + 0.52, DECK + 0.58,
			_glow(tint, 1.0 if job else 0.2))
		_slab(_work, "Display%d" % i, Vector2(c.x - 0.75, yb + 0.1), Vector2(4.4, 1.0), DECK + 1.14, DECK + 1.16, _mat["glass"])
		_text(_work, "Titel%d" % i, "ORIGINAL" if i == 0 else "KOPIE", Vector2(c.x - 0.75, yb + 0.1), DECK + 1.165, 0.48,
			tint if job else LABEL_DIM)
		StationParts.cyl(_work, "Lampe%d" % i, 0.2, 0.02, _v(Vector2(c.x + 2.05, yb + 0.35), DECK + 1.15),
			_glow(GREEN, 1.0 if on else 0.16), 16)
		_slab(_work, "Auswurf%d" % i, Vector2(c.x + 2.6, yb - 0.3), Vector2(0.9, 0.42), DECK + 1.14, DECK + 1.22, _mat["bright"])
		_frame(_work, "Bett%d" % i, Vector2(c.x, c.y - 0.3), Vector2(6.9, 5.6), 0.15, DECK + 0.01, 0.02,
			_glow(tint, 0.5 if job else 0.15))
	if job:
		_build_copy_disk(DISK_SEATS[1], tint)
	# Die Linse projiziert, was kopiert wird.
	_slab(_work, "LinsenSockel", LENS, Vector2(2.7, 2.7), DECK, DECK + 0.5, _mat["lacquer"])
	_slab(_work, "LinsenPlatte", LENS, Vector2(2.2, 2.2), DECK + 0.5, DECK + 0.53, _mat["steel"])
	StationParts.ring(_work, "LinsenRing", 0.88, 0.3, _v(LENS, DECK + 0.55), _mat["bright"])
	StationParts.cyl(_work, "Linse", 0.72, 0.02, _v(LENS, DECK + 0.54), _glow(tint, 0.9 if job else 0.1), 32)
	if job:
		var cone := CylinderMesh.new()
		cone.bottom_radius = 0.68
		cone.top_radius = 1.2
		cone.height = 2.0
		cone.cap_top = false
		cone.cap_bottom = false
		var beam := MeshInstance3D.new()
		beam.name = "Kegel"
		beam.mesh = cone
		var veil := StandardMaterial3D.new()
		veil.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		veil.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		veil.cull_mode = BaseMaterial3D.CULL_DISABLED
		veil.albedo_color = Color(tint.r, tint.g, tint.b, 0.08)
		beam.material_override = veil
		beam.position = _v(LENS, DECK + 1.55)
		beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_work.add_child(beam)
		StationParts.box(_work, "Hologramm", Vector3.ONE * 0.8, _v(LENS, DECK + 2.2), _glow(tint)).rotation = \
			Vector3(0.6, 0.5, 0.3)
	var lines: Array[Transform3D] = []
	for d in [-0.25, 0.0, 0.25]:
		for side in [-1.0, 1.0]:
			lines.append(StationParts.cube(Vector3(0.09, 0.006, 0.9), _v(LENS + Vector2(side * 1.85, d), DECK + 0.006)))
	StationParts.swarm(_work, "Zuege", lines, _glow(tint, 1.0 if running else 0.2))
	_bar("Fortschritt", LENS + Vector2(0.0, -2.65), 3.1, _progress(), tint, 6)
	_text(_work, "FortschrittDruck", "KOPIE", LENS + Vector2(0.0, -3.4), DECK + 0.004, 0.26, SILK)
	# Der Name des Charms samt Seltenheit, darunter die Projektor-Lampe.
	var top := Vector2(LENS.x, 4.2)
	var z := _window(_work, "CharmName", top, Vector2(10.6, 1.1))
	if has:
		_text(_work, "CharmText", "> " + String(info.get("name", "")).to_upper(), top + Vector2(-1.6, 0.0), z, 0.5, tint, 6.4)
		_text(_work, "CharmRang", String(info.get("rarity", "")).to_upper(), top + Vector2(3.7, 0.0), z, 0.34, tint, 2.6)
	else:
		_text(_work, "CharmText", "CHARM WÄHLEN", top, z, 0.5, LABEL_DIM)
	var free := bool(info.get("projector_free", true))
	StationParts.cyl(_work, "FreiLampe", 0.3, 0.02, _v(Vector2(LENS.x, 2.75), DECK + 0.01), _glow(GREEN if free else AMBER), 20)
	_text(_work, "FreiDruck", "PROJEKTOR", Vector2(LENS.x, 2.05), DECK + 0.004, 0.27, SILK)
	_text(_work, "FreiDruck2", "FREI" if free else "FEHLT", Vector2(LENS.x, 1.6), DECK + 0.004, 0.27, SILK)

## Die Leerdiskette der Kopie: ihr Etikett füllt sich Zeile um Zeile.
func _build_copy_disk(c: Vector2, tint: Color) -> void:
	var size := Vector2(CharmDiskView.SIZE.z, CharmDiskView.SIZE.x)
	_slab(_work, "Leerdiskette", c, size, DECK + 0.02, DECK + 0.02 + CharmDiskView.SIZE.y, _mat["bright"])
	var top := DECK + 0.02 + CharmDiskView.SIZE.y
	_slab(_work, "LeerEtikett", c + Vector2(0.0, -1.0), Vector2(5.4, 4.1), top, top + 0.02, _mat["glass"])
	var n := int(round(_progress() * 6.0))
	var on: Array[Transform3D] = []
	var off: Array[Transform3D] = []
	for i in 6:
		var line := StationParts.cube(Vector3(0.3, 0.012, 4.6), _v(c + Vector2(0.0, 0.6 - float(i) * 0.62), top + 0.026))
		if i < n:
			on.append(line)
		else:
			off.append(line)
	if not on.is_empty():
		StationParts.swarm(_work, "LeerZeilen", on, _glow(tint))
	if not off.is_empty():
		StationParts.swarm(_work, "LeerRest", off, _glow(_dim(LABEL)))

## Ein Fortschritts-Balken aus n Segmenten in einem Fenster.
func _bar(part: String, c: Vector2, width: float, share: float, tint: Color, n: int) -> void:
	var z := _window(_work, part, c, Vector2(width, 0.8))
	var step := (width - 0.5) / float(n)
	var lit_n := int(round(share * float(n)))
	var on: Array[Transform3D] = []
	var off: Array[Transform3D] = []
	for i in n:
		var seg := StationParts.cube(Vector3(0.36, 0.012, step - 0.08),
			_v(c + Vector2((float(i) - float(n - 1) * 0.5) * step, 0.0), z + 0.004))
		if i < lit_n:
			on.append(seg)
		else:
			off.append(seg)
	if not on.is_empty():
		StationParts.swarm(_work, part + "An", on, _glow(tint))
	if not off.is_empty():
		StationParts.swarm(_work, part + "Aus", off, _glow(_dim(tint)))

# MODUL-KOPIERER: zwei Sockel auf einer Platine, darüber die Abtast-Brücke.

func _build_modul() -> void:
	var info := _info()
	var has := not info.is_empty()
	var running := _phase() == LaborView.PHASE_RUNNING
	var done := _phase() == LaborView.PHASE_DONE
	var job := running or done
	var tint: Color = info.get("color", AMBER)
	var mid := Vector2(_parts["chamber"].position.x, SOCKETS[0].y)
	var zb := DECK + 0.1
	_slab(_work, "Platine", mid, Vector2(17.6, 6.6), DECK, zb, _mat["pcb"])
	for i in 2:
		var c: Vector2 = SOCKETS[i]
		_frame(_work, "Druck%d" % i, c, Vector2(5.6, 4.6), 0.03, zb + 0.004, 0.006, _mat["silk"])
		_slab(_work, "Sockel%d" % i, c, Vector2(4.4, 3.6), zb, DECK + SOCKET_TOP, _mat["epoxy"])
		var pads: Array[Transform3D] = []
		var legs: Array[Transform3D] = []
		for side in [-1.0, 1.0]:
			for j in 8:
				pads.append(StationParts.cube(Vector3(0.3, 0.03, 0.26),
					_v(c + Vector2(-1.75 + float(j) * 0.5, side * 1.5), DECK + SOCKET_TOP + 0.01)))
				legs.append(StationParts.cube(Vector3(0.4, 0.1, 0.2),
					_v(c + Vector2(-1.75 + float(j) * 0.5, side * 1.95), zb + 0.05)))
		StationParts.swarm(_work, "Kontakte%d" % i, pads, _mat["brass"])
		StationParts.swarm(_work, "Beine%d" % i, legs, _mat["steel"])
		_slab(_work, "Hebel%d" % i, c + Vector2(2.45, 0.6), Vector2(0.16, 2.4), zb + 0.3, zb + 0.46, _mat["steel"])
		StationParts.cyl(_work, "Knauf%d" % i, 0.22, 0.3, _v(c + Vector2(2.45, 1.8), zb + 0.45), _mat["brass"], 16)
		_text(_work, "SockelDruck%d" % i, "ORIGINAL" if i == 0 else "KOPIE", c + Vector2(0.0, -2.6), zb + 0.004, 0.4, SILK)
	if job:
		_build_copy_module(SOCKETS[1], tint, info.get("rarity_color", BLUE))
	# Die Abtast-Brücke fährt auf zwei Schienen vom Original zur Kopie.
	var rails: Array[Transform3D] = []
	var stops: Array[Transform3D] = []
	for side in [-1.0, 1.0]:
		rails.append(StationParts.cube(Vector3(0.3, 0.3, 16.6), _v(mid + Vector2(0.0, side * 2.9), zb + 0.15)))
		for e in [-1.0, 1.0]:
			stops.append(StationParts.cube(Vector3(0.5, 0.5, 0.3), _v(mid + Vector2(e * 8.4, side * 2.9), zb + 0.25)))
	StationParts.swarm(_work, "Schienen", rails, _mat["steel"])
	StationParts.swarm(_work, "Anschlaege", stops, _mat["brass"])
	var bx: float = SOCKETS[0].x - 3.0
	if job:
		bx = lerpf(SOCKETS[0].x, SOCKETS[1].x, _progress())
	var hz := zb + 2.0
	var feet: Array[Transform3D] = []
	for side in [-1.0, 1.0]:
		feet.append(StationParts.cube(Vector3(0.4, 1.7, 0.6), _v(Vector2(bx, mid.y + side * 2.9), zb + 1.15)))
	StationParts.swarm(_work, "BrueckenFuesse", feet, _mat["lacquer"])
	_slab(_work, "Bruecke", Vector2(bx, mid.y), Vector2(0.7, 6.2), hz - 0.12, hz + 0.12, _mat["dark"])
	var lit_n := 6 if done else (int(round(_progress() * 6.0)) if running else 0)
	var on: Array[Transform3D] = []
	var off: Array[Transform3D] = []
	for i in 6:
		var lamp := StationParts.cube(Vector3(0.5, 0.02, 0.4), _v(Vector2(bx, mid.y + 2.0 - float(i) * 0.8), hz + 0.13))
		if i < lit_n:
			on.append(lamp)
		else:
			off.append(lamp)
	if not on.is_empty():
		StationParts.swarm(_work, "BrueckenLampen", on, _glow(AMBER))
	if not off.is_empty():
		StationParts.swarm(_work, "BrueckenLampenAus", off, _glow(_dim(AMBER)))
	_slab(_work, "Tastkopf", Vector2(bx, mid.y), Vector2(0.5, 2.2), hz - 0.3, hz - 0.12, _mat["steel"])
	if running:
		_slab(_work, "Tastlicht", Vector2(bx, mid.y), Vector2(0.12, 4.6), zb + 0.01, zb + 0.03, _glow(AMBER))
	var band: Array[Transform3D] = []
	for k in 7:
		band.append(StationParts.cube(Vector3(0.14, 0.03, SOCKETS[1].x - SOCKETS[0].x - 4.8),
			_v(mid + Vector2(0.0, -0.9 + float(k) * 0.3), zb + 0.02)))
	StationParts.swarm(_work, "Flachband", band, _glow(AMBER if running else _dim(AMBER)))
	# Anzeige: Name, Seltenheit, Herkunft und wohin die Kopie geht.
	var left := Vector2(mid.x - 5.0, 3.95)
	var z := _window(_work, "ModulName", left, Vector2(7.0, 1.3))
	if has:
		_text(_work, "ModulText", String(info.get("name", "")).to_upper(), left + Vector2(-1.3, 0.0), z, 0.5, tint, 4.0)
		_text(_work, "ModulRang", String(info.get("rarity", "")).to_upper(), left + Vector2(2.1, 0.0), z, 0.32,
			info.get("rarity_color", BLUE), 2.4)
	else:
		_text(_work, "ModulText", "MODUL WÄHLEN", left, z, 0.5, LABEL_DIM)
	var right := Vector2(mid.x + 4.4, 3.95)
	z = _window(_work, "Herkunft", right, Vector2(9.6, 1.3))
	_text(_work, "HerkunftText", String(info.get("origin", "")).to_upper(), right, z, 0.42, LABEL, 9.0)
	_text(_work, "EinbauDruck", "KOPIE GEHT IN DEN EINBAU", right + Vector2(0.0, -1.0), DECK + 0.004, 0.3, SILK)

## Der Rohblock der Kopie: Lichtstrich zuerst, die Röhre ab der Hälfte, die Seltenheit am Ende.
func _build_copy_module(c: Vector2, tint: Color, rarity: Color) -> void:
	var y0 := DECK + SOCKET_TOP
	var block := ComboPartBody.BLOCK
	_slab(_work, "RohBlock", c, Vector2(block, 1.68), y0, y0 + 1.32, StationParts.steel(Color(0.16, 0.17, 0.2), 0.3, 0.0))
	_slab(_work, "RohBein", c + Vector2(block * 0.5 + 0.22, 0.0), Vector2(0.45, 0.34), y0, y0 + 0.6, _mat["steel"])
	var share := maxf(_progress(), 0.04)
	_slab(_work, "RohStrich", c + Vector2(-0.8 + 0.8 * share, -0.72), Vector2(1.6 * share, 0.1), y0 + 1.32, y0 + 1.34, _glow(tint))
	if _progress() >= 0.5:
		StationParts.cyl(_work, "RohGluehen", 0.3, 0.3, _v(c + Vector2(-0.25, 0.0), y0 + 1.47),
			_glow(tint, 1.0 if _progress() >= 1.0 else 0.4), 16)
	if _progress() >= 1.0:
		_slab(_work, "RohSeltenheit", c + Vector2(0.7, 0.5), Vector2(0.22, 0.22), y0 + 1.32, y0 + 1.34, _glow(rarity))

# KARTEN-PRESSE: das Schlitz-Magazin, der Preßkanal, die Ausgabe als Ergebnis, die Seiten-Auskunft.

func _build_karten() -> void:
	var info := _info()
	var running := _phase() == LaborView.PHASE_RUNNING
	var done := _phase() == LaborView.PHASE_DONE
	var sorts: Array = info.get("sorts", [])
	var left := cards_left()
	var zs := DECK + SLOT_TOP
	var rack := Vector2(SLOT_X, SLOT_Y + SLOT_PITCH * 2.5 + 0.2)
	_slab(_work, "Magazin", rack, Vector2(7.2, 6.4), DECK, zs, _mat["dark"])
	_clip_lamps.clear()
	_clip_tints.clear()
	var posts: Array[Transform3D] = []
	var jaw_top := zs + CARD_PROUD + 0.08
	for i in 6:
		var y := SLOT_Y + float(i) * SLOT_PITCH
		var held := i < left
		var tint: Color = sorts[i] if i < sorts.size() else LABEL
		var lit := tint if held else _dim(tint)
		_slab(_work, "Schlitz%d" % i, Vector2(SLOT_X, y), Vector2(5.5, 0.22), zs, zs + 0.012, _mat["glass"])
		_slab(_work, "SchlitzLicht%d" % i, Vector2(SLOT_X, y - 0.2), Vector2(5.5, 0.05), zs, zs + 0.014, _glow(lit))
		# Je Kartenende ein Pfosten, oben die KLEMMBACKE: sie greift über die Kartenkante.
		var jaws: Array[Transform3D] = []
		for side in [-1.0, 1.0]:
			var post_z: float = SLOT_X + side * (JAW_Z + 0.12)
			posts.append(StationParts.cube(Vector3(0.42, jaw_top - 0.3 - zs, 0.3), _v(Vector2(post_z, y),
				(zs + jaw_top - 0.3) * 0.5)))
			var reach := 0.24 + JAW_GRIP
			jaws.append(StationParts.cube(Vector3(0.46, 0.4, reach), _v(Vector2(SLOT_X + side * (JAW_Z + 0.24 - reach * 0.5), y),
				jaw_top - 0.2)))
		var lamp := _glow(lit)
		StationParts.swarm(_work, "Klemmbacken%d" % i, jaws, lamp)
		_clip_lamps.append(lamp)
		_clip_tints.append(lit)
		_text(_work, "Nummer%d" % i, str(i + 1), Vector2(SLOT_X - 3.75, y), DECK + 0.004, 0.3, SILK)
	StationParts.swarm(_work, "Riegel", posts, _mat["bright"])
	_write_clip_lamps()
	var count_at := Vector2(SLOT_X + 6.3, -4.05)
	var z := _window(_work, "Zahl", count_at, Vector2(2.4, 0.8))
	_text(_work, "ZahlText", "%d/%d" % [int(info.get("count", 0)), Labor.MAX_CARDS], count_at, z, 0.44, VIOLET)
	_text(_work, "ZahlDruck", "KARTEN", count_at + Vector2(0.0, 0.75), DECK + 0.004, 0.3, SILK)
	# Der Preßkanal vom Magazin zur Ausgabe.
	var x0 := SLOT_X + 3.6
	var x1 := OUTPUT.x - OUTPUT_PLATE.x * 0.5
	var duct := Vector2((x0 + x1) * 0.5, OUTPUT.y)
	_slab(_work, "Kanal", duct, Vector2(x1 - x0, 1.5), DECK, DECK + 0.3, _mat["bright"])
	var beams: Array[Transform3D] = []
	for d in [-0.4, 0.0, 0.4]:
		beams.append(StationParts.cube(Vector3(0.12, 0.02, x1 - x0 - 0.3), _v(duct + Vector2(0.0, d), DECK + 0.305)))
	StationParts.swarm(_work, "KanalLicht", beams, _glow(STEEL_BLUE if running else _dim(STEEL_BLUE)))
	# Die Ausgabe zeigt die kommende Karte als Würfelnetz: im Lauf gedimmt, fertig hell.
	_slab(_work, "Ausgabe", OUTPUT, OUTPUT_PLATE, DECK, DECK + 0.2, _mat["steel"])
	_slab(_work, "AusgabeBoden", OUTPUT, OUTPUT_FLOOR, DECK + 0.2, DECK + 0.21, _mat["glass"])
	var net: Array = info.get("net", [])
	_frame(_work, "AusgabeSaum", OUTPUT, OUTPUT_FLOOR + Vector2(0.1, 0.1), 0.07, DECK + 0.212, 0.012,
		_glow(STEEL_BLUE, 1.0 if done else (0.5 if not net.is_empty() else 0.2)))
	if not net.is_empty():
		var top := DECK + 0.22
		var cell := net_cell()
		var quad := MeshInstance3D.new()
		quad.name = "Ergebnisnetz"
		var mesh := QuadMesh.new()
		mesh.orientation = PlaneMesh.FACE_Y
		var span := DieNetView.net_size(cell)
		mesh.size = span
		quad.mesh = mesh
		quad.position = _v(OUTPUT, top)
		# Bild-rechts ist lokal +Z, Bild-unten -X: so liest die Backung aufrecht.
		quad.rotation.y = -PI * 0.5
		quad.material_override = _net_material(net, 1.0 if done else 0.55)
		_work.add_child(quad)
		if _hover_face >= 0:
			_frame(_work, "Zelle%d" % _hover_face, _net_cell_center(_hover_face), Vector2.ONE * (cell + 0.12), 0.08,
				top + 0.004, 0.012, _glow(GOLD_LIT))
	_text(_work, "AusgabeDruck", "AUSGABE", OUTPUT + Vector2(0.0, OUTPUT_PLATE.y * 0.5 + 0.25), DECK + 0.004, 0.3, SILK)
	_build_face_info(net, info)

## Das Netz in der Zeichnung jedes Würfelnetzes (PressNetView.stamp_net), einmal je Inhalt gebacken.
func _net_material(net: Array, energy: float) -> StandardMaterial3D:
	var key := str(net)
	if _net_oven == null or key != _net_key:
		if _net_oven != null:
			_net_oven.queue_free()
		_net_key = key
		var drawing := PressNetView.stamp_net(net, NET_PX, PackDrawerView.BLANK_TINT)
		_net_oven = SubViewport.new()
		_net_oven.name = "NetzOfen"
		_net_oven.size = Vector2i(drawing.size.ceil())
		_net_oven.transparent_bg = true
		_net_oven.use_hdr_2d = false
		_net_oven.disable_3d = true
		_net_oven.render_target_update_mode = SubViewport.UPDATE_ONCE
		_net_oven.add_child(drawing)
		add_child(_net_oven)
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_texture = _net_oven.get_texture()
	material.albedo_color = Color(energy, energy, energy)
	return material

func net_texture_key() -> String:
	return _net_key

## Die SEITEN-AUSKUNFT: was die überfahrene Seite der Ergebnis-Karte trägt.
func _build_face_info(net: Array, info: Dictionary) -> void:
	var z := _window(_work, "Info", INFO, INFO_SIZE)
	var w := INFO_SIZE.x - 0.6
	var x0 := -INFO_SIZE.x * 0.5 + 0.4
	_text(_work, "InfoDruck", "SEITEN-AUSKUNFT", INFO + Vector2(x0 + 1.3, INFO_SIZE.y * 0.5 + 0.22), DECK + 0.004, 0.24, SILK)
	if net.is_empty():
		_text(_work, "InfoLeer", "2 BIS 6 KARTEN EINLEGEN", INFO + Vector2(0.0, 0.3), z, 0.4, LABEL_DIM, w)
		_text(_work, "InfoLeer2", "SIE WERDEN ZU EINER GEPRESST", INFO + Vector2(0.0, -0.5), z, 0.3, LABEL_DIM, w)
		return
	var faces: Array = info.get("faces", [])
	if _hover_face < 0 or _hover_face >= faces.size():
		_text(_work, "InfoKopf", "%d KARTEN WERDEN EINE" % int(info.get("count", 0)), INFO + Vector2(0.0, 0.5), z, 0.42,
			STEEL_BLUE, w)
		_text(_work, "InfoHinweis", "ZEIGER ÜBER EINE SEITE DER AUSGABE", INFO + Vector2(0.0, -0.4), z, 0.28, LABEL_DIM, w)
		return
	var face: Dictionary = faces[_hover_face]
	_text(_work, "InfoSeite", "SEITE %d" % (_hover_face + 1), INFO + Vector2(x0 + 1.0, 1.1), z, 0.46, GOLD_LIT)
	_slab(_work, "InfoLinie", INFO + Vector2(0.0, 0.62), Vector2(w, 0.04), z, z + 0.006, _glow(_dim(LABEL)))
	var rows: Array = face.get("rows", [])
	if rows.is_empty():
		_text(_work, "InfoLeereSeite", "DIESE SEITE BLEIBT LEER", INFO + Vector2(0.0, -0.4), z, 0.32, LABEL_DIM, w)
	for k in mini(rows.size(), 3):
		var row: Dictionary = rows[k]
		var ry := 0.1 - float(k) * 0.66
		var tint: Color = row.get("color", LABEL)
		_slab(_work, "InfoMarke%d" % k, INFO + Vector2(x0, ry), Vector2(0.14, 0.5), z, z + 0.008, _glow(tint))
		_text(_work, "InfoZahl%d" % k, String(row.get("value", "")), INFO + Vector2(x0 + 1.4, ry), z, 0.38, tint, 2.0)
		_text(_work, "InfoWort%d" % k, String(row.get("word", "")).to_upper(), INFO + Vector2(1.2, ry), z, 0.32, LABEL, 4.0)
