class_name SideBetPanel
extends Panel
## Tisch-Fenster rechts vom Würfelbecher: DIE DREI KNÖPFE, sonst nichts. Vor der
## Annahme trägt ein Knopf die Bedingung GROSS und darunter das HANDELS-BAND (Einsatz
## links, Gewinn rechts), danach ist er die FASSUNG seines Stellplatzes und trägt an
## dessen Unterkante seinen MELDER samt Einsatz. Platzieren mutiert über GameRun.

## Nach dem Platzieren einer Wette - scene_root aktualisiert ggf. die Anzeige.
signal changed
## VOR der Einsatz-Zahlung (scene_root unterdrückt das generische Geld-Licht und
## merkt sich, was gleich fliegt) bzw. DANACH (scene_root wirft den Einsatz).
signal bet_selected(index: int)
signal bet_placed(index: int)

enum Mode { BETTING, PROGRESS }

## Anzahl Wett-Angebote je Runde.
const OFFER_COUNT := 3

## Der WETT-TRESEN IST das Fenster: DER SETZEN-KNOPF IST DER STELLPLATZ, und außer
## den drei Knöpfen steht hier nichts - kein Kopf, keine Text-Spalte, keine Zeile.
## Dasselbe Rechteck in jedem Zustand, und es ist eine reine Funktion der
## Fenstergröße: nur so sind die gemeldeten Plätze über Setzen, Fassung und Modi
## byteweise dieselben.
## Das Fenster malt nur die Fassung und MELDET die Plätze - die Körper gehören
## scene_root (die Grammatik der Paket-Fläche im Laden). Vor dem Setzen
## liegt NICHTS: der Tresen ist kein Schaufenster, der Knopf NENNT den Handel.

const PLOT_WIDTH_UNITS := 26.0
const PLOT_HEIGHT_UNITS := 12.5   # zugleich die feste Höhe einer Angebots-Zeile
const PLOT_GAP_UNITS := 2.0       # Fuge zwischen zwei Zeilen
const MARGIN_UNITS := 2.0         # seitlicher Rand = Fuge zwischen den Zeilen
const COUNTER_TOP_UNITS := 2.0    # Luft über der ersten Zeile - ein Rand, kein Kopf
const PLOT_RADIUS_UNITS := 0.7    # Eckenrundung der Fassung - und des Lochs darunter

## Die EINHEIT des Fensters: seine Breite geteilt durch die Knopf-Spalte.
## Pixelgleich zur alten Einheit, also behalten Plots, Fassungen, Löcher
## und Schrift ihre Maße, während allein das Fenster schrumpft.
const UNIT_DIV := MARGIN_UNITS * 2.0 + PLOT_WIDTH_UNITS

## Die Maße des Fensters in EIGENEN Einheiten - die Knopf-Spalte und ihre Ränder.
## EINE Quelle: scene_root schneidet das Fenster daraus, _unit() teilt durch sie.
static func preferred_units() -> Vector2:
	return Vector2(UNIT_DIV, COUNTER_TOP_UNITS
		+ PLOT_HEIGHT_UNITS * float(OFFER_COUNT)
		+ PLOT_GAP_UNITS * float(OFFER_COUNT - 1) + MARGIN_UNITS)

func _unit() -> float:
	return maxf(size.x, UNIT_DIV * 2.0) / UNIT_DIV

## Luft zwischen Aufschrift und Saum der Fassung - ohne sie klebt der Umbruch am Rahmen.
const SEAT_PAD_X_UNITS := 1.4
const SEAT_PAD_Y_UNITS := 0.8

## Das HANDELS-BAND an der Unterkante des Knopfs: dieser Anteil des Plots.
const BAND_SHARE := 0.36
## Die Bedingung steht so GROSS, wie sie über dem Band hineinbricht (gemessen).
const GOAL_STEPS: Array[float] = [4.0, 3.7, 3.4, 3.1, 2.8, 2.6, 2.4, 2.2, 2.0, 1.85,
	1.7, 1.55, 1.4, 1.3, 1.2]
## Einsatz und Gewinn im Band, ebenfalls gemessen.
const BAND_STEPS: Array[float] = [4.2, 3.8, 3.4, 3.0, 2.6, 2.3, 2.1, 1.9, 1.7, 1.55, 1.4, 1.3, 1.2, 1.1, 1.0, 0.9]
## Der Einsatz nimmt höchstens diesen Anteil des Bands, der Rest gehört dem Gewinn.
const STAKE_SHARE := 0.45
const CHIP_SHARE := 0.5      # Durchmesser einer Chip-Scheibe je Bandhöhe
const CHIP_STEP := 0.42      # Versatz der nächsten Scheibe je Durchmesser
const CHIP_LIMIT := 5
## Deckender Grund des Knopfs - Schrift auf Glas liest aus der Ferne nicht.
const GROUND := Color(0.02, 0.022, 0.045)
const BAND_GROUND := Color(0.055, 0.06, 0.11)

## Die MELDER-Zeile der Fassung liegt an der Plot-UNTERKANTE: darüber steht der
## Gewinn, und was er deckt, ist verloren. Ihr Band ist dieser Anteil des Plots.
const NOTE_BAND_SHARE := 0.42
const NOTE_STEPS: Array[float] = [1.9, 1.75, 1.6, 1.45, 1.35, 1.25, 1.15, 1.05, 0.95,
	0.85, 0.75]
## Und ihr AUFLEUCHTEN: eine eingetroffene Steuer-Buchung hebt sie kurz an und läßt
## sie in ihren Ton zurückfallen - dieselbe Meldung, die der Gruben-Schirm zeigt.
const NOTE_FLASH_GAIN := 2.2
const NOTE_FLASH_TIME := 0.5

## Der LEBENSZYKLUS - die Timeline des Spielers auf dem Tresen.
## OPEN  = die Wettannahme steht offen, ROUND = die Runde läuft. Beide tragen
##         DASSELBE: vom EINSATZ liegt nichts (der Tisch hat ihn beim Kauf
##         geschluckt), statt dessen wartet der GEWINN unten in der offenen Grube -
##         JEDER, bis er verdient ist; der Melder sagt, wie es steht.
## WON   = die Abrechnung, allein die gewonnenen Preise stehen noch.
## Ein Sitz ohne Wette nennt sich, statt leer zu stehen.
const IDLE_NOTE := "Keine Wette"
const STAGE_NONE := ""
const STAGE_OPEN := "open"
const STAGE_ROUND := "round"
const STAGE_WON := "won"

## Was auf einem Plot LIEGT - eine Liste, denn der Bestand ist die Regel und nicht
## die Zahl. Vom EINSATZ liegt nie etwas: der Tisch hat ihn beim Kauf geschluckt.
const LIE_PRIZE_PIT := "prize_pit"  # der Gewinn wartet UNTEN in der offenen Grube
const LIE_PRIZE_UP := "prize_up"    # der Gewinn steht oben, ausgefahren

const TEXT_COLOR := Color(1.35, 1.35, 1.3)  # überhelles Weiß (Glow)
const MUTED_COLOR := Color(0.75, 0.78, 0.9)
const GREEN := Color("#50fa7b")
const RED := Color("#ff5555")
const GOLD := Color("#ffd319")
const ENGRAVING_GLOW := Color("#c77dff")  # Gravur-Licht (violett)
const ENERGY_COLOR := CasinoStyle.ENERGY

var run: GameRun
var mode: int = Mode.PROGRESS

## Wett-Auslage dieser Runde (nur im BETTING-Modus).
var offers: Array[SideBet] = []
var placed: Array[bool] = []
var bet_buttons: Array[Button] = []
## Platzierte Wetten, deren geworfener Einsatz gelandet ist: index -> Glühfarbe.
## Getrennt von placed, damit der Sitz erst bei ANKUNFT golden leuchtet (und
## nach jedem Abgleich wieder). Von scene_root über glow_bet gesetzt.
var bet_glow: Dictionary = {}

## Der LEBENSZYKLUS-Stand, gemeldet von scene_root (reine Daten): Stufe und die drei
## Listen, aus denen counter_lies den Bestand rechnet. Das Fenster hält ihn selbst,
## damit Melder und Körper AUS DERSELBEN Antwort leben.
var stage: String = STAGE_NONE
var fulfilled: Array[SideBet] = []
var failed: Array[SideBet] = []
var won: Array[SideBet] = []

var _result: Dictionary = {}

## Die SITZE des Tresens (einer je Angebot). Sie SIND die Setzen-Knöpfe
## (bet_buttons zeigt auf dieselben).
var _counter: Control
## Je Sitz sein ANGEBOT: die Bedingung über dem Handels-Band. Es ist fort, sobald der
## Sitz zur Fassung wird - unter einem Körper steht kein Angebot mehr.
var _seat_offers: Array[Control] = []
var _seat_goals: Array[RichTextLabel] = []
var _seat_bands: Array[Panel] = []
var _seat_chips: Array[Control] = []
var _seat_stakes: Array[Label] = []
var _seat_arrows: Array[Label] = []
var _seat_prizes: Array[Label] = []
## Was eine gesetzte Wette gekostet hat, wie der Knopf es nannte: der Melder trägt es
## weiter, damit der Einsatz nicht vergessen wird.
var _stake_texts: Dictionary = {}
## Und je Sitz sein MELDER an der Plot-Unterkante: Bedingung plus Live-Stand, getönt
## nach live_state. Über einer offenen Grube schneidet der Shader ihn weg - dort
## übernimmt der Gruben-Schirm.
var _seat_notes: Array[Label] = []

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE  # die Setzen-Knöpfe fangen selbst
	clip_contents = true  # nichts ragt über den Neon-Rahmen hinaus
	# Kein Schirm hinter den drei Wett-Chips: sie stehen einzeln auf der Platine.
	add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	resized.connect(_lay_counter)

# --- Modus-Umschaltung (scene_root) --------------------------------------------

## Öffnet den Wett-Modus mit frischer Auslage (vor dem ersten Wurf).
func open_betting(new_offers: Array[SideBet]) -> void:
	mode = Mode.BETTING
	offers = new_offers
	placed.resize(offers.size())
	placed.fill(false)
	bet_glow.clear()
	_stake_texts.clear()
	_lay_counter()

## Schließt den Wett-Modus (erster Wurf) - ab jetzt nur noch Melder.
func close_betting() -> void:
	mode = Mode.PROGRESS
	_lay_counter()

## Baut die offene Wett-Auslage neu auf (gleiche Angebote, gleiche Einsätze-
## Marken): ein mitten in der Runde unterschriebener Deal (Quotenpaket) ändert
## die Preise - der Knopf muss den WIRKLICH fälligen Einsatz zeigen.
func refresh_betting() -> void:
	if mode == Mode.BETTING:
		_lay_counter()

## Zieht NUR die Bezahlbarkeit der offenen Auslage nach (Geld, Pakete, Energie
## ändern sich während der Wettannahme). Der angekommene Einsatz-Glanz bleibt stehen.
func refresh_affordability() -> void:
	if mode != Mode.BETTING:
		return
	for i in mini(bet_buttons.size(), offers.size()):
		if placed[i] or not is_instance_valid(bet_buttons[i]):
			continue
		_sync_affordability(i, offers[i])

## Aktualisiert den Live-Stand. Auch die offene Wettannahme hört zu: eine GESETZTE
## Wette zeigt dort schon ihren Melder, und der soll nicht alt aussehen.
func update_progress(result: Dictionary) -> void:
	_result = result
	_sync_seats()

# --- Der MELDER: Bedingung und Live-Stand ---------------------------------------
# Zwei Quellen, kein dritter Formulierer - dieselbe Zeile trägt der Gruben-Schirm.

func meter_line(index: int) -> String:
	if index < 0 or index >= offers.size() or offers[index] == null:
		return ""
	var bet := offers[index]
	var stand := bet.status_label(_result)
	# Die Kombi-Wette nennt im Stand ihren Kern noch einmal - einmal genügt.
	stand = stand.trim_prefix(bet.goal_parts()[1].trim_suffix("+")).strip_edges()
	var line := bet.goal_text() if stand == "" else "%s  %s" % [bet.goal_text(), stand]
	return line

const OFFER_TONE := Color("#ffb347")
const RUNNING_TONE := Color("#8be9fd")

## Was der KÖRPER eines Plots zeigt: tone = Zustandsfarbe (Alpha 0 = dunkel), share = Stand
## 0..1, holds = der Geld-Einsatz steht noch im Halter, stake = der Einsatz im Preisfenster
## (rot, solange er nicht bezahlbar ist; nach dem Setzen, was er gekostet hat).
func plot_state(index: int) -> Dictionary:
	var out := {"tone": Color(0, 0, 0, 0), "share": 0.0, "holds": false, "stake": "",
		"stake_tone": MUTED_COLOR}
	if index < 0 or index >= offers.size() or offers[index] == null:
		return out
	var bet := offers[index]
	out["stake_tone"] = stake_tint(bet)
	if index >= placed.size() or not placed[index]:
		if mode == Mode.BETTING:
			out["tone"] = OFFER_TONE
			out["stake"] = bet.stake_label(run.side_bet_stake_factor() if run != null else 1.0)
			if run == null or not run.can_place_side_bet(bet):
				out["stake_tone"] = CasinoStyle.RED
		return out
	out["stake"] = String(_stake_texts.get(index, bet.stake_label()))
	var live := bet.live_state(_result)
	var lost := bet.voided or failed.has(bet) or live == SideBet.Live.FAILED
	var done := fulfilled.has(bet) or won.has(bet)
	if lost:
		out["tone"] = RED
	elif done or live == SideBet.Live.ON_TRACK:
		out["tone"] = GREEN
	else:
		out["tone"] = RUNNING_TONE
	out["share"] = 1.0 if done else (0.0 if lost else bet.progress_fraction(_result))
	out["holds"] = not lost and not fulfilled.has(bet) and stage != STAGE_WON
	return out

## Über einer OFFENEN Grube SCHWEIGT der Sitz: dort trägt der SCHIRM dieselbe Zeile,
## und die gesenkte Plattform zeigt das Display ihres Plots ein zweites Mal (der
## Mahjong-Deckel) - der Melder stünde also doppelt. Offen ist eine Grube genau dann,
## wenn ihr Gewinn unten wartet, und das sagt counter_lies: EINE Quelle für Bestand,
## Ort und Schweigen, damit die drei nie wieder auseinanderdriften.
func plot_parked(index: int) -> bool:
	return (lies().get(index, []) as Array).has(LIE_PRIZE_PIT)

## Die reine Regel auf den eigenen Stand angewandt - was auf welchem Plot liegt.
func lies() -> Dictionary:
	return counter_lies(stage, offers, placed, fulfilled, failed, won)

## Den Lebenszyklus melden (scene_root ist sein Buchhalter) und die Sitze danach
## stellen: kippt eine Wette, schweigt oder spricht ihr Melder im selben Bild.
func set_lifecycle(new_stage: String, new_fulfilled: Array[SideBet],
		new_failed: Array[SideBet], new_won: Array[SideBet]) -> void:
	stage = new_stage
	fulfilled = new_fulfilled.duplicate()
	failed = new_failed.duplicate()
	won = new_won.duplicate()
	_sync_seats()

## Eine Steuer-Buchung ist eingetroffen: die Bedingungs-Zeile des Sitzes leuchtet kurz
## auf und fällt in ihren Ton zurück. Über einer geparkten Grube spricht statt dessen
## der Schirm - dort steht der Melder gar nicht.
func flash_note(index: int) -> void:
	if index < 0 or index >= _seat_notes.size():
		return
	var note := _seat_notes[index]
	if not is_instance_valid(note) or not note.visible:
		return
	var rest := meter_tint(index)
	note.modulate = Color(rest.r * NOTE_FLASH_GAIN, rest.g * NOTE_FLASH_GAIN,
		rest.b * NOTE_FLASH_GAIN)
	var tween := create_tween()
	tween.tween_property(note, "modulate", rest, NOTE_FLASH_TIME) \
		.set_trans(Tween.TRANS_SINE)

## Und ihr Ton: grün heißt erfüllt, rot gescheitert, sonst neutral.
func meter_tint(index: int) -> Color:
	if index < 0 or index >= offers.size() or offers[index] == null:
		return MUTED_COLOR
	match offers[index].live_state(_result):
		SideBet.Live.ON_TRACK:
			return GREEN
		SideBet.Live.FAILED:
			return RED
	return MUTED_COLOR

# --- Bezahlbarkeit und Kauf ------------------------------------------------------

## Bezahlbarkeit auf dem Setzen-Knopf: rot heißt "der Einsatz reicht nicht" -
## dieselbe Grammatik wie die Preiszeile im Laden (ShopController.price_tint). Rot
## wird allein der EINSATZ, denn er nennt den Preis.
## can_place_side_bet entscheidet allein; Steuerwetten kosten beim Platzieren
## nichts und werden darum nie rot.
func _sync_affordability(index: int, bet: SideBet) -> void:
	var button := bet_buttons[index]
	var short := run == null or not run.can_place_side_bet(bet)
	button.disabled = short
	_style_button(button, CasinoStyle.RED if short else payout_accent(bet))
	_seat_stakes[index].modulate = CasinoStyle.RED if short else stake_tint(bet)

## Der Einsatz in der Farbe seiner Währung: Geld grün, Energie violett, Ware weiß.
static func stake_tint(bet: SideBet) -> Color:
	match bet.stake_kind:
		SideBet.Stake.PACKS:
			return TEXT_COLOR
		SideBet.Stake.ENERGY:
			return ENERGY_COLOR
	return CasinoStyle.MONEY

static func prize_tint(bet: SideBet) -> Color:
	match bet.payout_kind:
		SideBet.Payout.LUCK:
			return Color(DealClause.TAG_COLORS[DealClause.TAG_LUCK])
		SideBet.Payout.MONEY:
			return CasinoStyle.MONEY
		SideBet.Payout.ENERGY:
			return ENERGY_COLOR
	return GOLD

## Knopffarbe verrät die Wett-Sorte: Bargeld gold, Energie cyan, alle Ware grün.
static func payout_accent(bet: SideBet) -> Color:
	match bet.payout_kind:
		SideBet.Payout.MONEY:
			return GOLD
		SideBet.Payout.ENERGY:
			return ENERGY_COLOR
	return GREEN

## Legt den glühenden Einsatz-Saum auf den gesetzten Sitz. Er ist jetzt die FASSUNG
## des Stellplatzes, also glüht sein Rand - eine Füllung läge unter dem Körper.
## animate = Ankunft (der Saum fährt hell hoch), sonst sofort (Neuaufbau).
func _apply_stake_glow(button: Button, color: Color, animate: bool) -> void:
	var box := _plot_box(color, _unit(), true)
	button.add_theme_stylebox_override("disabled", box)
	if not animate:
		return
	var lit := box.border_color
	box.border_color = Color(color.r, color.g, color.b, 0.0)
	var tween := create_tween()
	tween.tween_property(box, "border_color", lit, 0.35).set_trans(Tween.TRANS_SINE)

func _on_bet_pressed(index: int) -> void:
	if mode != Mode.BETTING or placed[index] or run == null:
		return
	if not run.can_place_side_bet(offers[index]):
		return
	bet_selected.emit(index)  # scene_root: Geld-Licht unterdrücken, Wurfgut merken
	_stake_texts[index] = offers[index].stake_label(run.side_bet_stake_factor())
	run.place_side_bet(offers[index])
	placed[index] = true
	_lay_counter()
	bet_placed.emit(index)  # scene_root: den Einsatz werfen
	changed.emit()

## Der Einsatz ist "angekommen": der Sitz glüht ab jetzt in color (bleibt über jeden
## Abgleich erhalten, solange die Wette platziert ist).
func glow_bet(index: int, color: Color) -> void:
	bet_glow[index] = color
	if index >= 0 and index < bet_buttons.size() and is_instance_valid(bet_buttons[index]):
		_apply_stake_glow(bet_buttons[index], color, true)

# --- Der WETT-TRESEN -------------------------------------------------------------
# Der SETZEN-KNOPF ist der Stellplatz: gemeldet werden seine Rechtecke, die Körper
# stellt scene_root. Vor dem Setzen liegt nichts darauf - der Knopf nennt den Handel.

## Der Stellplatz EINES Angebots in Display-Pixeln - in Fenster-Einheiten
## geschrieben, denn er ist ein Knopf und kein geschnittener Warenplatz: die Körper
## liegen in ECHTER Größe darauf und dürfen über ihn hinausragen.
func counter_plot_size() -> Vector2:
	var u := _unit()
	var plot := Vector2(u * PLOT_WIDTH_UNITS, u * PLOT_HEIGHT_UNITS)
	# Die Zeilen stehen ÜBEREINANDER: sie müssen unter dem oberen Rand in die
	# Fensterhöhe passen, sonst rückt der Tresen zusammen, statt hinauszulaufen.
	var fugues := u * PLOT_GAP_UNITS * float(OFFER_COUNT - 1)
	var room := maxf(size.y - u * (COUNTER_TOP_UNITS + MARGIN_UNITS) - fugues, u * 6.0)
	var high := room / float(OFFER_COUNT)
	if plot.y > high:
		plot *= high / plot.y  # Seitenverhältnis halten, sonst verzerrt der Platz
	var wide := maxf(size.x - u * MARGIN_UNITS * 2.0, u * 6.0)
	if plot.x > wide:
		plot *= wide / plot.x
	return plot

## Die Plätze in FENSTER-eigenen Pixeln, einer je Angebot. Reine Funktion der
## Fenstergröße - darum in jedem Modus und Zustand dasselbe Rechteck.
func counter_local_rects() -> Array[Rect2]:
	var out: Array[Rect2] = []
	var u := _unit()
	var plot := counter_plot_size()
	var pitch := plot.y + u * PLOT_GAP_UNITS
	var left := (size.x - plot.x) * 0.5
	var top := u * COUNTER_TOP_UNITS
	for i in OFFER_COUNT:
		out.append(Rect2(Vector2(left, top + float(i) * pitch), plot))
	return out

## Die Eckenrundung des Stellplatzes in Display-Pixeln. EINE Quelle: die FASSUNG
## rundet damit ihre Ecken, und dieselbe Zahl schneidet das Loch darunter - Grube und
## Knopf sind eine Form, nicht zwei ähnliche.
func counter_plot_radius() -> float:
	return float(int(_unit() * PLOT_RADIUS_UNITS))

## Dieselben Plätze in globalen Display-Pixeln - danach schneidet scene_root Loch
## und Sitze.
func counter_rects() -> Array[Rect2]:
	var out: Array[Rect2] = []
	for rect in counter_local_rects():
		out.append(Rect2(global_position + rect.position, rect.size))
	return out

## Die beiden STEUERWETTEN kosten beim Setzen NICHTS: ihre Rechnung kommt Hand für
## Hand, und sie reist als Licht statt als Wurf (siehe Der WETT-TRESEN).
static func is_tax_bet(bet: SideBet) -> bool:
	if bet == null:
		return false
	return bet.stake_kind == SideBet.Stake.MONEY_PER_HAND \
		or bet.stake_kind == SideBet.Stake.MONEY_PER_DIE

## Was auf welchem Plot LIEGT - die reine Regel der Timeline (Plot-Index -> Liste von
## LIE_*), damit sie prüfbar ist, statt in scene_root zu wohnen. Vom EINSATZ liegt
## NICHTS: der Tisch hat ihn beim Kauf geschluckt. Statt dessen steht ab dem Kauf der
## GEWINN da - UNTEN in der offenen Grube, solange die Wette mitten in der Runde noch
## kippen kann (decides_early), sonst sofort oben ausgefahren. Erfüllung hebt ihn,
## Scheitern nimmt ihn fort; in der Abrechnung steht allein, was gewonnen hat.
static func counter_lies(life_stage: String, bets: Array[SideBet],
		is_placed: Array[bool], is_fulfilled: Array[SideBet],
		is_failed: Array[SideBet], is_won: Array[SideBet]) -> Dictionary:
	var out: Dictionary = {}
	if life_stage == STAGE_NONE:
		return out
	for i in mini(bets.size(), OFFER_COUNT):
		var bet := bets[i]
		if bet == null:
			continue
		if life_stage == STAGE_WON:
			if is_won.has(bet):
				out[i] = [LIE_PRIZE_UP] as Array[String]
			continue
		if i >= is_placed.size() or not is_placed[i]:
			continue
		# Zahlungsunfähig (die Steuer hat die Wette gerissen) ist verloren wie jedes
		# andere Scheitern: der Gewinn verläßt seine Grube unten.
		if bet.voided or is_failed.has(bet):
			continue
		# JEDER Gewinn wartet UNTEN, bis er verdient ist - auch der einer Wette, die
		# grün startet und nur noch reißen kann. Sie sähe sonst aus wie schon gewonnen;
		# ihr GRÜNER Melder sagt, dass sie auf Kurs liegt, und gehoben wird sie erst bei
		# der Abrechnung (STAGE_WON).
		out[i] = [LIE_PRIZE_UP if is_fulfilled.has(bet) else LIE_PRIZE_PIT] as Array[String]
	return out

## Wo ein Körper AUF seinem Plot sitzt: MITTIG, denn er ist das Einzige, was dort je
## steht - vom Einsatz bleibt nichts, und die Zählplatte, die den Plot einst teilte,
## ist tot. Reine Funktion des Plots; die echte Größe des Körpers weitet nichts.
static func seat_in(plot: Rect2) -> Vector2:
	return plot.get_center()

## Die GEWINN-Beschriftung eines Angebots - die EINE Formulierung des Hauses, samt
## Deal-Faktor und Quotenblatt. Der Setzen-Knopf nennt sie, und der SCHIRM über der
## geparkten Grube nennt beim Hover genau dieselbe: was im Gewinn-Fach liegt, wird
## nicht zweimal formuliert.
func prize_label(index: int) -> String:
	if index < 0 or index >= offers.size() or offers[index] == null:
		return ""
	var factor := run.side_bet_payout_factor() if run != null else 1.0
	var charms := run.charm_ids() if run != null else [] as Array[String]
	return offers[index].reward_label(factor, charms)

## Und ihr Akzent - derselbe, den Knopf und Fassung tragen.
func prize_accent(index: int) -> Color:
	if index < 0 or index >= offers.size() or offers[index] == null:
		return MUTED_COLOR
	return payout_accent(offers[index])

## Hat das Fenster schon ein Rechteck? Ein Tresen ohne Maß meldet keine Plätze.
func counter_laid_out() -> bool:
	return size.x > 1.0 and size.y > 1.0

## Baut die Sitze einmal und legt sie auf ihre Plätze. Die Geometrie hängt NICHT am
## Inhalt: ein neuer Melder darf die Ware nicht verrücken.
func _lay_counter() -> void:
	if _counter == null or not is_instance_valid(_counter):
		_counter = Control.new()
		_counter.name = "Tresen"
		_counter.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_counter.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_counter)
		bet_buttons.clear()
		_seat_offers.clear()
		_seat_goals.clear()
		_seat_bands.clear()
		_seat_chips.clear()
		_seat_stakes.clear()
		_seat_arrows.clear()
		_seat_prizes.clear()
		_seat_notes.clear()
		for i in OFFER_COUNT:
			_counter.add_child(_build_seat(i))
	var u := _unit()
	var rects := counter_local_rects()
	var pad := Vector2(u * SEAT_PAD_X_UNITS, u * SEAT_PAD_Y_UNITS)
	for i in mini(bet_buttons.size(), rects.size()):
		bet_buttons[i].position = rects[i].position
		bet_buttons[i].size = rects[i].size
		var band_high := rects[i].size.y * BAND_SHARE
		var rim := maxf(u * 0.25, 2.0)
		_seat_goals[i].position = pad
		_seat_goals[i].size = Vector2(rects[i].size.x - pad.x * 2.0,
			rects[i].size.y - band_high - pad.y * 1.5)
		_seat_bands[i].position = Vector2(rim, rects[i].size.y - band_high)
		_seat_bands[i].size = Vector2(rects[i].size.x - rim * 2.0, band_high - rim)
		# Der Melder hängt an der UNTERKANTE des Plots, nicht an der Blockmitte.
		var note := _seat_notes[i]
		note.offset_left = pad.x
		note.offset_right = -pad.x
		note.offset_top = -rects[i].size.y * NOTE_BAND_SHARE
		note.offset_bottom = -pad.y
	_sync_seats()

## EIN Sitz: der Knopf selbst, darin sein ANGEBOT (Bedingung über dem Handels-Band)
## und, an der Plot-Unterkante, sein MELDER. Nichts davon fängt ab - der Klick gehört
## dem Knopf.
func _build_seat(index: int) -> Button:
	var button := Button.new()
	button.name = "Sitz%d" % index
	button.focus_mode = Control.FOCUS_NONE
	button.clip_text = true
	button.pressed.connect(_on_bet_pressed.bind(index))
	var block := Control.new()
	block.name = "Angebot"
	block.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	block.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(block)
	var goal := RichTextLabel.new()
	goal.name = "Ziel"
	goal.bbcode_enabled = true
	goal.scroll_active = false
	goal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	goal.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	goal.add_theme_color_override("default_color", TEXT_COLOR)
	block.add_child(goal)
	var band := Panel.new()
	band.name = "Handel"
	band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	block.add_child(band)
	var chips := Control.new()
	chips.name = "Chips"
	chips.mouse_filter = Control.MOUSE_FILTER_IGNORE
	band.add_child(chips)
	var stake := CasinoStyle.label("", 10.0, CasinoStyle.MONEY)
	stake.name = "Einsatz"
	stake.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	band.add_child(stake)
	var arrow := CasinoStyle.label("→", 10.0, MUTED_COLOR, HORIZONTAL_ALIGNMENT_CENTER)
	arrow.name = "Pfeil"
	arrow.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	band.add_child(arrow)
	var prize := _wrapped_label(GOLD)
	prize.name = "Gewinn"
	prize.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	band.add_child(prize)
	var note := _wrapped_label(MUTED_COLOR)
	note.name = "Melder"
	note.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	note.clip_text = true  # der Melder klippt lieber, als aus der Fassung zu laufen
	note.anchor_left = 0.0
	note.anchor_right = 1.0
	note.anchor_top = 1.0
	note.anchor_bottom = 1.0
	note.visible = false
	button.add_child(note)
	bet_buttons.append(button)
	_seat_offers.append(block)
	_seat_goals.append(goal)
	_seat_bands.append(band)
	_seat_chips.append(chips)
	_seat_stakes.append(stake)
	_seat_arrows.append(arrow)
	_seat_prizes.append(prize)
	_seat_notes.append(note)
	return button

func _wrapped_label(color: Color) -> Label:
	var label := CasinoStyle.label("", 10.0, color)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label

## Der Zustand der Sitze - NIE ihre Geometrie: offen ist ein Sitz der Setzen-Knopf und
## trägt Bedingung und Handel, gesetzt (oder außerhalb der Wettannahme) ist er die
## FASSUNG seines Stellplatzes und trägt dort seinen Melder.
func _sync_seats() -> void:
	var u := _unit()
	var inner := _seat_inner()
	for i in bet_buttons.size():
		var button := bet_buttons[i]
		var bet: SideBet = offers[i] if i < offers.size() else null
		var open := mode == Mode.BETTING and bet != null \
			and i < placed.size() and not placed[i]
		var lit := bet != null and i < placed.size() and placed[i]
		_seat_offers[i].visible = open
		var idle := not open and not lit
		_seat_notes[i].visible = idle or (lit and not open and not plot_parked(i))
		if _seat_notes[i].visible:
			_seat_notes[i].text = IDLE_NOTE if idle else meter_line(i)
			_seat_notes[i].modulate = MUTED_COLOR if idle else meter_tint(i)
			_fit_note(i, u, inner.x)
		if not open:
			_style_seat_frame(button, i, u)
			continue
		# Deal-Faktoren gehören auf den Sitz: sonst verspricht er einen Preis, den
		# die Buchung nicht einhält (Quotenpaket).
		var stake_factor := run.side_bet_stake_factor() if run != null else 1.0
		var parts := bet.goal_parts()
		_seat_goals[i].text = "[center]%s[color=#%s]%s[/color]%s[/center]" % [
			parts[0], GOLD.to_html(false), parts[1], parts[2]]
		_seat_stakes[i].text = bet.stake_label(stake_factor)
		_seat_prizes[i].text = prize_label(i)
		_seat_prizes[i].modulate = prize_tint(bet)
		_seat_bands[i].add_theme_stylebox_override("panel", _band_box(u))
		_lay_chips(i, bet, stake_factor)
		_fit_seat(i, u)
		_sync_affordability(i, bet)  # stellt Grund, Saum und Bezahlbarkeit

## Der Textraum EINES Sitzes: der Plot abzüglich seiner Ränder. Gerechnet, nicht
## gemessen - ein eben gelegter Knopf hat noch kein Rechteck.
func _seat_inner() -> Vector2:
	var u := _unit()
	var plot := counter_plot_size()
	return Vector2(maxf(plot.x - u * SEAT_PAD_X_UNITS * 2.0, u),
		maxf(plot.y - u * SEAT_PAD_Y_UNITS * 2.0, u))

## Ein Geld-Einsatz liegt als Chip-Scheiben in seinen echten Stückelungen im Band.
func _lay_chips(index: int, bet: SideBet, factor: float) -> void:
	var host := _seat_chips[index]
	for child in host.get_children():
		host.remove_child(child)
		child.queue_free()
	if bet.stake_kind != SideBet.Stake.MONEY:
		return
	var values := ChipStackView.split_greedy(SideBet.scaled(bet.stake, factor))
	var disc := _seat_bands[index].size.y * CHIP_SHARE
	for i in mini(values.size(), CHIP_LIMIT):
		var chip := Panel.new()
		chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		chip.position = Vector2(float(i) * disc * CHIP_STEP, 0.0)
		chip.size = Vector2(disc, disc)
		var box := StyleBoxFlat.new()
		box.bg_color = ChipStackView.denomination_color(values[i])
		box.set_corner_radius_all(int(disc * 0.5))
		box.border_color = GROUND
		box.set_border_width_all(maxi(1, int(disc * 0.08)))
		chip.add_theme_stylebox_override("panel", box)
		host.add_child(chip)

## Wie breit die Chip-Reihe eines Sitzes liegt.
func chips_width(index: int) -> float:
	var count := _seat_chips[index].get_child_count()
	if count == 0:
		return 0.0
	var disc := _seat_bands[index].size.y * CHIP_SHARE
	return disc * (1.0 + float(count - 1) * CHIP_STEP)

## Der Raum der Bedingung über dem Band - gerechnet, nicht gemessen.
func goal_room() -> Vector2:
	var plot := counter_plot_size()
	return Vector2(_seat_inner().x,
		maxf(plot.y * (1.0 - BAND_SHARE) - _unit() * SEAT_PAD_Y_UNITS * 1.5, _unit()))

## Die größten Grade, bei denen die Bedingung über das Band und Einsatz und Gewinn
## hinein passen; danach liegen die Teile des Bands.
func _fit_seat(index: int, u: float) -> void:
	var font := get_theme_default_font()
	var room := goal_room()
	var plain := offers[index].goal_text()
	var goal_px := maxi(8, int(u * GOAL_STEPS[GOAL_STEPS.size() - 1]))
	for step in GOAL_STEPS:
		var px := maxi(8, int(u * step))
		if ShopController.wrapped_height(font, plain, room.x, px, 0) <= room.y \
				and _widest_word(font, plain, px) <= room.x:
			goal_px = px
			break
	_seat_goals[index].add_theme_font_size_override("normal_font_size", goal_px)
	var band := _seat_bands[index].size
	var pad := u * 0.8
	# Der Einsatz steht im Einsatz-Modul des Wett-Chips: das Band gehört allein dem Gewinn.
	_seat_chips[index].visible = false
	_seat_stakes[index].visible = false
	_seat_arrows[index].visible = false
	var prize := _seat_prizes[index]
	var prize_room := Vector2(maxf(band.x - pad * 2.0, u), band.y)
	var prize_px := maxi(8, int(u * BAND_STEPS[BAND_STEPS.size() - 1]))
	for step in BAND_STEPS:
		var px := maxi(8, int(u * step))
		if ShopController.wrapped_height(font, prize.text, prize_room.x, px, 0) <= prize_room.y \
				and _widest_word(font, prize.text, px) <= prize_room.x:
			prize_px = px
			break
	prize.add_theme_font_size_override("font_size", prize_px)
	prize.position = Vector2(pad, 0.0)
	prize.size = prize_room

## Das breiteste Wort - ein Umbruch mitten im Wort wäre kein Passen.
func _widest_word(font: Font, text: String, px: int) -> float:
	var wide := 0.0
	for word in text.split(" ", false):
		wide = maxf(wide, font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x)
	return wide

func _band_box(u: float) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = BAND_GROUND
	box.set_corner_radius_all(int(u * 0.45))
	return box

## Und der größte, bei dem der Melder in sein Band an der Plot-Unterkante paßt.
func _fit_note(index: int, u: float, wide: float) -> void:
	var note := _seat_notes[index]
	var font := note.get_theme_default_font()
	var band := maxf(counter_plot_size().y * NOTE_BAND_SHARE
		- u * SEAT_PAD_Y_UNITS, u)
	var lead := note.get_theme_constant("line_spacing")
	var grade: float = NOTE_STEPS[NOTE_STEPS.size() - 1]
	for step in NOTE_STEPS:
		if ShopController.wrapped_height(font, note.text, wide,
				maxi(8, int(u * step)), lead) <= band:
			grade = step
			break
	note.add_theme_font_size_override("font_size", maxi(8, int(u * grade)))

## Ein Sitz als FASSUNG: nur ein Saum, kein Grund - unter einem physischen Ding
## steht kein Panel (die Magazin-Regel). Ein angekommener Einsatz läßt ihn glühen.
func _style_seat_frame(button: Button, index: int, u: float) -> void:
	button.disabled = true
	var accent := MUTED_COLOR
	if index < offers.size() and offers[index] != null:
		accent = payout_accent(offers[index])
	var box := _plot_box(accent, u)
	for state in ["normal", "hover", "pressed", "disabled", "focus"]:
		button.add_theme_stylebox_override(state, box)
	if index < placed.size() and placed[index] and bet_glow.has(index):
		_apply_stake_glow(button, bet_glow[index], false)

## Die FASSUNG eines Stellplatzes. strong = der angekommene Einsatz, der sie zum
## Glühen bringt.
func _plot_box(accent: Color, u: float, strong := false) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.draw_center = false
	box.border_color = Color(accent.r, accent.g, accent.b, 0.85 if strong else 0.42)
	box.set_border_width_all(maxi(1, int(u * (0.3 if strong else 0.18))))
	box.set_corner_radius_all(int(counter_plot_radius()))
	return box

# --- Bausteine -----------------------------------------------------------------

func _style_button(button: Button, accent: Color) -> void:
	button.add_theme_color_override("font_color", TEXT_COLOR)
	button.add_theme_color_override("font_hover_color", GOLD)
	button.add_theme_color_override("font_pressed_color", GOLD)
	button.add_theme_color_override("font_disabled_color", Color(MUTED_COLOR.r, MUTED_COLOR.g, MUTED_COLOR.b, 0.5))
	button.add_theme_stylebox_override("normal", _button_box(GROUND, accent))
	button.add_theme_stylebox_override("hover", _button_box(GROUND.lightened(0.06), GOLD))
	button.add_theme_stylebox_override("pressed", _button_box(GROUND.lightened(0.12), GOLD))
	button.add_theme_stylebox_override("disabled", _button_box(GROUND, Color(accent.r, accent.g, accent.b, 0.45)))
	button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())

func _button_box(bg: Color, border: Color) -> StyleBoxFlat:
	var u := _unit()
	return CasinoStyle.flat_box(bg, border, u * 0.3, u * 0.8, u * 0.6)
