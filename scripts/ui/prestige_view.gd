class_name PrestigeView
extends Control
## Die PRESTIGE-Karte im TitleView: Punkte, drei Reiter (Allgemein, Stempel, Kombinationen), darunter auf jedem gleich
## Startsatz, Startkosten und Tasten. Malt und meldet nur; kaufen und speichern tut scene_root. Sätze nur unter dem Zeiger.

signal buy_requested(id: String)
signal refund_requested
signal step_requested(step: int)
signal start_set_requested(id: String)
signal start_requested
signal back_requested

## Die EINE Farbe des Prestiges: Neon-Limette, von keiner Wertung und keiner Seltenheit belegt.
const PRESTIGE_COLOR := Color(0.64, 1.12, 0.16)
const INK := Color(0.96, 0.97, 1.0)
const MUTED := Color(0.62, 0.66, 0.78)
const RIM := Color(0.3, 0.32, 0.5)
const PAGE := Color(0.04, 0.035, 0.09)
const RIM_HOVER := Color(0.55, 0.6, 0.85)

const TABS: Array[String] = [Upgrade.TAB_GENERAL, Upgrade.TAB_STAMPS, Upgrade.TAB_COMBOS]
const TAB_NAMES := {Upgrade.TAB_GENERAL: "ALLGEMEIN", Upgrade.TAB_STAMPS: "STEMPEL", Upgrade.TAB_COMBOS: "KOMBINATIONEN"}
const MAX_WORD := "MAX"
const UNSAVED_TEXT := "Das Prestige ließ sich nicht speichern."
## Dasselbe ohne Prestige.ENABLED.
const UNSAVED_PLAIN := "Der Fortschritt ließ sich nicht speichern."
const REFUND_HINT := "Gibt jede Aufwertung zurück und erstattet, was du gezahlt hast."
const ARROW := "→"

## Zeichenmaße; die Karte paßt sich als Ganzes ein.
const DRAW := Vector2(1050.0, 1231.0)
const SIDE := 44.0
const WIDE := DRAW.x - SIDE * 2.0
const HEAD := Rect2(SIDE, 20.0, WIDE, 38.0)
const POINTS := Rect2(SIDE, 56.0, WIDE, 96.0)
const POINTS_FONT := 88.0
const TAB_BAR := Rect2(SIDE, 162.0, WIDE, 64.0)
const TAB_GAP := 10.0
const BODY := Rect2(SIDE, 238.0, WIDE, 616.0)
const ROW_HIGH := 70.0
const ROW_GAP := 8.0
## Zeilen des längsten Reiters.
const ROW_COUNT := 8
const CRIT_WIDE := 164.0
const HINT := Rect2(SIDE, 860.0, WIDE, 76.0)
const SETS := Rect2(SIDE, 942.0, WIDE, 60.0)
const STEPS := Rect2(SIDE, 1010.0, WIDE, 112.0)
const FOOT := Rect2(SIDE, 1132.0, WIDE, 80.0)
const NAME_FONT := 34.0
const VALUE_FONT := 34.0
const WORD_FONT := 28.0
const SMALL_FONT := 25.0

const SPOT_STEPS := "steps"
const SPOT_REFUND := "refund"
const SPOT_SET := "set:"

## Was der Zeiger trifft: die id einer Aufwertung, SPOT_… (Startsatz: SPOT_SET + id) oder "".
var spot := ""
## Der offene Reiter; ein neuer Stand läßt ihn stehen.
var tab := Upgrade.TAB_GENERAL

var points_label: Label
var hint_label: Label
var start_button: Button
var refund_button: Button
var back_button: Button
var less_button: Button
var more_button: Button
var cost_label: Label
var bonus_label: Label
var best_label: Label
var next_cost_label: Label
var next_note_label: Label
var next_lock: Mark
var tab_buttons := {}  # Reiter -> Button (darin „Badge“)
var set_buttons := {}  # StartSet-id -> Button

var _state: Dictionary = {}
var _rows: Array[Dictionary] = []  # {panel, name, now, arrow, next, button, mark}
var _cells := {}  # Upgrade-id -> {panel, name, base, slash, mult, marks, button, mark}; am Krit value statt base bis marks
var _rows_page: Control
var _combo_page: Control
var _set_row: Control
var _next_panel: Panel
var _points_mark: Mark
var _k := 1.0
var _built := false

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE

## Baut die Karte einmalig aus der gesetzten Größe.
func layout() -> void:
	if _built or size.x < 40.0:
		return
	_built = true
	var plan := plan_of(size)
	_k = plan["k"]
	put_label(self, plan["head"], "PRESTIGE", 32.0 * _k, Color(PRESTIGE_COLOR, 0.8), HORIZONTAL_ALIGNMENT_CENTER)
	points_label = put_label(self, plan["points"], "", POINTS_FONT * _k, PRESTIGE_COLOR, HORIZONTAL_ALIGNMENT_CENTER)
	_points_mark = put_mark(self, Rect2(plan["points"].position, Vector2.ONE * 58.0 * _k), Mark.PRESTIGE, PRESTIGE_COLOR)
	for i in TABS.size():
		_build_tab(TABS[i], plan["tabs"][i])
	_rows_page = _make_page()
	for i in ROW_COUNT:
		_rows.append(_build_row(plan["rows"][i], i))
	_combo_page = _make_page()
	for id in Upgrade.ids(Upgrade.TAB_COMBOS):
		_cells[id] = _build_cell(id, plan["cells"][id])
	hint_label = put_label(self, plan["hint"], "", WORD_FONT * _k, MUTED, HORIZONTAL_ALIGNMENT_CENTER, true)
	_build_sets(plan)
	_build_steps(plan)
	back_button = put_button(self, plan["back"], "MENÜ", 30.0 * _k, CasinoStyle.PURPLE.lightened(0.3))
	back_button.pressed.connect(func() -> void: back_requested.emit())
	refund_button = put_button(self, plan["refund"], "ALLES ZURÜCKGEBEN", 27.0 * _k, HubView.STEEL)
	refund_button.pressed.connect(func() -> void: refund_requested.emit())
	start_button = put_button(self, plan["start"], "STARTEN", 42.0 * _k, CasinoStyle.GOLD, true)
	start_button.pressed.connect(func() -> void: start_requested.emit())
	_write()

## Reine Lage in eigenen Pixeln: head, points, tabs, rows (Allgemein und Stempel), cells (id -> Rechteck der Kombinationen),
## hint (samt sets, solange kein Startsatz gekauft ist: hint_tall), sets, steps (darin less, now, more, next), back, refund, start; k = Maßstab.
static func plan_of(area: Vector2) -> Dictionary:
	var k := minf(area.x / DRAW.x, area.y / DRAW.y)
	var at := (area - DRAW * k) * 0.5
	var tabs: Array[Rect2] = []
	var tab_wide := (WIDE - TAB_GAP * (TABS.size() - 1)) / TABS.size()
	for i in TABS.size():
		tabs.append(_scaled(Rect2(SIDE + (tab_wide + TAB_GAP) * i, TAB_BAR.position.y, tab_wide, TAB_BAR.size.y), at, k))
	var rows: Array[Rect2] = []
	for i in ROW_COUNT:
		rows.append(_scaled(Rect2(SIDE, BODY.position.y + (ROW_HIGH + ROW_GAP) * i, WIDE, ROW_HIGH), at, k))
	var cells := {}
	var high := (BODY.size.y - ROW_GAP * (ComboRows.ROWS - 1)) / ComboRows.ROWS
	var cell_wide := (WIDE - CRIT_WIDE - ROW_GAP * ComboRows.KEYS_PER_ROW) / ComboRows.KEYS_PER_ROW
	for row in ComboRows.ROWS:
		var y := BODY.position.y + (high + ROW_GAP) * row
		var keys := ComboRows.keys_of(row)
		for i in keys.size():
			cells[Upgrade.combo(keys[i])] = _scaled(Rect2(SIDE + (cell_wide + ROW_GAP) * i, y, cell_wide, high), at, k)
		cells[Upgrade.row_crit(row)] = _scaled(Rect2(SIDE + WIDE - CRIT_WIDE, y, CRIT_WIDE, high), at, k)
	var tall := STEPS.size.y
	return {"k": k, "head": _scaled(HEAD, at, k), "points": _scaled(POINTS, at, k), "tabs": tabs, "rows": rows, "cells": cells,
		"hint": _scaled(HINT, at, k), "hint_tall": _scaled(HINT.merge(SETS), at, k), "sets": _scaled(SETS, at, k), "steps": _scaled(STEPS, at, k),
		"less": _scaled(Rect2(STEPS.position, Vector2(80.0, tall)), at, k),
		"now": _scaled(Rect2(STEPS.position.x + 88.0, STEPS.position.y, 474.0, tall), at, k),
		"more": _scaled(Rect2(STEPS.position.x + 570.0, STEPS.position.y, 80.0, tall), at, k),
		"next": _scaled(Rect2(STEPS.position.x + 666.0, STEPS.position.y, 296.0, tall), at, k),
		"back": _scaled(Rect2(FOOT.position, Vector2(196.0, FOOT.size.y)), at, k),
		"start": _scaled(Rect2(FOOT.position.x + 210.0, FOOT.position.y, 420.0, FOOT.size.y), at, k),
		"refund": _scaled(Rect2(FOOT.position.x + 644.0, FOOT.position.y, 318.0, FOOT.size.y), at, k)}

static func _scaled(rect: Rect2, at: Vector2, k: float) -> Rect2:
	return Rect2(at + rect.position * k, rect.size * k)

func _make_page() -> Control:
	var page := Control.new()
	page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(page)
	return page

## Platz in Zeichenmaßen, auf die Karte gerechnet.
func _at(x: float, y: float, wide: float, high: float) -> Rect2:
	return Rect2(Vector2(x, y) * _k, Vector2(wide, high) * _k)

func _build_tab(id: String, box: Rect2) -> void:
	var button := put_button(self, box, TAB_NAMES[id], 28.0 * _k, PRESTIGE_COLOR)
	button.pressed.connect(func() -> void: show_tab(id))
	var badge := put_panel(button, Rect2(box.size.x - 54.0 * _k, 12.0 * _k, 42.0 * _k, 40.0 * _k), _k)
	badge.name = "Badge"
	badge.add_theme_stylebox_override("panel", CasinoStyle.flat_box(_ldr(PRESTIGE_COLOR), _ldr(PRESTIGE_COLOR), 1.0, 20.0 * _k, 0.0))
	put_label(badge, Rect2(Vector2.ZERO, badge.size), "", 26.0 * _k, CasinoStyle.INK, HORIZONTAL_ALIGNMENT_CENTER).name = "Zahl"
	tab_buttons[id] = button

func _build_row(box: Rect2, i: int) -> Dictionary:
	var panel := put_panel(_rows_page, box, _k)
	var row := {"panel": panel,
		"name": put_label(panel, _at(24.0, 0.0, 280.0, ROW_HIGH), "", NAME_FONT * _k, INK),
		"now": put_label(panel, _at(306.0, 0.0, 200.0, ROW_HIGH), "", VALUE_FONT * _k, MUTED, HORIZONTAL_ALIGNMENT_RIGHT),
		"arrow": put_label(panel, _at(510.0, 0.0, 44.0, ROW_HIGH), ARROW, NAME_FONT * _k, MUTED, HORIZONTAL_ALIGNMENT_CENTER),
		"next": put_label(panel, _at(558.0, 0.0, 232.0, ROW_HIGH), "", VALUE_FONT * _k, PRESTIGE_COLOR)}
	_put_buy(row, panel, _at(800.0, 7.0, 154.0, ROW_HIGH - 14.0), func() -> String: return String(rows()[i]["id"]))
	return row

## Der Kaufknopf samt Zeichen in entry["button"] und entry["mark"].
func _put_buy(entry: Dictionary, panel: Control, box: Rect2, id_of: Callable) -> void:
	var button := put_button(panel, box, "", 34.0 * _k, PRESTIGE_COLOR)
	button.pressed.connect(func() -> void: buy_requested.emit(String(id_of.call())))
	var side := 28.0 * _k
	entry["button"] = button
	entry["mark"] = put_mark(button, Rect2(14.0 * _k, (box.size.y - side) * 0.5, side, side), Mark.PRESTIGE, PRESTIGE_COLOR)

func _build_cell(id: String, box: Rect2) -> Dictionary:
	var panel := put_panel(_combo_page, box, _k)
	var wide := box.size.x / _k - 32.0
	var high := box.size.y / _k
	var out := {"panel": panel, "name": put_label(panel, _at(16.0, 6.0, wide, 38.0), "", 27.0 * _k, INK)}
	if Upgrade.is_row_crit(id):
		out["value"] = put_label(panel, _at(16.0, 44.0, wide, 48.0), "", 34.0 * _k, _ldr(TableScreen.CRIT_COLOR))
	else:
		out["base"] = put_label(panel, _at(16.0, 42.0, 80.0, 52.0), "", 40.0 * _k, _ldr(TableScreen.TRAIL_BASE_COLOR))
		out["slash"] = put_label(panel, _at(16.0, 42.0, 40.0, 52.0), "/", 34.0 * _k, MUTED, HORIZONTAL_ALIGNMENT_CENTER)
		out["mult"] = put_label(panel, _at(16.0, 42.0, 70.0, 52.0), "", 40.0 * _k, _ldr(TableScreen.TRAIL_MULT_COLOR))
		out["marks"] = put_label(panel, _at(16.0, high - 54.0, 90.0, 44.0), "", 34.0 * _k, PRESTIGE_COLOR)
	var button_wide := 126.0
	_put_buy(out, panel, _at(wide + 24.0 - button_wide, high - 56.0, button_wide, 48.0), func() -> String: return id)
	return out

func _build_sets(plan: Dictionary) -> void:
	_set_row = Control.new()
	_set_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_set_row)
	_set_row.position = plan["sets"].position
	_set_row.size = plan["sets"].size
	put_label(_set_row, _at(0.0, 0.0, 184.0, SETS.size.y), "STARTSATZ", WORD_FONT * _k, MUTED)
	var ids := StartSet.ids()
	var wide := (WIDE - 190.0 - ROW_GAP * (ids.size() - 1)) / ids.size()
	for i in ids.size():
		var id := ids[i]
		var button := put_button(_set_row, _at(190.0 + (wide + ROW_GAP) * i, 0.0, wide, SETS.size.y),
			String(StartSet.CATALOG[id]["name"]).to_upper(), WORD_FONT * _k, HubView.STEEL)
		button.pressed.connect(func() -> void: start_set_requested.emit(id))
		set_buttons[id] = button

func _arrow_button(box: Rect2, kind: String) -> Button:
	var button := put_button(self, box, "", 40.0 * _k, CasinoStyle.GOLD)
	put_mark(button, Rect2((box.size - Vector2.ONE * 42.0 * _k) * 0.5, Vector2.ONE * 42.0 * _k), kind, CasinoStyle.GOLD).name = "Arrow"
	return button

func _build_steps(plan: Dictionary) -> void:
	less_button = _arrow_button(plan["less"], Mark.LEFT)
	less_button.pressed.connect(func() -> void: step_requested.emit(_step() - 1))
	more_button = _arrow_button(plan["more"], Mark.RIGHT)
	more_button.pressed.connect(func() -> void: step_requested.emit(_step() + 1))
	var now := put_panel(self, plan["now"], _k, CasinoStyle.GOLD)
	put_label(now, _at(22.0, 10.0, 200.0, 34.0), "STARTKOSTEN", SMALL_FONT * _k, MUTED)
	cost_label = put_label(now, _at(22.0, 42.0, 210.0, 62.0), "", 50.0 * _k, INK)
	bonus_label = put_label(now, _at(236.0, 10.0, 216.0, 48.0), "", 32.0 * _k, PRESTIGE_COLOR, HORIZONTAL_ALIGNMENT_RIGHT)
	best_label = put_label(now, _at(236.0, 62.0, 216.0, 38.0), "", SMALL_FONT * _k, MUTED, HORIZONTAL_ALIGNMENT_RIGHT)
	_next_panel = put_panel(self, plan["next"], _k)
	next_cost_label = put_label(_next_panel, _at(20.0, 8.0, 222.0, 40.0), "", 28.0 * _k, MUTED)
	next_lock = put_mark(_next_panel, _at(250.0, 12.0, 30.0, 30.0), Mark.LOCK, MUTED)
	next_note_label = put_label(_next_panel, _at(20.0, 46.0, 264.0, 62.0), "", 22.0 * _k, MUTED, HORIZONTAL_ALIGNMENT_LEFT, true)

# --- Der Stand -----------------------------------------------------------------

## Der Stand aus Prestige: das ganze Fenster ist eine reine Funktion davon.
static func state_of(prestige: Prestige, unsaved := false) -> Dictionary:
	var out := {"unsaved": unsaved, "points": prestige.points, "rows": {}, "combos": {}, "affordable": {}, "steps": [], "step": prestige.step,
		"start_set": prestige.start_set if prestige.start_sets_open() else "", "can_refund": false}
	for each in TABS:
		out["rows"][each] = []
		out["affordable"][each] = 0
		for id in Upgrade.ids(each):
			var entry := _entry_of(prestige, id)
			if each == Upgrade.TAB_COMBOS:
				out["combos"][id] = entry
			else:
				out["rows"][each].append(entry)
			out["affordable"][each] += int(entry["can_buy"])
			out["can_refund"] = bool(out["can_refund"]) or int(entry["level"]) > 0
	for step in prestige.open_steps() + 2:
		var record := prestige.record_of(step)
		out["steps"].append({"step": step, "bonus": Prestige.step_bonus(step), "cost": Stage.COST_START * Prestige.start_scale(step),
			"best": record["level"], "won": record["won"], "open": step <= prestige.open_steps()})
	return out

## {id, name, text, now, next, price (< 0 = fertig), level, max, can_buy}; eine Kombination trägt now als [Basis, Mult], ein Krit locked.
static func _entry_of(prestige: Prestige, id: String) -> Dictionary:
	var level := prestige.level_of(id)
	var price := Upgrade.price(id, level)
	var out := {"id": id, "price": price, "level": level, "max": Upgrade.max_level(id), "can_buy": prestige.can_buy(id), "next": ""}
	var row := Upgrade.row_of(id)
	if Upgrade.is_row_crit(id):
		var words := BigNumber.factor(Upgrade.row_crit_factor(row, 1), 2)
		out.merge({"name": ComboRows.title_of(row), "now": "Krit " + words,
			"text": "Jede Hand der %s endet mit Krit %s." % [ComboRows.title_of(row), words],
			"locked": Upgrade.needs(id).any(func(need: String) -> bool: return prestige.level_of(need) < Upgrade.max_level(need))})
	elif row >= 0:
		var key := id.trim_prefix(Upgrade.COMBO_PREFIX)
		var bonus := Upgrade.combo_bonus(key, level)
		var step := Upgrade.combo_bonus(key, 1)
		out.merge({"name": DiceScoring.label_for(key), "now": [DiceScoring.points_for(key) + bonus.x, DiceScoring.mult_for(key) + bonus.y],
			"text": "%s: +%d Basispunkte und +%d Mult je Schritt." % [DiceScoring.label_for(key), step.x, step.y]})
	else:
		var entry: Dictionary = Upgrade.CATALOG[id]
		out.merge({"name": entry["name"], "text": entry["texts"][mini(level, entry["texts"].size() - 1)], "now": entry["effects"][level]})
		if price >= 0.0:
			out["next"] = entry["effects"][level + 1]
	return out

func set_state(state: Dictionary) -> void:
	if state == _state:
		return
	_state = state.duplicate(true)
	_write()

func state() -> Dictionary:
	return _state

func show_tab(id: String) -> void:
	if tab == id:
		return
	tab = id
	spot = ""
	_write()

## Die Zeilen des offenen Reiters; KOMBINATIONEN hat keine.
func rows() -> Array:
	return (_state.get("rows", {}) as Dictionary).get(tab, [])

## Der Kaufknopf einer Aufwertung; null, wenn ihr Reiter nicht offen ist.
func button_of(id: String) -> Button:
	if _cells.has(id):
		return _cells[id]["button"] if tab == Upgrade.TAB_COMBOS else null
	for i in rows().size():
		if String(rows()[i]["id"]) == id:
			return _rows[i]["button"]
	return null

func _step() -> int:
	return int(_state.get("step", 0))

func _step_card(step: int) -> Dictionary:
	for card: Dictionary in _state.get("steps", []):
		if int(card["step"]) == step:
			return card
	return {}

func _write() -> void:
	if not _built or _state.is_empty():
		return
	write(points_label, BigNumber.short(float(_state["points"])))
	var mark := _points_mark.size.x
	var wide := text_size(points_label).x
	# Zeichen und Zahl stehen zusammen in der Mitte.
	points_label.position.x = (size.x - points_label.size.x + mark * 1.25) * 0.5
	_points_mark.position = Vector2((size.x - wide - mark * 1.25) * 0.5, points_label.position.y + (points_label.size.y - mark) * 0.5)
	for id: String in tab_buttons:
		_write_tab(id)
	_rows_page.visible = tab != Upgrade.TAB_COMBOS
	_combo_page.visible = tab == Upgrade.TAB_COMBOS
	for i in _rows.size():
		_rows[i]["panel"].visible = i < rows().size()
		if i < rows().size():
			_write_row(_rows[i], rows()[i])
	for id: String in _cells:
		_write_cell(_cells[id], _state["combos"][id])
	_write_sets()
	_write_steps()
	refund_button.disabled = not bool(_state.get("can_refund", false))
	_write_hint()

func _write_tab(id: String) -> void:
	var button: Button = tab_buttons[id]
	var on := id == tab
	var count := int(_state["affordable"][id])
	HubView.style_steel_button(button, PRESTIGE_COLOR if on else HubView.STEEL, button.size.y / 9.0, on)
	var badge := button.get_node("Badge") as Panel
	badge.visible = count > 0
	write(badge.get_node("Zahl"), str(count))
	# Mit Zahl rückt das Wort nach links, sonst steht es mittig.
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT if count > 0 else HORIZONTAL_ALIGNMENT_CENTER
	fit_button(button, button.size.x - (84.0 if count > 0 else 40.0) * _k, 28.0 * _k)

func _write_row(row: Dictionary, data: Dictionary) -> void:
	var full := float(data["price"]) < 0.0
	write(row["name"], String(data["name"]))
	write(row["now"], String(data["now"]))
	write(row["next"], String(data["next"]))
	row["now"].modulate = PRESTIGE_COLOR if full else Color.WHITE
	row["arrow"].visible = not full
	_write_buy(row, data)

func _write_buy(entry: Dictionary, data: Dictionary) -> void:
	var full := float(data["price"]) < 0.0
	var button: Button = entry["button"]
	button.text = MAX_WORD if full else BigNumber.short(float(data["price"]))
	button.disabled = full or not bool(data["can_buy"])
	var mark: Mark = entry["mark"]
	mark.visible = not full
	mark.kind = Mark.LOCK if bool(data.get("locked", false)) else Mark.PRESTIGE
	mark.modulate.a = 0.45 if button.disabled else 1.0
	# Das Zeichen steht links, die Zahl rechts daneben.
	button.alignment = HORIZONTAL_ALIGNMENT_CENTER if full else HORIZONTAL_ALIGNMENT_RIGHT
	button.add_theme_color_override("font_disabled_color", Color(PRESTIGE_COLOR, 0.85 if full else 0.45))
	fit_button(button, button.size.x - (24.0 if full else 62.0) * _k, 32.0 * _k)

func _write_cell(cell: Dictionary, data: Dictionary) -> void:
	write(cell["name"], String(data["name"]))
	_write_buy(cell, data)
	if cell.has("value"):
		write(cell["value"], String(data["now"]))
		cell["value"].modulate.a = 1.0 if int(data["level"]) > 0 else 0.55
		return
	write(cell["base"], str(data["now"][0]))
	write(cell["mult"], str(data["now"][1]))
	cell["slash"].position.x = cell["base"].position.x + text_size(cell["base"]).x
	cell["mult"].position.x = cell["slash"].position.x + cell["slash"].size.x
	write(cell["marks"], PathText.DONE.repeat(int(data["level"])) + PathText.OPEN.repeat(int(data["max"]) - int(data["level"])))

func _write_sets() -> void:
	var chosen := String(_state.get("start_set", ""))
	_set_row.visible = chosen != ""
	var plan := plan_of(size)
	var box: Rect2 = plan["hint" if chosen != "" else "hint_tall"]
	hint_label.position = box.position
	hint_label.size = box.size
	for id: String in set_buttons:
		HubView.style_steel_button(set_buttons[id], CasinoStyle.GOLD if id == chosen else HubView.STEEL, SETS.size.y * _k / 9.0, id == chosen)

func _write_steps() -> void:
	var now := _step_card(_step())
	var next := _step_card(_step() + 1)
	less_button.disabled = _step_card(_step() - 1).is_empty()
	more_button.disabled = not bool(next.get("open", false))
	for button: Button in [less_button, more_button]:
		button.get_node("Arrow").modulate.a = 0.25 if button.disabled else 1.0
	if not now.is_empty():
		write(cost_label, BigNumber.short(float(now["cost"])))
		write(bonus_label, "Stufe %d · %s" % [_step() + 1, bonus_text(float(now["bonus"]))])
		write(best_label, best_text(int(now["best"]), bool(now["won"])))
	_next_panel.visible = not next.is_empty()
	if next.is_empty():
		return
	next_lock.visible = not bool(next["open"])
	write(next_cost_label, "%s · %s" % [BigNumber.short(float(next["cost"])), bonus_text(float(next["bonus"]))])
	write(next_note_label, "Stufe %d: %s" % [_step() + 2, best_text(int(next["best"]), bool(next["won"])) if bool(next["open"]) \
		else "erst Sieg auf Stufe %d" % (_step() + 1)])

static func unsaved_text() -> String:
	return UNSAVED_TEXT if Prestige.ENABLED else UNSAVED_PLAIN

static func bonus_text(bonus: float) -> String:
	return BigNumber.factor(bonus, 2 if bonus < 10.0 else 1)

## Der Bestwert einer Stufe; ein gewonnener steht vor jedem verlorenen, auch mit weniger Leveln.
static func best_text(best: int, won: bool) -> String:
	if won:
		return "Sieg mit Level %d" % best
	return "bestes Level %d" % best if best > 0 else "noch kein Lauf"

static func _ldr(color: Color) -> Color:
	var peak := maxf(1.0, maxf(color.r, maxf(color.g, color.b)))
	return Color(color.r / peak, color.g / peak, color.b / peak)

# --- Der Zeiger ----------------------------------------------------------------

func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and is_visible_in_tree():
		point_at((make_input_local(event) as InputEventMouse).position)

## Zeiger in eigenen Pixeln: die Aufwertung oder Wahl darunter erklärt sich in einem Satz.
func point_at(at: Vector2) -> void:
	var hit := _spot_at(at)
	if hit == spot:
		return
	spot = hit
	_write_hint()

func _spot_at(at: Vector2) -> String:
	if not _built or _state.is_empty():
		return ""
	var panels := _panels()
	for id: String in panels:
		if _rect_of(panels[id]).has_point(at):
			return id
	if _rect_of(refund_button).has_point(at):
		return SPOT_REFUND
	if _set_row.visible:
		for id: String in set_buttons:
			if _rect_of(set_buttons[id]).has_point(at - _set_row.position):
				return SPOT_SET + id
	return SPOT_STEPS if (plan_of(size)["steps"] as Rect2).has_point(at) else ""

## Aufwertung -> Kasten des offenen Reiters.
func _panels() -> Dictionary:
	var out := {}
	if tab == Upgrade.TAB_COMBOS:
		for id: String in _cells:
			out[id] = _cells[id]["panel"]
	for i in rows().size():
		out[String(rows()[i]["id"])] = _rows[i]["panel"]
	return out

static func _rect_of(control: Control) -> Rect2:
	return Rect2(control.position, control.size)

func _write_hint() -> void:
	if not _built or _state.is_empty():
		return
	write(hint_label, hint_text())
	hint_label.modulate = CasinoStyle.CARD_MALUS if hint_label.text == UNSAVED_TEXT else Color.WHITE
	var panels := _panels()
	for id: String in panels:
		var done := float(_entry(id)["price"]) < 0.0
		style_panel(panels[id], RIM_HOVER if id == spot else (Color(PRESTIGE_COLOR, 0.5) if done else RIM), _k)

func _entry(id: String) -> Dictionary:
	if (_state["combos"] as Dictionary).has(id):
		return _state["combos"][id]
	for list: Array in (_state["rows"] as Dictionary).values():
		for row: Dictionary in list:
			if String(row["id"]) == id:
				return row
	return {}

func hint_text() -> String:
	match spot:
		"":
			return UNSAVED_TEXT if bool(_state.get("unsaved", false)) else ""
		SPOT_REFUND:
			return REFUND_HINT
		SPOT_STEPS:
			var now := _step_card(_step())
			if now.is_empty():
				return ""
			var out := "Alle drei Balken beginnen bei %s Punkten" % BigNumber.short(float(now["cost"]))
			return out + (",\nder Lauf zahlt %s Prestige." % bonus_text(float(now["bonus"])) if float(now["bonus"]) > 1.0 else ".")
	if spot.begins_with(SPOT_SET):
		return String(StartSet.CATALOG[spot.trim_prefix(SPOT_SET)]["text"])
	var entry := _entry(spot)
	if entry.is_empty():
		return ""
	if entry.has("locked"):
		return String(entry["text"]) + ("\nErst müssen ihre drei Kombinationen fertig sein." if bool(entry["locked"]) else "")
	return "%s Schritt %d von %d." % [entry["text"], int(entry["level"]), int(entry["max"])]

# --- Bausteine der drei neuen Karten (auch OfferView und TitleView) --------------

## Ein Label mit festem Platz: write() paßt die Schrift ein, der Platz wächst nie mit.
static func put_label(parent: Control, box: Rect2, text: String, px: float, color: Color,
		align := HORIZONTAL_ALIGNMENT_LEFT, wrap := false) -> Label:
	var label := CasinoStyle.label("", px, color, align)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.clip_text = true
	label.autowrap_mode = TextServer.AUTOWRAP_WORD if wrap else TextServer.AUTOWRAP_OFF
	label.add_theme_constant_override("line_spacing", 0)
	label.set_meta("px", px)
	parent.add_child(label)
	label.position = box.position
	label.size = box.size
	write(label, text)
	return label

## Setzt den Text in der größten Schrift, die ungeschnitten in den Platz paßt.
static func write(label: Label, text: String) -> void:
	label.text = text
	var grade := maxi(8, int(label.get_meta("px")))
	while grade > 8 and not _fits(label, grade):
		grade -= 1
	label.add_theme_font_size_override("font_size", grade)

static func fits(label: Label) -> bool:
	return _fits(label, label.get_theme_font_size("font_size"))

static func _fits(label: Label, grade: int) -> bool:
	var need := _measure(label, grade)
	return need.x <= label.size.x + 0.5 and need.y <= label.size.y + 0.5

static func text_size(label: Label) -> Vector2:
	return _measure(label, label.get_theme_font_size("font_size"))

static func _measure(label: Label, grade: int) -> Vector2:
	var font := label.get_theme_font("font")
	if label.autowrap_mode == TextServer.AUTOWRAP_OFF:
		return font.get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, grade)
	return font.get_multiline_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, label.size.x, grade)

static func put_panel(parent: Control, box: Rect2, k: float, rim := RIM) -> Panel:
	var panel := Panel.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(panel)
	panel.position = box.position
	panel.size = box.size
	style_panel(panel, rim, k)
	return panel

static func style_panel(panel: Panel, rim: Color, k: float) -> void:
	panel.add_theme_stylebox_override("panel", CasinoStyle.flat_box(Color(PAGE, 0.6), rim, 3.0 * k, 14.0 * k, 0.0))

static func put_button(parent: Control, box: Rect2, text: String, px: float, accent: Color, primary := false) -> Button:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.clip_text = true
	var u := minf(box.size.x, box.size.y) / 9.0
	if primary:
		CasinoStyle.style_primary_button(button, accent, u)
	else:
		HubView.style_steel_button(button, accent, u)
	parent.add_child(button)
	button.position = box.position
	button.size = box.size
	fit_button(button, box.size.x * 0.88, px)
	return button

static func fit_button(button: Button, room: float, px: float) -> void:
	var font := button.get_theme_font("font")
	var grade := maxi(8, int(px))
	while grade > 8 and font.get_string_size(button.text, HORIZONTAL_ALIGNMENT_LEFT, -1, grade).x > room:
		grade -= 1
	button.add_theme_font_size_override("font_size", grade)

static func put_mark(parent: Control, box: Rect2, kind: String, tint: Color) -> Mark:
	var mark := Mark.new()
	mark.kind = kind
	mark.tint = tint
	parent.add_child(mark)
	mark.position = box.position
	mark.size = box.size
	return mark

## Die gezeichneten Zeichen: Prestige ist der vierzackige Stern.
class Mark extends Control:
	const PRESTIGE := "prestige"
	const LOCK := "lock"
	const PROJECTOR := "projector"
	const ESSENCE := "essence"
	const STAMP := "stamp"
	const GOAL := "goal"
	const MONEY := "money"
	const LEFT := "left"
	const RIGHT := "right"

	var kind := PRESTIGE:
		set(value):
			kind = value
			queue_redraw()
	var tint := PRESTIGE_COLOR:
		set(value):
			tint = value
			queue_redraw()
	## Kürzel einer Essenz, Änderung eines Ziels.
	var word := "":
		set(value):
			word = value
			queue_redraw()

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var mid := size * 0.5
		var r := minf(size.x, size.y) * 0.5
		var line := maxf(1.5, r * 0.11)
		match kind:
			PRESTIGE:
				var star := PackedVector2Array()
				for i in 8:
					star.append(mid + Vector2.from_angle(TAU * i / 8.0 - PI * 0.5) * r * (1.0 if i % 2 == 0 else 0.34))
				draw_colored_polygon(star, tint)
				star.append(star[0])
				draw_polyline(star, tint, 1.0, true)
			LEFT, RIGHT:
				var way := -1.0 if kind == LEFT else 1.0
				draw_polyline([mid + Vector2(-0.35 * way, -0.8) * r, mid + Vector2(0.4 * way, 0.0) * r, mid + Vector2(-0.35 * way, 0.8) * r],
					tint, line * 2.2, true)
			LOCK:
				draw_rect(Rect2(mid + Vector2(-0.62, -0.1) * r, Vector2(1.24, 0.95) * r), tint)
				draw_arc(mid + Vector2(0.0, -0.1) * r, r * 0.42, PI, TAU, 20, tint, line * 1.5, true)
			PROJECTOR:
				# Die Diskette in ihrem Schlitz, darüber der Lichtkegel.
				var cone := PackedVector2Array([mid + Vector2(-0.4, 0.3) * r, mid + Vector2(-0.85, -0.85) * r,
					mid + Vector2(0.85, -0.85) * r, mid + Vector2(0.4, 0.3) * r])
				draw_colored_polygon(cone, Color(tint, 0.22))
				draw_line(cone[0], cone[1], tint, line * 0.7, true)
				draw_line(cone[3], cone[2], tint, line * 0.7, true)
				draw_rect(Rect2(mid + Vector2(-0.8, 0.34) * r, Vector2(1.6, 0.44) * r), tint, false, line)
				draw_line(mid + Vector2(-0.45, 0.56) * r, mid + Vector2(0.45, 0.56) * r, tint, line, true)
			ESSENCE:
				for i in 3:
					var x := -0.62 + 0.46 * float(i)
					draw_rect(Rect2(mid + Vector2(x, -0.8) * r, Vector2(0.32, 1.6) * r), Color(tint, 0.28))
					draw_rect(Rect2(mid + Vector2(x, -0.8) * r, Vector2(0.32, 1.6) * r), tint, false, line * 0.6)
			STAMP:
				draw_rect(Rect2(mid + Vector2(-0.9, -0.34) * r, Vector2(1.8, 0.68) * r), Color(tint, 0.28))
				draw_rect(Rect2(mid + Vector2(-0.9, -0.34) * r, Vector2(1.8, 0.68) * r), tint, false, line)
				for i in 3:
					draw_rect(Rect2(mid + Vector2(-0.66 + 0.48 * float(i), -0.16) * r, Vector2(0.34, 0.32) * r), tint)
			GOAL:
				var hexagon := PackedVector2Array()
				for i in 7:
					hexagon.append(mid + Vector2.from_angle(TAU * i / 6.0 - TAU / 3.0) * r * 0.92)
				draw_polyline(hexagon, tint, line, true)
			MONEY:
				draw_arc(mid, r * 0.8, 0.0, TAU, 40, tint, line, true)
				_write("$", r * 1.0)
		if word != "":
			_write(word, r * (0.78 if word.length() > 2 else 0.95))

	func _write(text: String, px: float) -> void:
		var font := get_theme_default_font()
		var grade := maxi(8, int(px))
		var wide := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, grade).x
		draw_string(font, size * 0.5 + Vector2(-wide * 0.5, float(grade) * 0.36), text, HORIZONTAL_ALIGNMENT_LEFT, -1, grade, tint)
