class_name PackChoiceView
extends Control
## Die AUSLAGE als Seite im HUB: nur noch Karten-Pakete (auch Essenz-Pakete). Der Schirm malt
## Buchten, Schilder, Display-Grund und Tasten selbst. Es MELDET in Fenster-Pixeln die Teile
## (part_rect) und je Bucht Sitz und Chip.
## Gebucht ist schon (GameRun.pending_pack_choices); das Fenster sammelt nur die Wahl: drei
## Optionen, eine davon. Liegen die Optionen (options_landed), ist Wahl.

signal confirmed(indices: Array)
signal reshuffle_requested
## Eine Option wurde gewählt oder abgewählt (scene_root spielt den Ton).
signal pick_toggled(index: int, picked: bool)

const TEXT_COLOR := Color(1.3, 1.3, 1.25)
const MUTED_COLOR := Color(0.75, 0.78, 0.9)
## Die Seite im Hub mißt in u = Breite / PAGE_UNIT_DIV (wie der Hub selbst).
const PAGE_UNIT_DIV := 100.0
## Rand, Kopf (mindestens), Fugen (u).
const FRAME_UNITS := 1.2
const HEAD_UNITS := 6.0
const GAP_UNITS := 0.8
## Der Fuß: Display links, rechts die Tasten-Spalte (u); Karten sprechen in drei Zeilen.
const CARD_FOOT_UNITS := 20.0
const KEY_COLUMN_UNITS := 27.0
const KEY_UNITS := 7.0
## Bei Karten nimmt die Energie diesen Anteil der Zähler-Zeile.
const ENERGY_SHARE := 0.32
## Die Netz-Zelle wächst höchstens so groß (u).
## Eine Bucht: der DRUCK der Form im Raster GRID × GRID Würfelkanten, darunter das BETT mit dem
## quer liegenden Riegel, dann das Schild; Rand höchstens BAY_PAD_MAX_UNITS.
const GRID := 4
const BAY_PAD_MAX_UNITS := 1.2
const BAY_LABEL_UNITS := 6.5
const BAY_LABEL_FONT_UNITS := 2.3
## Das Schild eines Material-Stempels (Name und Stufe) spricht größer.
const MATERIAL_LABEL_UNITS := 9.5
const MATERIAL_LABEL_FONT_UNITS := 3.4
## Ohne Schild (Stempel) wächst der Druck in die freie Höhe, höchstens so weit; der Riegel behält sein Maß.
const PRINT_GROW_MAX := 1.3
const PRINT_GROW_STEP := 0.02
## Der Schirm: Buchten-Grund, Ruhe-Saum, Chip-Grund, Schild-Grund.
const BAY_GROUND := Color(0.03, 0.035, 0.05, 0.92)
const BAY_RIM_IDLE := Color(0.3, 0.34, 0.44)
const PLATE_GROUND := Color(0.02, 0.024, 0.034, 0.95)
## Eine Bucht: Rand (so breit wie ihr Saum, zugleich die Fuge zwischen Sitz und Chip), Fuge
## zwischen zwei Buchten, Rand des Chips um sein Netz (u). Knapp - die Zelle bekommt den Rest.
const BAY_PAD_UNITS := 0.6
## Kein Hover auf einer Netz-Zelle.
const NO_FACE := -99
## Die Ruhe-Tafel im Display, je Anteil seiner Höhe: Rand, Titel, Zeile.
const TAFEL_PAD := 0.07
const TAFEL_TITLE := 0.15
const TAFEL_LINE := 0.105
const TAFEL_SPACING := 2
## Das Auskunft-Display trägt einen eigenen dunklen Grund (Text braucht Ruhe).
const DISPLAY_GROUND := Color(0.018, 0.022, 0.03)
const SEAT_GROUND := Color(0.008, 0.009, 0.012)
## Gezeigte Bucht-Rahmen je Zustand.
const EDGE_HOVER := Color(0.55, 0.93, 0.93)
const EDGE_PICKED := Color(0.9, 0.74, 0.1)
const EDGE_SPENT := Color(0.04, 0.045, 0.05)
const EDGE_IDLE := Color(0.08, 0.1, 0.12)

const MODE_NONE := ""
const MODE_CARDS := "cards"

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
var _bay_labels: Array[Label] = []
var _layout := {}
## Das Auskunft-Display: Wirt, was es zeigt, der überfahrene Vorrats-Würfel.
var _info_host: Control
var _info_key := ""
var _info_shown: Control
## Die Schilder im Kopf (Name, Zähler, Energie).
var _plates := {}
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

# --- Die BUCHTEN (rein, prüfbar) ------------------------------------------------------

## Die Buchten in area: je Option der DRUCK ihrer Form im Raster GRID × GRID in der Würfelkante
## cell (nie kleiner), darunter das BETT des Riegels (bed, Display-px, nie kleiner), dann das
## Schild (labeled). Was übrig bleibt, teilt sich in gleiche Ränder und Luft - schrumpfen dürfen nur sie.
## Ohne Schild wächst der Druck bis PRINT_GROW_MAX, solange alles paßt.
## Rückgabe: cell, pad, bays/grids/beds/labels (je Bucht ein Rect2), fits (alles paßt).
static func tray_layout(area: Rect2, count: int, cell: float, u: float, bed := Vector2.ZERO,
		labeled := true, printed := true, label_units := BAY_LABEL_UNITS) -> Dictionary:
	var label_h := u * label_units if labeled else 0.0
	if not printed:
		return _tray_layout(area, count, 0.0, u, bed, label_h)
	if not labeled:
		var grow := PRINT_GROW_MAX
		while grow > 1.0:
			var big := _tray_layout(area, count, cell * grow, u, bed, 0.0)
			if bool(big["fits"]) and float(big["air"]) >= u * BAY_PAD_UNITS:
				return big
			grow -= PRINT_GROW_STEP
	return _tray_layout(area, count, cell, u, bed, label_h)

static func _tray_layout(area: Rect2, count: int, cell: float, u: float, bed: Vector2, label_h: float) -> Dictionary:
	var out := {"cell": cell, "pad": 0.0, "air": 0.0, "bays": [], "grids": [], "beds": [], "labels": [], "fits": false}
	if count <= 0 or area.size.x <= 0.0 or area.size.y <= 0.0 or cell < 0.0:
		return out
	var side := cell * float(GRID)
	var inner_w := maxf(side, bed.x)
	var free := area.size.x - inner_w * float(count)
	var pad := clampf(free / float(3 * count + 1), 0.0, u * BAY_PAD_MAX_UNITS)
	var bay_w := inner_w + pad * 2.0
	var air := (area.size.x - bay_w * float(count)) / float(count + 1)
	var bed_h := bed.y + (pad if bed.y > 0.0 else 0.0)
	var bay_h := pad * 3.0 + side + bed_h + label_h
	if bay_h > area.size.y:
		label_h = maxf(area.size.y - pad * 3.0 - side - bed_h, 0.0)
		bay_h = pad * 3.0 + side + bed_h + label_h
	var top := area.position.y + maxf((area.size.y - bay_h) * 0.5, 0.0)
	out["pad"] = pad
	out["air"] = air
	out["fits"] = free >= 0.0 and pad * 3.0 + side + bed_h <= area.size.y + 0.01
	for i in count:
		var rect := Rect2(Vector2(area.position.x + air + float(i) * (bay_w + air), top),
			Vector2(bay_w, bay_h))
		var mid_x := rect.position.x + bay_w * 0.5
		var grid := Rect2(Vector2(mid_x - side * 0.5, rect.position.y + (pad if side > 0.0 else 0.0)), Vector2(side, side))
		var bed_rect := Rect2(Vector2(mid_x - bed.x * 0.5, grid.end.y + pad), bed)
		(out["bays"] as Array).append(rect)
		(out["grids"] as Array).append(grid)
		(out["beds"] as Array).append(bed_rect)
		(out["labels"] as Array).append(Rect2(Vector2(rect.position.x + pad, grid.end.y + bed_h + pad * 0.5),
			Vector2(inner_w, label_h)))
	return out

## Das Bett des quer liegenden Riegels in Display-px, gemessen an der Würfelkante cell.
static func bed_px(cell: float) -> Vector2:
	var size := StampStick.bed_size(true)
	var scale := cell / StampStick.board_cell()
	return Vector2(size.y, size.x) * scale

## Der Grad des Schilds: BAY_LABEL_FONT_UNITS, kleiner, bis die längste Zeile in die Bucht paßt.
func _label_font_size(text: String, width: float) -> int:
	var units := BAY_LABEL_FONT_UNITS if labeled() else MATERIAL_LABEL_FONT_UNITS
	var size := int(maxf(_unit() * units, 8.0))
	var font := get_theme_default_font()
	if font == null:
		return size
	while size > 8:
		var widest := 0.0
		for line in text.split("\n"):
			widest = maxf(widest, font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x)
		if widest <= width * 0.96:
			break
		size -= 1
	return size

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

## Die festen Felder im hohen Format des Hubs: oben der Kopf (Name, Zähler, Energie), unten
## der Fuß (Display, Tasten), dazwischen die Buchten-Fläche.
func _frame_rects() -> Dictionary:
	var u := _unit()
	var f := u * FRAME_UNITS
	var g := u * GAP_UNITS
	var inner_w := maxf(size.x - f * 2.0, u)
	var head_h := u * HEAD_UNITS
	var head := Rect2(Vector2(f, f), Vector2(inner_w, head_h))
	var text_w := inner_w
	var line_h := (head_h - g) * 0.5
	var count_y := head.position.y + line_h + g
	var out := {
		"frame": Rect2(Vector2.ZERO, size),
		"head": head,
		"plate_name": Rect2(head.position, Vector2(text_w, line_h)),
	}
	var energy_w := text_w * ENERGY_SHARE
	out["plate_count"] = Rect2(Vector2(head.position.x, count_y),
		Vector2(text_w - energy_w - g, line_h))
	out["plate_energy"] = Rect2(Vector2(head.position.x + text_w - energy_w, count_y),
		Vector2(energy_w, line_h))
	var foot_h := minf(u * CARD_FOOT_UNITS, size.y * 0.4)
	var foot := Rect2(Vector2(f, size.y - f - foot_h), Vector2(inner_w, foot_h))
	var key_w := minf(u * KEY_COLUMN_UNITS, inner_w * 0.45)
	var keys := 2
	var key_h := minf(u * KEY_UNITS, (foot_h - g) * 0.5)
	var y0 := foot.position.y + (foot_h - key_h * float(keys) - g * float(keys - 1)) * 0.5
	out["info"] = Rect2(foot.position, Vector2(inner_w - key_w - g, foot_h))
	for k in keys:
		out["key%d" % k] = Rect2(Vector2(foot.end.x - key_w, y0 + float(k) * (key_h + g)),
			Vector2(key_w, key_h))
	var top := head.end.y + g
	out["area"] = Rect2(Vector2(f, top), Vector2(inner_w, maxf(foot.position.y - g - top, u)))
	return out

## Die Buchten (gerechnet, solange das Fenster mißt).
func _bays() -> Dictionary:
	var area: Rect2 = _frame_rects()["area"]
	return tray_layout(area, _count(), item_px.x, _unit(), bed_px(item_px.x), captioned(), printed(),
		BAY_LABEL_UNITS if labeled() else MATERIAL_LABEL_UNITS)

## Die Namen aller Teile.
func part_names() -> Array[String]:
	var out: Array[String] = ["frame", "plate_name", "plate_count", "info", "key0", "key1",
		"plate_energy"]
	for i in _count():
		out.append_array(["bay%d" % i, "grid%d" % i, "bed%d" % i, "label%d" % i] as Array[String])
	return out

## Ein Teil in Fenster-Pixeln (Rect2() = gibt es nicht).
func part_rect(part: String) -> Rect2:
	var frame := _frame_rects()
	if frame.has(part) and part != "area" and part != "head":
		return frame[part]
	for prefix: String in ["bay", "grid", "bed", "label"]:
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
	if choice == null or index < 0 or index >= choice.option_count():
		return DieMaterial.NONE
	var pack := choice.options[index] as Pack
	if pack == null or pack.stamp == null or pack.stamp.size() == 0:
		return DieMaterial.NONE
	var cell := pack.stamp.cell_at(0)
	return String(cell["id"]) if StampNet.kind_of(cell) == StampNet.KIND_MATERIAL else DieMaterial.NONE

## Schilder tragen Essenzen und Material-Stempel; ein Zahlen-Stempel spricht durch Druck und Riegel.
func captioned() -> bool:
	if labeled():
		return true
	for i in _count():
		if option_material(i) != DieMaterial.NONE:
			return true
	return false

## Essenz-Auslage: Schild statt Druck.
func labeled() -> bool:
	if choice == null:
		return true
	for option in choice.options:
		if option is Pack and (option as Pack).essence_id != "":
			return true
	return false

## Essenzen haben keine Form: ohne Druck liegt nur der Riegel in der Bucht.
func printed() -> bool:
	return choice == null or not labeled()

## Das Schild unter einer Bucht: der Name der Essenz oder Material und Stufe (leer ohne Schild).
func bay_label(index: int) -> String:
	if choice == null or index < 0 or index >= choice.option_count():
		return ""
	var pack := choice.options[index] as Pack
	if pack == null:
		return ""
	if pack.essence_id != "":
		var soul := Essence.by_id(pack.essence_id)
		return soul.display_name if soul != null else "Essenz"
	var material := DieMaterial.by_id(option_material(index))
	return "%s\nStufe %s" % [material.display_name, "I".repeat(option_level(index))] if material != null else ""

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

## Baut die Auslage für ein Paket. counted = der Zähler steht schon (Neuaufbau nach dem
## Neumischen, Wiedereintritt).
func open(open_choice: PackChoice, footprint: Vector2, cost: int, have_energy: int,
		counted := false) -> void:
	choice = open_choice
	item_px = footprint
	reshuffle_cost = cost
	energy = have_energy
	_selected.clear()
	_counted = counted
	_build()
	visible = true

func close() -> void:
	choice = null
	_counted = false
	_selected.clear()
	_build()

func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_layout = {}
		if mode() != MODE_NONE:
			_build()

## Der Schirm: Schilder, Display-Grund, je Bucht Grund und Saum im Zustand, Chip-Grund und
## der Mulden-Grund.
func _draw() -> void:
	if mode() == MODE_NONE:
		return
	var u := _unit()
	var frame := _frame_rects()
	for plate: String in ["plate_name", "plate_count", "plate_energy"]:
		if frame.has(plate):
			draw_style_box(_box(PLATE_GROUND, BAY_RIM_IDLE * Color(1, 1, 1, 0.5), u * 0.12, u * 0.6),
				frame[plate])
	for part: String in ["info", "card"]:
		if frame.has(part):
			draw_style_box(_box(DISPLAY_GROUND, BAY_RIM_IDLE, u * 0.18, u * 0.6), frame[part])
	var states: Array = body_state()["bays"]
	for i in _count():
		var spec: Dictionary = states[i]
		var state := String(spec["state"])
		var tint: Color = spec["tint"]
		var rim := edge_color(state, tint).lightened(0.15) if state != "idle" \
			else (Color(tint, 1.0).darkened(0.35) if tint.a > 0.0 else BAY_RIM_IDLE)
		var ground := BAY_GROUND
		match state:
			"picked":
				ground = BAY_GROUND.lerp(Color(EDGE_PICKED, 0.92), 0.14)
			"spent", "empty":
				ground = BAY_GROUND.darkened(0.4)
		var wide := state == "picked" or state == "hover"
		draw_style_box(_box(ground, rim, u * (0.35 if wide else 0.18), u * 0.8), bay_rect(i))
		var grid := grid_rect(i)
		if grid.size.x <= 0.0:
			continue
		draw_rect(grid, SEAT_GROUND)
		var cell := grid.size.x / float(GRID)
		var line := Color(rim, 0.35)
		# Der DRUCK der Form in ihrer Sortenfarbe; der Riegel darunter trägt sie im Kleinen.
		var ink := Color(tint, 0.85) if tint.a > 0.0 else Color(EDGE_HOVER, 0.6)
		# Höhere Stufe: jede Zelle trägt ihre Terrasse (TerraceMark), heller als der Druck.
		var level := option_level(i)
		var steps: Array[Color] = [ink, ink.lerp(Color.WHITE, StampStick.TERRACE_LIGHTEN),
			ink.lerp(Color.WHITE, StampStick.TERRACE_LIGHTEN)]
		# Ein Material druckt sich so, wie es auf der Seite liegen wird.
		var material := DieMaterial.by_id(option_material(i))
		var shade := Color(0.36, 0.36, 0.36)
		if material != null:
			ink = material.tint_at(1)
			steps = material.tints
			shade = material.under
		for at in option_cells(i):
			var print_rect := Rect2(grid.position + Vector2(at) * cell, Vector2.ONE * cell).grow(-cell * 0.06)
			draw_rect(print_rect, ink)
			if level > 1:
				TerraceMark.draw_terraces(self, print_rect, steps, level, shade)
		for k in GRID + 1:
			var t := float(k) * cell
			draw_line(grid.position + Vector2(t, 0.0), grid.position + Vector2(t, grid.size.y), line,
				maxf(1.0, u * 0.06))
			draw_line(grid.position + Vector2(0.0, t), grid.position + Vector2(grid.size.x, t), line,
				maxf(1.0, u * 0.06))

## Die Saumfarbe einer Bucht je Zustand (tint.a > 0: in der Farbe ihrer Sorte).
static func edge_color(state: String, tint: Color) -> Color:
	var sort := tint.a > 0.0
	match state:
		"hover":
			return _cap(tint) if sort else EDGE_HOVER
		"picked":
			return EDGE_PICKED
		"spent", "empty":
			return EDGE_SPENT
	return _cap(tint).darkened(0.55) if sort else EDGE_IDLE

static func _cap(color: Color) -> Color:
	var top := maxf(color.r, maxf(color.g, color.b))
	return Color(color, 1.0) * (0.9 / top) if top > 0.9 else Color(color, 1.0)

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
	_bay_labels.clear()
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
	var count := _count()
	for i in (count if captioned() else 0):
		var rect := part_rect("label%d" % i)
		var label := CasinoStyle.label(bay_label(i), _label_font_size(bay_label(i), rect.size.x),
			TEXT_COLOR, HORIZONTAL_ALIGNMENT_CENTER)
		if option_material(i) != DieMaterial.NONE:
			label.add_theme_color_override("font_color",
				DieMaterial.tint_for(option_material(i), option_level(i)).lerp(Color.WHITE, 0.35))
		label.name = "Schild%d" % i
		label.vertical_alignment = VERTICAL_ALIGNMENT_TOP
		label.clip_text = true
		label.position = rect.position
		label.size = rect.size
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(label)
		_bay_labels.append(label)
	_info_host = Control.new()
	_info_host.name = "Auskunft"
	_info_host.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var info: Rect2 = _frame_rects()["info"]
	_info_host.position = info.position
	_info_host.size = info.size
	_info_host.clip_contents = true
	add_child(_info_host)
	for i in count:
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
	var frame := _frame_rects()
	_plates.clear()
	for plate: String in ["plate_name", "plate_count", "plate_energy"]:
		if not frame.has(plate):
			continue
		var rect: Rect2 = frame[plate]
		var color := TEXT_COLOR
		if plate == "plate_count":
			color = CasinoStyle.GOLD
		elif plate == "plate_energy":
			color = CasinoStyle.ENERGY
		var label := CasinoStyle.label("", int(rect.size.y * 0.8),
			color, HORIZONTAL_ALIGNMENT_LEFT if plate != "plate_energy" else HORIZONTAL_ALIGNMENT_RIGHT)
		label.name = "Schild_" + plate
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		label.clip_text = true
		label.position = rect.position + Vector2(_unit() * 0.8, 0.0)
		label.size = rect.size - Vector2(_unit() * 1.6, 0.0)
		add_child(label)
		_plates[plate] = label
	for k in 2:
		var rect := part_rect("key%d" % k)
		var accent := CasinoStyle.GOLD if k == 0 else CasinoStyle.ENERGY
		var key := HubView.make_steel_button(self, "Taste%d" % k, "", "", _unit(), accent,
			rect.size.y * 0.32 / _unit(), k == 0)
		key.set_meta(&"sfx_silent", true)
		key.clip_text = true
		key.position = rect.position
		key.size = rect.size
		key.pressed.connect(_on_key_pressed.bind(k))
		key.mouse_entered.connect(func() -> void: _hover_key = k)
		key.mouse_exited.connect(func() -> void:
			if _hover_key == k:
				_hover_key = -1)
		_keys.append(key)
	_refresh()

## Die Aufschrift einer Taste wird kleiner, bis sie in die Taste paßt - nie abgeschnitten.
func _fit_key(key: Button) -> void:
	var font := key.get_theme_font("font")
	var room := key.size.x - _unit() * 3.6
	var grade := int(key.size.y * 0.32)
	while grade > 8 and font.get_string_size(key.text, HORIZONTAL_ALIGNMENT_LEFT, -1, grade).x > room:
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
	if key == 1:
		if choosing() and reshuffle_cost >= 0 and energy >= reshuffle_cost:
			reshuffle_requested.emit()
		return
	_on_take_pressed()

func _on_take_pressed() -> void:
	if not choosing():
		return
	confirmed.emit(selected_indices())

func _on_slot_hover(index: int, inside: bool) -> void:
	if inside:
		_hovered = index
	elif _hovered == index:
		_hovered = -1
		_hover_face = NO_FACE
	_refresh_info()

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
	if _info_shown == null or _info_shown.name != "Tafel":
		return ""
	var out: Array = []
	for part in ["Titel", "Zeilen"]:
		var label := _info_shown.get_node_or_null(NodePath(part)) as Label
		if label != null:
			out.append(label.text)
	return "\n".join(PackedStringArray(out))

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

## Die Ruhe-Tafel: Titel, Lichtstrich, Zeilen - so groß, wie das Display es trägt.
func _build_tafel(panel: Dictionary, rect: Rect2) -> Control:
	var tafel := Control.new()
	tafel.name = "Tafel"
	tafel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tafel.size = rect.size
	var pad := rect.size.y * TAFEL_PAD
	var width := rect.size.x - pad * 2.0
	var title := String(panel["title"])
	var lines: Array = panel["lines"]
	var body := "\n".join(PackedStringArray(lines))
	var font := get_theme_font("font", "Label")
	var shrink := 1.0
	var title_px := 0
	var body_px := 0
	var title_h := 0.0
	var body_h := 0.0
	var rule := 0.0
	# Schrumpft gemeinsam, bis Titel und Zeilen in die Tafel passen.
	for step in 12:
		title_px = maxi(10, int(rect.size.y * TAFEL_TITLE * shrink))
		body_px = maxi(9, int(rect.size.y * TAFEL_LINE * shrink))
		title_h = ShopController.wrapped_height(font, title, width, title_px, TAFEL_SPACING)
		body_h = 0.0
		for line in lines:
			body_h += ShopController.wrapped_height(font, String(line), width, body_px, TAFEL_SPACING)
		rule = body_px * 0.9 if not lines.is_empty() else 0.0
		if title_h + rule + body_h <= rect.size.y - pad * 2.0:
			break
		shrink *= 0.9
	var top := (rect.size.y - title_h - rule - body_h) * 0.5
	var head := CasinoStyle.label(title, title_px, panel["color"], HORIZONTAL_ALIGNMENT_CENTER)
	head.name = "Titel"
	head.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	head.add_theme_constant_override("line_spacing", TAFEL_SPACING)
	head.position = Vector2(pad, top)
	head.size = Vector2(width, title_h)
	tafel.add_child(head)
	if lines.is_empty():
		return tafel
	var bar := ColorRect.new()
	bar.name = "Strich"
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.color = Color(panel["color"], 0.45)
	bar.size = Vector2(width * 0.3, maxf(2.0, rect.size.y * 0.008))
	bar.position = Vector2((rect.size.x - bar.size.x) * 0.5, top + title_h + rule * 0.5 - bar.size.y * 0.5)
	tafel.add_child(bar)
	var text := CasinoStyle.label(body, body_px, MUTED_COLOR, HORIZONTAL_ALIGNMENT_CENTER)
	text.name = "Zeilen"
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.add_theme_constant_override("line_spacing", TAFEL_SPACING)
	text.position = Vector2(pad, top + title_h + rule)
	text.size = Vector2(width, body_h)
	tafel.add_child(text)
	return tafel

## Was die Tafel sagt: die überfahrene Karte, ihre Zelle oder die Ruhe.
func _idle_panel() -> Dictionary:
	var out := {"title": "", "lines": [], "color": TEXT_COLOR}
	if choice == null:
		return out
	if _hovered >= 0 and _hovered < choice.option_count() and choice.options[_hovered] is Pack:
		var pack := choice.options[_hovered] as Pack
		var info := WorkshopInfoView.pack_info(pack)
		var held := magazin_line(_hovered) if pack.essence_id == "" else ""
		var face := StampShapeView.face_of(pack)
		if _hover_face >= 0 and _hover_face < StampShapeView.cell_count(face):
			out["title"] = StampShapeView.cell_hint(StampShapeView.entry(face, _hover_face))
			out["lines"] = ["%s · Zelle %d" % [info["title"], _hover_face + 1]]
			if not held.is_empty():
				out["lines"].append(held)
			return out
		out["title"] = "%s · %s" % [info["title"], info["sub"]]
		out["lines"] = Array(String(info["body"]).split("\n", false))
		if not held.is_empty():
			out["lines"].append(held)
		return out
	out["color"] = CasinoStyle.GOLD
	if not _counted:
		out["title"] = CardPack.SOUL_CHOICE_LINE if labeled() else CardPack.CHOICE_LINE
		out["lines"] = [pack_line()]
		return out
	var left := choice.picks - _selected.size()
	out["title"] = ("Wähle deine Essenz." if labeled() else "Wähle deinen Stempel.") if left > 0 else "Gewählt."
	out["lines"] = ["Ungewähltes verfällt.", pack_line()]
	return out

## Das Schild: Sorte und Seltenheit, die Zahl als eigene Ziffer dahinter - „6er“ las in der
## Disketten-Schrift wie „GER“.
func plate_name() -> String:
	if choice == null:
		return ""
	if not (choice.pack is CardPack):
		return choice.display_name
	return "%s · %d %s" % [choice.display_name, choice.option_count(), "Essenzen" if labeled() else "Stempel"]

## Die Paket-Zeile: Name samt Seltenheit.
func pack_line() -> String:
	if choice == null:
		return ""
	return choice.display_name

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
		var label := _plates[plate] as Label
		if is_instance_valid(label):
			label.text = String(state[{"plate_name": "name", "plate_count": "count",
				"plate_energy": "energy"}[plate]])
	var keys: Array = state["keys"]
	for k in _keys.size():
		var spec: Dictionary = keys[k] if k < keys.size() else {}
		_keys[k].text = String(spec.get("text", ""))
		_keys[k].tooltip_text = _keys[k].text
		_keys[k].disabled = not bool(spec.get("enabled", false))
		_fit_key(_keys[k])
	_refresh_info()

# --- Was der KÖRPER zeigt -----------------------------------------------------------

## Der Zustand einer Bucht: idle, hover, picked (Gold), spent (keine Wahl mehr), empty.
func bay_state(index: int) -> String:
	if choice == null:
		return "idle"
	if _selected.has(index):
		return "picked"
	if _counted and _selected.size() >= choice.picks:
		return "spent"
	return "hover" if index == _hovered else "idle"

## Die Tasten: Text (Versalien, die Schrift des Körpers), scharf, gefüllt, unter dem Zeiger.
func key_states() -> Array:
	var out := []
	if choice == null:
		return out
	var taken := _selected.size()
	out.append({"text": "NEHMEN (%d)" % taken if taken > 0 else "NICHTS NEHMEN",
		"enabled": _counted, "primary": true, "hovered": _hover_key == 0})
	var free := reshuffle_cost == 0
	out.append({"text": "NEU MISCHEN" + (" · GRATIS" if free
			else " · %d ENERGIE" % maxi(reshuffle_cost, 1)),
		"enabled": _counted and reshuffle_cost >= 0 and energy >= reshuffle_cost,
		"primary": false, "hovered": _hover_key == 1})
	return out

## Was der Körper je Bild liest: Schilder, Buchten, Tasten.
func body_state() -> Dictionary:
	var bays := []
	for i in _count():
		var tint := Color(0.0, 0.0, 0.0, 0.0)
		if choice.options[i] is Pack:
			tint = StampStoreView.pack_tint(choice.options[i] as Pack)
		bays.append({"state": bay_state(i), "tint": tint})
	var name_text := ""
	var count_text := ""
	if choice != null:
		name_text = plate_name().to_upper()
		count_text = counter_text().to_upper() if _counted else ""
	return {"mode": mode(), "name": name_text, "count": count_text,
		"energy": ("ENERGIE %d" % energy) if mode() == MODE_CARDS else "",
		"bays": bays, "keys": key_states()}

## Der Zähler: nur „Wähle K von N“ - wie viele gewählt sind, sagt die Taste.
func counter_text() -> String:
	if choice == null:
		return ""
	return "Wähle %d von %d" % [choice.picks, choice.option_count()]
