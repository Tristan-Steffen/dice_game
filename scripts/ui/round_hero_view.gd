class_name RoundHeroView
extends Control
## Die LAUFENDE RUNDE der Hub-Startseite: links groß "Punkte / Blind" mit Balken und Rest,
## rechts das Wachstum der nächsten Runde bzw. je wirkende Boss-Kondition
## eine lesbare Zeile. Reine Anzeige aus GameRun.leg_state() und active_clause_sides(); den
## Hinweis einer Zeile meldet sie nur.

signal clause_hovered(anchor: Control, title: String, body: String, accent: Color)
signal clause_left

const ROUND_KICKER := "Laufende Runde"
const BOSS_KICKER := "Boss-Runde"
const REST_TEXT := "noch %s"
const DONE_TEXT := "Blind geschafft · +%s"
const GROWTH_TEXT := "Nächste Runde: Blind +%d %%"
const WAIT_TEXT := "Der Boss wartet in der Grube"
const WAIT_HINT := "Annehmen oder aufschieben."
const OFFER_SOON := "Boss nach dieser Runde"
const OFFER_ONE := "Boss in 1 Runde"
const OFFER_IN := "Boss in %d Runden"
const LEFT_SHARE := 0.46
## Platz über den Zeilen für die Kopfzeile des Hubs (px, gesetzt vom Hub).
var head_room := 0.0
const PAD_UNITS := 1.8
const KICKER_UNITS := 1.9
const SCORE_UNITS := 6.6
const REST_UNITS := 2.3
const BAR_UNITS := 1.5
const TIER_UNITS := 3.0
const CLAUSE_UNITS := 2.7
const CLAUSE_MIN_UNITS := 1.5
const ROW_UNITS := 4.2
const CARD_BG := Color(0.07, 0.065, 0.16, 0.85)
## Abrechnungs-Wisch: Staffelung je Zeile und Dauer einer Auflösung.
const SWEEP_GAP := 0.08
const SWEEP_TIME := 0.35

var unit_px := 10.0
var state: Dictionary = {}
var progress := 0
var kicker_label: Label
var score_label: Label
var rest_label: Label
var tier_label: Label
var note_label: Label
var _rows: Array[Control] = []
var _score_shown := true

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	kicker_label = _label("Kicker", CasinoStyle.CARD_MUTED)
	score_label = _label("Score", CasinoStyle.CARD_TEXT)
	rest_label = _label("Rest", CasinoStyle.CARD_MUTED)
	rest_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	tier_label = _label("Tier", CasinoStyle.CARD_TEXT)
	note_label = _label("Note", CasinoStyle.CARD_MUTED)
	resized.connect(_lay_out)

func _label(node_name: String, color: Color) -> Label:
	var label := CasinoStyle.label("", 12.0, color)
	label.name = node_name
	label.clip_text = true
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(label)
	return label

## Der Etappen-Zustand (GameRun.leg_state): Runde, Blind, Boss.
func set_state(view_state: Dictionary) -> void:
	if view_state == state:
		return
	state = view_state.duplicate(true)
	_write()

## Der Stand-Block links weicht der Neuwurf-Auskunft.
func set_head_room(px: float) -> void:
	if is_equal_approx(px, head_room):
		return
	head_room = px
	_lay_out()
	queue_redraw()

func set_score_shown(shown: bool) -> void:
	if shown == _score_shown:
		return
	_score_shown = shown
	for label: Label in [kicker_label, score_label, rest_label]:
		label.visible = shown
	queue_redraw()

## Punkte der laufenden Runde.
func set_progress(points: int) -> void:
	if points == progress:
		return
	progress = points
	_write()

func blind() -> int:
	return int(state.get("blind", 0))

func boss() -> bool:
	return bool(state.get("boss_round", false))

## "60 / 180".
func score_text() -> String:
	return "%s / %s" % [BigNumber.short(progress), BigNumber.short(blind())]

## "noch 120", geschafft der Überschuß.
func rest_text() -> String:
	var rest := blind() - progress
	return REST_TEXT % BigNumber.short(rest) if rest > 0 else DONE_TEXT % BigNumber.short(-rest)

## Anteil des Balkens (0..1).
func bar_share() -> float:
	return clampf(float(progress) / float(maxi(1, blind())), 0.0, 1.0)

func pending() -> bool:
	return bool(state.get("boss_pending", false))

## Rechts oben: die Boss-Kondition, das wartende Angebot oder das Wachstum der nächsten Runde.
func tier_text() -> String:
	if boss():
		return String((state.get("clause", {}) as Dictionary).get("name", BOSS_KICKER))
	if pending():
		return WAIT_TEXT
	return GROWTH_TEXT % int(state.get("next_growth_percent", 0))

func tier_color() -> Color:
	return CasinoStyle.BOSS_COLOR if boss() or pending() else CasinoStyle.CARD_TEXT

## Die Zeile darunter, solange keine Klausel wirkt.
func note_text() -> String:
	if pending():
		return WAIT_HINT
	if boss():
		return ""
	var rest := int(state.get("rounds_to_offer", 0))
	if rest <= 0:
		return OFFER_SOON
	return OFFER_ONE if rest == 1 else OFFER_IN % rest

## Setzt die wirkenden Konditionen (GameRun.active_clause_sides); immer komplett neu gebaut.
func set_sides(sides: Array[Dictionary]) -> void:
	for row in _rows:
		remove_child(row)
		row.queue_free()
	_rows.clear()
	for side in sides:
		var clause := DealClause.find(side["id"])
		if clause != null:
			_rows.append(_make_row(clause, side))
	_write()

func rows() -> Array[Control]:
	return _rows

## Der Text einer Zeile: die Wirkung.
static func row_text(clause: DealClause, side: Dictionary) -> String:
	return String(side.get("text", clause.text))

func _make_row(clause: DealClause, side: Dictionary) -> Control:
	var bonus: bool = side["bonus"]
	var accent := CasinoStyle.CARD_BONUS if bonus else CasinoStyle.CARD_MALUS
	var row := Control.new()
	row.name = "Clause_%s_%s" % [clause.id, "bonus" if bonus else "malus"]
	row.mouse_filter = Control.MOUSE_FILTER_PASS
	var icon := DealIconView.new(clause.tags[0] if not clause.tags.is_empty() else "", accent)
	icon.name = "Icon"
	row.add_child(icon)
	var text := CasinoStyle.label(row_text(clause, side), 12.0, accent)
	text.name = "Text"
	text.clip_text = true
	text.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(text)
	row.set_meta("hint", {"title": clause.display_name,
		"body": "%s\n(%s)" % [String(side.get("text", clause.text)), DealClause.scope_label(side["scope"])],
		"accent": accent})
	row.mouse_entered.connect(func() -> void:
		var hint: Dictionary = row.get_meta("hint")
		clause_hovered.emit(row, hint["title"], hint["body"], hint["accent"]))
	row.mouse_exited.connect(func() -> void: clause_left.emit())
	add_child(row)
	return row

## Abrechnung: die Zeilen lösen sich gestaffelt auf. Liefert die Dauer.
func sweep() -> float:
	var total := 0.0
	for i in _rows.size():
		var row := _rows[i]
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var delay := float(i) * SWEEP_GAP
		var tween := create_tween()
		tween.tween_interval(delay)
		tween.tween_property(row, "modulate:a", 0.0, SWEEP_TIME).set_trans(Tween.TRANS_SINE)
		total = maxf(total, delay + SWEEP_TIME)
	return total

func _write() -> void:
	kicker_label.text = BOSS_KICKER if boss() else ROUND_KICKER
	kicker_label.modulate = CasinoStyle.BOSS_COLOR if boss() else CasinoStyle.CARD_MUTED
	score_label.text = score_text()
	rest_label.text = rest_text()
	rest_label.modulate = CasinoStyle.CARD_BONUS if progress >= blind() and blind() > 0 else CasinoStyle.CARD_MUTED
	tier_label.text = tier_text()
	tier_label.modulate = tier_color()
	note_label.text = "" if not _rows.is_empty() else note_text()
	_lay_out()
	queue_redraw()

## Rechteck des Balkens (lokal).
func bar_rect() -> Rect2:
	var u := unit_px
	var pad := u * PAD_UNITS
	var w := size.x * LEFT_SHARE - pad * 1.5
	var y := pad + u * KICKER_UNITS * 1.5 + u * SCORE_UNITS * 1.25
	return Rect2(pad, y, maxf(w, 1.0), u * BAR_UNITS)

func _lay_out() -> void:
	var u := unit_px
	var pad := u * PAD_UNITS
	var bar := bar_rect()
	_put(kicker_label, Rect2(pad, pad, bar.size.x, u * KICKER_UNITS * 1.5), KICKER_UNITS)
	_put(score_label, Rect2(pad, pad + u * KICKER_UNITS * 1.5, bar.size.x, u * SCORE_UNITS * 1.25), SCORE_UNITS)
	_fit(score_label, bar.size.x, SCORE_UNITS, REST_UNITS)
	_put(rest_label, Rect2(pad, bar.end.y + u * 0.4, bar.size.x, u * REST_UNITS * 1.5), REST_UNITS)
	var x := size.x * LEFT_SHARE + pad * 0.5
	var w := maxf(size.x - x - pad, 1.0)
	var tier_h := u * TIER_UNITS * 1.5
	_put(tier_label, Rect2(x, pad + head_room, w, tier_h), TIER_UNITS)
	var top := pad + head_room + tier_h + u * 0.4
	_put(note_label, Rect2(x, top, w, u * CLAUSE_UNITS * 1.6), CLAUSE_UNITS)
	if _rows.is_empty():
		return
	var row_h := minf(u * ROW_UNITS, maxf(size.y - pad - top, 1.0) / float(_rows.size()))
	for i in _rows.size():
		var row := _rows[i]
		row.position = Vector2(x, top + float(i) * row_h)
		row.size = Vector2(w, row_h)
		var side := row_h * 0.78
		var icon := row.get_node("Icon") as Control
		icon.position = Vector2(0.0, (row_h - side) * 0.5)
		icon.size = Vector2.ONE * side
		var text := row.get_node("Text") as Label
		text.position = Vector2(side + u * 0.9, 0.0)
		text.size = Vector2(maxf(w - side - u * 0.9, 1.0), row_h)
		_fit(text, text.size.x, minf(CLAUSE_UNITS, row_h / u * 0.62), CLAUSE_MIN_UNITS)

func _put(label: Label, rect: Rect2, units: float) -> void:
	label.position = rect.position
	label.size = rect.size
	label.add_theme_font_size_override("font_size", maxi(8, int(units * unit_px)))

## Ein langer Text wird kleiner (bis least), erst dann gekürzt.
func _fit(label: Label, width: float, most: float, least: float) -> void:
	var font := label.get_theme_font("font")
	var px := maxi(8, int(most * unit_px))
	while font != null and px > int(least * unit_px) \
			and font.get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > width:
		px -= 1
	label.add_theme_font_size_override("font_size", px)

func _draw() -> void:
	if size.x < 10.0 or size.y < 10.0:
		return
	var u := unit_px
	var card := StyleBoxFlat.new()
	card.bg_color = CARD_BG
	card.set_corner_radius_all(int(u * 1.0))
	var accent := CasinoStyle.BOSS_COLOR if boss() else tier_color()
	card.border_color = Color(accent, 0.55)
	card.border_width_left = maxi(2, int(u * 0.5))
	draw_style_box(card, Rect2(Vector2.ZERO, size))
	if not _score_shown:
		return
	var bar := bar_rect()
	var track := StyleBoxFlat.new()
	track.bg_color = Color(0.0, 0.0, 0.0, 0.45)
	track.set_corner_radius_all(int(bar.size.y * 0.5))
	draw_style_box(track, bar)
	var share := bar_share()
	if share > 0.0:
		var fill := StyleBoxFlat.new()
		fill.bg_color = CasinoStyle.MONEY.clamp() if share >= 1.0 else CasinoStyle.CARD_TEXT
		fill.set_corner_radius_all(int(bar.size.y * 0.5))
		draw_style_box(fill, Rect2(bar.position, Vector2(maxf(bar.size.x * share, bar.size.y), bar.size.y)))
	# Trennlinie zwischen Stand und Konditionen.
	var x := size.x * LEFT_SHARE
	draw_line(Vector2(x, u * PAD_UNITS), Vector2(x, size.y - u * PAD_UNITS), Color(1.0, 1.0, 1.0, 0.08), maxf(1.0, u * 0.15))
