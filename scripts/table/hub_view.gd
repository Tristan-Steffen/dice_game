class_name HubView
extends Control
## Der HUB auf dem Tisch-Display: reservierter Abschnitt unter der Grube mit
## der Lauf-Übersicht als HOME-SEITE und beliebig vielen angehängten SEITEN
## (Shop, Gravur-Station - siehe attach_panel). Der Hub ist der EINZIGE
## Verwalter seiner Fläche: zu jeder Zeit genau eine Seite ODER Home, nie
## mehreres; verdrängte Seiten kehren beim Schließen der verdrängenden zurück.
## Alle Maße leiten sich aus der eigenen Größe ab (Einheit u = Breite/100).

## Einstellungen-Knopf gedrückt (Menü klappt auf/zu).
signal settings_pressed
## Einträge des Einstellungs-Menüs; scene_root verbindet die Aktionen.
signal new_game_requested
signal menu_requested
signal debug_win_round_requested
signal debug_fill_bar_requested
signal debug_add_stage_requested
signal debug_add_levels_requested
signal debug_money_requested
signal debug_energy_requested
signal debug_energy_cap_requested
signal debug_parts_requested
signal debug_random_faces_requested
signal debug_charms_requested
signal debug_way_requested
signal test_materials_requested
signal test_engravings_requested

## Aufschrift der Testlieferung - scene_root beschriftet seinen Zwilling damit.
const TEST_PACKS_LABEL := "🧪 +20 Stempel je Sorte"

## Farben des Displays.
const FRAME_COLOR := Color("#8be9fd")
const FRAME_BG := Color("#1a1836aa")
const TITLE_COLOR := Color("#ff79c6")
const TEXT_COLOR := Color(1.35, 1.35, 1.3)  # überhelles Weiß (Glow)
const ENERGY_COLOR := Color("#cf9bff")  # das Violett der Energie, gedämpft: überhell bliche die Schrift aus

var money_label: Label
## Mit Schulden klein unter dem Geld: der Rahmen, ohne die Kopfzeile zu verschieben.
var credit_label: Label
## Energie-Börse („6 / 20“ hinter dem Blitz).
var energy_label: Label

## Die Heimseite: Hände, das Rad der Viertel, die Beute.
var home: StageHomeView
var header: HBoxContainer
var footer: HBoxContainer
## Die Matrix des Neuwurfs: liegt ein Wurf, deckt sie die Mitte des Rads, solange der Zeiger auf der Beute steht.
var reroll_panel: RerollPanelView
## Der BESTAND (Charms, Expansions) über der Seite, solange an der Theke danach gefragt ist.
var loadout: LoadoutView
var _loadout_wide := INF
const MONEY_UNITS := 6.0
const ENERGY_UNITS := 4.4
const ENERGY_TEXT := "%d / %d"

## Einstellungen-Knopf unten rechts auf der Home-Seite (blendet mit ihr aus).
var settings_button: Button
## Aufklappbares Menü auf dem Display; öffnet nach OBEN über dem Knopf.
var settings_menu: PanelContainer
var debug_button: Button
var debug_menu: PanelContainer
var _test_materials_button: Button
var _test_engravings_button: Button
var _menu_u := 1.0  # Breiteneinheit, für die Neupositionierung gemerkt

## Der Home-Inhalt - sichtbar nur, solange keine Seite offen ist.
var content_root: Control

var _pages: Array[Control] = []
var _suppressed: Array[Control] = []  # verdrängte Seiten (LIFO), kehren zurück
var _page_shown: Dictionary = {}  # Control -> zuletzt bekanntes visible (entprellt)
var _switching := false  # wahr, während der Hub selbst Sichtbarkeiten umschaltet

var _built := false

var _frame_style: StyleBoxFlat
var _frame_tween: Tween
## Rahmen-Grundzustand: flash_frame und die Gold-Ladung kehren hierhin zurück.
var _frame_base_color := FRAME_COLOR
var _frame_bg := FRAME_BG
var _frame_base_width_u := 0.3

## Oben an die Wurfgrube gefügt: keine Oberkante, keine oberen Ecken.
var joined_top := false

func _set_frame_width(width: int) -> void:
	_frame_style.set_border_width_all(width)
	if joined_top:
		_frame_style.border_width_top = 0
		_frame_style.corner_radius_top_left = 0
		_frame_style.corner_radius_top_right = 0

## Baut den Inhalt passend zur (von TableScreen.place_hub gesetzten) Größe -
## einmalig, direkt nach dem Platzieren.
func layout() -> void:
	if _built:
		return
	_built = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE  # der Rahmen selbst schluckt nichts
	var u := size.x / 100.0

	var frame := Panel.new()
	frame.name = "Frame"
	frame.set_anchors_preset(Control.PRESET_FULL_RECT)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = FRAME_BG
	style.border_color = FRAME_COLOR
	style.set_border_width_all(maxi(2, int(u * 0.3)))
	style.set_corner_radius_all(int(u * 1.6))
	frame.add_theme_stylebox_override("panel", style)
	add_child(frame)
	_frame_style = style
	_set_frame_width(maxi(2, int(u * 0.3)))

	content_root = Control.new()
	content_root.name = "Home"
	content_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	content_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(content_root)
	home = StageHomeView.new()
	home.name = "StageHome"
	home.set_anchors_preset(Control.PRESET_FULL_RECT)
	content_root.add_child(home)

	# Oben links Geld und Energie, rechts daneben malt die Seite die Hände.
	header = HBoxContainer.new()
	header.name = "Header"
	header.add_theme_constant_override("separation", int(u * 1.2))
	header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content_root.add_child(header)
	money_label = CasinoStyle.label("$0", u * MONEY_UNITS, CasinoStyle.MONEY, HORIZONTAL_ALIGNMENT_LEFT)
	money_label.name = "MoneyLabel"
	header.add_child(money_label)
	credit_label = CasinoStyle.label("", u * 1.9, CasinoStyle.RED, HORIZONTAL_ALIGNMENT_LEFT)
	credit_label.name = "CreditLabel"
	credit_label.visible = false
	# Der Schuldrahmen steht klein auf der Grundlinie gleich hinter dem Geld.
	credit_label.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	credit_label.size_flags_vertical = Control.SIZE_FILL
	header.add_child(credit_label)
	var gap := Control.new()
	gap.custom_minimum_size.x = u * 2.0
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header.add_child(gap)
	var bolt := HubGlyph.new(HubGlyph.BOLT, ENERGY_COLOR)
	bolt.name = "EnergyBolt"
	bolt.custom_minimum_size = Vector2(u * 2.6, u * 4.0)
	bolt.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	header.add_child(bolt)
	energy_label = CasinoStyle.label(ENERGY_TEXT % [0, 0], u * ENERGY_UNITS, ENERGY_COLOR, HORIZONTAL_ALIGNMENT_LEFT)
	energy_label.name = "EnergyLabel"
	header.add_child(energy_label)

	reroll_panel = RerollPanelView.new()
	reroll_panel.name = "RerollPanel"
	reroll_panel.unit_px = u
	reroll_panel.visible = false
	content_root.add_child(reroll_panel)
	loadout = LoadoutView.new()
	loadout.name = "Bestand"
	loadout.unit_px = u
	content_root.add_child(loadout)

	# Fußzeile: nur das Menü, als Zeichen.
	footer = HBoxContainer.new()
	footer.name = "Footer"
	content_root.add_child(footer)
	footer.add_child(_make_h_spacer())
	settings_button = make_steel_button(footer, "SettingsButton", "", HubGlyph.MENU, u)
	settings_button.tooltip_text = "Menü"
	settings_button.custom_minimum_size = Vector2(u * 6.4, u * 5.4)
	(settings_button.get_node("Glyph") as Control).offset_left = u * 1.6
	(settings_button.get_node("Glyph") as Control).offset_right = u * 4.8
	settings_button.pressed.connect(_toggle_settings_menu)

	content_root.resized.connect(_layout_home)
	_layout_home()

	_menu_u = u
	_build_settings_menu(u)
	_build_debug_menu(u)

const STEEL := Color("#a9b4c4")
const STEEL_BG := Color(0.13, 0.15, 0.2, 0.92)

## Ein kleiner Stahl-Knopf der Fußzeile: gezeichnetes Zeichen links (glyph "" = keines), Wort rechts.
static func make_steel_button(footer: Control, node_name: String, text: String, glyph: String, u: float,
		accent: Color = STEEL, font_units := 2.1, primary := false) -> Button:
	var button := Button.new()
	button.name = node_name
	button.text = text
	button.tooltip_text = text
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT if glyph != "" else HORIZONTAL_ALIGNMENT_CENTER
	button.add_theme_font_size_override("font_size", int(u * font_units))
	if glyph != "":
		var icon := HubGlyph.new(glyph, accent)
		icon.name = "Glyph"
		icon.set_anchors_preset(Control.PRESET_LEFT_WIDE)
		icon.offset_left = u * 1.0
		icon.offset_right = u * 1.0 + u * 2.4
		icon.offset_top = u * 0.6
		icon.offset_bottom = -u * 0.6
		button.add_child(icon)
	style_steel_button(button, accent, u, primary)
	footer.add_child(button)
	return button

## Saum, Grund und Schrift eines Stahl-Knopfs - auch zum Umfärben (Sperre).
## primary: Saum voll und breiter, der Grund trägt einen Hauch des Akzents.
static func style_steel_button(button: Button, accent: Color, u: float, primary := false) -> void:
	var icon := button.get_node_or_null("Glyph") as HubGlyph
	var side := u * 2.4 if icon != null else 0.0
	var base := STEEL_BG.lerp(Color(accent.r * 0.35, accent.g * 0.35, accent.b * 0.35), 0.35) 		if primary else STEEL_BG
	for mode: String in ["normal", "hover", "pressed", "disabled"]:
		var box := StyleBoxFlat.new()
		box.bg_color = base.lightened(0.12) if mode == "hover" else (base.darkened(0.3) if mode == "pressed" else base)
		var rim := 1.0 if primary else (0.9 if mode == "hover" else 0.45)
		box.border_color = Color(accent, rim * (0.35 if mode == "disabled" else 1.0))
		box.set_border_width_all(maxi(1, int(u * (0.3 if primary else 0.18))))
		box.set_corner_radius_all(int(u * 0.8))
		box.content_margin_left = (side + u * 2.0) if icon != null else u * 1.6
		box.content_margin_right = u * 1.4 if icon != null else u * 1.6
		box.content_margin_top = u * 0.7
		box.content_margin_bottom = u * 0.7
		button.add_theme_stylebox_override(mode, box)
	for key: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		button.add_theme_color_override(key, accent.lightened(0.25))
	button.add_theme_color_override("font_disabled_color", Color(accent.lightened(0.25), 0.35))
	if icon != null:
		icon.tint = accent
		icon.queue_redraw()

## Baut ein Klapp-Menü (Kind der Hub-Fläche, anfangs verborgen); positioniert
## wird es erst beim Öffnen.
func _make_popup(node_name: String, u: float) -> VBoxContainer:
	var menu := PanelContainer.new()
	menu.name = node_name
	menu.visible = false
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#1a1836")  # wie FRAME_BG, aber deckend (Dropdown)
	style.border_color = FRAME_COLOR
	style.set_border_width_all(maxi(2, int(u * 0.3)))
	style.set_corner_radius_all(int(u * 1.2))
	style.set_content_margin_all(int(u * 1.6))
	menu.add_theme_stylebox_override("panel", style)
	add_child(menu)
	var box := VBoxContainer.new()
	box.name = "Box"
	box.add_theme_constant_override("separation", int(u * 1.4))
	menu.add_child(box)
	return box

## Nur echte Menü-Einträge; alles zum Testen steht im Debug-Menü.
func _build_settings_menu(u: float) -> void:
	var box := _make_popup("SettingsMenu", u)
	settings_menu = box.get_parent()
	_make_menu_button(box, "Hauptmenü", CasinoStyle.PURPLE, CasinoStyle.PURPLE_DARK,
		u, menu_requested.emit)
	_make_menu_button(box, "Neues Spiel", CasinoStyle.RED, CasinoStyle.RED_DARK,
		u, new_game_requested.emit)
	debug_button = _make_menu_button(box, "Debug", CasinoStyle.GOLD, CasinoStyle.GOLD_DARK, u, _toggle_debug_menu)
	debug_button.visible = OS.is_debug_build()

## Mehrfach-Klick-Einträge (keep_open) lassen das Menü offen.
func _build_debug_menu(u: float) -> void:
	var box := _make_popup("DebugMenu", u)
	debug_menu = box.get_parent()
	_make_menu_button(box, "Etappe gewinnen", CasinoStyle.BLUE, CasinoStyle.BLUE_DARK,
		u, debug_win_round_requested.emit)
	_make_menu_button(box, "Balken füllen", CasinoStyle.BLUE, CasinoStyle.BLUE_DARK,
		u, debug_fill_bar_requested.emit, true)
	_make_menu_button(box, "+1 Etappe", CasinoStyle.BLUE, CasinoStyle.BLUE_DARK,
		u, debug_add_stage_requested.emit, true)
	_make_menu_button(box, "+5 Level", CasinoStyle.BLUE, CasinoStyle.BLUE_DARK,
		u, debug_add_levels_requested.emit, true)
	_make_menu_button(box, "+100$", CasinoStyle.GREEN, CasinoStyle.GREEN_DARK,
		u, debug_money_requested.emit, true)
	# Der Speicherdeckel bleibt in Kraft.
	_make_menu_button(box, "+10 ⚡", CasinoStyle.BLUE, CasinoStyle.BLUE_DARK,
		u, debug_energy_requested.emit, true)
	_make_menu_button(box, "+5 ⚡-Speicher", CasinoStyle.BLUE, CasinoStyle.BLUE_DARK,
		u, debug_energy_cap_requested.emit, true)
	_make_menu_button(box, "Seiten 1–2000", CasinoStyle.PURPLE, CasinoStyle.PURPLE_DARK,
		u, debug_random_faces_requested.emit, true)
	if OS.is_debug_build():
		_make_menu_button(box, "Module", CasinoStyle.GOLD, CasinoStyle.GOLD_DARK,
			u, debug_parts_requested.emit)
		_make_menu_button(box, "Charms", CasinoStyle.GOLD, CasinoStyle.GOLD_DARK,
			u, debug_charms_requested.emit)
		_make_menu_button(box, "Ausbau ins Regal", CasinoStyle.GOLD, CasinoStyle.GOLD_DARK,
			u, debug_way_requested.emit, true)
	_test_materials_button = _make_menu_button(box, "🧪 Testmaterialien: aus",
		CasinoStyle.GOLD, CasinoStyle.GOLD_DARK, u, test_materials_requested.emit)
	# Kein Schalter, eine Lieferung - und sie bleibt offen fürs Nachlegen.
	_test_engravings_button = _make_menu_button(box, TEST_PACKS_LABEL,
		CasinoStyle.GOLD, CasinoStyle.GOLD_DARK, u, test_engravings_requested.emit, true)

## keep_open = true lässt das Menü nach dem Klick offen (für Mehrfach-Klick-Debug).
func _make_menu_button(parent: Control, text: String, accent: Color, dark: Color,
		u: float, on_pressed: Callable, keep_open := false) -> Button:
	var menu: Control = parent.get_parent()
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.custom_minimum_size = Vector2(u * 34.0, u * 6.0)
	CasinoStyle.style_button(button, accent, dark, int(u * 3.0))
	button.pressed.connect(func() -> void:
		on_pressed.call()
		if not keep_open:
			menu.visible = false)
	parent.add_child(button)
	return button

## Beschriftung des Testmaterialien-Eintrags (AN/aus).
func set_test_materials_label(text: String) -> void:
	if _test_materials_button != null:
		_test_materials_button.text = text

func _toggle_settings_menu() -> void:
	settings_pressed.emit()
	if debug_menu != null and debug_menu.visible:
		debug_menu.visible = false
		return
	_toggle_popup(settings_menu, settings_button, debug_menu)

func _toggle_debug_menu() -> void:
	_toggle_popup(debug_menu, settings_button, settings_menu)

## Es steht immer nur eines der beiden Menüs offen.
func _toggle_popup(menu: Control, anchor_button: Button, other: Control) -> void:
	if menu == null:
		return
	if other != null:
		other.visible = false
	menu.visible = not menu.visible
	if menu.visible:
		menu.move_to_front()
		_position_popup(menu, anchor_button)

## Rechtsbündig ÜBER dem Knopf; ist dort kein Platz, darunter.
func _position_popup(menu: Control, anchor_button: Button) -> void:
	menu.reset_size()
	var anchor := anchor_button.get_global_rect()
	var top_left := Vector2(
		anchor.end.x - menu.size.x,
		anchor.position.y - menu.size.y - _menu_u * 1.2)
	if top_left.y < global_position.y:
		top_left.y = anchor.end.y + _menu_u * 1.2
	menu.position = top_left - global_position  # Viewport -> Hub-lokal

## Ob unter dem Display-Pixel ein sichtbarer, aktiver Knopf liegt - so
## unterscheidet scene_root Knopf-Klick von Hub-Zoom-Klick.
func interactive_at(point: Vector2) -> bool:
	return TableScreen.interactive_under(self, point)

## Lässt den Neon-Rahmen kurz in color aufleuchten und zur Grundfarbe abklingen
## (Geld-Lichtanimation: Gold bei Gutschriften, Chip-Farbe je Kauf-Puls).
func flash_frame(color: Color) -> void:
	if _frame_style == null:
		return
	if _frame_tween != null:
		_frame_tween.kill()
	# Füllung/Randbreite auf Grundwerte zurücksetzen - räumt eine etwaige
	# unterbrochene Gold-Ladung auf, sonst bliebe der Hub golden.
	_charge = 0.0
	_frame_style.bg_color = _frame_bg
	_set_frame_width(maxi(2, int(size.x / 100.0 * _frame_base_width_u)))
	_frame_style.border_color = color
	_frame_tween = create_tween()
	_frame_tween.tween_property(_frame_style, "border_color", _frame_base_color, 0.5) \
		.set_delay(0.15).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

## Gold-Ladung des Hubs (Rampenlicht-Lichtlauf): voll geladen entlädt sich das
## Panel beim Abschuss in die Leiste RESTLOS (linear, ohne Nachglühen).
const PULSE_BORDER := Color(3.2, 2.5, 0.8)       # voll geladen (starker HDR-Bloom)
const PULSE_FILL := Color(0.82, 0.66, 0.18, 0.97)  # ganzes Panel kräftig golden

var _charge := 0.0  # 0..1 aktuelle Gold-Ladung

## Setzt die Energie direkt (fraction 0..1) - ein Schritt je angekommenem Chip.
func charge_gold(fraction: float) -> void:
	if _frame_style == null:
		return
	if _frame_tween != null:
		_frame_tween.kill()
	_apply_charge(clampf(fraction, 0.0, 1.0))

## Restlose Entladung: die gesamte Energie schießt in die Leiste, der Rahmen
## kehrt LINEAR über duration zum Grundzustand zurück - kein Nachglühen.
func discharge_gold(duration: float) -> void:
	if _frame_style == null or _charge <= 0.0:
		return
	if _frame_tween != null:
		_frame_tween.kill()
	_frame_tween = create_tween()
	_frame_tween.tween_method(_apply_charge, _charge, 0.0, duration)

func _apply_charge(value: float) -> void:
	_charge = value
	var u := size.x / 100.0
	_frame_style.border_color = _frame_base_color.lerp(PULSE_BORDER, value)
	_frame_style.bg_color = _frame_bg.lerp(PULSE_FILL, value)
	_set_frame_width(maxi(2, int(lerpf(u * _frame_base_width_u, u * 0.8, value))))

## Hängt ein Vollflächen-Panel als SEITE an: ab jetzt setzt der Hub die
## Eine-Seite-Regel durch; die Panels öffnen/schließen sich weiter selbst
## über ihr visible. Der Neon-Rahmen bleibt stehen und rahmt auch die Seite.
func attach_panel(panel: Control) -> void:
	add_child(panel)
	# set_anchors_AND_offsets: eine Standardgröße aus einer .tscn bliebe sonst
	# als Offset stehen.
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_pages.append(panel)
	_page_shown[panel] = panel.visible
	panel.visibility_changed.connect(_on_page_visibility_changed.bind(panel))
	if panel.visible:
		_apply_page_opened(panel)

## Reagiert auf jede Sichtbarkeits-Änderung einer Seite und stellt die
## Eine-Seite-Regel wieder her. Entprellt über _page_shown (Baum-Signale
## ändern das eigene visible nicht); _switching verhindert Kaskaden.
func _on_page_visibility_changed(panel: Control) -> void:
	if _switching or not is_instance_valid(panel):
		return
	if _page_shown.get(panel, false) == panel.visible:
		return  # nur ein Baum-Signal
	_page_shown[panel] = panel.visible
	if panel.visible:
		_apply_page_opened(panel)
	else:
		_apply_page_closed(panel)

## Seite geöffnet: andere offene Seiten verdrängen, Home ausblenden.
func _apply_page_opened(panel: Control) -> void:
	_switching = true
	for other in _pages:
		if other != panel and is_instance_valid(other) and other.visible:
			other.visible = false
			_page_shown[other] = false
			_suppressed.append(other)
	_suppressed.erase(panel)  # falls sie selbst verdrängt war und nun zurück ist
	if content_root != null:
		content_root.visible = false
	for menu: Control in [settings_menu, debug_menu]:
		if menu != null:
			menu.visible = false  # gehört zur Home-Seite, weicht mit ihr
	_switching = false

## Seite geschlossen: zuletzt verdrängte zurückholen, sonst Home zeigen.
## Ist eine ANDERE Seite offen, passiert nichts.
func _apply_page_closed(panel: Control) -> void:
	_suppressed.erase(panel)  # von außen geschlossen -> kehrt nicht mehr zurück
	if _any_page_visible():
		return
	var restore := _pop_suppressed()
	if restore != null:
		_switching = true
		restore.visible = true
		_page_shown[restore] = true
		_switching = false
		restore.modulate.a = 1.0
		if content_root != null:
			content_root.visible = false
	elif content_root != null:
		content_root.visible = true
		# Zurückgeholte Fläche IMMER sichtbar schalten: fade_page_out dimmt die
		# nachrückende Fläche vorab auf 0 und verlässt sich darauf, dass jemand
		# sie einblendet. Übernimmt in diesem dunklen Moment eine ANDERE Seite
		# die Fläche, bliebe Home danach unsichtbar stehen. fade_page_out setzt
		# seine 0 danach erneut - die absichtliche Dunkelheit gewinnt weiterhin.
		content_root.modulate.a = 1.0

## Weiche Wechsel zwischen Seite und Home: der harte Schnitt fiel auf, solange
## die Kamera noch fährt (Titel-HUD). Aus- und Einblenden laufen nacheinander -
## die Seitenregel holt die nächste Fläche erst, wenn die alte weg ist.
const PAGE_FADE := 0.3

var _fade_tween: Tween

## Blendet eine offene Seite aus. Die nachrückende Fläche wartet danach dunkel:
## ohne on_hidden blendet sie sofort ein, MIT on_hidden übernimmt der Aufrufer
## das Einblenden (fade_current_in) und darf im dunklen Moment arbeiten - dort
## steckt der Spiel-Neustart, dessen Aufbau-Ruck sonst in einer Blende säße.
func fade_page_out(panel: Control, on_hidden := Callable()) -> void:
	if not is_instance_valid(panel) or not panel.visible:
		return
	_start_fade()
	_fade_tween.tween_property(panel, "modulate:a", 0.0, PAGE_FADE)
	_fade_tween.tween_callback(func() -> void:
		panel.visible = false
		panel.modulate.a = 1.0  # für das nächste Öffnen zurücksetzen
		_fade_tween = null      # diese Blende ist durch, kein Selbst-Abbruch
		var incoming := _visible_surface()
		if incoming != null:
			incoming.modulate.a = 0.0
		if on_hidden.is_valid():
			on_hidden.call()
		else:
			fade_current_in())

## Öffnet eine Seite mit Einblende (die alte Fläche weicht sofort).
func fade_page_in(panel: Control) -> void:
	if not is_instance_valid(panel):
		return
	panel.modulate.a = 0.0
	panel.visible = true
	_start_fade()
	_fade_tween.tween_property(panel, "modulate:a", 1.0, PAGE_FADE)

## Blendet ein, was gerade die Fläche hält (Home oder die zurückgekehrte Seite).
func fade_current_in() -> void:
	var surface := _visible_surface()
	if surface == null:
		return
	surface.modulate.a = 0.0
	_start_fade()
	_fade_tween.tween_property(surface, "modulate:a", 1.0, PAGE_FADE)

func _start_fade() -> void:
	if _fade_tween != null and _fade_tween.is_valid():
		_fade_tween.kill()
	_fade_tween = create_tween()

func _visible_surface() -> Control:
	for page in _pages:
		if is_instance_valid(page) and page.visible:
			return page
	return content_root

## Harter Reset (Spiel-Neustart): alle Seiten zu, Gedächtnis leer, Home sichtbar.
func reset_pages() -> void:
	if _fade_tween != null and _fade_tween.is_valid():
		_fade_tween.kill()
	_switching = true
	_suppressed.clear()
	for page in _pages:
		if is_instance_valid(page):
			page.visible = false
			page.modulate.a = 1.0  # eine unterbrochene Blende darf nicht kleben
			_page_shown[page] = false
	if content_root != null:
		content_root.visible = true
	_switching = false

func _any_page_visible() -> bool:
	for page in _pages:
		if is_instance_valid(page) and page.visible:
			return true
	return false

## Eine Seite ist WIRKLICH zu: sie kehrt nicht mehr zurück, auch wenn eine fremde
## Seite sie eben verdrängt hat. Nötig für eine Seite, die im verdrängten Zustand
## schließt (der abräumende Laden) - sonst holte die Seitenregel sie später als
## totes Standbild zurück.
func forget_page(panel: Control) -> void:
	_suppressed.erase(panel)

func _pop_suppressed() -> Control:
	while not _suppressed.is_empty():
		var candidate: Control = _suppressed.pop_back()
		if is_instance_valid(candidate):
			return candidate
	return null

## Der Stand der Etappe (GameRun.stage_state()), dazu die Hand am Balken und die Auskunft unter dem Zeiger.
func set_stage_state(state: Dictionary, preview := {}, hovered := -1, peek := {}) -> void:
	if _built:
		home.set_state(state, preview, hovered, peek)

## Das Geld (Schulden rot, der Rahmen klein dahinter).
func set_money(money: int, credit := 0) -> void:
	if not _built:
		return
	money_label.text = money_text(money)
	money_label.modulate = CasinoStyle.RED if money < 0 else CasinoStyle.MONEY
	credit_label.text = CREDIT_TEXT % credit
	credit_label.visible = money < 0 and credit > 0
	_layout_home()

const CREDIT_TEXT := "Rahmen −$%d"

## "$12", mit Schulden "−$35 / −$50" (Rahmen nur, wenn es einen gibt).
static func money_text(money: int, credit := 0) -> String:
	if money >= 0:
		return "$%d" % money
	return ("−$%d / −$%d" % [-money, credit]) if credit > 0 else "−$%d" % -money

## Stand der Energie-Börse; scene_root treibt sie, der Hub kennt keinen GameRun.
func set_energy_display(energy: int, cap: int) -> void:
	if _built and energy_label != null:
		energy_label.text = ENERGY_TEXT % [energy, cap]
		_layout_home()

## Kurzer Pop der Börse - eine Energie ist eben eingetroffen.
func pulse_energy() -> void:
	if not _built or energy_label == null:
		return
	energy_label.pivot_offset = energy_label.size / 2.0
	var tween := create_tween()
	tween.tween_property(energy_label, "scale", Vector2.ONE * 1.3, 0.09) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(energy_label, "scale", Vector2.ONE, 0.22) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

# --- Die Heimseite -------------------------------------------------------------

## Zeigt den Bestand statt der Seite (leer = Seite); wide = so viel Breite sieht der Spieler gerade.
## Geld, Energie und Hände bleiben stehen.
func set_loadout(data: Dictionary, wide := INF) -> void:
	if not _built:
		return
	_loadout_wide = wide
	_layout_home()  # der Bestand baut sich nach seiner Größe
	loadout.seat(data)
	_layout_home()

## Der Platz des Bestands in Display-Pixeln.
func loadout_area() -> Rect2:
	var rect: Rect2 = StageHomeView.layout(home.size)["stage"]
	rect.position += home.get_global_rect().position
	return rect

## Die Beute in der Grube und was der nächste Fumble kostet.
func set_loot(loot: Array, fumble: String) -> void:
	if _built:
		home.set_loot(loot, fumble)

## Dreht das Rad gerade zum nächsten Viertel? Der Stand ist schon der neue; settle_quarter springt ans Ende.
func quarter_turning() -> bool:
	return _built and home.turning()

func settle_quarter() -> void:
	if _built:
		home.settle_hard()

## So lange dauert der Wechsel, der gerade läuft.
func quarter_time() -> float:
	return home.wheel.change_time() if _built else 0.0

## Der Stand des LEVEL-SCHACHTS; liegt etwas anderes auf der Seite, ist der Deckel zu.
func shaft_state() -> Dictionary:
	var out := home.shaft_state()
	out["lid"] = bool(out["lid"]) or not page_free()
	return out

## Mitte und Radius des Lochs in Display-Pixeln und eine Einheit der Seite.
func shaft_place() -> Dictionary:
	var unit := home.size.x / QuarterWheelView.WIDE
	return {"center": home.get_global_rect().position + Vector2(QuarterWheelView.MID, QuarterWheelView.SHUT[QuarterWheelView.HUB_Y]) * unit,
		"radius": QuarterWheelView.SHUT[QuarterWheelView.DISC] * unit, "unit": unit}

## Der Zeiger in Display-Pixeln: über Eckzahlen, Händen, Säulen und Beute zeigt die Seite die Einzelheiten.
func point_at(pixel: Vector2) -> void:
	if not _built:
		return
	var free := page_free()
	var spot := home.spot_at(pixel - home.get_global_rect().position) if free else ""
	if spot != home.spot:
		home.spot = spot
		_layout_home()

## Liegt die Heimseite offen da, ohne Menü, Bestand oder andere Seite?
func page_free() -> bool:
	return _built and home.is_visible_in_tree() and not home.veiled and not settings_menu.visible and not debug_menu.visible

## Ein Display-Pixel in den Einheiten des Rads.
func wheel_point(pixel: Vector2) -> Vector2:
	return (pixel - home.get_global_rect().position) * QuarterWheelView.WIDE / maxf(home.size.x, 1.0)

## Die Neuwurf-Auskunft (RerollPanelView.set_state); leer = kein Wurf liegt.
func set_reroll(state: Dictionary) -> void:
	if not _built:
		return
	home.rolling = not state.is_empty()
	if home.rolling:
		reroll_panel.set_state(state)
	_layout_home()

## EIN Schreiber für alles, was auf der Seite liegt.
func _layout_home() -> void:
	var rects := StageHomeView.layout(content_root.size)
	_place(header, rects["head"])
	home.head_end = header.position.x + header.get_combined_minimum_size().x
	var foot: Rect2 = rects["foot"]
	var high := footer.get_combined_minimum_size().y
	_place(footer, Rect2(foot.position.x, foot.get_center().y - high * 0.5, foot.size.x, high))
	_place(reroll_panel, rects["log"])
	var stage: Rect2 = rects["stage"]
	_place(loadout, Rect2(stage.position, Vector2(clampf(_loadout_wide, size.x * 0.35, stage.size.x), stage.size.y)))
	var over := loadout.visible
	home.veiled = over
	reroll_panel.visible = home.shows_matrix() and not over

func _place(control: Control, rect: Rect2) -> void:
	control.position = rect.position
	control.size = rect.size

func _make_h_spacer() -> Control:
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return spacer

## Ein gezeichnetes Zeichen der Kopf- und Fußzeile (kein Emoji).
class HubGlyph extends Control:
	const BOLT := "bolt"
	const BOOK := "book"
	const MENU := "menu"
	const TOOL := "tool"
	const LOCK := "lock"
	const UNLOCK := "unlock"
	const CHECK := "check"

	var kind := ""
	var tint := Color.WHITE

	func _init(glyph := "", color := Color.WHITE) -> void:
		kind = glyph
		tint = color
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _p(x: float, y: float) -> Vector2:
		var side := minf(size.x, size.y)
		return (size - Vector2.ONE * side) * 0.5 + Vector2(x, y) * side

	func _path(points: Array, closed := false) -> void:
		var path := PackedVector2Array()
		for point: Vector2 in points:
			path.append(_p(point.x, point.y))
		if closed:
			path.append(path[0])
		draw_polyline(path, tint, maxf(1.5, minf(size.x, size.y) * 0.09), true)

	func _draw() -> void:
		match kind:
			BOLT:
				var bolt := PackedVector2Array()
				# Über die volle Höhe, nicht ins Quadrat gezwängt.
				for point: Vector2 in [Vector2(0.62, 0.04), Vector2(0.12, 0.56), Vector2(0.46, 0.56),
						Vector2(0.34, 0.96), Vector2(0.88, 0.4), Vector2(0.54, 0.4)]:
					bolt.append(point * size)
				draw_colored_polygon(bolt, tint)
			BOOK:
				_path([Vector2(0.5, 0.26), Vector2(0.12, 0.18), Vector2(0.12, 0.78), Vector2(0.5, 0.86),
					Vector2(0.88, 0.78), Vector2(0.88, 0.18)], true)
				_path([Vector2(0.5, 0.26), Vector2(0.5, 0.86)])
			MENU:
				for y: float in [0.26, 0.5, 0.74]:
					_path([Vector2(0.14, y), Vector2(0.86, y)])
			TOOL:
				_path([Vector2(0.36, 0.2), Vector2(0.1, 0.5), Vector2(0.36, 0.8)])
				_path([Vector2(0.64, 0.2), Vector2(0.9, 0.5), Vector2(0.64, 0.8)])
			LOCK, UNLOCK:
				_path([Vector2(0.22, 0.48), Vector2(0.78, 0.48), Vector2(0.78, 0.9), Vector2(0.22, 0.9)], true)
				# Offen steht der Bügel rechts hoch und frei.
				_path([Vector2(0.34, 0.48), Vector2(0.34, 0.28), Vector2(0.42, 0.14), Vector2(0.58, 0.14),
					Vector2(0.66, 0.28), Vector2(0.66, 0.48 if kind == LOCK else 0.3)])
				draw_circle(_p(0.5, 0.68), minf(size.x, size.y) * 0.06, tint)
			CHECK:
				_path([Vector2(0.14, 0.52), Vector2(0.4, 0.78), Vector2(0.88, 0.22)])
