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
signal debug_money_requested
signal debug_energy_requested
signal debug_energy_cap_requested
signal debug_parts_requested
signal debug_random_faces_requested
signal library_requested
signal test_materials_requested
signal test_engravings_requested

## Aufschrift der Testlieferung - scene_root beschriftet seinen Zwilling damit.
const TEST_PACKS_LABEL := "🧪 +20 Stempel je Sorte"
## Das Lexikon soll aufschlagen (scene_root öffnet die Seite am Index).
signal lexikon_requested

## Farben des Displays.
const FRAME_COLOR := Color("#8be9fd")
const FRAME_BG := Color("#1a1836aa")
const TITLE_COLOR := Color("#ff79c6")
const TEXT_COLOR := Color(1.35, 1.35, 1.3)  # überhelles Weiß (Glow)
const ENERGY_COLOR := CasinoStyle.ENERGY

## Signaturfarbe je Fortschrittsstufe (1..10): der ganze Hub wechselt Rahmen- und
## Hintergrund-Farbe, damit die Stufe schon aus der Ferne ablesbar ist. Kühl über
## warm bis zur überhellen Krone der letzten Stufe (blüht).
const TIER_COLORS := [
	Color("#6478a8"),  # 1 Schiefer
	Color("#8be9fd"),  # 2 Cyan
	Color("#2dd4bf"),  # 3 Türkis
	Color("#50fa7b"),  # 4 Grün
	Color("#b6f24a"),  # 5 Limette
	Color("#ffd319"),  # 6 Gold
	Color("#ff9e3d"),  # 7 Bernstein
	Color("#ff79c6"),  # 8 Rosa
	Color("#b06bff"),  # 9 Violett
	Color("#ffe6a0"),  # 10 Weißgold (wird überhell)
]

var round_label: Label
var money_label: Label
## Mit Schulden klein unter dem Geld: der Rahmen, ohne die Kopfzeile zu verschieben.
var credit_label: Label
## Energie-Börse (N/Deckel) hinter dem gezeichneten Blitz.
var energy_label: Label
var energy_bolt: HubGlyph
var lexikon_button: Button
var _tier := 1
var _tier_shown := 0  # 0 = noch nie angewandt

## Die Bühne der Startseite ist EINE Seite: oben die laufende Runde, darunter links die
## Etappe und rechts die Boss-Leiste des Laufs, am Fuß die Laufwerte.
var roadmap_stage: Control
var round_hero: RoundHeroView
var hand_band: Control
var header: HBoxContainer
var reroll_panel: RerollPanelView
var reroll_risk: RerollPanelView
## Die Bosse des Laufs: geschafft, laufend, kommend, samt Lohn des nächsten.
var boss_track: BossTrack
var leg_strip: LegStripView
var strip_title: Label
var values_grid: RunValuesGrid
var values_note: Label
var _strip_state: Dictionary = {}
## Der BESTAND (Charms, Expansions) über der Bühne, solange an der Theke danach gefragt ist.
var loadout: LoadoutView
## Maße der Bühne in u.
const HERO_UNITS := 27.0
const MARGIN_SIDE_UNITS := 2.5
const MARGIN_TOP_UNITS := 1.2
## Höhe der Kopfzeile im Band (Geld und Energie stehen auf u * 4).
const HEADER_UNITS := 5.0
const LADDER_SHARE := 0.6
const COLUMN_GAP_UNITS := 2.2
const SECTION_GAP_UNITS := 1.6
const CAPTION_UNITS := 1.9
const VALUE_COLUMNS := 4
const CARD_BG := Color(0.07, 0.065, 0.16, 0.85)
# Vier Runden und der Boss heißen ETAPPE; „Block“ meint die sechs Würfel einer Hand.
const HEADER_TEXT := "Etappe %d · Runde %d"
## Boss-Runde und Angebot heißen gleich kurz; was gilt, sagt die Zeile darunter.
const HEADER_BOSS_TEXT := "Etappe %d · Boss"
const HEADER_WAIT_TEXT := "Etappe %d · Boss"
const STRIP_TITLE := "Etappe %d · Punkte gegen den Blind"
## Die Boss-Leiste: Anteil der Spaltenhöhe.
const BOSS_TRACK_SHARE := 0.62
const VALUES_NOTE := "Deine Laufwerte stehen hier nach der ersten Runde."
const BOSS_COLOR := Color("#ff3b3b")
## Hinweis-Karte der Klausel-Zeilen und der Laufwerte (Hover).
var marker_hint: HintCard

var info_page: Control  # Alias auf roadmap_stage (Rückwärts-Bezug)

## Laufwerte (Schlüssel und Farben; die Einträge reicht scene_root als Liste).
const STAT_AVERAGE := "average"
const STAT_TREND := "trend"
const STAT_FUMBLES := "fumbles"
const STAT_BEST := "best"
const AVERAGE_TITLE := "Dein Schnitt"
const TREND_TITLE := "Wettlauf"
const STAT_COLORS := {STAT_AVERAGE: Color("#7fe0c8"), STAT_TREND: Color("#b8b0ff"),
	STAT_FUMBLES: Color("#ff8c42"), STAT_BEST: Color("#ecebff")}

## Einstellungen-Knopf unten rechts auf der Home-Seite (blendet mit ihr aus).
var settings_button: Button
## Aufklappbares Menü auf dem Display; öffnet nach OBEN über dem Knopf.
var settings_menu: PanelContainer
## Debug-Knopf samt eigenem Menü: alle Test-Abkürzungen der Entwicklung.
var debug_button: Button
var debug_menu: PanelContainer
var _test_materials_button: Button
var _test_engravings_button: Button
var _menu_u := 1.0  # Breiteneinheit, für die Neupositionierung gemerkt

## Der Home-Inhalt - sichtbar nur, solange keine Seite offen ist.
var content_root: MarginContainer

var _pages: Array[Control] = []
var _suppressed: Array[Control] = []  # verdrängte Seiten (LIFO), kehren zurück
var _page_shown: Dictionary = {}  # Control -> zuletzt bekanntes visible (entprellt)
var _switching := false  # wahr, während der Hub selbst Sichtbarkeiten umschaltet

var _built := false

var _frame_style: StyleBoxFlat
var _frame_tween: Tween
## Rahmen-Grundzustand je Fortschrittsstufe: flash_frame/Gold-Ladung kehren HIERHIN
## zurück (nicht zum Stufe-1-Neon), damit die Stufe am Rahmen sichtbar bleibt.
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

	var margin := MarginContainer.new()
	margin.name = "Margin"
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", int(u * MARGIN_SIDE_UNITS))
	margin.add_theme_constant_override("margin_right", int(u * MARGIN_SIDE_UNITS))
	margin.add_theme_constant_override("margin_top", int(u * MARGIN_TOP_UNITS))
	margin.add_theme_constant_override("margin_bottom", int(u * 3.5))
	add_child(margin)
	content_root = margin

	var column := VBoxContainer.new()
	column.name = "Column"
	column.add_theme_constant_override("separation", int(u * 2.2))
	margin.add_child(column)

	# Das HAND-BAND steht zuoberst: von der Grube aus liest man Kondition und Neuwurf-Auskunft.
	hand_band = Control.new()
	hand_band.name = "HandBand"
	hand_band.custom_minimum_size.y = u * HERO_UNITS
	hand_band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(hand_band)
	hand_band.resized.connect(_layout_band)

	# Kopfzeile im Band rechts neben der Neuwurf-Auskunft: links Geld und Energie, rechts Etappe und Runde.
	header = HBoxContainer.new()
	header.name = "Header"
	header.add_theme_constant_override("separation", int(u * 1.2))
	header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hand_band.add_child(header)
	money_label = CasinoStyle.label("$0", u * 4.0, CasinoStyle.MONEY, HORIZONTAL_ALIGNMENT_LEFT)
	money_label.name = "MoneyLabel"
	header.add_child(money_label)
	credit_label = CasinoStyle.label("", u * 1.7, CasinoStyle.RED, HORIZONTAL_ALIGNMENT_LEFT)
	credit_label.name = "CreditLabel"
	credit_label.visible = false
	# Der Schuldrahmen steht klein auf der Grundlinie gleich hinter dem Geld.
	credit_label.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	credit_label.size_flags_vertical = Control.SIZE_FILL
	header.add_child(credit_label)
	var gap := Control.new()
	gap.custom_minimum_size.x = u * 1.2
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header.add_child(gap)
	energy_bolt = HubGlyph.new(HubGlyph.BOLT, ENERGY_COLOR)
	energy_bolt.name = "EnergyBolt"
	energy_bolt.custom_minimum_size = Vector2(u * 2.4, u * 4.0)
	header.add_child(energy_bolt)
	energy_label = CasinoStyle.label("0/0", u * 4.0, ENERGY_COLOR, HORIZONTAL_ALIGNMENT_LEFT)
	energy_label.name = "EnergyLabel"
	header.add_child(energy_label)
	round_label = CasinoStyle.label(HEADER_TEXT % [1, 1], u * 2.8, CasinoStyle.CARD_TEXT,
		HORIZONTAL_ALIGNMENT_RIGHT)
	round_label.clip_text = true
	round_label.name = "RoundLabel"
	round_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	round_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	header.add_child(round_label)

	# Die Bühne: laufende Runde, Leiter, Boss-Prämie, Laufwerte.
	roadmap_stage = Control.new()
	roadmap_stage.name = "RimStage"
	roadmap_stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	roadmap_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	roadmap_stage.clip_contents = false
	column.add_child(roadmap_stage)
	info_page = roadmap_stage
	roadmap_stage.resized.connect(_on_stage_resized)
	_build_rim_stage(u)

	# Fußzeile: kleine Stahl-Knöpfe.
	var footer := HBoxContainer.new()
	footer.name = "Footer"
	footer.add_theme_constant_override("separation", int(u * 1.2))
	column.add_child(footer)
	lexikon_button = make_steel_button(footer, "LexikonButton", "Lexikon", HubGlyph.BOOK, u)
	lexikon_button.pressed.connect(func() -> void: lexikon_requested.emit())
	footer.add_child(_make_h_spacer())
	debug_button = make_steel_button(footer, "DebugButton", "Debug", HubGlyph.TOOL, u)
	debug_button.pressed.connect(_toggle_debug_menu)
	debug_button.visible = OS.is_debug_build()  # im Export kein Debug-Knopf
	settings_button = make_steel_button(footer, "SettingsButton", "Menü", HubGlyph.MENU, u)
	settings_button.pressed.connect(_toggle_settings_menu)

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
	_make_menu_button(box, "Charm-Bibliothek", CasinoStyle.GREEN, CasinoStyle.GREEN_DARK,
		u, library_requested.emit)
	_make_menu_button(box, "Neues Spiel", CasinoStyle.RED, CasinoStyle.RED_DARK,
		u, new_game_requested.emit)

## Mehrfach-Klick-Einträge (keep_open) lassen das Menü offen.
func _build_debug_menu(u: float) -> void:
	var box := _make_popup("DebugMenu", u)
	debug_menu = box.get_parent()
	_make_menu_button(box, "Runde gewinnen", CasinoStyle.BLUE, CasinoStyle.BLUE_DARK,
		u, debug_win_round_requested.emit)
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
	_toggle_popup(settings_menu, settings_button, debug_menu)

func _toggle_debug_menu() -> void:
	_toggle_popup(debug_menu, debug_button, settings_menu)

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

## Kopfzeile des Laufs aus GameRun.leg_state(): "Etappe e · Runde r", dazu das Geld (Schulden rot, der Rahmen klein dahinter).
func set_run_info(leg: Dictionary, money: int, credit := 0) -> void:
	if not _built:
		return
	round_label.text = header_text(leg)
	money_label.text = money_text(money)
	money_label.modulate = CasinoStyle.RED if money < 0 else CasinoStyle.MONEY
	credit_label.text = CREDIT_TEXT % credit
	credit_label.visible = money < 0 and credit > 0

const CREDIT_TEXT := "Rahmen −$%d"

## "$12", mit Schulden "−$35 / −$50" (Rahmen nur, wenn es einen gibt).
static func money_text(money: int, credit := 0) -> String:
	if money >= 0:
		return "$%d" % money
	return ("−$%d / −$%d" % [-money, credit]) if credit > 0 else "−$%d" % -money

static func header_text(leg: Dictionary) -> String:
	var number := int(leg.get("leg", 1))
	if bool(leg.get("boss_round", false)):
		return HEADER_BOSS_TEXT % number
	if bool(leg.get("boss_pending", false)):
		return HEADER_WAIT_TEXT % number
	return HEADER_TEXT % [number, int(leg.get("leg_round", 1))]

## Stand der Energie-Börse; scene_root treibt sie, der Hub kennt keinen GameRun.
func set_energy_display(energy: int, cap: int) -> void:
	if _built and energy_label != null:
		energy_label.text = "%d/%d" % [energy, cap]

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

## Setzt die Fortschrittsstufe: Rahmen-Stufe (dicker + eine Spur goldener je Stufe).
func set_progress_tier(tier: int) -> void:
	if not _built or tier == _tier_shown:
		return
	_tier = tier
	_tier_shown = tier
	_apply_frame_tier()

## Voller Re-Skin des Hubs aus der Stufe: Rahmenfarbe = Signaturfarbe der Stufe,
## Rahmen dicker, Hintergrund leicht in die Farbe getönt (Fern-Erkennung).
## Höchststufe blüht überhell (Krone).
func _apply_frame_tier() -> void:
	if _frame_style == null:
		return
	var last := TIER_COLORS.size() - 1
	var tier: Color = TIER_COLORS[clampi(_tier - 1, 0, last)]
	if _tier > last:  # letzte Stufe: überheller Rahmen (Bloom = Krone)
		tier = Color(tier.r * 1.7, tier.g * 1.6, tier.b * 1.25)
	_frame_base_color = tier
	var t := clampf(float(_tier - 1) / float(maxi(1, last)), 0.0, 1.0)
	_frame_base_width_u = 0.3 + t * 0.5
	# Panel-Hintergrund eine Spur in die Tier-Farbe (dezent, damit Text lesbar bleibt).
	_frame_bg = FRAME_BG.lerp(Color(tier.r, tier.g, tier.b, FRAME_BG.a), 0.16)
	if _charge <= 0.0:  # nicht mitten in einer Gold-Ladung übermalen
		_frame_style.border_color = _frame_base_color
		_frame_style.bg_color = _frame_bg
		_set_frame_width(maxi(2, int((size.x / 100.0) * _frame_base_width_u)))

# --- Die Bühne: laufende Runde, Leiter, Boss-Prämie, Laufwerte ----------------

## Setzt Etappe, laufende Runde und Boss-Leiste: GameRun.leg_state() samt "stops"
## (LegStripView.leg_stops).
func set_leg_state(view_state: Dictionary) -> void:
	if not _built or leg_strip == null:
		return
	_strip_state = view_state
	leg_strip.set_state(view_state)
	round_hero.set_state(view_state)
	boss_track.set_state(view_state)
	strip_title.text = STRIP_TITLE % int(view_state.get("leg", 1))

## Punkte der laufenden Runde: die Säule der Etappen-Leiste.
func set_round_progress(points: float) -> void:
	if _built and leg_strip != null:
		leg_strip.set_progress(points)

## Das Rad über den Laufwerten rollt sie (true = verbraucht).
func wheel_at(pixel: Vector2, up: bool) -> bool:
	if not _built or content_root == null or not content_root.visible:
		return false
	if values_grid != null and values_grid.visible and values_grid.get_global_rect().has_point(pixel):
		values_grid.scroll_by(-1.0 if up else 1.0)
		return true
	return false

## Die Laufwerte als Liste {key, title, text, sub, color, hint}; ohne Eintrag steht ein Hinweis.
func set_run_values(values: Array) -> void:
	if _built and values_grid != null:
		values_grid.set_values(values)
		values_note.visible = values.is_empty()

func _build_rim_stage(u: float) -> void:
	round_hero = RoundHeroView.new()
	round_hero.name = "RoundHero"
	round_hero.unit_px = u
	round_hero.clause_hovered.connect(_show_hint)
	round_hero.clause_left.connect(_hide_marker_hint)
	hand_band.add_child(round_hero)
	reroll_panel = RerollPanelView.new()
	reroll_panel.name = "RerollPanel"
	reroll_panel.unit_px = u
	reroll_panel.visible = false
	hand_band.add_child(reroll_panel)
	reroll_risk = RerollPanelView.new()
	reroll_risk.name = "RerollRisk"
	reroll_risk.unit_px = u
	reroll_risk.risk_only = true
	reroll_risk.visible = false
	hand_band.add_child(reroll_risk)
	hand_band.move_child(header, -1)  # über der Karte der Runde
	round_hero.head_room = u * HEADER_UNITS
	_layout_band()
	strip_title = CasinoStyle.label(STRIP_TITLE % 1, u * CAPTION_UNITS, CasinoStyle.CARD_MUTED)
	strip_title.name = "StripTitle"
	strip_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	roadmap_stage.add_child(strip_title)
	leg_strip = LegStripView.new()
	leg_strip.name = "LegStrip"
	leg_strip.unit_px = u
	roadmap_stage.add_child(leg_strip)
	boss_track = BossTrack.new()
	boss_track.name = "BossTrack"
	boss_track.unit_px = u
	roadmap_stage.add_child(boss_track)
	values_note = CasinoStyle.label(VALUES_NOTE, u * CAPTION_UNITS, CasinoStyle.CARD_MUTED, HORIZONTAL_ALIGNMENT_CENTER)
	values_note.name = "ValuesNote"
	values_note.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	roadmap_stage.add_child(values_note)
	values_grid = RunValuesGrid.new()
	values_grid.name = "RunValues"
	values_grid.unit_px = u
	values_grid.columns = VALUE_COLUMNS
	values_grid.tile_hovered.connect(func(tile: Control, title: String, hint: String, color: Color) -> void:
		_show_hint(tile, title, hint, color))
	values_grid.tile_left.connect(_hide_marker_hint)
	roadmap_stage.add_child(values_grid)
	loadout = LoadoutView.new()
	loadout.name = "Bestand"
	loadout.unit_px = u
	roadmap_stage.add_child(loadout)
	_build_marker_hint(u)  # zuletzt: der Hinweis liegt über allem

## Zeigt den Bestand statt der Bühne (leer = Bühne); wide = so viel Breite sieht der Spieler gerade.
## Geld, Energie und Hand-Band bleiben stehen.
func set_loadout(data: Dictionary, wide := INF) -> void:
	if not _built or loadout == null:
		return
	loadout.size = Vector2(clampf(wide, size.x * 0.35, roadmap_stage.size.x), roadmap_stage.size.y)
	loadout.seat(data)
	var veil := 0.0 if loadout.visible else 1.0
	for part: CanvasItem in [leg_strip, boss_track, values_grid]:
		part.modulate.a = veil
	for text: CanvasItem in [strip_title, values_note]:  # ihre Schriftfarbe steckt in modulate
		text.self_modulate.a = veil

## Setzt die wirkenden Boss-Konditionen (GameRun.active_clause_sides) als Zeilen.
func set_clause_rows(sides: Array[Dictionary]) -> void:
	if not _built or round_hero == null:
		return
	_hide_marker_hint()  # die gehoverte Zeile wird gleich freigegeben
	round_hero.set_sides(sides)

## Abrechnung: die Klausel-Zeilen wischen fort. Liefert die Dauer, damit der Aufrufer
## den Shop erst danach öffnet.
func sweep_clause_rows() -> float:
	if round_hero == null:
		return 0.0
	_hide_marker_hint()
	return round_hero.sweep()

## Die Neuwurf-Auskunft (RerollPanelView.set_state); leer = kein Wurf liegt, der Stand kehrt zurück.
func set_reroll(state: Dictionary) -> void:
	if not _built or reroll_panel == null:
		return
	var live := not state.is_empty()
	if live:
		reroll_panel.set_state(state)
		reroll_risk.set_state(state)
	if reroll_panel.visible != live:
		reroll_panel.visible = live
		reroll_risk.visible = live
		_layout_band()

func _layout_band() -> void:
	if hand_band == null or round_hero == null:
		return
	# Ohne Wurf trägt die Karte der Runde das ganze Band, sonst steht links die Neuwurf-Auskunft.
	_place(round_hero, Rect2(Vector2.ZERO, hand_band.size))
	round_hero.set_left_share(RoundHeroView.LEFT_SHARE if reroll_panel.visible else 0.0)
	var left := Rect2(0.0, 0.0, hand_band.size.x * RoundHeroView.LEFT_SHARE
		- round_hero.unit_px * RoundHeroView.PAD_UNITS * 0.25, hand_band.size.y)
	_place(reroll_panel, left)
	var pad := round_hero.unit_px * RoundHeroView.PAD_UNITS
	var x := round_hero.card_left() + pad * 0.5
	var head := round_hero.unit_px * HEADER_UNITS
	_place(header, Rect2(x, pad * 0.6, hand_band.size.x - x - pad, head))
	# Liegt ein Wurf, steht das Fumble-Risiko unter Geld und Energie, die Konditionen rücken hinab.
	var risk_h := round_hero.unit_px * RerollPanelView.RISK_UNITS if reroll_risk.visible else 0.0
	if reroll_risk.visible:
		var below := maxf(pad * 0.6 + head, header.position.y + header.size.y) + round_hero.unit_px * 0.4
		_place(reroll_risk, Rect2(x, below, hand_band.size.x - x - pad, risk_h))
		risk_h = below + risk_h - pad
	round_hero.set_head_room(maxf(head, risk_h))

## Hinweis-Karte für Klausel-Zeilen und Laufwerte.
func _build_marker_hint(u: float) -> void:
	marker_hint = HintCard.new(u)
	marker_hint.name = "MarkerHint"
	roadmap_stage.add_child(marker_hint)

func _show_hint(anchor_control: Control, title: String, body: String, accent: Color) -> void:
	if marker_hint == null:
		return
	var u := size.x / 100.0
	marker_hint.show_for(anchor_control, roadmap_stage, title, body, accent, u * 1.2)

func _hide_marker_hint() -> void:
	if marker_hint != null:
		marker_hint.hide_card()

func _on_stage_resized() -> void:
	_layout_stage()

## Rechtecke der Bühne (Bühnen-Koordinaten): strip_title, strip, bosses, grid.
func stage_rects() -> Dictionary:
	var s := roadmap_stage.size
	var u := size.x / 100.0
	var gap := u * SECTION_GAP_UNITS
	var rects := {}
	var grid_h := u * RunValuesGrid.TILE_HEIGHT_UNITS
	rects["grid"] = Rect2(0.0, s.y - grid_h, s.x, grid_h)
	var top := 0.0
	var mid_h := maxf(s.y - grid_h - gap - top, 1.0)
	var col_gap := u * COLUMN_GAP_UNITS
	var ladder_w := (s.x - col_gap) * LADDER_SHARE
	var caption_h := u * CAPTION_UNITS * 1.6
	rects["strip_title"] = Rect2(0.0, top, ladder_w, caption_h)
	rects["strip"] = Rect2(0.0, top + caption_h, ladder_w, maxf(mid_h - caption_h, 1.0))
	rects["bosses"] = Rect2(ladder_w + col_gap, top, maxf(s.x - ladder_w - col_gap, 1.0),
		mid_h * BOSS_TRACK_SHARE)
	return rects

## Stellt alles auf der Bühne nach stage_rects.
func _layout_stage() -> void:
	var s := roadmap_stage.size
	if s.x < 40.0 or s.y < 40.0 or leg_strip == null:
		return
	var r := stage_rects()
	_place(strip_title, r["strip_title"])
	_place(leg_strip, r["strip"])
	_place(boss_track, r["bosses"])
	_place(values_grid, r["grid"])
	_place(values_note, r["grid"])

func _place(control: Control, rect: Rect2) -> void:
	if control == null:
		return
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

## Die BOSSE des Laufs als Leiste: geschaffte gefüllt, der nächste pulsiert, darunter sein Lohn.
class BossTrack extends Control:
	const TITLE := "Boss %d von %d"
	const WON := "Lauf gewonnen"
	const ENDLESS := "Endlos · Boss %d"
	var unit_px := 8.0
	var state: Dictionary = {}
	var _time := 0.0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func set_state(view_state: Dictionary) -> void:
		state = view_state
		queue_redraw()

	## Der Boss, um den es geht (1..count).
	func current() -> int:
		if bool(state.get("endless", false)):
			return int(state.get("bosses_beaten", 0)) + 1
		return mini(int(state.get("bosses_beaten", 0)) + 1, int(state.get("boss_count", GameRun.BOSS_COUNT)))

	static func reward_of(boss: int) -> String:
		return GameRun.boss_reward_name(boss)

	func title_text() -> String:
		if bool(state.get("won", false)):
			return WON
		if bool(state.get("endless", false)):
			return ENDLESS % current()
		return TITLE % [current(), int(state.get("boss_count", GameRun.BOSS_COUNT))]

	## "Lohn: Expansion · Boss zahlt 225 Gems".
	func reward_text() -> String:
		if bool(state.get("won", false)):
			return ""
		var gems := int(state.get("boss_gems", 0))
		if gems <= 0:
			return "Lohn: %s" % reward_of(current())
		return "Lohn: %s · Boss zahlt %s Gems" % [reward_of(current()), PotReadoutView.group_digits(gems)]

	func _process(delta: float) -> void:
		_time += minf(delta, 0.05)
		if is_visible_in_tree():
			queue_redraw()

	func _draw() -> void:
		if size.x < 20.0 or size.y < 20.0:
			return
		var u := unit_px
		var font := get_theme_default_font()
		var box := StyleBoxFlat.new()
		box.bg_color = Color(0.07, 0.065, 0.16, 0.6)
		box.set_corner_radius_all(int(u * 0.8))
		draw_style_box(box, Rect2(Vector2.ZERO, size))
		var count := int(state.get("boss_count", GameRun.BOSS_COUNT))
		var beaten := int(state.get("bosses_beaten", 0))
		var head_h := u * 3.4
		_text(Rect2(u, u * 0.6, size.x - u * 2.0, head_h), title_text(), u * 2.4, CasinoStyle.BOSS_COLOR, font)
		var row_y := u * 0.6 + head_h + (size.y - head_h - u * 6.0) * 0.5
		var step := (size.x - u * 4.0) / float(maxi(count, 1))
		var radius := minf(step * 0.32, u * 2.6)
		for i in count:
			var center := Vector2(u * 2.0 + step * (float(i) + 0.5), row_y)
			var tint := CasinoStyle.BOSS_COLOR
			if i < beaten:
				draw_circle(center, radius, Color(tint, 0.85))
			else:
				var now := i == beaten
				var alpha := 0.65 + 0.3 * sin(_time * 3.0) if now else 0.3
				draw_arc(center, radius, 0.0, TAU, 32, Color(tint, alpha), maxf(1.5, u * (0.4 if now else 0.25)), true)
			_text(Rect2(center.x - radius, center.y - radius, radius * 2.0, radius * 2.0), str(i + 1),
				radius * 1.1, CasinoStyle.CARD_TEXT if i < beaten else Color(CasinoStyle.CARD_TEXT, 0.7), font)
		_text(Rect2(u, size.y - u * 4.2, size.x - u * 2.0, u * 3.4), reward_text(), u * 2.0,
			CasinoStyle.CARD_MUTED, font)

	func _text(rect: Rect2, text: String, max_size: float, color: Color, font: Font) -> void:
		if font == null or text == "":
			return
		var font_size := maxi(6, int(max_size))
		while font_size > 6 and font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > rect.size.x:
			font_size -= 1
		var y := rect.position.y + (rect.size.y - font.get_height(font_size)) * 0.5 + font.get_ascent(font_size)
		draw_string(font, Vector2(rect.position.x, y), text, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, font_size, color)
