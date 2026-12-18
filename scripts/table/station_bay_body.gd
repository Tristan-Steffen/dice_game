class_name StationBayBody
extends Node3D
## Die BUCHT der Station als Körper: ein Lackrahmen wie die Theke, darin ein ROLLGITTER (die
## Sprache der Rolltore des Ladens, ShopPlaceBody) und dahinter der EINSATZ der stehenden
## Station - Schild, Einlage-Schlitze, Schirm, Taste, Lampe, Ausgabe. ZU trägt das Gitter das
## Schild „MÜNZE EINWERFEN“ samt Münzzahl; nach dem Einwurf hebt es sich über drei Wahl-Platten.
## Ein WECHSEL fährt das Gitter zu, tauscht darunter und fährt wieder auf.
## Steht im Ursprung, alle Teile in Welt (x = Bild-oben, z = Bild-rechts, y = Höhe).

const STATE_CLOSED := "zu"
const STATE_OPEN := "offen"
const STATE_CHANGE := "wechsel"

const SHUT_TIME := 0.42
const HOLD_TIME := 0.14
const FLOOR_H := 0.03
const FRAME_H := 0.42
const BOX_DEPTH := 0.5
const BOX_H := 0.5
## Das Gitter läuft über allem, was im Einsatz steht.
const GRILLE_Y := 0.34
const SLAT_PITCH := 0.32
const SLAT_THICK := 0.045
const ROD_PITCH := 0.42
const ROD_W := 0.05
## Höhe der Einsatz-Teile.
const PLATE_H := 0.06
const SLOT_H := 0.05
const SCREEN_H := 0.05
const KEY_H := 0.16
## Auf dieser Höhe liegt ein Riegel im Schlitz.
const SLOT_TOP := FLOOR_H + SLOT_H
const DARK := Color(0.012, 0.012, 0.018)
const SCREEN := Color(0.03, 0.035, 0.07)
const BED := Color(0.02, 0.024, 0.034)
const GOLD := Color("#ffc94d")
const LAMP_OK := Color("#5dff9a")
const PALE := Color("#c9d2ec")
const MUTED := Color("#8a90a8")

var _to_world: Callable
var _bay := Rect2()          # Welt (x = Welt-X, y = Welt-Z)
var _built_key := ""
var _insert: Node3D
var _slats: MultiMeshInstance3D
var _rods: MultiMeshInstance3D
var _sign: Node3D
var _shut := 1.0
var _shut_target := 1.0
var _tween: Tween
var _target_id := ""
var _shown_id := ""
var _target_parts: Dictionary = {}
var _state: Dictionary = {}
var _detail_key := ""
var _changing := false
var _run := 1.0
var _top_x := 0.0
var _slot_rects: Array[Rect2] = []
var _output := Rect2()
var _slot_rims: Array[MultiMeshInstance3D] = []
var _key_cap: MeshInstance3D
var _lamp: MeshInstance3D
var _screen_label: Label3D

## bay_px: die Bucht in Display-Pixeln; to_world(px) -> Weltpunkt auf dem Tisch. Nur ein neuer
## Grundriß baut (true); der Einsatz bleibt, was er war.
func setup(bay_px: Rect2, to_world: Callable) -> bool:
	_to_world = to_world
	var key := var_to_str(bay_px)
	if key == _built_key or bay_px.size.x <= 0.0:
		return false
	_built_key = key
	for child in get_children():
		child.free()
	_insert = null
	_bay = _world_rect(bay_px)
	var lacquer := DrumView.lacquer()
	var steel := StationParts.steel()
	var c := _bay.get_center()
	StationParts.box(self, "Boden", Vector3(_bay.size.x, FLOOR_H, _bay.size.y), Vector3(c.x, FLOOR_H * 0.5, c.y),
		StationParts.lit(DARK))
	var band := 0.22
	StationParts.swarm(self, "Rahmen", StationParts.frame_boxes(c, _bay.size + Vector2.ONE * band * 2.0, _bay.size,
		FRAME_H * 0.5, FRAME_H), lacquer)
	StationParts.swarm(self, "Fase", StationParts.frame_boxes(c, _bay.size + Vector2.ONE * 0.06, _bay.size,
		FRAME_H + 0.005, 0.012), steel)
	StationParts.swarm(self, "Messing", StationParts.frame_boxes(c, _bay.size + Vector2.ONE * (band * 2.0 + 0.02),
		_bay.size + Vector2.ONE * (band * 2.0 - 0.04), FRAME_H + 0.006, 0.014), StationParts.steel(GOLD * 0.75, 0.25, 0.1))
	# Der Gitterkasten hinten (Bild-oben), daraus rollt das Gitter nach vorn.
	_top_x = _bay.end.x - BOX_DEPTH
	StationParts.box(self, "Gitterkasten", Vector3(BOX_DEPTH, BOX_H, _bay.size.y), Vector3(_bay.end.x - BOX_DEPTH * 0.5,
		BOX_H * 0.5, c.y), lacquer)
	StationParts.box(self, "Kastenkante", Vector3(0.04, 0.04, _bay.size.y - 0.1), Vector3(_top_x, BOX_H - 0.02, c.y),
		StationParts.steel(GOLD * 0.75, 0.25, 0.1))
	_run = _top_x - _bay.position.x
	var slat_count := int(ceil(_run / SLAT_PITCH)) + 1
	_slats = StationParts.swarm(self, "Gitter", _hidden(slat_count), StationParts.steel(Color(0.5, 0.52, 0.58), 0.6))
	var rod_count := int(floor(_bay.size.y / ROD_PITCH))
	_rods = StationParts.swarm(self, "Gitterstaebe", _hidden(rod_count), StationParts.steel(Color(0.38, 0.4, 0.46), 0.5))
	_build_sign(c)
	_shown_id = ""
	_swap_now()
	_apply_shut(_shut)
	return true

func built() -> bool:
	return _built_key != ""

func _world_rect(rect: Rect2) -> Rect2:
	var a: Vector3 = _to_world.call(rect.position)
	var b: Vector3 = _to_world.call(rect.end)
	var lo := Vector2(minf(a.x, b.x), minf(a.z, b.z))
	var hi := Vector2(maxf(a.x, b.x), maxf(a.z, b.z))
	return Rect2(lo, hi - lo)

static func _hidden(count: int) -> Array[Transform3D]:
	var out: Array[Transform3D] = []
	for i in count:
		out.append(Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO))
	return out

func _build_sign(c: Vector2) -> void:
	_sign = Node3D.new()
	_sign.name = "Schild"
	add_child(_sign)
	var w := minf(_bay.size.y * 0.86, 9.0)
	var h := minf(_bay.size.x * 0.3, 2.0)
	var y := GRILLE_Y + SLAT_THICK
	StationParts.box(_sign, "Platte", Vector3(h, 0.05, w), Vector3(c.x, y + 0.025, c.y), StationParts.lit(DARK))
	StationParts.swarm(_sign, "Rand", StationParts.frame_boxes(c, Vector2(h, w), Vector2(h, w) - Vector2.ONE * 0.1,
		y + 0.05, 0.03), StationParts.lit(GOLD * 0.9))
	var label := StationParts.label(_sign, "Text", StationView.CLOSED_TEXT, Vector3(c.x + h * 0.16, y + 0.07, c.y),
		h * 0.36, GOLD * 1.1)
	label.set_meta("size", label.pixel_size)
	label.set_meta("room", w * 0.85)
	_fit(label, w * 0.85)
	var coins := StationParts.label(_sign, "Muenzen", StationView.NO_COIN_TEXT, Vector3(c.x - h * 0.26, y + 0.07, c.y),
		h * 0.3, PALE)
	coins.set_meta("size", coins.pixel_size)
	coins.set_meta("room", w * 0.85)
	_fit(coins, w * 0.85)

## Eine Zeile schrumpft, bis sie in room (Welt) paßt.
static func _fit(label: Label3D, room: float) -> void:
	var wide := label.font.get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, label.font_size).x \
		* label.pixel_size
	if wide > room and room > 0.0:
		label.pixel_size *= room / wide

# --- Der EINE Schreiber -------------------------------------------------------------------

## state: StationView.body_state() samt "parts" (StationView.layout in Display-px). Endzustand
## zuerst: das Ziel steht sofort; wechselt die Station, fährt das Gitter zu, tauscht, fährt auf.
func seat(state: Dictionary, hard := false) -> void:
	if not built():
		return
	var id := String(state.get("station", ""))
	var parts: Dictionary = state.get("parts", {})
	_state = state
	_write_sign()
	if id != _target_id:
		_target_id = id
		_target_parts = parts
		if hard or not is_inside_tree():
			settle_hard()
		else:
			_run_change()
		return
	if parts != _target_parts:
		_target_parts = parts
		if not _changing:
			_swap_now()  # nur der Grundriß des Einsatzes, kein Wechsel
	if hard and _changing:
		settle_hard()
	if not _changing:
		_write_details()

## Schild und Münzzeile; die Zeile leuchtet, solange ein Klick eine Münze einwirft. „KEIN ZIEL“ steht blaß.
func _write_sign() -> void:
	var label := _sign.get_node_or_null("Muenzen") as Label3D if _sign != null else null
	if label == null:
		return
	var text := String(_state.get("coins", ""))
	if label.text != text:
		label.text = text
		label.pixel_size = float(label.get_meta("size", label.pixel_size))
		_fit(label, float(label.get_meta("room", 1.0)))
	label.modulate = CasinoStyle.GOLD if bool(_state.get("coin_ready", false)) else MUTED
	var head := _sign.get_node_or_null("Text") as Label3D
	var word := String(_state.get("sign", StationView.CLOSED_TEXT))
	if head != null and head.text != word:
		head.text = word
		head.pixel_size = float(head.get_meta("size", head.pixel_size))
		_fit(head, float(head.get_meta("room", 1.0)))
		head.modulate = PALE * 0.8 if word == StationView.NO_TARGET_TEXT else GOLD * 1.1

## Wo die Münze einfällt (Welt): die Mitte des Schilds.
func coin_slot_world() -> Vector3:
	var c := _bay.get_center()
	return Vector3(c.x, GRILLE_Y + SLAT_THICK + 0.1, c.y)

## Der WECHSEL: Gitter zu, darunter der neue Einsatz, dann auf (ohne Station bleibt es zu).
func _run_change() -> void:
	_kill()
	_changing = true
	_shut_target = 1.0 if _target_id == "" else 0.0
	_tween = create_tween()
	if _shut < 1.0:
		_tween.tween_method(_apply_shut, _shut, 1.0, SHUT_TIME * (1.0 - _shut)) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_tween.tween_callback(_swap_now)
	if _target_id != "":
		_tween.tween_interval(HOLD_TIME)
		_tween.tween_method(_apply_shut, 1.0, 0.0, SHUT_TIME).set_trans(Tween.TRANS_SINE) \
			.set_ease(Tween.EASE_IN_OUT)
	_tween.tween_callback(func() -> void: _changing = false)

## Der EINE harte Weg: der Einsatz der Ziel-Station steht, das Gitter dort, wo es hingehört.
func settle_hard() -> void:
	_kill()
	_changing = false
	if built():
		_swap_now()
	_shut_target = 1.0 if _target_id == "" else 0.0
	_apply_shut(_shut_target)

func _kill() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = null

func changing() -> bool:
	return _changing

## ZU, OFFEN oder WECHSEL.
func bay_state() -> String:
	if _changing:
		return STATE_CHANGE
	return STATE_CLOSED if _target_id == "" else STATE_OPEN

func shown_station() -> String:
	return _shown_id

func target_station() -> String:
	return _target_id

# --- Der EINSATZ -------------------------------------------------------------------------

func _swap_now() -> void:
	if _insert != null:
		_insert.free()
	_insert = null
	_slot_rects.clear()
	_slot_rims.clear()
	_output = Rect2()
	_key_cap = null
	_lamp = null
	_screen_label = null
	_detail_key = ""
	_shown_id = _target_id
	if _sign != null:
		_sign.visible = _target_id == ""
	if _target_id == "" or _target_parts.is_empty():
		return
	_insert = Node3D.new()
	_insert.name = "Einsatz"
	add_child(_insert)
	if _target_id == StationView.OFFER_ID:
		_build_offers()
		return
	var view: Dictionary = _state.get("view", Station.view(_target_id))
	var tint: Color = view.get("tint", Color.WHITE)
	var steel := StationParts.steel()
	var plate := _world_rect(_target_parts.get("plate", Rect2()))
	StationParts.box(_insert, "Namensschild", Vector3(plate.size.x, PLATE_H, plate.size.y),
		Vector3(plate.get_center().x, FLOOR_H + PLATE_H * 0.5, plate.get_center().y), StationParts.lit(DARK))
	StationParts.swarm(_insert, "Schildrand", StationParts.frame_boxes(plate.get_center(), plate.size,
		plate.size - Vector2.ONE * 0.06, FLOOR_H + PLATE_H, 0.015), StationParts.lit(tint * 0.9))
	var name_label := StationParts.label(_insert, "Name", String(view.get("name", "")).to_upper(),
		Vector3(plate.get_center().x, FLOOR_H + PLATE_H + 0.01, plate.get_center().y), plate.size.x * 0.62, tint * 1.1)
	_fit(name_label, plate.size.y * 0.9)
	# Die Lichtkante unten über die ganze Bucht, in der Farbe der Station.
	var inner := _world_rect(_target_parts.get("inner", Rect2()))
	StationParts.box(_insert, "Lichtkante", Vector3(0.05, 0.03, inner.size.y),
		Vector3(_bay.position.x + 0.1, FLOOR_H + 0.015, inner.get_center().y), StationParts.lit(tint * 0.95))
	for px: Rect2 in _target_parts.get("slots", []):
		var r := _world_rect(px)
		_slot_rects.append(r)
		_slot_rims.append(_build_bed(_insert, "Schlitz%d" % (_slot_rects.size() - 1), r, steel, tint))
	_output = _world_rect(_target_parts.get("output", Rect2()))
	if _output.size.x > 0.0:
		_build_bed(_insert, "Ausgabe", _output, steel, tint * 0.4)
	var screen := _world_rect(_target_parts.get("screen", Rect2()))
	StationParts.box(_insert, "Schirm", Vector3(screen.size.x, SCREEN_H, screen.size.y),
		Vector3(screen.get_center().x, FLOOR_H + SCREEN_H * 0.5, screen.get_center().y), StationParts.lit(SCREEN))
	StationParts.swarm(_insert, "Schirmrand", StationParts.frame_boxes(screen.get_center(), screen.size,
		screen.size - Vector2.ONE * 0.08, FLOOR_H + SCREEN_H, 0.02), StationParts.lit(Color(0.35, 0.38, 0.6) * 0.7))
	_screen_label = StationParts.label(_insert, "Schirmtext", "", Vector3(screen.get_center().x,
		FLOOR_H + SCREEN_H + 0.01, screen.get_center().y), 0.42, PALE)
	_screen_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_screen_label.width = (screen.size.y - 0.6) / _screen_label.pixel_size
	var key := _world_rect(_target_parts.get("key", Rect2()))
	StationParts.box(_insert, "Tastensockel", Vector3(key.size.x, 0.04, key.size.y),
		Vector3(key.get_center().x, FLOOR_H + 0.02, key.get_center().y), steel)
	_key_cap = StationParts.box(_insert, "Taste", Vector3(key.size.x - 0.16, KEY_H, key.size.y - 0.16),
		Vector3(key.get_center().x, FLOOR_H + 0.04 + KEY_H * 0.5, key.get_center().y), StationParts.lit(DARK))
	var key_label := StationParts.label(_insert, "Tastenwort", String(view.get("key", "")),
		Vector3(key.get_center().x + key.size.x * 0.17, FLOOR_H + 0.05 + KEY_H, key.get_center().y),
		minf(key.size.x * 0.42, 0.95), tint * 1.05)
	_fit(key_label, key.size.y * 0.85)
	var price := String(_state.get("price", ""))
	var cost_label := StationParts.label(_insert, "Preis", price,
		Vector3(key.get_center().x - key.size.x * 0.25, FLOOR_H + 0.05 + KEY_H, key.get_center().y),
		minf(key.size.x * 0.32, 0.62), _cost_tint(price))
	cost_label.set_meta("room", key.size.y * 0.85)
	cost_label.set_meta("size", cost_label.pixel_size)
	_fit(cost_label, key.size.y * 0.85)
	var lamp := _world_rect(_target_parts.get("lamp", Rect2()))
	var lamp_r := minf(lamp.size.x * 0.32, 0.22)
	_lamp = StationParts.cyl(_insert, "Lampe", lamp_r, 0.05, Vector3(lamp.get_center().x, FLOOR_H + 0.025,
		lamp.position.y + lamp_r * 1.6), StationParts.lit(LAMP_OK))
	_add_lamp_text(lamp, lamp_r)
	_write_details()

## Die WAHL nach dem Einwurf: drei Platten, je Name und Zeile in der Farbe ihrer Station.
func _build_offers() -> void:
	var offers: Array = _state.get("offers", [])
	for k in offers.size():
		var offer: Dictionary = offers[k]
		var r := _world_rect(offer.get("rect", Rect2()))
		if r.size.x <= 0.0:
			continue
		var tint: Color = offer.get("tint", Color.WHITE)
		var c := r.get_center()
		StationParts.box(_insert, "Wahl%d" % k, Vector3(r.size.x, PLATE_H, r.size.y),
			Vector3(c.x, FLOOR_H + PLATE_H * 0.5, c.y), StationParts.lit(DARK))
		StationParts.swarm(_insert, "Wahlrand%d" % k, StationParts.frame_boxes(c, r.size, r.size - Vector2.ONE * 0.1,
			FLOOR_H + PLATE_H, 0.02), StationParts.lit(tint * 0.9))
		# Name und EINE Zeile, beide so groß, wie die Platte erlaubt (lesbar an der Werkstatt-Kamera).
		var title := StationParts.label(_insert, "Wahlname%d" % k, String(offer.get("name", "")).to_upper(),
			Vector3(c.x + r.size.x * 0.2, FLOOR_H + PLATE_H + 0.01, c.y), r.size.x * 0.34, tint * 1.1)
		_fit(title, r.size.y * 0.9)
		var line := StationParts.label(_insert, "Wahltext%d" % k, String(offer.get("text", "")),
			Vector3(c.x - r.size.x * 0.2, FLOOR_H + PLATE_H + 0.01, c.y), r.size.x * 0.26, PALE)
		_fit(line, r.size.y * 0.9)

## Die Namen der ausgelegten Wahl (für Proben und Tests).
func offer_names() -> Array[String]:
	var out: Array[String] = []
	if _insert == null:
		return out
	for child in _insert.get_children():
		if child is Label3D and String(child.name).begins_with("Wahlname"):
			out.append((child as Label3D).text)
	return out

## Der Preis auf der Taste (für Proben und Tests).
func price_text() -> String:
	var label := _insert.get_node_or_null("Preis") as Label3D if _insert != null else null
	return label.text if label != null else ""

## Geld grün, Energie violett, frei blaß.
static func _cost_tint(text: String) -> Color:
	if text.contains("Energie"):
		return CasinoStyle.ENERGY
	return CasinoStyle.MONEY if text.contains("$") else PALE

func _add_lamp_text(lamp: Rect2, lamp_r: float) -> void:
	var label := StationParts.label(_insert, "Lampentext", "", Vector3(lamp.get_center().x, FLOOR_H + 0.01,
		lamp.position.y + lamp_r * 3.4), lamp.size.x * 0.62, PALE, HORIZONTAL_ALIGNMENT_LEFT)
	label.name = "Lampentext"
	label.text = StationView.READY_TEXT
	_fit(label, lamp.size.y - lamp_r * 3.6)

## Ein Bett für einen quer liegenden Riegel: dunkler Grund, Stahlrand, Lichtfuge (gemeldet).
func _build_bed(host: Node3D, part: String, r: Rect2, steel: Material, tint: Color) -> MultiMeshInstance3D:
	var node := Node3D.new()
	node.name = part
	host.add_child(node)
	StationParts.box(node, "Grund", Vector3(r.size.x, SLOT_H, r.size.y), Vector3(r.get_center().x, FLOOR_H + SLOT_H * 0.5,
		r.get_center().y), StationParts.lit(BED))
	StationParts.swarm(node, "Rand", StationParts.frame_boxes(r.get_center(), r.size, r.size - Vector2.ONE * 0.1,
		SLOT_TOP + 0.02, 0.04), steel)
	return StationParts.swarm(node, "Fuge", StationParts.frame_boxes(r.get_center(), r.size - Vector2.ONE * 0.1,
		r.size - Vector2.ONE * 0.16, SLOT_TOP + 0.004, 0.008), StationParts.lit(Color(tint * 0.45, 1.0)))

## Was sich je Zustand ändert: Ziel-Schlitz, Taste, Lampe, Schirm. Nur der Wechsel schreibt.
func _write_details() -> void:
	if _insert == null:
		return
	var view: Dictionary = _state.get("view", {})
	var tint: Color = view.get("tint", Color.WHITE)
	var key := var_to_str([_state.get("armed", -1), _state.get("slots", []), _state.get("key_lit", false),
		_state.get("lamp", true), _state.get("screen", ""), _state.get("hover", ""), _state.get("items", []),
		_state.get("price", "")])
	if key == _detail_key:
		return
	_detail_key = key
	var armed := int(_state.get("armed", -1))
	var hover := String(_state.get("hover", ""))
	for k in _slot_rims.size():
		var color := tint * 0.45
		if k == armed:
			color = tint * 1.35
		elif hover == "slot%d" % k:
			color = tint * 0.9
		_slot_rims[k].material_override = StationParts.lit(Color(color, 1.0))
	if _key_cap != null:
		var lit := bool(_state.get("key_lit", false))
		_key_cap.material_override = StationParts.lit(Color(tint * (0.35 if lit else 0.12), 1.0))
	var on := bool(_state.get("lamp", true))
	if _lamp != null:
		_lamp.material_override = StationParts.lit(LAMP_OK if on else Color(0.07, 0.07, 0.09))
	var lamp_label := _insert.get_node_or_null("Lampentext") as Label3D
	if lamp_label != null:
		lamp_label.text = StationView.READY_TEXT
		lamp_label.modulate = PALE if on else MUTED
	var price_label := _insert.get_node_or_null("Preis") as Label3D
	var price := String(_state.get("price", ""))
	if price_label != null and price_label.text != price:
		price_label.text = price
		price_label.modulate = _cost_tint(price)
		price_label.pixel_size = float(price_label.get_meta("size", price_label.pixel_size))
		_fit(price_label, float(price_label.get_meta("room", 1.0)))
	var items: Array = _state.get("items", [])
	if _screen_label != null:
		_screen_label.text = "" if not items.is_empty() else String(_state.get("screen", ""))
	_write_screen(items)

## Der Inhalt des Schirms: je gemeldetem Eintrag (StationView.screen_items) Feld, Rand und Text.
func _write_screen(items: Array) -> void:
	var old := _insert.get_node_or_null("Schirminhalt")
	if old != null:
		old.free()
	if items.is_empty():
		return
	var host := Node3D.new()
	host.name = "Schirminhalt"
	_insert.add_child(host)
	var top := FLOOR_H + SCREEN_H
	for i in items.size():
		var item: Dictionary = items[i]
		var r := _world_rect(item["rect"])
		var fill: Color = item.get("fill", Color(0, 0, 0, 0))
		if fill.a > 0.0:
			StationParts.box(host, "Feld%d" % i, Vector3(r.size.x, 0.012, r.size.y),
				Vector3(r.get_center().x, top + 0.006, r.get_center().y), StationParts.lit(fill))
		var rim: Color = item.get("rim", Color(0, 0, 0, 0))
		if rim.a > 0.0:
			var edge := minf(r.size.x, r.size.y) * 0.06
			StationParts.swarm(host, "Rand%d" % i, StationParts.frame_boxes(r.get_center(), r.size,
				r.size - Vector2.ONE * edge * 2.0, top + 0.014, 0.008), StationParts.lit(rim))
		var text := String(item.get("text", ""))
		if text == "":
			continue
		var line := String(item.get("kind", "")) == "line"
		var rect_px: Rect2 = item["rect"]
		var em := float(item.get("em", 0.0)) * r.size.x / maxf(rect_px.size.y, 0.001)
		if em <= 0.0:
			em = r.size.x * 0.4
		var label := StationParts.label(host, "Text%d" % i, text, Vector3(r.get_center().x, top + 0.02,
			r.get_center().y), em, item.get("color", PALE), HORIZONTAL_ALIGNMENT_CENTER)
		if line:
			# Umbrochen über die Breite der Zeile; den Grad hat das Fenster gerechnet.
			label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			label.width = r.size.y / label.pixel_size
			label.position.z = r.position.y
		else:
			_fit(label, r.size.y * 0.92)

## Die Texte des Schirms (für Proben und Tests).
func screen_texts() -> Array[String]:
	var out: Array[String] = []
	var host := _insert.get_node_or_null("Schirminhalt") if _insert != null else null
	if host == null:
		return out
	for child in host.get_children():
		if child is Label3D:
			out.append((child as Label3D).text)
	return out

# --- Das ROLLGITTER ------------------------------------------------------------------------

## 0 = offen, 1 = zu.
func shut() -> float:
	return _shut

func shut_target() -> float:
	return _shut_target

func _apply_shut(s: float) -> void:
	_shut = clampf(s, 0.0, 1.0)
	if _slats == null:
		return
	var lead := _shut * _run
	var multi := _slats.multimesh
	for i in multi.instance_count:
		var u := lead - SLAT_PITCH * (float(i) + 0.5)
		if u < 0.0:
			multi.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO))
		else:
			multi.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(SLAT_THICK * 1.6, SLAT_THICK,
				_bay.size.y - 0.06)), Vector3(_top_x - u, GRILLE_Y, _bay.get_center().y)))
	var rods := _rods.multimesh
	for i in rods.instance_count:
		var z := _bay.position.y + ROD_PITCH * (float(i) + 0.5) + (_bay.size.y - ROD_PITCH * float(rods.instance_count)) * 0.5
		if lead <= 0.001:
			rods.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO))
		else:
			rods.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(lead, SLAT_THICK * 0.8, ROD_W)),
				Vector3(_top_x - lead * 0.5, GRILLE_Y - SLAT_THICK * 0.5, z)))
	if _sign != null:
		_sign.visible = _shown_id == "" and _shut > 0.98

## Querstäbe über der Bucht (kopflos liest die MultiMesh nichts zurück).
func slats_shown() -> int:
	if _slats == null:
		return 0
	var n := 0
	for i in _slats.multimesh.instance_count:
		if _shut * _run - SLAT_PITCH * (float(i) + 0.5) >= 0.0:
			n += 1
	return n

# --- Lagen für die Riegel ------------------------------------------------------------------

func slot_count() -> int:
	return _slot_rects.size()

## Ein Riegel liegt quer in Schlitz k (freies Ende Bild-rechts); Identität = kein Schlitz.
func slot_pose(k: int) -> Transform3D:
	if k < 0 or k >= _slot_rects.size():
		return Transform3D()
	var c := _slot_rects[k].get_center()
	var b := StampStick.basis_across()
	return Transform3D(b, Vector3(c.x, SLOT_TOP, c.y - StampStick.LENGTH * 0.5))

## Die Ausgabe (dort fährt ein Ergebnis heraus).
func output_pose() -> Transform3D:
	var c := _output.get_center()
	return Transform3D(StampStick.basis_across(), Vector3(c.x, SLOT_TOP, c.y - StampStick.LENGTH * 0.5))

## Die Welt-Bucht (x = Welt-X, y = Welt-Z).
func bay_world() -> Rect2:
	return _bay

func sign_shown() -> bool:
	return _sign != null and _sign.visible

func sign_text() -> String:
	var label := _sign.get_node_or_null("Text") as Label3D if _sign != null else null
	return label.text if label != null else ""
