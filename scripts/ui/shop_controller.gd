class_name ShopController
extends Control
## Der Shop zwischen den Runden - ein Neon-Panel auf der Hub-Fläche des
## Tisch-Displays, bedient über die Maus-Weiterleitung. Die Seite liest sich als
## CHARMS (drei Plätze) und PAKETE (Spieler-Entscheid 2026-11-16: EINE Fläche, zwei
## Reihen zu drei Plätzen, auf jedem kann jede Paket-Art liegen) auf EINEM
## Spaltenraster. Darunter das AUSKUNFTS-BAND und der Fuß. Körper zeichnet dieser
## Laden nie selbst; er MELDET Platz-Rechtecke und Inhalte (place_anchors/
## place_rects/place_stock), aufgestellt wird alles von scene_root.
## "Umblättern" auf eine NEUE Seite würfelt frische Angebote aus und kostet eine
## steigende Gebühr; bereits gesehene Seiten bleiben stehen (MenuSpread) und sind
## gratis erreichbar. Zustands-Mutation läuft ausschließlich über GameRun-Methoden;
## auf closed reagiert scene_root. Alle Maße: Einheit u = Breite/100 (wie HubView).

signal closed
## Ein Paket-Platz ist gekauft (VOR dem Neuaufbau der Auslage): scene_root fliegt
## die Hülle ins Lager bzw. schickt die Sonder-Karte als Licht ins Magazin.
signal shop_pack_purchased(seat: int)
## Das Kleingedruckte hat den Kaufpreis zurückgegeben - gebucht ist er längst,
## scene_root schickt ihn nur noch als Licht ins Chip-Tray.
signal pack_refunded(from_px: Vector2, amount: int)
## Die Auslage hat sich geändert (Seite gezeigt, gekauft) - scene_root stellt die
## Körper nach. Der Laden fasst nie einen an.
signal vitrine_changed
## Klick auf ein Schlüsselwort im Wirkungstext einer Charm-Karte.
signal lexikon_requested(entry_id: String)
## Ein Kauf wurde abgelehnt (zu wenig Geld, Lager voll) - scene_root spielt den Ton.
signal purchase_denied
## Gleich wird der Charm dieses Platzes gebucht: seine Diskette fliegt zum Laufwerk.
signal charm_purchasing(index: int)

## Die zwei ANKUNFTS-GRADE der Auslage: STEIGEN heißt, dass Ware durch die Fläche
## kommt, LIEGENBLEIBEN heißt, dass gar nichts geschehen ist - das sichtbar
## gemachte Versprechen der Sortiment-Sperre. Der Laden ENTSCHEIDET nur; gefahren
## wird in der Auslage.
const GRADE_STAND := "stand"
const GRADE_RISE := "rise"



## Gebühr fürs Aufschlagen einer NEUEN Doppelseite: $2, dann $3, $4 ...
## Je Besuch zurückgesetzt.
const FLIP_FEE_BASE := 2

## Farben im Display-Stil (80s Neon).
const NEON_CYAN := Color("#8be9fd")
const NEON_MAGENTA := Color("#ff79c6")
const NEON_GOLD := Color("#ffd319")
const NEON_GREEN := Color("#50fa7b")
const NEON_TEXT := Color(1.35, 1.35, 1.3)
const NEON_MUTED := Color(0.75, 0.78, 0.9)

## FESTE PROPORTIONEN: Kopf, Charm-Band und Fuß stehen in u, die Paket-Fläche mißt
## ihr größtes Paket. Der Rest verteilt sich als Luft zwischen die Regale.
const BAND_CHARM_UNITS := 26.0
## Die Kopfzeile in Hub-Art (Titel, Block und Runde, Sperre, Geld, Energie).
const HEADER_UNITS := 6.0
## Luft über den Projektoren: dort steigen ihre Hologramme, ohne die Überschrift zu decken.
const HOLO_CLEAR_UNITS := 6.0
## Der Fuß trägt die höchsten Knöpfe der Seite (gemessen: die Blätter-Pfeile mit
## ihrem Grad 3,2 u brauchen 5,9 u) - die Zahl steht bewußt darüber, sonst
## bestimmten die Knöpfe die Bandhöhe.
const BAND_FOOTER_UNITS := 6.2

## Das SPALTENRASTER: drei gleich breite Plätze über die volle Innenbreite, dieselben
## in jeder Zeile.
const COLUMNS := 3
const COLUMN_GAP := 2.0
## Die Paket-Fläche: zwei Reihen auf dem Raster, Fuge dazwischen in u.
const PACK_ROWS := 2
const PACK_ROW_GAP := 2.4

## Der STELLPLATZ eines Pakets: der liegende Kartengrundriß im EINEN Anzeigemaß
## (PackDrawerView.CASSETTE_SCALE) plus Stellluft, mindestens so tief wie die
## breiteste Schatulle quer. Die u-Maße sind nur sein Boden, solange nichts gemeldet ist.
const PLACE_ROOM := 1.15
const PLACE_MIN_WIDTH := 5.4
const PLACE_MIN_HEIGHT := 8.0
## Luft der breitesten Schatulle quer im Stellplatz.
const CASE_ROOM := 1.06

## Mindesthöhe des AUSKUNFTS-BANDES unter der Paket-Fläche (u).
const VITRINE_FOOTER_UNITS := 4.0
## Die PLATTE eines Paket-Platzes: Saum um Kopf und Stellplatz (u), Lichtkante unten.
const PLATE_SIDE := 2.6
const PLATE_TOP := 0.9
const PLATE_BOTTOM := 1.2
const PLATE_EDGE := 0.45
## Kleinster Grad, auf den ein langer Paketname schrumpft (u).
const WARE_NAME_MIN := 1.5
## Schriftgrade der Fußzeile (u): Fertig spricht eine Spur lauter.
const FOOT_FONT := 2.4
const DONE_FONT := 2.8
const FOOTER_MARGIN := 2.0
const FOOTER_STEPS := [2.0, 1.8, 1.6, 1.4, 1.25, 1.1]
const FLIP_DURATION := 0.25
## Charm-Zeile und Pakete blättern DIESELBE Doppelseite: die Charm-Zeile wechselt im
## Augenblick des BAND-SCHRITTS. Spiegelt LiftShaftView.SINK_TIME (ui/ greift nicht
## in table/ - ein Test hält die beiden Zahlen gleich).
const FLIP_DELAY := 0.4

## Eine aufgeschlagene Doppelseite (die Regel wohnt in ShopStock).
const MenuSpread := ShopStock.Spread

## Der laufende Spiellauf (setzt scene_root). Der Shop hört auf money_changed und
## packs_changed, damit Kaufbarkeit und Lager-Marke auch bei Änderungen von
## außen nachziehen.
var run: GameRun:
	set(value):
		if run != null and run.money_changed.is_connected(_on_run_money_changed):
			run.money_changed.disconnect(_on_run_money_changed)
		if run != null and run.charms_changed.is_connected(_on_run_charms_changed):
			run.charms_changed.disconnect(_on_run_charms_changed)
		if run != null and run.packs_changed.is_connected(_on_run_packs_changed):
			run.packs_changed.disconnect(_on_run_packs_changed)
		if run != null and run.energy_changed.is_connected(_on_run_energy_changed):
			run.energy_changed.disconnect(_on_run_energy_changed)
		run = value
		# Ein frischer Lauf bekommt einen frischen Laden - auch ohne Sperre.
		sortiment_locked = false
		spreads = []
		_standing_spread = null
		_vitrine_grade = GRADE_STAND
		_leaving = false  # der alte Laden räumt für den neuen nichts mehr ab
		if run != null:
			run.money_changed.connect(_on_run_money_changed)
			run.charms_changed.connect(_on_run_charms_changed)
			run.packs_changed.connect(_on_run_packs_changed)
			run.energy_changed.connect(_on_run_energy_changed)

## Breiteneinheit (size.x / 100), in _build_layout gesetzt.
var u := 8.0

## Gerüst-Referenzen (je open() frisch gebaut).
var money_label: Label
var energy_label: Label
var round_label: Label
var content_root: VBoxContainer  # das CHARM-Regal (die Pakete liegen körperlich auf dem Tisch)
## Die Bet-Notiz im AUSKUNFTS-BAND - ohne Meldung unsichtbar.
var net_footer: LexikonText
## Das AUSKUNFTS-BAND unter der Paket-Fläche: dort spricht das gegriffene Paket.
var ware_foot: Control
## Die Auskunft des gegriffenen Pakets (Name + Beschreibung). Absolut positioniertes
## Overlay der SEITE, kein Layout-Kind - die Bandhöhen bleiben davon unberührt.
var page_label: Label
var done_button: Button
var page_back_button: Button
var page_next_button: Button
## Umschalter der Sortiment-Sperre (Kopfzeile).
var lock_button: Button

## Die PAKET-FLÄCHE: zwei Reihen zu drei Plätzen; der Laden meldet ihre Mitten, die
## Körper stellt scene_root.
var _pack_band: VBoxContainer
var pack_rows: Array[Control] = []
## Je Platz (Index = Platz): Stellplatz, Name und Preis darüber, Auskunft darunter.
var _place_pads: Array[Panel] = []
var _place_plates: Array[Panel] = []
var _place_names: Array[Label] = []
var _place_prices: Array[Label] = []
## Eine eben gebaute Fläche hat noch KEIN Rechteck - erst das Sortieren ihres Bandes
## stellt sie hin. Wer vorher mißt, stapelt alles auf den Ursprung.
var _places_fresh := true

## Grundriß der liegenden Charm-DISKETTE in Display-Pixeln (meldet scene_root).
var charm_disk_px := Vector2.ZERO

## Fußabdruck einer LIEGENDEN Kassette in Display-Pixeln (meldet scene_root).
## Daran ist der Stellplatz geschnitten - ein Weltmaß, kein u-Maß.
var data_cell_lie_px := Vector2.ZERO:
	set(value):
		if data_cell_lie_px.is_equal_approx(value):
			return
		data_cell_lie_px = value
		rebuild_places()

## Wie breit die BREITESTE Schatulle quer liegt, in Display-Pixeln (meldet scene_root):
## daran mißt der Stellplatz seine Tiefe.
var dice_case_across_px := 0.0:
	set(value):
		if is_equal_approx(dice_case_across_px, value):
			return
		dice_case_across_px = value
		rebuild_places()

var spreads: Array[ShopStock.Spread] = []
var current_spread_index: int = 0

## Die Seite, die gerade körperlich liegt, und der Grad, in dem die zuletzt gezeigte
## Seite dorthin kommt. Reine Anzeige-Buchführung.
var _standing_spread: ShopStock.Spread = null
var _vitrine_grade := GRADE_STAND
## Welches Paket die Flanke gerade erklärt ("" = keines).

## Der Laden RÄUMT AB: seine Seite steht noch (die Zeremonie der Auslage spielt auf
## ihr), er ist aber tot - kein Kauf, kein Neuaufbau, kein Forwarding. Erst
## finish_close() gibt die Fläche ab.
var _leaving := false

## Sortiment-Sperre: solange sie steht, würfelt open() NICHTS neu - der nächste
## Besuch findet dieselben Doppelseiten samt ihrer Kauf-Marken. Sie überlebt
## Runden, nicht den Lauf (siehe run-Setter).
var sortiment_locked: bool = false

## Ein Dock-Wechsel hat einen Neuaufbau der Auslage angemeldet - verhindert
## mehrere Neuaufbauten im selben Frame.
var _charm_rebuild_queued: bool = false

# Spiegel der AKTUELLEN Doppelseite - Kauf-Handler und Tests arbeiten dagegen.
var charm_options: Array[Charm] = []
var charm_buttons: Array[Button] = []
## Je Karte der Stellplatz der DISKETTE (die Körper stellt scene_root).
var charm_pads: Array[Control] = []
var charm_bought: Array[bool] = []
var packs: Array[Resource] = []
var pack_prices: Array[int] = []
var pack_bought: Array[bool] = []

var flip_tween: Tween

## Einmalige Meldung, die beim nächsten Öffnen oben erscheint (Nebenwetten-
## Ergebnis der geräumten Runde); von scene_root vor open() gesetzt.
var pending_bet_notice: String = ""
## Das Wett-Ergebnis dieses Besuchs: es steht im Auskunfts-Band, solange nichts
## gegriffen ist - eine eigene Zeile schob den Fuß aus dem Fenster.
var bet_notice: String = ""
## Öffnet den Shop frisch auf der ersten Doppelseite (Gebühr startet neu);
## baut das Gerüst passend zur aktuellen Größe. Ist das Sortiment gesperrt,
## bleiben die bestehenden Seiten samt Kauf-Marken stehen.
func open() -> void:
	_leaving = false  # ein Wieder-Aufdecken bricht jeden Abgang hart ab
	_build_layout()
	if not sortiment_locked or spreads.is_empty() or run.shop_closed():
		spreads = [_build_spread()]
		current_spread_index = 0
	_relayout_and_show()

## Wieder-Eintritt über den Hub-Knopf: dieselbe Auslage, NICHTS wird neu gewürfelt.
## Gekaufte Ware bleibt weg, die Seite bleibt stehen - der Laden ist derselbe, der
## Spieler geht nur noch einmal hinein. Ohne Auslage (Laden nie offen gewesen)
## rollt er wie beim ersten Öffnen.
func reopen() -> void:
	_leaving = false  # ein Wieder-Aufdecken bricht jeden Abgang hart ab
	_build_layout()
	if spreads.is_empty():
		spreads = [_build_spread()]
		current_spread_index = 0
	_relayout_and_show()

## Die stehende Auslage zeigen - der gemeinsame Schluss von open() und reopen().
func _relayout_and_show() -> void:
	current_spread_index = clampi(current_spread_index, 0, spreads.size() - 1)
	_show_spread()
	visible = true

# --- Gerüst (Neon-Panel) -----------------------------------------------------

## Kopfzeile (Titel, Sperre, Geld), die drei Regale, das Auskunfts-Band und der
## Fuß (Blättern, Fertig). Der Neon-Rahmen kommt vom Hub darunter.
func _build_layout() -> void:
	for child in get_children():
		child.queue_free()
	u = maxf(size.x, 640.0) / 100.0
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Inhalt darf nie über den Hub-Rahmen hinausragen (die Maus-Weiterleitung
	# endet an der Hub-Fläche).
	clip_contents = true


	# Die Paket-Auskunft steht VOR dem Layout in der Kindliste: sie ist ein Overlay,
	# kein Band - und das Möbel der Seite bleibt so ihr letztes Kind.

	var margin := MarginContainer.new()
	margin.name = "Margin"
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", int(u * PAGE_MARGIN))
	margin.add_theme_constant_override("margin_right", int(u * PAGE_MARGIN))
	margin.add_theme_constant_override("margin_top", int(u * 2.0))
	margin.add_theme_constant_override("margin_bottom", int(u * 2.0))
	add_child(margin)

	var root := VBoxContainer.new()
	root.name = "Root"
	root.add_theme_constant_override("separation", int(u * 1.2))
	margin.add_child(root)

	_build_header(root)

	# Nebenwetten-Ergebnis der letzten Runde (einmalig, dann verbraucht).
	bet_notice = pending_bet_notice
	pending_bet_notice = ""

	# Die Luft zwischen den Regalen wächst mit der Seite, die Regale nie.
	root.add_child(_band_spacer("AirTop"))

	# Regal 1: CHARMS - digitale Ware, je Doppelseite neu bebaut (_rebuild_content).
	content_root = VBoxContainer.new()
	content_root.name = "Content"
	content_root.add_theme_constant_override("separation", int(u * ZONE_SEPARATION))
	content_root.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	content_root.custom_minimum_size = Vector2(0.0, charm_band_height())
	content_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(content_root)

	root.add_child(_band_spacer("AirMiddle"))

	# Regal 2: PAKETE - zwei Reihen zu drei Plätzen, jede Art auf jedem Platz.
	_pack_band = VBoxContainer.new()
	_pack_band.name = "PackBand"
	_pack_band.add_theme_constant_override("separation", int(u * ZONE_SEPARATION))
	_pack_band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pack_band.add_child(_heading_row("PAKETE"))
	var rows := VBoxContainer.new()
	rows.name = "PackRows"
	rows.add_theme_constant_override("separation", int(u * PACK_ROW_GAP))
	rows.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pack_band.add_child(rows)
	pack_rows.clear()
	for r in PACK_ROWS:
		var row := _shelf_row("PackRow%d" % r, _place_seat_size().y)
		rows.add_child(row)
		pack_rows.append(row)
	_fill_places()
	# GEMELDET, nicht geraten: erst das Sortieren der Reihen stellt die Plätze hin.
	rows.sort_children.connect(func() -> void: _places_fresh = false)
	root.add_child(_pack_band)

	# Das AUSKUNFTS-BAND trägt nur das Wett-Ergebnis und teilt sich die Resthöhe.
	ware_foot = Control.new()
	ware_foot.name = "WareFoot"
	ware_foot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ware_foot.size_flags_vertical = Control.SIZE_EXPAND_FILL
	ware_foot.custom_minimum_size = Vector2(0.0, u * VITRINE_FOOTER_UNITS)
	root.add_child(ware_foot)
	_build_net_footer()

	_build_footer(root)
	_refresh_lock_button()

## Ein Luftband, das sich die Resthöhe mit den anderen teilt.
func _band_spacer(node_name: String) -> Control:
	var spacer := Control.new()
	spacer.name = node_name
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	return spacer

## Kopfzeile wie am Hub: Titel, Block und Runde, Sperre, Geld grün, Energie mit Blitz.
## Überhelle Farben blühen im HDR-Display (use_hdr_2d).
func _build_header(root: Control) -> void:
	var header := HBoxContainer.new()
	header.name = "Header"
	header.add_theme_constant_override("separation", int(u * 1.4))
	header.custom_minimum_size = Vector2(0.0, u * HEADER_UNITS)
	header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(header)
	var title := CasinoStyle.label(_spaced("LADEN"), u * 3.6, Color(1.5, 0.72, 1.2))
	title.name = "Title"
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	header.add_child(title)
	round_label = CasinoStyle.label(_round_text(), u * 2.6, CasinoStyle.DEAL_TEXT)
	round_label.name = "RoundLabel"
	round_label.clip_text = true
	round_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	round_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	header.add_child(round_label)
	lock_button = HubView.make_steel_button(header, "LockButton", "", HubView.HubGlyph.UNLOCK, u)
	lock_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	lock_button.pressed.connect(_on_lock_pressed)
	money_label = CasinoStyle.label("$0", u * 4.0, CasinoStyle.MONEY, HORIZONTAL_ALIGNMENT_RIGHT)
	money_label.name = "MoneyLabel"
	money_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	header.add_child(money_label)
	var bolt := HubView.HubGlyph.new(HubView.HubGlyph.BOLT, HubView.ENERGY_COLOR)
	bolt.name = "EnergyBolt"
	bolt.custom_minimum_size = Vector2(u * 2.4, u * 4.0)
	bolt.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	header.add_child(bolt)
	energy_label = CasinoStyle.label("0/0", u * 4.0, HubView.ENERGY_COLOR, HORIZONTAL_ALIGNMENT_RIGHT)
	energy_label.name = "EnergyLabel"
	energy_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	header.add_child(energy_label)
	_refresh_energy()
	var rail := CasinoStyle.rail(NEON_MAGENTA, u)
	rail.name = "HeaderRail"
	rail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root.add_child(rail)

func _round_text() -> String:
	return HubView.header_text(run.round_number) if run != null else ""

func _refresh_energy() -> void:
	if energy_label != null and is_instance_valid(energy_label) and run != null:
		energy_label.text = "%d/%d" % [run.energy, run.energy_cap()]

func _on_run_energy_changed(_value: int) -> void:
	_refresh_energy()

## Fußzeile in Stahl wie am Hub: Blättern links, Fertig rechts in Gold.
func _build_footer(root: Control) -> void:
	var footer := HBoxContainer.new()
	footer.name = "Footer"
	footer.add_theme_constant_override("separation", int(u * 1.5))
	footer.custom_minimum_size = Vector2(0.0, u * BAND_FOOTER_UNITS)
	root.add_child(footer)
	page_back_button = HubView.make_steel_button(footer, "PageBack", "‹ Zurück", "", u,
		HubView.STEEL, FOOT_FONT)
	page_back_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	page_back_button.pressed.connect(_on_page_back_pressed)
	page_label = CasinoStyle.label("Seite 1", u * FOOT_FONT, NEON_MUTED)
	page_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	footer.add_child(page_label)
	page_next_button = HubView.make_steel_button(footer, "PageNext", "›", "", u, NEON_CYAN, FOOT_FONT)
	page_next_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	page_next_button.pressed.connect(_on_page_next_pressed)
	var footer_spacer := Control.new()
	footer_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	footer_spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	footer.add_child(footer_spacer)
	# Fertig ist die primäre Aktion der Seite - der EINZIGE Knopf mit vollem Gold-Saum.
	done_button = HubView.make_steel_button(footer, "DoneButton", "Fertig", HubView.HubGlyph.CHECK, u,
		NEON_GOLD, DONE_FONT, true)
	done_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	done_button.pressed.connect(_on_done_pressed)

# --- Das SPALTENRASTER ----------------------------------------------------------

## Breite eines Platzes in einer Zeile der Breite width. Rein und prüfbar.
static func column_width_in(width: float, gap: float) -> float:
	return maxf((width - gap * float(COLUMNS - 1)) / float(COLUMNS), 0.0)

## Linke Kante des Platzes index in einer Zeile der Breite width.
static func column_x(width: float, gap: float, index: int) -> float:
	return float(index) * (column_width_in(width, gap) + gap)

## Die Innenbreite der Seite - so breit ist jede Regalzeile.
func _inner_width() -> float:
	return maxf(size.x - float(int(u * PAGE_MARGIN)) * 2.0, 0.0)

func column_width() -> float:
	return column_width_in(_inner_width(), u * COLUMN_GAP)

## Eine Regalzeile: drei gleich breite Plätze, an ANKERN gehängt - so stehen sie mit
## ihrem Rechteck, sobald die Zeile ihres hat, in jeder Zeile auf denselben Kanten.
func _shelf_row(row_name: String, height: float) -> Control:
	var row := Control.new()
	row.name = row_name
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.custom_minimum_size = Vector2(0.0, height)
	var n := float(COLUMNS)
	var gap := u * COLUMN_GAP
	for i in COLUMNS:
		var cell := Control.new()
		cell.name = "Place%d" % i
		cell.mouse_filter = Control.MOUSE_FILTER_IGNORE
		# Erst rechts, dann links: ein linker Anker rechts des rechten würde geklemmt.
		cell.set_anchor_and_offset(SIDE_RIGHT, float(i + 1) / n, -gap * (n - 1.0 - float(i)) / n)
		cell.set_anchor_and_offset(SIDE_LEFT, float(i) / n, gap * float(i) / n)
		cell.set_anchor_and_offset(SIDE_TOP, 0.0, 0.0)
		cell.set_anchor_and_offset(SIDE_BOTTOM, 1.0, 0.0)
		row.add_child(cell)
	return row

## Ein Kind waagerecht MITTIG in seinen Platz hängen, oben bündig.
static func _center_in_place(child: Control, width: float, height: float) -> void:
	child.set_anchor_and_offset(SIDE_RIGHT, 0.5, width * 0.5)
	child.set_anchor_and_offset(SIDE_LEFT, 0.5, -width * 0.5)
	child.set_anchor_and_offset(SIDE_TOP, 0.0, 0.0)
	child.set_anchor_and_offset(SIDE_BOTTOM, 0.0, height)

# --- Die Paket-Plätze (gemeldete Geometrie, kein Körper) --------------------------

## Wie viele Plätze die Fläche hat - fest, verkaufte und leere eingeschlossen.
func place_count() -> int:
	return GameRun.SHOP_PACK_PLACES

## Die Reihe eines Platzes (0 = oben).
static func row_of(seat: int) -> int:
	return seat / COLUMNS

## Der STELLPLATZ: liegender Kartengrundriß plus Stellluft, mindestens so tief wie die
## breiteste Schatulle quer - jeder Platz trägt jede Art. Ein u-Boden hält ein Fenster,
## dem noch niemand einen Grundriß gemeldet hat.
func place_pad_size() -> Vector2:
	var card := data_cell_lie_px * PackDrawerView.CASSETTE_SCALE * PLACE_ROOM
	return Vector2(maxf(u * PLACE_MIN_WIDTH, card.x),
		maxf(maxf(u * PLACE_MIN_HEIGHT, card.y), dice_case_across_px * CASE_ROOM))

## Ein ganzer Platz: die Platte um Name, Preis und Stellplatz.
func _place_seat_size() -> Vector2:
	return Vector2(column_width(), u * PLATE_TOP + _place_head_height() + place_pad_size().y
		+ u * PLATE_BOTTOM)

## Die Platte im Platz (lokal): so breit wie der Stellplatz plus Saum, nie breiter als die Spalte.
func _plate_rect() -> Rect2:
	var whole := _place_seat_size()
	var width := minf(place_pad_size().x + u * PLATE_SIDE * 2.0, whole.x)
	return Rect2((whole.x - width) * 0.5, 0.0, width, whole.y)

func _price_height() -> float:
	return ThemeDB.fallback_font.get_height(maxi(8, int(u * WARE_PRICE_FONT)))

func _name_height() -> float:
	return ThemeDB.fallback_font.get_height(maxi(8, int(u * WARE_SOUL_FONT)))

## Name und Preis - der Kopf über dem Stellplatz.
func _place_head_height() -> float:
	var gap := u * WARE_PRICE_GAP
	return _name_height() + gap * 0.5 + _price_height() + gap * 0.5

func _fill_places() -> void:
	_place_pads.clear()
	_place_plates.clear()
	_place_names.clear()
	_place_prices.clear()
	for seat in place_count():
		var r := row_of(seat)
		if r >= pack_rows.size():
			break
		var places := pack_rows[r].get_children()
		var column := seat % COLUMNS
		if column < places.size():
			places[column].add_child(_place_seat(seat))
	_places_fresh = true
	_refresh_place_labels()

## Ein neuer Grundriß mitten im Besuch: die Plätze werden neu geschnitten.
func rebuild_places() -> void:
	if pack_rows.is_empty() or not is_instance_valid(pack_rows[0]):
		return
	for row in pack_rows:
		for place in row.get_children():
			for child in place.get_children():
				child.queue_free()
		row.custom_minimum_size = Vector2(0.0, _place_seat_size().y)
	_fill_places()
	var rows := pack_rows[0].get_parent() as Container
	if rows != null:
		rows.queue_sort()  # frische Knöpfe: erst das nächste Sortieren gilt
	_refresh_ware_prices()

## Ein Platz: der leere KNOPF fängt Klick und Zeiger über die ganze Spalte; gezeichnet
## wird die PLATTE, darin oben Name und Preis, darunter der Stellplatz.
func _place_seat(seat: int) -> Button:
	var pad_size := place_pad_size()
	var whole := _place_seat_size()
	var plate_rect := _plate_rect()
	var gap := u * WARE_PRICE_GAP
	var top := u * PLATE_TOP
	var button := Button.new()
	button.name = "PackSeat"
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for state in ["normal", "hover", "pressed", "disabled", "focus"]:
		button.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	_center_in_place(button, whole.x, whole.y)
	var plate := Panel.new()
	plate.name = "Plate"
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plate.position = plate_rect.position
	plate.size = plate_rect.size
	plate.add_theme_stylebox_override("panel", plate_box(NEON_CYAN, false, u))
	button.add_child(plate)
	_place_plates.append(plate)
	var name_label := CasinoStyle.label("", u * WARE_SOUL_FONT, NEON_TEXT, HORIZONTAL_ALIGNMENT_CENTER)
	name_label.name = "Name"
	name_label.clip_text = true
	name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	name_label.position = Vector2(plate_rect.position.x, top)
	name_label.size = Vector2(plate_rect.size.x, _name_height())
	button.add_child(name_label)
	_place_names.append(name_label)
	var tag := CasinoStyle.label("", u * WARE_PRICE_FONT, CasinoStyle.MONEY, HORIZONTAL_ALIGNMENT_CENTER)
	tag.name = "Price"
	tag.position = Vector2(plate_rect.position.x, top + _name_height() + gap * 0.5)
	tag.size = Vector2(plate_rect.size.x, _price_height())
	button.add_child(tag)
	_place_prices.append(tag)
	var pad := Panel.new()
	pad.name = "Pad"
	pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pad.position = Vector2((whole.x - pad_size.x) * 0.5, top + _place_head_height())
	pad.size = pad_size
	pad.add_theme_stylebox_override("panel", _place_box())
	button.add_child(pad)
	_place_pads.append(pad)
	# Nur der KLICK hängt hier: Anheben und Auskunft fragt scene_root je Bild ab.
	button.pressed.connect(buy_pack.bind(seat))
	button.set_meta(&"sfx_silent", true)  # der Kauf klingt selbst
	return button

## Die PLATTE eines Platzes: versenkter Grund, Saum in der Farbe der Ware, unten ihre
## Lichtkante. Leer bleibt nur ein schwacher Umriß. Rein und prüfbar.
static func plate_box(tint: Color, lit: bool, unit: float) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = Color("#0a0918d9") if lit else Color("#0a091866")
	var rim := tint.clamp()
	box.border_color = Color(rim, 0.5 if lit else 0.12)
	box.set_border_width_all(maxi(1, int(unit * 0.16)))
	box.border_width_bottom = maxi(2, int(unit * PLATE_EDGE)) if lit else maxi(1, int(unit * 0.16))
	box.set_corner_radius_all(int(unit * 1.0))
	return box

## Der Stellplatz ist eine flache Mulde in der Platte - ein Paket liegt darauf.
func _place_box() -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = Color("#05040ecc")
	box.border_color = Color(NEON_CYAN.r, NEON_CYAN.g, NEON_CYAN.b, 0.14)
	box.set_border_width_all(maxi(1, int(u * 0.12)))
	box.set_corner_radius_all(int(u * 0.6))
	return box

## STEHT die Fläche wirklich? Eine eben gebaute hat bis zum nächsten Sortieren
## keine Rechtecke - wer stellt, mißt erst, wenn es soweit ist.
func places_laid_out() -> bool:
	return not _places_fresh

## Display-Pixel der STELLPLATZ-Mitten (leere eingeschlossen) - dort liegt das
## Paket, und von dort fährt ein gekauftes los.
func place_anchors() -> Array[Vector2]:
	var out: Array[Vector2] = []
	for pad in _place_pads:
		if is_instance_valid(pad):
			out.append(pad.get_global_rect().get_center())
	return out

## Dieselben Stellplätze als Rechtecke.
func place_rects() -> Array[Rect2]:
	var out: Array[Rect2] = []
	for pad in _place_pads:
		if is_instance_valid(pad):
			out.append(pad.get_global_rect())
	return out

## Die Mitte EINES Stellplatzes (Display-Pixel; leer = nicht ausgelegt).
func place_anchor(seat: int) -> Vector2:
	if seat >= 0 and seat < _place_pads.size() and is_instance_valid(_place_pads[seat]):
		return _place_pads[seat].get_global_rect().get_center()
	return get_global_rect().get_center()

## Was auf den Plätzen liegt: je Platz sein Paket, null für verkauft oder leer. Die
## Lücken sind index-treu - ein Griff meint immer denselben Platz.
func place_stock() -> Array:
	var out: Array = []
	for seat in place_count():
		out.append(_shown_pack(seat))
	return out

## Das Paket eines Platzes, gekauft oder nicht (null = keines gewürfelt).
func pack_at(seat: int) -> Resource:
	return packs[seat] if seat >= 0 and seat < packs.size() else null

func _shown_pack(seat: int) -> Resource:
	if seat < 0 or seat >= packs.size() or seat >= pack_bought.size() or pack_bought[seat]:
		return null
	return packs[seat]

## Wie hoch eine umbrechende Zeile WIRKLICH steht: Godot rechnet je Zeile
## Schrifthöhe PLUS Zeilenabstand - text_block_height läßt den letzten weg, und
## genau der schnitt die unterste Zeile ab.
static func wrapped_height(font: Font, text: String, width: float, px: int,
		spacing: int) -> float:
	if font == null:
		return 0.0
	return float(WorkshopView.text_block_lines(font, text, width, px)) \
		* (font.get_height(px) + float(spacing))


# --- Das Wett-Ergebnis im Auskunfts-Band ---------------------------------------

func _build_net_footer() -> void:
	net_footer = LexikonText.new()
	net_footer.name = "NetFooter"
	net_footer.center_h = true
	net_footer.center_v = true
	net_footer.set_style(int(u * float(FOOTER_STEPS[0])), NEON_GREEN)
	net_footer.share_hint(self, _keyword_hint_card(int(u * float(FOOTER_STEPS[0]))))
	net_footer.entry_requested.connect(func(id: String) -> void: lexikon_requested.emit(id))
	net_footer.visible = false
	ware_foot.add_child(net_footer)
	if bet_notice != "":
		# Erst ausgelegt kennt das Band sein Maß.
		ware_foot.resized.connect(_redraw_foot, CONNECT_ONE_SHOT)

## Die Bet-Notiz im Auskunfts-Band.
func _redraw_foot() -> void:
	if net_footer == null or not is_instance_valid(net_footer):
		return
	net_footer.set_source(bet_notice, "")
	net_footer.visible = bet_notice != ""
	if bet_notice == "":
		return
	# Der Platz wird beim ANZEIGEN gerechnet: erst dann steht das Band gemessen da.
	var field := ware_foot.size
	var margin := u * FOOTER_MARGIN
	var room := Vector2(maxf(field.x - margin * 2.0, 1.0), maxf(field.y, 1.0))
	net_footer.position = Vector2(margin, 0.0)
	net_footer.size = room
	net_footer.set_style(_footer_font(room, u), NEON_GREEN)

## Der Grad der Zeile: der größte, in dem sie umgebrochen noch ins Band paßt.
func _footer_font(block: Vector2, bay_u: float) -> int:
	var smallest := maxi(8, int(bay_u * float(FOOTER_STEPS[FOOTER_STEPS.size() - 1])))
	for step in FOOTER_STEPS:
		var px := maxi(8, int(bay_u * float(step)))
		if net_footer.measure(block.x, px) <= block.y:
			return px
	return smallest

## Die Namensfarbe eines Pakets: Sorte bzw. Stufe.
static func ware_tint(item: Object) -> Color:
	if item is ModulePack:
		return ModulePack.TINT
	if item is DicePack:
		return PackDrawerView.dice_pack_tint((item as DicePack).sort)
	if item is CardPack:
		return PackDrawerView.card_pack_tint((item as CardPack).sort)
	if item is Pack:
		return PackDrawerView.pack_tint(item as Pack)
	return NEON_TEXT

## Der Grad, in dem der Name ungeschnitten auf die Platte paßt.
func _name_font(label: Label) -> int:
	var font := label.get_theme_font("font")
	var px := maxi(8, int(u * WARE_SOUL_FONT))
	var smallest := maxi(8, int(u * WARE_NAME_MIN))
	while font != null and px > smallest 			and font.get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > label.size.x - u:
		px -= 1
	return px

## Der Name je Platz - ein verkaufter Platz schweigt.
func _refresh_place_labels() -> void:
	for seat in _place_names.size():
		var pack := _shown_pack(seat)
		var name_label := _place_names[seat]
		if not is_instance_valid(name_label):
			continue
		name_label.text = "" if pack == null else String(pack.get("display_name"))
		name_label.add_theme_font_size_override("font_size", _name_font(name_label))
		name_label.modulate = NEON_TEXT if pack == null else ware_tint(pack)
		if seat < _place_plates.size() and is_instance_valid(_place_plates[seat]):
			_place_plates[seat].add_theme_stylebox_override("panel",
				plate_box(NEON_CYAN if pack == null else ware_tint(pack), pack != null, u))

## Der Ton einer Seelen-Zeile: das Kantenglühen der Essenz selbst. Ein dunkler Ton
## (Vakuum glüht schwarz) wird auf ein lesbares Maß gehoben.
static func soul_tint(essence_id: String) -> Color:
	var glow := Essence.glow_for(essence_id)
	if glow.get_luminance() >= SOUL_MIN_LUMINANCE:
		return glow
	return glow.lerp(Color(1, 1, 1), SOUL_LIFT)

# --- Die Auslage (gemeldet, nie gezeichnet) ------------------------------------

## Der Ankunfts-Grad der zuletzt gezeigten Seite. scene_root liest ihn und fährt
## ihn EINMAL - jeder weitere Abgleich stellt hart nach.
func vitrine_grade() -> String:
	return _vitrine_grade

## Der Grad aus EINEM Fakt: liegt diese Seite gerade noch in der Auslage? Dann
## bleibt sie liegen, sonst steigt sie auf. Rein und prüfbar.
static func grade_for(standing: bool) -> String:
	return GRADE_STAND if standing else GRADE_RISE

## Die PHYSISCHE Regel schlägt die Seiten-Regel: eine Auslage OHNE Körper zeigt ihre
## Ware immer als ANKUNFT. Rein und prüfbar; der Wirt zählt die Körper.
static func grade_on_stand(grade: String, occupied: bool) -> String:
	return grade if occupied else GRADE_RISE

static func grade_rank(grade: String) -> int:
	return 1 if grade == GRADE_RISE else 0

## Der lautere von zwei Graden gewinnt: sammeln sich Meldungen an, bis die Auslage
## wirklich stellt, darf die leiseste die lauteste nicht verschlucken.
static func louder_grade(a: String, b: String) -> String:
	return a if grade_rank(a) >= grade_rank(b) else b

# --- Der Kauf ------------------------------------------------------------------

## Der EINE Kaufweg eines Platzes: Pakete buchen Preis und Öffnung zugleich (Module
## gehen gleich in den Einbau), die Sonder-Karte geht versiegelt ins Magazin.
func buy_pack(seat: int) -> void:
	var pack := _shown_pack(seat)
	if pack == null or run == null or _leaving:
		return
	var price := pack_prices[seat]
	if not _buyable(price):
		purchase_denied.emit()
		return
	var refund := 0
	if pack is Pack:
		refund = run.purchase_pack(pack as Pack, price)
	else:
		var bought := false
		if pack is CardPack:
			bought = run.purchase_card_pack(pack as CardPack, price) != null
		elif pack is DicePack:
			bought = run.purchase_dice_pack(pack as DicePack, price) != null
		elif pack is ModulePack:
			bought = not run.purchase_module_pack(pack as ModulePack, price).is_empty()
		if not bought:
			return
		refund = run.last_card_pack_refund
	pack_bought[seat] = true  # liegt im Spread - übersteht den Neuaufbau
	shop_pack_purchased.emit(seat)
	if refund > 0:
		pack_refunded.emit(place_anchor(seat), refund)
	_show_spread()

func _buyable(price: int) -> bool:
	return run.money >= price

## Der Preis eines Pakets je Art - dieselbe Quelle für Schild und Kauf.
func _price_of(pack: Resource) -> int:
	return ShopStock.pack_price(run, pack)

# --- Blättern ------------------------------------------------------------------

## Gebühr für die nächste NEUE Doppelseite; Wechselgeld-Charm UND eine hohe
## Fortschrittsstufe (TIER_CHEAP_FLIP) senken sie.
func _next_flip_fee() -> int:
	var base := maxi(1, FLIP_FEE_BASE + spreads.size() - 1)
	return maxi(0, roundi(base * run.shop_flip_fee_factor()))

## True, wenn Vorblättern eine neue Doppelseite auswürfeln würde.
func _next_flip_is_new() -> bool:
	return current_spread_index == spreads.size() - 1

func _on_page_next_pressed() -> void:
	if _next_flip_is_new():
		var fee := _next_flip_fee()
		if run.money < fee or run.shop_closed():
			return  # Knopf ist bei zu wenig Geld ohnehin deaktiviert
		run.add_money(-fee)
		run.note_shop_flip()
		spreads.append(_build_spread())
	current_spread_index += 1
	_show_spread()
	_play_flip_animation()

# --- Sortiment-Sperre ----------------------------------------------------------

func _on_lock_pressed() -> void:
	sortiment_locked = not sortiment_locked
	_refresh_lock_button()

## Der Knopf trägt die AKTION, nicht den Zustand - den zeigt seine Saumfarbe
## (Gold = gesperrt).
func _refresh_lock_button() -> void:
	if lock_button == null or not is_instance_valid(lock_button):
		return
	var accent := NEON_GOLD if sortiment_locked else HubView.STEEL
	lock_button.text = "Sperre lösen" if sortiment_locked else "Sortiment sperren"
	var glyph := lock_button.get_node_or_null("Glyph") as HubView.HubGlyph
	if glyph != null:
		glyph.kind = HubView.HubGlyph.LOCK if sortiment_locked else HubView.HubGlyph.UNLOCK
	HubView.style_steel_button(lock_button, accent, u)

## Zurückblättern ist immer gratis.
func _on_page_back_pressed() -> void:
	if current_spread_index == 0:
		return
	current_spread_index -= 1
	_show_spread()
	_play_flip_animation()

## Rein kosmetische Einblendung - der Spielzustand ist schon gewechselt, die
## Animation gate nichts (schnelles Klicken ersetzt sie einfach). Sie wartet den
## Warenumschlag darunter ab: die Karten der neuen Seite erscheinen, wenn auch die
## neue Ware kommt.
func _play_flip_animation() -> void:
	if flip_tween != null and flip_tween.is_valid():
		flip_tween.kill()
	content_root.modulate = Color(1, 1, 1, 0)
	flip_tween = create_tween()
	flip_tween.tween_interval(FLIP_DELAY)
	flip_tween.tween_property(content_root, "modulate:a", 1.0, FLIP_DURATION).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

# --- Doppelseiten bauen --------------------------------------------------------

## Frische Doppelseite: gewürfelt von ShopStock.
func _build_spread() -> ShopStock.Spread:
	return ShopStock.roll(run)

## Zeigt die aktuelle Doppelseite: Spiegel-Variablen umhängen, Spalten neu
## bebauen, Navigation und Kaufbarkeit aktualisieren.
func _show_spread() -> void:
	var spread := spreads[current_spread_index]
	_vitrine_grade = grade_for(spread == _standing_spread)
	spread.presented = true
	_standing_spread = spread
	charm_options = spread.charm_options
	charm_bought = spread.charm_bought
	packs = spread.packs
	# Preise je Besuch frisch: ein eben gekaufter Rabatt-Charm wirkt sofort.
	for i in spread.packs.size():
		spread.pack_prices[i] = _price_of(spread.packs[i])
	pack_prices = spread.pack_prices
	pack_bought = spread.pack_bought
	_refresh_place_labels()

	_rebuild_content(spread)
	page_label.text = "Seite %d" % (current_spread_index + 1)
	_refresh_afford_state()
	# EIN Melder für jede Änderung der Auslage: Seitenwechsel und Kauf laufen
	# beide durch _show_spread.
	vitrine_changed.emit()

## Gibt den Inhalt frei - auch beim Schließen wichtig, damit die
## 3D-Vorschau-Viewports nicht im Hintergrund weiterrendern.
func _clear_pages() -> void:
	if content_root != null:
		for child in content_root.get_children():
			child.queue_free()
	charm_buttons.clear()
	charm_pads.clear()

## Baut das CHARM-Regal der Seite: Titel und drei Plätze, je Platz eine Karte
## mittig. Die Karte füllt das feste Band - schrumpfen darf die Karte, das Band nie.
func _rebuild_content(spread: ShopStock.Spread) -> void:
	_clear_pages()

	content_root.add_child(_heading_row("CHARMS"))
	var holo_air := Control.new()
	holo_air.name = "HoloAir"
	holo_air.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holo_air.custom_minimum_size = Vector2(0.0, u * HOLO_CLEAR_UNITS)
	content_root.add_child(holo_air)
	var charm_row := _shelf_row("CharmShelf", _charm_card_height())
	content_root.add_child(charm_row)
	var podest_index := 0 if run.shop_rarity_tier() >= 1 else -1
	var places := charm_row.get_children()
	for i in mini(spread.charm_options.size(), places.size()):
		places[i].add_child(_build_charm_card(spread.charm_options[i], i, i == podest_index))

## Signaturfarbe der aktuellen Fortschrittsstufe (wie der Hub-Rahmen); der Laden
## trägt sie dezent auf seinen Säumen.
func _tier_color() -> Color:
	if run == null:
		return Color.WHITE
	var last := HubView.TIER_COLORS.size() - 1
	return HubView.TIER_COLORS[clampi(run.progress_tier() - 1, 0, last)]

## Akzentfarbe leicht zur Stufenfarbe ziehen (Zusammenhalt ohne die Rubrik-Farbe
## zu verfälschen).
func _tinted(accent: Color) -> Color:
	return accent.lerp(_tier_color(), 0.15)

# --- Maße der Charm-Karte ------------------------------------------------------

const ZONE_SEPARATION := 1.2
const HEADING_FONT := 2.2
const CARD_PRICE_FONT := 2.0
## Seitenrand der Seite (Margin) - die Plätze messen sich daran.
const PAGE_MARGIN := 3.0

## Das Preisschild AN der Ware: klein - kleiner als der Karten-Preis der Charms,
## damit die Hierarchie Charm-Karte > Ware bleibt.
const WARE_PRICE_FONT := 2.2
const WARE_PRICE_GAP := 0.6
## Die Namens-Zeile unter einem Würfel: eine Spur kleiner als der Preis.
const WARE_SOUL_FONT := 2.0
## Ab welcher Helligkeit ein Essenz-Glühen als Schriftfarbe taugt, und wie weit
## ein dunkleres zum Weiß gezogen wird (Vakuum glüht schwarz).
const SOUL_MIN_LUMINANCE := 0.45
const SOUL_LIFT := 0.6
func _heading_height() -> float:
	var font := ThemeDB.fallback_font
	if font == null:
		return u * HEADING_FONT * 1.4
	return font.get_height(maxi(8, int(u * HEADING_FONT)))

## Die DISKETTE liegt im Laden in ihrer EINEN Größe: der Stellplatz ist ihr Grundriß
## plus Luft, die Karte nur ein Saum darum - den PREIS trägt die Diskette selbst (ihr
## Schild auf dem Gehäuse), sonst paßte die Seite nicht mehr. Reicht das Band nicht, wächst es.
const CHARM_PAD_ROOM := 1.02
const CHARM_CARD_MARGIN := 0.35

func charm_pad_size() -> Vector2:
	if charm_disk_px == Vector2.ZERO:
		return Vector2(column_width() * 0.75, u * 18.0)
	return charm_disk_px * CHARM_PAD_ROOM

func _charm_card_height() -> float:
	return charm_pad_size().y + u * CHARM_CARD_MARGIN * 2.0

func _charm_card_width() -> float:
	return column_width()

## Das Charm-Band: so hoch wie Titel und Karte - mindestens BAND_CHARM_UNITS.
func charm_band_height() -> float:
	return maxf(u * BAND_CHARM_UNITS, _heading_height() + u * HOLO_CLEAR_UNITS
		+ u * ZONE_SEPARATION * 2.0 + _charm_card_height())

## Regal-Titel: Akzent-Raute, gesperrter Titel, auslaufende Lichtschiene - für
## alle drei Regale derselbe Stil.
func _heading_row(text: String) -> Control:
	var accent := _tinted(NEON_CYAN)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", int(u * 1.2))
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(CasinoStyle.label("◆", u * HEADING_FONT * 0.85, accent))
	row.add_child(CasinoStyle.label(_spaced(text), u * HEADING_FONT,
		Color(accent.r * 1.3, accent.g * 1.3, accent.b * 1.3)))
	var rail := CasinoStyle.rail(accent, u)
	rail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rail.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(rail)
	return row

## Gesperrte Schrift ("CHARMS" -> "C H A R M S") - Premium-Look der Zonen-Titel.
func _spaced(text: String) -> String:
	var chars := PackedStringArray()
	for i in text.length():
		chars.append(text[i])
	return " ".join(chars)

## Charm-Karte: die FASSUNG eines Disketten-Stellplatzes (Rahmen in der Rarität, Preis
## darunter, Sperr-Zustand) - die Diskette selbst, die Name und Wirkung trägt, legt
## scene_root darauf. podest = garantierter Premium-Charm: stärkerer Saum.
func _build_charm_card(_charm: Charm, index: int, _podest := false) -> Control:
	var bought := charm_bought[index]
	# Voller Dock steht wie "gekauft" da: der Platz ist zu, egal was er kostet.
	var full := run.charms_full()
	var width := _charm_card_width()
	var height := _charm_card_height()
	var card := Button.new()
	card.focus_mode = Control.FOCUS_NONE
	card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	card.custom_minimum_size = Vector2(width, height)
	_center_in_place(card, width, height)
	# Gemalt wird nichts mehr: Projektor und Diskette SIND der Platz.
	for state in ["normal", "hover", "pressed", "disabled", "focus"]:
		card.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	var pad_size := charm_pad_size()
	var pad := Panel.new()
	pad.name = "DiskPad"
	pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pad.position = Vector2((width - pad_size.x) * 0.5, u * CHARM_CARD_MARGIN)
	pad.size = pad_size
	pad.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	card.add_child(pad)
	charm_pads.append(pad)
	# Das Schild steht nur auf dem LEEREN Platz ("gekauft") - sonst trägt es die Diskette.
	var price := CasinoStyle.label(charm_tag_text(index), u * CARD_PRICE_FONT, NEON_MUTED,
		HORIZONTAL_ALIGNMENT_CENTER)
	price.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	price.position = pad.position
	price.size = pad_size
	price.visible = bought
	card.add_child(price)
	# Der Handler hängt an JEDER ungekauften Karte: ein voller Dock sperrt sie nur
	# als Startzustand, ein Verkauf gibt sie ohne Neuverdrahtung wieder frei.
	if not bought:
		card.pressed.connect(_on_charm_clicked.bind(index))
	card.set_meta(&"sfx_silent", true)  # der Kauf klingt selbst
	if bought or full:
		card.disabled = true
	charm_buttons.append(card)
	return card

## Das Preisschild eines Charm-Platzes ("gekauft" / "voll" / "gratis" / "$n").
func charm_tag_text(index: int) -> String:
	if index < 0 or index >= charm_options.size():
		return ""
	if index < charm_bought.size() and charm_bought[index]:
		return "gekauft"
	if run.charms_full():
		return "voll"
	var price := _charm_price(charm_options[index])
	return "gratis" if price <= 0 else "$%d" % price

## Ob der Platz gerade nicht kaufbar ist (voll, zu teuer, gekauft) - das Schild graut.
func charm_tag_muted(index: int) -> bool:
	return index < 0 or index >= charm_buttons.size() or charm_buttons[index].disabled

## Je Charm-Platz der Stellplatz der Diskette (Display-Pixel), index-treu.
func charm_seat_rects() -> Array[Rect2]:
	var out: Array[Rect2] = []
	for pad in charm_pads:
		out.append(pad.get_global_rect() if is_instance_valid(pad) else Rect2())
	return out

## Steht die Charm-Zeile schon (eine frische hat bis zum Sortieren kein Rechteck)?
func charm_seats_laid_out() -> bool:
	return not charm_pads.is_empty() and is_instance_valid(charm_pads[0]) \
		and charm_pads[0].get_global_rect().size.x > 0.0

## Was auf den Charm-Plätzen liegt: je Platz sein Charm, null für verkauft.
func charm_stock() -> Array:
	var out: Array = []
	for i in charm_options.size():
		out.append(null if i < charm_bought.size() and charm_bought[i] else charm_options[i])
	return out

## Die EINE Hover-Karte der Schlüsselwörter, ganz vorn im Baum - das letzte Kind
## bleibt der jüngste Seitenaufbau, z_index hebt sie trotzdem nach oben.
var _keyword_hint: HintCard

func _keyword_hint_card(px: int) -> HintCard:
	if _keyword_hint == null or not is_instance_valid(_keyword_hint) \
			or _keyword_hint.is_queued_for_deletion():
		_keyword_hint = HintCard.new(maxf(2.0, px / 2.5))
		_keyword_hint.z_index = 10
		add_child(_keyword_hint)
		move_child(_keyword_hint, 0)
	return _keyword_hint


# --- Die Preiszeile ------------------------------------------------------------

## Preiszeile und ihre Farbe - reine Funktionen, damit die Entscheidung
## "bezahlbar oder nicht" prüfbar ist und nur an EINER Stelle fällt.
static func price_text(price: int) -> String:
	return "$%d" % price

static func price_tint(price: int, money: int) -> Color:
	return CasinoStyle.MONEY if money >= price else CasinoStyle.RED

# --- Käufe ----------------------------------------------------------------------

func _charm_price(charm: Charm) -> int:
	return ShopStock.charm_price(run, charm)


## Kauft den Charm (je einmal). Danach wird die ganze Doppelseite neu bebaut:
## Shop-Charms (Rabattmarke, Trickdieb-Manschette, ...) wirken schon in DIESEM Besuch -
## alle Preisschilder und Schwellen zeigen sonst alte Preise.
func _on_charm_clicked(index: int) -> void:
	var charm := charm_options[index]
	if charm_bought[index] or run.charms_full():
		return
	var was_free := run.charm_is_free()
	charm_purchasing.emit(index)  # scene_root übernimmt die Diskette, gleich bucht GameRun
	run.purchase_charm(charm, _charm_price(charm))
	if was_free:
		run.consume_free_charm()
	charm_bought[index] = true  # liegt im Spread - übersteht den Neuaufbau
	_show_spread()

## Deaktiviert alles Unbezahlbare und hält den Geldstand der Kopfzeile aktuell.
## Die Kaufbarkeit der Pakete steht in ihrem Preisschild (price_tint), und der
## Kaufweg prüft sie ohnehin.
func _refresh_afford_state() -> void:
	var money: int = run.money
	if money_label != null:
		money_label.text = "$%d" % money
	for i in charm_buttons.size():
		if not charm_bought[i] and i < charm_options.size():
			charm_buttons[i].disabled = run.charms_full() or money < _charm_price(charm_options[i])
	if page_back_button != null and is_instance_valid(page_back_button):
		page_back_button.disabled = current_spread_index == 0
	if page_next_button != null and is_instance_valid(page_next_button):
		if _next_flip_is_new():
			page_next_button.text = "Neue Seite · $%d ›" % _next_flip_fee()
			page_next_button.disabled = money < _next_flip_fee() or run.shop_closed()
		else:
			page_next_button.text = "Weiter ›"
			page_next_button.disabled = false
	_refresh_ware_prices()

## Die Preisschilder AN der Ware. Sie rechnen nichts nach: der Preis kommt aus
## derselben Quelle wie der Kauf (pack_prices), gefärbt wird er von price_tint.
## Idempotent, und am Geldstand hängt er über _refresh_afford_state.
func _refresh_ware_prices() -> void:
	var money: int = run.money if run != null else 0
	for seat in _place_prices.size():
		var tag := _place_prices[seat]
		if tag == null or not is_instance_valid(tag):
			continue
		var pack := _shown_pack(seat)
		if pack == null or run == null:
			tag.text = ""  # leerer Platz: kein Schild
			continue
		var price := pack_prices[seat]
		tag.text = price_text(price)
		tag.modulate = price_tint(price, money)

func _on_run_money_changed(_money: int) -> void:
	if _live():
		_refresh_afford_state()

## Eine Seite, die noch steht, weil der Abgang läuft, zieht NICHTS mehr nach: sie
## ist ein Standbild, kein Laden.
func _live() -> bool:
	return visible and not _leaving

## Das Magazin hat sich geändert - die Preisschilder der Kassetten tragen die
## VOLL-Marke, sie müssen also nachziehen.
func _on_run_packs_changed() -> void:
	if _live():
		_refresh_ware_prices()

## Der Dock hat sich geändert (Kauf ODER Verkauf): der "voll"-Tag steckt in der
## Karte, die Auslage muss also neu gebaut werden. DEFERRED, weil
## ein Kauf-Klick charms_changed synchron feuert, bevor er seine charm_bought-
## Marke setzt - sonst bekäme der Neuaufbau den alten Stand.
func _on_run_charms_changed() -> void:
	if not _live() or spreads.is_empty() or _charm_rebuild_queued:
		return
	_charm_rebuild_queued = true
	_rebuild_after_charms_changed.call_deferred()

func _rebuild_after_charms_changed() -> void:
	_charm_rebuild_queued = false
	if _live() and not spreads.is_empty():
		_show_spread()

func _on_done_pressed() -> void:
	close()

## Laden zu - per "Fertig" oder weil der Spieler die Runde in der Grube aufnimmt.
## Die SEITE bleibt dabei STEHEN: auf IHR spielt die Abräum-Zeremonie der Auslage,
## und Ware, die auf der Roadmap versänke, stünde am falschen Ort. Die SPIEL-Logik
## wartet darauf nicht - closed feuert sofort, Runde und Kamera laufen wie immer -,
## nur die FLÄCHE gibt der Laden erst in finish_close() ab. Bis dahin ist er INERT.
func close() -> void:
	if _leaving:
		return  # ein Laden schließt nur einmal
	_leaving = true
	closed.emit()

## Die Fläche wirklich abgeben: nach dem Abgang oder bei jedem Abbruch. Erst hier
## sterben die 3D-Vorschauen - bis dahin steht die Seite und zeigt sie.
func finish_close() -> void:
	if not _leaving:
		return
	_leaving = false
	_clear_pages()  # 3D-Vorschauen freigeben (kein Hintergrund-Rendern)
	visible = false

## Räumt der Laden gerade ab? Dann steht seine Seite noch, ist aber tot - kein Kauf
## aus einem schließenden Laden.
func leaving() -> bool:
	return _leaving
