class_name TitleView
extends Control
## Das Titel-HUD: Startbildschirm, Pausenmenü UND Ende-Bildschirm, gezeigt als
## Seite des Hubs (siehe HubView.attach_panel). Karten auf derselben Fläche -
## Menü, Einstellungen, Credits, Spielende, Prestige, Rückfrage; sichtbar ist
## immer genau eine. Nach dem Ende eines Laufs ist die Ende-Karte die HEIMAT-Karte:
## der Rückweg endet dort, nicht im Menü.
##
## Die Titelkamera zeigt das ganze Hub-Fenster; der Inhalt sitzt mittig darin
## und lässt oben und unten Luft - der Rahmen soll als Rahmen lesbar bleiben.

## STARTEN auf der Karte vor dem Lauf: PrestigeView, ohne Prestige.ENABLED NewRunView (NEUER LAUF).
signal new_game_requested
signal resume_requested
## AUFGEBEN ist bestätigt (auch über „Neues Spiel“ mitten im Lauf).
signal give_up_requested
signal quit_requested
## FORTSCHRITT LÖSCHEN ist bestätigt.
signal wipe_requested
## Ein Regler wurde bewegt; anwenden und sichern tut scene_root (die Ansicht
## selbst fasst weder Engine noch Dateisystem an).
signal settings_changed
## Wahlen stehen offen: jeder Weg in einen Lauf führt erst zu ihnen.
signal choices_requested

enum Card { MENU, SETTINGS, CREDITS, GAME_OVER, PRESTIGE, GIVE_UP, WIPE }

const TITLE_GLOW := Color(1.7, 1.8, 2.0)   # überhelles Weiß (blüht)
const ACCENT := Color("#8be9fd")
const PINK := Color("#ff79c6")
const TEXT_COLOR := Color(1.2, 1.2, 1.18)
const LOSS := Color(1.7, 0.5, 0.42)  # überhelles Rot (blüht)

const WON_HEADING := "LAUF GESCHAFFT"
const RUN_LOST_HEADING := "LAUFZIEL VERFEHLT"
const GIVEN_UP_HEADING := "AUFGEGEBEN"
const BEST_WORD := "NEUER BESTWERT"
const NO_GOAL_LINE := "Kein Viertel geschafft: kein Prestige"

const WIPE_TEXT := "Prestige, Aufwertungen, Ausbauten und Bestwerte\nsind weg, der laufende Lauf endet ohne Auszahlung.\nDas läßt sich nicht zurücknehmen."
const WIPE_PLAIN := "Deine Bestwerte und die höheren Startkosten\nsind weg, der laufende Lauf endet ohne Wertung.\nDas läßt sich nicht zurücknehmen."
const WIPE_KEEPS := "Die Einstellungen bleiben."

## Der Beleg der Ende-Karte in u.
const RECEIPT_WIDE := 74.0
const RECEIPT_ROW := 5.6
const RECEIPT_TOTAL := 12.0
const RECEIPT_PAD := 2.4
const MAX_RECEIPT_LINES := 4

## Ohne Prestige.ENABLED steht dort das ERGEBNIS: Laufziel, Bestwert, die Ausbauten des Laufs.
const GOAL_WORD := "Laufziel"
const WAYS_WORD := "AUSBAUTEN"
const MAX_WAY_LINES := 7
const WAY_ROW := 5.0
const RESULT_WIDE := 86.0
const RESULT_GAP := 2.0

var settings: GameSettings = GameSettings.new()

var resume_button: Button
## „2 WAHLEN OFFEN“, nur solange welche offen sind.
var choices_button: Button
var new_game_button: Button
var volume_slider: HSlider
var volume_value: Label
var music_slider: HSlider
var music_value: Label
var sfx_slider: HSlider
var sfx_value: Label
var fullscreen_check: BaseButton
var speed_slider: HSlider
var speed_value: Label
var game_over_heading: Label
var game_over_button: Button
var game_over_result: Label
var game_over_round: Label
var game_over_level: Label
## „14 · 12 · 13 · 11“, die Level je Viertel.
var game_over_quarters: Label
var game_over_best: Label
var receipt_total: Label
var prestige_view: PrestigeView
var give_up_button: Button
var give_up_amount: Label
var give_up_confirm: Button
var wipe_button: Button
var wipe_confirm: Button

var _cards := {}  # Card -> Control
var _card: Card = Card.MENU
## Karte, auf die der Rückweg führt - nach einer verlorenen Partie das Ende.
var _home_card: Card = Card.MENU
var _built := false
var _receipt: Control
var _receipt_lines: Array[Dictionary] = []  # {name, value}
var _receipt_rule: ColorRect
var _receipt_mark: PrestigeView.Mark
var _way_head: Label
var _way_lines: Array[Dictionary] = []  # {name, value}
## Ein Lauf lebt und ließe sich aufgeben; amount = was er jetzt zahlte.
var _run_alive := false
var _give_up_worth := 0.0
## Offene Wahlen des letzten Laufs.
var _choices_open := 0

## Baut die Karten passend zur (vom Hub gesetzten) Größe - einmalig.
func layout() -> void:
	if _built:
		return
	_built = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var u := size.x / 100.0
	_cards[Card.MENU] = _build_menu(u)
	_cards[Card.SETTINGS] = _build_settings(u)
	_cards[Card.CREDITS] = _build_credits(u)
	_cards[Card.GAME_OVER] = _build_game_over(u)
	_cards[Card.PRESTIGE] = _build_prestige()
	_cards[Card.GIVE_UP] = _build_give_up(u)
	_cards[Card.WIPE] = _build_wipe(u)
	show_card(Card.MENU)

## Übernimmt die geladenen Einstellungen (Regler/Schalter folgen den Werten).
func set_settings(loaded: GameSettings) -> void:
	settings = loaded
	if volume_slider != null:
		volume_slider.set_value_no_signal(settings.master_volume)
		music_slider.set_value_no_signal(settings.music_volume)
		sfx_slider.set_value_no_signal(settings.sfx_volume)
		_refresh_volume_value()
	if fullscreen_check != null:
		fullscreen_check.set_pressed_no_signal(settings.fullscreen)
		_refresh_fullscreen_label()
	if speed_slider != null:
		speed_slider.set_value_no_signal(settings.animation_speed)
		_refresh_speed_value()

## "Weiterspielen" gibt es nur, wenn hinter dem Menü ein Lauf wartet.
func set_resumable(on: bool) -> void:
	if resume_button != null:
		resume_button.visible = on

## Ob hinter dem Menü ein Lauf wartet (am Startbildschirm nicht).
func is_resumable() -> bool:
	return resume_button != null and resume_button.visible

func show_card(card: Card) -> void:
	_card = card
	for key: Card in _cards:
		_cards[key].visible = key == card

## Zeigt die Heimat-Karte (Menü, nach einer verlorenen Partie das Ende).
func show_home() -> void:
	show_card(_home_card)

## Rechtsklick/Escape auf einer Unterkarte: zurück zur Heimat (true = verbraucht).
func go_back() -> bool:
	if _card == _home_card:
		return false
	show_home()
	return true

## Die Karte zwischen den Läufen; ihren Stand schreibt scene_root in prestige_view.
func show_prestige() -> void:
	show_card(Card.PRESTIGE)

## AUFGEBEN steht nur, solange ein Lauf lebt. amount = GameRun.stage_state()["prestige"]["now"], 0 = zahlt nichts.
func set_give_up(on: bool, amount: float) -> void:
	_run_alive = on
	_give_up_worth = amount
	if give_up_button == null:
		return
	give_up_button.visible = on
	give_up_amount.text = give_up_text(amount)
	give_up_amount.modulate = PrestigeView.PRESTIGE_COLOR if amount > 0.0 and Prestige.ENABLED else TEXT_COLOR
	if not on and _card == Card.GIVE_UP:
		show_home()

## Offene Wahlen des letzten Laufs (Prestige.choices_open).
func set_choices_open(n: int) -> void:
	_choices_open = maxi(0, n)
	if choices_button != null:
		choices_button.visible = _choices_open > 0
		choices_button.text = choices_text(_choices_open)

static func choices_text(n: int) -> String:
	return "1 WAHL OFFEN" if n == 1 else "%d WAHLEN OFFEN" % n

## Führt way in den Lauf, außer es stehen Wahlen offen: dann erst zu ihnen.
func _into_run(way: Signal) -> void:
	if _choices_open > 0:
		choices_requested.emit()
	else:
		way.emit()

static func give_up_text(amount: float) -> String:
	if not Prestige.ENABLED:
		return "Der Lauf ist dann zu Ende.\nSein Level zählt für deinen Bestwert."
	if amount <= 0.0:
		return "Noch kein Viertel geschafft:\nder Lauf zahlt kein Prestige."
	return "Aufgeben: +%s Prestige" % BigNumber.short(amount)

## „Neues Spiel“: mitten im Lauf erst die Rückfrage, sonst zur Karte vor dem Lauf.
func _on_new_game() -> void:
	if _choices_open > 0:
		choices_requested.emit()
	elif _run_alive:
		show_card(Card.GIVE_UP)
	else:
		show_prestige()

## Der Lauf ist zu Ende: die Ende-Karte wird zur Heimat, "Weiterspielen" fällt weg.
## state = GameRun.stage_state(), nach dem Sieg stage_state(true), payout = der Beleg aus Prestige.book_run ({} = ohne Rechnung).
func show_game_over(state: Dictionary, best_hand := 0.0, payout: Dictionary = {}) -> void:
	var given_up := bool(payout.get("given_up", false))
	var won := bool(payout.get("won", false))
	game_over_heading.text = WON_HEADING if won else GIVEN_UP_HEADING if given_up else lost_heading(state)
	game_over_heading.modulate = CasinoStyle.GOLD if won else ACCENT if given_up else LOSS
	game_over_level.text = "LEVEL %d" % int(payout.get("level", StageText.goal_of(state).get("run", {}).get("level", 0)))
	game_over_quarters.text = quarters_text(state, payout)
	game_over_quarters.visible = game_over_quarters.text != ""
	game_over_best.visible = bool(payout.get("best", false))
	game_over_result.text = "" if won or given_up else StageText.lost_text(String(state.get("lost_reason", "")), state)
	game_over_result.visible = game_over_result.text != ""
	game_over_round.text = "Etappe %d · beste Hand %s" % [int(state.get("number", 1)), StageText.points(best_hand)]
	_write_receipt(payout)
	_end_run()

## Welches der beiden Ziele fehlte: wer im letzten Viertel dessen Pflicht hat, dem fehlt nur das Laufziel.
static func lost_heading(state: Dictionary) -> String:
	var goal := StageText.goal_of(state)
	var quarter := int(goal.get("quarter", 1))
	if quarter >= Stage.QUARTERS and int(goal["level"]) >= int(goal["due"]):
		return RUN_LOST_HEADING
	return "VIERTEL %d VERFEHLT" % quarter

## Die geschafften Viertel aus dem Beleg, dazu das angefangene aus dem Stand.
static func quarters_text(state: Dictionary, payout: Dictionary) -> String:
	var parts: Array[String] = []
	for levels: int in payout.get("quarters", []):
		parts.append(str(levels))
	var goal := StageText.goal_of(state)
	var begun := int(goal.get("level", 0)) > 0 or String(state.get("phase", "")) in ["running", "lost"]
	if begun and parts.size() < int(goal.get("quarter", 0)):
		parts.append(str(int(goal["level"])))
	return " · ".join(parts)

func _end_run() -> void:
	set_resumable(false)
	set_give_up(false, 0.0)
	_home_card = Card.GAME_OVER
	show_card(Card.GAME_OVER)

## Frischer Lauf: das Ende ist keine Heimat mehr.
func clear_game_over() -> void:
	_home_card = Card.MENU
	if _card in [Card.GAME_OVER, Card.PRESTIGE, Card.GIVE_UP]:
		show_card(Card.MENU)

# --- Karten ------------------------------------------------------------------

## Gemeinsames Gerüst: mittig zentrierte Spalte, damit der Beschnitt oben und
## unten nichts vom Inhalt abschneidet.
func _make_card(u: float) -> VBoxContainer:
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	var column := VBoxContainer.new()
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", int(u * 1.6))
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.add_child(column)
	return column

func _build_menu(u: float) -> Control:
	var column := _make_card(u)

	var title := Label.new()
	title.name = "TitleLabel"
	title.text = "F U M B L E"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", int(u * 12.0))
	title.modulate = TITLE_GLOW
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(title)

	var subtitle := Label.new()
	subtitle.text = "Würfel-Roguelike"
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.add_theme_font_size_override("font_size", int(u * 3.6))
	subtitle.modulate = Color(PINK.r, PINK.g, PINK.b, 0.9)
	subtitle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(subtitle)

	column.add_child(_make_gap(u * 3.5))

	choices_button = _make_button(column, "", PrestigeView.PRESTIGE_COLOR, PrestigeView.PRESTIGE_COLOR.darkened(0.6), u,
		func() -> void: choices_requested.emit())
	choices_button.visible = false
	resume_button = _make_button(column, "Weiterspielen", CasinoStyle.GREEN, CasinoStyle.GREEN_DARK, u,
		func() -> void: _into_run(resume_requested))
	resume_button.visible = false
	new_game_button = _make_button(column, "Neues Spiel", CasinoStyle.GOLD, CasinoStyle.GOLD_DARK, u, _on_new_game)
	_make_button(column, "Einstellungen", CasinoStyle.PURPLE, CasinoStyle.PURPLE_DARK, u,
		func() -> void: show_card(Card.SETTINGS))
	_make_button(column, "Credits", CasinoStyle.BLUE, CasinoStyle.BLUE_DARK, u,
		func() -> void: show_card(Card.CREDITS))
	give_up_button = _make_button(column, "Aufgeben", CasinoStyle.DISABLED_FILL.lightened(0.12), CasinoStyle.DISABLED_BORDER.lightened(0.15), u,
		func() -> void: show_card(Card.GIVE_UP))
	give_up_button.visible = false
	_make_button(column, "Beenden", CasinoStyle.RED, CasinoStyle.RED_DARK, u,
		func() -> void: quit_requested.emit())
	return column.get_parent()

func _build_settings(u: float) -> Control:
	var column := _make_card(u)
	column.add_child(_make_heading("Einstellungen", u))
	column.add_child(_make_gap(u * 1.5))

	volume_slider = _make_volume_slider(u, settings.master_volume, _on_volume_changed)
	volume_value = _make_volume_value(u)
	column.add_child(_make_row("Lautstärke", u, [volume_slider, volume_value]))
	music_slider = _make_volume_slider(u, settings.music_volume, _on_music_changed)
	music_value = _make_volume_value(u)
	column.add_child(_make_row("Musik", u, [music_slider, music_value]))
	sfx_slider = _make_volume_slider(u, settings.sfx_volume, _on_sfx_changed)
	sfx_value = _make_volume_value(u)
	column.add_child(_make_row("Effekte", u, [sfx_slider, sfx_value]))
	_refresh_volume_value()

	# Schalt-Knopf statt CheckButton: dessen Theme-Symbol wüchse nicht mit u und
	# bliebe auf dem hochaufgelösten Display ein Krümel.
	fullscreen_check = Button.new()
	fullscreen_check.toggle_mode = true
	fullscreen_check.focus_mode = Control.FOCUS_NONE
	fullscreen_check.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	fullscreen_check.custom_minimum_size = Vector2(u * 16.0, u * 7.0)
	fullscreen_check.set_pressed_no_signal(settings.fullscreen)
	CasinoStyle.style_button(fullscreen_check, CasinoStyle.BLUE, CasinoStyle.BLUE_DARK, int(u * 3.6))
	fullscreen_check.toggled.connect(_on_fullscreen_toggled)
	_refresh_fullscreen_label()
	column.add_child(_make_row("Vollbild", u, [fullscreen_check]))

	speed_slider = _make_volume_slider(u, settings.animation_speed, _on_speed_changed)
	speed_slider.min_value = GameSettings.SPEED_MIN
	speed_slider.max_value = GameSettings.SPEED_MAX
	speed_slider.step = 0.25
	speed_slider.set_value_no_signal(settings.animation_speed)
	speed_value = _make_volume_value(u)
	column.add_child(_make_row("Tempo", u, [speed_slider, speed_value]))
	_refresh_speed_value()

	column.add_child(_make_gap(u * 2.0))
	wipe_button = _make_button(column, "Fortschritt löschen", CasinoStyle.RED, CasinoStyle.RED_DARK, u,
		func() -> void: show_card(Card.WIPE))
	_make_button(column, "Zurück", CasinoStyle.PURPLE, CasinoStyle.PURPLE_DARK, u,
		func() -> void: show_card(Card.MENU))
	return column.get_parent()

func _build_game_over(u: float) -> Control:
	var column := _make_card(u)
	# Mit vollen Ausbau-Zeilen ist diese Karte die höchste.
	column.add_theme_constant_override("separation", int(u * 0.8))

	game_over_heading = Label.new()
	game_over_heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	game_over_heading.add_theme_font_size_override("font_size", int(u * 6.4))
	game_over_heading.modulate = LOSS
	game_over_heading.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(game_over_heading)

	var figures := HBoxContainer.new()
	figures.alignment = BoxContainer.ALIGNMENT_CENTER
	figures.add_theme_constant_override("separation", int(u * 3.0))
	figures.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(figures)
	game_over_level = CasinoStyle.label("", u * 9.5, TITLE_GLOW)
	figures.add_child(game_over_level)
	game_over_best = CasinoStyle.label(BEST_WORD, u * 3.4, CasinoStyle.GOLD)
	game_over_best.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	game_over_best.visible = false
	figures.add_child(game_over_best)
	game_over_quarters = CasinoStyle.label("", u * 5.0, ACCENT, HORIZONTAL_ALIGNMENT_CENTER)
	column.add_child(game_over_quarters)

	game_over_result = Label.new()
	game_over_result.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	game_over_result.add_theme_font_size_override("font_size", int(u * 3.6))
	game_over_result.modulate = TEXT_COLOR
	game_over_result.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(game_over_result)

	game_over_round = Label.new()
	game_over_round.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	game_over_round.add_theme_font_size_override("font_size", int(u * 3.6))
	game_over_round.modulate = Color(ACCENT.r, ACCENT.g, ACCENT.b, 0.85)
	game_over_round.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(game_over_round)

	_receipt = _build_receipt(u) if Prestige.ENABLED else _build_result(u)
	column.add_child(_receipt)

	column.add_child(_make_gap(u * 1.5))
	game_over_button = _make_button(column, "Prestige und neues Spiel" if Prestige.ENABLED else "Neues Spiel", CasinoStyle.GOLD, CasinoStyle.GOLD_DARK, u, show_prestige)
	game_over_button.custom_minimum_size.x = u * 58.0
	_make_button(column, "Menü", CasinoStyle.PURPLE, CasinoStyle.PURPLE_DARK, u,
		func() -> void: show_card(Card.MENU))
	return column.get_parent()

func _build_receipt(u: float) -> Control:
	var host := Control.new()
	host.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var ground := PrestigeView.put_panel(host, Rect2(), u * 0.1, Color(PrestigeView.PRESTIGE_COLOR, 0.55))
	ground.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var inner := (RECEIPT_WIDE - RECEIPT_PAD * 2.0) * u
	for i in MAX_RECEIPT_LINES:
		var y := (RECEIPT_PAD * 0.6 + RECEIPT_ROW * i) * u
		_receipt_lines.append({
			"name": PrestigeView.put_label(host, Rect2(RECEIPT_PAD * u, y, inner * 0.62, RECEIPT_ROW * u), "", u * 3.6, TEXT_COLOR),
			"value": PrestigeView.put_label(host, Rect2(RECEIPT_PAD * u + inner * 0.62, y, inner * 0.38, RECEIPT_ROW * u), "", u * 3.8,
				TEXT_COLOR, HORIZONTAL_ALIGNMENT_RIGHT)})
	_receipt_rule = ColorRect.new()
	_receipt_rule.color = Color(PrestigeView.PRESTIGE_COLOR, 0.4)
	_receipt_rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_receipt_rule.size = Vector2(inner, maxf(1.0, u * 0.25))
	host.add_child(_receipt_rule)
	receipt_total = PrestigeView.put_label(host, Rect2(RECEIPT_PAD * u, 0.0, inner, RECEIPT_TOTAL * u), "", u * 9.0,
		PrestigeView.PRESTIGE_COLOR, HORIZONTAL_ALIGNMENT_CENTER)
	_receipt_mark = PrestigeView.put_mark(host, Rect2(0.0, 0.0, u * 6.4, u * 6.4), PrestigeView.Mark.PRESTIGE, PrestigeView.PRESTIGE_COLOR)
	return host

## Die Rechnung der Auszahlung, nur Zeilen, die etwas ändern: [{name, value}].
static func receipt_lines(payout: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if payout.is_empty():
		return out
	if float(payout["total"]) <= 0.0:
		return [{"name": NO_GOAL_LINE, "value": ""}]
	var plain := float(payout["step_bonus"]) <= 1.0 and float(payout["deal_bonus"]) <= 1.0
	var base := float(payout["base"])
	# Ohne Faktoren ist die Basis das Ergebnis und rundet wie dieses auf; sonst zeigt eine kleine ihre Nachkommastelle.
	var shown := BigNumber.short(ceilf(base - 1.0e-9)) if plain or base >= 100.0 else BigNumber.decimal(base, 1)
	out.append({"name": "Level %d² / 10" % int(payout["level"]), "value": "= " + shown})
	if float(payout["step_bonus"]) > 1.0:
		out.append({"name": "Startkosten", "value": PrestigeView.bonus_text(float(payout["step_bonus"]))})
	if float(payout["deal_bonus"]) > 1.0:
		out.append({"name": "Angebote", "value": PrestigeView.bonus_text(float(payout["deal_bonus"]))})
	if bool(payout.get("first", false)):
		out.append({"name": "Allererster Lauf", "value": "mindestens " + BigNumber.short(float(payout["total"]))})
	return out

func _build_result(u: float) -> Control:
	var host := Control.new()
	host.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var ground := PrestigeView.put_panel(host, Rect2(), u * 0.1, Color(ACCENT, 0.55))
	ground.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_receipt_rule = ColorRect.new()
	_receipt_rule.color = Color(ACCENT, 0.3)
	_receipt_rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host.add_child(_receipt_rule)
	for i in 2:
		_receipt_lines.append(_put_line(host, u, 0.62, u * 3.8))
	_way_head = PrestigeView.put_label(host, Rect2(0.0, 0.0, RESULT_WIDE * u, u * WAY_ROW), WAYS_WORD, u * 3.0, PrestigeView.MUTED)
	for i in MAX_WAY_LINES:
		_way_lines.append(_put_line(host, u, 0.34, u * 3.5))
	return host

## Eine Zeile des Ergebnisses: links der Name auf dem Anteil share, rechts der Wert.
func _put_line(host: Control, u: float, share: float, px: float) -> Dictionary:
	var inner := (RESULT_WIDE - RECEIPT_PAD * 2.0) * u
	return {"name": PrestigeView.put_label(host, Rect2(RECEIPT_PAD * u, 0.0, inner * share - RESULT_GAP * u, WAY_ROW * u), "", px, TEXT_COLOR),
		"value": PrestigeView.put_label(host, Rect2(RECEIPT_PAD * u + inner * share, 0.0, inner * (1.0 - share), WAY_ROW * u), "", px,
			TEXT_COLOR, HORIZONTAL_ALIGNMENT_RIGHT)}

## Das Ergebnis eines Laufs: [{name, value}], das zweite ist der Bestwert seiner Stufe.
static func result_lines(receipt: Dictionary) -> Array[Dictionary]:
	var best := int(receipt.get("step_best", 0))
	return [{"name": GOAL_WORD, "value": "%d von %d" % [int(receipt.get("level", 0)), int(receipt.get("run_goal", Stage.RUN_GOAL))]},
		{"name": "Bestwert auf Stufe %d" % (int(receipt.get("step", 0)) + 1),
			"value": "Sieg mit Level %d" % best if bool(receipt.get("step_won", false)) else "Level %d" % best}]

## Die Ausbauten des Laufs in Kauffolge: [{name („Hausjoker“), value („Krit ×2“), tint (Seltenheit der Richtung)}]; was nicht
## mehr paßt, zählt die letzte Zeile.
static func way_lines(ways: Array) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for way: String in ways:
		var charm := Charm.all().filter(func(each: Charm) -> bool: return each.id == CharmWay.base_of(way))
		if charm.is_empty() or not CharmWay.CATALOG.has(way):
			continue
		out.append({"name": (charm[0] as Charm).display_name, "value": CharmWay.short(way),
			"tint": PrestigeView._ldr(Pack.rarity_color(Pack.RARITY_KEYS.find(CharmWay.rarity_of(way))))})
	if out.size() > MAX_WAY_LINES:
		var more := out.size() - MAX_WAY_LINES + 1
		out.resize(MAX_WAY_LINES - 1)
		out.append({"name": "und %d weitere" % more, "value": "", "tint": TEXT_COLOR})
	return out

func _write_result(receipt: Dictionary) -> void:
	var u := size.x / 100.0
	var y := RECEIPT_PAD * 0.8 * u
	var lines := result_lines(receipt)
	for i in lines.size():
		_write_line(_receipt_lines[i], lines[i], y)
		y += WAY_ROW * u
	_receipt_lines[1]["value"].modulate = CasinoStyle.GOLD if bool(receipt.get("best", false)) else TEXT_COLOR
	var ways := way_lines(receipt.get("ways", []))
	_receipt_rule.visible = not ways.is_empty()
	_way_head.visible = not ways.is_empty()
	if not ways.is_empty():
		var inner := (RESULT_WIDE - RECEIPT_PAD * 2.0) * u
		y += RECEIPT_PAD * 0.5 * u
		_receipt_rule.position = Vector2(RECEIPT_PAD * u, y)
		_receipt_rule.size = Vector2(inner, maxf(1.0, u * 0.25))
		y += RECEIPT_PAD * 0.4 * u
		_way_head.position = Vector2(RECEIPT_PAD * u, y)
		_way_head.size = Vector2(inner, WAY_ROW * u)
		y += WAY_ROW * u
	for i in _way_lines.size():
		for label: Label in _way_lines[i].values():
			label.visible = i < ways.size()
		if i < ways.size():
			_write_line(_way_lines[i], ways[i], y)
			_way_lines[i]["value"].modulate = ways[i]["tint"]
			y += WAY_ROW * u
	_receipt.custom_minimum_size = Vector2(RESULT_WIDE * u, y + RECEIPT_PAD * 0.8 * u)

func _write_line(row: Dictionary, data: Dictionary, y: float) -> void:
	for part: String in ["name", "value"]:
		row[part].position.y = y
		PrestigeView.write(row[part], String(data[part]))

func _write_receipt(payout: Dictionary) -> void:
	_receipt.visible = not payout.is_empty()
	if payout.is_empty():
		return
	if not Prestige.ENABLED:
		_write_result(payout)
		return
	var u := size.x / 100.0
	var lines := receipt_lines(payout)
	for i in _receipt_lines.size():
		var row := _receipt_lines[i]
		var alone: bool = i < lines.size() and lines[i]["value"] == ""
		row["name"].size.x = (RECEIPT_WIDE - RECEIPT_PAD * 2.0) * u * (1.0 if alone else 0.62)
		PrestigeView.write(row["name"], String(lines[i]["name"]) if i < lines.size() else "")
		PrestigeView.write(row["value"], String(lines[i]["value"]) if i < lines.size() else "")
	var y := (RECEIPT_PAD * 1.2 + RECEIPT_ROW * lines.size()) * u
	_receipt_rule.position = Vector2(RECEIPT_PAD * u, y)
	var total := float(payout["total"])
	PrestigeView.write(receipt_total, ("+" if total > 0.0 else "") + BigNumber.short(total))
	var mark := _receipt_mark.size.x
	receipt_total.position = Vector2(RECEIPT_PAD * u + mark * 0.6, y + u * 0.6)
	_receipt_mark.position = Vector2(receipt_total.position.x + (receipt_total.size.x - PrestigeView.text_size(receipt_total).x) * 0.5 - mark * 1.2,
		receipt_total.position.y + (receipt_total.size.y - mark) * 0.5)
	_receipt.custom_minimum_size = Vector2(RECEIPT_WIDE * u, y + (RECEIPT_TOTAL + RECEIPT_PAD * 0.6) * u)

func _build_prestige() -> Control:
	prestige_view = PrestigeView.new() if Prestige.ENABLED else NewRunView.new()
	add_child(prestige_view)
	prestige_view.size = size
	prestige_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	prestige_view.layout()
	prestige_view.start_requested.connect(func() -> void: _into_run(new_game_requested))
	prestige_view.back_requested.connect(func() -> void: show_card(Card.MENU))
	return prestige_view

func _build_give_up(u: float) -> Control:
	var column := _make_card(u)
	column.add_child(_make_heading("Lauf aufgeben?", u))
	column.add_child(_make_gap(u * 1.0))
	give_up_amount = CasinoStyle.label("", u * 4.6, TEXT_COLOR, HORIZONTAL_ALIGNMENT_CENTER)
	column.add_child(give_up_amount)
	column.add_child(_make_gap(u * 2.5))
	give_up_confirm = _make_button(column, "Aufgeben", CasinoStyle.RED, CasinoStyle.RED_DARK, u,
		func() -> void: give_up_requested.emit())
	_make_button(column, "Zurück", CasinoStyle.PURPLE, CasinoStyle.PURPLE_DARK, u,
		func() -> void: show_card(Card.MENU))
	return column.get_parent()

## ZURÜCK liegt, wo eben „Fortschritt löschen“ lag: ein Doppelklick darf nicht bestätigen.
func _build_wipe(u: float) -> Control:
	var column := _make_card(u)
	column.add_child(_make_heading("Fortschritt löschen?", u))
	column.add_child(_make_gap(u * 1.0))
	column.add_child(CasinoStyle.label(WIPE_TEXT if Prestige.ENABLED else WIPE_PLAIN, u * 3.8, TEXT_COLOR, HORIZONTAL_ALIGNMENT_CENTER))
	column.add_child(CasinoStyle.label(WIPE_KEEPS, u * 3.6, ACCENT, HORIZONTAL_ALIGNMENT_CENTER))
	column.add_child(_make_gap(u * 2.5))
	wipe_confirm = _make_button(column, "Alles löschen" if Prestige.ENABLED else "Löschen", CasinoStyle.RED, CasinoStyle.RED_DARK, u,
		func() -> void: wipe_requested.emit())
	_make_button(column, "Zurück", CasinoStyle.PURPLE, CasinoStyle.PURPLE_DARK, u,
		func() -> void: show_card(Card.SETTINGS))
	return column.get_parent()

func _build_credits(u: float) -> Control:
	var column := _make_card(u)
	column.add_child(_make_heading("Credits", u))
	column.add_child(_make_gap(u * 1.5))
	for line in ["Fumble", "Entwicklung: Tristan Steffen", "Gebaut mit Godot 4.7"]:
		var label := Label.new()
		label.text = line
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.add_theme_font_size_override("font_size", int(u * 3.8))
		label.modulate = TEXT_COLOR
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		column.add_child(label)
	column.add_child(_make_gap(u * 2.0))
	_make_button(column, "Zurück", CasinoStyle.PURPLE, CasinoStyle.PURPLE_DARK, u,
		func() -> void: show_card(Card.MENU))
	return column.get_parent()

# --- Bausteine ---------------------------------------------------------------

func _make_heading(text: String, u: float) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", int(u * 7.0))
	label.modulate = ACCENT
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label

func _make_gap(height: float) -> Control:
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, height)
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return gap

## Beschriftete Zeile: Text links, Bedienelemente rechts.
func _make_row(text: String, u: float, controls: Array) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", int(u * 2.0))
	row.custom_minimum_size = Vector2(u * 62.0, u * 7.0)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var label := Label.new()
	label.text = text
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.add_theme_font_size_override("font_size", int(u * 4.0))
	label.modulate = TEXT_COLOR
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(label)
	for control: Control in controls:
		row.add_child(control)
	return row

func _make_volume_slider(u: float, value: float, on_changed: Callable) -> HSlider:
	var slider := HSlider.new()
	slider.min_value = 0.0
	slider.max_value = 1.0
	slider.step = 0.05
	slider.value = value
	slider.custom_minimum_size = Vector2(u * 34.0, u * 4.5)
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	slider.modulate = ACCENT
	slider.value_changed.connect(on_changed)
	return slider

func _make_volume_value(u: float) -> Label:
	var label := Label.new()
	label.custom_minimum_size = Vector2(u * 9.0, 0)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	label.add_theme_font_size_override("font_size", int(u * 3.6))
	label.modulate = TEXT_COLOR
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label

func _make_button(parent: Control, text: String, accent: Color, dark: Color,
		u: float, on_pressed: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.custom_minimum_size = Vector2(u * 48.0, u * 7.0)
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	CasinoStyle.style_button(button, accent, dark, int(u * 4.0))
	button.pressed.connect(on_pressed)
	parent.add_child(button)
	return button

# --- Einstellungen melden ----------------------------------------------------

func _on_volume_changed(value: float) -> void:
	settings.master_volume = value
	_refresh_volume_value()
	settings_changed.emit()

func _on_music_changed(value: float) -> void:
	settings.music_volume = value
	_refresh_volume_value()
	settings_changed.emit()

func _on_sfx_changed(value: float) -> void:
	settings.sfx_volume = value
	_refresh_volume_value()
	settings_changed.emit()

func _on_fullscreen_toggled(pressed: bool) -> void:
	settings.fullscreen = pressed
	_refresh_fullscreen_label()
	settings_changed.emit()

func _on_speed_changed(value: float) -> void:
	settings.animation_speed = value
	_refresh_speed_value()
	settings_changed.emit()

func _refresh_speed_value() -> void:
	if speed_value != null:
		speed_value.text = String.num(settings.animation_speed, 2).replace(".", ",") + "×"

func _refresh_fullscreen_label() -> void:
	if fullscreen_check != null:
		fullscreen_check.text = "an" if fullscreen_check.button_pressed else "aus"

func _refresh_volume_value() -> void:
	if volume_value == null:
		return
	volume_value.text = _percent(settings.master_volume)
	music_value.text = _percent(settings.music_volume)
	sfx_value.text = _percent(settings.sfx_volume)

func _percent(linear: float) -> String:
	return "%d%%" % roundi(linear * 100.0)
