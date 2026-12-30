class_name PackChoiceView
extends Control
## Die Seite ÖFFNUNG im HUB: Kopf, drei hohe Karten, darunter die Tasten, unten die Auskunft.
## Gebucht ist schon (GameRun.pending_pack_choices); das Fenster sammelt nur die Wahl und MELDET
## die Betten der Riegel, die Körper stellt scene_root. Eine Option zeigt sich erst mit reveal().

signal confirmed(indices: Array)
signal reshuffle_requested
## Eine Option wurde gewählt oder abgewählt (scene_root spielt den Ton).
signal pick_toggled(index: int, picked: bool)

## Die Seite im Hub mißt in u = Breite / PAGE_UNIT_DIV (wie der Hub selbst).
const PAGE_UNIT_DIV := 100.0
const FRAME_UNITS := 1.2
const HEAD_UNITS := 5.0
## Anteil des Kopfs für Paket und Seltenheit, der Rest nennt die Wahl.
const NAME_SHARE := 0.73
const GAP_UNITS := 1.2
const KEYS_UNITS := 8.0
const INFO_UNITS := 17.0
## Breiten der Tasten: das Nehmen ist die größte, das Auslassen die kleinste.
const SKIP_SHARE := 0.2
const RESHUFFLE_SHARE := 0.35
## Eine Karte von oben: Band der Seltenheit, BILD (Form im Raster GRID × GRID Würfelkanten oder das
## Feld der Essenz), BETT des quer liegenden Riegels, Name, Wirkung, Fußzeilen (u).
const GRID := 4
const PAD_UNITS := 1.0
const BAND_UNITS := 4.4
const NAME_UNITS := 5.0
const TEXT_UNITS := 13.0
const FOOT_UNITS := 7.0
const NAME_FONT := 3.3
const TEXT_FONT := 3.0
const FOOT_FONT := 2.2
const BAND_FONT := 2.0
const MIN_FONT := 1.6
## Das Bild wächst in freie Breite und Höhe, höchstens so weit; der Riegel behält sein Maß.
const PRINT_GROW_MAX := 1.3
const PRINT_GROW_STEP := 0.02
const BAY_GROUND := Color(0.03, 0.035, 0.05, 0.96)
const BAY_RIM_IDLE := Color(0.3, 0.34, 0.44)
const PLATE_GROUND := Color(0.02, 0.024, 0.034, 0.95)
## Nach der Wahl treten die anderen zurück, bleiben aber lesbar und wählbar.
const REST_DIM := 0.62
## Das Aufdecken: Blitz in der Farbe der Seltenheit, und so lange hält die beste Option den Atem an.
const FLASH_TIME := 0.55
const REVEAL_HOLD := 0.55
const TRACE_COUNT := 9
## Kein Hover auf einer Netz-Zelle.
const NO_FACE := -99
## Das Auskunft-Display trägt einen eigenen dunklen Grund (Text braucht Ruhe).
const DISPLAY_GROUND := Color(0.018, 0.022, 0.03)
const SEAT_GROUND := Color(0.008, 0.009, 0.012)
const EDGE_PICKED := Color(1.0, 0.82, 0.16)
const BACKDROP := preload("res://assets/shaders/opening_backdrop.gdshader")
const TILE := preload("res://assets/shaders/essence_tile.gdshader")

## Taste 0 nimmt, 1 mischt neu, 2 läßt das Paket aus.
const KEY_ACCENTS: Array[Color] = [CasinoStyle.GOLD, CasinoStyle.ENERGY, Color(0.55, 0.58, 0.68)]
const KEY_FONTS: Array[float] = [3.0, 2.2, 2.0]

const MODE_NONE := ""
const MODE_CARDS := "cards"

const BAY_PARTS: Array[String] = ["bay", "band", "grid", "bed", "name", "text", "foot"]

var choice: PackChoice = null
## Der Fußabdruck einer liegenden Karte in Display-Pixeln.
var item_px := Vector2(60, 60)
var reshuffle_cost := -1
var energy := 0

var _selected: Array[int] = []
var _slots: Array[Button] = []
var _keys: Array[Button] = []
var _counted := false
var _hovered := -1
var _hover_face := NO_FACE
var _hover_key := -1
var _layout := {}
## Je Option der Knoten mit ihren Schriften (unsichtbar bis reveal).
var _cards: Array[Control] = []
var _revealed: Array[bool] = []
var _flash: Array[float] = []
## Die Option, die gleich aufgedeckt wird (-1 = keine), und ihr Puls 0..1.
var _tense := -1
var _tense_glow := 0.0
var _tense_tween: Tween
## NICHTS NEHMEN fragt einmal nach.
var _skip_armed := false
var _info_host: Control
var _info_key := ""
var _info_shown: Control
var _plates := {}
## Was die Optionen für den Lauf bedeuten (PackFit): je Option eine Zeile, eine für alle.
var fit_notes: Array[String] = []
var stock_note := ""
## Je Sorte die Zahl der Stempel im Lager (scene_root meldet sie).
var magazin_counts: Array = []:
	set(value):
		if value == magazin_counts:
			return
		magazin_counts = value.duplicate()
		_refresh_info()

func _init() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = false

func relayout() -> void:
	_layout = {}
	if mode() != MODE_NONE:
		_build()

func _unit() -> float:
	return maxf(size.x / PAGE_UNIT_DIV, 1.0)

## Was die Auslage gerade zeigt.
func mode() -> String:
	if choice == null:
		return MODE_NONE
	return MODE_CARDS

func _count() -> int:
	return choice.option_count() if choice != null else 0

# --- Die KARTEN (rein, prüfbar) -------------------------------------------------------

## Die Karten in area: das Bild nie kleiner als GRID × cell, das Bett nie kleiner als bed; was fehlt,
## geben Text und Ränder her. Rückgabe: cell, fits und je Karte bays/bands/grids/beds/names/texts/foots.
static func tray_layout(area: Rect2, count: int, cell: float, u: float, bed := Vector2.ZERO) -> Dictionary:
	var grow := PRINT_GROW_MAX
	while grow > 1.0:
		var big := _tray_layout(area, count, cell * grow, u, bed)
		if bool(big["fits"]) and bool(big["roomy"]):
			return big
		grow -= PRINT_GROW_STEP
	return _tray_layout(area, count, cell, u, bed)

static func _tray_layout(area: Rect2, count: int, cell: float, u: float, bed: Vector2) -> Dictionary:
	var out := {"cell": cell, "pad": 0.0, "bays": [], "bands": [], "grids": [], "beds": [], "names": [],
		"texts": [], "foots": [], "fits": false, "roomy": false}
	if count <= 0 or area.size.x <= 0.0 or area.size.y <= 0.0 or cell < 0.0:
		return out
	var side := cell * float(GRID)
	var inner := maxf(side, bed.x)
	var free := area.size.x - inner * float(count)
	var pad := clampf(free / float(3 * count), 0.0, u * PAD_UNITS)
	var bay_w := inner + pad * 2.0
	var air := maxf((area.size.x - bay_w * float(count)) / float(maxi(count - 1, 1)), 0.0)
	# Freie Breite gehört den Karten, bis auf eine Fuge.
	if count > 1 and air > u * GAP_UNITS:
		bay_w = (area.size.x - u * GAP_UNITS * float(count - 1)) / float(count)
		air = u * GAP_UNITS
	var firm := u * (BAND_UNITS + NAME_UNITS + FOOT_UNITS) + side + bed.y + pad * 5.0
	var text_h := clampf(area.size.y - firm, 0.0, u * TEXT_UNITS)
	var bay_h := minf(firm + text_h, area.size.y)
	var top := area.position.y + (area.size.y - bay_h) * 0.5
	out["pad"] = pad
	out["roomy"] = free >= u * (PAD_UNITS * 2.0 * float(count) + GAP_UNITS * float(count - 1))
	out["fits"] = free >= 0.0 and area.size.y - firm >= u * TEXT_UNITS * 0.7
	for i in count:
		var bay := Rect2(area.position.x + float(i) * (bay_w + air), top, bay_w, bay_h)
		var mid := bay.get_center().x
		var y := top + u * BAND_UNITS
		(out["bays"] as Array).append(bay)
		(out["bands"] as Array).append(Rect2(bay.position, Vector2(bay_w, u * BAND_UNITS)))
		var grid := Rect2(mid - side * 0.5, y + pad, side, side)
		(out["grids"] as Array).append(grid)
		var bed_rect := Rect2(Vector2(mid - bed.x * 0.5, grid.end.y + pad), bed)
		(out["beds"] as Array).append(bed_rect)
		var wide := bay_w - pad * 2.0
		y = bed_rect.end.y + pad
		(out["names"] as Array).append(Rect2(bay.position.x + pad, y, wide, u * NAME_UNITS))
		y += u * NAME_UNITS
		(out["texts"] as Array).append(Rect2(bay.position.x + pad, y, wide, text_h))
		(out["foots"] as Array).append(Rect2(bay.position.x + pad, y + text_h + pad, wide, u * FOOT_UNITS))
	return out

## Wann welche Option erscheint (s ab dem Aufgehen): die Seltenheiten steigen, und ragt die beste
## heraus, hält sie vorher REVEAL_HOLD inne. Index-treu.
static func reveal_plan(rarities: Array, stagger: float) -> Array[float]:
	var order := range(rarities.size())
	order.sort_custom(func(a: int, b: int) -> bool:
		return a < b if rarities[a] == rarities[b] else rarities[a] < rarities[b])
	var out: Array[float] = []
	out.resize(rarities.size())
	for k in order.size():
		out[order[k]] = stagger * float(k)
	var best: int = order.back() if not order.is_empty() else -1
	if order.size() > 1 and rarities[best] > rarities[order[-2]]:
		out[best] += REVEAL_HOLD
	return out

## Das Bett des quer liegenden Riegels in Display-px, gemessen an der Würfelkante cell.
static func bed_px(cell: float) -> Vector2:
	var size := StampStick.bed_size(true)
	var scale := cell / StampStick.board_cell()
	return Vector2(size.y, size.x) * scale

## Die Zellen, die ein Stempel mittig im Raster belegt.
static func centered_cells(offs: Array[Vector2i], n_cols: int, n_rows: int) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	if offs.is_empty():
		return out
	var lo := offs[0]
	var hi := offs[0]
	for d in offs:
		lo = Vector2i(mini(lo.x, d.x), mini(lo.y, d.y))
		hi = Vector2i(maxi(hi.x, d.x), maxi(hi.y, d.y))
	var span := hi - lo + Vector2i.ONE
	if span.x > n_cols or span.y > n_rows:
		return out
	var start := Vector2i((n_cols - span.x) / 2, (n_rows - span.y) / 2)
	for d in offs:
		out.append(start + d - lo)
	return out

# --- Die TEILE (Fenster-Pixel) --------------------------------------------------------

## Die Felder der Seite von oben: Kopf, Karten, Tasten, Auskunft.
func _frame_rects() -> Dictionary:
	var u := _unit()
	var f := u * FRAME_UNITS
	var g := u * GAP_UNITS
	var wide := maxf(size.x - f * 2.0, u)
	var head := Rect2(f, f, wide, u * HEAD_UNITS)
	var info_h := minf(u * INFO_UNITS, size.y * 0.3)
	var info := Rect2(f, size.y - f - info_h, wide, info_h)
	var keys_y := info.position.y - g - u * KEYS_UNITS
	var room := wide - g * 2.0
	var skip := Rect2(f, keys_y, room * SKIP_SHARE, u * KEYS_UNITS)
	var mix := Rect2(skip.end.x + g, keys_y, room * RESHUFFLE_SHARE, u * KEYS_UNITS)
	var top := head.end.y + g
	return {"frame": Rect2(Vector2.ZERO, size), "head": head,
		"plate_name": Rect2(head.position, Vector2(wide * NAME_SHARE, head.size.y)),
		"plate_count": Rect2(head.position + Vector2(wide * NAME_SHARE, 0.0), Vector2(wide * (1.0 - NAME_SHARE), head.size.y)),
		"info": info, "key2": skip, "key1": mix,
		"key0": Rect2(mix.end.x + g, keys_y, f + wide - mix.end.x - g, u * KEYS_UNITS),
		"area": Rect2(f, top, wide, maxf(keys_y - g - top, u))}

func _bays() -> Dictionary:
	return tray_layout(_frame_rects()["area"], _count(), item_px.x, _unit(), bed_px(item_px.x))

## Die Namen aller Teile.
func part_names() -> Array[String]:
	var out: Array[String] = ["frame", "head", "plate_name", "plate_count", "info", "key0", "key1", "key2"]
	for i in _count():
		for prefix: String in BAY_PARTS:
			out.append("%s%d" % [prefix, i])
	return out

## Ein Teil in Fenster-Pixeln (Rect2() = gibt es nicht).
func part_rect(part: String) -> Rect2:
	var frame := _frame_rects()
	if frame.has(part) and part != "area":
		return frame[part]
	for prefix: String in BAY_PARTS:
		if part.begins_with(prefix) and part.substr(prefix.length()).is_valid_int():
			var i := int(part.substr(prefix.length()))
			var list: Array = _layout_bays().get(prefix + "s", [])
			return list[i] if i >= 0 and i < list.size() else Rect2()
	return Rect2()

func _layout_bays() -> Dictionary:
	if _layout.is_empty():
		_layout = _bays()
	return _layout

func bay_rect(index: int) -> Rect2:
	return part_rect("bay%d" % index)

## Das Raster einer Option (Fenster-Pixel) - dort liegt ihr Stempel.
func grid_rect(index: int) -> Rect2:
	return part_rect("grid%d" % index)

func slot_rect(index: int, _count_unused := 0) -> Rect2:
	return grid_rect(index)

## Das Bett einer Option (Fenster-Pixel) - dort liegt ihr Riegel.
func bed_rect(index: int) -> Rect2:
	return part_rect("bed%d" % index)

## Die Betten in Display-Pixeln.
func bed_rects_px() -> Array[Rect2]:
	var out: Array[Rect2] = []
	for i in _count():
		var rect := bed_rect(i)
		out.append(Rect2(global_position + rect.position, rect.size))
	return out

## Passen alle Raster in voller Würfelkante auf die Seite?
func bays_fit() -> bool:
	return bool(_layout_bays().get("fits", false))

## Die Zellen der Karten-Option im Raster (Drehung 0, mittig; leer = keine Karte).
func option_cells(index: int) -> Array[Vector2i]:
	if choice == null or index < 0 or index >= choice.option_count():
		return [] as Array[Vector2i]
	var option: Variant = choice.options[index]
	if not (option is Pack):
		return [] as Array[Vector2i]
	return centered_cells(StampStick.cells_of(option as Pack), GRID, GRID)

## Stufe der Karten-Option (1 ohne Material-Stempel).
func option_level(index: int) -> int:
	if choice == null or index < 0 or index >= choice.option_count() or not (choice.options[index] is Pack):
		return 1
	return StampStick.level_of(choice.options[index] as Pack)

## Das Material einer Option ("" = kein Material-Stempel).
func option_material(index: int) -> String:
	return PackFit.material_of(option_pack(index))

func option_pack(index: int) -> Pack:
	if choice == null or index < 0 or index >= choice.option_count():
		return null
	return choice.options[index] as Pack

## Essenz-Auslage: das Feld der Essenz statt des Drucks.
func labeled() -> bool:
	return choice != null and choice.is_souls()

# --- Was auf einer Karte steht --------------------------------------------------------

static func title_of(pack: Pack) -> String:
	if pack == null:
		return ""
	var material := DieMaterial.by_id(PackFit.material_of(pack))
	if material != null:
		return "%s · Stufe %s" % [material.display_name, "I".repeat(StampStick.level_of(pack))]
	if pack.essence_id == "" and _plain_number(pack):
		return pack.stamp.shape_name()
	return pack.display_name

## Ein Zahlen-Stempel: seine Form ist sein Name.
static func _plain_number(pack: Pack) -> bool:
	return pack.stamp != null and pack.stamp.size() > 0 and pack.stamp.uniform() \
		and pack.fixed_engraving == null and not pack.is_operator() \
		and StampNet.kind_of(pack.stamp.cell_at(0)) == StampNet.KIND_VALUE

## Die Wirkung in einem Satz.
static func effect_of(pack: Pack) -> String:
	if pack == null:
		return ""
	if pack.essence_id != "":
		var key := ItemPath.essence(pack.essence_id)
		if PathText.paths.has(key):
			return ItemPath.text(key, ItemPath.step_in(PathText.paths, key))
		var short := Essence.by_id(pack.essence_id).short
		return short.left(1).to_upper() + short.substr(1)
	var material := DieMaterial.by_id(PackFit.material_of(pack))
	if material != null:
		return material.short_for(StampStick.level_of(pack))
	if _plain_number(pack):
		return pack.stamp.value_word() + (" je Zelle" if pack.stamp.size() > 1 else "")
	if pack.is_catalyst():
		return Pack.catalyst_effect(pack.catalyst_id)
	if pack.fixed_engraving != null:
		return pack.fixed_engraving.description
	return pack.description

## Die Fußzeile einer Stempel-Karte: Form und Zellen ("" bei Essenzen und Katalysatoren).
static func shape_line(pack: Pack) -> String:
	if pack == null or pack.stamp == null or pack.stamp.size() == 0:
		return ""
	var count := pack.stamp.size()
	var cells := "%d %s" % [count, "Zelle" if count == 1 else "Zellen"]
	return cells if _plain_number(pack) else "%s · %s" % [pack.stamp.shape_name(), cells]

func foot_text(index: int) -> String:
	var lines: Array[String] = []
	for line: String in [shape_line(option_pack(index)), fit_notes[index] if index < fit_notes.size() else ""]:
		if line != "":
			lines.append(line)
	return "\n".join(lines)

## Spalten und Reihen der Buchten: alle in EINER Reihe.
func bay_grid() -> Vector2i:
	return Vector2i(maxi(_count(), 1), 1)

## Alle Teile in Display-Pixeln - die Bauregel der Betten.
func parts_px() -> Dictionary:
	var out := {}
	for part in part_names():
		var rect := part_rect(part)
		if rect.size.x > 0.0:
			out[part] = Rect2(global_position + rect.position, rect.size)
	out["mode"] = mode()
	out["grid_cells"] = GRID
	return out

func page_rect_px() -> Rect2:
	return Rect2(global_position, size)

## Was die Auslage in Display-Pixeln bedient: die ganze Seite.
func hit_rects_px() -> Array[Rect2]:
	return [page_rect_px()] as Array[Rect2]

## Hat der Zeiger (Display-Pixel) die Auslage unter sich?
func has_pixel(pixel: Vector2) -> bool:
	for rect in hit_rects_px():
		if rect.has_point(pixel):
			return true
	return false

## Die Fläche der Buchten (Fenster-Pixel).
func lineup_area() -> Rect2:
	return _frame_rects()["area"]

## Wo die Hülle eines Karten-Pakets aufgeht: über der Mitte der Buchten.
func hull_seat_px() -> Vector2:
	return global_position + lineup_area().get_center()

## Die MITTEN der Raster in Display-Pixeln.
func slot_centers() -> Array[Vector2]:
	var out: Array[Vector2] = []
	for i in _count():
		out.append(global_position + grid_rect(i).get_center())
	return out

# --- Öffnen und Schließen ---------------------------------------------------------

## Baut die Auslage für ein Paket. counted = alles liegt schon offen und es ist Wahl.
func open(open_choice: PackChoice, footprint: Vector2, cost: int, have_energy: int,
		counted := false) -> void:
	choice = open_choice
	item_px = footprint
	reshuffle_cost = cost
	energy = have_energy
	_selected.clear()
	_counted = counted
	_skip_armed = false
	_calm()
	_revealed.clear()
	_flash.clear()
	for i in _count():
		_revealed.append(counted)
		_flash.append(0.0)
	_build()
	visible = true

func close() -> void:
	choice = null
	_counted = false
	_selected.clear()
	_calm()
	_build()

# --- Das AUFDECKEN --------------------------------------------------------------------

func is_revealed(index: int) -> bool:
	return index >= 0 and index < _revealed.size() and _revealed[index]

## Deckt eine Option auf (idempotent): der Zustand steht sofort, der Blitz läuft nach.
func reveal(index: int) -> void:
	if choice == null or index < 0 or index >= _revealed.size() or _revealed[index]:
		return
	_revealed[index] = true
	if index == _tense:
		_calm()
	if index < _cards.size():
		_cards[index].visible = true
	queue_redraw()
	if not is_inside_tree():
		return
	var of := choice
	var glow := create_tween()
	glow.tween_method(func(v: float) -> void:
		if choice == of and index < _flash.size():
			_flash[index] = v
			queue_redraw(), 1.0, 0.0, FLASH_TIME * (1.0 + 0.35 * option_rarity(index))) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

## Die verdeckte Karte pulsiert, bis reveal() sie aufdeckt.
func suspense(index: int, time: float) -> void:
	if is_revealed(index) or not is_inside_tree():
		return
	_calm()
	_tense = index
	_tense_tween = create_tween()
	_tense_tween.tween_method(func(v: float) -> void:
		_tense_glow = v * (0.75 + 0.25 * sin(v * 28.0))
		queue_redraw(), 0.0, 1.0, maxf(time, 0.01))

func _calm() -> void:
	if _tense_tween != null and _tense_tween.is_valid():
		_tense_tween.kill()
	_tense = -1
	_tense_glow = 0.0

func option_rarity(index: int) -> int:
	var pack := option_pack(index)
	return pack.rarity if pack != null else Pack.RARITY_COMMON

func rarities() -> Array:
	return range(_count()).map(option_rarity)

func hovered_index() -> int:
	return _hovered

func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_layout = {}
		if mode() != MODE_NONE:
			_build()

## Der Schirm: Leiterbahnen im Grund, Kopf, Karten, Auskunft.
func _draw() -> void:
	if mode() == MODE_NONE:
		return
	var u := _unit()
	var frame := _frame_rects()
	_draw_traces(frame["area"], u)
	draw_style_box(_box(PLATE_GROUND, Color(Pack.rarity_color(choice.rarity), 0.55), u * 0.15, u * 0.6), frame["head"])
	draw_style_box(_box(DISPLAY_GROUND, BAY_RIM_IDLE, u * 0.18, u * 0.6), frame["info"])
	for i in _count():
		_draw_card(i, u)

## Feine Bahnen in der Farbe des Pakets, vom Rand her unter die Karten.
func _draw_traces(area: Rect2, u: float) -> void:
	var ink := Color(pack_tint(), 0.2)
	var mid := size.x * 0.5
	for k in TRACE_COUNT:
		var x := size.x * (float(k) + 0.5) / float(TRACE_COUNT)
		var jog := (x - mid) * 0.12
		var points := PackedVector2Array([Vector2(x + jog, area.position.y - u * 0.6),
			Vector2(x + jog, area.position.y + u * (1.0 + float(k % 3))),
			Vector2(x, area.position.y + u * (1.0 + float(k % 3)) + absf(jog)),
			Vector2(x, area.end.y - u * (1.0 + float((k + 1) % 3)) - absf(jog)),
			Vector2(x - jog, area.end.y - u * (1.0 + float((k + 1) % 3))), Vector2(x - jog, area.end.y + u * 0.6)])
		draw_polyline(points, ink, maxf(1.0, u * 0.16))
		for at: Vector2 in [points[0], points[5]]:
			draw_circle(at, u * 0.32, ink)

func _draw_card(i: int, u: float) -> void:
	var state := bay_state(i)
	var bay := bay_rect(i)
	var band := part_rect("band%d" % i)
	if not is_revealed(i):
		# Verdeckt spricht nur das Paket; die Spannung heizt den Saum an.
		var heat := _tense_glow if i == _tense else 0.0
		var cover := pack_tint().lerp(Color.WHITE, heat * 0.5)
		_draw_halo(bay, cover, heat, u)
		draw_style_box(_box(BAY_GROUND.lerp(cover, heat * 0.12), Color(cover, 0.35 + 0.65 * heat),
			u * (0.18 + 0.2 * heat), u * 0.9), bay)
		return
	var rarity := Pack.rarity_color(option_rarity(i))
	var lit := {"picked": 1.0, "hover": 1.0, "idle": 0.62, "rest": 0.4}[state] as float
	var rim := EDGE_PICKED if state == "picked" else Color(rarity, lit)
	if state == "picked":
		_draw_halo(bay, EDGE_PICKED, 0.55, u)
	_draw_halo(bay, rarity, _flash[i], u)
	var ground := BAY_GROUND
	if state == "picked":
		ground = BAY_GROUND.lerp(Color(EDGE_PICKED, 0.96), 0.1)
	elif state == "hover":
		ground = BAY_GROUND.lerp(Color(rarity, 0.96), 0.08)
	draw_style_box(_box(ground.lerp(Color(rarity, 0.96), _flash[i] * 0.45), rim,
		u * (0.5 if state == "picked" else (0.35 if state == "hover" else 0.22)), u * 0.9), bay)
	var strip := _box(Color(rarity.darkened(0.25), 0.55 * lit), Color.TRANSPARENT, 0.0, 0.0)
	strip.set_border_width_all(0)
	strip.corner_radius_top_left = int(u * 0.7)
	strip.corner_radius_top_right = int(u * 0.7)
	draw_style_box(strip, band.grow_individual(-u * 0.5, -u * 0.5, -u * 0.5, 0.0))
	if not labeled():
		_draw_print(i, rim, u)

## Ein weicher Schein um eine Karte aus wenigen Säumen.
func _draw_halo(bay: Rect2, color: Color, strength: float, u: float) -> void:
	if strength <= 0.01:
		return
	for k in 4:
		var box := _box(Color.TRANSPARENT, Color(color, strength * 0.4 / float(k + 1)), u * 0.3, u * (1.1 + 0.25 * k))
		box.draw_center = false
		draw_style_box(box, bay.grow(u * 0.26 * float(k + 1)))

## Die Form im Raster, in ihrer Sortenfarbe; ein Material so, wie es auf der Seite liegen wird.
func _draw_print(i: int, rim: Color, u: float) -> void:
	var grid := grid_rect(i)
	draw_rect(grid, SEAT_GROUND)
	var cell := grid.size.x / float(GRID)
	var ink := Color(StampStoreView.pack_tint(option_pack(i)), 0.85)
	var steps: Array[Color] = [ink, ink, ink]
	var shade := Color(0.36, 0.36, 0.36)
	var material := DieMaterial.by_id(option_material(i))
	if material != null:
		ink = material.tint_at(1)
		steps = material.tints
		shade = material.under
	var level := option_level(i)
	for at in option_cells(i):
		var spot := Rect2(grid.position + Vector2(at) * cell, Vector2.ONE * cell).grow(-cell * 0.06)
		draw_rect(spot, ink)
		if level > 1:
			TerraceMark.draw_terraces(self, spot, steps, level, shade)
	for k in GRID + 1:
		var t := float(k) * cell
		var line := Color(rim, 0.3)
		draw_line(grid.position + Vector2(t, 0.0), grid.position + Vector2(t, grid.size.y), line, maxf(1.0, u * 0.06))
		draw_line(grid.position + Vector2(0.0, t), grid.position + Vector2(grid.size.x, t), line, maxf(1.0, u * 0.06))

## Die Farbe des Pakets: seine Sorte.
func pack_tint() -> Color:
	if choice != null and choice.pack is CardPack:
		return StampStoreView.card_pack_tint((choice.pack as CardPack).sort)
	return CasinoStyle.GOLD

func _box(ground: Color, rim: Color, width: float, radius: float) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = ground
	box.border_color = rim
	box.set_border_width_all(maxi(1, int(width)))
	box.set_corner_radius_all(int(radius))
	return box

# --- Aufbau -----------------------------------------------------------------------

func _build() -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	_slots.clear()
	_keys.clear()
	_cards.clear()
	_plates.clear()
	_hovered = -1
	_hover_face = NO_FACE
	_hover_key = -1
	_info_host = null
	_info_key = ""
	_info_shown = null
	_layout = {}
	queue_redraw()
	if mode() == MODE_NONE:
		return
	var u := _unit()
	var frame := _frame_rects()
	_build_backdrop()
	for i in _count():
		var card := _build_card(i, u)
		card.visible = is_revealed(i)
		add_child(card)
		_cards.append(card)
	_info_host = Control.new()
	_info_host.name = "Auskunft"
	_info_host.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var info: Rect2 = frame["info"]
	_info_host.position = info.position
	_info_host.size = info.size
	_info_host.clip_contents = true
	add_child(_info_host)
	for i in _count():
		var slot := _invisible_button("Option%d" % i)
		var rect := bay_rect(i)
		slot.position = rect.position
		slot.size = rect.size
		slot.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		slot.pressed.connect(_on_slot_pressed.bind(i))
		slot.mouse_entered.connect(_on_slot_hover.bind(i, true))
		slot.mouse_exited.connect(_on_slot_hover.bind(i, false))
		slot.gui_input.connect(_on_slot_input.bind(i))
		add_child(slot)
		_slots.append(slot)
	for plate: String in ["plate_name", "plate_count"]:
		var rect: Rect2 = (frame[plate] as Rect2).grow_individual(-u * 1.4, 0.0, -u * 1.4, 0.0)
		var label := CasinoStyle.label("", rect.size.y * 0.56, CasinoStyle.GOLD if plate == "plate_count" \
			else Pack.rarity_color(choice.rarity).lerp(Color.WHITE, 0.35),
			HORIZONTAL_ALIGNMENT_RIGHT if plate == "plate_count" else HORIZONTAL_ALIGNMENT_LEFT)
		label.name = "Schild_" + plate
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		label.clip_text = true
		label.position = rect.position
		label.size = rect.size
		add_child(label)
		_plates[plate] = label
	for k in 3:
		var rect := part_rect("key%d" % k)
		var key := HubView.make_steel_button(self, "Taste%d" % k, "", "", u, KEY_ACCENTS[k], KEY_FONTS[k], k == 0)
		key.set_meta(&"sfx_silent", true)
		key.clip_text = true
		key.position = rect.position
		key.size = rect.size
		key.pressed.connect(_on_key_pressed.bind(k))
		key.mouse_entered.connect(func() -> void: _hover_key = k)
		key.mouse_exited.connect(_on_key_left.bind(k))
		_keys.append(key)
	_refresh()

func _build_backdrop() -> void:
	var ground := ColorRect.new()
	ground.name = "Grund"
	ground.show_behind_parent = true
	ground.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ground.size = size
	var skin := ShaderMaterial.new()
	skin.shader = BACKDROP
	skin.set_shader_parameter("tint", pack_tint())
	skin.set_shader_parameter("aspect", size.x / maxf(size.y, 1.0))
	ground.material = skin
	add_child(ground)

## Die Schriften einer Karte (und das Feld ihrer Essenz) - der Grund ist gemalt.
func _build_card(i: int, u: float) -> Control:
	var card := Control.new()
	card.name = "Karte%d" % i
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.size = size
	var pack := option_pack(i)
	if pack == null:
		return card
	var rarity := Pack.rarity_color(pack.rarity)
	var band := part_rect("band%d" % i).grow_individual(-u * 1.4, -u * 0.3, -u * 1.4, 0.0)
	_line(card, "Seltenheit", Pack.rarity_name(pack.rarity).to_upper(), band, BAND_FONT,
		rarity.lerp(Color.WHITE, 0.55), HORIZONTAL_ALIGNMENT_LEFT)
	_line(card, "Marke", "", band, BAND_FONT, CasinoStyle.CARD_TEXT, HORIZONTAL_ALIGNMENT_RIGHT)
	if pack.essence_id != "":
		_build_tile(card, pack, grid_rect(i), u)
	var tone := Color.WHITE
	if pack.essence_id != "":
		tone = StampShapeView.soul_glow(pack.essence_id).lerp(Color.WHITE, 0.45)
	elif option_material(i) != DieMaterial.NONE:
		tone = DieMaterial.tint_for(option_material(i), option_level(i)).lerp(Color.WHITE, 0.45)
	_line(card, "Name", title_of(pack), part_rect("name%d" % i), NAME_FONT, tone, HORIZONTAL_ALIGNMENT_CENTER)
	card.add_child(_rich("Wirkung", effect_of(pack), part_rect("text%d" % i), TEXT_FONT, CasinoStyle.CARD_TEXT))
	card.add_child(_rich("Fuss", foot_text(i), part_rect("foot%d" % i), FOOT_FONT, CasinoStyle.CARD_MUTED,
		VERTICAL_ALIGNMENT_BOTTOM))
	return card

## Das FELD einer Essenz: ihr Zeichen über dem strömenden Licht; das Muster hängt an ihrer Ordnungszahl.
func _build_tile(card: Control, pack: Pack, rect: Rect2, u: float) -> void:
	var tile := ColorRect.new()
	tile.name = "Feld"
	tile.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tile.position = rect.position
	tile.size = rect.size
	var tint := StampShapeView.soul_glow(pack.essence_id)
	var number := Essence.number_of(pack.essence_id)
	var skin := ShaderMaterial.new()
	skin.shader = TILE
	skin.set_shader_parameter("base", tint)
	skin.set_shader_parameter("streak", EssenceVial.streak_of(tint))
	skin.set_shader_parameter("turn", float(number * 37 % 180) * PI / 180.0)
	skin.set_shader_parameter("grain", 2.0 + float(number * 13 % 5) * 0.8)
	skin.set_shader_parameter("swirl", 0.15 + float(number * 7 % 4) * 0.35)
	skin.set_shader_parameter("speed", float(EssenceVial.SPEEDS[clampi(pack.rarity, 0, EssenceVial.SPEEDS.size() - 1)]) * 0.5)
	tile.material = skin
	card.add_child(tile)
	var ink := tint.lerp(Color.WHITE, 0.75)
	var sign := _line(card, "Zeichen", Essence.symbol_of(pack.essence_id), rect.grow(-u * 2.0), 11.0, ink,
		HORIZONTAL_ALIGNMENT_CENTER, DieFaceDisplay.NUMBER_FONT)
	sign.add_theme_constant_override("outline_size", int(u * 0.8))
	sign.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.75))

## Eine einzeilige Schrift (u-Grad), kleiner, bis sie in ihr Feld paßt.
func _line(host: Control, part: String, text: String, rect: Rect2, units: float, color: Color, align: int,
		font: Font = null) -> Label:
	var used := font if font != null else get_theme_font("font", "Label")
	var px := int(_unit() * units)
	while px > 8 and used.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > rect.size.x:
		px -= 1
	var label := CasinoStyle.label(text, px, color, align)
	label.name = part
	if font != null:
		label.add_theme_font_override("font", font)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.clip_text = true
	label.position = rect.position
	label.size = rect.size
	host.add_child(label)
	return label

## Ein umbrechender Text in den Farben der Wertung, kleiner, bis er in sein Feld paßt.
func _rich(part: String, text: String, rect: Rect2, units: float, color: Color,
		valign := VERTICAL_ALIGNMENT_CENTER) -> RichTextLabel:
	var font := get_theme_font("normal_font", "RichTextLabel")
	var px := maxi(int(_unit() * units), 8)
	var least := maxi(int(_unit() * MIN_FONT), 8)
	while px > least and text_height(font, text, rect.size.x, px) > rect.size.y:
		px -= 1
	var rich := RichTextLabel.new()
	rich.name = part
	rich.bbcode_enabled = true
	rich.scroll_active = false
	rich.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rich.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rich.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rich.vertical_alignment = valign
	rich.add_theme_font_size_override("normal_font_size", px)
	rich.add_theme_color_override("default_color", color)
	rich.position = rect.position
	rich.size = rect.size
	rich.text = EffectText.bbcode(text, true)
	return rich

static func text_height(font: Font, text: String, width: float, px: int) -> float:
	var sum := 0.0
	for line in text.split("\n"):
		sum += ShopController.wrapped_height(font, line, width, px, 0)
	return sum

## Die Aufschrift einer Taste wird kleiner, bis sie in die Taste paßt - nie abgeschnitten.
func _fit_key(key: Button, units: float) -> void:
	var font := key.get_theme_font("font")
	var room := key.size.x - _unit() * 3.6
	var grade := int(_unit() * units)
	for line in key.text.split("\n"):
		while grade > 8 and font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, grade).x > room:
			grade -= 1
	key.add_theme_font_size_override("font_size", grade)

func _invisible_button(part: String) -> Button:
	var button := Button.new()
	button.name = part
	button.flat = true
	button.focus_mode = Control.FOCUS_NONE
	button.set_meta(&"sfx_silent", true)  # die Wahl klingt selbst
	for state in ["normal", "hover", "pressed", "disabled", "focus"]:
		button.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	return button

func selected_indices() -> Array[int]:
	return _selected.duplicate()

## Die gewählte Option (-1 = keine).
func selected_index() -> int:
	return _selected[0] if not _selected.is_empty() else -1

## Die Option, deren Bucht unter einem Display-Pixel liegt (-1 = keine).
func option_at_px(pixel: Vector2) -> int:
	if choice == null:
		return -1
	var local := pixel - global_position
	for i in choice.option_count():
		if bay_rect(i).has_point(local):
			return i
	return -1

## Wie viele Stempel der Sorte einer Option das Lager schon hält („" = unbekannt).
func magazin_line(index: int) -> String:
	var column := option_shelf_column(index)
	if column < 0 or column >= magazin_counts.size():
		return ""
	return "Im Lager: %d dieser Sorte" % int(magazin_counts[column])

## Der Lager-Abschnitt einer Karten-Option (ihre Sorte, -1 = keine Karte).
func option_shelf_column(index: int) -> int:
	if choice == null or index < 0 or index >= choice.option_count():
		return -1
	var option: Variant = choice.options[index]
	return Pack.shelf_rank(option as Pack) if option is Pack else -1

func choosing() -> bool:
	return visible and _counted and choice != null

# --- Die WAHL beginnt -----------------------------------------------------------

## Die Optionen liegen: es ist Zeit zu wählen (idempotent).
func options_landed() -> void:
	if choice == null or _counted:
		return
	_counted = true
	for i in _revealed.size():
		reveal(i)
	_refresh()

# --- Wählen -----------------------------------------------------------------------

func _on_slot_pressed(index: int) -> void:
	if not _counted:
		return
	toggle(index)

## Eine Option wählen oder abwählen; mehr als die Wahlen geht nicht.
func toggle(index: int) -> void:
	if choice == null or index < 0 or index >= choice.option_count():
		return
	_skip_armed = false
	if _selected.has(index):
		_selected.erase(index)
		pick_toggled.emit(index, false)
	elif _selected.size() < choice.picks:
		_selected.append(index)
		pick_toggled.emit(index, true)
	elif choice.picks == 1:
		# Eine Wahl: die neue löst die alte ab.
		pick_toggled.emit(_selected[0], false)
		_selected[0] = index
		pick_toggled.emit(index, true)
	_refresh()

func _on_key_pressed(key: int) -> void:
	if not choosing():
		return
	match key:
		0:
			if not _selected.is_empty():
				confirmed.emit(selected_indices())
		1:
			if reshuffle_cost >= 0 and energy >= reshuffle_cost:
				reshuffle_requested.emit()
		2:
			if _skip_armed:
				confirmed.emit([])
			else:
				_skip_armed = true
				_refresh()

## Verläßt der Zeiger die Taste, ist die Rückfrage vergessen.
func _on_key_left(key: int) -> void:
	if _hover_key == key:
		_hover_key = -1
	if key == 2 and _skip_armed:
		_skip_armed = false
		_refresh()

func _on_slot_hover(index: int, inside: bool) -> void:
	if inside:
		_hovered = index
	elif _hovered == index:
		_hovered = -1
		_hover_face = NO_FACE
	_refresh()

## Über dem Raster nennt die Stempel-Zelle unter dem Zeiger sich selbst.
func _on_slot_input(event: InputEvent, index: int) -> void:
	var motion := event as InputEventMouseMotion
	if motion == null or index >= _slots.size():
		return
	var face := net_face_at(index, _slots[index].position + motion.position)
	if face != _hover_face:
		_hover_face = face
		_refresh_info()

## Die Stempel-Zelle unter einem Fenster-Pixel (NO_FACE = keine; erst wenn die Optionen liegen).
func net_face_at(index: int, local: Vector2) -> int:
	if not _counted:
		return NO_FACE
	var rect := grid_rect(index)
	if not rect.has_point(local):
		return NO_FACE
	var cell := rect.size.x / float(GRID)
	var at := Vector2i(int((local.x - rect.position.x) / cell), int((local.y - rect.position.y) / cell))
	var i := option_cells(index).find(at)
	return i if i >= 0 else NO_FACE

# --- Die AUSKUNFT -----------------------------------------------------------------

## Was im Display steht (prüfbar): die Tafel.
func info_view() -> Control:
	return _info_shown

func info_text() -> String:
	if _info_shown == null:
		return ""
	var out: Array[String] = [(_info_shown.get_node("Titel") as Label).text]
	var body := _info_shown.get_node_or_null("Zeilen") as RichTextLabel
	if body != null:
		out.append(body.get_parsed_text())
	return "\n".join(out)

## Der EINE Schreiber des Displays: nur der Wechsel baut.
func _refresh_info() -> void:
	queue_redraw()
	if _info_host == null or not is_instance_valid(_info_host) or mode() == MODE_NONE:
		return
	var panel := _idle_panel()
	var key := "\n".join(PackedStringArray([String(panel["title"])] + Array(panel["lines"])))
	if key == _info_key:
		return
	_info_key = key
	for child in _info_host.get_children():
		_info_host.remove_child(child)
		child.queue_free()
	var tafel := _build_tafel(panel, Rect2(Vector2.ZERO, _info_host.size))
	_info_host.add_child(tafel)
	_info_shown = tafel

## Die Tafel: Titel, Lichtstrich, Zeilen.
func _build_tafel(panel: Dictionary, rect: Rect2) -> Control:
	var u := _unit()
	var tafel := Control.new()
	tafel.name = "Tafel"
	tafel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tafel.size = rect.size
	var inner := rect.grow_individual(-u * 2.0, -u * 0.8, -u * 2.0, -u * 0.8)
	var head := Rect2(inner.position, Vector2(inner.size.x, u * 4.6))
	_line(tafel, "Titel", String(panel["title"]), head, 3.2, panel["color"], HORIZONTAL_ALIGNMENT_CENTER)
	if (panel["lines"] as Array).is_empty():
		return tafel
	var bar := ColorRect.new()
	bar.name = "Strich"
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.color = Color(panel["color"], 0.4)
	bar.size = Vector2(inner.size.x * 0.24, maxf(2.0, u * 0.16))
	bar.position = Vector2(inner.get_center().x - bar.size.x * 0.5, head.end.y)
	tafel.add_child(bar)
	var top := head.end.y + u * 0.6
	tafel.add_child(_rich("Zeilen", "\n".join(PackedStringArray(panel["lines"])),
		Rect2(inner.position.x, top, inner.size.x, inner.end.y - top), 2.5, CasinoStyle.CARD_TEXT))
	return tafel

## Was die Tafel sagt: die überfahrene Option (oder ihre Zelle), sonst die gewählte, sonst die Ruhe.
func _idle_panel() -> Dictionary:
	var out := {"title": "", "lines": [], "color": Color.WHITE}
	if choice == null:
		return out
	var index := _hovered if is_revealed(_hovered) else selected_index()
	var pack := option_pack(index)
	if pack == null:
		out["color"] = CasinoStyle.GOLD
		out["title"] = "Wähle deine Essenz." if labeled() else "Wähle deinen Stempel."
		out["lines"] = ["Ungewähltes verfällt."]
		if stock_note != "":
			out["lines"].append(stock_note)
		return out
	out["color"] = Pack.rarity_color(pack.rarity).lerp(Color.WHITE, 0.3)
	out["title"] = title_of(pack)
	var held := magazin_line(index) if pack.essence_id == "" else stock_note
	var face := StampShapeView.face_of(pack)
	if index == _hovered and _hover_face >= 0 and _hover_face < StampShapeView.cell_count(face) and not labeled():
		out["title"] = "%s · Zelle %d" % [title_of(pack), _hover_face + 1]
		out["lines"] = [StampShapeView.cell_hint(StampShapeView.entry(face, _hover_face))]
	else:
		out["lines"] = detail_lines(pack)
	if held != "":
		out["lines"].append(held)
	return out

## Was die Karte nicht schon sagt: die Wirkung im vollen Wortlaut, beim Stempel seine Zeile.
static func detail_lines(pack: Pack) -> Array:
	if pack.essence_id != "":
		return [PathText.essence_hover(pack.essence_id)]
	var material := DieMaterial.by_id(PackFit.material_of(pack))
	if material != null:
		return [material.description_for(StampStick.level_of(pack)), Pack.stamp_line(pack)]
	if _plain_number(pack):
		return [Pack.stamp_line(pack)]
	return Array(Pack.info_body(pack).split("\n", false))

## Das Schild: Sorte und Seltenheit, die Zahl als eigene Ziffer dahinter - „6er“ las in der
## Disketten-Schrift wie „GER“.
func plate_name() -> String:
	if choice == null:
		return ""
	if not (choice.pack is CardPack):
		return choice.display_name
	return "%s · %d %s" % [choice.display_name, choice.option_count(), "Essenzen" if labeled() else "Stempel"]

## Der Kontostand ändert sich während der Wahl: Tasten und Ruhe-Text folgen.
func set_energy(value: int) -> void:
	if value == energy:
		return
	energy = value
	_refresh()

func _refresh() -> void:
	if mode() == MODE_NONE:
		return
	var state := body_state()
	for plate: String in _plates:
		(_plates[plate] as Label).text = String(state[{"plate_name": "name", "plate_count": "count"}[plate]])
	var keys: Array = state["keys"]
	for k in _keys.size():
		var spec: Dictionary = keys[k]
		_keys[k].text = String(spec["text"])
		_keys[k].tooltip_text = ""
		_keys[k].disabled = not bool(spec["enabled"])
		_fit_key(_keys[k], KEY_FONTS[k])
	HubView.style_steel_button(_keys[2], CasinoStyle.RED if _skip_armed else KEY_ACCENTS[2], _unit())
	for i in _cards.size():
		_cards[i].modulate.a = REST_DIM if bay_state(i) == "rest" else 1.0
		var mark := _cards[i].get_node_or_null("Marke") as Label
		if mark != null:
			mark.text = mark_text(i)
			mark.modulate = EDGE_PICKED if _selected.has(i) else CasinoStyle.CARD_TEXT
	_refresh_info()

# --- Was der KÖRPER zeigt -----------------------------------------------------------

## Rechts im Band: GEWÄHLT, sonst die Ladungen; eine Essenz nennt sie erst ab zweien.
func mark_text(index: int) -> String:
	if _selected.has(index):
		return "GEWÄHLT"
	var pack := option_pack(index)
	return "" if pack == null or (pack.essence_id != "" and pack.charges_max <= 1) else Pack.charge_text(pack).to_upper()

## Der Zustand einer Karte: idle, hover, picked (Gold), rest (eine andere ist gewählt; wählbar bleibt sie).
func bay_state(index: int) -> String:
	if choice == null:
		return "idle"
	if _selected.has(index):
		return "picked"
	if index == _hovered:
		return "hover"
	return "rest" if not _selected.is_empty() else "idle"

## Die Tasten NEHMEN, NEU MISCHEN, NICHTS NEHMEN: Text und scharf.
func key_states() -> Array:
	var out := []
	if choice == null:
		return out
	var name := title_of(option_pack(selected_index())).get_slice(" · ", 0).to_upper()
	out.append({"text": "%s NEHMEN" % name if name != "" else "WÄHLE EINE",
		"enabled": _counted and name != "", "primary": true})
	var mix := "SCHON GEMISCHT"
	if reshuffle_cost >= 0:
		mix = "NEU MISCHEN · %s\nEINMAL · DU HAST %d" % ["GRATIS" if reshuffle_cost == 0
			else "%d ENERGIE" % reshuffle_cost, energy]
	out.append({"text": mix, "enabled": _counted and reshuffle_cost >= 0 and energy >= reshuffle_cost,
		"primary": false})
	out.append({"text": "WIRKLICH\nNICHTS?" if _skip_armed else "NICHTS\nNEHMEN", "enabled": _counted, "primary": false})
	return out

## Was die Seite sagt (prüfbar): Kopf, Karten, Tasten.
func body_state() -> Dictionary:
	return {"mode": mode(), "name": plate_name().to_upper(), "count": counter_text().to_upper(),
		"bays": range(_count()).map(bay_state), "keys": key_states()}

## Der Zähler: nur „Wähle K von N“ - wie viele gewählt sind, sagt die Taste.
func counter_text() -> String:
	if choice == null:
		return ""
	return "Wähle %d von %d" % [choice.picks, choice.option_count()]
