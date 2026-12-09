class_name PackChoiceView
extends Control
## Die AUSLAGE als Seite im HUB: Würfel-Paket, Karten-Paket und BLOCK-ANSICHT. Der Schirm malt
## Buchten, Schilder, Display-Grund und Tasten selbst; nur die Würfel-Sitze sind echte Mulden
## (AuslageBody). Es MELDET in Fenster-Pixeln die Teile (part_rect) und je Bucht Sitz und Chip.
## Gebucht ist schon (GameRun.pending_pack_choices); das Fenster sammelt nur die Wahl. Erst der
## Inhalt, dann die Zahl: erst der Stillstand des Glückswürfels (die_landed) nennt die Wahlen.

signal confirmed(indices: Array)
signal reshuffle_requested
## Eine Option wurde gewählt oder abgewählt (scene_root spielt den Ton).
signal pick_toggled(index: int, picked: bool)
## Ein Klick will den rollenden Glückswürfel ans Ende springen lassen (scene_root führt ihn).
signal roll_skip_requested
signal opening_finished

const TEXT_COLOR := Color(1.3, 1.3, 1.25)
const MUTED_COLOR := Color(0.75, 0.78, 0.9)
## Höchstens so viele Buchten nebeneinander: 4 stehen 2 + 2, 5 stehen 3 + 2, 6 stehen 3 + 3.
const CARDS_PER_ROW := 3
## Die Seite im Hub mißt in u = Breite / PAGE_UNIT_DIV (wie der Hub selbst).
const PAGE_UNIT_DIV := 100.0
## Rand, Kopf (mindestens), Fugen (u).
const FRAME_UNITS := 1.2
const HEAD_UNITS := 6.0
const GAP_UNITS := 0.8
## Der Fuß: Display links, rechts die Tasten-Spalte (u).
const FOOT_UNITS := 30.0
# Karten sprechen in drei Zeilen: der Fuß ist flacher, die Netze größer.
const CARD_FOOT_UNITS := 20.0
const KEY_COLUMN_UNITS := 27.0
const KEY_UNITS := 7.0
## Bei Karten nimmt die Energie diesen Anteil der Zähler-Zeile.
const ENERGY_SHARE := 0.32
## Die Netz-Zelle wächst höchstens so groß (u).
const CELL_CAP_UNITS := 13.0
## Der Schirm: Buchten-Grund, Ruhe-Saum, Chip-Grund, Schild-Grund.
const BAY_GROUND := Color(0.03, 0.035, 0.05, 0.92)
const BAY_RIM_IDLE := Color(0.3, 0.34, 0.44)
const CHIP_GROUND := Color(0.012, 0.014, 0.02)
const PLATE_GROUND := Color(0.02, 0.024, 0.034, 0.95)
## Eine Bucht: Rand (so breit wie ihr Saum, zugleich die Fuge zwischen Sitz und Chip), Fuge
## zwischen zwei Buchten, Rand des Chips um sein Netz (u). Knapp - die Zelle bekommt den Rest.
const BAY_PAD_UNITS := 0.6
const BAY_GAP_UNITS := 0.2
const CHIP_RIM_UNITS := 0.3
## Der Sitz eines Würfels in Würfelkanten, die Mulde einer Karte in Kartenmaß.
const SEAT_EDGES := 1.2
const CARD_ROOM := 1.06
const NET_POP_TIME := 0.25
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
## Block-Hervorhebung: passende Seiten hell gerahmt, die übrigen gedimmt.
const DIGIT_DIM := Color(0.0, 0.0, 0.0, 0.62)
const DIGIT_RIM := BlockSummaryView.HOVER
## Die Würfel-Auskunft liest am besten etwa in diesem Seitenverhältnis.
const CARD_ASPECT := 1.25
## BLOCK: das Display teilt sich - links die Zusammenfassung, rechts (statt der Tasten) die
## Würfel-Karte; so breit ist ihr Anteil.
const BLOCK_CARD_SHARE := 0.5
## VERGLEICH einer Würfel-Öffnung: so breit ist die Würfel-Karte links, rechts die Block-Matrix.
const COMPARE_CARD_SHARE := 0.6

## Die BÜHNE der Würfel-Pakete: Auswurf → Aufstellung (die Netze gehen auf) → der
## Glückswürfel rollt → Wahl.
const STAGE_LAUNCH := 0
const STAGE_LINEUP := 1
const STAGE_ROLL := 2
const STAGE_PICK := 3

const MODE_NONE := ""
const MODE_DICE := "dice"
const MODE_CARDS := "cards"
const MODE_BLOCK := "block"

var choice: PackChoice = null
## Der Fußabdruck eines Körpers in Display-Pixeln: Würfelkante bzw. liegende Karte.
var item_px := Vector2(60, 60)
var reshuffle_cost := -1
var energy := 0
## Welche Seite der liegende Würfel oben zeigt.
var up_face := -1

var _selected: Array[int] = []
var _slots: Array[Button] = []
var _keys: Array[Button] = []
var _counting := false
var _counted := false
var _hovered := -1
var _hover_face := NO_FACE
var _hover_key := -1
var _nets: Array[Control] = []
var _marks: Array[Control] = []
var _net_cell := 0.0
var _layout := {}
## Der ENTWURF: je Option ihr Vorrats-Platz und dessen Name. Gebucht ist nichts.
var _assign := {}
var _assign_label := {}
var _armed := -1
var _stage := STAGE_PICK
## Die BLOCK-ANSICHT: ihre Würfel (null = leerer Sitz), Nummer.
var _block: Array = []
var _block_number := 0
var _hover_digit := -1
## Der zum Vergleich gewählte Würfel des Blocks (-1 = keiner).
var _block_pick := -1
## Der in der Zusammenfassung überfahrene Sitz (-1 = keiner).
var _hover_row := -1
## Das Netz des Kandidaten über dem Netz des gewählten Würfels.
var _candidate_net: Control
var _candidate_key := ""
## Das Auskunft-Display: Wirt, was es zeigt, der überfahrene Vorrats-Würfel.
var _info_host: Control
var _info_key := ""
var _info_shown: Control
## BLOCK: die Würfel-Karte rechts neben der Zusammenfassung.
var _card_host: Control
var _card_key := ""
var _card_shown: Control
var _pool_die: DieDefinition = null
## Der überfahrene Vorrats-Würfel: sein Pool-Index und sein Block (6 Sitze, null = leer).
var _pool_index := -1
var _pool_block: Array = []
## Die gerade gezogene Option (scene_root meldet sie, -1 = keine).
var held_option := -1:
	set(value):
		if value == held_option:
			return
		held_option = value
		_refresh_info()
var _summary_pad: Control
## Die Schilder im Kopf (Name, Zähler, Energie).
var _plates := {}
## Die Kante des Glückswürfels samt Luft (Display-Pixel, scene_root meldet sie): so groß ist
## sein WURFPLATZ rechts im Kopf.
var luck_side := 0.0:
	set(value):
		if is_equal_approx(luck_side, value):
			return
		luck_side = value
		relayout()
## Je Magazin-Spalte (Sorte) die Zahl der Karten darin (scene_root meldet sie).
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
	if _block_number > 0:
		return MODE_BLOCK
	if choice == null:
		return MODE_NONE
	return MODE_DICE if choice.is_dice() else MODE_CARDS

func block_mode() -> bool:
	return _block_number > 0

func lineup() -> bool:
	return choice != null and choice.is_dice()

func _count() -> int:
	if block_mode():
		return _block.size()
	return choice.option_count() if choice != null else 0

# --- Die BUCHTEN (rein, prüfbar) ------------------------------------------------------

## Die Buchten in area: je Bucht Sitz (seat groß) und Chip mit Netz. Gesucht wird über alle
## Spaltenzahlen und beide Lagen (Sitz neben oder über dem Chip) die größte Zelle; sie ist
## höchstens cap. Was übrig bleibt, verteilt sich gleich zwischen Rand und Buchten.
## Rückgabe: cell, vertical, grid, bays/seats/chips/nets (je Bucht ein Rect2).
static func bay_layout(area: Rect2, seat: Vector2, count: int, u: float, cap: float) -> Dictionary:
	var out := {"cell": 0.0, "vertical": false, "grid": Vector2i(1, 1), "bays": [], "seats": [],
		"chips": [], "nets": []}
	if count <= 0 or area.size.x <= 0.0 or area.size.y <= 0.0:
		return out
	var pad := u * BAY_PAD_UNITS
	var gap := u * BAY_GAP_UNITS
	var rim := u * CHIP_RIM_UNITS
	var grid := Vector2i(count, 1)
	var cell := -1.0
	var vertical := false
	for columns in range(count, 0, -1):
		var rows := int(ceil(float(count) / float(columns)))
		# Keine halbleere letzte Reihe, die eine Spalte mehr bräuchte als nötig.
		if columns > 1 and int(ceil(float(count) / float(columns - 1))) == rows:
			continue
		var slot := Vector2((area.size.x - gap * float(columns - 1)) / float(columns),
			(area.size.y - gap * float(rows - 1)) / float(rows))
		for stacked: bool in [false, true]:
			var found := _bay_cell(Vector2(slot.x - pad * 2.0 - rim * 2.0 - (0.0 if stacked
				else seat.x + pad), slot.y - pad * 2.0 - rim * 2.0 - (seat.y + pad * 2.0 if stacked
				else 0.0)), slot.y - pad * 2.0 >= seat.y and slot.x - pad * 2.0 >= seat.x)
			if cap > 0.0:
				found = minf(found, cap)
			if found > cell + 0.01:
				cell = found
				grid = Vector2i(columns, rows)
				vertical = stacked
	cell = maxf(cell, 0.0)
	var slot := Vector2((area.size.x - gap * float(grid.x - 1)) / float(grid.x),
		(area.size.y - gap * float(grid.y - 1)) / float(grid.y))
	var chip := DieNetView.net_size(cell) + Vector2.ONE * rim * 2.0
	var bay := Vector2(pad * 2.0 + maxf(seat.x, chip.x), pad * 4.0 + seat.y + chip.y) \
		if vertical else Vector2(pad * 3.0 + seat.x + chip.x,
			pad * 2.0 + maxf(seat.y, chip.y))
	bay = bay.min(slot)
	out["cell"] = cell
	out["vertical"] = vertical
	out["grid"] = grid
	var rows := grid.y
	# Gleiche Luft an Rand und zwischen den Buchten, quer wie längs.
	var air := Vector2((area.size.x - float(grid.x) * bay.x) / float(grid.x + 1),
		(area.size.y - float(rows) * bay.y) / float(rows + 1))
	for i in count:
		var row := i / grid.x
		var in_row := mini(grid.x, count - row * grid.x)
		var x0 := area.get_center().x - (float(in_row) * (bay.x + air.x) - air.x) * 0.5
		var center := Vector2(x0 + float(i - row * grid.x) * (bay.x + air.x) + bay.x * 0.5,
			area.position.y + air.y + float(row) * (bay.y + air.y) + bay.y * 0.5)
		var rect := Rect2(center - bay * 0.5, bay)
		var seat_rect: Rect2
		var chip_rect: Rect2
		if vertical:
			seat_rect = Rect2(Vector2(center.x - seat.x * 0.5, rect.position.y + pad), seat)
			chip_rect = Rect2(Vector2(center.x - chip.x * 0.5, rect.end.y - pad - chip.y), chip)
		else:
			seat_rect = Rect2(Vector2(rect.position.x + pad, center.y - seat.y * 0.5), seat)
			chip_rect = Rect2(Vector2(rect.end.x - pad - chip.x, center.y - chip.y * 0.5), chip)
		(out["bays"] as Array).append(rect)
		(out["seats"] as Array).append(seat_rect)
		(out["chips"] as Array).append(chip_rect)
		(out["nets"] as Array).append(chip_rect.grow(-rim))
	return out

static func _bay_cell(avail: Vector2, seat_fits: bool) -> float:
	if not seat_fits or avail.x <= 0.0 or avail.y <= 0.0:
		return 0.0
	var span := DieNetView.net_size(1.0)
	return minf(avail.x / span.x, avail.y / span.y)

# --- Die TEILE (Fenster-Pixel) --------------------------------------------------------

## Der Sitz eines Körpers: Würfel im Quadrat, Karte in ihrer Mulde.
func seat_size() -> Vector2:
	if mode() == MODE_CARDS:
		return item_px * CARD_ROOM
	return Vector2.ONE * item_px.y * SEAT_EDGES

## Die festen Felder im hohen Format des Hubs: oben der Kopf (Name, Zähler, Energie, rechts
## der Wurfplatz des Glückswürfels), unten der Fuß (Display, Tasten bzw. Würfel-Karte),
## dazwischen die Buchten-Fläche.
func _frame_rects() -> Dictionary:
	var u := _unit()
	var f := u * FRAME_UNITS
	var g := u * GAP_UNITS
	var inner_w := maxf(size.x - f * 2.0, u)
	var luck := maxf(luck_side, 0.0)
	var head_h := maxf(u * HEAD_UNITS, luck + g)
	var head := Rect2(Vector2(f, f), Vector2(inner_w, head_h))
	var luck_rect := Rect2(Vector2(head.end.x - luck, head.position.y + (head_h - luck) * 0.5),
		Vector2(luck, luck))
	var text_w := maxf(luck_rect.position.x - (g if luck > 0.0 else 0.0) - head.position.x, u)
	var line_h := (head_h - g) * 0.5
	var count_y := head.position.y + line_h + g
	var out := {
		"frame": Rect2(Vector2.ZERO, size),
		"head": head,
		"plate_name": Rect2(head.position, Vector2(text_w, line_h)),
	}
	if luck > 0.0:
		out["luck"] = luck_rect
	if mode() == MODE_CARDS:
		var energy_w := text_w * ENERGY_SHARE
		out["plate_count"] = Rect2(Vector2(head.position.x, count_y),
			Vector2(text_w - energy_w - g, line_h))
		out["plate_energy"] = Rect2(Vector2(head.position.x + text_w - energy_w, count_y),
			Vector2(energy_w, line_h))
	else:
		out["plate_count"] = Rect2(Vector2(head.position.x, count_y), Vector2(text_w, line_h))
	var foot_h := minf(u * (CARD_FOOT_UNITS if mode() == MODE_CARDS else FOOT_UNITS), size.y * 0.4)
	var foot := Rect2(Vector2(f, size.y - f - foot_h), Vector2(inner_w, foot_h))
	if block_mode():
		var card_w := (inner_w - g) * BLOCK_CARD_SHARE
		out["info"] = Rect2(foot.position, Vector2(inner_w - card_w - g, foot_h))
		out["card"] = Rect2(Vector2(foot.end.x - card_w, foot.position.y), Vector2(card_w, foot_h))
	else:
		var key_w := minf(u * KEY_COLUMN_UNITS, inner_w * 0.45)
		var keys := 2 if mode() == MODE_CARDS else 1
		var key_h := minf(u * KEY_UNITS, (foot_h - g) * 0.5)
		var y0 := foot.position.y + (foot_h - key_h * float(keys) - g * float(keys - 1)) * 0.5
		out["info"] = Rect2(foot.position, Vector2(inner_w - key_w - g, foot_h))
		for k in keys:
			out["key%d" % k] = Rect2(Vector2(foot.end.x - key_w, y0 + float(k) * (key_h + g)),
				Vector2(key_w, key_h))
	var top := head.end.y + g
	out["area"] = Rect2(Vector2(f, top), Vector2(inner_w, maxf(foot.position.y - g - top, u)))
	return out

## Die Buchten (gerechnet, solange das Fenster mißt): EINE Rechnung für Öffnung und Block.
func _bays() -> Dictionary:
	return bay_layout(_frame_rects()["area"], seat_size(), _count(), _unit(),
		_unit() * CELL_CAP_UNITS)

## Die Namen aller Teile.
func part_names() -> Array[String]:
	var out: Array[String] = ["frame", "plate_name", "plate_count", "info"]
	out.append("card" if block_mode() else "key0")
	if mode() == MODE_CARDS:
		out.append_array(["plate_energy", "key1"] as Array[String])
	if luck_side > 0.0:
		out.append("luck")
	for i in _count():
		out.append_array(["bay%d" % i, "seat%d" % i, "chip%d" % i] as Array[String])
	return out

## Ein Teil in Fenster-Pixeln (Rect2() = gibt es nicht).
func part_rect(part: String) -> Rect2:
	var frame := _frame_rects()
	if frame.has(part) and part != "area" and part != "head":
		return frame[part]
	for prefix: String in ["bay", "seat", "chip"]:
		if part.begins_with(prefix) and part.substr(prefix.length()).is_valid_int():
			var i := int(part.substr(prefix.length()))
			var list: Array = _layout_bays()[prefix + "s"]
			return list[i] if i >= 0 and i < list.size() else Rect2()
	return Rect2()

## Der WURFPLATZ des Glückswürfels im Kopf, in Display-Pixeln (Rect2() = keiner gemeldet).
func luck_px() -> Rect2:
	var rect := part_rect("luck")
	return Rect2(global_position + rect.position, rect.size) if rect.size.x > 0.0 else Rect2()

func _layout_bays() -> Dictionary:
	if _layout.is_empty():
		_layout = _bays()
	return _layout

func bay_rect(index: int) -> Rect2:
	return part_rect("bay%d" % index)

## Der Sitz einer Option (Fenster-Pixel) - dort liegt ihr Körper.
func slot_rect(index: int, _count_unused := 0) -> Rect2:
	return part_rect("seat%d" % index)

## Das Netz im Chip einer Bucht (Fenster-Pixel).
func net_rect(index: int, _count_unused := 0) -> Rect2:
	var nets: Array = _layout_bays()["nets"]
	if index < 0 or index >= nets.size():
		return Rect2()
	var cell := net_cell()
	return Rect2(DieViewDress.net_origin(nets[index], cell), DieNetView.net_size(cell))

## Die EINE Netz-Zelle der Auslage.
func net_cell(_count_unused := 0) -> float:
	return float(_layout_bays()["cell"])

## Die Fenster des Chips einer Bucht (Fenster-Pixel): bei Würfeln die Ecke der Seele und
## die sechs Seiten, bei Karten die sechs Seiten.
func chip_holes(index: int) -> Array[Rect2]:
	var net := net_rect(index)
	if net.size.x <= 0.0:
		return [] as Array[Rect2]
	var holes := DieViewDress.net_holes(net.position, net_cell())
	if mode() == MODE_CARDS:
		holes.remove_at(0)
	return holes

## Spalten und Reihen der Buchten, wie die Rechnung sie gewählt hat.
func bay_grid() -> Vector2i:
	return _layout_bays()["grid"]

## Alle Teile in Display-Pixeln samt Fenstern der Chips - die Bauregel des Körpers.
func parts_px() -> Dictionary:
	var out := {}
	for part in part_names():
		var rect := part_rect(part)
		if rect.size.x > 0.0:
			out[part] = Rect2(global_position + rect.position, rect.size)
	var holes := []
	for i in _count():
		var list: Array[Rect2] = []
		for hole in chip_holes(i):
			list.append(Rect2(global_position + hole.position, hole.size))
		holes.append(list)
	out["holes"] = holes
	out["mode"] = mode()
	if mode() == MODE_CARDS:
		var ranks := []
		for option: Variant in choice.options:
			ranks.append(Pack.shelf_rank(option as Pack) if option is Pack else 0)
		out["ranks"] = ranks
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

## Die SITZE der Würfel als Löcher in der Anzeige (Display-Pixel); Karten liegen auf.
func sunk_seats_px() -> Array[Rect2]:
	var out: Array[Rect2] = []
	if mode() == MODE_CARDS or mode() == MODE_NONE:
		return out
	for i in _count():
		var seat := slot_rect(i)
		out.append(Rect2(global_position + seat.position, seat.size))
	return out

## Die Fläche der Buchten (Fenster-Pixel).
func lineup_area() -> Rect2:
	return _frame_rects()["area"]

func lineup_area_px() -> Rect2:
	var area := lineup_area()
	return Rect2(global_position + area.position, area.size)

## Wo die Hülle eines Karten-Pakets aufgeht: über der Mitte der Buchten.
func hull_seat_px() -> Vector2:
	return global_position + lineup_area().get_center()

## Die MITTEN der Sitze in Display-Pixeln - dort stellt scene_root die Körper hin.
func slot_centers() -> Array[Vector2]:
	var out: Array[Vector2] = []
	for i in _count():
		out.append(global_position + slot_rect(i).get_center())
	return out

# --- Öffnen und Schließen ---------------------------------------------------------

## Baut die Auslage für ein Paket. counted = der Zähler steht schon (Neuaufbau nach dem
## Neumischen, Wiedereintritt).
func open(open_choice: PackChoice, footprint: Vector2, cost: int, have_energy: int,
		counted := false, die_up_face := -1) -> void:
	choice = open_choice
	_block.clear()
	_block_number = 0
	item_px = footprint
	reshuffle_cost = cost
	energy = have_energy
	up_face = die_up_face
	_selected.clear()
	_assign.clear()
	_assign_label.clear()
	_armed = -1
	_counted = counted
	_counting = false
	_stage = STAGE_LAUNCH if lineup() and not counted else STAGE_PICK
	_build()
	visible = true

## Die BLOCK-ANSICHT: die Würfel eines Blocks (null = leerer Sitz).
func open_block(dice: Array, number: int, footprint: Vector2) -> void:
	choice = null
	_block = dice.duplicate()
	_block_number = maxi(number, 1)
	item_px = footprint
	_selected.clear()
	_assign.clear()
	_assign_label.clear()
	_armed = -1
	_counted = true
	_counting = false
	_stage = STAGE_PICK
	_hover_digit = -1
	_block_pick = -1
	_build()
	visible = true

func block_dice() -> Array:
	return _block.duplicate()

## Ein Würfel des Blocks wurde getauscht: seine Bucht zeigt den neuen, die Wahl bleibt.
func replace_block_die(index: int, die: DieDefinition) -> void:
	if not block_mode() or index < 0 or index >= _block.size():
		return
	_block[index] = die
	_build()
	_write_digit_marks()

## Der zum Vergleich gewählte Würfel (-1 = keiner).
func block_pick() -> int:
	return _block_pick

func picked_block_die() -> DieDefinition:
	if _block_pick < 0 or _block_pick >= _block.size():
		return null
	return _block[_block_pick] as DieDefinition

## Wählt einen Würfel des Blocks zum Vergleich (derselbe oder -1 wählt ab).
func set_block_pick(index: int) -> void:
	if not block_mode():
		return
	if index >= _block.size() or (index >= 0 and _block[index] == null):
		index = -1
	if index == _block_pick:
		return
	var was := _block_pick
	_block_pick = index
	pick_toggled.emit(index if index >= 0 else was, index >= 0)
	_refresh_info()

func close() -> void:
	choice = null
	_block.clear()
	_block_number = 0
	_block_pick = -1
	_counted = false
	_counting = false
	_selected.clear()
	_assign.clear()
	_assign_label.clear()
	_armed = -1
	held_option = -1
	_build()

func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_layout = {}
		if mode() != MODE_NONE:
			_build()

## Der Schirm: Schilder, Display-Grund, je Bucht Grund und Saum im Zustand, Chip-Grund und
## (Karten) der Mulden-Grund. Die Würfel-Sitze sind Löcher - was darauf fiele, fehlt.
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
	if not slots_shown():
		return
	var states: Array = body_state()["bays"]
	for i in _count():
		var spec: Dictionary = states[i]
		var state := String(spec["state"])
		var tint: Color = spec["tint"]
		var rim := AuslageBody.edge_color(state, tint).lightened(0.15) if state != "idle" \
			else (Color(tint, 1.0).darkened(0.35) if tint.a > 0.0 else BAY_RIM_IDLE)
		var ground := BAY_GROUND
		match state:
			"picked":
				ground = BAY_GROUND.lerp(Color(AuslageBody.EDGE_PICKED, 0.92), 0.14)
			"assigned":
				ground = BAY_GROUND.lerp(Color(AuslageBody.EDGE_ASSIGNED, 0.92), 0.1)
			"spent", "empty":
				ground = BAY_GROUND.darkened(0.4)
		var wide := state == "picked" or state == "hover" or state == "assigned"
		draw_style_box(_box(ground, rim, u * (0.35 if wide else 0.18), u * 0.8), bay_rect(i))
		draw_rect(part_rect("chip%d" % i), CHIP_GROUND)
		if mode() == MODE_CARDS:
			var seat := slot_rect(i)
			draw_rect(seat, SEAT_GROUND)
			draw_rect(seat, Color(rim, 0.6), false, maxf(1.0, u * 0.12))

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
	_nets.clear()
	_marks.clear()
	_hovered = -1
	_hover_face = NO_FACE
	_hover_key = -1
	_info_host = null
	_info_key = ""
	_info_shown = null
	_card_host = null
	_card_key = ""
	_card_shown = null
	_summary_pad = null
	_hover_row = -1
	_candidate_net = null
	_candidate_key = ""
	_layout = {}
	queue_redraw()
	if mode() == MODE_NONE:
		return
	_net_cell = net_cell()
	var count := _count()
	# Ein Klick ins Leere überspringt die Enthüllung.
	var skip := _invisible_button("Skip")
	skip.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	skip.pressed.connect(skip_count)
	add_child(skip)
	for i in count:
		var net := _net_for(i)
		if net != null:
			net.name = "Netz%d" % i
			net.position = net_rect(i).position
			net.visible = mode() != MODE_DICE or _stage >= STAGE_LINEUP
			if mode() == MODE_CARDS:
				net.visible = _counting or _counted
			add_child(net)
		_nets.append(net if net != null else Control.new())
		var marks := Control.new()
		marks.name = "Marken%d" % i
		marks.mouse_filter = Control.MOUSE_FILTER_IGNORE
		marks.position = net_rect(i).position
		add_child(marks)
		_marks.append(marks)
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
	if block_mode():
		var card_rect: Rect2 = _frame_rects()["card"]
		_card_host = Control.new()
		_card_host.name = "Wuerfelkarte"
		_card_host.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_card_host.position = card_rect.position
		_card_host.size = card_rect.size
		_card_host.clip_contents = true
		add_child(_card_host)
		# Die Zusammenfassung nimmt den Zeiger selbst: ihre Spalten heben die Seiten hervor.
		_summary_pad = Control.new()
		_summary_pad.name = "Zusammenfassung"
		_summary_pad.mouse_filter = Control.MOUSE_FILTER_PASS
		_summary_pad.position = info.position
		_summary_pad.size = info.size
		_summary_pad.gui_input.connect(_on_summary_input)
		_summary_pad.mouse_exited.connect(func() -> void:
			_hover_row = -1
			_set_hover_digit(-1)
			_write_summary())
		add_child(_summary_pad)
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
		var label := CasinoStyle.label("", int(rect.size.y * 0.8), color,
			HORIZONTAL_ALIGNMENT_LEFT if plate != "plate_energy" else HORIZONTAL_ALIGNMENT_RIGHT)
		label.name = "Schild_" + plate
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		label.clip_text = true
		label.position = rect.position + Vector2(_unit() * 0.8, 0.0)
		label.size = rect.size - Vector2(_unit() * 1.6, 0.0)
		add_child(label)
		_plates[plate] = label
	for k in (0 if block_mode() else (2 if mode() == MODE_CARDS else 1)):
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

## Das Netz einer Bucht: der Würfel bzw. das Prägenetz der Karte.
func _net_for(index: int) -> Control:
	var cell := _net_cell
	if cell <= 0.0:
		return null
	if block_mode():
		var def := _block[index] as DieDefinition if index < _block.size() else null
		return DieNetView.build(def, -1, cell) if def != null else WorkshopView.empty_net_cross(cell)
	var option: Variant = choice.options[index]
	if option is DieDefinition:
		return DieNetView.build(option as DieDefinition, up_face, cell)
	var pack := option as Pack
	if pack == null or pack.stamp_net.is_empty():
		return WorkshopView.empty_net_cross(cell)
	return PressNetView.stamp_net(pack.stamp_net, cell, PackDrawerView.pack_tint(pack))

# --- ZUORDNEN (Würfel-Pakete) -------------------------------------------------------

func assigning() -> bool:
	return lineup()

func assignments() -> Dictionary:
	return _assign.duplicate()

func assigned_count() -> int:
	return _assign.size()

func assignment_of(option: int) -> int:
	return int(_assign.get(option, -1))

func assignment_label(option: int) -> String:
	return String(_assign_label.get(option, ""))

func option_on_seat(seat: int) -> int:
	for key in _assign:
		if int(_assign[key]) == seat:
			return int(key)
	return -1

## Setzt eine Option auf einen Platz. Ein belegter Platz schickt seine Option zurück; mehr
## als K Zuordnungen gibt es nicht (false = nichts geändert).
func assign(option: int, seat: int, label: String) -> bool:
	if not assigning() or option < 0 or option >= choice.option_count() or seat < 0:
		return false
	var held := option_on_seat(seat)
	if held == option:
		_armed = -1
		_refresh()
		return true
	var count := _assign.size() - (1 if held >= 0 else 0)
	if not _assign.has(option) and count >= choice.picks:
		return false
	if held >= 0:
		_assign.erase(held)
		_assign_label.erase(held)
	_assign[option] = seat
	_assign_label[option] = label
	_armed = -1
	pick_toggled.emit(option, true)
	_refresh()
	return true

func unassign(option: int) -> void:
	if not _assign.has(option):
		return
	_assign.erase(option)
	_assign_label.erase(option)
	pick_toggled.emit(option, false)
	_refresh()

## Getippt wählt aus: die Option trägt Gold, bis ein Vorrats-Würfel sie nimmt.
func arm(option: int) -> void:
	if not assigning() or option < -1 or option >= choice.option_count():
		return
	_armed = -1 if option == _armed else option
	_refresh()

func armed_index() -> int:
	return _armed

func selected_indices() -> Array[int]:
	if assigning():
		var out: Array[int] = []
		for key in _assign:
			out.append(int(key))
		out.sort()
		return out
	return _selected.duplicate()

## Die Option, deren Bucht unter einem Display-Pixel liegt (-1 = keine).
func option_at_px(pixel: Vector2) -> int:
	if choice == null or not slots_shown():
		return -1
	var local := pixel - global_position
	for i in choice.option_count():
		if bay_rect(i).has_point(local):
			return i
	return -1

## Wie viele Karten der Sorte einer Option das Magazin schon hält („" = unbekannt).
func magazin_line(index: int) -> String:
	var column := option_shelf_column(index)
	if column < 0 or column >= magazin_counts.size():
		return ""
	return "Im Magazin: %d dieser Sorte" % int(magazin_counts[column])

## Die Magazin-Spalte einer Karten-Option (ihre Sorte, -1 = keine Karte).
func option_shelf_column(index: int) -> int:
	if choice == null or index < 0 or index >= choice.option_count():
		return -1
	var option: Variant = choice.options[index]
	return Pack.shelf_rank(option as Pack) if option is Pack else -1

func choosing() -> bool:
	return visible and _counted and choice != null

# --- Der ZÄHLER und der GLÜCKSWÜRFEL --------------------------------------------

## Die Optionen liegen: jetzt rollt der Glückswürfel. Dabei gehen die Netze auf.
func await_roll() -> void:
	if choice == null or _counted:
		return
	if lineup():
		_stage = STAGE_ROLL
	for i in _nets.size():
		reveal_net(i)
	_counting = true
	_refresh()

func awaiting_roll() -> bool:
	return choice != null and _counting and not _counted

## Der Glückswürfel liegt: das Fenster nennt die Wahlen (Endzustand, idempotent).
func die_landed() -> void:
	if choice == null or _counted:
		return
	for i in _nets.size():
		_show_net_hard(i)
	if lineup():
		_finish_opening()
	else:
		_counting = false
		_counted = true
		_refresh()

## Ein Klick: der rollende Glückswürfel soll liegen (das führt scene_root).
func skip_count() -> void:
	if _counted or choice == null or lineup():
		return
	roll_skip_requested.emit()

# --- Die BÜHNE der Würfel-Pakete --------------------------------------------------

func stage() -> int:
	return _stage

## Buchten gibt es erst ab der Aufstellung - beim Auswurf soll niemand mitzählen.
func slots_shown() -> bool:
	return not lineup() or _stage >= STAGE_LINEUP

func show_lineup() -> void:
	if not lineup() or _stage != STAGE_LAUNCH:
		return
	_stage = STAGE_LINEUP
	for i in _nets.size():
		reveal_net(i)
	_refresh()

## Ein Netz geht auf.
func reveal_net(index: int) -> void:
	if index < 0 or index >= _nets.size() or _nets[index].visible:
		return
	var net := _nets[index]
	net.visible = true
	net.pivot_offset = net.size * 0.5
	net.scale = Vector2.ONE * 0.4
	net.modulate.a = 0.0
	var pop := net.create_tween().set_parallel(true)
	pop.tween_property(net, "scale", Vector2.ONE, NET_POP_TIME) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	pop.tween_property(net, "modulate:a", 1.0, NET_POP_TIME * 0.6)
	net.set_meta("pop", pop)

func net_shown(index: int) -> bool:
	return index >= 0 and index < _nets.size() and _nets[index].visible

func _show_net_hard(index: int) -> void:
	if index < 0 or index >= _nets.size():
		return
	var net := _nets[index]
	var pop: Variant = net.get_meta("pop") if net.has_meta("pop") else null
	if pop is Tween and (pop as Tween).is_valid():
		(pop as Tween).kill()
	net.visible = true
	net.scale = Vector2.ONE
	net.modulate.a = 1.0

func _finish_opening() -> void:
	_stage = STAGE_PICK
	_counting = false
	_counted = true
	_refresh()
	opening_finished.emit()

## Endzustand zuerst: jedes Netz steht, die Zahl der Wahlen auch.
func skip_to_pick() -> void:
	if choice == null or not lineup() or _stage == STAGE_PICK:
		return
	for i in _nets.size():
		_show_net_hard(i)
	_finish_opening()

# --- Wählen -----------------------------------------------------------------------

func _on_slot_pressed(index: int) -> void:
	if block_mode():
		if index < _block.size() and _block[index] != null:
			set_block_pick(-1 if index == _block_pick else index)
		return
	if not _counted:
		skip_count()
		return
	if assigning():
		arm(index)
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
	_refresh()

func _on_key_pressed(key: int) -> void:
	if key == 1:
		if choosing() and reshuffle_cost >= 0 and energy >= reshuffle_cost:
			reshuffle_requested.emit()
		return
	_on_take_pressed()

func _on_take_pressed() -> void:
	if not choosing():
		skip_count()
		return
	confirmed.emit(selected_indices())

func _on_slot_hover(index: int, inside: bool) -> void:
	if inside:
		_hovered = index
	elif _hovered == index:
		_hovered = -1
		_hover_face = NO_FACE
	_refresh_info()

## Über dem Netz nennt die Zelle unter dem Zeiger sich selbst.
func _on_slot_input(event: InputEvent, index: int) -> void:
	var motion := event as InputEventMouseMotion
	if motion == null or index >= _slots.size():
		return
	var face := net_face_at(index, _slots[index].position + motion.position)
	if face != _hover_face:
		_hover_face = face
		_refresh_info()

## Die Netz-Zelle unter einem Fenster-Pixel (NO_FACE = keine, auch bei verdecktem Netz).
func net_face_at(index: int, local: Vector2) -> int:
	if not net_shown(index):
		return NO_FACE
	var rect := net_rect(index)
	if not rect.has_point(local):
		return NO_FACE
	var face := DieNetView.face_at(local - rect.position, net_cell())
	return face if face >= 0 or face == DieNetView.EDGE else NO_FACE

func hover_face() -> int:
	return _hover_face

# --- Die BLOCK-ZUSAMMENFASSUNG ----------------------------------------------------

func _on_summary_input(event: InputEvent) -> void:
	var motion := event as InputEventMouseMotion
	if motion == null:
		return
	var summary := _info_shown as BlockSummaryView
	var row := summary.row_at(motion.position) if summary != null else -1
	if row != _hover_row:
		_hover_row = row
		_write_summary()
	_set_hover_digit(summary.digit_at(motion.position) if summary != null else -1)

## Die überfahrene Ziffer der Zusammenfassung (-1 = keine): passende Seiten in allen Netzen
## hell gerahmt, die übrigen gedimmt.
func hover_digit() -> int:
	return _hover_digit

func set_hover_digit(digit: int) -> void:
	_set_hover_digit(digit)

func _set_hover_digit(digit: int) -> void:
	if digit == _hover_digit:
		return
	_hover_digit = digit
	_write_digit_marks()
	_write_summary()

func _write_digit_marks() -> void:
	var cell := net_cell()
	for i in _marks.size():
		var host := _marks[i]
		for child in host.get_children():
			host.remove_child(child)
			child.queue_free()
		var def := _block[i] as DieDefinition if block_mode() and i < _block.size() else null
		if def != null and i == _block_pick and swap_candidate() != null:
			def = swap_candidate()
		if _hover_digit < 0 or def == null:
			continue
		for face in def.faces.size():
			var at := DieNetView.cell_position(face, cell)
			if absi(def.faces[face]) % 10 == _hover_digit:
				var rim := Panel.new()
				rim.name = "Treffer%d" % face
				rim.mouse_filter = Control.MOUSE_FILTER_IGNORE
				var box := StyleBoxFlat.new()
				box.bg_color = Color(0, 0, 0, 0)
				box.border_color = DIGIT_RIM
				box.set_border_width_all(maxi(2, int(cell * 0.07)))
				box.set_corner_radius_all(int(cell * 0.08))
				rim.add_theme_stylebox_override("panel", box)
				rim.position = at
				rim.size = Vector2.ONE * cell
				host.add_child(rim)
			else:
				var dim := ColorRect.new()
				dim.name = "Dimm%d" % face
				dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
				dim.color = DIGIT_DIM
				dim.position = at
				dim.size = Vector2.ONE * cell
				host.add_child(dim)

## Wie viele Seiten in einer Bucht hervorgehoben bzw. gedimmt sind (prüfbar).
func digit_marks(index: int) -> Vector2i:
	if index < 0 or index >= _marks.size():
		return Vector2i.ZERO
	var out := Vector2i.ZERO
	for child in _marks[index].get_children():
		if child.is_queued_for_deletion():
			continue
		if child is Panel:
			out.x += 1
		else:
			out.y += 1
	return out

# --- Die AUSKUNFT -----------------------------------------------------------------

## Je Bild von scene_root: der überfahrene bzw. angeheftete VORRATS-Würfel (null = keiner).
## Er hat nirgends ein Netz - er spricht im Auskunft-Display.
func set_pool_die(die: DieDefinition, pool_index := -1, block: Array = []) -> void:
	if die == _pool_die and pool_index == _pool_index and block == _pool_block:
		return
	_pool_die = die
	_pool_index = pool_index if die != null else -1
	_pool_block = block.duplicate() if die != null else []
	_refresh_info()

## VERGLEICH: die Option, die der überfahrene Vorrats-Würfel bekäme - die gezogene, sonst die
## angetippte, sonst die schon auf ihn gesetzte (-1 = kein Vergleich).
func compare_option() -> int:
	if mode() != MODE_DICE or not assigning() or _pool_die == null or _hovered >= 0:
		return -1
	if held_option >= 0 and held_option < choice.option_count():
		return held_option
	if _armed >= 0:
		return _armed
	return option_on_seat(_pool_index) if _pool_index >= 0 else -1

func compare_die() -> DieDefinition:
	var option := compare_option()
	if option < 0 or not (choice.options[option] is DieDefinition):
		return null
	return choice.options[option] as DieDefinition

## Der Sitz des überfahrenen Würfels in seinem Block (-1 = unbekannt).
func compare_seat() -> int:
	if _pool_index < 0 or _pool_block.is_empty():
		return -1
	var seat := _pool_index % GameRun.BLOCK_SIZE
	return seat if seat < _pool_block.size() and _pool_block[seat] == _pool_die else -1

func pool_die() -> DieDefinition:
	return _pool_die

## Der Würfel, über den das Display gerade spricht (null = keiner), und seine Seite.
func info_die() -> DieDefinition:
	if mode() == MODE_NONE:
		return null
	if _hovered >= 0 and _hovered < _count():
		var item: Variant = _block[_hovered] if block_mode() else choice.options[_hovered]
		if item is DieDefinition:
			return item as DieDefinition
	if (mode() == MODE_DICE or block_mode()) and _pool_die != null:
		return _pool_die
	return null

func info_face() -> int:
	return _hover_face if _hover_face >= 0 and info_die() != null and _hovered >= 0 else -1

## Was im Display steht (prüfbar): die Zusammenfassung, eine Würfel- bzw. Seiten-Karte oder Text.
func info_view() -> Control:
	return _info_shown

## BLOCK: was die Würfel-Karte rechts zeigt (null = nichts).
func card_view() -> Control:
	return _card_shown

## BLOCK: der Kandidat aus dem Vorrat - der überfahrene Vorrats-Würfel, solange der Zeiger
## keinen Würfel des Blocks hält.
func block_candidate() -> DieDefinition:
	if not block_mode() or (_hovered >= 0 and _hovered < _block.size()):
		return null
	return _pool_die

## BLOCK: der Kandidat, der den gewählten Würfel zur Probe ersetzt (null ohne Wahl).
func swap_candidate() -> DieDefinition:
	return block_candidate() if picked_block_die() != null else null

## Die Zeile des gewählten Würfels bleibt golden; der überfahrene Sitz (Bucht oder Zeile der
## Zusammenfassung) bekommt den hellen Rahmen.
func _write_summary() -> void:
	if not (_info_shown is BlockSummaryView):
		return
	queue_redraw()
	var row := _hovered if _hovered >= 0 and _hovered < _block.size() else _hover_row
	(_info_shown as BlockSummaryView).show_block(_block, _hover_digit, _block_pick,
		block_candidate(), row)

## BLOCK: das Netz des Kandidaten liegt grün gerahmt über dem Netz des gewählten Würfels.
func _write_candidate_net() -> void:
	var die := swap_candidate()
	var key := "%d|%d" % [_block_pick, die.get_instance_id()] if die != null else ""
	if key == _candidate_key:
		return
	_candidate_key = key
	if _candidate_net != null and is_instance_valid(_candidate_net):
		remove_child(_candidate_net)
		_candidate_net.queue_free()
	_candidate_net = null
	for i in _nets.size():
		_nets[i].visible = die == null or i != _block_pick
	if die != null and _block_pick < _nets.size() and _net_cell > 0.0:
		var rect := net_rect(_block_pick)
		var host := Control.new()
		host.name = "Kandidat"
		host.mouse_filter = Control.MOUSE_FILTER_IGNORE
		host.position = rect.position
		host.add_child(DieNetView.build(die, -1, _net_cell))
		# Der Saum liegt IN jeder Zelle: zwischen den Zellen deckt der Chip-Körper.
		for face in die.faces.size():
			var rim := Panel.new()
			rim.name = "Rahmen%d" % face
			rim.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var box := StyleBoxFlat.new()
			box.bg_color = Color(0, 0, 0, 0)
			box.border_color = BlockSummaryView.CANDIDATE
			box.set_border_width_all(maxi(2, int(_net_cell * 0.09)))
			box.set_corner_radius_all(int(_net_cell * 0.08))
			rim.add_theme_stylebox_override("panel", box)
			rim.position = DieNetView.cell_position(face, _net_cell)
			rim.size = Vector2.ONE * _net_cell
			host.add_child(rim)
		add_child(host)
		# Unter die Buchten-Knöpfe: der Zeiger gehört weiter der Bucht.
		move_child(host, _nets[_block_pick].get_index() + 1)
		_candidate_net = host
	if _hover_digit >= 0:
		_write_digit_marks()

## Das Netz des Kandidaten, solange es steht (prüfbar).
func candidate_net() -> Control:
	return _candidate_net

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
	if block_mode():
		_refresh_block_info()
		return
	var die := info_die()
	var face := info_face()
	var fresh := compare_die()
	var text := ""
	var key := ""
	if fresh != null:
		key = "cmp|%s|%s|%d|%s" % [_die_key(die, -1), _die_key(fresh, -1), compare_seat(),
			str(_pool_block.map(func(d: Variant) -> int:
				return d.get_instance_id() if d != null else 0))]
	elif die != null:
		key = _die_key(die, face)
	else:
		var panel := _idle_panel()
		text = "\n".join(PackedStringArray([String(panel["title"])] + Array(panel["lines"])))
		key = "text|" + text
	if key == _info_key:
		return
	_info_key = key
	for child in _info_host.get_children():
		_info_host.remove_child(child)
		child.queue_free()
	var rect := Rect2(Vector2.ZERO, _info_host.size)
	if fresh != null:
		_info_shown = _build_compare(_info_host, die, fresh)
	elif die != null:
		_info_shown = _build_card(_info_host, die, face)
	else:
		var tafel := _build_tafel(_idle_panel(), rect)
		_info_host.add_child(tafel)
		_info_shown = tafel

func _die_key(die: DieDefinition, face: int) -> String:
	return "die|%d|%s|%d" % [die.get_instance_id(),
		str(DeckGlassView.pool_signature([die] as Array[DieDefinition])), face]

## Eine Würfel- bzw. Seiten-Karte mittig im Wirt.
func _build_card(host: Control, die: DieDefinition, face: int) -> Control:
	var card: FaceCardView = FaceCardView.new() if face >= 0 else DieCardView.new()
	card.name = "Seite" if face >= 0 else "Wuerfel"
	var room := Rect2(Vector2.ZERO, host.size).grow(-_unit() * 0.6)
	var card_size := room.size
	card_size.y = minf(card_size.y, card_size.x / CARD_ASPECT)
	card.position = room.position + (room.size - card_size) * 0.5
	card.size = card_size
	host.add_child(card)
	if face >= 0:
		card.show_face(die, face)
	else:
		(card as DieCardView).show_die(die)
	return card

## VERGLEICH: links die Würfel-Karte beider Würfel übereinander (Gold = jetzt, Grün = neu),
## rechts die Matrix seines Blocks, in dem der neue den alten zur Probe ersetzt.
func _build_compare(host: Control, old_die: DieDefinition, fresh: DieDefinition) -> Control:
	var both := Control.new()
	both.name = "Vergleich"
	both.mouse_filter = Control.MOUSE_FILTER_IGNORE
	both.size = host.size
	host.add_child(both)
	var room := Rect2(Vector2.ZERO, host.size).grow(-_unit() * 0.6)
	var seat := compare_seat()
	var card_w := room.size.x * (COMPARE_CARD_SHARE if seat >= 0 else 1.0)
	var card := DieCardView.new()
	card.name = "Wuerfel"
	var card_size := Vector2(card_w, minf(room.size.y, card_w / CARD_ASPECT))
	card.position = room.position + Vector2(0.0, (room.size.y - card_size.y) * 0.5)
	card.size = card_size
	both.add_child(card)
	card.show_compare(old_die, fresh)
	if seat >= 0:
		var gap := _unit() * 0.8
		var summary := BlockSummaryView.new()
		summary.name = "Block"
		summary.position = room.position + Vector2(card_w + gap, 0.0)
		summary.size = Vector2(room.size.x - card_w - gap, room.size.y)
		both.add_child(summary)
		summary.show_block(_pool_block, -1, seat, fresh)
	return both

## BLOCK: links steht immer die Zusammenfassung (mit Wahl und Kandidat), rechts die Karte des
## Würfels unter dem Zeiger - sonst die des gewählten, sonst ein Hinweis.
func _refresh_block_info() -> void:
	if not (_info_shown is BlockSummaryView):
		for child in _info_host.get_children():
			_info_host.remove_child(child)
			child.queue_free()
		var summary := BlockSummaryView.new()
		summary.name = "Block"
		summary.size = _info_host.size
		_info_host.add_child(summary)
		_info_shown = summary
		_info_key = "block"
	_write_summary()
	_write_candidate_net()
	if _card_host == null or not is_instance_valid(_card_host):
		return
	var die := info_die()
	var face := info_face()
	if die == null:
		die = picked_block_die()
		face = -1
	var key := _die_key(die, face) if die != null else "hint"
	if key == _card_key:
		return
	_card_key = key
	for child in _card_host.get_children():
		_card_host.remove_child(child)
		child.queue_free()
	if die != null:
		_card_shown = _build_card(_card_host, die, face)
		return
	var tafel := _build_tafel({"title": "Zeig auf einen Würfel.", "lines": [
		"Klick wählt einen Würfel des Blocks.", "Dann zeigt ein Vorrats-Würfel,",
		"was er brächte; sein Klick tauscht."], "color": CasinoStyle.GOLD},
		Rect2(Vector2.ZERO, _card_host.size))
	_card_host.add_child(tafel)
	_card_shown = tafel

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

## Was die Tafel ohne Würfel sagt: die überfahrene Karte, ihre Zelle oder die Ruhe.
func _idle_panel() -> Dictionary:
	var out := {"title": "", "lines": [], "color": TEXT_COLOR}
	if choice == null:
		return out
	if _hovered >= 0 and _hovered < choice.option_count() and choice.options[_hovered] is Pack:
		var pack := choice.options[_hovered] as Pack
		var info := WorkshopInfoView.pack_info(pack)
		var held := magazin_line(_hovered)
		if _hover_face >= 0 and not pack.stamp_net.is_empty():
			var hint := StampNet.cell_hint(StampNet.cell_at(pack.stamp_net, _hover_face))
			out["title"] = hint if not hint.is_empty() else "Leere Seite"
			out["lines"] = ["%s · Seite %d" % [info["title"], _hover_face + 1]]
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
		out["title"] = "Der Glückswürfel sagt, wie viele."
		out["lines"] = [pack_line()]
		return out
	if assigning():
		out["title"] = "Zieh eine Option auf einen Vorrats-Würfel."
		out["lines"] = [assign_text(), pack_line()]
		return out
	var left := choice.picks - _selected.size()
	out["title"] = "Wähle deine Karten."
	out["lines"] = ["Noch %d %s" % [left, "Wahl" if left == 1 else "Wahlen"],
		"Ungewähltes verfällt.", pack_line()]
	return out

## Das Schild: Sorte und Güte, die Zahl als eigene Ziffer dahinter - „6er“ las in der
## Disketten-Schrift wie „GER“.
func plate_name() -> String:
	if choice == null:
		return ""
	var sort := ""
	var unit := "Karten"
	if choice.pack is CardPack:
		sort = CardPack.sort_name((choice.pack as CardPack).sort)
	elif choice.pack is DicePack:
		sort = DicePack.sort_name((choice.pack as DicePack).sort)
		unit = "Würfel"
	else:
		return choice.display_name
	if choice.quality != DicePack.QUALITY_STANDARD:
		sort += " " + DicePack.quality_name(choice.quality)
	return "%s · %d %s" % [sort, choice.option_count(), unit]

## Die Paket-Zeile: Name samt Güte und ihr Glück.
func pack_line() -> String:
	if choice == null:
		return ""
	var line := choice.display_name
	var luck := DicePack.quality_luck(choice.quality)
	return line + (" · +%d Glück" % luck if luck > 0 else "")

func _refresh() -> void:
	if mode() == MODE_NONE:
		return
	for slot in _slots:
		slot.visible = slots_shown()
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

## Der Zustand einer Bucht: idle, hover, picked (Gold), assigned, spent (keine Wahl mehr),
## empty.
func bay_state(index: int) -> String:
	if block_mode():
		if index >= _block.size() or _block[index] == null:
			return "empty"
		if index == _block_pick:
			return "picked"
		return "hover" if index == _hovered or index == _hover_row else "idle"
	if choice == null or not slots_shown():
		return "idle"
	var placed := assigning() and _assign.has(index)
	var picked := _armed == index if assigning() else _selected.has(index)
	if picked:
		return "picked"
	if placed:
		return "assigned"
	var taken := _assign.size() if assigning() else _selected.size()
	if _counted and taken >= choice.picks:
		return "spent"
	return "hover" if index == _hovered else "idle"

## Die Tasten: Text (Versalien, die Schrift des Körpers), scharf, gefüllt, unter dem Zeiger.
func key_states() -> Array:
	var out := []
	if choice == null:
		return out
	var taken := _assign.size() if assigning() else _selected.size()
	var verb := "EINSETZEN" if assigning() else "NEHMEN"
	out.append({"text": "%s (%d)" % [verb, taken] if taken > 0 else "NICHTS NEHMEN",
		"enabled": _counted, "primary": true, "hovered": _hover_key == 0})
	if mode() == MODE_CARDS:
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
		if mode() == MODE_CARDS and choice.options[i] is Pack:
			tint = PackDrawerView.pack_tint(choice.options[i] as Pack)
		bays.append({"state": bay_state(i), "tint": tint})
	var name_text := ""
	var count_text := ""
	if block_mode():
		name_text = "BLOCK %d" % _block_number
		count_text = "%d WÜRFEL" % BlockCardView.die_count(_block)
	elif choice != null:
		name_text = plate_name().to_upper()
		count_text = counter_text().to_upper() if _counted else ""
	return {"mode": mode(), "name": name_text, "count": count_text,
		"energy": ("ENERGIE %d" % energy) if mode() == MODE_CARDS else "",
		"bays": bays, "keys": key_states()}

## Der Zähler: nur „Wähle K von N“ - wie viele gewählt sind, sagt die Taste.
func counter_text() -> String:
	if choice == null:
		return ""
	var text := "Wähle %d von %d" % [choice.picks, choice.option_count()]
	if choice.free_bonus > 0:
		text += " · Freie Hand +%d" % choice.free_bonus
	return text

func assign_text() -> String:
	if choice == null:
		return ""
	return "%d von %d eingesetzt" % [_assign.size(), choice.picks]

## Die Auskunft einer Option in EINER Zeile - aus den Quellen, die überall sprechen.
static func option_text(option: Variant) -> String:
	if option is Pack:
		var info := WorkshopInfoView.pack_info(option as Pack)
		return "%s · %s - %s" % [info["title"], info["sub"],
			String(info["body"]).replace("\n", " ")]
	return ""
