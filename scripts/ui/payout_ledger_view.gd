class_name PayoutLedgerView
extends Control
## Die AUSZAHLUNGS-SEITE des Hubs (HubView.attach_panel, wie Laden und Lexikon):
## sie zeigt, WODURCH der Sieg Geld einbringt, und zählt LIVE mit, während die
## Zeremonie nach dem Bosskampf bucht. Reine Anzeige - sie kennt GameRun nicht und faßt
## nichts an: scene_root MELDET neben jeder bestehenden Buchung.
## Eine Zeile entsteht bei ihrer ERSTEN Meldung (Reihenfolge = Zeremonie), jede
## weitere tickt sie hoch. Die ⚡-Zeile steht getrennt und zählt nicht mit.

## "Kassieren" gedrückt - erst danach macht der Laden auf.
signal cashout_pressed

## Ticken eines Betrags auf seinen neuen Stand.
const TICK_TIME := 0.3
## Goldenes Aufblitzen der Zeile beim Zuwachs.
const FLASH_TIME := 0.35
const FLASH_COLOR := Color(2.2, 1.9, 1.2)

## Zeilenhöhe in Fenster-Einheiten: 12 Zeilen plus ⚡ passen in die Hub-Höhe.
const ROW_HEIGHT_UNITS := 5.2
## Luft zwischen zwei Zeilen.
const ROW_GAP_UNITS := 0.8

## Flag statt nacktem Signal: die Warte-Schleife in scene_root pollt, damit ein
## Reset nicht auf ein Signal wartet, das nie kommt.
var cashout_requested := false

var stage_label: Label
var energy_label: Label
var energy_value: Label
var total_value: Label
var cashout_button: Button

var _u := 10.0
var _built := false
var _rows_box: VBoxContainer
var _energy_row: Control
## id -> {"host": Control, "value": Label, "amount": int, "shown": float, "tween": Tween}
var _rows: Dictionary = {}
var _order: Array[String] = []
var _money_total := 0
var _energy_total := 0
var _energy_tween: Tween
var _total_tween: Tween
var _total_shown := 0.0
var _energy_shown := 0.0

## Baut die Seite einmalig aus der (vom Hub gesetzten) Größe.
func layout() -> void:
	if _built:
		return
	_built = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	clip_contents = true
	_u = maxf(size.x, 1.0) / 100.0
	var u := _u

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", int(u * 6.0))
	margin.add_theme_constant_override("margin_right", int(u * 6.0))
	margin.add_theme_constant_override("margin_top", int(u * 4.0))
	margin.add_theme_constant_override("margin_bottom", int(u * 4.0))
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(margin)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", int(u * 1.4))
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(column)

	var title := Label.new()
	title.text = "AUSZAHLUNG"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	CasinoStyle.style_score_label(title, int(u * 6.4), CasinoStyle.GOLD)
	column.add_child(title)

	stage_label = Label.new()
	stage_label.text = ""
	stage_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stage_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	CasinoStyle.style_body_label(stage_label, int(u * 3.0), CasinoStyle.MUTED)
	column.add_child(stage_label)

	column.add_child(_rule(u))

	_rows_box = VBoxContainer.new()
	_rows_box.add_theme_constant_override("separation", int(u * ROW_GAP_UNITS))
	_rows_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(_rows_box)

	_energy_row = _build_row("⚡ Energie", CasinoStyle.ENERGY)
	_energy_row.visible = false
	energy_label = _energy_row.get_child(0) as Label
	energy_value = _energy_row.get_child(1) as Label
	column.add_child(_energy_row)

	column.add_child(_rule(u))

	var total_row := HBoxContainer.new()
	total_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(total_row)
	var total_name := Label.new()
	total_name.text = "GESAMT"
	total_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	total_name.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	total_name.mouse_filter = Control.MOUSE_FILTER_IGNORE
	CasinoStyle.style_score_label(total_name, int(u * 5.4), CasinoStyle.GOLD)
	total_row.add_child(total_name)
	total_value = Label.new()
	total_value.text = "0$"
	total_value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	total_value.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	total_value.mouse_filter = Control.MOUSE_FILTER_IGNORE
	CasinoStyle.style_score_label(total_value, int(u * 8.0), CasinoStyle.MONEY)
	total_row.add_child(total_value)

	# Die Summe folgt den Zeilen (in der Übersicht ist nur das obere Drittel der
	# Seite im Bild); die Luft steht darunter, der Knopf an der Unterkante.
	var filler := Control.new()
	filler.size_flags_vertical = Control.SIZE_EXPAND_FILL
	filler.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(filler)

	cashout_button = Button.new()
	cashout_button.name = "CashoutButton"
	cashout_button.text = "Kassieren"
	cashout_button.visible = false
	cashout_button.focus_mode = Control.FOCUS_NONE
	cashout_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	cashout_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	cashout_button.custom_minimum_size = Vector2(u * 34.0, u * 9.0)
	cashout_button.add_theme_font_size_override("font_size", int(u * 4.2))
	CasinoStyle.style_primary_button(cashout_button, CasinoStyle.GOLD, u)
	cashout_button.pressed.connect(_on_cashout_pressed)
	column.add_child(cashout_button)

## Dünne Trennlinie im Neon-Ton der Seite.
func _rule(u: float) -> Control:
	var rule := Panel.new()
	rule.custom_minimum_size = Vector2(0, maxf(1.0, u * 0.25))
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var box := StyleBoxFlat.new()
	box.bg_color = Color(CasinoStyle.GOLD.r, CasinoStyle.GOLD.g, CasinoStyle.GOLD.b, 0.35)
	rule.add_theme_stylebox_override("panel", box)
	return rule

## Eine Zeile: Beschriftung links, Betrag rechts. Feste Höhe, damit kein Text je
## eine Zeile verschiebt.
func _build_row(caption: String, tint: Color) -> Control:
	var row := HBoxContainer.new()
	row.custom_minimum_size = Vector2(0, _u * ROW_HEIGHT_UNITS)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var name_label := Label.new()
	name_label.text = caption
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	name_label.clip_text = true
	name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	CasinoStyle.style_body_label(name_label, int(_u * 4.0), tint)
	row.add_child(name_label)
	var value_label := Label.new()
	value_label.text = ""
	value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	value_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	value_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	CasinoStyle.style_body_label(value_label, int(_u * 4.4), tint)
	row.add_child(value_label)
	return row

# --- Melde-API (nur scene_root ruft sie) --------------------------------------

## Etappe und besiegte Bosse im Kopf (0 = nichts).
func set_stage(number: int, bosses := 0) -> void:
	if stage_label == null:
		return
	stage_label.text = "" if number <= 0 else "Etappe %d" % number
	if number > 0 and bosses > 0:
		stage_label.text += " · %s besiegt" % ("1 Boss" if bosses == 1 else "%d Bosse" % bosses)

## Meldet GELD einer Quelle. Neue id = neue Zeile ganz unten, bekannte id tickt
## hoch. Beträge <= 0 legen keine Zeile an.
func add_money(id: String, caption: String, amount: int) -> void:
	if amount <= 0 or not _built:
		return
	var row: Dictionary = _rows.get(id, {})
	if row.is_empty():
		var host := _build_row(caption, CasinoStyle.CREAM)
		_rows_box.add_child(host)
		row = {"host": host, "value": host.get_child(1), "amount": 0, "shown": 0.0, "tween": null}
		_rows[id] = row
		_order.append(id)
	row["amount"] = int(row["amount"]) + amount
	_money_total += amount
	_tick_row(row, "+%d$")
	_flash(row["host"])
	_tick_total()

## Was die Quelle außer Geld bringt (der Lohn des Bosses), vor dem Betrag ihrer Zeile.
func set_note(id: String, text: String, tint: Color) -> void:
	var row: Dictionary = _rows.get(id, {})
	if row.is_empty() or text == "":
		return
	if not row.has("note"):
		var note := Label.new()
		note.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		note.mouse_filter = Control.MOUSE_FILTER_IGNORE
		CasinoStyle.style_body_label(note, int(_u * 3.6), Color.WHITE)
		var host: Control = row["host"]
		host.add_child(note)
		host.move_child(note, 1)
		row["note"] = note
	(row["note"] as Label).text = "%s  " % text
	(row["note"] as Label).modulate = tint

func note_of(id: String) -> String:
	var row: Dictionary = _rows.get(id, {})
	return (row["note"] as Label).text.strip_edges() if row.has("note") else ""

## Meldet ENERGIE (Löhne, Charms) - eigene Zeile, cyan, und
## sie fließt NICHT in die Geld-Summe.
func add_energy(amount: int) -> void:
	if amount <= 0 or not _built:
		return
	_energy_total += amount
	_energy_row.visible = true
	if _energy_tween != null and _energy_tween.is_valid():
		_energy_tween.kill()
	_energy_tween = _tick_label(energy_value, "⚡ +%d", _energy_shown, _energy_total)
	_energy_shown = float(_energy_total)
	_flash(_energy_row)

## Zeigt den Kassieren-Knopf: erst wenn nichts mehr zählt, gibt es etwas zu
## klicken.
func show_cashout() -> void:
	if cashout_button != null:
		cashout_button.visible = true

## Leert die Seite (neuer Auftritt, Abbruch, Laufwechsel).
func reset() -> void:
	cashout_requested = false
	if not _built:
		return
	for id: String in _rows:
		var row: Dictionary = _rows[id]
		var tween: Tween = row["tween"]
		if tween != null and tween.is_valid():
			tween.kill()
		var host: Control = row["host"]
		if is_instance_valid(host):
			host.queue_free()
	_rows.clear()
	_order.clear()
	_money_total = 0
	_energy_total = 0
	_total_shown = 0.0
	_energy_shown = 0.0
	if _energy_tween != null and _energy_tween.is_valid():
		_energy_tween.kill()
	if _total_tween != null and _total_tween.is_valid():
		_total_tween.kill()
	_energy_row.visible = false
	energy_value.text = ""
	total_value.text = "0$"
	cashout_button.visible = false
	cashout_button.disabled = false

# --- Ablesbar für Tests und scene_root ----------------------------------------

func money_total() -> int:
	return _money_total

func energy_total() -> int:
	return _energy_total

func money_of(id: String) -> int:
	var row: Dictionary = _rows.get(id, {})
	return int(row["amount"]) if not row.is_empty() else 0

## Die Zeilen in ihrer Melde-Reihenfolge.
func row_ids() -> Array[String]:
	return _order.duplicate()

# --- Tick-Mechanik ------------------------------------------------------------

func _tick_row(row: Dictionary, fmt: String) -> void:
	var tween: Tween = row["tween"]
	if tween != null and tween.is_valid():
		tween.kill()
	row["tween"] = _tick_label(row["value"], fmt, float(row["shown"]), int(row["amount"]))
	row["shown"] = float(row["amount"])

func _tick_total() -> void:
	if _total_tween != null and _total_tween.is_valid():
		_total_tween.kill()
	_total_tween = _tick_label(total_value, "%d$", _total_shown, _money_total)
	_total_shown = float(_money_total)

## Endzustand zuerst: der fertige Text steht, DANN läuft das Ticken dorthin -
## ein abgebrochener Tween schuldet nichts.
func _tick_label(label: Label, fmt: String, from_value: float, to_value: int) -> Tween:
	label.text = fmt % to_value
	if not is_inside_tree() or absf(from_value - float(to_value)) < 0.5:
		return null
	var tween := create_tween()
	tween.tween_method(func(v: float) -> void:
		label.text = fmt % roundi(v), from_value, float(to_value), TICK_TIME)
	tween.tween_callback(func() -> void: label.text = fmt % to_value)
	return tween

func _flash(node: Control) -> void:
	if node == null or not is_inside_tree():
		return
	node.modulate = FLASH_COLOR
	var tween := create_tween()
	tween.tween_property(node, "modulate", Color.WHITE, FLASH_TIME)

func _on_cashout_pressed() -> void:
	if cashout_requested:
		return
	cashout_requested = true
	cashout_button.disabled = true
	cashout_pressed.emit()
