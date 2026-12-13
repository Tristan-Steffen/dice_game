class_name StampStoreView
extends Control
## Das STEMPELLAGER der Werkstatt (Plan docs/plan_stempel_koerper.md, Welle 3): EIN Schlitten
## ROWS Zellen hoch, im Fenster WINDOW_COLS Spalten breit, vier Sorten-Abschnitte nebeneinander
## (Pack.SHELF_ORDER), getrennt durch je eine freie Spalte. Das SPIEL packt (pack_layout), der
## Schlitten rollt seitwärts in ganzen Spalten. Gemalt wird NICHTS: dieses Fenster rechnet die
## Packung, meldet Rechtecke in Display-Pixeln und trägt die Gesten; die Körper gehören
## scene_root (StampStoreBody, StampBody).

## Ein gelagerter Stempel wurde angetippt (er soll in die Hand der Bank).
signal stamp_pressed(uid: int)
## Der Roll-Stand ist eingerastet (gebucht).
signal scroll_changed

const GOLD := Color("#ffd319")
## Sorten-Farben - Schlüssel sind Pack.SHELF_ORDER (Rune.tint-Regel: data importiert nie ui).
const COLORS := {
	Engraving.CATEGORY_NUMBER: Color("#50fa7b"),
	Engraving.CATEGORY_MATERIAL: Color("#ff79c6"),
	Engraving.CATEGORY_DICE: Color("#ffd319"),
	Pack.SHELF_SPECIAL: Color("#bd93f9"),
}
## Faktor-Zellen (Boss-Stempel) tragen LILA.
const MULTIPLIER_TINT := Color("#9a4dff")
## Das SEELEN-Paket: die Schale in Seelen-Violett.
const SOUL_PACK_TINT := Color("#a66bff")
## Der kühle Leerton eines unbelegten Platzes.
const EMPTY_TINT := Color(0.34, 0.38, 0.58)

const WINDOW_COLS := 25
const ROWS := 4
## Ein leerer Abschnitt behält so viele Spalten.
const MIN_SECTION_COLS := 2
## Maße in Zellen: Fassung, Haube je Ende, Leiste, Fuge und Rollschiene darunter.
const FRAME := 0.1
const HOOD := 0.5
const BAR := 0.3
const RAIL_GAP := 0.05
const RAIL := 0.12
## Gezogen über so viele Spalten hinaus federt der Schlitten zurück.
const OVERSHOOT := 0.5
## Ab so vielen Display-px Weg wird aus dem Druck ein Zug; der Schieber greift sofort.
const DRAG_THRESHOLD := 8.0
const RAIL_THRESHOLD := 2.0
## Das Einrasten: so schnell folgt der gezeigte Stand dem gebuchten.
const SNAP_RATE := 14.0
const BAR_NAMES := {
	Engraving.CATEGORY_NUMBER: "Zahl",
	Engraving.CATEGORY_MATERIAL: "Material",
	Engraving.CATEGORY_DICE: "Rune",
	Pack.SHELF_SPECIAL: "Sonder",
}

## Die Farbe einer Sorte.
static func tint_of(shelf: String) -> Color:
	return COLORS.get(shelf, GOLD)

static func pack_tint(pack: Pack) -> Color:
	if pack == null:
		return GOLD
	return tint_of(Pack.shelf_of(pack))

## ... nach Größe getönt.
static func card_shade(shelf: String, tier: int) -> Color:
	return tier_shade(tint_of(shelf), tier)

## Die GRÖSSE ist die Sättigung: entsättigt wird zum Grau gleicher Helligkeit.
const TIER_SATURATION := [0.55, 0.8, 1.0]

static func tier_shade(base: Color, tier: int) -> Color:
	var grey := base.get_luminance()
	var share: float = TIER_SATURATION[clampi(tier, 0, TIER_SATURATION.size() - 1)]
	return Color(grey, grey, grey, base.a).lerp(base, share)

## Die Farbe eines PAKETS (CardPack-Sorte): die Sortenfarbe seiner Karten.
static func card_pack_tint(card_pack_sort: String) -> Color:
	if card_pack_sort == CardPack.SORT_SOUL:
		return SOUL_PACK_TINT
	if not CardPack.SORT_TYPES.has(card_pack_sort):
		return COLORS[Pack.SHELF_SPECIAL]
	var pack_type := String(CardPack.SORT_TYPES[card_pack_sort])
	return COLORS.get(Pack.shelf_for_pack_type(pack_type), GOLD)

## Die Aufschrift eines Abschnitts der Leiste: Name und Zahl.
static func bar_text(section: int, count: int) -> String:
	var shelf := String(Pack.SHELF_ORDER[clampi(section, 0, Pack.SHELF_ORDER.size() - 1)])
	return "%s %d" % [String(BAR_NAMES.get(shelf, Pack.shelf_short(shelf))), maxi(count, 0)]

# --- Die PACKUNG (rein) ---------------------------------------------------------------------

## Die Zellen einer Karte in Ausgangslage, auf (0,0) geschoben; ohne Form eine.
static func shape_of(pack: Pack) -> Array[Vector2i]:
	if pack != null and pack.stamp != null and pack.stamp.size() > 0:
		return pack.stamp.offsets(0)
	return [Vector2i.ZERO] as Array[Vector2i]

## Die Packung: je Sorte ein Abschnitt, darin die Stempel in Listenordnung zuerst-passend,
## Spalte vor Reihe, in Ausgangslage, nie Kante an Kante. Zwischen zwei Abschnitten bleibt
## eine Spalte frei. places: uid → {section, col, row, cells (absolut, Zelle 0 zuerst)}.
static func pack_layout(packs: Array, min_section_cols := MIN_SECTION_COLS) -> Dictionary:
	var places := {}
	var sections: Array[Dictionary] = []
	var col0 := 0
	for section in Pack.SHELF_ORDER.size():
		var taken := {}
		var used := 0
		var count := 0
		for item: Variant in packs:
			var pack := item as Pack
			if pack == null or Pack.shelf_rank(pack) != section:
				continue
			var shape := shape_of(pack)
			var spot := _first_fit(shape, taken)
			var cells: Array[Vector2i] = []
			for at in shape:
				taken[spot + at] = true
				cells.append(spot + at + Vector2i(col0, 0))
				used = maxi(used, spot.x + at.x + 1)
			places[pack.pack_uid] = {"section": section, "col": spot.x + col0, "row": spot.y,
				"cells": cells}
			count += 1
		var cols := maxi(used, min_section_cols)
		sections.append({"sort": String(Pack.SHELF_ORDER[section]), "col": col0, "cols": cols,
			"count": count, "text": bar_text(section, count)})
		col0 += cols + 1
	return {"places": places, "sections": sections, "cols_total": maxi(col0 - 1, 0)}

## Der erste Platz (Spalte vor Reihe), an dem die Form frei liegt und keine Kante teilt.
static func _first_fit(shape: Array[Vector2i], taken: Dictionary) -> Vector2i:
	var high := 1
	for at in shape:
		high = maxi(high, at.y + 1)
	var limit := taken.size() * 2 + 8
	for col in limit:
		for row in maxi(ROWS - high + 1, 1):
			var spot := Vector2i(col, row)
			if _fits(shape, spot, taken):
				return spot
	return Vector2i(limit, 0)

static func _fits(shape: Array[Vector2i], spot: Vector2i, taken: Dictionary) -> bool:
	for at in shape:
		var cell := spot + at
		if cell.y < 0 or cell.y >= ROWS or taken.has(cell):
			return false
		for d: Vector2i in BossStamp.DIRECTIONS:
			if taken.has(cell + d):
				return false
	return true

## Bis wohin der Schlitten rastet: die letzte Spalte steht am rechten Fensterrand.
static func max_scroll_for(cols_total: int) -> int:
	return maxi(cols_total - WINDOW_COLS, 0)

# --- Lage in Display-Pixeln (rein) ----------------------------------------------------------

## Das ganze Lager für eine Zelle cell (Display-px).
static func size_for(cell: float) -> Vector2:
	return Vector2((float(WINDOW_COLS) + (HOOD + FRAME) * 2.0) * cell,
		(FRAME * 3.0 + float(ROWS) + BAR + RAIL_GAP + RAIL) * cell)

## Die Teile im Lager-Rechteck store: window, hood_left/right, frame (Fenster samt Fassung),
## bar, rail.
static func parts_in(store: Rect2, cell: float) -> Dictionary:
	var side := (HOOD + FRAME) * cell
	var window := Rect2(store.position + Vector2(side, FRAME * cell),
		Vector2(float(WINDOW_COLS), float(ROWS)) * cell)
	var frame := window.grow(FRAME * cell)
	var hood_h := frame.size.y
	var bar := Rect2(Vector2(window.position.x, frame.end.y), Vector2(window.size.x, BAR * cell))
	var rail := Rect2(Vector2(window.position.x, bar.end.y + RAIL_GAP * cell),
		Vector2(window.size.x, RAIL * cell))
	return {"window": window, "frame": frame, "bar": bar, "rail": rail,
		"hood_left": Rect2(Vector2(store.position.x, frame.position.y), Vector2(HOOD * cell, hood_h)),
		"hood_right": Rect2(Vector2(frame.end.x, frame.position.y), Vector2(HOOD * cell, hood_h))}

## Der Schieber als Anteile der Schiene (x = Anfang, y = Länge), auch gebrochen.
static func rail_thumb_for(cols_total: int, scroll: float) -> Vector2:
	var whole := float(maxi(cols_total, WINDOW_COLS))
	var length := clampf(float(WINDOW_COLS) / whole, 0.0, 1.0)
	return Vector2(clampf(scroll / whole, 0.0, 1.0 - length), length)

# --- Zustand ---------------------------------------------------------------------------------

## Die Zelle in Display-Pixeln (= die Brettzelle der Prägebank).
var cell := 72.0
var locked := false
var _packs: Array = []
var _layout: Dictionary = {"places": {}, "sections": [], "cols_total": 0}
## Zelle (absolut) → uid.
var _cells := {}
## Plätze ohne Körper (Hand, Heimflug, Lieferung): reserviert, nicht greifbar.
var _absent := {}
## Der gebuchte Roll-Stand (Spalten) und der gezeigte (gleitet hinterher, folgt dem Zug).
var _scroll := 0
var _shown := 0.0
var _drag_cols := 0.0
var _dragging := false
var _press_live := false
var _press_at := Vector2.ZERO
var _press_rail := false
var _catch: Button

func _init() -> void:
	name = "StampStore"
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _ready() -> void:
	_catch = Button.new()
	_catch.name = "StoreCatch"
	_catch.set_meta(&"sfx_silent", true)
	_catch.focus_mode = Control.FOCUS_NONE
	_catch.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for state in ["normal", "hover", "pressed", "disabled", "focus"]:
		_catch.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	_catch.gui_input.connect(_on_input)
	add_child(_catch)
	set_process(false)

## Neue Liste (Laufordnung): die Packung wird neu gerechnet, der Roll-Stand bleibt in den Grenzen.
func set_packs(packs: Array) -> void:
	_packs = packs.duplicate()
	_layout = pack_layout(_packs)
	_cells.clear()
	var places: Dictionary = _layout["places"]
	for uid: int in places:
		for at: Vector2i in places[uid]["cells"]:
			_cells[at] = uid
	var clamped := clampi(_scroll, 0, max_scroll())
	if clamped != _scroll:
		_scroll = clamped
		_kick()

func set_absent(uids: Array) -> void:
	_absent.clear()
	for uid: Variant in uids:
		_absent[int(uid)] = true

func absent(uid: int) -> bool:
	return _absent.has(uid)

func layout() -> Dictionary:
	return _layout

func place_of(uid: int) -> Dictionary:
	return (_layout["places"] as Dictionary).get(uid, {})

func sections() -> Array:
	return _layout["sections"]

func cols_total() -> int:
	return int(_layout["cols_total"])

func section_count(section: int) -> int:
	var all: Array = _layout["sections"]
	return int(all[section]["count"]) if section >= 0 and section < all.size() else 0

# --- Rollen ----------------------------------------------------------------------------------

func scroll() -> int:
	return _scroll

func max_scroll() -> int:
	return max_scroll_for(cols_total())

## Der gezeigte Stand in Spalten (gebrochen während Zug und Einrasten).
func scroll_live() -> float:
	return _shown

## Setzt den gebuchten Stand (in den Grenzen); true = bewegt.
func set_scroll(columns: int) -> bool:
	var wanted := clampi(columns, 0, max_scroll())
	if wanted == _scroll:
		return false
	_scroll = wanted
	_kick()
	scroll_changed.emit()
	return true

## Der Laufwechsel: vorn, ohne Gleiten.
func reset_scroll() -> void:
	_scroll = 0
	_shown = 0.0
	_drag_cols = 0.0
	_dragging = false
	_press_live = false

## Ein ZUG um so viele Spalten (positiv = weiter nach rechts gerollt), über die Enden federnd.
func drag_scroll(columns: float) -> void:
	_drag_cols = columns
	_shown = clampf(float(_scroll) + columns, -OVERSHOOT, float(max_scroll()) + OVERSHOOT)

## Losgelassen: die nächste ganze Spalte wird SOFORT gebucht, der gezeigte Stand gleitet nach.
func snap_scroll() -> int:
	var target := clampi(roundi(float(_scroll) + _drag_cols), 0, max_scroll())
	_drag_cols = 0.0
	if not set_scroll(target):
		_kick()
	return _scroll

## Ein Rad-Schritt (true = bewegt).
func wheel(steps: int) -> bool:
	if _dragging:
		return false
	return set_scroll(_scroll + steps)

func dragging() -> bool:
	return _dragging

func settled() -> bool:
	return not _dragging and is_equal_approx(_shown, float(_scroll))

func _kick() -> void:
	if not _dragging:
		set_process(true)

func _process(delta: float) -> void:
	if _dragging:
		set_process(false)
		return
	_shown = lerpf(_shown, float(_scroll), 1.0 - exp(-SNAP_RATE * delta))
	if absf(_shown - float(_scroll)) < 0.002:
		_shown = float(_scroll)
		set_process(false)

## Hart ans Ende des Gleitens.
func settle_scroll() -> void:
	_shown = float(_scroll)
	set_process(false)

# --- Rechtecke (Display-Pixel) ---------------------------------------------------------------

func store_rect() -> Rect2:
	return get_global_rect()

func parts() -> Dictionary:
	return parts_in(store_rect(), cell)

func window_rect() -> Rect2:
	return parts()["window"]

func bar_rect() -> Rect2:
	return parts()["bar"]

func rail_rect() -> Rect2:
	return parts()["rail"]

## Ein Feld des Schlittens (absolute Spalte) mit dem gezeigten Roll-Stand.
func cell_rect(col: int, row: int) -> Rect2:
	var window := window_rect()
	return Rect2(window.position + Vector2((float(col) - _shown) * cell, float(row) * cell),
		Vector2.ONE * cell)

## Je Abschnitt sein sichtbarer Teil im Fenster: {section, sort, rect (leer = draußen), count, text}.
func section_rects() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var window := window_rect()
	var all: Array = _layout["sections"]
	for i in all.size():
		var s: Dictionary = all[i]
		var left := window.position.x + (float(s["col"]) - _shown) * cell
		var span := Rect2(Vector2(left, window.position.y), Vector2(float(s["cols"]) * cell, window.size.y))
		var seen := span.intersection(window)
		out.append({"section": i, "sort": s["sort"], "rect": seen, "count": s["count"],
			"text": bar_text(i, int(s["count"]))})
	return out

## Der Schieber in Display-Pixeln.
func rail_thumb() -> Rect2:
	var rail := rail_rect()
	var share := rail_thumb_for(cols_total(), _shown)
	return Rect2(Vector2(rail.position.x + share.x * rail.size.x, rail.position.y),
		Vector2(share.y * rail.size.x, rail.size.y))

## Die Spalte (absolut, gebrochen) unter einer Display-x.
func col_at_x(x: float) -> float:
	return (x - window_rect().position.x) / maxf(cell, 0.001) + _shown

## Der Stempel unter dem Pixel (0 = keiner): nur im Fenster, nur was im Lager liegt.
func uid_at(pixel: Vector2) -> int:
	return int(hit_at(pixel).get("uid", 0))

## {uid, index} unter dem Pixel ({} = nichts); index = Zelle des Stempels.
func hit_at(pixel: Vector2) -> Dictionary:
	var window := window_rect()
	if not visible or not window.has_point(pixel):
		return {}
	var at := Vector2i(floori(col_at_x(pixel.x)), floori((pixel.y - window.position.y) / cell))
	var uid := int(_cells.get(at, 0))
	if uid == 0 or _absent.has(uid):
		return {}
	var cells: Array = place_of(uid).get("cells", [])
	return {"uid": uid, "index": cells.find(at)}

## Liegt das Pixel auf der Rollschiene (samt etwas Griffluft)?
func on_rail(pixel: Vector2) -> bool:
	return rail_rect().grow(cell * 0.08).has_point(pixel)

## Sieht man diese Spalte (ganz) im Fenster?
func col_shown(col: int) -> bool:
	return col >= _scroll and col < _scroll + WINDOW_COLS

## Die Mitte des Platzes eines Stempels (Zelle 0), auch hinausgerollt; (-1,-1) = keiner.
func pack_seat_px(uid: int) -> Vector2:
	var place := place_of(uid)
	if place.is_empty():
		return Vector2(-1, -1)
	var at: Vector2i = (place["cells"] as Array)[0]
	return _seat_px(at)

func _seat_px(at: Vector2i) -> Vector2:
	var window := window_rect()
	return window.position + Vector2((float(at.x) - float(_scroll) + 0.5) * cell,
		(float(at.y) + 0.5) * cell)

## Wohin ein Liefer-Licht fliegt: auf den Platz, hinausgerollt an die Haube jener Seite.
func pack_anchor_px(uid: int) -> Vector2:
	var place := place_of(uid)
	if place.is_empty():
		return store_rect().get_center()
	return _anchor_of((place["cells"] as Array)[0])

func _anchor_of(at: Vector2i) -> Vector2:
	var seat := _seat_px(at)
	var window := window_rect()
	if at.x < _scroll:
		return Vector2(window.position.x, seat.y)
	if at.x >= _scroll + WINDOW_COLS:
		return Vector2(window.end.x, seat.y)
	return seat

## Der Platz, auf dem ein NOCH NICHT gelagerter Stempel landen wird: die Liste mit ihm an
## seinem künftigen Index, neu gepackt.
func arrival_anchor_px(pack: Pack, index: int) -> Vector2:
	if pack == null:
		return store_rect().get_center()
	var probe := pack.duplicate() as Pack
	probe.pack_uid = -1
	var list := _packs.duplicate()
	list.insert(clampi(index, 0, list.size()), probe)
	var places: Dictionary = pack_layout(list)["places"]
	if not places.has(-1):
		return store_rect().get_center()
	return _anchor_of((places[-1]["cells"] as Array)[0])

# --- Die Geste -------------------------------------------------------------------------------

## Gedrückt merkt Punkt und Ort; über die Schwelle gezogen rollt der Schlitten, losgelassen
## rastet er ein. Ein Druck unter der Schwelle auf einen Stempel nimmt ihn.
func _on_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click != null:
		if click.button_index != MOUSE_BUTTON_LEFT:
			return
		if click.pressed:
			_press_at = click.global_position
			_press_rail = on_rail(_press_at)
			_press_live = true
			_dragging = false
			_drag_cols = 0.0
			return
		if not _press_live:
			return
		_press_live = false
		if _dragging:
			_dragging = false
			snap_scroll()
			return
		if not locked:
			var uid := uid_at(_press_at)
			if uid != 0:
				stamp_pressed.emit(uid)
		return
	var motion := event as InputEventMouseMotion
	if motion == null or not _press_live:
		return
	if (motion.button_mask & MOUSE_BUTTON_MASK_LEFT) == 0:
		_press_live = false
		if _dragging:
			_dragging = false
			snap_scroll()
		return
	var dx := motion.global_position.x - _press_at.x
	if not _dragging and absf(dx) >= (RAIL_THRESHOLD if _press_rail else DRAG_THRESHOLD):
		_dragging = true
		set_process(false)
	if _dragging:
		drag_scroll(_drag_columns(dx))

## Ein Zeigerweg als Roll-Weg: über dem Schlitten zieht er den Inhalt mit, am Schieber
## fährt der Schieber mit dem Zeiger (der Inhalt läuft gegen).
func _drag_columns(dx: float) -> float:
	if _press_rail:
		var rail := rail_rect()
		return dx / maxf(rail.size.x, 1.0) * float(maxi(cols_total(), WINDOW_COLS))
	return -dx / maxf(cell, 1.0)

## Für Tests und den Weiterleiter: ein Druck-Zug-Loslassen ohne Ereignis-Schleife.
func press(pixel: Vector2) -> void:
	var down := InputEventMouseButton.new()
	down.button_index = MOUSE_BUTTON_LEFT
	down.pressed = true
	down.global_position = pixel
	_on_input(down)

func move_to(pixel: Vector2) -> void:
	var move := InputEventMouseMotion.new()
	move.button_mask = MOUSE_BUTTON_MASK_LEFT
	move.global_position = pixel
	_on_input(move)

func release(pixel: Vector2) -> void:
	var up := InputEventMouseButton.new()
	up.button_index = MOUSE_BUTTON_LEFT
	up.pressed = false
	up.global_position = pixel
	_on_input(up)

## Die Auskunft einer Stempel-Zelle ("" = keine).
static func cell_hint_of(pack: Pack, index: int) -> String:
	if pack == null or index < 0:
		return ""
	var face := StampShapeView.face_of(pack)
	var soul := StampShapeView.soul_id(face)
	if soul != "":
		return Essence.hint(soul)
	return StampShapeView.cell_hint(StampShapeView.entry(face, index))
