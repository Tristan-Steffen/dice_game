class_name RerollPanelView
extends Control
## Die NEUWURF-AUSKUNFT im Hand-Band des Hubs: links die Matrix der ungehaltenen Würfel
## (Zeile = Würfel, Spalte = End-Ziffer, die Zelle leuchtet nach der Zahl ihrer Seiten; die
## Ziffern der gehaltenen Würfel golden), rechts das Fumble-Risiko in fünf Stufen samt Wort
## und die Chancen der besseren Kombinationen. Reine Anzeige aus set_state.

const TITLE := "NEUWURF · %d Würfel"
const RISK_CAPTION := "FUMBLE-RISIKO"
const HELD_NOTE := "Gold = gehalten"
const COUNTING := "rechnet …"
const INK := Color(0.89, 0.9, 0.96)
const MUTED := Color(0.55, 0.58, 0.7)
const CELL := Color(0.3, 0.75, 0.9)
const CELL_EMPTY := Color(0.12, 0.14, 0.2)
const HELD := Color(1.0, 0.72, 0.15)
const CARD_BG := Color(0.07, 0.065, 0.16, 0.85)
const STEP_COLORS: Array[Color] = [Color("#50fa7b"), Color("#50fa7b"), Color("#f5c842"),
	Color("#ff6b6b"), Color("#ff6b6b")]
const STEP_OFF := Color(0.2, 0.17, 0.2)
const COUNT_GLOW: Array[float] = [0.5, 0.78, 1.0]
const PAD_UNITS := 1.8
const TITLE_UNITS := 2.4
const MATRIX_SHARE := 0.48
const SMALL_UNITS := 2.1
const WORD_UNITS := 3.8
const MAX_OUTS := 3

var unit_px := 10.0
var _state: Dictionary = {}

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)

## {dice: [{label, digits: [10 Zähler]}], held: [Ziffern], risk (-1 = offen), progress,
##  exact, outs: [{label, chance}], note}
func set_state(state: Dictionary) -> void:
	if state == _state:
		return
	_state = state.duplicate(true)
	queue_redraw()

func state() -> Dictionary:
	return _state

## Je End-Ziffer, wie viele Seiten des Würfels sie tragen.
static func digit_counts(def: DieDefinition) -> Array[int]:
	var counts: Array[int] = []
	counts.resize(10)
	counts.fill(0)
	if def != null:
		for value in def.faces:
			counts[FaceValue.digit(int(value))] += 1
	return counts

## "~ 45 %", vollständig gerechnet ohne Tilde.
static func percent_text(share: float, exact: bool) -> String:
	return ("%d %%" if exact else "~ %d %%") % int(round(share * 100.0))

func risk_text() -> String:
	var note := String(_state.get("note", ""))
	if note != "":
		return note
	var risk := float(_state.get("risk", -1.0))
	return COUNTING if risk < 0.0 else RerollOdds.risk_word(risk)

## Wie viele der fünf Stufen leuchten.
func lit_steps() -> int:
	var risk := float(_state.get("risk", -1.0))
	if risk <= 0.0 or String(_state.get("note", "")) != "":
		return 0
	return RerollOdds.risk_step(risk) + 1

func matrix_rect() -> Rect2:
	var pad := unit_px * PAD_UNITS
	var top := pad + unit_px * TITLE_UNITS * 1.7
	return Rect2(pad, top, maxf(size.x * MATRIX_SHARE - pad, 1.0),
		maxf(size.y - top - pad - unit_px * 3.0, 1.0))

func _draw() -> void:
	if size.x < 10.0 or size.y < 10.0:
		return
	var u := unit_px
	var font := get_theme_default_font()
	var card := StyleBoxFlat.new()
	card.bg_color = CARD_BG
	card.set_corner_radius_all(int(u))
	card.border_color = Color(CELL, 0.55)
	card.border_width_left = maxi(2, int(u * 0.5))
	draw_style_box(card, Rect2(Vector2.ZERO, size))
	var pad := u * PAD_UNITS
	var dice: Array = _state.get("dice", [])
	var title_px := maxi(8, int(u * TITLE_UNITS))
	draw_string(font, Vector2(pad, pad + float(title_px) * 0.9), TITLE % dice.size(),
		HORIZONTAL_ALIGNMENT_LEFT, -1, title_px, CELL)
	_draw_matrix(font, dice)
	_draw_risk(font)

func _draw_matrix(font: Font, dice: Array) -> void:
	var u := unit_px
	var field := matrix_rect()
	var held: Array = _state.get("held", [])
	var label_w := u * 5.2
	var head_h := u * 2.6
	var rows := maxi(dice.size(), 1)
	var cell_w := (field.size.x - label_w) / 10.0
	var cell_h := minf((field.size.y - head_h) / float(rows), cell_w * 1.8)
	var small := maxi(7, int(u * SMALL_UNITS))
	for d in 10:
		var x := field.position.x + label_w + float(d) * cell_w
		draw_string(font, Vector2(x, field.position.y + float(small)), str(d),
			HORIZONTAL_ALIGNMENT_CENTER, cell_w, small, HELD if held.has(d) else MUTED)
	for r in dice.size():
		var entry: Dictionary = dice[r]
		var y := field.position.y + head_h + float(r) * cell_h
		draw_string(font, Vector2(field.position.x, y + cell_h * 0.5 + float(small) * 0.36),
			String(entry.get("label", "")), HORIZONTAL_ALIGNMENT_LEFT, label_w - u * 0.4, small, INK)
		var digits: Array = entry.get("digits", [])
		for d in 10:
			var count := int(digits[d]) if d < digits.size() else 0
			var box := Rect2(field.position.x + label_w + float(d) * cell_w + 1.0, y + 1.0,
				maxf(cell_w - 2.0, 1.0), maxf(cell_h - 2.0, 1.0))
			var color := CELL_EMPTY
			if count > 0:
				var glow: float = COUNT_GLOW[mini(count, COUNT_GLOW.size()) - 1]
				color = Color(HELD if held.has(d) else CELL, glow)
			draw_rect(box, color)
			if count >= 2:
				draw_string(font, Vector2(box.position.x, box.get_center().y + float(small) * 0.36),
					str(count), HORIZONTAL_ALIGNMENT_CENTER, box.size.x, small, Color(0.04, 0.05, 0.1))
	if not held.is_empty():
		draw_string(font, Vector2(field.position.x, size.y - u * PAD_UNITS),
			HELD_NOTE, HORIZONTAL_ALIGNMENT_LEFT, field.size.x, small, Color(HELD, 0.85))

func _draw_risk(font: Font) -> void:
	var u := unit_px
	var pad := u * PAD_UNITS
	var x := size.x * MATRIX_SHARE + pad
	var w := maxf(size.x - x - pad, 1.0)
	var top := pad + u * TITLE_UNITS * 1.7
	var small := maxi(7, int(u * SMALL_UNITS))
	draw_string(font, Vector2(x, top + float(small)), RISK_CAPTION, HORIZONTAL_ALIGNMENT_LEFT, w, small, MUTED)
	var bar_top := top + u * 3.1
	var seg_gap := u * 0.5
	var seg_w := (w - seg_gap * 4.0) / 5.0
	var lit := lit_steps()
	for i in 5:
		var seg := StyleBoxFlat.new()
		seg.bg_color = STEP_COLORS[i] if i < lit else STEP_OFF
		seg.set_corner_radius_all(int(u * 0.3))
		draw_style_box(seg, Rect2(x + float(i) * (seg_w + seg_gap), bar_top, seg_w, u * 2.4))
	var risk := float(_state.get("risk", -1.0))
	var noted := String(_state.get("note", "")) != ""
	var word_px := maxi(9, int(u * WORD_UNITS))
	# Wort samt Prozent bleibt in der Spalte: ein langes Wort wird kleiner.
	var pct_w := font.get_string_size(percent_text(maxf(risk, 0.0), bool(_state.get("exact", false))), HORIZONTAL_ALIGNMENT_LEFT, -1, small).x + u
	while word_px > 9 and font.get_string_size(risk_text(), HORIZONTAL_ALIGNMENT_LEFT, -1, word_px).x + pct_w > w:
		word_px -= 1
	var word_color: Color = INK
	if noted or risk == 0.0:
		word_color = STEP_COLORS[0]
	elif risk > 0.0:
		word_color = STEP_COLORS[RerollOdds.risk_step(risk)]
	var base := bar_top + u * 2.4 + float(word_px) * 1.15
	draw_string(font, Vector2(x, base), risk_text(), HORIZONTAL_ALIGNMENT_LEFT, w, word_px, word_color)
	if risk >= 0.0 and not noted:
		var word_w := font.get_string_size(risk_text(), HORIZONTAL_ALIGNMENT_LEFT, -1, word_px).x
		draw_string(font, Vector2(x + word_w + u, base),
			percent_text(risk, bool(_state.get("exact", false))),
			HORIZONTAL_ALIGNMENT_LEFT, -1, small, MUTED)
	var outs: Array = _state.get("outs", [])
	var line := base + float(small) * 1.6
	for i in mini(outs.size(), MAX_OUTS):
		var out: Dictionary = outs[i]
		draw_string(font, Vector2(x, line + float(i) * float(small) * 1.35),
			"%s %s" % [String(out["label"]), percent_text(float(out["chance"]), true)],
			HORIZONTAL_ALIGNMENT_LEFT, w, small, STEP_COLORS[0])
