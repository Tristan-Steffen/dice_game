extends Node3D
## Spielablauf-Koordinator: Rundenziele, Shop, Würfel-Pool und UI-Verdrahtung.
##
## Kernregeln: Der Pool hat fest GameRun.POOL_SIZE Würfel und verteilt sich auf
## Warteschlangen- und Pool-Tray. GEMISCHT wird NICHT mehr zu Rundenbeginn
## (Spielregel 2026-08-30): gezogen wird in Pool-Reihenfolge, die EINZIGE Streuung
## ist die Ablage-Reihe, die im Pit erscheint (je Reihe einmal), und am Rundenende
## IST der Pit-Inhalt der neue Pool - in der Ordnung [Warteschlangen-Rest]
## [ungezogener Rest][Ablage]. "Nehmen"
## wertet die AUSGEWÄHLTEN Würfel als Hand und legt alle 6 ab; die Auswahl
## schützt außerdem vor dem nächsten "Neu würfeln" (nur ungeschützte Slots
## bekommen frisch gezogene Würfel). Farkle: bringt ein Neu-Würfeln nicht
## strikt mehr Punkte, wird die Hand ohne Punkte verworfen (der erste Wurf
## einer Hand kann nie farkeln). Die Runde endet, sobald der Rundenstand das
## Ziel erreicht - oder der Pool leer ist (Game Over); der Rest des Pools wird
## als kleinere Hand ausgespielt.

@export var throw_force: float = 50.0
@export var spin_strength: float = 14.0
@export var rest_linear_threshold: float = 0.15
@export var rest_angular_threshold: float = 0.15
@export var rest_time_required: float = 0.2

const HAND_SIZE := 6

## Einmal für die geschaffte Quota.
const MONEY_PER_ROUND_CLEAR := 5
const MONEY_PER_UNUSED_DIE := 1  # je noch nicht gezogenem Würfel im Rundenpool

## Auszahlungs-Animation der Rundenbonus-Zeilen im Hub.
const PAYOUT_FLASH_DURATION := 0.3
const PAYOUT_TEXT_HOLD_DURATION := 0.35
const DIE_PAYOUT_STEP_INTERVAL := 0.09
## Charms zahlen langsamer als Würfel - jeder Posten soll einzeln lesbar sein.
const CHARM_PAYOUT_STEP_INTERVAL := 0.45
## Start-Takt der Frankiermaschinen-Salve: die Meteore starten dicht
## hintereinander, ohne auf die vorige Ankunft zu warten.
const STAMP_METEOR_GAP := 0.18
## Abklingzeit des Runen-Ausbruchs: kurz genug, dass der nächste Würfel seinen
## eigenen Ausbruch bekommt, lang genug zum Sehen.
const RUNE_FLARE_TIME := 0.45
## Pendel-Schwung: verlorener Mult steigt in Warnrot auf, gewonnener in Gold.
const PENDULUM_LOSS_COLOR := Color(1.0, 0.35, 0.3)
const PENDULUM_SWING_FONT := 0.7

## Bank-Entladung: je Überladungs-Stufe ein Komet aus dem Zielbalken (oberste
## Stufe zuerst). Der Abstand nach jeder Ankunft zieht leicht an (Accelerando).
const BANK_STAGE_GAP_START := 0.28
const BANK_STAGE_GAP_DECAY := 0.82
const BANK_STAGE_GAP_MIN := 0.12
const BANK_BAR_DRAIN_TIME := 0.45
## Stufen, die eine Energie prägen, fahren cyan statt in ihrer Stufenfarbe.
const ENERGY_COMET_COLOR := CasinoStyle.ENERGY


## Würfel-Blitz beim Auszahlen: schneller Anstieg auf überstrahltes Gold plus
## Größen-Pop, langsameres Abklingen - die Blitze überlappen wie eine Welle.
const DIE_FLASH_PEAK_COLOR := Color(1.9, 1.55, 0.6)
## Goldener Handschlag: Sweep -> Blitz -> Zurücksetzen, zusammen ~0,8 s.
const HANDSHAKE_SWEEP_TIME := 0.32
const HANDSHAKE_FLASH_TIME := 0.16
const HANDSHAKE_SETTLE_TIME := 0.32
const HANDSHAKE_SWELL := 1.22
const DIE_FLASH_RAMP_UP := 0.07
const DIE_FLASH_RAMP_DOWN := 0.38
const DIE_FLASH_SCALE := 1.25

## Ruhefarbe der Tisch-Texte: leicht ÜBERHELLES Weiß (> 1.0), damit sie mit dem
## Szenen-Glow dezent leuchten; beim Aufleuchten wechseln sie auf das Gold.
const PAYOUT_LABEL_BASE_COLOR := Color(1.35, 1.35, 1.3)
const PAYOUT_LABEL_GLOW_COLOR := Color(2.1, 1.7, 0.15)

## Feste Position des Nachschub-Trays: mittig (Welt-Z = 0) und in der Höhe
## gleichmäßig zwischen Gruben-Südrand (X = -7.6) und Hub-Oberkante (X = -11),
## also X = -9.3. Y = 0 = Tischbildschirm-Oberfläche.
const QUEUE_TRAY_PIT_POSITION := Vector3(-9.3, 0.0, 0.0)

## Der SAUM eines Hebebühnen-Lochs um das Slotraster: ein halber Platz ringsum.
const TRAY_PIT_SEAM := DiceTrayView.SPACING * 0.5
## Der Fußabdruck des SCHLUCK-Lochs: ein liegender Würfel plus einen schmalen Saum.
const SWALLOW_HALF := Vector2.ONE * (DiceTrayView.DIE_SCALE * DieBuilder.HALF_EXTENT * 1.55)
## So weit ragt die Oberseite der SITZENDEN Vorrats-Würfel im Runden-Park über die Fläche
## (Spieler-Entscheid 2026-12-03); die Park-Tiefe rechnet _pool_park_depth daraus.
const POOL_SEATED_PROUD := 0.25
## Die drei Takte der Träger-Bühne: der gezogene Würfel sinkt an seinem Sitz in die
## Plattform, eine Ablage-Reihe schiebt von hinten ein, und der Träger rückt eine
## Reihen-Teilung vor.
const CARRIER_SINK_TIME := 0.34
const CARRIER_SHIFT_TIME := 0.5
## Die Warteschlangen-Fahrten laufen DOPPELT so schnell und ZUGLEICH (Spieler-Wunsch
## 2026-10-25): je Platz eine eigene Maschine, kein Versatz - der Abgang vom Träger
## taktet mit derselben Staffel.
const QUEUE_RIDE_SPEED := 2.0
const QUEUE_RIDE_STAGGER := 0.0
## Und der SCHLUCK ebenso: doppelt schnell, alle Würfel zugleich, je Würfel eine Bahn.
const SWALLOW_SPEED := 2.0

## Die POSITION der Screen-Elemente hängt an frei verschiebbaren Editor-Ankern
## (Marker3D unter $ScreenAnchors); nur die GRÖSSEN stehen hier als Weltmaß.
const PIT_SCORE_WIDTH_WORLD := 10.0
## Fuge Grube -> Wertungs-Bildschirm und Wertungs-Bildschirm -> Charm-Konsolen (Welt).
## Breit genug, daß zwischen den Fassungen von Wertung und Grube der Grubenbus sichtbar läuft.
const SCORE_PIT_GAP_WORLD := 2.3
const SCORE_CHARM_GAP_WORLD := 1.24
## Die ausgeworfene Diskette fällt in diesem Bogen vor ihr Laufwerk auf den Tisch.
const CHARM_EJECT_DROP_TIME := 0.32
## Gemessene Modellhöhe der Hologramme (CharmRowView.MODEL_SCALE 4: höchstens 4,01 Welt).
const CHARM_HOLO_HEIGHT := 4.01
const PIT_SCORE_HEIGHT_WORLD := 3.8  # = Höhe des Wertungs-Bildschirms (die Orbs füllen ihn)

## Hub-Fläche unter der Grube (~grubenbreit, doppelte Gruben-Bildschirmhöhe).
const CHIP_FRAME_RADIUS := 0.3  # Eckenradius der Fenster unter den Heatspreadern (Welt)
const HUB_WIDTH_WORLD := 28.5
const HUB_HEIGHT_WORLD := 30.0

## Die Automaten-SPALTE: Unterkante höher als der Hub. Der Versatz stammt vom alten
## Tischrand und bleibt bewusst - der Schwarzmarkt hängt daran.
const SLOTS_BOTTOM_INSET_WORLD := 7.5
## Das Fenster füllt seit dem TOPF-Rückbau (vier Reihen, keine Topf-Anzeige) nur
## noch diesen Anteil der Spalte. Den Rest darunter nimmt jetzt der Schwarzmarkt:
## seine Oberkante folgt dem KURZEN Fenster (slots_rect), nicht der vollen Spalte.
const SLOTS_HEIGHT_SHARE := 0.78

## Luft zwischen der Werkstatt und der rechten Anzeigekante: der Tisch ist endlich,
## und was darüber hinausliefe, wäre halb weg.
const WORKSHOP_RIGHT_MARGIN := 20.0
## Gefaktes Screen-Abstrahlen: gl_compatibility hat kein GI, also steht über
## jedem großen Fenster ein kurzes, getöntes Omni-Licht (Schatten aus) - Würfel,
## Chips und Props baden im Farbton "ihres" Screens (dunkler Raum, Lichtquelle
## Screens+Würfel). Zahl der Lichter im Blick behalten: alle treffen das eine
## Tisch-Mesh (project.godot max_lights_per_object).
const SPILL_ENERGY := 1.1
const SPILL_ATTENUATION := 1.7
const SPILL_HEIGHT_FACTOR := 0.55  # Höhe aus der schmaleren Fensterhälfte
const SPILL_HEIGHT_MIN := 1.8
const SPILL_HEIGHT_MAX := 5.0
const SPILL_RANGE_FACTOR := 1.35   # Reichweite über den Fensterrand hinaus
## Der Kombi-Cluster braucht mehr: nur dort stehen echte Körper (die Chips).
const CLUSTER_SPILL_FACTOR := 2.6

## Vom alten Tischmodell bleibt nur das Screen-Mesh; den Körper stellt die Wanne
## (TableBody in room.tscn).
## Auch die Chrom-Zarge: ohne Raumlicht spiegelt Chrom nichts und stand als
## fetter schwarzer Ring zwischen Glas und Filz.
const TABLE_HIDDEN_MESHES: Array[String] = ["Rail", "Skirt", "SkirtBottom", "Underglow", "LEDStrip", "ChromeTrim"]

## Automaten-Lichter: der Einsatz fährt als Energie (CasinoStyle.ENERGY), Ware und
## Würfel zyan - dieselbe Farbe trägt jede Lieferung zur Werkbank.
const SLOT_DIE_COLOR := Color(0.7, 1.7, 2.0, 0.9)
## Die WÜRFEL-Marke eines Wett-Gewinns.
const BET_DIE_TINT := Color(0.55, 0.9, 1.0)

## Wuchs-Faktor des Wett-Tresens (Spieler-Entscheid 2026-08-27): die Fenster-
## EINHEIT ist seine eigene Breite (SideBetPanel: size.x/UNIT_DIV), also wachsen
## Plots, Fassungen, Löcher UND Schrift gemeinsam um dieses Maß.
## Fuge zwischen Wetten, Chips, Glück und Energie als Anteil der Layout-Breite.
const STATION_GAP_SHARE := 0.011
const WETTEN_ROOM := 1.3

## Die AUFDECKUNG: eine Seite, die ein Funke trifft, blitzt so lange auf. Das
## GRÜN ist das eine, das die Ziffer eines Würfels je trägt - dieselbe Farbe, die
## der Vorschau-Wert im Pit und die Deltas des Netzes sprechen.
const SERIES_FLASH_TIME := 0.45
const REVEAL_FLASH_COLOR := DieFaceDisplay.PREVIEW_NUMBER_COLOR
## Ein Würfel schwebt über der Werkbank wie ein Tray-Würfel, auf derselben Höhe
## und über derselben Stasis-Station - er liegt nicht auf, er steht IM Feld.
const ENGRAVE_HOVER := DiceTrayView.FLOAT_HEIGHT
## Ab hier ist die Geste ein Drehen und kein Klick mehr (Bildschirmpixel).
const ENGRAVE_DRAG_THRESHOLD := 6.0
## Feldfarbe der Zwingen: das Blau der Trays - sie sind Bestand, keine Zeremonie.
const CLAMP_EMITTER_TINT := Color(0.15, 0.35, 0.75)
## Schwebehöhe NUR der Zwingen: sie stehen als einzige über einem Diagramm, und
## der seitliche Versatz gegen dieses Netz wächst linear mit der Höhe, sobald die
## Kamera nicht in der kanonischen Werkbank-Lage steht (Nahsicht). Aus der
## Würfelgeometrie gelöst statt geschätzt: die Mitte steht eine ganze Kantenlänge
## über dem Glas, die freie Feldsäule darunter ist damit genau eine halbe
## Würfelhöhe - kürzer wäre kein Feld mehr, nur noch ein Sockel.
const CLAMP_HOVER := DiceTrayView.DIE_SCALE * DieBuilder.HALF_EXTENT * 2.0
## Wechselt das Dossier den Würfel, WANDERT sein Körper - er verschwindet nicht.
const PACK_MOVE_TIME := 0.4
## Der TRAGE-BOGEN des ZIELWÜRFELS (Pool <-> Podest): die Zielwahl ist ein
## Spieler-Zug, er fliegt also ÜBER dem Tisch. Der Scheitel ist eine Würfelkante -
## sichtbar ein Bogen, aber kein Wurf.
const BENCH_CARRY_TIME := 0.5
const BENCH_CARRY_PEAK := DiceTrayView.DIE_SCALE * DieBuilder.HALF_EXTENT * 2.0

## Die Datenzellen der Werkbank: Staffel, mit der eine Regal-Zeile aufgeht, und der
## Takt, in dem eine umsortierte Karte auf ihren neuen Platz gleitet.
## Luft unter der auf Kante stehenden Scheibe im GRABEN der Walze.
const DRUM_PIT_AIR := 0.3
const DRUM_PIT_GLOW := Color(0.3, 0.85, 1.0)
const DRUM_PIT_RIM := Color(0.42, 0.44, 0.5)
## Wie weit der Griff eine Karte auf der Walze anhebt (Anteil der Kartenhöhe).
const DRUM_HOVER_LIFT := 0.08
## Die KAMMER unter dem Podest: beim Prägen sinkt der Würfel GANZ unter den Tisch, genau in
## ihre Mitte (auch gedreht bleibt er darunter: halbe Raumdiagonale 1,47), sein Puck fährt
## auf dem Boden mit hinab.
const CHAMBER_DIE_DROP := CLAMP_HOVER + 0.05
const CHAMBER_DEPTH := CHAMBER_DIE_DROP * 2.0
## Die KABEL der Kammer: Ausfahren beim Verriegeln, Einfahren nach dem Einschlag.
const CABLE_DOCK_TIME := 0.32
const CABLE_SQUARE_TIME := 0.18
const CABLE_RELEASE_TIME := 0.2
const DATA_CELL_STAGGER := 0.06
const DATA_CELL_SLIDE_TIME := 0.32
## DER TRAGE-BOGEN (Welle O): was der SPIELER bewegt, fliegt ÜBER dem Tisch -
## Magazin <-> Walze ist ein Spieler-Zug, die Karte liegt dabei.
const CARRY_TIME := 0.45
const CARRY_PEAK := DataCellView.HEIGHT * 1.2
## Die zwei Sitze, auf denen ein Trage-Bogen endet - danach richtet sich sein
## harter Endzustand.
const CARRY_SEAT_SOCKET := "socket"
const CARRY_SEAT_PIT := "pit"

## DIE ÜBERTRAGUNG: der Zähl-Takt des Licht-Netzes.
const LIGHT_TICK_TIME := 0.22
## Zähl-Animation beim Nehmen (siehe _play_take_animation).
const SCORE_ROW_X := 2.0  # Reihen-X in der Grube (obere Hälfte)
const SCORE_ROW_SPACING := 3.6
const SCORE_HOVER_HEIGHT := 0.0  # 0 = die Würfel liegen beim Zählen auf dem Tisch
const SCORE_LIFT_TIME := 0.5
const SCORE_GLOW_SIZE_FACTOR := 1.5  # Glow-Kantenlänge als Vielfaches der Würfelgröße
const FULL_COUNTER_GLOW_FAINT := 0.32  # Vollzähler: schwacher Glow der Nicht-Kombi-Würfel
## Rhythmus: jeder Schritt wartet die ANKUNFT seines Kometen ab (Ursache→Wirkung
## sichtbar geschlossen), dann eine sich verkürzende Pause (Accelerando) - erste
## Würfel wirken bedacht, lange Hände ziehen sich zu einem Trommelwirbel zusammen.
const SCORE_STEP_GAP_START := 0.32
const SCORE_STEP_GAP_DECAY := 0.85
const SCORE_STEP_GAP_MIN := 0.1
## Krit: Extra-Halt nach der Komet-Ankunft, damit Hit-Stop + Einschlag des
## Mult-Orbs (TableScreen.crit_pit_mult) ausspielen, bevor der nächste Schritt
## den Trommelwirbel fortsetzt - der Krit bricht das Accelerando bewusst.
const CRIT_HOLD := 0.45
## Drain: Grunddauer + je Überladungs-Rollover; jeder Rollover hält kurz inne.
const DRAIN_BASE_TIME := 0.8
const DRAIN_PER_ROLLOVER := 0.4
const DRAIN_MAX_TIME := 2.5
const DRAIN_HOLD := 0.15
const DRAIN_SEGMENT_MIN := 0.25

## Streamende Zähl-Animation: Schritt-Index (seq) des nächsten Kometen, höchster
## bereits angewandter Index (hält die Anzeige monoton bei Ankunft in anderer
## Reihenfolge) und Zahl der noch fliegenden Kometen (Verschmelzungs-Gate).
var _score_seq := 0
var _score_applied := -1
var _score_pending := 0
var _score_gap := 0.0  # aktuelle Nach-Ankunft-Pause (Accelerando, je Hand zurückgesetzt)
## Augen-Pips: laufende Tick-Nummer, je Slot die zuletzt angewandte (hält die
## Ziffer monoton) und der Stand, auf den der Slot zuläuft.
var _eye_tick_seq := 0
var _eye_tick_applied := {}
var _eye_planned := {}

## Netz-Feld der Grube: Rand um das Netz (Zellen) und Fuge zur Erklärleiste (Welt).
const PIT_NET_PAD_CELLS := 0.1
const PIT_NET_HINT_GAP := 0.05
## Deal-Marken-Streifen am OBEREN Grubenrand (Welt-X), gegenüber der Erklärleiste:
## zwischen Grubenwand (+7.6) und der Würfelreihe (X = 0). Links aus der Mitte
## gerückt, weil dort die Daten-Ader des Wertungsfensters in die Grube steigt -
## auf deren Spur darf keine Marke liegen.
const PIT_DEAL_RAIL_INSET_X := 5.3   # Streifenmitte (Welt +X)
const PIT_DEAL_RAIL_HALF_X := 1.3    # halbe Streifenhöhe (Welt-X)
const PIT_DEAL_RAIL_OFFSET_Z := -7.0 # Streifenmitte (Welt-Z), links der Ader
const PIT_DEAL_RAIL_HALF_Z := 5.0    # halbe Streifenbreite (Welt-Z)
## Die Würfel-Auskunft (DieInfoBand, EINE Zeile) IM Gruben-Screen, zwischen Netz-Feld und Grubenwand.
const PIT_HINT_INSET_X := 6.95  # Leistenmitte, knapp vor der Grubenwand (-7.6)
const PIT_HINT_HALF_X := 0.5   # halbe Leistenhöhe (Welt-X)
const PIT_HINT_HALF_Z := 9.0   # halbe Leistenbreite (Welt-Z)
## Nachlauf des Netzes, nachdem die Maus den Würfel verlassen hat - die Zeit,
## um mit dem Cursor ins Netz-Feld zu fahren, ohne dass es sich leert.
const NET_LINGER_TIME := 0.7
## Danach blendet das Netz über diese Zeit aus (statt hart zu verschwinden);
## fährt die Maus während des Ausblendens ins Feld, kehrt es voll zurück.
const NET_FADE_TIME := 0.3

## Geld-Lichtanimation: Gutschriften schicken goldenes Licht Hub -> Chips,
## Käufe je bezahltem Chip einen Puls in dessen Farbe zurück zum Hub.
const MONEY_PULSE_GAP := 0.08
const MONEY_PULSE_BOOST := 2.2  # Chip-Farbe -> überhelle Leiterbahn-Farbe

## Energiefeld-Blitz bei Wandkontakt (siehe _on_die_wall_contact).
const FIELD_FLASH_MIN_SPEED := 2.0
const FIELD_FLASH_FULL_SPEED := 14.0
const FIELD_FLASH_MIN_STRENGTH := 0.35

const DECK_SHIFT_DURATION := 0.45  # Aufrück-Animation der Deck-Würfel

const REORDER_DRAG_THRESHOLD := 6.0  # Pixel, ab wann ein Klick als Zieh-Geste zählt
const REORDER_LIFT_HEIGHT := 0.8
const REORDER_DROP_RADIUS := 140.0  # Pixel-Toleranz beim Loslassen

const SHELL_FLY_DURATION := 0.4

## Reihe der geschützten Würfel am oberen Grubenrand: nah an der Mitte und eng
## gestellt, damit eine volle 6er-Reihe nicht in der elliptischen Wand steckt.
const PIT_TOP_ROW_X := 4.0
const PIT_TOP_ROW_SPACING := 3.0

## Nach dem Ausrollen gleiten ALLE Würfel in die Zähl-Reihe (SCORE_ROW_X), über dem Netz-Feld.
const LINEUP_DURATION := 0.35

## Verschiebung des Grubenzooms Richtung Charms (+X = Screen-oben); waagerecht steht die Grube mittig.
const PIT_ZOOM_UP := 4.0

## Mausrad-Navigation: EIN Rad-Schritt = EINE Zoomstufe, also genau die Fahrten,
## die auch Klick und Rechtsklick auslösen - die Zoom-Distanzen sind gerechnet
## (Texturauflösung, gerahmte Rechtecke) und vertragen kein freies Heranfahren.
## Trackpads melden Bruchteile in factor, darum wird bis zu einer vollen Kerbe
## gesammelt; ein Richtungswechsel verwirft das Angesammelte.
const WHEEL_STEP_THRESHOLD := 1.0
var wheel_accum := 0.0
## Die leere Walzen-Scheibe, die der Spieler gerade von Hand dreht (-1 = keine), und der
## Display-Pixel des Zeigers beim letzten Bild des Zugs.
var drum_spin_index := -1
var drum_spin_pixel := Vector2.ZERO

## Grobe Spielphase - genau EINE zur Zeit; Eingabe-Gates prüfen gegen sie.
## Nebenläufige Kosmetik (Deck-Aufrücken, Drags, Bogen-Abschluss) ist bewusst
## KEINE Phase und darf parallel laufen.
enum Phase { IDLE, SHELL_ANIMATING, ROLLING, SCORING, PAYOUT, SHOP, GAME_OVER }

@onready var settings_menu: VBoxContainer = $UI/SettingsMenu
@onready var settings_toggle_button: Button = $UI/SettingsToggleButton
@onready var reset_button: Button = $UI/SettingsMenu/ResetButton
@onready var debug_win_round_button: Button = $UI/SettingsMenu/DebugWinRoundButton
@onready var library_button: Button = $UI/SettingsMenu/LibraryButton

## Testmodus-Knopf (per Code angehängt): zufällige Materialien auf ALLEN
## Würfeln + unerschöpfliche Gravuren an/aus.
var test_materials_button: Button
var test_materials_enabled: bool = false

## Dritter Testmodus, kein Schalter sondern eine LIEFERUNG: je Datenkarten-Sorte
## außer den Würfel-Paketen ein voller Stapel ins Regal, damit die Presse ohne
## Einkaufsrunden geprüft werden kann.
var test_engravings_button: Button
const TEST_PACK_COUNT := 20
## Die Testlieferung würfelt, als stünde das Glück hier - sonst taugt sie nicht zum Testen.
const TEST_PACK_LUCK := 35

var charm_library: CharmLibraryView
@onready var hand_label: Label = $UI/HandLabel

## Der Shop lebt als Neon-Panel auf der Hub-Fläche (ohne Screen-Mesh als
## Fenster-UI); scene_root spricht ihn nur über open()/closed an.
const SHOP_SCENE := preload("res://scenes/shop_panel.tscn")
var charm_shop: ShopController
var debug_parts: DebugPartsView
## Die Ladungs-Bank in der Geld-Ecke - das physische Gegenstück der ⚡-Börse.
var energy_bank: EnergyBankView
var _energy_bank_px := Rect2()
## Klickzone des Schwarzmarkt-Fensters; erst mit der Entdeckung anfassbar.
var secret_shop_click_zone: StaticBody3D
var labor_click_zone: StaticBody3D
## Deal-Wahl auf dem Grubenboden; sie erscheint beim ersten Grubenzoom der Runde.
## route_pending = der Deal dieser Runde fehlt noch: bis dahin ruhen die
## Rundenbeginn-Wirkungen und der Wurf ist gesperrt.
var route_choice: RouteChoiceView
var route_pending := false
## Die Runde ist festgezurrt: der Vertrag ist unterschrieben bzw. - in einer Runde
## ohne Auslage - der erste Wurf ist gefallen. Bis dahin bleibt die Werkbank offen
## (siehe _dice_editing_locked), danach sind die Würfel tabu.
var round_committed := false
## Der Laden darf noch einmal aufmachen: gesetzt beim ERSTEN Schließen eines
## Besuchs, gelöscht mit der Unterschrift (bzw. dem ersten Wurf) - dasselbe
## Fenster wie die Werkbank. Der Wieder-Eintritt würfelt NICHTS neu.
var shop_reopen_allowed := false
## Der offene Laden ist ein Wieder-Eintritt: sein Schließen zieht die Runde NICHT
## noch einmal weiter.
var shop_reopened := false
## Rand des Rückblicks und der Deal-Wahl als Anteil der Grubenbreite (rundum gleich).
const PIT_FLOOR_INSET := 0.04

## Rückblick: die Chronik der laufenden Runde und ihr Fenster in der Grube.
## log_open ist das EINZIGE Arbitrierungs-Bit des Erinnerungs-Modus (die Phase
## bleibt IDLE) - solange es steht, schweigen alle Anzeigen-Schreiber pro Frame
## und der Tisch zeigt die aufgezeichnete Vergangenheit.
var round_log := RoundLog.new()
var log_view: LogView
var log_open := false
## (Eintrag, Schritt); Eintrag -1 = die Liste steht, noch nichts posiert.
var log_cursor := Vector2i(-1, 0)
var _log_posed_entry := -1
## Spiegel der lebenden Grube, gestellt beim Öffnen und beim Schließen zurück.
var _log_pit_mirror: Dictionary = {}
## Höhe der Schritt-Leiste als Anteil der Grubenhöhe - sie steht am oberen Rand,
## die posierten Würfel liegen darunter.
const LOG_BAR_HEIGHT := 0.16

## Titel-HUD (Startbildschirm + Menü) als Hub-Seite; davor stand die Kamera in
## title_prev_mode und kehrt beim "Weiterspielen" dorthin zurück.
var title_view: TitleView
var title_prev_mode: CameraRig.Mode = CameraRig.Mode.OVERVIEW

## Lexikon als Hub-Seite; geöffnet aus dem Hub-Fußknopf oder per Schlüsselwort-
## Klick (Laden-Tooltip). Schließen fliegt nach lexikon_prev_mode zurück.
var lexikon_view: LexikonView
var lexikon_prev_mode: CameraRig.Mode = CameraRig.Mode.HUB

## Auszahlungs-Seite des Rundenendes (Hub-Seite): sie steht, solange die
## Zeremonie zählt, und hält die Runde bis zum Kassieren an.
var payout_ledger: PayoutLedgerView
## Hub-Seite BOSS-WÜRFEL der Deal-Wahl: Stempel legen und unterschreiben.
var deal_desk: DealDeskView
var _deal_desk_shown := false
var _deal_framed := false
var _deal_desk_linger := 0.0
## Nach der Unterschrift bleibt die Seite kurz stehen, damit die gestempelten Zellen blitzen.
const DEAL_DESK_LINGER := 0.6
const DEAL_FRAME_MARGIN := 1.01

@onready var game_over_panel: Panel = $UI/GameOverPanel
@onready var game_over_label: Label = $UI/GameOverPanel/VBoxContainer/GameOverLabel
@onready var game_over_reset_button: Button = $UI/GameOverPanel/VBoxContainer/GameOverResetButton

@onready var pool_tray_view: DiceTrayView = $PoolTrayView
@onready var queue_tray_view: DiceTrayView = $QueueTrayView
@onready var dice_shell: DiceShell = $DiceShell

## Editor-Anker der Screen-Elemente: im Editor frei verschiebbar, _ready
## rechnet ihre Weltposition auf den Screen um.
@onready var combos_anchor: Marker3D = $ScreenAnchors/CombosBlock
@onready var goal_bar_anchor: Marker3D = $ScreenAnchors/ScoreBar
@onready var base_counter_anchor: Marker3D = $ScreenAnchors/BaseCounter
@onready var mult_counter_anchor: Marker3D = $ScreenAnchors/MultCounter
@onready var hub_anchor: Marker3D = $ScreenAnchors/Hub

var combo_labels: Dictionary = {}  # DiceScoring-Key -> ComboCellView
var combo_chips: Dictionary = {}  # DiceScoring-Key -> ComboChipView (3D-Chip auf dem Glas)
var highlighted_combo_key: String = ""  # gerade golden hervorgehobene Kombination

@onready var camera_rig: CameraRig = $Camera3D
@onready var dice_pit: DicePit = $DiceTray
@onready var pit_click_zone: StaticBody3D = $DiceTray/PitClickZone
@onready var charm_row: CharmRowView = $Charms
## Geldstand als Chips in den Rinnen des Chip-Trays (ein Abakus des Geldes).
@onready var chip_tray: ChipTrayView = $ChipTray
## Die Fassung des Trays als Körper (Rahmen, Kappen, Schiene, Lichtschranken, Hubmagnete).
var chip_dress: ChipTrayDress
## Zuletzt ANGEZEIGTER Geldstand - Vergleichsbasis der Geld-Lichtanimation.
var _shown_money := 0

var dice: DiceController
var dice_audio: DiceAudio
var score_audio: ScoreAudio
var sfx_bank: SfxBank
## Charm-Zahl beim letzten Abgleich - nur ein Zuwachs im Laden klingt als Kauf.
var _sfx_charm_count := 0
## Energie beim letzten Abgleich - die Richtung wählt den Ton.
var _sfx_energy := 0
var music_director: MusicDirector
var table_screen: TableScreen
var screen_reflection: ScreenReflection
var combos_click_zone: StaticBody3D
var charms_click_zone: StaticBody3D
var hub_click_zone: StaticBody3D
var side_bets_click_zone: StaticBody3D
var score_click_zone: StaticBody3D
var slots_click_zone: StaticBody3D
var workshop_click_zone: StaticBody3D
var chips_click_zone: StaticBody3D
var bank_click_zone: StaticBody3D
var house_bank: TableBankView
var jukebox_click_zone: StaticBody3D
var jukebox: JukeboxView
var _jukebox_restored := false
## Ein gedrücktes Cover (Song) und wo der Druck begann; erst ab JUKEBOX_DRAG_PX wird gezogen.
var _jukebox_press := -1
var _jukebox_press_at := Vector2.ZERO
var _jukebox_dragging := false
const JUKEBOX_DRAG_PX := 8.0
## Werkbank-Ecke ohne Trays (Display-Pixel): Ziel der Nahsicht und zugleich die
## Fläche, auf der ein Doppelklick sie öffnet.
var workshop_close_rect := Rect2()
## Letzter weitergereichter Display-Pixel (relative-Feld der Motion-Events).
var last_screen_pixel := Vector2(-1, -1)

## Der GEWÄHLTE Würfel, wo er auch steht: auf dem PODEST (ansehen) oder in der KAMMER
## (Ziel der Serie). EIN Körper für beide Orte (null = es steht keiner).
var bench_stage: FloatingDie
## Der Träger, der gerade HEIM in den Pool fliegt (null = keiner), und der Würfel
## darin. Er ist ein ZWEITER Körper neben bench_stage: Heimkehr und Abholung fliegen
## ZUGLEICH. Sein Pool-Sitz bleibt leer, bis er landet (_tray_shows) - wie beim TAUSCH.
var bench_home_stage: FloatingDie
var _bench_homing: DieDefinition = null
## Sein ORT: er LIEGT im Pool, bis er aufs PODEST WANDERT. Steht er dort, bleibt sein
## Pool-Sitz leer - ein Würfel wird nie zweimal gezeigt. Geschrieben allein von
## _seat_bench_place; er kippt beim ABFLUG.
var _bench_die: DieDefinition
## Und ob gerade eine Fahrt läuft - guardt das Doppel-Auslösen und hält den
## Bühnen-Schreiber von der fahrenden Ware fern.
var _bench_riding := false
## Generationsmarke der Fahrten: ein Abbruch (Reset/Laufwechsel) zählt sie hoch, ein
## noch laufender Tween meldet dann nichts mehr zurück.
var _bench_gen := 0

## Die physischen Datenzellen der Werkbank: je Magazin-Paket (uid) seine LIEGENDE
## Kassette in ihrer Spalte und je belegter Scheibe die, die darauf liegt.
## Weltkörper wie die Zwingen - reine ANZEIGE: sie tragen keine Kollision und
## fangen keinen Klick, der läuft weiter durch die leeren Knöpfe im Fenster
## (Chip-Schalen-Regel).
var shelf_cells: Dictionary = {}
var socket_cells: Array[DataCellView] = []
## Die Kassetten, die gerade einen TRAGE-BOGEN fliegen: Körper -> {"to", "seat",
## "uid"}. EIN Schreiber, EIN Aufräum-Pfad (_settle_carries).
var _carrying: Dictionary = {}
## uid je Schlitz, parallel zu socket_cells: daran erkennt der Abgleich SEINE
## Zelle wieder und gibt sie beim Auswerfen an ihren Magazin-Platz zurück.
var socket_uids: Array[int] = []
## Das LICHT-NETZ der laufenden Serien-Zeremonie (null = keines reitet) und die
## Generation dieser einen Zeremonie.
var _light_net: LightNetView
var _press_gen := 0
## Die LICHTFUNKEN des Einschlags - alle zugleich unterwegs, EIN Aufräum-Pfad.
var _sparks: Array[LightSparkView] = []
## Die Scheibe unter dem Zeiger (-1 = keine): ihre Karte hebt sich.
var _hovered_step := -1
## Läuft gerade eine ÜBERTRAGUNG? Dann hält der Abgleich der Bühne still - der
## Podest-Würfel ist ihr Ziel.
var _transferring := false
## Die WALZE selbst (null = steht gerade nicht) - sechs Scheiben als EIN Körper.
var drum: DrumView
## Zellen unterwegs: heimfliegende Rückläufer (uid -> Körper; sie fehlen im
## Magazin-Abgleich, bis sie ankommen und dort selbst zur Kassette werden) und
## die Körper, die gerade dekomprimiert werden.
var _cell_returns: Dictionary = {}
## Ankunfts-Pluster, deren Kassette noch gar nicht wieder stand (uids).
var _pending_cell_pops: Array[int] = []
## Pakete, deren Kassette beim nächsten Abgleich aus dem GRUBENBODEN steigen soll
## statt an Ort und Stelle aufzuploppen - das ist die eine Ankunft des Magazins,
## wer auch immer liefert (uid -> true).
var _rising_packs: Dictionary = {}
## Nur der ZULETZT angestoßene Abgleich läuft nach dem gewarteten Bild weiter -
## sonst stellten zwei Aufbauten im selben Bild zwei Körper auf denselben Platz.
var _data_cell_gen := 0
## Die GRUBEN der vier Magazin-Trays: Wände und Boden unter den Löchern, die screen_glass
## in die Anzeige schneidet. Möbel - sie stehen ab dem Aufbau und treten für keinen
## Ablauf ab.
var shelf_pits: Array[PackPitView] = []
## Und der GRABEN der Walze: ein Dauer-Loch für sich.
var drum_pit: PackPitView
## Das SORTEN-MAGAZIN in seinen Gruben: vier Trays nebeneinander, jeder rollt für sich.
## Es TRÄGT die Karten (sie sind Kinder ihres Faches), also fahren sie mit.
var shelf_stack: ShelfStackView
## Zuletzt entschiedener Stand der Auslage - der Entscheider läuft je Bild.
var _vitrine_curtain := false
## Wie beim Zellen-Abgleich: nur der ZULETZT angestoßene Aufbau misst weiter.
var _vitrine_gen := 0
## Der aufgesparte Ankunfts-Grad: bei abgedeckter Auslage wird lautlos umgebaut,
## der Auftritt wartet aufs Aufdecken. Er wird EINMAL gefahren.
var _vitrine_grade := ShopController.GRADE_STAND
## Solange die Auslage ihre Körper baut, bleibt sie abgedeckt: sonst deckte sie
## halb gestellt auf.
var _vitrine_building := false
## Die SCHLUCK-ZEREMONIE läuft: der Laden ist zu, die Ware fährt noch hinaus. EIN
## Schreiber (_play_vitrine_exit setzt, _hide_vitrine_hard löscht) - sonst startete
## der Entscheider je Bild eine neue Zeremonie oder verstecke die laufende sofort.
var _vitrine_leaving := false
## Laufende Nummer des Abgangs - nur der jüngste darf am Ende den Vorhang fallen
## lassen.
var _vitrine_exit := 0

## Die PAKET-FLÄCHE des Ladens: je belegtem Platz eine LIEGENDE Hülle bzw. Karte
## (Platz-Index -> Körper). Der Laden markiert den Stellplatz, die Körper gehören
## scene_root.
var shop_pack_cells: Dictionary = {}
## Identität des Pakets je Platz: eine neue Doppelseite bringt neue Körper.
var _shop_pack_keys: Dictionary = {}
var _shop_pack_gen := 0
## Die Körper, die gerade HINAUSFAHREN: sie gehören keinem Platz mehr. Der
## Band-Schritt gibt sie frei - und jeder Abbruch (_settle_shop_pack_shaft).
var _shop_pack_leaving: Array[DataCellView] = []
## Je Platz SEINE Sektion der Hebebühne (Index = Platz).
var shop_pack_shafts: Array[LiftShaftView] = []
## Die sechs Plätze starten überlappend, je Platz um diesen Versatz später.
const SHOP_PACK_STAGGER := 0.05
## Die VERTIEFUNG je Paket-Platz: die Mulde des Magazins in der Tischfläche.
var _shop_pack_recesses: Array[CardRecessView] = []
## Wie schnell ein Paket nach einer Fahrt in seine Mulde sinkt.
const SHOP_PACK_SETTLE_TIME := 0.14

## Der WETT-TRESEN unter dem Nebenwetten-Fenster: je Angebot EIN Plot - das
## Rechteck seines Setzen-Knopfes - und darauf sein GEWINN.
## Das Fenster meldet die Plätze, die Körper gehören scene_root - dieselbe Grammatik
## wie die Paket-Fläche des Ladens.
## Die Körper sind reine ANZEIGE: keine Buchung hängt an einem von ihnen.
var bet_bodies: Dictionary = {}
## Signatur je Platz - eine andere Signatur heißt anderer Körper, kein umgestecktes
## Blech.
var _bet_keys: Dictionary = {}
## Wo jeder Körper auf seinem Plot sitzt (Platz-Schlüssel -> Weltpunkt auf dem Glas) -
## geschrieben vom EINEN Schreiber, gelesen von der Abrechnung.
var _bet_seats: Dictionary = {}
## Die GEPARKTEN Gruben: Plot-Index -> {depth, field}. Ihr Loch steht OFFEN und der
## Gewinn wartet unten sichtbar darin - ein legitimer ENDZUSTAND, den der Schreiber
## jederzeit hart wiederherstellt. Loch und Tiefe bleiben dabei gemerkt: ein neu
## gemessener Schacht ließe die wartende Ware springen.
var _bet_parked: Dictionary = {}
## Der gelandete EINSATZ, den die Sektion ihres Plots gleich SCHLUCKT (Plot-Index ->
## Wurfkörper). Vom Einsatz bleibt danach nichts liegen.
var _bet_swallow: Dictionary = {}
## Die Körper der Wett-Chips (einer je Plot) und der Geld-Einsatz, der in ihrem Halter
## steht, bis die Wette entschieden ist: Plot -> Array der Chip-Körper.
var bet_chip_bodies: Array[BetChipBody] = []
var _bet_held: Dictionary = {}
const BET_HOLD_SET_TIME := 0.15
## Luft zwischen Halter und dem Stahlrahmen der Wurfgrube, der über ihr Fenster ragt.
const BET_HOLDER_CLEAR_WORLD := 1.3
const BET_HOLD_SINK_TIME := 0.35
## Wo die Timeline gerade steht (die Regel dazu gehört dem Fenster,
## SideBetPanel.counter_lies): nichts, die offene Wettannahme, die laufende Runde
## oder in der Abrechnung allein die Gewinne.
var _bet_stage := SideBetPanel.STAGE_NONE
## Die gewonnenen Wetten der laufenden Abrechnung (nur für STAGE_WON).
var _bet_won: Array[SideBet] = []
## Wetten, deren Bedingung ERFÜLLT ist: ihr Gewinn fährt aus der Grube herauf.
## Gespeist allein aus der bestehenden Fortschritts-Rechnung (_note_bet_progress) -
## es gibt keine zweite Bedingungs-Auswertung.
var _bet_fulfilled: Array[SideBet] = []
## Und ihr Spiegel: Wetten, deren Bedingung GESCHEITERT ist - ihr Gewinn wird
## eingezogen. Dieselbe eine Quelle, derselbe Melder.
var _bet_failed: Array[SideBet] = []
## Die Körper, die gerade HINAUSFAHREN, je Plot geführt - freigegeben am Ende des
## Band-Schritts und beim Settle IHRER Sektion, nie durch die Fahrt eines Nachbarn.
var _bet_leaving: Dictionary = {}
## Die HEBEBÜHNEN des Tresens: je Plot EINE eigene Sektion mit eigenem Platz in der
## Löcherliste. Drei Wetten parken, fahren auf und gehen ab, ohne einander zu stören.
var bet_shafts: Array[LiftShaftView] = []
## Die WANDHAUT, die NUR sie bestellen: matte schwarze Paneele mit versenkten
## Lichtleisten (tools/gen_pit_skin.py). JEDE Grube des Tisches trägt sie - Wett-Tresen, Laden, Hinterzimmer,
## Paket-Fläche und Magazin -, damit keine Vertiefung anders liest als die nächste.
const PIT_SKIN: Texture2D = preload("res://assets/textures/gruben_lichtleisten.png")
## Und die TIEFFAHRT, die ebenfalls nur sie bestellen: zum Ein- und Ausfahren sinkt
## eine Wett-Grube doppelt so tief wie sie aussieht. Nur hier steht die Nachbargrube
## offen, und nur hier ragte die wartende Ware aus dem kurzen Hohlraum in ihr Loch.
const BET_PIT_DIVE := 2.0
## Der PARK einer Wett-Grube: so tief wie dieser Anteil der Schachttiefe, nie flacher,
## als die wartende Ware samt Luft unter dem Schirm braucht.
const BET_PARK_SHARE := 0.7
const BET_PARK_CLEAR := 0.3
## Ein AUFTRITT ist fällig, aber keiner schaut hin: der Tresen stellt still und
## fährt ihn nach, sobald er wirklich zu sehen ist (die Grad-Regel der Läden).
var _bet_pending_rise := false

## Die WÜRFEL-HEBEBÜHNEN (siehe die Region "Die WUERFEL-BUEHNE"): der Vorrat auf
## seinem Platz, die Warteschlange mit EINER Maschine JE PLATZ (Fahrten dürfen
## überlappen - eine Maschine ist ein Loch) und der SCHLUCK auf drei BAHNEN, damit
## eine gestaffelte Salve überlappen kann. Jede Maschine hat ihren festen Platz in
## der Löcherliste.
var pool_shaft: LiftShaftView = null
var _queue_shafts: Array[LiftShaftView] = []
var _swallow_shafts: Array[LiftShaftView] = []
## Steht das Pool-Tray oben auf dem Tisch? Ab dem Zurren der Runde ist es der TRÄGER
## im offenen Pit - sichtbar, nur tiefer. EIN Schreiber, alle fragen ihn.
var _pool_standing := true
## Sein Heimat-Ort - gemerkt, bevor er das erste Mal fährt; die Fahrt schreibt an
## global_position, gemessen wäre er danach falsch.
var _pool_tray_home := Vector3.ZERO
## Der eingefrorene Grundriß des offenen Pits ({at, half}). Neu gemessen ließe ein
## Würfelkauf mitten in der Runde das Loch unter dem Träger springen.
var _pool_parked_field: Dictionary = {}
## Wieviele Reihen der Träger schon vorgerückt ist: eine je leer gezogener Pool-Reihe.
## Das Loch steht fest, der Träger fährt darunter.
var _carrier_shift := 0
var _carrier_tween: Tween = null
## Die Sitze, deren Würfel gerade ABFAHREN - der Schreiber zeigt sie weiter, bis ihre
## Fahrt steht; sonst verschwände der Körper im Bild seines Aufbruchs.
var _carrier_leaving: Dictionary = {}
var _carrier_sinks: Array[Tween] = []
## Die ABLAGE: je Eintrag {def, face, seat}, in Pit-Ordnung, UNSICHTBAR im Tisch
## (Spieler-Wunsch 2026-10-25: der Vorrat zeigt nur Ungenutzte). Sie ist am
## Rundenende der Schwanz des neuen Pools.
var _ablage_seats: Array[Dictionary] = []
## Was geschluckt ist, aber noch keine volle Reihe füllt (unsichtbar gepuffert).
var _ablage_buffer: Array[Dictionary] = []
## Die Abgänge, die noch geschluckt werden wollen, und je Bahn der fahrende Körper
## (null = die Bahn ist frei). Ein getöteter Tween meldet nie fertig - der harte
## Pfad räumt die Körper selbst.
var _swallow_queue: Array[Dictionary] = []
var _swallow_bodies: Array[Node3D] = []
## Die Lauf-/Generationsmarke der Bühnen-Zeremonien - jeder Abbruch dreht sie weiter.
var _tray_stage_gen := 0
## Die Warteschlangen-Bühne: steht die Reihe (alle Pucks) oben, und welcher Platz
## zeigt gerade einen Würfel? Der Schreiber diffed gegen diese Belegung.
var _queue_staged := false
var _queue_dice_up: Array[bool] = []
## Die Plätze, deren Einzel-Fahrt gerade läuft - für den harten Abbruch.
var _queue_ride_slots: Dictionary = {}

## Die ABLAGE der Auszahlungs-Seite: die gewonnene Ware steht NEBENEINANDER auf EINER
## Plattform, in den Zellen, die die Seite meldet. Jedes Stück steigt bei der Ankunft
## seines Lichts aus der Fläche und versinkt beim Kassieren wieder - reine ANZEIGE,
## gebucht ist längst.
var payout_bodies: Dictionary = {}
## Wo jeder von ihnen sitzt (Zellen-Index -> Weltpunkt auf dem Glas).
var _payout_seats: Dictionary = {}
## EINE Sektion mit EINEM Platz in der Löcherliste - eine Plattform, ein Loch.
var payout_shaft: LiftShaftView = null
## Ihre Tiefe, einmal am tiefsten Stück genommen: ein Neuschnitt mitten in der Reihe
## setzte die schon stehende Ware zurück.
var _payout_depth := 0.0
## Die zurückgehaltenen Gewinn-Pakete: ihre Kassette steigt erst NACH dem Kassieren.
var _payout_packs: Array[int] = []
## Ebenso die gewonnenen Würfel: ihr Körper steigt erst nach dem Kassieren im Fach.
var _payout_dice: Array[DieDefinition] = []
## Was beim Kassieren noch als Licht an sein Ziel reist: je Wette {bet, money, energy}.
var _payout_claims: Array[Dictionary] = []
## Die Körper, die gerade VERSINKEN - freigegeben am Ende ihres Band-Schritts, und vom
## EINEN Aufräum-Pfad, falls er sie dort überholt.
var _payout_leaving: Array = []
## Laufende Nummer der Ablage - nur die jüngste räumt sie ab.
var _payout_gen := 0

## Der SCHWARZMARKT als Bauteil (seit 2026-11-26): Gehäuse und drei Schubfächer, dazu
## der Inhalt seines INFO-DISPLAYS.
var secret_body: SecretShopBody
var secret_info: SecretShopInfoView
## Das Fach, dessen Ware gerade gebucht wird (-1 = keins), und wo ihr Licht startet.
var _secret_buying := -1
var _secret_depart_px := Vector2(-1, -1)
## Der nächste Abgleich stellt hart (Laufwechsel); der zuletzt gesehene Neuwurf-Stand.
var _secret_hard := true
var _secret_rolls_seen := 0
## Welches Fach das INFO-DISPLAY zeigt und bis wann es ohne Zeiger verweilt.
var _secret_info_bay := -1
var _secret_info_until := 0.0
const SECRET_INFO_LINGER := 0.5

## Das AUSGABEFACH: die offene Schale rechts der Werkbank, in der die gekauften
## Würfel liegen, bis der Spieler ihren Platz im Vorrat wählt. Sie steht IMMER -
## pending_dice sind Lauf-Zustand und überdauern Besuche und Runden.
var ausgabefach: AusgabefachView

## Der laufende TAUSCH: der Pool-Eintrag, dessen Sitz LEER bleibt, bis der alte
## Würfel unten hinaus ist (der Eintrag selbst trägt schon den neuen Inhalt -
## become überschreibt IN der Instanz), die beiden fahrenden Körper und die
## Generations-Marke, an der jeder Abbruch hängt.
var _exchange_hidden: DieDefinition = null
var _exchange_body: Node3D = null
var _exchange_ghost: Node3D = null
var _exchange_gen := 0

## Die Kassette, die der Zeiger gerade aus der Grube zieht (0 = keine).
var _hovered_pack_uid := 0

## Zieh-Geste an einem schwebenden Würfel: der gegriffene, und ob der Zeiger
## seither einen Weg zurückgelegt hat (dann war es keine Wahl mehr).
var grabbed_stage: FloatingDie
var grab_start := Vector2.ZERO
var grab_moved := false

## Der herangeholte Würfel der INSPEKTION (null = keiner) und die Kamera-Lage, aus
## der heraus zugegriffen wurde - dorthin geht es beim Verlassen zurück.
var focused_stage: FloatingDie
var _die_focus_home: Dictionary = {}

var phase: Phase = Phase.IDLE
var has_rolled_current_hand: bool = false
## Punkte der laufenden Runde: steht in GameRun.round_points (dort bucht advance_round sie).
var hand_total: int:
	get:
		return run.round_points if run != null else 0
	set(value):
		if run != null:
			run.round_points = value

var displayed_points: int = 0  # läuft hand_total animiert hinterher
var points_tween: Tween

## Der persistente Zustand des Spiellaufs (siehe GameRun) - bei jedem Neustart
## frisch erzeugt und an Shop/Gravur-Station gereicht.
var run: GameRun

var hands_taken_this_round: int = 0
var chimney_sweep_used_this_round: bool = false
var phoenix_used_this_round: bool = false
## Ankerklausel: ihr Freischuss gilt je Runde einmal (wie der Schornsteinfeger).
var anchor_clause_used_this_round: bool = false

var round_pool_kinds: Array[DieDefinition] = []  # feste Zieh-Reihenfolge der Runde
## Kurzarbeit: die vom Stapel-Ende gestrichenen Würfel - sie kehren erst mit dem Rundenende zurück.
var next_draw_index: int = 0
## Das Nachschub-Tray materialisiert erst beim ersten Grubenzoom einer Runde;
## davor liegen ALLE Würfel im großen Dice-Tray. Reset je Rundenbeginn.
var queue_activated: bool = false
var active_kinds: Array[DieDefinition] = []  # aktuell den 6 Slots zugewiesen

var last_throw_was_reroll: bool = false
## Slots des LETZTEN Wurfs - die Fumble-Umrisse blinken nur bei diesen.
var last_thrown_slots: Array[int] = []
var pre_reroll_values: Array[int] = []  # Werte VOR dem Neu-Würfeln (Farkle-Vergleich)
var pre_reroll_materials: Array[String] = []
var pre_reroll_essences: Dictionary = {}  # Essenzen VOR dem Neu-Würfeln
var pre_reroll_runes: Dictionary = {}  # Runen der oberen Seiten VOR dem Neu-Würfeln
var pre_reroll_essence_links: Dictionary = {}  # Röntgen-Glieder VOR dem Neu-Würfeln
var pre_reroll_levels: Dictionary = {}  # Material-Zustände VOR dem Neu-Würfeln
var pre_reroll_phosphor: Dictionary = {}  # Phosphor-Speicher VOR dem Neu-Würfeln
var pre_reroll_phosphor_mult: Dictionary = {}  # dito für den Mult-Speicher
var pre_reroll_order: Array[int] = []  # angesagte Reihenfolge VOR dem Neu-Würfeln
var pre_reroll_first_scoring: Dictionary = {}  # Erstwertungs-Marken VOR dem Neu-Würfeln
var _part_energy_shown := 0
## Vom Spieler gelegte Zählreihenfolge der liegenden Würfel (Slot-Indizes).
## Jeder Wurf setzt sie auf die kanonische Reihe zurück; Ziehen permutiert sie,
## und die Reihe in der Grube wird DARAUS gerendert - nie umgekehrt.
var player_order: Array[int] = []

# Zustand der Effektkatalog-Charms (ctx-Schlüssel siehe CharmEffects):
var rerolls_this_hand: int = 0  # Anker
var taken_dice_this_round: int = 0  # nur Statistik/Report (Nebenwetten)
var pendulum_acc: int = 0  # Pendel: akkumulierter Mult, überlebt Runden (+2/Neuwurf, -1/genommen)
var full_reroll_stacks: int = 0  # Roter Knopf
var _pendulum_shown: int = 0  # zuletzt angezeigter Pendel-Mult (Schwung-Animation)
var momentum_streak: int = 0  # Schwungrad
var first_hand_after_farkle: bool = false  # Galgenhumor
var recycling_used_this_round: bool = false
var round_block_sizes: Array[int] = []  # je Block der Runde seine Würfelzahl
var next_block: int = 0
var patchwork_used_this_hand := false
var _pit_option_cache: Array[Dictionary] = []
var _combo_options_live := false
var smother_used_this_hand := false
var discarded_this_round: Array[DieDefinition] = []  # Phönixfeder
## Die Seite, mit der jeder abgelegte Würfel abgelegt wurde - parallel zur Ablage
## und ihre einzige Wahrheit: das Tray zeigt sie, Fuchsfeuer zählt ihre Augen.
var discarded_faces_this_round: Array[int] = []
var hand_note: String = ""  # transiente Meldung (z.B. Farkle)

# Rundenbilanz für die Nebenwetten-Auswertung (je Rundenbeginn zurückgesetzt).
## Platzhalter für "noch keine Hand genommen" (Vollgriff prüft das Minimum).
const NO_HAND_DICE := 99
var round_best_combo_rank: int = -1  # bester genommener Kombi-Rang (SideBet.combo_rank)
var round_best_hand_score: int = 0   # höchster Einzel-Hand-Score
var round_first_hand_score: int = 0  # Wertung der ERSTEN Hand (einmal gesetzt)
var round_farkled: bool = false
var round_combo_keys: Dictionary = {}   # genommene Kombi-Sorten (Set)
var round_combo_repeated: bool = false  # eine Sorte zweimal genommen
var round_high_hand: bool = false       # Hand aus 3+ Würfeln mit je 6+ Augen
var round_max_hand_dice: int = 0        # größte genommene Hand
var round_min_hand_dice: int = NO_HAND_DICE  # kleinste genommene Hand
## Wett-Fenster ist offen (nur vom Rundenbeginn bis zum ERSTEN Wurf platzierbar).
var betting_open: bool = false

var gameplay_ui_state_visible: bool = true  # false während Shop/GameOver
var is_pit_focused: bool = false

## Zuletzt im Würfelnetz gezeigter Würfel + Rest-Nachlauf (NET_LINGER_TIME) und
## Rest-Ausblendzeit (NET_FADE_TIME, läuft erst nach dem Nachlauf).
var _net_die_def: DieDefinition
var _net_linger := 0.0
var _net_fade := 0.0
## Seelen-Zeile des gezeigten Würfels - nur beim Wechsel gebaut (Essence.by_id
## legt den ganzen Katalog an, und _show_pit_net läuft je Frame).
## Glühen des Miasma für seine Augen-Pips - aus demselben Grund einmal geholt.
var _miasma_glow := Color(0, 0, 0, 0)
## Dasselbe für das Radon, dessen Bestrahlung ebenfalls Augen schiebt.
var _radon_glow := Color(0, 0, 0, 0)

var lineup_tween: Tween

## Goldlichter der laufenden Zähl-Animation (siehe _cleanup_take_animation).
var take_anim_glows: Array[Control] = []

## Leucht-Podeste unter den AUSGEWÄHLTEN Würfeln (Slot -> Display-Knoten) -
## folgen den Würfeln jeden Frame, nur während der Auswahlphase sichtbar.
var _select_glows: Dictionary = {}

var deck_shift_ghosts: Array[Node3D] = []  # temporäre Würfel der Aufrück-Animation
var deck_shift_tween: Tween

## Ziehen/Klicken auf der Energie-Hülle: Drücken = Würfeln, Halten = Rütteln,
## Ziehen ohne Wurf = Drehen.
var shell_drag_active := false
var shell_drag_start_pos: Vector2
var shell_is_dragging := false
var shell_throw_pending := false  # der Druck hat einen Wurf ausgelöst

var queue_window_size: int = 0  # belegte Slots im Warteschlangen-Tray

## Umsortieren im Warteschlangen-Tray per Ziehen.
var reorder_drag_index: int = -1
var reorder_drag_start_pos: Vector2
var reorder_is_dragging: bool = false
var reorder_ghost: Node3D

## Umlegen der Zählreihenfolge in der Grube: Druck merkt sich den Würfel, erst
## der Weg entscheidet zwischen Auswahl-Klick und Ziehen (EINFÜGE-Semantik - die
## anderen rücken auf, wie in Balatro).
## Umlegen im Pool-Tray (-1 = keine Geste). Auch hier entscheidet erst der Weg
## zwischen Klick (Station öffnen) und Ziehen (Plätze tauschen).
var tray_drag_index: int = -1
## Block-Tausch am Seitenband der Fassung: gegriffene Reihe und die unter dem Zeiger (-1 = keine).
var block_drag_row := -1
var block_drag_over := -1
var block_drag_start := Vector2.ZERO
var _block_posed := {}
var tray_drag_start_pos: Vector2
var tray_is_dragging: bool = false
var tray_drag_ghost: Node3D
var pit_drag_index: int = -1
var pit_drag_start_pos: Vector2
var pit_is_dragging: bool = false

## Der TAUSCH aus dem Ausgabefach (-1 = keine Geste): dieselbe Teilung wie im Tray -
## gezogen tauscht, getippt öffnet das Dossier des Neuzugangs.
var fach_drag_index: int = -1
var fach_drag_key: int = 0
var fach_drag_start_pos: Vector2
## Sein Platz in der Schale, gemerkt beim Anheben - danach hält die Schale ihn
## zurück und nennt ihn nicht mehr.
var fach_drag_home := Vector3.ZERO
var fach_is_dragging: bool = false
## Darf dieser Griff überhaupt tauschen? Einmal beim Drücken gefragt (Vorrat steht,
## Bearbeitungs-Fenster offen, das Tray ist die lokale Bühne); sonst bleibt nur das
## Dossier.
var fach_drag_swaps: bool = false
var fach_drag_ghost: Node3D

## Umsortieren der Tisch-Charms per Ziehen (gleiche Klick-oder-Drag-Logik).
var charm_drag_index: int = -1
## Die DISKETTEN-Körper außerhalb der Reihe: gekauft und unterwegs (Charm -> Körper, die
## Reihe übernimmt sie in set_charms), im Laden (Charm -> Körper), am Schwarzmarkt-Sitz,
## und die eine ausgeworfene samt ihrer Sektion.
var _incoming_charm_disks := {}
var _shop_charm_disks := {}
var _shop_charm_projectors: Array[CharmProjectorView] = []
## Charm -> Platz, Charms im Anflug, abgehende Körper und offene Schlitze des Blätterns.
var _shop_charm_seat := {}
var _shop_charm_arriving := {}
var _shop_charm_leaving: Array = []
var _shop_charm_slits: Array = []
## Der Schlitz eines Charm-Platzes (Welt-X ab Platzmitte) und die Takte des Tauschs.
const SHOP_SLIT := -2.2
const SHOP_DISK_TILT := 0.32
const SHOP_DISK_SINK := 0.3
## Der gekaufte Projektor des Schwarzmarkts auf dem Weg zum Port.
var _flying_projector: CharmReaderView
const PROJECTOR_CARRY_TIME := 0.7
const PROJECTOR_CARRY_PEAK := 6.0
var _charm_sinking: CharmDiskView
var _charm_shaft: LiftShaftView
## Ein Verkauf läßt das Geld am Laufwerk starten statt am Hub (INF = Hub).
var _money_comet_origin := Vector2.INF
var charm_drag_start_pos: Vector2
var charm_is_dragging: bool = false

## Startpositionen der 6 Spielwürfel vor dem ersten Wurf: der austarierte
## Fächer, um die Y-Achse gedreht, sodass er von der Energie-Hülle her kommt -
## Abstand zum Ursprung (und damit Wurfcharakter) bleibt exakt erhalten.
const DICE_START_POSITIONS: Array[Vector3] = [
	Vector3(6.5458, 17.095267, 7.7658),
	Vector3(3.2886, 17.095267, 6.7886),
	Vector3(0.0314, 17.095267, 5.8115),
	Vector3(-3.2258, 17.095267, 4.8343),
	Vector3(-6.4830, 17.095267, 3.8572),
	Vector3(-9.7402, 17.095267, 2.8800),
]

func _ready() -> void:
	# Die vier Runenzeichen EINMAL backen, bevor irgendein Würfel sie braucht -
	# sonst zahlt der erste beschriftete Würfel mitten im Spiel dafür. Hier kostet es
	# ~190 ms in einem Start, der ohnehin den ganzen Tisch aufbaut.
	RuneTextures.warm()
	_strip_table_rim()
	_setup_dice()
	_setup_table_screen()
	_setup_camera_targets()
	_setup_panels()
	_setup_settings_ui()
	_bake_deck_soon()

	_style_ui()
	_collect_combo_labels()
	_reset_game()
	# Der Tisch ist fertig gedeckt, die Runde läuft - der Spieler sieht davon
	# aber nur das Titel-HUD, bis er "Neues Spiel" drückt.
	_open_title(false, true)

## Blendet den Tisch-Korpus aus (siehe Konstante) - der Boden übernimmt.
func _strip_table_rim() -> void:
	for mesh_name: String in TABLE_HIDDEN_MESHES:
		var mi := $Room.find_child(mesh_name, true, false) as MeshInstance3D
		if mi != null:
			mi.visible = false

## Baut die 6 Spielwürfel samt Audio und Wandkontakt-Handlern.
func _setup_dice() -> void:
	# Der Heimat-Ort des Vorrats steht schon in der Szene - und die Werkbank-Ecke
	# samt Ausgabefach misst gleich an ihm, also gilt er ab hier.
	_pool_tray_home = pool_tray_view.global_position
	var roots: Array[Node3D] = []
	var bodies: Array[RigidBody3D] = []
	var face_displays: Array[DieFaceDisplay] = []
	for i in DICE_START_POSITIONS.size():
		var die := DieBuilder.build()
		$Dice.add_child(die)
		die.position = DICE_START_POSITIONS[i]
		# Tray-Größe, aber NUR Kollision + Optik skalieren, den RigidBody3D auf
		# Einheitsskala lassen: die Ruheerkennung liest die Körper-Basis per
		# Skalarprodukt gegen oben - mit skalierter Basis erreicht der Würfel
		# den Ausrichtungs-Schwellwert nie und käme nie zur Ruhe.
		var body: RigidBody3D = die.get_node("RigidBody3D")
		var die_scale := Vector3.ONE * DiceTrayView.DIE_SCALE
		(body.get_node("CollisionShape3D") as CollisionShape3D).scale = die_scale
		var faces: DieFaceDisplay = die.get_node("RigidBody3D/Faces")
		faces.scale = die_scale
		# Die Lache läuft bei jedem Würfel mit; hier endet sie zusätzlich an der
		# Grubenwand - sonst legte sie sich als Schleier über Ziel-Leiste und Filz.
		faces.set_pool_clip(DicePit.PIT_CENTER,
			Vector2(DicePit.PIT_HALF_X, DicePit.PIT_HALF_Z), DicePit.CORNER_RADIUS)
		ScreenReflection.mark_reflective(die)
		roots.append(die)
		bodies.append(body)
		face_displays.append(faces)
	dice = DiceController.new(roots, bodies, face_displays)
	dice.floor_y = DicePit.FLOOR_TOP
	for faces: DieFaceDisplay in face_displays:
		faces.pool_drop = DicePit.FLOOR_DROP

	dice_audio = DiceAudio.new()
	dice_audio.name = "DiceAudio"
	add_child(dice_audio)
	dice_audio.setup(bodies, dice)  # aktiviert auch contact_monitor der Würfel

	# DiceAudio hat die Kontaktmeldung schon eingeschaltet - hier hört ein
	# zweiter Handler mit und blitzt das getroffene Feldsegment auf.
	for body in bodies:
		body.body_entered.connect(_on_die_wall_contact.bind(body))

## Tisch-Display: ViewportTexture aufs "Screen"-Mesh. Fehlt das Mesh, läuft
## das Spiel einfach ohne Anzeige weiter.
## Wertungs-Klang hört nur während der Zeremonie zu - das Protokoll-Nachspiel bleibt stumm.
func _setup_score_audio() -> void:
	score_audio = ScoreAudio.new()
	score_audio.name = "ScoreAudio"
	add_child(score_audio)
	case_show = CaseShow.new()
	case_show.name = "CaseShow"
	add_child(case_show)
	_setup_luck_die()
	var scoring := func() -> bool: return phase == Phase.SCORING
	table_screen.pit_score_raised.connect(func(base_up: bool, mult_up: bool) -> void:
		if scoring.call(): score_audio.on_score_raised(base_up, mult_up))
	table_screen.pit_crit.connect(func() -> void:
		if scoring.call(): score_audio.on_crit())
	table_screen.pit_merge_started.connect(func() -> void:
		if scoring.call(): score_audio.on_merge_started())
	table_screen.pit_total_slammed.connect(func(clears_goal: bool) -> void:
		if scoring.call(): score_audio.on_total_slammed(clears_goal))
	table_screen.pit_total_raised.connect(func() -> void:
		if scoring.call(): score_audio.on_total_raised())

## Platzhalter-Klänge; jeder Knopf klickt von selbst, der Rest spielt an den Hook-Stellen.
func _setup_sfx_bank() -> void:
	sfx_bank = SfxBank.new()
	sfx_bank.name = "SfxBank"
	add_child(sfx_bank)

## Spielt einen Platz der Bank - still, solange sie nicht steht.
func _sfx(sfx: StringName, db := 0.0, pitch := 1.0) -> void:
	if sfx_bank != null:
		sfx_bank.play(sfx, db, pitch)

## Die Musik läuft durch; welche Schicht zu hören ist, sagt _sync_music je Bild.
func _setup_music() -> void:
	music_director = MusicDirector.new()
	music_director.name = "MusicDirector"
	add_child(music_director)
	music_director.apply_hard(_music_mood())

## Die Phasen-Zuordnung der Musik - set_mood ist idempotent und blendet selbst
## erst an der nächsten Taktgrenze, hier wird nur gefragt.
func _sync_music() -> void:
	if music_director == null:
		return
	music_director.set_mood(_music_mood())

func _music_mood() -> MusicDirector.Mood:
	if camera_rig != null and camera_rig.mode == CameraRig.Mode.TITLE:
		return MusicDirector.Mood.TITLE
	match phase:
		Phase.GAME_OVER:
			return MusicDirector.Mood.OVER
		Phase.SHOP:
			return MusicDirector.Mood.SHOP
		Phase.PAYOUT:
			return MusicDirector.Mood.PAYOUT
		Phase.SCORING:
			return MusicDirector.Mood.SCORE
		Phase.ROLLING, Phase.SHELL_ANIMATING:
			return MusicDirector.Mood.ROLL
	return MusicDirector.Mood.HUB

func _setup_table_screen() -> void:
	table_screen = TableScreen.new()
	table_screen.name = "TableScreen"
	add_child(table_screen)
	# Ohne SubViewportContainer meldet niemand dem Display, daß der Zeiger darin ist - ohne diese
	# Meldung erreicht ein weitergereichter Zeiger ohne gedrückte Taste kein Control (kein Hover).
	table_screen.notification(Node.NOTIFICATION_VP_MOUSE_ENTER)
	_setup_score_audio()
	_setup_sfx_bank()
	_setup_music()
	var screen_mesh := $Room.find_child("Screen", true, false) as MeshInstance3D
	if screen_mesh == null:
		push_warning("Tisch-Screen-Mesh nicht gefunden - Display bleibt aus (siehe TableScreen)")
		return

	# Spiegelung der Würfel auf dem Display-Glas (siehe ScreenReflection).
	screen_reflection = ScreenReflection.new()
	screen_reflection.name = "ScreenReflection"
	screen_reflection.main_camera = camera_rig
	add_child(screen_reflection)
	table_screen.attach_to(screen_mesh, screen_reflection)
	# JEDES Display-Fenster spiegelt - auch Trays samt Würfeln und die Hülle.
	for prop: Node in [pool_tray_view, queue_tray_view, dice_shell]:
		ScreenReflection.mark_reflective(prop)

	# Screen-Elemente an ihre Editor-Anker setzen; den Kombi-Cluster ERST
	# platzieren, DANN den Zoom einrichten (er liest das verschobene cluster_rect).
	var pit_corner_a := table_screen.world_to_pixel(Vector3(
		DicePit.PIT_CENTER.x + DicePit.PIT_HALF_X, 0.0,
		DicePit.PIT_CENTER.z - DicePit.PIT_HALF_Z))
	var pit_corner_b := table_screen.world_to_pixel(Vector3(
		DicePit.PIT_CENTER.x - DicePit.PIT_HALF_X, 0.0,
		DicePit.PIT_CENTER.z + DicePit.PIT_HALF_Z))
	var pit_rect := Rect2(pit_corner_a, Vector2.ZERO).expand(pit_corner_b)
	# Der Cluster steht so hoch wie die Grube rechts daneben.
	table_screen.place_combo_cluster(table_screen.world_to_pixel(combos_anchor.global_position), pit_rect)
	_setup_debug_parts()
	_setup_combo_chips()
	_setup_combos_zoom()
	var ppw := table_screen.pixels_per_world()
	# Der Wertungs-Bildschirm steht SCORE_PIT_GAP_WORLD über der Grube; die Anker
	# geben nur noch die Waagerechte vor.
	var score_cy := pit_rect.position.y - (SCORE_PIT_GAP_WORLD + PIT_SCORE_HEIGHT_WORLD * 0.5) * ppw
	var at_score_row := func(anchor: Marker3D) -> Vector2:
		return Vector2(table_screen.world_to_pixel(anchor.global_position).x, score_cy)
	table_screen.place_goal_bar(at_score_row.call(goal_bar_anchor))
	var score_size := Vector2(PIT_SCORE_WIDTH_WORLD * ppw, PIT_SCORE_HEIGHT_WORLD * ppw)
	table_screen.configure_pit_score(at_score_row.call(base_counter_anchor),
		at_score_row.call(mult_counter_anchor), score_size)
	# Zielbalken + Zähler zu EINEM Wertungs-Bildschirm rahmen, dann Zoom-Zone.
	table_screen.place_score_screen()
	_setup_score_zoom()
	table_screen.place_hub(
		table_screen.world_to_pixel(hub_anchor.global_position),
		Vector2(HUB_WIDTH_WORLD * ppw, HUB_HEIGHT_WORLD * ppw))
	_setup_hub_zoom()
	_refresh_hub_info()
	# Gruben-Fenster: der Rahmen zeichnet EXAKT die Kollisionslinie der
	# Energiewände nach (±PIT_HALF um die Grubenmitte, Eckenrundung der Wände).
	table_screen.place_pit_window(pit_rect, DicePit.CORNER_RADIUS * ppw)
	_setup_chip_frames(pit_rect)
	# Deal-Marken am oberen Grubenrand - die Spiegelung der Hub-Marken.
	var rail_cx := DicePit.PIT_CENTER.x + PIT_DEAL_RAIL_INSET_X
	var rail_cz := DicePit.PIT_CENTER.z + PIT_DEAL_RAIL_OFFSET_Z
	var rail_a := table_screen.world_to_pixel(Vector3(
		rail_cx + PIT_DEAL_RAIL_HALF_X, 0.0, rail_cz - PIT_DEAL_RAIL_HALF_Z))
	var rail_b := table_screen.world_to_pixel(Vector3(
		rail_cx - PIT_DEAL_RAIL_HALF_X, 0.0, rail_cz + PIT_DEAL_RAIL_HALF_Z))
	table_screen.place_pit_deal_rail(Rect2(rail_a, Vector2.ZERO).expand(rail_b))
	# LED-Leiste ERST jetzt verlegen: sie führt um die Grube herum, braucht also
	# deren endgültiges Rechteck.
	table_screen.link_hub_to_cluster()
	# Die Laufwerks-Reihe rückt so weit herab, daß die Vorderkante ihrer Disketten
	# SCORE_CHARM_GAP_WORLD über dem Wertungs-Bildschirm endet (Bild-unten = Welt -X).
	var front_px := table_screen.world_to_pixel(
		charm_row.to_global(Vector3(CharmRowView.front_edge_x(), 0.0, 0.0))).y
	var want_bottom := table_screen.score_rect.position.y - SCORE_CHARM_GAP_WORLD * ppw
	charm_row.position.x -= (want_bottom - front_px) / ppw
	_place_charm_readers()
	# Wertungs-Leisten: Grube (Datenbus), Kombis und Charm-Laufwerke münden in den Score.
	table_screen.link_score_strips()
	table_screen.take_action_button.pressed.connect(_on_take_button_pressed)
	table_screen.roll_action_button.pressed.connect(_on_throw_button_pressed)
	table_screen.bank_action_button.pressed.connect(_on_bank_button_pressed)
	table_screen.log_action_button.pressed.connect(_on_log_button_pressed)

	# Wett-Tresen LINKS in der Lücke NEBEN der Grube, das Chip-Tray rechts daneben
	# (Tausch, Spieler-Entscheid 2026-08-27); Unterkante bündig mit Grube und
	# Kombinationen-Fenster. Es IST die Knopf-Spalte und meldet seine Maße selbst
	# (SideBetPanel.preferred_units); der Zuschnitt wächst um WETTEN_ROOM, und
	# weil die Fenster-Einheit die eigene Breite ist, wachsen Plots, Löcher und
	# Schrift gemeinsam mit - breitere Gruben UND größerer Text aus einer Zahl.
	var pit_r := Rect2(table_screen.pit_window.position, table_screen.pit_window.size)
	var win_size := SideBetPanel.preferred_units() \
		* (table_screen.cluster_anchor_rect.size.x / 100.0) * WETTEN_ROOM
	# Nie höher als die Grube — der Tresen ist ihr Beiwerk, kein Turm.
	win_size.y = minf(win_size.y, pit_r.size.y)
	# Links neben jedem Wett-Chip steht sein Einsatz-Halter: der Tresen rückt um ihn
	# nach rechts, und alles rechts von ihm rückt mit.
	var holder_room := maxf((BetChipBody.reach() + BET_HOLDER_CLEAR_WORLD) * ppw
		- win_size.x * SideBetPanel.MARGIN_UNITS / SideBetPanel.UNIT_DIV, 0.0)
	var win_pos := Vector2(pit_r.end.x + TableScreen.PIT_SIDE_GAP + holder_room,
		pit_r.end.y - win_size.y)
	table_screen.place_side_bet_window(Rect2(win_pos, win_size))
	_setup_side_bets_zoom()
	# Wurf und Auszahlung hängen am Fenster (einmalig verdrahtet - es überlebt
	# Run-Wechsel, nur sein run wird neu gesetzt).
	table_screen.side_bet_window.bet_selected.connect(_on_side_bet_selected)
	table_screen.side_bet_window.bet_placed.connect(_on_side_bet_placed)

	# Das CHIP-TRAY RECHTS des Wett-Tresens, genau so groß wie er (Spieler-Entscheid
	# 2026-11-12); die frei gewordene Hälfte des alten Schatzes bleibt frei.
	var side_r := Rect2(table_screen.side_bet_window.position, table_screen.side_bet_window.size)
	var t_rect := TreasureChestView.placed_beside(side_r, TableScreen.LAYOUT_SIZE.x * STATION_GAP_SHARE)
	table_screen.place_treasure_window(t_rect)
	var tray_pit := table_screen.tray_pit_rect()
	var pit_a := table_screen.pixel_to_world(tray_pit.position)
	var pit_b := table_screen.pixel_to_world(tray_pit.end)
	var pit_mid := (pit_a + pit_b) * 0.5
	chip_tray.wall_skin = PIT_SKIN
	chip_tray.setup(Vector3(pit_mid.x, 0.0, pit_mid.z),
		Vector2(absf(pit_a.x - pit_b.x), absf(pit_a.z - pit_b.z)) * 0.5)
	chip_tray.seat_hard(ChipTrayView.belegung(_shown_money))
	_setup_chip_dress(t_rect)
	if not chip_tray.chip_entered.is_connected(_on_tray_chip_entered):
		chip_tray.chip_entered.connect(_on_tray_chip_entered)
		chip_tray.chip_left.connect(_on_tray_chip_left)
	# Die GLÜCKS-STATION eine Fuge rechts neben dem Tray; Klickzone und Station CHIPS rahmen beide.
	var luck_rect := LuckStationView.placed_beside(t_rect, TableScreen.LAYOUT_SIZE.x * STATION_GAP_SHARE,
		_luck_station_limit_x(t_rect))
	table_screen.place_luck_station(luck_rect)
	_setup_luck_station_body()
	var chips_rect := t_rect.merge(luck_rect) if luck_rect.size.x > 0.0 else t_rect
	# Die AKKU-BANK eine Fuge rechts neben der Glücks-Station, so groß wie sie.
	var bank_from := luck_rect if luck_rect.size.x > 0.0 else t_rect
	_energy_bank_px = LuckStationView.placed_beside(t_rect, TableScreen.LAYOUT_SIZE.x * STATION_GAP_SHARE,
		_luck_station_limit_x(t_rect))
	_energy_bank_px.position.x = bank_from.end.x + TableScreen.LAYOUT_SIZE.x * STATION_GAP_SHARE
	_energy_bank_px.size.x = minf(_energy_bank_px.size.x,
		_luck_station_limit_x(t_rect) - _energy_bank_px.position.x)
	if _energy_bank_px.size.x > 0.0:
		chips_rect = chips_rect.merge(_energy_bank_px)
	# Klickzone zum Heranzoomen ans Tray (Fußabdruck der Fassung).
	var tr_a := table_screen.pixel_to_world(chips_rect.position)
	var tr_b := table_screen.pixel_to_world(chips_rect.end)
	var tr_mid := (tr_a + tr_b) * 0.5
	camera_rig.configure_chips_target(Vector3(tr_mid.x, 1.5, tr_mid.z),
		Vector2(absf(tr_a.z - tr_b.z), absf(tr_a.x - tr_b.x)) * 0.5)
	chips_click_zone = _add_click_zone("ChipsClickZone",
		Vector3(tr_mid.x, 0.0, tr_mid.z),
		Vector3(absf(tr_a.x - tr_b.x), 4.0, absf(tr_a.z - tr_b.z)))
	table_screen.place_energy_bank(_energy_bank_px)
	table_screen.link_hub_to_treasure()
	_setup_energy_bank(_energy_bank_px)

	# Fumble-Automaten: linker Zwilling des Hubs - Spalte des Kombi-Clusters (gleiche
	# Rinne zum Hub), Ober- und Unterkante bündig mit dem Hub. Die Ablage ist zum
	# Pool-Tray gewandert, die linke Spalte also frei. Sichtbar erst ab Freischaltung.
	var hub_r := Rect2(table_screen.hub.position, table_screen.hub.size)
	# Die volle Spalte: der Schwarzmarkt-Anker; das Fenster selbst ist kürzer.
	var slots_column_rect := Rect2(
		Vector2(table_screen.cluster_anchor_rect.position.x, hub_r.position.y),
		Vector2(table_screen.cluster_anchor_rect.size.x, hub_r.size.y - SLOTS_BOTTOM_INSET_WORLD * ppw))
	var slots_rect := Rect2(slots_column_rect.position,
		Vector2(slots_column_rect.size.x, slots_column_rect.size.y * SLOTS_HEIGHT_SHARE))
	# Die Automaten stehen seit 2026-11-26 nicht auf dem Tisch (ihr Code bleibt): auf ihrem
	# Grundriß steht der SCHWARZMARKT als Bauteil, links und oben bündig, in Welt-Maßen.
	var secret_rect := Rect2(slots_rect.position, SecretShopView.UNITS * ppw)
	table_screen.place_secret_shop_window(secret_rect)
	secret_shop_click_zone = _screen_zoom_zone("SecretShopClickZone", secret_rect,
		camera_rig.configure_secret_shop_target)
	camera_rig.configure_secret_shop_target(table_screen.pixel_to_world(secret_rect.get_center()),
		secret_rect.size / ppw * 0.5)
	_setup_secret_body()
	_place_labor(secret_rect, hub_r, ppw)

	# Werkstatt: unter dem Pool, linksbündig mit ihm; rechts von Pool und Schale der
	# Podest-Platz und die Öffnungs-Fläche. Alle Kanten leiten sich aus den echten
	# Pool-Slot-Positionen ab.
	var pool_bounds := Rect2()
	var first_pool_slot := true
	for i in pool_tray_view.slot_roots.size():
		var seat := pool_tray_view.slot_home_position(i)
		var slot_px := table_screen.world_to_pixel(seat)
		pool_bounds = Rect2(slot_px, Vector2.ZERO) if first_pool_slot else pool_bounds.expand(slot_px)
		first_pool_slot = false
	# Slot-Mitten -> Außenkante, ringsum: je eine halbe Spaltenbreite Saum.
	var slot_half := DiceTrayView.SPACING.y * ppw * 0.5
	pool_bounds = pool_bounds.grow(slot_half)
	_pool_seam_px = slot_half  # dieselbe Naht trennt den Streifen von der Reihe

	# Rechts am Pool die GLEICHUNG samt Podest, die Schale rechts neben ERGEBNIS.
	_pool_row_px = pool_bounds
	var corner := _place_workshop_strip()
	_place_pit_net_field()
	_place_ausgabefach()
	_setup_deck_glass()
	_setup_screen_spill_lights(corner)

## Netz-Feld der Grube über der Erklärleiste: seine Zellen sind so groß wie die der
## Die-Views der Werkstatt; die Aktions-Knöpfe flankieren es.
func _place_pit_net_field() -> void:
	var hint_cx := DicePit.PIT_CENTER.x - PIT_HINT_INSET_X
	var hint_a := table_screen.world_to_pixel(Vector3(
		hint_cx + PIT_HINT_HALF_X, 0.0, DicePit.PIT_CENTER.z - PIT_HINT_HALF_Z))
	var hint_b := table_screen.world_to_pixel(Vector3(
		hint_cx - PIT_HINT_HALF_X, 0.0, DicePit.PIT_CENTER.z + PIT_HINT_HALF_Z))
	var hint := Rect2(hint_a, Vector2.ZERO).expand(hint_b)
	table_screen.place_pit_net_hint(hint)
	var cell := table_screen.workshop_window.podium_cell()
	var size := DieNetView.net_size(cell) + Vector2.ONE * cell * PIT_NET_PAD_CELLS * 2.0
	var bottom := hint.position.y - PIT_NET_HINT_GAP * table_screen.pixels_per_world()
	var cz := table_screen.world_to_pixel(DicePit.PIT_CENTER).x
	var field := Rect2(Vector2(cz - size.x * 0.5, bottom - size.y), size)
	table_screen.place_pit_info_bar(field, cell)
	table_screen.place_pit_actions(field)

## Das Deck wird EINMAL gebacken, sobald alle Fenster und Adern stehen. Die ganze Port-Leiste
## samt dem Weg zur Wertung bleibt frei: dort wachsen Projektoren und ihre Adern nach.
func _bake_deck_soon() -> void:
	if table_screen == null:
		return
	for i in 3:
		await get_tree().process_frame
	var reserved: Array[Rect2] = []
	if charm_row != null and not table_screen.charm_reader_rects.is_empty():
		var row := table_screen.charm_reader_rects[0]
		for rect in table_screen.charm_reader_rects:
			row = row.merge(rect)
		for port: int in [0, CharmRowView.PORT_COUNT - 1]:
			var at := table_screen.world_to_pixel(charm_row.to_global(CharmRowView.port_position(port)))
			row = row.expand(Vector2(at.x - row.size.y * 0.5, row.position.y))
			row = row.expand(Vector2(at.x + row.size.y * 0.5, row.end.y))
		reserved.append(row.expand(Vector2(row.position.x, table_screen.score_rect.position.y)))
	table_screen.bake_deck([["POOL", _pool_feeder_px(), PcbDeckView.KIND_POOL],
		["GLEICHUNG", _equation_px]], reserved)

## Loch samt Fassung des Ladestreifens in Display-Pixeln - unter ihr druckt das Deck nichts.
func _pool_feeder_px() -> Rect2:
	var field := _pool_field()
	if field.is_empty():
		return _pool_row_px
	var at: Vector3 = field["at"]
	var foot := PoolFeederFrame.footprint(field["half"])
	var a := table_screen.world_to_pixel(at + Vector3(foot.position.x, 0.0, foot.position.y))
	var b := table_screen.world_to_pixel(at + Vector3(foot.end.x, 0.0, foot.end.y))
	return Rect2(a, Vector2.ZERO).expand(b)

## Die POOL-REIHE in Display-Pixeln - das Höhen- und Ortsbudget des Streifens.
## Gemessen in _setup_panels, gemerkt, damit eine Neuplatzierung nicht neu messen
## muss (der Pool steht fest, die Reihe wächst).
var _pool_row_px := Rect2()
## Die NAHT, um die die Pool-Reihe gewachsen ist (halbe Slot-Teilung) - dieselbe
## trennt den Streifen von der Pool-Unterkante. EIN Maß, kein Streuwert.
var _pool_seam_px := 0.0
## Das Rechteck des INFO-SCHIRMS in Display-Pixeln (leer = noch nicht gestellt).
var _info_rect := Rect2()
## Der PODEST-Platz (Platte samt Die-View) in Display-Pixeln.
var _podium_place_px := Rect2()
## Die GLEICHUNG (Vorschau, Prägen, Info, Podest-Spalte) in Display-Pixeln.
var _equation_px := Rect2()
## Die VORSCHAU rechts am Pool (Display-Pixel) - eine Fuge rechts davon beginnt die
## Öffnungs-Zone.
var _preview_px := Rect2()
## Der PRÄGE-Sitz (Display-Pixel) - rechts daneben steht die Schale.
var _stamp_px := Rect2()
## Wo die Öffnungs-Zone endet (Display-y): zwischen Podest-Die-View und "+".
var _zone_bottom_px := 0.0
## Der Schacht des AUSKUNFT-DISPLAYS unter der Zone, darin Display und Tasten (Display-px).
var _lift_px := Rect2()
var _auslage_info_px := Rect2()
var _auslage_keys_px := Rect2()

## Der EINE Schreiber der WERKSTATT: die Kette (WorkshopView.drum_layout) unter und neben
## dem Pool, Fenster, Info-Schirm, Gruben, Klickzone und die beiden Kamera-Rahmen. Das
## Magazin endet mit seinen Gruben auf der Hub-Unterkante. Idempotent. Gibt die Ecke
## zurück, an der das Spill-Licht misst.
func _place_workshop_strip() -> Rect2:
	var workshop: WorkshopView = table_screen.workshop_window
	var u := _workshop_unit()
	var card := PackDrawerView.lie_cell(_data_cell_apparent_px())
	var hub_bottom := table_screen.hub.position.y + table_screen.hub.size.y
	var frame := WorkshopView.drum_layout(_pool_row_px, card, _die_face_px(), u, hub_bottom,
		_world_len_px(DieViewDress.COLLAR_OUT + LiftShaftView.WALL))
	_lift_px = frame["lift"]
	_auslage_info_px = frame["auslage_info"]
	_auslage_keys_px = frame["auslage_keys"]
	_podium_place_px = frame["podium"]
	_equation_px = frame["equation"]
	_preview_px = frame["preview"]
	_stamp_px = frame["stamp"]
	_zone_bottom_px = frame["zone_bottom"]
	var bounds: Rect2 = frame["bounds"]
	if workshop != null:
		# Die Maße ZUERST: das Fenster legt seine Kette damit aus.
		workshop.unit_px = u
		workshop.data_cell_px = _data_cell_apparent_px()
		workshop.die_face_px = _die_face_px()
		workshop.drum_frame = frame
	table_screen.place_workshop_window(bounds)
	_info_rect = frame["info"]
	table_screen.place_workshop_info_window(_info_rect, u)
	_sync_info_shown()
	_workshop_quiet.clear()
	for part: String in ["preview", "info", "upgrades", "podium_stage", "podium_net"]:
		_workshop_quiet.append((frame[part] as Rect2).grow(u))
	_sync_deck_quiet()
	var bench_rect := workshop.bench_rect() if workshop != null else bounds
	# Die Gruben des Magazins enden auf der Hub-Unterkante, Fassung und Lichtleisten
	# darunter bleiben auf der Anzeige (Spieler-Entscheid).
	var pits_end := 0.0
	for column: Rect2 in frame["columns"]:
		pits_end = maxf(pits_end, column.end.y)
	if pits_end > hub_bottom + 0.5:
		push_warning("Magazin-Gruben reichen unter den Hub: %.1f gegen %.1f px"
			% [pits_end, hub_bottom])
	if (frame["shelf"] as Rect2).end.y > float(TableScreen.RESOLUTION.y):
		push_warning("Magazin reicht über den Displayrand: %.1f px"
			% (frame["shelf"] as Rect2).end.y)
	if bench_rect.end.x > float(TableScreen.RESOLUTION.x) - WORKSHOP_RIGHT_MARGIN:
		push_warning("Werkstatt reicht über die Anzeige: %.1f px" % bench_rect.end.x)
	if workshop != null:
		_sync_pack_pit(workshop)
		_sync_drum_pit(workshop)
		_sync_chamber(workshop)
	_free_own_child("WorkshopClickZone")  # eine Neuplatzierung ersetzt sie
	var hits: Array[Rect2] = workshop.hit_rects() if workshop != null \
		else [bench_rect] as Array[Rect2]
	workshop_click_zone = _screen_zoom_zone("WorkshopClickZone", hits[0],
		camera_rig.configure_workshop_target)
	for i in range(1, hits.size()):
		if hits[i].size.x > 0.0 and hits[i].size.y > 0.0:
			_add_zone_shape(workshop_click_zone, hits[i])
	# Die Weitsicht rahmt Werkstatt und Gleichungs-Zeile samt Schale. Die Nahsicht rahmt
	# die Werkstatt allein, oben dazu den Kopfraum einer gegriffenen Karte.
	var seam := _pool_seam_px
	var station := bench_rect
	if _equation_px.size.x > 0.0 and _equation_px.size.y > 0.0:
		station = station.merge(_equation_px).merge(_fach_spot_px())
	if station.end.x > float(TableScreen.RESOLUTION.x):
		push_warning("Werkstatt-Station reicht über die Anzeige: %.1f px" % station.end.x)
	var corner := station.grow_individual(seam * 0.5, seam * 0.5, seam * 0.5, seam * 0.5)
	camera_rig.configure_workshop_target(table_screen.pixel_to_world(corner.get_center()),
		_world_half(corner), DiceTrayView.FLOAT_HEIGHT
		+ DiceTrayView.DIE_SCALE * DieBuilder.HALF_EXTENT)
	workshop_close_rect = bench_rect
	var close_frame := bench_rect.grow_individual(seam, seam + _lifted_card_head_px(), seam,
		seam)
	camera_rig.configure_workshop_close_target(
		table_screen.pixel_to_world(close_frame.get_center()), _world_half(close_frame))
	return bench_rect.grow(seam)

## Die ruhigen Felder der Werkstatt (Display-Pixel, gemeldet von _place_workshop_strip).
var _workshop_quiet: Array[Rect2] = []

## Der EINE Schreiber der ruhigen Deck-Felder der Werkstatt: was unter der offenen Zone
## liegt, meldet er nicht - sonst stünde sein Umriß unter der Auswahl.
func _sync_deck_quiet() -> void:
	if table_screen == null:
		return
	var quiet: Array[Rect2] = []
	for rect in _workshop_quiet:
		if _zone_picture_open and rect.intersects(_opening_rect):
			continue
		quiet.append(rect)
	table_screen.set_deck_quiet_rects(quiet)

## Der INFO-SCHIRM ist während einer Paket-Öffnung fort - die Auswahl hat ihre eigene
## Auskunft.
func _sync_info_shown() -> void:
	var info: WorkshopInfoView = table_screen.workshop_info_window if table_screen != null \
		else null
	if info != null and is_instance_valid(info):
		info.visible = _info_rect.size.x > 0.0 and _info_rect.size.y > 0.0 \
			and not _zone_picture_open

## Der Platz der SCHALE in Display-Pixeln, gerechnet (auch bevor sie steht): eine Fuge
## rechts neben PRÄGEN, oben bündig mit dem Pool.
func _fach_spot_px() -> Rect2:
	if _stamp_px.size.x <= 0.0 or table_screen == null:
		return Rect2()
	var side := _world_len_px(AusgabefachView.HALF_Z * 2.0)
	return Rect2(Vector2(_stamp_px.end.x + _workshop_unit() * WorkshopView.STREET_GAP,
		_pool_row_px.position.y), Vector2(side, side))

## Die halbe Welt-Ausdehnung eines Kamera-Rahmens (x quer = Welt-Z, y = Welt-X).
func _world_half(rect: Rect2) -> Vector2:
	var a := table_screen.pixel_to_world(rect.position)
	var b := table_screen.pixel_to_world(rect.end)
	return Vector2(absf(a.z - b.z), absf(a.x - b.x)) * 0.5

## Ein ZUG rollt eine Magazin-Spalte: ihr Fach folgt dem Zeiger (Display-px in Welt-X,
## Bild-unten = -X); der Sitz-Schreiber hält derweil still.
func _on_shelf_scrolling(column: int, offset_px: float) -> void:
	if shelf_stack == null or not is_instance_valid(shelf_stack):
		return
	shelf_stack.drag_scroll(column, _display_dy_to_world(offset_px))

## Losgelassen: der Roll-Stand ist gebucht, das Fach rastet ein - und danach gleicht
## der Sitz-Schreiber EINMAL ab (die Karten stehen dann schon auf ihren Plätzen).
func _on_shelf_scroll_snapped(column: int, from_px: float, to_px: float) -> void:
	if shelf_stack == null or not is_instance_valid(shelf_stack):
		return
	var launched := run
	shelf_stack.snap_scroll(column, _display_dy_to_world(from_px),
		_display_dy_to_world(to_px), func() -> void:
			if run == launched and table_screen != null:
				_sfx(&"shelf_snap")
				_sync_data_cells())

## Ein senkrechter Weg in Display-Pixeln als Welt-X.
func _display_dy_to_world(dy: float) -> float:
	if table_screen == null:
		return 0.0
	return table_screen.pixel_to_world(Vector2(0.0, dy)).x \
		- table_screen.pixel_to_world(Vector2.ZERO).x

## Solange ein Zug über das Magazin rollt, bekommt das Fenster JEDE Bewegung und
## das Loslassen - auch jenseits seines Rechtecks, sonst bliebe der Zug hängen.
func _forward_shelf_drag_mouse(event: InputEventMouse, pixel: Vector2) -> bool:
	var workshop: WorkshopView = table_screen.workshop_window if table_screen != null else null
	if workshop == null or not is_instance_valid(workshop) or not workshop.shelf_dragging():
		return false
	var at := pixel if pixel.x >= 0.0 else last_screen_pixel
	if at.x < 0.0:
		return false
	var forwarded := event.duplicate() as InputEventMouse
	forwarded.position = at
	forwarded.global_position = at
	if forwarded is InputEventMouseMotion:
		forwarded.relative = (at - last_screen_pixel) if last_screen_pixel.x >= 0.0 \
			else Vector2.ZERO
	last_screen_pixel = at
	table_screen.push_input(forwarded)
	return true

## Wie weit eine Magazin-Karte über das Glas hinausragt, in Display-Pixeln: seit dem
## PATERNOSTER liegt sie IN der Grube, also ist das allein ihr GRIFF-Hub (der Hover
## ist die eine erlaubte Ausnahme von der Kante). Der Nahblick schaut gerade nach
## unten, also ist das genau der Kopfraum, den sein Rahmen oben braucht.
func _lifted_card_head_px() -> float:
	if table_screen == null:
		return 0.0
	var over := DataCellView.lying_over(PackDrawerView.CASSETTE_SCALE) \
		+ ShelfStackView.PROUD + ShelfStackView.HOVER_PROUD
	var origin := table_screen.world_to_pixel(Vector3.ZERO)
	return absf(table_screen.world_to_pixel(Vector3(over, 0.0, 0.0)).y - origin.y)

## Die Maßeinheit u der Werkstatt: sie folgt der WÜRFELFLÄCHE (WELLE X).
func _workshop_unit() -> float:
	return WorkshopView.unit_for(_die_face_px())

## Die FLÄCHE eines Würfels in Display-Pixeln, im Spielmaß und in derselben
## Projektion wie die Kartenmaße: das Zellmaß der Werkstatt-Netze (WELLE S).
func _die_face_px() -> float:
	if table_screen == null:
		return 0.0
	var origin := table_screen.world_to_pixel(Vector3.ZERO)
	return absf(table_screen.world_to_pixel(Vector3(0.0, 0.0,
		DieBuilder.FACE_SIZE * DiceTrayView.DIE_SCALE)).x - origin.x)

## Je großem Fenster ein Spill-Licht in dessen Farbwelt; die Werkbank-Ecke
## bekommt EIN gemeinsames Licht (ihre Fenster teilen sich den Zoom sowieso).
func _setup_screen_spill_lights(workshop_corner: Rect2) -> void:
	var cyan: Color = TableScreen.FRAME_COLOR
	var gold := Color("#ffd36a")
	_add_spill_light("PitSpill",
		Rect2(table_screen.pit_window.position, table_screen.pit_window.size), cyan)
	# Kombi-Cluster heller: dort stehen echte 3D-Chips, die ohne Licht schwarz
	# blieben (die anderen Fenster beleuchten nur flaches Glas).
	_add_spill_light("ClusterSpill", table_screen.cluster_rect, Color("#ffd9f0"), CLUSTER_SPILL_FACTOR)
	_add_spill_light("ScoreSpill", table_screen.score_rect, cyan)
	_add_spill_light("HubSpill",
		Rect2(table_screen.hub.position, table_screen.hub.size), cyan)
	_add_spill_light("SideBetSpill", Rect2(table_screen.side_bet_window.position,
		table_screen.side_bet_window.size), gold)
	_add_spill_light("TreasureSpill", Rect2(table_screen.treasure_window.position,
		table_screen.treasure_window.size), gold)
	_add_spill_light("WorkshopSpill", workshop_corner, gold)

## Ein Fenster-Spill-Licht: mittig über dem Pixel-Rechteck, Höhe/Reichweite aus
## dessen Weltmaß - große Fenster strahlen weiter, schmale bleiben eng.
func _add_spill_light(light_name: String, rect_px: Rect2, tint: Color, energy_factor := 1.0) -> void:
	var a := table_screen.pixel_to_world(rect_px.position)
	var b := table_screen.pixel_to_world(rect_px.end)
	var half := Vector2(absf(a.x - b.x), absf(a.z - b.z)) * 0.5
	var height := clampf(minf(half.x, half.y) * SPILL_HEIGHT_FACTOR,
		SPILL_HEIGHT_MIN, SPILL_HEIGHT_MAX)
	_free_own_child(light_name)  # EIN Licht je Name: eine Neuplatzierung ersetzt es
	var light := OmniLight3D.new()
	light.name = light_name
	light.position = Vector3((a.x + b.x) * 0.5, height, (a.z + b.z) * 0.5)
	light.light_color = tint
	light.light_energy = SPILL_ENERGY * energy_factor
	light.omni_range = maxf(half.x, half.y) * SPILL_RANGE_FACTOR + height
	light.omni_attenuation = SPILL_ATTENUATION
	light.shadow_enabled = false
	add_child(light)

## Ein eigenes Kind gleichen Namens abräumen - für die Module, die eine
## Neuplatzierung des Streifens ERSETZT (Klickzone, Spill-Licht).
func _free_own_child(child_name: String) -> void:
	var known := get_node_or_null(NodePath(child_name))
	if known != null:
		remove_child(known)
		known.queue_free()

## Kamera-Zoomziele aus den echten Positionen ableiten, damit Editor-
## Verschiebungen den Zoom automatisch mitnehmen.
func _setup_camera_targets() -> void:
	# Das Nachschub-Tray lebt fest VOR der Grube (materialisiert erst beim
	# ersten Grubenzoom einer Runde, siehe _activate_queue).
	queue_tray_view.position = QUEUE_TRAY_PIT_POSITION

	_pool_tray_home = pool_tray_view.global_position
	# Die POOL-Station rahmt Vorrat UND Pit - sie stehen auf demselben Platz.
	camera_rig.configure_tray_targets(_pool_tray_home)
	# Grubenziel auf Tisch-Screen-Höhe (0), etwas Richtung Charms (+X = oben)
	# verschoben, damit die Charm-Konsolen mit im Blick sind.
	camera_rig.configure_pit_target(Vector3(DicePit.PIT_CENTER.x + PIT_ZOOM_UP, 0.0,
		DicePit.PIT_CENTER.z))
	_setup_charms_zoom()
	_setup_house_bank()
	_setup_jukebox()
	_setup_glide_bounds()

## Die BANK des Hauses im linken Band: Station und Klickzone aus ihrem Tablett.
func _setup_house_bank() -> void:
	house_bank = get_tree().root.find_child("Bank", true, false) as TableBankView
	if house_bank == null:
		return
	var frame := TableBankView.frame_rect()
	var mid := house_bank.to_global(Vector3(frame.get_center().x, 0.0, frame.get_center().y))
	var library := TableBankView.library_rect()
	camera_rig.configure_bank_target(
		house_bank.to_global(Vector3(library.get_center().x, 0.0, library.get_center().y)),
		Vector2(library.size.y, library.size.x) * 0.5)
	bank_click_zone = _add_click_zone("BankClickZone", mid, Vector3(frame.size.x, 4.0, frame.size.y))

## Die JUKEBOX in der Ecke oben rechts: Station und Klickzone aus ihrem Grundriß.
func _setup_jukebox() -> void:
	jukebox = get_tree().root.find_child("Jukebox", true, false) as JukeboxView
	if jukebox == null:
		return
	var frame := jukebox.stage_frame()
	camera_rig.configure_jukebox_target(frame[0], frame[1], jukebox.station_eye())
	var box := jukebox.bounds()
	jukebox_click_zone = _add_click_zone("JukeboxClickZone", box.get_center(), box.size)
	if music_director != null:
		music_director.deferred = true
		jukebox.needle_down.connect(music_director.start_cued)
	jukebox.sound.connect(func(sfx: StringName, pitch: float) -> void: _sfx(sfx, 0.0, pitch))

## Je Bild: Songs, die abgeschalteten, der laufende und was unter dem Zeiger liegt.
func _sync_jukebox() -> void:
	if jukebox == null or not is_instance_valid(jukebox) or music_director == null:
		return
	if not _jukebox_restored and title_view != null and title_view.settings != null:
		_jukebox_restored = true
		music_director.set_disabled_files(title_view.settings.jukebox_disabled)
		music_director.set_order_files(title_view.settings.jukebox_order)
	if jukebox.track_count() != music_director.track_count():
		jukebox.set_tracks(music_director.track_names())
	jukebox.set_disabled(music_director.disabled)
	jukebox.set_order(music_director.order)
	var hard := jukebox.playing() < 0
	jukebox.set_playing(music_director.track_index() if music_director.track_count() > 0 else -1,
		music_director.is_playing_track(), hard)
	jukebox.set_progress(music_director.track_progress())
	jukebox.set_hover(_jukebox_pick())
	_sync_jukebox_drag()

## Der Zug eines Covers: über JUKEBOX_DRAG_PX folgt sein Geist dem Zeiger; losgelassen auf einem
## anderen tauschen beide ihren Platz in der Reihenfolge, ohne Zug spielt das Cover.
func _sync_jukebox_drag() -> void:
	if _jukebox_press < 0:
		return
	var mouse := get_viewport().get_mouse_position()
	if not _jukebox_dragging and mouse.distance_to(_jukebox_press_at) > JUKEBOX_DRAG_PX:
		_jukebox_dragging = true
	var origin := camera_rig.project_ray_origin(mouse)
	var dir := camera_rig.project_ray_normal(mouse)
	if _jukebox_dragging:
		var px := jukebox.screen_pixel(origin, dir)
		if px.x >= 0.0:
			jukebox.set_drag(_jukebox_press, px)
	if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		return
	var slot := _jukebox_press
	_jukebox_press = -1
	if _jukebox_dragging:
		_jukebox_dragging = false
		jukebox.set_drag(-1, Vector2.ZERO)
		var hit := _jukebox_pick()
		if (hit.x == JukeboxView.KIND_COVER or hit.x == JukeboxView.KIND_LAMP) and hit.y != slot and hit.y >= 0:
			music_director.swap_order(slot, hit.y)
			jukebox.set_order(music_director.order)
			_save_jukebox()
	elif slot != music_director.track_index() or not music_director.is_playing_track():
		music_director.jump_to(slot)

func _jukebox_pick() -> Vector2i:
	if not _table_operable() or camera_rig.is_animating:
		return Vector2i(JukeboxView.KIND_NONE, -1)
	var mouse := get_viewport().get_mouse_position()
	return jukebox.pick(camera_rig.project_ray_origin(mouse), camera_rig.project_ray_normal(mouse))

## Ein Druck auf die Jukebox - überall, wo sie zu sehen ist: die Lampe eines Covers schaltet
## seinen Song an oder aus (gespeichert), das Cover spielt ihn sofort, die Tasten blättern.
func _try_jukebox_click(event: InputEvent) -> bool:
	var button := event as InputEventMouseButton
	if button == null or not button.pressed or button.button_index != MOUSE_BUTTON_LEFT \
			or jukebox == null or music_director == null:
		return false
	var hit := _jukebox_pick()
	match hit.x:
		JukeboxView.KIND_PREV, JukeboxView.KIND_NEXT:
			jukebox.scroll(-JukeboxView.SCROLL_STEP if hit.x == JukeboxView.KIND_PREV else JukeboxView.SCROLL_STEP)
			return true
		JukeboxView.KIND_LAMP:
			music_director.toggle_enabled(hit.y)
		JukeboxView.KIND_COVER:
			_jukebox_press = hit.y
			_jukebox_press_at = button.position
			_jukebox_dragging = false
			return true
		_:
			return false
	_save_jukebox()
	return true

func _save_jukebox() -> void:
	if title_view == null or title_view.settings == null:
		return
	title_view.settings.jukebox_disabled = music_director.disabled_files()
	title_view.settings.jukebox_order = music_director.order_files()
	title_view.settings.save()

## Die BIBLIOTHEK der Bank: der Würfel oder das Modul unter dem Zeiger steht auf ihrem Schirm.
func _sync_house_bank() -> void:
	if house_bank == null or not is_instance_valid(house_bank):
		return
	var index := -1
	if _table_operable():
		var mouse := get_viewport().get_mouse_position()
		index = house_bank.item_at(camera_rig.project_ray_origin(mouse), camera_rig.project_ray_normal(mouse))
	house_bank.show_item(index)

## Grenze des Gleitflugs: an der echten Anzeigefläche GEMESSEN (sie IST das
## Rechteck ihrer Textur), nie getippt - daneben liegt nur noch dunkler Raum.
func _setup_glide_bounds() -> void:
	if table_screen == null:
		return
	var near := table_screen.pixel_to_world(Vector2.ZERO)
	var far := table_screen.pixel_to_world(Vector2(table_screen.size))
	camera_rig.configure_glide_bounds(Rect2(
		Vector2(minf(near.x, far.x), minf(near.z, far.z)),
		Vector2(absf(far.x - near.x), absf(far.z - near.z))))

## Shop, Gravur-Station und Bogen-Enthüllung anlegen und verdrahten.
## Debug-Werkzeug im Hub, geöffnet aus dem Einstellungs-Menü - nur in Debug-Builds.
func _setup_debug_parts() -> void:
	if not OS.is_debug_build() or table_screen == null or table_screen.hub == null:
		return
	debug_parts = DebugPartsView.new()
	table_screen.hub.add_child(debug_parts)
	debug_parts.part_chosen.connect(_on_debug_part_chosen)
	# Erst beim Öffnen gestellt: der Hub bekommt Größe und Seiten nach diesem Aufbau.
	table_screen.hub.debug_parts_requested.connect(func() -> void:
		debug_parts.center_in(table_screen.hub.size)
		debug_parts.move_to_front()
		debug_parts.toggle_list())

## Das gewählte Modul nimmt den normalen Weg: es wartet, der EINBAU fragt nach dem Platz.
func _on_debug_part_chosen(part_id: String) -> void:
	var part := ComboPart.make(part_id)
	if run != null and part != null:
		run.stash_part(part)

func _setup_panels() -> void:
	# Shop als Hub-Seite; ohne Screen-Mesh ersatzweise als Fenster-UI.
	charm_shop = SHOP_SCENE.instantiate()
	if table_screen != null and table_screen.hub != null:
		table_screen.hub.attach_panel(charm_shop)
	else:
		$UI.add_child(charm_shop)
	charm_shop.closed.connect(_on_shop_closed)
	# Schlüsselwörter: der Laden-Fuß und der Tip an der Diskette schlagen nach.
	charm_shop.lexikon_requested.connect(open_lexikon)
	charm_shop.charm_purchasing.connect(_on_shop_charm_purchasing)
	# Die Paket-Fläche: der Laden MELDET seine Auslage, die Körper stellt scene_root.
	charm_shop.vitrine_changed.connect(_on_vitrine_changed)
	charm_shop.purchase_denied.connect(_sfx.bind(&"ui_denied", 0.0, 1.0))
	# Der Vorhang hängt an der SEITENREGEL des Hubs, nicht nur am Laden-Ablauf:
	# verdrängt eine andere Seite (Lexikon, Titel) die Ladenseite, muss das Loch zu
	# sein - sonst stünde es offen unter fremdem Inhalt. GEFRAGT je Bild, nie
	# gemeldet: ShopController.close() versteckt die Seite, BEVOR es sein
	# closed-Signal wirft, und ein Melder an visibility_changed hätte den Vorhang
	# dort hart fallen lassen, ehe der Phasenwechsel die Schluck-Zeremonie erlaubt.
	# Die Stellplätze der Paket-Fläche sind auf den ECHTEN liegenden Grundriß und die
	# breiteste Schatulle geschnitten - der Laden muss beides kennen, bevor er auslegt.
	charm_shop.data_cell_lie_px = _data_cell_lying_px()
	charm_shop.charm_disk_px = _charm_disk_px()
	if table_screen != null:
		charm_shop.dice_case_across_px = _world_len_px(CardPackView.max_case_across()
			* PackDrawerView.CASSETTE_SCALE)


	# Die Deal-Wahl liegt IN DER GRUBE: sie erscheint beim ersten Grubenzoom der Runde,
	# direkt über dem Boden, auf dem gleich die Würfel landen.
	route_choice = RouteChoiceView.new()
	if table_screen != null:
		table_screen.add_child(route_choice)
		_place_route_choice()
	else:
		$UI.add_child(route_choice)
	route_choice.route_selected.connect(_on_route_selected)

	# Die PAKET-AUSWAHL wohnt auf der ÖFFNUNGS-FLÄCHE unter dem Vorrat (ohne Tisch der
	# 2D-Rückfall); ihr Rechteck stellt _sync_pack_areas.
	pack_choice_view = PackChoiceView.new()
	pack_choice_view.visible = false
	if table_screen != null:
		table_screen.place_opening_window(pack_choice_view, Rect2())
	else:
		$UI.add_child(pack_choice_view)
	pack_choice_view.confirmed.connect(_on_pack_choice_confirmed)
	pack_choice_view.reshuffle_requested.connect(_on_pack_choice_reshuffle)
	pack_choice_view.pick_toggled.connect(func(_index: int, picked: bool) -> void:
		_sfx(&"pack_pick", 0.0, 1.0 if picked else 0.75))
	pack_choice_view.roll_skip_requested.connect(_on_roll_skip_requested)
	pack_choice_view.opening_finished.connect(_on_pack_opening_finished)
	pack_choice_view.block_closed.connect(_close_block_view)

	# Der Rückblick teilt sich den Grubenboden mit der Vertragswahl - beide sind
	# Gruben-Mobiliar und reisen mit der Kamera ab.
	log_view = LogView.new()
	if table_screen != null:
		table_screen.add_child(log_view)
		_place_log_view()
	else:
		$UI.add_child(log_view)
	log_view.entry_selected.connect(_on_log_entry_selected)
	log_view.step_requested.connect(_log_step)
	log_view.close_requested.connect(_close_round_log)

	# Titel-HUD: eigene Hub-Seite, damit Menü, Einstellungen und Credits auf
	# demselben Fenster liegen wie der Shop. Ohne Hub gibt es keinen Titel -
	# dann startet das Spiel wie bisher direkt.
	if table_screen != null and table_screen.hub != null:
		title_view = TitleView.new()
		title_view.visible = false
		table_screen.hub.attach_panel(title_view)
		title_view.layout()
		title_view.set_settings(GameSettings.load_saved())
		title_view.settings.apply()
		title_view.settings_changed.connect(_on_settings_changed)
		title_view.new_game_requested.connect(_on_title_new_game)
		title_view.resume_requested.connect(_on_title_resume)
		title_view.quit_requested.connect(func() -> void: get_tree().quit())
		camera_rig.configure_title_target(
			Vector3(hub_anchor.global_position.x, 0.0, hub_anchor.global_position.z),
			Vector2(HUB_WIDTH_WORLD * 0.5, HUB_HEIGHT_WORLD * 0.5))

	# Lexikon: das Nachschlagewerk als Hub-Seite. Ohne Hub gibt es keins (wie
	# beim Titel) - alles, was das Spiel sagt, sagt es auf einem Display.
	if table_screen != null and table_screen.hub != null:
		lexikon_view = LexikonView.new()
		lexikon_view.visible = false
		table_screen.hub.attach_panel(lexikon_view)
		lexikon_view.layout()
		lexikon_view.close_requested.connect(_close_lexikon)

	# Auszahlungs-Seite: der Hub wird am Rundenende zur Cash-Out-Seite. Sie MELDET
	# nichts zurück außer dem Kassieren - gezählt wird, was die Zeremonie bucht.
	if table_screen != null and table_screen.hub != null:
		payout_ledger = PayoutLedgerView.new()
		payout_ledger.visible = false
		table_screen.hub.attach_panel(payout_ledger)
		payout_ledger.layout()
		# Die Seite BOSS-WÜRFEL steht, solange die Deal-Wahl in der Grube liegt.
		deal_desk = DealDeskView.new()
		deal_desk.visible = false
		table_screen.hub.attach_panel(deal_desk)
		deal_desk.layout()
		deal_desk.deal_signed.connect(_on_deal_signed)

## Einstellungs-Menü, Charm-Bibliothek und Testmodus-Knopf verdrahten. Das
## Menü lebt auf dem Display (HubView); die 2D-Knöpfe bleiben als Rückfall
## ohne Tisch-Display.
func _setup_settings_ui() -> void:
	debug_win_round_button.pressed.connect(_on_debug_win_round_pressed)
	camera_rig.mode_changed.connect(_on_camera_mode_changed)
	settings_toggle_button.pressed.connect(_on_settings_toggle_pressed)
	var have_hub := table_screen != null and table_screen.hub != null
	if have_hub:
		settings_toggle_button.visible = false
		settings_menu.visible = false
		table_screen.hub.menu_requested.connect(_toggle_title)
		table_screen.hub.new_game_requested.connect(_on_reset_button_pressed)
		table_screen.hub.debug_win_round_requested.connect(_on_debug_win_round_pressed)
		table_screen.hub.debug_money_requested.connect(_on_debug_money_pressed)
		table_screen.hub.debug_energy_requested.connect(_on_debug_energy_pressed)
		table_screen.hub.debug_luck_requested.connect(_on_debug_luck_pressed)
		table_screen.hub.debug_energy_cap_requested.connect(_on_debug_energy_cap_pressed)
		table_screen.hub.debug_runes_requested.connect(func() -> void:
			if run != null:
				run.debug_rune_all_dice())
		table_screen.hub.debug_random_faces_requested.connect(func() -> void:
			if run != null:
				run.debug_randomize_faces())
		table_screen.hub.debug_labor_requested.connect(func() -> void:
			if run != null:
				run.debug_open_labor())
		table_screen.hub.test_materials_requested.connect(_on_test_materials_pressed)
		table_screen.hub.test_engravings_requested.connect(_on_test_engravings_pressed)
		table_screen.hub.shop_reopen_requested.connect(_on_shop_reopen_requested)
		table_screen.hub.lexikon_requested.connect(func() -> void: open_lexikon())

	charm_library = CharmLibraryView.new()
	$UI.add_child(charm_library)
	library_button.pressed.connect(charm_library.toggle)
	if have_hub:
		table_screen.hub.library_requested.connect(charm_library.toggle)

	test_materials_button = Button.new()
	test_materials_button.custom_minimum_size = Vector2(0, 48)
	test_materials_button.pressed.connect(_on_test_materials_pressed)
	settings_menu.add_child(test_materials_button)
	CasinoStyle.style_button(test_materials_button, CasinoStyle.GOLD, CasinoStyle.GOLD_DARK, 14)
	_refresh_test_materials_button()

	test_engravings_button = Button.new()
	test_engravings_button.text = HubView.TEST_PACKS_LABEL
	test_engravings_button.custom_minimum_size = Vector2(0, 48)
	test_engravings_button.pressed.connect(_on_test_engravings_pressed)
	settings_menu.add_child(test_engravings_button)
	CasinoStyle.style_button(test_engravings_button, CasinoStyle.GOLD, CasinoStyle.GOLD_DARK, 14)

## Casino-Look der verbliebenen 2D-Spiel-UI; der Shop stylt sich selbst.
func _style_ui() -> void:
	CasinoStyle.style_score_label(hand_label, 30)

	CasinoStyle.style_button(settings_toggle_button, CasinoStyle.PURPLE, CasinoStyle.PURPLE_DARK, 16)
	CasinoStyle.style_button(library_button, CasinoStyle.GREEN, CasinoStyle.GREEN_DARK, 16)
	CasinoStyle.style_button(reset_button, CasinoStyle.RED, CasinoStyle.RED_DARK, 16)
	CasinoStyle.style_button(debug_win_round_button, CasinoStyle.BLUE, CasinoStyle.BLUE_DARK, 14)
	CasinoStyle.style_button(game_over_reset_button, CasinoStyle.GOLD, CasinoStyle.GOLD_DARK)

	CasinoStyle.style_panel(game_over_panel)

	CasinoStyle.style_score_label(game_over_label, 24)

func _on_settings_toggle_pressed() -> void:
	settings_menu.visible = not settings_menu.visible

## Öffnet das Titel-HUD: die Kamera fährt senkrecht ins Hub-Fenster, das damit
## das ganze Bild füllt. resumable = ein Lauf wartet dahinter ("Weiterspielen").
func _open_title(resumable: bool, instant := false) -> void:
	if title_view == null:
		return
	title_prev_mode = camera_rig.mode
	title_view.set_resumable(resumable)
	title_view.show_home()
	table_screen.hub.fade_page_in(title_view)  # Seitenregel blendet Home aus
	camera_rig.show_title(instant)

## Schließt das Titel-HUD und kehrt dorthin zurück, wo die Kamera vorher stand.
func _close_title() -> void:
	if title_view == null:
		return
	table_screen.hub.fade_page_out(title_view)
	if title_prev_mode == CameraRig.Mode.OVERVIEW:
		camera_rig.zoom_out(CameraRig.TITLE_TRAVEL, Tween.EASE_OUT)
	else:
		camera_rig.zoom_to(title_prev_mode, CameraRig.TITLE_TRAVEL, Tween.EASE_OUT)

## Escape und der Menü-Eintrag im Hub schalten das Titel-HUD um: erst eine
## offene Unterkarte zurück, dann das HUD selbst. Am Startbildschirm bleibt es
## stehen - dort gibt es nichts, wohin man zurückkönnte.
func _toggle_title() -> void:
	if title_view == null:
		return
	if camera_rig.mode == CameraRig.Mode.TITLE:
		if not title_view.go_back() and title_view.is_resumable():
			_close_title()
		return
	if not _can_open_title():
		return
	_open_title(true)

## Nur in Ruhephasen: während Wurf oder Zählen wird die Kamera gebraucht, und
## das Menü risse sie mitten aus der Bewegung.
func _can_open_title() -> bool:
	if camera_rig.is_animating or _dice_in_motion() or _pack_choice_modal():
		return false  # die offene Paket-Auswahl hält die Kamera an der Grube
	return phase == Phase.IDLE or phase == Phase.SHOP or phase == Phase.GAME_OVER

## "Neues Spiel": erst blendet das Menü aus, DANN wird der Lauf aufgebaut -
## hinter der geschlossenen Blende und bei stehender Kamera. Umgekehrt schnitt
## das Menü hart weg und der Rückzieher startete auf dem Aufbau-Ruck.
func _on_title_new_game() -> void:
	if title_view == null:
		return
	if title_view.visible:
		table_screen.hub.fade_page_out(title_view, _begin_fresh_run)
	else:
		_begin_fresh_run()

func _begin_fresh_run() -> void:
	_reset_game()
	# Der Aufbau (30 Würfel neu bauen) kostet ein Fünftel einer Sekunde. Er läuft
	# im dunklen Moment ab; Einblende und Rückzieher starten erst danach, sonst
	# fräße der Ruck ihre ersten Bilder.
	await get_tree().process_frame
	await get_tree().process_frame
	table_screen.hub.fade_current_in()
	camera_rig.reveal_table()

func _on_title_resume() -> void:
	_close_title()

## Regler im Titel bewegt: sofort anwenden und auf Platte schreiben.
func _on_settings_changed() -> void:
	title_view.settings.apply()
	title_view.settings.save()

## 3D-Chips auf dem Glas: über jeder Kombinations-Zelle steht ein echtes
## Chip-Modell; die Zelle wird zum Sockel (socket_mode) und der Chip trägt
## Name/Punkte/×Mult selbst. Die Zellwerte bleiben die einzige Quelle -
## nach jedem set_score zieht _sync_combo_chip nach.
func _setup_combo_chips() -> void:
	var chips_root := Node3D.new()
	chips_root.name = "ComboChips"
	add_child(chips_root)
	for key: String in table_screen.combo_cells:
		var cell: ComboCellView = table_screen.combo_cells[key]
		cell.socket_mode = true
		var rect := Rect2(cell.position, cell.size)
		var corner_a := table_screen.pixel_to_world(rect.position)
		var corner_b := table_screen.pixel_to_world(rect.end)
		var chip := ComboChipView.new()
		chip.name = "Chip_%s" % key
		chip.combo_key = key  # vor setup: die Pick-Körper tragen ihn
		chips_root.add_child(chip)
		# Modell-X entlang der Zellbreite (Welt+Z), Display-Band zum Spieler (-X).
		chip.rotation.y = -PI / 2.0
		chip.setup(absf(corner_b.x - corner_a.x))
		chip.set_cell(table_screen.pixel_to_world(rect.get_center()))
		chip.sync_cell(cell)
		combo_chips[key] = chip
	ScreenReflection.mark_reflective(chips_root)

## Rampenlicht auf genau eine Kombination ("" = auf keine): ihr Chip atmet
## golden, alle anderen ruhen.
func _set_spotlight_combo(key: String) -> void:
	for combo_key: String in combo_chips:
		combo_chips[combo_key].set_spotlight(combo_key == key)

## Stresstest-Drossel auf den genannten Chips (leer = keine).
func _set_throttled_combos(keys: Array[String]) -> void:
	for combo_key: String in combo_chips:
		combo_chips[combo_key].set_throttled(keys.has(combo_key))

## Zieht den 3D-Chip einer Kombination auf den Stand seiner Zelle nach.
func _sync_combo_chip(key: String) -> void:
	if combo_chips.has(key) and combo_labels.has(key):
		combo_chips[key].sync_cell(combo_labels[key])

## Schreibt den sicheren Wert einer Kombination (Grundwert plus feste Kombi-
## Teile) in die Zelle und spiegelt ihn auf den Chip.
func _refresh_combo_display(key: String) -> void:
	if not combo_labels.has(key):
		return
	var row: ComboCellView = combo_labels[key]
	var values := ComboPartEffects.display_values(run.scoring_parts(), key) + run.growth_of(key)
	row.set_score(values.x, values.y, ComboPartEffects.display_values({}, key) + run.growth_of(key))
	_sync_combo_chip(key)
	_sync_combo_sockets(key)

## Blendet das Glühen des 3D-Chips weich auf target (0 = Ruhe, 1 = aktiv).
func _glow_combo_chip(key: String, target: float) -> void:
	if not combo_chips.has(key):
		return
	var chip: ComboChipView = combo_chips[key]
	var tween := create_tween()
	tween.tween_method(chip.set_glow, chip.glow, target, 0.35)

## Sammelt die Kombinationszellen des Displays ein und versetzt sie in die
## leuchtende Ruhefarbe.
func _collect_combo_labels() -> void:
	combo_labels = table_screen.combo_cells
	for key: String in combo_labels:
		combo_labels[key].modulate = PAYOUT_LABEL_BASE_COLOR

## Kombinationen, deren Licht gerade unterwegs ist: ihre Zellen zeigen bis zur
## Ankunft die ALTEN Werte.
var _pulsing_combos: Dictionary = {}
## Wertungs-Zeremonie der Module: die zählende Kombination, das gehaltene
## Zählwerk und das schon gebuchte Münzprüfer-Geld (nur Anzeige).
var _take_combo_key := ""
var _part_growth_held := ""
var _part_money_shown := 0
const PART_CRIT_FLASH := 2.2

## Steckplätze geändert: Brücken lesen den Nachbarn, also frischen alle auf.
func _on_combo_parts_changed(_combo_key: String) -> void:
	_refresh_combo_label_texts()
	_set_throttled_combos(run.throttled_combos)  # eine Sperrdiode hebt die Drossel auf

## Rampenlicht-Schritt der Zähl-Animation: erst jetzt wird das Geschenk gebucht -
## bricht ein Reset die Animation ab, bleibt alles unverändert.
## false = Abbruch (Reset).
func _play_spotlight_step(step: Dictionary, combo_key: String) -> bool:
	if not run.claim_spotlight(combo_key):
		return true  # in dieser Runde schon kassiert
	var charm_index: int = step["charm_indices"][0]
	await _play_spotlight_gift(charm_index, combo_key)
	return phase == Phase.SCORING

## Dasselbe für ein Rampenlicht aus einer Klausel: kein Charm, also kein Pad zum
## Aufblitzen (charm_index -1), sonst identisch. false = Abbruch (Reset).
func _play_clause_spotlight(combo_key: String) -> bool:
	if not run.claim_spotlight(combo_key):
		return true
	await _play_spotlight_gift(-1, combo_key)
	return phase == Phase.SCORING

## Rampenlicht eingelöst: Licht über die Leiterbahn an den Chip der
## hervorgehobenen Kombination, danach erlischt das Rampenlicht - die Zelle zeigt
## ihr gewachsenes Grundwert-Paar erst bei der Ankunft.
func _play_spotlight_gift(charm_index: int, combo_key: String) -> void:
	_flash_charm_and_pad(charm_index)
	if table_screen == null or not combo_labels.has(combo_key):
		_refresh_combo_label_texts()
		return
	_pulsing_combos[combo_key] = true
	_set_spotlight_combo("")
	await table_screen.play_combo_pulse(combo_key)
	_pulsing_combos.erase(combo_key)
	_refresh_combo_display(combo_key)
	if combo_chips.has(combo_key):
		combo_chips[combo_key].play_arrival_flash()

## Schreibt Basispunkte + Multiplikatoren inkl. fester Kombi-Teile neu;
## Zellen mit laufendem Licht bleiben bis zur Ankunft unangetastet.
func _refresh_combo_label_texts() -> void:
	for key: String in combo_labels:
		if _pulsing_combos.has(key):
			continue
		_refresh_combo_display(key)

## Hebt genau die Kombination der gewürfelten Hand golden hervor ("" = keine).
func _refresh_combos(active_key: String) -> void:
	if active_key == highlighted_combo_key:
		return
	var previous := highlighted_combo_key
	highlighted_combo_key = active_key
	if previous != "" and combo_labels.has(previous):
		_tween_combo_label(combo_labels[previous], PAYOUT_LABEL_BASE_COLOR, 1.0)
		_glow_combo_chip(previous, 0.0)
	if active_key != "" and combo_labels.has(active_key):
		_tween_combo_label(combo_labels[active_key], PAYOUT_LABEL_GLOW_COLOR, 1.18)
		_glow_combo_chip(active_key, 1.0)

## Blendet eine Kombinationszelle weich in Farbe/Größe (um die Zellenmitte).
func _tween_combo_label(row: ComboCellView, color: Color, target_scale: float) -> void:
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(row, "modulate", color, PAYOUT_FLASH_DURATION)
	tween.tween_property(row, "scale", row.base_scale * target_scale, PAYOUT_FLASH_DURATION)

func _on_charms_changed() -> void:
	if phase == Phase.SHOP and run.owned_charms.size() > _sfx_charm_count:
		_sfx(&"shop_buy")
	_sfx_charm_count = run.owned_charms.size()
	_adopt_labor_copy_disk()
	charm_row.set_charms(run.owned_charms, _incoming_charm_disks)
	_incoming_charm_disks.clear()
	_update_charm_badges()

## Zeigt die laufenden Werte der Zähler-Charms auf dem FRONT-DISPLAY ihres Laufwerks
## (Position folgt Umsortieren/Kauf/Verkauf über die Besitz-Slots).
func _update_charm_badges() -> void:
	if charm_row == null or run == null:
		return
	var texts := {}
	var ids := run.charm_ids()
	var pendulum := CharmEffects.pendulum_mult(_score_ctx())
	var dark := run.dark_charm_slot()
	if dark >= 0:
		texts[dark] = "AUS"
	for j in ids.size():
		var slot := _charm_slot(j)
		if slot < 0:
			continue
		match ids[j]:
			Charm.ALL_OR_NOTHING:
				if full_reroll_stacks > 0:
					texts[slot] = "+%d" % (full_reroll_stacks * CharmEffects.ALL_OR_NOTHING_MULT)
			Charm.MOMENTUM:
				if momentum_streak > 0:
					texts[slot] = "+%d" % (momentum_streak * CharmEffects.MOMENTUM_MULT)
			Charm.PENDULUM:
				if pendulum > 0:
					texts[slot] = "+%d" % pendulum
			Charm.RAG_COLLECTOR:
				if run.lumpensammler_value > 0:
					texts[slot] = "%d" % run.lumpensammler_value
			Charm.OLD_PENNY:
				# Nicht der rohe Zähler, sondern was er JETZT auszahlen würde -
				# die Zahl, die der Spieler beim Rundenende sehen wird.
				texts[slot] = "$%d" % CharmEffects.old_penny_payout(run.old_penny_payouts)
			Charm.BROKEN_MIRROR:
				if run.farkle_count > 0:
					texts[slot] = "+%d" % run.farkle_count
			Charm.UNLUCKY_BIRD:
				if CharmEffects.unlucky_bird_mult(run.farkle_count) > 0:
					texts[slot] = "+%d" % CharmEffects.unlucky_bird_mult(run.farkle_count)
			Charm.FUMBLE_PENSION:
				if CharmEffects.fumble_pension(run.farkle_count) > 0:
					texts[slot] = "$%d" % CharmEffects.fumble_pension(run.farkle_count)
			Charm.BOTTLE_RACK:
				var souls := _discard_souls()
				if souls > 0:
					texts[slot] = "+%d" % (souls * CharmEffects.BOTTLE_RACK_MULT)
	charm_row.set_badges(texts)
	_show_pendulum_swing(ids, pendulum)

## Pendel: jede Bewegung des Mults schwingt sichtbar - der Charm blitzt und die
## Differenz steigt als "+N"/"-N" an seinem Pad auf (Gold beim Gewinn, Rot beim
## Verlust). _pendulum_shown ist der zuletzt angezeigte Stand.
func _show_pendulum_swing(ids: Array[String], value: int) -> void:
	var resolved := ids.find(Charm.PENDULUM)
	if resolved < 0:
		_pendulum_shown = 0  # ohne Pendel gibt es nichts zu vergleichen
		return
	var delta := value - _pendulum_shown
	_pendulum_shown = value
	if delta == 0:
		return
	_flash_charm_and_pad(resolved)
	var color := CasinoStyle.GOLD if delta > 0 else PENDULUM_LOSS_COLOR
	table_screen.spawn_gain_number(_charm_trail_source_px([resolved]),
		"%+d" % delta, color, PENDULUM_SWING_FONT)

func _on_money_changed(new_money: int) -> void:
	var delta := new_money - _shown_money
	_shown_money = new_money
	_refresh_hub_info()
	_refresh_side_bet_affordability()
	_play_tray_transition(new_money, delta)

## Installiert die Nebenwetten- und Automaten-Fenster und zeigt die
## Fortschrittsstufe am Hub. Idempotent - bei Spielstart und nach Reset gerufen.
func _sync_installed_windows() -> void:
	if run == null:
		return
	if table_screen != null and table_screen.hub != null:
		table_screen.hub.set_progress_tier(run.progress_tier())
	if table_screen != null:
		table_screen.set_side_bet_installed(true)

## Laufende Nummer der Meteore eines Pakets - sie steuert die Ausbruch-Richtung,
## damit mehrere Stücke sichtbar auseinanderfliegen.
var _meteor_index := 0

## Temporäre Reveal-Auslage über der Hub-Mitte (Stresstest-Preis). Sie liegt im
## Feld, damit ein Lauf-Reset sie sicher wegräumen kann.
var _reward_overlay: Control = null

## Welche Material-Gravuren das Schmuckkästchen an diesem Rundenende gefunden
## hat - gebucht beim Rundenabschluss, gezeigt an seinem Dock-Platz in der
## Charm-Zeremonie.
var _jewelry_box_upgrades: Array[Dictionary] = []

## Die Sonderposten, die das Füllhorn an diesem Rundenende gebucht hat - je
## Dock-Exemplar eines, gezeigt an seinem Platz in der Charm-Zeremonie.
var _encore_packs: Array[Pack] = []

## Unterdrückt das generische Tray<->Hub-Geld-Licht, während eine Nebenwetten-
## Transaktion (Einsatz/Auszahlung) ihr eigenes Licht fährt.
var _suppress_money_light := false
## Die Magazin-Plätze der Pakete, die der nächste Einsatz verzehrt, und die Chips
## seines Zahlplans - gemerkt VOR der Buchung, denn danach steht an beiden Orten
## nichts mehr, das sich werfen ließe.
var _pending_bet_packs: Array[Vector2] = []
var _pending_bet_chips: Array[int] = []

## Die Rinne des größten Pakets eines Betrags - Farbe und Ziel seines Kometen.
func _money_rank(amount: int) -> int:
	var packets := ChipStackView.split_gain(amount)
	return maxi(ChipTrayView.rank_of(packets[0] if not packets.is_empty() else 1), 0)

## Überhellte Trail-Farbe eines Chips (fürs Bloom der Kometen).
func _money_trail_color(chip_color: Color) -> Color:
	return Color(chip_color.r * MONEY_PULSE_BOOST, chip_color.g * MONEY_PULSE_BOOST,
		chip_color.b * MONEY_PULSE_BOOST, 0.9)

## Das Tray fährt den Übergang der Belegung: gebucht ist längst, der Endzustand
## steht sofort im Tray, die Zeremonie fährt nur den Weg dorthin. Eine Gutschrift
## schickt je Einlauf einen Kometen an den Kopf seiner Rinne; gezahlt wird am
## Auslauf (_on_tray_chip_left). Unterdrückt (eigene Zeremonie) läuft es ohne
## Kometen - eine unterdrückte Zahlung (der geworfene Einsatz) setzt hart.
func _play_tray_transition(new_money: int, delta: int) -> void:
	if chip_tray == null:
		return
	var old := chip_tray.target_counts()
	if ChipTrayView.total(old) != new_money - delta:
		chip_tray.seat_hard(ChipTrayView.belegung(new_money - delta))
		old = chip_tray.target_counts()
	_sync_tray_head(new_money)
	if delta == 0:
		return
	var fresh := ChipTrayView.belegung(new_money)
	if table_screen == null or table_screen.hub == null or (_suppress_money_light and delta < 0):
		chip_tray.seat_hard(fresh)
		return
	var comets := not _suppress_money_light and delta > 0
	var steps := ChipTrayView.transition(old, fresh, comets)
	chip_tray.play(steps)
	if comets:
		_fire_tray_comets(steps)

## Je Einlauf eines Gewinns ein Komet Hub -> Kopf der Rinne, gestaffelt in der
## Reihenfolge der Schritte; seine Ankunft gibt den wartenden Chip frei.
func _fire_tray_comets(steps: Array[Dictionary]) -> void:
	var launched := run
	var origin := _money_comet_origin
	var ranks: Array[int] = []
	for step: Dictionary in steps:
		if String(step["kind"]) != ChipTrayView.STEP_IN or not bool(step.get("comet", false)):
			continue
		for _k in mini(int(step["count"]), ChipTrayView.COMET_CAP):
			ranks.append(int(step["rank"]))
	for i in ranks.size():
		var rank: int = ranks[i]
		var fire := func() -> void:
			if run != launched or table_screen == null:
				return
			var color := ChipStackView.denomination_color(ChipTrayView.VALUES[rank])
			var travel: float = table_screen.charm_money_comet(origin, _money_trail_color(color), rank) \
				if origin.is_finite() else table_screen.money_comet(true, _money_trail_color(color), rank)
			get_tree().create_timer(maxf(travel, 0.05)).timeout.connect(func() -> void:
				if run == launched and chip_tray != null:
					chip_tray.land(rank))
		if i == 0:
			fire.call()
		else:
			get_tree().create_timer(float(i) * MONEY_PULSE_GAP).timeout.connect(fire)

## Die FASSUNG des Trays als Körper: Stahlrahmen über dem Rechteck des Platzes, in Welt
## relativ zum Tray gerechnet (x Bild-oben, z Bild-rechts).
func _setup_chip_dress(t_rect: Rect2) -> void:
	if chip_dress == null:
		chip_dress = ChipTrayDress.new()
		chip_dress.name = "ChipTrayDress"
		add_child(chip_dress)
	var origin := chip_tray.global_position
	var a := table_screen.pixel_to_world(t_rect.position) - origin
	var b := table_screen.pixel_to_world(t_rect.end) - origin
	var frame := Rect2(Vector2(minf(a.x, b.x), minf(a.z, b.z)), Vector2(absf(a.x - b.x), absf(a.z - b.z)))
	var rail := table_screen.pixel_to_world(t_rect.position
		+ Vector2(table_screen.treasure_window.rail_x(), 0.0)).z - origin.z
	chip_dress.setup(chip_tray, frame, rail)

## Je Bild: Belegung, Sperren, Übertrag und Blitze der Fassung an ihren Körper.
func _sync_chip_dress() -> void:
	if chip_dress == null or chip_tray == null or table_screen == null:
		return
	var treasure := table_screen.treasure_window
	var gates: Array[bool] = []
	for r in ChipTrayView.VALUES.size():
		gates.append(chip_tray.gate_open(r))
	chip_dress.set_state(chip_tray.body_counts(), gates, chip_tray.flow(), treasure.top_count())
	var entry: Array[float] = []
	var exit: Array[float] = []
	for r in ChipTrayView.VALUES.size():
		entry.append(treasure.entry_flash(r))
		exit.append(treasure.exit_flash(r))
	chip_dress.set_lights(treasure.glint_share(), entry, exit)

## Die Zahl der 10.000er steht am Kopf ihrer Rinne, sobald sie in Lagen liegen.
func _sync_tray_head(money: int) -> void:
	if table_screen != null and table_screen.treasure_window != null:
		table_screen.treasure_window.set_top_count(
			ChipTrayView.belegung(money)[ChipTrayView.TOP])

## Ein Chip ist links eingelaufen: der Kopf seiner Rinne blitzt.
func _on_tray_chip_entered(rank: int) -> void:
	_sfx(&"chip_in", 0.0, 1.0 + 0.04 * rank)
	if chip_dress != null:
		chip_dress.flash_beam(rank)

## Ein Chip ist rechts im Tisch verschwunden: der Rand blitzt, und war er gezahlt,
## fährt sein Licht vom Auslauf zum Hub.
func _on_tray_chip_left(rank: int, paid: bool) -> void:
	_sfx(&"chip_out", 0.0, 1.0 + 0.04 * rank)
	if table_screen == null or table_screen.treasure_window == null:
		return
	var color := ChipStackView.denomination_color(ChipTrayView.VALUES[rank])
	table_screen.treasure_window.flash_exit(rank, color)
	if not paid or table_screen.hub == null:
		return
	var launched := run
	var travel: float = table_screen.money_comet(false, _money_trail_color(color), rank)
	get_tree().create_timer(maxf(travel, 0.05)).timeout.connect(func() -> void:
		if run == launched:
			_on_payment_comet_arrived(color))

## Ankunft eines Zahlungs-Kometen am Hub: der Rahmen blitzt in Chip-Farbe.
func _on_payment_comet_arrived(chip_color: Color) -> void:
	_sfx(&"money_arrive")
	var hub := table_screen.hub if table_screen != null else null
	if hub != null:
		hub.flash_frame(chip_color)

## Wette angeklickt (VOR der Zahlung): das generische Geld-Licht unterdrücken und
## merken, was gleich fliegt - die Stückelung des Einsatzes und, solange die Pakete
## noch liegen, ihre Magazin-Plätze. Danach steht an beiden Orten nichts mehr.
func _on_side_bet_selected(index: int) -> void:
	_suppress_money_light = true
	_pending_bet_packs.clear()
	_pending_bet_chips.clear()
	var panel := _side_bet_panel()
	if panel == null or index < 0 or index >= panel.offers.size():
		return
	var bet: SideBet = panel.offers[index]
	_pending_bet_packs = _bet_stake_pack_anchors(bet)
	_pending_bet_chips = _bet_stake_chips(bet)

## Die Chips, die der Spieler für diesen Einsatz hinlegt - der Einsatz gierig
## gestückelt, höchster Wert zuerst. Gefragt VOR der Buchung.
func _bet_stake_chips(bet: SideBet) -> Array[int]:
	var out: Array[int] = []
	if run == null or SideBetPanel.is_tax_bet(bet) \
			or bet.stake_kind != SideBet.Stake.MONEY:
		return out
	return ChipStackView.split_greedy(run.side_bet_stake(bet))

## Wette platziert (nach der Zahlung): der Einsatz WIRD GEWORFEN - Geld als
## gestapelte Salve von der Einlauf seiner Rinne im Chip-Tray, jedes geopferte Paket von seinem
## Magazin-Sitz, ⚡ als lose Zelle von der Bank. Er landet auf der PLATTFORM, und die
## senkt ihn ein: vom Einsatz liegt danach nie mehr etwas. In derselben Fahrt kommt
## der GEWINN in Sicht. Reines Schmuckwerk - gebucht ist der Einsatz längst.
func _on_side_bet_placed(index: int) -> void:
	_suppress_money_light = false
	var panel := table_screen.side_bet_window if table_screen != null else null
	if panel == null or index < 0 or index >= panel.offers.size():
		return
	var bet: SideBet = panel.offers[index]
	# Steuerwetten zahlen beim Platzieren nichts - es fliegt kein Körper. Ihr Gewinn
	# kommt sofort in Sicht, und die Rechnung tickt später als Licht.
	if SideBetPanel.is_tax_bet(bet):
		_sfx(&"bet_place")
		panel.glow_bet(index, SideBetPanel.GOLD)
		_write_bet_counter(ShopController.GRADE_RISE, true)
		return
	var glow_color := SideBetPanel.GOLD
	if bet.stake_kind == SideBet.Stake.PACKS:
		glow_color = SideBetPanel.ENGRAVING_GLOW
	elif bet.stake_kind == SideBet.Stake.ENERGY:
		glow_color = ENERGY_COMET_COLOR
	# Das Maß des Einsatzes wird JETZT genommen - bei der Landung steht der nächste
	# Zahlplan längst woanders, und der Schacht muß den ganzen Stapel schlucken.
	var stake_high := _bet_stake_height(bet, _pending_bet_chips)
	# Geld wandert in den HALTER und bleibt dort stehen, bis die Wette entschieden ist.
	if bet.stake_kind == SideBet.Stake.MONEY and index < bet_chip_bodies.size():
		_throw_bet_stake(bet, _pending_bet_packs, _pending_bet_chips,
			_bet_seat_at(index), func(landed: Array) -> void:
				_hold_bet_stake(index, landed)
				_sfx(&"bet_place")
				_write_bet_counter(ShopController.GRADE_RISE, true)
				panel.glow_bet(index, glow_color), bet_chip_bodies[index])
		return
	_throw_bet_stake(bet, _pending_bet_packs, _pending_bet_chips,
		_bet_seat_at(index), func(landed: Array) -> void:
			# Der Stapel steht: jetzt SCHLUCKT ihn die Sektion, und der Gewinn kommt
			# in derselben Fahrt herein.
			_bet_swallow[index] = {"bodies": landed, "height": stake_high}
			_sfx(&"bet_place")
			_write_bet_counter(ShopController.GRADE_RISE, true)
			panel.glow_bet(index, glow_color))

## Wie hoch der geworfene EINSATZ über der Plattform aufragt - der Schacht muß tief
## genug sein, dass der ganze Stapel beim Schlucken darin verschwindet. Gemessen an
## dem, was wirklich fliegt (der Wurf deckelt die Salve bei THROW_SALVO_CAP).
func _bet_stake_height(bet: SideBet, chips: Array[int]) -> float:
	match bet.stake_kind:
		SideBet.Stake.PACKS:
			return BetPrizeView.FLOOR_CLEAR \
				+ DataCellView.DEPTH * PackDrawerView.CASSETTE_SCALE
		SideBet.Stake.ENERGY:
			return BetPrizeView.FLOOR_CLEAR + ElkoBody.height()
	return BetPrizeView.FLOOR_CLEAR + ChipStackView.CHIP_HEIGHT \
		+ ChipStackView.stack_lift(mini(chips.size(), THROW_SALVO_CAP) - 1)

## Einsatz bezahlt: die Energie fährt vom Hub die Automaten-Ader entlang - eine
## Etappe wie jede ⚡-Zahlung (Schwarzmarkt-Grammatik), nicht zwei wie das Geld.
## Erst nach ihrer Ankunft läuft die Walze an.
func _on_slot_spin_paid(_machine: int) -> void:
	_sfx(&"slot_spin")
	if table_screen == null:
		return
	table_screen.slot_pay_comet(CasinoStyle.ENERGY)

## Gewonnene Pakete: je Paket ein Licht vom Automaten ins Werkstatt-Lager, dicht
## gestaffelt wie die Frankiermaschinen-Salve. Erst die letzte Ankunft jubelt.
func _fly_slot_packs(packs: Array[Pack], from_px: Vector2) -> void:
	if packs.is_empty():
		return
	var tint: Color = PackIconRenderer.COLORS.get(packs[0].type, CasinoStyle.GOLD_INTENSE)
	var travel := 0.0
	for i in packs.size():
		if i > 0:
			await get_tree().create_timer(STAMP_METEOR_GAP).timeout
		if table_screen == null:
			return
		travel = table_screen.slot_pack_comet(from_px, tint)
	if travel > 0.0:
		await get_tree().create_timer(travel).timeout
	if table_screen != null:
		table_screen.celebrate_workshop_delivery(tint)

## Gewonnener Würfel: er geht denselben EINEN Weg wie jeder andere - ins
## AUSGABEFACH, wo er durch den Fachboden steigt. Gebucht hat das Automaten-Fenster
## längst (stash_die vor der Emission); zur Schale führt keine Leiterbahn, also
## fliegt das Licht ab dem Ader-Kopf als Meteor.
func _fly_slot_die_to_fach(def: DieDefinition, from_px: Vector2) -> void:
	if def == null or table_screen == null \
			or ausgabefach == null or not is_instance_valid(ausgabefach):
		return
	var rect := _fach_rect_px()
	if rect.size.x <= 0.0:
		return  # keine Schale gemessen: er liegt trotzdem längst hinterlegt da
	var launched := run
	ausgabefach.expect_arrival(def)
	var spread := _meteor_index
	_meteor_index += 1
	var travel := table_screen.tray_comet(from_px, rect.get_center(), SLOT_DIE_COLOR, spread)
	get_tree().create_timer(maxf(travel, 0.05)).timeout.connect(func() -> void:
		if run == launched and is_instance_valid(ausgabefach):
			ausgabefach.deliver(def))

## Ernte: je Würfel ein Licht im Basis-Cyan an den Chip der genommenen Kombination;
## mit dem letzten Einschlag zeigt der Chip seinen gewachsenen Grundwert.
func _play_rune_harvest(slots: Array[int], combo_key: String, points: int) -> void:
	if slots.is_empty() or table_screen == null:
		return
	var to_px := _part_socket_px(combo_key, -1)
	var launched := run
	var longest := 0.0
	for slot in slots:
		_flare_runes(slot)
		longest = maxf(longest, table_screen.press_meteor(_die_px_for(slot), to_px, TableScreen.TRAIL_BASE_COLOR))
	get_tree().create_timer(maxf(longest, 0.05)).timeout.connect(func() -> void:
		_pulsing_combos.erase(combo_key)  # der Halt endet auch bei Abbruch
		if run != launched or table_screen == null:
			return
		_refresh_combo_display(combo_key)
		if combo_chips.has(combo_key):
			combo_chips[combo_key].play_arrival_flash()
		table_screen.spawn_gain_number(to_px, "+%d" % points, TableScreen.TRAIL_BASE_COLOR, 1.0, true))

## Los: je Würfel, dessen Los gab, ein Licht an die Glücks-Station.
func _play_rune_lots(slots: Array[int]) -> void:
	if slots.is_empty() or table_screen == null:
		return
	var to_px := table_screen.luck_seat_px()
	if to_px.x < 0.0:
		for slot in slots:
			_flare_runes(slot)
		return
	var launched := run
	var color := Rune.tint_for(Rune.LOT)
	for slot in slots:
		_flare_runes(slot)
		var travel := table_screen.press_meteor(_die_px_for(slot), to_px, color)
		get_tree().create_timer(maxf(travel, 0.05)).timeout.connect(func() -> void:
			if run != launched or table_screen == null:
				return
			table_screen.spawn_gain_number(to_px, "+1 Glück", color, 0.9, true))

## ⚡-Salve aus der Grube auf die bestehende ⚡-Route (Dynamo, Trostpreis, Module).
## Die Energie ist beim Aufruf SCHON gebucht - reine Anzeige. sparks nennt je ⚡ den
## Würfel, dessen Runen beim Abflug lodern (leer = ohne Würfel).
func _play_rune_energy_volley(count: int, sparks: Array[int] = []) -> void:
	var launched := run
	for i in count:
		var slot: int = sparks[i] if i < sparks.size() else -1
		if i == 0:
			_launch_rune_spark(slot)
		else:
			get_tree().create_timer(float(i) * STAMP_METEOR_GAP).timeout.connect(func() -> void:
				if run == launched:
					_launch_rune_spark(slot))

func _launch_rune_spark(slot: int) -> void:
	if slot >= 0 and slot < dice.count():
		_flare_runes(slot)
	_fly_energy_to_capacitor(false)

## Die ⚡-Salve AB HUB: je Energie ein Komet die Hub-Cluster-Ader zur Bank, dicht
## gestaffelt wie der Funkenflug. Die ⚡ sind beim Aufruf SCHON gebucht, hier fliegt
## nur das Licht (book=false); ein Laufwechsel während der Salve lässt den Rest liegen.
## Sie trägt die Kupfer-Energie eines Zuges und den kassierten Wett-Gewinn.
func _play_hub_energy_volley(count: int) -> void:
	if count <= 0 or table_screen == null:
		return
	var launched := run
	for i in count:
		if i == 0:
			_fly_energy_to_capacitor(false)
		else:
			get_tree().create_timer(float(i) * STAMP_METEOR_GAP).timeout.connect(func() -> void:
				if run == launched:
					_fly_energy_to_capacitor(false))

## Spiegelt die Lauf-Übersicht in den Hub - null-tolerant (kein Run/kein Hub).
func _refresh_hub_info() -> void:
	if run == null or table_screen == null or table_screen.hub == null:
		return
	table_screen.hub.set_run_info(run.round_number, run.money, _round_note())
	table_screen.hub.set_block_state(run.block_strip_state())
	table_screen.hub.set_boss_die(run.boss_die_state())
	_refresh_deal_tokens()
	# Medaillon und Pips folgen dem Glück.
	table_screen.hub.set_progress_tier(run.progress_tier())
	table_screen.hub.set_run_values(_run_value_entries())

## Die LAUFWERTE der Startseite: höchstens vier Kacheln, jede erst, wenn sie etwas sagt.
func _run_value_entries() -> Array:
	var colors := HubView.STAT_COLORS
	var entries := []
	var typical := run.typical_score()
	var blind := run.cushion_blind()
	if typical > 0.0 and blind > 0:
		var margin := GameRun.margin_of(typical, blind)
		var percent := roundi((typical / float(blind) - 1.0) * 100.0)
		entries.append({"key": HubView.STAT_AVERAGE, "title": HubView.AVERAGE_TITLE,
			"text": BigNumber.short(typical),
			"sub": "%d %% %s dem Blind" % [absi(percent), "über" if percent >= 0 else "unter"],
			"color": CasinoStyle.MARGIN_COLORS.get(margin, colors[HubView.STAT_AVERAGE]),
			"hint": run.round_average_hint()})
	var growth := run.score_growth()
	if growth > 0.0:
		var caught := run.rounds_until_caught()
		var race := "du führst" if caught < 0 else ("eingeholt" if caught == 0 else "eingeholt in %d Runden" % caught)
		entries.append({"key": HubView.STAT_TREND, "title": HubView.TREND_TITLE,
			"text": BigNumber.factor(growth, 2),
			"sub": "Haus %s · %s" % [BigNumber.factor(run.house_growth(), 2), race],
			"color": colors[HubView.STAT_TREND] if caught < 0 else CasinoStyle.DEAL_MALUS,
			"hint": run.trend_hint()})
	if run.best_hand > 0:
		entries.append({"key": HubView.STAT_BEST, "title": "Beste Hand",
			"text": BigNumber.short(run.best_hand), "sub": "in diesem Lauf", "color": colors[HubView.STAT_BEST],
			"hint": "Die höchste Punktzahl einer einzelnen Hand in diesem Lauf."})
	if run.farkle_count > 0:
		entries.append({"key": HubView.STAT_FUMBLES, "title": "Fumbles",
			"text": BigNumber.short(run.farkle_count),
			"sub": "%s in diesem Block" % BigNumber.short(run.block_fumbles),
			"color": colors[HubView.STAT_FUMBLES], "hint": run.fumble_hint()})
	return entries

## Deal-Marken: was gerade wirkt und wie lange noch - am Hub-Rad UND am oberen
## Grubenrand. Gespiegelt aus EINER Hand, damit die Wirkung auch dort steht, wo
## gewürfelt wird; beide Reihen zeigen dieselben Seiten in derselben Grammatik.
func _refresh_deal_tokens() -> void:
	var sides := run.active_deal_sides()
	table_screen.hub.set_deal_tokens(sides)
	table_screen.set_pit_deal_tokens(sides)

## Deal unterschrieben oder abgerechnet: Hub (Marken + Fahrplan) und die offene
## Wett-Auslage nachziehen - das Quotenpaket ändert Einsätze mitten in der
## Runde, der Setzen-Knopf darf keinen alten Preis versprechen.
func _on_deals_changed() -> void:
	_refresh_hub_info()
	if table_screen != null and table_screen.side_bet_window != null:
		table_screen.side_bet_window.refresh_betting()

## Kopfzeilen-Zusatz der laufenden Runde (die Deals zeigen die Marken).
func _round_note() -> String:
	return GameRun.STRESS_NAME if run.is_boss_round() else ""

func _physics_process(delta: float) -> void:
	if phase != Phase.ROLLING:
		return
	if dice.physics_step(delta, rest_linear_threshold, rest_angular_threshold, rest_time_required):
		_on_roll_finished()

## Wandkontakt eines Würfels: das getroffene Feldsegment blitzt
## aufprallabhängig auf; andere Kontakte (Boden, Würfel↔Würfel) ignorieren wir.
func _on_die_wall_contact(other: Node, body: RigidBody3D) -> void:
	if not other.is_in_group("pit_wall"):
		return
	var speed := body.linear_velocity.length()
	if speed < FIELD_FLASH_MIN_SPEED:
		return
	var strength := clampf((speed - FIELD_FLASH_MIN_SPEED) / (FIELD_FLASH_FULL_SPEED - FIELD_FLASH_MIN_SPEED), 0.0, 1.0)
	dice_pit.flash_wall(other, lerpf(FIELD_FLASH_MIN_STRENGTH, 1.0, strength))

func _unhandled_input(event: InputEvent) -> void:
	if drum_spin_index != -1:
		_handle_drum_spin_input(event)
		return

	if tray_drag_index != -1:
		_handle_tray_drag_input(event)
		return

	if block_drag_row != -1:
		_handle_block_drag_input(event)
		return

	if fach_drag_index != -1:
		_handle_fach_drag_input(event)
		return

	if pit_drag_index != -1:
		_handle_pit_drag_input(event)
		return

	if reorder_drag_index != -1:
		_handle_reorder_input(event)
		return

	if charm_drag_index != -1:
		_handle_charm_drag_input(event)
		return

	if part_drag_key != "":
		_handle_part_drag_input(event)
		return

	if shell_drag_active:
		_handle_shell_drag_input(event)
		return

	if grabbed_stage != null:
		_handle_floating_drag_input(event)
		return

	if _luck_grabbed:
		_handle_luck_drag_input(event)
		return

	# Im Rückblick gehören die Pfeiltasten dem Cursor und Escape dem Schließen -
	# Tastatur erreicht die Fenster-UI nie, sie wird hier weitergereicht.
	if log_open:
		if event.is_action_pressed("ui_cancel"):
			_close_round_log()
			return
		if event.is_action_pressed("ui_left"):
			_log_step(-1)
			return
		if event.is_action_pressed("ui_right"):
			_log_step(1)
			return

	if event.is_action_pressed("ui_cancel"):
		_toggle_title()
		return

	# Der Wurf des LABORS: ein Klick springt ans Ende.
	var labor_click := event as InputEventMouseButton
	if _labor_roll_face >= 0 and labor_click != null and labor_click.pressed \
			and labor_click.button_index == MOUSE_BUTTON_LEFT:
		_skip_labor_roll()
		return

	# DER ZWANG ist MODAL: solange ein Neuzugang seinen Platz schuldet, gehört jede
	# Geste dem Raster - Rad, Zoom-Klick und jedes andere Fenster schweigen.
	if _exchange_forced():
		_handle_forced_exchange_input(event)
		return

	# Die PAKET-AUSWAHL ebenso: das geöffnete Paket will seine Wahl.
	if _pack_choice_modal():
		_handle_pack_choice_input(event)
		return

	# Die BLOCK-ANSICHT ebenso: Rechtsklick oder derselbe Reiter schließt sie.
	if _block_view_row >= 0:
		_handle_block_view_input(event)
		return

	# DER EINBAU ebenso: ein wartendes Modul will seinen Steckplatz.
	if _part_install_forced() or _install_seating:
		_handle_part_install_input(event)
		return

	# Die WAHL des Labors: Tipps auf gültige Dinge gehen ans Labor statt an ihre Geste.
	if _labor_picking and _handle_labor_pick_input(event):
		return

	# Die Freikamera hat KEINEN eigenen Zweig mehr: sie durchläuft dieselbe Kette
	# wie jede Station - erst die Weiterleitung an das, was sichtbar ist, dann die
	# physischen Griffe, und ganz zuletzt der Zonen-Klick als Flug. Rad und
	# Rechtsklick behalten dabei ihre Freikamera-Bedeutung (Zoom bzw. heim), weil
	# _handle_zoom_wheel und zoom_out sie selbst kennen.

	# Das offene Lexikon bekommt das Rad zuerst: über der Hub-Fläche scrollt es
	# den Text, überall sonst bleibt das Rad Kamera.
	if _forward_lexikon_wheel(event):
		return

	# Mausrad: hoch = heranfahren, runter = eine Stufe zurück. Steht hinter den
	# Zieh-Gesten (dort ist das Rad taub) und vor jeder Weiterleitung.
	if event is InputEventMouseButton and event.pressed \
			and (event.button_index == MOUSE_BUTTON_WHEEL_UP
				or event.button_index == MOUSE_BUTTON_WHEEL_DOWN):
		_handle_zoom_wheel(event as InputEventMouseButton)
		return

	# Schwebende Würfel liegen ÜBER dem Werkstattfenster: der Griff danach muss vor
	# die Weiterleitung, sonst schluckt das Fenster den Klick - und vor die
	# Nahsicht, denn ein Würfel ist keine freie Bankfläche.
	# Der Glückswürfel: Doppelklick holt ihn heran, in der Inspektion greift ein Druck ihn.
	if _try_luck_die_click(event):
		return

	if _try_jukebox_click(event):
		return

	if _try_grab_floating_die(event):
		return

	if _try_start_drum_spin(event):
		return

	# Doppelklick aufs Pool-Feld legt aufs RASTER um.
	if _try_pool_double_click(event):
		return

	# Zweite Werkbank-Stufe: VOR der Weiterleitung, sonst verschluckt das
	# Werkstattfenster den Doppelklick.
	if _try_workshop_close_zoom(event):
		return

	# Das Raster füllt eng gerahmt das ganze Bild: sein Rechtsklick muß VOR die
	# Weiterleitung, sonst schluckt ihn der Glas-Viewport - Rechtsklick ist der Weg hinaus.
	if _deck_glass and event is InputEventMouseButton and event.pressed \
			and event.button_index == MOUSE_BUTTON_RIGHT:
		_close_deck_glass()
		return

	# Deal-Wahl: ein Rechtsklick über der Seite BOSS-WÜRFEL dreht den Stempel, statt die
	# Grube zu verlassen - daneben bleibt er der Weg hinaus.
	if _deal_desk_live() and event is InputEventMouseButton and event.pressed \
			and event.button_index == MOUSE_BUTTON_RIGHT and not camera_rig.is_animating \
			and _window_rect(table_screen.hub).has_point(_screen_pixel(event.position)):
		deal_desk.rotate()
		return

	# Display-UI: Mausereignisse über der Hub-Fläche gehen an die Controls AUF
	# dem Display - ein weitergereichter Klick löst keine 3D-Aktion mehr aus.
	if event is InputEventMouse and _forward_screen_mouse(event):
		return

	if not (event is InputEventMouseButton) or not event.pressed:
		return

	if event.button_index == MOUSE_BUTTON_RIGHT:
		# Im Titel-HUD führt Rechtsklick nur eine Karte zurück - der Tisch
		# dahinter bleibt verdeckt, bis das Spiel wirklich startet.
		if camera_rig.mode == CameraRig.Mode.TITLE:
			if title_view.visible:
				title_view.go_back()
			return
		# Im Lexikon geht Rechtsklick den Verweis-Weg zurück: Historie, dann
		# Eintrag -> Index, und erst am Index klappt die Seite zu.
		if lexikon_view != null and lexikon_view.visible \
				and camera_rig.mode == CameraRig.Mode.HUB:
			if not lexikon_view.go_back():
				_close_lexikon()
			return
		# Der Rückblick schließt sich vor der Kamera - erst zurück in die
		# Gegenwart, dann darf man den Zoom verlassen.
		if log_open:
			_close_round_log()
			return
		# Aus der Inspektion führt Rechtsklick EINE Stufe zurück aufs Podest: der
		# Würfel legt sich in seine Schwebe-Ruhelage, abgewählt ist er noch nicht.
		if camera_rig.die_focus:
			_leave_die_focus()
			return
		# Steht ein gewählter Würfel auf dem Podest, wählt Rechtsklick
		# ihn ab: er fliegt in seinen Pool-Sitz zurück.
		if _clear_workshop_target():
			return
		# Die Grube ist während der Runde frei begehbar - der Spieler darf sich
		# umsehen (auch bei liegender Auslage); nur das Bearbeiten der Würfel bleibt
		# bis zum Laden gesperrt und der Wurf bis zur Unterschrift.
		# Aus der Werkbank-Nahsicht geht es eine Stufe zurück, nicht ganz raus.
		if camera_rig.workshop_close:
			camera_rig.zoom_workshop_wide()
			return
		camera_rig.zoom_out()
		return

	if event.button_index != MOUSE_BUTTON_LEFT:
		return

	# Im Titel-HUD gibt es nur die Menü-Knöpfe (die schon weitergereicht sind).
	if camera_rig.mode == CameraRig.Mode.TITLE:
		return

	if is_pit_focused and _try_start_shell_drag(event.position):
		return

	if _try_start_charm_reorder(event.position):
		return

	if _can_toggle_selection():
		var index := _pick_die_index(event.position)
		if index != -1:
			# Druck startet eine MÖGLICHE Zieh-Geste; ob daraus ein Umsortieren
			# oder nur ein Auswahl-Klick wird, entscheidet erst der Weg bis zum
			# Loslassen (dieselbe Logik wie beim Warteschlangen-Würfel).
			pit_drag_index = index
			pit_drag_start_pos = event.position
			pit_is_dragging = false
			camera_rig.set_tilt_locked(true)
			return

	if not _dice_in_motion() and deck_shift_ghosts.is_empty() and _try_start_queue_reorder(event.position):
		return

	if not _dice_in_motion() and _try_start_pool_tray_drag(event.position):
		return

	if not _dice_in_motion() and _try_start_block_drag(event.position):
		return

	if _try_start_part_drag(event.position):
		return

	if _try_declare_combo(event.position):
		return

	_try_zoom_click(event.position)

## Physik-Raycast aus der Kamera durch screen_pos auf mask; leeres Dictionary
## = kein Treffer (oder keine Kamera).
## Prozessor-Fassungen: Heatspreader um Hub und Wertung, Sockel-Rahmen um die Grube.
func _setup_chip_frames(pit_rect: Rect2) -> void:
	var ppw := table_screen.pixels_per_world()
	var hub_rect := Rect2(table_screen.hub.position, table_screen.hub.size)
	# Je Fenster: Gravur, Lippe über dem Rand, Flansch.
	for entry: Array in [[hub_rect, "FUMBLE  FX-6  HUB  ·  L0420B117", 0.3, 0.7],
			[table_screen.score_rect, "FUMBLE  FX-2  ·  B117", 0.14, TableScreen.SCORE_FLANGE_WORLD]]:
		var rect: Rect2 = entry[0]
		var frame := ChipFrameView.new()
		frame.name = "ChipFrame"
		add_child(frame)
		frame.global_position = table_screen.pixel_to_world(rect.get_center())
		frame.setup_spreader(Vector2(rect.size.y, rect.size.x) * 0.5 / ppw,
			CHIP_FRAME_RADIUS, entry[1], entry[2], entry[3])
	var socket := ChipFrameView.new()
	socket.name = "PitSocket"
	add_child(socket)
	socket.global_position = table_screen.pixel_to_world(pit_rect.get_center())
	socket.setup_socket(Vector2(pit_rect.size.y, pit_rect.size.x) * 0.5 / ppw,
		DicePit.CORNER_RADIUS, TableScreen.FRAME_COLOR, DicePit.FLOOR_DROP)
	# Das Loch endet unter dem Rahmen, der Boden darunter trägt das Bild der Grube.
	var inset := (ChipFrameView.SOCKET_IN - 0.06) * ppw
	table_screen.set_sunk_pit(pit_rect.grow(-inset), DicePit.CORNER_RADIUS * ppw - inset,
		DicePit.FLOOR_DROP)
	var pit_floor := MeshInstance3D.new()
	pit_floor.name = "PitFloor"
	var plane := PlaneMesh.new()
	plane.size = Vector2(pit_rect.size.y, pit_rect.size.x) / ppw
	pit_floor.mesh = plane
	pit_floor.material_override = table_screen.sunk_floor_skin()
	pit_floor.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(pit_floor)
	pit_floor.global_position = socket.global_position + Vector3.UP * DicePit.FLOOR_TOP

## Die Höhe der Fläche unter einem Punkt: in der Wurfgrube ihr versenkter Boden.
func _table_y_at(at: Vector3) -> float:
	var d := Vector2(at.x - DicePit.PIT_CENTER.x, at.z - DicePit.PIT_CENTER.z).abs()
	return DicePit.FLOOR_TOP if d.x < DicePit.PIT_HALF_X and d.y < DicePit.PIT_HALF_Z else 0.0

func _ray_pick(screen_pos: Vector2, mask: int) -> Dictionary:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return {}
	var from := camera.project_ray_origin(screen_pos)
	var to := from + camera.project_ray_normal(screen_pos) * 1000.0
	var query := PhysicsRayQueryParameters3D.create(from, to)
	query.collision_mask = mask
	return get_world_3d().direct_space_state.intersect_ray(query)

## Projiziert screen_pos auf eine waagerechte Ebene der Höhe height
## (Vector3 oder null).
func _mouse_on_plane(screen_pos: Vector2, height: float) -> Variant:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return null
	return Plane(Vector3.UP, height).intersects_ray(
		camera.project_ray_origin(screen_pos), camera.project_ray_normal(screen_pos))

## Ein Würfel im Stasis-Feld über der Werkbank; der Aufrufer lässt ihn landen.
## hover muss VOR setup stehen: die Station baut ihre Säule auf diese Höhe.
func _spawn_floating_die(def: DieDefinition, tint: Color, from: Vector3,
		hover: float = ENGRAVE_HOVER) -> FloatingDie:
	var stage := FloatingDie.new()
	stage.name = "FloatingDie"
	stage.hover_height = hover
	add_child(stage)
	stage.setup(def, tint, from)
	ScreenReflection.mark_reflective(stage)  # er schwebt über dem Werkbank-Glas
	return stage

## Landepunkt über einem Display-Pixel: auf die Tischfläche zurückprojiziert und
## senkrecht auf Schwebehöhe gehoben. Der ANKER ist der Projektor, nicht der
## Körper - die Station steht auf dem Glas, also in derselben Ebene wie das Netz,
## und zwei Dinge in einer Ebene treffen unter JEDER Kamera dasselbe Pixel. Darum
## braucht dieser Platz keine Kamera und keinen Ausgleich.
## height: die Höhe der KÖRPERMITTE über der Fläche; ein Körper, der auf dem Glas
## LIEGEN soll, übergibt seine halbe Kantenlänge (0 = die Kassette hebt sich selbst).
func _bench_hover_target(px: Vector2, height: float = ENGRAVE_HOVER) -> Vector3:
	return table_screen.pixel_to_world(px) + Vector3.UP * height

## DIE SERIE IST DURCH. Hier steht der EINE Aufräum-Pfad der Zeremonie - Endzustand
## zuerst (Strom, Netz und Funken fort, der gebuchte Stand auf dem Würfel), dann der
## SCHLAG auf den Würfel in der Kammer. Rein visuell; GameRun hat beim Prägen gebucht.
func _on_series_applied(result: Dictionary, _from_px: Vector2) -> void:
	_settle_transfer()
	if result.is_empty() or bench_stage == null or not is_instance_valid(bench_stage):
		return
	bench_stage.pulse()

#region DIE ÜBERTRAGUNG
# Die Zeremonie des Prägens als KÖRPER: der Boden unter dem Podest SINKT und nimmt den
# Würfel in die KAMMER mit, die belegten Scheiben VERRIEGELN, die KABEL klemmen an, ein
# STROM läuft von Scheibe 1 bis ans Ende der Walze. Jede Karte, die er passiert, flammt
# auf, gibt ihre Zellen an das mitreitende LICHT-NETZ ab und BRENNT AUS. Am Ende läuft
# der Puls durch die Kabel in den Würfel; danach steigt der Würfel, der Boden schließt. Den TAKT gibt das Fenster,
# gefahren wird hier - ui/ faßt nie Körper an. Der EINE Aufräum-Pfad ist _settle_transfer.

## Die Karten, die der Strom schon gelesen hat und die gerade ausbrennen - sie sind
## aus socket_cells ausgetragen, also führt sie diese Liste, damit der Aufräum-Pfad
## sie mitnimmt.
var _burning_cards: Array[DataCellView] = []
## Haben die Funken schon eingeschlagen?
var _transfer_struck := false

## Das Prägen beginnt: Strom, Netz und Funken der vorigen Zeremonie fahren nie mit.
func _on_press_started() -> void:
	_sfx(&"bench_press")
	_land_bench_hard()  # fliegt er noch aufs Podest, steht er jetzt dort
	_press_gen += 1
	_drop_light_net()
	_drop_sparks()
	_drop_cables()
	# Schon die BUCHUNG leert die Reihe - ohne diese Marke flöge er aufs Podest zurück.
	_transferring = true
	_release_failed_press.call_deferred(_press_gen)

## Das Prägen hat nichts gebucht: die Marke fällt, der Abgleich läuft wieder.
func _release_failed_press(generation: int) -> void:
	var workshop: WorkshopView = table_screen.workshop_window if table_screen != null else null
	if generation != _press_gen or (workshop != null and is_instance_valid(workshop) \
			and workshop.burning()):
		return
	_transferring = false
	_sync_bench_migration()

## DER VOR-TAKT: das Loch öffnet, die Tore fahren auseinander, und der Würfel sinkt
## SENKRECHT in die Kammer.
func _on_chamber_opening(time: float) -> void:
	var workshop: WorkshopView = table_screen.workshop_window if table_screen != null else null
	if drum != null and is_instance_valid(drum):
		drum.raise_heads(time)  # die Leseköpfe steigen aus der Leiste
	var stage := bench_stage
	if workshop == null or not is_instance_valid(workshop) \
			or stage == null or not is_instance_valid(stage):
		return
	if grabbed_stage == stage:
		grabbed_stage = null
	_chamber_open = true
	_open_chamber_hole()
	_ride_chamber_doors(1.0, time)
	stage.set_process(false)  # kein Wippen in der Kammer
	stage.ride_to(_bench_podium_target(workshop), time)
	_sync_bench_reflection()

## DER NACH-TAKT: der Würfel steigt mit seinem neuen Stand, die Tore schließen.
func _on_chamber_closing(time: float) -> void:
	var workshop: WorkshopView = table_screen.workshop_window if table_screen != null else null
	if not _chamber_open or workshop == null or not is_instance_valid(workshop):
		return
	_chamber_open = false  # Endzustand zuerst: die Fahrt ist nur der Weg nach oben
	if drum != null and is_instance_valid(drum):
		drum.sink_heads(time)
	_ride_chamber_doors(0.0, time)
	var stage := bench_stage
	if stage != null and is_instance_valid(stage):
		var tween := stage.ride_to(_bench_podium_target(workshop), time)
		if tween != null:
			tween.finished.connect(func() -> void:
				if is_instance_valid(stage) and not _chamber_down():
					stage.set_process(true))

## DIE SCHEIBEN VERRIEGELN: von Scheibe 1 an gestaffelt blitzt jede belegte auf und
## ihre Karte flammt mit - keine bewegt sich. Zugleich zündet der Strom über Scheibe 1.
func _on_slices_locked(time: float) -> void:
	_transferring = true
	_transfer_struck = false
	_sync_step_hover(-1)  # kein Zeiger hebt mehr eine Karte
	var workshop: WorkshopView = table_screen.workshop_window if table_screen != null else null
	if drum != null and is_instance_valid(drum) and workshop != null \
			and is_instance_valid(workshop):
		drum.light_on(_series_tint(workshop))
		drum.light_to(_stream_stop(-1), time)
	_lock_slices(_press_gen, run)  # nicht erwartet: der Ripple läuft für sich
	if workshop != null and is_instance_valid(workshop):
		_dock_cables(workshop)

## DAS GERÜST GREIFT ZU: der Würfel in der Kammer steht still, und aus den acht Ecken
## des Rahmenwürfels fahren die Streben an seine Ecken.
func _dock_cables(workshop: WorkshopView) -> void:
	var stage := bench_stage
	if chamber_rig == null or not is_instance_valid(chamber_rig) \
			or stage == null or not is_instance_valid(stage) or stage.faces == null \
			or not _chamber_open:
		return
	if grabbed_stage == stage:
		grabbed_stage = null
	stage.set_process(false)  # kein Wippen, solange die Kabel an ihm hängen
	stage.die.global_position = _stage_rest(stage)
	var plan := ChamberRigView.cable_plan(workshop.burn_projection(), true)
	# Er richtet sich in seine Ruhelage: so zeigt jede Würfelecke auf ihre Kammerecke.
	var rest := FloatingDie.rest_pose()
	var faces_in_die := stage.die.global_basis.orthonormalized().inverse() \
		* stage.faces.global_basis.orthonormalized()
	stage.pose_to(rest, CABLE_SQUARE_TIME)
	chamber_rig.dock(stage.center(), rest * faces_in_die, plan, CABLE_DOCK_TIME, CABLE_SQUARE_TIME)

func _drop_cables() -> void:
	if chamber_rig != null and is_instance_valid(chamber_rig):
		chamber_rig.settle_hard()
	if drum != null and is_instance_valid(drum):
		drum.heads_hard()  # kein Lesekopf bleibt stehen

func _lock_slices(generation: int, launched: GameRun) -> void:
	var locked := 0
	for i in socket_cells.size():
		if run != launched or generation != _press_gen:
			return
		var cell := _socket_cell(i)
		if cell == null:
			continue  # eine leere Scheibe verriegelt nicht
		if locked > 0:
			await get_tree().create_timer(WorkshopView.LOCK_STAGGER).timeout
			if run != launched or generation != _press_gen:
				return
		cell.set_hovered(false)
		cell.flare()
		_sfx(&"slice_lock", 0.0, 1.0 + 0.05 * locked)
		if drum != null and is_instance_valid(drum):
			drum.flash(i)
			drum.lay_head(i)  # der Kopf klappt flach auf die Karte
		locked += 1

## Der Strom hat Scheibe index erreicht: ihre Karte flammt auf, gibt ihre Zellen ab
## und BRENNT AUS, das LICHT-NETZ tickt auf den neuen Stand - und der Strom zieht zur
## nächsten Scheibe, nach der letzten bis ans Ende der Walze vor der Kammer.
func _on_stream_passed(index: int, faces: Array, values: Array, glyph: String,
		time: float) -> void:
	_sfx(&"light_pass", 0.0, pow(2.0, [0, 3, 5, 7, 10, 12][mini(index, 5)] / 12.0))
	var cell := _take_socket_cell(index)
	if cell != null:
		cell.set_net_drained(_drained_mask(faces))  # idempotent
		cell.flare()
		_burn_out_card(cell, time, _press_gen, run)  # nicht erwartet
	if _light_net == null or not is_instance_valid(_light_net):
		_spawn_light_net()
	if _light_net != null and is_instance_valid(_light_net):
		_light_net.tick_to(values, LIGHT_TICK_TIME)
		if glyph == "":
			_light_net.strike()
		else:
			_light_net.punch(glyph)
	if drum != null and is_instance_valid(drum):
		drum.read_head(index)
		drum.light_to(_stream_stop(index), time)
	if chamber_rig != null and is_instance_valid(chamber_rig):
		chamber_rig.tick()

## Wo der Strom nach Scheibe after steht: über der nächsten BELEGTEN, nach der letzten
## am Ende der Walze - über leere Scheiben läuft er hinweg.
func _stream_stop(after: int) -> Vector3:
	var workshop: WorkshopView = table_screen.workshop_window if table_screen != null else null
	if workshop != null and is_instance_valid(workshop):
		for card: Dictionary in workshop.burning_cards():
			var slot := int(card.get("slot", -1))
			if slot > after:
				return drum.light_stop(slot)
	return drum.end_point() + Vector3.UP * DrumView.LIGHT_RISE

## Die gelesene Karte ist verbraucht: sie dimmt, löst sich auf und ist fort, bevor
## der Strom die nächste Scheibe erreicht.
func _burn_out_card(cell: DataCellView, time: float, generation: int,
		launched: GameRun) -> void:
	_burning_cards.append(cell)
	_sfx(&"card_burnout")
	cell.set_dimmed(true)
	cell.dematerialize()
	await get_tree().create_timer(maxf(time, 0.0)).timeout
	if run != launched or generation != _press_gen:
		return
	_burning_cards.erase(cell)
	_free_data_cell(cell)

## DER EINSCHLAG: am Ende der Walze geht der Strom in die KABEL der Kammer - ein Puls
## läuft durch jedes in seine Ecke, und dort steht der Würfel mit seinem GEBUCHTEN Stand.
func _on_stream_struck(time: float) -> void:
	var workshop: WorkshopView = table_screen.workshop_window if table_screen != null else null
	_drop_light_net()  # es IST in die Kabel gegangen
	if drum != null and is_instance_valid(drum):
		drum.light_off()
		drum.sink_heads()
	if workshop == null or not is_instance_valid(workshop):
		return
	# Der Strom läuft durch die KABEL in den Würfel - die Seiten mit Bonus blitzen.
	var projection := workshop.burn_projection()
	var hits: Array[int] = []
	for face in StampNet.FACES:
		if _face_bonus(projection, face) != 0:
			hits.append(face)
	if chamber_rig != null and is_instance_valid(chamber_rig):
		chamber_rig.pulse(time)
	_strike_die(hits, time, _press_gen, run)  # nicht erwartet

## Beim Einschlag steht der gebuchte Stand da - ALLE Seiten auf einmal -, die
## getroffenen blitzen grün, und der Würfel pulst.
func _strike_die(hits: Array[int], delay: float, generation: int,
		launched: GameRun) -> void:
	await get_tree().create_timer(maxf(delay, 0.0)).timeout
	if run != launched or generation != _press_gen:
		return
	_transfer_struck = true
	_drop_sparks()
	if chamber_rig != null and is_instance_valid(chamber_rig):
		chamber_rig.release(CABLE_RELEASE_TIME)
	var stage := bench_stage
	if stage == null or not is_instance_valid(stage) or stage.def == null:
		return
	stage.apply_definition(stage.def)
	stage.pulse()
	_sfx(&"light_strike")
	if stage.emitter != null and is_instance_valid(stage.emitter):
		stage.emitter.ripple()
	if stage.faces == null or not is_instance_valid(stage.faces):
		return
	for face in hits:
		stage.faces.set_face_number_tint(face, REVEAL_FLASH_COLOR)
	await get_tree().create_timer(SERIES_FLASH_TIME).timeout
	if run != launched or generation != _press_gen:
		return
	if stage != null and is_instance_valid(stage) and stage.faces != null \
			and is_instance_valid(stage.faces):
		stage.faces.reset_number_tints()

## Der Bonus, den die Serie auf diese Seite geschrieben hat (0 = keiner) - die
## Projektion sagt es selbst, hier wird keine Regel nachgebaut.
static func _face_bonus(projection: Dictionary, face: int) -> int:
	var bonus: Array = projection.get("bonus", [])
	return int(bonus[face]) if face >= 0 and face < bonus.size() else 0

## Das LICHT-NETZ entsteht auf der Strom-Ebene und REITET von da an mit ihr.
func _spawn_light_net() -> void:
	var workshop: WorkshopView = table_screen.workshop_window if table_screen != null else null
	if workshop == null or not is_instance_valid(workshop) or drum == null \
			or not is_instance_valid(drum):
		return
	_drop_light_net()
	var net := LightNetView.new()
	add_child(net)
	net.setup(_series_tint(workshop), _series_energy(workshop))
	drum.attach_to_light(net)
	net.position = Vector3.ZERO
	_light_net = net

## Der TON des Stroms: die Sorte der WERT-Karten (Operatoren sind amber, die
## Farbtrennung der Serie) - die Karten der laufenden Zeremonie sagen es selbst.
func _series_tint(workshop: WorkshopView) -> Color:
	for card: Dictionary in workshop.burning_cards():
		if String(card.get("operator", "")) != "" or String(card.get("catalyst", "")) != "":
			continue
		return PackDrawerView.tint_of(String(card.get("sort", "")), "",
			card.get("net", []), bool(card.get("blank", false)))
	return PressNetView.VALUE_TINT

## ... und seine INTENSITÄT: die höchste Paketgröße der Serie, dieselbe Leiter, die
## jede Kassette liest.
func _series_energy(workshop: WorkshopView) -> float:
	var tier := 0
	for card: Dictionary in workshop.burning_cards():
		tier = maxi(tier, int(card.get("tier", 0)))
	return DataCellView.TIER_ENERGY[clampi(tier, 0,
		DataCellView.TIER_ENERGY.size() - 1)]

## Die gemeldeten Seiten als Maske, wie sie die Kassette erwartet - eine Liste von
## Seiten-Indizes läse sich dort als Wahrheitswerte und träfe die falschen Zellen.
static func _drained_mask(faces: Array) -> Array:
	var mask: Array[bool] = []
	for face in StampNet.FACES:
		mask.append(faces.has(face))
	return mask

## Ein harter Abbruch mitten in der Übertragung: das Fenster springt ans Ende, und
## sein series_applied räumt über _settle_transfer.
func _skip_transfer() -> void:
	var workshop: WorkshopView = table_screen.workshop_window if table_screen != null else null
	if workshop != null and is_instance_valid(workshop) and workshop.burning():
		workshop.skip_ceremony()

## Der EINE Aufräum-Pfad der Zeremonie, HART: Strom, Netz und Funken sind fort, jede
## noch liegende oder brennende Karte fällt weg, die Kammer ist zu, und der Würfel steht
## mit seinem GEBUCHTEN Stand auf dem Podest.
func _settle_transfer() -> void:
	_skip_transfer()  # läuft das Fenster noch, kommt es über series_applied hierher
	_press_gen += 1
	_hovered_step = -1  # die überfahrene Scheibe ist mit ihrer Karte fort
	_drop_light_net()
	_drop_sparks()
	_drop_cables()
	_close_chamber_hard()
	if bench_stage != null and is_instance_valid(bench_stage) and not bench_stage.is_flying():
		bench_stage.set_process(true)  # die Kabel sind ab, er wippt wieder
	if drum != null and is_instance_valid(drum):
		drum.light_off()
	_settle_carries()  # ein noch fliegender Trage-Bogen steht erst hart
	for cell in socket_cells:
		_free_data_cell(cell)
	socket_cells.clear()
	socket_uids.clear()
	for burning in _burning_cards:
		_free_data_cell(burning)
	_burning_cards.clear()
	var was_transferring := _transferring
	_transferring = false
	_transfer_struck = false
	if bench_stage != null and is_instance_valid(bench_stage) and bench_stage.def != null:
		bench_stage.apply_definition(bench_stage.def)
		if bench_stage.faces != null and is_instance_valid(bench_stage.faces):
			bench_stage.faces.reset_number_tints()
	_rebuild_podium_puck()
	if was_transferring:
		_sync_bench_migration()  # eine Abwahl während der Zeremonie holt er jetzt nach

func _drop_light_net() -> void:
	if _light_net == null:
		return
	if is_instance_valid(_light_net):
		_light_net.settle()
		if _light_net.get_parent() != null:
			_light_net.get_parent().remove_child(_light_net)
		_light_net.queue_free()
	_light_net = null

func _drop_sparks() -> void:
	for spark in _sparks:
		if spark != null and is_instance_valid(spark):
			spark.settle()
			remove_child(spark)
			spark.queue_free()
	_sparks.clear()

## Die Karte der Scheibe index (null = keine) - und dieselbe AUSGETRAGEN, damit der
## Sockel-Schreiber sie nicht neu bestückt. Die Indizes der übrigen bleiben stehen.
func _socket_cell(index: int) -> DataCellView:
	if index < 0 or index >= socket_cells.size():
		return null
	var cell: DataCellView = socket_cells[index]
	return cell if cell != null and is_instance_valid(cell) else null

func _take_socket_cell(index: int) -> DataCellView:
	var cell := _socket_cell(index)
	if index >= 0 and index < socket_cells.size():
		socket_cells[index] = null
		if index < socket_uids.size():
			socket_uids[index] = 0
	return cell

#endregion

# --- Schwebende Würfel in der Hand -----------------------------------------------
# Ein schwebender Würfel IST die Ansicht: der ERSTE Tipp stellt ihn aufs Podest, der
# ZWEITE holt ihn heran (die INSPEKTION), und dort dreht ihn das Ziehen. Getroffen
# wird über die Bildschirm-Projektion; die Würfel tragen keine Kollisionsform.

## Der schwebende Würfel unter dem Bildschirmpunkt (null = keiner). In der
## Inspektion kommt nur der herangeholte in Frage - die anderen stehen außerhalb.
func _stage_under(screen_pos: Vector2) -> FloatingDie:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return null
	if camera_rig.die_focus:
		if focused_stage != null and is_instance_valid(focused_stage) \
				and focused_stage.under(camera, screen_pos):
			return focused_stage
		return null
	return _bench_stage_under(screen_pos)

## Druck auf einen schwebenden Würfel: er liegt ÜBER dem Werkstattfenster, der
## Griff muss also vor die Maus-Weiterleitung - sonst schluckt das Fenster den
## Klick.
func _try_grab_floating_die(event: InputEvent) -> bool:
	if camera_rig.is_animating:
		return false
	# Der gewählte Würfel ist ein Griff der WERKSTATT: er antwortet nur an ihrer
	# Station (Spieler-Entscheid 2026-09-11) - auf dem PODEST neben dem Pool auch an
	# der Pool-Station. Aus der Ferne bleibt der Klick der Flug.
	if _transferring:
		return false  # an den Kabeln dreht ihn niemand
	if not _felt_pick_live(CameraRig.Mode.WORKSHOP) \
			and not _felt_pick_live(CameraRig.Mode.POOL):
		return false
	var button := event as InputEventMouseButton
	if button == null or not button.pressed or button.button_index != MOUSE_BUTTON_LEFT:
		return false
	var stage := _stage_under(button.position)
	if stage == null:
		return false
	# Doppelklick auf den Podest-Würfel holt ihn HERAN (INSPEKTION), statt einen
	# Dreh-Griff zu starten; der Ein-Tipp gehört dem Drehen.
	if button.double_click and not camera_rig.die_focus and stage == bench_stage:
		_focus_floating_die(stage)
		return true
	grabbed_stage = stage
	grab_start = button.position
	grab_moved = false
	return true

## Die Geste am gegriffenen Würfel: Ziehen dreht ihn (in der INSPEKTION UND am
## Podest, wo er an Ort dreht). Ein Ein-Tipp löst nichts aus - herangeholt wird per
## Doppelklick, und ein Weg macht aus keiner Geste eine Wahl.
func _handle_floating_drag_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var motion := event as InputEventMouseMotion
		if not grab_moved and motion.position.distance_to(grab_start) > ENGRAVE_DRAG_THRESHOLD:
			grab_moved = true
		if grab_moved:
			grabbed_stage.spin(motion.relative, get_viewport().get_camera_3d())
		return
	var button := event as InputEventMouseButton
	if button == null or button.pressed or button.button_index != MOUSE_BUTTON_LEFT:
		return
	grabbed_stage = null

## Der ZWEITE Tipp holt den Podest-Würfel HERAN: super nah, die Kamera steht still,
## und ab hier dreht ein Zug ihn. Es ist ein TEMPORÄRER Rahmen wie bei der
## Glas-Ansicht - kein Moduswechsel, also wählt der eigene Zoom das Podest nicht ab.
func _focus_floating_die(stage: FloatingDie) -> void:
	if stage == null or not is_instance_valid(stage) or camera_rig.die_focus:
		return
	focused_stage = stage
	_die_focus_home = camera_rig.camera_pose()
	camera_rig.set_tilt_locked(true)
	# Halbe Raumdiagonale: so passt der Würfel in JEDER Drehung ins Bild.
	var half := DieBuilder.HALF_EXTENT * DiceTrayView.DIE_SCALE * sqrt(3.0)
	camera_rig.zoom_die_focus(stage.center(), half)
	stage.pose_to(CameraRig.die_focus_basis(), CameraRig.ZOOM_DURATION)

## Eine Stufe zurück aufs Podest: der Würfel legt sich in seine Schwebe-Ruhelage,
## die Kamera an die gemerkte Station. Idempotent - Rechtsklick, Rad und der harte
## Weg gehen alle hier durch, und ein vergessenes Zuhause fliegt nicht.
func _leave_die_focus() -> void:
	var stage := focused_stage
	focused_stage = null
	if stage != null and is_instance_valid(stage):
		stage.pose_to(FloatingDie.rest_pose(), CameraRig.ZOOM_DURATION)
	if _luck_focused:
		_luck_focused = false
		_luck_grabbed = false
		if luck_die_view != null:
			luck_die_view.rest_to(CameraRig.ZOOM_DURATION)
	var home := _die_focus_home
	_die_focus_home = {}
	if not camera_rig.die_focus:
		return
	camera_rig.zoom_die_focus_out()
	camera_rig.release_tilt_immediately()
	if not home.is_empty():
		camera_rig.restore_pose(home)

## Die Werkstatt hat ihre Bühne neu gelegt: der schwebende Würfel zieht nach.
func _on_die_stages_changed() -> void:
	_rebuild_bench_stage()
	_rebuild_podium_puck()  # der leere Puck folgt demselben Layout
	_sync_data_cells()  # Magazin-Kassetten und Schlitze hängen am selben Layout

## Der Spieler hat im Raster gewählt, gewechselt oder abgewählt: der Zielwürfel
## fährt auf die Bühne bzw. denselben Weg zurück in den Pool.
func _on_workshop_die_chosen(die: DieDefinition) -> void:
	if die != null:
		_sfx(&"bench_target")
	_sync_bench_migration()
	if _deck_glass:
		_show_deck_glass_window()  # der Gold-Saum im Raster folgt der Wahl

## Das ZIEL der Serie hat gewechselt (erste Karte, letzte Karte, Prägen): der
## Würfel bleibt, wo er ist - der Abgleich bestätigt es nur.
func _on_workshop_target_changed(_die: DieDefinition) -> void:
	_sync_bench_migration()

## Die WAHL eines Würfels - EIN Weg für beide Tipps (Pool-Körper und Raster-Zelle).
## Sie wohnt im Fenster: derselbe wählt ab, ein anderer wechselt.
func _choose_workshop_target(die: DieDefinition) -> void:
	var workshop: WorkshopView = table_screen.workshop_window if table_screen != null else null
	if workshop != null and is_instance_valid(workshop):
		workshop.choose_die(die)

# --- Das PODEST: EIN Würfel fliegt aus dem Pool herauf ------------------------------
# Der gewählte Würfel liegt im Pool, bis der Spieler ihn ANTIPPT - dann fliegt er aufs
# PODEST, ob Karten stecken oder nicht; beim PRÄGEN sinkt er in die KAMMER darunter und
# steigt wieder. Wo er steht, sagt _bench_die: der Bühnen-Körper ist ein FloatingDie, der
# Pool-Körper der Tray-Slot selbst - nie beide zugleich sichtbar. Den PLATZ nennt das
# FENSTER (podium_stage_center).

## Der Würfel, der aus dem Pool heraus gehört (null = keiner): der gewählte - an jeder
## Station (die Fahrt wartet ohnehin auf den stehenden Vorrat).
func _wanted_bench_die() -> DieDefinition:
	var workshop: WorkshopView = table_screen.workshop_window if table_screen != null else null
	if workshop == null or not is_instance_valid(workshop) or not workshop.visible:
		return null
	# Braucht eine Öffnung die Zone, wartet er gewählt in seinem Pool-Sitz.
	if _zone_busy():
		return null
	return workshop.seated_die()

## Wählt den gewählten Würfel ab (true = es stand einer). Die Abwahl geht durch das
## FENSTER - dort wohnt die Wahl.
func _clear_workshop_target() -> bool:
	var workshop: WorkshopView = table_screen.workshop_window if table_screen != null else null
	if workshop == null or not is_instance_valid(workshop) or workshop.chosen_die() == null:
		return false
	workshop.clear_choice()
	return true

## Der Steady-State-Schreiber der BÜHNE: steht der Zielwürfel dort, hat er genau
## EINEN Körper über seinem Netz, sonst keinen. Wer schon steht, bleibt DERSELBE
## Körper und wandert nur (das Netz rückt beim Neuaufbau des Fensters). Eine
## laufende Fahrt führt ihre eigene Bühne - der Schreiber faßt sie nicht an.
func _rebuild_bench_stage() -> void:
	var workshop: WorkshopView = table_screen.workshop_window if table_screen != null else null
	if workshop == null or not is_instance_valid(workshop):
		return
	if _bench_riding:
		return
	# Ein Körper des falschen Würfels wird neu gestellt, nicht umgesetzt.
	if bench_stage != null and is_instance_valid(bench_stage) \
			and bench_stage.def != _bench_die:
		_free_stage(bench_stage)
		bench_stage = null
	if _bench_die == null:
		if bench_stage != null and is_instance_valid(bench_stage) and bench_stage.visible:
			bench_stage.dematerialize()
		return
	# Der Platz steht erst nach dem Layout des Fensters fest - und ZWEI Bilder weit:
	# nach einem Neuaufbau hat der Kasten im ersten Bild erst seine Kinder, aber noch
	# keine sortierten Rechtecke.
	var launched := run
	var generation := _bench_gen
	await get_tree().process_frame
	if not is_instance_valid(workshop) or run != launched or run == null:
		return  # Laufwechsel während des Bildes: der nächste Aufbau räumt selbst auf
	await get_tree().process_frame
	if not is_instance_valid(workshop) or run != launched or run == null:
		return
	if generation != _bench_gen or _bench_riding or _bench_die == null:
		return
	var target := _bench_podium_target(workshop)
	if target == Vector3.ZERO:
		return
	if bench_stage != null and is_instance_valid(bench_stage):
		if bench_stage.visible:
			if not bench_stage.stands_at(target):
				bench_stage.move_to(target, PACK_MOVE_TIME)
			return
		bench_stage.land_at(target, 0.0)
		bench_stage.materialize()
		return
	bench_stage = _spawn_floating_die(_bench_die, CLAMP_EMITTER_TINT, target,
		CLAMP_HOVER)
	_sync_bench_reflection()
	bench_stage.land_at(target, 0.0)
	bench_stage.materialize()

## Der Weltpunkt des Würfels: über dem Podest-Anker schwebend, bei offener Kammer genau
## in ihrer Mitte darunter (ZERO = das Podest steht gerade nicht).
func _bench_podium_target(workshop: WorkshopView) -> Vector3:
	var center := workshop.podium_stage_center()
	if center.x < 0.0:
		return Vector3.ZERO
	if _chamber_open:
		return table_screen.pixel_to_world(center) + Vector3.DOWN * CHAMBER_DIE_DROP
	return _bench_hover_target(center, CLAMP_HOVER)

## Der LEERE Puck des Podests: steht der Würfel dort, weicht er. Idempotent.
var podium_stage: StasisEmitter

func _rebuild_podium_puck() -> void:
	var workshop: WorkshopView = table_screen.workshop_window if table_screen != null else null
	if workshop == null or not is_instance_valid(workshop):
		return
	podium_stage = _seat_podium_puck(podium_stage, "PodiumStage",
		_bench_hover_target(workshop.podium_stage_center(), CLAMP_HOVER)
			if workshop.podium_stage_center().x >= 0.0 else Vector3.ZERO,
		_bench_die == null and not _zone_picture_open)

## Der EINE Schreiber des Pucks. Die Station steht auf der Fläche (Y=0) - der
## Anker ist der Projektor, nicht ein schwebender Körper (_bench_hover_target).
func _seat_podium_puck(puck: StasisEmitter, puck_name: String, at: Vector3,
		shown: bool) -> StasisEmitter:
	if at == Vector3.ZERO:
		return puck
	if puck == null or not is_instance_valid(puck):
		puck = StasisEmitter.new()
		puck.name = puck_name
		add_child(puck)
		puck.build(CLAMP_HOVER, DiceTrayView.DIE_SCALE, CLAMP_EMITTER_TINT)
		ScreenReflection.mark_reflective(puck)
	# Fährt er mit der Zone, gehört sein Ort der Hebebühne; wer nicht mitfährt, taucht
	# während der Fahrt nicht über dem offenen Loch auf.
	var riding := _zone_ride_bodies.has(puck)
	if not riding:
		puck.global_position = at - Vector3.UP * CLAMP_HOVER
	puck.visible = shown and (riding or not _zone_riding())
	return puck

# --- Die FAHRT Pool <-> Bühne (TRAGE-BOGEN) --------------------------------------
# Die Zielwahl ist ein SPIELER-Zug, also fliegt der Würfel ÜBER dem Tisch: EIN
# Körper reist im flachen Bogen vom Pool-Sitz auf das Podest und zurück (Welle T,
# 2026-09-05 - davor sank er durch ein Loch und stieg durch ein zweites). Der
# Ort-Zustand kippt beim ABFLUG (der Sitz wird leer, sobald der Träger fliegt) bzw.
# bei der ANKUNFT - ein Würfel wird nie zweimal gezeigt. Der EINE Aufräum-Pfad ist
# _reset_bench_migration_hard.

## Der EINE Schreiber des ORTS: welcher Würfel aus dem Pool heraus auf dem Podest steht
## (null = keiner). Er zieht den leeren Puck mit.
func _seat_bench_place(die: DieDefinition) -> void:
	_bench_die = die
	_rebuild_podium_puck()
	_sync_bench_reflection()

## In der offenen KAMMER steht der Würfel unter dem Tisch - dort spiegelt er nicht.
func _sync_bench_reflection() -> void:
	if bench_stage != null and is_instance_valid(bench_stage):
		ScreenReflection.set_reflective(bench_stage, not _chamber_down())

## Der EINE Abgleich: auf der Bühne steht, was das Fenster als Ziel meldet - und nur
## an der Werkstatt-Station. Idempotent und überspringt eine laufende Fahrt; jede
## fertige Fahrt gleicht erneut ab, wer also mitten in der Fahrt umwählt oder die
## Werkstatt verläßt, kehrt um, sobald sein Bein steht.
func _sync_bench_migration() -> void:
	if run == null or not _pool_standing or pool_tray_view == null or table_screen == null:
		return
	if _bench_riding or _transferring:
		return  # die Übertragung holt den Abgleich mit ihrem Aufräum-Pfad nach
	var wanted := _wanted_bench_die()
	if wanted == _bench_die:
		return
	# Räumen und Holen ZUGLEICH (Spieler-Wunsch 2026-09-11): der Alte fliegt heim,
	# während der Neue schon kommt - ein Wechsel dauert EINE Fahrt, nicht zwei.
	if _bench_die != null:
		if _bench_homing != null:
			return  # es fliegt schon einer heim; seine Landung gleicht erneut ab
		_ride_bench_to_pool(_bench_die)
	# Wer gerade heimfliegt, wird nicht im selben Zug wieder geholt - er stünde
	# zweimal da. Seine Landung ruft den Abgleich erneut.
	if wanted != null and wanted != _bench_homing:
		_ride_bench_from_pool(wanted)

## Pool -> Bühne: der Würfel HEBT AB. Sein Sitz wird in demselben Bild leer, in dem
## der fliegende Körper an dessen Platz entsteht (nie zweimal gezeigt), und der
## Träger reist im TRAGE-BOGEN über den Tisch aufs Podest. Fire-and-forget.
func _ride_bench_from_pool(die: DieDefinition) -> void:
	if die == null:
		return
	# Fahrmarke SOFORT setzen - ein zweiter Trigger im selben Bild (Zielwahl UND
	# Kamerawechsel) sieht sie dann als fahrend und überspringt sie.
	_bench_riding = true
	var launched := run
	var generation := _bench_gen
	var workshop: WorkshopView = table_screen.workshop_window
	var bench_at := Vector3.ZERO
	if workshop != null and is_instance_valid(workshop) and workshop.bench_open():
		# Der Platz steht erst nach dem Layout des Fensters fest - zwei Bilder weit.
		await get_tree().process_frame
		await get_tree().process_frame
		if run != launched or generation != _bench_gen or not is_instance_valid(workshop) \
				or not _pool_standing or not workshop.bench_open():
			_bench_riding = false
			return
		bench_at = _bench_podium_target(workshop)
	# Der ABFLUG-Platz: der Sitz des Würfels im Pool - gerechnet, nie am Körper
	# gemessen. Ohne Sitz (er liegt gar nicht im Vorrat) startet er am Podest selbst.
	var seat := _pool_tray_source().find(die)
	var from := bench_at
	if seat >= 0 and pool_tray_view != null and seat < pool_tray_view.slot_roots.size():
		from = pool_tray_view.slot_home_position(seat, true)
	_seat_bench_place(die)  # ab jetzt LEER im Pool, er gehört dem Podest
	_refresh_deck_trays()  # der Schreiber bestätigt die Pool-Lücke
	if bench_at == Vector3.ZERO:
		# Kein Netz gemessen (Fenster noch ohne Layout): der Körper erscheint hart,
		# sobald es steht - _rebuild_bench_stage zeigt Ort == BÜHNE.
		_bench_riding = false
		_rebuild_bench_stage()
		_sync_bench_migration()  # wer derweil umwählte, kehrt um
		return
	var stage := _spawn_floating_die(die, CLAMP_EMITTER_TINT, from, CLAMP_HOVER)
	_free_stage(bench_stage)  # ein Rest der vorigen Wahl steht hier nie
	bench_stage = stage
	_sync_bench_reflection()
	stage.set_process(false)  # kein Eigen-Wippen, solange der Bogen ihn führt
	var tween := stage.carry_to(bench_at, BENCH_CARRY_TIME, BENCH_CARRY_PEAK, CLAMP_HOVER)
	if tween == null:
		stage.set_process(true)
		stage.land_at(bench_at, 0.0)
		stage.materialize()
		_bench_riding = false
		return
	tween.finished.connect(func() -> void:
		if is_instance_valid(stage):
			stage.set_process(true)
			if generation == _bench_gen and run == launched:
				stage.land_at(bench_at, 0.0)  # Feld rastet ein, dann wippt er
		_bench_riding = false
		if generation == _bench_gen and run == launched:
			_sync_bench_migration())  # wer derweil umwählte, kehrt um

## Ein fliegender Bühnen-Würfel steht SOFORT auf seinem Platz - der harte Weg und das
## Prägen, das ihn auf dem Podest braucht, bevor die Kammer sich öffnet.
func _land_bench_hard() -> void:
	if bench_stage == null or not is_instance_valid(bench_stage) or not bench_stage.is_flying():
		return
	var workshop: WorkshopView = table_screen.workshop_window if table_screen != null else null
	var at := Vector3.ZERO
	if workshop != null and is_instance_valid(workshop):
		at = _bench_podium_target(workshop)
	_bench_gen += 1
	bench_stage.land_at(at if at != Vector3.ZERO else _stage_rest(bench_stage), 0.0)
	bench_stage.set_process(true)
	_bench_riding = false

## Der Ruhe-Punkt eines Bühnen-Würfels: er wippt, sein Feld nicht - also mißt das
## Feld (Emitter plus Schwebehöhe). ZERO = kein Körper da.
func _stage_rest(stage: FloatingDie) -> Vector3:
	if stage == null or not is_instance_valid(stage):
		return Vector3.ZERO
	return stage.emitter.global_position + Vector3.UP * stage.hover_height

## Bühne -> Pool: derselbe Bogen rückwärts. Der Träger fliegt über den Tisch auf
## den Sitz zurück, den er verlassen hat. Das PODEST ist sofort frei (Endzustand
## zuerst - der Neue darf im selben Bild aufbrechen), sein Pool-Sitz bleibt leer,
## bis er landet. Ohne Körper (Bühne nie gelegt) entfällt der Flug.
func _ride_bench_to_pool(die: DieDefinition) -> void:
	if die == null:
		return
	var generation := _bench_gen
	var launched := run
	var stage := bench_stage
	bench_stage = null
	bench_home_stage = stage
	_bench_homing = die
	_seat_bench_place(null)  # das Podest gehört ab jetzt dem Nächsten
	_refresh_deck_trays()
	var seat := _pool_tray_source().find(die)
	var flew := false
	if _stage_rest(stage) != Vector3.ZERO and seat >= 0 and pool_tray_view != null \
			and seat < pool_tray_view.slot_roots.size():
		stage.set_process(false)  # kein Eigen-Wippen, solange der Bogen ihn führt
		var tween := stage.carry_to(pool_tray_view.slot_home_position(seat, true),
			BENCH_CARRY_TIME, BENCH_CARRY_PEAK, CLAMP_HOVER)
		if tween != null:
			flew = true
			tween.finished.connect(func() -> void:
				_finish_bench_sink(die, stage, generation, launched))
	if not flew:
		_finish_bench_sink(die, stage, generation, launched)

## Der Bogen ist ANGEKOMMEN: der Träger fällt weg und im selben Zug zeigt sein Sitz
## den Würfel wieder - kein Bild lang stehen beide da.
func _finish_bench_sink(die: DieDefinition, stage: FloatingDie, generation: int,
		launched: GameRun) -> void:
	_free_stage(stage)
	if bench_home_stage == stage:
		bench_home_stage = null
	if _bench_homing == die:
		_bench_homing = null
	if generation != _bench_gen or run != launched:
		return
	_seat_bench_pool_hard(_pool_tray_source().find(die))
	_refresh_deck_trays()
	_sync_bench_migration()

## Der Sitz steht wieder: an seinem Platz, spiegelnd, dem Schwebe-Takt zurückgegeben.
func _seat_bench_pool_hard(seat: int) -> void:
	if pool_tray_view == null or seat < 0 or seat >= pool_tray_view.slot_roots.size():
		return
	pool_tray_view.slot_roots[seat].global_position = \
		pool_tray_view.slot_home_position(seat, true)
	pool_tray_view.slot_emitter(seat).global_position = \
		pool_tray_view.slot_home_position(seat)
	pool_tray_view.set_slot_riding(seat, false)
	ScreenReflection.set_reflective(pool_tray_view.slot_roots[seat], true)
	ScreenReflection.set_reflective(pool_tray_view.slot_emitter(seat), true)

## Bühne -> Pool HART: das Zurren der Runde (Sicherheitsnetz - normal ist der Würfel
## längst zurückgefahren, der Spieler steht ja an der Grube) und jeder Abbruch.
## Endzustand zuerst - er gehört wieder dem Pool (sein Sitz füllt sich, der Träger
## nimmt ihn gleich mit hinab, siehe _sink_pool_tray). Jede laufende Fahrt wird hart
## beendet.
func _migrate_bench_to_pool() -> void:
	_skip_transfer()  # eine laufende Übertragung endet zuerst, über ihren Aufräum-Pfad
	_reset_bench_migration_hard()
	# Der Bühnen-Körper tritt ab: off-screen (Kamera an der Grube), also hart frei
	# statt Fade - der Pool-Körper (Tray-Slot) übernimmt sofort wieder.
	_free_stage(bench_stage)
	bench_stage = null
	_seat_bench_place(null)
	_refresh_deck_trays()  # der Heimflieger ist mit fort, sein Sitz zeigt ihn wieder

## Der EINE harte Aufräum-Pfad der Fahrt: ein abgebrochener Bogen steht sofort auf
## seinem Ziel (Endzustand zuerst - er schuldet nichts), jeder ridende Pool-Sitz
## liegt hart auf seinem Platz (ein Körper unter dem Tisch ist der schlimmste Rest
## - der Bogen legt keinen mehr dorthin, andere Fahrten schon), die Fahrmarke ist
## gelöscht. Reset, Laufwechsel und Abbruch gehen durch ihn. Er läßt den
## Ort-Zustand (_bench_die) unberührt - der ist Sache von _migrate_bench_to_pool.
func _reset_bench_migration_hard() -> void:
	_close_chamber_hard()  # ein Würfel in der Kammer steht wieder oben
	if drum != null and is_instance_valid(drum):
		drum.heads_hard()
	_land_bench_hard()  # ein abgebrochener Bogen steht auf SEINEM Platz
	_bench_gen += 1
	# Der HEIMFLIEGER endet hart AN seinem Sitz: Körper fort, der Sitz zeigt ihn
	# wieder (der Aufrufer frischt die Trays gleich auf).
	if _bench_homing != null:
		_seat_bench_pool_hard(_pool_tray_source().find(_bench_homing))
	_free_stage(bench_home_stage)
	bench_home_stage = null
	_bench_homing = null
	if pool_tray_view != null:
		for i in pool_tray_view.slot_roots.size():
			if i < pool_tray_view.slot_riding.size() and pool_tray_view.slot_riding[i]:
				pool_tray_view.slot_roots[i].global_position = \
					pool_tray_view.slot_home_position(i, true)
				pool_tray_view.slot_emitter(i).global_position = \
					pool_tray_view.slot_home_position(i)
				pool_tray_view.set_slot_riding(i, false)
			# Die Fahrt-Marke der Spiegelung zurückgeben - nur solange der Vorrat
			# STEHT (der versenkte Träger spiegelt als Ganzes nicht).
			if _pool_standing:
				ScreenReflection.set_reflective(pool_tray_view.slot_roots[i], true)
				ScreenReflection.set_reflective(pool_tray_view.slot_emitter(i), true)
	_bench_riding = false

## Das Loch an einem Pool-Sitz: das Sitz-Feld, gegen Nachbar-Berührung zugeschnitten
## (die Schwarzmarkt-Regel - Wand plus Fuge weichen auf beiden Achsen zurück).
func _bench_pool_field(seat: int) -> Dictionary:
	var field := _tray_span_field(pool_tray_view, [seat])
	if field.is_empty():
		return {}
	var cut := LiftShaftView.WALL + 0.06
	var h: Vector2 = (field["half"] as Vector2) - Vector2(cut, cut)
	field["half"] = Vector2(maxf(h.x, 0.05), maxf(h.y, 0.05))
	return field

## Zieht die Augenzahlen des Bühnen-Würfels nach (geteilte Instanzen: eine
## Projektion ändert den Würfel, nicht seinen Platz). WÄHREND einer Zeremonie hält
## das Fenster den Stand VOR dem Prägen - erst die Funken decken die neuen auf.
func _refresh_bench_stage_faces() -> void:
	if bench_stage == null or not is_instance_valid(bench_stage) or bench_stage.def == null:
		return
	var workshop: WorkshopView = table_screen.workshop_window if table_screen != null else null
	if workshop != null and is_instance_valid(workshop):
		var held := workshop.held_faces()
		if held != null:
			bench_stage.show_faces(held)
			return
	bench_stage.apply_definition(bench_stage.def)

# --- Die Datenzellen der Werkbank ------------------------------------------------
# Ein versiegeltes Paket ist ein DING: es liegt als Kassette auf dem Glas, im
# Regal als Stapel und auf der Walze als gestecktes Stück. Die Körper gehören
# scene_root wie die Zwingen, ihre PLÄTZE nennt das Fenster (stack_anchor_px,
# press_slot_anchors). Sie tragen keine Kollision: geklickt wird der leere Knopf
# unter ihnen, es gibt keinen zweiten Trefferweg.

## Der EINE idempotente Schreiber: Regal-Stapel und Walzen-Zellen. Er läuft nach
## jedem Neuaufbau des Fensters - die Plätze stehen erst nach dessen Layout fest,
## daher das gewartete Bild.
func _sync_data_cells() -> void:
	var workshop: WorkshopView = table_screen.workshop_window if table_screen != null else null
	if workshop == null or not is_instance_valid(workshop) or run == null:
		_drop_data_cells()
		return
	_sync_pack_pit(workshop)
	_sync_drum_pit(workshop)
	_sync_chamber(workshop)
	_sync_shelf_stack(workshop)
	_data_cell_gen += 1
	var generation := _data_cell_gen
	var launched := run
	# Zwei Bilder wie bei den Zwingen-Bühnen: nach einem Neuaufbau der Leiste
	# steht ihr Layout erst im zweiten - eine Messung im ersten liefert die Ecke.
	await get_tree().process_frame
	await get_tree().process_frame
	if generation != _data_cell_gen or run != launched or not is_instance_valid(workshop):
		return
	_sync_drum(workshop)  # die Walze steht, BEVOR eine Karte auf ihr liegt
	_sync_shelf_cells(workshop)
	_sync_socket_cells(workshop)
	_flush_cell_pops()

## Sperre und Strom der Walze (je Bild gefragt, nur der Wechsel schreibt): gesperrte
## Scheiben tragen Hauben, nach der Prägung der Runde steht sie dunkel.
func _sync_drum_state() -> void:
	var workshop: WorkshopView = table_screen.workshop_window if table_screen != null else null
	if drum == null or not is_instance_valid(drum) or run == null or workshop == null:
		return
	drum.set_lock_state(workshop.slot_count(), run.drum_slot_price(),
		run.can_buy_drum_slot())
	drum.set_powered(_drum_powered(workshop))

func _drum_powered(workshop: WorkshopView) -> bool:
	return run.press_allowed() or workshop.burning() or _transferring

## DIE WALZE: sechs Scheiben als EIN Körper, je Scheibe ihre Mitte auf dem Glas über
## dem gemeldeten Scheiben-Rechteck. Idempotent, die Seiten folgen der Serie.
func _sync_drum(workshop: WorkshopView) -> void:
	if table_screen == null:
		return
	if drum == null or not is_instance_valid(drum):
		drum = DrumView.new()
		add_child(drum)
	var origin := workshop.get_global_rect().position
	var centers: Array[Vector3] = []
	for i in WorkshopView.DRUM_SLICES:
		var rect := workshop.slice_rect(i)
		centers.append(_data_cell_seat(origin + rect.get_center()))
	drum.setup(centers, _world_span(Vector2(0.0, workshop.drum_side())).x,
		_world_span(Vector2(workshop.drum_pitch(), 0.0)).y)
	var band := workshop.slice_number_band_px()
	drum.setup_bar(table_screen.pixel_to_world(band.get_center()), _pit_half(band))
	_sync_drum_state()
	# Während der Zeremonie sind die Karten schon verbraucht - die Scheiben bleiben,
	# wie sie stehen, bis der Abgleich danach die leere Mulde nach oben dreht.
	if not workshop.burning():
		drum.seat(_drum_packs(workshop))

## Die LEERE Scheibe unter dem Display-Pixel, die sich von Hand drehen läßt (-1 = keine).
func _free_slice_at(workshop: WorkshopView, pixel: Vector2) -> int:
	if drum == null or not is_instance_valid(drum) or workshop.burning() \
			or workshop.editing_locked:
		return -1
	var origin := workshop.get_global_rect().position
	for i in WorkshopView.DRUM_SLICES:
		if drum.spinnable(i) and Rect2(origin + workshop.slice_rect(i).position,
				workshop.slice_rect(i).size).has_point(pixel):
			return i
	return -1

## Ein Druck auf eine leere Scheibe an der Werkstatt-Station beginnt ihr Drehen von Hand.
func _try_start_drum_spin(event: InputEvent) -> bool:
	var button := event as InputEventMouseButton
	if button == null or not button.pressed or button.button_index != MOUSE_BUTTON_LEFT:
		return false
	if camera_rig.is_animating or not _felt_pick_live(CameraRig.Mode.WORKSHOP) \
			or table_screen == null:
		return false
	var workshop: WorkshopView = table_screen.workshop_window
	if workshop == null or not is_instance_valid(workshop) or not workshop.visible:
		return false
	var pixel := _screen_pixel(button.position)
	var slice := _free_slice_at(workshop, pixel)
	if slice < 0:
		return false
	drum_spin_index = slice
	drum_spin_pixel = pixel
	return true

## Der Zug rollt die Scheibe unter dem Zeiger ab, das Loslassen rastet sie auf Kante ein.
func _handle_drum_spin_input(event: InputEvent) -> void:
	if drum == null or not is_instance_valid(drum):
		drum_spin_index = -1
		return
	var motion := event as InputEventMouseMotion
	if motion != null:
		var pixel := _screen_pixel(motion.position)
		if pixel.x >= 0.0:
			var moved := _display_dy_to_world(pixel.y - drum_spin_pixel.y)
			drum_spin_pixel = pixel
			drum.spin_drag(drum_spin_index, -moved / maxf(drum.side() * 0.5, 0.01))
		return
	var button := event as InputEventMouseButton
	if button != null and not button.pressed and button.button_index == MOUSE_BUTTON_LEFT:
		drum.spin_release(drum_spin_index)
		drum_spin_index = -1

## Die Karte je Scheibe (null = leer).
func _drum_packs(workshop: WorkshopView) -> Array:
	var packs: Array = []
	packs.resize(WorkshopView.DRUM_SLICES)
	var uids := workshop.slice_uids()
	for i in mini(uids.size(), packs.size()):
		packs[i] = run.pack_by_uid(uids[i]) if run != null and uids[i] > 0 else null
	return packs

## Ein Display-Rechteck in WELT-Spannen: x quer (Bild-hoch), y längs (Bild-breit).
func _world_span(px: Vector2) -> Vector2:
	var origin := table_screen.pixel_to_world(Vector2.ZERO)
	var span := table_screen.pixel_to_world(px) - origin
	return Vector2(absf(span.x), absf(span.z))

func _drop_drum() -> void:
	if drum == null:
		return
	_drop_light_net()  # das Netz reitet auf seinem Licht
	if is_instance_valid(drum):
		remove_child(drum)
		drum.queue_free()
	drum = null

## Die vier Gruben der Magazin-Trays: je Tray das Loch im Glas, der ausgeblendete Filz
## darunter und der Körper, den man hindurch sieht - in Wand und Saum seines Geräts, ohne
## Kragen (die Fassung auf dem Filz deckt die Schnittkante). Idempotent.
func _sync_pack_pit(workshop: WorkshopView) -> void:
	if table_screen == null:
		return
	var pitch := _shelf_lamella_length(workshop)
	for column in PackDrawerView.COLUMNS:
		var rect := workshop.shelf_column_rect(column)
		if rect.size.x <= 0.0 or rect.size.y <= 0.0:
			continue
		table_screen.set_magazin_pit(column, rect, workshop.shelf_pit_radius(column))
		while shelf_pits.size() <= column:
			shelf_pits.append(null)
		var pit: PackPitView = shelf_pits[column]
		if pit == null or not is_instance_valid(pit):
			pit = PackPitView.new("MagazinGrube%d" % (column + 1))
			pit.rimmed = false
			pit.wall_color = MagazinTrayDress.wall_color(column)
			pit.glow_color = MagazinTrayDress.glow_color(column)
			pit.seams = false
			add_child(pit)
			shelf_pits[column] = pit
		# Ein SCHACHT: oben und unten stehen die Wände hinter der Kante, über die die
		# Lamellen des Umlaufs kippen.
		pit.x_room = ShelfStackView.shaft_setback(pitch)
		pit.setup(table_screen.pixel_to_world(rect.get_center()), _pit_half(rect),
			_pack_pit_depth(workshop))
	_warn_shelf_shaft(workshop)

## Der GRABEN der Walze: ein Dauer-Loch, so tief, dass die auf Kante stehende Scheibe
## frei dreht.
func _sync_drum_pit(workshop: WorkshopView) -> void:
	if table_screen == null:
		return
	var rect := workshop.drum_pit_rect()
	if rect.size.x <= 0.0 or rect.size.y <= 0.0:
		return
	table_screen.set_pit(TableScreen.PIT_DRUM, rect, workshop.drum_pit_radius())
	if drum_pit == null or not is_instance_valid(drum_pit):
		drum_pit = PackPitView.new("DrumPit")
		# Stahlfase am Rand und EINE cyan Lichtlinie darunter, ohne Wandhaut.
		drum_pit.glow_color = DRUM_PIT_GLOW
		drum_pit.rim_albedo = DRUM_PIT_RIM
		drum_pit.rim_emission = DRUM_PIT_RIM
		drum_pit.seams = false
		add_child(drum_pit)
	drum_pit.setup(table_screen.pixel_to_world(rect.get_center()), _pit_half(rect),
		_drum_pit_depth(workshop))

## Die Tiefe des Grabens: die halbe Diagonale des Vierkants unter seiner Achse, die
## Achse selbst eine halbe Kante unter dem Glas.
func _drum_pit_depth(workshop: WorkshopView) -> float:
	var side := _world_span(Vector2(0.0, workshop.drum_side())).x
	return side * (0.5 + sqrt(2.0) * 0.5) + DRUM_PIT_AIR

#region DIE KAMMER
# Eine TIEFE Grube ohne Kragen UNTER der Podest-Platte. In Ruhe ist sie ZU: kein Loch,
# Wände und Gerüst unsichtbar. Beim Prägen fahren ihre zwei TORE - die Platte in der Haut
# der Anzeige - auseinander unter den Tisch, der Würfel sinkt auf den Maschinenboden ins
# GERÜST (ChamberRigView), das seine Ecken greift. Danach steigt er, die Tore schließen.
# Der Zustand ist
# _chamber_open (EIN Schreiber je Richtung, Endzustand zuerst), der harte Weg
# _close_chamber_hard.

var chamber_pit: PackPitView
var chamber_rig: ChamberRigView
## Der Deckel der Kammer: zwei TORHÄLFTEN in der Haut der Anzeige, die nach Bild-links
## und -rechts unter den Tisch fahren (0 = zu, 1 = offen).
var chamber_floor: Node3D
var _chamber_doors: Array[MeshInstance3D] = []
var _chamber_door_share := 0.0
var _chamber_half := Vector2.ONE
var _chamber_floor_tween: Tween
## So tief liegen die Tore unter der Anzeige - sie verschwinden unter ihr.
const CHAMBER_DOOR_SINK := 0.02
const CHAMBER_DOOR_EDGE := Color(1.0, 0.7, 0.15)
## Die BRÜCKE über der Mündung: Breite längs Bild-oben, Dicke, halbe Kante des Tellers.
const CHAMBER_BRIDGE_WIDE := 1.5
const CHAMBER_BRIDGE_THICK := 0.12
const CHAMBER_PAD_REACH := 1.05
## Steht der Würfel in der Kammer (bzw. fährt hinab)? Die Rückfahrt setzt es sofort falsch.
var _chamber_open := false

## Möbel, idempotent gestellt: Grube, Kabel und Boden unter der Kammer des Fensters.
func _sync_chamber(workshop: WorkshopView) -> void:
	if table_screen == null:
		return
	var rect := workshop.chamber_rect_px()
	if rect.size.x <= 0.0 or rect.size.y <= 0.0:
		return
	var centre := table_screen.pixel_to_world(rect.get_center())
	var half := _pit_half(rect)
	if chamber_pit == null or not is_instance_valid(chamber_pit):
		chamber_pit = PackPitView.new("ChamberPit")
		chamber_pit.wall_skin = PIT_SKIN
		chamber_pit.rimmed = false
		# EIN Boden: der fahrende Boden-Quad, die Grube keinen eigenen.
		chamber_pit.floored = false
		add_child(chamber_pit)
	chamber_pit.setup(centre, half, CHAMBER_DEPTH)
	if chamber_rig == null or not is_instance_valid(chamber_rig):
		chamber_rig = ChamberRigView.new()
		chamber_rig.name = "ChamberRig"
		add_child(chamber_rig)
	chamber_rig.setup(centre, half, CHAMBER_DEPTH, CHAMBER_DIE_DROP,
		DieBuilder.HALF_EXTENT * DiceTrayView.DIE_SCALE)
	if chamber_floor == null or not is_instance_valid(chamber_floor):
		chamber_floor = Node3D.new()
		chamber_floor.name = "ChamberBridge"
		add_child(chamber_floor)
		_chamber_doors.clear()
		var edge := StandardMaterial3D.new()
		edge.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		edge.albedo_color = CHAMBER_DOOR_EDGE
		for side in 2:
			var door := MeshInstance3D.new()
			door.name = "Steg%d" % side
			door.mesh = BoxMesh.new()
			door.material_override = ChipFrameView._skin(ChipFrameView.STEEL, 0.4)
			door.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			chamber_floor.add_child(door)
			for part: String in ["Kante", "Teller"]:
				var piece := MeshInstance3D.new()
				piece.name = part
				piece.mesh = BoxMesh.new()
				piece.material_override = edge
				if part == "Teller":
					piece.material_override = ChipFrameView._skin(ChipFrameView.STEEL_DARK, 0.3)
				piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				door.add_child(piece)
			_chamber_doors.append(door)
	chamber_floor.global_position = Vector3(centre.x, 0.0, centre.z)
	_chamber_half = half
	for side in _chamber_doors.size():
		var door := _chamber_doors[side]
		var inward := 1.0 if side == 0 else -1.0
		(door.mesh as BoxMesh).size = Vector3(CHAMBER_BRIDGE_WIDE, CHAMBER_BRIDGE_THICK, half.y)
		var pad := door.get_node("Teller") as MeshInstance3D
		var reach := minf(CHAMBER_PAD_REACH, half.y)
		(pad.mesh as BoxMesh).size = Vector3(reach * 2.0, 0.02, reach)
		pad.position = Vector3(0.0, CHAMBER_BRIDGE_THICK * 0.5, (half.y - reach) * 0.5 * inward)
		var lip := door.get_node("Kante") as MeshInstance3D
		(lip.mesh as BoxMesh).size = Vector3(reach * 2.0, 0.03, 0.06)
		lip.position = Vector3(0.0, CHAMBER_BRIDGE_THICK * 0.5, (half.y * 0.5 - 0.03) * inward)
	if not _chamber_riding():
		_seat_chamber_hard()

## Fährt der Boden gerade?
func _chamber_riding() -> bool:
	return _chamber_floor_tween != null and _chamber_floor_tween.is_valid()

## Steht der Würfel unter dem Tisch - offen oder auf der Rückfahrt?
func _chamber_down() -> bool:
	return _chamber_open or _chamber_riding()

## Die Tore stehen auf share: jede Hälfte um ihren Anteil unter den Tisch gefahren.
func _set_chamber_doors(share: float) -> void:
	_chamber_door_share = share
	for side in _chamber_doors.size():
		var door := _chamber_doors[side]
		if is_instance_valid(door):
			door.position = Vector3(0.0, -CHAMBER_DOOR_SINK - CHAMBER_BRIDGE_THICK * 0.5,
				(_chamber_half.y * 0.5 + share * _chamber_half.y) * (-1.0 if side == 0 else 1.0))

## Das Loch auf, Grube, Gerüst und Tore sichtbar - die Tore stehen noch zu.
func _open_chamber_hole() -> void:
	var workshop: WorkshopView = table_screen.workshop_window if table_screen != null else null
	if workshop == null or chamber_pit == null or not is_instance_valid(chamber_pit):
		return
	table_screen.set_pit(TableScreen.PIT_CHAMBER, workshop.chamber_rect_px(), 0.0)
	chamber_pit.visible = true
	if chamber_rig != null and is_instance_valid(chamber_rig):
		chamber_rig.visible = true
	if chamber_floor != null and is_instance_valid(chamber_floor):
		chamber_floor.visible = true
		if not _chamber_riding():
			_set_chamber_doors(0.0)

## Die Tore fahren auf share (1 = offen); zugefahren schließt sich das Loch.
func _ride_chamber_doors(share: float, time: float) -> void:
	if chamber_floor == null or not is_instance_valid(chamber_floor):
		return
	if _chamber_floor_tween != null and _chamber_floor_tween.is_valid():
		_chamber_floor_tween.kill()
	_chamber_floor_tween = create_tween()
	_chamber_floor_tween.tween_method(_set_chamber_doors, _chamber_door_share, share,
		maxf(time, 0.01)).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	var tween := _chamber_floor_tween
	_chamber_floor_tween.finished.connect(func() -> void:
		if _chamber_floor_tween == tween:
			_chamber_floor_tween = null
		_seat_chamber_hard())

## Kammer und Wanne stehen OFFEN, solange die Zone oben ist - fährt sie oder steht die
## Auswahl, sind beide Löcher zu und die Körper fort (das Podest liegt unter der Zone).
func _chamber_shown() -> bool:
	return not _zone_busy() and not _zone_picture_open

## Der EINE Schreiber des Endzustands: Löcher, Grube und Gerüst nach _chamber_shown, die
## Brücke zu (Ruhepunkt) bzw. beim Prägen auseinandergefahren.
func _seat_chamber_hard() -> void:
	if _chamber_floor_tween != null and _chamber_floor_tween.is_valid():
		_chamber_floor_tween.kill()
	_chamber_floor_tween = null
	var shown := _chamber_shown() and table_screen != null \
		and table_screen.workshop_window != null
	if table_screen != null:
		if shown:
			table_screen.set_pit(TableScreen.PIT_CHAMBER,
				table_screen.workshop_window.chamber_rect_px(), 0.0)
		else:
			table_screen.clear_pit(TableScreen.PIT_CHAMBER)
		# ORIGINAL liegt seit dem 2026-11-25 auf dem Tisch: kein Wannen-Loch mehr.
		table_screen.clear_pit(TableScreen.PIT_NET_TRAY)
		table_screen.set_sunk_floor(TableScreen.PIT_NET_TRAY, Rect2(), 0.0)
	for body: Node3D in [chamber_pit, chamber_rig, chamber_floor]:
		if body != null and is_instance_valid(body):
			body.visible = shown
	_set_chamber_doors(1.0 if _chamber_open else 0.0)
	_sync_bench_reflection()

## Der harte Weg: die Kammer ist zu, ein Würfel darin steht wieder auf dem Podest.
func _close_chamber_hard() -> void:
	var was_down := _chamber_down()
	_chamber_open = false
	_seat_chamber_hard()
	if not was_down or bench_stage == null or not is_instance_valid(bench_stage):
		return
	var workshop: WorkshopView = table_screen.workshop_window if table_screen != null else null
	var at := _bench_podium_target(workshop) if workshop != null \
		and is_instance_valid(workshop) else Vector3.ZERO
	if at != Vector3.ZERO:
		bench_stage.land_at(at, 0.0)
	bench_stage.set_process(true)
	_sync_bench_reflection()

#endregion

## DAS SORTEN-MAGAZIN: die vier Trays in ihren Gruben. Möbel, idempotent - das ROLLEN
## gehört dem Zug, dieser Abgleich stellt nur und schreibt Mulden, Lichtleiste und
## Rollschiene nach.
func _sync_shelf_stack(workshop: WorkshopView) -> void:
	if table_screen == null:
		return
	var rect := workshop.shelf_pit_rect()
	if rect.size.x <= 0.0 or rect.size.y <= 0.0:
		return
	if shelf_stack == null or not is_instance_valid(shelf_stack):
		shelf_stack = ShelfStackView.new()
		add_child(shelf_stack)
	var k := _world_span(rect.size).y / rect.size.x
	shelf_stack.setup(table_screen.pixel_to_world(rect.get_center()),
		_world_span(rect.size), workshop.shelf_cell_scale(), _shelf_lanes(rect),
		Vector3(PackDrawerView.FRAME_PX, PackDrawerView.FRAME_PX, PackDrawerView.BAR_PX) * k)
	var window := workshop.shelf_places()
	for column in PackDrawerView.COLUMNS:
		shelf_stack.set_bay_tints(column, workshop.shelf_column_tints(column))
		shelf_stack.set_bar(column, workshop.shelf_bar_text(column))
		shelf_stack.set_rail(column, workshop.shelf_rows(column), window,
			workshop.shelf_scroll_of(column))

## Die GRUBEN der Trays in WELT: je Tray die Mitte seiner Grube (Welt-Z, relativ zur Mitte
## des Feldes) und ihre Breite. Das FENSTER rechnet die Rechtecke in Display-Pixeln,
## scene_root rechnet sie um - ui/ faßt keine Körper an. Bild-rechts ist Welt +Z.
func _shelf_lanes(rect: Rect2) -> Array[Vector2]:
	var lanes: Array[Vector2] = []
	if rect.size.x <= 0.0:
		return lanes
	var span := _world_span(rect.size)
	var k := span.y / rect.size.x
	for lane_rect in PackDrawerView.column_rects(rect.size):
		lanes.append(Vector2((lane_rect.get_center().x - rect.size.x * 0.5) * k,
			lane_rect.size.x * k))
	return lanes

## Die halbe Welt-Ausdehnung eines Display-Rechtecks (x quer, y längs).
func _pit_half(rect: Rect2) -> Vector2:
	var a := table_screen.pixel_to_world(rect.position)
	var b := table_screen.pixel_to_world(rect.end)
	return Vector2(absf(a.x - b.x), absf(a.z - b.z)) * 0.5

## Die Tiefe der Magazin-Grube: eine Lage Karten samt Platte und Luft - flach.
func _pack_pit_depth(workshop: WorkshopView) -> float:
	return ShelfStackView.shaft_depth(workshop.shelf_cell_scale(),
		_shelf_lamella_length(workshop)) - PackPitView.WALL_SINK

## Die Länge einer Lamelle in Welt: eine Reihen-Teilung des Fensters.
func _shelf_lamella_length(workshop: WorkshopView) -> float:
	var rect := workshop.shelf_pit_rect()
	return _world_span(rect.size).x / float(maxi(workshop.shelf_places(), 1))

## Der Schacht darf weder den GRABEN der Walze noch den Displayrand erreichen (einmal je
## Lauf des Spiels gewarnt).
var _shelf_shaft_warned := false

func _warn_shelf_shaft(workshop: WorkshopView) -> void:
	var field := workshop.shelf_pit_rect()
	var drum := workshop.drum_pit_rect()
	if field.size.y <= 0.0 or _shelf_shaft_warned:
		return
	var reach := ShelfStackView.shaft_setback(_shelf_lamella_length(workshop)) + PackPitView.WALL
	var top := table_screen.pixel_to_world(field.position).x + reach
	if drum.size.y > 0.0 and top > table_screen.pixel_to_world(drum.end).x - PackPitView.WALL:
		push_warning("Magazin-Schacht reicht unter den Graben der Walze")
		_shelf_shaft_warned = true
	var bottom := table_screen.pixel_to_world(field.end).x - reach
	if bottom < table_screen.pixel_to_world(Vector2(table_screen.size)).x:
		push_warning("Magazin-Schacht reicht über den Displayrand")
		_shelf_shaft_warned = true

# --- Die EINE Ankunft des Magazins ------------------------------------------
# Wer auch immer liefert - Laden, Hub-Prämie, Charm, Nebenwette, Hinterzimmer -,
# die Landung ist derselbe Vorgang: das Licht endet auf dem reservierten Platz,
# und dort steigt die Kassette aus dem Grubenboden.

## Wohin ein Liefer-Licht fliegt: auf den ANKER seines reservierten Platzes. Das
## Fach antwortet auch, wenn es gerade nicht steht - dann gerechnet (anchor_in).
func _pack_arrival_px(workshop: WorkshopView, uid: int) -> Vector2:
	return workshop.pack_anchor_px(uid) if workshop != null else Vector2.ZERO

## Die Ankunft selbst: kurzes Blitzen am Platz, dann steigt die Zelle. Nichts wird
## hier gebucht - gebucht war längst, das hier ist die Bühne.
func _land_pack_in_magazine(workshop: WorkshopView, uid: int, tint: Color) -> void:
	if workshop == null or not is_instance_valid(workshop):
		return
	_rising_packs[uid] = true
	if not workshop.deliver_pack(uid):
		_rising_packs.erase(uid)  # war gar nicht unterwegs
		return
	if table_screen != null:
		table_screen.pack_arrival_flash(_pack_arrival_px(workshop, uid), tint)

## Ein Abbruch mitten in einer Zeremonie darf keine Kassette unter dem Grubenboden
## vergessen: was noch schwebt, kommt sofort an.
func _land_pending_packs(workshop: WorkshopView, uids: Array[int]) -> void:
	for uid in uids:
		_land_pack_in_magazine(workshop, uid, CasinoStyle.GOLD_INTENSE)

## Eine Lieferung von aussen (Hinterzimmer, Automat, Charm): Quelle und Flug
## bleiben, das Ziel ist der Magazin-Platz. Liefert die Flugzeit.
func _fly_pack_to_magazine(workshop: WorkshopView, uid: int, from_px: Vector2,
		tint: Color) -> float:
	if workshop == null or not is_instance_valid(workshop) or table_screen == null:
		return 0.0
	var launched := run
	workshop.expect_pack_delivery(uid)
	var travel := table_screen.pack_delivery_comet(from_px, tint,
		_pack_arrival_px(workshop, uid))
	get_tree().create_timer(maxf(travel, 0.05)).timeout.connect(func() -> void:
		if run == launched:
			_land_pack_in_magazine(workshop, uid, tint))
	return travel

# --- Die Laden-Auslage: die PAKET-FLÄCHE ------------------------------------
# Der Laden MELDET seine sechs Stellplätze (zwei Reihen zu drei), scene_root stellt
# die Hüllen darauf - jede Art auf jedem Platz. EINE Hebebühne fährt beide Reihen.

## Stellt die Auslage auf die Ladenseite. Zwei Bilder Geduld: das Rechteck steht
## erst, wenn die Seite ausgelegt ist. reveal deckt sie danach auf - erst messen,
## dann zeigen.
func _sync_shop_vitrine(reveal := false) -> void:
	if table_screen == null or charm_shop == null:
		return
	# Solange gebaut wird, bleibt die Auslage abgedeckt.
	_vitrine_building = true
	_vitrine_gen += 1
	var generation := _vitrine_gen
	await get_tree().process_frame
	await get_tree().process_frame
	if generation != _vitrine_gen or not is_instance_valid(charm_shop):
		return
	_vitrine_building = false
	if reveal:
		_sync_vitrine_curtain()
	# Erst aufdecken, dann die Ware: der aufgesparte Grad IST der Auftritt des
	# Aufdeckens. Abgedeckt bleibt es beim harten Stellen.
	var grade := ShopController.GRADE_STAND
	if _vitrine_curtain:
		grade = _vitrine_grade
		_vitrine_grade = ShopController.GRADE_STAND
	_write_shop_packs(grade)

## Eine Auslage auf ihr gemeldetes Rechteck stellen (der Schwarzmarkt).
func _place_vitrine(bay: VitrineView, rect: Rect2, shown: bool) -> void:
	var a := table_screen.pixel_to_world(rect.position)
	var b := table_screen.pixel_to_world(rect.end)
	var half := Vector2(absf(a.x - b.x), absf(a.z - b.z)) * 0.5
	bay.setup(table_screen.pixel_to_world(rect.get_center()), half)
	bay.set_shown(shown)

## Die SCHÄCHTE einer Auslage: sie meldet, wann eines ihrer Löcher auf- und
## zugeht, geschnitten wird es von TableScreen (eine View greift nicht in die
## Shader). slots ist die EXPLIZITE Zone→Platz-Liste; eine Zone ohne Platz wird
## still übergangen.
func _wire_shafts(bay: VitrineView, slots: Array[int]) -> void:
	bay.shaft_opened.connect(func(zone: int, at: Vector3, hole: Vector2) -> void:
		if table_screen != null and zone >= 0 and zone < slots.size():
			table_screen.set_lift_pit(slots[zone], at, hole))
	bay.shaft_closed.connect(func(zone: int) -> void:
		if table_screen != null and zone >= 0 and zone < slots.size():
			table_screen.clear_pit(slots[zone]))

## Der EINE Aufräum-Pfad für die Löcher: nach jedem Auftritt, jedem Vorhangfall und
## jedem Laufwechsel ist JEDER Schacht zu. Ein offen gebliebenes Loch wäre der
## schlimmste denkbare Rest - deshalb räumen alle Abbrüche hier durch.
func _close_lift_shafts() -> void:
	_settle_shop_pack_shaft()
	_settle_bet_shafts()
	if table_screen != null:
		table_screen.clear_lift_pits()

## Liegt auf der Paket-Fläche überhaupt noch ein KÖRPER? Gefragt im Vorhangfall -
## dort ist die Antwort noch wahr.
func _shop_bay_occupied() -> bool:
	return not shop_pack_cells.is_empty()

## Aufgedeckt wird nach der SEITENREGEL des Hubs - und erst, wenn die Auslage
## fertig gebaut ist. Sichtbar nur, solange die Ladenseite die sichtbare Seite ist
## und der Laden offen hat.
## Der VORHANGFALL ist ZWEIGETEILT, und das ist die Regel: schließt der LADEN
## (Phasenwechsel - Fertig, Grubenausgang), schluckt die Maschine die Ware, und zwar
## auf der STEHENDEN Ladenseite - die gibt ihre Fläche erst danach ab; fällt der
## Vorhang aus jedem anderen Grund (Seite verdrängt durch Lexikon oder Titel,
## Vorbau, Laufwechsel), bleibt der harte Sofort-Weg - und derselbe harte Weg ist
## der ABBRUCH einer laufenden Zeremonie.
## Der EINE Entscheider; er merkt sich seinen Stand, damit ein Aufruf je Bild nichts
## umsonst schreibt, und die laufende Zeremonie hält ihn still.
func _sync_vitrine_curtain() -> void:
	if charm_shop == null or not is_instance_valid(charm_shop):
		return
	var want := not _vitrine_building and phase == Phase.SHOP and charm_shop.visible
	if _vitrine_leaving:
		# Der Abgang hält die Ladenseite stehen, bis die Ware hinaus ist. Ihn brechen
		# nur zwei Dinge ab: ein WIEDER-Aufdecken und eine fremde Seite, die die
		# Ladenseite verdrängt - dann stünde die Ware auf der falschen Anzeige.
		if not want and charm_shop.visible:
			return
		_hide_vitrine_hard()
		if not want:
			return
	elif want == _vitrine_curtain:
		return
	_vitrine_curtain = want
	if want:
		return
	if phase == Phase.SHOP:
		_hide_vitrine_hard()  # nur VERDRÄNGT: sofort fort, gar nicht da
		return
	_play_vitrine_exit()  # der Laden schließt: die Maschine schluckt

## Der harte Sofort-Weg - und zugleich der ABBRUCH jeder Schluck-Zeremonie: jede
## Maschine still, jedes Loch zu, kein Körper mehr sichtbar (auch keiner, der noch
## hinausfuhr), und die Ladenseite gibt ihre Fläche ab. Der EINE Aufräum-Pfad des
## Vorhangs. fade: der Abgang ist wirklich durch, die Startseite darf weich
## zurückkommen - jeder Abbruch wechselt hart.
func _hide_vitrine_hard(fade := false) -> void:
	_vitrine_leaving = false
	_vitrine_exit += 1  # eine laufende Zeremonie stellt nichts mehr
	_close_lift_shafts()  # keine Maschine bleibt mit offenem Loch stehen
	_close_shop_page(fade)
	_sync_shop_pack_visibility()
	# Die PHYSISCHE Regel, gestellt im EINEN Augenblick, in dem sie zu stellen ist:
	# ist die Fläche jetzt körperlich LEER (der Abgang hat die Ware hinausgefahren),
	# schuldet das nächste Aufdecken eine ANKUNFT. Eine bloß VERDRÄNGTE Auslage
	# behält ihre Körper und bleibt liegen.
	_vitrine_grade = ShopController.grade_on_stand(_vitrine_grade, _shop_bay_occupied())

## Die Ladenseite gibt ihre Fläche ab - erst hier greift die Seitenregel des Hubs
## und die Startseite kommt zurück. Ein Laden, der gar nicht abräumt, hat nichts
## abzugeben.
func _close_shop_page(fade: bool) -> void:
	if charm_shop == null or not is_instance_valid(charm_shop) or not charm_shop.leaving():
		return
	charm_shop.finish_close()
	var hub: HubView = table_screen.hub if table_screen != null else null
	if hub == null:
		return
	# Ein Laden, den eine fremde Seite eben verdrängt hat, schließt UNSICHTBAR - die
	# Seitenregel dürfte ihn danach nicht als totes Standbild zurückholen.
	hub.forget_page(charm_shop)
	if fade:
		hub.fade_current_in()  # die Startseite kommt weich zurück

## Die SCHLUCK-ZEREMONIE: der Laden schließt, und die Maschine zieht die Ware ein -
## senken mit der Ware, vorn hinaus, Platte LEER herauf, Loch zu. Sie spielt auf der
## STEHENDEN Ladenseite: gebucht ist längst, Runde und Kamera laufen unbeirrt
## weiter, nur der SEITENWECHSEL wartet. Jede Verdeckung wie jeder Laufwechsel
## bricht sie hart ab.
func _play_vitrine_exit() -> void:
	_vitrine_exit += 1
	var token := _vitrine_exit
	var launched := run
	var cap := _exit_shop_packs()
	if cap <= 0.0:
		_hide_vitrine_hard()  # nichts zu schlucken: der Vorhang fällt sofort
		return
	_vitrine_leaving = true
	await get_tree().create_timer(cap).timeout
	if token != _vitrine_exit or run != launched:
		return
	_hide_vitrine_hard(true)

## Der Laden zeigt eine Seite. Bei ZUGEDECKTER Auslage wird lautlos umgebaut und der
## Grad fürs Aufdecken aufgehoben; bei offener ist das Blättern ein sichtbarer
## WARENUMSCHLAG, ein Kauf läßt der harte Schreiber allein laufen.
func _on_vitrine_changed() -> void:
	if charm_shop == null or not is_instance_valid(charm_shop):
		return
	var grade := charm_shop.vitrine_grade()
	if _vitrine_leaving:
		_vitrine_grade = ShopController.louder_grade(_vitrine_grade, grade)
		return
	if not _vitrine_curtain:
		_vitrine_grade = ShopController.louder_grade(_vitrine_grade, grade)
		_sync_shop_packs()  # nicht erwartet
		return
	if grade == ShopController.GRADE_STAND:
		_sync_shop_packs()  # nicht erwartet
		return
	_write_shop_packs(ShopController.GRADE_RISE, true)
	_sfx(&"shop_flip")

## Der Anstoß: zwei Bilder Geduld, denn die Plätze haben erst nach dem Layout der
## Seite ein Rechteck.
func _sync_shop_packs() -> void:
	if table_screen == null or charm_shop == null or not is_instance_valid(charm_shop):
		_drop_shop_packs()
		return
	_shop_pack_gen += 1
	var generation := _shop_pack_gen
	var launched := run
	await get_tree().process_frame
	await get_tree().process_frame
	if generation != _shop_pack_gen or run != launched or not is_instance_valid(charm_shop):
		return
	_write_shop_packs()

## Der EINE idempotente Schreiber: was steht, bleibt derselbe Körper; was fehlt,
## STEIGT aus seinem Platz; was verkauft ist, sinkt ganz in den Tisch. Im Grad
## GRADE_RISE fährt die GANZE Fläche als Block die Hebebühne - auch, was schon
## steht, denn das Aufdecken ist der Auftritt der ganzen Zone.
func _write_shop_packs(grade := ShopController.GRADE_STAND, swap := false) -> void:
	if charm_shop == null or not is_instance_valid(charm_shop) or table_screen == null:
		return
	if _vitrine_leaving:
		return  # die Maschine schluckt: der Abgleich stellt nichts nach
	# Eine eben gebaute Fläche hat noch kein Rechteck: gemessen wird, WENN ES
	# SOWEIT IST - sonst lägen alle Anker aufeinander.
	if not charm_shop.places_laid_out():
		_write_shop_packs_when_laid(grade, swap)  # nicht erwartet
		return
	# Jeder Schreiber räumt zuerst: Loch zu, Abgangsware frei. NACH dem Räumen darf
	# die stehende Ware hinausfahren - sonst gäbe der Aufräum-Pfad sie gleich frei.
	_settle_shop_pack_shaft()
	var outgoing: Array = []
	if swap:
		outgoing = _detach_shop_packs()
	var stock := charm_shop.place_stock()
	var anchors := charm_shop.place_anchors()
	var show := _shop_packs_visible()
	var wanted: Dictionary = {}
	for i in mini(stock.size(), anchors.size()):
		var pack: Resource = stock[i]
		if pack != null:
			wanted[i] = pack
	var rising := grade == ShopController.GRADE_RISE
	# Verkauft: die SEKTION des Platzes fährt ihren eigenen Zyklus - es sei denn, in
	# diesem Zug fährt schon die ganze Fläche.
	var section := not (rising or swap)
	for seat: int in shop_pack_cells.keys():
		var kept: Resource = wanted.get(seat)
		if kept == null or int(_shop_pack_keys.get(seat, 0)) != kept.get_instance_id():
			_take_shop_pack(seat, anchors, section)
	# Steigt die Fläche, fährt jeder Platz seine Sektion - gesammelt wird zuerst.
	var lift: Array = []
	for seat: int in wanted.keys():
		var pack: Resource = wanted[seat]
		var target := _data_cell_seat(anchors[seat])
		var rest := _shop_pack_rest(target)
		var cell: DataCellView = shop_pack_cells.get(seat)
		if cell == null or not is_instance_valid(cell):
			cell = _spawn_shop_pack(pack, target)
			shop_pack_cells[seat] = cell
			_shop_pack_keys[seat] = pack.get_instance_id()
			cell.visible = show
			if rising:
				_lay_shop_pack(cell, target)
				lift.append({"cell": cell, "target": target, "seat": seat})
			else:
				_lay_shop_pack(cell, rest)
				cell.materialize()
			continue
		if rising:
			_lay_shop_pack(cell, target)
			lift.append({"cell": cell, "target": target, "seat": seat})
		elif not cell.busy():
			_lay_shop_pack(cell, rest)
		cell.visible = show
	_run_shop_pack_machine(lift if rising else [], outgoing)

## Nachgesetzt, sobald die Fläche ausgelegt ist - Generations- und Lauf-Marke wie
## überall: ein neuerer Abgleich entwertet den wartenden.
func _write_shop_packs_when_laid(grade: String, swap: bool) -> void:
	_shop_pack_gen += 1
	var generation := _shop_pack_gen
	var launched := run
	await get_tree().process_frame
	await get_tree().process_frame
	if generation != _shop_pack_gen or run != launched or charm_shop == null \
			or not is_instance_valid(charm_shop) or not charm_shop.places_laid_out():
		return
	_write_shop_packs(grade, swap)

## Das Paket LIEGT auf seinem Platz - flach, die große Fläche nach oben, seine
## ×n-Marke auf der Fläche statt daneben.
func _lay_shop_pack(cell: DataCellView, target: Vector3) -> void:
	cell.badge_on_face = true
	cell.set_body_scale(PackDrawerView.CASSETTE_SCALE)
	cell.lie_on_glass(target)

## Ein Stück der Fläche: Karten-, Würfel- und Modul-Paket als HÜLLE (EINE Größe je
## Ding, dieselbe wie im Lager), die Sonder-Karte als Karte.
func _spawn_shop_pack(ware: Resource, at: Vector3) -> DataCellView:
	if ware is CardPack:
		var card_pack := ware as CardPack
		return _spawn_hull(card_pack.sort, card_pack.size, false, at, card_pack.quality,
			card_pack.front_card())
	if ware is DicePack:
		var dice_pack := ware as DicePack
		return _spawn_hull(dice_pack.sort, dice_pack.size, true, at, dice_pack.quality)
	if ware is ModulePack:
		return _spawn_bag(ware as ModulePack, at)
	var pack := ware as Pack
	var cell := _spawn_data_cell(Pack.shelf_of(pack), pack.tier, at, pack.stamp_net,
		pack.is_compressed())
	cell.set_count(maxi(pack.count, 1))
	return cell

## Die HEBEBÜHNE der Fläche: JEDER Platz fährt seine EIGENE Sektion, alle sechs
## überlappend, je Platz um SHOP_PACK_STAGGER versetzt. Jede Reihe WENDET zu ihrer
## freien Seite (LiftShaftView.run_turn): die obere nach hinten, die untere nach vorn -
## so wartet und geht keine Ware zwischen den Reihen, unter dem Loch der anderen.
func _run_shop_pack_machine(entries: Array, outgoing: Array) -> void:
	var jobs: Dictionary = {}  # Platz -> {"in": entry, "out": entry}
	for entry: Dictionary in entries:
		var seat := int(entry["seat"])
		if not jobs.has(seat):
			jobs[seat] = {}
		jobs[seat]["in"] = entry
	for entry: Dictionary in outgoing:
		var seat := int(entry["seat"])
		if not jobs.has(seat):
			jobs[seat] = {}
		jobs[seat]["out"] = entry
	var rects: Array[Rect2] = []
	if charm_shop != null and is_instance_valid(charm_shop):
		rects = charm_shop.place_rects()
	for seat: int in jobs:
		_run_shop_pack_place(seat, jobs[seat], rects, SHOP_PACK_STAGGER * float(seat))

## Die freie Seite eines Platzes: die obere Reihe wendet nach hinten, die untere nach vorn.
static func _shop_pack_side(seat: int) -> float:
	return 1.0 if ShopController.row_of(seat) == 0 else -1.0

## EIN Platz fährt seine Wende. Ohne Spur liegt die neue Ware hart auf ihrem Platz.
func _run_shop_pack_place(seat: int, job: Dictionary, rects: Array[Rect2],
		delay: float) -> void:
	var old_bodies: Array = []
	var old_seats: Array = []
	if job.has("out"):
		old_bodies.append(job["out"]["cell"])
		old_seats.append(job["out"]["target"])
	var bodies: Array = []
	var seats: Array = []
	if job.has("in"):
		bodies.append(job["in"]["cell"])
		seats.append(job["in"]["target"])
	var shaft: LiftShaftView = null
	if table_screen != null and seat < rects.size():
		shaft = _shop_pack_shaft_on(seat, rects[seat])
	var tween: Tween = null
	if shaft != null:
		tween = shaft.run_turn(_shop_pack_side(seat), old_bodies, old_seats, bodies, seats,
			delay, _release_shop_pack_bodies.bind(old_bodies))
	if tween == null:
		_release_shop_pack_bodies(old_bodies)
		for i in bodies.size():
			if is_instance_valid(bodies[i]):
				(bodies[i] as DataCellView).lie_on_glass(seats[i])
		return
	tween.tween_callback(func() -> void:
		for cell: DataCellView in bodies:
			if is_instance_valid(cell):
				cell.flare())

## Die Sektion EINES Platzes, auf sein gemeldetes Display-Rechteck gestellt (null =
## keine Spur). Auftritt, Umschlag, Abgang und Kauf teilen sie - und ihr Loch.
func _shop_pack_shaft_on(seat: int, field: Rect2) -> LiftShaftView:
	if table_screen == null or seat < 0 or seat >= TableScreen.SHOP_PACK_PITS.size() \
			or field.size.x <= 0.0 or field.size.y <= 0.0:
		return null
	var a := table_screen.pixel_to_world(field.position)
	var b := table_screen.pixel_to_world(field.end)
	while shop_pack_shafts.size() <= seat:
		shop_pack_shafts.append(null)
	var shaft: LiftShaftView = shop_pack_shafts[seat]
	if shaft == null or not is_instance_valid(shaft):
		shaft = LiftShaftView.new("ShopPackShaft%d" % seat)
		add_child(shaft)
		shop_pack_shafts[seat] = shaft
		var pit: int = TableScreen.SHOP_PACK_PITS[seat]
		shaft.opened.connect(func(at: Vector3, hole: Vector2) -> void:
			table_screen.set_lift_pit(pit, at, hole))
		shaft.closed.connect(func() -> void: table_screen.clear_pit(pit))
	shaft.deck_skin = table_screen.display_skin()
	shaft.order_skin(PIT_SKIN)
	shaft.setup(table_screen.pixel_to_world(field.get_center()),
		Vector2(absf(a.x - b.x), absf(a.z - b.z)) * 0.5, VitrineView.shaft_depth())
	return shaft

## Fährt gerade irgendeine Sektion?
func _shop_packs_riding() -> bool:
	for shaft in shop_pack_shafts:
		if shaft != null and is_instance_valid(shaft) and shaft.riding():
			return true
	return false

## Der Abbruch der Maschine: jede Sektion bündig, jedes Loch zu - und was hinausfuhr,
## ist frei. Der EINE Aufräum-Pfad.
func _settle_shop_pack_shaft() -> void:
	for shaft in shop_pack_shafts:
		if shaft != null and is_instance_valid(shaft):
			shaft.settle_hard()
	_release_shop_pack_bodies(_shop_pack_leaving.duplicate())

## Die stehende Ware verläßt ihre Plätze: ihre Körper fahren nur noch hinaus, der
## Abgleich findet sie nicht mehr. Freigegeben am Ende des Band-Schritts - oder bei
## jedem Abbruch.
func _detach_shop_packs() -> Array:
	var out: Array = []
	var anchors := charm_shop.place_anchors()
	for seat: int in shop_pack_cells:
		var cell: DataCellView = shop_pack_cells[seat]
		if cell == null or not is_instance_valid(cell) or seat >= anchors.size():
			continue
		cell.set_hovered(false)  # der Griff sitzt am Körper, nicht am Ort
		out.append({"cell": cell, "target": _data_cell_seat(anchors[seat]), "seat": seat})
		_shop_pack_leaving.append(cell)
	shop_pack_cells.clear()
	_shop_pack_keys.clear()
	return out

func _release_shop_pack_bodies(bodies: Array) -> void:
	for cell: DataCellView in bodies:
		_shop_pack_leaving.erase(cell)
		_free_data_cell(cell)

## Der ABGANG der Fläche (Laden zu): dieselbe Maschine, Platte leer herauf.
func _exit_shop_packs() -> float:
	if shop_pack_cells.is_empty():
		return 0.0
	_shop_pack_gen += 1  # ein schwebender Abgleich stellt nichts mehr nach
	_settle_shop_pack_shaft()
	var outgoing := _detach_shop_packs()
	_run_shop_pack_machine([], outgoing)
	return SHOP_PACK_STAGGER * float(GameRun.SHOP_PACK_PLACES - 1) \
		+ LiftShaftView.turn_cycle_time(false)

## Verkauft: die SEKTION unter dem Platz fährt ihren Zyklus - sie senkt sich MIT dem
## Stück, das durch die HINTERE Öffnung abfährt, die leere Sektion hebt sich bündig
## und das Loch ist zu. section = false heißt: die Fläche fährt in diesem Zug ohnehin,
## das Stück ist schlicht fort. Meldet, ob wirklich eine Sektion losgefahren ist.
func _take_shop_pack(seat: int, anchors: Array[Vector2], section: bool) -> bool:
	var cell: DataCellView = shop_pack_cells.get(seat)
	shop_pack_cells.erase(seat)
	_shop_pack_keys.erase(seat)
	if cell == null or not is_instance_valid(cell):
		return false
	var rects := charm_shop.place_rects()
	var shaft: LiftShaftView = null
	if section and seat < rects.size():
		shaft = _shop_pack_shaft_on(seat, rects[seat])
	if shaft == null or seat >= anchors.size():
		_free_data_cell(cell)
		return false
	cell.set_hovered(false)  # der Griff sitzt am Körper, nicht am Ort
	var target := _data_cell_seat(anchors[seat])
	cell.lie_on_glass(target)
	_shop_pack_leaving.append(cell)
	if shaft.run_turn(_shop_pack_side(seat), [cell], [target], [], [], 0.0,
			_release_shop_pack_bodies.bind([cell])) == null:
		_release_shop_pack_bodies([cell])
		return false
	return true

## Die Körper der Ladenseite stehen nur, solange sie wirklich zu sehen ist - derselbe
## Entscheider wie der Vorhang. Die SCHLUCK-ZEREMONIE hält sie sichtbar, bis sie
## hinaus sind: sie ist der Abgang, nicht das Abdecken.
func _shop_packs_visible() -> bool:
	if _vitrine_leaving:
		return true
	return charm_shop != null and is_instance_valid(charm_shop) \
		and phase == Phase.SHOP and charm_shop.visible

func _sync_shop_pack_visibility() -> void:
	var show := _shop_packs_visible()
	for seat: int in shop_pack_cells:
		var cell: DataCellView = shop_pack_cells[seat]
		if cell != null and is_instance_valid(cell) and cell.visible != show:
			cell.visible = show
	_sync_shop_pack_recesses(show)

## Der Ruheplatz eines Pakets in seiner Mulde: die Oberkante der Karte bündig mit der
## Fläche. Gefahren wird auf der Fläche (die Hebebühne trägt es dort), gelegen tiefer.
func _shop_pack_rest(glass_point: Vector3) -> Vector3:
	return glass_point - Vector3.UP * DataCellView.DEPTH * PackDrawerView.CASSETTE_SCALE

## Die Mulden der Paket-Plätze: je Platz Körper, Saumfarbe und Loch; ist die Fahrt
## durch, sinkt jedes Paket in seine Mulde.
func _sync_shop_pack_recesses(show: bool) -> void:
	if table_screen == null:
		return
	var slots: Array[Dictionary] = []
	if show and charm_shop.places_laid_out():
		var anchors := charm_shop.place_anchors()
		var stock := charm_shop.place_stock()
		for i in anchors.size():
			slots.append({"point": _data_cell_seat(anchors[i]),
				"pack": stock[i] if i < stock.size() else null})
	_sync_recess_row(_shop_pack_recesses, TableScreen.SHOP_BAY_PITS, slots,
		TableScreen.SHOP_PACK_PITS)
	if _shop_packs_riding():
		return
	for i in slots.size():
		var cell: DataCellView = shop_pack_cells.get(i)
		if cell == null or not is_instance_valid(cell) or cell.busy():
			continue
		var rest := _shop_pack_rest(slots[i]["point"])
		if cell.glass_position().distance_to(rest) > 0.001:
			cell.glide_to(rest, SHOP_PACK_SETTLE_TIME)

## Der EINE Schreiber einer Mulden-Reihe: slots = {point (Glaspunkt), pack}, pits = je
## Mulde ihr Loch. Wo ein Schacht offen steht, weicht die Mulde ihm - sein Loch deckt
## sie, seine Plattform trägt die Ware.
func _sync_recess_row(recesses: Array[CardRecessView], pits: Array[int],
		slots: Array[Dictionary], covering: Array[int]) -> void:
	for i in pits.size():
		var pit := pits[i]
		var recess: CardRecessView = recesses[i] if i < recesses.size() else null
		var wanted := i < slots.size()
		var glass: Vector3 = slots[i]["point"] if wanted else Vector3.ZERO
		if wanted:
			if recess == null or not is_instance_valid(recess):
				recess = CardRecessView.new()
				add_child(recess)
				while recesses.size() <= i:
					recesses.append(null)
				recesses[i] = recess
			recess.seat(glass, PackDrawerView.CASSETTE_SCALE, float(slots[i].get("pitch", 0.0)))
			wanted = not _recess_covered(_recess_rect(glass, recess.opening_half()), covering)
		if not wanted:
			table_screen.clear_pit(pit)
			if recess != null and is_instance_valid(recess):
				recess.visible = false
			continue
		recess.visible = true
		var ware: Variant = slots[i]["pack"]
		var shade: Color = ShelfStackView.BAY_EMPTY
		if ware is Pack:
			var pack := ware as Pack
			shade = PackDrawerView.card_shade(Pack.shelf_of(pack), pack.tier, pack.catalyst_id,
				pack.stamp_net, pack.is_compressed())
		elif ware != null:
			shade = ShopController.ware_tint(ware)
		recess.set_tint(shade)
		table_screen.set_lift_pit(pit, glass, recess.opening_half())

## Das Display-Rechteck einer Mulde.
func _recess_rect(glass: Vector3, half: Vector2) -> Rect2:
	var a := table_screen.world_to_pixel(glass - Vector3(half.x, 0.0, half.y))
	var b := table_screen.world_to_pixel(glass + Vector3(half.x, 0.0, half.y))
	return Rect2(a, b - a).abs()

func _recess_covered(rect: Rect2, covering: Array[int]) -> bool:
	for pit: int in covering:
		if table_screen.pit_open(pit) and table_screen.pit_rect(pit).intersects(rect):
			return true
	return false

## Der Griff auf einen Platz: das liegende Paket hebt sich an und leuchtet auf -
## dieselbe Geste wie im Magazin; eine Auskunft erscheint nicht.
## GEFRAGT je Bild (der Zeiger liegt auf dem Tisch).
func _sync_shop_pack_hover() -> void:
	if charm_shop == null or not is_instance_valid(charm_shop):
		return
	var pixel := Vector2(-1, -1)
	# Während einer Fahrt hebt der Griff nichts: die Sektion trägt den Körper.
	if _shop_packs_visible() and _table_operable() and not _shop_packs_riding():
		pixel = _screen_pixel(get_viewport().get_mouse_position())
	var rects := charm_shop.place_rects()
	var hovered := -1
	for seat: int in shop_pack_cells:
		if pixel.x >= 0.0 and seat < rects.size() and rects[seat].has_point(pixel):
			hovered = seat
			break
	# Der SPIELRAUM: ohne neuen Platz hält das gehoverte Paket den Zeiger noch.
	if hovered < 0 and pixel.x >= 0.0:
		for seat: int in shop_pack_cells:
			if _cell_holds_pointer(shop_pack_cells[seat], get_viewport().get_mouse_position()):
				hovered = seat
				break
	for seat: int in shop_pack_cells:
		var cell: DataCellView = shop_pack_cells[seat]
		if cell != null and is_instance_valid(cell):
			cell.set_hovered(seat == hovered)

## Laufwechsel: die Ware des alten Ladens liegt nirgends mehr.
func _drop_shop_packs() -> void:
	for seat: int in shop_pack_cells:
		_free_data_cell(shop_pack_cells[seat])
	shop_pack_cells.clear()
	_shop_pack_keys.clear()
	_settle_shop_pack_shaft()  # auch, was noch hinausfuhr, gehört dem alten Laden
	if table_screen != null:
		for pit: int in TableScreen.SHOP_BAY_PITS:
			table_screen.clear_pit(pit)

#region Der WURF
# Das Bewegungs-Gesetz liest sich nach URHEBER: was der SPIELER ZAHLT, fliegt als
# KÖRPER im ballistischen Bogen über den Filz - vom echten Zuhause der Ressource zum
# Ziel. (Was der TISCH liefert, reist als Licht über die gelegten Adern; was er
# präsentiert oder einzieht, fährt per Hebebühne - die bleibt dem Haus.)
# EINE Zeremonie für alle Zahlungen: sie bekommt fertige Körper samt Weg, staffelt
# sie zur Salve und meldet die Laufzeit. Die Körper gehören scene_root und sind reine
# Zeremonie - keine Buchung hängt an einem von ihnen, die Quelle rendert längst OHNE
# das geworfene Stück, und JEDER Abbruch läuft durch _settle_throws.

## Ein Wurf dauert eine halbe Sekunde; eine Salve staffelt sich um THROW_STAGGER.
const THROW_TIME := 0.5
const THROW_STAGGER := 0.06
## Scheitelhöhe des Bogens als Anteil der Wurfweite, gedeckelt - über den halben
## Tisch fliegt nichts in den Himmel.
const THROW_ARC_SHARE := 0.22
const THROW_ARC_MIN := 1.4
const THROW_ARC_MAX := 7.0
## Das SETZEN bei der Landung: das Stück federt kurz nach.
const THROW_SET := 0.35
const THROW_SET_TIME := 0.1
## Ein geworfenes Stück trudelt - und landet FLACH: das Trudeln endet auf GANZEN
## Umdrehungen je Achse, also genau in der Lage, in der das Stück gebaut wurde.
## Nichts bleibt schief im Glas stecken.
const THROW_SPIN := Vector3(TAU, TAU, TAU)
## Mehr Stücke wirft niemand: eine Salve ist eine Geste, keine Energie.
const THROW_SALVO_CAP := 8
## Wie weit eine Salve um ihren Platz streut - ein Haufen, kein Turm. Geld streut
## NICHT: es stapelt (throw_stack_lift).
const THROW_SCATTER := ChipStackView.CHIP_RADIUS * 1.5

## Was gerade FLIEGT, und die Fahrten dazu - der eine Aufräum-Pfad räumt beides.
var _thrown: Array[Node3D] = []
var _throw_tweens: Array[Tween] = []

## Die EINE Wurf-Zeremonie. entries sind {body, from, to} in Weltmaßen und fliegen
## der Reihe nach gestaffelt los; on_land feuert, wenn das LETZTE Stück liegt, und
## erst danach räumt die Zeremonie ihre Flugkörper ab. Liefert die Gesamtlaufzeit.
## hand_over: die gelandeten Körper gehören danach dem Aufrufer (er bekommt sie in
## on_land gereicht) - so kann die Hebebühne genau die Stücke einsenken, die eben
## gelandet sind, statt sie zu ersetzen.
func _throw_bodies(entries: Array, on_land := Callable(),
		hand_over := false) -> float:
	if entries.is_empty():
		if on_land.is_valid():
			if hand_over:
				on_land.call([] as Array)
			else:
				on_land.call()
		return 0.0
	var launched := run
	var bodies: Array[Node3D] = []
	var tweens: Array[Tween] = []
	for i in entries.size():
		var entry: Dictionary = entries[i]
		var body: Node3D = entry["body"]
		if body == null or not is_instance_valid(body):
			continue
		bodies.append(body)
		_thrown.append(body)
		tweens.append(_throw_one(body, entry["from"], entry["to"],
			THROW_STAGGER * float(i)))
	var travel := THROW_TIME + THROW_SET_TIME \
		+ THROW_STAGGER * float(maxi(entries.size() - 1, 0))
	get_tree().create_timer(travel).timeout.connect(func() -> void:
		if run != launched:
			return  # der Laufwechsel hat längst alles abgeräumt
		# Erst die Fahrt aus, dann der Körper fort - ein Tween, der auf einen
		# entfernten Knoten schreibt, meldet einen Fehler.
		_kill_throws(tweens)
		if hand_over:
			for body: Node3D in bodies:
				_thrown.erase(body)
			if on_land.is_valid():
				on_land.call(bodies)
			return
		if on_land.is_valid():
			on_land.call()
		_clear_thrown(bodies))
	return travel

## EIN Wurf: ballistischer Bogen (XZ linear, Y als Parabel über dem Filz), Trudeln im
## Flug und ein kurzes Setzen bei der Landung.
func _throw_one(body: Node3D, from: Vector3, to: Vector3, delay: float) -> Tween:
	body.global_position = from
	body.visible = true
	var peak := clampf(Vector2(to.x - from.x, to.z - from.z).length() * THROW_ARC_SHARE,
		THROW_ARC_MIN, THROW_ARC_MAX)
	var spin := body.rotation + THROW_SPIN
	var tween := create_tween()
	_throw_tweens.append(tween)
	if delay > 0.0:
		tween.tween_interval(delay)
	tween.tween_method(_fly_arc.bind(body, from, to, peak), 0.0, 1.0, THROW_TIME)
	tween.parallel().tween_property(body, "rotation", spin, THROW_TIME) \
		.set_trans(Tween.TRANS_SINE)
	tween.tween_property(body, "global_position", to + Vector3.UP * THROW_SET,
		THROW_SET_TIME * 0.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.tween_property(body, "global_position", to, THROW_SET_TIME * 0.6) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	return tween

## Die Bahn selbst - gebunden statt als Lambda, damit sie eine gewöhnliche Funktion
## bleibt (der Tween reicht den Fortschritt voran).
func _fly_arc(t: float, body: Node3D, from: Vector3, to: Vector3, peak: float) -> void:
	if body == null or not is_instance_valid(body):
		return
	var at := from.lerp(to, t)
	at.y += 4.0 * peak * t * (1.0 - t)
	body.global_position = at

## Wohin das i-te Stück einer Salve fällt: ein kleiner Fächer um den Platz - und
## immer FLOOR_CLEAR über der Fläche, sonst steckte das Stück im Glas.
func _throw_scatter(target: Vector3, index: int, count: int) -> Vector3:
	var lie := target + Vector3.UP * BetPrizeView.FLOOR_CLEAR
	if count <= 1:
		return lie
	var angle := TAU * float(index) / float(count) + 0.6
	return lie + Vector3(cos(angle), 0.0, sin(angle)) * THROW_SCATTER

## Der Einlauf der Rinne des geworfenen Werts - dort hebt geworfenes Geld ab.
func _treasure_throw_point(value: int = 1) -> Vector3:
	var rank := maxi(ChipTrayView.rank_of(value), 0)
	return chip_tray.entry_point(rank) + Vector3.UP * ChipStackView.CHIP_HEIGHT

## EIN Wurf-Chip in echter Stückelung (geteilte Meshes und Materialien).
func _throw_chip_body(value: int) -> Node3D:
	var ghost := ChipStackView.ghost_tower(value, 1)
	add_child(ghost)
	return ghost

## Die Körper einer GELD-Salve: ein Chip je Stückelung des Zahlplans, höchster Wert
## zuerst, gedeckelt - so fliegt sichtbar, was der Spieler wirklich hinlegt.
func _throw_chip_bodies(values: Array[int]) -> Array[Node3D]:
	var out: Array[Node3D] = []
	for i in mini(values.size(), THROW_SALVO_CAP):
		out.append(_throw_chip_body(values[i]))
	return out

## Eine lose Elko-Zelle als Wurfkörper - dieselbe Dose wie in der Bank, nur an einem
## Halter, dessen Ursprung der Flug fassen darf.
func _throw_energy_body() -> Node3D:
	var holder := Node3D.new()
	holder.name = "WurfElko"
	add_child(holder)
	holder.add_child(ElkoBody.build())
	return holder

## Eine liegende Kassette als Wurfkörper - dieselbe Ware, die auch im Magazin liegt,
## in IHRER Sorte und Größe: geopfert wird genau, was der Knopf genannt hat.
func _throw_cell_body(at: Vector3, sort := Pack.SHELF_SPECIAL,
		tier := Pack.TIER_NORMAL) -> Node3D:
	var cell := _spawn_data_cell(sort, tier, at)
	cell.set_body_scale(PackDrawerView.CASSETTE_SCALE)
	cell.lie_on_glass(at)
	return cell

## Der EINE Aufräum-Pfad des Wurfs: jede Fahrt aus, jeder Flugkörper fort. Ein
## Abbruch mitten im Flug hinterläßt weder Körper noch offene Schuld - gebucht war
## längst, und der Endzustand steht ohnehin.
func _settle_throws() -> void:
	_kill_throws(_throw_tweens.duplicate())
	_clear_thrown(_thrown.duplicate())

func _kill_throws(tweens: Array) -> void:
	for tween: Tween in tweens:
		if tween != null and tween.is_valid():
			tween.kill()
		_throw_tweens.erase(tween)

func _clear_thrown(bodies: Array) -> void:
	for body: Node3D in bodies:
		_thrown.erase(body)
		if body == null or not is_instance_valid(body):
			continue
		remove_child(body)
		body.queue_free()
#endregion

#region Die WUERFEL-BUEHNE
# Das PIT ist ein KREISLAUF. Mit dem Zurren der Runde sinkt das ganze Pool-Tray als
# TRÄGER auf die Plattform und bleibt dort SICHTBAR stehen - ein ordentliches Raster
# hinter fast durchsichtigem Glas. Jeder Deck-Eintrag hat EINEN festen Träger-Sitz
# (Buch-Ordnung wie das Tray); gezogene Würfel hinterlassen LÜCKEN, nichts rückt
# einzeln nach - und ist die vorderste Pool-Reihe leer, fährt der GANZE Träger eine
# Reihen-Teilung vor: das Loch steht fest, der Träger bewegt sich darunter.
# Abgelegte Würfel SCHLUCKT der Tisch an ihrem Liegeplatz in der Wurfgrube (eine
# würfelgroße Sektion, PIT_SWALLOW) und behält sie VERBORGEN: je voller Reihe EINMAL
# gemischt gebucht, sichtbar im Vorrat bleiben nur Ungenutzte (Spieler-Wunsch 2026-10-25).
# Am Rundenende fährt der Träger herauf: Rest plus Ablage IST der neue Pool.
# Die WARTESCHLANGE fährt je Würfel eine eigene Plattform-Fahrt auf.

## Wie tief eine Würfel-Hebebühne fährt: der Würfel muß durch sein Öffnungsband passen
## (Ruhehöhe plus halber Würfel), sonst streift er den Sturz. rest: die Ruhehöhe des Trays.
func _tray_shaft_depth(rest := DiceTrayView.FLOAT_HEIGHT) -> float:
	var top := rest + DiceTrayView.DIE_SCALE * DieBuilder.HALF_EXTENT
	return maxf(VitrineView.shaft_depth(), top * VitrineView.SHAFT_ROOM)

## Die Park-Tiefe der RUNDE: die sitzenden Würfel stehen mit ihrer Oberseite
## POOL_SEATED_PROUD über der Fläche. Kein Schirm darüber - sie durchstießen ihn.
func _pool_park_depth() -> float:
	return _pool_rest() + DiceTrayView.DIE_SCALE * DieBuilder.HALF_EXTENT - POOL_SEATED_PROUD

## Die Ruhehöhe der Vorrats-Würfel (sitzend), für jede Rechnung am Vorrat.
func _pool_rest() -> float:
	return pool_tray_view.rest_height() if pool_tray_view != null else DiceTrayView.FLOAT_HEIGHT

## Und wie tief der SCHLUCK: dort geht ein LIEGENDER Würfel durch, mehr nicht.
func _swallow_shaft_depth() -> float:
	var lying := DiceTrayView.DIE_SCALE * DieBuilder.HALF_EXTENT * 2.0
	return maxf(VitrineView.shaft_depth(), lying * VitrineView.SHAFT_ROOM)

## Der Fußabdruck einer Platz-Spanne: ihr Slotraster plus einen halben Platz Saum.
## Gerechnet aus den SITZEN, nie an Körpern gemessen - wer gerade fährt, steht
## woanders.
func _tray_span_field(tray: DiceTrayView, slots: Array) -> Dictionary:
	if tray == null or slots.is_empty() or tray.slot_roots.is_empty():
		return {}
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for i: int in slots:
		if i < 0 or i >= tray.slot_roots.size():
			continue
		var at := tray.slot_home_position(i)
		lo = Vector2(minf(lo.x, at.x), minf(lo.y, at.z))
		hi = Vector2(maxf(hi.x, at.x), maxf(hi.y, at.z))
	if lo.x > hi.x:
		return {}
	return _field_of(lo, hi)

## Der Grundriß des Vorrats-Platzes - und damit des offenen PITs: das ganze
## Slotraster des Trays plus Saum, gerechnet vom HEIMAT-Ort. Der Träger rückt
## darunter vor, das Loch bleibt stehen.
func _pool_field() -> Dictionary:
	if pool_tray_view == null or pool_tray_view.slot_roots.is_empty():
		return {}
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for i in pool_tray_view.slot_roots.size():
		var at := _pool_tray_home + pool_tray_view.slot_offset(i)
		lo = Vector2(minf(lo.x, at.x), minf(lo.y, at.z))
		hi = Vector2(maxf(hi.x, at.x), maxf(hi.y, at.z))
	return _field_of(lo, hi)

func _field_of(lo: Vector2, hi: Vector2) -> Dictionary:
	return {
		"at": Vector3((lo.x + hi.x) * 0.5, 0.0, (lo.y + hi.y) * 0.5),
		"half": Vector2((hi.x - lo.x) * 0.5 + TRAY_PIT_SEAM.x,
			(hi.y - lo.y) * 0.5 + TRAY_PIT_SEAM.y),
	}

## Wie weit der vordere Hohlraum des Vorrats reichen darf: bis vor den GRABEN der Walze,
## der eine Naht unter dem Pool-Loch beginnt - ein Hohlraum unter ihm läse sich als
## schwarzer Balken. Zwilling von _bet_cavity_reach.
func _pool_cavity_reach(field: Dictionary) -> float:
	if table_screen == null or field.is_empty():
		return 0.0
	var workshop: WorkshopView = table_screen.workshop_window
	if workshop == null or not is_instance_valid(workshop):
		return 0.0
	var area := workshop.drum_pit_rect()
	if area.size.x <= 0.0 or area.size.y <= 0.0:
		return 0.0
	var at: Vector3 = field["at"]
	var front := at.x - (field["half"] as Vector2).x
	# Bild-oben ist Welt +X: die Oberkante des Grabens liegt dem Pool am nächsten.
	var edge := table_screen.pixel_to_world(area.position).x
	# Vor und hinter dem Hohlraum steht je eine Wand - die zählen mit.
	return maxf(front - edge - LiftShaftView.WALL * 2.0, 0.05)

## Die Sektion des Vorrats, gestellt und verdrahtet - der EINE Schreiber ihrer
## Konfiguration, und sie kennt ZWEI: für die RUNDE flach (_pool_park_depth) und ohne
## Schirm (der Vorrat ragt aus dem Pit, ein Glas darüber wäre durchstoßen), für die
## GLAS-ANSICHT tief (_tray_shaft_depth) mit Schirm und Anzeige-Haut. _deck_glass ist
## der einzige Entscheider - ohne ihn steht die Runden-Konfiguration unverändert da.
func _pool_shaft_on(field: Dictionary) -> LiftShaftView:
	if table_screen == null or field.is_empty():
		return null
	if pool_shaft == null or not is_instance_valid(pool_shaft):
		pool_shaft = LiftShaftView.new("PoolShaft")
		add_child(pool_shaft)
		pool_shaft.opened.connect(func(at: Vector3, hole: Vector2) -> void:
			table_screen.set_lift_pit(TableScreen.PIT_POOL, at, hole))
		pool_shaft.closed.connect(func() -> void:
			table_screen.clear_pit(TableScreen.PIT_POOL))
	pool_shaft.deck_skin = table_screen.display_skin()
	pool_shaft.order_skin(PIT_SKIN)
	pool_shaft.front_cavity_reach = _pool_cavity_reach(field)
	if _deck_glass:
		pool_shaft.order_cover("", DECK_GLASS_TINT)
		pool_shaft.order_cover_skin(table_screen.deck_glass_skin())
		pool_shaft.setup(field["at"], field["half"], _tray_shaft_depth(_pool_rest()))
	else:
		pool_shaft.drop_cover()  # nimmt die Anzeige-Haut mit
		pool_shaft.setup(field["at"], field["half"], _pool_park_depth())
	return pool_shaft

## Die Maschine EINES Warteschlangen-Platzes - je Platz eine eigene, damit die
## gestaffelten Fahrten überlappen dürfen (eine Maschine ist ein Loch).
func _queue_shaft_for(slot: int) -> LiftShaftView:
	if table_screen == null or queue_tray_view == null \
			or slot < 0 or slot >= queue_tray_view.slot_roots.size():
		return null
	var field := _tray_span_field(queue_tray_view, [slot])
	if field.is_empty():
		return null
	# Nachbar-Löcher berühren sich NIE (die Schwarzmarkt-Regel): der volle Saum
	# zweier Plätze stößt exakt aneinander, und die Wand einer Maschine ragt über
	# ihr Loch hinaus - also weicht jedes Loch um Wand plus Fuge zurück. Puck
	# (r 0,62) und Würfel (0,6) passen durch die verbleibenden 0,74.
	field["half"] = (field["half"] as Vector2) \
		- Vector2(0.0, LiftShaftView.WALL + 0.06)
	while _queue_shafts.size() <= slot:
		_queue_shafts.append(null)
	var shaft := _queue_shafts[slot]
	if shaft == null or not is_instance_valid(shaft):
		shaft = LiftShaftView.new("QueueShaft%d" % slot)
		shaft.glow_rim = false
		add_child(shaft)
		var pit := TableScreen.queue_pit(slot)
		shaft.opened.connect(func(at: Vector3, hole: Vector2) -> void:
			table_screen.set_lift_pit(pit, at, hole))
		shaft.closed.connect(func() -> void:
			table_screen.clear_pit(pit))
		_queue_shafts[slot] = shaft
	shaft.deck_skin = table_screen.display_skin()
	shaft.order_skin(PIT_SKIN)
	# Der hintere Hohlraum reicht unter die versenkte Wurfgrube - er bleibt unter ihrem Boden.
	shaft.back_cavity_sink = DicePit.FLOOR_DROP + 0.05
	shaft.setup(field["at"], field["half"], _tray_shaft_depth())
	return shaft

## Die Bahn des SCHLUCKS: ein würfelgroßes Loch, das unter den Liegeplatz des
## gerade abgehenden Würfels wandert. Drei Bahnen, damit die Staffel überlappt.
## Zuschnitt und Tiefe sind Parameter: derselbe Fahrweg zieht beim TAUSCH einen
## SCHWEBENDEN Würfel an seinem Pool-Sitz ein (anderes Feld, tieferer Schacht).
func _swallow_shaft_for(lane: int, at: Vector3, half := SWALLOW_HALF,
		depth := 0.0) -> LiftShaftView:
	if table_screen == null:
		return null
	while _swallow_shafts.size() < TableScreen.SWALLOW_PIT_COUNT:
		_swallow_shafts.append(null)
	var shaft := _swallow_shafts[lane]
	if shaft == null or not is_instance_valid(shaft):
		shaft = LiftShaftView.new("SwallowShaft%d" % lane)
		shaft.glow_rim = false
		add_child(shaft)
		var pit := TableScreen.swallow_pit(lane)
		shaft.opened.connect(func(spot: Vector3, hole: Vector2) -> void:
			table_screen.set_lift_pit(pit, spot, hole))
		shaft.closed.connect(func() -> void:
			table_screen.clear_pit(pit))
		_swallow_shafts[lane] = shaft
	shaft.deck_skin = table_screen.display_skin()
	shaft.order_skin(PIT_SKIN)
	shaft.setup(Vector3(at.x, _table_y_at(at), at.z), half,
		depth if depth > 0.0 else _swallow_shaft_depth())
	return shaft

# --- Der TRÄGER: Sitz-Plan, Park, Reihen-Vorrücken ------------------------------

## Der Heimat-Ort des Trägers, um die schon gefahrenen Reihen versetzt.
func _carrier_home() -> Vector3:
	return _pool_tray_home + Vector3(float(_carrier_shift) * DiceTrayView.SPACING.x, 0.0, 0.0)

## Und derselbe Punkt auf der Grubensohle - dort steht er die ganze Runde.
func _carrier_park() -> Vector3:
	var at := _carrier_home()
	if pool_shaft != null and is_instance_valid(pool_shaft):
		at.y -= pool_shaft.park_y()
	return at

## Der erste Sitz der ABLAGE: gleich hinter dem letzten Pool-Sitz.
func _ablage_base() -> int:
	return round_pool_kinds.size() + _labor_seat_room()

## Gezurrt ist der Stapel gemischt, ein Labor-Würfel hat darin keinen Platz: der Träger
## hält je einen leeren Sitz hinter dem Stapel frei, damit der Vorrat seine Lücke zeigt.
func _labor_seat_room() -> int:
	return run.labor_dice().size() if run != null else 0

## Wieviele Träger-Reihen schon leer sind - alles vor dem Warteschlangen-Fenster ist
## gezogen, und eine Reihe zählt erst, wenn sie GANZ leer ist.
func _wanted_carrier_shift() -> int:
	if pool_tray_view == null:
		return 0
	return DiceTrayView.rows_before(next_draw_index + _queue_display_capacity(),
		pool_tray_view.columns)

## Der EINE Schreiber des Träger-STANDES: je Bild gefragt, gefahren nur der
## Unterschied - und nie, während die Maschine ihn selbst führt. Endzustand zuerst:
## der Sitz-Plan gilt sofort, gefahren wird bloß der Weg dorthin.
func _sync_carrier_shift() -> void:
	if _pool_standing or pool_tray_view == null or _pool_parked_field.is_empty():
		return
	if _deck_glass:
		return  # in der Glas-Ansicht ist der Vorrat kein Träger, nur abgesenkt
	if pool_shaft == null or not is_instance_valid(pool_shaft) or pool_shaft.riding():
		return
	if _carrier_tween != null and _carrier_tween.is_valid() and _carrier_tween.is_running():
		return
	if not _carrier_leaving.is_empty():
		return  # dort sitzt noch einer und fährt gerade ab - die Reihe ist nicht leer
	var wanted := _wanted_carrier_shift()
	if wanted == _carrier_shift:
		return
	_carrier_shift = wanted
	_carrier_tween = create_tween()
	_carrier_tween.tween_property(pool_tray_view, "global_position", _carrier_park(),
		CARRIER_SHIFT_TIME).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

## Der harte Stand des Trägers - jeder Abbruch geht durch ihn.
func _seat_carrier_hard() -> void:
	_stop_stage_tween(_carrier_tween)
	_carrier_tween = null
	if pool_tray_view == null:
		return
	pool_tray_view.visible = true
	pool_tray_view.global_position = _pool_tray_home if _pool_standing else _carrier_park()

func _stop_stage_tween(tween: Tween) -> void:
	if tween != null and tween.is_valid():
		tween.kill()

## Das Zurren der Runde senkt den Vorrat: das Pool-Tray fährt als bleibendes CARGO
## der Plattform hinab und steht danach SICHTBAR im offenen Pit, der Schirm darüber.
## Endzustand zuerst: das Stehen-Bit fällt, bevor die Fahrt läuft.
func _sink_pool_tray() -> void:
	if not _pool_standing or pool_tray_view == null or table_screen == null:
		return
	# Der Träger braucht seinen ganzen Sitz-Plan, bevor sein Loch daran gemessen wird.
	pool_tray_view.ensure_capacity(maxi(round_pool_kinds.size() + _labor_seat_room(), 1))
	var field := _pool_field()
	if field.is_empty():
		return
	_pool_standing = false
	_pool_parked_field = field
	_carrier_shift = 0
	_tray_stage_gen += 1
	_refresh_deck_trays()  # ab hier trägt das Tray den Sitz-Plan, nicht die Aufreihung
	_rebuild_bench_stage()  # der Bühnen-Würfel sitzt jetzt im Träger
	# Versenkt spiegelt der Vorrat nicht - sein Bild geisterte sonst über der Fläche.
	ScreenReflection.set_reflective(pool_tray_view, false)
	var shaft := _pool_shaft_on(field)
	if shaft == null:
		_seat_carrier_hard()
		return
	var tween := shaft.run_park([], [], [], [], 0.0, Callable(),
		[pool_tray_view], [_carrier_home()])
	if tween == null:
		shaft.park_hard()
		_seat_carrier_hard()

## Der EINE Schreiber des PIT-Endzustands: die Grube steht offen auf dem Platz des
## Vorrats, die Plattform auf Park-Tiefe, das Glas darüber. Je Bild gefragt - ein
## fremder Aufräum-Pfad schließt sie, und hier steht sie beim nächsten Hinsehen
## wieder. Eine laufende Fahrt schreibt ihren Zustand selbst.
func _park_pool_shaft() -> void:
	if _pool_standing or _pool_parked_field.is_empty():
		return
	var shaft := _pool_shaft_on(_pool_parked_field)
	if shaft == null or shaft.riding():
		return
	if not shaft.visible or not is_equal_approx(shaft.platform_y(), -shaft.park_y()):
		shaft.park_hard()
		# Die Glas-Ansicht führt keinen Träger: ihr Vorrat steht schlicht auf der Sohle.
		if _deck_glass and pool_tray_view != null:
			pool_tray_view.global_position = _pool_tray_home - Vector3.UP * shaft.park_y()
	_sync_carrier_shift()

## Die Belegung des geparkten Trägers: Platz i IST Deck-Eintrag i. Belegt ab dem
## Warteschlangen-Fenster, davor Lücken; ein Sitz, dessen Würfel gerade ABFÄHRT,
## zeigt ihn weiter, bis seine Fahrt steht.
func _carrier_seats() -> Array[DieDefinition]:
	var seats: Array[DieDefinition] = []
	var start := next_draw_index + _queue_display_capacity()
	for d in round_pool_kinds.size():
		var def: DieDefinition = round_pool_kinds[d]
		if def == null or not _tray_shows(def):
			seats.append(null)
		elif d < start and not _carrier_leaving.has(d):
			seats.append(null)
		else:
			seats.append(def)
	for _gap in _labor_seat_room():
		seats.append(null)
	return seats

## Der ABGANG eines gezogenen Würfels vom Träger: er sinkt an SEINEM Sitz in die
## Plattform - Träger-intern, das Loch steht ja offen. Gestaffelt, damit eine Fuhre
## als Folge einzelner Züge liest.
func _leave_carrier_seats(seats: Array) -> void:
	if _pool_standing or pool_tray_view == null:
		return
	var generation := _tray_stage_gen
	var launched := run
	var step := 0
	var deep := -DiceTrayView.DIE_SCALE * DieBuilder.HALF_EXTENT * 2.0
	# Der Abgang TAKTET mit der Staffel, die ihn abholt: derselbe Versatz wie
	# zwischen den Starts der Warteschlangen-Fahrten, links nach rechts.
	var gap := QUEUE_RIDE_STAGGER
	_carrier_sinks = _carrier_sinks.filter(func(t: Tween) -> bool:
		return t != null and t.is_valid())
	for seat: int in seats:
		if seat < 0 or seat >= pool_tray_view.slot_roots.size():
			continue
		if not pool_tray_view.slot_roots[seat].visible:
			continue
		_carrier_leaving[seat] = true
		pool_tray_view.set_slot_riding(seat, true)
		var root := pool_tray_view.slot_roots[seat]
		var tween := create_tween()
		tween.tween_interval(float(step) * gap)
		tween.tween_property(root, "position:y", deep, CARRIER_SINK_TIME) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		tween.tween_callback(func() -> void:
			_finish_carrier_leave(seat, generation, launched))
		_carrier_sinks.append(tween)
		step += 1

func _finish_carrier_leave(seat: int, generation: int, launched: GameRun) -> void:
	if pool_tray_view == null or seat >= pool_tray_view.slot_roots.size():
		return
	_carrier_leaving.erase(seat)
	pool_tray_view.set_slot_visible(seat, false)
	pool_tray_view.slot_roots[seat].position.y = pool_tray_view.rest_height()
	pool_tray_view.set_slot_riding(seat, false)
	if generation == _tray_stage_gen and run == launched:
		_refresh_deck_trays()  # der Schreiber bestätigt die Lücke

## Alle laufenden Abgänge hart beenden - ein getöteter Tween meldet nie fertig.
func _reset_carrier_leaving() -> void:
	for tween in _carrier_sinks:
		_stop_stage_tween(tween)
	_carrier_sinks.clear()
	if pool_tray_view != null:
		for seat: int in _carrier_leaving.keys():
			if seat < pool_tray_view.slot_roots.size():
				pool_tray_view.slot_roots[seat].position.y = pool_tray_view.rest_height()
				pool_tray_view.set_slot_riding(seat, false)
	_carrier_leaving.clear()

# --- Der SCHLUCK: der Tisch zieht den abgelegten Würfel an Ort und Stelle ein ----

## Ein abgelegter Würfel verläßt den Tisch dort, wo er LIEGT: eine würfelgroße
## Sektion öffnet unter ihm, senkt ihn ein und schließt wieder (Hebebühne, kein
## Flug). Gebucht ist längst (discarded_this_round); gemerkt wird hier die Ablage-
## ORDNUNG, aus der am Rundenende der neue Pool entsteht.
## from[i] ist die WELT-Lage des echten Grubenkörpers (Transform3D) oder null - ein
## Würfel ohne Körper (leerer Slot am Poolende) wandert nur in den Puffer, zu fahren
## gibt es dort nichts. Geschluckt wird von LINKS nach RECHTS (Welt +Z), und der
## Doppelgänger steht SOFORT in der Lage des Originals da - der Rufer versteckt es
## im selben Bild, der Tausch ist unsichtbar.
func _swallow_dice(defs: Array[DieDefinition], faces: Array[int], from: Array) -> void:
	var items: Array[Dictionary] = []
	for i in defs.size():
		if defs[i] == null:
			continue
		items.append({
			"def": defs[i],
			"face": faces[i] if i < faces.size() else -1,
			"at": from[i] if i < from.size() else null,
		})
	items.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var az: float = (a["at"] as Transform3D).origin.z if a["at"] != null else INF
		var bz: float = (b["at"] as Transform3D).origin.z if b["at"] != null else INF
		return az < bz)
	for item in items:
		var entry := {"def": item["def"], "face": int(item["face"]), "landed": false}
		_ablage_buffer.append(entry)
		var pose: Variant = item["at"]
		if pose == null or _pool_standing or table_screen == null:
			entry["landed"] = true
			continue
		_swallow_queue.append({
			"body": _swallow_die_body(item["def"], pose as Transform3D),
			"seat": (pose as Transform3D).origin,
			"entry": entry,
		})
	_pump_swallow()
	_flush_ablage_rows()

## Sind noch Schlucke unterwegs oder bestellt?
func _swallow_busy() -> bool:
	if not _swallow_queue.is_empty():
		return true
	for body in _swallow_bodies:
		if body != null:
			return true
	return false

## Die Abgänge: je Würfel eine Bahn, jede eine Maschine mit eigenem Loch - ein Schub
## geht ZUGLEICH; wer keine Bahn findet, wartet auf die frei werdende.
func _pump_swallow() -> void:
	while _swallow_bodies.size() < TableScreen.SWALLOW_PIT_COUNT:
		_swallow_bodies.append(null)
	while not _swallow_queue.is_empty():
		var lane := _swallow_bodies.find(null)
		if lane == -1:
			return  # alle Bahnen fahren - die nächste freie pumpt weiter
		var item: Dictionary = _swallow_queue.pop_front()
		var body: Node3D = item["body"]
		var entry: Dictionary = item["entry"]
		var shaft := _swallow_shaft_for(lane, item["seat"])
		var tween: Tween = null
		if shaft != null:
			tween = shaft.run_take([body], [item["seat"]], 0.0)
		if tween == null:
			_drop_stage_body(body)
			entry["landed"] = true
			_flush_ablage_rows()
			continue
		tween.set_speed_scale(SWALLOW_SPEED)
		_sfx(&"dice_swallow")
		_swallow_bodies[lane] = body
		var generation := _tray_stage_gen
		var launched := run
		tween.finished.connect(func() -> void:
			_swallow_bodies[lane] = null
			_drop_stage_body(body)
			if generation != _tray_stage_gen or run != launched:
				return
			entry["landed"] = true
			_flush_ablage_rows()
			_pump_swallow())

## Der Wegwerf-Körper des Schlucks: derselbe Bau wie ein Grubenwürfel, aber ohne
## Physik - gespawnt in der LAGE des Originals, damit der Tausch unsichtbar ist;
## er geht so hinunter, wie er lag.
func _swallow_die_body(def: DieDefinition, pose: Transform3D) -> Node3D:
	var die := _lying_die_body(def, -1)
	add_child(die)
	die.global_transform = Transform3D(pose.basis.orthonormalized(), pose.origin)
	die.scale = Vector3.ONE * DiceTrayView.DIE_SCALE
	return die

func _drop_stage_body(body: Node3D) -> void:
	if body == null or not is_instance_valid(body):
		return
	body.get_parent().remove_child(body)
	body.queue_free()

# --- Die ABLAGE: verborgene Reihen im Tisch -------------------------------------

## Volle Reihen werden erst gebucht, wenn ihre Würfel wirklich UNTEN sind ("landed",
## gesetzt von der Schluck-Fahrt). Der Puffer hält die Schluck-ORDNUNG, gelandet wird
## auch quer dazu.
func _flush_ablage_rows() -> void:
	if pool_tray_view == null or _pool_standing:
		return
	var width := pool_tray_view.columns
	while width > 0 and _row_landed(width):
		var row: Array = _ablage_buffer.slice(0, width)
		_ablage_buffer = _ablage_buffer.slice(width, _ablage_buffer.size())
		_play_ablage_row(row)

## Liegen die vordersten width Einträge des Puffers schon unten?
func _row_landed(width: int) -> bool:
	if _ablage_buffer.size() < width:
		return false
	for i in width:
		if not _ablage_buffer[i]["landed"]:
			return false
	return true

## Ein LIEGENDER Würfel in Tray-Lage: die gemerkte Seite oben, die Ziffer aufrecht.
func _lying_die_body(def: DieDefinition, face: int) -> Node3D:
	var die := DieBuilder.build()
	var pose := Quaternion(Vector3.UP, DiceTrayView.YAW_REST) * DiceTrayView.face_up_pose(face)
	die.transform = Transform3D(Basis(pose).scaled(Vector3.ONE * DiceTrayView.DIE_SCALE),
		Vector3.ZERO)
	var body: RigidBody3D = die.get_node("RigidBody3D")
	body.freeze = true
	body.collision_layer = 0
	body.collision_mask = 0
	var display: DieFaceDisplay = die.get_node("RigidBody3D/Faces")
	display.apply_definition(def)
	display.set_tint(DiceController.KIND_TINTS.get(def.style_id, Color.WHITE))
	return die

## Eine volle Ablage-Reihe wird gebucht, ohne Körper - sie liegt verborgen im Tisch.
func _play_ablage_row(items: Array) -> void:
	if items.is_empty() or pool_tray_view == null or _pool_standing:
		return
	for item: Dictionary in items:
		_ablage_seats.append({"def": item["def"], "face": int(item["face"]),
			"seat": _ablage_base() + _ablage_seats.size()})

## Die Ablage fort - der EINE Aufräum-Pfad ihrer Körper.
func _reset_ablage_hard() -> void:
	_ablage_seats.clear()
	_ablage_buffer.clear()

# --- Die Warteschlange fährt je Würfel eine eigene Plattform auf ----------------

## Der EINE Schreiber der Warteschlangen-Bühne. Er vergleicht die gewollte Belegung
## mit der stehenden und fährt NUR den Unterschied: die Reihe tritt als Ganzes auf
## (ein Auftritt), danach fährt je nachgerücktem Würfel eine EIGENE Sektion.
## Endzustand zuerst, also startet ein Re-Sync mitten in der Fahrt nichts neu.
func _sync_queue_stage(delay := 0.0) -> void:
	if queue_tray_view == null or table_screen == null:
		return
	var count := queue_tray_view.slot_roots.size()
	while _queue_dice_up.size() < count:
		_queue_dice_up.append(false)
	if not (queue_activated and _is_playing()):
		if _queue_staged:
			_lower_queue_row()
		return
	if not _queue_staged:
		_raise_queue_row(delay)
		return
	var wanted: Array[bool] = []
	for i in count:
		wanted.append(queue_tray_view.slot_defs[i] != null)
	var enter := DiceTrayView.stage_entering(wanted, _queue_dice_up)
	for i in count:
		# Den hat die Wurf-Zeremonie getragen - die Bühne holt ihn nicht nach.
		if not wanted[i]:
			_queue_dice_up[i] = false
	if not enter.is_empty():
		_run_queue_swap(enter, delay)

## Der AUFTRITT der ganzen Reihe: je Platz fährt SEINE Maschine, dicht gestaffelt
## von links nach rechts - EIN Auftritt in sechs Löchern.
func _raise_queue_row(delay: float) -> void:
	_stop_queue_rides()
	_queue_staged = true
	for i in queue_tray_view.slot_roots.size():
		queue_tray_view.set_slot_staged(i, true)
		_queue_dice_up[i] = queue_tray_view.slot_defs[i] != null
		var bodies: Array = [queue_tray_view.slot_emitter(i)]
		var seats: Array = [queue_tray_view.slot_home_position(i)]
		if _queue_dice_up[i]:
			bodies.append(queue_tray_view.slot_roots[i])
			seats.append(queue_tray_view.slot_home_position(i, true))
		_start_queue_ride(i, bodies, seats, [], [],
			delay + float(i) * QUEUE_RIDE_STAGGER)

## Das AUFFÜLLEN fährt je Würfel SEINE eigene Maschine: dicht gestaffelt von links
## nach rechts, die Fahrten überlappen. Der Puck sinkt als MITFAHRER mit der Platte
## und kommt beladen zurück. Endzustand zuerst: die Belegung steht sofort.
func _run_queue_swap(enter: Array, delay: float) -> void:
	for k in enter.size():
		var i: int = enter[k]
		_queue_dice_up[i] = true
		queue_tray_view.set_slot_staged(i, true)  # der Puck steht, er ist längst oben
		_seat_queue_body_below(i)
		_start_queue_ride(i, [queue_tray_view.slot_roots[i]],
			[queue_tray_view.slot_home_position(i, true)],
			[queue_tray_view.slot_emitter(i)],
			[queue_tray_view.slot_home_position(i)],
			delay + float(k) * QUEUE_RIDE_STAGGER)

## Ein Platz, der noch auf SEINE Fahrt wartet, hält seinen Würfel UNTER der Fläche:
## oben stünde er, bevor die Plattform ihn gebracht hat - und sein Zwilling fährt
## gerade erst vom Träger ab (ein Würfel wird nie zweimal gezeigt).
func _seat_queue_body_below(index: int) -> void:
	queue_tray_view.slot_roots[index].global_position = \
		queue_tray_view.slot_home_position(index, true) \
		- Vector3.UP * (_tray_shaft_depth() + DiceTrayView.FLOAT_HEIGHT)
	_set_queue_slot_reflective(index, false)  # steht unter der Fläche - nicht spiegeln

## EINE Einzel-Fahrt: doppelt schnell (set_speed_scale halbiert die GANZE Fahrt,
## der Vorlauf reist im Tween mit und wird darum vorgeteilt). Fällt die Maschine
## aus, steht der Platz sofort hart auf seinem Sitz.
func _start_queue_ride(slot: int, bodies: Array, seats: Array, riders: Array,
		rider_seats: Array, real_delay: float) -> void:
	queue_tray_view.set_slot_riding(slot, true)
	_set_queue_slot_reflective(slot, false)  # fährt unter der Fläche - nicht spiegeln
	var shaft := _queue_shaft_for(slot)
	var tween: Tween = null
	if shaft != null:
		tween = shaft.run_cycle(bodies, seats, real_delay * QUEUE_RIDE_SPEED,
			riders, rider_seats)
	if tween == null:
		_seat_queue_body_hard(slot)
		return
	tween.set_speed_scale(QUEUE_RIDE_SPEED)
	_queue_ride_slots[slot] = true
	var generation := _tray_stage_gen
	var launched := run
	tween.finished.connect(func() -> void:
		_queue_ride_slots.erase(slot)
		if generation != _tray_stage_gen or run != launched:
			return
		queue_tray_view.set_slot_riding(slot, false)
		_set_queue_slot_reflective(slot, true))  # oben angekommen - wieder spiegeln

## Ein Warteschlangen-Platz spiegelt sich nur, wenn er ÜBER der Fläche steht - unter
## dem Tisch geisterte sein Spiegelbild sonst als Reflexion durch die Anzeige
## (Spieler-Entscheid 2026-08-31). Würfel UND Puck, denn beide fahren mit.
func _set_queue_slot_reflective(index: int, on: bool) -> void:
	if queue_tray_view == null or index < 0 \
			or index >= queue_tray_view.slot_roots.size():
		return
	ScreenReflection.set_reflective(queue_tray_view.slot_roots[index], on)
	ScreenReflection.set_reflective(queue_tray_view.slot_emitter(index), on)

## Ein Platz, dessen Fahrt ausfällt oder abbricht, steht sofort auf seinem Sitz -
## ein Würfel, der unter der Fläche vergessen wird, ist der schlimmste Rest. Der
## Puck fährt bei Auftritt und Auffüllen mit, also sitzt auch er hart.
func _seat_queue_body_hard(index: int) -> void:
	if queue_tray_view == null or index < 0 \
			or index >= queue_tray_view.slot_roots.size():
		return
	queue_tray_view.slot_roots[index].global_position = \
		queue_tray_view.slot_home_position(index, true)
	queue_tray_view.slot_emitter(index).global_position = \
		queue_tray_view.slot_home_position(index)
	queue_tray_view.set_slot_riding(index, false)
	_set_queue_slot_reflective(index, true)  # steht auf seinem Sitz - wieder spiegeln

## Alle laufenden Einzel-Fahrten abbrechen: ein getöteter Tween meldet nie fertig,
## also settlet der Abbrecher jede beteiligte Maschine und setzt ihren Platz hart.
func _stop_queue_rides() -> void:
	for slot: int in _queue_ride_slots.keys():
		if slot < _queue_shafts.size() and _queue_shafts[slot] != null \
				and is_instance_valid(_queue_shafts[slot]):
			_queue_shafts[slot].settle_hard()
		_seat_queue_body_hard(slot)
	_queue_ride_slots.clear()

## Der ABGANG der Reihe: alles Stehende (Pucks und Restwürfel) geht per Plattform ab -
## je Platz seine Maschine, dicht gestaffelt von links nach rechts. Zurück kommt der
## Tween der LETZTEN Fahrt: wer auf ihn wartet, hat alle gesehen.
func _lower_queue_row(delay := 0.0) -> Tween:
	if not _queue_staged or queue_tray_view == null:
		return null
	_stop_queue_rides()
	_queue_staged = false
	var last: Tween = null
	for i in queue_tray_view.slot_roots.size():
		var bodies: Array = [queue_tray_view.slot_emitter(i)]
		var seats: Array = [queue_tray_view.slot_home_position(i)]
		if i < _queue_dice_up.size() and _queue_dice_up[i]:
			bodies.append(queue_tray_view.slot_roots[i])
			seats.append(queue_tray_view.slot_home_position(i, true))
		_queue_dice_up[i] = false
		_set_queue_slot_reflective(i, false)  # sinkt unter die Fläche - nicht spiegeln
		var slot := i  # je Lambda sein eigener Wert
		var shaft := _queue_shaft_for(i)
		var tween: Tween = null
		if shaft != null:
			tween = shaft.run_exit(bodies, seats,
				(delay + float(i) * QUEUE_RIDE_STAGGER) * QUEUE_RIDE_SPEED,
				func() -> void: _sweep_queue_slot(slot))
		if tween == null:
			_seat_queue_body_hard(i)
			queue_tray_view.set_slot_staged(i, false)
			continue
		tween.set_speed_scale(QUEUE_RIDE_SPEED)
		queue_tray_view.set_slot_riding(i, true)
		_queue_ride_slots[i] = true
		tween.finished.connect(func() -> void:
			_queue_ride_slots.erase(slot))
		last = tween
	return last

## Der Sweep EINES abgehenden Platzes: seine Körper sind unten hinaus, er steht
## wieder (unsichtbar) auf seinem Sitz und gehört dem Schwebe-Takt.
func _sweep_queue_slot(slot: int) -> void:
	if queue_tray_view == null or slot < 0 \
			or slot >= queue_tray_view.slot_roots.size():
		return
	_seat_queue_body_hard(slot)
	queue_tray_view.set_slot_staged(slot, false)

## Der harte Schreiber der Reihe: jeder Platz steht (oder eben nicht), auf seinem
## Sitz, ohne Fahrt. Jeder Abbruch geht durch ihn.
func _stage_queue_row_hard(up: bool) -> void:
	if queue_tray_view == null:
		return
	for i in queue_tray_view.slot_roots.size():
		queue_tray_view.set_slot_riding(i, false)
		queue_tray_view.slot_emitter(i).global_position = \
			queue_tray_view.slot_home_position(i)
		queue_tray_view.slot_roots[i].global_position = \
			queue_tray_view.slot_home_position(i, true)
		queue_tray_view.set_slot_staged(i, up)
		_set_queue_slot_reflective(i, true)  # steht auf seinem Sitz über der Fläche

## Die Warteschlange rückt IN der Fläche auf (das Gleiten der Ghosts): die Belegung
## wandert mit, ihr Schwanz wird frei - dort fährt gleich je Würfel eine Plattform.
func _shift_queue_occupancy(shift: int) -> void:
	if shift <= 0:
		return
	var count := _queue_dice_up.size()
	for i in count:
		_queue_dice_up[i] = i + shift < count and _queue_dice_up[i + shift]

## Welche Träger-Sitze ein Zug geleert hat: das Fenster ist auf den nächsten Block
## gerückt, also verlassen dessen Würfel den Vorrat (old_window = Fenster davor).
func _drawn_carrier_seats(before: int, old_window: int) -> Array[int]:
	var seats: Array[int] = []
	for d in range(before + old_window, next_draw_index + _queue_display_capacity()):
		if d >= 0 and d < round_pool_kinds.size():
			seats.append(d)
	return seats

# --- Das Rundenende: der Vorrat steigt in alter Ordnung ---------------------------

## Erst wenn der letzte Schluck liegt, wird die letzte TEIL-Reihe gebucht - sonst
## stiege ein Würfel mit auf, den der Tisch noch schluckt. Gewartet wird per
## Polling mit Lauf-Wache: ein Reset darf nicht auf ein Signal warten, das nie kommt.
func _flush_ablage_tail(generation: int, launched: GameRun) -> void:
	while _swallow_busy():
		await get_tree().process_frame
		if generation != _tray_stage_gen or run != launched:
			return
	if not _ablage_buffer.is_empty():
		var rest := _ablage_buffer.duplicate()
		_ablage_buffer.clear()
		_play_ablage_row(rest)

## Das Rundenende: die letzte Ablage-Reihe wird gebucht, die Warteschlange geht ab,
## und die Plattform hebt den Träger herauf - der Vorrat steht in seiner alten Ordnung.
## Fire-and-forget mit Lauf- und Generationsmarke; jeder Abbruch landet hart.
func _play_tray_return() -> void:
	var generation := _tray_stage_gen
	var launched := run
	await _flush_ablage_tail(generation, launched)
	if generation != _tray_stage_gen or run != launched:
		return
	var exit := _lower_queue_row()
	if exit != null:
		await exit.finished
		if generation != _tray_stage_gen or run != launched:
			return
	if _pool_standing or pool_shaft == null or not is_instance_valid(pool_shaft):
		_stand_pool_tray_hard()
		return
	# Der Träger steht ab hier auf seinem Heimat-Sitz und trägt den ganzen Vorrat.
	_reset_ablage_hard()
	_reset_carrier_leaving()
	_carrier_shift = 0
	_stop_stage_tween(_carrier_tween)
	_carrier_tween = null
	_pool_standing = true
	pool_tray_view.visible = true
	pool_tray_view.global_position = _pool_tray_home - Vector3.UP * pool_shaft.park_y()
	_refresh_dice_trays()
	var rise := pool_shaft.run_rise([pool_tray_view], [_pool_tray_home], 0.0)
	if rise == null:
		_stand_pool_tray_hard()
		return
	await rise.finished
	if generation != _tray_stage_gen or run != launched:
		return
	_stand_pool_tray_hard()

## Der harte Endzustand des Vorrats: das Tray steht gefüllt auf seinem Platz, die
## Grube ist zu, die Ablage fort.
func _stand_pool_tray_hard() -> void:
	_pool_standing = true
	_pool_parked_field = {}
	_carrier_shift = 0
	_reset_ablage_hard()
	_reset_carrier_leaving()
	_seat_carrier_hard()
	if pool_shaft != null and is_instance_valid(pool_shaft):
		pool_shaft.settle_hard()
	# Wieder oben: die Aufspannung liegt jetzt sichtbar im Pool (Ort == POOL), die Bank
	# steht leer, bis der Spieler die Werkstatt öffnet oder den Laden schließt.
	if run != null:
		_refresh_dice_trays()
		_rebuild_bench_stage()
	# Der Vorrat spiegelt wieder - NACH dem Auffüllen, damit neu gebaute Slots die
	# Marke bekommen (ensure_capacity baut den Würfelkörper frisch).
	if pool_tray_view != null:
		ScreenReflection.set_reflective(pool_tray_view, true)

## Der EINE harte Aufräum-Pfad der ganzen Bühne: Ablage fort, Puffer leer, alle drei
## Maschinen bündig, alle Löcher zu, das Pool-Tray steht und die Warteschlange ist
## fort. Laufwechsel, Rundenstart und jeder Abbruch gehen durch ihn.
func _reset_tray_stage_hard() -> void:
	_tray_stage_gen += 1
	for item: Dictionary in _swallow_queue:
		_drop_stage_body(item.get("body"))
	_swallow_queue.clear()
	for lane in _swallow_bodies.size():
		_drop_stage_body(_swallow_bodies[lane])
		_swallow_bodies[lane] = null
	for shaft in _swallow_shafts + _queue_shafts:
		if shaft != null and is_instance_valid(shaft):
			shaft.settle_hard()
	_stop_queue_rides()
	_queue_staged = false
	for i in _queue_dice_up.size():
		_queue_dice_up[i] = false
	_stage_queue_row_hard(false)
	_migrate_bench_to_pool()  # Bühnen-Fahrt hart beenden, der Zielwürfel gehört dem Pool
	_settle_exchange_hard()  # und jeden laufenden Tausch aus dem Ausgabefach
	_settle_deck_glass_hard()  # und eine offene Glas-Ansicht
	_stand_pool_tray_hard()
	_sync_pool_feeder(true)
#endregion

#region Die GLAS-ANSICHT
# Der Vorrat hat ZWEI Ansichten, und ein DOPPELKLICK aufs Pool-Feld legt um: die
# KÖRPER (die schwebenden Würfel) oder das RASTER. Im Raster versinkt der Vorrat per
# Plattform TIEF im Tisch (unter dem Glas darf nichts herausragen), der Gruben-Schirm
# fährt darüber zu und trägt die ANZEIGE - und darauf liegt das Netz-Raster des ganzen
# Vorrats, Sitz i = Zelle i. Ein Tipp darin bucht den Tausch, solange ein Neuzugang im
# Ausgabefach wartet, und wählt sonst das Werkstatt-Ziel; ein Zug legt um.
# ZWEI Wege hinein, EIN Weg hinaus: der DOPPELKLICK öffnet den DAUER-MODUS, der ZWANG
# die enge Tausch-Frage. Rechtsklick schließt beide. Danach steht die RUNDEN-
# Konfiguration der Maschine wieder unverändert da (flach, ohne Schirm).

## Der Akzent des Glases: das Teal der Maschine, keine Wett-Farbe.
const DECK_GLASS_TINT := LiftShaftView.GLOW_COLOR

## Wie eng die Ansicht gerahmt wird: der Kehrwert ist die Bildfüllung der KNAPPEREN
## Kante (1,08 ≈ 93 %, Saum ~7 %); der geneigte Blick bildet die fernere Kante
## kleiner ab, gemessen füllt der ganze Rahmen darum ~81 % der Bildhöhe.
const DECK_GLASS_FRAME_MARGIN := 1.08
## Die Draufsicht füllt fast randlos - das Raster steht unverzerrt im Bild.
const DECK_GLASS_TOP_MARGIN := 1.01
## Anteil der Lochhöhe, den die Kopfzeile oben belegt - er bleibt außerhalb des Bildes.
const DECK_GLASS_TOP_CROP := 0.13

## Zugabe auf die gemessene Bildschirm-Pixelzahl des Lochs (Texel je Bildschirmpixel
## soll deutlich über 1 liegen, auch wenn der Spieler noch etwas näher kommt), und
## die Deckel: das Vielfache des Display-Rechtecks und die längste Kante in Pixeln.
const DECK_GLASS_OVERSAMPLE := 1.35
const DECK_GLASS_MAX_SCALE := 6.0
const DECK_GLASS_MAX_EDGE := 2048.0

## Die Kopfzeile ohne Neuzugang: sie sagt, was der Tipp tut - im Dauer-Modus wird
## gewählt, nicht getauscht.
const DECK_GLASS_TITLE := "Tippen wählt das Werkstatt-Ziel"

## Steht die Ansicht? Dieses Bit ist der EINE Schreiber, und die Marke schützt jede
## Fahrt. _deck_glass_pinned trennt die beiden Wege hinein: der DAUER-Modus des
## Doppelklicks bleibt stehen, die enge Tausch-Frage schließt sich selbst.
var _deck_glass := false
var _deck_glass_pinned := false
var _deck_glass_gen := 0
## Fährt der Vorrat schon wieder herauf? Der Abbruch kommt aus zwei Richtungen
## (Rechtsklick UND Kamerawechsel), und zweimal schließen hieße zweimal fahren.
var _deck_glass_closing := false
## Die Kamera-Lage VOR dem Tipp ({} = keine gemerkt): dorthin kehrt sie beim
## Schließen zurück. Wer selbst wegfährt, vergißt sie - er ist schon unterwegs.
var _deck_glass_home: Dictionary = {}

## Trägt das Pool-Tray seine STEHENDE Sitzordnung? In der Glas-Ansicht ist es bloß
## abgesenkt - sein Sitz-Plan bleibt der des stehenden Vorrats, nicht der des Trägers.
func _pool_seated_standing() -> bool:
	return _pool_standing or _deck_glass

func _deck_glass_window() -> DeckGlassView:
	if table_screen == null or table_screen.deck_glass_window == null \
			or not is_instance_valid(table_screen.deck_glass_window):
		return null
	return table_screen.deck_glass_window

## Die zwei Gesten des Rasters, einmal verdrahtet: Tippen wählt, Ziehen legt um.
func _setup_deck_glass() -> void:
	var window := _deck_glass_window()
	if window == null or window.cell_pressed.is_connected(_on_deck_glass_cell_pressed):
		return
	window.cell_pressed.connect(_on_deck_glass_cell_pressed)
	window.cells_reordered.connect(_on_deck_glass_reordered)

## Das Rechteck des Pool-Lochs in Display-Pixeln - genau darauf liegt das Raster.
## Welt +X ist Bildschirm-oben, Welt +Z Bildschirm-rechts.
func _deck_glass_rect() -> Rect2:
	if table_screen == null:
		return Rect2()
	var field := _pool_parked_field if not _pool_parked_field.is_empty() else _pool_field()
	if field.is_empty():
		return Rect2()
	var at: Vector3 = field["at"]
	var half: Vector2 = field["half"]
	var a := table_screen.world_to_pixel(Vector3(at.x + half.x, 0.0, at.z - half.y))
	var b := table_screen.world_to_pixel(Vector3(at.x - half.x, 0.0, at.z + half.y))
	return Rect2(a, b - a)

## Der Rahmen der Ansicht in Welt-XZ: das Pool-Loch VEREINIGT mit dem Neuzugangs-
## Bereich (der Schale) - gefragt wird nach einem Platz für den Würfel, also
## müssen beide im Bild stehen. half = (halbe Bildbreite, halbe Bildhöhe).
func _deck_glass_frame() -> Dictionary:
	if table_screen == null:
		return {}
	var field := _pool_parked_field if not _pool_parked_field.is_empty() else _pool_field()
	if field.is_empty():
		return {}
	var at: Vector3 = field["at"]
	var half: Vector2 = field["half"]
	var lo := Vector2(at.x - half.x, at.z - half.y)
	var hi := Vector2(at.x + half.x, at.z + half.y)
	if ausgabefach != null and is_instance_valid(ausgabefach) and ausgabefach.half.x > 0.0:
		lo = lo.min(ausgabefach.bounds_min())
		hi = hi.max(ausgabefach.bounds_max())
	# Der ZWANG zeigt den Neuzugang in der VORSCHAU - sie gehört ins Bild.
	if _deck_glass_pending() >= 0 and _preview_px.size.x > 0.0:
		for corner: Vector2 in [_preview_px.position, _preview_px.end]:
			var at_info := table_screen.pixel_to_world(corner)
			lo = lo.min(Vector2(at_info.x, at_info.z))
			hi = hi.max(Vector2(at_info.x, at_info.z))
	var middle := (lo + hi) * 0.5
	return {"at": Vector3(middle.x, 0.0, middle.y),
		"half": Vector2((hi.y - lo.y) * 0.5, (hi.x - lo.x) * 0.5)}

## Die Kamera eng auf diesen Rahmen (kein Moduswechsel - die Station bleibt).
## Der DAUER-Modus schaut senkrecht von oben allein aufs Raster (Spieler-Wunsch
## 2026-10-29); der Zwang braucht die Schale mit im Bild und bleibt geneigt.
func _frame_deck_glass() -> void:
	if _deck_glass_pinned and _deck_glass_pending() < 0:
		var field := _pool_parked_field if not _pool_parked_field.is_empty() else _pool_field()
		if field.is_empty():
			return
		var half: Vector2 = field["half"]
		# Die Kopfzeile darf aus dem Bild fallen: oben (Welt +X) wird ihr Band abgeschnitten.
		var at: Vector3 = field["at"] - Vector3(half.x * DECK_GLASS_TOP_CROP, 0.0, 0.0)
		camera_rig.frame_rect_top(at, Vector2(half.y, half.x * (1.0 - DECK_GLASS_TOP_CROP)),
			DECK_GLASS_TOP_MARGIN)
		return
	var frame := _deck_glass_frame()
	if frame.is_empty():
		return
	camera_rig.frame_rect(frame["at"], frame["half"], DECK_GLASS_FRAME_MARGIN)

## Zurück an die gemerkte Station - idempotent, denn Wahl, Abbruch und der harte
## Weg gehen alle hier durch.
func _restore_deck_glass_camera() -> void:
	camera_rig.release_tilt_immediately()
	if _deck_glass_home.is_empty():
		return
	var home := _deck_glass_home
	_deck_glass_home = {}
	camera_rig.restore_pose(home)

## Der Sitz des offenen Neuzugangs (-1 = keiner). Er ist IMMER 0: offen liegt nur
## der oberste (VISIBLE_CAP 1), und exchange_pending_die nimmt ihn aus der Liste.
func _deck_glass_pending() -> int:
	return 0 if run != null and not run.pending_dice.is_empty() else -1

func _deck_glass_die() -> DieDefinition:
	var pending := _deck_glass_pending()
	return run.pending_dice[pending] if pending >= 0 else null

## DER ZWANG: liegt ein Neuzugang in der Schale, waehrend das Raster steht, fuehrt
## hier KEIN Weg hinaus - es gibt kein Zwischenlager, der Wuerfel wird jetzt
## eingesetzt. Rechtsklick, Rad, WASD, Doppelklick und jedes andere Fenster schweigen
## solange (das Bit ist gerechnet, nicht gesetzt: es faellt mit dem letzten Tausch).
func _exchange_forced() -> bool:
	return _deck_glass and not _deck_glass_closing and _deck_glass_pending() >= 0

## Je Bild: ein gebuchter Neuzugang zieht das Raster von selbst auf - an jeder
## Station, denn die Ansicht rahmt sich eng auf die Grube und bringt den Spieler
## beim Einsetzen dorthin zurueck, wo er gekauft hat. Gewartet wird auf NICHTS
## (Spieler-Wunsch 2026-09-13): die Kamera bricht im Bild der Buchung auf, sein
## Komet fliegt derweil in die Schale - die liegt im Rahmen, also sieht der Spieler
## ihn ankommen, waehrend der Vorrat noch versinkt.
func _sync_forced_exchange() -> void:
	if _deck_glass or run == null or _deck_glass_pending() < 0 or _pack_choice_modal():
		return
	if not _case_flights.is_empty() or not _assign_sinking.is_empty():
		return  # erst sitzt die Öffnung, und ihre Ungewählten sind im Tisch
	if not _table_operable() or camera_rig.die_focus or not _pool_editable():
		return
	_open_deck_glass(false, true)

## Und die Kehrseite: solange der Zwang steht, geht NUR das Raster. Der Rechtsklick
## wird geschluckt statt abgebrochen - hinaus führt allein der Tipp auf eine Zelle.
func _handle_forced_exchange_input(event: InputEvent) -> void:
	var mouse := event as InputEventMouse
	if mouse == null or table_screen == null or camera_rig.is_animating:
		return
	if mouse is InputEventMouseButton \
			and (mouse as InputEventMouseButton).button_index != MOUSE_BUTTON_LEFT:
		return
	var pixel := _screen_pixel(mouse.position)
	if pixel.x >= 0.0:
		table_screen.push_deck_glass_input(mouse, pixel)

## Der gesäumte Sitz des Rasters: das aktuelle Ziel der Werkstatt (-1 = keins).
func _deck_glass_target() -> int:
	var workshop: WorkshopView = table_screen.workshop_window if table_screen != null else null
	if workshop == null or not is_instance_valid(workshop) or run == null:
		return -1
	return run.owned_pool.find(workshop.chosen_die())

## ÖFFNEN: der Vorrat sinkt TIEF und mit bestelltem Schirm, und erst wenn das Glas
## GESCHLOSSEN steht, geht das Raster darauf auf. Fire-and-forget mit Lauf- und
## Generationsmarke; jeder Abbruch landet hart.
## BEIDE Wege hinein fahren ENG heran (Spieler-Wunsch 2026-09-11): das Raster ist zu
## lesen, nicht zu erahnen. pinned sagt seither nur noch, ob die Ansicht sich nach
## der letzten Wahl selbst schließt.
func _open_deck_glass(pinned: bool, forced := false) -> void:
	if _deck_glass or run == null:
		return
	# Der ZWANG fragt nur nach dem ZUSTAND des Vorrats, nicht nach der Station: er
	# holt den Spieler vom Laden ab und setzt ihn dort wieder ab.
	if not (_pool_editable() if forced else _fach_swap_live()):
		return
	if not pinned and _deck_glass_pending() < 0:
		return
	if pool_tray_view == null or table_screen == null:
		return
	var field := _pool_field()
	if field.is_empty():
		return
	_deck_glass = true
	_deck_glass_pinned = pinned
	_deck_glass_closing = false
	_deck_glass_gen += 1
	var generation := _deck_glass_gen
	var launched := run
	# Die Ansicht ist eine eigene kleine Station: eng gerahmt und STILL, und die Lage
	# davor wird gemerkt, denn dorthin geht es beim Schließen zurück.
	_deck_glass_home = camera_rig.camera_pose()
	camera_rig.set_tilt_locked(true)
	_frame_deck_glass()
	_pool_standing = false
	_pool_parked_field = field
	# Versenkt spiegelt der Vorrat nicht - sein Bild geisterte sonst über der Fläche.
	ScreenReflection.set_reflective(pool_tray_view, false)
	var shaft := _pool_shaft_on(field)
	if shaft == null:
		_settle_deck_glass_hard()
		return
	var tween := shaft.run_park([], [], [], [], 0.0, Callable(),
		[pool_tray_view], [_pool_tray_home])
	if tween != null:
		await tween.finished
		if generation != _deck_glass_gen or run != launched:
			return
	_seat_deck_glass_hard()
	_show_deck_glass_window()

## Der harte Endzustand der offenen Ansicht: Grube offen, Plattform ganz unten, Glas
## darüber zu - und der Vorrat steht auf der Sohle.
func _seat_deck_glass_hard() -> void:
	if not _deck_glass or pool_tray_view == null:
		return
	var shaft := _pool_shaft_on(_pool_parked_field)
	if shaft == null:
		return
	if not shaft.riding():
		shaft.park_hard()
	pool_tray_view.visible = true
	pool_tray_view.global_position = _pool_tray_home - Vector3.UP * shaft.park_y()

## Das Raster auf das geschlossene Glas legen (idempotent - der Abgleich nach einer
## Buchung ruft denselben Weg).
func _show_deck_glass_window() -> void:
	var window := _deck_glass_window()
	if window == null or run == null or not _deck_glass:
		return
	var rect := _deck_glass_rect()
	if rect.size.x <= 0.0 or rect.size.y <= 0.0:
		return
	table_screen.place_deck_glass_window(rect, _deck_glass_resolution(rect))
	var die := _deck_glass_die()
	var head := "Wohin mit %s? Kein Zwischenlager." % die.display_name \
		if die != null else DECK_GLASS_TITLE
	# Ein Würfel im LABOR ist kein Ziel: sein Sitz steht leer und sagt, wo er ist.
	var defs: Array[DieDefinition] = []
	var marks := {}
	for i in run.owned_pool.size():
		var in_labor := run.die_in_labor(run.owned_pool[i])
		defs.append(null if in_labor else run.owned_pool[i])
		if in_labor:
			marks[i] = LABOR_SEAT_MARK
	window.show_pool(head, defs, pool_tray_view.columns, _deck_glass_target(), marks)

## Die Auflösung des Glas-Viewports: GEMESSEN an der stehenden Kamera. Die vier
## Weltecken des Lochs werden projiziert, und der Viewport bekommt so viele Pixel,
## daß auf jeden Bildschirmpixel mindestens ein Texel kommt (mal Zugabe). Das
## Seitenverhältnis bleibt das des Display-Rechtecks - sonst zöge sich das Raster.
func _deck_glass_resolution(rect: Rect2) -> Vector2i:
	var span := _deck_glass_screen_span(rect)
	if span.x <= 0.0:
		return Vector2i(rect.size.round())
	var factor := maxf(span.x / rect.size.x, span.y / rect.size.y) * DECK_GLASS_OVERSAMPLE
	factor = clampf(factor, 1.0, DECK_GLASS_MAX_SCALE)
	var wanted := (rect.size * factor).round()
	var cap := maxf(wanted.x, wanted.y)
	if cap > DECK_GLASS_MAX_EDGE:
		wanted = (wanted * (DECK_GLASS_MAX_EDGE / cap)).round()
	return Vector2i(wanted)

## Der Bildschirm-Fußabdruck des Lochs unter der jetzigen Kamera (leer = kein Bild).
func _deck_glass_screen_span(rect: Rect2) -> Vector2:
	var camera := get_viewport().get_camera_3d()
	if camera == null or table_screen == null or rect.size.x <= 0.0:
		return Vector2.ZERO
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for corner in [rect.position, Vector2(rect.end.x, rect.position.y),
			rect.end, Vector2(rect.position.x, rect.end.y)]:
		var world := table_screen.pixel_to_world(corner)
		if camera.is_position_behind(world):
			return Vector2.ZERO
		var at := camera.unproject_position(world)
		lo = lo.min(at)
		hi = hi.max(at)
	return hi - lo

func _hide_deck_glass_window() -> void:
	if table_screen != null:
		table_screen.hide_deck_glass_window()

## SCHLIESSEN - Wahl wie Abbruch gehen hier durch: Raster aus, Glas auf, der Vorrat
## steigt. Endzustand zuerst: der Sitz-Plan steht (mit dem Neuen an seinem Platz),
## gefahren wird bloß der Weg dorthin.
func _close_deck_glass() -> void:
	if not _deck_glass or _deck_glass_closing:
		return
	if _exchange_forced():
		return  # der Neuzugang MUSS auf seinen Platz - erst der Tipp macht auf
	_deck_glass_closing = true
	_deck_glass_gen += 1
	var generation := _deck_glass_gen
	var launched := run
	_restore_deck_glass_camera()  # der Rückflug läuft neben der Auffahrt
	_hide_deck_glass_window()
	if pool_shaft == null or not is_instance_valid(pool_shaft) or pool_tray_view == null:
		_settle_deck_glass_hard()
		_sync_bench_migration()
		return
	_pool_standing = true
	pool_tray_view.visible = true
	pool_tray_view.global_position = _pool_tray_home - Vector3.UP * pool_shaft.park_y()
	_refresh_dice_trays()
	var rise := pool_shaft.run_rise([pool_tray_view], [_pool_tray_home], 0.0)
	if rise != null:
		await rise.finished
		if generation != _deck_glass_gen or run != launched:
			return
	_settle_deck_glass_hard()
	# Im Raster gewählt: die Bühnen-Fahrt wartet auf den stehenden Vorrat - jetzt
	# steht er, also fährt der Zielwürfel aufs Podest.
	_sync_bench_migration()

## Der EINE harte Aufräum-Pfad: Fenster fort, Bestellung zurück, die Maschine wieder
## in der RUNDEN-Konfiguration, der Vorrat steht. Laufwechsel, Rundenstart und jeder
## Abbruch gehen hier durch - ein abgebrochener Tween schuldet nichts.
func _settle_deck_glass_hard() -> void:
	if not _deck_glass:
		return
	_deck_glass_gen += 1
	_hide_deck_glass_window()
	_restore_deck_glass_camera()
	_deck_glass = false
	_deck_glass_pinned = false
	_deck_glass_closing = false
	if pool_shaft != null and is_instance_valid(pool_shaft):
		pool_shaft.settle_hard()
	# _deck_glass steht schon auf false: der EINE Schreiber stellt damit die flache,
	# schirmlose Runden-Konfiguration wieder her.
	if not _pool_parked_field.is_empty():
		_pool_shaft_on(_pool_parked_field)
	_stand_pool_tray_hard()

## Die AUFLAGEN der versenkten Würfel (Hitze, Blitze, Seelen-Funken, Lichtlache)
## sind stumm, solange das Raster LIEGT: unter dem halb durchsichtigen Schirm zögen
## sie quer über die Kacheln (Spieler-Wunsch 2026-09-11). Sobald der Vorrat wieder
## STEIGT, sind sie zurück - darum zählt auch das Schließen schon als offen vorbei.
func _sync_pool_die_effects() -> void:
	if pool_tray_view == null:
		return
	pool_tray_view.set_effects_muted(_deck_glass and not _deck_glass_closing)

# --- Der LADESTREIFEN: Schlitten und Fassung des Vorrats ----------------------------

var pool_feeder_sled: PoolFeederSled
var pool_feeder_frame: PoolFeederFrame

## Der EINE Abgleich des Ladestreifens, je Bild: die Zustände der Sitze aus dem, was schon
## gebucht ist, an Schlitten und Fassung; die Fassung steht neu, wenn sich das Loch ändert.
func _sync_pool_feeder(hard := false) -> void:
	if pool_tray_view == null or pool_tray_view.slot_roots.is_empty():
		return
	var field := _pool_field()
	if field.is_empty():
		return
	var built := pool_feeder_sled == null or not is_instance_valid(pool_feeder_sled)
	if built:
		pool_feeder_sled = PoolFeederSled.new()
		pool_feeder_sled.name = "PoolFeederSled"
		pool_tray_view.add_child(pool_feeder_sled)
		pool_feeder_sled.latch_moved.connect(func(_seat: int, shut: bool) -> void:
			_sfx(&"pool_latch" if shut else &"pool_release"))
		pool_feeder_sled.row_posed.connect(_on_feeder_row_posed)
	if pool_feeder_frame == null or not is_instance_valid(pool_feeder_frame):
		pool_feeder_frame = PoolFeederFrame.new()
		pool_feeder_frame.name = "PoolFeederFrame"
		add_child(pool_feeder_frame)
		hard = true
	var palette := _pool_feeder_palette()
	pool_feeder_sled.set_palette(palette)
	pool_feeder_frame.set_palette(palette)
	var rows := pool_tray_view.rows
	var columns := pool_tray_view.columns
	if built or pool_feeder_sled.key() != "%dx%d" % [rows, columns]:
		pool_feeder_sled.build(rows, columns)
		# Der Schlitten folgt der Spiegelung seines Trays: versenkt spiegelt er nicht.
		ScreenReflection.set_reflective(pool_feeder_sled, _pool_standing)
	pool_feeder_frame.position = field["at"]
	pool_feeder_frame.setup(field["half"], rows, columns)
	var shown: Array[bool] = []
	for i in rows * columns:
		shown.append(i < pool_tray_view.slot_defs.size() and pool_tray_view.slot_defs[i] != null)
	var shift := 0 if _pool_standing or _deck_glass else _carrier_shift
	var state := PoolFeederSled.feeder_state(rows, columns, shown, _pool_feeder_marks(),
		not _pool_standing and not _deck_glass, shift)
	hard = hard or not pool_tray_view.is_visible_in_tree()
	pool_feeder_sled.seat(state["seats"], hard)
	if _pool_standing:
		# Ein Tipp, der nur anheften darf, hebt keine Schale.
		var carried := block_drag_row if block_drag_row < 0 or _block_swap_live() else -1
		pool_feeder_sled.carry(carried, block_drag_over if carried >= 0 else -1, hard)
	elif pool_feeder_sled.rows_moved():
		pool_feeder_sled.settle_rows_hard()
	pool_feeder_sled.set_muted(_deck_glass and not _deck_glass_closing)
	var held: Array[bool] = []
	for i in rows * columns:
		held.append(shown[i] and pool_tray_view.slot_roots[i].visible
			and is_zero_approx(pool_tray_view.slot_lift[i] - _write_block_pose(i, columns)))
	pool_feeder_sled.set_held(held, hard)
	var front := -1.0
	if pool_shaft != null and is_instance_valid(pool_shaft):
		front = pool_shaft.cavity_span(-1.0)
	pool_feeder_sled.set_travel((pool_tray_view.global_position.x - _pool_tray_home.x)
		/ DiceTrayView.SPACING.x, front)
	var lamps: Array = (state["lamps"] as Array).duplicate()
	var grip := block_drag_row if block_drag_row >= 0 else _block_grip_under_pointer()
	if grip < 0:
		grip = _block_shown_row()
	if grip >= 0 and grip < lamps.size():
		lamps[grip] = PoolFeederSled.GEWAEHLT
	if block_drag_over >= 0 and block_drag_over != block_drag_row and block_drag_over < lamps.size():
		lamps[block_drag_over] = PoolFeederSled.NAECHSTER
	pool_feeder_frame.seat({"count": state["count"], "live": not _pool_standing and not _deck_glass,
		"next_col": state["next_col"], "lamps": lamps, "shift": shift}, hard)

func _on_feeder_row_posed(row: int, _pose: Vector2) -> void:
	var columns := pool_tray_view.columns
	for c in columns:
		var slot := row * columns + c
		if slot < pool_tray_view.slot_roots.size():
			_write_block_pose(slot, columns)
			pool_tray_view.seat_now(slot)

## Die Würfel einer Schale folgen ihrer Lage; gibt den Hub ihrer Reihe zurück.
func _write_block_pose(slot: int, columns: int) -> float:
	var pose := pool_feeder_sled.row_pose(slot / maxi(columns, 1))
	if not pose.is_zero_approx() or _block_posed.has(slot):
		pool_tray_view.set_slot_lift(slot, pose.y)
		pool_tray_view.set_slot_slide(slot, pose.x)
		if pose.is_zero_approx():
			_block_posed.erase(slot)
		else:
			_block_posed[slot] = true
	return pose.y

## Je Zustand die Farbe, die das Spiel dafür schon führt.
func _pool_feeder_palette() -> Dictionary:
	return {
		PoolFeederSled.DA: pool_tray_view.tray_color,
		PoolFeederSled.NAECHSTER: WorkshopView.GOLD * 1.5,
		PoolFeederSled.GEWAEHLT: WorkshopView.GOLD,
		PoolFeederSled.ERSATZ: ASSIGN_DOOMED_RIM,
		PoolFeederSled.LABOR: LaborBody.VIOLET,
	}

## Sitz -> GEWAEHLT/ERSATZ/LABOR aus Podest, Heftung, Paket-Entwurf und Labor.
func _pool_feeder_marks() -> Dictionary:
	var marks := {}
	for die: DieDefinition in [_bench_die, _bench_homing, _pool_pin]:
		var seat := _feeder_seat_of(die)
		if seat >= 0:
			marks[seat] = PoolFeederSled.GEWAEHLT
	if run != null:
		if _pool_seated_standing():
			for die in run.labor_dice():
				var seat := _feeder_seat_of(die)
				if seat >= 0:
					marks[seat] = PoolFeederSled.LABOR
		else:
			# Gezurrt hält der Träger die Labor-Sitze als Lücken hinter dem Stapel.
			for k in _labor_seat_room():
				marks[round_pool_kinds.size() + k] = PoolFeederSled.LABOR
		for die in _labor_homing_dice:
			var seat := _feeder_seat_of(die)
			if seat >= 0:
				marks[seat] = PoolFeederSled.LABOR
	if _labor_picking:
		for thing in _labor_staged:
			if thing is DieDefinition:
				var seat := pool_tray_view.slot_defs.find(thing)
				if seat >= 0:
					marks[seat] = PoolFeederSled.LABOR
	for key in _assign_marked:
		marks[int(key)] = PoolFeederSled.ERSATZ
	return marks

## Der Sitz eines Würfels im Pool-Tray, auch wenn er gerade woanders steht (-1 = keiner).
func _feeder_seat_of(die: DieDefinition) -> int:
	if die == null:
		return -1
	if _pool_seated_standing():
		return _pool_tray_source().find(die)
	return round_pool_kinds.find(die)

## Der EINE Schreiber der HINWEIS-ZEILE des Rasters (je Bild): was der Zeiger im
## Glas-Viewport berührt - die Netz-Zelle vor der Kachel, sonst nichts. Der Zeiger
## liegt auf dem TISCH, ein mouse_entered erreicht das Fenster nie.
func _sync_deck_glass_hint() -> void:
	var window := _deck_glass_window()
	if window == null:
		return
	if not _deck_glass or not _table_operable():
		window.set_info(null)
		return
	var at := table_screen.deck_glass_pixel(
		_screen_pixel(get_viewport().get_mouse_position()))
	var info := window.grid().info_at(at) if at.x >= 0.0 else {}
	window.set_info(info.get("def"), int(info.get("face", -1)))

## Tipp auf ein Netz - die Zelle bedeutet zweierlei, und der Neuzugang entscheidet:
## WARTET einer im Ausgabefach, ist die Zelle sein Tausch-Ziel (gebucht SOFORT,
## Buchung vor dem Licht; der Alte kommt schlicht nicht mehr mit herauf, seine Instanz
## trägt per become längst den neuen Inhalt). Wartet KEINER, wählt sie wie der Tipp
## auf den Pool-Körper das Ziel der Serie - und dann GEHT ES MIT (Spieler-Wunsch
## 2026-09-11): das Raster schließt, und die Kamera fährt an die WERKSTATT, wo der
## Würfel gleich aufs Podest steigt (die Bühnen-Fahrt wartet ohnehin auf den
## stehenden Vorrat). Die gemerkte Station wird dabei VERGESSEN - wer selbst wegfährt,
## ist schon unterwegs.
## Liegen nach einem Tausch noch weitere Neuzugänge, SCHLIESST die enge Frage nicht:
## der nächste rückt per Boden-Lieferung ins Fach nach (die SERIE). Der DAUER-Modus
## schließt ohnehin nie von selbst.
func _on_deck_glass_cell_pressed(index: int) -> void:
	if not _deck_glass or run == null:
		return
	if index < 0 or index >= run.owned_pool.size():
		return
	var pending := _deck_glass_pending()
	if pending < 0:
		_choose_workshop_target(run.owned_pool[index])
		_deck_glass_home = {}
		_close_deck_glass()
		# again: wer das Raster AN der Werkstatt aufschlug, steht schon im Modus
		# WORKSHOP - ohne die Marke bliebe die Kamera im engen Rahmen stehen.
		_zoom_to_mode(CameraRig.Mode.WORKSHOP, true)
		return
	if not run.exchange_pending_die(pending, index):
		return
	_sfx(&"pool_swap")
	if run.pending_dice.is_empty() and not _deck_glass_pinned:
		_close_deck_glass()
		return
	_show_deck_glass_window()

## Netz auf Netz gezogen: die beiden tauschen, das Raster folgt über pool_changed.
func _on_deck_glass_reordered(from_index: int, to_index: int) -> void:
	if not _deck_glass or run == null or _dice_editing_locked():
		return
	run.swap_pool(from_index, to_index)

#endregion

# --- Der WETT-TRESEN ------------------------------------------------------------
# Die Nebenwetten sind körperlich, und ihre Timeline ist die des Spielers. DER
# SETZEN-KNOPF IST DER STELLPLATZ: vor dem Setzen liegt NICHTS (der Knopf nennt den
# Preis), beim Setzen WIRFT der Spieler seinen Einsatz von dessen Zuhause auf die
# Plattform seines Plots - und der Tisch SCHLUCKT ihn: vom Einsatz liegt danach nie
# mehr etwas. In derselben Fahrt kommt der GEWINN in Sicht. Kann die Wette mitten in
# der Runde noch kippen (decides_early), wartet er UNTEN in der offen bleibenden
# Grube und fährt erst bei der Erfüllung herauf; eine grün beginnende Wette zeigt
# ihren Gewinn sofort ausgefahren, und er sinkt beim Scheitern.
# Gefahren wird das je Plot von SEINER eigenen Sektion - drei Hebebühnen, drei feste
# Plätze in der Löcherliste, drei unabhängige Lebensläufe. Die Körper sind reine
# ANZEIGE: keine Buchung hängt an einem von ihnen, jede Zahl steht in GameRun.

## Die eine Rolle, die ein Plot trägt: sein GEWINN. Vom Einsatz liegt nichts, und die
## Zählplatte der Steuerwetten ist tot - ihre Rechnung reist als Licht.
const BET_ROLE_PRIZE := "prize"

## Der Schlüssel EINES Körper-Platzes: Plot plus Rolle. Der ORT (unten/oben) gehört
## bewusst NICHT hinein - der Gewinn behält beim Auffahren SEINEN Körper, sonst wäre
## die Erfüllung ein Neubau statt einer Fahrt.
static func _bet_slot(spot: int, role: String) -> String:
	return "%d|%s" % [spot, role]

static func _bet_slot_spot(key: String) -> int:
	return int(key.get_slice("|", 0))

## Einen Eintrag in die Liste seines Plots legen (Plot-Index -> Array).
static func _bet_push(map: Dictionary, spot: int, entry: Dictionary) -> void:
	if not map.has(spot):
		map[spot] = []
	(map[spot] as Array).append(entry)

func _side_bet_panel() -> SideBetPanel:
	if table_screen == null or table_screen.side_bet_window == null \
			or not is_instance_valid(table_screen.side_bet_window):
		return null
	return table_screen.side_bet_window

## Die Plätze des Tresens - das Fenster meldet sie, die Körper gehören hierher.
func _bet_rects() -> Array[Rect2]:
	var empty: Array[Rect2] = []
	var panel := _side_bet_panel()
	return panel.counter_rects() if panel != null else empty

## Der Tresen zeigt nur, solange sein Fenster wirklich auf dem Tisch steht: ein
## abgebautes Fenster (Laufwechsel) läßt nichts liegen - und
## ohne Sicht fährt auch keine Maschine, denn ihr Loch säße auf fremder Anzeige.
func _bet_counter_visible() -> bool:
	var panel := _side_bet_panel()
	return panel != null and panel.visible and panel.counter_laid_out()

## Hat das Fenster überhaupt schon ein Rechteck? Ohne Maß meldet es keine Plätze -
## und ohne Plätze schreibt niemand an ihm.
func _bet_counter_laid_out() -> bool:
	var panel := _side_bet_panel()
	return panel != null and panel.counter_laid_out()

## Gefahren wird, sobald der Tresen SICHTBAR steht und der Tisch Bedienung nimmt -
## nicht erst in einer Wett-Pose: die Auffahrt einer erfüllten Wette spielt SOFORT
## (Spieler-Entscheid 2026-08-26). Nur eine laufende Kamerafahrt und ein verdeckter
## Tresen sparen den Auftritt auf (_bet_pending_rise).
func _bet_counter_watched() -> bool:
	return _bet_counter_visible() and _table_operable()

## Die reine Regel des Fensters, auf die laufende Auslage angewandt: Plot-Index ->
## Liste von LIE_*. EINE Quelle für Bestand UND Ort (unten/oben).
func _bet_lies() -> Dictionary:
	var panel := _side_bet_panel()
	if panel == null or run == null:
		return {}
	# Der Lebenszyklus wird dem Fenster GEMELDET, und es antwortet mit der reinen
	# Regel: EINE Quelle für Körper, Ort und das Schweigen des Melders.
	panel.set_lifecycle(_bet_stage, _bet_fulfilled, _bet_failed, _bet_won)
	return panel.lies()

## Was auf dem Tresen stehen soll: Platz-Schlüssel -> Beschreibung. WELCHER Plot was
## trägt, entscheidet die reine Regel des Fensters; hier steht nur, WAS es ist und ob
## es unten in der Grube wartet.
func _bet_stock() -> Dictionary:
	var out: Dictionary = {}
	var panel := _side_bet_panel()
	if panel == null or run == null:
		return out
	var lies := _bet_lies()
	for index: int in lies:
		if index < 0 or index >= panel.offers.size():
			continue
		var bet: SideBet = panel.offers[index]
		if bet == null:
			continue
		for lie: String in lies[index]:
			var prize := _bet_price_spec(bet)
			prize["spot"] = index
			prize["role"] = BET_ROLE_PRIZE
			prize["stack"] = prize.has("packs")
			prize["pit"] = lie == SideBetPanel.LIE_PRIZE_PIT
			# Am Tresen sind Geld, Energie und Glück ein ganzes Tablett ihres Geräts.
			prize["tray"] = true
			out[_bet_slot(index, BET_ROLE_PRIZE)] = prize
	return out

## Der Körper eines GEWINNS - was die Wette NENNT, liegt da: Geld als echte
## Stückelung, Energie als lose Elkos, ein Einzelstück als geprägte
## Marke. Und jedes Paket als versiegelte Kassette IHRER Sorte und Größe: die stehen
## seit dem Auswürfeln der Auslage fest, also wirbt der Tresen mit dem, was er wirklich
## ausschüttet.
func _bet_price_spec(bet: SideBet) -> Dictionary:
	var factor := run.side_bet_payout_factor()
	match bet.payout_kind:
		SideBet.Payout.MONEY:
			return {"body": "chips", "amount": CharmEffects.side_bet_money(
				bet.reward_money(factor), run.charm_ids())}
		SideBet.Payout.ENERGY:
			return {"body": "energy", "count": bet.reward_energy(factor)}
		SideBet.Payout.LUCK:
			return {"body": "luck", "count": bet.reward_luck(factor)}
		SideBet.Payout.PART:
			return {"body": "token", "text": "MODUL", "tint": CasinoStyle.GOLD_INTENSE,
				"part": bet.reward_part()}
		SideBet.Payout.DIE:
			return {"body": "token", "text": "WÜRFEL", "tint": BET_DIE_TINT}
		SideBet.Payout.CARD_PACK:
			# Die Hülle: geöffnet wird nach dem Kassieren, in der Grube.
			var card_pack := bet.reward_card_pack(factor)
			return {"body": "card_pack", "sort": card_pack.sort, "tier": card_pack.size,
				"count": 1, "quality": card_pack.quality, "front": card_pack.front_card()}
		SideBet.Payout.DICE_PACK:
			var dice_pack := bet.reward_dice_pack(factor)
			return {"body": "card_pack", "sort": dice_pack.sort, "tier": dice_pack.size,
				"count": 1, "dice": true, "quality": dice_pack.quality}
	return _bet_pack_spec(bet, factor)

## Die Kassetten eines Karten-Gewinns in ihrer echten Sorte und Größe.
func _bet_pack_spec(bet: SideBet, factor: float) -> Dictionary:
	var packs := bet.reward_cards(factor)
	var tier := packs[0].tier if not packs.is_empty() else Pack.TIER_NORMAL
	return {"body": "cell", "sort": bet.reward_shelf(factor), "tier": tier,
		"count": maxi(packs.size(), 1), "packs": packs}

## Die Signatur eines Platzes: eine andere heißt ANDERER Körper. Der ORT (unten/oben)
## steht bewusst NICHT darin - die Auffahrt ist eine FAHRT desselben Körpers, kein
## Neubau.
func _bet_spec_key(spec: Dictionary) -> String:
	return "%s|%s|%d|%d|%d|%s|%s|%s" % [spec.get("body", ""), spec.get("sort", ""),
		int(spec.get("tier", Pack.TIER_NORMAL)), int(spec.get("count", 0)),
		int(spec.get("amount", 0)), spec.get("text", ""), spec.get("role", ""),
		spec.get("stack", false)]

## Wo ein Körper AUF seinem Plot sitzt: mittig - die Regel gehört dem Fenster.
func _bet_seat_at(spot: int) -> Vector3:
	var rects := _bet_rects()
	if spot < 0 or spot >= rects.size():
		return Vector3.ZERO
	return _data_cell_seat(SideBetPanel.seat_in(rects[spot]))

## Der EINE idempotente Schreiber des Tresens: was stehen soll, steht - was nicht
## mehr hingehört, fährt hinaus, und was unten warten soll, wartet in seiner offenen
## Grube. GRADE_RISE fährt die Hebebühnen, swap heißt zusätzlich, dass die
## abgeräumten Körper dabei durchs Band hinausfahren, statt still zu verschwinden.
func _write_bet_counter(grade := ShopController.GRADE_STAND,
		swap := false) -> void:
	if table_screen == null or not _bet_counter_laid_out():
		return
	# Die Abgangsware, die schon VOR diesem Schreiber unterwegs war: nur sie räumt
	# er beim Settle - was er selbst gleich auf die Reise schickt, fährt erst noch.
	var stale: Dictionary = {}
	for old_spot: int in _bet_leaving:
		stale[old_spot] = (_bet_leaving[old_spot] as Array).duplicate()
	var watched := _bet_counter_watched()
	var rising := grade == ShopController.GRADE_RISE and watched
	if grade == ShopController.GRADE_RISE and not watched:
		# Der aufgesparte Auftritt wartet GANZ: ein harter Stand verschlänge die
		# AUSGANGSLAGE der Fahrt (den Park), und der nachgeholte Auftritt fände nichts
		# mehr zu fahren - gemessen sprang der Gewinn in der Gruben-Pose in EINEM Bild
		# von -2,00 auf 0,00. Nur der gelandete Einsatz darf nicht liegen bleiben.
		_bet_pending_rise = true
		_drop_bet_swallow()
		return
	if rising:
		_bet_pending_rise = false
	var show := _bet_counter_visible()
	var wanted := _bet_stock()
	var plots := _bet_rects()
	# Je Plot: was hinausgeht, was hereinkommt, was stehen bleibt.
	var outgoing: Dictionary = {}
	var entering: Dictionary = {}
	var staying: Dictionary = {}
	# Was seinen Platz verliert (oder anders aussieht), verläßt ihn: mit laufender
	# Maschine durchs Band, sonst still.
	for key: String in bet_bodies.keys():
		var kept: Dictionary = wanted.get(key, {})
		if not kept.is_empty() and String(_bet_keys.get(key, "")) == _bet_spec_key(kept):
			continue
		var spot := _bet_slot_spot(key)
		var leaving: Node3D = bet_bodies[key]
		var was_at: Vector3 = _bet_seats.get(key, Vector3.ZERO)
		bet_bodies.erase(key)
		_bet_keys.erase(key)
		_bet_seats.erase(key)
		if swap and rising and spot >= 0 and spot < plots.size() \
				and is_instance_valid(leaving):
			_set_bet_hovered(leaving, false)  # der Griff sitzt am Körper, nicht am Ort
			_bet_push(outgoing, spot, {"body": leaving, "spot": spot, "target": was_at})
			_bet_note_leaving(spot, leaving)
		else:
			_free_bet_body(leaving)
	# Der gelandete EINSATZ gehört jetzt der Maschine: sie schluckt ihn in derselben
	# Fahrt, in der der Gewinn hereinkommt. Sein Sitz ist, wo er WIRKLICH liegt -
	# ein Stapel fiele sonst beim Senken in sich zusammen.
	for spot: int in _bet_swallow.keys():
		var stake: Dictionary = _bet_swallow[spot]
		for body: Node3D in stake["bodies"]:
			if body == null or not is_instance_valid(body):
				continue
			if not (rising and spot >= 0 and spot < plots.size()):
				_free_bet_body(body)
				continue
			_bet_note_leaving(spot, body)
			_bet_push(outgoing, spot, {"body": body, "spot": spot,
				"target": body.global_position, "height": float(stake["height"])})
	_bet_swallow.clear()
	for key: String in wanted.keys():
		var spec: Dictionary = wanted[key]
		var spot := int(spec["spot"])
		if spot < 0 or spot >= plots.size():
			continue
		var target := _bet_seat_at(spot)
		var body: Node3D = bet_bodies.get(key)
		var fresh := body == null or not is_instance_valid(body)
		if fresh:
			body = _spawn_bet_body(spec, target)
			if body == null:
				continue
			bet_bodies[key] = body
			_bet_keys[key] = _bet_spec_key(spec)
		_bet_seats[key] = target
		body.visible = show
		var entry := {"body": body, "spot": spot, "target": target}
		if fresh:
			_bet_push(entering, spot, entry)
		else:
			_bet_push(staying, spot, entry)
	for spot in SideBetPanel.OFFER_COUNT:
		var to_pit := bool(wanted.get(_bet_slot(spot, BET_ROLE_PRIZE),
			{}).get("pit", false))
		# Geräumt und gefahren wird nur, was DIESER Schreiber ändert: ein unveränderter
		# Nachbar bleibt stehen, wie er steht (läuft seine Fahrt noch, spielt sie zu Ende) -
		# sonst führe jede gesetzte Wette alle drei Gruben neu auf.
		if rising and not entering.has(spot) and not outgoing.has(spot) \
				and to_pit == _bet_parked.has(spot):
			continue
		_settle_bet_shaft(spot, stale.get(spot, []) as Array)
		_run_bet_plot(spot, entering.get(spot, []), outgoing.get(spot, []),
			staying.get(spot, []), to_pit, rising, show)

## Ein frisch gebauter Körper für einen Platz (null = unbekannte Bauform). Er liegt
## in ECHTER Größe da und darf über seinen Plot hinausragen - der Schacht mißt an ihm.
func _spawn_bet_body(spec: Dictionary, target: Vector3) -> Node3D:
	var body_kind := String(spec.get("body", ""))
	if bool(spec.get("tray", false)):
		var tray := _bet_tray_body(spec)
		if tray != null:
			add_child(tray)
			tray.global_position = target
			return tray
	if body_kind == "card_pack":
		return _spawn_hull(String(spec.get("sort", "")),
			int(spec.get("tier", CardPack.SIZE_NORMAL)), bool(spec.get("dice", false)), target,
			int(spec.get("quality", DicePack.QUALITY_STANDARD)), spec.get("front") as Pack)
	if body_kind == "cell" and bool(spec.get("stack", false)):
		var stack := BetCardStack.new()
		add_child(stack)
		var packs: Array[Pack] = []
		packs.assign(spec.get("packs", []))
		stack.setup(packs, _bet_plot_world_span(int(spec.get("spot", -1))))
		stack.seat_hard(target)
		return stack
	if body_kind == "cell":
		# Die Karte zeigt, was sie tut: das Netz der ersten gewonnenen Karte.
		var packs: Array = spec.get("packs", [])
		var top: Pack = packs[0] if not packs.is_empty() else null
		var cell := _spawn_data_cell(String(spec.get("sort", Pack.SHELF_SPECIAL)),
			int(spec.get("tier", Pack.TIER_NORMAL)), target,
			top.stamp_net if top != null else [],
			top != null and top.is_compressed())
		cell.set_count(maxi(int(spec.get("count", 1)), 1))
		cell.badge_on_face = true  # neben der Karte läge die Marke im Nachbarplatz
		cell.set_body_scale(PackDrawerView.CASSETTE_SCALE)
		return cell
	var prize := BetPrizeView.new()
	add_child(prize)
	var tint: Color = spec.get("tint", CasinoStyle.GOLD_INTENSE)
	match body_kind:
		"luck":
			prize.setup_token("GLÜCK", Color("#9dff6b"))
		"chips":
			prize.setup_chips(int(spec.get("amount", 0)))
		"energy":
			prize.setup_energy(int(spec.get("count", 1)))
		"token":
			prize.setup_token(String(spec.get("text", "")), tint)
		_:
			remove_child(prize)
			prize.queue_free()
			return null
	prize.seat_hard(target)
	return prize

## Am Tresen ist jeder Gewinn ein ganzes TABLETT seiner Art (null = keins für diese Art).
func _bet_tray_body(spec: Dictionary) -> BetRewardBody:
	match String(spec.get("body", "")):
		"chips":
			return BetRewardBody.money(int(spec.get("amount", 0)))
		"energy":
			return BetRewardBody.energy(int(spec.get("count", 1)))
		"luck":
			return BetRewardBody.luck(int(spec.get("count", 1)))
		"cell":
			var packs: Array = spec.get("packs", [])
			if packs.is_empty():
				return null
			var pack: Pack = packs[0]
			var sort := Pack.shelf_of(pack)
			return BetRewardBody.card(pack, sort, PackDrawerView.COLORS.get(sort, Color.WHITE),
				PackDrawerView.CASSETTE_SCALE, pack.display_name)
	var part: ComboPart = spec.get("part")
	if part != null:
		return BetRewardBody.module(part)
	return null

## Wie hoch ein Tresen-Körper über der Fläche steht - der Schacht muß tief genug
## sein, dass er beim Sinken ganz darin verschwindet.
func _bet_body_height(body: Node3D) -> float:
	if body is BetCardStack:
		return (body as BetCardStack).body_height()
	if body is BetPrizeView:
		return (body as BetPrizeView).body_height()
	if body is BetRewardBody:
		return (body as BetRewardBody).top
	if body is CardPackView:
		return CardPackView.lying_height(PackDrawerView.CASSETTE_SCALE)
	if body is DataCellView:
		return DataCellView.DEPTH * PackDrawerView.CASSETTE_SCALE
	return 0.0

## Hart auf seinen Platz - der Endzustand steht zuerst, gefahren wird nur der Weg.
func _seat_bet_body(body: Node3D, target: Vector3) -> void:
	if body is DataCellView:
		(body as DataCellView).lie_on_glass(target)
	elif body is BetPrizeView:
		(body as BetPrizeView).seat_hard(target)
	elif body is BetCardStack:
		(body as BetCardStack).seat_hard(target)
	else:
		body.global_position = target

## Ein Körper taucht an Ort und Stelle auf - der Weg ohne Maschine (niemand sieht
## hin, also fährt nichts).
func _appear_bet_body(body: Node3D) -> void:
	if body is DataCellView:
		(body as DataCellView).materialize()
	elif body is BetPrizeView:
		(body as BetPrizeView).materialize()
	elif body is BetCardStack:
		(body as BetCardStack).materialize()

func _flare_bet_body(body: Node3D) -> void:
	if body == null or not is_instance_valid(body):
		return
	if body is DataCellView:
		(body as DataCellView).flare()
	elif body is BetPrizeView:
		(body as BetPrizeView).flare()
	elif body is BetCardStack:
		(body as BetCardStack).flare()

func _set_bet_hovered(body: Node3D, on: bool) -> void:
	if body is DataCellView:
		(body as DataCellView).set_hovered(on)
	elif body is BetPrizeView:
		(body as BetPrizeView).set_hovered(on)
	elif body is BetCardStack:
		(body as BetCardStack).set_hovered(on)

func _free_bet_body(body: Variant) -> void:
	if body == null or not is_instance_valid(body):
		return
	var node: Node3D = body
	remove_child(node)
	node.queue_free()

func _bodies_of(entries: Array) -> Array:
	var out: Array = []
	for entry: Dictionary in entries:
		out.append(entry["body"])
	return out

func _release_bet_bodies(bodies: Array) -> void:
	# Untypisiert: ein Band-Callback darf eine schon freigegebene Referenz reichen.
	for body in bodies:
		for spot: int in _bet_leaving:
			(_bet_leaving[spot] as Array).erase(body)
		_free_bet_body(body)

## Die gelandeten Chips stellen sich hochkant in den Halter ihres Wett-Chips.
func _hold_bet_stake(spot: int, landed: Array) -> void:
	_release_bet_stake(spot, true)
	if spot < 0 or spot >= bet_chip_bodies.size() or landed.is_empty():
		for body: Variant in landed:
			_free_bet_body(body)
		return
	var holder := bet_chip_bodies[spot]
	var held: Array = []
	for i in landed.size():
		var body: Node3D = landed[i]
		if body == null or not is_instance_valid(body):
			continue
		held.append(body)
		var seat := holder.chip_transform(i, landed.size())
		var tween := body.create_tween().set_parallel(true)
		tween.tween_property(body, "global_position", seat.origin, BET_HOLD_SET_TIME)
		tween.tween_property(body, "quaternion", seat.basis.get_rotation_quaternion(),
			BET_HOLD_SET_TIME)
	_bet_held[spot] = held

## Der Halter gibt den Einsatz frei: er sinkt in den Tisch. hard = sofort fort.
func _release_bet_stake(spot: int, hard := false) -> void:
	if not _bet_held.has(spot):
		return
	var held: Array = _bet_held[spot]
	_bet_held.erase(spot)
	for body: Variant in held:
		if body == null or not is_instance_valid(body):
			continue
		if hard:
			_free_bet_body(body)
			continue
		var node: Node3D = body
		var tween := node.create_tween()
		tween.tween_property(node, "global_position:y",
			node.global_position.y - ChipStackView.CHIP_RADIUS * 2.2, BET_HOLD_SINK_TIME) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		tween.tween_callback(_free_bet_body.bind(node))

## Je Bild: die Körper der Wett-Chips stellen, ihren Zustand schreiben und einen
## Einsatz freigeben, sobald seine Wette entschieden ist - gefragt wird der ZUSTAND.
func _sync_bet_chips() -> void:
	var panel := _side_bet_panel()
	if panel == null or table_screen == null or not panel.counter_laid_out():
		return
	if bet_chip_bodies.is_empty():
		for rect in panel.counter_rects():
			var a := table_screen.pixel_to_world(rect.position)
			var b := table_screen.pixel_to_world(rect.end)
			var body := BetChipBody.new()
			add_child(body)
			body.setup(Vector3((a.x + b.x) * 0.5, 0.0, (a.z + b.z) * 0.5),
				Vector2(absf(a.z - b.z), absf(a.x - b.x)))
			bet_chip_bodies.append(body)
	var shown := _bet_counter_visible()
	for i in bet_chip_bodies.size():
		var state := panel.plot_state(i)
		bet_chip_bodies[i].visible = shown
		bet_chip_bodies[i].set_state(state["tone"], float(state["share"]))
		bet_chip_bodies[i].set_stake(String(state["stake"]), state["stake_tone"])
		# die Mulde des Halters steht nur, solange sein Körper steht
		if shown:
			table_screen.set_lift_pit(TableScreen.PIT_BET_HOLDER0 + i,
				bet_chip_bodies[i].holder_center(), bet_chip_bodies[i].holder_hole(),
				BetChipBody.CORNER * 0.5 * table_screen.pixels_per_world())
		else:
			table_screen.clear_pit(TableScreen.PIT_BET_HOLDER0 + i)
		if _bet_held.has(i) and not bool(state["holds"]):
			_release_bet_stake(i, not shown)

## Der gelandete EINSATZ, den keine Fahrt mehr schluckt: er gehört ab der Landung der
## Maschine, also verschwindet er mit ihr - liegen bleiben darf er nie.
func _drop_bet_swallow() -> void:
	for spot: int in _bet_swallow:
		for body: Node3D in (_bet_swallow[spot] as Dictionary)["bodies"]:
			_free_bet_body(body)
	_bet_swallow.clear()

## Merkt einen Abgangs-Körper unter seinem Plot.
func _bet_note_leaving(spot: int, body: Node3D) -> void:
	var list: Array = _bet_leaving.get(spot, [])
	list.append(body)
	_bet_leaving[spot] = list

func _bet_shaft_riding(spot: int) -> bool:
	if spot < 0 or spot >= bet_shafts.size():
		return false
	var shaft := bet_shafts[spot]
	return shaft != null and is_instance_valid(shaft) and shaft.riding()

## Die SEKTION EINES Plots: seine eigene Hebebühne mit seinem eigenen Loch. Sie kennt
## sechs Wege - Auftritt nach oben, Auftritt in den PARK (Loch bleibt offen, die Ware
## wartet sichtbar unten), Schluck-plus-Auftritt in beide Richtungen, Auffahrt aus dem
## Park, Abgang aus dem Park und Abgang von oben. Welcher es ist, sagt der Bestand.
## staying sind die Körper, die stehen bleiben und im offenen Loch mitfahren müssen.
func _run_bet_plot(spot: int, entering: Array, outgoing: Array, staying: Array,
		to_pit: bool, rising: bool, show: bool) -> void:
	var here := entering + outgoing + staying
	if here.is_empty() or table_screen == null:
		_release_bet_bodies(_bodies_of(outgoing))
		_bet_parked.erase(spot)
		_drop_bet_cover(spot)
		return
	var was_parked := _bet_parked.has(spot)
	var park: Dictionary = _bet_parked.get(spot, {})
	# Das Loch IST der Setzen-Knopf - für jede Fahrt und für den Park dasselbe
	# Rechteck. Eine geparkte Grube behält nur ihre TIEFE: neu gemessen ließe sie die
	# wartende Ware springen.
	var field := _bet_plot_field(spot)
	var deep: float = float(park["depth"]) if was_parked else _bet_shaft_depth(here)
	var parks: float = float(park.get("park", 0.0)) if was_parked \
		else _bet_park_depth(deep, entering + staying)
	var shaft := _bet_shaft_on(spot, field, deep, parks)
	if shaft == null:
		_release_bet_bodies(_bodies_of(outgoing))
		_bet_parked.erase(spot)
		_drop_bet_cover(spot)
		return  # ohne gemeldeten Plot bleibt es beim harten Stand
	# Der SCHIRM ist Teil des Park-Endzustands: nur eine parkende Grube bestellt ihn,
	# und er trägt die EINE Gewinn-Zeile des Fensters (der Schacht kennt keine Wetten).
	# Wer aus dem PARK fährt, nimmt ihn MIT: in der Fahrt rollt er sichtbar zur Seite,
	# und erst wenn sie steht, erlischt die Bestellung. Vorher geworfen verschwände er
	# in EINEM Bild - der Gewinn stiege dann aus einer Grube, die nie offen war.
	var cover_rides := was_parked and not to_pit and rising
	if to_pit:
		shaft.order_cover(_bet_cover_text(spot), _bet_cover_tint(spot))
		shaft.order_cover_goal(_bet_cover_goal(spot), _bet_cover_goal_tint(spot))
	elif not cover_rides:
		shaft.drop_cover()
	# ENDZUSTAND ZUERST: jeder bleibende Körper steht hart auf seinem Platz - im Park
	# um die Parkhöhe tiefer -, und erst dann fährt die Maschine den Weg dorthin.
	var drop := shaft.park_y() if to_pit else 0.0
	for entry: Dictionary in entering + staying:
		_seat_bet_body(entry["body"], (entry["target"] as Vector3) - Vector3.UP * drop)
	if to_pit:
		_bet_parked[spot] = {"depth": deep, "park": parks}
	else:
		_bet_parked.erase(spot)
	var out_bodies := _bodies_of(outgoing)
	if not rising:
		# Niemand sieht hin (oder es ist ein harter Stand): alles steht sofort.
		_release_bet_bodies(out_bodies)
		if show:
			if to_pit:
				_park_bet_shaft(spot)
			for entry: Dictionary in entering:
				_appear_bet_body(entry["body"])
		return
	var in_bodies := _bodies_of(entering)
	var swept := _release_bet_bodies.bind(out_bodies)
	var tween: Tween = null
	if to_pit:
		# Der Gewinn kommt in Sicht und BLEIBT unten: die Grube steht offen.
		tween = shaft.run_park(out_bodies, _seats_of(outgoing), in_bodies,
			_seats_of(entering), 0.0, swept, _bodies_of(staying), _seats_of(staying))
	elif was_parked and in_bodies.is_empty() and out_bodies.is_empty():
		tween = shaft.run_rise(_bodies_of(staying), _seats_of(staying), 0.0)
	elif was_parked and in_bodies.is_empty():
		tween = shaft.run_leave_park(out_bodies, _seats_of(outgoing), 0.0, swept,
			_bodies_of(staying), _seats_of(staying))
	elif in_bodies.is_empty():
		tween = shaft.run_exit(out_bodies, _seats_of(outgoing), 0.0, swept,
			_bodies_of(staying), _seats_of(staying))
	elif out_bodies.is_empty():
		tween = shaft.run_cycle(in_bodies, _seats_of(entering), 0.0,
			_bodies_of(staying), _seats_of(staying))
	else:
		tween = shaft.run_swap(out_bodies, _seats_of(outgoing), in_bodies,
			_seats_of(entering), 0.0, swept, _bodies_of(staying), _seats_of(staying))
	if tween == null:
		_release_bet_bodies(out_bodies)
		if cover_rides:
			shaft.drop_cover()  # ohne Fahrt gibt es nichts mitzunehmen
		if to_pit and show:
			_park_bet_shaft(spot)  # der Park ist ein Endzustand, er steht auch ohne Fahrt
		return
	tween.tween_callback(func() -> void:
		if cover_rides and is_instance_valid(shaft):
			shaft.drop_cover()  # die Fahrt steht, der Schirm ist zur Seite gerollt
		for body: Node3D in in_bodies:
			_flare_bet_body(body))

## Die Länge eines Wett-Plots in Welt (Bild-waagerecht) - so weit darf sich ein
## Karten-Gewinn fächern.
func _bet_plot_world_span(spot: int) -> float:
	var rects := _bet_rects()
	if table_screen == null or spot < 0 or spot >= rects.size():
		return 0.0
	var rect: Rect2 = rects[spot]
	var y := rect.get_center().y
	return absf(table_screen.pixel_to_world(Vector2(rect.end.x, y)).z
		- table_screen.pixel_to_world(Vector2(rect.position.x, y)).z)

func _seats_of(entries: Array) -> Array:
	var out: Array = []
	for entry: Dictionary in entries:
		out.append(entry["target"])
	return out

## Was auf dem SCHIRM einer geparkten Grube steht: die Gewinn-Beschriftung, die der
## Setzen-Knopf schon nennt. EINE Textquelle - hier wird nichts formuliert.
func _bet_cover_text(spot: int) -> String:
	var panel := _side_bet_panel()
	return panel.prize_label(spot) if panel != null else ""

func _bet_cover_tint(spot: int) -> Color:
	var panel := _side_bet_panel()
	return panel.prize_accent(spot) if panel != null else CasinoStyle.GOLD_INTENSE

## Und die STEHENDE Zeile: Bedingung plus Live-Stand, dieselbe, die der Sitz als
## Melder trägt. EINE Formulierung aus DENSELBEN Stats - hier wird nichts gerechnet.
func _bet_cover_goal(spot: int) -> String:
	var panel := _side_bet_panel()
	return panel.meter_line(spot) if panel != null else ""

func _bet_cover_goal_tint(spot: int) -> Color:
	var panel := _side_bet_panel()
	return panel.meter_tint(spot) if panel != null else CasinoStyle.GOLD_INTENSE

## Zieht die stehende Zeile je geparkter Grube nach - gerufen aus der EINEN
## Stats-Stelle, nachdem das Fenster seine Melder gestellt hat.
func _sync_bet_cover_goals() -> void:
	for spot in mini(bet_shafts.size(), SideBetPanel.OFFER_COUNT):
		var shaft := bet_shafts[spot]
		if shaft == null or not is_instance_valid(shaft) or not shaft.has_cover():
			continue
		shaft.order_cover_goal(_bet_cover_goal(spot), _bet_cover_goal_tint(spot))

## Ein Plot parkt nicht mehr: seine Schirm-Bestellung erlischt. Ein Schirm ohne Grube
## darunter wäre ein Deckel über der blanken Anzeige.
func _drop_bet_cover(spot: int) -> void:
	if spot < 0 or spot >= bet_shafts.size():
		return
	var shaft := bet_shafts[spot]
	if shaft != null and is_instance_valid(shaft):
		shaft.drop_cover()

## Der Grundriß EINES Plots: sein Stellplatz, sonst nichts. Das Loch hat EXAKT die
## Maße des Setzen-Knopfs (und seine Eckenrundung) - die Grubenkante IST die Form des
## Knopfs, und der Plot trägt jeden Körper des Katalogs ganz.
func _bet_plot_field(spot: int) -> Rect2:
	var rects := _bet_rects()
	if spot < 0 or spot >= rects.size():
		return Rect2()
	return rects[spot]

## Die Eckenrundung dieses Lochs - gemeldet vom Fenster, das auch seine Fassung malt.
## Hier wird nichts gerechnet: eine zweite Zahl wäre eine zweite Form.
func _bet_plot_radius() -> float:
	var panel := _side_bet_panel()
	return panel.counter_plot_radius() if panel != null else 0.0

## Wie hoch EIN Eintrag über der Fläche aufragt. Ein geworfener Einsatz meldet sein
## Maß mit (ein Chip-Stapel ist kein Körper, den man messen könnte).
func _bet_entry_height(entry: Dictionary) -> float:
	if entry.has("height"):
		return float(entry["height"])
	return _bet_body_height(entry["body"])

## Wie tief die Sektion eines Plots fährt: das gewohnte Schachtmaß der Auslagen,
## mindestens aber so tief, dass das HÖCHSTE beteiligte Stück durch sein Öffnungsband
## paßt (Stückhöhe x SHAFT_ROOM) - im Kauf-Zyklus ist das meist der Einsatz-Stapel.
## EIN Maß für alle Fahrten, und der Park endet genau darauf.
func _bet_shaft_depth(entries: Array) -> float:
	var tallest := 0.0
	for entry: Dictionary in entries:
		tallest = maxf(tallest, _bet_entry_height(entry))
	return maxf(VitrineView.shaft_depth(), tallest * VitrineView.SHAFT_ROOM)

## Wie tief die wartende Ware eines Plots parkt: BET_PARK_SHARE der Schachttiefe, aber
## immer so tief, dass das höchste Stück samt BET_PARK_CLEAR unter dem Schirm bleibt.
func _bet_park_depth(deep: float, entries: Array) -> float:
	var tallest := 0.0
	for entry: Dictionary in entries:
		tallest = maxf(tallest, _bet_entry_height(entry))
	return minf(deep, maxf(deep * BET_PARK_SHARE, tallest + BET_PARK_CLEAR))

## Wie weit die Sektion eines Plots hinter ihrer Öffnung Platz nehmen darf: bis an
## den NACHBAR-Plot, nicht weiter. Die drei Plots stehen in einer Spalte, ihre
## Maschinen schieben längs derselben Achse - ein Hohlraum unter dem offenen Loch der
## Nachbarin läse sich dort als schwarzer Balken quer durch die Grube.
func _bet_cavity_reach() -> float:
	var rects := _bet_rects()
	if table_screen == null or rects.size() < 2:
		return 0.0
	var above: Rect2 = rects[0]
	var below: Rect2 = rects[1]
	var a := table_screen.pixel_to_world(Vector2(above.get_center().x, above.end.y))
	var b := table_screen.pixel_to_world(Vector2(below.get_center().x, below.position.y))
	# Vor und hinter dem Hohlraum steht je eine Wand - die zählen mit.
	return maxf(absf(a.x - b.x) - LiftShaftView.WALL * 2.0, 0.05)

## Die Sektion EINES Wett-Plots, auf ein Display-Rechteck gestellt (null = keine
## Spur). Je Plot ein eigener Schacht mit eigenem, festem Platz in der Löcherliste:
## zwei geparkte Gruben dürfen einander nicht schließen.
func _bet_shaft_on(spot: int, field: Rect2, deep: float, parks := 0.0) -> LiftShaftView:
	if table_screen == null or spot < 0 or spot >= SideBetPanel.OFFER_COUNT \
			or field.size.x <= 0.0 or field.size.y <= 0.0:
		return null
	while bet_shafts.size() < SideBetPanel.OFFER_COUNT:
		bet_shafts.append(null)
	var shaft := bet_shafts[spot]
	if shaft == null or not is_instance_valid(shaft):
		var slot := TableScreen.side_bet_pit(spot)
		shaft = LiftShaftView.new("BetShaft%d" % spot)
		add_child(shaft)
		shaft.opened.connect(func(at: Vector3, hole: Vector2) -> void:
			table_screen.set_lift_pit(slot, at, hole, _bet_plot_radius()))
		shaft.closed.connect(func() -> void:
			table_screen.clear_pit(slot))
		bet_shafts[spot] = shaft
	shaft.deck_skin = table_screen.display_skin()
	shaft.order_skin(PIT_SKIN)
	shaft.cavity_reach = _bet_cavity_reach()
	shaft.travel_share = BET_PIT_DIVE  # und der EINE Besteller der Tieffahrt
	shaft.park_depth = parks
	var a := table_screen.pixel_to_world(field.position)
	var b := table_screen.pixel_to_world(field.end)
	shaft.setup(table_screen.pixel_to_world(field.get_center()),
		Vector2(absf(a.x - b.x), absf(a.z - b.z)) * 0.5, deep)
	return shaft

## Der EINE Schreiber des PARK-Endzustands: die Sektion steht auf dem Loch ihres
## Plots, ganz unten, Schirm darüber. Idempotent - dasselbe Feld schneidet nicht neu,
## und eine laufende Fahrt schreibt ihren Zustand selbst.
func _park_bet_shaft(spot: int) -> void:
	var park: Dictionary = _bet_parked.get(spot, {})
	if park.is_empty():
		return
	var shaft := _bet_shaft_on(spot, _bet_plot_field(spot), float(park["depth"]),
		float(park.get("park", 0.0)))
	if shaft == null or shaft.riding():
		return
	# Ein Neuschnitt baut den Körper neu, seine Platte steht dann wieder bündig - und
	# genau daran erkennt der Abgleich, dass der Park nachzustellen ist.
	if not shaft.visible or not is_equal_approx(shaft.platform_y(), -shaft.park_y()):
		shaft.park_hard()

## Der Abbruch der Maschine: jede Sektion bündig, jedes Loch zu - und was hinausfuhr,
## ist frei. Der EINE Aufräum-Pfad; die drei denkbaren Reste (offenes Loch, geparkte
## Grube, verwaister Abgangs-Körper) sterben hier zusammen. Was WEITER parken soll,
## stellt der Schreiber gleich danach wieder hin - bzw. _sync_bet_counter je Bild.
func _settle_bet_shafts() -> void:
	for shaft in bet_shafts:
		if shaft != null and is_instance_valid(shaft):
			shaft.settle_hard()  # nimmt den Schirm mit zurück
	var leaving: Array = []
	for spot: int in _bet_leaving:
		leaving.append_array(_bet_leaving[spot])
	_release_bet_bodies(leaving)

## Der Abbruch EINER Sektion: nur ihr Loch, nur ihre Abgangsware - die Fahrten der
## Nachbarn gehen sie nichts an. leaving nennt, was freizugeben ist (der Schreiber
## reicht hier nur die ALTE Ware, seine frisch geschluckte fährt erst noch).
func _settle_bet_shaft(spot: int, leaving: Array = []) -> void:
	if spot >= 0 and spot < bet_shafts.size():
		var shaft := bet_shafts[spot]
		if shaft != null and is_instance_valid(shaft):
			shaft.settle_hard()  # nimmt den Schirm mit zurück
	_release_bet_bodies(leaving.duplicate())

## Laufwechsel: der Tresen des alten Laufs liegt nirgends mehr - und was noch flog,
## fliegt nicht weiter.
func _drop_bet_bodies() -> void:
	for key: String in bet_bodies:
		_free_bet_body(bet_bodies[key])
	bet_bodies.clear()
	_bet_keys.clear()
	_bet_seats.clear()
	_bet_parked.clear()
	_drop_bet_swallow()
	for spot: int in _bet_held.keys():
		_release_bet_stake(spot, true)
	_bet_pending_rise = false
	_bet_won.clear()
	_bet_fulfilled.clear()
	_bet_failed.clear()
	_bet_stage = SideBetPanel.STAGE_NONE
	for shaft in bet_shafts:
		if shaft != null and is_instance_valid(shaft):
			shaft.drop_cover()  # die Bestellung des alten Laufs gilt nicht mehr
	_settle_bet_shafts()
	_settle_throws()

## Je Bild: die Körper stehen nur, solange der Tresen zu sehen ist, und der Griff
## hebt an, was OBEN unter dem Zeiger steht (die Magazin-Geste - gefragt, nie
## gemeldet); geparkte Ware bleibt liegen, ihre Hover-Antwort ist der Schirm.
## Und die GEPARKTEN Gruben stehen, solange das Fenster steht: sie sind Möbel, nicht
## Zeremonie - ein fremder Aufräum-Pfad (Vorhangfall, Laufwechsel) schließt sie, und
## hier stehen sie beim nächsten Hinsehen wieder.
func _sync_bet_counter() -> void:
	if not _bet_counter_laid_out():
		return
	# Ein aufgesparter Auftritt fährt, sobald jemand hinsieht - EINMAL.
	if _bet_pending_rise and _bet_counter_watched():
		_bet_pending_rise = false
		_write_bet_counter(ShopController.GRADE_RISE, true)
	var show := _bet_counter_visible()
	var pixel := Vector2(-1, -1)
	if show and _table_operable():
		pixel = _screen_pixel(get_viewport().get_mouse_position())
	var rects := _bet_rects()
	for key: String in bet_bodies:
		var body: Node3D = bet_bodies[key]
		if body == null or not is_instance_valid(body):
			continue
		if body.visible != show:
			body.visible = show
		var spot := _bet_slot_spot(key)
		# Was UNTEN wartet, hebt sich nicht: der Schirm ist die Hover-Antwort der
		# geparkten Grube, der Griff gehört nur oben stehenden Körpern.
		_set_bet_hovered(body, not _bet_parked.has(spot)
			and pixel.x >= 0.0 and spot >= 0 and spot < rects.size()
			and rects[spot].has_point(pixel))
	for spot: int in _bet_parked:
		if spot < 0 or spot >= bet_shafts.size():
			continue
		var shaft := bet_shafts[spot]
		if shaft == null or not is_instance_valid(shaft):
			continue
		# Der SCHIRM sagt, was unten liegt - aber nur, solange der Zeiger auf dem Plot
		# steht. Gefragt je Bild, dieselbe Griff-Grammatik wie die Körper darüber, und
		# auch während einer Fahrt: eine Frage, die aussetzt, friert die Zeile ein.
		shaft.set_cover_hovered(pixel.x >= 0.0 and spot < rects.size()
			and rects[spot].has_point(pixel))
		if shaft.riding():
			continue  # eine laufende Fahrt schreibt ihren Zustand selbst
		if show:
			_park_bet_shaft(spot)
		elif shaft.visible:
			shaft.settle_hard()

## Die Steuer EINER genommenen Hand: gebucht hat GameRun, hier fliegt je zahlender
## Wette EIN Meteor vom Chip-Tray zu ihrem Fenster. Reine Anzeige.
func _tax_side_bets(hand_dice: int) -> void:
	var live: Array[SideBet] = []
	for bet in run.active_side_bets:
		if not bet.voided and SideBetPanel.is_tax_bet(bet):
			live.append(bet)
	run.tax_side_bets(hand_dice)
	var broke := false
	for bet in live:
		if bet.voided:
			broke = true  # zahlungsunfähig: nichts kam herein, der Gewinn geht
			continue
		var due := run.side_bet_stake(bet)
		if bet.stake_kind == SideBet.Stake.MONEY_PER_DIE:
			due *= maxi(hand_dice, 0)
		if due > 0:
			_fly_bet_tax(bet)
	if broke:
		# Eine gerissene Steuerwette hat nichts mehr auf dem Tresen zu suchen: ihr
		# Gewinn fährt hinaus, wie alles Verlorene in der Abrechnung.
		_write_bet_counter(ShopController.GRADE_RISE, true)

## Die STEUER reist als LICHT: je Buchung EIN Meteor vom Chip-Tray zum Wettfenster, und
## bei der Ankunft leuchtet die BEDINGUNG der Wette kurz auf. Das ist die benannte
## AUSNAHME vom Bewegungs-Gesetz - was der Spieler zahlt, fliegt sonst als Körper,
## aber eine Kleinsteuer je Hand ist keine Geste, sie ist ein Ticken.
## Fire-and-forget mit Lauf-Marke; gebucht ist längst.
func _fly_bet_tax(bet: SideBet) -> void:
	var panel := _side_bet_panel()
	if table_screen == null or panel == null or not _bet_counter_visible():
		return
	var index := panel.offers.find(bet)
	if index < 0:
		return
	var launched := run
	var travel := table_screen.side_bet_tax_comet(TableScreen.SIDE_MONEY_COLOR)
	get_tree().create_timer(maxf(travel, 0.05)).timeout.connect(func() -> void:
		if run == launched:
			_flash_bet_condition(index))

## Das Aufleuchten selbst: über einer geparkten Grube spricht der SCHIRM, sonst der
## Melder im Sitz - dieselbe EINE Regel, die entscheidet, wo die Zeile überhaupt steht.
func _flash_bet_condition(index: int) -> void:
	var panel := _side_bet_panel()
	if panel == null:
		return
	if not panel.plot_parked(index):
		panel.flash_note(index)
		return
	if index < 0 or index >= bet_shafts.size():
		return
	var shaft := bet_shafts[index]
	if shaft != null and is_instance_valid(shaft):
		shaft.flash_cover_goal()

## Die ABRECHNUNG am Tresen. Erst nimmt das HAUS: alle nicht gewonnenen Gewinne fahren
## hinaus - was UNTEN wartete, verläßt seine Grube, ohne je aufzutauchen. Dann verläßt
## allein der gewonnene Preis den Tresen nach HINTEN: er reist zum Spieler.
## Nicht erwartet, Lauf- und Token-Marke - gebucht hat GameRun längst.
## Phase GELD der Wett-Abrechnung: je Geld-/⚡-Gewinn versinkt sein stehender Preis
## im Tisch, der Meteor reist die Ader zum Hub, und die Ankunft tickt seine Zeile.
## Nacheinander - gezählt wird EINE Wette nach der anderen; gebucht ist längst.
func _play_bet_money_payouts() -> void:
	for i in _payout_claims.size():
		var claim: Dictionary = _payout_claims[i]
		var bet: SideBet = claim["bet"]
		if _payout_body_wanted(bet):
			continue  # Ware zählt in der Karten-Phase danach
		await _count_bet_payout(i, bet, claim)
		if phase != Phase.PAYOUT:
			return

## Phase KARTEN: erst jetzt erscheinen Namen und Plattform der Seite, dann versinkt
## je Ware-Gewinn seine Kassette (bzw. Marke) am Tresen, reist als Meteor zum Hub
## und steigt dort in ihrer Zelle aus der Fläche - eine nach der anderen.
func _play_bet_goods_payouts() -> void:
	if payout_ledger != null:
		payout_ledger.set_plots(_payout_pending_plots)
	_payout_pending_plots = []
	var goods: Array[int] = []
	for i in _payout_claims.size():
		if _payout_body_wanted(_payout_claims[i]["bet"]):
			goods.append(i)
	if goods.is_empty():
		return
	var launched := run
	# ALLE ZUGLEICH (Spieler-Entscheid 2026-08-26): jede Karte versinkt in ihrer
	# eigenen Sektion im selben Schlag, die Meteore fliegen gemeinsam, und die
	# ganze Ware steigt in EINER Fahrt auf die eine Plattform der Seite.
	var drain := 0.0
	for i in goods:
		var tray := _bet_tray_of(_payout_claims[i]["bet"])
		if tray != null:
			drain = maxf(drain, tray.discharge())
	if drain > 0.0:
		await get_tree().create_timer(drain).timeout
		if run != launched or phase != Phase.PAYOUT:
			return
	var taken := false
	for i in goods:
		if _take_bet_prize(_payout_claims[i]["bet"]):
			taken = true
	if taken:
		# Erst wenn die Preise unter der Fläche sind, reist ihr Licht.
		await get_tree().create_timer(LiftShaftView.SINK_TIME + 0.05).timeout
		if run != launched or phase != Phase.PAYOUT:
			return
	var travel := 0.05
	for i in goods:
		travel = maxf(travel, table_screen.side_bet_payout_comet(true,
			SideBetPanel.payout_accent(_payout_claims[i]["bet"])))
	await get_tree().create_timer(travel).timeout
	if run != launched or phase != Phase.PAYOUT:
		return
	for i in goods:
		var claim: Dictionary = _payout_claims[i]
		var bet: SideBet = claim["bet"]
		_ledger_money("bet_%d" % i, bet.display_name, int(claim.get("money", 0)),
			bet.description)
		_ledger_energy(int(claim.get("energy", 0)))
	_raise_payout_batch(goods)
	await get_tree().create_timer(LiftShaftView.cycle_time()).timeout

## Zählt EINE Geld-/⚡-Wette: ihr Preis versinkt am Tresen (die Kauf-Fahrt seiner
## Sektion - Gewonnenes reist zum Spieler), der Meteor startet, sobald er unter der
## Fläche ist, und die Ankunft tickt die Zeile.
func _count_bet_payout(index: int, bet: SideBet, claim: Dictionary) -> void:
	var launched := run
	# Das Tablett digitalisiert seinen Gewinn: erst danach versinkt es, und das Licht reist.
	var tray := _bet_tray_of(bet)
	if tray != null:
		await get_tree().create_timer(maxf(tray.discharge(), 0.05)).timeout
		if run != launched or phase != Phase.PAYOUT:
			return
	if _take_bet_prize(bet):
		# Erst wenn der Preis unter der Fläche ist, reist sein Licht.
		await get_tree().create_timer(LiftShaftView.SINK_TIME + 0.05).timeout
		if run != launched or phase != Phase.PAYOUT:
			return
	var travel: float = table_screen.side_bet_payout_comet(true,
		SideBetPanel.payout_accent(bet))
	await get_tree().create_timer(maxf(travel, 0.05)).timeout
	if run != launched or phase != Phase.PAYOUT:
		return
	_ledger_money("bet_%d" % index, bet.display_name, int(claim.get("money", 0)),
		bet.description)
	_ledger_energy(int(claim.get("energy", 0)))
	await get_tree().create_timer(PAYOUT_TEXT_HOLD_DURATION * 0.5).timeout

## Das Gewinn-Tablett einer Wette am Tresen (null = sie trägt keins oder es steht nicht).
func _bet_tray_of(bet: SideBet) -> BetRewardBody:
	var panel := _side_bet_panel()
	var spot := panel.offers.find(bet) if panel != null else -1
	if spot < 0 or not _bet_counter_watched():
		return null
	var body: Variant = bet_bodies.get(_bet_slot(spot, BET_ROLE_PRIZE))
	if body == null or not is_instance_valid(body):
		return null
	return body as BetRewardBody

## Nimmt den stehenden Preis EINER Wette vom Tresen (false = kein Körper da, der
## Meteor fliegt sofort). Genommen ist genommen: die Wette verläßt die Gewinner-
## Liste, damit kein späterer Schreiber ihren Preis wieder hinstellt.
func _take_bet_prize(bet: SideBet) -> bool:
	var panel := _side_bet_panel()
	var spot := panel.offers.find(bet) if panel != null else -1
	_bet_won.erase(bet)
	if spot < 0:
		return false
	var key := _bet_slot(spot, BET_ROLE_PRIZE)
	var body: Node3D = bet_bodies.get(key)
	if body == null or not is_instance_valid(body) or not _bet_seats.has(key):
		return false
	var seat: Vector3 = _bet_seats[key]
	_set_bet_hovered(body, false)
	bet_bodies.erase(key)
	_bet_keys.erase(key)
	_bet_seats.erase(key)
	_bet_parked.erase(spot)
	_drop_bet_cover(spot)
	_bet_note_leaving(spot, body)
	var entries: Array = [{"body": body, "spot": spot, "target": seat}]
	var bodies: Array = [body]
	var shaft := _bet_shaft_on(spot, _bet_plot_field(spot),
		_bet_shaft_depth(entries)) if _bet_counter_watched() else null
	if shaft == null or shaft.run_take(bodies, [seat], 0.0,
			_release_bet_bodies.bind(bodies)) == null:
		_release_bet_bodies(bodies)
		return false
	return true

## Der FORTSCHRITTS-MELDER und sein Spiegel, gespeist allein aus der EINEN
## bestehenden Fortschritts-Rechnung - es gibt keine zweite Bedingungs-Auswertung.
## Kippt der live_state einer Wette auf ON_TRACK, ist ihre Bedingung ERFÜLLT: ihr
## Gewinn fährt aus der geparkten Grube herauf und steht ausgefahren da. Kippt er auf
## FAILED, ist sie GESCHEITERT: ihr Gewinn wird eingezogen, das Loch schließt.
## Gemeldet wird je Wette genau EINMAL, und je Seite nur, wer dort überhaupt kippen
## kann - eine offen beginnende Wette (decides_early) erfüllt sich mitten in der
## Runde, eine grün beginnende kann nur noch scheitern.
func _note_bet_progress(stats: Dictionary) -> void:
	if run == null or _bet_stage != SideBetPanel.STAGE_ROUND:
		return
	var fresh := false
	for bet in run.active_side_bets:
		if _bet_fulfilled.has(bet) or _bet_failed.has(bet):
			continue
		var live := bet.live_state(stats)
		if live == SideBet.Live.FAILED:
			_bet_failed.append(bet)
			_sfx(&"bet_lose")
			fresh = true
		elif live == SideBet.Live.ON_TRACK and bet.decides_early():
			_bet_fulfilled.append(bet)
			_sfx(&"bet_win")
			fresh = true
	if fresh:
		_write_bet_counter(ShopController.GRADE_RISE, true)

# --- Die ABLAGE der AUSZAHLUNGS-SEITE -------------------------------------------
# Der gewonnene Preis wird am Tresen geschluckt (die Take-Fahrt) und taucht auf der
# Auszahlungs-Seite wieder auf: je Wette EIN Licht über die Nebenwetten->Hub-Ader, und
# bei seiner Ankunft tickt ihre Zeile. Einen KÖRPER stellt dabei nur WARE (Kassette,
# Marke) - als Ablage-ZEILE unter GESAMT, links ihr Name, rechts die Fassung, aus der
# er steigt; Geld und ⚡ sind Zeilen wie jede andere Quelle. Das KASSIEREN senkt die
# Körper wieder ein, und erst DANN reist der Gewinn als Licht an sein Ziel. Die Körper
# sind reine ANZEIGE - jede Zahl steht längst in GameRun, keine Buchung hängt an ihnen.

## Ob der Gewinn dieser Wette als Körper auf der Ablage steht: Ware ja, Geld und ⚡
## nein. Ein am vollen Magazin GANZ zu Geld zerfallener Paket-Gewinn stellt nichts.
func _payout_body_wanted(bet: SideBet) -> bool:
	if bet.pays_cards():
		return not bet.awarded_packs.is_empty()
	match bet.payout_kind:
		SideBet.Payout.MONEY, SideBet.Payout.ENERGY:
			return false
	return true  # die Marken (Modul, Würfel): Ware

## Die gemeldeten ZELLEN der Ablage (Display-Pixel). ui/ meldet, scene_root stellt.
func _payout_cells() -> Array[Rect2]:
	var empty: Array[Rect2] = []
	return payout_ledger.payout_cells() if payout_ledger != null else empty

## Wo ein Körper in SEINER Zelle sitzt: mittig - dieselbe reine Regel wie am Tresen.
func _payout_seat_at(index: int) -> Vector3:
	var cells := _payout_cells()
	if index < 0 or index >= cells.size():
		return Vector3.ZERO
	return _data_cell_seat(SideBetPanel.seat_in(cells[index]))

## Die EINE Sektion der Ablage, auf die gemeldete Plattform gestellt (null = nichts
## gemeldet). Ihr Loch ist EINES: die ganze Ware steht nebeneinander darauf und fährt
## gemeinsam. Die Tiefe wächst nur - ein Neuschnitt setzte stehende Ware zurück.
func _payout_shaft_on(deep: float) -> LiftShaftView:
	if table_screen == null or payout_ledger == null:
		return null
	var field := payout_ledger.payout_platform()
	if field.size.x <= 0.0 or field.size.y <= 0.0:
		return null
	if payout_shaft == null or not is_instance_valid(payout_shaft):
		payout_shaft = LiftShaftView.new("PayoutShaft")
		add_child(payout_shaft)
		payout_shaft.opened.connect(func(at: Vector3, hole: Vector2) -> void:
			table_screen.set_lift_pit(TableScreen.PIT_PAYOUT, at, hole,
				_payout_plot_radius()))
		payout_shaft.closed.connect(func() -> void:
			table_screen.clear_pit(TableScreen.PIT_PAYOUT))
	payout_shaft.deck_skin = table_screen.display_skin()
	payout_shaft.order_skin(PIT_SKIN)
	_payout_depth = maxf(_payout_depth, deep)
	var a := table_screen.pixel_to_world(field.position)
	var b := table_screen.pixel_to_world(field.end)
	payout_shaft.setup(table_screen.pixel_to_world(field.get_center()),
		Vector2(absf(a.x - b.x), absf(a.z - b.z)) * 0.5, _payout_depth)
	return payout_shaft

## Die Eckenrundung des Lochs - gemeldet von der Seite, die auch die Fassung malt.
func _payout_plot_radius() -> float:
	return payout_ledger.payout_plot_radius() if payout_ledger != null else 0.0

## Wie tief die Sektion eines Ablage-Plots fährt: das gewohnte Schachtmaß, mindestens
## aber so tief, dass sein Stück durch das Öffnungsband paßt.
func _payout_shaft_depth(body: Node3D) -> float:
	return maxf(VitrineView.shaft_depth(), _bet_body_height(body) * VitrineView.SHAFT_ROOM)

## Der AUFTRITT der GANZEN Ware in EINER Fahrt: je PLOT ein Körper in SEINER
## Zelle - dieselbe Bauform, die am Tresen stand (die dortigen sind versunken),
## bei gesammelten Paket-Plots mit der summierten Stückzahl aus der Plot-Spec -,
## und die eine Plattform hebt alle zugleich. Mitfahrer braucht es nicht mehr:
## es gibt nur diese eine Fahrt.
func _raise_payout_batch(indices: Array[int]) -> void:
	if run == null or payout_ledger == null or not payout_ledger.visible:
		return
	var bodies: Array = []
	var seats: Array = []
	var deep := 0.0
	for index in indices:
		var claim: Dictionary = _payout_claims[index]
		var plot_id: String = claim.get("plot", "")
		if plot_id == "":
			continue
		var slot := payout_ledger.plot_index(plot_id)
		if slot < 0 or payout_bodies.has(slot) or slot >= _payout_cells().size():
			continue
		var target := _payout_seat_at(slot)
		var spec: Dictionary = _payout_plot_specs.get(plot_id,
			_bet_price_spec(claim["bet"]))
		var body := _spawn_bet_body(spec, target)
		if body == null:
			continue
		payout_bodies[slot] = body
		_payout_seats[slot] = target
		bodies.append(body)
		seats.append(target)
		deep = maxf(deep, _payout_shaft_depth(body))
	if bodies.is_empty():
		return
	var shaft := _payout_shaft_on(deep)
	if shaft == null or shaft.run_cycle(bodies, seats, 0.0) == null:
		for i in bodies.size():
			_seat_bet_body(bodies[i], seats[i])  # ohne Sektion steht sie einfach da
			_appear_bet_body(bodies[i])

## Je Bild: die Ablage-Körper stehen, solange die Auszahlungs-Seite steht. Es gibt
## hier keinen Hover und kein Klickziel - sie sind Ausweis, nicht Ware.
func _sync_payout_bodies() -> void:
	if payout_bodies.is_empty():
		return
	var show := payout_ledger != null and is_instance_valid(payout_ledger) \
		and payout_ledger.visible
	for index: int in payout_bodies:
		var body: Node3D = payout_bodies[index]
		if body != null and is_instance_valid(body) and body.visible != show:
			body.visible = show

## Das KASSIEREN räumt die Ablage: jeder Körper versinkt in seiner Fläche, dicht
## gestaffelt, und abgewartet wird EINE Zykluszeit - kein Minuten-Stau.
func _sink_payout_bodies() -> void:
	if payout_bodies.is_empty():
		_settle_payout_shafts()
		return
	_payout_gen += 1
	var token := _payout_gen
	var launched := run
	# EINE Plattform, EINE Fahrt: die ganze Ware sinkt gemeinsam und geht vorn hinaus.
	var leaving: Array = []
	var seats: Array = []
	var deep := 0.0
	for index: int in payout_bodies:
		var body: Node3D = payout_bodies[index]
		if body == null or not is_instance_valid(body):
			continue
		leaving.append(body)
		seats.append(_payout_seats.get(index, body.global_position))
		deep = maxf(deep, _payout_shaft_depth(body))
		_payout_leaving.append(body)
	payout_bodies.clear()
	_payout_seats.clear()
	var shaft := _payout_shaft_on(deep) if not leaving.is_empty() else null
	if shaft == null or shaft.run_exit(leaving, seats, 0.0,
			_free_payout_bodies.bind(leaving)) == null:
		_free_payout_bodies(leaving)
	else:
		await get_tree().create_timer(LiftShaftView.exit_cycle_time()).timeout
		if run != launched or token != _payout_gen:
			return
	_settle_payout_shafts()

## Und DANN je Gewinnart ihr ZIEL-Licht (gebucht ist alles längst): Geld zum Chip-Tray,
## ⚡ zur Bank, Paket und Sonderposten auf ihren reservierten Magazin-Platz, wo die
## zurückgehaltene Kassette aus dem Grubenboden steigt, ein Modul fährt zu den
## Chips. Die Presse-Marke zeigt sich selbst.
func _fly_payout_targets() -> void:
	if table_screen == null:
		_payout_claims.clear()
		_payout_packs.clear()
		_land_payout_dice()
		return
	var workshop: WorkshopView = table_screen.workshop_window
	var hub_px := Vector2.ZERO
	if table_screen.hub != null:
		hub_px = table_screen.hub.position + table_screen.hub.size * 0.5
	var launched := run
	for i in _payout_claims.size():
		var claim: Dictionary = _payout_claims[i]
		var bet: SideBet = claim["bet"]
		var wait := float(i) * MONEY_PULSE_GAP
		var fire := func() -> void:
			if run == launched:
				_fly_payout_claim(bet, claim, workshop, hub_px)
		if wait <= 0.0:
			fire.call()
		else:
			get_tree().create_timer(wait).timeout.connect(fire)
	_payout_claims.clear()
	_payout_packs.clear()

## Das Licht EINER kassierten Wette. Ein Paket und sein Geld schließen einander nicht
## aus: ein am vollen Magazin zerfallener Gewinn zahlt bar. JEDES gewährte Paket
## bekommt seinen eigenen Kometen auf seinen reservierten Magazin-Platz.
func _fly_payout_claim(bet: SideBet, claim: Dictionary, workshop: WorkshopView,
		hub_px: Vector2) -> void:
	if workshop != null and is_instance_valid(workshop):
		var launched := run
		for i in bet.awarded_packs.size():
			var pack: Pack = bet.awarded_packs[i]
			if pack == null or pack.pack_uid <= 0:
				continue
			var tint: Color = PackIconRenderer.COLORS.get(pack.type,
				CasinoStyle.GOLD_INTENSE)
			if pack.fixed_engraving != null:
				tint = pack.fixed_engraving.rarity_color()
			if i == 0:
				_fly_pack_to_magazine(workshop, pack.pack_uid, hub_px, tint)
			else:
				get_tree().create_timer(float(i) * STAMP_METEOR_GAP).timeout.connect(
					func() -> void:
						if run == launched and is_instance_valid(workshop):
							_fly_pack_to_magazine(workshop, pack.pack_uid, hub_px, tint))
	# Das Modul wartet längst in pending_parts - sein Licht fährt Hub -> Chips.
	if bet.payout_kind == SideBet.Payout.PART:
		var part := bet.reward_part()
		if part != null:
			table_screen.part_delivery_comet(hub_px, part.tint())
	# Der Würfel wartet längst in pending_dice - sein Licht fährt Hub -> Ausgabefach.
	if bet.awarded_die != null and _payout_dice.has(bet.awarded_die):
		_payout_dice.erase(bet.awarded_die)
		_fly_reward_die_to_fach(hub_px, bet.awarded_die)
	var energy := int(claim.get("energy", 0))
	if energy > 0:
		_play_hub_energy_volley(energy)
	if int(claim.get("money", 0)) > 0:
		_fly_payout_money()

## Geld ab HUB: der Komet fährt die Tray-Leiste hinunter, die Fassung quittiert.
func _fly_payout_money() -> void:
	var launched := run
	var travel := table_screen.money_comet(true, TableScreen.SIDE_MONEY_COLOR)
	get_tree().create_timer(maxf(travel, 0.05)).timeout.connect(func() -> void:
		if run == launched and table_screen != null \
				and table_screen.treasure_window != null:
			table_screen.treasure_window.glint())

## Gewinn-Pakete bleiben ZURÜCKGEHALTEN: gebucht sind sie mit der Abrechnung, aber
## ihre Kassette steigt erst nach dem Kassieren im Magazin. Armiert wird im selben
## synchronen Zug wie die Buchung - dazwischen liegt kein Bild.
func _withhold_payout_packs(won: Array[SideBet]) -> void:
	var workshop: WorkshopView = table_screen.workshop_window if table_screen != null else null
	if workshop == null or not is_instance_valid(workshop):
		return
	for bet in won:
		for pack in bet.awarded_packs:
			if pack != null and pack.pack_uid > 0:
				workshop.expect_pack_delivery(pack.pack_uid)
				_payout_packs.append(pack.pack_uid)
		# Ein gewonnener Würfel wartet ebenso: sein Körper steigt erst nach dem Kassieren.
		if bet.awarded_die != null and ausgabefach != null and is_instance_valid(ausgabefach):
			ausgabefach.expect_arrival(bet.awarded_die)
			_payout_dice.append(bet.awarded_die)

## Jeder noch zurückgehaltene Wett-Würfel steht sofort im Fach.
func _land_payout_dice() -> void:
	for die in _payout_dice:
		_land_pending_die(die)
	_payout_dice.clear()

func _free_payout_bodies(bodies: Array) -> void:
	for body in bodies:
		_payout_leaving.erase(body)
		_free_bet_body(body)

func _settle_payout_shafts() -> void:
	if payout_shaft != null and is_instance_valid(payout_shaft):
		payout_shaft.settle_hard()

## Der EINE Aufräum-Pfad der Ablage: jeder Körper frei, jede Sektion bündig, jedes Loch
## zu - und eine zurückgehaltene Kassette kommt sofort an, damit keine unter dem
## Grubenboden vergessen wird. Reset und Laufwechsel laufen hier durch.
func _drop_payout_bodies() -> void:
	_payout_gen += 1
	for index: int in payout_bodies:
		_free_bet_body(payout_bodies[index])
	payout_bodies.clear()
	_payout_seats.clear()
	_free_payout_bodies(_payout_leaving.duplicate())
	_payout_claims.clear()
	var workshop: WorkshopView = table_screen.workshop_window if table_screen != null else null
	if workshop != null and is_instance_valid(workshop):
		_land_pending_packs(workshop, _payout_packs)
	_payout_packs.clear()
	_land_payout_dice()
	_payout_pending_plots = []
	_payout_plot_specs.clear()
	_payout_depth = 0.0  # die nächste Ablage mißt ihre Tiefe neu
	_settle_payout_shafts()

# --- Die Fumble-Automaten: das Gewinn-Licht --------------------------------------
# Der Topf hat keinen Körper mehr: die Auszahlung ist der PERLENZUG im Fenster
# (SlotBankView), und je Preis fliegt bei seinem Abflug ein Licht - gebucht hat ihn
# das Fenster VOR der Emission, hier wird nur noch geflogen.

## Auszahlung gestartet: frischer Meteor-Fächer und der Gold-Blitz am Hub.
func _on_slot_cashed_out(_runs: int) -> void:
	_meteor_index = 0  # je Auszahlung ein frischer Fächer von Ausbruch-Richtungen
	if table_screen != null and table_screen.hub != null:
		table_screen.hub.flash_frame(CasinoStyle.GOLD_INTENSE)

## Ein Gewinn verläßt den Automaten: Pakete ins Magazin an der Werkbank, ⚡ über
## den Hub in den Energie-Ring, Würfel in die Vorrats-Ablage.
func _on_slot_prize_dispatched(prize: SlotPrize, from_px: Vector2) -> void:
	_sfx(&"slot_win")
	if table_screen == null:
		return
	match prize.kind:
		SlotPrize.Kind.ENGRAVING, SlotPrize.Kind.MATERIAL, SlotPrize.Kind.DICE_ENGRAVING:
			_fly_slot_packs(prize.packs, from_px)
		SlotPrize.Kind.ENERGY:
			_fly_slot_energy(prize.energy, from_px)
		SlotPrize.Kind.DIE:
			# Gebucht hat das Fenster VOR der Emission - hinterlegt liegt er hinten.
			if run != null and not run.pending_dice.is_empty():
				_fly_slot_die_to_fach(run.pending_dice[run.pending_dice.size() - 1], from_px)

## Die gewonnene Energie reist die ZWEI Etappen jedes ⚡ im Spiel: die Automaten-Ader
## in den Hub, dann die Hub-Cluster-Ader zum Energie-Ring. Die Automaten sind
## die sechste ⚡-Quelle; gebucht ist längst, das hier ist reine Anzeige.
func _fly_slot_energy(count: int, from_px: Vector2) -> void:
	if count <= 0 or table_screen == null:
		return
	var launched := run
	var travel := table_screen.slot_prize_comet(from_px, CasinoStyle.ENERGY)
	if travel > 0.0:
		await get_tree().create_timer(travel).timeout
	if run != launched:
		return
	_play_hub_energy_volley(count)

## Die Magazin-Plätze der Pakete, die dieser Einsatz gleich verzehrt - gefragt VOR
## der Buchung, denn danach steht dort nichts mehr. WELCHE es sind, sagt GameRun
## (typ- und größengenau); hier wird nicht zweitgewählt.
func _bet_stake_pack_anchors(bet: SideBet) -> Array[Vector2]:
	var out: Array[Vector2] = []
	var workshop: WorkshopView = table_screen.workshop_window if table_screen != null else null
	if workshop == null or run == null or bet.stake_kind != SideBet.Stake.PACKS:
		return out
	for pack in run.stake_packs_for(bet):
		out.append(workshop.pack_anchor_px(pack.pack_uid))
	return out

## Der EINSATZ wird GEWORFEN: was der Spieler zahlt, fliegt als Körper von seinem
## echten Zuhause MITTIG auf den Plot - Geld als gestaffelte Salve vom Einlauf seiner
## Rinne im Chip-Tray, die sich dort zu EINEM flachen Turm stapelt, jedes geopferte Paket von
## SEINEM Magazin-Sitz, ⚡ als lose Zelle vom Energie-Ring. Erst wenn der
## Stapel VOLL steht, bekommt on_land die gelandeten Körper - und die Sektion senkt
## sie ein. Liefert die Laufzeit der Salve.
func _throw_bet_stake(bet: SideBet, pack_anchors: Array[Vector2],
		chips: Array[int], seat: Vector3, on_land: Callable,
		holder: BetChipBody = null) -> float:
	if table_screen == null or not _bet_counter_visible():
		on_land.call([] as Array)
		return 0.0
	var entries: Array = []
	match bet.stake_kind:
		SideBet.Stake.PACKS:
			# Je geopfertem Paket EINE Kassette, jede von IHREM Sitz - ohne Magazin
			# (Werkbank nicht gestellt) wirft das Chip-Tray vom Hub-Rand her.
			var anchors := pack_anchors.duplicate()
			if anchors.is_empty():
				anchors.append(Vector2(-1, -1))  # kein Magazin: der Hub zahlt
			var sort := Pack.shelf_for_pack_type(bet.stake_pack_type)
			for i in anchors.size():
				var from := _data_cell_seat(anchors[i]) if anchors[i].x >= 0.0 \
					else _treasure_throw_point()
				entries.append({
					"body": _throw_cell_body(from, sort, bet.stake_pack_tier),
					"from": from, "to": _throw_scatter(seat, i, anchors.size())})
		SideBet.Stake.ENERGY:
			var count := BetPrizeView.energy_cells(run.side_bet_stake_energy(bet))
			var from := energy_bank.global_position if energy_bank != null \
				else _treasure_throw_point()
			for i in mini(count, THROW_SALVO_CAP):
				entries.append({"body": _throw_energy_body(), "from": from,
					"to": _throw_scatter(seat, i, mini(count, THROW_SALVO_CAP))})
		_:
			var bodies := _throw_chip_bodies(chips)
			for i in bodies.size():
				var to := seat + Vector3.UP * (BetPrizeView.FLOOR_CLEAR
					+ ChipStackView.stack_lift(i))
				if holder != null:
					to = holder.chip_seat(i, bodies.size()) + Vector3.UP * ChipStackView.CHIP_RADIUS
				entries.append({"body": bodies[i], "from": _treasure_throw_point(chips[i]),
					"to": to})
	return _throw_bodies(entries, on_land, true)

# --- Griff und Beschriftung in der Auslage -------------------------------------

## Das Stück unter dem Zeiger: pro Bild gefragt, nie gemeldet - der Zeiger liegt
## auf dem Tisch, mouse_entered erreicht die Auslage nie (die Magazin-Grammatik).
## Der Griff hebt das Stück, das Fenster schreibt seine Beschriftung.
func _sync_vitrine_hover() -> void:
	# Der Tausch-Wähler hat kein Signal und der Kamera-Fokus keinen eigenen Ruf -
	# also wird beides hier je Bild mitgefragt.
	_sync_vitrine_curtain()
	_sync_shop_pack_visibility()
	_sync_shop_pack_hover()
	_sync_bet_counter()
	_sync_bet_chips()
	_sync_payout_bodies()

func _secret_window() -> SecretShopView:
	if table_screen == null or table_screen.secret_shop_window == null \
			or not is_instance_valid(table_screen.secret_shop_window):
		return null
	return table_screen.secret_shop_window

# --- Das Ausgabefach an der BESTANDS-Station ------------------------------------
# Der Hub kauft, der Vorrat nimmt auf: ein bezahlter Würfel LIEGT in der offenen
# Schale an der Bildschirm-rechten Kante des Pool-Trays, bis der Spieler ihn auf
# einen Vorrats-Würfel ZIEHT. Ihr Platz liegt AUSSERHALB des Pool-Lochs - die
# Neuzugänge stehen auch während der Runde sichtbar oben. Gebucht wird weiter
# allein über GameRun.

## Die Schale neben das Pool-Loch stellen (idempotent). Ihr Ort ist aus der POOL-
## Geometrie gerechnet, nie an einer Fensterkante gemessen: Lochrand plus
## Schachtwand plus Fuge, so berührt sie das offene Pit nie.
func _place_ausgabefach() -> void:
	if table_screen == null or pool_tray_view == null:
		return
	var spot_px := _fach_spot_px()
	if spot_px.size.x <= 0.0:
		return
	if ausgabefach == null or not is_instance_valid(ausgabefach):
		ausgabefach = AusgabefachView.new()
		add_child(ausgabefach)
	# Rechts neben ERGEBNIS, oben bündig mit dem Pool (Welt +X ist Bild-oben).
	var corner := table_screen.pixel_to_world(spot_px.position)
	var spot := Vector3(corner.x - AusgabefachView.HALF_Z, 0.0,
		corner.z + AusgabefachView.HALF_Z)
	ausgabefach.setup(spot, AusgabefachView.single_half())
	_sync_ausgabefach()

## Das Rechteck der Schale in Display-Pixeln, gerechnet aus ihrer WELT-Lage (leer =
## es steht keine). Ziel jedes Liefer-Lichts, Fläche für Zeiger und Griff.
func _fach_rect_px() -> Rect2:
	if table_screen == null or ausgabefach == null or not is_instance_valid(ausgabefach) \
			or ausgabefach.half.x <= 0.0 or ausgabefach.half.y <= 0.0:
		return Rect2()
	var lo := ausgabefach.bounds_min()  # (Welt-x, Welt-z)
	var hi := ausgabefach.bounds_max()
	# Welt +X ist Bildschirm-oben, Welt +Z Bildschirm-rechts.
	var a := table_screen.world_to_pixel(Vector3(hi.x, 0.0, lo.y))
	var b := table_screen.world_to_pixel(Vector3(lo.x, 0.0, hi.y))
	return Rect2(a, b - a)

## Die hinterlegten Würfel in die Schale stellen - EIN idempotenter Schreiber.
## Ein Würfel, der noch unterwegs ist, bekommt seinen Platz und wartet mit dem
## Körper auf seinen Kometen.
func _sync_ausgabefach() -> void:
	if ausgabefach == null or not is_instance_valid(ausgabefach):
		return
	var stashed: Array[DieDefinition] = []
	if run != null:
		stashed = run.pending_dice
	ausgabefach.present(stashed)
	# Paket-Würfel gehen nie hinein: die Schale steht nur, solange ein Neuzugang wartet.
	ausgabefach.visible = not stashed.is_empty()

func _on_pending_dice_changed() -> void:
	_sync_ausgabefach()

## Das SICHTBARE Rechteck der Schale (leer = in einer der beiden Werkbank-
## Nahstufen, wo sie außerhalb des Rahmens liegt, oder während einer Fahrt). Sonst
## ist sie greifbar, wo sie zu sehen ist - auch aus der Freikamera.
func _fach_rect() -> Rect2:
	if not _table_operable() or camera_rig.workshop_close or camera_rig.die_focus:
		return Rect2()
	return _fach_rect_px()

## Der Würfel unter dem Zeiger hebt sich, die Auskunft läuft über den EINEN
## Kanal der Bank (Hinweis-Schirm). Gefragt je Bild - der Zeiger liegt auf dem
## Tisch, ein mouse_entered erreicht die Schale nie.
func _sync_fach_hover() -> Dictionary:
	if ausgabefach == null or not is_instance_valid(ausgabefach):
		return {}
	var rect := _fach_rect()
	if rect.size.x <= 0.0:
		ausgabefach.set_hovered(0)
		return {}
	var pixel := _screen_pixel(get_viewport().get_mouse_position())
	if pixel.x < 0.0 or not rect.has_point(pixel):
		ausgabefach.set_hovered(0)
		return {}
	var item := ausgabefach.item_at(table_screen.pixel_to_world(pixel))
	if item.is_empty():
		ausgabefach.set_hovered(0)
		return {}
	ausgabefach.set_hovered(int(item["key"]))
	return item

## Druck in der Schale (true = verbraucht): er startet eine MÖGLICHE Zieh-Geste an
## dem Würfel darunter - erst der Weg entscheidet zwischen Tausch und Dossier. Auf
## leerem Fachboden fällt der Klick durch, damit die Navigation ihn bekommt.
func _forward_fach_mouse(event: InputEventMouse, pixel: Vector2) -> bool:
	if _deck_glass:
		return false  # solange das Glas steht, schweigt die Schale
	var rect := _fach_rect()
	if rect.size.x <= 0.0 or pixel.x < 0.0 or not rect.has_point(pixel):
		return false
	var button := event as InputEventMouseButton
	if button == null or not button.pressed or button.button_index != MOUSE_BUTTON_LEFT:
		return false
	var item := ausgabefach.item_at(table_screen.pixel_to_world(pixel))
	if item.is_empty():
		return false
	fach_drag_index = int(item["index"])
	fach_drag_key = int(item["key"])
	fach_drag_start_pos = event.position
	fach_is_dragging = false
	fach_drag_swaps = _fach_swap_live()
	# KEIN Tilt-Lock (Spieler-Entscheid 2026-08-31): die Kamera neigt beim Tausch-Zug
	# weiter mit der Maus - der Ghost hängt an _mouse_on_plane und folgt je Bild.
	return true

## Darf am Vorrat überhaupt gerührt werden? Der reine ZUSTAND, ohne die Frage nach
## der Station - der ZWANG (siehe _sync_forced_exchange) braucht nur ihn.
func _pool_editable() -> bool:
	if run == null or _dice_editing_locked() or not _pool_standing:
		return false
	return _exchange_hidden == null  # ein Tausch fährt noch - er hat den Sitz

## Darf jetzt getauscht werden? Dasselbe Fenster wie das Umlegen im Tray: der
## Vorrat steht, die Runde ist noch nicht unterschrieben, und das Tray ist die
## lokale Bühne (oder die Freikamera). Hover und Dossier antworten überall.
func _fach_swap_live() -> bool:
	return _pool_editable() \
		and (_felt_pick_live(CameraRig.Mode.WORKSHOP) or _felt_pick_live(CameraRig.Mode.POOL))

func _handle_fach_drag_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed \
			and event.button_index == MOUSE_BUTTON_RIGHT:
		if fach_is_dragging:
			_snap_fach_ghost_home(fach_drag_ghost, fach_drag_home,
				ausgabefach.die_at(fach_drag_index))
			fach_drag_ghost = null
		_end_fach_drag()
		return
	if event is InputEventMouseMotion:
		# Erst der Weg macht die Geste - und nur, wo getauscht werden darf.
		if not fach_is_dragging and fach_drag_swaps \
				and event.position.distance_to(fach_drag_start_pos) > REORDER_DRAG_THRESHOLD:
			fach_is_dragging = true
			_begin_fach_drag()
		if fach_is_dragging:
			_update_fach_drag(event.position)
		return
	if event is InputEventMouseButton and not event.pressed \
			and event.button_index == MOUSE_BUTTON_LEFT:
		if fach_is_dragging:
			_finish_fach_drag(event.position)
			return
		# Nur getippt: die GLAS-ANSICHT geht ENG auf - der Vorrat versinkt, und auf dem
		# geschlossenen Glas steht die Frage, wohin der Neue soll.
		_end_fach_drag()
		_open_deck_glass(false)

## Der gegriffene Neuzugang verlässt die Schale: sein Körper wird eingezogen (ein
## Würfel wird nie zweimal gezeigt), ein freier Ghost folgt ab jetzt der Maus.
func _begin_fach_drag() -> void:
	var def := ausgabefach.die_at(fach_drag_index)
	if def == null:
		fach_is_dragging = false
		return
	# Der Platz wird JETZT gemerkt: gleich hält die Schale den Würfel zurück, und
	# dann steht sein Platz nicht mehr in ihrer Liste.
	fach_drag_home = _fach_spot(fach_drag_key)
	ausgabefach.set_hovered(0)
	ausgabefach.expect_arrival(def)  # sein Platz bleibt, sein Körper geht
	fach_drag_ghost = _spawn_deck_ghost(def)
	fach_drag_ghost.global_position = fach_drag_home + Vector3.UP * REORDER_LIFT_HEIGHT

## Der Weltpunkt eines liegenden Fach-Würfels (die Schale kennt ihn, wir fragen nur).
func _fach_spot(key: int) -> Vector3:
	for item in ausgabefach.items:
		if int(item["key"]) == key:
			return item["spot"]
	return ausgabefach.global_position

func _update_fach_drag(screen_pos: Vector2) -> void:
	if fach_drag_ghost == null:
		return
	var hit: Variant = _mouse_on_plane(screen_pos,
		pool_tray_view.global_position.y + _pool_rest() + REORDER_LIFT_HEIGHT)
	if hit != null:
		fach_drag_ghost.global_position = hit

## Loslassen: über einem belegten Pool-Sitz wird getauscht, sonst gleitet der
## Neuzugang zurück in die Schale.
func _finish_fach_drag(screen_pos: Vector2) -> void:
	var seat := _pool_tray_slot_at(screen_pos)
	var index := fach_drag_index
	var home := fach_drag_home
	var def := ausgabefach.die_at(index)
	var ghost := fach_drag_ghost
	fach_drag_ghost = null
	var swaps := fach_drag_swaps
	_end_fach_drag()
	if not swaps or seat < 0 or not _exchange_into_seat(index, seat, ghost):
		_snap_fach_ghost_home(ghost, home, def)

func _end_fach_drag() -> void:
	fach_drag_index = -1
	fach_drag_key = 0
	fach_is_dragging = false
	fach_drag_swaps = false

## Laufwechsel mitten in der Geste: der Ghost fällt, die Geste endet - gleiten
## würde er auf einen Platz, den es nicht mehr gibt.
func _drop_fach_drag_hard() -> void:
	if block_drag_row != -1:
		_end_block_drag()
	_drop_stage_body(fach_drag_ghost)
	fach_drag_ghost = null
	if fach_drag_index != -1:
		_end_fach_drag()
	_settle_exchange_hard()

## Kein gültiges Ziel: der Ghost gleitet sichtbar in seinen Fach-Platz zurück und
## übergibt dort HART an den Schalen-Körper - kein zweiter Auftritt. Ohne Ghost
## steht der Körper sofort wieder: ein zurückgehaltener Würfel darf nie liegen
## bleiben.
func _snap_fach_ghost_home(ghost: Node3D, home: Vector3, def: DieDefinition) -> void:
	var land := func() -> void:
		_drop_stage_body(ghost)
		if ausgabefach != null and is_instance_valid(ausgabefach):
			if def != null:
				ausgabefach.deliver(def)
			ausgabefach.settle()
	if ghost == null or not is_instance_valid(ghost):
		land.call()
		return
	var tween := create_tween()
	tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(ghost, "global_position", home, DECK_SHIFT_DURATION)
	tween.tween_callback(land)

# --- Der TAUSCH: Neuzugang auf einen Pool-Sitz gezogen ---------------------------
# Gebucht wird SOFORT (exchange_pending_die - Buchung vor dem Licht), erst danach
# fährt die Zeremonie: der ALTE Würfel sinkt in einer würfelgroßen Sektion unter
# seinem Sitz ein, der neue gleitet in den frei werdenden Platz. Kein Restwert -
# tauschen ist nie "Verkaufen light".

## true = gebucht und die Fahrt läuft. ghost ist der gezogene Körper; er wird
## Eigentum der Zeremonie.
func _exchange_into_seat(pending_index: int, seat: int, ghost: Node3D) -> bool:
	if run == null or pool_tray_view == null or seat < 0 \
			or seat >= pool_tray_view.slot_defs.size():
		return false
	var target: DieDefinition = pool_tray_view.slot_defs[seat]
	if target == null:
		return false
	var pool_index := run.owned_pool.find(target)
	if pool_index < 0:
		return false
	# Was versinkt, ist der ALTE Inhalt - nach become trägt die Instanz den neuen.
	var leaving := target.instantiate()
	var at := pool_tray_view.slot_global_position(seat)
	# Der Sitz gilt ab JETZT als leer, sonst zeigte der pool_changed-Abgleich den
	# neuen Würfel schon, während der alte noch fährt.
	_exchange_hidden = target
	if not run.exchange_pending_die(pending_index, pool_index):
		_exchange_hidden = null
		return false
	_refresh_dice_trays()
	_exchange_gen += 1
	var generation := _exchange_gen
	var launched := run
	_exchange_ghost = ghost
	if ghost != null and is_instance_valid(ghost):
		var glide := create_tween()
		glide.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		glide.tween_property(ghost, "global_position", at, DECK_SHIFT_DURATION)
	_sink_exchanged_die(leaving, seat, at, generation, launched)
	return true

## Der alte Würfel geht dort hinaus, wo er SCHWEBTE: eine würfelgroße Sektion
## öffnet unter seinem Sitz und zieht ihn ein (dieselbe Bahn wie der Schluck - im
## Laden fährt dort nichts). Fällt sie aus, steht der Tausch sofort.
func _sink_exchanged_die(def: DieDefinition, seat: int, at: Vector3,
		generation: int, launched: GameRun) -> void:
	var field := _bench_pool_field(seat)
	var body: Node3D = null
	var tween: Tween = null
	if not field.is_empty() and table_screen != null:
		body = _spawn_deck_ghost(def)
		body.global_position = at
		# Unter der Fläche spiegelt er nicht - sein Bild geisterte sonst darüber.
		ScreenReflection.set_reflective(body, false)
		var shaft := _swallow_shaft_for(0, field["at"], field["half"], _tray_shaft_depth(_pool_rest()))
		if shaft != null:
			tween = shaft.run_exit([body], [at], 0.0)
	_exchange_body = body
	if tween == null:
		_land_exchange(seat, generation, launched)
		return
	tween.finished.connect(func() -> void:
		_land_exchange(seat, generation, launched))

## Die Fahrt steht: der Sitz zeigt seinen neuen Inhalt, das Feld rastet ein.
func _land_exchange(seat: int, generation: int, launched: GameRun) -> void:
	if generation != _exchange_gen or run != launched:
		return  # ein Abbruch hat längst hart aufgeräumt
	_settle_exchange_hard()
	if pool_tray_view != null and seat >= 0 and seat < pool_tray_view.slot_roots.size():
		pool_tray_view.slot_emitter(seat).ripple()

## Der EINE harte Aufräum-Pfad des Tauschs: beide Körper fort, die Sektion bündig,
## der Sitz wieder sichtbar. Laufwechsel, Reset und die fertige Fahrt gehen hier
## durch - ein abgebrochener Tween schuldet nichts.
func _settle_exchange_hard() -> void:
	_exchange_gen += 1
	# Unsere Bahn ist die des SCHLUCKS - bündig gestellt wird sie nur, wenn dieser
	# Tausch sie wirklich gefahren hat.
	if _exchange_body != null and _swallow_shafts.size() > 0 \
			and _swallow_shafts[0] != null and is_instance_valid(_swallow_shafts[0]):
		_swallow_shafts[0].settle_hard()
	_drop_stage_body(_exchange_body)
	_exchange_body = null
	_drop_stage_body(_exchange_ghost)
	_exchange_ghost = null
	if _exchange_hidden == null:
		return
	_exchange_hidden = null
	_refresh_dice_trays()

# --- Der SCHWARZMARKT als Bauteil ------------------------------------------------
# Das Fenster meldet Teile und Zustand je Fach, der Körper (SecretShopBody) fährt die
# Schubfächer. Gebucht wird über GameRun; das Licht startet an der Gehäusefront.

## Baut den Körper aus den gemeldeten Teilen (Welt um die Stationsmitte) und hängt das
## INFO-DISPLAY in seinen eigenen Viewport.
func _setup_secret_body() -> void:
	var market := _secret_window()
	if market == null or table_screen == null:
		return
	if secret_body == null or not is_instance_valid(secret_body):
		secret_body = SecretShopBody.new()
		secret_body.name = "Schwarzmarkt"
		add_child(secret_body)
		secret_info = SecretShopInfoView.new()
		secret_info.name = "SchwarzmarktInfo"
		secret_body.mount_info(secret_info)
	var center := market.position + market.size * 0.5
	var ppw := table_screen.pixels_per_world()
	var parts := {}
	for key: String in SecretShopView.PARTS:
		var rect := table_screen.secret_part_px(key)
		parts[key] = Rect2((rect.position - center) / ppw, rect.size / ppw)
	var at := table_screen.pixel_to_world(center)
	secret_body.global_position = Vector3(at.x, 0.0, at.z)
	secret_body.setup(parts)
	if not market.offer_buying.is_connected(_on_secret_offer_buying):
		market.offer_buying.connect(_on_secret_offer_buying)
		market.charm_buying.connect(_claim_secret_charm_disk)
		market.projector_buying.connect(_claim_secret_projector)

## Je Bild der EINE Abgleich: Zustand je Fach samt Neuwurf-Taste, Hover und INFO-DISPLAY. Eine Maschine,
## die keiner sieht, spielt nicht - ungesehen (und nach einem Laufwechsel) wird hart gestellt.
func _sync_secret_body() -> void:
	var market := _secret_window()
	if secret_body == null or not is_instance_valid(secret_body) or market == null:
		return
	var shown := market.visible and run != null
	secret_body.visible = shown
	var bays: Array = []
	for i in SecretShopView.BAYS:
		var bay := market.bay_state(i)
		var item: Variant = bay.get("item")
		bay["key"] = "%s:%d" % [String(bay["kind"]),
			(item as Object).get_instance_id() if item is Object else 0]
		bay["reroll"] = market.reroll_state(i)
		bays.append(bay)
	var hard := _secret_hard or not shown or not _table_operable()
	_secret_hard = false
	if shown and run.secret_rerolls != _secret_rolls_seen and not hard:
		_sfx(&"shop_flip")
	_secret_rolls_seen = run.secret_rerolls if run != null else 0
	secret_body.seat(bays, hard)
	var hovered := _secret_bay_under_pointer(market) if shown else -1
	secret_body.set_hovered(hovered)
	_sync_secret_info(market, hovered if shown else -2)

## Das INFO-DISPLAY: der Zeiger darf vom Fach hinauf zum Display wandern, ohne daß die
## Auskunft fällt - über dem Display hält sie, sonst verweilt sie SECRET_INFO_LINGER.
## Über dem Netz eines Würfels spricht die überfahrene Seite. -2 = harter Abbau.
func _sync_secret_info(market: SecretShopView, hovered: int) -> void:
	if secret_info == null:
		return
	var now := Time.get_ticks_msec() / 1000.0
	var info_px := _secret_info_pixel() if hovered > -2 else Vector2(-1, -1)
	if hovered >= 0:
		_secret_info_bay = hovered
		_secret_info_until = now + SECRET_INFO_LINGER
	elif hovered == -2:
		_secret_info_bay = -1
	elif info_px.x >= 0.0 and _secret_info_bay >= 0:
		_secret_info_until = now + SECRET_INFO_LINGER
	elif now >= _secret_info_until:
		_secret_info_bay = -1
	var data := market.bay_info(_secret_info_bay) if _secret_info_bay >= 0 else {}
	var face := secret_info.face_at(info_px) if info_px.x >= 0.0 and hovered < 0 else -1
	secret_info.show_info(data, face)

## Das Pixel des INFO-DISPLAYS unter dem Zeiger ((-1, -1) = daneben).
func _secret_info_pixel() -> Vector2:
	var camera := get_viewport().get_camera_3d()
	if camera == null or not _table_operable() or secret_body == null 			or not is_instance_valid(secret_body):
		return Vector2(-1, -1)
	var mouse := get_viewport().get_mouse_position()
	return secret_body.info_pixel(camera.project_ray_origin(mouse),
		camera.project_ray_normal(mouse))

## Das offene Fach unter dem Zeiger (-1 = keins). Hover antwortet überall, wo es zu sehen ist.
func _secret_bay_under_pointer(market: SecretShopView) -> int:
	if not _table_operable():
		return -1
	var pixel := _screen_pixel(get_viewport().get_mouse_position())
	if pixel.x < 0.0:
		return -1
	return market.bay_at(pixel - market.position)

## Gleich wird Fach index gebucht: das Licht seiner Ware startet an der Gehäusefront darüber.
func _on_secret_offer_buying(index: int) -> void:
	_secret_buying = index
	_secret_depart_px = table_screen.world_to_pixel(secret_body.front_point(index)) \
		if secret_body != null and is_instance_valid(secret_body) else Vector2(-1, -1)

## Der Startpunkt des Lichts einer eben gekauften Ware (Display-Pixel), danach verbraucht.
func _secret_take_depart() -> Vector2:
	var depart := _secret_depart_px
	_secret_depart_px = Vector2(-1, -1)
	if depart.x < 0.0:
		var market := _secret_window()
		depart = market.position + market.size * 0.5 if market != null \
			else table_screen.hub.position
	return depart

## Ein Schwarzmarkt-Charm wird gleich gebucht: seine Diskette verläßt das Fach und wird die
## ankommende der Reihe; das leere Fach fährt danach ein.
func _claim_secret_charm_disk() -> void:
	if secret_body == null or not is_instance_valid(secret_body) or _secret_buying < 0:
		return
	var disk := secret_body.release_ware(_secret_buying) as CharmDiskView
	if disk != null:
		_incoming_charm_disks[disk.charm] = disk

## Der gekaufte Projektor verläßt sein Fach und fliegt an seinen Port (_on_projectors_changed).
func _claim_secret_projector() -> void:
	if secret_body == null or not is_instance_valid(secret_body) or _secret_buying < 0:
		return
	var body := secret_body.release_ware(_secret_buying) as CharmReaderView
	if body == null:
		return
	_drop_flying_projector()
	_flying_projector = body

## Der gekaufte Seelenwürfel: das Fach fährt mit ihm ein, dann reist er als Licht ins
## AUSGABEFACH. Gebucht hat buy_secret_offer längst (stash_die).
func _on_secret_die_purchased(def: DieDefinition) -> void:
	_sfx(&"shop_buy")
	if table_screen == null or run == null or def == null \
			or ausgabefach == null or not is_instance_valid(ausgabefach):
		return
	var launched := run
	ausgabefach.expect_arrival(def)
	var depart := _secret_take_depart()
	await get_tree().create_timer(SecretShopBody.close_time()).timeout
	if run != launched or table_screen == null or not is_instance_valid(ausgabefach):
		return
	var rect := _fach_rect_px()
	var target := rect.get_center() if rect.size.x > 0.0 else depart
	var travel := table_screen.secret_delivery_comet(depart, target, SLOT_DIE_COLOR, true)
	if travel > 0.0:
		await get_tree().create_timer(travel).timeout
	if run != launched or not is_instance_valid(ausgabefach):
		return
	ausgabefach.deliver(def)

## Gekaufte Karte: das Fach fährt mit ihr ein, dann fährt ein Komet die Schwarzmarkt-Ader in
## den Hub und landet auf ihrem Magazin-Platz. Gebucht hat buy_secret_offer längst.
func _on_secret_goods_purchased(uids: Array[int]) -> void:
	_sfx(&"shop_buy")
	var workshop: WorkshopView = table_screen.workshop_window if table_screen != null else null
	if workshop == null or not is_instance_valid(workshop) or run == null or uids.is_empty():
		return
	var launched := run
	# JEDE Karte wird vor dem ersten Bild angemeldet - sonst stellte der Abgleich
	# die späteren der Salve schon auf.
	for uid in uids:
		workshop.expect_pack_delivery(uid)
	var depart := _secret_take_depart()
	await get_tree().create_timer(SecretShopBody.close_time()).timeout
	for i in uids.size():
		if run != launched or table_screen == null or not is_instance_valid(workshop):
			return
		var uid := uids[i]
		var pack := run.pack_by_uid(uid)
		if pack == null:
			continue
		var tint := PackDrawerView.pack_tint(pack)
		var travel := table_screen.secret_delivery_comet(
			depart, _pack_arrival_px(workshop, uid), tint)
		get_tree().create_timer(maxf(travel, 0.05)).timeout.connect(func() -> void:
			if run == launched:
				_land_pack_in_magazine(workshop, uid, tint))
		if i < uids.size() - 1:
			await get_tree().create_timer(STAMP_METEOR_GAP).timeout

## Die Magazin-Kassetten: je Paket (uid) EIN Körper, LIEGEND in der Spalte seiner
## SORTE - Netz nach oben, lesbar ohne Hover. Wer schon liegt, bleibt derselbe
## Körper; ein neuer Platz in derselben Spalte ist ein GLEITEN, ein Spaltenwechsel ein
## Umzug ins andere Fach.
func _sync_shelf_cells(workshop: WorkshopView) -> void:
	var entries := workshop.drawer_entries()
	var reserved := workshop.press_slot_uids()
	var wanted: Dictionary = {}
	for entry in entries:
		var uid := int(entry.get("uid", 0))
		# Was noch als Licht fliegt oder heimkehrt, hat keinen Körper im Fach.
		if uid <= 0 or bool(entry.get("withheld", false)) or _cell_returns.has(uid):
			continue
		wanted[uid] = entry.get("pack")
	for uid: int in shelf_cells.keys():
		# Reservierte nicht abräumen: ihre Körper übernimmt der Schlitz-Abgleich.
		if not wanted.has(uid) and not reserved.has(uid):
			_free_data_cell(shelf_cells[uid])
			shelf_cells.erase(uid)
	var fresh := 0
	# Rollt gerade eine Spalte, gehören die Karten IHR: sie hängen an ihrem Fach und
	# reisen mit. Der Sitz-Schreiber gleicht nach dem Einrasten ab.
	var riding := shelf_stack != null and is_instance_valid(shelf_stack) \
		and shelf_stack.riding()
	for entry in entries:
		var uid := int(entry.get("uid", 0))
		if not wanted.has(uid):
			continue
		var pack: Pack = wanted[uid]
		var line := workshop.shelf_column_of(uid)
		var target := _shelf_seat(workshop, uid, line)
		var cell: DataCellView = shelf_cells.get(uid)
		# Das PRÄGENETZ einer Karte stand bisher ab ihrer Geburt fest; seit der
		# VERDICHTUNG (2026-10-26) ändert es sich im Magazin. DataCellView.setup ist
		# der EINE Eingang und BAUT den Körper - ein zweiter Aufruf hinge einen
		# zweiten Leib an -, also wird sie neu gebaut statt umgeschrieben.
		if cell != null and is_instance_valid(cell) and cell.stamp_net != pack.stamp_net:
			_free_data_cell(cell)
			shelf_cells.erase(uid)
			cell = null
		if cell == null or not is_instance_valid(cell):
			cell = _spawn_data_cell(Pack.shelf_of(pack), pack.tier, target, pack.stamp_net,
				pack.is_compressed())
			cell.set_body_scale(workshop.shelf_cell_scale())
			shelf_cells[uid] = cell
			_show_shelf_cell(cell, uid, line, target, fresh)
			fresh += 1
		elif not cell.visible:
			_show_shelf_cell(cell, uid, line, target, fresh)
			fresh += 1
		elif cell.busy():
			pass  # sie gleitet oder richtet sich gerade - nicht dazwischenfunken
		elif riding:
			pass  # der KREISLAUF trägt sie; ein Gleiten daneben führe sie doppelt
		elif _shelf_seated(cell, line, target):
			pass  # sie liegt schon dort - der Abgleich schreibt nichts um
		elif shelf_stack != null and cell.get_parent() == shelf_stack.fach(line):
			cell.glide_to(target, DATA_CELL_SLIDE_TIME)  # dieselbe Reihe, neuer Platz
		else:
			_lay_shelf_hard(cell, line, target)  # ein Spaltenwechsel zieht um
		# Die ×n-Marke heißt jetzt BÜNDEL: mehrere Stücke in EINER Karte.
		cell.set_count(maxi(pack.count, 1))
		cell.set_dimmed(workshop.shelf_locked())
		# Der Körper wächst mit seinem Platz - reine Anzeige, der Anker bleibt
		# derselbe Glaspunkt.
		cell.set_body_scale(workshop.shelf_cell_scale())
		# Der GRIFF zieht die liegende Akte aus der Grube bis über die Tischkante;
		# den Hub setzt der Wirt, ein Rückkehrer bekommt ihn in _finish_cell_return.
		cell.hover_lift = ShelfStackView.hover_lift(workshop.shelf_cell_scale())

## Liegt die Kassette im FENSTER ihrer Spalte (nicht hinausgerollt)?
func _shelf_in_window(uid: int) -> bool:
	var workshop: WorkshopView = table_screen.workshop_window if table_screen != null else null
	return workshop != null and is_instance_valid(workshop) and workshop.shelf_in_window(uid)

## Der PLATZ einer Kassette in der Welt: ihr Platz in ihrer Spalte (Display-Pixel des
## Fensters) auf der Höhe der Spalte - die gehört dem Magazin.
func _shelf_seat(workshop: WorkshopView, uid: int, line: int) -> Vector3:
	var at := _data_cell_seat(workshop.pack_seat_px(uid))
	if shelf_stack != null and is_instance_valid(shelf_stack):
		at.y = shelf_stack.card_seat(line)
	return at

func _shelf_seated(cell: DataCellView, line: int, target: Vector3) -> bool:
	if shelf_stack == null or not is_instance_valid(shelf_stack):
		return cell.glass_position().distance_to(target) <= 0.01
	return shelf_stack.seated(cell, line, target)

## Der EINE harte Schreiber einer Kassette in ihrem MAGAZIN: sie LIEGT flach auf der
## Trittfläche ihrer Spalte und ist KIND ihres Faches - ein Zug trägt sie mit.
func _lay_shelf_hard(cell: DataCellView, line: int, target: Vector3) -> void:
	cell.badge_on_face = true  # liegend liegt die x-n-Marke AUF der Karte
	cell.lie_on_glass(target)
	if shelf_stack != null and is_instance_valid(shelf_stack):
		shelf_stack.host_card(cell, line)

## Eine Kassette tritt in ihrem Fach an: GELIEFERT steigt sie aus ihrer Spalte (und
## lodert oben selbst), sonst wächst sie an Ort und Stelle - ein Neuaufbau des
## Fensters ist keine Lieferung. Hinausgerollt spielt gar nichts: eine Maschine, die
## keiner sieht, hat nicht gespielt.
func _show_shelf_cell(cell: DataCellView, uid: int, line: int, target: Vector3,
		fresh: int) -> void:
	var delivered := _rising_packs.erase(uid)
	if delivered:
		_pending_cell_pops.erase(uid)  # das Steigen bringt seinen Ausbruch mit
	if not _shelf_in_window(uid) or not delivered:
		_lay_shelf_hard(cell, line, target)
		if not delivered:
			cell.materialize(float(fresh) * DATA_CELL_STAGGER)
		return
	# Die Ankunft auf einer LIEGENDEN Reihe: erst der Wirt, dann der Weg - sie steigt
	# aus ihrer Spalte heraus.
	cell.badge_on_face = true
	if shelf_stack != null and is_instance_valid(shelf_stack):
		shelf_stack.host_card(cell, line)
	cell.rise_through_glass(target, float(fresh) * DATA_CELL_STAGGER,
		DataCellView.RISE_TIME, ShelfStackView.RISE_DEPTH)

## DIE WALZE: je belegter Scheibe eine Zelle (Index = Scheibe, leer = null), LIEGEND auf ihr - die Fläche mit dem
## Prägenetz nach oben. Eine frisch gelegte ist der KÖRPER ihres Magazin-Platzes; er
## fliegt im TRAGE-BOGEN herüber, gebucht war die Vormerkung längst.
func _sync_socket_cells(workshop: WorkshopView) -> void:
	var uids := workshop.slice_uids()  # je Scheibe, 0 = leer
	var scale := PackDrawerView.CASSETTE_SCALE  # EINE Kartengröße, überall
	# Gegriffen wird nach UID, nicht nach Platz: ein UMSORTIEREN verrückt die
	# Indizes, aber es sind dieselben Körper - sie FAHREN um, sie entstehen nicht neu.
	var standing: Dictionary = {}
	for i in socket_cells.size():
		var held: DataCellView = socket_cells[i]
		var was: int = socket_uids[i] if i < socket_uids.size() else 0
		if held != null and is_instance_valid(held) and was > 0 and uids.has(was) \
				and not standing.has(was):
			standing[was] = held
		else:
			_free_data_cell(held)
	socket_cells.clear()
	socket_uids.clear()
	socket_cells.resize(uids.size())
	socket_uids.resize(uids.size())
	socket_uids.fill(0)
	for i in uids.size():
		var uid := uids[i]
		if uid <= 0:
			continue  # die Scheibe ist leer
		var target := _drum_seat(i)
		var cell: DataCellView = standing.get(uid)
		if cell != null and is_instance_valid(cell):
			socket_cells[i] = cell
			socket_uids[i] = uid
			# Nicht shelf_locked: während der Übertragung WERDEN diese Karten gelesen,
			# sie liegen hell da, bis das Licht sie verbraucht.
			cell.set_dimmed(workshop.editing_locked)
			cell.set_body_scale(scale)
			_arm_drum_hover(cell)
			if cell.busy() or workshop.burning():
				continue  # die Zeremonie fährt sie selbst - der Abgleich rührt sie nicht
			if cell.glass_position().distance_to(target) > 0.01:
				cell.glide_to(target, DATA_CELL_SLIDE_TIME)  # das Umlegen FÄHRT
			else:
				_lay_cell_hard(cell, target)
			continue
		if workshop.burning():
			continue  # während der Fahrt entsteht keine Karte neu - sie werden gelesen
		# Der Magazin-Körper dieses Pakets wird ÜBERNOMMEN, nie verdoppelt.
		cell = shelf_cells.get(uid)
		if cell != null and is_instance_valid(cell):
			shelf_cells.erase(uid)
		else:
			var slotted: Pack = run.pack_by_uid(uid) if run != null else null
			var home := _shelf_seat(workshop, uid, workshop.shelf_column_of(uid))
			cell = _spawn_data_cell(Pack.shelf_of(slotted) if slotted != null else "",
				slotted.tier if slotted != null else 0,
				home, slotted.stamp_net if slotted != null else [],
				slotted != null and slotted.is_compressed())
			cell.set_body_scale(PackDrawerView.CASSETTE_SCALE)  # das Magazin-Maß
			cell.badge_on_face = true
			cell.lie_on_glass(home)  # sie startet LIEGEND in der Grube, nicht auf dem Glas
		cell.set_dimmed(workshop.shelf_locked())
		_arm_drum_hover(cell)
		socket_cells[i] = cell
		socket_uids[i] = uid
		_carry_data_cell(cell, target)  # nicht erwartet: der Körper folgt der Buchung

## Auf der Walze hebt der Griff die Karte nur ein Stück an - sie liegt schon oben.
func _arm_drum_hover(cell: DataCellView) -> void:
	cell.hover_lift = DRUM_HOVER_LIFT

## Ein Paket ist aus seinem Schlitz zurück ins Magazin gegangen: seine Zelle
## fliegt heim auf ihren Platz und WIRD dort wieder die Magazin-Kassette.
func _on_pack_unslotted(slot_index: int, uid: int) -> void:
	if slot_index < 0 or slot_index >= socket_cells.size():
		return
	var cell: DataCellView = socket_cells[slot_index]
	socket_cells[slot_index] = null  # die Scheibe bleibt leer, niemand rückt nach
	if slot_index < socket_uids.size():
		socket_uids[slot_index] = 0
	if cell == null or not is_instance_valid(cell) or uid <= 0:
		_free_data_cell(cell)
		return
	_cell_returns[uid] = cell
	_return_data_cell(cell, uid)  # nicht erwartet

## Ein Liefer-Licht ist eingeschlagen: die Kassette dieses Pakets lodert auf.
## Steht ihr Körper gerade nicht (Presse, Paket-Wahl), wartet der Pluster - wie
## der des Fensters auf sein Fach.
func _on_pack_landed(uid: int) -> void:
	var cell: DataCellView = shelf_cells.get(uid)
	# Sichtbar heißt HIER: im Baum sichtbar - eine Karte, die noch nicht steht, lodert
	# nicht.
	if cell == null or not is_instance_valid(cell) or not cell.is_visible_in_tree():
		if not _pending_cell_pops.has(uid):
			_pending_cell_pops.append(uid)
		return
	cell.flare()

func _flush_cell_pops() -> void:
	if _pending_cell_pops.is_empty():
		return
	var waiting := _pending_cell_pops.duplicate()
	_pending_cell_pops.clear()
	for uid in waiting:
		_on_pack_landed(int(uid))

## Standplatz einer Zelle über einem Display-Pixel: OHNE Hub. Die Kassette hebt
## ihren Körper selbst auf halbe Dicke, ihr Ursprung liegt also schon auf dem
## Glas - und damit projiziert sie unter jeder Kamera auf genau diesen Punkt.
func _data_cell_seat(px: Vector2) -> Vector3:
	return _bench_hover_target(px, 0.0)

## Der Platz der Karte auf Scheibe index: der Boden ihrer Mulde (ZERO = die Walze
## steht nicht).
func _drum_seat(index: int) -> Vector3:
	if drum == null or not is_instance_valid(drum):
		return Vector3.ZERO
	return drum.seat_point(index)

## Der EINE harte Schreiber einer Karte in ihrem FACH: sie LIEGT dort auf der
## Trittfläche, die große Fläche mit dem Prägenetz nach oben.
func _lay_cell_hard(cell: DataCellView, at: Vector3) -> void:
	cell.set_body_scale(PackDrawerView.CASSETTE_SCALE)
	cell.badge_on_face = true  # liegend liegt die x-n-Marke AUF der Karte
	cell.lie_on_glass(at)
	cell.set_socketed(true)  # die Kopfkante brennt: sie ist Teil der Rechnung

func _spawn_data_cell(sort: String, tier: int, at: Vector3,
		net: Array = [], blank := false) -> DataCellView:
	var cell := DataCellView.new()
	cell.name = "DataCell"
	add_child(cell)
	cell.setup(sort, tier, net, blank)
	# Dieselbe Vierteldrehung wie ein Tray-Würfel: erst damit steht das Siegel
	# aufrecht im Bild (Bildschirm-oben = Welt+X).
	cell.rotation.y = -PI / 2.0
	cell.global_position = at
	return cell

## DER TRAGE-BOGEN aus dem Magazin auf die WALZE: ein Spieler-Zug, also ÜBER dem
## Tisch. Sie LIEGT dabei schon und verlässt ihr Fach - ein Bogen unter einem
## rollenden Fach wäre kein Bogen.
func _carry_data_cell(cell: DataCellView, target: Vector3) -> void:
	var launched := run
	cell.set_hovered(false)
	ShelfStackView.rehost(cell, self)  # sie gehört nicht mehr ihrer Spalte
	_carrying[cell] = {"to": target, "seat": CARRY_SEAT_SOCKET, "uid": 0}
	# Der Bogen startet, wo sie LIEGT - nicht auf ihrem Glaspunkt über dem Loch.
	cell.lie_on_glass(cell.global_position)
	cell.arc_to(target, CARRY_TIME, CARRY_PEAK)
	_sfx(&"card_lift")
	await get_tree().create_timer(CARRY_TIME).timeout
	if run != launched or not _still_carrying(cell):
		return
	_lay_cell_hard(cell, target)
	_carrying.erase(cell)
	cell.flare()

## Fliegt DIESER Körper noch unseren Bogen? Ein Aufräum-Pfad hat ihn sonst längst
## hart gesetzt oder freigegeben.
func _still_carrying(cell: DataCellView) -> bool:
	return cell != null and is_instance_valid(cell) and _carrying.has(cell)

## Der EINE harte Aufräum-Pfad der Trage-Bögen: jede fliegende Kassette steht hart
## auf ihrem Ziel (Endzustand zuerst - sie schuldet nichts). Eine zweite Fahrt, ein
## Laufwechsel und jeder Abbruch gehen hier durch.
func _settle_carries() -> void:
	if _carrying.is_empty():
		return
	var riding := _carrying.duplicate()
	_carrying.clear()
	for cell: DataCellView in riding:
		if cell == null or not is_instance_valid(cell):
			continue
		var ride: Dictionary = riding[cell]
		var target: Vector3 = ride.get("to", cell.glass_position())
		if String(ride.get("seat", "")) == CARRY_SEAT_PIT:
			_lay_shelf_hard(cell, int(ride.get("column", 0)), target)
		else:
			_lay_cell_hard(cell, target)

## DER TRAGE-BOGEN zurück ins Magazin: sie fliegt LIEGEND über den Tisch heim in
## ihre Spalte. Ist ihr Platz hinausgerollt, fährt gar nichts: sie liegt dort einfach
## wieder, weggesteckt. Der Anker wird erst NACH dem Neuaufbau
## geholt: das Fach hat sich eben neu gelegt.
func _return_data_cell(cell: DataCellView, uid: int) -> void:
	var launched := run
	await get_tree().process_frame
	var workshop: WorkshopView = table_screen.workshop_window if table_screen != null else null
	if run != launched or cell == null or not is_instance_valid(cell):
		return
	if workshop == null or not is_instance_valid(workshop):
		_finish_cell_return(cell, uid, false)
		return
	cell.set_hovered(false)
	cell.set_socketed(false)
	var line := workshop.shelf_column_of(uid)
	var target := _shelf_seat(workshop, uid, line)
	var landed := run != null and run.pack_by_uid(uid) != null
	if not workshop.shelf_in_window(uid):
		_lay_shelf_hard(cell, line, target)  # hinausgerollt spielt nichts
		_finish_cell_return(cell, uid, landed)
		return
	_carrying[cell] = {"to": target, "seat": CARRY_SEAT_PIT, "uid": uid, "column": line}
	cell.arc_to(target, CARRY_TIME, CARRY_PEAK)
	await get_tree().create_timer(CARRY_TIME).timeout
	if run != launched or not _still_carrying(cell):
		return
	_carrying.erase(cell)
	_lay_shelf_hard(cell, line, target)
	_sfx(&"card_drop")
	_finish_cell_return(cell, uid, run != null and run.pack_by_uid(uid) != null)

## Angekommen: der Rückläufer WIRD wieder die Magazin-Kassette seines Pakets -
## kein zweiter Körper, kein Abgang. Liegt das Paket nicht mehr (Laufwechsel,
## Wett-Einsatz), fällt die Zelle weg; der nächste Abgleich bestätigt den Rest.
func _finish_cell_return(cell: DataCellView, uid: int, adopt: bool) -> void:
	_cell_returns.erase(uid)
	if not adopt or cell == null or not is_instance_valid(cell):
		_free_data_cell(cell)
		return
	var standing: DataCellView = shelf_cells.get(uid)
	if standing != null and is_instance_valid(standing) and standing != cell:
		_free_data_cell(standing)  # sollte nie stehen - der Abgleich meidet Rückkehrer
	shelf_cells[uid] = cell
	# Sie ist wieder Magazin-Kassette: der GRIFF zieht sie liegend aus der Grube.
	cell.hover_lift = ShelfStackView.hover_lift(PackDrawerView.CASSETTE_SCALE)
	if cell.visible:
		cell.flare()

## Laufwechsel: alle Körper fallen weg, auch die noch unterwegs sind. Es ist der
## EINZIGE Abgang - das Magazin liegt in der Schürze und tritt für keinen Ablauf
## mehr ab.
func _drop_data_cells() -> void:
	_settle_transfer()  # eine Zeremonie des alten Laufs schuldet nichts mehr
	for uid: int in shelf_cells:
		_free_data_cell(shelf_cells[uid])
	shelf_cells.clear()
	for cell in socket_cells:
		_free_data_cell(cell)
	socket_cells.clear()
	socket_uids.clear()
	for uid: int in _cell_returns:
		_free_data_cell(_cell_returns[uid])
	_cell_returns.clear()
	_pending_cell_pops.clear()
	_drop_drum()  # die Walze des alten Laufs steht nirgends mehr
	_rising_packs.clear()  # eine Fahrt des alten Laufs endet nirgends mehr
	# Jede Spalte springt hart auf ihren ersten Platz - ein neuer Lauf beginnt vorn.
	var workshop: WorkshopView = table_screen.workshop_window if table_screen != null else null
	if workshop != null and is_instance_valid(workshop):
		workshop.reset_shelf_scroll()
	if shelf_stack != null and is_instance_valid(shelf_stack):
		shelf_stack.settle_scroll_hard()
		shelf_stack.set_highlight(-1)
	_hovered_pack_uid = 0
	_hovered_step = -1
	_carrying.clear()  # kein Trage-Bogen überlebt den Laufwechsel

func _free_data_cell(cell: DataCellView) -> void:
	if cell == null or not is_instance_valid(cell):
		return
	_carrying.erase(cell)  # der Bogen gehört einem Körper, den es nicht mehr gibt
	# Eine Magazin-Karte hängt an ihrem TABLETT, nicht an scene_root - sie geht dort
	# fort, wo sie steht.
	if cell.get_parent() != null:
		cell.get_parent().remove_child(cell)
	cell.queue_free()

## Fußabdruck einer STEHENDEN Datenzelle in Display-Pixeln: die GRIFF-Zelle, an der
## Reihe und Magazin teilen. Seit der Welle P steht sie HOCHKANT (Fläche nach
## Bild-links), also Grifftiefe breit × Kartenbreite tief; seit dem Kappen-Tod ist
## GRIP_DEPTH nur noch ein Maß, kein Körper - die Teilung bleibt dieselbe. Danach
## sind die Magazin-Plätze und die Schacht-Münder geschnitten.
func _data_cell_apparent_px() -> Vector2:
	if table_screen == null:
		return Vector2.ZERO
	var origin := table_screen.world_to_pixel(Vector3.ZERO)
	var wide := absf(table_screen.world_to_pixel(
		Vector3(0.0, 0.0, DataCellView.GRIP_DEPTH)).x - origin.x)
	var deep := absf(table_screen.world_to_pixel(
		Vector3(DataCellView.WIDTH, 0.0, 0.0)).y - origin.y)
	return Vector2(wide, deep)

## Fußabdruck einer LIEGENDEN Datenzelle in Display-Pixeln: die große Kartenfläche
## nach oben. QUER liegt ihre LANGSEITE waagerecht im Bild, ihre Breite nach vorn.
## Danach sind die Stellplätze der LÄDEN geschnitten - dort liegt die Ware.
func _data_cell_lying_px() -> Vector2:
	if table_screen == null:
		return Vector2.ZERO
	var origin := table_screen.world_to_pixel(Vector3.ZERO)
	var wide := absf(table_screen.world_to_pixel(
		Vector3(0.0, 0.0, DataCellView.HEIGHT)).x - origin.x)
	var deep := absf(table_screen.world_to_pixel(
		Vector3(DataCellView.WIDTH, 0.0, 0.0)).y - origin.y)
	return Vector2(wide, deep)

## Der Bühnen-Würfel unter dem Bildschirmpunkt (null = keiner). Sein Projektor ist
## Anzeige, kein Griff - ein Klick auf ihn bleibt folgenlos.
func _bench_stage_under(screen_pos: Vector2) -> FloatingDie:
	var camera := get_viewport().get_camera_3d()
	if camera == null or bench_stage == null or not is_instance_valid(bench_stage) \
			or not bench_stage.visible:
		return null
	return bench_stage if bench_stage.under(camera, screen_pos) else null

## --- Die PAKET-AUSWAHL auf der ÖFFNUNGS-FLÄCHE ---------------------------------------
## Gekauft ist geöffnet (GameRun): Optionen und Wahlen stehen fest, die Hülle fliegt
## aus ihrem Laden-Platz auf die Öffnungs-Fläche, die Kamera rahmt sie (ein temporärer
## Rahmen wie das Raster; beim Würfel-Paket samt Vorrat), und die Ansicht ist MODAL -
## beim Würfel-Paket antworten außer ihr nur die Vorrats-Würfel und der Podest-Würfel.
## Der Laden bleibt unberührt. Jeder Abbruch läuft durch _settle_pack_openings - ein offenes Paket bleibt
## in GameRun stehen und öffnet beim nächsten Hinsehen neu.

const PACK_DROP_HEIGHT := 9.0
const PACK_HULL_REST := 3.2
const PACK_HULL_FALL := 0.35
const PACK_OPTION_FALL := 0.5
const PACK_OPTION_STAGGER := 0.07
const PACK_OPTION_PEAK := 1.6
const PACK_DIE_BOUNCE := 0.35
## Eine gewählte Option hebt sich so weit.
const PACK_PICK_LIFT := 0.45
const PACK_PICK_SPEED := 4.0
## Der Platz eines Würfels in Würfelkanten - er will getroffen werden.
const PACK_DIE_SLOT := 2.1
const PACK_LEAVE_TIME := 0.4
## Der Würfel liegt versenkt in seiner Mulde: Mitte so hoch über dem Tisch (negativ).
const PACK_DIE_REST := (DieBuilder.HALF_EXTENT * DiceTrayView.DIE_SCALE
	- AuslageBody.SEAT_SINK + AuslageBody.SEAT_BED + 0.01)
## Der Trage-Bogen einer gekauften Hülle aus ihrem Laden-Platz; der Saum ihrer Sektion.
const PACK_CASE_FLIGHT := 0.85
const PACK_CASE_PEAK := 4.0
const PACK_CASE_SEAM := 0.15
## Das AUFPLATZEN der Schale über der Aufstellung: Höhe, Blähen, Splitter, Blitz, Glutkern
## (Spannen in Würfelkanten).
const PACK_BURST_HEIGHT := 4.0
const PACK_BURST_SWELL := 0.18
const PACK_BURST_SHAKE := 0.08
const PACK_BURST_SWELL_TIME := 0.24
const PACK_BURST_SHARDS := 21
const PACK_BURST_SPAN := 3.0
const PACK_BURST_SPEED := 7.0
const PACK_BURST_GRAVITY := 22.0
const PACK_BURST_FLASH_TIME := 0.32
const PACK_BURST_CORE := 0.35
## Die Würfel fallen als Wegwerf-Körper mit der Physik der Grube, auf einer eigenen Ebene -
## der Rundenwurf (Ebene 2) sieht sie nicht, und sie sehen ihn nicht. Sie streuen zu
## ihrem Platz hin (PACK_SPILL_REACH des Wegs) mit kleinem Hub.
const PACK_LAUNCH_LAYER := 1 << 9
const PACK_LAUNCH_SPIN := 14.0
const PACK_LAUNCH_BOUNCE := 0.35
const PACK_SPILL_UP := 2.0
const PACK_SPILL_REACH := 0.7
## Die LANDEFLÄCHE der Wegwerf-Würfel: unsichtbarer Boden (Oberkante = Boden der
## Vertiefung) und Wände ringsum um die Aufstellung samt Saum (Würfelkanten), allein auf
## PACK_LAUNCH_LAYER.
const PACK_GROUND_THICK := 1.0
const PACK_GROUND_WALL := 6.0
const PACK_GROUND_WALL_THICK := 0.6
const PACK_GROUND_SEAM := 0.5
## Zur Ruhe: liegt alles still oder ist die Höchstzeit um, friert alles hart ein.
const PACK_SETTLE_MAX := 2.4
const PACK_SETTLE_SPEED := 0.2
## Alle heben sich ZUGLEICH und gleiten auf ihre Plätze.
const PACK_LINEUP_TIME := 0.75
const PACK_LINEUP_LIFT := 1.8
const PACK_DIE_STAGGER := 0.12

## Die Kamera rahmt die Öffnungs-Fläche mit diesem Saum.
const PACK_OPENING_MARGIN := 1.06
const PACK_DICE_FRAME_MARGIN := 1.03
## Die Oberkante jedes Öffnungs-Rahmens hebt sich um die Höhe der Vorrats-Würfel (Welt) -
## der Rahmen steht oben bündig, über der Werkstatt bleibt kein Tisch.
const PACK_FRAME_RISE := 2.1
## Luft über der oberen Würfelreihe des Vorrats (Welt, quer zur Tischkante).
const PACK_FRAME_HEAD_AIR := 1.2
## Saum am Vorrat (Würfelkanten): schwebende Würfel lesen weiter außen.
const PACK_DICE_FRAME_POOL_SEAM := 1.5
## Karten-Paket: Fläche ∪ Magazin, und die Gewählten tragen sich im Bogen auf ihren Platz.
const PACK_CARD_FRAME_MARGIN := 1.03
const PACK_CARD_CARRY_TIME := 0.6
const PACK_CARD_CARRY_PEAK := 1.4
const PACK_CARD_CARRY_STAGGER := 0.08
## ZUORDNEN: eine eingesetzte Option schwebt so hoch über ihrem Vorrats-Würfel, und
## der alte darunter trägt rotes Licht und dunkelt ab („wird ersetzt“).
const ASSIGN_HOVER := DieBuilder.HALF_EXTENT * DiceTrayView.DIE_SCALE * 2.8
const ASSIGN_SPEED := 18.0
const ASSIGN_DOOMED_RIM := Color(1.6, 0.18, 0.12)
const ASSIGN_DOOMED_BODY := Color(0.42, 0.3, 0.3)
## Die Buchungs-Zeremonie: der alte sinkt sofort, der neue setzt sich kurz danach.
const ASSIGN_SEAT_DELAY := 0.18
const ASSIGN_SEAT_TIME := 0.5
const ASSIGN_SEAT_PEAK := 1.2
var pack_choice_view: PackChoiceView
## Die Auswahl, die gerade auf der Fläche steht (null = keine).
var _choice: PackChoice = null
## Bestätigt: die Körper räumen ab, modal ist nichts mehr.
var _choice_leaving := false
var _choice_gen := 0
## Die Kamera-Lage vor der Öffnung; nach dem Einsetzen kehrt sie dorthin zurück.
var _choice_home: Dictionary = {}
var _choice_hull: CardPackView = null
var _opening_rect := Rect2()
## Je Option ihr Körper (Würfel-Geist oder DataCellView), index-treu, und ihr Platz.
var _choice_bodies: Array[Node3D] = []
var _choice_rest: Array[Vector3] = []
var _choice_landed := false
## Die gekaufte Hülle zwischen Kauf und Öffnen: sie hat ihren Laden-Platz verlassen.
var _case_bought: CardPackView = null
## Die VERWANDLUNG der Gleichung in die Öffnungs-Zone: _zone_swapped ist der Endzustand
## (sofort geschrieben), die Hebebühne fährt nur den Weg und den Tausch-Zeitpunkt.
## So tief, daß ein schwebender Würfel auf dem Podest ganz unter dem Tisch stünde.
const ZONE_SHAFT_DEPTH := 3.0
var zone_shaft: LiftShaftView
var _zone_swapped := false
## Welches Bild die Platte gerade trägt (true = die Öffnung) - es kippt unten.
var _zone_picture_open := false
var _zone_tween: Tween
var _zone_gen := 0
## Was _sync_zone_bodies zuletzt geschrieben hat - nur der Wechsel schreibt.
var _zone_bodies_key: Array = []
## Die Mitfahrer der laufenden Fahrt und ihre bündigen Plätze.
var _zone_ride_bodies: Array[Node3D] = []
var _zone_ride_seats: Array[Vector3] = []
## Der zweite Schacht unter der Zone (UPGRADES weicht, das AUSKUNFT-DISPLAY steigt): er fährt
## im Gleichschritt mit ihr, seine Mitfahrer (Energiezellen) führt er selbst.
var info_shaft: LiftShaftView
var _lift_tween: Tween
var _lift_ride_bodies: Array[Node3D] = []
var _lift_ride_seats: Array[Vector3] = []
## Ein leerer Mitfahrer: ohne Körper fährt keine Bühne.
var _lift_marker: Node3D
## Wo das Fenster der Auswahl gerade steht (die Zone).
var _choice_window_rect := Rect2()
## Die Show läuft (ein Klick springt an ihr Ende).
var _case_show_on := false
## Je Option ihr Wegwerf-Körper während des Falls (index-treu, null = keiner).
var _case_rigid: Array[RigidBody3D] = []
## Boden und Wände der Landefläche - gebaut beim Öffnen, fort im harten Weg.
var _case_ground: StaticBody3D = null
## Das AUFPLATZEN: wo, was davon noch fliegt (Splitter, Blitze, Kern), und welche
## Auswahl schon aufgeplatzt ist - wieder geöffnet liegen ihre Würfel sofort.
var _burst_at := Vector3.ZERO
var _burst_parts: Array[Node3D] = []
var _burst_core: Node3D = null
var _burst_seen: Array[PackChoice] = []
## Ton der Show (Töne beim Aufbau synthetisiert).
var case_show: CaseShow
## Eingesetzte Würfel auf dem Weg in ihren Vorrats-Sitz: {ghost, def, slot, bench, tween}.
var _case_flights: Array[Dictionary] = []
## ZUORDNEN: die laufende Geste auf eine Option, die rot gesäumten alten Würfel
## (Tray-Platz bzw. -1 fürs Podest → def) und die Sitze, die bis zur Landung leer bleiben.
var _assign_press := -1
var _assign_press_pos := Vector2.ZERO
var _assign_dragging := false
var _assign_marked := {}
var _assign_hidden: Array[DieDefinition] = []
## ANHEFTEN: der angeheftete Vorrats-Würfel, sein Platz und sein Hub (Welt).
## Gehoben vom SITZ um eine halbe Würfelkante: klar über den Nachbarn (auch die Labor-Wahl).
const POOL_PIN_LIFT := DiceTrayView.DIE_SCALE * DieBuilder.HALF_EXTENT
const POOL_PIN_SPEED := 4.0
var _pool_pin: DieDefinition = null
var _pin_seat := -1
var _pin_lift := 0.0
## Die Würfel, die der Tisch gerade einzieht (ersetzte und ungewählte), und ihre Schluck-Bahnen.
var _assign_sinking: Array[Node3D] = []
var _assign_lanes: Array[int] = []

## Die Hülle eines Pakets, liegend im Anzeigemaß der Karten.
func _spawn_hull(pack_sort: String, pack_size: int, dice: bool, at: Vector3,
		quality := DicePack.QUALITY_STANDARD, front: Pack = null) -> CardPackView:
	var hull := CardPackView.new()
	add_child(hull)
	hull.setup_pack(pack_sort, pack_size, dice, quality, front)
	hull.rotation.y = -PI / 2.0
	hull.badge_on_face = true
	hull.set_body_scale(PackDrawerView.CASSETTE_SCALE)
	hull.global_position = at
	return hull

## Der ESD-BEUTEL eines Modul-Pakets, liegend im Anzeigemaß der Karten.
func _spawn_bag(module_pack: ModulePack, at: Vector3) -> CardPackView:
	var bag := CardPackView.new()
	add_child(bag)
	bag.setup_module_bag(module_pack.size, module_pack.grade)
	bag.rotation.y = -PI / 2.0
	bag.badge_on_face = true
	bag.set_body_scale(PackDrawerView.CASSETTE_SCALE)
	bag.global_position = at
	return bag

## Ein Paket-Platz ist gekauft. Ein Karten- oder Würfel-Paket ist damit schon geöffnet
## (GameRun): seine Hülle wird die Hülle der Öffnung und fliegt im Trage-Bogen in die
## Fläche (_open_pack_choice). Die Sonder-Karte sinkt mit ihrer Sektion (der Schreiber
## fährt sie), und ein Komet bringt sie ins Magazin. Gebucht ist längst.
func _on_shop_pack_purchased(seat: int) -> void:
	_sfx(&"shop_buy")
	if run == null or charm_shop == null or not is_instance_valid(charm_shop):
		return
	var ware := charm_shop.pack_at(seat)
	if ware is Pack:
		_deliver_shop_special(charm_shop.place_anchor(seat), (ware as Pack).pack_uid)
		return
	var cell: DataCellView = shop_pack_cells.get(seat)
	shop_pack_cells.erase(seat)
	_shop_pack_keys.erase(seat)
	var hull := cell as CardPackView
	if (ware is CardPack or ware is DicePack) and hull != null and is_instance_valid(hull):
		_drop_bought_case()
		hull.set_hovered(false)
		hull.set_dimmed(false)
		_case_bought = hull
		_sync_pack_choice()
		return
	# Module liegen schon in pending_parts: der Beutel fliegt in die Wurfgrube.
	if ware is ModulePack and hull != null and is_instance_valid(hull):
		_bag_spec = Vector2i((ware as ModulePack).size, (ware as ModulePack).grade)
		_start_module_bag_show(hull)
		return
	if cell != null and is_instance_valid(cell):
		_free_data_cell(cell)

## Die Sonder-Karte: nach dem Absinken fährt ein Komet die Werkstatt-Ader entlang,
## und auf dem Magazin-Platz steigt sie.
func _deliver_shop_special(from_px: Vector2, uid: int) -> void:
	var workshop: WorkshopView = table_screen.workshop_window if table_screen != null else null
	if workshop == null or not is_instance_valid(workshop) or run == null:
		return
	var pack := run.pack_by_uid(uid)
	if pack == null:
		return
	var launched := run
	workshop.expect_pack_delivery(uid)
	var tint := PackDrawerView.pack_tint(pack)
	await get_tree().create_timer(VitrineView.take_out_time()).timeout
	if run != launched or table_screen == null or not is_instance_valid(workshop):
		return
	var travel := table_screen.pack_delivery_comet(from_px, tint,
		_pack_arrival_px(workshop, uid))
	if travel > 0.0:
		await get_tree().create_timer(travel).timeout
	if run != launched:
		return
	_land_pack_in_magazine(workshop, uid, tint)

func _pack_choice_modal() -> bool:
	return _choice != null and not _choice_leaving

func _pack_choice_rect() -> Rect2:
	if pack_choice_view == null or not pack_choice_view.visible:
		return Rect2()
	return pack_choice_view.page_rect_px()

## Fenster, Display und Tasten der Auslage (Display und Tasten stehen unter der Zone).
func _pack_choice_hit(pixel: Vector2) -> bool:
	return pack_choice_view != null and pack_choice_view.visible \
		and pack_choice_view.has_pixel(pixel)

## Je Bild: liegt ein geöffnetes Paket bereit und darf am Vorrat gerührt werden, öffnet
## es sich auf der Öffnungs-Fläche. Würfel, die noch ihren Platz suchen, und ein
## wartendes Modul gehen vor - eines nach dem anderen.
func _sync_pack_choice() -> void:
	_sync_workshop_browse()
	_sync_option_tray()  # ohne Öffnung erlischt die Hervorhebung von selbst
	if _choice != null:
		if _choice_leaving:
			return
		if run == null or run.current_pack_choice() != _choice:
			_settle_pack_openings()
			return
		_sync_pack_choice_bodies()
		return
	if run == null or run.current_pack_choice() == null:
		_drop_bought_case()  # die Auswahl öffnet später mit einer frischen Hülle
		return
	# Beim Würfel-Paket steht der Vorrat als KÖRPER: ein liegendes Raster geht hart zu.
	if _deck_glass and not _exchange_forced() and run.current_pack_choice().is_dice():
		_settle_deck_glass_hard()
	if not _pack_opening_ready():
		return
	_open_pack_choice(run.current_pack_choice())

## Darf JETZT eine Öffnung beginnen? Keine Runde läuft (dieselbe Frage wie am Vorrat),
## nichts Modales steht, und die letzte Schatulle ist fort - zwei lägen übereinander.
func _pack_opening_ready() -> bool:
	if run == null or not _packs_unlocked():
		return false
	if not _case_flights.is_empty() or not _assign_sinking.is_empty() \
			or not _card_carries.is_empty() or _bag_sinking != null or _transferring:
		return false
	if not _table_operable() or camera_rig.die_focus or _deck_glass or log_open \
			or camera_rig.mode == CameraRig.Mode.TITLE:
		return false
	return run.pending_dice.is_empty() and not _part_install_forced() and not _install_seating

## Geöffnet wird, solange keine Runde läuft: im Laden und vor der Unterschrift -
## genau dann, wenn auch am Vorrat gerührt werden darf.
func _packs_unlocked() -> bool:
	return run != null and (phase == Phase.SHOP or phase == Phase.IDLE) and _pool_editable()

## Bis die Fläche ihre Plätze gelegt hat: true, wenn die Öffnung noch dieselbe ist.
func _await_opening_ready(generation: int, launched: GameRun) -> bool:
	await get_tree().process_frame
	return generation == _choice_gen and run == launched

## Der Fußabdruck einer Option in Display-Pixeln - EINE Größe je Ding: die liegende
## Karte bzw. der Würfel mit seinem Platz drumherum.
func _pack_option_px(choice: PackChoice) -> Vector2:
	if table_screen == null:
		return Vector2(60, 60)
	if choice.is_dice():
		return Vector2.ONE * _die_edge_px() * PACK_DIE_SLOT
	return _data_cell_lying_px() * PackDrawerView.CASSETTE_SCALE

## Die Würfelkante in Display-Pixeln - der Platz eines Würfels in der Aufstellung.
func _die_edge_px() -> float:
	return _world_len_px(DieBuilder.HALF_EXTENT * 2.0 * DiceTrayView.DIE_SCALE)

## Eine Weltlänge (quer, Welt Z) in Display-Pixeln.
func _world_len_px(length: float) -> float:
	var origin := table_screen.world_to_pixel(Vector3.ZERO)
	return absf(table_screen.world_to_pixel(Vector3(0.0, 0.0, length)).x - origin.x)

## Die Kamera rahmt die Öffnung - ein TEMPORÄRER Rahmen ohne Moduswechsel; die Lage
## davor wird gemerkt. Ein Würfel-Paket nimmt den Vorrat und den Info-Schirm mit ins
## Bild: gewählt wird, indem man einsetzt.
func _frame_opening() -> void:
	if table_screen == null or pack_choice_view == null or _opening_rect.size.x <= 0.0:
		return
	if _choice_home.is_empty():
		_choice_home = camera_rig.camera_pose()
	camera_rig.set_tilt_locked(true)
	var rect := _opening_rect
	var margin := PACK_OPENING_MARGIN
	if _choice != null and _choice.is_dice():
		rect = _dice_opening_frame_px()
		margin = PACK_DICE_FRAME_MARGIN
	elif _choice != null:
		rect = _card_opening_frame_px()
		margin = PACK_CARD_FRAME_MARGIN
	_frame_snug(rect, margin)

## Ein Display-Rechteck oben bündig rahmen (temporär, ohne Moduswechsel).
func _frame_snug(rect: Rect2, margin: float) -> void:
	rect = rect.grow_individual(0.0, _world_len_px(PACK_FRAME_HEAD_AIR), 0.0, 0.0)
	var a := table_screen.pixel_to_world(rect.position)
	var b := table_screen.pixel_to_world(rect.end)
	camera_rig.frame_rect_snug((a + b) * 0.5,
		Vector2(absf(a.z - b.z), absf(a.x - b.x)) * 0.5, margin, PACK_FRAME_RISE)

## Die Zone samt dem Display-Schacht darunter (Display-Pixel).
func _zone_with_lift() -> Rect2:
	return _opening_rect.merge(_lift_px) if _lift_attached() else _opening_rect

## Pool-Feld ∪ Zone ∪ Display-Schacht ∪ Wurfplatz - in Display-Pixeln.
func _dice_opening_frame_px() -> Rect2:
	var rect := _zone_with_lift()
	# Die Vorrats-Würfel projizieren nach außen: links ein Saum dazu.
	var pool := _deck_glass_rect().abs()
	pool = pool.grow_individual(_die_edge_px() * PACK_DICE_FRAME_POOL_SEAM, 0.0, 0.0, 0.0)
	if pool.size.x > 0.0 and pool.size.y > 0.0:
		rect = rect.merge(pool)
	return _merge_luck_die_place(rect)

## Der Glückswürfel würfelt am Wurfplatz - jeder Öffnungs-Rahmen sieht ihn.
func _merge_luck_die_place(rect: Rect2) -> Rect2:
	var luck := _luck_die_roll_px()
	return rect.merge(luck) if luck.size.x > 0.0 else rect

## Öffnungs-Fläche ∪ Display-Schacht ∪ die vier Trays des Magazins, in Display-Pixeln.
func _card_opening_frame_px() -> Rect2:
	var rect := _merge_luck_die_place(_zone_with_lift())
	var workshop: WorkshopView = table_screen.workshop_window
	if workshop == null or not is_instance_valid(workshop) or not workshop.visible:
		return rect
	var pit := workshop.shelf_rect_global().abs()
	if pit.size.x > 0.0 and pit.size.y > 0.0:
		rect = rect.merge(pit)
	return rect

## Das Magazin während einer Karten-Öffnung: BLÄTTERN ja (Rollen, Griff),
## Stecken und Aufräumen nein - die benannte Ausnahme zu Sichtbar-heißt-bedienbar.
func _card_opening_browse() -> bool:
	return _pack_choice_modal() and not _choice.is_dice()

## Die Fläche, in der das Magazin bei einer Karten-Öffnung Klick und Zug nimmt.
func _magazin_browse_rect() -> Rect2:
	var workshop: WorkshopView = table_screen.workshop_window if table_screen != null else null
	if workshop == null or not is_instance_valid(workshop) or not workshop.visible:
		return Rect2()
	return workshop.shelf_rect_global()

## Je Bild und vor jeder weitergereichten Geste: das Fenster erfährt, ob es nur blättert.
func _sync_workshop_browse() -> void:
	var workshop: WorkshopView = table_screen.workshop_window if table_screen != null else null
	if workshop != null and is_instance_valid(workshop):
		workshop.browse_only = _card_opening_browse()

## Der Zeiger über einer Karten-Option hebt im Magazin die Spalte ihrer Sorte hervor
## (nur Anzeige; ohne Option oder Öffnung keine).
func _sync_option_tray() -> void:
	if shelf_stack == null or not is_instance_valid(shelf_stack):
		return
	var column := -1
	if _card_opening_browse() and _table_operable():
		var pixel := _screen_pixel(get_viewport().get_mouse_position())
		if pixel.x >= 0.0:
			column = pack_choice_view.option_shelf_column(pack_choice_view.option_at_px(pixel))
	shelf_stack.set_highlight(column)

## Die Öffnung endet: die Kamera kehrt heim.
func _leave_opening_frame() -> void:
	camera_rig.release_tilt_immediately()
	var home := _choice_home
	_choice_home = {}
	if home.is_empty():
		return
	camera_rig.restore_pose(home)

func _open_pack_choice(choice: PackChoice) -> void:
	_close_block_view_hard(true)
	_choice = choice
	_choice_leaving = false
	_choice_landed = false
	_choice_gen += 1
	var generation := _choice_gen
	var launched := run
	_place_choice_window()
	_frame_opening()
	if choice.is_dice():
		_open_dice_burst(choice, generation, launched)
		return
	var hull := _case_bought
	_case_bought = null
	pack_choice_view.open(choice, _pack_option_px(choice), run.pack_reshuffle_cost(choice),
		run.energy)
	if not await _await_opening_ready(generation, launched):
		if hull != null and is_instance_valid(hull):
			_free_data_cell(hull)
		return
	var seat := table_screen.pixel_to_world(pack_choice_view.hull_seat_px())
	var rest := Vector3(seat.x, PACK_HULL_REST, seat.z)
	if hull != null and is_instance_valid(hull):
		# Die Kassette fliegt aus dem Laden über die Mitte der Fläche.
		_choice_hull = hull
		hull.set_hovered(false)
		hull.set_dimmed(false)
		hull.arc_to(rest, PACK_CASE_FLIGHT, PACK_CASE_PEAK)
		await get_tree().create_timer(PACK_CASE_FLIGHT).timeout
	else:
		# Ohne gekaufte Hülle (ein Wett-Gewinn) fällt sie von oben.
		var drop := Vector3(seat.x, PACK_DROP_HEIGHT, seat.z)
		var pack_sort := String(choice.pack.get("sort"))
		_choice_hull = _spawn_hull(pack_sort, choice.size, choice.is_dice(), drop,
			choice.quality, _pack_front(choice.pack))
		_choice_hull.lie_on_glass(drop)
		_choice_hull.materialize()
		_choice_hull.glide_to(rest, PACK_HULL_FALL)
		await get_tree().create_timer(PACK_HULL_FALL).timeout
	# Die Hülle darf fliegen, aber aufgehen erst, wenn die Zone bündig steht.
	while _zone_riding():
		await get_tree().process_frame
		if generation != _choice_gen or run != launched:
			return
	if generation != _choice_gen or run != launched:
		return
	var from := _choice_hull.global_position if is_instance_valid(_choice_hull) else rest
	if is_instance_valid(_choice_hull):
		_choice_hull.burst()
		_sfx(&"pack_burst")
	_drop_pack_options(choice, from)
	var fall := PACK_OPTION_FALL + PACK_DIE_BOUNCE \
		+ PACK_OPTION_STAGGER * float(choice.option_count())
	await get_tree().create_timer(fall).timeout
	if generation != _choice_gen or run != launched:
		return
	_choice_landed = true
	_roll_luck_die_for(choice)

## Die Optionen fallen aus dem offenen Paket auf ihre Plätze: Würfel im Bogen mit
## einem Taumeln und einem kurzen Aufsetzer, Karten im Trage-Bogen. Endzustand
## zuerst: jeder Platz steht in _choice_rest, bevor etwas fliegt.
func _drop_pack_options(choice: PackChoice, from: Vector3) -> void:
	_clear_choice_bodies()
	var centers := pack_choice_view.slot_centers()
	var generation := _choice_gen
	for i in choice.option_count():
		var px: Vector2 = centers[i] if i < centers.size() else Vector2.ZERO
		var option: Variant = choice.options[i]
		var delay := PACK_OPTION_STAGGER * float(i)
		if option is Pack:
			var pack := option as Pack
			var target := _data_cell_seat(px)
			var cell := _spawn_data_cell(Pack.shelf_of(pack), pack.tier, from, pack.stamp_net,
				pack.is_compressed())
			cell.badge_on_face = true
			cell.set_body_scale(PackDrawerView.CASSETTE_SCALE)
			cell.lie_on_glass(from)
			cell.visible = false
			_choice_bodies.append(cell)
			_choice_rest.append(target)
			get_tree().create_timer(maxf(delay, 0.001)).timeout.connect(func() -> void:
				if generation != _choice_gen or not is_instance_valid(cell):
					return
				cell.materialize()
				cell.arc_to(target, PACK_OPTION_FALL, PACK_OPTION_PEAK))
		else:
			var def := option as DieDefinition
			var target := table_screen.pixel_to_world(px) + Vector3.UP * PACK_DIE_REST
			var ghost := FloatingDie.build_ghost(def)
			add_child(ghost)
			var faces: DieFaceDisplay = ghost.get_node("RigidBody3D/Faces")
			faces.set_pool_enabled(false)
			ghost.global_position = from
			var rest_rotation := ghost.rotation
			ghost.rotation = Vector3(randf_range(-PI, PI), randf_range(-PI, PI), randf_range(-PI, PI))
			_choice_bodies.append(ghost)
			_choice_rest.append(target)
			var fall := create_tween().set_parallel(true)
			fall.tween_method(func(t: float) -> void:
				if is_instance_valid(ghost):
					ghost.global_position = from.lerp(target, t) \
						+ Vector3.UP * PACK_OPTION_PEAK * 4.0 * t * (1.0 - t),
				0.0, 1.0, PACK_OPTION_FALL).set_delay(delay)
			fall.tween_property(ghost, "rotation", rest_rotation, PACK_OPTION_FALL) \
				.set_delay(delay).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			fall.chain().tween_property(ghost, "global_position",
				target + Vector3.UP * PACK_DIE_BOUNCE, PACK_DIE_BOUNCE * 0.45) \
				.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			fall.chain().tween_property(ghost, "global_position", target,
				PACK_DIE_BOUNCE * 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)

## --- Die SCHATULLE: Würfel-Pakete öffnen sich AUF der Öffnungs-Fläche -----------
## Die Schatulle fliegt oben in die linke Spalte, klappt auf, und
## die Würfel springen auf eine unsichtbare Landefläche. Bestätigt fliegen die
## Gewählten in die Schale, die Schatulle klappt zu und der Tisch zieht sie ein.

## Die vorderste Karte eines Karten-Pakets (null bei jeder anderen Art).
func _pack_front(pack: Resource) -> Pack:
	return (pack as CardPack).front_card() if pack is CardPack else null

## Die ÖFFNUNGS-ZONE ist EINE Hebebühne (zone_shaft, die Maschine des Ladens): solange ein
## Paket sie braucht, fährt die Gleichung samt ihrer Körper ganz hinab, unten tauscht das
## Bild, und die Auswahl fährt BÜNDIG herauf - für Karten wie Würfel. Danach derselbe Weg
## zurück. Idempotent je Bild.
func _sync_pack_areas() -> void:
	if table_screen == null or pack_choice_view == null or table_screen.hub == null:
		return
	var rect := _opening_area_rect()
	if rect.size.x <= 0.0 or rect.size.y <= 0.0:
		return
	_opening_rect = rect
	_place_choice_window()
	# Eine laufende Prägung braucht die Kammer unter der Zone - erst danach verwandelt sie sich.
	var wanted := _opening_in_use() and (_zone_swapped or not _transferring)
	if wanted != _zone_swapped:
		_zone_swapped = wanted
		_ride_zone(wanted)
	if not _zone_riding():
		var key := [_zone_swapped, pack_choice_view.choice != null, rect]
		if key != _zone_seat_key:
			_seat_zone_hard()
	_sync_zone_bodies()
	_sync_auslage_body()

## Was der harte Schreiber zuletzt gesetzt hat - nur ein Wechsel schreibt neu.
var _zone_seat_key: Array = []

## Vor dem Tausch trägt die sinkende Platte noch die Gleichung - ein frisch geöffnetes
## Fenster wartet bis unten.
func _hold_zone_picture() -> void:
	if table_screen != null and _zone_riding() and not _zone_picture_open:
		table_screen.show_opening_window(false)

## Fährt die Zone gerade?
func _zone_riding() -> bool:
	return _zone_tween != null and _zone_tween.is_valid() and _zone_tween.is_running()

## Die Gleichung ist fort oder auf dem Weg (Endzustand oder Fahrt).
func _zone_busy() -> bool:
	return _zone_swapped or _zone_riding()

## ALLE Körper der Gleichung, die mit ihr hinab- und heraufahren - neue kommen HIER dazu.
## Podest, Vorschau, UPGRADES samt Bussen und Umschalter (DieViewDress) und die Auslage; die
## Energiezellen fahren mit dem Display-Schacht (_lift_riders).
func _zone_riders() -> Array[Node3D]:
	var out: Array[Node3D] = []
	if podium_stage != null and is_instance_valid(podium_stage):
		out.append(podium_stage)
	if die_view_dress != null and is_instance_valid(die_view_dress):
		out.append_array(die_view_dress.zone_bodies())
	if auslage_body != null and is_instance_valid(auslage_body):
		out.append(auslage_body)
	return out

## Was mit dem Display-Schacht fährt: die Energiezellen (und ein leerer Mitfahrer).
func _lift_riders() -> Array[Node3D]:
	if _lift_marker == null or not is_instance_valid(_lift_marker):
		_lift_marker = Node3D.new()
		_lift_marker.name = "InfoShaftMarker"
		add_child(_lift_marker)
	var out: Array[Node3D] = [_lift_marker]
	if storage_bank != null and is_instance_valid(storage_bank):
		out.append(storage_bank)
	return out

## Die AUSLAGE als Körper: steht nur, solange die Zone sie trägt, und fährt mit ihr.
var auslage_body: AuslageBody

## Der EINE Abgleich des Körpers (je Bild): gebaut aus den Teilen des Fensters, nur der
## Wechsel baut bzw. schreibt; ohne Inhalt behält er sein Bild (er sinkt gerade).
func _sync_auslage_body() -> void:
	if table_screen == null or pack_choice_view == null:
		return
	if auslage_body == null or not is_instance_valid(auslage_body):
		auslage_body = AuslageBody.new()
		auslage_body.name = "Auslage"
		add_child(auslage_body)
	auslage_body.visible = _zone_picture_open
	_sync_auslage_seat_pits()
	if pack_choice_view.mode() == PackChoiceView.MODE_NONE or not pack_choice_view.visible:
		return
	auslage_body.setup(pack_choice_view.parts_px(), table_screen.pixel_to_world)
	auslage_body.seat(pack_choice_view.body_state())

## Die SITZE der Würfel sind Löcher in der Anzeige (und in der Deckhaut der Zone), offen
## solange das Bild der Auslage steht; darunter liegt die Mulde des Körpers. Nur der
## Wechsel schreibt.
func _sync_auslage_seat_pits() -> void:
	var seats: Array[Rect2] = []
	if _zone_picture_open and pack_choice_view.visible and pack_choice_view.mode() in [
			PackChoiceView.MODE_DICE, PackChoiceView.MODE_BLOCK]:
		seats = pack_choice_view.sunk_seats_px()
	for i in TableScreen.AUSLAGE_SEAT_PIT_COUNT:
		var slot := TableScreen.PIT_AUSLAGE_SEAT0 + i
		var want: Rect2 = seats[i] if i < seats.size() else Rect2()
		if not table_screen.pit_rect(slot).is_equal_approx(want):
			table_screen.set_pit(slot, want, 0.0)

## Die ENERGIEZELLEN des Speichers (UPGRADES): sechs Körper auf den gemeldeten Haltern.
var storage_bank: StorageBankView
var _storage_bank_key: Array = []

## Der EINE Schreiber der Energiezellen (je Bild gefragt, nur der Wechsel schreibt): Ort
## und Maß aus den gemeldeten Haltern, die Ladung aus den Karten der Walze.
func _sync_storage_bank() -> void:
	var workshop: WorkshopView = table_screen.workshop_window if table_screen != null else null
	if workshop == null or not is_instance_valid(workshop):
		return
	var seats := workshop.storage_cells_px()
	var tints := workshop.storage_tints()
	var chips := workshop.storage_chips_px()
	var key := [seats, tints, chips]
	if storage_bank != null and is_instance_valid(storage_bank):
		storage_bank.visible = not seats.is_empty() and not _zone_picture_open
	if key == _storage_bank_key:
		return
	_storage_bank_key = key
	if storage_bank == null or not is_instance_valid(storage_bank):
		storage_bank = StorageBankView.new()
		storage_bank.name = "StorageBank"
		add_child(storage_bank)
	storage_bank.visible = not seats.is_empty() and not _zone_picture_open
	if seats.is_empty():
		return
	var centers: Array[Vector3] = []
	for seat in seats:
		centers.append(table_screen.pixel_to_world(seat.get_center())
			+ Vector3.UP * DieViewDress.CHIP_HEIGHT)
	var half := _world_half(seats[0])
	storage_bank.seat(centers, Vector2(half.y, half.x) * 2.0, tints)

## Die BAUTEILE der Gleichung (DieViewDress): Schilder, Kragen, Wanne, Koppler, Marken.
var die_view_dress: DieViewDress
var _chamber_shown_key := true

## Der EINE Schreiber der Bauteile (je Bild gefragt, nur der Wechsel baut): alles aus den
## gemeldeten Rechtecken des Fensters. Führt auch Schild, Umschalter, die Teile der Zone
## und die Oben-Marke.
func _sync_die_view_dress() -> void:
	var workshop: WorkshopView = table_screen.workshop_window if table_screen != null else null
	if workshop == null or not is_instance_valid(workshop):
		return
	var shown := _chamber_shown()
	if shown != _chamber_shown_key and not _chamber_riding():
		_chamber_shown_key = shown
		_seat_chamber_hard()
	var chips := workshop.storage_chips_px()
	if chips.is_empty() or workshop.chamber_rect_px().size.x <= 0.0:
		return
	if die_view_dress == null or not is_instance_valid(die_view_dress):
		die_view_dress = DieViewDress.new()
		die_view_dress.name = "DieViewDress"
		add_child(die_view_dress)
	die_view_dress.set_zone_shown(not _zone_picture_open)
	var toggle := workshop.sign_rects_px()
	die_view_dress.set_coupler(workshop.result_shown, not toggle.is_empty()
		and workshop.visible and _table_operable()
		and toggle[0].has_point(_screen_pixel(get_viewport().get_mouse_position())))
	# Solange die Zone fort oder unterwegs ist, tragen die Podest-Teile den Hub bzw. liegen
	# unten - neu gebaut wird erst danach.
	if _zone_busy():
		return
	var seated := _bench_die != null
	var buses := workshop.bus_paths_px()
	var spec := {
		"up": workshop._global(workshop.upgrades_net_rect()), "chips": chips,
		"seats": workshop.storage_cells_px(), "tints": workshop.storage_tints(),
		"mouth": workshop.chamber_rect_px(),
		"net": workshop._global(workshop.podium_net_rect()),
		"entries": buses["entries"], "feeds": buses["feeds"], "pitch": buses["pitch"],
		"lift": _lift_px,
		"bus_tints": workshop.bus_tints(),
		"signs": toggle, "stamp": workshop.stamp_seat_px(),
		"cell": workshop.podium_cell(),
		"seated": seated, "ring_on": seated and not _chamber_down(),
		"spent": workshop.press_spent(), "armed": workshop.can_pull(),
		"ring": _bench_hover_target(workshop.podium_stage_center(), CLAMP_HOVER),
		"edge": DieBuilder.HALF_EXTENT * DiceTrayView.DIE_SCALE * 2.0,
	}
	die_view_dress.seat(spec, table_screen.pixel_to_world, table_screen.display_skin())
	die_view_dress.seat_preview(workshop.preview_rect_px(), workshop.preview_holes_px())
	var up :=die_view_dress.marked_face() if seated else -1
	if seated and bench_stage != null and is_instance_valid(bench_stage) \
			and bench_stage.die != null and not bench_stage.is_flying():
		up = DiceController.face_index_for_local_dir(
			(bench_stage.die.global_basis.inverse() * Vector3.UP).normalized())
	die_view_dress.mark_up(up)

## Die Hebebühne der Zone, gestellt und verdrahtet (idempotent): Loch = die Zone, Tiefe
## ZONE_SHAFT_DEPTH, Hohlräume nur so weit, wie vor und hinter ihr kein Loch steht.
func _zone_shaft_on() -> LiftShaftView:
	if table_screen == null or _opening_rect.size.x <= 0.0:
		return null
	if zone_shaft == null or not is_instance_valid(zone_shaft):
		zone_shaft = LiftShaftView.new("ZoneShaft")
		add_child(zone_shaft)
		zone_shaft.opened.connect(func(at: Vector3, hole: Vector2) -> void:
			table_screen.set_lift_pit(TableScreen.PIT_OPENING, at, hole))
		zone_shaft.closed.connect(func() -> void:
			table_screen.clear_pit(TableScreen.PIT_OPENING))
	# Die Deckhaut trägt die Löcher der Sitze; ohne Platte darunter sieht man in die Mulden.
	zone_shaft.deck_skin = table_screen.holed_skin(TableScreen.PIT_OPENING)
	zone_shaft.deck_plate = false
	zone_shaft.order_skin(PIT_SKIN)
	var reach := _zone_cavity_reach()
	zone_shaft.cavity_reach = reach.x
	zone_shaft.front_cavity_reach = reach.y
	var center := table_screen.pixel_to_world(_opening_rect.get_center())
	zone_shaft.front_gap = _lift_gap(center)
	zone_shaft.setup(center, _pit_half(_opening_rect), ZONE_SHAFT_DEPTH)
	return zone_shaft

## Wo der Display-Schacht an die Zone stößt: seine Breite samt Wänden, lokal zur Zone (z).
func _lift_gap(center: Vector3) -> Vector2:
	if not _lift_attached():
		return Vector2.ZERO
	var wall := LiftShaftView.WALL
	var a := table_screen.pixel_to_world(Vector2(_lift_px.position.x, _lift_px.position.y)).z
	var b := table_screen.pixel_to_world(Vector2(_lift_px.end.x, _lift_px.position.y)).z
	return Vector2(minf(a, b) - center.z - wall, maxf(a, b) - center.z + wall)

## Schließt der Display-Schacht bündig unten an die Zone an?
func _lift_attached() -> bool:
	return _lift_px.size.x > 0.0 and _lift_px.size.y > 0.0 \
		and absf(_lift_px.position.y - _opening_rect.end.y) < 0.5 \
		and _lift_px.position.x >= _opening_rect.position.x \
		and _lift_px.end.x <= _opening_rect.end.x

## Der Display-Schacht, gestellt und verdrahtet (idempotent): ohne Rückwand, denn dort
## schließt die Zone an; vorn ein Hohlraum nur bis ans Magazin.
func _info_shaft_on() -> LiftShaftView:
	if table_screen == null or not _lift_attached():
		return null
	if info_shaft == null or not is_instance_valid(info_shaft):
		info_shaft = LiftShaftView.new("InfoShaft")
		add_child(info_shaft)
		info_shaft.opened.connect(func(at: Vector3, hole: Vector2) -> void:
			table_screen.set_lift_pit(TableScreen.PIT_INFO_SHAFT, at, hole))
		info_shaft.closed.connect(func() -> void:
			table_screen.clear_pit(TableScreen.PIT_INFO_SHAFT))
	info_shaft.deck_skin = table_screen.display_skin()
	info_shaft.order_skin(PIT_SKIN)
	info_shaft.back_open = true
	var reach := _cavity_reach(_lift_px, TableScreen.PIT_INFO_SHAFT)
	info_shaft.cavity_reach = reach.x
	info_shaft.front_cavity_reach = reach.y
	info_shaft.setup(table_screen.pixel_to_world(_lift_px.get_center()), _pit_half(_lift_px),
		ZONE_SHAFT_DEPTH)
	return info_shaft

## Wieviel Platz die Hohlräume haben (Welt, x = hinten/Bild-oben, y = vorn/Bild-unten):
## bis an das nächste Möbel-Loch darüber bzw. darunter (Chip-Tray, Energie, Graben der
## Walze ...), samt dessen Wand.
func _zone_cavity_reach() -> Vector2:
	return _cavity_reach(_opening_rect, TableScreen.PIT_OPENING)

## Dieselbe Rechnung für jedes Schacht-Rechteck (own = sein eigenes Loch).
func _cavity_reach(zone: Rect2, own: int) -> Vector2:
	var reach := Vector2(ZONE_SHAFT_DEPTH * 2.0, ZONE_SHAFT_DEPTH * 2.0)
	for slot in TableScreen.PERMANENT_PITS:
		var pit := table_screen.pit_rect(slot)
		if slot == own or pit.size.x <= 0.0 \
				or pit.position.x >= zone.end.x or pit.end.x <= zone.position.x:
			continue
		if pit.end.y <= zone.position.y:
			reach.x = minf(reach.x, _px_to_world_x(zone.position.y - pit.end.y)
				- LiftShaftView.WALL * 2.0)
		elif pit.position.y >= zone.end.y:
			reach.y = minf(reach.y, _px_to_world_x(pit.position.y - zone.end.y)
				- LiftShaftView.WALL * 2.0)
	return Vector2(maxf(reach.x, 0.05), maxf(reach.y, 0.05))

## Eine senkrechte Display-Strecke in Welt (Bild-oben ist Welt +X).
func _px_to_world_x(px: float) -> float:
	return absf(table_screen.pixel_to_world(Vector2(0.0, px)).x
		- table_screen.pixel_to_world(Vector2.ZERO).x)

## Die FAHRT: die Platte sinkt mit den Mitfahrern auf ZONE_SHAFT_DEPTH, unten tauscht das
## Bild (und die Körper der Gleichung sind fort bzw. wieder da), dann hebt sie bündig.
## Endzustand zuerst: _zone_swapped steht schon, gefahren wird nur der Weg.
func _ride_zone(open: bool) -> void:
	_zone_gen += 1
	var generation := _zone_gen
	var shaft := _zone_shaft_on()
	if shaft == null:
		_seat_zone_hard()
		return
	if not _zone_riding():
		_zone_ride_bodies = _zone_riders()
		_zone_ride_seats.clear()
		for body in _zone_ride_bodies:
			_zone_ride_seats.append(body.global_position)
	var bodies: Array = []
	var seats: Array = []
	for i in _zone_ride_bodies.size():
		if is_instance_valid(_zone_ride_bodies[i]):
			bodies.append(_zone_ride_bodies[i])
			seats.append(_zone_ride_seats[i])
	_zone_tween = shaft.run_park([], [], [], [], 0.0, _zone_bottom.bind(open, generation),
		bodies, seats)
	if _zone_tween == null:
		_seat_zone_hard()
		return
	_ride_lift_down()
	_zone_tween.finished.connect(func() -> void:
		if generation == _zone_gen:
			_rise_zone(generation, bodies, seats))

## Unten: das Bild tauscht, und die Körper der Gleichung sind fort (bzw. wieder da).
func _zone_bottom(open: bool, generation: int) -> void:
	if generation != _zone_gen:
		return
	_zone_picture_open = open
	_apply_zone_picture()
	_sync_zone_bodies()
	# Im selben Bild: sonst stehen Energiezellen und Umschalter ein Bild über dem neuen.
	_sync_storage_bank()
	_sync_die_view_dress()

func _rise_zone(generation: int, bodies: Array, seats: Array) -> void:
	if zone_shaft == null or not is_instance_valid(zone_shaft):
		_seat_zone_hard()
		return
	var live: Array = []
	var live_seats: Array = []
	for i in bodies.size():
		if is_instance_valid(bodies[i]):
			live.append(bodies[i])
			live_seats.append(seats[i])
	_zone_tween = zone_shaft.run_rise(live, live_seats, 0.0)
	if _zone_tween == null:
		_seat_zone_hard()
		return
	_ride_lift_up()
	_zone_tween.finished.connect(func() -> void:
		if generation == _zone_gen:
			_seat_zone_hard())

## Der Display-Schacht im Gleichschritt: dieselbe Tiefe, dieselben Takte wie die Zone.
func _ride_lift_down() -> void:
	var lift := _info_shaft_on()
	if lift == null:
		return
	if _lift_ride_bodies.is_empty():
		_lift_ride_bodies = _lift_riders()
		_lift_ride_seats.clear()
		for body in _lift_ride_bodies:
			_lift_ride_seats.append(body.global_position)
	var live := _live_lift_riders()
	_lift_tween = lift.run_park([], [], [], [], 0.0, Callable(), live[0], live[1])

func _ride_lift_up() -> void:
	if info_shaft == null or not is_instance_valid(info_shaft) or _lift_ride_bodies.is_empty():
		return
	var live := _live_lift_riders()
	_lift_tween = info_shaft.run_rise(live[0], live[1], 0.0)

func _live_lift_riders() -> Array:
	var bodies: Array = []
	var seats: Array = []
	for i in _lift_ride_bodies.size():
		if is_instance_valid(_lift_ride_bodies[i]):
			bodies.append(_lift_ride_bodies[i])
			seats.append(_lift_ride_seats[i])
	return [bodies, seats]

## Die Dauer einer Verwandlung: hinab, Halt am Boden, herauf samt Setz-Dip.
static func zone_ride_time() -> float:
	return LiftShaftView.SINK_TIME + LiftShaftView.PUSH_TIME + LiftShaftView.LIFT_TIME \
		+ LiftShaftView.DIP_TIME

## Der EINE harte Schreiber der Zone: Fahrt aus, Schacht hart zu (Loch frei), jeder
## Mitfahrer auf seinem Platz, Bild und Körper ohne Fahrt.
func _seat_zone_hard() -> void:
	_zone_gen += 1
	if _zone_tween != null and _zone_tween.is_valid():
		_zone_tween.kill()
	_zone_tween = null
	if zone_shaft != null and is_instance_valid(zone_shaft):
		zone_shaft.settle_hard()
	if _lift_tween != null and _lift_tween.is_valid():
		_lift_tween.kill()
	_lift_tween = null
	if info_shaft != null and is_instance_valid(info_shaft):
		info_shaft.settle_hard()
	for i in _zone_ride_bodies.size():
		var body: Node3D = _zone_ride_bodies[i]
		if body != null and is_instance_valid(body):
			body.global_position = _zone_ride_seats[i]
	for i in _lift_ride_bodies.size():
		var body: Node3D = _lift_ride_bodies[i]
		if body != null and is_instance_valid(body):
			body.global_position = _lift_ride_seats[i]
	_zone_ride_bodies.clear()
	_zone_ride_seats.clear()
	_lift_ride_bodies.clear()
	_lift_ride_seats.clear()
	if table_screen == null or _opening_rect.size.x <= 0.0:
		return
	_zone_seat_key = [_zone_swapped, pack_choice_view.choice != null, _opening_rect]
	_zone_picture_open = _zone_swapped
	_apply_zone_picture()
	_sync_zone_bodies()
	_sync_storage_bank()
	_sync_die_view_dress()

## Welches Bild die Zone trägt: die Gleichung oder die Öffnung samt ihrem Fenster.
func _apply_zone_picture() -> void:
	var workshop: WorkshopView = table_screen.workshop_window
	if workshop != null and is_instance_valid(workshop):
		workshop.opening_shown = _zone_picture_open
	_sync_info_shown()
	_sync_deck_quiet()
	table_screen.show_opening_window(_zone_picture_open)
	_sync_auslage_body()

## Der gewählte Würfel fliegt heim, solange die Zone gebraucht wird, und kommt danach
## wieder (_wanted_bench_die); der Puck fährt mit der Zone hinab und ist fort,
## solange die Auswahl steht.
func _sync_zone_bodies() -> void:
	var key := [_zone_busy(), _zone_picture_open]
	if key == _zone_bodies_key:
		return
	_zone_bodies_key = key
	_rebuild_podium_puck()
	_sync_bench_migration()

## Gebraucht wird die Zone, solange ein Paket unterwegs oder offen ist - und bis der letzte
## Körper der Auswahl sie verlassen hat.
func _opening_in_use() -> bool:
	if run != null and run.current_pack_choice() != null:
		return true
	return _choice != null or _case_bought != null or not _assign_sinking.is_empty() \
		or not _case_flights.is_empty() or not _card_carries.is_empty() \
		or _block_view_row >= 0 or not _block_view_homing.is_empty()

## Die ÖFFNUNGS-ZONE in Display-Pixeln: sie beginnt eine Fuge rechts neben dem POOL (und
## deckt damit Vorschau und Info-Schirm), oben bündig mit der Pool-Reihe und hinab bis über
## die Nummern der Walze (zone_bottom); samt Wurfplatz des Glückswürfels endet sie vor dem Rand der Anzeige (leer = kein
## Platz).
func _opening_area_rect() -> Rect2:
	if table_screen == null or _preview_px.size.x <= 0.0:
		return Rect2()
	var gap := _workshop_unit() * WorkshopView.DRUM_SHELF_GAP
	var luck := _world_len_px(LuckDieView.half_edge() * 2.0) * LUCK_DIE_ROOM
	var rows := _pool_row_px
	# Die Zone reicht bis über die Nummern der Walze - so groß, wie Graben und Magazin lassen.
	if _zone_bottom_px > rows.position.y:
		rows.size.y = _zone_bottom_px - rows.position.y
	return PackChoiceView.zone_rect(rows, gap,
		_world_len_px(DieViewDress.COLLAR_OUT + LiftShaftView.WALL), _die_edge_px(),
		gap * 2.0 + luck, float(TableScreen.RESOLUTION.x))

func _drop_bought_case() -> void:
	if _case_bought != null and is_instance_valid(_case_bought):
		_free_data_cell(_case_bought)
	_case_bought = null

## Die Lage einer Hülle auf einem Glaspunkt - gerechnet, auch solange sie noch fliegt.
func _case_frame(hull: CardPackView, at: Vector3) -> Transform3D:
	return Transform3D(hull.global_transform.basis.orthonormalized(), at)

## --- Das AUFPLATZEN: Würfel-Pakete öffnen sich ÜBER der Aufstellung -------------
## Die Schale fliegt im Trage-Bogen über die Aufstellung, bläht sich, PLATZT (Splitter,
## Blitz, Ring) und ist fort. Die Würfel fallen mit echter Physik in die Vertiefung; ein
## Glutkern bleibt, solange noch einer herausfallen könnte. Dann gleiten alle auf ihre
## Plätze, und die Walze dreht. Ein Klick springt ans Ende (_end_case_show).

## Das Fenster der Auswahl IST die Zone - für jede Art. Idempotent; gebaut wird erst
## danach (open), denn die Ansicht mißt am Fenster.
func _place_choice_window() -> void:
	if table_screen == null or pack_choice_view == null:
		return
	pack_choice_view.podium_cell = _podium_cell_px()
	var rect := _opening_rect
	if rect == _choice_window_rect or rect.size.x <= 0.0:
		return
	_choice_window_rect = rect
	table_screen.place_opening_window(pack_choice_view, rect)
	# Display und Tasten stehen im Schacht unter der Zone (nur wenn er dort anschließt).
	var attached := _lift_attached()
	pack_choice_view.info_px = _auslage_info_px if attached else Rect2()
	pack_choice_view.keys_px = _auslage_keys_px if attached else Rect2()
	pack_choice_view.lift_px = _lift_px if attached else Rect2()
	pack_choice_view.relayout()

## Die Zelle der Podest-Die-View - ihr Vielfaches deckelt die Netze der Auslage.
func _podium_cell_px() -> float:
	var workshop: WorkshopView = table_screen.workshop_window if table_screen != null else null
	return workshop.podium_cell() if workshop != null and is_instance_valid(workshop) else 0.0

## Steht gerade (oder gleich) ein Würfel-Paket zur Wahl?
func _dice_choice_shown() -> bool:
	var choice := _choice
	if choice == null and run != null:
		choice = run.current_pack_choice()
	return choice != null and choice.is_dice()

## Die Plätze der Aufstellung in Welt, auf dem Boden der Vertiefung - Endzustand zuerst:
## sie stehen, bevor einer fällt.
func _case_targets(choice: PackChoice) -> void:
	_choice_rest.clear()
	_choice_bodies.clear()
	_case_rigid.clear()
	var centers := pack_choice_view.slot_centers()
	for i in choice.option_count():
		var px: Vector2 = centers[i] if i < centers.size() else Vector2.ZERO
		_choice_rest.append(table_screen.pixel_to_world(px)
			+ Vector3.UP * PACK_DIE_REST)
		_choice_bodies.append(null)
		_case_rigid.append(null)

## Der Punkt ÜBER der Aufstellung, an dem die Schale platzt.
func _burst_point() -> Vector3:
	var at := table_screen.pixel_to_world(pack_choice_view.lineup_area_px().get_center())
	return Vector3(at.x, PACK_BURST_HEIGHT, at.z)

func _open_dice_burst(choice: PackChoice, generation: int, launched: GameRun) -> void:
	var hull := _case_bought
	_case_bought = null
	var flown := hull != null and is_instance_valid(hull)
	pack_choice_view.open(choice, Vector2.ONE * _die_edge_px(), run.pack_reshuffle_cost(choice),
		run.energy, false, VitrineView.die_up_face())
	_case_targets(choice)
	_case_show_on = true
	# Wieder geöffnet (nach dem harten Weg): kein zweites Aufplatzen, die Würfel liegen.
	if _burst_seen.has(choice):
		if flown:
			_free_data_cell(hull)
		_end_case_show()
		return
	_burst_seen.append(choice)
	_burst_at = _burst_point()
	if flown:
		_choice_hull = hull
		hull.set_hovered(false)
		hull.set_dimmed(false)
		hull.arc_to(_burst_at, PACK_CASE_FLIGHT, PACK_CASE_PEAK)
		await get_tree().create_timer(PACK_CASE_FLIGHT).timeout
	else:
		# Ohne gekaufte Hülle (ein Wett-Gewinn) erscheint sie über der Aufstellung.
		hull = _spawn_hull(String(choice.pack.get("sort")), choice.size, true, _burst_at,
			choice.quality)
		_choice_hull = hull
		hull.lie_on_glass(_burst_at)
		hull.materialize()
		await get_tree().create_timer(DataCellView.MATERIALIZE_TIME).timeout
	# Geplatzt wird erst über der bündigen Zone.
	while _zone_riding():
		await get_tree().process_frame
		if not _case_show_live(generation, launched):
			return
	if not _case_show_live(generation, launched):
		return
	_play_case_show(generation, launched)

func _case_show_live(generation: int, launched: GameRun) -> bool:
	return generation == _choice_gen and run == launched and _case_show_on

## Das AUFPLATZEN und der FALL: die Hülle bläht sich und platzt, die Würfel fallen
## heraus, der Glutkern verlischt. Danach Ruhe, Aufstellung, Glückswürfel.
func _play_case_show(generation: int, launched: GameRun) -> void:
	var count := _choice.option_count()
	_build_case_ground()
	var hull := _choice_hull
	if hull != null and is_instance_valid(hull):
		hull.flare()
		var swell := hull.create_tween()
		swell.tween_method(func(t: float) -> void:
			if is_instance_valid(hull):
				hull.scale = Vector3.ONE * (1.0 + PACK_BURST_SWELL * t * t)
				hull.global_position = _burst_at + Vector3(sin(t * 61.0), 0.0, cos(t * 53.0)) \
					* PACK_BURST_SHAKE * t,
			0.0, 1.0, PACK_BURST_SWELL_TIME)
		await get_tree().create_timer(PACK_BURST_SWELL_TIME).timeout
		if not _case_show_live(generation, launched):
			return
	_burst_hull()
	for i in count:
		_drop_case_die(i, 0)
		await get_tree().create_timer(PACK_DIE_STAGGER * 0.5).timeout
		if not _case_show_live(generation, launched):
			return
	_fade_burst_core()
	var waited := 0.0
	while waited < PACK_SETTLE_MAX and not _case_dice_resting():
		await get_tree().physics_frame
		if not _case_show_live(generation, launched):
			return
		waited += get_physics_process_delta_time()
	_rise_into_lineup()
	await get_tree().create_timer(PACK_LINEUP_TIME).timeout
	if not _case_show_live(generation, launched):
		return
	_roll_luck_die_for(_choice)

## Die Hülle PLATZT: Splitter in ihren Farben fliegen auseinander und verglühen, ein
## Blitz, ein Ring auf dem Filz - und die Hülle ist fort. Es bleibt der Glutkern.
func _burst_hull() -> void:
	var hull := _choice_hull
	_choice_hull = null
	var tint := CaseShow.GLOW_COLOR
	if hull != null and is_instance_valid(hull):
		tint = hull.tint
		_free_data_cell(hull)
	if case_show != null:
		case_show.play_open()
	_sfx(&"pack_burst")
	var edge := _world_len_from_px(_die_edge_px())
	var span := edge * PACK_BURST_SPAN
	var colors: Array[Color] = [tint, CardPackView.BOARD_ALBEDO, Color(0.85, 0.9, 1.0)]
	for i in PACK_BURST_SHARDS:
		_spawn_burst_shard(colors[i % colors.size()], i % colors.size() == 0, span)
	_burst_flash(_burst_at, Color(CaseShow.GLOW_COLOR * 2.2, 1.0), span * 0.7)
	_case_impulse(table_screen.world_to_pixel(_burst_at), Color(tint * 1.6, 1.0))
	_burst_core = _burst_ball(_burst_at, Color(CaseShow.GLOW_COLOR * 1.6, 0.9),
		edge * PACK_BURST_CORE)
	_burst_parts.append(_burst_core)

## Eine Weltlänge aus Display-Pixeln (quer, Welt Z).
func _world_len_from_px(px: float) -> float:
	var per := _world_len_px(1.0)
	return px / per if per > 0.0 else 0.0

## Ein Splitter: ein flaches Stück Hülle fliegt im Wurfbogen hinaus, dreht sich und
## verglüht. Er gehört _burst_parts, bis er fort ist.
func _spawn_burst_shard(color: Color, glow: bool, span: float) -> void:
	var piece := MeshInstance3D.new()
	piece.name = "BurstShard"
	var mesh := BoxMesh.new()
	var edge := span * randf_range(0.08, 0.2)
	mesh.size = Vector3(edge, edge * 0.25, edge * randf_range(0.6, 1.4))
	piece.mesh = mesh
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = Color(color * (2.0 if glow else 1.0), 1.0)
	piece.material_override = material
	piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(piece)
	ScreenReflection.set_reflective(piece, false)
	_burst_parts.append(piece)
	var from := _burst_at + Vector3(randf_range(-0.5, 0.5), randf_range(-0.2, 0.2),
		randf_range(-0.5, 0.5)) * span
	var out := Vector3(randf_range(-1.0, 1.0), 0.0, randf_range(-1.0, 1.0)).normalized()
	var velocity := out * randf_range(0.6, 1.0) * PACK_BURST_SPEED \
		+ Vector3.UP * randf_range(1.0, PACK_BURST_SPEED * 0.6)
	var spin := Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * 14.0
	var life := randf_range(0.55, 0.9)
	piece.global_position = from
	var tween := piece.create_tween()
	tween.tween_method(func(t: float) -> void:
		if not is_instance_valid(piece):
			return
		var time := t * life
		piece.global_position = from + velocity * time \
			+ Vector3.DOWN * 0.5 * PACK_BURST_GRAVITY * time * time
		piece.rotation = spin * time
		var fade := clampf((1.0 - t) / 0.45, 0.0, 1.0)
		piece.scale = Vector3.ONE * maxf(fade, 0.05)
		material.albedo_color.a = fade, 0.0, 1.0, life)
	tween.tween_callback(_drop_burst_part.bind(piece))

## Eine leuchtende Kugel (additiv, ohne Licht) - Blitz und Glutkern.
func _burst_ball(at: Vector3, color: Color, radius: float) -> MeshInstance3D:
	var ball := MeshInstance3D.new()
	ball.name = "BurstGlow"
	var mesh := SphereMesh.new()
	mesh.radius = 1.0
	mesh.height = 2.0
	ball.mesh = mesh
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	material.albedo_color = color
	ball.material_override = material
	ball.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ball)
	ScreenReflection.set_reflective(ball, false)
	ball.global_position = at
	ball.scale = Vector3.ONE * radius
	return ball

## Der Blitz: eine Kugel wächst und verlischt.
func _burst_flash(at: Vector3, color: Color, radius: float) -> void:
	var ball := _burst_ball(at, color, radius * 0.2)
	_burst_parts.append(ball)
	var material := ball.material_override as StandardMaterial3D
	var tween := ball.create_tween().set_parallel(true)
	tween.tween_property(ball, "scale", Vector3.ONE * radius, PACK_BURST_FLASH_TIME) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(material, "albedo_color:a", 0.0, PACK_BURST_FLASH_TIME) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.chain().tween_callback(_drop_burst_part.bind(ball))

## Kein Würfel mehr: der Kern schrumpft und ist fort - von der Hülle bleibt nichts.
func _fade_burst_core() -> void:
	var core := _burst_core
	_burst_core = null
	if core == null or not is_instance_valid(core):
		return
	if case_show != null:
		case_show.play_shut()
	var tween := core.create_tween()
	tween.tween_property(core, "scale", Vector3.ONE * 0.01, PACK_BURST_FLASH_TIME) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_callback(_drop_burst_part.bind(core))

func _drop_burst_part(part: Node3D) -> void:
	_burst_parts.erase(part)
	if part != null and is_instance_valid(part):
		if part.get_parent() != null:
			part.get_parent().remove_child(part)
		part.queue_free()

## Der harte Weg des Aufplatzens: Splitter, Blitz und Kern sind fort.
func _drop_burst_parts() -> void:
	for part in _burst_parts.duplicate():
		_drop_burst_part(part)
	_burst_parts.clear()
	_burst_core = null

## Ein Würfel fällt aus dem Aufplatzen: als Wegwerf-Körper mit echter Physik, zu seinem
## Platz hin gestreut. level 0 = Grund-Würfel, k = der k-te Zusatz (heller, höher im
## Ton, mit Blitz).
func _drop_case_die(index: int, level: int) -> void:
	if index >= _choice_rest.size():
		return
	var ghost := _case_ghost(index)
	var body := _case_rigid_body()
	add_child(body)
	_case_rigid[index] = body
	var from := _burst_at + Vector3(randf_range(-0.3, 0.3), 0.0, randf_range(-0.3, 0.3))
	body.global_transform = Transform3D(Basis.from_euler(Vector3(randf_range(-PI, PI),
		randf_range(-PI, PI), randf_range(-PI, PI))), from)
	ghost.reparent(body, false)
	ghost.transform = Transform3D(Basis.from_scale(Vector3.ONE * DiceTrayView.DIE_SCALE),
		Vector3.ZERO)
	var gain := CaseShow.launch_gain(level)
	var gravity := float(ProjectSettings.get_setting("physics/3d/default_gravity", 9.8)) \
		* body.gravity_scale
	var up := PACK_SPILL_UP * gain
	var height := from.y - PACK_DIE_REST
	var flight :=maxf(up / gravity + sqrt(maxf(up * up / (gravity * gravity)
		+ 2.0 * height / gravity, 0.0)), 0.1)
	var goal: Vector3 = _choice_rest[index]
	var reach := Vector3(goal.x - from.x, 0.0, goal.z - from.z)
	body.freeze = false
	body.linear_velocity = reach / flight * PACK_SPILL_REACH + Vector3.UP * up
	body.angular_velocity = Vector3(randf_range(-1, 1), randf_range(-1, 1),
		randf_range(-1, 1)).normalized() * PACK_LAUNCH_SPIN * gain
	if case_show != null:
		case_show.play_launch(level)
	if level > 0:
		_burst_flash(_burst_at, Color(CaseShow.GLOW_COLOR * CaseShow.glow(level), 1.0),
			_world_len_from_px(_die_edge_px()) * PACK_BURST_CORE * 2.5)

## Der Wegwerf-Körper: Würfelmaß, Würfelphysik, eine eigene Kollisionsebene.
func _case_rigid_body() -> RigidBody3D:
	var body := RigidBody3D.new()
	body.name = "CaseDie"
	body.collision_layer = PACK_LAUNCH_LAYER
	body.collision_mask = PACK_LAUNCH_LAYER
	body.gravity_scale = 3.5
	body.linear_damp = 0.2
	body.angular_damp = 0.4
	body.continuous_cd = true
	body.freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
	body.freeze = true
	var material := PhysicsMaterial.new()
	material.bounce = PACK_LAUNCH_BOUNCE
	material.friction = DicePit.FRICTION
	body.physics_material_override = material
	var shape := BoxShape3D.new()
	shape.size = Vector3.ONE * DieBuilder.HALF_EXTENT * 2.0 * DiceTrayView.DIE_SCALE
	var collision := CollisionShape3D.new()
	collision.shape = shape
	body.add_child(collision)
	return body

## Der Körper der Option index - gebaut beim Auswurf, nie zweimal.
func _case_ghost(index: int) -> Node3D:
	var ghost := _choice_bodies[index]
	if ghost != null and is_instance_valid(ghost):
		return ghost
	ghost = FloatingDie.build_ghost(_choice.options[index] as DieDefinition)
	var faces: DieFaceDisplay = ghost.get_node("RigidBody3D/Faces")
	faces.set_pool_enabled(false)
	ghost.set_meta("rest_basis", ghost.transform.basis)
	add_child(ghost)
	_choice_bodies[index] = ghost
	return ghost

## Die LANDEFLÄCHE: ein unsichtbarer Boden auf dem Boden der Vertiefung über die
## Aufstellung samt Saum (nie über die Zone hinaus), dazu vier Wände - nur für die
## Wegwerf-Würfel.
func _build_case_ground() -> void:
	_drop_case_ground()
	if pack_choice_view == null or table_screen == null:
		return
	var page := pack_choice_view.lineup_area_px().grow(_die_edge_px() * PACK_GROUND_SEAM)
	if _opening_rect.size.x > 0.0:
		page = page.intersection(_opening_rect)
	var a := table_screen.pixel_to_world(page.position)
	var b := table_screen.pixel_to_world(page.end)
	var lo := Vector2(minf(a.x, b.x), minf(a.z, b.z))
	var hi := Vector2(maxf(a.x, b.x), maxf(a.z, b.z))
	var center := Vector3((lo.x + hi.x) * 0.5, 0.0, (lo.y + hi.y) * 0.5)
	var span := Vector2(hi.x - lo.x, hi.y - lo.y)
	_case_ground = StaticBody3D.new()
	_case_ground.name = "CaseGround"
	_case_ground.collision_layer = PACK_LAUNCH_LAYER
	_case_ground.collision_mask = 0
	var material := PhysicsMaterial.new()
	material.bounce = DicePit.BOUNCE
	material.friction = DicePit.FRICTION
	_case_ground.physics_material_override = material
	add_child(_case_ground)
	_case_ground.global_position = center
	var t := PACK_GROUND_WALL_THICK
	var h := PACK_GROUND_WALL
	_add_case_box(Vector3(span.x, PACK_GROUND_THICK, span.y),
		Vector3(0.0, -PACK_GROUND_THICK * 0.5, 0.0))
	_add_case_box(Vector3(t, h, span.y + t * 2.0), Vector3(span.x * 0.5 + t * 0.5, h * 0.5, 0.0))
	_add_case_box(Vector3(t, h, span.y + t * 2.0), Vector3(-span.x * 0.5 - t * 0.5, h * 0.5, 0.0))
	_add_case_box(Vector3(span.x, h, t), Vector3(0.0, h * 0.5, span.y * 0.5 + t * 0.5))
	_add_case_box(Vector3(span.x, h, t), Vector3(0.0, h * 0.5, -span.y * 0.5 - t * 0.5))

func _add_case_box(extent: Vector3, at: Vector3) -> void:
	var shape := BoxShape3D.new()
	shape.size = extent
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position = at
	_case_ground.add_child(collision)

func _drop_case_ground() -> void:
	if _case_ground != null and is_instance_valid(_case_ground):
		_case_ground.get_parent().remove_child(_case_ground)
		_case_ground.queue_free()
	_case_ground = null

## Ein Ring auf der Seite, wo etwas geschieht.
func _case_impulse(px: Vector2, color: Color) -> void:
	if table_screen != null:
		table_screen.pack_arrival_flash(px, color)

func _case_dice_resting() -> bool:
	for body in _case_rigid:
		if body == null or not is_instance_valid(body) or body.freeze:
			continue
		if not body.sleeping and (body.linear_velocity.length() > PACK_SETTLE_SPEED
				or body.angular_velocity.length() > PACK_SETTLE_SPEED * 4.0):
			return false
	return true

## Der Würfel verläßt seinen Wegwerf-Körper und steht wieder als Geist in der Szene.
func _release_case_rigid(index: int) -> void:
	if index < 0 or index >= _case_rigid.size():
		return
	var body := _case_rigid[index]
	_case_rigid[index] = null
	if body == null or not is_instance_valid(body):
		return
	var rise: Variant = body.get_meta("rise") if body.has_meta("rise") else null
	if rise is Tween and (rise as Tween).is_valid():
		(rise as Tween).kill()
	var ghost := _choice_bodies[index] if index < _choice_bodies.size() else null
	if ghost != null and is_instance_valid(ghost) and ghost.get_parent() == body:
		ghost.reparent(self, true)
	body.get_parent().remove_child(body)
	body.queue_free()

func _drop_case_physics() -> void:
	for i in _case_rigid.size():
		_release_case_rigid(i)
	_case_rigid.clear()
	_drop_case_ground()

## Die SCHIENE: alle heben sich ZUGLEICH aus ihrer Lage und gleiten auf ihre Plätze.
func _rise_into_lineup() -> void:
	_drop_case_ground()
	pack_choice_view.show_lineup()
	for i in _choice_rest.size():
		_release_case_rigid(i)
		var ghost := _case_ghost(i)
		var from := ghost.global_transform
		var to := Transform3D(ghost.get_meta("rest_basis"), _choice_rest[i])
		var glide := ghost.create_tween()
		glide.tween_method(func(t: float) -> void:
			if is_instance_valid(ghost):
				var pose := from.interpolate_with(to, t)
				pose.origin += Vector3.UP * PACK_LINEUP_LIFT * sin(PI * t)
				ghost.global_transform = pose,
			0.0, 1.0, PACK_LINEUP_TIME).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		ghost.set_meta("jump", glide)

func _on_pack_opening_finished() -> void:
	_case_show_on = false
	_choice_landed = true

## Das Ende der Öffnung - auch der Klick dorthin: die Hülle ist fort, keine Physik, kein
## Splitter, jeder Würfel hart auf seinem Platz, Netze und Walze stehen fertig.
func _end_case_show() -> void:
	if _choice == null or not _choice.is_dice():
		return
	_case_show_on = false
	_drop_case_physics()
	_drop_burst_parts()
	if _choice_hull != null and is_instance_valid(_choice_hull):
		_free_data_cell(_choice_hull)
	_choice_hull = null
	_case_rigid.resize(_choice_rest.size())
	for i in _choice_rest.size():
		var ghost := _case_ghost(i)
		var jump: Variant = ghost.get_meta("jump") if ghost.has_meta("jump") else null
		if jump is Tween and (jump as Tween).is_valid():
			(jump as Tween).kill()
		ghost.global_transform = Transform3D(ghost.get_meta("rest_basis"), _choice_rest[i])
	pack_choice_view.show_lineup()
	_land_luck_roll_hard(_choice)
	pack_choice_view.skip_to_pick()
	_choice_landed = true

## Der harte Weg der Show: keine Physik, keine Splitter, kein Kern.
func _settle_case_show() -> void:
	_case_show_on = false
	_drop_case_physics()
	_drop_burst_parts()

## BESTÄTIGT (Würfel): gebucht ist (confirm_dice_choice, VOR diesem Aufruf). Jeder
## ersetzte Vorrats-Würfel sinkt per Hebebühne aus seinem Sitz, die neue Option setzt
## sich im kurzen Trage-Bogen hinein, und die Ungewählten zieht der Tisch an ihrem Platz
## ein. seats: option_index → {def, slot, at, replaced} - gerechnet
## VOR der Buchung, denn danach hält der Sitz eine Lücke.
func _release_dice_options(seats: Dictionary) -> void:
	if _case_show_on:
		_end_case_show()
	var delay := 0.0
	var lane := 0
	var unchosen: Array[Node3D] = []
	for i in _choice_bodies.size():
		var ghost := _choice_bodies[i]
		_choice_bodies[i] = null  # er gehört ab hier dem Flug oder dem Einzug
		if ghost == null or not is_instance_valid(ghost):
			continue
		if not seats.has(i):
			unchosen.append(ghost)
			continue
		var seat: Dictionary = seats[i]
		_sink_replaced_die(seat["replaced"], int(seat["slot"]), seat["at"], lane)
		lane += 1
		_seat_assigned_die(ghost, seat, delay)
		delay += PACK_DIE_STAGGER
	for ghost in unchosen:
		if not _sink_choice_die(ghost, lane):
			_vanish_choice_body(ghost)
		lane += 1
	_choice_bodies.clear()
	_choice_rest.clear()
	# Mit Würfeln im Flug bleibt die Kamera, bis der letzte sitzt (_land_case_die).
	_finish_pack_choice(not _case_flights.is_empty())

## Der alte Inhalt geht dort hinaus, wo er SCHWEBTE: eine würfelgroße Sektion öffnet
## unter seinem Sitz und zieht ihn ein (die Bahnen des Schlucks, im Laden frei).
func _sink_replaced_die(def: DieDefinition, slot: int, at: Vector3, lane: int) -> void:
	if def == null or slot < 0 or table_screen == null:
		return
	var field := _bench_pool_field(slot)
	if field.is_empty() or lane >= TableScreen.SWALLOW_PIT_COUNT:
		return
	var body := _spawn_deck_ghost(def)
	body.global_position = at
	ScreenReflection.set_reflective(body, false)
	var shaft := _swallow_shaft_for(lane, field["at"], field["half"], _tray_shaft_depth(_pool_rest()))
	var tween: Tween = shaft.run_exit([body], [at], 0.0) if shaft != null else null
	if tween == null:
		_drop_stage_body(body)
		return
	_assign_sinking.append(body)
	_assign_lanes.append(lane)
	tween.finished.connect(func() -> void:
		_assign_sinking.erase(body)
		_drop_stage_body(body))

## Die neue Option setzt sich im Trage-Bogen in ihren Sitz (ein Spieler-Zug - über
## dem Tisch).
func _seat_assigned_die(ghost: Node3D, seat: Dictionary, delay: float) -> void:
	var from := ghost.global_position
	var target: Vector3 = seat["at"]
	var from_basis := ghost.global_basis
	var to_basis := Basis(Vector3.UP, DiceTrayView.YAW_REST).scaled(
		Vector3.ONE * DiceTrayView.DIE_SCALE)
	var entry := {"ghost": ghost, "def": seat["def"], "slot": seat["slot"]}
	_case_flights.append(entry)
	var tween := create_tween()
	tween.tween_interval(maxf(delay + ASSIGN_SEAT_DELAY, 0.001))
	tween.tween_method(func(t: float) -> void:
		if is_instance_valid(ghost):
			ghost.global_position = from.lerp(target, t) \
				+ Vector3.UP * ASSIGN_SEAT_PEAK * 4.0 * t * (1.0 - t)
			ghost.global_basis = from_basis.orthonormalized().slerp(
				to_basis.orthonormalized(), t).scaled(Vector3.ONE * DiceTrayView.DIE_SCALE),
		0.0, 1.0, ASSIGN_SEAT_TIME).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_callback(_land_case_die.bind(entry, false))
	entry["tween"] = tween

## Gelandet: der Sitz zeigt seinen neuen Inhalt (die Lücke fällt), der Puck rastet
## ein. Sitzt der letzte, kehrt die Kamera heim - es sei denn, ein weiteres Paket
## wartet schon (es rahmt sich gleich selbst). hard = Abbruch.
func _land_case_die(entry: Dictionary, hard: bool) -> void:
	_case_flights.erase(entry)
	var tween := entry.get("tween") as Tween
	if tween != null and tween.is_valid():
		tween.kill()
	_free_choice_body(entry["ghost"])
	_assign_hidden.erase(entry["def"])
	_refresh_dice_trays()
	var slot := int(entry["slot"])
	if not hard and pool_tray_view != null and slot >= 0 \
			and slot < pool_tray_view.slot_roots.size():
		pool_tray_view.slot_emitter(slot).ripple()
	if hard or not _case_flights.is_empty() or _choice != null:
		return
	if run == null or run.current_pack_choice() == null:
		_leave_opening_frame()

## Abbruch: jeder Würfel im Flug sitzt sofort, jeder alte ist fort, jede Bahn bündig.
func _settle_case_flights() -> void:
	for entry in _case_flights.duplicate():
		_land_case_die(entry, true)
	_case_flights.clear()
	for body in _assign_sinking:
		_drop_stage_body(body)
	_assign_sinking.clear()
	for lane in _assign_lanes:
		if lane < _swallow_shafts.size() and _swallow_shafts[lane] != null \
				and is_instance_valid(_swallow_shafts[lane]):
			_swallow_shafts[lane].settle_hard()
	_assign_lanes.clear()
	if not _assign_hidden.is_empty():
		_assign_hidden.clear()
		_refresh_dice_trays()

## Ein Ungewählter geht dort hinaus, wo er LIEGT: eine würfelgroße Sektion öffnet unter
## seinem Platz und zieht ihn ein (false = keine Bahn frei).
func _sink_choice_die(ghost: Node3D, lane: int) -> bool:
	if table_screen == null or lane >= TableScreen.SWALLOW_PIT_COUNT:
		return false
	var at := ghost.global_position
	var shaft := _swallow_shaft_for(lane, at)
	var tween: Tween = shaft.run_exit([ghost], [at], 0.0) if shaft != null else null
	if tween == null:
		return false
	ScreenReflection.set_reflective(ghost, false)
	_assign_sinking.append(ghost)
	_assign_lanes.append(lane)
	tween.finished.connect(func() -> void:
		_assign_sinking.erase(ghost)
		_drop_stage_body(ghost))
	return true

## Je Bild: ein gewählter Würfel hebt sich ein Stück über seinen Platz.
func _sync_pack_choice_bodies() -> void:
	if not _choice_landed or pack_choice_view == null:
		return
	if pack_choice_view.assigning():
		_sync_assign_bodies()
		return
	var picked := pack_choice_view.selected_indices()
	var step := PACK_PICK_SPEED * get_process_delta_time()
	for i in _choice_bodies.size():
		var body := _choice_bodies[i]
		if body == null or not is_instance_valid(body):
			continue
		var on := picked.has(i)
		if body is DataCellView:
			continue  # die Karte trägt den Gold-Saum ihres Platzes; gehoben läge sie im Zähler
		var rest: Vector3 = _choice_rest[i]
		var goal := rest.y + (PACK_PICK_LIFT if on else 0.0)
		body.global_position.y = move_toward(body.global_position.y, goal, step)

## Der Modal-Weg: nur das Fenster der Auswahl bekommt den Zeiger.
func _handle_pack_choice_input(event: InputEvent) -> void:
	var mouse := event as InputEventMouse
	if mouse == null or table_screen == null:
		return
	if _assign_live() and _handle_assign_input(mouse):
		return
	if mouse is InputEventMouseButton \
			and (mouse as InputEventMouseButton).button_index != MOUSE_BUTTON_LEFT:
		return
	# Während der Show springt ein Klick an ihr Ende - Endzustand zuerst.
	if _case_show_on and mouse is InputEventMouseButton and (mouse as InputEventMouseButton).pressed:
		_end_case_show()
		return
	if camera_rig.is_animating:
		return
	var pixel := _screen_pixel(mouse.position)
	# Beim Karten-Paket blättert das Magazin mit: Tasten und ein laufender Zug zuerst.
	_sync_workshop_browse()
	if _card_opening_browse():
		if _forward_shelf_drag_mouse(mouse, pixel):
			return
	if pixel.x < 0.0 or not _screen_forwards_pixel(pixel, mouse is InputEventMouseButton):
		last_screen_pixel = Vector2(-1, -1)
		return
	var forwarded := mouse.duplicate() as InputEventMouse
	forwarded.position = pixel
	forwarded.global_position = pixel
	if forwarded is InputEventMouseMotion:
		forwarded.relative = (pixel - last_screen_pixel) if last_screen_pixel.x >= 0.0 \
			else Vector2.ZERO
	last_screen_pixel = pixel
	table_screen.push_input(forwarded)

## --- ZUORDNEN: beim Würfel-Paket ist Wählen Einsetzen ------------------------------
## Eine Option wird auf einen Vorrats-Würfel GEZOGEN - oder angetippt (Gold-Saum) und
## dann der Vorrats-Würfel. Gezogen ordnet zu, getippt wählt aus. Das ist ein ENTWURF
## (er wohnt in PackChoiceView); gebucht wird erst beim Einsetzen. Getroffen wird über
## den EINEN Trefferweg der Trays (SLOT_PICK_LAYER) und über den Podest-Körper.

func _assign_live() -> bool:
	return _pack_choice_modal() and _choice_landed and pack_choice_view != null \
		and pack_choice_view.assigning() \
		and pack_choice_view.stage() == PackChoiceView.STAGE_PICK

## Der Vorrats-Würfel unter dem Zeiger: {pool, def, slot, label} ({} = keiner). Der
## gewählte wartet während der Öffnung in seinem Pool-Sitz - ein Podest gibt es dann nicht.
func _assign_target_at(screen_pos: Vector2) -> Dictionary:
	if run == null or pool_tray_view == null:
		return {}
	var slot := _pool_tray_slot_at(screen_pos)
	var def: DieDefinition = pool_tray_view.slot_defs[slot] if slot >= 0 else null
	if def == null:
		return {}
	var pool := run.owned_pool.find(def)
	if pool < 0:
		return {}
	return {"pool": pool, "def": def, "slot": slot, "label": "Platz %d" % (pool + 1)}

## Wo der Würfel eines Vorrats-Index gerade schwebt: {at, def, key, slot}; key ist der
## Tray-Platz ({} = nicht zu sehen).
func _assign_seat(pool_index: int) -> Dictionary:
	if run == null or pool_index < 0 or pool_index >= run.owned_pool.size():
		return {}
	var def: DieDefinition = run.owned_pool[pool_index]
	var slot := pool_tray_view.slot_defs.find(def) if pool_tray_view != null else -1
	if slot < 0:
		return {}
	return {"at": pool_tray_view.slot_home_position(slot, true), "def": def, "key": slot,
		"slot": slot}

## true = die Geste gehörte dem Zuordnen (sonst geht sie an die Fläche).
func _handle_assign_input(mouse: InputEventMouse) -> bool:
	if camera_rig.is_animating:
		return false
	var button := mouse as InputEventMouseButton
	if button != null and button.button_index == MOUSE_BUTTON_RIGHT:
		if not button.pressed:
			return true
		# Rechtsklick auf einen belegten Platz nimmt die Option zurück.
		if not _assign_dragging:
			var target := _assign_target_at(button.position)
			var held := pack_choice_view.option_on_seat(int(target.get("pool", -1)))
			if held >= 0:
				pack_choice_view.unassign(held)
			else:
				pack_choice_view.arm(-1)
				_pool_pin = null
		_end_assign_gesture()
		return true
	if mouse is InputEventMouseMotion:
		if _assign_press >= 0 and not _assign_dragging \
				and mouse.position.distance_to(_assign_press_pos) > REORDER_DRAG_THRESHOLD:
			_assign_dragging = true
			pack_choice_view.unassign(_assign_press)
			pack_choice_view.arm(-1)
		return _assign_dragging
	if button == null or button.button_index != MOUSE_BUTTON_LEFT:
		return false
	if button.pressed:
		var pixel := _screen_pixel(button.position)
		var option := pack_choice_view.option_at_px(pixel) if pixel.x >= 0.0 else -1
		if option >= 0:
			_assign_press = option
			_assign_press_pos = button.position
			_assign_dragging = false
			return true
		var target := _assign_target_at(button.position)
		if target.is_empty():
			return false
		var armed := pack_choice_view.armed_index()
		var held := pack_choice_view.option_on_seat(int(target["pool"]))
		if armed >= 0:
			_assign_option(armed, target)
		elif held >= 0:
			pack_choice_view.unassign(held)
		else:
			_toggle_pool_pin(target["def"])
		return true
	if _assign_press < 0:
		return false
	var pressed := _assign_press
	var dragged := _assign_dragging
	_end_assign_gesture()
	if not dragged:
		pack_choice_view.arm(pressed)
		return true
	# Losgelassen über dem Vorrat ordnet zu, sonst fällt sie in die Aufstellung zurück.
	var target := _assign_target_at(button.position)
	if not target.is_empty():
		_assign_option(pressed, target)
	return true

## ANHEFTEN: ohne gewählte Option heftet der Tipp den Würfel an - er schwebt höher, und
## der INFO-SCHIRM hält ihn, bis man dort seine Seiten gelesen hat. Derselbe Tipp löst.
func _toggle_pool_pin(def: DieDefinition) -> void:
	_pool_pin = null if _pool_pin == def else def
	_sfx(&"pack_pick", 0.0, 1.0 if _pool_pin != null else 0.75)

## Der EINE Schreiber des Hubs, je Bild: der angeheftete Vorrats-Würfel schwebt höher -
## außer, eine Option steht schon über ihm. Endet die Wahl, fällt die Heftung.
func _sync_pool_pin() -> void:
	if pool_tray_view == null:
		return
	if _pool_pin != null and not _assign_live():
		_pool_pin = null
	var seat := -1
	if _pool_pin != null and run != null:
		seat = pool_tray_view.slot_defs.find(_pool_pin)
		if seat >= 0 and pack_choice_view.option_on_seat(run.owned_pool.find(_pool_pin)) >= 0:
			seat = -1
	if seat != _pin_seat:
		if _pin_seat >= 0:
			pool_tray_view.set_slot_lift(_pin_seat, 0.0)
		_pin_seat = seat
		_pin_lift = 0.0
	if seat < 0:
		return
	_pin_lift = move_toward(_pin_lift, POOL_PIN_LIFT, POOL_PIN_SPEED * get_process_delta_time())
	pool_tray_view.set_slot_lift(seat, _pin_lift)

## Der harte Weg: keine Heftung, kein Hub.
func _drop_pool_pin() -> void:
	_pool_pin = null
	if _pin_seat >= 0 and pool_tray_view != null:
		pool_tray_view.set_slot_lift(_pin_seat, 0.0)
	_pin_seat = -1
	_pin_lift = 0.0

func _assign_option(option: int, target: Dictionary) -> void:
	if not pack_choice_view.assign(option, int(target["pool"]), String(target["label"])):
		_sfx(&"ui_denied")

func _end_assign_gesture() -> void:
	_assign_press = -1
	_assign_dragging = false

## Der EINE Schreiber des Entwurfs, je Bild: jede eingesetzte Option schwebt über ihrem
## Vorrats-Würfel, die gezogene folgt dem Zeiger, die übrigen stehen in der Aufstellung
## (die angetippte gehoben); die alten unter den Entwürfen tragen rotes Licht, und der
## überfahrene Vorrats-Würfel steht in der Vergleichszeile.
func _sync_assign_bodies() -> void:
	var blend := 1.0 - exp(-ASSIGN_SPEED * get_process_delta_time())
	var mouse := get_viewport().get_mouse_position()
	var drag_at: Variant = null
	if _assign_dragging and pool_tray_view != null:
		drag_at = _mouse_on_plane(mouse, pool_tray_view.global_position.y
			+ _pool_rest() + REORDER_LIFT_HEIGHT)
	var draft := pack_choice_view.assignments()
	var armed := pack_choice_view.armed_index()
	var doomed := {}
	for i in _choice_bodies.size():
		var body := _choice_bodies[i]
		if body == null or not is_instance_valid(body) or i >= _choice_rest.size():
			continue
		if _assign_dragging and i == _assign_press:
			if drag_at != null:
				body.global_position = drag_at
			continue
		var goal: Vector3 = _choice_rest[i]
		if draft.has(i):
			var seat := _assign_seat(int(draft[i]))
			if not seat.is_empty():
				goal = (seat["at"] as Vector3) + Vector3.UP * ASSIGN_HOVER
				doomed[seat["key"]] = seat["def"]
		elif armed == i:
			goal.y += PACK_PICK_LIFT
		body.global_position = body.global_position.lerp(goal, blend)
	_apply_assign_marks(doomed)

## Rotes Licht an genau den Würfeln, die der Entwurf ersetzt - nur der Wechsel schreibt.
func _apply_assign_marks(wanted: Dictionary) -> void:
	for key in _assign_marked.keys():
		if wanted.get(key) != (_assign_marked[key] as Dictionary)["def"]:
			_unmark_doomed(int(key), _assign_marked[key])
			_assign_marked.erase(key)
	for key in wanted:
		if _assign_marked.has(key):
			continue
		var display := _doomed_display(int(key))
		var emitter := _doomed_emitter(int(key))
		if display == null:
			continue
		_assign_marked[key] = {"def": wanted[key],
			"tint": emitter.tint if emitter != null else Color.WHITE}
		display.set_tint(ASSIGN_DOOMED_BODY)
		display.set_edge_tint(ASSIGN_DOOMED_RIM)
		if emitter != null:
			emitter.set_tint(ASSIGN_DOOMED_RIM)

func _unmark_doomed(key: int, mark: Dictionary) -> void:
	var def: DieDefinition = mark["def"]
	var display := _doomed_display(key)
	if display != null and def != null:
		display.set_tint(DiceController.KIND_TINTS.get(def.style_id, Color.WHITE))
	var emitter := _doomed_emitter(key)
	if emitter != null:
		emitter.set_tint(mark["tint"])

func _doomed_display(key: int) -> DieFaceDisplay:
	if key < 0 or pool_tray_view == null or key >= pool_tray_view.slot_face_displays.size():
		return null
	return pool_tray_view.slot_face_displays[key]

func _doomed_emitter(key: int) -> StasisEmitter:
	if key < 0 or pool_tray_view == null or key >= pool_tray_view.slot_emitters.size():
		return null
	return pool_tray_view.slot_emitter(key)

func _restore_assign_marks() -> void:
	_apply_assign_marks({})

## Ein Neuaufbau des Trays hat Körper und Tönung frisch gesetzt - nur die Pucks
## behalten ihr rotes Licht; sie bekommen ihre Farbe zurück, der Schreiber markiert neu.
func _forget_tray_assign_marks() -> void:
	for key in _assign_marked.keys():
		if int(key) < 0:
			continue
		var emitter := _doomed_emitter(int(key))
		if emitter != null:
			emitter.set_tint((_assign_marked[key] as Dictionary)["tint"])
		_assign_marked.erase(key)

## EINSETZEN: erst die Sitze rechnen (danach hält der Sitz eine Lücke), dann bucht GameRun
## alle Zuordnungen atomar (become, ein pool_changed), dann die Zeremonie. Ein leerer
## Entwurf heißt „Nichts nehmen“ und schließt das Paket.
func _confirm_dice_assignments() -> void:
	var choice := _choice
	var draft := pack_choice_view.assignments()
	var seats := {}
	for key in draft:
		var seat := _assign_seat(int(draft[key]))
		if seat.is_empty():
			_sfx(&"ui_denied")
			return
		seat["replaced"] = (seat["def"] as DieDefinition).instantiate()
		seats[int(key)] = seat
	_end_assign_gesture()
	_restore_assign_marks()
	for key in seats:
		_assign_hidden.append(seats[key]["def"])
	run.confirm_dice_choice(choice, draft)
	if run.pending_pack_choices.has(choice):
		_assign_hidden.clear()
		_refresh_dice_trays()
		_sfx(&"ui_denied")
		return
	_sfx(&"pack_confirm")
	_choice_leaving = true
	pack_choice_view.close()
	_release_dice_options(seats)

## NEU MISCHEN: GameRun würfelt die Optionen neu (gebucht samt ⚡), die alten Körper
## treten ab, die neuen kommen (Karten fallen aus der Seitenmitte, Würfel aus der Schatulle).
func _on_pack_choice_reshuffle() -> void:
	if not _pack_choice_modal() or not _choice_landed:
		return
	if not run.reshuffle_pack_choice(_choice):
		return
	_sfx(&"pack_reshuffle")
	# Neu mischen verwirft den Entwurf: die Fläche baut neu, die Säume fallen.
	_end_assign_gesture()
	_restore_assign_marks()
	_choice_gen += 1
	var generation := _choice_gen
	var launched := run
	_choice_landed = false
	for body in _choice_bodies:
		_vanish_choice_body(body)
	_choice_bodies.clear()
	_choice_rest.clear()
	pack_choice_view.open(_choice, _pack_option_px(_choice), run.pack_reshuffle_cost(_choice),
		run.energy, true)
	await get_tree().process_frame
	if generation != _choice_gen or run != launched:
		return
	var seat := table_screen.pixel_to_world(pack_choice_view.hull_seat_px())
	var from := Vector3(seat.x, PACK_HULL_REST, seat.z)
	_drop_pack_options(_choice, from)
	await get_tree().create_timer(PACK_OPTION_FALL + PACK_DIE_BOUNCE).timeout
	if generation == _choice_gen and run == launched:
		_choice_landed = true

## BESTÄTIGT: GameRun bucht jede Wahl, dann fliegen die Karten als Komet ins Magazin
## und Ungewähltes zerfällt. Würfel-Pakete buchen den ENTWURF (_confirm_dice_assignments).
func _on_pack_choice_confirmed(indices: Array) -> void:
	if not _pack_choice_modal() or run == null:
		return
	var choice := _choice
	if choice.is_dice():
		_confirm_dice_assignments()
		return
	_sfx(&"pack_confirm")
	var workshop: WorkshopView = table_screen.workshop_window
	var result := run.confirm_pack_choice(choice, indices)
	_choice_leaving = true
	pack_choice_view.close()
	var cards: Array[Pack] = result["cards"]
	var sorted := indices.duplicate()
	sorted.sort()
	var card_index := 0
	var delay := 0.0
	for i in _choice_bodies.size():
		var body := _choice_bodies[i]
		if not sorted.has(i):
			_vanish_choice_body(body)
			continue
		var option: Variant = choice.options[i]
		if option is Pack and card_index < cards.size():
			var card := cards[card_index]
			card_index += 1
			if body is DataCellView and is_instance_valid(body) and workshop != null \
					and is_instance_valid(workshop):
				_carry_choice_card(body as DataCellView, card, workshop, delay)
				delay += PACK_CARD_CARRY_STAGGER
				continue
			if workshop != null and is_instance_valid(workshop):
				# Ohne Körper (sollte nie sein): die Karte steigt schlicht auf ihrem Platz.
				workshop.expect_pack_delivery(card.pack_uid)
				_land_pack_in_magazine(workshop, card.pack_uid, PackDrawerView.pack_tint(card))
		_vanish_choice_body(body)
	_choice_bodies.clear()
	_choice_rest.clear()
	var generation := _choice_gen
	await get_tree().create_timer(PACK_LEAVE_TIME).timeout
	if generation == _choice_gen:
		# Mit Karten im Bogen bleibt die Kamera, bis die letzte liegt (_land_choice_card).
		_finish_pack_choice(not _card_carries.is_empty())

## --- Die gewählten KARTEN tragen sich ins Magazin ---------------------------------
## Ein Spieler-Zug: der Körper der Option fliegt im Trage-Bogen von seinem Platz auf
## der Fläche auf seinen Magazin-Platz und WIRD dort die Magazin-Kassette (kein zweiter
## Körper). Liegt ihr Platz hinausgerollt, endet der Bogen am Rand ihrer Spalte und die
## Karte landet wie jede Lieferung.

## Je Bogen {cell, uid, tint, run, tween}; der harte Weg ist _settle_card_carries.
var _card_carries: Array[Dictionary] = []

func _carry_choice_card(cell: DataCellView, card: Pack, workshop: WorkshopView,
		delay: float) -> void:
	var uid := card.pack_uid
	var entry := {"cell": cell, "uid": uid, "tint": PackDrawerView.pack_tint(card),
		"run": run, "tween": null}
	_card_carries.append(entry)
	# Gebucht ist längst: der Platz steht (ohne Chip), und der Abgleich stellt keinen
	# zweiten Körper auf, solange dieser hier fliegt.
	workshop.expect_pack_delivery(uid)
	_cell_returns[uid] = cell
	cell.set_hovered(false)
	cell.set_dimmed(false)
	# Das Fach legt sich erst nach der Buchung neu - dann erst steht der Platz.
	await get_tree().process_frame
	await get_tree().process_frame
	if not _card_carries.has(entry) or not is_instance_valid(cell) \
			or not is_instance_valid(workshop):
		return
	var target := _card_carry_target(workshop, uid)
	var flight := create_tween()
	entry["tween"] = flight
	flight.tween_interval(maxf(delay, 0.001))
	flight.tween_callback(func() -> void:
		if is_instance_valid(cell):
			cell.lie_on_glass(cell.global_position)
			cell.arc_to(target, PACK_CARD_CARRY_TIME, PACK_CARD_CARRY_PEAK)
			_sfx(&"card_lift"))
	flight.tween_interval(PACK_CARD_CARRY_TIME)
	flight.tween_callback(_land_choice_card.bind(entry, false))

## Das Ziel des Bogens: der Platz in der Reihe, sonst der Anker der bestehenden Regel
## (Rand der Spalte auf der hinausgerollten Seite) auf dem Glas.
func _card_carry_target(workshop: WorkshopView, uid: int) -> Vector3:
	if workshop.shelf_in_window(uid):
		return _shelf_seat(workshop, uid, workshop.shelf_column_of(uid))
	return _data_cell_seat(_pack_arrival_px(workshop, uid))

## Gelandet (oder hart gesetzt): liegt ihr Platz im Fenster, WIRD der Körper die
## Magazin-Kassette; sonst geht er fort und die Lieferung landet nach der Regel.
func _land_choice_card(entry: Dictionary, hard: bool) -> void:
	if not _card_carries.has(entry):
		return
	_card_carries.erase(entry)
	var tween := entry.get("tween") as Tween
	if tween != null and tween.is_valid():
		tween.kill()
	var held: Variant = entry["cell"]
	var cell: DataCellView = held as DataCellView if is_instance_valid(held) else null
	var uid := int(entry["uid"])
	var workshop: WorkshopView = table_screen.workshop_window if table_screen != null else null
	if _cell_returns.has(uid) and (not is_instance_valid(_cell_returns[uid])
			or _cell_returns[uid] == cell):
		_cell_returns.erase(uid)
	var live: bool = entry["run"] == run and run != null and run.pack_by_uid(uid) != null \
		and workshop != null and is_instance_valid(workshop)
	if not live:
		_free_data_cell(cell)
	elif cell != null and is_instance_valid(cell) and workshop.shelf_in_window(uid):
		var line := workshop.shelf_column_of(uid)
		var standing: DataCellView = shelf_cells.get(uid)
		if standing != null and is_instance_valid(standing) and standing != cell:
			_free_data_cell(standing)
		cell.set_body_scale(workshop.shelf_cell_scale())
		_lay_shelf_hard(cell, line, _shelf_seat(workshop, uid, line))
		cell.set_dimmed(workshop.shelf_locked())
		cell.hover_lift = ShelfStackView.hover_lift(workshop.shelf_cell_scale())
		shelf_cells[uid] = cell
		# Die EINE Ankunft: Platz frei, Blitz, und die Kassette lodert - steigen muß sie nicht.
		_land_pack_in_magazine(workshop, uid, entry["tint"])
		_rising_packs.erase(uid)
		if not hard:
			_sfx(&"card_drop")
	else:
		# An der Taste bzw. am Grubenrand zerfällt der Körper; gelandet wird nach der Regel.
		if hard or cell == null:
			_free_data_cell(cell)
		else:
			cell.dematerialize()
			get_tree().create_timer(DataCellView.DEMATERIALIZE_TIME).timeout.connect(
				_free_data_cell.bind(cell))
		_land_pack_in_magazine(workshop, uid, entry["tint"])
	if hard or not _card_carries.is_empty() or _choice != null:
		return
	if run == null or run.current_pack_choice() == null:
		_leave_opening_frame()

## Abbruch: jede Karte im Bogen liegt sofort (bzw. ist fort, wenn ihr Lauf es ist).
func _settle_card_carries() -> void:
	for entry in _card_carries.duplicate():
		_land_choice_card(entry, true)
	_card_carries.clear()

## Ein Körper tritt ab: die Karte zerfällt, der Würfel schrumpft ins Nichts.
func _vanish_choice_body(body: Node3D) -> void:
	if body == null or not is_instance_valid(body):
		return
	if body is DataCellView:
		(body as DataCellView).dematerialize()
	else:
		var shrink := create_tween()
		shrink.tween_property(body, "scale", Vector3.ONE * 0.01, PACK_LEAVE_TIME * 0.6) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	get_tree().create_timer(PACK_LEAVE_TIME).timeout.connect(func() -> void:
		_free_choice_body(body))

func _free_choice_body(body: Node3D) -> void:
	if body == null or not is_instance_valid(body):
		return
	if body is DataCellView:
		_free_data_cell(body as DataCellView)
		return
	if body.get_parent() != null:
		body.get_parent().remove_child(body)
	body.queue_free()

func _clear_choice_bodies() -> void:
	for body in _choice_bodies:
		_free_choice_body(body)
	_choice_bodies.clear()
	_choice_rest.clear()

## Das Ende einer Auswahl (bestätigt oder abgebrochen): Körper fort, Fenster zu.
## keep_frame = die Kamera bleibt, bis die eingesetzten Würfel sitzen.
func _finish_pack_choice(keep_frame := false) -> void:
	_choice_gen += 1
	_end_assign_gesture()
	_restore_assign_marks()
	_clear_choice_bodies()
	if _choice_hull != null and is_instance_valid(_choice_hull):
		_free_data_cell(_choice_hull)
	_choice_hull = null
	if pack_choice_view != null:
		pack_choice_view.close()
	if _choice != null and not _choice_home.is_empty() and not keep_frame:
		_leave_opening_frame()
	_choice = null
	_choice_leaving = false
	_choice_landed = false

## Der EINE harte Aufräum-Pfad (Laufwechsel, verlorene Auswahl): alles fort, auch
## Landefläche und Loch, die Kamera heim. Eine noch offene Auswahl bleibt in GameRun
## und öffnet neu.
func _settle_pack_openings() -> void:
	_drop_pool_pin()
	_settle_case_show()
	if _luck_at != LUCK_PIT:
		_luck_die_home_hard()  # in der Wurfgrube gehört er dem Beutel
	_settle_case_flights()
	_settle_card_carries()
	_drop_bought_case()
	_drop_case_ground()
	if run == null:
		_burst_seen.clear()
	else:
		_burst_seen = _burst_seen.filter(func(c: PackChoice) -> bool:
			return run.pending_pack_choices.has(c))
	if _choice != null:
		_finish_pack_choice()
	_end_assign_gesture()
	_restore_assign_marks()
	if not _choice_home.is_empty():
		_leave_opening_frame()
	# Die Zone steht ohne Fahrt in dem Zustand, den eine noch offene Auswahl verlangt.
	if pack_choice_view != null and table_screen != null:
		_zone_swapped = _opening_in_use() and not _transferring
		_seat_zone_hard()

## Das Kleingedruckte hat den Kaufpreis zurückgegeben: er fährt vom Kaufknopf in
## das Chip-Tray. Rein visuell - gebucht hat purchase_pack, sonst zahlte eine
## verpasste Ankunft den Spieler nie aus.
func _on_pack_refunded(from_px: Vector2, amount: int) -> void:
	if table_screen == null or amount <= 0:
		return
	_sfx(&"shop_refund")
	var launched := run
	# Farbe wie bei jedem Geld-Kometen: die GRÖSSTE Stückelung des Betrags -
	# denomination_color(6) gäbe es als Chip nicht und liefe weiß.
	var rank := _money_rank(amount)
	var chip_color := ChipStackView.denomination_color(ChipTrayView.VALUES[rank])
	var travel := table_screen.shop_refund_comet(from_px, _money_trail_color(chip_color), rank)
	if travel <= 0.0:
		return
	await get_tree().create_timer(travel).timeout
	if run != launched or table_screen == null or table_screen.treasure_window == null:
		return
	table_screen.treasure_window.glint()
	table_screen.treasure_window.flash_entry(rank, chip_color)

## Volles Magazin: eine Prämie ist zu Geld zerfallen, statt still zu verschwinden.
## Gebucht hat GameRun beim Gewähren (book first, fly afterwards) - hier fährt nur
## das Geld ins Chip-Tray, in derselben Chip-Grammatik wie jede andere Gutschrift.
## round_end nimmt die lange Rundenende-Bahn (Charm-Pad -> Tray), sonst die kurze
## Hub-Bahn. Liefert die Flugzeit.
func _fly_pack_fizzle(from_px: Vector2, amount: int, round_end := false) -> float:
	if table_screen == null or amount <= 0:
		return 0.0
	var launched := run
	var rank := _money_rank(amount)
	var chip_color := ChipStackView.denomination_color(ChipTrayView.VALUES[rank])
	var trail := _money_trail_color(chip_color)
	var travel := table_screen.charm_money_comet(from_px, trail, rank) if round_end \
		else table_screen.shop_refund_comet(from_px, trail, rank)
	if travel <= 0.0:
		return 0.0
	table_screen.spawn_gain_number(from_px, "+%d$" % amount, TableScreen.SIDE_MONEY_COLOR)
	get_tree().create_timer(travel).timeout.connect(func() -> void:
		if run != launched or table_screen == null or table_screen.treasure_window == null:
			return
		table_screen.treasure_window.glint()
		table_screen.treasure_window.flash_entry(rank, chip_color))
	return travel

## Takt der Würfel-Prämie: das Siegel ploppt auf, steht kurz, dann fährt der Komet.
const REWARD_POP_TIME := 0.32
const REWARD_HOLD := 0.7
const REWARD_SHRINK_TIME := 0.18

## Reveal einer Würfel-Prämie (Stresstest): über der Hub-Mitte steht das Würfel-
## Siegel, dann fährt der Würfel bis ins AUSGABEFACH, wo er durch den Fachboden
## steigt. Rein visuell - der Würfel ist längst gebucht.
## Mehrere Prämien-Würfel nacheinander - eine zweite Zeremonie überholt die erste nie.
func _play_reward_dice_ceremony(dice: Array[DieDefinition]) -> void:
	var launched := run
	for die in dice:
		if run != launched:
			_land_pending_die(die)
			continue
		await _play_reward_die_ceremony(die)

func _play_reward_die_ceremony(die: DieDefinition) -> void:
	if table_screen == null or table_screen.hub == null or die == null:
		if table_screen != null:
			table_screen.celebrate_workshop_delivery(CasinoStyle.GOLD_INTENSE)
		return
	var launched := run
	_clear_reward_overlay()  # eine zweite Prämie überholt die erste nie
	# Der Würfel wird ZURÜCKGEHALTEN: er liegt schon im Fach, aber sein Körper
	# wartet auf seinen Kometen.
	if ausgabefach != null and is_instance_valid(ausgabefach):
		ausgabefach.expect_arrival(die)
	var icon := _build_reward_overlay()
	var overlay := _reward_overlay

	await get_tree().process_frame  # Pivot braucht das fertige Layout
	if run != launched or not is_instance_valid(overlay):
		_drop_reward_overlay(overlay)
		_land_pending_die(die)
		return
	icon.pivot_offset = icon.size * 0.5
	var pop := create_tween()
	var grow := pop.tween_property(icon, "scale", Vector2.ONE, REWARD_POP_TIME)
	grow.set_trans(Tween.TRANS_BACK)
	grow.set_ease(Tween.EASE_OUT)
	await get_tree().create_timer(REWARD_POP_TIME + REWARD_HOLD).timeout
	if run != launched or not is_instance_valid(overlay) or table_screen == null:
		_drop_reward_overlay(overlay)
		_land_pending_die(die)
		return

	var from_px := _reward_icon_center(overlay, icon)
	var shrink := create_tween()
	var fade := shrink.tween_property(icon, "scale", Vector2.ZERO, REWARD_SHRINK_TIME)
	fade.set_trans(Tween.TRANS_BACK)
	fade.set_ease(Tween.EASE_IN)
	var travel := _fly_reward_die_to_fach(from_px, die)
	await get_tree().create_timer(maxf(travel, 0.05)).timeout
	_drop_reward_overlay(overlay)
	if run == launched and table_screen != null:
		table_screen.celebrate_workshop_delivery(CasinoStyle.GOLD_INTENSE)

## Der Prämien-Würfel: Siegel -> Meteor-Bogen in die Schale, wo er durch den
## Fachboden steigt. Liefert die Flugzeit. Ohne Schale fährt nichts - der Würfel
## liegt trotzdem längst hinterlegt (gebucht vor dem Licht).
func _fly_reward_die_to_fach(from_px: Vector2, def: DieDefinition) -> float:
	if table_screen == null or def == null \
			or ausgabefach == null or not is_instance_valid(ausgabefach):
		return 0.0
	var rect := _fach_rect_px()
	if rect.size.x <= 0.0:
		ausgabefach.deliver(def)  # keine Schale gemessen: er steht einfach da
		return 0.0
	var launched := run
	var travel := table_screen.fach_delivery_comet(from_px, SLOT_DIE_COLOR, rect.get_center())
	get_tree().create_timer(maxf(travel, 0.05)).timeout.connect(func() -> void:
		if run == launched and is_instance_valid(ausgabefach):
			ausgabefach.deliver(def))
	return travel

## Ein Abbruch mitten in der Zeremonie darf keinen Würfel unsichtbar lassen.
func _land_pending_die(def: DieDefinition) -> void:
	if def != null and ausgabefach != null and is_instance_valid(ausgabefach):
		ausgabefach.deliver(def)

## Baut das Würfel-Siegel über der Hub-Mitte und liefert seine Kachel. Alles
## ignoriert die Maus - der Tisch leitet Klicks weiter.
func _build_reward_overlay() -> Control:
	var hub := table_screen.hub
	var u := maxf(hub.size.x, 200.0) / 100.0
	_reward_overlay = Control.new()
	_reward_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_reward_overlay.position = hub.position
	_reward_overlay.size = hub.size
	table_screen.add_child(_reward_overlay)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_reward_overlay.add_child(center)

	var side := u * 13.0
	var tint: Color = PackIconRenderer.COLORS.get(PackIconRenderer.SEAL_DIE, CasinoStyle.GOLD_INTENSE)
	var tile := Control.new()
	tile.custom_minimum_size = Vector2(side, side)
	tile.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tile.scale = Vector2.ZERO  # unsichtbar bis zum Pop (kein Aufblitzen)

	var disc := CasinoStyle.glow_disc(tint, 0.0)
	disc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	disc.offset_left = -side * 0.175
	disc.offset_top = -side * 0.175
	disc.offset_right = side * 0.175
	disc.offset_bottom = side * 0.175
	tile.add_child(disc)

	var seal := PackIconRenderer.for_type(PackIconRenderer.SEAL_DIE)
	seal.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tile.add_child(seal)
	center.add_child(tile)
	return tile

## Mitte der Siegel-Kachel in Display-Pixeln (Start des Kometen). Untypisiert aus
## demselben Grund wie _drop_reward_overlay.
func _reward_icon_center(overlay, icon) -> Vector2:
	if not is_instance_valid(overlay) or not is_instance_valid(icon):
		return table_screen.hub.position + table_screen.hub.size * 0.5
	return overlay.position + icon.global_position - overlay.global_position + icon.size * 0.5

## Räumt NUR die übergebene Auslage weg - eine inzwischen aufgebaute neue bleibt.
## Das Argument ist bewusst untypisiert: ein freigegebenes Objekt scheitert schon
## an der Typprüfung des Parameters - is_instance_valid käme nie zum Zug.
func _drop_reward_overlay(overlay) -> void:
	if is_instance_valid(overlay):
		overlay.queue_free()
	if _reward_overlay == overlay:
		_reward_overlay = null

func _clear_reward_overlay() -> void:
	_drop_reward_overlay(_reward_overlay)

## Räumt einen schwebenden Würfel ab und löst alles, was noch auf ihn zeigt. War
## er herangeholt, fährt die Kamera mit zurück - sie stünde sonst vor nichts.
func _free_stage(stage: FloatingDie) -> void:
	if stage == null or not is_instance_valid(stage):
		return
	if grabbed_stage == stage:
		grabbed_stage = null
	if focused_stage == stage:
		focused_stage = null  # der Sterbende bekommt keine Ruhelage mehr
		_leave_die_focus()
	stage.queue_free()

## Klick auf einen Warteschlangen-Würfel: startet einen POTENZIELLEN
## Umsortier-Drag; ob es ein Drag oder nur ein folgenloser Klick wird, entscheidet
## REORDER_DRAG_THRESHOLD beim Loslassen. Die Warteschlange gehört der Grube -
## ihr Dossier zeigt das Netzfeld dort, nicht die Werkbank.
func _try_start_queue_reorder(screen_pos: Vector2) -> bool:
	var result := _ray_pick(screen_pos, DiceTrayView.SLOT_PICK_LAYER)
	if result.is_empty():
		return false
	var index: int = queue_tray_view.find_slot_index(result.collider)
	if index == -1:
		return false
	reorder_drag_index = index
	reorder_drag_start_pos = screen_pos
	reorder_is_dragging = false
	return true

## Maus-Bewegung/-Loslassen während eines Umsortier-Drags: Rechtsklick bricht
## ab; Bewegung über den Schwellwert hebt den Würfel an; Loslassen ohne Bewegung
## lässt ihn liegen.
func _handle_reorder_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT:
		_cancel_reorder_drag()
		return

	if event is InputEventMouseMotion:
		if not reorder_is_dragging and event.position.distance_to(reorder_drag_start_pos) > REORDER_DRAG_THRESHOLD:
			reorder_is_dragging = true
			_begin_reorder_drag()
		if reorder_is_dragging:
			_update_reorder_drag(event.position)
		return

	if event is InputEventMouseButton and not event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if reorder_is_dragging:
			_finish_reorder_drag(event.position)
		reorder_drag_index = -1
		reorder_is_dragging = false

## Umlegen im Pool-Tray: Drücken merkt sich den Würfel, Loslassen über einem
## anderen SETZT ihn dort ein (die anderen rücken auf). Nur im Werkbank-Fenster
## (vor der Unterschrift bzw. im Laden) - danach ist der Vorrat für die Runde
## gestellt. Die Ablage bleibt außen vor: _return_dice_to_pool_tray leert sie zum
## Ladenbeginn, in der Werkbank-Zeit liegt dort also ohnehin nichts.
## Erst der Weg entscheidet: gezogen wird umgelegt, bloß getippt geht das Dossier
## des Würfels auf.
func _try_start_pool_tray_drag(screen_pos: Vector2) -> bool:
	# Und nur, solange das Tray überhaupt STEHT - versenkt gibt es nichts zu greifen.
	if run == null or _dice_editing_locked() or not _pool_standing:
		return false
	# An der POOL- und an der WERKSTATT-Station (und in der Freikamera) wählt der Tipp
	# zum Ansehen; von überall sonst fällt der Druck zum Zoom-Klick durch.
	if not _felt_pick_live(CameraRig.Mode.POOL) and not _felt_pick_live(CameraRig.Mode.WORKSHOP):
		return false
	var index := _pool_tray_slot_at(screen_pos)
	if index < 0:
		return false
	tray_drag_index = index
	tray_drag_start_pos = screen_pos
	tray_is_dragging = false
	camera_rig.set_tilt_locked(true)
	return true

# --- Der BLOCK-TAUSCH: eine Reihe am Seitenband der Fassung auf eine andere ziehen ---

func _block_swap_live() -> bool:
	if run == null or _dice_editing_locked() or not _pool_standing or _deck_glass:
		return false
	if pool_feeder_sled == null or not is_instance_valid(pool_feeder_sled) or pool_feeder_sled.swapping():
		return false
	if _exchange_forced() or _pack_choice_modal() or not deck_shift_ghosts.is_empty():
		return false
	return _felt_pick_live(CameraRig.Mode.POOL) or _felt_pick_live(CameraRig.Mode.WORKSHOP)

## Der Zeiger in den Koordinaten der Fassung (null = keine Fassung).
func _feeder_local(screen_pos: Vector2) -> Variant:
	if pool_feeder_frame == null or not is_instance_valid(pool_feeder_frame):
		return null
	var hit: Variant = _mouse_on_plane(screen_pos,
		pool_feeder_frame.global_position.y + PoolFeederFrame.FRAME_TOP)
	if hit == null:
		return null
	return pool_feeder_frame.to_local(hit)

func _block_grip_under_pointer() -> int:
	if not _block_swap_live() or tray_drag_index != -1:
		return -1
	var local: Variant = _feeder_local(get_viewport().get_mouse_position())
	return pool_feeder_frame.grip_row(local) if local != null else -1

## Der Block, dessen Würfel in dieser Reihe des Trays sitzen (-1 = leer).
func _block_of_row(row: int) -> int:
	for k in pool_tray_view.columns:
		var slot := row * pool_tray_view.columns + k
		if slot < pool_tray_view.slot_defs.size() and pool_tray_view.slot_defs[slot] != null:
			var seat := run.owned_pool.find(pool_tray_view.slot_defs[slot])
			if seat >= 0:
				return run.block_of(seat)
	return -1

func _try_start_block_drag(screen_pos: Vector2) -> bool:
	if not _block_swap_live() and not _block_tap_live():
		return false
	var local: Variant = _feeder_local(screen_pos)
	var row: int = pool_feeder_frame.grip_row(local) if local != null else -1
	if row < 0 or _block_of_row(row) < 0:
		return false
	block_drag_row = row
	block_drag_over = row
	block_drag_start = screen_pos
	camera_rig.set_tilt_locked(true)
	return true

func _handle_block_drag_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed \
			and event.button_index == MOUSE_BUTTON_RIGHT:
		_end_block_drag()
		return
	if event is InputEventMouseMotion:
		var local: Variant = _feeder_local(event.position)
		block_drag_over = pool_feeder_frame.row_at(local) if local != null else -1
		return
	if event is InputEventMouseButton and not event.pressed \
			and event.button_index == MOUSE_BUTTON_LEFT:
		var from := block_drag_row
		var to := block_drag_over
		var tapped := (event as InputEventMouseButton).position.distance_to(block_drag_start) \
			<= REORDER_DRAG_THRESHOLD
		_end_block_drag()
		if to >= 0 and to != from and _block_swap_live():
			_swap_block_rows(from, to)
		elif to == from and tapped and _block_tap_live():
			_toggle_block_view(from)

func _end_block_drag() -> void:
	block_drag_row = -1
	block_drag_over = -1
	camera_rig.release_tilt_immediately()

# --- Die BLOCK-AUSKUNFT: der Zeiger am Seitenband zeigt den Block, ein Tipp heftet ihn an ---

## Die Reihe, deren Seitenband unter dem Zeiger liegt (-1 = keine, auch hinter dem letzten Block).
func _block_row_under_pointer() -> int:
	if _block_view_row >= 0 or not _block_view_allowed() or tray_drag_index != -1:
		return -1
	var local: Variant = _feeder_local(get_viewport().get_mouse_position())
	var row: int = pool_feeder_frame.grip_row(local) if local != null else -1
	return row if row >= 0 and _block_of_row(row) >= 0 else -1

## Die Reihe, deren Reiter golden steht: der gezeigte Block.
func _block_shown_row() -> int:
	return _block_view_row

## Die sechs Würfel des Blocks einer Reihe in Sitz-Reihenfolge; null = leerer Sitz (Labor).
func _block_dice_of_row(row: int) -> Array:
	var block := _block_of_row(row) if row >= 0 else -1
	if block < 0 or run == null:
		return []
	var out: Array = []
	for k in GameRun.BLOCK_SIZE:
		var index := block * GameRun.BLOCK_SIZE + k
		var die: DieDefinition = run.owned_pool[index] if index < run.owned_pool.size() else null
		out.append(null if die == null or run.die_in_labor(die) else die)
	return out

# --- Die BLOCK-ANSICHT: ein Tipp aufs Seitenband legt den Block in die AUSLAGE ----------
# Die Zone verwandelt sich wie bei einer Öffnung, die Würfel fliegen im Trage-Bogen von
# ihren Sitzen in die Buchten (die Sitze bleiben leer) und beim Schließen heim. MODAL in
# einem temporären Rahmen Pool ∪ Zone; Endzustand zuerst, _block_view_gen ist die Marke.

const BLOCK_VIEW_FLIGHT := 0.45
const BLOCK_VIEW_PEAK := 2.2
## Der gezeigte Block (Reihe des Trays, -1 = keine Ansicht).
var _block_view_row := -1
var _block_view_gen := 0
var _block_view_flown := false
var _block_view_home := {}
## Die Würfel in der Auslage bzw. auf dem Heimweg: Definition → Körper.
var _block_view_ghosts := {}
var _block_view_homing := {}

## Darf die Block-Ansicht stehen? Nie im Raster, im Zwang, in einer Öffnung, im Einbau, in
## der Wahl des Labors oder der Deal-Wahl und nur, solange der Vorrat steht.
func _block_view_allowed() -> bool:
	if run == null or not _pool_standing or _deck_glass or camera_rig.die_focus:
		return false
	if pool_feeder_frame == null or not is_instance_valid(pool_feeder_frame):
		return false
	if _exchange_forced() or _pack_choice_modal() or _case_bought != null \
			or run.current_pack_choice() != null or _labor_picking or _deal_desk_live():
		return false
	return not _part_install_forced() and not _install_seating

## Darf ein Tipp am Seitenband die Ansicht öffnen? An Pool- und Werkstatt-Station.
func _block_tap_live() -> bool:
	if not _block_view_allowed() or tray_drag_index != -1:
		return false
	return _felt_pick_live(CameraRig.Mode.POOL) or _felt_pick_live(CameraRig.Mode.WORKSHOP)

func _toggle_block_view(row: int) -> void:
	if row == _block_view_row:
		_close_block_view()
	elif _block_dice_of_row(row).is_empty():
		return
	else:
		_open_block_view(row)

## Öffnet die Ansicht (oder wechselt den Block ohne Fahrt der Zone).
func _open_block_view(row: int) -> void:
	if not _block_view_allowed() or _opening_rect.size.x <= 0.0:
		return
	var switching := _block_view_row >= 0
	_block_view_row = row
	_block_view_gen += 1
	_send_block_dice_home(false)
	var block := _block_of_row(row)
	var labor := []
	for k in GameRun.BLOCK_SIZE:
		var index := block * GameRun.BLOCK_SIZE + k
		var die: DieDefinition = run.owned_pool[index] if index < run.owned_pool.size() else null
		labor.append(die != null and run.die_in_labor(die))
	_place_choice_window()
	pack_choice_view.podium_cell = _podium_cell_px()
	pack_choice_view.open_block(_block_dice_of_row(row), block + 1,
		Vector2.ONE * _die_edge_px(), labor)
	_block_view_flown = false
	if not switching:
		_frame_block_view()
	_sfx(&"pack_pick")

func _close_block_view() -> void:
	if _block_view_row < 0:
		return
	_block_view_row = -1
	_block_view_gen += 1
	_send_block_dice_home(false)
	if pack_choice_view != null and pack_choice_view.block_mode():
		pack_choice_view.close()
	_leave_block_frame(false)
	_sfx(&"pack_pick", 0.0, 0.75)

## Der EINE harte Weg (Laufwechsel, Öffnung, Zwang): Würfel sofort heim, Fenster zu.
## hand_over reicht die gemerkte Kamera-Lage an die Öffnung weiter.
func _close_block_view_hard(hand_over := false) -> void:
	var was := _block_view_row >= 0
	_block_view_row = -1
	_block_view_gen += 1
	_send_block_dice_home(true)
	if pack_choice_view != null and pack_choice_view.block_mode():
		pack_choice_view.close()
	if was:
		_leave_block_frame(hand_over)

## Je Bild: was nicht mehr stehen darf, schließt hart; steht die Zone, fliegen die Würfel ein.
func _sync_block_view() -> void:
	# Die Sitze des gezeigten Blocks sind leer (seine Würfel liegen in der Auslage) - gefragt
	# wird darum nur, ob die Ansicht stehen darf.
	if _block_view_row >= 0 and not _block_view_allowed():
		_close_block_view_hard()
		return
	if _block_view_row < 0 or _block_view_flown or _zone_riding() or not _zone_picture_open:
		return
	_block_view_flown = true
	var centers := pack_choice_view.slot_centers()
	var block := pack_choice_view.block_dice()
	for i in mini(block.size(), centers.size()):
		var def := block[i] as DieDefinition
		if def == null or _block_view_homing.has(def):
			continue
		var slot := pool_tray_view.slot_defs.find(def)
		if slot < 0:
			continue
		var ghost := FloatingDie.build_ghost(def)
		add_child(ghost)
		(ghost.get_node("RigidBody3D/Faces") as DieFaceDisplay).set_pool_enabled(false)
		var from := pool_tray_view.slot_home_position(slot, true)
		ghost.global_position = from
		ghost.set_meta("slot", slot)
		_block_view_ghosts[def] = ghost
		_arc_block_die(ghost, from, table_screen.pixel_to_world(centers[i])
			+ Vector3.UP * PACK_DIE_REST, Callable())
	_refresh_dice_trays()

## Die Würfel der Auslage fliegen heim (hard: sofort, ohne Flug).
func _send_block_dice_home(hard: bool) -> void:
	for def: DieDefinition in _block_view_ghosts.keys():
		var ghost: Node3D = _block_view_ghosts[def]
		_block_view_ghosts.erase(def)
		if hard or not is_instance_valid(ghost) or pool_tray_view == null:
			if is_instance_valid(ghost):
				ghost.queue_free()
			continue
		var stale: Node3D = _block_view_homing.get(def)
		if stale != null and is_instance_valid(stale):
			stale.queue_free()
		_block_view_homing[def] = ghost
		var home := pool_tray_view.slot_home_position(int(ghost.get_meta("slot", 0)), true)
		_arc_block_die(ghost, ghost.global_position, home, func() -> void:
			if _block_view_homing.get(def) == ghost:
				_block_view_homing.erase(def)
				ghost.queue_free()
				_refresh_dice_trays())
	if hard:
		for def: DieDefinition in _block_view_homing.keys():
			var ghost: Node3D = _block_view_homing[def]
			if is_instance_valid(ghost):
				ghost.queue_free()
		_block_view_homing.clear()
	_refresh_dice_trays()

## Ein Trage-Bogen über dem Tisch (Spieler-Zug: der Blick in den Block).
func _arc_block_die(ghost: Node3D, from: Vector3, to: Vector3, done: Callable) -> void:
	var tween := ghost.create_tween()
	tween.tween_method(func(t: float) -> void:
		if is_instance_valid(ghost):
			ghost.global_position = from.lerp(to, t) + Vector3.UP * BLOCK_VIEW_PEAK * 4.0 * t * (1.0 - t),
		0.0, 1.0, BLOCK_VIEW_FLIGHT).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	if done.is_valid():
		tween.finished.connect(done)

## Liegt ein Würfel gerade in der Auslage oder fliegt heim? Sein Sitz bleibt dann leer.
func _block_view_holds(def: DieDefinition) -> bool:
	return _block_view_ghosts.has(def) or _block_view_homing.has(def)

## Der temporäre Rahmen: Pool ∪ Zone ∪ Display-Schacht, oben bündig, ohne Moduswechsel;
## die Lage davor wird gemerkt.
func _frame_block_view() -> void:
	if _block_view_home.is_empty():
		_block_view_home = camera_rig.camera_pose()
	camera_rig.set_tilt_locked(true)
	var rect := _zone_with_lift()
	var pool := _deck_glass_rect().abs()
	if pool.size.x > 0.0 and pool.size.y > 0.0:
		rect = rect.merge(pool.grow_individual(_die_edge_px() * PACK_DICE_FRAME_POOL_SEAM,
			0.0, 0.0, 0.0))
	_frame_snug(rect, PACK_DICE_FRAME_MARGIN)

func _leave_block_frame(hand_over: bool) -> void:
	var home := _block_view_home
	_block_view_home = {}
	if home.is_empty():
		return
	if hand_over and _choice_home.is_empty():
		_choice_home = home
		return
	camera_rig.release_tilt_immediately()
	camera_rig.restore_pose(home)

## Der Modal-Weg: Rechtsklick schließt, ein Tipp aufs Seitenband wechselt bzw. schließt,
## sonst bekommt allein die Auslage den Zeiger.
func _handle_block_view_input(event: InputEvent) -> void:
	var mouse := event as InputEventMouse
	if mouse == null or table_screen == null:
		return
	var button := mouse as InputEventMouseButton
	if button != null and button.pressed and button.button_index == MOUSE_BUTTON_RIGHT:
		_close_block_view()
		return
	if button != null and button.button_index != MOUSE_BUTTON_LEFT:
		return
	if button != null and button.pressed:
		var local: Variant = _feeder_local(button.position)
		var row: int = pool_feeder_frame.grip_row(local) if local != null else -1
		if row >= 0 and (row == _block_view_row or _block_of_row(row) >= 0):
			_toggle_block_view(row)
			return
	if camera_rig.is_animating:
		return
	var pixel := _screen_pixel(mouse.position)
	if pixel.x < 0.0 or not _screen_forwards_pixel(pixel, button != null):
		last_screen_pixel = Vector2(-1, -1)
		return
	var forwarded := mouse.duplicate() as InputEventMouse
	forwarded.position = pixel
	forwarded.global_position = pixel
	if forwarded is InputEventMouseMotion:
		forwarded.relative = (pixel - last_screen_pixel) if last_screen_pixel.x >= 0.0 \
			else Vector2.ZERO
	last_screen_pixel = pixel
	table_screen.push_input(forwarded)

## Zwei Reihen des Vorrats tauschen als ganze Blöcke (false = abgelehnt).
func _swap_block_rows(from_row: int, to_row: int) -> bool:
	var a := _block_of_row(from_row)
	var b := _block_of_row(to_row)
	if a < 0 or b < 0 or not run.swap_blocks(a, b):
		return false
	pool_feeder_sled.swap_rows(from_row, to_row)
	_sync_pool_feeder()
	_sfx(&"pool_latch")
	return true

func _handle_tray_drag_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed \
			and event.button_index == MOUSE_BUTTON_RIGHT:
		if tray_is_dragging:
			_animate_tray_snapback()
		_end_tray_drag()
		return
	if event is InputEventMouseMotion:
		# Erst der Weg macht die Geste - der Würfel verlässt seinen Platz erst
		# ab dem Schwellwert, damit ein bloßer Klick nichts anfasst.
		if not tray_is_dragging \
				and event.position.distance_to(tray_drag_start_pos) > REORDER_DRAG_THRESHOLD:
			tray_is_dragging = true
			_begin_tray_drag()
		if tray_is_dragging:
			_update_tray_drag(event.position)
		return
	if event is InputEventMouseButton and not event.pressed \
			and event.button_index == MOUSE_BUTTON_LEFT:
		if tray_is_dragging:
			_finish_tray_drag(event.position)
			return
		# Nur getippt: der Tipp wählt den Zielwürfel der Serie, er fährt per
		# Bühnen-Fahrt auf das Podest der Werkbank.
		var tapped: DieDefinition = pool_tray_view.slot_defs[tray_drag_index]
		_end_tray_drag()
		_note_pool_tap()
		_choose_workshop_target(tapped)

## Die Wahl VOR einem Pool-Tipp - ein folgender Doppelklick nimmt den Tipp zurück.
var _pool_tap_undo: Dictionary = {}
const POOL_TAP_UNDO_MS := 1000

func _note_pool_tap() -> void:
	var workshop: WorkshopView = table_screen.workshop_window if table_screen != null else null
	if workshop == null or not is_instance_valid(workshop):
		_pool_tap_undo = {}
		return
	_pool_tap_undo = {"index": workshop.chosen_index(), "at": Time.get_ticks_msec()}

## Der DOPPELKLICK aufs Pool-Feld öffnet das RASTER (true = verbraucht) - unter derselben
## Bedingung, unter der am Vorrat gerührt werden darf.
func _try_pool_double_click(event: InputEvent) -> bool:
	var button := event as InputEventMouseButton
	if button == null or not button.pressed or not button.double_click \
			or button.button_index != MOUSE_BUTTON_LEFT:
		return false
	if _deck_glass or _exchange_forced() or _pack_choice_modal() or not _fach_swap_live() \
			or camera_rig.workshop_close or camera_rig.die_focus:
		return false
	var field := _deck_glass_rect()
	var pixel := _screen_pixel(button.position)
	if field.size.x <= 0.0 or pixel.x < 0.0 or not field.has_point(pixel):
		return false
	_undo_pool_tap()
	_sfx(&"raster_toggle")
	_open_deck_glass(true)
	return true

## Der erste Klick des Doppelklicks hat schon gewählt - zurück auf die Wahl davor.
func _undo_pool_tap() -> void:
	var undo := _pool_tap_undo
	_pool_tap_undo = {}
	if undo.is_empty() or Time.get_ticks_msec() - int(undo["at"]) > POOL_TAP_UNDO_MS:
		return
	var workshop: WorkshopView = table_screen.workshop_window if table_screen != null else null
	if workshop == null or not is_instance_valid(workshop):
		return
	var before := int(undo["index"])
	if workshop.chosen_index() == before:
		return
	if before < 0:
		workshop.clear_choice()
	else:
		workshop.choose_index(before)

## Tray-Platz unter screen_pos - über DIESELBE Maske wie Klick und Hover.
func _pool_tray_slot_at(screen_pos: Vector2) -> int:
	var result := _ray_pick(screen_pos, DiceTrayView.SLOT_PICK_LAYER)
	if result.is_empty():
		return -1
	var index: int = pool_tray_view.find_slot_index(result.collider)
	if index < 0 or index >= pool_tray_view.slot_defs.size():
		return -1
	return index if pool_tray_view.slot_defs[index] != null else -1

func _end_tray_drag() -> void:
	tray_drag_index = -1
	tray_is_dragging = false
	camera_rig.release_tilt_immediately()

## Der gegriffene Würfel verlässt seinen Platz: der Slot wird leer, ein freier
## Ghost folgt ab jetzt der Maus - dieselbe Geste wie in der Warteschlange.
func _begin_tray_drag() -> void:
	var def: DieDefinition = pool_tray_view.slot_defs[tray_drag_index]
	pool_tray_view.set_slot_visible(tray_drag_index, false)
	tray_drag_ghost = _spawn_deck_ghost(def)
	tray_drag_ghost.global_position = pool_tray_view.slot_global_position(tray_drag_index) \
		+ Vector3.UP * REORDER_LIFT_HEIGHT

func _update_tray_drag(screen_pos: Vector2) -> void:
	if tray_drag_ghost == null:
		return
	var hit: Variant = _mouse_on_plane(screen_pos,
		pool_tray_view.global_position.y + _pool_rest() + REORDER_LIFT_HEIGHT)
	if hit != null:
		tray_drag_ghost.global_position = hit

## Loslassen: über einem anderen belegten Platz tauschen die beiden,
## sonst gleitet der Ghost auf seinen alten Platz zurück.
func _finish_tray_drag(screen_pos: Vector2) -> void:
	var from_slot := tray_drag_index
	var to_slot := _pool_tray_slot_at(screen_pos)
	var from_pool := -1
	var to_pool := -1
	if to_slot >= 0 and to_slot != from_slot:
		from_pool = run.owned_pool.find(pool_tray_view.slot_defs[from_slot])
		to_pool = run.owned_pool.find(pool_tray_view.slot_defs[to_slot])
	if from_pool >= 0 and to_pool >= 0:
		_animate_tray_swap(from_slot, to_slot, from_pool, to_pool)
	else:
		_animate_tray_snapback()
	_end_tray_drag()

## Kein gültiges Ziel: der Ghost gleitet sichtbar auf seinen Platz zurück.
func _animate_tray_snapback() -> void:
	var ghost := tray_drag_ghost
	tray_drag_ghost = null
	if ghost == null:
		_refresh_dice_trays()
		return
	var home := pool_tray_view.slot_global_position(tray_drag_index)
	var tween := create_tween()
	tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(ghost, "global_position", home, DECK_SHIFT_DURATION)
	tween.tween_callback(func() -> void:
		ghost.queue_free()
		_refresh_dice_trays())

## Tausch im Pool-Tray: der gezogene Würfel und der unter ihm wechseln die Sitze.
## Die Ghosts stehen VOR der Buchung - sie halten den pool_changed-Refresh an.
func _animate_tray_swap(from_slot: int, to_slot: int, from_pool: int, to_pool: int) -> void:
	_cancel_deck_shift()
	var carried := tray_drag_ghost
	tray_drag_ghost = null
	var other := _spawn_deck_ghost(pool_tray_view.slot_defs[to_slot])
	other.global_position = pool_tray_view.slot_global_position(to_slot)
	pool_tray_view.set_slot_visible(to_slot, false)
	deck_shift_ghosts.append(carried)
	deck_shift_ghosts.append(other)
	var swapped := run.swap_pool(from_pool, to_pool)
	var targets: Array[Vector3] = [
		pool_tray_view.slot_global_position(to_slot if swapped else from_slot),
		pool_tray_view.slot_global_position(from_slot if swapped else to_slot)]
	deck_shift_tween = create_tween()
	deck_shift_tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	deck_shift_tween.set_parallel(true)
	for i in deck_shift_ghosts.size():
		deck_shift_tween.tween_property(deck_shift_ghosts[i], "global_position", targets[i], DECK_SHIFT_DURATION)
	deck_shift_tween.chain().tween_callback(_finish_deck_shift)

## Bewegung/Loslassen in der Grube: unter dem Schwellwert bleibt es ein
## Auswahl-Klick, darüber wird die Reihe umgelegt. Rechtsklick bricht ab.
func _handle_pit_drag_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed \
			and event.button_index == MOUSE_BUTTON_RIGHT:
		_end_pit_drag()
		return
	if event is InputEventMouseMotion:
		if not pit_is_dragging \
				and event.position.distance_to(pit_drag_start_pos) > REORDER_DRAG_THRESHOLD:
			pit_is_dragging = true
		if pit_is_dragging:
			_drag_pit_die_to(event.position)
		return
	if event is InputEventMouseButton and not event.pressed \
			and event.button_index == MOUSE_BUTTON_LEFT:
		if not pit_is_dragging:
			# Nur getippt: der alte Auswahl-Klick.
			dice.set_selected(pit_drag_index, not dice.selected[pit_drag_index])
			_line_up_settled_dice()  # Reihe gleitet in ihre neue Ordnung
			_refresh_ui()  # Kombination/Basis folgen der Auswahl sofort
			_update_charm_badges()  # Runde-Sache-Summe folgt der Auswahl
		_end_pit_drag()

## Schiebt den gezogenen Würfel an die Stelle unter dem Zeiger. EINFÜGEN, nicht
## Tauschen: die Reihe rückt auf, damit sich eine Hand umlegen lässt, ohne dass
## zwei Würfel die Plätze wechseln.
func _drag_pit_die_to(screen_pos: Vector2) -> void:
	var target := _pit_row_slot_at(screen_pos)
	var from := player_order.find(pit_drag_index)
	if target < 0 or from < 0 or target == from:
		return
	player_order.remove_at(from)
	player_order.insert(clampi(target, 0, player_order.size()), pit_drag_index)
	_line_up_settled_dice()  # die Reihe rendert die neue Ansage
	_refresh_ui()  # die Vorschau zählt ab jetzt in der neuen Reihenfolge

## Platz in der Reihe unter screen_pos: die Reihe läuft entlang Welt-Z, also
## entscheidet der projizierte Abstand zur Reihenmitte.
func _pit_row_slot_at(screen_pos: Vector2) -> int:
	if player_order.is_empty():
		return -1
	var hit: Variant = _mouse_on_plane(screen_pos, dice.bodies[player_order[0]].global_position.y)
	if hit == null:
		return -1
	var point: Vector3 = hit
	var span := PIT_TOP_ROW_SPACING * float(player_order.size() - 1)
	var start := DicePit.PIT_CENTER.z - span * 0.5
	var raw := (point.z - start) / PIT_TOP_ROW_SPACING
	return clampi(int(round(raw)), 0, player_order.size() - 1)

func _end_pit_drag() -> void:
	pit_drag_index = -1
	pit_is_dragging = false
	camera_rig.release_tilt_immediately()
	_line_up_settled_dice()

## Versteckt den Original-Slot; ein freier Ghost-Würfel folgt ab jetzt der Maus.
func _begin_reorder_drag() -> void:
	var def: DieDefinition = queue_tray_view.slot_defs[reorder_drag_index]
	queue_tray_view.set_slot_visible(reorder_drag_index, false)
	reorder_ghost = _spawn_deck_ghost(def)
	reorder_ghost.global_position = queue_tray_view.slot_global_position(reorder_drag_index) + Vector3.UP * REORDER_LIFT_HEIGHT

func _update_reorder_drag(screen_pos: Vector2) -> void:
	if reorder_ghost == null:
		return
	var hit: Variant = _mouse_on_plane(screen_pos, queue_tray_view.global_position.y + DiceTrayView.FLOAT_HEIGHT + REORDER_LIFT_HEIGHT)
	if hit != null:
		reorder_ghost.global_position = hit

## Loslassen: bei gültigem Zielslot umsortieren (betroffene Würfel gleiten),
## sonst zurück zum ursprünglichen Slot gleiten.
func _finish_reorder_drag(screen_pos: Vector2) -> void:
	var target_index := _nearest_queue_slot(screen_pos)
	if target_index != -1 and target_index != reorder_drag_index:
		_animate_reorder_move(reorder_drag_index, target_index)
	else:
		_animate_reorder_snapback()

func _cancel_reorder_drag() -> void:
	_animate_reorder_snapback()
	reorder_drag_index = -1
	reorder_is_dragging = false

## Bildschirmnächster belegter Warteschlangen-Slot (Projektion statt Raycast -
## der gezogene Würfel hat keine Kollision mehr); -1 außerhalb des Radius.
func _nearest_queue_slot(screen_pos: Vector2) -> int:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return -1
	var best_index := -1
	var best_dist := REORDER_DROP_RADIUS
	for i in queue_window_size:
		var slot_screen := camera.unproject_position(queue_tray_view.slot_global_position(i))
		var dist := slot_screen.distance_to(screen_pos)
		if dist < best_dist:
			best_dist = dist
			best_index = i
	return best_index

## Kein gültiges Ziel: der Ghost gleitet sichtbar zu seinem Platz zurück.
func _animate_reorder_snapback() -> void:
	if reorder_ghost == null:
		_refresh_deck_trays()
		return
	var ghost := reorder_ghost
	reorder_ghost = null
	var tween := create_tween()
	tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(ghost, "global_position", queue_tray_view.slot_global_position(reorder_drag_index), DECK_SHIFT_DURATION)
	tween.tween_callback(func() -> void:
		ghost.queue_free()
		_refresh_deck_trays()
	)

## Neuer Index eines alten Slots nach dem Verschieben from -> to (Standard
## "Element verschieben"-Semantik wie remove_at + insert).
func _queue_index_after_move(old_index: int, from_index: int, to_index: int) -> int:
	if old_index == from_index:
		return to_index
	if from_index < to_index:
		if old_index > from_index and old_index <= to_index:
			return old_index - 1
	else:
		if old_index >= to_index and old_index < from_index:
			return old_index + 1
	return old_index

## Sortiert einen Würfel im sichtbaren Warteschlangen-Fenster um (wirkt nur
## auf round_pool_kinds[next_draw_index ..]); alle betroffenen Würfel gleiten
## sichtbar - der gezogene ist schon sein eigener Ghost.
func _animate_reorder_move(from_index: int, to_index: int) -> void:
	_cancel_deck_shift()
	var lo: int = min(from_index, to_index)
	var hi: int = max(from_index, to_index)

	var old_defs: Array[DieDefinition] = []
	for i in range(lo, hi + 1):
		old_defs.append(round_pool_kinds[next_draw_index + i])

	var abs_from := next_draw_index + from_index
	var abs_to := next_draw_index + to_index
	var moved: DieDefinition = round_pool_kinds[abs_from]
	round_pool_kinds.remove_at(abs_from)
	round_pool_kinds.insert(abs_to, moved)

	deck_shift_tween = create_tween()
	deck_shift_tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	deck_shift_tween.set_parallel(true)
	for offset in old_defs.size():
		var old_index := lo + offset
		var new_index := _queue_index_after_move(old_index, from_index, to_index)
		var target_pos := queue_tray_view.slot_global_position(new_index)
		var ghost: Node3D
		if old_index == from_index:
			ghost = reorder_ghost
			reorder_ghost = null
		else:
			queue_tray_view.set_slot_visible(old_index, false)
			ghost = _spawn_deck_ghost(old_defs[offset])
			ghost.global_position = queue_tray_view.slot_global_position(old_index)
		deck_shift_ghosts.append(ghost)
		deck_shift_tween.tween_property(ghost, "global_position", target_pos, DECK_SHIFT_DURATION)
	deck_shift_tween.chain().tween_callback(_finish_deck_shift)

## Druck auf ein Laufwerk oder seine Diskette: startet eine MÖGLICHE Geste - gezogen
## sortiert um, losgelassen auf der Auswurf-Taste verkauft, sonst führt er zum Charm hin.
## Nur in Gruben-/Charm-Sicht und in der Freikamera (in der Übersicht bleibt er ein Zoom).
func _try_start_charm_reorder(screen_pos: Vector2) -> bool:
	if charm_row == null or not _table_operable():
		return false
	if not (is_pit_focused or _felt_pick_live(CameraRig.Mode.CHARMS)):
		return false
	var index := charm_row.charm_index_at_screen_pos(camera_rig, screen_pos)
	if index == -1:
		return false
	charm_drag_index = index
	charm_drag_start_pos = screen_pos
	charm_is_dragging = false
	return true

## Maus-Bewegung/-Loslassen während einer Charm-Geste.
func _handle_charm_drag_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT:
		_cancel_charm_drag()
		return

	if event is InputEventMouseMotion:
		if not charm_is_dragging and event.position.distance_to(charm_drag_start_pos) > REORDER_DRAG_THRESHOLD:
			charm_is_dragging = true
			charm_row.begin_drag(charm_drag_index)
		if charm_is_dragging:
			var at: Variant = _mouse_on_plane(event.position,
				charm_row.global_position.y + CharmRowView.DRAG_HEIGHT)
			if at != null:
				charm_row.drag_to(at)
		return

	if event is InputEventMouseButton and not event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if charm_is_dragging:
			_finish_charm_drag(event.position)
		elif charm_row.eject_index_at_screen_pos(camera_rig, event.position) == charm_drag_index:
			_sell_charm_disk(charm_drag_index)
		elif camera_rig.mode == CameraRig.Mode.CHARMS:
			_pan_zoom_to_charm(charm_drag_index)
		elif is_pit_focused or camera_rig.free_camera:
			# EIN Flug in die Charm-Sicht, mittig auf den geklickten Charm.
			camera_rig.zoom_to(CameraRig.Mode.CHARMS)
			_pan_zoom_to_charm(charm_drag_index)
		charm_drag_index = -1
		charm_is_dragging = false

## Schwenkt den Charm-Zoom mittig auf das Laufwerk i.
func _pan_zoom_to_charm(i: int) -> void:
	if table_screen == null or i < 0 or i >= table_screen.charm_reader_rects.size():
		return
	camera_rig.pan_to(table_screen.pixel_to_world(table_screen.charm_reader_rects[i].get_center()))

## Loslassen über einem anderen Laufwerk sortiert um (die Reihenfolge ist
## spielrelevant); sonst gleitet die Diskette in ihren eigenen Schlitz zurück.
func _finish_charm_drag(screen_pos: Vector2) -> void:
	var at: Variant = _mouse_on_plane(screen_pos, 0.0)
	var target_index := charm_row.drop_target(at) if at != null else -1
	var from := charm_drag_index
	charm_drag_index = -1
	charm_is_dragging = false
	if target_index != -1 and target_index != from:
		run.move_charm(from, target_index)  # charms_changed fährt die Disketten
	else:
		charm_row.end_drag()

func _cancel_charm_drag() -> void:
	if charm_is_dragging and charm_row != null:
		charm_row.end_drag()
	charm_drag_index = -1
	charm_is_dragging = false

## Die AUSWURF-TASTE: GameRun bucht, das Geld reist als Licht vom Laufwerk ins Tray,
## die Diskette springt aus dem Schlitz und der Tisch zieht sie per Hebebühne ein.
func _sell_charm_disk(index: int) -> void:
	var sold := run.charm_sell_value(index)
	var from_px := _charm_anchor_px(index)
	var disk := charm_row.release_disk(index)
	_money_comet_origin = from_px
	run.sell_charm(index)  # charms_changed baut die Reihe
	_money_comet_origin = Vector2.INF
	if sfx_bank != null:
		sfx_bank.play_money(sold, true)
	if disk != null:
		_eject_charm_disk(disk)

## Ausgeworfen: sie gleitet ganz heraus, legt sich davor auf den Tisch, und eine
## Sektion unter ihr senkt sie ein. Gebucht ist längst.
func _eject_charm_disk(disk: CharmDiskView) -> void:
	_drop_charm_sinking()
	add_child(disk)
	var at: Transform3D = disk.get_meta(&"released_at")
	disk.global_transform = at
	_charm_sinking = disk
	var out := at
	out.origin -= at.basis.x.normalized() * CharmDiskView.INSERT_DEPTH
	var rest := out
	rest.origin.y = VitrineView.FLOOR_CLEAR
	var launched := run
	var sink := func() -> void:
		if run != launched or _charm_sinking != disk:
			return
		var shaft := _charm_shaft_on(rest.origin)
		var gone := func() -> void:
			if _charm_sinking == disk:
				_drop_charm_sinking()
		if shaft == null or shaft.run_take([disk], [rest.origin], 0.0, gone) == null:
			gone.call()
	var drop := func() -> void:
		if run != launched or _charm_sinking != disk:
			return
		var fall := disk.carry_to(rest, CHARM_EJECT_DROP_TIME, 0.4)
		if fall == null:
			sink.call()
		else:
			fall.finished.connect(sink)
	var slide := disk.carry_to(out, CharmRowView.SLIDE_TIME, 0.0)
	if slide == null:
		drop.call()
	else:
		slide.finished.connect(drop)

## Die Sektion unter einer ausgeworfenen Diskette: ihr Grundriß plus Saum.
func _charm_shaft_on(at: Vector3) -> LiftShaftView:
	if table_screen == null:
		return null
	if _charm_shaft == null or not is_instance_valid(_charm_shaft):
		_charm_shaft = LiftShaftView.new("CharmShaft")
		_charm_shaft.glow_rim = false
		add_child(_charm_shaft)
		_charm_shaft.opened.connect(func(spot: Vector3, hole: Vector2) -> void:
			table_screen.set_lift_pit(TableScreen.PIT_CHARM, spot, hole))
		_charm_shaft.closed.connect(func() -> void:
			table_screen.clear_pit(TableScreen.PIT_CHARM))
	_charm_shaft.deck_skin = table_screen.display_skin()
	_charm_shaft.order_skin(PIT_SKIN)
	_charm_shaft.setup(Vector3(at.x, 0.0, at.z),
		Vector2(CharmDiskView.SIZE.x, CharmDiskView.SIZE.z) * 0.5 + Vector2.ONE * PACK_CASE_SEAM,
		maxf(VitrineView.shaft_depth(), CharmDiskView.SIZE.y * VitrineView.SHAFT_ROOM))
	return _charm_shaft

## Der EINE harte Weg aller Disketten: Auswurf fort, Sektion bündig, Reihe gesetzt,
## Laden-Disketten fort, ein fliegender Kauf steckt.
func _settle_charm_disks_hard() -> void:
	_drop_charm_sinking()
	_cancel_charm_drag()
	for charm: Charm in _incoming_charm_disks:
		var disk: CharmDiskView = _incoming_charm_disks[charm]
		if is_instance_valid(disk):
			disk.queue_free()
	_incoming_charm_disks.clear()
	_drop_shop_charm_disks()
	if charm_row != null:
		charm_row.settle_hard()

func _drop_charm_sinking() -> void:
	if _charm_shaft != null and is_instance_valid(_charm_shaft) and _charm_shaft.riding():
		_charm_shaft.settle_hard()
	if _charm_sinking != null and is_instance_valid(_charm_sinking):
		_charm_sinking.queue_free()
	_charm_sinking = null

## Grundriß der liegenden Diskette in Display-Pixeln (x quer = Welt Z, y längs = Welt X).
func _charm_disk_px() -> Vector2:
	if table_screen == null:
		return Vector2.ZERO
	return Vector2(_world_len_px(CharmDiskView.SIZE.z), _world_len_px(CharmDiskView.SIZE.x))

## Anker der Charm-Kometen und Zahlen eines Platzes: die Mitte der Disketten-Vorderkante
## (Display-Pixel) - dort beginnt seine Ader; die Displaymitte deckt das Laufwerk zu.
func _charm_anchor_px(slot: int) -> Vector2:
	if table_screen == null:
		return Vector2.ZERO
	if slot < 0 or slot >= table_screen.charm_reader_rects.size():
		return table_screen.world_to_pixel(DicePit.PIT_CENTER)
	var rect := table_screen.charm_reader_rects[slot]
	return Vector2(rect.get_center().x, rect.end.y)

## Die Grundrisse der Laufwerke samt Diskette an die Anzeige melden (ihre Adern).
func _place_charm_readers() -> void:
	var to_rect := func(corners: Array[Vector3]) -> Rect2:
		return Rect2(table_screen.world_to_pixel(corners[0]), Vector2.ZERO) \
			.expand(table_screen.world_to_pixel(corners[1]))
	var rects: Array[Rect2] = []
	for i in charm_row.projector_count():
		rects.append(to_rect.call(charm_row.footprint(i)))
	var bodies: Array[Rect2] = []
	for port in CharmRowView.PORT_COUNT:
		bodies.append(to_rect.call(charm_row.port_body_footprint(port)))
	table_screen.place_charm_readers(rects, bodies)

## Hover über einem Projektor: das Display nennt den Preis. Antwortet überall, wo die Reihe steht.
func _update_charm_hover() -> void:
	if table_screen == null or charm_row == null or run == null:
		return
	if not _table_operable() or charm_is_dragging or charm_row.dragging():
		return
	var mouse := get_viewport().get_mouse_position()
	var index := charm_row.charm_index_at_screen_pos(camera_rig, mouse)
	if index < 0 or index >= run.owned_charms.size():
		charm_row.set_sale(-1, "")
		return
	charm_row.set_sale(index, "VERKAUF $%d" % run.charm_sell_value(index))

# --- Disketten im LADEN und im SCHWARZMARKT ---------------------------------

## Der Laden meldet: gleich bucht GameRun den Charm dieses Platzes - seine Diskette
## wird zur ankommenden der Reihe (set_charms fliegt sie hinein).
func _on_shop_charm_purchasing(index: int) -> void:
	if index < 0 or index >= charm_shop.charm_options.size():
		return
	var charm := charm_shop.charm_options[index]
	var disk: CharmDiskView = _shop_charm_disks.get(charm)
	if disk == null or not is_instance_valid(disk):
		return
	_shop_charm_disks.erase(charm)
	_shop_charm_seat.erase(charm)
	_shop_charm_arriving.erase(charm)
	disk.visible = true
	_incoming_charm_disks[charm] = disk
	if index < _shop_charm_projectors.size():
		var projector := _shop_charm_projectors[index]
		disk.set_meta(&"pull_out", projector.mouth_global_transform())
		projector.set_charm(null)

## Je Bild: auf jedem Charm-Platz des Ladens steht ein Projektor, in dem die Diskette
## des unverkauften Charms steckt. Der EINE Schreiber der Laden-Disketten.
func _sync_shop_charm_disks() -> void:
	if charm_shop == null or not is_instance_valid(charm_shop) or table_screen == null:
		return
	if phase != Phase.SHOP or not charm_shop.is_visible_in_tree():
		_drop_shop_charm_disks()
		return
	# Ein Neuaufbau der Seite (Blättern) hat kurz keine Rechtecke - die Körper bleiben.
	if not charm_shop.charm_seats_laid_out():
		return
	var stock := charm_shop.charm_stock()
	var rects := charm_shop.charm_seat_rects()
	var wanted := {}
	var seats := {}
	while _shop_charm_projectors.size() > rects.size():
		_shop_charm_projectors.pop_back().queue_free()
	for i in rects.size():
		if i >= _shop_charm_projectors.size():
			var fresh := CharmProjectorView.new()
			fresh.name = "LadenProjektor%d" % i
			add_child(fresh)
			_shop_charm_projectors.append(fresh)
		_shop_charm_projectors[i].global_position = CharmProjectorView.origin_for(
			table_screen.pixel_to_world(rects[i].get_center()))
	for i in stock.size():
		if stock[i] != null and i < rects.size():
			wanted[stock[i]] = rects[i]
			seats[stock[i]] = i
	# Was der Laden nicht mehr führt, zieht aus und geht durch den Abgangs-Schlitz.
	var leaving_seats := {}
	for charm: Charm in _shop_charm_disks.keys():
		if not wanted.has(charm):
			var gone: CharmDiskView = _shop_charm_disks[charm]
			var seat: int = _shop_charm_seat.get(charm, -1)
			_shop_charm_disks.erase(charm)
			_shop_charm_seat.erase(charm)
			_shop_charm_arriving.erase(charm)
			if is_instance_valid(gone):
				if seat >= 0 and seat < rects.size():
					leaving_seats[seat] = true
					_send_shop_disk_off(gone, seat)
				else:
					gone.queue_free()
	var hover := _hovered_disk_rect(wanted.values())
	for charm: Charm in wanted:
		var rect: Rect2 = wanted[charm]
		var seat: int = seats[charm]
		var projector := _shop_charm_projectors[seat]
		var disk: CharmDiskView = _shop_charm_disks.get(charm)
		if disk == null or not is_instance_valid(disk):
			disk = _spawn_lying_disk(charm)
			_shop_charm_disks[charm] = disk
			_bring_shop_disk_in(charm, disk, seat, leaving_seats.has(seat))
		_shop_charm_seat[charm] = seat
		if not disk.carrying() and not _shop_charm_arriving.has(charm):
			disk.global_transform = projector.disk_global_transform()
		projector.set_price(charm_shop.charm_tag_text(seat), charm_shop.charm_tag_muted(seat))
		projector.set_hovered(rect == hover)
	for i in _shop_charm_projectors.size():
		var held: Charm = stock[i] if i < stock.size() else null
		_shop_charm_projectors[i].set_charm(null if _shop_charm_arriving.has(held) else held)

## Die senkrechte Lage einer Diskette über (sunk: unter) einem Schlitz, Text zum Betrachter.
func _shop_disk_upright(slit: Vector3, sunk: bool) -> Transform3D:
	var half := CharmDiskView.SIZE.x * 0.5
	return Transform3D(Basis(Vector3(0, 0, 1), PI * 0.5), Vector3(
		slit.x + CharmDiskView.SIZE.y * 0.5, -half - 0.3 if sunk else half + 0.15, slit.z))

## Der Schlitz mißt am PROJEKTOR: das Rechteck einer frisch gebauten Seite steht noch nicht.
func _shop_slit_point(seat: int, offset: float) -> Vector3:
	var at := _shop_charm_projectors[seat].global_position
	return Vector3(at.x - (CharmDiskView.SIZE.x - CharmDiskView.INSERT_DEPTH) * 0.5 + offset, 0.0, at.z)

func _open_shop_slit(at: Vector3, hold: float) -> void:
	var slit := CharmSlitView.new()
	add_child(slit)
	slit.global_position = at
	slit.play(hold)
	for i in range(_shop_charm_slits.size() - 1, -1, -1):
		if not is_instance_valid(_shop_charm_slits[i]):
			_shop_charm_slits.remove_at(i)
	_shop_charm_slits.append(slit)

## Abgang beim Blättern: ausstecken, aufrichten, im Schlitz versinken.
func _send_shop_disk_off(disk: CharmDiskView, seat: int) -> void:
	_shop_charm_leaving.append(disk)
	var here := func() -> Vector3:
		return _shop_slit_point(mini(seat, _shop_charm_projectors.size() - 1), SHOP_SLIT)
	var sink := func() -> void:
		var down := disk.carry_to(_shop_disk_upright(here.call(), true), SHOP_DISK_SINK, 0.0)
		down.finished.connect(func() -> void:
			_shop_charm_leaving.erase(disk)
			disk.queue_free())
	var rise := func() -> void:
		# Der Schlitz bleibt offen, bis auch die neue Diskette heraus ist.
		_open_shop_slit(here.call(), SHOP_DISK_TILT + SHOP_DISK_SINK * 2.0 + SHOP_DISK_TILT * 0.5)
		disk.carry_to(_shop_disk_upright(here.call(), false), SHOP_DISK_TILT, 0.0).finished.connect(sink)
	disk.carry_to(_shop_charm_projectors[seat].mouth_global_transform(),
		CharmRowView.SLIDE_TIME, 0.0).finished.connect(rise)

## Ankunft: aus demselben Schlitz steigen, hinlegen, einstecken - erst dann projiziert er.
func _bring_shop_disk_in(charm: Charm, disk: CharmDiskView, seat: int, wait: bool) -> void:
	_shop_charm_arriving[charm] = true
	disk.visible = false
	var mine := func() -> bool:
		return is_instance_valid(disk) and _shop_charm_disks.get(charm) == disk \
			and _shop_charm_arriving.has(charm) and seat < _shop_charm_projectors.size()
	var plug := func() -> void:
		if not mine.call():
			return
		disk.carry_to(_shop_charm_projectors[seat].disk_global_transform(),
			CharmRowView.SLIDE_TIME, 0.0).finished.connect(func() -> void:
				if _shop_charm_disks.get(charm) == disk:
					_shop_charm_arriving.erase(charm))
	var lie := func() -> void:
		if mine.call():
			disk.carry_to(_shop_charm_projectors[seat].mouth_global_transform(),
				SHOP_DISK_TILT, 0.0).finished.connect(plug)
	var rise := func() -> void:
		if mine.call():
			var slit := _shop_slit_point(seat, SHOP_SLIT)
			disk.global_transform = _shop_disk_upright(slit, true)
			disk.visible = true
			if not wait:
				_open_shop_slit(slit, SHOP_DISK_SINK + SHOP_DISK_TILT * 0.5)
			disk.carry_to(_shop_disk_upright(slit, false), SHOP_DISK_SINK, 0.0).finished.connect(lie)
	# Erst wenn die alte Diskette versunken ist, steigt die neue aus demselben Schlitz.
	var lead := (CharmRowView.SLIDE_TIME + SHOP_DISK_TILT + SHOP_DISK_SINK) if wait else 0.02
	disk.create_tween().tween_interval(lead).finished.connect(rise)

func _drop_flying_projector() -> void:
	if _flying_projector != null and is_instance_valid(_flying_projector):
		_flying_projector.queue_free()
	_flying_projector = null

## Trage-Bogen vom Schwarzmarkt an den neuen Port; der neue Projektor der Reihe
## zeigt sich erst bei der Landung (ein Ding wird nie zweimal gezeigt).
func _fly_projector_home(reader: CharmReaderView) -> void:
	var body := _flying_projector
	_flying_projector = null
	if body == null or not is_instance_valid(body):
		return
	reader.visible = false
	var from := body.global_position
	var to := reader.global_position
	var tween := body.create_tween()
	tween.tween_method(_fly_arc.bind(body, from, to, PROJECTOR_CARRY_PEAK), 0.0, 1.0,
		PROJECTOR_CARRY_TIME).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tween.finished.connect(func() -> void:
		if is_instance_valid(reader):
			reader.scale = Vector3.ONE
			reader.visible = true
		body.queue_free())

func _drop_shop_charm_disks() -> void:
	for charm: Charm in _shop_charm_disks:
		var disk: CharmDiskView = _shop_charm_disks[charm]
		if is_instance_valid(disk):
			disk.queue_free()
	_shop_charm_disks.clear()
	_shop_charm_seat.clear()
	_shop_charm_arriving.clear()
	for node: Variant in _shop_charm_leaving + _shop_charm_slits:
		if is_instance_valid(node):
			node.queue_free()
	_shop_charm_leaving.clear()
	_shop_charm_slits.clear()
	for projector in _shop_charm_projectors:
		if is_instance_valid(projector):
			projector.queue_free()
	_shop_charm_projectors.clear()

func _spawn_lying_disk(charm: Charm) -> CharmDiskView:
	var disk := CharmDiskView.new(charm)
	disk.name = "LadenDiskette_%s" % charm.id
	add_child(disk)
	return disk

## Die Diskette liegt flach auf dem gemeldeten Stellplatz (Display-Pixel), Text lesbar.
func _lay_disk_on(disk: CharmDiskView, rect: Rect2) -> void:
	if disk.carrying():
		return
	var at := table_screen.pixel_to_world(rect.get_center())
	disk.global_transform = Transform3D(Basis(), Vector3(at.x, VitrineView.FLOOR_CLEAR, at.z))

## Welcher gemeldete Stellplatz liegt unter dem Zeiger (Display-Pixel), oder Rect2().
func _hovered_disk_rect(rects: Array) -> Rect2:
	if camera_rig == null or camera_rig.is_animating:
		return Rect2()
	var pixel := _screen_pixel(get_viewport().get_mouse_position())
	if pixel.x < 0.0:
		return Rect2()
	for rect: Rect2 in rects:
		if rect.has_point(pixel):
			return rect
	return Rect2()

## Display-Pixel unter der Fenster-Mausposition (Kamerastrahl auf die Screen-
## Ebene), oder x<0 bei Verfehlen.
func _screen_pixel(screen_pos: Vector2) -> Vector2:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return Vector2(-1, -1)
	return table_screen.pixel_from_ray(
		camera.project_ray_origin(screen_pos), camera.project_ray_normal(screen_pos))

## Die Akku-Bank steht auf der Anzeige; uniform eingepasst, die knappere Achse gewinnt.
func _setup_energy_bank(field: Rect2) -> void:
	if field.size.x <= 0.0:
		return
	energy_bank = EnergyBankView.new()
	energy_bank.name = "EnergyBank"
	var center := table_screen.pixel_to_world(field.get_center())
	energy_bank.position = Vector3(center.x, 0.0, center.z)
	var world := field.size / table_screen.pixels_per_world()
	energy_bank.scale = Vector3.ONE * minf(world.x / EnergyBankView.SIZE.y, world.y / EnergyBankView.SIZE.x)
	add_child(energy_bank)
	# Der Schacht ist versenkt: die Anzeige bekommt dort ein Loch.
	var corners := energy_bank.shaft_world_corners()
	var a := table_screen.world_to_pixel(corners[0])
	var b := table_screen.world_to_pixel(corners[1])
	table_screen.set_pit(TableScreen.PIT_ENERGY, Rect2(Vector2(minf(a.x, b.x), minf(a.y, b.y)), (a - b).abs()))

## Flache Klickbox auf der Kamera-Klickebene (Layer 8, wie PitClickZone).
## Eine weitere Fläche derselben Klickzone (Display-Pixel) - die Zone bleibt EIN Körper.
func _add_zone_shape(zone: StaticBody3D, rect: Rect2) -> void:
	var a := table_screen.pixel_to_world(rect.position)
	var b := table_screen.pixel_to_world(rect.end)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(absf(a.x - b.x), 4.0, absf(a.z - b.z))
	shape.shape = box
	shape.position = table_screen.pixel_to_world(rect.get_center()) - zone.position
	zone.add_child(shape)

func _add_click_zone(zone_name: String, center: Vector3, box_size: Vector3) -> StaticBody3D:
	var zone := StaticBody3D.new()
	zone.name = zone_name
	zone.collision_layer = 8
	zone.collision_mask = 0
	zone.position = center
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = box_size
	shape.shape = box
	zone.add_child(shape)
	add_child(zone)
	return zone

## Zoom-Ziel + Klickzone EINES Display-Fensters aus seinem Screen-Rechteck -
## einheitlich für alle Tisch-Fenster (Kombis, Wettannahme, künftige Screens):
## Klick zoomt heran, Rechtsklick zurück; im Zoom steht die Kamera still.
func _screen_zoom_zone(zone_name: String, rect: Rect2, configure_target: Callable) -> StaticBody3D:
	var center := table_screen.pixel_to_world(rect.get_center())
	configure_target.call(center)
	# Weltausdehnung aus zwei gegenüberliegenden Ecken (Abbildung achsenparallel).
	var corner_a := table_screen.pixel_to_world(rect.position)
	var corner_b := table_screen.pixel_to_world(rect.end)
	return _add_click_zone(zone_name, center,
		Vector3(absf(corner_a.x - corner_b.x), 4.0, absf(corner_a.z - corner_b.z)))

## Zoom-Ziel + Klickzone des Kombi-Clusters aus der Display-Fläche ableiten.
func _setup_combos_zoom() -> void:
	var rect := table_screen.cluster_rect
	combos_click_zone = _screen_zoom_zone("CombosClickZone", rect, camera_rig.configure_combos_target)
	var a := table_screen.pixel_to_world(rect.position)
	var b := table_screen.pixel_to_world(rect.end)
	camera_rig.configure_combos_target(camera_rig.combos_target,
		Vector2(absf(b.z - a.z), absf(b.x - a.x)) * 0.5)
	_place_combos_click_zone()

## Die Klickzone deckt den Cluster, wie er gerade steht (Endzustand).
func _place_combos_click_zone() -> void:
	if combos_click_zone == null or table_screen == null:
		return
	var rect := table_screen.cluster_rect
	var a := table_screen.pixel_to_world(rect.position)
	var b := table_screen.pixel_to_world(rect.end)
	combos_click_zone.position = table_screen.pixel_to_world(rect.get_center())
	var box := (combos_click_zone.get_child(0) as CollisionShape3D).shape as BoxShape3D
	box.size = Vector3(absf(a.x - b.x), 4.0, absf(a.z - b.z))

## Zoom-Ziel + Klickzone des Wertungs-Bildschirms (gleiche Mechanik wie der Kombi-Cluster).
func _setup_score_zoom() -> void:
	score_click_zone = _screen_zoom_zone("ScoreClickZone",
		table_screen.score_rect, camera_rig.configure_score_target)

## Zoom-Ziel + Klickzone der Wettannahme (gleiche Mechanik wie der Kombi-Cluster).
func _setup_side_bets_zoom() -> void:
	var window := table_screen.side_bet_window
	side_bets_click_zone = _screen_zoom_zone("SideBetsClickZone",
		Rect2(window.position, window.size), camera_rig.configure_side_bets_target)

## Ein Projektor ist dazugekommen (oder der Lauf beginnt neu): Reihe, Adern, Klickzone
## und Kamera-Rahmen ziehen nach.
func _on_projectors_changed(hard := false) -> void:
	if charm_row == null or run == null:
		return
	if not hard:
		_sfx(&"shop_buy")
	var before := charm_row.readers.duplicate()
	charm_row.set_projectors(run.projectors, hard)
	var grown: CharmReaderView = null
	for reader in charm_row.readers:
		if not before.has(reader):
			grown = reader
	if grown != null and not hard:
		_fly_projector_home(grown)
	_drop_flying_projector()
	if table_screen == null or table_screen.charm_reader_rects.is_empty():
		return
	_place_charm_readers()
	table_screen.relink_charm_strips()
	if charms_click_zone != null:
		charms_click_zone.queue_free()
	_setup_charms_zoom()
	if not hard and camera_rig.mode == CameraRig.Mode.CHARMS:
		_zoom_to_mode(CameraRig.Mode.CHARMS, true)

## Zoom-Ziel + Klickzone der Charms aus den Grundrissen der Laufwerke samt Disketten.
func _setup_charms_zoom() -> void:
	var rects := table_screen.charm_reader_rects
	var all := rects[0]
	for rect in rects:
		all = all.merge(rect)
	charms_click_zone = _screen_zoom_zone("CharmsClickZone", all,
		camera_rig.configure_charms_target)
	# Gerahmt wird in WELT-Maßen am Grundriß der Reihe; die Hologramme stehen über den
	# Laufwerken, also nimmt die Rahmung ihre halbe Höhe mit.
	var lo := Vector3(INF, 0.0, INF)
	var hi := Vector3(-INF, 0.0, -INF)
	for i in charm_row.projector_count():
		for corner in charm_row.footprint(i):
			lo = Vector3(minf(lo.x, corner.x), 0.0, minf(lo.z, corner.z))
			hi = Vector3(maxf(hi.x, corner.x), 0.0, maxf(hi.z, corner.z))
	var lift := (CharmReaderView.LENS.y + CharmRowView.HOVER_HEIGHT + CHARM_HOLO_HEIGHT) * 0.5
	camera_rig.configure_charms_target((lo + hi) * 0.5,
		Vector2((hi.z - lo.z) * 0.5, (hi.x - lo.x) * 0.5 + lift))

## Zoom-Ziel + Klickzone des Hubs (Anker + HUB_*_WORLD).
func _setup_hub_zoom() -> void:
	var anchor := hub_anchor.global_position
	var center := Vector3(anchor.x, 0.0, anchor.z)  # 0 = Screen-Oberfläche
	# Halbe Fenstermaße mit: der Hub-Abstand wird daraus gerechnet (hub_distance),
	# damit die Fußzeile im geneigten Blick nicht unten herausfällt.
	camera_rig.configure_hub_target(center,
		Vector2(HUB_WIDTH_WORLD * 0.5, HUB_HEIGHT_WORLD * 0.5))
	# Welt-X = Bildschirm-Höhe des Hubs, Welt-Z = seine Breite.
	hub_click_zone = _add_click_zone("HubClickZone", center,
		Vector3(HUB_HEIGHT_WORLD, 4.0, HUB_WIDTH_WORLD))

## Reicht ein Mausereignis an die Display-Controls weiter (true = verbraucht):
## Kamerastrahl analytisch mit der Tischebene schneiden, Treffer in Display-
## Pixel übersetzen und als geklontes Ereignis per push_input in den
## SubViewport drücken. Rechtsklicks werden nie weitergereicht (Zoom-out).
func _forward_screen_mouse(event: InputEventMouse) -> bool:
	if camera_rig.is_animating or table_screen == null:
		return false
	if event is InputEventMouseButton and event.button_index != MOUSE_BUTTON_LEFT:
		return false
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return false
	var pixel := table_screen.pixel_from_ray(
		camera.project_ray_origin(event.position),
		camera.project_ray_normal(event.position))
	# Die Schale der Bank schlichtet VOR der normalen Weiterleitung - sie steht auf
	# blankem Filz neben dem Fenster.
	if _forward_fach_mouse(event, pixel):
		return true
	# Die GLAS-ANSICHT wohnt in ihrem EIGENEN Viewport: sie bekommt den Zeiger
	# umgerechnet, nicht die Anzeige darunter. Modal - unter ihr liegt keine Fläche.
	if _deck_glass and pixel.x >= 0.0 and table_screen.push_deck_glass_input(event, pixel):
		last_screen_pixel = Vector2(-1, -1)
		return true
	if _forward_shelf_drag_mouse(event, pixel):
		return true
	if pixel.x < 0.0 or not _screen_forwards_pixel(pixel, event is InputEventMouseButton):
		last_screen_pixel = Vector2(-1, -1)  # Hover-Verlauf neu ansetzen
		return false
	var forwarded := event.duplicate() as InputEventMouse
	forwarded.position = pixel
	forwarded.global_position = pixel
	if forwarded is InputEventMouseMotion:
		# relative aus dem letzten weitergereichten Pixel ableiten (das
		# Original ist in Fenster-Pixeln, nicht in Display-Pixeln).
		forwarded.relative = (pixel - last_screen_pixel) if last_screen_pixel.x >= 0.0 else Vector2.ZERO
	last_screen_pixel = pixel
	table_screen.push_input(forwarded)
	return true

## Reicht das Mausrad an das offene Lexikon weiter (true = verbraucht): nur in
## der Hub-Sicht und nur über der Hub-Fläche - dort scrollt es den Text statt
## die Kamera. Der Freikamera-Einstieg per Rad ist am Hub solange geopfert;
## überall sonst (und bei zugeklapptem Lexikon) bleibt das Rad Kamera.
func _forward_lexikon_wheel(event: InputEvent) -> bool:
	var button := event as InputEventMouseButton
	if button == null or not button.pressed:
		return false
	if button.button_index != MOUSE_BUTTON_WHEEL_UP \
			and button.button_index != MOUSE_BUTTON_WHEEL_DOWN:
		return false
	if camera_rig.mode != CameraRig.Mode.HUB or camera_rig.is_animating:
		return false
	if lexikon_view == null or not lexikon_view.visible or table_screen == null \
			or table_screen.hub == null:
		return false
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return false
	var pixel := table_screen.pixel_from_ray(
		camera.project_ray_origin(button.position),
		camera.project_ray_normal(button.position))
	if pixel.x < 0.0 or not table_screen.hub.get_rect().has_point(pixel):
		return false
	var forwarded := button.duplicate() as InputEventMouseButton
	forwarded.position = pixel
	forwarded.global_position = pixel
	table_screen.push_input(forwarded)
	return true

## Ob ein Display-Pixel an die Bildschirm-UI geht. SICHTBAR HEISST BEDIENBAR: nicht
## die Kamerastation entscheidet, sondern der Zustand von Fenster und Seite - jedes
## sichtbare Fenster nimmt an, wo es wirklich zu sehen ist, auch aus der Freikamera.
## Die Feinregel steht EINMAL in TableScreen.window_takes_pixel; hier steht nur, WER
## gefragt wird und in welcher Reihenfolge.
func _screen_forwards_pixel(pixel: Vector2, is_click: bool) -> bool:
	if table_screen == null:
		return false
	var hub: HubView = table_screen.hub
	# Das Titel-HUD ist MODAL: es liegt über dem ganzen Tisch, dahinter nimmt
	# nichts mehr etwas an.
	if camera_rig.mode == CameraRig.Mode.TITLE:
		return hub != null and hub.get_rect().has_point(pixel)
	# Die INSPEKTION ist ebenfalls modal: im Bild steht nur noch der Würfel, und was
	# zufällig hinter ihm liegt, ist kein Klickziel.
	if camera_rig.die_focus:
		return false
	# Und der ZWANG auch: wer einen Neuzugang schuldet, bedient nur das Raster.
	if _exchange_forced() or _part_install_forced():
		return false
	# Die PAKET-AUSWAHL nimmt allein ihr eigenes Fenster - beim Karten-Paket dazu das
	# Magazin zum Blättern (stecken darf es dort nicht, browse_only).
	if _pack_choice_modal():
		return _pack_choice_hit(pixel) \
			or (_card_opening_browse() and _magazin_browse_rect().has_point(pixel))
	# Die BLOCK-ANSICHT nimmt allein die Auslage.
	if _block_view_row >= 0:
		return _pack_choice_hit(pixel)
	var flying := camera_rig.is_animating
	# Die DEAL-WAHL (benannte Ausnahme): ihr Rahmen ist die Station - die Hub-Seite
	# BOSS-WÜRFEL nimmt Klicks auch von der Gruben-Station aus.
	if not flying and _deal_desk_live() and _window_rect(hub).has_point(pixel):
		return true
	# Die GLAS-ANSICHT wird VOR dieser Kette bedient (_forward_screen_mouse reicht sie
	# in ihren eigenen Viewport) - hier taucht sie darum nicht mehr auf.
	# Das Gruben-Mobiliar meldet sich selbst: es steht nur, solange die Grube im
	# Blick ist, und hat keine leere Fläche, die etwas schlucken dürfte.
	if not flying and _pit_forwards_pixel(pixel):
		return true
	# Gewettet wird, wo der Knopf zu sehen ist (Spieler-Wunsch 2026-11-07) - auch aus
	# der Grube, ohne erst an den Tresen zu fahren; ein Klick neben die Knöpfe zoomt.
	var bets_focused := camera_rig.mode == CameraRig.Mode.SIDE_BETS
	if TableScreen.window_takes_pixel(table_screen.side_bet_window,
			_window_rect(table_screen.side_bet_window), pixel, is_click,
			bets_focused, flying):
		return true
	# Der Schwarzmarkt KAUFT nur an der eigenen Station (benannte Ausnahme): aus der Ferne
	# wird der Klick zum Zoom; Bewegungen laufen überall.
	var market_focused := camera_rig.mode == CameraRig.Mode.SECRET_SHOP
	if (not is_click or market_focused) and TableScreen.window_takes_pixel(
			table_screen.secret_shop_window, _window_rect(table_screen.secret_shop_window),
			pixel, is_click, market_focused, flying):
		return true
	# Das LABOR wird nur an der eigenen Station bedient (wie der Schwarzmarkt).
	var labor_focused := camera_rig.mode == CameraRig.Mode.LABOR
	if (not is_click or labor_focused) and TableScreen.window_takes_pixel(
			table_screen.labor_window, _window_rect(table_screen.labor_window),
			pixel, is_click, labor_focused, flying):
		return true
	# Die Werkbank mißt sich samt SCHÜRZE - Konsole und Regal-Buchten hängen unter
	# der Fensterkante und müssen Klicks bekommen. BEDIENT wird sie nur an der
	# EIGENEN Station (Spieler-Entscheid 2026-09-11, wie der Wett-Tresen): aus der
	# Ferne fällt der Klick durch und wird zum Zoom auf den Streifen; Bewegungen
	# laufen weiter, damit Knopf-Hover und Info-Schirm sauber bleiben.
	var workshop: WorkshopView = table_screen.workshop_window
	var workshop_focused := camera_rig.mode == CameraRig.Mode.WORKSHOP
	if workshop != null and is_instance_valid(workshop):
		# Walze, Präge-Sitz, Magazin und Podest - der leere Filz dazwischen gehört nicht dazu.
		for rect in workshop.hit_rects():
			if TableScreen.window_takes_pixel(workshop, rect, pixel, is_click,
					workshop_focused, flying):
				return not is_click or workshop_focused
	# Der Laden RÄUMT AB: seine Seite steht noch, ist aber tot - kein Kauf aus einem
	# schließenden Laden. Sie deckt den ganzen Hub, also schweigt der ganze Hub.
	if charm_shop != null and is_instance_valid(charm_shop) and charm_shop.leaving():
		return false
	return TableScreen.window_takes_pixel(hub, _window_rect(hub), pixel, is_click,
		camera_rig.mode == CameraRig.Mode.HUB, flying)

## Rechteck eines Display-Fensters in Display-Pixeln (leer = kein Fenster).
func _window_rect(window: Control) -> Rect2:
	if window == null or not is_instance_valid(window):
		return Rect2()
	return Rect2(window.position, window.size)

## Die Bedienteile der Grube: liegt die Deal-Auslage auf dem Boden, gehören die Klicks
## ihr, der Rückblick nimmt Liste wie Schritt-Leiste, sonst sind es die Aktions-Knöpfe.
func _pit_forwards_pixel(pixel: Vector2) -> bool:
	if _route_choice_open() and Rect2(route_choice.position, route_choice.size).has_point(pixel):
		return true
	if log_view != null and log_view.hit(pixel):
		return true
	return table_screen.pit_actions_hit(pixel)

## Doppelklick auf FREIE Werkbank-Fläche öffnet die zweite Zoomstufe (näher,
## Trays aus dem Bild, Kamera steht still). Auf einem Knopf passiert nichts -
## der Doppelklick ist dort schon der zweite Klick auf die Karte.
func _try_workshop_close_zoom(event: InputEvent) -> bool:
	if camera_rig.mode != CameraRig.Mode.WORKSHOP or camera_rig.workshop_close \
			or camera_rig.die_focus:
		return false
	var button := event as InputEventMouseButton
	if button == null or not button.pressed or not button.double_click \
			or button.button_index != MOUSE_BUTTON_LEFT:
		return false
	if not _workshop_close_zoom_allowed(button.position):
		return false
	camera_rig.zoom_workshop_close()
	return true

## Ob an diesem Bildschirmpunkt die Werkbank-Nahsicht aufgehen darf: freie
## Bankfläche, kein aktiver Knopf darunter.
func _workshop_close_zoom_allowed(screen_pos: Vector2) -> bool:
	var camera := get_viewport().get_camera_3d()
	if camera == null or table_screen == null:
		return false
	var pixel := table_screen.pixel_from_ray(
		camera.project_ray_origin(screen_pos), camera.project_ray_normal(screen_pos))
	if pixel.x < 0.0 or not workshop_close_rect.has_point(pixel):
		return false
	return not _workshop_interactive_at(pixel)

## Spiegelung aus, wo gespiegelte Würfel ins Bild geistern: im Titel-HUD und in
## der Werkbank-Nahsicht (die Trays liegen dort knapp außerhalb des Rahmens und
## spiegelten sich quer über das Werkstattfenster).
func _sync_screen_reflection() -> void:
	if screen_reflection == null:
		return
	screen_reflection.set_enabled(camera_rig.mode != CameraRig.Mode.TITLE
		and not camera_rig.workshop_close)

## Ob unter dem Display-Pixel ein aktiver Knopf der Werkbank liegt - Station,
## Regal-Leiste und Hand-Leiste liegen seit dem Umbau alle in ihrem Fenster.
func _workshop_interactive_at(pixel: Vector2) -> bool:
	if table_screen.workshop_window != null and table_screen.workshop_window.visible \
			and TableScreen.interactive_under(table_screen.workshop_window, pixel):
		return true
	return false

## Klick auf eine Zoom-Zone (Layer 8): Kamera fährt heran. Der Grubenklick zoomt
## nur noch (kein Wurf mehr - dafür Energie-Hülle oder der "Würfeln"-Knopf).
func _try_zoom_click(screen_pos: Vector2) -> void:
	var target := _zone_mode_at(screen_pos)
	# An der WERKSTATT führt der Tisch-Klick zum VORRAT (Spieler-Wunsch 2026-09-11):
	# der Streifen liegt unter dem Pool, das ist sein Weg zurück. Die EIGENE Zone
	# zählt mit - ein Zoom auf die Station, an der man schon steht, ist kein Ziel.
	if (target == -1 or target == CameraRig.Mode.WORKSHOP) and _workshop_exits_to_pool():
		target = CameraRig.Mode.POOL
	_zoom_to_mode(target)

## Fährt ein Klick auf den blanken Tisch gerade von der Werkstatt zum Vorrat? Nicht
## aus den modalen Bildern (Glas-Ansicht, Inspektion) und nicht aus der Nahsicht -
## dort geht es eine Stufe zurück, nicht an eine andere Station.
func _workshop_exits_to_pool() -> bool:
	return camera_rig != null and camera_rig.mode == CameraRig.Mode.WORKSHOP \
		and not camera_rig.workshop_close and not camera_rig.die_focus \
		and not _deck_glass

## Zoom-Ziel unter einem Bildschirmpunkt (Klickzonen-Layer 8); -1 = keines.
## EINE Quelle für Klick und Mausrad - sonst driften die beiden Wege auseinander.
func _zone_mode_at(screen_pos: Vector2) -> int:
	var result := _ray_pick(screen_pos, 8)
	if result.is_empty():
		return -1

	var collider: Object = result.collider
	var station := -1
	if collider == pit_click_zone:
		station = CameraRig.Mode.PIT
	elif collider == pool_tray_view.click_zone or collider == queue_tray_view.click_zone:
		station = CameraRig.Mode.POOL
	elif collider == combos_click_zone:
		station = CameraRig.Mode.COMBOS
	elif collider == charms_click_zone:
		station = CameraRig.Mode.CHARMS
	elif collider == hub_click_zone:
		station = CameraRig.Mode.HUB
	elif collider == side_bets_click_zone:
		station = CameraRig.Mode.SIDE_BETS
	elif collider == slots_click_zone:
		station = CameraRig.Mode.SLOTS
	elif collider == workshop_click_zone:
		station = CameraRig.Mode.WORKSHOP
	elif collider == score_click_zone:
		station = CameraRig.Mode.SCORE
	elif collider == chips_click_zone:
		station = CameraRig.Mode.CHIPS
	elif collider == bank_click_zone:
		station = CameraRig.Mode.BANK
	elif collider == secret_shop_click_zone:
		station = CameraRig.Mode.SECRET_SHOP
	elif collider == labor_click_zone:
		station = CameraRig.Mode.LABOR
	elif collider == jukebox_click_zone:
		station = CameraRig.Mode.JUKEBOX
	return station

## Nimmt der Tisch Bedienung an bzw. antwortet ein Griff auf dem Filz? Die Regel
## steht in CameraRig (takes_input/felt_pick_live) - hier nur die Null-Sicherung.
func _table_operable() -> bool:
	return camera_rig != null and camera_rig.takes_input()

func _felt_pick_live(station: int) -> bool:
	return camera_rig != null and camera_rig.felt_pick_live(station)

## Fährt auf ein Zoom-Ziel aus _zone_mode_at; -1 tut nichts. again = auch dann
## fahren, wenn die Station schon die eigene ist (aus einem temporären Rahmen).
func _zoom_to_mode(target: int, again := false) -> void:
	if target == -1:
		return
	camera_rig.zoom_to(target as CameraRig.Mode, CameraRig.ZOOM_DURATION,
		Tween.EASE_IN_OUT, again)
	# Beim Wechsel auf den Automaten die Dreh-Knöpfe auf den aktuellen Geldstand
	# bringen (er kann sich seit dem letzten Aufbau geändert haben).
	if target == CameraRig.Mode.SLOTS and table_screen.slot_bank_window != null:
		table_screen.slot_bank_window.refresh_if_idle()

## Ein Rad-Schritt. Taub während einer Kamerafahrt (das ist zugleich die Sperre
## gegen nachlaufende Flicks). Gezoomt wird NUR aus der Übersicht (Spieler-Entscheid
## 2026-11-19): dort schaltet das Rad in die Freikamera und zoomt stufenlos. An
## jeder Station steht die Kamera fest, und das Rad rollt das Magazin.
func _handle_zoom_wheel(event: InputEventMouseButton) -> void:
	# Im Rückblick ist das Rad taub: der Cursor gehört den Pfeilen, und ein
	# Radstups darf die Erinnerung nicht aus Versehen verlassen.
	if camera_rig.mode == CameraRig.Mode.TITLE or camera_rig.is_animating or log_open:
		wheel_accum = 0.0
		return

	var up := event.button_index == MOUSE_BUTTON_WHEEL_UP
	# Gekerbte Räder melden factor 0 - das ist eine volle Kerbe.
	var amount := event.factor if event.factor > 0.0 else 1.0
	var signed := amount if up else -amount
	if (signed > 0.0) != (wheel_accum > 0.0):
		wheel_accum = 0.0
	wheel_accum += signed
	if absf(wheel_accum) < WHEEL_STEP_THRESHOLD:
		return

	wheel_accum = 0.0
	if camera_rig.mode != CameraRig.Mode.OVERVIEW or camera_rig.die_focus \
			or camera_rig.workshop_close:
		_wheel_shelf(event.position, up)
		return
	if not camera_rig.free_camera:
		if not camera_rig.begin_free():
			return
		last_screen_pixel = Vector2(-1, -1)  # Hover-Verlauf neu ansetzen
	camera_rig.free_zoom(1.0 if up else -1.0)

## Das Rad über einer Magazin-Spalte rollt sie um einen Platz - nur an der Werkstatt. An
## der HUB-Station rollt es die Laufwerte unter dem Zeiger, an der JUKEBOX blättert es die Cover.
func _wheel_shelf(screen_pos: Vector2, up: bool) -> void:
	if camera_rig.mode == CameraRig.Mode.JUKEBOX and jukebox != null:
		jukebox.scroll(-1 if up else 1)
		return
	if camera_rig.mode == CameraRig.Mode.HUB and not camera_rig.die_focus:
		_wheel_hub(screen_pos, up)
		return
	if camera_rig.mode != CameraRig.Mode.WORKSHOP or camera_rig.die_focus or _deck_glass:
		return
	var workshop: WorkshopView = table_screen.workshop_window if table_screen != null else null
	var camera := get_viewport().get_camera_3d()
	if workshop == null or not is_instance_valid(workshop) or not workshop.visible \
			or camera == null:
		return
	var pixel := table_screen.pixel_from_ray(camera.project_ray_origin(screen_pos),
		camera.project_ray_normal(screen_pos))
	if pixel.x < 0.0:
		return
	var slice := _free_slice_at(workshop, pixel)
	if slice >= 0:
		drum.spin_by(slice, -1 if up else 1)
		return
	var trays := workshop.shelf_tray_rects()
	for column in trays.size():
		if trays[column].has_point(pixel):
			workshop.wheel_shelf(column, -1 if up else 1)
			return

func _wheel_hub(screen_pos: Vector2, up: bool) -> void:
	if table_screen == null or table_screen.hub == null:
		return
	var pixel := _screen_pixel(screen_pos)
	if pixel.x < 0.0:
		return
	table_screen.hub.wheel_at(pixel, up)

## Ob WASD gerade greifen darf. Taub sind: jede laufende Zieh-Geste, der
## Rückblick (dort gehören die Tasten dem Cursor), das Titel-HUD, die Werkbank-
## Nahsicht und die Würfel-Inspektion - deren Rahmen ist randvoll, ein Fahren zöge
## nur die Trays herein. Spielphasen sperren nichts, so freizügig wie das Rad.
func _free_camera_allowed() -> bool:
	if camera_rig == null or log_open:
		return false
	# Der TITEL ist modal und die INSPEKTION auch; die Werkstatt-NAHSICHT war es
	# bis zum 2026-09-04 - sie ist es nicht mehr (Spieler-Entscheid: die
	# Werkstatt-Kamera soll sich bewegen wie die Übersicht).
	if camera_rig.mode == CameraRig.Mode.TITLE or camera_rig.die_focus:
		return false
	if _exchange_forced() or _part_install_forced() or _install_seating \
			or _pack_choice_modal():
		return false  # der Neuzugang hält die Kamera am Raster, den Chips bzw. der Grube fest
	return part_drag_key == "" and tray_drag_index == -1 and block_drag_row == -1 and pit_drag_index == -1 and reorder_drag_index == -1 and drum_spin_index == -1 \
		and charm_drag_index == -1 and not shell_drag_active \
		and grabbed_stage == null

## Blickfahrt je Bild: die erste Taste schaltet auf die Freikamera, danach bleibt
## sie stehen - Loslassen parkt sie, wo sie ist. Zurück in den Fokus führen nur
## Klick, Rechtsklick oder eine gerechnete Fahrt.
func _sync_free_camera(delta: float) -> void:
	if camera_rig == null:
		return
	var dir := Vector2.ZERO
	if _free_camera_allowed():
		dir = Input.get_vector("nav_left", "nav_right", "nav_down", "nav_up")
	if not camera_rig.free_camera:
		if dir == Vector2.ZERO:
			return
		if not camera_rig.begin_free():
			return
		last_screen_pixel = Vector2(-1, -1)  # Hover-Verlauf neu ansetzen
	camera_rig.free_step(dir, delta)

func _process(delta: float) -> void:
	_sync_free_camera(delta)
	_update_charm_hover()
	_sync_shop_charm_disks()
	_sync_secret_body()
	_sync_labor_body()
	_update_pit_hover(delta)
	_update_workshop_hover()
	_sync_vitrine_hover()
	_update_selection_glows()
	_sync_screen_action_buttons()
	_sync_deal_desk(delta)
	_sync_shell_hold()
	_park_pool_shaft()  # das PIT ist Möbel: es steht beim nächsten Hinsehen wieder
	_sync_forced_exchange()  # ein gelieferter Neuzugang zieht das Raster auf
	_sync_part_install()  # ein wartendes Modul holt die Kamera an die Chips
	_sync_pack_areas()  # die Öffnungs-Fläche unter dem Vorrat
	_sync_pack_choice()  # und ein geöffnetes Paket die Kamera an die Öffnungs-Fläche
	_hold_zone_picture()
	_sync_luck_die()  # danach der Glückswürfel: Station, Wurfplatz oder Grube
	_sync_chip_dress()  # und die Fassung des Chip-Trays folgt seinen Schritten
	_sync_house_bank()  # und der Schirm der Bank nennt, was der Zeiger trifft
	_sync_jukebox()
	_sync_storage_bank()  # und die Energiezellen des Speichers
	_sync_drum_state()
	_sync_die_view_dress()
	_sync_pool_pin()  # und der angeheftete Vorrats-Würfel schwebt höher
	_sync_block_view()
	_sync_part_hover()  # und der Steckplatz unter dem Zeiger erklärt sich
	_sync_deck_glass_hint()  # und die Hinweis-Zeile des Rasters, was der Zeiger trifft
	_sync_pool_die_effects()  # und die versenkten Würfel schweigen unter dem Raster
	_sync_pool_feeder()  # und der Ladestreifen zeigt, was jeder Sitz gerade ist
	if _combo_options_live and (phase != Phase.IDLE or not has_rolled_current_hand):
		_sync_combo_options()  # die Ansage der Chips schweigt, sobald keine Hand mehr zur Wahl liegt
	_sync_music()  # und die Musik-Schichten folgen der Phase
	_sync_pit_beckon(delta)  # und die Grube ruft, solange die Runde auf ihren ersten Wurf wartet

## Der LOCKRUF der Grube: vor dem ersten Wurf der Runde atmen ihre Wände grün und
## im leeren Boden steht WÜRFELN (Spieler-Wunsch 2026-10-24 - Tester fanden nach
## dem Laden und nach Starten nicht weiter). Gefragt je Bild, linear geführt.
const PIT_BECKON_FADE := 2.5  # Anteil/s
var _pit_beckon_share := 0.0

func _pit_beckons() -> bool:
	return run != null and phase == Phase.IDLE and gameplay_ui_state_visible \
		and camera_rig.mode != CameraRig.Mode.TITLE \
		and next_draw_index == 0 and not has_rolled_current_hand \
		and _remaining_in_pool() > 0 and not log_open \
		and not route_pending and not _exchange_forced()

## Vor dem ersten Wurf fehlt noch der Deal der Runde: das Schild der Grube ruft zur Wahl,
## statt zum Würfeln (die Wände atmen dann nicht). Liegt die Auslage, gehört ihr der Boden.
const PIT_MOVE_TITLE := "DEAL WÄHLEN"

func _pit_awaits_move() -> bool:
	return run != null and route_pending and phase == Phase.IDLE and gameplay_ui_state_visible \
		and camera_rig.mode != CameraRig.Mode.TITLE and not log_open and not _exchange_forced() \
		and not _route_choice_open()

func _sync_pit_beckon(delta: float) -> void:
	var awaits_move := _pit_awaits_move()
	var target := 1.0 if _pit_beckons() or awaits_move else 0.0
	_pit_beckon_share = move_toward(_pit_beckon_share, target, PIT_BECKON_FADE * delta)
	if _route_choice_open():
		_pit_beckon_share = 0.0  # das Schild verblaßt nicht über den Karten
	var breath := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.001 * DicePit.BECKON_RATE)
	var sub := "" if is_pit_focused else "Klick auf die Grube"
	if awaits_move:
		table_screen.set_pit_beckon(_pit_beckon_share, breath, sub, PIT_MOVE_TITLE,
			CasinoStyle.GOLD)
		dice_pit.set_beckon(0.0, breath, CasinoStyle.GREEN)
		return
	table_screen.set_pit_beckon(_pit_beckon_share, breath, sub)
	dice_pit.set_beckon(_pit_beckon_share, breath, CasinoStyle.GREEN)

## Der ZEIGER an der Werkstatt-Station: er hebt die Kassette im Magazin und den
## Würfel in der Schale, stellt das Hover-Highlight der Serie (Karte <-> Netz-Zellen)
## und schreibt den INFO-SCHIRM. Gefragt je Bild - der Zeiger liegt auf dem Tisch,
## ein mouse_entered erreicht das Fenster nie.
func _update_workshop_hover() -> void:
	var workshop: WorkshopView = table_screen.workshop_window if table_screen != null else null
	if workshop == null or not is_instance_valid(workshop):
		return
	# Die Bank antwortet, wo sie zu SEHEN ist - Station wie Freikamera. Fahrt und
	# Titel-HUD räumen ab: der Zeiger steht dann irgendwo, und eine überfahrene
	# Kachel bekäme ohne weitergereichte Bewegung nie ihr mouse_exited.
	if not workshop.visible or not _table_operable():
		_sync_pack_hover(0)
		_sync_fach_hover()
		workshop.sync_hover_at(Vector2(-1, -1))
		_sync_step_hover(-1)
		_write_workshop_info(workshop, Vector2(-1, -1))
		return
	var mouse := get_viewport().get_mouse_position()
	var pixel := _screen_pixel(mouse)
	var hover_uid := workshop.shelf_hover_uid_at(pixel)
	var step := workshop.slot_at(pixel)
	# Der SPIELRAUM: findet der Zeiger keine Karte, hält die gehoverte ihn noch, solange
	# er knapp neben ihr steht - sonst fiele sie beim Lesen ihrer Randzellen zurück.
	if hover_uid == 0 and step < 0:
		if _cell_holds_pointer(shelf_cells.get(_hovered_pack_uid), mouse):
			hover_uid = _hovered_pack_uid
		elif _cell_holds_pointer(_socket_cell(_hovered_step), mouse):
			step = _hovered_step
	# Eine kippende Karte ist nicht greifbar.
	if hover_uid != 0 and shelf_stack != null and is_instance_valid(shelf_stack) \
			and not shelf_stack.card_flat(shelf_cells.get(hover_uid)):
		hover_uid = 0
	_sync_pack_hover(hover_uid)
	_sync_fach_hover()
	workshop.sync_hover_at(pixel, hover_uid, step)
	_sync_step_hover(step)
	_write_workshop_info(workshop, pixel)

## Hält die gehoverte Karte den Zeiger noch (ihr Spielraum, DataCellView.holds_pointer)?
func _cell_holds_pointer(cell: DataCellView, mouse: Vector2) -> bool:
	if cell == null or not is_instance_valid(cell) or not cell.hovered():
		return false
	return cell.holds_pointer(get_viewport().get_camera_3d(), mouse)

## Der EINE Schreiber des INFO-SCHIRMS (je Bild). Nur der Wechsel schreibt (set_info ist
## idempotent). Nebenher meldet er der VORSCHAU ihren Würfel (WorkshopView.hover_die).
func _write_workshop_info(workshop: WorkshopView, pixel: Vector2) -> void:
	var info: WorkshopInfoView = table_screen.workshop_info_window \
		if table_screen != null else null
	var pool_die := _workshop_hover_die(pixel)
	# Während einer Würfel-Öffnung hat ein Vorrats-Würfel nirgends ein Netz: er spricht im
	# Auskunft-Display der AUSLAGE.
	var in_opening := pack_choice_view != null and _zone_picture_open and _dice_choice_shown()
	workshop.hover_die = null if in_opening else pool_die
	if pack_choice_view != null:
		pack_choice_view.set_pool_die(pool_die if in_opening else null)
	if info == null or not is_instance_valid(info):
		return
	var data := _workshop_info_data(workshop, pixel)
	info.set_info(String(data.get("title", "")), String(data.get("sub", "")),
		data.get("sub_tint", WorkshopView.MUTED_COLOR), String(data.get("body", "")),
		String(data.get("action", "")))
	info.set_die(data.get("die") as DieDefinition, int(data.get("face", -1)))

## Der Würfel der VORSCHAU (null = keiner): der überfahrene
## Vorrats-Würfel, sonst der angeheftete einer Würfel-Öffnung, sonst der wartende
## Neuzugang des ZWANGS.
func _workshop_hover_die(pixel: Vector2) -> DieDefinition:
	if pixel.x >= 0.0 and not _deck_glass and not camera_rig.die_focus:
		var seat := _pool_tray_slot_at(get_viewport().get_mouse_position())
		if seat >= 0:
			return pool_tray_view.slot_defs[seat]
	if _pool_pin != null:
		return _pool_pin
	return _waiting_fach_die()

## Die Gesten der Werkstatt, wie sie der Info-Schirm am Fuß nennt.
const INFO_ACT_SHELF := "Klick: auf die Walze · Zug: rollen"
const INFO_ACT_SLICE := "Klick: zurück ins Magazin · Zug: umsortieren"
const INFO_ACT_POOL := "Klick: wählen"
const INFO_ACT_PODIUM := "Zug: drehen · Doppelklick: ansehen"
const INFO_ACT_TOGGLE := "Klick: umschalten"
const INFO_ACT_STAMP := "Klick: prägen"

## WAS der Info-Schirm sagt - die erste Quelle gewinnt: Netz-Zelle im Fenster, Zelle auf einem
## Karten-KÖRPER, die Karte selbst, Scheibe, Umschalter, PRÄGEN, der Podest-Würfel, ein
## POOL-Würfel, sonst die Ruhe (der angeheftete bzw. wartende Würfel, sonst der nächste
## Schritt). Die Glas-Ansicht und die Inspektion haben ihr eigenes Bild.
func _workshop_info_data(workshop: WorkshopView, pixel: Vector2) -> Dictionary:
	var idle := WorkshopInfoView.idle_info(workshop.chosen_die() != null,
		not workshop.press_slot_uids().is_empty(), workshop.press_spent(),
		workshop.stamp_blocker())
	if _pool_pin != null:
		idle = WorkshopInfoView.die_info(_pool_pin)
	elif _waiting_fach_die() != null:
		idle = WorkshopInfoView.die_info(_waiting_fach_die())
	if pixel.x < 0.0 or _deck_glass or camera_rig.die_focus:
		return idle
	var face_hit := workshop.face_hit_at(pixel)
	if not face_hit.is_empty():
		return face_hit
	var cell_hint := workshop.net_hint_at(pixel)
	if cell_hint != "":
		return WorkshopInfoView.cell_info(workshop.net_hint_owner_at(pixel), cell_hint)
	var stamp := _stamp_cell_info()
	if not stamp.is_empty():
		var owner: Pack = run.pack_by_uid(int(stamp.get("uid", 0))) if run != null else null
		return WorkshopInfoView.cell_info(
			owner.display_name if owner != null else WorkshopView.SUM_OWNER,
			String(stamp.get("hint", "")))
	var on_slice := workshop.slot_at(pixel)
	var pack := workshop.hover_pack()
	if pack != null:
		return WorkshopInfoView.pack_info(pack,
			INFO_ACT_SLICE if on_slice >= 0 else INFO_ACT_SHELF)
	var slice := _workshop_slice_info(workshop, pixel, on_slice)
	if not slice.is_empty():
		return slice
	var signs := workshop.sign_rects_px()
	if not signs.is_empty() and signs[0].has_point(pixel):
		return {"title": "Umschalter", "sub": workshop.die_view_label(),
			"sub_tint": WorkshopView.MUTED_COLOR,
			"body": "Die Die-View zeigt das Original oder das Ergebnis der Serie.",
			"action": INFO_ACT_TOGGLE}
	if not workshop.opening_shown and workshop.stamp_seat_px().has_point(pixel):
		var blocker := workshop.stamp_blocker()
		return {"title": "Prägen", "sub": workshop.stamp_label(),
			"sub_tint": WorkshopView.MUTED_COLOR,
			"body": blocker if blocker != "" else "Die Serie der Walze auf den Würfel prägen.",
			"action": "" if blocker != "" else INFO_ACT_STAMP}
	var mouse := get_viewport().get_mouse_position()
	if _bench_die != null and _bench_stage_under(mouse) != null:
		return WorkshopInfoView.die_info(_bench_die, INFO_ACT_PODIUM)
	var seat := _pool_tray_slot_at(mouse)
	if seat >= 0:
		return WorkshopInfoView.die_info(pool_tray_view.slot_defs[seat], INFO_ACT_POOL)
	var row := _block_row_under_pointer()
	if row >= 0:
		return {"title": "Block %d" % (_block_of_row(row) + 1), "sub": "",
			"sub_tint": WorkshopView.MUTED_COLOR,
			"body": "Seine sechs Würfel in der Auslage ansehen.",
			"action": "Klick: Block ansehen · Zug: tauschen"}
	return idle

## Eine SCHEIBE ohne Karte unter dem Zeiger ({} = keine): leer oder gesperrt.
func _workshop_slice_info(workshop: WorkshopView, pixel: Vector2, on_slice: int) -> Dictionary:
	if on_slice >= 0:
		return {"title": "Scheibe %d" % (on_slice + 1), "sub": "leer",
			"sub_tint": WorkshopView.MUTED_COLOR,
			"body": "Eine Karte aus dem Magazin antippen - sie legt sich auf die erste freie Scheibe.",
			"action": ""}
	var next := workshop.slot_count()
	if next >= WorkshopView.DRUM_SLICES or run == null:
		return {}
	for i in range(next, WorkshopView.DRUM_SLICES):
		if not workshop._global(workshop.slice_rect(i)).has_point(pixel):
			continue
		var price := run.drum_slot_price()
		return {"title": "Scheibe %d" % (i + 1), "sub": "gesperrt",
			"sub_tint": WorkshopView.LOCKED_COLOR,
			"body": "Jede weitere Scheibe kostet so viel Energie, wie Scheiben schon frei sind, plus eins.",
			"action": "Klick: freischalten · %d ⚡" % price if i == next and price > 0 else ""}
	return {}

## Der offene Neuzugang in der Schale (null = keiner).
func _waiting_fach_die() -> DieDefinition:
	if ausgabefach == null or not is_instance_valid(ausgabefach) or ausgabefach.items.is_empty():
		return null
	return ausgabefach.items[0]["def"]

## Die NETZ-ZELLE einer Kassette unter dem Zeiger ({} = keine): ihr Klartext und die
## uid ihrer Karte. GEFRAGT werden die KÖRPER - sie schneiden den Zeigerstrahl
## selbst, das Fenster weiß von ihren Flächen nichts. Die WALZE zuerst: ihre Karte
## liegt über dem Tisch, also gewinnt sie, wo beide unter dem Zeiger lägen.
func _stamp_cell_info() -> Dictionary:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return {}
	var screen := get_viewport().get_mouse_position()
	for i in socket_cells.size():
		var shaft_hint := _cell_face_hint(socket_cells[i], camera, screen)
		if shaft_hint != "":
			return {"hint": shaft_hint,
				"uid": socket_uids[i] if i < socket_uids.size() else 0}
	for uid: int in shelf_cells:
		var pit_hint := _cell_face_hint(shelf_cells[uid], camera, screen)
		if pit_hint != "":
			return {"hint": pit_hint, "uid": uid}
	return {}

## Dieselbe Frage an EINEN Körper - der EINE Ort, an dem Treffer und Klartext
## zusammenkommen (auch der Laden fragt hier).
func _cell_face_hint(cell: DataCellView, camera: Camera3D, screen: Vector2) -> String:
	# Was weggesteckt liegt, sieht man nicht - also fragt man es nicht.
	if cell == null or not is_instance_valid(cell) or not cell.is_visible_in_tree() \
			or cell.tucked():
		return ""
	var face := cell.net_face_at(camera, screen)
	if face < 0:
		return ""
	return StampNet.cell_hint(StampNet.cell_at(cell.stamp_net, face))

## Die Karte der überfahrenen SCHEIBE hebt sich ein Stück, die vorige legt sich
## zurück. Nur der WECHSEL schreibt.
func _sync_step_hover(index: int) -> void:
	if index == _hovered_step:
		return
	var previous := _socket_cell(_hovered_step)
	if previous != null:
		previous.set_hovered(false)
	_hovered_step = index
	var cell := _socket_cell(index)
	if cell != null:
		cell.set_hovered(true)

## Die Kassette unter dem Zeiger zieht sich ein Stück aus der Grube, die vorige
## sinkt zurück. Nur der WECHSEL - set_hovered ist idempotent, aber ein Aufruf je
## Bild an jede Zelle wäre Arbeit für nichts.
func _sync_pack_hover(uid: int) -> void:
	if uid == _hovered_pack_uid:
		return
	var previous: DataCellView = shelf_cells.get(_hovered_pack_uid)
	if previous != null and is_instance_valid(previous):
		previous.set_hovered(false)
	_hovered_pack_uid = uid
	var cell: DataCellView = shelf_cells.get(uid)
	if cell != null and is_instance_valid(cell):
		cell.set_hovered(true)

## Würfelnetz-Feld der Grube: zeigt den Würfel unter der Maus - ruhende
## Grubenwürfel (mit Gold-Rahmen auf der oben liegenden Seite) und die
## nächsten Würfel der Warteschlange (ohne Lage, die liegen ja noch nicht).
## Verlässt die Maus den Würfel, steht das Netz noch NET_LINGER_TIME - genug,
## um in das Feld zu fahren; dort hält es, und Zellen erklären ihr Material.
func _update_pit_hover(delta: float) -> void:
	if table_screen == null or log_open:
		return  # im Rückblick gehört das Netz-Feld den Gliedern der Vergangenheit
	if is_pit_focused and phase == Phase.IDLE and not camera_rig.is_animating:
		var mouse := get_viewport().get_mouse_position()
		var index := _hovered_die_index(mouse)
		if index >= 0:
			_show_pit_net(dice.slot_defs[index], dice.face_indices[index])
			return
		var queue_index := _hovered_queue_index(mouse)
		if queue_index >= 0:
			_show_pit_net(queue_tray_view.slot_defs[queue_index], -1)
			return
		if _net_die_def != null:
			var pixel := _screen_pixel(mouse)
			if table_screen.pit_info_bar.get_rect().has_point(pixel):
				# Maus im Feld: voll zurück in den Fokus (Ausblenden abbrechen),
				# Zelle unterm Cursor erklären.
				_net_linger = NET_LINGER_TIME
				_net_fade = NET_FADE_TIME
				table_screen.set_pit_net_alpha(1.0)
				table_screen.set_pit_die_info(_net_die_def, table_screen.pit_net_face_at(pixel))
				return
			table_screen.set_pit_die_info(_net_die_def)
			if _net_linger > 0.0:
				_net_linger -= delta
				return
			# Nachlauf vorbei: über NET_FADE_TIME ausblenden.
			_net_fade -= delta
			if _net_fade > 0.0:
				table_screen.set_pit_net_alpha(_net_fade / NET_FADE_TIME)
				return
	_net_die_def = null
	table_screen.clear_pit_die()
	table_screen.set_pit_die_info(null)

## Zeigt def im Netz-Feld, voll deckend, und spannt Nachlauf + Ausblenden neu auf.
func _show_pit_net(def: DieDefinition, up_face: int) -> void:
	_net_die_def = def
	_net_linger = NET_LINGER_TIME
	_net_fade = NET_FADE_TIME
	table_screen.set_pit_die(def, up_face)
	table_screen.set_pit_net_alpha(1.0)
	table_screen.set_pit_die_info(def)

## Slot des ruhenden, sichtbaren Grubenwürfels unter screen_pos, sonst -1.
func _hovered_die_index(screen_pos: Vector2) -> int:
	var result := _ray_pick(screen_pos, 2)
	if result.is_empty():
		return -1
	var index := dice.index_of_body(result.collider)
	if index == -1 or not dice.roots[index].visible or not dice.settled[index]:
		return -1
	return index

## Slot des Warteschlangen-Würfels unter screen_pos, sonst -1 (leere Slots
## filtert find_slot_index über die Sichtbarkeit).
func _hovered_queue_index(screen_pos: Vector2) -> int:
	var result := _ray_pick(screen_pos, DiceTrayView.SLOT_PICK_LAYER)
	if result.is_empty():
		return -1
	return queue_tray_view.find_slot_index(result.collider)

## Hält die On-Screen-Buttons (Nehmen/Würfeln) jeden Frame im Takt des
## Spielzustands - unabhängig von den verstreuten Zustandswechseln.
func _sync_screen_action_buttons() -> void:
	if table_screen == null or table_screen.pit_actions_root == null:
		return
	# Die Auslage ist Gruben-Mobiliar: verlässt die Kamera die Grube, geht sie mit
	# (der nächste Grubenzoom legt sie wieder auf - _on_camera_mode_changed).
	if _route_choice_open() and not (gameplay_ui_state_visible and is_pit_focused):
		route_choice.close()
	# Der Rückblick ist ebenso Gruben-Mobiliar: die Grube zu verlassen schließt
	# ihn samt Wiederherstellung des lebenden Tisches.
	if log_open and not (gameplay_ui_state_visible and is_pit_focused):
		_close_round_log()
	if log_open:
		# Im Erinnerungs-Modus gehört der Grubenboden der Chronik; nur das
		# Netz-Feld bleibt, es zeigt die Glieder der Vergangenheit.
		table_screen.pit_actions_root.visible = false
		table_screen.pit_deal_rail.visible = false
		table_screen.pit_info_bar.visible = true
		table_screen.hide_pit_deal_hint()
		table_screen.clear_fumble_marks()
		return
	# Hier - nicht an den Setz-Stellen -, weil diese Funktion je Frame läuft und damit
	# auch zurücknimmt, was update_pit_score/_refresh_ui nebenher wieder einschalten.
	# Die Deal-Wahl braucht den ganzen Grubenboden: solange sie liegt, weicht das Mobiliar.
	var choosing := _route_choice_open()
	var show := gameplay_ui_state_visible and is_pit_focused and not choosing
	table_screen.pit_actions_root.visible = show
	# Das Würfelnetz-Feld steht dauerhaft neben den Knöpfen (leer ohne Hover).
	table_screen.pit_info_bar.visible = show
	# Die Deal-Marken am oberen Rand kommen und gehen mit dem Mobiliar.
	table_screen.pit_deal_rail.visible = show
	if choosing:
		table_screen.set_pit_die_info(null)
		table_screen.hide_pit_score()
	if not show:
		table_screen.hide_pit_deal_hint()
		table_screen.clear_fumble_marks()  # Nachglühen ist Gruben-Mobiliar
		return
	_sync_pit_deal_hint()
	var interactable := phase == Phase.IDLE and has_rolled_current_hand
	table_screen.take_action_button.disabled = not interactable or not _hand_scores()
	# Der erste Wurf braucht einen Block, ein Neuwurf einen ungehaltenen Würfel.
	var can_roll := phase == Phase.IDLE and not route_pending \
		and (not _reroll_slots().is_empty() if has_rolled_current_hand else _remaining_in_pool() > 0)
	table_screen.roll_action_button.disabled = not can_roll
	# Bank-Knopf: erst ab der ersten gefüllten Überladungs-Stufe, zeigt die Stufenzahl.
	var stages := run.stages_cleared(hand_total) if run != null else 0
	var can_bank := phase == Phase.IDLE and stages >= 1
	table_screen.bank_action_button.visible = can_bank
	if can_bank:
		table_screen.set_bank_label("Beenden ⚡×%d" % stages)
	# Der Rückblick öffnet nur zwischen zwei Händen - dann liegt nichts, was er
	# verstellen könnte.
	table_screen.log_action_button.visible = _log_can_open()

## Nachglüh-Silhouetten des Fumbles: je liegendem Würfel sein Umriss an der
## projizierten Stelle, mit der Augenzahl, die oben lag. Die Würfel des LETZTEN
## Wurfs blinken - sie haben den Fumble ausgelöst.
func _show_fumble_marks() -> void:
	var marks: Array[Dictionary] = []
	for i in _visible_pit_slots():
		marks.append({
			"pixel": table_screen.world_to_pixel(dice.bodies[i].global_position),
			"value": dice.values[i],
			"fresh": last_thrown_slots.has(i),
		})
	table_screen.show_fumble_marks(marks, _die_pixel_side())

## Kantenlänge eines Würfels in Display-Pixeln (Weltmaß projiziert).
func _die_pixel_side() -> float:
	var origin := table_screen.world_to_pixel(Vector3.ZERO)
	var edge := table_screen.world_to_pixel(Vector3(0.0, 0.0, DiceController.DIE_HALF * 2.0))
	return absf(edge.x - origin.x)

## Hinweis-Karte der Gruben-Marken: dort erreicht die Maus die Marken nicht (der
## Zeiger liegt auf dem Tisch, nicht im SubViewport) - also je Frame das Pixel
## prüfen, statt auf mouse_entered zu warten.
func _sync_pit_deal_hint() -> void:
	var token := table_screen.pit_deal_token_at(
		_screen_pixel(get_viewport().get_mouse_position()))
	if token == null:
		table_screen.hide_pit_deal_hint()
	else:
		table_screen.show_pit_deal_hint(token)

## Zeigt die Auswahl als Leucht-Podest unter jedem ausgewählten Würfel, je
## Gruppe der Kombination in eigener Farbe;
## folgt den Würfeln jeden Frame, nur in der Auswahlphase sichtbar. Mit Vollzähler
## zählt die ganze Grube: die Kombi-Würfel leuchten hell, alle übrigen liegenden
## schwach (sie werten mit, gehören aber nicht zur Kombination).
func _update_selection_glows() -> void:
	# Im Rückblick leuchten die AUFGEZEICHNETEN Auswahl-Flaggen; der Vollzähler
	# bleibt draußen, er läse die Charms der Gegenwart.
	var want := phase == Phase.IDLE and (has_rolled_current_hand or log_open)
	var die_world := DiceTrayView.DIE_SCALE * DieBuilder.HALF_EXTENT * 2.0
	var glow_side := die_world * SCORE_GLOW_SIZE_FACTOR * table_screen.pixels_per_world()
	var full_counter := want and not log_open and run != null \
		and (run.charm_ids().has(Charm.FULL_COUNTER) or _shunt_widens(_scoring_slots()))
	var combo := {}
	if full_counter:
		for s in _pit_combination_slots():
			combo[s] = true
	var colors := _selection_glow_colors() if want else {}
	for i in dice.count():
		# Glow-Stärke je Würfel: 1 hell, FAINT schwach, 0 aus.
		var intensity := 0.0
		if want and dice.roots[i].visible:
			if full_counter:
				# Vollzähler: Kombi-Würfel und vom Spieler ausgewählte hell,
				# der mitzählende Rest nur schwach.
				intensity = 1.0 if (combo.has(i) or dice.selected[i]) else FULL_COUNTER_GLOW_FAINT
			elif dice.selected[i]:
				intensity = 1.0
		if intensity > 0.0:
			var center := table_screen.world_to_pixel(dice.bodies[i].global_position)
			var color: Color = colors.get(i, TableScreen.LOOSE_GLOW_COLOR)
			if _select_glows.has(i):
				var g: Control = _select_glows[i]
				g.position = center - g.size / 2.0
				g.modulate.a = intensity
				TableScreen.set_glow_color(g, color)
			else:
				_select_glows[i] = table_screen.spawn_glow(center, glow_side, intensity, color)
		elif _select_glows.has(i):
			_select_glows[i].queue_free()
			_select_glows.erase(i)

## Mausdruck auf der Energie-Hülle: das Drücken WIRFT bereits (dieselben
## Vorbedingungen wie der Würfeln-Knopf, die Funktion prüft sie selbst). Bleibt
## die Taste liegen, packt _sync_shell_hold die Hülle, sobald sie zu rütteln
## beginnt - Drücken, Schütteln, Loslassen ist eine einzige Geste. Kam kein Wurf
## zustande, dreht Ziehen die Hülle nur (spin_impulse).
func _try_start_shell_drag(screen_pos: Vector2) -> bool:
	var result := _ray_pick(screen_pos, DiceShell.CLICK_LAYER)
	if result.is_empty():
		return false
	shell_drag_active = true
	shell_drag_start_pos = screen_pos
	shell_is_dragging = false
	_on_throw_button_pressed()
	shell_throw_pending = phase == Phase.SHELL_ANIMATING
	return true

## Gehaltene Taste: die Hülle des eben ausgelösten Wurfs geht in die Hand, sobald
## sie über der Grube ankommt. Je Frame geprüft - eine ruhig gehaltene Maus
## meldet keine Bewegung, über die das Packen sonst liefe.
func _sync_shell_hold() -> void:
	if not shell_drag_active or not shell_throw_pending or shell_is_dragging:
		return
	if dice_shell.state != DiceShell.State.SHAKE:
		return
	shell_is_dragging = true
	camera_rig.set_tilt_locked(true)
	dice_shell.set_grabbed(true)

func _handle_shell_drag_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT:
		_end_shell_drag()
		return

	if event is InputEventMouseMotion:
		if not shell_is_dragging and event.position.distance_to(shell_drag_start_pos) > REORDER_DRAG_THRESHOLD:
			shell_is_dragging = true
			camera_rig.set_tilt_locked(true)  # Kamera ruhig halten, solange gedreht wird
			dice_shell.set_grabbed(true)  # hält beim Rütteln den Auskipp-Timer an
		if shell_is_dragging:
			if dice_shell.state == DiceShell.State.SHAKE:
				# Beim Rütteln schiebt der Spieler die Hülle frei über die Grube.
				var target: Variant = _shell_drag_target(event.position)
				if target != null:
					dice_shell.drag_to(target)
			else:
				dice_shell.spin_impulse(event.relative, get_viewport().get_camera_3d())
		return

	if event is InputEventMouseButton and not event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_end_shell_drag()  # geworfen wurde schon beim Drücken

## Zieh-Ziel der Hülle (Vector3 oder null): Die Maus zeigt auf den GRUBENBODEN -
## dort soll die Hülle sichtbar über dem Zeiger schweben. Der Bodenpunkt wird
## in die Grube geklemmt und dann ENTLANG DES KAMERASTRAHLS auf die Rüttel-Höhe
## gehoben: so bleibt die Silhouette trotz Höhen-Parallaxe innerhalb der Wände.
func _shell_drag_target(screen_pos: Vector2) -> Variant:
	var camera := get_viewport().get_camera_3d()
	var ground: Variant = _mouse_on_plane(screen_pos, 0.0)
	if camera == null or ground == null:
		return null
	var g: Vector3 = ground
	var lim_x := DicePit.PIT_HALF_X - DiceShell.SHAKE_MARGIN
	var lim_z := DicePit.PIT_HALF_Z - DiceShell.SHAKE_MARGIN
	g.x = clampf(g.x, DicePit.PIT_CENTER.x - lim_x, DicePit.PIT_CENTER.x + lim_x)
	g.z = clampf(g.z, DicePit.PIT_CENTER.z - lim_z, DicePit.PIT_CENTER.z + lim_z)
	var c := camera.global_position
	if c.y <= DiceShell.SHAKE_HEIGHT + 0.1:
		return g + Vector3.UP * DiceShell.SHAKE_HEIGHT
	return c + (g - c) * ((c.y - DiceShell.SHAKE_HEIGHT) / c.y)

func _end_shell_drag() -> void:
	if shell_is_dragging:
		camera_rig.set_tilt_locked(false)
		dice_shell.set_grabbed(false)  # Loslassen beim Rütteln kippt sofort aus
	shell_drag_active = false
	shell_is_dragging = false
	shell_throw_pending = false

## True, solange der aktuelle Wurf sichtbar läuft (Hülle oder Physik).
func _dice_in_motion() -> bool:
	return phase == Phase.SHELL_ANIMATING or phase == Phase.ROLLING

## True in allen Phasen VOR dem Rundenabschluss (inklusive laufender Würfe).
func _is_playing() -> bool:
	return phase == Phase.IDLE or _dice_in_motion()

func _can_toggle_selection() -> bool:
	return phase == Phase.IDLE and has_rolled_current_hand

## Sind die Würfel tabu? Bearbeitet wird im Laden UND im Vorlauf der neuen Runde:
## Die Werkbank bleibt offen, bis der Vertrag der Runde steht (bzw. bis zum ersten
## Wurf, wenn keine Auslage kommt) - erst dann sind die Würfel im Spiel.
func _dice_editing_locked(_def: DieDefinition = null) -> bool:
	return round_committed and phase != Phase.SHOP

## Zieht die Sperre der Werkbank nach (Unterschrift/erster Wurf).
func _sync_editing_lock() -> void:
	if table_screen != null and table_screen.workshop_window != null:
		table_screen.workshop_window.editing_locked = _dice_editing_locked()

func _pick_die_index(screen_pos: Vector2) -> int:
	var result := _ray_pick(screen_pos, 2)
	if result.is_empty():
		return -1
	return dice.index_of_body(result.collider)

## Seiten-Material der oben liegenden Seite je Wurf-Slot ("" = keins/ungewürfelt).
func _rolled_materials() -> Array[String]:
	var materials: Array[String] = []
	for i in dice.count():
		var face: int = dice.face_indices[i]
		var def: DieDefinition = dice.slot_defs[i]
		if face >= 0 and face < def.materials.size():
			materials.append(def.materials[face])
		else:
			materials.append("")
	return materials

## Die Defs bzw. Oben-Seiten eines Auswahl-Teilwurfs - dieselbe Umschlüsselung
## wie sel_values/sel_materials, damit der Zündungs-Plan in Auswahl-Indizes rechnet.
func _selected_defs(slots: Array[int]) -> Array[DieDefinition]:
	var defs: Array[DieDefinition] = []
	for s in slots:
		defs.append(dice.slot_defs[s])
	return defs

func _selected_faces(slots: Array[int]) -> Array[int]:
	var faces: Array[int] = []
	for s in slots:
		faces.append(dice.face_indices[s] if s < dice.face_indices.size() else -1)
	return faces

## Die GEZEIGTEN Werte der liegenden Würfel (Verwandlungskette + Essenz-Linse).
## Alles, was ordnet oder zielt, rechnet auf ihnen - eine per Fuchsschwanz zur 4
## verwandelte 3 IST für Reihe und Zielwahl eine 4.
func _shown_pit_values() -> Array[int]:
	if run == null:
		return dice.values
	return DiceScoring.shown_values(dice.values, run.charm_ids(),
		{DiceScoring.CTX_ESSENCE_SET: _effective_essence_sets()})

## Runen je Wurf-Slot (Slot -> Liste der Runen auf der OBEN liegenden Seite).
## Einmal HIER aufgelöst - das Echo ändert
## Auslösungen, also muss auch der Farkle-Vergleich dieselben Runen sehen.
func _slot_runes() -> Dictionary:
	var out := {}
	for i in dice.count():
		var def: DieDefinition = dice.slot_defs[i]
		if def == null:
			continue
		var face: int = dice.face_indices[i]
		var on_face := def.runes_on(face)
		if not on_face.is_empty():
			out[i] = on_face
	return out

## Essenz je Wurf-Slot (Slot -> id; Slots ohne Essenz fehlen). Einmal HIER
## aufgelöst, damit Vorschau, Nehmen und Farkle-Vergleich dieselben Würfel
## beseelt sehen.
func _slot_essences() -> Dictionary:
	var essences := {}
	for i in dice.count():
		var def: DieDefinition = dice.slot_defs[i]
		if def != null and def.essence_id != "":
			essences[i] = def.essence_id
	return essences

## Gespeicherte Basispunkte je Wurf-Slot (Phosphoreszenz) - Zustand am Würfel-
## Exemplar, den nur GameRun führt; er sammelt über den ganzen Run.
func _phosphor_stores() -> Dictionary:
	var stores := {}
	for i in dice.count():
		var def: DieDefinition = dice.slot_defs[i]
		if def == null:
			continue
		var stored := run.phosphor_store(def)
		if stored > 0:
			stores[i] = stored
	return stores

## Gespeicherter Mult je Wurf-Slot (Phosphoreszenz + Leuchtstoffröhre).
func _phosphor_mults() -> Dictionary:
	var stores := {}
	for i in dice.count():
		var def: DieDefinition = dice.slot_defs[i]
		if def == null:
			continue
		var stored := run.phosphor_mult(def)
		if stored > 0.0:
			stores[i] = stored
	return stores

## Seelen der Würfel, die diese Runde schon in der Ablage liegen - der Alkahest
## reicht sie der Quintessenz nach. Ohne den Charm bleibt die Liste leer.
func _discarded_essence_ids() -> Array[String]:
	var ids: Array[String] = []
	if not run.charm_ids().has(Charm.ALKAHEST):
		return ids
	for def in discarded_this_round:
		if def != null and def.essence_id != "" and not ids.has(def.essence_id):
			ids.append(def.essence_id)
	return ids

## Wirksame Essenz-Mengen der liegenden Würfel - EINE Auflösung je Aufruf, damit
## die Quintessenz überall dieselben geborgten Seelen sieht (inkl. Ablage).
func _effective_essence_sets() -> Dictionary:
	return EssenceEffects.effective_sets(_slot_essences(), _discarded_essence_ids())

## Essenz-Glieder je Wurf-Slot (Röntgenlicht) - sie feuern JE Würfel-Trigger;
## über die Antritte rollt die Wertung sie selbst weiter.
func _essence_links() -> Dictionary:
	var links := {}
	var sets := _effective_essence_sets()
	for i in dice.count():
		var face: int = dice.face_indices[i]
		var def: DieDefinition = dice.slot_defs[i]
		if face < 0 or def == null:
			continue
		var essence_ids := EssenceEffects.set_at(sets, i)
		var chain: Array[int] = EssenceEffects.essence_link_faces(def, face, essence_ids)
		if chain.is_empty():
			continue
		var entries: Array[Dictionary] = []
		for link_face in chain:
			var level := MaterialEffects.face_level(def, link_face)
			entries.append({
				"face": link_face,
				"value": def.faces[link_face],
				"material": def.materials[link_face] if link_face < def.materials.size() else "",
				"level": EssenceEffects.boosted_level(level, essence_ids),
				# Der ECHTE Zustand daneben: das Manometer rollt die Liste weiter
				# aus und muss dafür wandeln wie die Def, nicht wie die Wertung.
				"raw_level": level,
				"runes": def.runes_on(link_face),
			})
		links[i] = entries
	return links

## Material-Infos je Wurf-Slot: der Zustand des Materials der OBEREN Seite.
func _material_levels() -> Dictionary:
	var levels := {}
	var sets := _effective_essence_sets()
	for i in dice.count():
		var def: DieDefinition = dice.slot_defs[i]
		if def == null:
			continue
		# Der Firnis legt eine zweite Schicht auf - nur für die Wertung.
		levels[i] = {
			"level": EssenceEffects.boosted_level(
				MaterialEffects.face_level(def, dice.face_indices[i]),
				EssenceEffects.set_at(sets, i)),
		}
	return levels

## Wurf-/Runden-Zustand der Effektkatalog-Charms - in JEDE Wertung gereicht
## (Vorschau, Nehmen, Farkle-Vergleich), damit Anzeige und Rechnung gleich bleiben.
func _score_ctx() -> Dictionary:
	return {
		CharmEffects.CTX_PENDULUM: pendulum_acc,
		CharmEffects.CTX_FULL_REROLLS: full_reroll_stacks,
		CharmEffects.CTX_STREAK: momentum_streak,
		CharmEffects.CTX_POOL_EMPTY: _remaining_in_pool() <= 0,
		CharmEffects.CTX_AFTER_FARKLE: first_hand_after_farkle,
		CharmEffects.CTX_FARKLE_STACKS: run.farkle_count,
		CharmEffects.CTX_LATE_SLOTS: _late_slots(),
		# Die gelegte Reihenfolge reist wie jeder andere Slot-Zustand im ctx -
		# Vorschau, Zug, Farkle-Vergleich und Zähl-Animation lesen dieselbe Quelle.
		DiceScoring.CTX_PLAYER_ORDER: player_order.duplicate(),
		# Leer, sobald das Rampenlicht diese Runde kassiert ist - dann bekommt
		# es auch keinen Schritt mehr in der Zähl-Animation.
		CharmEffects.CTX_SPOTLIGHT: "" if run.spotlight_claimed_this_round else run.spotlight_combo,
		DiceScoring.CTX_COMBO_GROWTH: run.combo_growth,
		DiceScoring.CTX_THROTTLED: run.throttled_combos,  # Klausel-/Boss-Drossel
		DiceScoring.CTX_SHUNTED: ComboPartEffects.shunted_keys(run.scoring_parts(), run.throttled_combos, run.energy),
		DiceScoring.CTX_PARITY: run.parity_filter(),  # Schieflage/Gleichgewicht
		DiceScoring.CTX_ESSENCE_LINKS: _essence_links(),  # Röntgenlicht
		DiceScoring.CTX_MATERIAL_LEVELS: _material_levels(),  # Veredelung der Seiten
		DiceScoring.CTX_ESSENCES: _slot_essences(),  # Seele je Würfel
		DiceScoring.CTX_EQUAL_FACES: _equal_face_values(),  # Gleichschliff
		# Die EINE Aggregation: die Quintessenz borgt sich hier die Seelen der
		# anderen liegenden Würfel - danach lesen alle Hooks nur fertige Mengen.
		DiceScoring.CTX_ESSENCE_SET: _effective_essence_sets(),
		DiceScoring.CTX_RUNES: _slot_runes(),  # Runen der oben liegenden Seiten
		DiceScoring.CTX_STRESS: run.is_boss_round(),
		# Kaltverfestigung: hand-weit, also ohne Umschlüsselung in _score_ctx_for_slots.
		DiceScoring.CTX_CLAUSE_GROWTH: run.clause_face_growth(),
		DiceScoring.CTX_SLOW_START: run.slow_start_active(),
		DiceScoring.CTX_PHOSPHOR_STORE: _phosphor_stores(),  # Speicherlicht
		DiceScoring.CTX_PHOSPHOR_MULT: _phosphor_mults(),  # Speicherlicht + Leuchtstoffröhre
		# Was die bisherigen Hände der Runde gebracht haben - Dunkelkammer und
		# Gewitterfront lesen es, alle anderen fangen bei null an.
		DiceScoring.CTX_ROUND_TRIGGERS: run.round_trigger_count,
		DiceScoring.CTX_ROUND_CRITS: run.round_crit_count,
		# Lauf- und Rundenzustand der dritten Welle - alle hand-weit, also ohne
		# Umschlüsselung; nur die Erstwertungs-Marken hängen am Slot.
		DiceScoring.CTX_ENERGY: run.energy,
		DiceScoring.CTX_ROUND: run.round_number,
		DiceScoring.CTX_CHARM_SLOTS: run.charm_capacity(),
		DiceScoring.CTX_HANDS_TAKEN: hands_taken_this_round,
		DiceScoring.CTX_FUMBLES: run.round_fumbles,
		DiceScoring.CTX_ASH_FUMBLES: run.ash_fumbles,
		DiceScoring.CTX_DISCARD_SOULS: _discard_souls(),
		DiceScoring.CTX_DISCARD_VALUES: _discard_values(),
		DiceScoring.CTX_FIRST_SCORING: _first_scoring_flags(),
		DiceScoring.CTX_POOL_MATERIALS: _pool_material_faces(),  # Inventur
	}

## Material-Seiten im GANZEN Würfelpool (Inventur) - gezählt wird jede bemalte
## Seite, nicht der Würfel.
func _pool_material_faces() -> int:
	var count := 0
	for def: DieDefinition in run.owned_pool:
		if def == null:
			continue
		for material in def.materials:
			if material != "":
				count += 1
	return count

## Beseelte Würfel in der Ablage (Flaschenregal) - gezählt wird der WÜRFEL, zwei
## gleiche Seelen zählen also zweimal.
func _discard_souls() -> int:
	var souls := 0
	for def in discarded_this_round:
		if def != null and def.essence_id != "":
			souls += 1
	return souls

## Die oben liegenden Augen der Ablage - LIVE aus den Defs, damit ein späterer
## Wertwandel (Knochen, Glas) auch in der Ablage durchschlägt. Die Seite selbst
## steht fest, sie wurde beim Ablegen aufgezeichnet.
func _discard_values() -> Array[int]:
	var values: Array[int] = []
	for i in discarded_this_round.size():
		var def: DieDefinition = discarded_this_round[i]
		var face: int = discarded_faces_this_round[i] if i < discarded_faces_this_round.size() else -1
		if def == null or face < 0 or face >= def.faces.size():
			continue
		values.append(def.faces[face])
	return values

## Slot -> die Zahl, die auf ALLEN SECHS Seiten steht (Gleichschliff); ungleiche
## Würfel fehlen einfach. Aus der Def gelesen, nicht aus dem liegenden Wert.
func _equal_face_values() -> Dictionary:
	var uniform := {}
	for i in dice.count():
		var def: DieDefinition = dice.slot_defs[i]
		if def == null or def.faces.is_empty():
			continue
		var value: int = def.faces[0]
		var same := true
		for face in def.faces:
			if face != value:
				same = false
				break
		if same and value > 0:
			uniform[i] = value
	return uniform

## Slot -> wertet dieser Würfel in dieser Runde zum ersten Mal (Sternschnuppe,
## Gammablitz). Die Marke führt GameRun am Würfel-Exemplar.
func _first_scoring_flags() -> Dictionary:
	var flags := {}
	for i in dice.count():
		var def: DieDefinition = dice.slot_defs[i]
		if def != null and run.first_scoring(def):
			flags[i] = true
	return flags

## Liegt ein Vulkanblitz in der Grube? Die Aschewolke zählt genau diese Fumbles.
func _volcanic_in_pit() -> bool:
	for i in dice.count():
		var def: DieDefinition = dice.slot_defs[i]
		if def != null and dice.roots[i].visible and def.essence_id == Essence.VOLCANIC_LIGHTNING:
			return true
	return false

## Wie _score_ctx, aber auf einen Auswahl-Teilwurf umgerechnet: slot-bezogene
## Werte (late_slots) müssen auf die gefilterten Indizes übersetzt werden,
## sonst zeigt der Bodensatz auf falsche Positionen.
func _score_ctx_for_slots(slots: Array[int]) -> Dictionary:
	var ctx := _score_ctx()
	var to_filtered := {}
	for k in slots.size():
		to_filtered[slots[k]] = k
	var mapped_late: Array = []
	for s in ctx.get(CharmEffects.CTX_LATE_SLOTS, []):
		if to_filtered.has(s):
			mapped_late.append(to_filtered[s])
	ctx[CharmEffects.CTX_LATE_SLOTS] = mapped_late
	# Die angesagte Reihenfolge nennt Slots - auf die gefilterte Auswahl
	# umschlüsseln, sonst zählt die Vorschau in einer fremden Reihenfolge.
	var mapped_order: Array = []
	for s in ctx.get(DiceScoring.CTX_PLAYER_ORDER, []):
		if to_filtered.has(s):
			mapped_order.append(to_filtered[s])
	ctx[DiceScoring.CTX_PLAYER_ORDER] = mapped_order
	# Glieder hängen ebenfalls am Slot - auf die gefilterte Auswahl umschlüsseln,
	# sonst feuern sie am falschen Würfel (gilt für beide Glieder-Schlüssel).
	var mapped_links := {}
	var links: Dictionary = ctx.get(DiceScoring.CTX_ESSENCE_LINKS, {})
	for s in links:
		if to_filtered.has(s):
			mapped_links[to_filtered[s]] = links[s]
	ctx[DiceScoring.CTX_ESSENCE_LINKS] = mapped_links
	# Material-Zustände hängen ebenso am Slot - ohne Umschlüsselung wertet jede
	# Auswahl-Vorschau die falschen Würfel als veredelt.
	var mapped_levels := {}
	var levels: Dictionary = ctx.get(DiceScoring.CTX_MATERIAL_LEVELS, {})
	for s in levels:
		if to_filtered.has(s):
			mapped_levels[to_filtered[s]] = levels[s]
	ctx[DiceScoring.CTX_MATERIAL_LEVELS] = mapped_levels
	# Essenzen, Runen und der Phosphor-Speicher hängen ebenso am Slot.
	for essence_key in [DiceScoring.CTX_ESSENCES, DiceScoring.CTX_ESSENCE_SET, DiceScoring.CTX_RUNES,
			DiceScoring.CTX_PHOSPHOR_STORE, DiceScoring.CTX_PHOSPHOR_MULT,
			DiceScoring.CTX_FIRST_SCORING, DiceScoring.CTX_EQUAL_FACES]:
		var mapped := {}
		var source: Dictionary = ctx.get(essence_key, {})
		for slot in source:
			if to_filtered.has(slot):
				mapped[to_filtered[slot]] = source[slot]
		ctx[essence_key] = mapped
	return ctx

## Bodensatz: die Hand aus dem LETZTEN Block der Runde.
func _late_slots() -> Array:
	var late: Array = []
	if _remaining_in_pool() <= 0:
		for i in active_kinds.size():
			late.append(i)
	return late

func _remaining_in_pool() -> int:
	return round_pool_kinds.size() - next_draw_index

func _draw_one() -> DieDefinition:
	var def: DieDefinition = round_pool_kinds[next_draw_index]
	next_draw_index += 1
	return def

## Merkt einen gebrauchten Würfel für die Runde (Phönixfeder, Fuchsfeuer, Alkahest).
## face ist die Seite, mit der er abgelegt wurde - das Fuchsfeuer zählt ihre Augen.
## Diese Liste ist die EINE Wahrheit der Wertung; die ABLAGE im Pit führt dieselben
## Würfel in ihrer eigenen (reihenweise gemischten) Ordnung.
func _discard_kind(def: DieDefinition, face: int) -> void:
	discarded_this_round.append(def)
	discarded_faces_this_round.append(face)

## Legt die ganze liegende Grube ab - je Würfel mit der Seite, die oben lag; der
## Tisch SCHLUCKT ihn an seinem Liegeplatz und er verschwindet aus der Grube (ein
## Würfel wird nie zweimal gezeigt). Auch ein Würfel ohne Körper wandert mit: die
## Ablage muss jeden abgelegten Würfel führen, sonst fehlt er im neuen Pool.
func _discard_pit() -> void:
	var defs: Array[DieDefinition] = []
	var faces: Array[int] = []
	var from: Array = []
	for i in active_kinds.size():
		var face: int = dice.face_indices[i] if i < dice.face_indices.size() else -1
		_discard_kind(active_kinds[i], face)
		defs.append(active_kinds[i])
		faces.append(face)
		if i < dice.count() and dice.roots[i].visible:
			from.append(dice.bodies[i].global_transform)
			dice.roots[i].visible = false
		else:
			from.append(null)
	_swallow_dice(defs, faces, from)

## Wie viele Warteschlangen-Würfel der nächste Wurf zieht: der erste Wurf einer Hand
## den ganzen nächsten Block, ein Neuwurf keinen.
func _current_queue_size() -> int:
	if has_rolled_current_hand or next_block >= round_block_sizes.size():
		return 0
	return round_block_sizes[next_block]

## Die liegenden Würfel, die ein Neuwurf wieder wirft: alles Ungehaltene.
func _reroll_slots() -> Array[int]:
	var slots: Array[int] = []
	for i in dice.count():
		if dice.roots[i].visible and not dice.selected[i]:
			slots.append(i)
	return slots

## Pool- und Warteschlangen-Tray zeigen zusammen den ungezogenen Pool-Rest:
## die Warteschlange ist ein festes Fenster am Zieh-Cursor, der Pool alles
## danach. Beide werden komplett neu befüllt - die Lücke entsteht immer hinten.
func _refresh_deck_trays() -> void:
	if not deck_shift_ghosts.is_empty():
		return  # Aufrück-Animation ruft am Ende selbst _refresh_deck_trays
	queue_tray_view.ensure_capacity(_queue_capacity())
	queue_window_size = _queue_display_capacity()
	var queue_defs := round_pool_kinds.slice(next_draw_index, next_draw_index + queue_window_size)
	queue_tray_view.fill(queue_defs)  # leer, solange nicht aktiviert
	_sync_queue_stage()  # und die Plätze fahren auf, was der Pool hergibt
	if _pool_seated_standing():
		var seats := _tray_holes(_pool_tray_source())
		pool_tray_view.ensure_capacity(seats.size())  # Lücken belegen ihren Platz mit
		pool_tray_view.fill(seats)
		return
	# Geparkt trägt das Tray den SITZ-PLAN: Platz i IST Deck-Eintrag i, gezogene
	# hinterlassen Lücken - nichts rückt einzeln nach, nur der ganze Träger.
	pool_tray_view.ensure_capacity(maxi(round_pool_kinds.size() + _labor_seat_room(), 1))
	pool_tray_view.fill(_carrier_seats())
	_sync_carrier_shift()

## Die Belegung des Pool-Trays MIT allen Würfeln - auch denen, deren Körper
## gerade woanders steht. Im Laden ist die Runde vorbei und der ganze Vorrat
## liegt da, sonst der noch ungezogene Rest hinter dem Warteschlangen-Fenster.
func _pool_tray_source() -> Array[DieDefinition]:
	if run == null:
		return [] as Array[DieDefinition]
	if phase == Phase.SHOP:
		return run.owned_pool
	var pool_start := next_draw_index + _queue_display_capacity()
	# Vor dem Zurren ist der Stapel der Pool ohne die Labor-Würfel: sie behalten
	# trotzdem ihren Sitz (als Lücke, _tray_shows), statt die Reihe aufrücken zu lassen.
	if not round_committed and next_draw_index == 0 and not run.labor_dice().is_empty():
		var seats: Array[DieDefinition] = []
		var drawn := 0
		for die in run.owned_pool:
			if run.die_in_labor(die):
				if drawn >= pool_start:
					seats.append(die)
			elif drawn < pool_start:
				drawn += 1
			else:
				seats.append(die)
		return seats
	return round_pool_kinds.slice(pool_start, round_pool_kinds.size())

## Zeigt ein Bank-Tray den Körper dieses Würfels? Ein Pool-Würfel LIEGT im Pool, bis
## er auf das PODEST fährt; dort ist sein Sitz leer (der EINE Ort-Zustand
## _bench_die) - daneben im Tray wäre er ein zweiter Leib. REINE Anzeige: gezogen, geworfen und gewertet
## wird er wie jeder andere, und die Warteschlange (Grube) zeigt ihn weiter.
func _tray_shows(def: DieDefinition) -> bool:
	# Beim TAUSCH bleibt der Sitz leer, bis der alte Würfel unten hinaus ist - der
	# Eintrag trägt schon den neuen Inhalt, aber gezeigt wird er erst danach.
	if def != null and def == _exchange_hidden:
		return false
	# Ebenso beim Einsetzen aus einem Würfel-Paket: bis der neue landet.
	if def != null and _assign_hidden.has(def):
		return false
	# Und wer gerade vom Podest HEIMfliegt, ist auch noch nicht da.
	if def != null and def == _bench_homing:
		return false
	# Ein Würfel in der BLOCK-ANSICHT liegt in der Auslage.
	if def != null and _block_view_holds(def):
		return false
	# Ein Würfel im LABOR liegt in der Kammer; sein Sitz bleibt leer.
	if def != null and run != null and (run.die_in_labor(def) or _labor_homing_dice.has(def)):
		return false
	return DiceTrayView.seat_shows(def, null, def != null and def == _bench_die)

## Dieselbe Liste mit LÜCKEN statt Auslassungen: der Platz eines abwesenden
## Würfels bleibt leer, alle anderen behalten ihren Sitz. Nur so bleibt Platz i
## derselbe Würfel wie vorher - das Pool-Tray ist eine Ordnung, keine Aufreihung.
func _tray_holes(defs: Array[DieDefinition]) -> Array[DieDefinition]:
	var seats: Array[DieDefinition] = []
	for def in defs:
		seats.append(def if _tray_shows(def) else null)
	return seats

## Shop-Eröffnung: der ganze Bestand ruht sichtbar im Pool-Tray und die
## Warteschlange ist leer - die Runde ist vorbei, es wird nicht mehr gezogen.
func _return_dice_to_pool_tray() -> void:
	queue_tray_view.clear()
	_sync_queue_stage()
	if not _pool_seated_standing():
		return  # der Vorrat fährt gerade erst herauf (siehe _play_tray_return)
	pool_tray_view.ensure_capacity(run.owned_pool.size())
	pool_tray_view.fill(_tray_holes(_pool_tray_source()))
	_forget_tray_assign_marks()

## Warteschlangen-Fenster: fest HAND_SIZE Plätze.
func _queue_capacity() -> int:
	return HAND_SIZE

## Das Warteschlangen-Fenster ist der NÄCHSTE Block (0 vor dem ersten Grubenzoom).
func _queue_display_capacity() -> int:
	if not queue_activated or next_block >= round_block_sizes.size():
		return 0
	return round_block_sizes[next_block]

## Legt die Blöcke der Runde fest: je Pool-Block seine spielbaren Würfel.
func _load_round_blocks() -> void:
	round_pool_kinds = [] as Array[DieDefinition]
	round_block_sizes = []
	next_block = 0
	for block: Array in run.round_blocks():
		round_block_sizes.append(block.size())
		for die: DieDefinition in block:
			round_pool_kinds.append(die)

## Ein gespielter Block kehrt als eigene Hand ans Stapel-Ende zurück (Phönix, Bumerang).
func _append_block(defs: Array[DieDefinition]) -> void:
	if defs.is_empty():
		return
	round_pool_kinds.append_array(defs)
	round_block_sizes.append(defs.size())

## Weltposition des Deck-Eintrags deck_index bei Zieh-Cursor cursor (gleiche
## Aufteilung Warteschlange/Pool wie _refresh_deck_trays).
func _deck_slot_position(deck_index: int, cursor: int) -> Vector3:
	var offset := deck_index - cursor
	if offset < _queue_display_capacity():
		return queue_tray_view.slot_global_position(offset)
	# Im Pool-Tray hat JEDER Eintrag seinen Sitz - ein abwesender Würfel lässt ihn
	# leer, statt die Reihe aufrücken zu lassen. Also reine Indexrechnung.
	return pool_tray_view.slot_global_position(offset - _queue_display_capacity())

## Freier, nicht-kollidierender Würfel für die Gleit-Animationen.
func _spawn_deck_ghost(def: DieDefinition) -> Node3D:
	var ghost := FloatingDie.build_ghost(def)
	add_child(ghost)
	ScreenReflection.mark_reflective(ghost)  # gleitet über das Glas -> spiegelt sich
	return ghost

## Lässt die verbleibenden Deck-Würfel sichtbar aufrücken, nachdem shift
## Würfel gezogen wurden: beide Trays werden durch Ghost-Würfel ersetzt, die
## zu ihrer neuen Slot-Position gleiten; danach übernimmt die Slot-Anzeige.
func _animate_deck_shift(shift: int) -> void:
	if shift <= 0:
		return
	_cancel_deck_shift()
	var old_cursor := next_draw_index - shift
	queue_tray_view.clear()
	# Der geparkte Träger rührt sich nicht: dort ist der Sitz FEST, und geleert wird
	# ein Platz von seiner eigenen Abfahrt (_leave_carrier_seats).
	if _pool_standing:
		pool_tray_view.clear()
	deck_shift_tween = create_tween()
	deck_shift_tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	deck_shift_tween.set_parallel(true)
	var cap := _queue_display_capacity()
	for deck_index in range(next_draw_index, round_pool_kinds.size()):
		var new_offset := deck_index - next_draw_index
		var old_offset := deck_index - old_cursor
		if new_offset >= cap:
			# Bleibt im Pool-Bereich: ein abwesender Würfel (aufgespannt, im Dossier)
			# hat keinen Körper, der aufrücken könnte, und im versenkten Vorrat rückt
			# sichtbar gar nichts auf.
			if not _pool_standing or not _tray_shows(round_pool_kinds[deck_index]):
				continue
		elif old_offset >= cap:
			# Kommt NEU aus dem versenkten Vorrat in die Warteschlange - der fährt per
			# Plattform hoch (_sync_queue_stage), nicht als Gleiter über den Tisch.
			continue
		# Ansonsten Umsortieren INNERHALB der Warteschlange: das gleitet an der Fläche.
		var ghost := _spawn_deck_ghost(round_pool_kinds[deck_index])
		ghost.global_position = _deck_slot_position(deck_index, old_cursor)
		deck_shift_ghosts.append(ghost)
		deck_shift_tween.tween_property(ghost, "global_position", _deck_slot_position(deck_index, next_draw_index), DECK_SHIFT_DURATION)
	deck_shift_tween.chain().tween_callback(_finish_deck_shift)

func _finish_deck_shift() -> void:
	_cancel_deck_shift()
	_refresh_dice_trays()

## Trays neu setzen, aus der richtigen Quelle: im Laden ist die Runde vorbei und
## der ganze Vorrat liegt im Pool-Tray, sonst zeigt es den Rundenstapel. Hält an,
## solange eine Aufrück-Animation läuft - die ruft am Ende selbst her.
func _refresh_dice_trays() -> void:
	if not deck_shift_ghosts.is_empty():
		return
	if phase == Phase.SHOP:
		_return_dice_to_pool_tray()
	else:
		_refresh_deck_trays()
		_forget_tray_assign_marks()

func _cancel_deck_shift() -> void:
	if deck_shift_tween:
		deck_shift_tween.kill()
		deck_shift_tween = null
	for ghost in deck_shift_ghosts:
		ghost.queue_free()
	deck_shift_ghosts.clear()

func _on_throw_button_pressed() -> void:
	if phase != Phase.IDLE or route_pending:
		return
	# Der erste Wurf braucht einen Block, ein Neuwurf einen ungehaltenen Würfel.
	var reroll_slots := _reroll_slots() if has_rolled_current_hand else ([] as Array[int])
	if has_rolled_current_hand and reroll_slots.is_empty():
		return
	if not has_rolled_current_hand and _remaining_in_pool() <= 0:
		return
	# Ohne Auslage (Runde 1) zurrt der erste Wurf die Runde fest.
	_commit_round()
	# Eine laufende Aufreihung beenden - der neue Wurf übernimmt die Würfel.
	_cancel_lineup()
	_close_side_bet_betting()  # der erste Wurf schließt die Wettannahme
	if table_screen != null:
		table_screen.set_round_pulse(true)

	# Was in die Energie-Hülle fliegt: beim ersten Wurf der Block aus der
	# Warteschlange, beim Neuwurf dieselben Würfel von ihrem Liegeplatz.
	var fly_positions: Array[Vector3] = []
	var fly_defs: Array[DieDefinition] = []
	if has_rolled_current_hand:
		for i in reroll_slots:
			fly_positions.append(dice.bodies[i].global_position)
			fly_defs.append(active_kinds[i])
			dice.roots[i].visible = false
	else:
		for i in _current_queue_size():
			fly_positions.append(queue_tray_view.slot_global_position(i))
			fly_defs.append(queue_tray_view.slot_defs[i])

	# Gehaltene Würfel gleiten an den oberen Grubenrand, statt zwischen den
	# frisch geworfenen unterzugehen.
	var move_top_indices: Array[int] = []
	var move_top_targets: Array[Vector3] = []
	if has_rolled_current_hand:
		var selected_indices: Array[int] = []
		for i in dice.count():
			if dice.selected[i]:
				selected_indices.append(i)
		# Nach Z sortiert behalten sie beim Hochgleiten ihre Reihen-Ordnung.
		selected_indices.sort_custom(func(a: int, b: int) -> bool:
			return dice.bodies[a].global_position.z < dice.bodies[b].global_position.z)
		for k in selected_indices.size():
			var i: int = selected_indices[k]
			move_top_indices.append(i)
			move_top_targets.append(_pit_top_row_position(k, selected_indices.size(), dice.bodies[i].global_position.y))

	phase = Phase.SHELL_ANIMATING
	_sfx(&"dice_throw")

	var cursor_before_draw := next_draw_index
	last_throw_was_reroll = has_rolled_current_hand
	# Jeder Wurf setzt die Ansage zurück - die neue Lage legt der Spieler selbst;
	# der Fumble-Vergleich bekommt vorher noch die ALTE Ansage geschnappt.
	var declared_before := player_order.duplicate()
	player_order.clear()
	var thrown_indices: Array[int] = []
	if not has_rolled_current_hand:
		# Erster Wurf der Hand: der nächste Block, ganz.
		hand_note = ""
		active_kinds = []
		var block_size: int = round_block_sizes[next_block]
		next_block += 1
		for i in block_size:
			active_kinds.append(_draw_one())
			thrown_indices.append(i)
		dice.set_slot_defs(active_kinds)
	else:
		# Neuwurf: DIESELBEN Würfel fallen noch einmal, gehaltene bleiben liegen.
		pre_reroll_values = dice.values.duplicate()
		pre_reroll_materials = _rolled_materials()
		pre_reroll_essences = _slot_essences()
		pre_reroll_runes = _slot_runes()
		pre_reroll_essence_links = _essence_links()
		pre_reroll_levels = _material_levels()
		pre_reroll_phosphor = _phosphor_stores()
		pre_reroll_phosphor_mult = _phosphor_mults()
		pre_reroll_first_scoring = _first_scoring_flags()
		pre_reroll_order = declared_before
		thrown_indices = reroll_slots.duplicate()
		# Effektkatalog-Zähler: Pendel, Anker, Roter Knopf.
		rerolls_this_hand += 1
		pendulum_acc += 2 * thrown_indices.size()  # Pendel schwingt hoch (überlebt Runden)
		if thrown_indices.size() == active_kinds.size():
			full_reroll_stacks += 1
		_update_charm_badges()
	last_thrown_slots = thrown_indices.duplicate()
	# Die Warteschlange rückt IN der Fläche auf, ihr Schwanz wird frei - und vom
	# Träger fährt je gezogenem Würfel eine eigene Plattform ab. Beides VOR dem
	# Gleiten: danach kennt der Schreiber die Lücken.
	var drawn_seats: Array[int] = []
	if not last_throw_was_reroll:
		drawn_seats = _drawn_carrier_seats(cursor_before_draw, fly_defs.size())
	_shift_queue_occupancy(next_draw_index - cursor_before_draw)
	_leave_carrier_seats(drawn_seats)
	_animate_deck_shift(next_draw_index - cursor_before_draw)

	await _play_shell_roll(fly_positions, fly_defs, move_top_indices, move_top_targets)
	if phase != Phase.SHELL_ANIMATING:
		dice_shell.clear_ghosts()
		return  # Spiel wurde während der Hüllen-Animation zurückgesetzt

	# poured_out feuert im Berst-Moment des Wirbels - erst dann starten die
	# echten Würfel; Ort, Lage und Bewegung jedes Taumel-Würfels gehen auf
	# seinen Wurf-Würfel über.
	dice_shell.play_release()
	await dice_shell.poured_out
	var burst := dice_shell.release_states()
	dice_shell.clear_ghosts()
	if phase != Phase.SHELL_ANIMATING:
		return  # Spiel wurde während des Auskippens zurückgesetzt

	var start_positions := _throw_start_positions(burst)
	for k in thrown_indices.size():
		var i: int = thrown_indices[k]
		var basis := dice.start_transforms[i].basis
		if k < burst.size():
			basis = burst[k]["basis"]
		dice.start_transforms[i] = Transform3D(basis, start_positions[k])
	phase = Phase.ROLLING
	dice.throw_slots(thrown_indices, throw_force, spin_strength, DicePit.PIT_CENTER, burst)
	_refresh_ui()

## Startpositionen der Wurf-Würfel: die BERST-STÄNDE des Wirbels - jeder echte
## Würfel startet, wo sein Taumel-Würfel im Auskipp-Moment flog (burst =
## release_states, VOR clear_ghosts geschnappt). Geklemmt in den Gruben-
## Innenraum (die Energiewände sind 16 hoch - außerhalb spawnte er IN der
## Wand), und überschneidungsfrei gehalten: zu nahe Starts katapultiert die
## Physik-Depenetration aus der Wurfbahn, der spätere weicht nach oben aus.
## Rückfall ohne Bahn-Stand: das alte 3x2-Raster am Wirbel-Zentrum.
func _throw_start_positions(burst: Array[Dictionary]) -> Array[Vector3]:
	var mouth := dice_shell.mouth_position()
	var lim_x := DicePit.PIT_HALF_X - 2.3
	var lim_z := DicePit.PIT_HALF_Z - 2.3
	var center := mouth
	center.x = clampf(center.x, DicePit.PIT_CENTER.x - lim_x - 2.3, DicePit.PIT_CENTER.x + lim_x - 2.3)
	center.z = clampf(center.z, DicePit.PIT_CENTER.z - lim_z - 2.3, DicePit.PIT_CENTER.z + lim_z - 2.3)
	var dir := DicePit.PIT_CENTER - center
	dir.y = 0.0
	dir = dir.normalized() if dir.length() > 0.01 else Vector3.FORWARD
	var right := dir.cross(Vector3.UP).normalized()
	var positions: Array[Vector3] = []
	for i in dice.count():
		var p: Vector3
		if i < burst.size():
			p = burst[i]["position"]
		else:
			var col := float(i % 3) - 1.0
			var row := float(int(i / 3.0))
			p = center + right * col * 2.3 + Vector3.UP * row * 2.3 \
				+ dir * randf_range(-0.3, 0.3)
		p.x = clampf(p.x, DicePit.PIT_CENTER.x - lim_x, DicePit.PIT_CENTER.x + lim_x)
		p.z = clampf(p.z, DicePit.PIT_CENTER.z - lim_z, DicePit.PIT_CENTER.z + lim_z)
		positions.append(p)
	# Die Taumel-Würfel sind gleich groß wie die echten und kollidieren im
	# Wirbel miteinander - Berst-Stände stehen also schon physisch frei. Der
	# Schutz greift nur noch, wenn die Wand-Klemmung zwei zusammenschiebt;
	# die alte 2,3er-Schwelle hob sonst halbe Schwärme sichtbar an.
	for a in positions.size():
		for b in range(a + 1, positions.size()):
			if positions[a].distance_to(positions[b]) < 1.5:
				positions[b].y += 1.5
	return positions

## Zielposition eines geschützten Würfels am oberen Grubenrand: mittig
## zentrierte Reihe; y bleibt die des Würfels (kein Höhensprung).
func _pit_top_row_position(slot_number: int, count: int, y: float) -> Vector3:
	var span := PIT_TOP_ROW_SPACING * float(count - 1)
	var z := -span * 0.5 + PIT_TOP_ROW_SPACING * float(slot_number)
	return Vector3(DicePit.PIT_CENTER.x + PIT_TOP_ROW_X, y, DicePit.PIT_CENTER.z + z)

## Rückt die ausgerollten Würfel in eine zentrierte Reihe in der Grubenmitte -
## GENAU in der Zählreihenfolge (DiceScoring.trigger_order, Auswahl = Kombination):
## Reihe und Zählung sind dasselbe Ding, also darf es hier keinen zweiten
## Vergleicher geben. Die unbeteiligten Würfel hängen sich dahinter. Der
## Aufrichtung ist es egal - jeder Würfel behält seine gewürfelte Oben-Seite und
## dreht sich nur gerade. Die Körper werden eingefroren; der nächste Wurf gibt
## sie wieder frei.
func _line_up_settled_dice() -> void:
	_cancel_lineup()
	# Nur sichtbare Würfel - unsichtbare Slots sollen keine Lücken reißen.
	var indices: Array[int] = []
	for i in dice.count():
		if dice.roots[i].visible:
			indices.append(i)
	if indices.is_empty():
		return
	# Die Reihe wird aus der ANSAGE gerendert; nur was sie nicht nennt, fällt
	# hinten kanonisch ein (frisch gefallene Würfel vor dem ersten Aufräumen).
	# Gerechnet wird auf den GEZEIGTEN Werten - die Reihe ist die Zählreihenfolge.
	var shown := _shown_pit_values()
	# Die Auswahl IST die Kombination; die übrigen liegenden Würfel hängen sich
	# als "nur mitgezählt" dahinter - dieselbe Trennung, die trigger_order kennt.
	var selected: Array[int] = []
	for i in indices:
		if dice.selected[i]:
			selected.append(i)
	indices = DiceScoring.trigger_order(indices, shown, player_order, selected)
	player_order = indices.duplicate()
	# Alle auf die niedrigste Ruhehöhe der Gruppe - ein auf einem Nachbarn
	# liegen gebliebener Würfel würde sonst in der Reihe schweben.
	var rest_y := INF
	for i in indices:
		rest_y = minf(rest_y, dice.bodies[i].global_position.y)
	lineup_tween = create_tween()
	lineup_tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	lineup_tween.set_parallel(true)
	var span := SCORE_ROW_SPACING * float(indices.size() - 1)
	for k in indices.size():
		var body := dice.bodies[indices[k]]
		body.freeze = true
		var target := Vector3(DicePit.PIT_CENTER.x + SCORE_ROW_X, rest_y,
			DicePit.PIT_CENTER.z - span * 0.5 + SCORE_ROW_SPACING * float(k))
		lineup_tween.tween_property(body, "global_transform",
			Transform3D(_readable_upright_basis(body.global_basis), target), LINEUP_DURATION)

## Wie _snapped_upright_basis, zusätzlich so um die Hochachse gedreht, dass
## die Ziffer der Oben-Seite für den Spieler aufrecht steht.
func _readable_upright_basis(basis: Basis) -> Basis:
	var snapped := _snapped_upright_basis(basis)
	for axis: String in DiceController.AXIS_DIRECTIONS:
		if (snapped * DiceController.AXIS_DIRECTIONS[axis]).dot(Vector3.UP) < 0.9:
			continue
		var text_up: Vector3 = snapped * DiceController.FACE_TEXT_UP[axis]
		return Basis(Vector3.UP, atan2(text_up.z, text_up.x)) * snapped
	return snapped

## Nächstgelegene achsenparallele Ausrichtung: jede Achse rastet auf die
## Weltachse mit dem größten Anteil ein - die Oben-Seite bleibt oben.
func _snapped_upright_basis(basis: Basis) -> Basis:
	var x := _nearest_world_axis(basis.x, Vector3.ZERO)
	var y := _nearest_world_axis(basis.y, x)
	return Basis(x, y, x.cross(y))

## Weltachse (±X/±Y/±Z) mit dem größten Anteil an v, ausgenommen blocked.
func _nearest_world_axis(v: Vector3, blocked: Vector3) -> Vector3:
	var best := Vector3.ZERO
	var best_dot := -INF
	for axis: Vector3 in [Vector3.RIGHT, Vector3.UP, Vector3.BACK]:
		if absf(axis.dot(blocked)) > 0.5:
			continue
		for candidate: Vector3 in [axis, -axis]:
			if candidate.dot(v) > best_dot:
				best_dot = candidate.dot(v)
				best = candidate
	return best

func _cancel_lineup() -> void:
	if lineup_tween != null and lineup_tween.is_valid():
		lineup_tween.kill()

## Zwei gleichzeitige Bewegungen beim Wurfstart: die Wurf-Würfel fliegen in die
## Energie-Hülle (und taumeln dort als Physik-Körper weiter), gehaltene gleiten an
## den oberen Grubenrand.
func _play_shell_roll(fly_positions: Array[Vector3], fly_defs: Array[DieDefinition], move_top_indices: Array[int], move_top_targets: Array[Vector3]) -> void:
	if fly_defs.is_empty() and move_top_indices.is_empty():
		return

	var fly_tween := create_tween()
	fly_tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	# Ein Takt, den nichts füllt, dauert trotzdem seine Zeit.
	fly_tween.tween_interval(SHELL_FLY_DURATION)
	fly_tween.set_parallel(true)

	var fly_ghosts: Array[Node3D] = []
	var mouth := dice_shell.mouth_position()
	for i in fly_defs.size():
		var ghost := _spawn_deck_ghost(fly_defs[i])
		ghost.global_position = fly_positions[i]
		fly_ghosts.append(ghost)
		var target := mouth + Vector3(randf_range(-0.6, 0.6), randf_range(-0.4, 0.4), randf_range(-0.6, 0.6))
		fly_tween.tween_property(ghost, "global_position", target, SHELL_FLY_DURATION)

	for k in move_top_indices.size():
		var body := dice.bodies[move_top_indices[k]]
		body.freeze = true
		fly_tween.tween_property(body, "global_position", move_top_targets[k], SHELL_FLY_DURATION)

	await fly_tween.finished
	# Ankunft: Flug-Ghost gegen echten Taumel-Würfel in der Hülle tauschen.
	for i in fly_ghosts.size():
		dice_shell.capture_die(fly_defs[i], fly_ghosts[i].global_position)
		fly_ghosts[i].queue_free()

	if not fly_defs.is_empty():
		await dice_shell.play_shuffle()

func _on_roll_finished() -> void:
	phase = Phase.IDLE

	# Farkle-Prüfung: nur ein echtes Neu-Würfeln kann farkeln. Die alte Seite
	# rechnet mit IHREN Essenz-Gliedern (vor dem Neuwurf), wie mit den
	# alten Materialien.
	var old_ctx := _score_ctx()
	old_ctx[DiceScoring.CTX_ESSENCE_LINKS] = pre_reroll_essence_links
	old_ctx[DiceScoring.CTX_MATERIAL_LEVELS] = pre_reroll_levels
	old_ctx[DiceScoring.CTX_ESSENCES] = pre_reroll_essences
	old_ctx[DiceScoring.CTX_ESSENCE_SET] = EssenceEffects.effective_sets(pre_reroll_essences, _discarded_essence_ids())
	old_ctx[DiceScoring.CTX_RUNES] = pre_reroll_runes
	old_ctx[DiceScoring.CTX_PHOSPHOR_STORE] = pre_reroll_phosphor
	old_ctx[DiceScoring.CTX_PHOSPHOR_MULT] = pre_reroll_phosphor_mult
	old_ctx[DiceScoring.CTX_FIRST_SCORING] = pre_reroll_first_scoring
	old_ctx[DiceScoring.CTX_PLAYER_ORDER] = pre_reroll_order
	if last_throw_was_reroll and not DiceScoring.is_strictly_better(dice.values, pre_reroll_values, run.charm_ids(), _rolled_materials(), pre_reroll_materials, run.scoring_parts(), _score_ctx(), old_ctx, hands_taken_this_round == 0):
		# Anker: der ERSTE Neuwurf jeder Hand kann nicht farkeln.
		if CharmEffects.anchor_saves(run.charm_ids(), rerolls_this_hand):
			hand_note = "Anker: Der erste Neuwurf kann nicht fumblen – die Hand läuft weiter."
			_flash_charm_and_pad(run.charm_ids().find(Charm.ANCHOR))
			_resume_hand(true)
			return
		# Löschgas: ein beteiligter CO2-Würfel schluckt den Fumble, einmal je Hand.
		var smother := -1 if smother_used_this_hand else run.smother_slot(active_kinds, _visible_pit_slots())
		if smother >= 0:
			smother_used_this_hand = true
			hand_note = "Löschgas: Der Fumble verpufft."
			_flash_scoring_die(smother)
			_resume_hand(true)
			return
		_on_farkle()
		return

	# Beste offene Kombination automatisch vorschlagen (frei umklickbar), erst
	# DANACH aufreihen - die Reihe sortiert die Kombinations-Würfel nach links.
	dice.clear_selection()
	_auto_select_best_combo()

	_line_up_settled_dice()

	has_rolled_current_hand = true
	_log_record_throw()
	_refresh_deck_trays()
	_refresh_ui()

## Die Hand läuft nach einem VERZIEHENEN Fumble weiter: beste Kombination neu
## vorschlagen, wahlweise aufreihen, den Wurf buchen und alles neu zeichnen.
func _resume_hand(line_up: bool) -> void:
	dice.clear_selection()
	_auto_select_best_combo()
	if line_up:
		_line_up_settled_dice()
	has_rolled_current_hand = true
	last_throw_was_reroll = false
	_log_record_throw()
	_refresh_deck_trays()
	_refresh_ui()

## Fumble: der ganze Block geht ohne Punkte in die Ablage. Charms mildern:
## Schornsteinfeger verzeiht den ersten je Runde, Phönixfeder schickt den Block
## ans Stapel-Ende, Kristallkugel zahlt fürs Überleben.
func _on_farkle() -> void:
	var ids := run.charm_ids()

	# Schornsteinfeger: die Hand läuft mit den aktuellen Würfeln weiter;
	# ein verziehener Farkle löst KEINE Farkle-Effekte aus.
	if CharmEffects.forgives_first_farkle(ids) and not chimney_sweep_used_this_round:
		chimney_sweep_used_this_round = true
		hand_note = "Schornsteinfeger: Fumble verziehen – die Hand darf weiterlaufen."
		_resume_hand(false)
		return

	# Ankerklausel: der erste Farkle JEDER Runde ist verziehen - dieselbe
	# Mechanik wie der Schornsteinfeger, nur aus dem Vertrag.
	if run.deal_anchor_active() and not anchor_clause_used_this_round:
		anchor_clause_used_this_round = true
		hand_note = "Ankerklausel: Der erste Fumble dieser Runde zählt nicht."
		_resume_hand(false)
		return

	# Flickenteppich: einmal je Hand bleibt der höchste Würfel gehalten liegen,
	# und die Hand läuft mit ihm weiter.
	if CharmEffects.farkle_keeps_high_die(ids) and not patchwork_used_this_hand:
		patchwork_used_this_hand = true
		_keep_highest_die_and_continue(ids)
		return

	# Kein 2D-Text mehr - die Fumble-Zeremonie (rotes Neon + Tisch-Stoßwelle)
	# quittiert den echten Farkle (verziehene oben raus). Charm-Meldungen
	# (Standuhr/Phönixfeder) dürfen die Leiste weiter nutzen.
	hand_note = ""
	# Der Fumble geht in die Chronik, solange die Würfel noch liegen.
	_log_record_farkle()
	_sfx(&"round_fumble")
	if table_screen != null:
		table_screen.pit_fumble()

	# Ein verziehener Farkle (oben) zählt bewusst NICHT gegen die "Saubere Runde".
	round_farkled = true
	_refresh_side_bet_panel()

	# Der Kern zählt den Fumble (Lauf, Block, Runde), bucht Trostpreis, Pechsträhne,
	# Hitzestau und Nachbrenner - das Licht fliegt erst hinterher.
	var consolation_energy := run.note_fumble(_volcanic_in_pit())
	if run.last_fumble_lost_part != null:
		hand_note = "Hitzestau: %s ist zerstört." % run.last_fumble_lost_part.display_name
	_destroy_fumble_charm()
	if consolation_energy > 0:
		_flash_charm_and_pad(ids.find(Charm.CONSOLATION_PRIZE))
		_play_rune_energy_volley(consolation_energy)
	run.scar_fumble_dice(active_kinds, dice.face_indices)
	# Beim Fumble fliegen die Würfel zu schnell weg, um sie zu lesen: an ihrer
	# Stelle bleibt der Umriss samt Augenzahl stehen. Vor dem Verwerfen; der
	# Phönixfeder-Zweig nimmt sie genauso mit.
	if table_screen != null:
		_show_fumble_marks()
	momentum_streak = 0
	_update_charm_badges()
	first_hand_after_farkle = true

	# Scherbengericht: $2 je verworfenem Würfel - als Chip-Pakete vom Charm-Pad
	# zum Chip-Tray. Die Phase hält solange SCORING, damit kein Wurf dazwischenfunkt.
	var shard_income := CharmEffects.farkle_shard_income(active_kinds.size(), ids)
	if shard_income > 0:
		phase = Phase.SCORING
		await _play_charm_money_payout(ids.find(Charm.SHARD_COURT), shard_income, Phase.SCORING)
		if phase != Phase.SCORING:
			return  # Reset während der Zeremonie
		phase = Phase.IDLE

	# Standuhr: der Farkle verdoppelt die aktuellen Rundenpunkte.
	if CharmEffects.farkle_doubles_points(ids) and hand_total > 0:
		hand_total *= 2
		_animate_points_to(hand_total)
		hand_note = "Standuhr: Fumble – die Rundenpunkte verdoppeln sich!"

	# Phönixfeder: beim ERSTEN Fumble der Runde kehrt der Block als weitere Hand
	# ans Stapel-Ende zurück (die Hand bleibt trotzdem verloren).
	if CharmEffects.has_phoenix(ids) and not phoenix_used_this_round:
		phoenix_used_this_round = true
		_append_block(active_kinds)
		hand_note = "Phönixfeder: Fumble – der Block kehrt ans Ende des Vorrats zurück."
	else:
		_discard_pit()

	# Versicherungsbetrug: jeder echte Farkle zahlt Trostgeld.
	var consolation := run.farkle_consolation()
	if consolation > 0:
		run.add_money(consolation)

	_log_finish_entry()

	if _round_should_end():
		_on_round_complete()
	else:
		# Überlebter Farkle: Kristallkugel zahlt.
		var income := CharmEffects.farkle_survival_income(ids)
		if income > 0:
			run.add_money(income)
		_start_new_hand()

## Strafgebühr (Boss): der Fumble zerstört einen Charm - die Diskette springt aus
## ihrem Projektor, und der Tisch zieht sie ein wie beim Verkauf.
func _destroy_fumble_charm() -> void:
	var index := run.fumble_charm_loss()
	if index < 0:
		return
	var lost := run.owned_charms[index].display_name
	var disk := charm_row.release_disk(index) if charm_row != null else null
	run.destroy_charm(index)  # charms_changed baut die Reihe
	if disk != null:
		_eject_charm_disk(disk)
	hand_note = "Strafgebühr: %s ist zerstört." % lost

## Klausel-Wirkungen einer genommenen Hand: die mitwachsende Boss-Drossel. Die
## GEBÜHREN stehen nicht hier - sie zahlen an ihrem Auslöser (Servicegebühr beim
## Banken der Hand, Abzocke je gezähltem Würfel in der Zähl-Animation).
func _apply_hand_clauses(combo_key: String) -> void:
	if run.note_hand_taken(combo_key):
		_set_throttled_combos(run.throttled_combos)

## Flickenteppich: der Würfel mit der höchsten Augenzahl bleibt als einziger
## gehalten liegen, alle anderen sind wieder frei - die Hand läuft weiter, statt
## verloren zu gehen (kein Farkle-Effekt, kein Verwerfen).
func _keep_highest_die_and_continue(ids: Array[String]) -> void:
	dice.clear_selection()
	var lying: Array[int] = []
	for i in dice.count():
		lying.append(i)
	# Gleichstand: der erste passende Würfel gewinnt (CharmEffects.target_die).
	var best := CharmEffects.target_die(_shown_pit_values(), lying, true)
	if best >= 0:
		dice.set_selected(best, true)
	_line_up_settled_dice()
	has_rolled_current_hand = true
	last_throw_was_reroll = false
	hand_note = "Flickenteppich: Der höchste Würfel bleibt liegen – die Hand läuft weiter."
	_flash_charm_and_pad(ids.find(Charm.PATCHWORK_RUG))
	_log_record_throw()
	_refresh_deck_trays()
	_refresh_ui()

## Nimmt die ausgewählten Würfel als Hand (mit Vollzähler ALLE liegenden - dann
## zählt die ganze Grube): sie bilden die Kombination und liefern Basispunkte;
## physisch wandern danach ohnehin alle liegenden Würfel in die Ablage.
func _on_take_button_pressed() -> void:
	if phase != Phase.IDLE or not has_rolled_current_hand:
		return

	if not _hand_scores():
		return
	_sfx(&"dice_take")
	var slots := _hand_slots()
	var ids := run.charm_ids()
	var materials := _rolled_materials()
	var sel_values: Array[int] = []
	var sel_materials: Array[String] = []
	for s in slots:
		sel_values.append(dice.values[s])
		sel_materials.append(materials[s])

	# is_first_hand VOR dem Hochzählen von hands_taken_this_round auswerten.
	var sel_ctx := _score_ctx_for_slots(slots)
	var hand := DiceScoring.best_hand(sel_values, ids, hands_taken_this_round == 0, sel_materials, run.scoring_parts(), sel_ctx)
	# EINE Quelle wie in der Wertung - sonst nähme der Zug einen anderen Echo-Kopf
	# als die Punkte, die er gerade gezeigt hat.
	var sel_shape := DiceScoring.hand_shape(hand["key"], sel_values, ids, sel_ctx)
	var sel_participating: Array[int] = sel_shape["participating"]
	var sel_scored: Array[int] = sel_shape["scored"]
	var sel_order: Array[int] = sel_shape["order"]
	# Zähl-Reihenfolge steckt in der Wertung selbst (DiceScoring.trigger_order =
	# die aufgereihte Reihe) - kein Anordnungs-Parameter mehr, seit Krits am
	# Würfel hängen können und die Ordnung wertungsrelevant ist.
	# Schrittliste VOR den Nehmen-Effekten bauen (Knochen/Glas verändern gleich
	# die Seiten); ihre Indizes auf echte Slots zurückrechnen.
	var breakdown := ScoreBreakdown.build(hand["key"], sel_values, ids, hands_taken_this_round == 0, sel_materials, run.scoring_parts(), sel_ctx)
	# Geld, das EINZELNE Zündungen erzeugen (Goldseiten, Seelen-Geld), hängt an
	# seiner Zündung: der Plan reist in der Schrittliste mit, die Zeremonie zahlt
	# ihn dort. Noch in AUSWAHL-Indizes, also vor dem Rückrechnen anhängen.
	ScoreBreakdown.attach_activation_money(breakdown, MaterialEffects.plan_activation_money(
		_selected_defs(slots), _selected_faces(slots), sel_materials, sel_scored, ids,
		int(sel_shape["echo_slot"]), DiceScoring.essence_sets_in(sel_ctx), sel_order,
		run.is_boss_round(), hands_taken_this_round,
		sel_participating,
		run.chain_chip(String(hand["key"]))))
	_remap_breakdown_to_slots(breakdown, slots)
	# Die Chronik hält den Zug fest, BEVOR irgendetwas gebucht wird: die Zerlegung
	# ist fertig und die Grube liegt noch so da, wie sie gezählt wurde.
	_log_begin_take(breakdown, String(hand["key"]), ids)
	# Die gewerteten Slots, in ECHTEN Slots.
	var scored_slots: Array[int] = []
	for p in sel_scored:
		scored_slots.append(slots[p])
	# Module der Kette: Zählwerk wächst, Münzprüfer zahlt, Stromabnehmer lädt -
	# alles vor dem Licht.
	var take_parts := run.chain_chip(String(hand["key"]))
	_hold_part_growth(String(hand["key"]), ComboPartEffects.chip(run.scoring_parts(), String(hand["key"])))
	_suppress_money_light = true
	_part_money_shown = run.book_combo_scored(String(hand["key"]))
	_part_energy_shown = run.book_part_energy(String(hand["key"]))
	_suppress_money_light = false
	hands_taken_this_round += 1
	var new_total: int = hand_total + int(breakdown["total"])
	# Verluste zahlen an ihrem Auslöser: Servicegebühr und Steuerwetten hängen an
	# der HAND, fallen also in dem Moment an, in dem sie gebankt wird - vor dem
	# Zählen. Nie über den Kassenstand hinaus; tax_side_bets klemmt selbst und
	# lässt eine ungedeckte Wette verfallen.
	var hand_fee := run.hand_fee()
	if hand_fee > 0:
		run.add_money(-mini(hand_fee, run.money))
	var hand_wage := run.hand_wage()
	if hand_wage > 0:
		run.add_money(hand_wage)
	_tax_side_bets(slots.size())  # bucht wie eh und läßt je Zahlung einen Chip auflaufen
	await _play_take_animation(breakdown, new_total)
	if phase != Phase.SCORING:
		return  # Reset während der Animation - nichts mehr anwenden
	hand_total = new_total

	# Rundenbilanz für die Nebenwetten fortschreiben (beste Kombi + höchste Hand;
	# taken_dice_this_round folgt weiter unten, daher Fenster-Refresh erst danach).
	round_best_combo_rank = maxi(round_best_combo_rank, SideBet.combo_rank(hand["key"]))
	round_best_hand_score = maxi(round_best_hand_score, int(breakdown["total"]))

	# Nehmen-Effekte der Materialien - die gewerteten AUSGEWÄHLTEN Würfel (mit
	# Vollzähler ALLE liegenden), genau einmal hier (nie in der Vorschau);
	# Knochen/Glas verändern die Pool-Würfel dauerhaft. sel_shape steht schon.
	var participating: Array[int] = scored_slots.duplicate()
	# Die engere KOMBINATIONS-Menge auf echte Slots: Vollzähler und Krypton weiten
	# die gewertete Menge, gehören der Kombination aber nicht an (Zauberkarte).
	var combination: Array[int] = []
	for p in sel_participating:
		combination.append(slots[p])
	# Die übrige Rundenbilanz der Nebenwetten braucht die GEWERTETEN Würfel.
	_note_hand_for_side_bets(String(hand["key"]), int(breakdown["total"]), slots.size(),
		CharmEffects.transform_values(sel_values, ids), sel_scored)
	# Echo-Kammer: Kopf der Zählreihe, in Auswahl-Indizes bestimmt, dann auf den
	# echten Slot zurück.
	var echo_sel: int = sel_shape["echo_slot"]
	var echo_slot := slots[echo_sel] if echo_sel >= 0 else -1
	var take_order := DiceScoring.trigger_order(participating, _shown_pit_values(), player_order, combination)
	var report := MaterialEffects.apply_take_effects(active_kinds, dice.face_indices, materials, participating,
		ids, echo_slot, _effective_essence_sets(), take_order,
		run.is_boss_round(), _visible_pit_slots(),
		hands_taken_this_round - 1, run.round_bare_dice, discarded_this_round, combination,
		run.clause_face_growth(), take_parts)
	# Trinkgeldglas: nur die Bilanz - die Zeremonie hat jedes Paket längst an
	# seinem Krit losgeschickt, gebucht wird bei Ankunft.
	report.tip_money = ScoreBreakdown.tip_money_total(breakdown)
	# Erstwertung und Neonmarker-Zähler gehören dem Zug, nicht der Vorschau.
	run.note_dice_scored(active_kinds, participating)
	run.note_bare_dice(report.bare_dice)
	# Phosphoreszenz: der Anteil dieses Zuges wächst in den Speicher hinein - er
	# wird nie geleert. GameRun bucht, die Wertung bleibt pur. Dieselbe Stelle
	# schreibt die Hand-Zähler der Runde fort (Dunkelkammer, Gewitterfront).
	run.note_phosphor_stores(active_kinds, breakdown)
	run.note_hand_counters(breakdown)
	# Lasurpinsel: läuft die Firnis-Schicht auf einer Stufe-III-Seite ins Leere,
	# fällt stattdessen eine Material-Kopie in den Vorrat.
	run.apply_glaze_brush(active_kinds, dice.face_indices, participating)
	# Ernte und Los: gebucht SOFORT, das Licht fliegt hinterher.
	var harvest_key := String(hand["key"])
	if report.harvest > 0 and combo_labels.has(harvest_key):
		_pulsing_combos[harvest_key] = true  # der Chip zeigt den alten Wert bis zum Einschlag
	var lucky := run.book_take_runes(report, harvest_key)
	_play_rune_harvest(report.harvests, harvest_key, report.harvest)
	_play_rune_lots(lucky)
	# Brücken, Parallelschaltungen und Tscherenkow-Krits ziehen Energie. Ausgeben animiert nicht -
	# der Speicher zieht sich still aus energy_changed nach.
	report.energy_spent = int(breakdown.get("energy_spent", 0))
	if report.energy_spent > 0:
		run.spend_energy(report.energy_spent)
	# Kupfer speist je Zündung; was über den Speicher hinausläuft, verfällt.
	# Gebucht wird SOFORT, das Licht fliegt hinterher - wie beim Funkenflug.
	if report.copper_energy > 0:
		var banked := run.energy
		run.book_copper_energy(report.copper_energy)
		_play_hub_energy_volley(run.energy - banked)
	# Der Schild feuert NICHT beim Zählen - er wehrt einen Verlust ab und braucht
	# darum seinen eigenen Auslöser.
	for slot in report.blocked:
		_flare_runes(slot, true)
	# Nur der REST des Zug-Geldes: was an einer Zündung hing (Goldseiten,
	# Seelen-Geld), ist längst gebucht - Paket für Paket in seinem Moment.
	var take_money := report.money
	if not report.grown.is_empty() or not report.shrunk.is_empty() \
			or report.discard_grown:
		# Knochen/Glas haben Pool-Würfel verändert - die in der Grube
		# liegenden Würfel zeigen ihre neuen Zahlen sofort (refresh_faces).
		run.note_pool_changed()

	# Midashandschuh: eine Hand über alle sechs Würfel vergoldet jede oben
	# liegende Seite - dauerhaft, also erst NACH den übrigen Nehmen-Effekten.
	var gilded := run.apply_midas_glove(active_kinds, dice.face_indices, participating)
	if not gilded.is_empty():
		_flash_charm_and_pad(ids.find(Charm.MIDAS_GLOVE))
		for slot in gilded:
			_flash_scoring_die(slot)
		hand_note = "Midashandschuh: %d Seiten vergoldet." % gilded.size()

	# Goldener Handschlag: "erster Würfel" ist der erste der Zähl-Reihenfolge.
	var handshake_slot: int = take_order[0] if not take_order.is_empty() else -1
	if handshake_slot >= 0 and handshake_slot < active_kinds.size():
		if run.apply_golden_handshake(active_kinds[handshake_slot], int(breakdown["total"])):
			hand_note = "Goldener Handschlag: der Würfel ist pures Gold."
			await _play_golden_handshake(handshake_slot)
			if phase != Phase.SCORING:
				return  # Reset während der Zeremonie

	# Lumpensammler beim Nehmen. Straßenmusiker zahlt NICHT hier, sondern pro
	# ausgelöstem Würfel während der Zähl-Animation (siehe _play_take_animation).
	take_money += CharmEffects.rag_collector_income(dice.values, run.lumpensammler_value, ids)
	# Jackpotglocke: schlägt die ERSTE Hand der Runde das Rundenziel, klingelt es.
	var jackpot := CharmEffects.jackpot_income(ids, int(breakdown["total"]),
		run.effective_goal(), hands_taken_this_round == 1)
	if jackpot > 0:
		take_money += jackpot
		_flash_charm_and_pad(ids.find(Charm.JACKPOT_BELL))
	if take_money > 0:
		# Gebucht wird sofort, das generische Hub->Tray-Licht bleibt aus: der Zug
		# schickt EINEN eigenen Kometen aus der Grube hinterher.
		_suppress_money_light = true
		run.add_money(take_money)
		_suppress_money_light = false
		_play_take_money_comet(take_money)
	# Goldrausch: nur die ERSTE Hand der Runde, und nur wenn sie alle SECHS
	# Würfel nutzt -> Geld +20% (max. $50). hands_taken_this_round zählt oben schon.
	# Zahlt als Chip-Pakete vom Charm-Pad zum Chip-Tray, wie die Rundenende-Charms;
	# die Phase bleibt solange SCORING, damit kein Wurf dazwischenfunkt.
	if CharmEffects.gold_rush_applies(ids, participating.size(), hands_taken_this_round == 1):
		var rush := CharmEffects.gold_rush_income(run.money)
		if rush > 0:
			await _play_charm_money_payout(ids.find(Charm.GOLD_RUSH), rush, Phase.SCORING)
			if phase != Phase.SCORING:
				return  # Reset während der Zeremonie
	phase = Phase.IDLE

	# Schwungrad/Galgenhumor/Pendel/Roter Knopf fortschreiben.
	momentum_streak += 1
	first_hand_after_farkle = false
	taken_dice_this_round += dice.count()
	pendulum_acc = maxi(0, pendulum_acc - dice.count())  # Pendel schwingt zurück, nie unter 0
	full_reroll_stacks = 0
	# Abzocke und Schutzgeld sind längst kassiert - die Abzocke je gezähltem
	# Würfel (_pay_die_fees), das Schutzgeld an seinem Charm-Schritt.
	_apply_hand_clauses(String(hand["key"]))
	_update_charm_badges()
	_refresh_side_bet_panel()  # Live-Fortschritt der Nebenwetten (alle Stats final)

	# Bumerang: der erste genommene Block kehrt ans Stapel-Ende zurück.
	if CharmEffects.recycles_first_hand(ids) and not recycling_used_this_round:
		recycling_used_this_round = true
		_append_block(active_kinds)

	_discard_pit()

	_log_finish_entry()

	if _round_should_end():
		_on_round_complete()
	else:
		_start_new_hand()

## Zähl-Animation beim Nehmen (siehe ScoreBreakdown): Würfel gleiten in eine
## Reihe, dann bauen sich BASIS × MULT Schritt für Schritt auf (Kombination →
## Würfel → Charms), verschmelzen und fliegen in den Zielbalken. Ein Reset
## bricht sauber ab (phase != SCORING) - der Aufrufer wendet nichts mehr an.
func _play_take_animation(breakdown: Dictionary, new_total: int) -> void:
	phase = Phase.SCORING
	_score_seq = 0
	_score_applied = -1
	_score_pending = 0
	_score_gap = SCORE_STEP_GAP_START
	_eye_tick_applied.clear()
	_eye_planned.clear()
	_cancel_lineup()
	score_audio.begin_hand()

	# 1) Schwebende Reihe: zählende Würfel zuerst, unbeteiligte rechts daneben.
	var counting: Array[int] = []
	for slot: int in breakdown["eye_slots"]:
		if slot < dice.count() and dice.roots[slot].visible:
			counting.append(slot)
	var row := counting.duplicate()
	for i in dice.count():
		if dice.roots[i].visible and not row.has(i):
			row.append(i)
	if not row.is_empty():
		var rest_y := INF
		for i in row:
			rest_y = minf(rest_y, dice.bodies[i].global_position.y)
		var hover_y := rest_y + SCORE_HOVER_HEIGHT
		var span := SCORE_ROW_SPACING * float(row.size() - 1)
		var lift := create_tween()
		lift.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		lift.set_parallel(true)
		for k in row.size():
			var body := dice.bodies[row[k]]
			body.freeze = true
			var target := Vector3(DicePit.PIT_CENTER.x + SCORE_ROW_X, hover_y,
				DicePit.PIT_CENTER.z - span * 0.5 + SCORE_ROW_SPACING * float(k))
			lift.tween_property(body, "global_transform",
				Transform3D(_readable_upright_basis(body.global_basis), target), SCORE_LIFT_TIME)
		await lift.finished
	if phase != Phase.SCORING:
		_cleanup_take_animation()
		return

	# Leucht-Podest unter jedem zählenden Würfel, je Gruppe in ihrer Farbe.
	var die_world := DiceTrayView.DIE_SCALE * DieBuilder.HALF_EXTENT * 2.0
	var glow_side := die_world * SCORE_GLOW_SIZE_FACTOR * table_screen.pixels_per_world()
	var participating: Array[int] = []
	participating.assign(breakdown.get("participating", []))
	var groups := DiceScoring.combo_groups(breakdown["key"], dice.values, participating)
	var glow_by_slot := {}
	for i in counting:
		var glow := table_screen.spawn_glow(
			table_screen.world_to_pixel(dice.bodies[i].global_position), glow_side, 1.0,
			TableScreen.group_glow_color(groups.get(i, -1)))
		take_anim_glows.append(glow)
		glow_by_slot[i] = glow

	# 2) Kombination: Basis UND Mult reisen als Kometen über die Kombi-Leiste in
	# den Score; die Zahlen springen bei Ankunft. Zuwachs-Zahlen sofort an der Zelle.
	var key: String = breakdown["key"]
	_take_combo_key = key
	var combo_base: int = breakdown["combo"]["base_add"]
	var combo_mult: int = breakdown["combo"]["mult_add"]
	var combo_travel := 0.0
	if combo_labels.has(key):
		_tween_combo_label(combo_labels[key], PAYOUT_LABEL_GLOW_COLOR, 1.3)
		_glow_combo_chip(key, 1.0)
		var cell: Control = combo_labels[key]
		var cell_px: Vector2 = cell.position + cell.size / 2.0
		_spawn_score_gains(cell_px, combo_base, combo_mult)
		combo_travel = _fire_score_light(cell_px, "combos", ["base", "mult"],
			func() -> void: table_screen.update_pit_score(combo_base, combo_mult))
	else:
		table_screen.update_pit_score(combo_base, combo_mult)
	if not await _score_arrival_gap(combo_travel):
		return

	# 2b) Dreifacher Boden: je Kopie ein eigener Schlag vom Dock-Pad auf den Zähler.
	# Die Kombination reist pur, die Verdreifachung der Basis kommt sichtbar
	# hinterher - sonst stünde am Zähler eine Zahl ohne sichtbare Herkunft.
	for step: Dictionary in breakdown.get("combo_factor_steps", []):
		for charm_index: int in step["charm_indices"]:
			_flash_charm_and_pad(charm_index)
		var factor_px := _charm_trail_source_px(step["charm_indices"])
		var factor_base: int = step["base_after"]
		var factor_mult: float = step["mult_after"]
		_spawn_score_gains(factor_px, 0, 0, 2, 2.0)
		var factor_travel := _fire_score_light(factor_px, "charm", ["base", "mult"],
			func() -> void: table_screen.update_pit_score(factor_base, factor_mult))
		if not await _score_arrival_gap(factor_travel):
			return

	# 2c) Kombi-Module: je Steckplatz ein Schritt aus seinem Sockel.
	for step: Dictionary in breakdown.get("part_steps", []):
		if not await _play_part_step(key, step):
			return
	_play_part_scored_beat(breakdown.get("chain_keys", [key]))

	# Straßenmusiker zahlt PRO ausgelöstem Würfel: je Dock-Position ein $1-Paket,
	# im Moment des Würfel-Triggers (nicht gebündelt am Ende).
	var musician_indices: Array[int] = []
	var cids := run.charm_ids()
	for j in cids.size():
		if cids[j] == Charm.STREET_MUSICIAN:
			musician_indices.append(j)
	# Dieselbe Regel andersherum: die Abzocke kostet JE gezähltem Würfel und
	# fällt an SEINEM Schritt an, nicht gebündelt am Ende.
	var die_fee := run.scored_die_fee()

	# 3) Würfel-Schritte in Reihen-Ordnung: je Aktivierung Augen + Material,
	# dann die würfelgebundenen Charms DIESES Würfels (additiv, dann Krit) -
	# sie feuern mit ihm, nicht in der Charm-Phase. Alles strömt.
	for step_index in breakdown["die_steps"].size():
		var step: Dictionary = breakdown["die_steps"][step_index]
		var slot: int = step["slot"]
		_pay_street_musician(musician_indices)
		_pay_die_fees(die_fee)
		var die_px := table_screen.world_to_pixel(dice.bodies[slot].global_position)
		# Zuwachs-Zahlen steigen aus dem Podest unter dem Würfel auf.
		var gain_px := die_px
		if glow_by_slot.has(slot):
			var glow: Control = glow_by_slot[slot]
			gain_px = glow.position + glow.size / 2.0
		if not await _play_die_step(step, slot, die_px, gain_px, glow_by_slot):
			return
		# Ursache→Wirkung geschlossen: das Podest dimmt bei Ankunft.
		if glow_by_slot.has(slot):
			_dim_glow(glow_by_slot[slot])

	# 3b) Krit-Module: nach allen Würfeln, je Teil ein eigener Schlag.
	for step: Dictionary in breakdown.get("part_crit_steps", []):
		if not await _play_part_crit_step(key, step):
			return

	# 4) Charm-Schritte strikt in Besitz-Reihenfolge (Boni UND Faktoren an ihrer
	# Position): je Komet vom Dock-Pad in die betroffene Zahl.
	for step: Dictionary in breakdown["charm_steps"]:
		# Schutzgeld: die Gebühr fällt an SEINEM Schritt an, nie über die Kasse
		# hinaus - Basis und Mult rührt sie nicht an.
		var fee := int(step.get("fee", 0))
		if fee > 0:
			run.add_money(-mini(fee, run.money))
		# Rampenlicht: wertet nicht, hebt an SEINER Position die Kombination.
		if step.get("spotlight", false):
			if not await _play_spotlight_step(step, String(breakdown["key"])):
				return
			continue
		# Pro-Würfel-Charms: ein Meteor je ausgelöstem Würfel (Bodensatz & Co.).
		if step.has("pulses") and not step["pulses"].is_empty():
			if not await _play_charm_pulses(step):
				return
			continue
		# Krits inszenieren sich selbst: heißer Komet, Hit-Stop, Einschlag.
		if float(step.get("crit_x", 1.0)) > 1.0:
			if not await _play_crit_step(step):
				return
			continue
		for charm_index: int in step["charm_indices"]:
			_flash_charm_and_pad(charm_index)
		var source_px := _charm_trail_source_px(step["charm_indices"])
		var ctargets: Array[String] = []
		if step["base_add"] != 0 or step["base_x"] != 1:
			ctargets.append("base")
		if step["mult_add"] != 0 or not is_equal_approx(float(step["mult_x"]), 1.0):
			ctargets.append("mult")
		var cbase: int = step["base_after"]
		var cmult: float = step["mult_after"]
		_spawn_score_gains(source_px, step["base_add"], step["mult_add"], step["base_x"], step["mult_x"])
		var charm_travel := 0.0
		if not ctargets.is_empty():
			charm_travel = _fire_score_light(source_px, "charm", ctargets,
				func() -> void: table_screen.update_pit_score(cbase, cmult))
		if not await _score_arrival_gap(charm_travel):
			return

	# 4b) Rampenlicht AUS EINER KLAUSEL hat keinen Charm im Dock, also auch keinen
	# Charm-Schritt, an dem es sich einlösen könnte - es bekommt seinen eigenen.
	# claim_spotlight ist je Runde einmalig, ein Charm-Rampenlicht von oben hat
	# hier also schon kassiert und dieser Aufruf läuft ins Leere.
	if not await _play_clause_spotlight(String(breakdown["key"])):
		return

	# 5) Auf alle fliegenden Kometen warten, dann zu Basis × Mult verschmelzen.
	if not await _wait_score_comets():
		return
	# Überheiß, wenn diese Hand eine neue Überladungs-Stufe knackt.
	var clears_goal := run.stages_cleared(new_total) > run.stages_cleared(hand_total)
	# Verschmelzungs-Zeremonie (Aufladen→Umkreisen→Hit-Stop→Einschlag→Halten):
	# genau ihre Gesamtdauer abwarten, dann weiter.
	var merge_dur := table_screen.merge_orbs(breakdown["merge_total"], clears_goal)
	if not await _score_step_wait(merge_dur):
		return

	# 6) Nach-Schritte arbeiten auf der Gesamtzahl - Kometen vom Dock in die Summe.
	for step: Dictionary in breakdown["post_steps"]:
		for charm_index: int in step["charm_indices"]:
			_flash_charm_and_pad(charm_index)
		var post_source := _charm_trail_source_px(step["charm_indices"])
		var total_after: int = step["total_after"]
		_spawn_total_gain(post_source, step["total_add"], step["total_x"])
		var post_travel := _fire_score_light(post_source, "charm", ["total"],
			func() -> void: table_screen.update_pit_total(total_after, clears_goal))
		if not await _score_arrival_gap(post_travel):
			return
	if not await _wait_score_comets():
		return

	# 7) Drain: der Gesamt-Orb schrumpft in den Balken, der Balken füllt 1:1 mit -
	# an jeder Überladungs-Schwelle hält beides kurz inne (magnitude-abhängig).
	await _drain_total_to_goal(displayed_points, new_total)
	_cleanup_take_animation()

## Straßenmusiker: je besessenem Exemplar ein $1-Chip-Paket vom Dock-Pad zur
## Bank, gebucht bei Ankunft (Phase SCORING trägt die Zähl-Animation). Feuert
## einmal pro ausgelöstem Würfel - der stetige Zufluss folgt dem Zählen.
func _pay_street_musician(musician_indices: Array[int]) -> void:
	for j in musician_indices:
		_flash_charm_and_pad(j)
		_fire_charm_money_packet(_charm_trail_source_px([j]), 1, Phase.SCORING)

## Der Verlust EINES gezählten Würfels: die Abzocke-Klausel. Gebucht im Moment
## seines Zähl-Schritts (die Ausgabe-Animation läuft von selbst), nie über den
## Kassenstand hinaus.
func _pay_die_fees(die_fee: int) -> void:
	if die_fee > 0:
		run.add_money(-mini(die_fee, run.money))

## Würfel-Schritt: jede Auslösung als eigene Kette Würfel-Puls (Augen+Material)
## -> Charm-Anteil (würfelgebundene Charms, Komet vom Dock-Pad) -> Krit-Schläge
## (Material, Essenz), mit eigener Ankunftspause je Glied - so ist das Mehrfach-Auslösen
## (Quecksilber, Retrigger-Charms, Echo-Kammer) als Verzahnung sichtbar.
## false = Abbruch (Reset).
func _play_die_step(step: Dictionary, slot: int, die_px: Vector2, gain_px: Vector2, glow_by_slot: Dictionary) -> bool:
	# Je Würfel-Trigger erst seine Seiten-Zündungen, dann sein Röntgen-Glied.
	for group: Dictionary in step["die_triggers"]:
		for pulse: Dictionary in group["firings"]:
			if not await _play_die_pulse(pulse, slot, die_px, gain_px, glow_by_slot,
					step["eye_charm_indices"]):
				return false
		if not await _play_die_links(group["links"], slot, die_px, gain_px, glow_by_slot):
			return false
	return true

## Glieder-Pulse eines Würfel-Schritts: das Netz-Feld zeigt den Würfel mit dem
## GLIED im Gold-Rahmen - so wandert die Kette sichtbar. false = Abbruch (Reset).
func _play_die_links(links: Array, slot: int, die_px: Vector2, gain_px: Vector2, glow_by_slot: Dictionary) -> bool:
	for link: Dictionary in links:
		if slot < active_kinds.size():
			_show_pit_net(active_kinds[slot], int(link["face"]))
		if not await _play_die_pulse(link, slot, die_px, gain_px, glow_by_slot, []):
			return false
	return true

## Eine Auslösung des Würfel-Schritts - Aktivierung ODER Glied:
## Augen+Material-Komet, dann Charm-Anteil vom Dock-Pad, dann JEDER Krit als
## eigener Schlag (crit_steps). false = Abbruch (Reset).
func _play_die_pulse(pulse: Dictionary, slot: int, die_px: Vector2, gain_px: Vector2, glow_by_slot: Dictionary, eye_charm_indices: Array) -> bool:
	var die_charm_indices: Array = pulse.get("die_charm_indices", [])
	_flash_scoring_die(slot)
	# Geld, das DIESE Zündung erzeugt, fliegt sofort los - eine Neon-Seele mit
	# zwei Auslösungen zahlt ihr erstes Paket vor ihrer zweiten Zündung.
	_fire_die_money(die_px, int(pulse.get("money", 0)))
	if glow_by_slot.has(slot):
		_pulse_glow(glow_by_slot[slot])
	for charm_index: int in eye_charm_indices:
		_flash_charm_and_pad(charm_index)
	var p_base: int = pulse["base_after"]
	var p_mult: float = pulse["mult_after"]
	var ptargets: Array[String] = ["base"]
	if int(pulse["mult_add"]) != 0:
		ptargets.append("mult")
	_spawn_score_gains(gain_px, int(pulse["base_add"]), int(pulse["mult_add"]))
	var travel := _fire_score_light(die_px, "pit", ptargets,
		func() -> void: table_screen.update_pit_score(p_base, p_mult))
	if not await _score_arrival_gap(travel):
		return false
	# Würfelgebundene Charms: der Anteil DIESER Auslösung vom Dock-Pad.
	var pc_base := int(pulse["charm_base_add"])
	var pc_mult := int(pulse["charm_mult_add"])
	if pc_base != 0 or pc_mult != 0:
		var pca_base: int = pulse["charm_base_after"]
		var pca_mult: float = pulse["charm_mult_after"]
		var pctargets: Array[String] = []
		if pc_base != 0:
			pctargets.append("base")
		if pc_mult != 0:
			pctargets.append("mult")
		for charm_index: int in die_charm_indices:
			_flash_charm_and_pad(charm_index)
		var part_slots: Array = pulse.get("part_slots", [])
		for part_slot: int in part_slots:
			_flash_part_socket(_take_combo_key, part_slot)
		var part_foreign: Array = pulse.get("part_foreign", [])
		for socket: Dictionary in part_foreign:
			_flash_part_socket(String(socket["key"]), int(socket["slot"]))
		var pcharm_px := _charm_trail_source_px(die_charm_indices)
		if die_charm_indices.is_empty() and not part_slots.is_empty():
			pcharm_px = _part_socket_px(_take_combo_key, int(part_slots[0]))
		elif die_charm_indices.is_empty() and not part_foreign.is_empty():
			pcharm_px = _part_socket_px(String(part_foreign[0]["key"]), int(part_foreign[0]["slot"]))
		_spawn_score_gains(pcharm_px, pc_base, pc_mult)
		var ctravel := _fire_score_light(pcharm_px, "charm", pctargets,
			func() -> void: table_screen.update_pit_score(pca_base, pca_mult))
		if not await _score_arrival_gap(ctravel):
			return false
	# Krit-Schläge dieser Auslösung, EINZELN: der Würfel blitzt je Schlag erneut,
	# dann schlägt der heiße Komet am Mult ein (Hit-Stop, Stoßwellen). Ein veredelter
	# Rubin im Härteofen schlägt darum zweimal ×2 statt einmal ×4.
	for crit: Dictionary in pulse.get("crit_steps", []):
		var crit_x := float(crit["crit_x"])
		var crit_indices: Array = crit["charm_indices"]
		_flash_scoring_die(slot)
		for charm_index: int in crit_indices:
			_flash_charm_and_pad(charm_index)
		# Material- und Essenz-Krit haben kein Dock-Pad - sie kommen vom Würfel.
		var from_die: bool = crit["from_die"]
		var crit_px := die_px if from_die else _charm_trail_source_px(crit_indices)
		# Trinkgeldglas: der Einschlag zahlt bar, aus demselben Punkt, aus dem er kommt.
		_fire_die_money(crit_px, int(crit.get("tip_money", 0)))
		# Grubengas zündet MIT dem Krit - seine Basis steht schon im Stand danach.
		var crit_base: int = crit["base_after"]
		var crit_mult: float = crit["mult_after"]
		var firedamp_add := int(crit.get("firedamp_add", 0))
		if firedamp_add != 0:
			table_screen.spawn_gain_number(crit_px, "+%d" % firedamp_add, table_screen.TRAIL_BASE_COLOR)
		table_screen.spawn_gain_number(crit_px, ScoreBreakdown.format_mult(crit_x), TableScreen.CRIT_COLOR, 1.2)
		var crit_travel := _fire_score_light(crit_px, "pit" if from_die else "charm", ["mult"],
			func() -> void: table_screen.crit_pit_mult(crit_base, crit_mult, crit_x),
			TableScreen.CRIT_COLOR)
		if not await _score_arrival_gap(crit_travel):
			return false
		if not await _score_step_wait(CRIT_HOLD):
			return false
	# Knochen/Glas wandeln die Seite ZWISCHEN den Auslösungen: die Ziffer auf dem
	# Würfel zieht nach, damit die nächste Auslösung sichtbar den neuen Wert zählt.
	if pulse.has("value_after"):
		_play_eye_pips(pulse, slot, die_px)
	return true

## Augen-Pips einer Zündung. Drei Volleys im PHYSISCHEN Bereich: erst die eigene
## Wandlung (Knochen wächst, Glas schrumpft, Helium hebt), dann der Miasma-
## Aushauch samt Weitergabe, zuletzt die Radon-Bestrahlung. value_after ist um den
## Eigenverlust schon gemindert, der Stand davor liegt also um ihn höher. Die
## Bestrahlung ist der Weihrauchfass-Fall: nichts fällt heraus, die Empfänger
## bekommen trotzdem. Nie abgewartet; kommt kein Pip zustande, setzt die Ziffer
## hart um - die Anzeige hängt nie an der Animation.
func _play_eye_pips(pulse: Dictionary, slot: int, die_px: Vector2) -> void:
	var after := int(pulse["value_after"])
	var before := int(pulse.get("value_before", after))
	var amount := int(pulse.get("miasma_amount", 0))
	var self_loss := int(pulse.get("miasma_self_loss", 0))
	var recipients: Array = pulse.get("miasma_recipients", [])
	var post_mutate := after + self_loss
	var launches := 0
	if _eye_pips_available():
		if post_mutate > before:
			launches += _rain_eyes_in(slot, before, post_mutate, TableScreen.EYE_PIP_COLOR, 0.0, die_px)
		elif post_mutate < before:
			launches += _drop_eyes_out(slot, before, post_mutate, TableScreen.EYE_PIP_LOSS_COLOR, 0.0, [], die_px)
		if amount > 0:
			var offset := float(launches) * TableScreen.EYE_PIP_GAP
			var tint := _miasma_pip_color()
			if self_loss > 0:
				# Der Aushauch fällt heraus; jeder Aufschlag trägt ihn weiter.
				launches += _drop_eyes_out(slot, post_mutate, after, tint, offset, recipients, die_px)
			else:
				# Weihrauchfass: nichts fällt heraus, angesteckt wird trotzdem.
				launches += _rain_miasma_gift(recipients, amount, tint, offset)
		var radon := int(pulse.get("radon_amount", 0))
		if radon > 0:
			launches += _rain_miasma_gift(pulse.get("radon_recipients", []), radon,
				_radon_pip_color(), float(launches) * TableScreen.EYE_PIP_GAP)
	if launches == 0:
		_tick_die_value(slot, after, _plan_eye_tick(slot, after), run)

## Pips brauchen die Grube - ohne sichtbares Fenster gibt es keine Kante, von der
## sie fallen könnten.
func _eye_pips_available() -> bool:
	return table_screen != null and table_screen.pit_window != null and table_screen.pit_window.visible

## Miasma-Pips tragen das Glühen ihrer Seele; einmal geholt, Essence.by_id baut
## sonst je Zündung den ganzen Katalog.
func _miasma_pip_color() -> Color:
	if _miasma_glow.a <= 0.0:
		_miasma_glow = Essence.glow_for(Essence.MIASMA)
		_miasma_glow.a = 1.0
	return _miasma_glow

## Dasselbe für die Bestrahlung - gemerkt aus demselben Grund.
func _radon_pip_color() -> Color:
	if _radon_glow.a <= 0.0:
		_radon_glow = Essence.glow_for(Essence.RADON)
		_radon_glow.a = 1.0
	return _radon_glow

## Gewonnene Augen regnen von der Grubendecke in den Würfel. Jede Ankunft setzt
## den ABSOLUTEN Zwischenstand - relative Schritte liefen bei verschränkten
## Volleys auseinander, absolute treffen am Ende genau das Ziel. Liefert die Zahl
## der gestarteten Pips.
func _rain_eyes_in(slot: int, start_value: int, target_value: int, color: Color, delay: float, die_px: Vector2) -> int:
	var pips := TableScreen.split_eyes(target_value - start_value)
	if pips.is_empty():
		return 0
	var launched := run
	var running := start_value
	for i in pips.size():
		var denom: int = pips[i]
		running += denom
		var value := running
		var seq := _plan_eye_tick(slot, value)
		var from_px := Vector2(die_px.x + _eye_pip_jitter(), table_screen.pit_ceiling_y())
		_launch_eye_pip(delay + float(i) * TableScreen.EYE_PIP_GAP, func() -> void:
			table_screen.spawn_eye_pip(from_px, die_px, denom, color, func() -> void:
				_tick_die_value(slot, value, seq, launched)))
	return pips.size()

## Verlorene Augen fallen AUS dem Würfel auf den Grubenboden: die Ziffer sinkt im
## Moment des Abwurfs (das Auge verlässt den Würfel), der Aufschlag schlägt eine
## Welle. Mit Empfängern trägt jeder Aufschlag seine Stückelung an JEDEN anderen
## gewerteten Würfel weiter - der Dunst geht nicht verloren.
func _drop_eyes_out(slot: int, start_value: int, target_value: int, color: Color, delay: float, recipients: Array, die_px: Vector2) -> int:
	var pips := TableScreen.split_eyes(start_value - target_value)
	if pips.is_empty():
		return 0
	var launched := run
	var running := start_value
	for i in pips.size():
		var denom: int = pips[i]
		running -= denom
		var value := running
		var seq := _plan_eye_tick(slot, value)
		# Die Weitergabe wird HIER geplant, nicht erst beim Aufschlag: nur so steht
		# sie in der Reihenfolge vor den Ticks der nächsten Zündung.
		var relay := _plan_miasma_relay(recipients, denom)
		var floor_x := die_px.x + _eye_pip_jitter()
		var to_px := Vector2(floor_x, table_screen.pit_floor_y(floor_x))
		_launch_eye_pip(delay + float(i) * TableScreen.EYE_PIP_GAP, func() -> void:
			_tick_die_value(slot, value, seq, launched)
			table_screen.spawn_eye_pip(die_px, to_px, denom, color, func() -> void:
				if run != launched or phase != Phase.SCORING:
					return
				table_screen.pit_impulse(to_px, "base", color)
				_fly_miasma_relay(relay, denom, color, launched)))
	return pips.size()

## Plant die Weitergabe EINES Aufschlags: je anderem gewerteten Würfel ein Tick
## auf seinen nächsten Stand. spread_miasma_once gibt jedem den vollen Betrag,
## also bekommt jeder dieselbe Stückelung - über alle Pips summiert genau ihn.
func _plan_miasma_relay(recipients: Array, denom: int) -> Array[Dictionary]:
	var plan: Array[Dictionary] = []
	for other: int in recipients:
		var value := _planned_die_value(other) + denom
		plan.append({"slot": other, "value": value, "seq": _plan_eye_tick(other, value)})
	return plan

## Fliegt die geplante Weitergabe: je Empfänger ein Pip von der Decke herab.
func _fly_miasma_relay(plan: Array, denom: int, color: Color, launched: GameRun) -> void:
	for entry: Dictionary in plan:
		var other := int(entry["slot"])
		var value := int(entry["value"])
		var seq := int(entry["seq"])
		var die_px := _die_px_for(other)
		var from_px := Vector2(die_px.x + _eye_pip_jitter(), table_screen.pit_ceiling_y())
		table_screen.spawn_eye_pip(from_px, die_px, denom, color, func() -> void:
			_tick_die_value(other, value, seq, launched))

## Weihrauchfass: die Quelle verliert nichts, die Mitwürfel bekommen trotzdem -
## ihre Augen regnen ohne Umweg herein.
func _rain_miasma_gift(recipients: Array, amount: int, color: Color, delay: float) -> int:
	var launches := 0
	for i in recipients.size():
		var other: int = recipients[i]
		var start := _planned_die_value(other)
		launches += _rain_eyes_in(other, start, start + amount, color, delay + float(i) * TableScreen.EYE_PIP_GAP, _die_px_for(other))
	return launches

## Startet einen Pip nach delay - unter derselben Wache wie die Geld-Pakete
## (noch in der Zählung, noch dieselbe Partie).
func _launch_eye_pip(delay: float, launcher: Callable) -> void:
	if delay <= 0.0:
		launcher.call()
		return
	var launched := run
	get_tree().create_timer(delay).timeout.connect(func() -> void:
		if phase == Phase.SCORING and run == launched:
			launcher.call())

## Plant EINEN Ziffern-Tick. Die laufende Nummer wird in PLANUNGS-Reihenfolge
## vergeben, also genau der Folge, in der die Zahl stehen soll - ein verspätet
## ankommender Pip einer älteren Zündung wird damit verworfen (dieselbe Monotonie
## wie _score_applied), statt die Ziffer zurückzudrehen.
func _plan_eye_tick(slot: int, value: int) -> int:
	_eye_tick_seq += 1
	_eye_planned[slot] = value
	return _eye_tick_seq

## Der Stand, auf den dieser Würfel ZULÄUFT - noch fliegende Pips eingerechnet.
func _planned_die_value(slot: int) -> int:
	return int(_eye_planned.get(slot, _current_die_display_value(slot)))

## Ein Pip schaltet die Ziffer weiter - reine Anzeige, gebucht wird ohnehin erst
## nach der Zeremonie in apply_take_effects.
func _tick_die_value(slot: int, value: int, seq: int, launched: GameRun) -> void:
	if phase != Phase.SCORING or run != launched:
		return
	if seq < int(_eye_tick_applied.get(slot, 0)):
		return
	_eye_tick_applied[slot] = seq
	_show_die_value_progress(slot, value)

## Pixelmitte eines liegenden Würfels - Start und Ziel jedes Pips.
func _die_px_for(slot: int) -> Vector2:
	if table_screen == null or slot < 0 or slot >= dice.bodies.size():
		return Vector2.ZERO
	return table_screen.world_to_pixel(dice.bodies[slot].global_position)

## Die Zahl, die der Würfel GERADE zeigt (Überschreibung schlägt die Def).
func _current_die_display_value(slot: int) -> int:
	if slot < 0 or slot >= dice.count() or slot >= dice.face_indices.size():
		return 0
	if dice.value_overrides.has(slot):
		return int(dice.value_overrides[slot])
	var face := dice.face_indices[slot]
	if face < 0 or face >= dice.slot_defs[slot].faces.size():
		return 0
	return dice.slot_defs[slot].faces[face]

func _eye_pip_jitter() -> float:
	return randf_range(-TableScreen.EYE_PIP_JITTER, TableScreen.EYE_PIP_JITTER)

## Zwischenstand des physischen Werts auf dem liegenden Würfel: normal gefärbt,
## denn die Änderung ist dauerhaft. Trifft der Wert wieder die Def, verschwindet
## die Überschreibung - nach der Zeremonie schreibt apply_take_effects dieselbe
## Zahl in die Def, der Würfel zeigt also am Ende ohnehin das Richtige.
func _show_die_value_progress(slot: int, value: int) -> void:
	if slot < 0 or slot >= dice.count() or slot >= dice.face_indices.size():
		return
	var face := dice.face_indices[slot]
	if face < 0 or face >= dice.slot_defs[slot].faces.size():
		return
	var overrides := dice.value_overrides.duplicate()
	if value == dice.slot_defs[slot].faces[face]:
		overrides.erase(slot)
	else:
		overrides[slot] = value
	dice.set_value_overrides(overrides, false)

## Spielt einen STATISCHEN Krit-Schritt (Galgenhumor, Feierabendbier, Beherit):
## der Komet läuft in Krit-Magenta vom Dock-Pad zum Mult-Orb, bei Ankunft übernimmt
## TableScreen.crit_pit_mult (Hit-Stop -> Slam mit Stoßwellen -> Beben). Der
## Extra-Halt (CRIT_HOLD) lässt den Moment atmen. Material- und Essenz-Krits
## schlagen dagegen in _play_die_step ein. false = Abbruch (Reset).
func _play_crit_step(step: Dictionary) -> bool:
	for charm_index: int in step["charm_indices"]:
		_flash_charm_and_pad(charm_index)
	var source_px := _charm_trail_source_px(step["charm_indices"])
	# Trinkgeldglas: auch der statische Krit zahlt bar, aus seinem Dock-Pad.
	_fire_die_money(source_px, int(step.get("tip_money", 0)))
	var cbase: int = step["base_after"]
	var cmult: float = step["mult_after"]
	var crit_x: float = step["crit_x"]
	var firedamp_add := int(step.get("firedamp_add", 0))
	if firedamp_add != 0:
		table_screen.spawn_gain_number(source_px, "+%d" % firedamp_add, table_screen.TRAIL_BASE_COLOR)
	table_screen.spawn_gain_number(source_px, ScoreBreakdown.format_mult(crit_x), TableScreen.CRIT_COLOR, 1.2)
	var travel := _fire_score_light(source_px, "charm", ["mult"],
		func() -> void: table_screen.crit_pit_mult(cbase, cmult, crit_x),
		TableScreen.CRIT_COLOR)
	if not await _score_arrival_gap(travel):
		return false
	return await _score_step_wait(CRIT_HOLD)

## Der Chip, dessen Brücke key mitzündet ("" = keiner): links mit Querbrücke, oben mit Längsbrücke.
func _bridge_source(key: String) -> String:
	if run == null:
		return ""
	for other: String in DiceScoring.HAND_PRIORITY:
		var sockets := run.parts_of(other)
		if ComboPartEffects.right_of(other) == key \
				and ComboPartEffects.has_part(sockets, ComboPart.CROSS_BRIDGE):
			return other
		if ComboPartEffects.below_of(other) == key \
				and ComboPartEffects.has_part(sockets, ComboPart.DOWN_BRIDGE):
			return other
	return ""

## Ein Kombi-Modul zählt: sein Sockel blitzt, das Licht fährt über die
## Kombi-Leiste in den Zähler. false = Abbruch (Reset).
func _play_part_step(take_key: String, step: Dictionary) -> bool:
	var key := String(step.get("key", take_key))
	var slot := int(step["slot"])
	if bool(step.get("activated", false)) and combo_chips.has(key):
		combo_chips[key].flash_activation()
		var source := _bridge_source(key)
		if source != "" and table_screen != null:
			table_screen.play_bridge_pulse(source, key)
	_flash_part_socket(key, slot)
	var part_px := _part_socket_px(key, slot)
	var pbase: int = step["base_after"]
	var pmult: float = step["mult_after"]
	var targets: Array[String] = []
	if int(step["base_add"]) != 0:
		targets.append("base")
	if int(step["mult_add"]) != 0:
		targets.append("mult")
	_spawn_score_gains(part_px, int(step["base_add"]), int(step["mult_add"]))
	var travel := 0.0
	if not targets.is_empty():
		travel = _fire_score_light(part_px, "combos", targets,
			func() -> void: table_screen.update_pit_score(pbase, pmult))
	return await _score_arrival_gap(travel)

## Ein Krit-Modul schlägt ein: der Sockel blitzt kräftig, der heiße Komet
## kommt vom Chip (die Grammatik von _play_crit_step). false = Abbruch (Reset).
func _play_part_crit_step(take_key: String, step: Dictionary) -> bool:
	var key := String(step.get("key", take_key))
	var slot := int(step["slot"])
	_flash_part_socket(key, slot, PART_CRIT_FLASH)
	var part_px := _part_socket_px(key, slot)
	var cbase: int = step["base_after"]
	var cmult: float = step["mult_after"]
	var crit_x := float(step["crit_x"])
	table_screen.spawn_gain_number(part_px, ScoreBreakdown.format_mult(crit_x), TableScreen.CRIT_COLOR, 1.2)
	var travel := _fire_score_light(part_px, "combos", ["mult"],
		func() -> void: table_screen.crit_pit_mult(cbase, cmult, crit_x),
		TableScreen.CRIT_COLOR)
	if not await _score_arrival_gap(travel):
		return false
	return await _score_step_wait(CRIT_HOLD)

## Was beim Nehmen längst gebucht ist, zeigt sich hier: Zählwerk und Schwingkreis
## wachsen sichtbar am Chip, der Münzprüfer schickt sein Geld zum Chip-Tray, der
## Stromabnehmer seine Energie zum Ring.
func _play_part_scored_beat(keys: Array) -> void:
	for key: String in keys:
		var sockets := ComboPartEffects.chip(run.scoring_parts(), key)
		for slot in sockets.size():
			var part: ComboPart = sockets[slot]
			if part == null:
				continue
			if part.id == ComboPart.COUNTER or part.id == ComboPart.RESONATOR:
				_flash_part_socket(key, slot)
				table_screen.spawn_gain_number(_part_socket_px(key, slot),
					"+1" if part.id == ComboPart.COUNTER else "×+0,1",
					table_screen.TRAIL_MULT_COLOR, 1.0, true)
			elif part.id == ComboPart.COIN_VALIDATOR and _part_money_shown > 0:
				_flash_part_socket(key, slot)
				_play_part_money(_part_socket_px(key, slot), ComboPartEffects.COIN_VALIDATOR_MONEY)
			elif part.id == ComboPart.POWER_PICKUP:
				_flash_part_socket(key, slot)
	_part_money_shown = 0
	_play_rune_energy_volley(_part_energy_shown)
	_part_energy_shown = 0
	_release_part_growth()

## Reines Anzeige-Geld vom Sockel zum Chip-Tray: gebucht ist es beim Nehmen.
func _play_part_money(from_px: Vector2, amount: int) -> void:
	table_screen.spawn_gain_number(from_px, "+%d$" % amount, TableScreen.SIDE_MONEY_COLOR, 1.0, true)
	var rank := _money_rank(amount)
	var chip_color := ChipStackView.denomination_color(ChipTrayView.VALUES[rank])
	var travel: float = table_screen.charm_money_comet(from_px, _money_trail_color(chip_color), rank)
	var launched := run
	get_tree().create_timer(maxf(travel, 0.05)).timeout.connect(func() -> void:
		if run != launched or table_screen == null or table_screen.treasure_window == null:
			return
		table_screen.treasure_window.glint()
		table_screen.treasure_window.flash_entry(rank, chip_color))

## Wächst ein Zählwerk, zeigt der Chip bis zu seinem Schlag den ALTEN Wert.
func _hold_part_growth(key: String, sockets: Array) -> void:
	_release_part_growth()
	for part in sockets:
		if part != null and part.id == ComboPart.COUNTER:
			_part_growth_held = key
			_pulsing_combos[key] = true
			return

## Der EINE Ausgang des Halts - Schlag wie Abbruch.
func _release_part_growth() -> void:
	if _part_growth_held == "":
		return
	var key := _part_growth_held
	_part_growth_held = ""
	_pulsing_combos.erase(key)
	_refresh_combo_display(key)

## Wo ein Steckplatz im Display liegt; ohne Chip die Zellmitte.
func _part_socket_px(key: String, slot: int) -> Vector2:
	if combo_chips.has(key):
		var chip: ComboChipView = combo_chips[key]
		if slot >= 0 and slot < chip.socket_count():
			return table_screen.world_to_pixel(chip.pin_world(slot))
	if combo_labels.has(key):
		var cell: Control = combo_labels[key]
		return cell.position + cell.size / 2.0
	return table_screen.world_to_pixel(DicePit.PIT_CENTER)

func _flash_part_socket(key: String, slot: int, strength := 1.0) -> void:
	if combo_chips.has(key):
		combo_chips[key].flash_socket(slot, strength)

## Spielt einen pro-Würfel-Charm-Schritt als Folge von Einzel-Meteoren: je Puls
## blitzt der Charm UND sein auslösender Würfel, ein Komet fliegt vom Dock-Pad in
## Basis/Mult, der Zähler springt bei Ankunft. false = Abbruch (Reset).
func _play_charm_pulses(step: Dictionary) -> bool:
	var source_px := _charm_trail_source_px(step["charm_indices"])
	for pulse: Dictionary in step["pulses"]:
		for charm_index: int in step["charm_indices"]:
			_flash_charm_and_pad(charm_index)
		_flash_scoring_die(int(pulse["slot"]))
		var pbase: int = pulse["base_after"]
		var pmult: float = pulse["mult_after"]
		var ptargets: Array[String] = []
		if int(pulse["base"]) != 0:
			ptargets.append("base")
		if int(pulse["mult"]) != 0:
			ptargets.append("mult")
		_spawn_score_gains(source_px, int(pulse["base"]), int(pulse["mult"]))
		var ptravel := 0.0
		if not ptargets.is_empty():
			ptravel = _fire_score_light(source_px, "charm", ptargets,
				func() -> void: table_screen.update_pit_score(pbase, pmult))
		if not await _score_arrival_gap(ptravel):
			return false
	return true

## Segmentierter Drain aus from_points auf to_points: Orb-Schrumpfen und
## Balken-Füllung laufen 1:1 parallel, mit Mikro-Halt an jeder Überladungs-Schwelle.
func _drain_total_to_goal(from_points: int, to_points: int) -> void:
	if points_tween:
		points_tween.kill()
	var thresholds := run.thresholds_crossed(from_points, to_points)
	var duration := minf(DRAIN_BASE_TIME + DRAIN_PER_ROLLOVER * float(thresholds.size()), DRAIN_MAX_TIME)
	var span := maxi(1, to_points - from_points)
	var bounds: Array[int] = [from_points]
	bounds.append_array(thresholds)
	bounds.append(to_points)
	table_screen.begin_total_drain(duration)
	score_audio.begin_climb()
	var drain := create_tween()
	var done := 0
	for i in range(bounds.size() - 1):
		var seg_from: int = bounds[i]
		var seg_to: int = bounds[i + 1]
		var seg_span := seg_to - seg_from
		var seg_dur := maxf(DRAIN_SEGMENT_MIN, duration * float(seg_span) / float(span))
		var frac_from := float(done) / float(span)
		done += seg_span
		var frac_to := float(done) / float(span)
		drain.tween_method(func(t: float) -> void:
			_set_displayed_points(int(round(lerpf(float(seg_from), float(seg_to), t))))
			table_screen.set_total_drain(lerpf(frac_from, frac_to, t))
			if phase == Phase.SCORING:
				score_audio.on_climb(lerpf(frac_from, frac_to, t)),
			0.0, 1.0, seg_dur)
		# bounds[i + 1] ist hier eine Schwelle: der Ziel-Klang fällt, wenn der Balken sie erreicht.
		if i < thresholds.size():
			drain.tween_callback(func() -> void:
				if phase == Phase.SCORING:
					score_audio.on_goal_reached())
		if i < bounds.size() - 2:  # an jeder Schwelle (nicht am Ende) kurz halten
			drain.tween_interval(DRAIN_HOLD)
	drain.tween_callback(table_screen.finish_total_drain)
	await drain.finished

## Feuert die Zähl-Kometen eines Schritts (Quelle -> Score-Leiste -> Zähler) und
## plant apply auf ihre ANKUNFT. Absolutwerte + Schritt-Index (seq) halten die
## Anzeige monoton: ein später gestarteter Schritt darf einen früheren nie
## zurücksetzen, auch wenn Kometen verschiedener Leisten anders lange brauchen.
## Feuert die Kometen und liefert ihre (längste) Laufzeit - der Aufrufer taktet
## den nächsten Schritt auf die ANKUNFT (siehe _score_arrival_gap).
func _fire_score_light(from_px: Vector2, source: String, targets: Array, apply: Callable, comet_color := Color(0, 0, 0, 0)) -> float:
	var seq := _score_seq
	_score_seq += 1
	_score_pending += 1
	var travel := 0.0
	# Würfel-Gewinne schlagen zusätzlich als Punkt-Puls in der Grube ein.
	if source == "pit":
		for t: String in targets:
			table_screen.pit_impulse(from_px, t)
	for t: String in targets:
		travel = maxf(travel, table_screen.score_comet(from_px, source, t, comet_color))
	get_tree().create_timer(maxf(travel, 0.05)).timeout.connect(func() -> void:
		_score_pending = maxi(0, _score_pending - 1)
		if phase != Phase.SCORING:
			return
		if seq > _score_applied:
			_score_applied = seq
			apply.call())
	return travel

## Wartet die ANKUNFT der Kometen dieses Schritts ab (travel) und danach die
## Accelerando-Pause; false = Abbruch (Reset).
func _score_arrival_gap(travel: float) -> bool:
	if not await _score_step_wait(maxf(travel, 0.05)):
		return false
	if not await _score_step_wait(_score_gap):
		return false
	_score_gap = maxf(SCORE_STEP_GAP_MIN, _score_gap * SCORE_STEP_GAP_DECAY)
	return true

## Wartet, bis alle Zähl-Kometen angekommen sind (Verschmelzungs-Gate); false = Abbruch.
func _wait_score_comets() -> bool:
	while _score_pending > 0:
		await get_tree().create_timer(0.03).timeout
		if phase != Phase.SCORING:
			_cleanup_take_animation()
			return false
	return true

## Besitz-Slot einer WIRKUNGS-Position (Index in run.charm_ids). Hologramme und
## Dock-Pads hängen am Besitz, die Wirkungsliste kann kürzer sein.
func _charm_slot(resolved_index: int) -> int:
	var slots := run.charm_slots()
	if resolved_index < 0 or resolved_index >= slots.size():
		return -1
	return slots[resolved_index]

## Blitzt Hologramm, Laufwerk und Diskette eines Charms ("dieser Charm feuert").
## index ist eine WIRKUNGS-Position, keine Besitz-Position.
func _flash_charm_and_pad(index: int) -> void:
	var slot := _charm_slot(index)
	if slot < 0:
		return
	charm_row.flash_charm(slot)

## Zuwachs eines Zählschritts als schwebende Zahl aus der Quelle: "+N" bzw.
## "×N"; Basis cyan, Mult gold. Rein schmückend.
func _spawn_score_gains(source_px: Vector2, base_add: int, mult_add: int, base_x: int = 1, mult_x: float = 1.0) -> void:
	if base_add != 0:
		table_screen.spawn_gain_number(source_px, "+%d" % base_add, table_screen.TRAIL_BASE_COLOR)
	if base_x != 1:
		table_screen.spawn_gain_number(source_px, "×%d" % base_x, table_screen.TRAIL_BASE_COLOR)
	if mult_add != 0:
		table_screen.spawn_gain_number(source_px, "+%d" % mult_add, table_screen.TRAIL_MULT_COLOR)
	if not is_equal_approx(mult_x, 1.0):
		table_screen.spawn_gain_number(source_px, ScoreBreakdown.format_mult(mult_x), table_screen.TRAIL_MULT_COLOR)

## Zuwachs eines Nach-Schritts auf der GESAMTZAHL; ganzzahlige Faktoren als
## "×N", sonst mit einer Nachkommastelle.
func _spawn_total_gain(source_px: Vector2, total_add: int, total_x: float) -> void:
	if total_add != 0:
		table_screen.spawn_gain_number(source_px, "+%d" % total_add, PitScoreView.TOTAL_COLOR)
	if not is_equal_approx(total_x, 1.0):
		table_screen.spawn_gain_number(source_px, ScoreBreakdown.format_mult(total_x), PitScoreView.TOTAL_COLOR)

## Wartet einen Zählschritt ab; false = Animation abgebrochen (Reset) -
## dann ist hier schon aufgeräumt und der Aufrufer steigt sofort aus.
func _score_step_wait(seconds: float) -> bool:
	await get_tree().create_timer(seconds).timeout
	if phase != Phase.SCORING:
		_cleanup_take_animation()
		return false
	return true

## Räumt die Display-Reste der Zähl-Animation weg und stellt die Daueranzeige
## still auf 0 × 0 (_refresh_ui setzt danach wieder passende Werte).
func _cleanup_take_animation() -> void:
	for glow in take_anim_glows:
		glow.queue_free()
	take_anim_glows.clear()
	_score_seq = 0
	_score_applied = -1
	_score_pending = 0
	_eye_tick_applied.clear()
	_eye_planned.clear()
	_release_part_growth()
	_part_money_shown = 0
	_take_combo_key = ""
	table_screen.reset_pit_score()

## Startpunkt der Charm-Kometen: der Anker des Laufwerks des ERSTEN beteiligten
## Charms (charm_indices sind Wirkungs-Positionen, siehe _charm_slot).
func _charm_trail_source_px(charm_indices: Array) -> Vector2:
	var slot := _charm_slot(int(charm_indices[0])) if not charm_indices.is_empty() else -1
	return _charm_anchor_px(slot)

## Goldener Handschlag: der Würfel wird vor aller Augen zu Gold - Ton-Sweep mit
## Pop, Blitz auf dem Höhepunkt, dann zurück auf den Ruheton. Die Seiten TRAGEN
## das Gold bereits (apply_golden_handshake hat gebucht und pool_changed
## gemeldet), die Zeremonie erzählt nur die Verwandlung. Ein Reset bricht ab und
## setzt den Ton zurück.
func _play_golden_handshake(slot: int) -> void:
	if slot < 0 or slot >= dice.count() or not dice.roots[slot].visible:
		return
	var display: DieFaceDisplay = dice.face_displays[slot]
	if display == null:
		return
	var rest: Color = DiceController.KIND_TINTS.get(dice.slot_defs[slot].style_id, Color.WHITE)
	var base_scale := Vector3.ONE * DiceTrayView.DIE_SCALE
	var sweep := create_tween()
	sweep.set_parallel(true)
	sweep.tween_method(display.set_tint, rest, CasinoStyle.GOLD_INTENSE, HANDSHAKE_SWEEP_TIME) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	sweep.tween_property(display, "scale", base_scale * HANDSHAKE_SWELL, HANDSHAKE_SWEEP_TIME) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await sweep.finished
	if not _handshake_alive(display, rest):
		return
	var flash := create_tween()
	flash.tween_method(display.set_tint, CasinoStyle.GOLD_INTENSE, DIE_FLASH_PEAK_COLOR, HANDSHAKE_FLASH_TIME * 0.5) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	flash.tween_method(display.set_tint, DIE_FLASH_PEAK_COLOR, CasinoStyle.GOLD_INTENSE, HANDSHAKE_FLASH_TIME * 0.5) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	await flash.finished
	if not _handshake_alive(display, rest):
		return
	var settle := create_tween()
	settle.set_parallel(true)
	settle.tween_method(display.set_tint, CasinoStyle.GOLD_INTENSE, rest, HANDSHAKE_SETTLE_TIME) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	settle.tween_property(display, "scale", base_scale, HANDSHAKE_SETTLE_TIME) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await settle.finished

## Trägt die Phase die Handschlag-Zeremonie noch? Sonst fällt der Ton sofort
## zurück, damit kein Würfel golden hängen bleibt.
func _handshake_alive(display: DieFaceDisplay, rest: Color) -> bool:
	if not is_instance_valid(display):
		return false
	if phase == Phase.SCORING:
		return true
	display.set_tint(rest)
	return false

## Lässt den Wurf-Würfel in slot golden aufblitzen (Zähl-Animation).
func _flash_scoring_die(slot: int) -> void:
	if slot < 0 or slot >= dice.count() or not dice.roots[slot].visible:
		return
	var tint: Color = DiceController.KIND_TINTS.get(dice.slot_defs[slot].style_id, Color.WHITE)
	_flash_die_tint(dice.face_displays[slot], tint, Vector3.ONE * DiceTrayView.DIE_SCALE)
	_flare_runes(slot)

## Runen-Ausbruch im Aktivierungs-Puls: der Rune flammt auf und fällt zurück auf
## sein Ruhe-Schimmern. Die Essenz glüht durchgehend weiter - die zeitliche
## Signatur trennt die beiden Licht-Systeme.
## block = der Schutz-Blitz des Schilds (ein verhinderter Schrumpf), sonst die
## Wertungs-Bewegung des jeweiligen Runen.
func _flare_runes(slot: int, block := false) -> void:
	var display: DieFaceDisplay = dice.face_displays[slot]
	if display == null:
		return
	# NUR die obere Seite: der Rune gehört der Seite, die gewertet wird - eine
	# Seitenfläche, die mitleuchtet, behauptet eine Wirkung, die es nicht gibt.
	var face_index: int = dice.face_indices[slot] if slot < dice.face_indices.size() else -1
	display.flare_runes(1.0, face_index, block)
	var tween := create_tween()
	tween.tween_method(func(strength: float) -> void:
		if is_instance_valid(display):
			display.flare_runes(strength, face_index, block), 1.0, 0.0, RUNE_FLARE_TIME)
	# Die Grubenkarte blitzt im selben Takt mit, sofern sie diesen Würfel zeigt.
	if table_screen != null and slot < dice.slot_defs.size():
		table_screen.flare_pit_runes(dice.slot_defs[slot], face_index, RUNE_FLARE_TIME)

## Kleiner Größen-Pop eines Goldlichts, wenn sein Würfel gezählt wird.
func _pulse_glow(glow: Control) -> void:
	glow.scale = Vector2.ONE * 1.35
	var tween := create_tween()
	tween.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(glow, "scale", Vector2.ONE, 0.3)

## Dimmt das Podest eines Würfels bei Ankunft seines Kometen (Ursache→Wirkung).
func _dim_glow(glow: Control) -> void:
	var tween := create_tween()
	tween.tween_property(glow, "modulate:a", 0.3, 0.2)

## Markiert nach jedem Wurf automatisch die Würfel der besten offenen
## Kombination - ein Vorschlag, den der Spieler frei umklicken kann. Erkannt wird
## über die LIEGENDEN Würfel: leere Slots (ausgespielter Rest-Pool) haben keinen
## Wert, den man werten könnte.
func _auto_select_best_combo() -> void:
	for slot in _pit_combination_slots():
		dice.set_selected(slot, true)

## Was in der Grube liegt, je zutreffender Kombination: DiceScoring.hand_options über ALLE
## liegenden Würfel, participating als echte Slots. Leer, solange keine Hand zur Wahl liegt.
func _pit_options() -> Array[Dictionary]:
	if run == null or not has_rolled_current_hand or phase != Phase.IDLE or log_open:
		return []
	var slots := _visible_pit_slots()
	if slots.is_empty():
		return []
	var materials := _rolled_materials()
	var values: Array[int] = []
	var chosen: Array[String] = []
	for s in slots:
		values.append(dice.values[s])
		chosen.append(materials[s])
	var options := DiceScoring.hand_options(values, run.charm_ids(), hands_taken_this_round == 0,
		chosen, run.scoring_parts(), _score_ctx_for_slots(slots))
	for option in options:
		var real: Array[int] = []
		for i: int in option["participating"]:
			real.append(slots[i])
		option["participating"] = real
	return options

## Der EINE Abgleich der Ansage: je Chip, ob seine Kombination liegt (samt Punkten), gewählt
## ist oder höher steht - und die Zeile, was ein Neuwurf schlagen muß.
func _sync_combo_options() -> void:
	_pit_option_cache = _pit_options()
	var best_rank := DiceScoring.HAND_PRIORITY.size()
	var by_key := {}
	for option in _pit_option_cache:
		by_key[option["key"]] = option
		best_rank = mini(best_rank, int(option["rank"]))
	var live := has_rolled_current_hand and phase == Phase.IDLE and not log_open
	_combo_options_live = live
	for key: String in combo_chips:
		var chip: ComboChipView = combo_chips[key]
		if by_key.has(key):
			var state := ComboChipView.Option.BEST if key == highlighted_combo_key 				else ComboChipView.Option.POSSIBLE
			chip.set_option(state, int(by_key[key]["score"]))
		elif live and DiceScoring.hand_rank(key) < best_rank:
			chip.set_option(ComboChipView.Option.HIGHER)
		else:
			chip.set_option(ComboChipView.Option.OFF)
	if live:
		var top: Dictionary = _pit_option_cache[0] if not _pit_option_cache.is_empty() else {}
		hand_label.text = reroll_line(String(top.get("label", "")),
			DiceScoring.top_score(_pit_option_cache))

## Was ein Neuwurf schlagen muß: die ranghöchste liegende Kombination (label) oder die besten Punkte.
static func reroll_line(label: String, points: int) -> String:
	if label == "" or points <= 0:
		return "Neuwurf: jede Kombination zählt."
	return "Neuwurf: höher als %s oder mehr als %s Punkte – sonst Fumble." % [label, BigNumber.short(points)]

## Ein Klick auf einen Chip, dessen Kombination liegt, SAGT sie AN: die Auswahl wird ihre
## beteiligten Würfel. Gilt an Gruben- und Kombinationen-Station.
func _try_declare_combo(screen_pos: Vector2) -> bool:
	if not _can_toggle_selection() or camera_rig.free_camera or camera_rig.is_animating:
		return false
	if not is_pit_focused and camera_rig.mode != CameraRig.Mode.COMBOS:
		return false
	var pick := _part_pick_at(screen_pos)
	if pick.is_empty():
		return false
	return _declare_combo(String(pick["key"]))

func _declare_combo(key: String) -> bool:
	for option in _pit_options():
		if option["key"] != key:
			continue
		dice.clear_selection()
		for slot: int in option["participating"]:
			dice.set_selected(slot, true)
		_line_up_settled_dice()
		_refresh_ui()
		_update_charm_badges()
		return true
	return false

## Slot-Indizes der AUSGEWÄHLTEN, sichtbaren Würfel - NUR sie bilden die Hand
## (Kombination + Basispunkte); Abgewähltes zählt nicht.
func _scoring_slots() -> Array[int]:
	var slots: Array[int] = []
	for i in dice.count():
		if dice.selected[i] and dice.roots[i].visible:
			slots.append(i)
	return slots

## Alle sichtbaren Würfel in der Grube (Auswahl egal) - Basis für Vollzähler.
func _visible_pit_slots() -> Array[int]:
	var slots: Array[int] = []
	for i in dice.count():
		if dice.roots[i].visible:
			slots.append(i)
	return slots

## Die als Hand gewerteten Slots: normal die ausgewählten, mit Vollzähler ALLE
## liegenden Würfel (dann zählt die Auswahl nicht - jeder Würfel in der Grube
## geht in die Wertung).
func _hand_slots() -> Array[int]:
	if run != null and run.charm_ids().has(Charm.FULL_COUNTER):
		return _visible_pit_slots()
	var slots := _scoring_slots()
	if _shunt_widens(slots):
		return _visible_pit_slots()
	# Krypton zählt immer mit: er kommt auch ungewählt in die Hand, sonst erreicht
	# ihn die Wertung gar nicht. Aufsteigend, wie jede Slot-Liste hier.
	var sets := _effective_essence_sets()
	if sets.is_empty():
		return slots
	var widened: Array[int] = []
	for i in dice.count():
		if slots.has(i):
			widened.append(i)
		elif dice.roots[i].visible and EssenceEffects.always_scored_of(sets, i):
			widened.append(i)
	return widened

## Bildet die gewertete Auswahl überhaupt eine Kombination? Ohne Treffer gibt es nichts zu nehmen.
func _hand_scores() -> bool:
	var slots := _hand_slots()
	if slots.is_empty() or run == null:
		return false
	var materials := _rolled_materials()
	var values: Array[int] = []
	var chosen: Array[String] = []
	for s in slots:
		values.append(dice.values[s])
		chosen.append(materials[s])
	var hand := DiceScoring.best_hand(values, run.charm_ids(), hands_taken_this_round == 0, chosen,
		run.scoring_parts(), _score_ctx_for_slots(slots))
	return String(hand["key"]) != DiceScoring.NO_HAND

## Trägt die Kette der gewählten Hand einen Nebenschluss? Dann zählt die ganze Grube.
func _shunt_widens(slots: Array[int]) -> bool:
	if run == null or slots.is_empty():
		return false
	var shunted := ComboPartEffects.shunted_keys(run.scoring_parts(), run.throttled_combos, run.energy)
	if shunted.is_empty():
		return false
	var materials := _rolled_materials()
	var values: Array[int] = []
	var chosen: Array[String] = []
	for s in slots:
		values.append(dice.values[s])
		chosen.append(materials[s])
	var hand := DiceScoring.best_hand(values, run.charm_ids(), hands_taken_this_round == 0, chosen,
		run.scoring_parts(), _score_ctx_for_slots(slots))
	return shunted.has(String(hand["key"]))

## Beteiligte Slots der besten Hand über ALLE liegenden Würfel (Vollzähler-Glow:
## diese leuchten hell, der Rest der Grube nur schwach).
func _pit_combination_slots() -> Array[int]:
	return _combination_in(_visible_pit_slots())["participating"]

## Slot -> Farbe des Podests: die beste Hand der AUSWAHL, je Gruppe eine Farbe.
func _selection_glow_colors() -> Dictionary:
	var colors := {}
	var slots := _scoring_slots()
	if slots.is_empty():
		return colors
	var combo := _combination_in(slots)
	var participating: Array[int] = combo["participating"]
	var groups := DiceScoring.combo_groups(combo["key"], dice.values, participating)
	for s in slots:
		colors[s] = TableScreen.group_glow_color(groups.get(s, -1))
	return colors

## Beste Hand über die gegebenen Slots: {key, participating (echte Slots)}.
func _combination_in(slots: Array[int]) -> Dictionary:
	var result: Array[int] = []
	if slots.is_empty():
		return {"key": "", "participating": result}
	var ids := run.charm_ids()
	var materials := _rolled_materials()
	var sel_values: Array[int] = []
	var sel_materials: Array[String] = []
	for s in slots:
		sel_values.append(dice.values[s])
		sel_materials.append(materials[s])
	var hand := DiceScoring.best_hand(sel_values, ids, hands_taken_this_round == 0, sel_materials, run.scoring_parts(), _score_ctx_for_slots(slots))
	for p in DiceScoring.participating_indices(hand["key"], sel_values, ids, _score_ctx_for_slots(slots)):
		result.append(slots[p])
	return {"key": hand["key"], "participating": result}

## Rechnet die Indizes einer über den Auswahl-Teilwurf gebauten Schrittliste
## auf echte Würfel-Slots zurück - so leuchten die richtigen Würfel auf.
func _remap_breakdown_to_slots(breakdown: Dictionary, slots: Array[int]) -> void:
	var mapped_eyes: Array[int] = []
	for idx: int in breakdown["eye_slots"]:
		mapped_eyes.append(slots[idx])
	breakdown["eye_slots"] = mapped_eyes
	var mapped_part: Array[int] = []
	for idx: int in breakdown["participating"]:
		mapped_part.append(slots[idx])
	breakdown["participating"] = mapped_part
	for step: Dictionary in breakdown["die_steps"]:
		step["slot"] = slots[step["slot"]]
		# Die Ansteckung nennt ihre Empfänger ebenfalls in Auswahl-Indizes -
		# die Augen-Pips fliegen sonst auf fremde Würfel zu.
		for group: Dictionary in step["die_triggers"]:
			for firing: Dictionary in group["firings"]:
				if not firing.has("miasma_recipients"):
					continue
				var mapped: Array[int] = []
				for idx: int in firing["miasma_recipients"]:
					mapped.append(slots[idx])
				firing["miasma_recipients"] = mapped
	# Auch die Pro-Würfel-Pulse tragen Auswahl-Indizes - auf echte Slots umrechnen.
	for step: Dictionary in breakdown["charm_steps"]:
		if step.has("pulses"):
			for pulse: Dictionary in step["pulses"]:
				pulse["slot"] = slots[int(pulse["slot"])]

func _on_reset_button_pressed() -> void:
	_reset_game()

## Testmodus umschalten: An = zufällige Materialien UND Seelen auf allen
## Würfeln + unbegrenzte Gravuren (KEINE Charms); Aus = beides entfernen.
## Beides startet die Runde neu, damit die Änderung sofort sichtbar ist.
func _on_test_materials_pressed() -> void:
	test_materials_enabled = not test_materials_enabled
	if not test_materials_enabled:
		run.clear_all_materials()
		run.clear_all_essences()
	_refresh_test_materials_button()
	_start_new_round()

## Beschriftung des Testmodus-Knopfs (2D-Rückfall UND Hub-Menü).
func _refresh_test_materials_button() -> void:
	var label := "🧪 Testmaterialien: %s" % ("AN" if test_materials_enabled else "aus")
	if test_materials_button != null:
		test_materials_button.text = label
	if table_screen != null and table_screen.hub != null:
		table_screen.hub.set_test_materials_label(label)

## Testlieferung: TEST_PACK_COUNT Datenkarten je Sorte ins Regal - Zahlen,
## Material, Runen und der Sonderbestand, aber KEINE Würfel-Pakete (die ändern
## den Pool und damit den ganzen Lauf). Rührt die Würfel nicht an, darum auch
## kein Rundenneustart; mehrfaches Drücken legt nach.
func _on_test_engravings_pressed() -> void:
	if run == null:
		return
	var delivery: Array[Pack] = GameRun.debug_cards(TEST_PACK_COUNT, TEST_PACK_LUCK)
	for i in TEST_PACK_COUNT:
		for special_id in Engraving.SPECIAL_IDS:
			var special := Engraving.by_id(String(special_id))
			if special != null:
				delivery.append(Pack.fixed_engraving_pack(special))
	run.grant_packs(delivery)

func _reset_game() -> void:
	phase = Phase.IDLE  # bricht auch laufende Wurf-/Zähl-Koroutinen ab
	_cancel_deck_shift()
	_cancel_reorder_drag()
	_settle_charm_disks_hard()
	_cancel_lineup()
	_cleanup_take_animation()
	_reset_tray_stage_hard()  # Ablage, Löcher und alle drei Maschinen des alten Laufs
	dice_shell.reset_to_post()
	hand_note = ""
	last_throw_was_reroll = false
	momentum_streak = 0
	rerolls_this_hand = 0
	pendulum_acc = 0  # Pendel überlebt Runden, aber nicht einen neuen Run
	_pendulum_shown = 0
	full_reroll_stacks = 0
	# Der Laden des alten Laufs ist zu; _start_new_round zieht den Knopf nach.
	shop_reopen_allowed = false
	shop_reopened = false
	run = GameRun.new_run()
	_connect_run()
	# Reveal-Auslage des alten Laufs abräumen; ihr Ablauf merkt den Lauf-Wechsel
	# erst an seiner nächsten await-Grenze.
	_clear_reward_overlay()
	_jewelry_box_upgrades.clear()  # Funde des alten Laufs sind fort
	_encore_packs.clear()
	last_thrown_slots.clear()
	if table_screen != null:
		table_screen.clear_fumble_marks()
	betting_open = false  # frische Auslage eröffnet die erste Runde
	charm_shop.visible = false  # Fenster-UI-Rückfall ohne Hub
	if table_screen != null and table_screen.hub != null:
		table_screen.hub.reset_pages()
	if lexikon_view != null:
		lexikon_view.reset()  # die Verweis-Historie stirbt mit dem Lauf
	if payout_ledger != null:
		payout_ledger.reset()  # eine offene Abrechnung gehört dem alten Lauf
	_drop_deal_desk_hard()
	game_over_panel.visible = false
	if title_view != null:
		title_view.clear_game_over()
	_set_gameplay_ui_visible(true)
	# Frischer Run: der Puls ruht, bis wieder zum ersten Mal gewürfelt wird.
	if table_screen != null:
		table_screen.set_round_pulse(false)
	if route_choice != null:
		route_choice.close()  # eine offene Wahl gehört zum alten Lauf
	route_pending = false
	if log_open:
		_close_round_log()
	round_log.clear()
	_start_new_round()

## Verdrahtet einen frisch erzeugten Run: Shop/Gravur-Station bekommen ihn
## gereicht, seine Signale halten die Anzeigen aktuell. Der alte Run wird
## mitsamt Verbindungen freigegeben (RefCounted).
func _connect_run() -> void:
	# Ein Laden, der noch abräumt, gibt seine Fläche JETZT ab - der run-Setter gleich
	# darunter löscht seinen Abgangs-Zustand, danach weiß niemand mehr davon.
	if charm_shop != null and is_instance_valid(charm_shop):
		charm_shop.finish_close()
	charm_shop.run = run
	if table_screen != null and table_screen.secret_shop_window != null:
		table_screen.secret_shop_window.run = run
		if not table_screen.secret_shop_window.energy_spent.is_connected(_on_secret_shop_energy_spent):
			table_screen.secret_shop_window.energy_spent.connect(_on_secret_shop_energy_spent)
		if not table_screen.secret_shop_window.powerbank_purchased.is_connected(_on_secret_powerbank_purchased):
			table_screen.secret_shop_window.powerbank_purchased.connect(_on_secret_powerbank_purchased)
		if not table_screen.secret_shop_window.goods_purchased.is_connected(_on_secret_goods_purchased):
			table_screen.secret_shop_window.goods_purchased.connect(_on_secret_goods_purchased)
		if not table_screen.secret_shop_window.die_purchased.is_connected(_on_secret_die_purchased):
			table_screen.secret_shop_window.die_purchased.connect(_on_secret_die_purchased)
		if not table_screen.secret_shop_window.part_purchased.is_connected(_on_secret_part_purchased):
			table_screen.secret_shop_window.part_purchased.connect(_on_secret_part_purchased)
	if table_screen != null and table_screen.side_bet_window != null:
		table_screen.side_bet_window.run = run
	if table_screen != null and table_screen.workshop_window != null:
		# Erst verdrahten, DANN den Lauf reichen: der Setter baut das Fenster sofort
		# neu, und diese erste Meldung stellt die Zwingen-Würfel auf.
		if not table_screen.workshop_window.series_applied.is_connected(_on_series_applied):
			table_screen.workshop_window.series_applied.connect(_on_series_applied)
		if not table_screen.workshop_window.die_stages_changed.is_connected(_on_die_stages_changed):
			table_screen.workshop_window.die_stages_changed.connect(_on_die_stages_changed)
		# Die ZIELWAHL löst die Fahrt aus - nicht mehr die Kamera allein.
		if not table_screen.workshop_window.die_chosen.is_connected(_on_workshop_die_chosen):
			table_screen.workshop_window.die_chosen.connect(_on_workshop_die_chosen)
			table_screen.workshop_window.target_changed.connect(_on_workshop_target_changed)
		# Die physischen Datenzellen: Ankunft, Rückgabe und Dekompression.
		if not table_screen.workshop_window.pack_landed.is_connected(_on_pack_landed):
			table_screen.workshop_window.pack_landed.connect(_on_pack_landed)
		if not table_screen.workshop_window.pack_unslotted.is_connected(_on_pack_unslotted):
			table_screen.workshop_window.pack_unslotted.connect(_on_pack_unslotted)
		if not table_screen.workshop_window.press_started.is_connected(_on_press_started):
			table_screen.workshop_window.press_started.connect(_on_press_started)
		# DER BLOCK und der SCANNER: das Fenster taktet, scene_root fährt die Körper.
		if not table_screen.workshop_window.slices_locked.is_connected(_on_slices_locked):
			table_screen.workshop_window.slices_locked.connect(_on_slices_locked)
			table_screen.workshop_window.stream_passed.connect(_on_stream_passed)
			table_screen.workshop_window.stream_struck.connect(_on_stream_struck)
			table_screen.workshop_window.chamber_opening.connect(_on_chamber_opening)
			table_screen.workshop_window.chamber_closing.connect(_on_chamber_closing)
		# Das ROLLEN des Magazins: das Fenster rechnet, scene_root fährt das Fach.
		if not table_screen.workshop_window.shelf_scrolling.is_connected(_on_shelf_scrolling):
			table_screen.workshop_window.shelf_scrolling.connect(_on_shelf_scrolling)
			table_screen.workshop_window.shelf_scroll_snapped.connect(_on_shelf_scroll_snapped)
		_drop_data_cells()  # die Ware des alten Laufs liegt nicht mehr auf der Bank
		table_screen.workshop_window.run = run
	# Und die Schale der Bank steht leer da - eine Fahrt des alten Laufs endet
	# nirgends mehr (ihr _arriving geht mit).
	if ausgabefach != null and is_instance_valid(ausgabefach):
		ausgabefach.clear()
	_drop_fach_drag_hard()  # ein Tausch des alten Laufs schuldet nichts mehr
	# Ein frischer Lauf steht vor geschlossenem Laden: der Vorhang springt zu.
	_vitrine_curtain = false
	_vitrine_grade = ShopController.GRADE_STAND
	_vitrine_gen += 1   # und ein Vorbau mitten im Bauen gibt den Vorhang nicht frei
	_vitrine_building = false
	_shop_pack_gen += 1
	_drop_shop_packs()  # die Ware des alten Ladens liegt nirgends mehr
	_drop_bet_bodies()  # und der Wett-Tresen des alten Laufs ebenso
	_drop_payout_bodies()  # samt der Ablage seiner Auszahlungs-Seite
	_hide_vitrine_hard()  # ein Abgang des alten Laufs endet hier, Loch und Ware fort
	# Und die Schubfächer stellen die neue Auslage hart, ohne Fahrt.
	_secret_depart_px = Vector2(-1, -1)
	_secret_buying = -1
	_secret_hard = true
	_secret_rolls_seen = run.secret_rerolls if run != null else 0
	if secret_body != null and is_instance_valid(secret_body):
		secret_body.settle_hard()
	_labor_reset_hard()  # die Wahl und der Wurf des alten Laufs sind fort
	_close_block_view_hard()
	if charm_shop != null \
			and not charm_shop.shop_pack_purchased.is_connected(_on_shop_pack_purchased):
		charm_shop.shop_pack_purchased.connect(_on_shop_pack_purchased)
	_settle_pack_openings()  # eine offene Auswahl gehört dem alten Lauf
	if charm_shop != null and not charm_shop.pack_refunded.is_connected(_on_pack_refunded):
		charm_shop.pack_refunded.connect(_on_pack_refunded)
	_settle_part_install_hard()  # ein Einbau des alten Laufs schuldet nichts mehr
	_seat_luck_die_for_run()  # der Glückswürfel des neuen Laufs liegt hart am Platz
	if chip_dress != null:
		chip_dress.settle_hard()  # und die Fassung des Trays trägt keinen Blitz hinüber
	charm_library.run = run
	run.money_changed.connect(_on_money_changed)
	_sfx_charm_count = run.owned_charms.size()
	run.charms_changed.connect(_on_charms_changed)
	run.projectors_changed.connect(_on_projectors_changed)
	_on_projectors_changed(true)
	# Würfel-Änderungen (Kauf, Paket, Gravur, Nehmen-Effekt) laufen über EINEN Weg.
	run.pool_changed.connect(_on_pool_changed)
	# Die Schale rechts der Bank zeigt, was bezahlt ist und noch keinen Platz hat.
	run.pending_dice_changed.connect(_on_pending_dice_changed)
	run.combo_parts_changed.connect(_on_combo_parts_changed)
	# Unterschrift/Abrechnung: Marken, Fahrplan und Wett-Preise sofort nachziehen.
	run.deals_changed.connect(_on_deals_changed)
	run.boss_die_changed.connect(_on_boss_die_changed)
	_sfx_energy = run.energy
	run.energy_changed.connect(_on_energy_changed)
	run.deposit_energy.connect(_play_deal_energy_volley)
	# Paket-Einsätze werden bezahlbar oder knapp, während die Wettannahme offen ist.
	run.packs_changed.connect(_refresh_side_bet_affordability)
	_shown_money = run.money  # kein Geld-Licht beim Spielstart
	_on_money_changed(run.money)
	_on_charms_changed()
	_refresh_combo_label_texts()
	_sync_installed_windows()  # Stufen-Plakette, Nebenwetten- und Automaten-Fenster
	_sync_secret_shop_state()  # Börse + Eintrag (frischer Lauf: leer und verborgen)
	_sync_ausgabefach()  # und die Schale zeigt, was dieser Lauf hinterlegt hat

## Idempotenter Gesamtzustand: Bank = Bestand/Deckel, das Schwarzmarkt-Fenster
## steht immer.
func _sync_secret_shop_state() -> void:
	if run == null:
		return
	if table_screen != null and table_screen.hub != null:
		table_screen.hub.set_energy_display(run.energy, run.energy_cap())
	if table_screen != null:
		table_screen.set_secret_shop_installed(true)
	_sync_capacitor()
	if secret_shop_click_zone != null:
		secret_shop_click_zone.collision_layer = 8

func _sync_capacitor() -> void:
	if energy_bank == null or run == null:
		return
	energy_bank.set_energy(run.energy, run.energy_cap())

func _on_energy_changed(value: int) -> void:
	if value != _sfx_energy:
		_sfx(&"energy_gain" if value > _sfx_energy else &"energy_spend")
	_sfx_energy = value
	if table_screen != null and table_screen.hub != null:
		table_screen.hub.set_energy_display(value, run.energy_cap())
	_sync_capacitor()
	_refresh_side_bet_affordability()

## Energie für Ware oder Neuwurf: sie fährt dieselbe Ader wie das Eintrittsgeld.
func _on_secret_shop_energy_spent(_amount: int) -> void:
	if table_screen != null:
		table_screen.secret_shop_pay_comet(CasinoStyle.ENERGY)

## Gekaufte Powerbank: ein Spieler-Zug - die Batterie verläßt ihr Fach und fliegt im
## Trage-Bogen in ihr Rack. Gebucht ist längst.
func _on_secret_powerbank_purchased(from_px: Vector2) -> void:
	if table_screen == null:
		return
	var from := table_screen.pixel_to_world(from_px)
	if secret_body != null and is_instance_valid(secret_body) and _secret_buying >= 0:
		var body := secret_body.release_ware(_secret_buying)
		if body != null:
			from = body.global_position
			body.queue_free()
	if energy_bank != null:
		energy_bank.fly_in(from)

## Ob die Auslage gerade auf dem Grubenboden liegt: dann weicht ihr das Mobiliar.
## Die Grube bleibt begehbar - gesperrt ist nur der Wurf (route_pending).
func _route_choice_open() -> bool:
	return route_choice != null and route_choice.visible

## Spannt die Auslage über den GANZEN Grubenboden.
func _place_route_choice() -> void:
	if route_choice == null or table_screen == null or table_screen.pit_window == null:
		return
	var pit := Rect2(table_screen.pit_window.position, table_screen.pit_window.size)
	var inset := pit.size.x * PIT_FLOOR_INSET
	route_choice.position = pit.position + Vector2(inset, inset)
	route_choice.size = pit.size - Vector2(inset, inset) * 2.0

## Erster Grubenzoom der Runde: die Auslage kommt auf den Grubenboden. Ohne
## Display-Fläche fällt die Wahl automatisch aufs erste Angebot (2D-Rückfall).
func _open_route_choice() -> void:
	if run.route_offers.is_empty():
		return
	if route_choice == null or table_screen == null:
		_sign_first_deal()
		return
	_place_route_choice()
	var state := run.route_view_state()
	route_choice.open(state)
	if deal_desk != null:
		deal_desk.set_offers(state)  # dieselbe Auslage behält Wahl und Lagen
		route_choice.select(deal_desk.selected())

## Ohne Display-Fläche (2D-Rückfall): der erste Deal, Zelle 0 auf Seite 0.
func _sign_first_deal() -> void:
	_on_deal_signed(0, 0, 0, 0)

## Eine Deal-Karte in der Grube ist gewählt: die Seite BOSS-WÜRFEL zeigt ihren Stempel.
func _on_route_selected(index: int) -> void:
	if deal_desk != null:
		deal_desk.select(index)

## Deal unterschrieben: GameRun bucht Lage und Klausel in EINEM Zug, Karten weg, JETZT erst
## greifen die Rundenbeginn-Wirkungen (die Boss-Kondition muss vor der Drossel stehen).
func _on_deal_signed(index: int, face: int, cell: int, turns: int) -> void:
	if not route_pending or phase != Phase.IDLE:
		return  # nie zweimal unterschreiben
	if index < 0 or index >= run.route_offers.size():
		return
	var card_stamp: BossStamp = run.route_offers[index].get(GameRun.CARD_STAMP)
	if card_stamp != null and card_stamp.faces_for(face, cell, turns).is_empty():
		return  # ungültige Lage: nichts gebucht
	var energy_before := run.energy
	# Zwangsversteigerung: die Diskette muss heraus, BEVOR GameRun den Charm verkauft.
	var auction_disk: CharmDiskView = null
	var auction_from := Vector2.INF
	if _route_card_has(index, DealClause.FORCED_AUCTION) and charm_row != null:
		var at := run.auction_charm_index()
		if at >= 0:
			auction_from = _charm_anchor_px(at)
			auction_disk = charm_row.release_disk(at)
	_money_comet_origin = auction_from
	run.take_route(index, face, cell, turns)
	_money_comet_origin = Vector2.INF
	if auction_disk != null:
		_eject_charm_disk(auction_disk)
	if run.last_scrapped_part != null:
		hand_note = "Schrottpresse: %s ist zerstört." % run.last_scrapped_part.display_name
		run.last_scrapped_part = null
	# Startkapital & Co. prägen Energie SOFORT - GameRun hat gebucht, das Licht
	# holt nach: je ⚡ ein Komet auf dem Weg der Überladungs-Auszahlung.
	_play_deal_energy_volley(run.energy - energy_before)
	route_pending = false
	_commit_round()  # ab der Unterschrift sind die Würfel im Spiel
	_apply_short_time()
	_update_charm_badges()  # Projektor-Ausfall: der abgeschaltete Charm zeigt AUS
	if route_choice != null:
		route_choice.close()
	if deal_desk != null and _deal_desk_shown:
		deal_desk.seal()
		_deal_desk_linger = DEAL_DESK_LINGER
	# Der Rahmen weicht: zurück auf die Grube, wo gleich geworfen wird.
	if _deal_framed and camera_rig.mode == CameraRig.Mode.PIT:
		_leave_deal_frame()
		camera_rig.zoom_to(CameraRig.Mode.PIT, CameraRig.ZOOM_DURATION, Tween.EASE_IN_OUT, true)
	# Jetzt erst fährt der Nachschub auf - ohne Neuzoom, die Grube steht ja schon.
	if is_pit_focused and not queue_activated and _is_playing():
		_activate_queue()
	_apply_round_start_effects()
	_refresh_round_hud()  # ein Quota-Aufschlag verschiebt den Balken sofort
	_refresh_hub_info()
	_refresh_ui()

## Boss-Würfel verändert: Hub nachziehen, die getroffenen Zellen blitzen (reine Anzeige) -
## steht die Seite BOSS-WÜRFEL, zuerst dort, am Hub nach ihrem Abgang.
func _on_boss_die_changed(faces: Array[int]) -> void:
	_refresh_hub_info()
	if table_screen == null or table_screen.hub == null:
		return
	if _deal_desk_shown and deal_desk != null:
		deal_desk.set_die(run.boss_die_state())
		deal_desk.flash_faces(faces)
		_flash_hub_faces_later(faces, DEAL_DESK_LINGER + HubView.PAGE_FADE)
		return
	for face in faces:
		table_screen.hub.flash_boss_face(face)

func _flash_hub_faces_later(faces: Array[int], delay: float) -> void:
	var launched := run
	await get_tree().create_timer(delay).timeout
	if run != launched or table_screen == null or table_screen.hub == null:
		return
	for face in faces:
		table_screen.hub.flash_boss_face(face)

## Ob die Seite BOSS-WÜRFEL bedienbar steht (vor der Unterschrift).
func _deal_desk_live() -> bool:
	return deal_desk != null and _deal_desk_shown and deal_desk.visible and not deal_desk.sealed()

## Der EINE Abgleich der Seite BOSS-WÜRFEL je Bild: sie steht mit der Deal-Wahl, und die
## Kamera rahmt Karten und Netz als TEMPORÄREN Rahmen ohne Moduswechsel.
func _sync_deal_desk(delta: float) -> void:
	if deal_desk == null or table_screen == null or table_screen.hub == null:
		return
	if _route_choice_open():
		if not _deal_desk_shown:
			_deal_desk_shown = true
			_deal_desk_linger = 0.0
			deal_desk.open(run)
			route_choice.select(deal_desk.selected())
			table_screen.hub.fade_page_in(deal_desk)
		if not _deal_framed and camera_rig.mode == CameraRig.Mode.PIT:
			_frame_deal_choice()
		deal_desk.set_card_cell(route_choice.stamp_entry_at(
			_screen_pixel(get_viewport().get_mouse_position())))
		return
	if not _deal_desk_shown:
		return
	if _deal_desk_linger > 0.0:
		_deal_desk_linger -= delta
		return
	_deal_desk_shown = false
	table_screen.hub.fade_page_out(deal_desk)
	_leave_deal_frame()

## Deal-Karten in der Grube ∪ der Rahmen der Seite BOSS-WÜRFEL, in Display-Pixeln.
func _deal_frame_px() -> Rect2:
	var rect := Rect2(route_choice.position, route_choice.size)
	var focus := deal_desk.focus_rect()
	if focus.size.x > 0.0 and focus.size.y > 0.0:
		rect = rect.merge(deal_desk.get_global_transform() * focus)
	# Die Nebenwetten bleiben ganz im Bild.
	var bets := table_screen.side_bet_window
	if bets != null and bets.visible:
		rect = rect.merge(Rect2(bets.position, bets.size))
	# Grube und Hub stehen waagerecht MITTIG: der Rahmen wächst nach beiden Seiten gleich.
	var mid := route_choice.position.x + route_choice.size.x * 0.5
	var half := maxf(mid - rect.position.x, rect.end.x - mid)
	return Rect2(mid - half, rect.position.y, half * 2.0, rect.size.y)

func _frame_deal_choice() -> void:
	var rect := _deal_frame_px()
	var a := table_screen.pixel_to_world(rect.position)
	var b := table_screen.pixel_to_world(rect.end)
	camera_rig.set_tilt_locked(true)
	# Senkrecht von oben: das Rechteck füllt das Bild, die Punkte-Leiste fällt oben hinaus.
	camera_rig.frame_rect_top((a + b) * 0.5,
		Vector2(absf(a.z - b.z), absf(a.x - b.x)) * 0.5, DEAL_FRAME_MARGIN)
	_deal_framed = true

func _leave_deal_frame() -> void:
	if not _deal_framed:
		return
	_deal_framed = false
	camera_rig.release_tilt_immediately()

## Harter Weg (Laufwechsel): Seite zu, Fenster-Zustand fort, Rahmen frei.
func _drop_deal_desk_hard() -> void:
	if deal_desk != null:
		deal_desk.reset()
		deal_desk.visible = false
	_deal_desk_shown = false
	_deal_desk_linger = 0.0
	_leave_deal_frame()

## Trägt die Deal-Karte index der Auslage diese Klausel?
func _route_card_has(index: int, clause_id: String) -> bool:
	if index < 0 or index >= run.route_offers.size():
		return false
	return GameRun.card_clauses(run.route_offers[index]).has(clause_id)

## Rundenbeginn-Wirkungen (Charms UND Deals): Glückszahl, Drossel, Rampenlicht.
## Läuft entweder direkt beim Rundenstart (Runde 1, ohne
## Auslage) oder mit der Unterschrift.
func _apply_round_start_effects() -> void:
	run.apply_round_start_charms()
	_update_charm_badges()  # frisch gewürfelte Glückszahl (Lumpensammler)
	if table_screen != null:
		_set_spotlight_combo(run.spotlight_combo)
		_set_throttled_combos(run.throttled_combos)  # Stresstest: Chips auf AUS

func _start_new_round() -> void:
	_cancel_deck_shift()
	_cancel_reorder_drag()
	_cancel_charm_drag()
	_cancel_lineup()
	# Die Runde ist noch nicht festgezurrt: die Werkbank bleibt bis zur
	# Unterschrift (bzw. bis zum ersten Wurf) bearbeitbar.
	round_committed = false
	_sync_editing_lock()
	_sync_shop_reopen_button()
	hands_taken_this_round = 0
	chimney_sweep_used_this_round = false
	anchor_clause_used_this_round = false
	phoenix_used_this_round = false
	taken_dice_this_round = 0
	recycling_used_this_round = false
	first_hand_after_farkle = false
	round_best_combo_rank = -1
	round_best_hand_score = 0
	round_first_hand_score = 0
	round_farkled = false
	round_combo_keys = {}
	round_combo_repeated = false
	round_high_hand = false
	round_max_hand_dice = 0
	round_min_hand_dice = NO_HAND_DICE
	discarded_this_round = []
	discarded_faces_this_round = []
	queue_activated = false  # Nachschub-Tray erst beim ersten Grubenzoom
	# Der Rückblick reicht genau eine Runde weit.
	if log_open:
		_close_round_log()
	round_log.clear()

	# Liegt eine Auslage bereit, warten die Rundenbeginn-Wirkungen auf die
	# Unterschrift: sonst stünde die Drossel fest, bevor die Boss-Kondition gewählt ist.
	route_pending = not run.route_offers.is_empty()
	if not route_pending:
		_apply_round_start_effects()
	elif table_screen == null:
		_sign_first_deal.call_deferred()  # ohne Display-Fläche der erste Deal

	if test_materials_enabled:
		run.randomize_all_materials()
		run.randomize_all_essences()

	# Der Stapel IST der Pool in seiner Ordnung, geteilt in Blöcke.
	_load_round_blocks()

	next_draw_index = 0
	_reset_tray_stage_hard()
	hand_total = 0
	hand_note = ""
	_refresh_round_hud()
	_animate_points_to(0, false)
	# Nebenwetten laufen ab dem Shop; die erste Runde (kein vorheriger Shop)
	# eröffnet die Auslage hier. Eine schon offene bleibt samt Einsätzen stehen.
	if not betting_open:
		_open_side_bet_betting()
	_start_new_hand()

## Kurzarbeit: der letzte Block ruht diese Runde.
func _apply_short_time() -> void:
	if run.short_time_blocks() <= 0 or round_block_sizes.size() - next_block <= 1:
		return
	var cut: int = round_block_sizes.pop_back()
	round_pool_kinds.resize(round_pool_kinds.size() - cut)
	_refresh_deck_trays()

## Zurren der Runde - Unterschrift oder, ohne Auslage, der erste Wurf. Beides
## macht dasselbe und darf je Runde nur EINMAL passieren: die Werkbank schließt und
## der Vorrat versinkt. Gemischt wird nichts.
func _commit_round() -> void:
	if round_committed:
		return
	round_committed = true
	_sfx(&"round_commit")
	# Mit der Unterschrift ist die Ladenzeit vorbei - der Knopf geht mit.
	shop_reopen_allowed = false
	_sync_shop_reopen_button()
	_sync_editing_lock()
	# Das RASTER darf nur stehen, solange der Vorrat stehen dürfte: das Zurren
	# schließt es HART, sonst fände _sink_pool_tray einen schon versenkten Vorrat.
	_settle_deck_glass_hard()
	# Die Aufspannung kehrt aus der Bank in den Pool zurück, BEVOR der Träger sinkt -
	# er versinkt dann mit ihm (Endzustand zuerst, siehe _migrate_bench_to_pool).
	_migrate_bench_to_pool()
	# Ab hier ist der Vorrat der TRÄGER im offenen Pit: das Pool-Tray sinkt und
	# steht dort sichtbar weiter. Vor dem Refresh, damit der ihn schon als Träger
	# füllt. (Das Zurren ist der eine Moment - Unterschrift ODER erster Wurf.)
	_sink_pool_tray()
	_refresh_deck_trays()

func _start_new_hand() -> void:
	has_rolled_current_hand = false
	active_kinds = []
	rerolls_this_hand = 0
	patchwork_used_this_hand = false
	smother_used_this_hand = false
	_update_charm_badges()
	# full_reroll_stacks bleibt stehen - der Rote Knopf stapelt bis zum
	# nächsten NEHMEN, nicht je Hand.
	dice.reset()
	_refresh_deck_trays()
	_refresh_ui()

## Bank-Knopf: Runde bei ≥1 gefüllter Überladungs-Stufe vorzeitig kassieren.
func _on_bank_button_pressed() -> void:
	if phase != Phase.IDLE or run.stages_cleared(hand_total) < 1:
		return
	_on_round_complete()

## Runde endet automatisch nur bei voller Überladung oder LEEREM Pool - der Rest
## des Stapels wird als kleinere Hand ausgespielt, nicht verschenkt; nach der
## ersten gefüllten Stufe kann der Spieler per Bank-Knopf früher beenden.
func _round_should_end() -> bool:
	return run.stages_cleared(hand_total) >= run.max_overcharge_stages() \
		or hands_taken_this_round >= run.max_hands_this_round() \
		or _remaining_in_pool() <= 0

## Rundenende: MONEY_PER_ROUND_CLEAR EINMAL für die geschaffte Quota, je
## ungezogenem Würfel MONEY_PER_UNUSED_DIE - und je gefüllter Überladungs-Stufe
## eine Energie (⚡). Was nicht mehr in die Börse passt, fällt zum alten Satz als
## Geld an. Die Auszahlung läuft als Tisch-Animation, bevor der Shop aufgeht; die
## Phase springt schon auf PAYOUT, damit derweil nichts anklickbar bleibt.
## Die WAREN-Plots der Seite, gemerkt bei der Buchung und gesetzt erst in der
## Karten-Phase - die Namen erscheinen, wenn die Karten gezählt werden.
var _payout_pending_plots: Array[Dictionary] = []
## Die Körper-Spezifikation je Plot (id -> _bet_price_spec, bei gesammelten
## Paket-Plots mit SUMMIERTER Stückzahl) - der Ablage-Auftritt baut daraus.
var _payout_plot_specs: Dictionary = {}

## Der Sammel-Schlüssel der Ablage: PAKET-Gewinne GLEICHER Sorte und Größe stehen
## als EINE Zeile mit summierter Stückzahl; alles andere (Sonderposten, Marken)
## bleibt je Wette eigen - ein summierter Sonderposten löge über seinen Inhalt.
func _payout_merge_key(bet: SideBet) -> String:
	if bet.payout_kind == SideBet.Payout.PACKS and not bet.awarded_packs.is_empty():
		return "%s|%d" % [bet.reward_pack_type, bet.awarded_packs[0].tier]
	return ""

## MELDET Geld an die Auszahlungs-Seite - immer NEBEN einer bestehenden Buchung,
## nie statt ihrer. Außerhalb der Auszahlung schweigt sie (Nehmen-Geld u. a.).
## note ist der Untertitel der Zeile: die Wetten tragen dort ihre BEDINGUNG, und zwar
## den Satz der Wette selbst - hier wird nichts zweitformuliert.
func _ledger_money(id: String, caption: String, amount: int, note := "") -> void:
	if payout_ledger != null and phase == Phase.PAYOUT:
		payout_ledger.add_money(id, caption, amount, note)
		if sfx_bank != null and amount > 0:
			sfx_bank.play_money(amount)

## MELDET Energie an die Auszahlungs-Seite - eigene Zeile, nicht in der Summe.
func _ledger_energy(amount: int) -> void:
	if payout_ledger != null and phase == Phase.PAYOUT:
		payout_ledger.add_energy(amount)

func _on_round_complete() -> void:
	var stages := run.stages_cleared(hand_total)
	if stages >= 1:
		phase = Phase.PAYOUT
		_sfx(&"round_won")
		# Der Hub wird zur Auszahlungs-Seite: leer aufschlagen, dann zählt sie mit.
		_drop_payout_bodies()  # ein Rest der Vorrunde liegt hier nie
		if payout_ledger != null:
			payout_ledger.reset()
			payout_ledger.set_round(run.round_number)
			table_screen.hub.fade_page_in(payout_ledger)
		# DER AUFDECK-SCHLAG ZUERST (Spieler-Entscheid 2026-08-26): jede noch offene
		# Wette mit Reiß-Bedingung hebt ihren Gewinn als GEWONNEN aus der Grube,
		# Verlierer sinken - und die Sieger BLEIBEN STEHEN. Gezählt (genommen, Meteor,
		# Zeile) werden sie erst NACH dem Geld der Runde, in ihren eigenen Phasen.
		# Gebucht ist trotzdem alles hier: Zinsen und Speicher-Raum rechnen auf dem
		# Stand NACH den Wetten - was zuerst aufgedeckt ist, ist zuerst gebucht.
		_resolve_side_bets(true)
		if _bet_stage == SideBetPanel.STAGE_WON:
			await get_tree().create_timer(LiftShaftView.swap_cycle_time()).timeout
			if phase != Phase.PAYOUT:
				return  # Spiel wurde während des Aufdeckens zurückgesetzt
		var ids := run.charm_ids()
		# Deal-Faktor auf die ganze Auszahlung; Leergut/Blackout streichen die
		# Würfel-Zeile ganz, die Sparprämie legt auf sie drauf (wie das Sparschwein).
		var factor := run.round_payout_factor()
		var base_blind := roundi(MONEY_PER_ROUND_CLEAR * factor)
		var per_die := 0
		if run.unused_dice_pay():
			per_die = roundi((MONEY_PER_UNUSED_DIE + CharmEffects.unused_die_bonus(ids)
				+ run.deal_unused_die_bonus()) * factor)
		# Die übrigen Würfel: die ungezogenen UND die ungewertet in der Grube
		# liegenden (Beenden vor dem Nehmen) - EINMAL erfasst, dann geteilt.
		var leftover_dice := _unused_die_entries()
		# Knallgas: die Kettenreaktion im Stapel - je übrigem Würfel ein eigener
		# Satz. Leergut/Blackout streichen die Zeile ganz, also auch sie.
		var per_die_row := _leftover_die_payouts(per_die, ids, leftover_dice)
		# Schmuckkästchen: je übrigem Würfel 10% Chance auf eine Material-Gravur.
		# Gebucht HIER, gezeigt erst an seinem Dock-Platz in der Charm-Zeremonie.
		var leftover_defs: Array[DieDefinition] = []
		for entry in leftover_dice:
			leftover_defs.append(entry["def"])
		_jewelry_box_upgrades = run.apply_jewelry_box(leftover_defs)
		# Füllhorn: die Prämie hängt am BALKEN, also an den geräumten Stufen -
		# gebucht hier, gezeigt an seinem Dock-Platz.
		_encore_packs = run.apply_encore(stages)
		# Aufteilung VOR jeder Buchung DIESER Zählsequenz (die Wetten haben schon
		# gezahlt, ihre ⚡ füllt die Börse zuerst): die Zeremonie plant daraus ihre
		# Kometen und bucht sie einzeln bei Ankunft.
		var split := run.energy_split(stages)
		# Zinsen rechnen auf demselben Stand - Wett-Geld verzinst also mit - und
		# reisen mit dem Quota-Kometen: ein eigener Komet für ein paar Dollar
		# wäre Zeremonie um ihrer selbst willen.
		var interest := run.interest_income()
		var exchange := run.exchange_income()
		await _play_round_clear_payout(base_blind, interest, per_die_row, stages, split, leftover_dice, exchange)
		if phase != Phase.PAYOUT:
			return  # Spiel wurde während der Auszahlung zurückgesetzt
		# Rundenende-Charms: strikt links nach rechts, je Charm eine sichtbare
		# Wirkung (Geld-Komet zum Chip-Tray, Gravur-Meteore in die Schublade).
		await _play_round_end_charm_ceremony(ids, stages)
		if phase != Phase.PAYOUT:
			return  # Spiel wurde während der Charm-Zeremonie zurückgesetzt
		# Glücksgroschen wächst ERST nach seiner Auszahlung (erste Runde: $3).
		if ids.has(Charm.OLD_PENNY):
			run.old_penny_payouts += 1
			_update_charm_badges()  # sein Chip zeigt ab jetzt die nächste Summe
		# NACH dem Geld der Runde werden die Wett-Gewinne gezählt: erst die
		# Geld-/⚡-Wetten (Preis versinkt, Meteor, Zeile), dann die KARTEN (Kassette
		# versinkt, Meteor, Auftritt auf der Seite) - eine nach der anderen.
		await _play_bet_money_payouts()
		if phase != Phase.PAYOUT:
			return
		await _play_bet_goods_payouts()
		if phase != Phase.PAYOUT:
			return
		_bet_stage = SideBetPanel.STAGE_NONE  # der Tresen ist abgerechnet und leer
		# Kein Deal überlebt seine Runde: die Marken wischen an JEDEM Rundenende -
		# NACH den Wetten, deren Quoten noch dazugehörten. Erst der sichtbare Wisch,
		# dann die Buchung, sonst wären die Marken fort, bevor der Spieler das Ende
		# bemerkt. Die Abrechnung des Stresstests räumt danach nur noch die Sperren.
		await _sweep_deal_tokens()
		if phase != Phase.PAYOUT:
			return  # Spiel wurde während des Wischs zurückgesetzt
		# Bestandene Boss-Runde: der geprägte Boss-Würfel als Preis. Gebucht wird
		# hier (ins Ausgabefach), geliefert erst unten am Hub.
		var stress_reward: Array[DieDefinition] = []
		if run.is_boss_round():
			run.settle_block_deals()
			stress_reward = run.grant_stress_reward()
		# Die Seite steht still, bis der Spieler kassiert. Gepollt statt auf ein
		# Signal gewartet: ein Reset darf nicht auf etwas warten, das nie kommt.
		if payout_ledger != null:
			# Gezählt wird in der ÜBERSICHT, kassiert wird AM HUB: von dort steht die
			# ganze Seite im Bild - aus der Übersicht liegt ihre Unterkante samt
			# Summe und Knopf außerhalb des Bildes.
			camera_rig.zoom_to(CameraRig.Mode.HUB)
			await get_tree().create_timer(CameraRig.ZOOM_DURATION).timeout
			if phase != Phase.PAYOUT:
				return
			payout_ledger.show_cashout()
			while phase == Phase.PAYOUT and not payout_ledger.cashout_requested:
				await get_tree().process_frame
			if phase != Phase.PAYOUT:
				return  # Spiel wurde vor dem Kassieren zurückgesetzt
			# Das KASSIEREN räumt die Ablage: erst versinken die Körper in der Fläche,
			# dann erst reist jeder Gewinn als Licht an sein Ziel - eine Kassette, die
			# steigt, während ihr Körper noch auf der Seite steht, wäre zweimal da.
			await _sink_payout_bodies()
			if phase != Phase.PAYOUT:
				return
			_fly_payout_targets()
			table_screen.hub.fade_page_out(payout_ledger)
			# Die Blende wird ABGEWARTET: verdrängte der Laden die Seite mittendrin,
			# stünde sie in der Rückkehr-Liste und käme beim Ladenschluß wieder.
			await get_tree().create_timer(HubView.PAGE_FADE + 0.05).timeout
			if phase != Phase.PAYOUT:
				return
		phase = Phase.SHOP
		# Die Ladenzeit ist Werkbankzeit: die Sperre hängt an der Phase, also muss
		# jeder Phasenwechsel sie nachziehen.
		_sync_editing_lock()
		# Ab in den Shop: der Rundenpuls verklingt (lief noch durch die Auszahlung).
		# Die Drossel ist mit der Runde vorbei - der Chip soll im Shop kaufbar wirken.
		_set_throttled_combos([] as Array[String])
		if table_screen != null:
			table_screen.set_round_pulse(false)
		_set_gameplay_ui_visible(false)
		# Die letzte Ablage-Reihe fährt ein, die Warteschlange geht ab, und dann
		# hebt der Träger seinen Inhalt als NEUEN Pool heraus (_play_tray_return).
		_play_tray_return()
		# Kamera auf den Hub, dann den Shop öffnen.
		camera_rig.zoom_to(CameraRig.Mode.HUB)
		# Nebenwetten werden ZUGLEICH mit dem Shop verfügbar.
		_open_side_bet_betting()
		# Das Freispiel gehört dem BESUCH: der Laden öffnet, der Gratisdreh lebt auf.
		run.begin_shop_visit()
		charm_shop.open()
		# Der Laden deckt seine Bucht auf - gemessen wird erst, wenn die Seite steht.
		_sync_shop_vitrine(true)
		# Erst jetzt steht der Hub im Bild - der Preis zeigt sich darüber. Nicht
		# awaiten: der Spieler soll den Laden sofort bedienen können.
		if not stress_reward.is_empty():
			_play_reward_dice_ceremony(stress_reward)
	else:
		phase = Phase.GAME_OVER
		shop_reopen_allowed = false
		_sync_shop_reopen_button()
		if table_screen != null:
			table_screen.set_round_pulse(false)
		_show_game_over(hand_total)

## Rundenende: die Marken wischen von Hub UND Grubenrand (die Klauseln laufen mit
## der Runde ab, die Reihen bauen sich beim Rundenstart leer neu auf).
func _sweep_deal_tokens() -> void:
	var hub := table_screen.hub if table_screen != null else null
	var sweep := hub.sweep_deal_tokens() if hub != null else 0.0
	if table_screen != null:
		sweep = maxf(sweep, table_screen.sweep_pit_deal_tokens())
	if sweep > 0.0:
		# Etwas länger als der Wisch: ein Neuaufbau würde sonst Marken freigeben,
		# deren Tween im selben Frame noch endet.
		await get_tree().create_timer(sweep + 0.1).timeout

## Wertet die platzierten Nebenwetten gegen die Rundenbilanz aus. cleared =
## Runde geräumt (sonst verliert jede Wette). Das Ergebnis erscheint als Banner
## im gleich darauf öffnenden Shop.
func _resolve_side_bets(cleared: bool) -> void:
	if run.active_side_bets.is_empty():
		return
	var result := _side_bet_stats()
	result["cleared"] = cleared
	var placed := run.active_side_bets.size()
	# Auszahlung bucht Geld (add_money) - das generische Licht unterdrücken, damit
	# stattdessen die Nebenwetten-Kometen laufen.
	# Gemeldet wird, was gebucht WURDE: die Beträge rechnen mit denselben Formeln
	# wie GameRun._pay_side_bet gegen den Stand VOR der Buchung.
	var factor := run.side_bet_payout_factor()
	var ids := run.charm_ids()
	var energy_room := maxi(run.energy_cap() - run.energy, 0)
	_drop_payout_bodies()  # was die Vorrunde etwa liegenließ, geht VOR der Buchung
	_suppress_money_light = true
	var won := run.resolve_side_bets(result)
	_suppress_money_light = false
	# Im SELBEN synchronen Zug wie die Buchung: das Magazin hält die Gewinn-Kassette
	# zurück, bis kassiert ist - dazwischen liegt kein Bild, sie blitzt also nie auf.
	_withhold_payout_packs(won)
	var plan := _bet_ledger_plan(won, factor, ids, energy_room)
	_refresh_side_bet_panel()  # Wetten geleert -> Fenster zeigt "keine aktiv"
	# Die STELLPLÄTZE der Seite: nur WARE stellt einen Körper (Geld und ⚡ sind
	# Zeilen), je Stück mit seinem NAMEN aus der EINEN Formulierung des Fensters
	# (prize_label - hier wird nichts formuliert). PAKET-Gewinne GLEICHER Sorte
	# und Größe SAMMELN sich dabei in EINER Zeile mit summierter Stückzahl
	# (Spieler-Wunsch 2026-08-26: "4 Große Zahlen-Pakete" statt zweimal "2 …");
	# die Summe formuliert dieselbe Quelle, aus der prize_label liest
	# (Pack.amount_phrase).
	var panel := _side_bet_panel()
	_payout_pending_plots = []
	_payout_plot_specs.clear()
	var pack_plots: Dictionary = {}  # Sammel-Schlüssel -> Plot-Eintrag
	for i in won.size():
		var entry: Dictionary = plan[i] if i < plan.size() else {}
		var claim := {"bet": won[i], "money": int(entry.get("money", 0)),
			"energy": int(entry.get("energy", 0))}
		if _payout_body_wanted(won[i]) and panel != null:
			var bet: SideBet = won[i]
			var spec := _bet_price_spec(bet)
			var merge_key := _payout_merge_key(bet)
			if merge_key != "" and pack_plots.has(merge_key):
				var plot: Dictionary = pack_plots[merge_key]
				var plot_id: String = plot["id"]
				var total: int = int(_payout_plot_specs[plot_id].get("count", 1)) \
					+ int(spec.get("count", 1))
				_payout_plot_specs[plot_id]["count"] = total
				plot["label"] = Pack.amount_phrase(bet.reward_pack_type,
					bet.awarded_packs[0].tier, total)
				claim["plot"] = plot_id
			else:
				var plot := {"id": "bet_%d" % i,
					"label": panel.prize_label(panel.offers.find(bet))}
				_payout_pending_plots.append(plot)
				_payout_plot_specs[plot["id"]] = spec
				if merge_key != "":
					pack_plots[merge_key] = plot
				claim["plot"] = plot["id"]
		_payout_claims.append(claim)
	# Der AUFDECK-Schlag: Sieger heben aus der Grube bzw. bleiben stehen, Verlierer
	# sinken - GENOMMEN wird noch NICHTS. Die Preise stehen auf dem Tresen, bis ihre
	# Zähl-Phase sie holt (_play_bet_money_payouts/_play_bet_goods_payouts, nach dem
	# Geld-Zählen der Runde).
	_bet_won = won.duplicate()
	_bet_stage = SideBetPanel.STAGE_WON
	_write_bet_counter(ShopController.GRADE_RISE, true)
	_note_bet_refund()
	if won.is_empty():
		charm_shop.pending_bet_notice = "Nebenwetten: 0/%d gewonnen." % placed
		return
	var names: Array[String] = []
	for bet in won:
		names.append(bet.display_name)
	var boosted := " (Quote ×%s)" % ScoreBreakdown.format_number(run.side_bet_payout_factor()) \
		if run.side_bet_payout_factor() > 1.0 else ""
	charm_shop.pending_bet_notice = "Nebenwette gewonnen (%d/%d): %s – Gewinn gutgeschrieben%s." \
		% [won.size(), placed, ", ".join(names), boosted]

## Die Rückversicherung hat gebucht: ihre Erstattung steht als Zeile der Seite.
func _note_bet_refund() -> void:
	var refund := run.last_side_bet_refund
	var money := int(refund.get("money", 0))
	if money > 0:
		_ledger_money("reinsurance", DealClause.find(DealClause.REINSURANCE).display_name, money)
	var energy := int(refund.get("energy", 0))
	if energy > 0:
		_ledger_energy(energy)
	var packs: Array = refund.get("packs", [])
	var workshop: WorkshopView = table_screen.workshop_window if table_screen != null else null
	if workshop != null and is_instance_valid(workshop):
		var hub_px := table_screen.hub.position + table_screen.hub.size * 0.5 \
			if table_screen.hub != null else Vector2.ZERO
		for pack: Pack in packs:
			workshop.expect_pack_delivery(pack.pack_uid)
			_fly_pack_to_magazine(workshop, pack.pack_uid, hub_px,
				PackIconRenderer.COLORS.get(pack.type, CasinoStyle.GOLD_INTENSE))
	run.last_side_bet_refund = {}

## Was JEDE gewonnene Wette der Auszahlungs-Seite meldet: dieselben Formeln wie
## GameRun._pay_side_bet, gerechnet gegen den Stand VOR der Buchung. Sachgewinne
## (Karten, Modul, Würfel) melden nichts - nur was am vollen Magazin zu Geld
## zerfallen ist, steht ehrlich in der Zeile SEINER Wette.
func _bet_ledger_plan(won: Array[SideBet], factor: float, ids: Array[String],
		energy_room: int) -> Array[Dictionary]:
	var plan: Array[Dictionary] = []
	var room := energy_room
	for bet in won:
		var money := 0
		var energy := 0
		match bet.payout_kind:
			SideBet.Payout.MONEY:
				money = CharmEffects.side_bet_money(bet.reward_money(factor), ids)
			SideBet.Payout.ENERGY:
				var minted := bet.reward_energy(factor)
				energy = clampi(minted, 0, room)
				room -= energy
		if bet.pays_cards():
			# Je am vollen Magazin zerfallenem Paket sein Fizzle-Geld.
			money = bet.awarded_fizzled * GameRun.PACK_FIZZLE_MONEY
		plan.append({"money": money, "energy": energy})
	return plan

## Öffnet die Wettannahme im Tisch-Fenster mit frischer Auslage.
func _open_side_bet_betting() -> void:
	if run == null:
		return
	betting_open = true
	if table_screen != null and table_screen.side_bet_window != null:
		# Ziele frieren HIER ein: die GESPEICHERTE Quota, nicht die wirksame -
		# eine später unterschriebene Klausel darf kein gedrucktes Ziel verschieben.
		# Und das MAGAZIN reicht seine Inventar-Sicht mit: eine Paket-Einsatz-Vorlage
		# liegt nur aus, wenn der Spieler die genannte Ware wirklich besitzt.
		table_screen.side_bet_window.open_betting(
			SideBet.roll_offers(SideBetPanel.OFFER_COUNT, run.progress_tier(), run.round_goal,
				run.pack_stock(), run.side_bet_context()))
		# Vor dem Setzen liegt NICHTS: der Tresen ist leer und die Knöpfe nennen die
		# Preise. Eine laufende Abrechnung bricht dabei ab - EIN Aufräum-Pfad, und
		# der räumt Loch wie Abgangs-Körper.
		_bet_won.clear()
		_bet_fulfilled.clear()
		_bet_failed.clear()
		_bet_stage = SideBetPanel.STAGE_OPEN
		_write_bet_counter()

## Schließt die Wettannahme (erster Wurf) - ab jetzt zeigt das Fenster Fortschritt.
func _close_side_bet_betting() -> void:
	if not betting_open:
		return
	betting_open = false
	if table_screen != null and table_screen.side_bet_window != null:
		table_screen.side_bet_window.close_betting()
		# Der Rundenbeginn nimmt dem Tresen nichts: die Gewinne stehen, wo sie stehen -
		# ab hier feuern nur die Melder für Erfüllung und Scheitern.
		_bet_stage = SideBetPanel.STAGE_ROUND
		_write_bet_counter()
	_refresh_side_bet_panel()

## Bezahlbarkeit der offenen Wett-Auslage nachziehen: Geld, Pakete und Energie
## ändern sich während der Wettannahme, der Setzen-Knopf muss das sofort zeigen.
func _refresh_side_bet_affordability() -> void:
	if not betting_open:
		return
	if table_screen != null and table_screen.side_bet_window != null:
		table_screen.side_bet_window.refresh_affordability()

## Aktualisiert den Live-Fortschritt der aktiven Wetten (Fortschritts-Modus).
func _refresh_side_bet_panel() -> void:
	if table_screen == null or table_screen.side_bet_window == null or run == null:
		return
	var stats := _side_bet_stats()
	table_screen.side_bet_window.update_progress(stats)
	_sync_bet_cover_goals()  # dieselbe Zeile auf den Schirm der geparkten Grube
	_note_bet_progress(stats)  # und meldet, wer eben erfüllt hat bzw. gescheitert ist

## Die Rundenbilanz, gegen die die Nebenwetten laufen - EINE Quelle für Live-
## Fortschritt und Abrechnung ("cleared" setzt nur die Abrechnung dazu).
func _side_bet_stats() -> Dictionary:
	return {
		"best_combo_rank": round_best_combo_rank,
		"best_hand_score": round_best_hand_score,
		"first_hand_score": round_first_hand_score,
		"dice_taken": taken_dice_this_round,
		"farkled": round_farkled,
		"stages_cleared": run.stages_cleared(hand_total),
		"distinct_combos": round_combo_keys.size(),
		"hands_taken": hands_taken_this_round,
		"combo_repeated": round_combo_repeated,
		"high_hand": round_high_hand,
		"max_hand_dice": round_max_hand_dice,
		"min_hand_dice": round_min_hand_dice,
	}

## Schreibt die Rundenbilanz nach einer genommenen Hand fort. values = die
## ANGEZEIGTEN (verwandelten) Augen der Auswahl, scored = deren gewertete Indizes.
func _note_hand_for_side_bets(combo_key: String, score: int, hand_dice: int,
		values: Array[int], scored: Array[int]) -> void:
	if hands_taken_this_round == 1:
		round_first_hand_score = score
	# Dublette VOR dem Eintragen prüfen - danach steht die Sorte ja drin.
	if round_combo_keys.has(combo_key):
		round_combo_repeated = true
	round_combo_keys[combo_key] = true
	round_max_hand_dice = maxi(round_max_hand_dice, hand_dice)
	round_min_hand_dice = mini(round_min_hand_dice, hand_dice)
	if _is_high_dice_hand(values, scored):
		round_high_hand = true

## Oberklasse: mindestens HIGH_DICE_MIN gewertete Würfel, jeder mit
## HIGH_DICE_EYES+ Augen - gemessen an dem, was in der Grube steht.
func _is_high_dice_hand(values: Array[int], scored: Array[int]) -> bool:
	if scored.size() < SideBet.HIGH_DICE_MIN:
		return false
	for i in scored:
		if i < 0 or i >= values.size() or values[i] < SideBet.HIGH_DICE_EYES:
			return false
	return true

## Zählt die Rundenposten nacheinander ab und MELDET jeden an die Auszahlungs-
## Seite; die übrigen Tray-Würfel blitzen im selben Takt mit (überzählige zahlen
## ohne eigenes Aufblitzen). Drei Posten: Quota (einmal Geld), Überladung
## (je Stufe ⚡, Überlauf verfällt), übrige Würfel.
func _play_round_clear_payout(base_blind: int, interest: int, per_die_row: Array[int], stages: int,
		split: Dictionary, leftover_dice: Array, exchange := 0) -> void:
	# Die Zählsequenz läuft in der Übersicht: Hub, Geldanzeige und beide Trays
	# sind gleichzeitig im Bild.
	camera_rig.zoom_out()
	await get_tree().create_timer(CameraRig.ZOOM_DURATION).timeout

	var hub := table_screen.hub
	# 1) Die geschaffte Quota zahlt EINMAL - ein goldener Komet, eine Buchung.
	var travel := table_screen.bank_comet(table_screen.stage_fill_color(1))
	await get_tree().create_timer(maxf(travel, 0.05)).timeout
	if phase != Phase.PAYOUT:
		return
	if hub != null:
		hub.flash_frame(CasinoStyle.GOLD_INTENSE)
	run.add_money(base_blind + interest + exchange)
	_ledger_money("quota", "Blind", base_blind)
	if interest > 0:
		_ledger_money("interest", "Zinsen", interest)
	if exchange > 0:
		_ledger_money("exchange", DealClause.find(DealClause.EXCHANGE_OFFICE).display_name, exchange)
	await get_tree().create_timer(PAYOUT_TEXT_HOLD_DURATION).timeout

	# 2) Bank-Entladung: je Überladungs-Stufe ein Komet aus dem Zielbalken um die
	# Grube in den Hub - cyan, solange die Börse Platz hat, danach golden.
	await _play_bank_discharge(int(split["stored"]), stages, hub)
	await get_tree().create_timer(PAYOUT_TEXT_HOLD_DURATION).timeout

	if not leftover_dice.is_empty():
		await get_tree().create_timer(PAYOUT_FLASH_DURATION).timeout
		for i in leftover_dice.size():
			_flash_die_tint(leftover_dice[i]["display"], leftover_dice[i]["tint"],
				leftover_dice[i]["scale"])
			var pay: int = per_die_row[i] if i < per_die_row.size() else 0
			run.add_money(pay)
			_ledger_money("dice", "Übrige Würfel", pay)
			await get_tree().create_timer(DIE_PAYOUT_STEP_INTERVAL).timeout

## Rundenende-Zeremonie der Charms: NACH der Rundenauszahlung, VOR dem Shop
## feuern die Rundenende-Charms strikt in Besitz-Reihenfolge (links nach
## rechts), und jeder ZEIGT seine Wirkung: Geld-Charms schicken einen Gold-
## Kometen vom Dock-Pad zum Chip-Tray (Buchung bei Ankunft), die Frankier-
## maschine schleudert je Gravur einen Meteor in ihre Vorrats-Schublade.
## Die Geld-Charms rechnen mit ZINSESZINS: CharmEffects.round_end_income_entries
## läuft die Dock-Reihenfolge mit einem fortgeschriebenen Stand ab, jeder Charm
## sieht also, was links von ihm schon gezahlt hat. Die Dock-Reihenfolge
## entscheidet damit über Geld genauso, wie sie längst über die Wertung
## entscheidet - zwei Zinsgroschen verzinsen einander.
## Gerechnet wird EINMAL vorab, gebucht weiterhin bei der Ankunft jedes Pakets;
## beide Wege enden auf demselben Betrag, weil jede Buchung abgewartet wird.
func _play_round_end_charm_ceremony(ids: Array[String], cleared_stages: int) -> void:
	var amounts := {}
	for entry in CharmEffects.round_end_income_entries(run.money, cleared_stages, ids,
			run.old_penny_payouts, run.owned_packs.size(), run.farkle_count):
		amounts[int(entry["charm_index"])] = int(entry["amount"])
	var jewelry_copy := 0
	var encore_copy := 0
	for j in ids.size():
		match ids[j]:
			Charm.INTEREST_PENNY, Charm.HIGH_FLYER, Charm.OLD_PENNY, Charm.EMERGENCY_FUND, \
					Charm.DEPOSIT_SHELF, Charm.FUMBLE_PENSION:
				if amounts.has(j):
					await _play_charm_money_payout(j, amounts[j])
			Charm.STAMP_MACHINE:
				await _play_stamp_machine_meteors(j)
			Charm.DYNAMO:
				await _play_dynamo_energy(j, CharmEffects.round_end_energy_at(j, ids))
			Charm.JEWELRY_BOX:
				await _play_jewelry_box_meteors(j, jewelry_copy)
				jewelry_copy += 1
			Charm.ENCORE:
				await _play_encore_meteor(j, encore_copy)
				encore_copy += 1
		if phase != Phase.PAYOUT:
			return

## Füllhorn: ab fünf geräumten Überladungs-Stufen fällt je Exemplar ein
## versiegelter Sonderposten an. Gebucht ist er, bevor das Licht startet - der
## Komet fliegt hinterher auf den Magazin-Platz, und dort steigt seine Kassette
## durch die Fläche (die eine Ankunft des Magazins).
func _play_encore_meteor(index: int, copy: int) -> void:
	if copy >= _encore_packs.size():
		return
	var pack := _encore_packs[copy]
	_flash_charm_and_pad(index)
	var workshop: WorkshopView = table_screen.workshop_window if table_screen != null else null
	var travel := 0.0
	if pack == null:
		# Volles Magazin: der Sonderposten ist zu Geld zerfallen (gebucht am
		# Rundenabschluss) - vom Pad fährt Geld statt einer Kassette.
		travel = _fly_pack_fizzle(_charm_trail_source_px([index]),
			GameRun.PACK_FIZZLE_MONEY, true)
		# Zerfallenes gehört ehrlich in die Zeile SEINES Charms.
		_ledger_money("charm_%d" % index, _charm_name(index), GameRun.PACK_FIZZLE_MONEY)
	elif workshop != null and is_instance_valid(workshop):
		var tint: Color = PackDrawerView.COLORS.get(Pack.shelf_of(pack), CasinoStyle.GOLD_INTENSE)
		travel = _fly_pack_to_magazine(workshop, pack.pack_uid,
			_charm_trail_source_px([index]), tint)
	await get_tree().create_timer(maxf(travel, 0.05)).timeout
	if phase != Phase.PAYOUT:
		return
	await get_tree().create_timer(CHARM_PAYOUT_STEP_INTERVAL).timeout

## Schmuckkästchen: je gefundener Material-Gravur ein Meteor vom Dock-Pad in die
## Material-Schublade, dicht gestaffelt wie die Frankiermaschine. Gebucht ist
## längst (Rundenabschluss) - die Salve zeigt nur, was dazugekommen ist.
func _play_jewelry_box_meteors(index: int, copy: int) -> void:
	var mine: Array[Dictionary] = []
	for grant in _jewelry_box_upgrades:
		if int(grant["copy"]) == copy:
			mine.append(grant)
	if mine.is_empty():
		return
	_flash_charm_and_pad(index)
	var from_px := _charm_trail_source_px([index])
	var travel := 0.0
	for i in mine.size():
		var grant: Dictionary = mine[i]
		if i == 0:
			travel = _fire_jewelry_box_meteor(grant, from_px, index)
		else:
			get_tree().create_timer(float(i) * STAMP_METEOR_GAP).timeout.connect(func() -> void:
				if phase == Phase.PAYOUT:
					_fire_jewelry_box_meteor(grant, from_px, index))
	var last_arrival := float(maxi(0, mine.size() - 1)) * STAMP_METEOR_GAP + maxf(travel, 0.05)
	await get_tree().create_timer(last_arrival).timeout
	if phase != Phase.PAYOUT:
		return
	await get_tree().create_timer(CHARM_PAYOUT_STEP_INTERVAL).timeout

## EIN Meteor der Salve: Dock-Pad -> Magazin-Platz seines Pakets. Das
## Schmuckkästchen schenkt ein FIXINHALT-PAKET, kein loses Stück - die Kassette
## bleibt verdeckt, bis das Licht ankommt. Liefert die Flugzeit.
func _fire_jewelry_box_meteor(grant: Dictionary, from_px: Vector2, index := -1) -> float:
	var workshop: WorkshopView = table_screen.workshop_window if table_screen != null else null
	var pack: Pack = grant.get("pack")
	if pack == null:
		# Volles Magazin: der Fund ist zu Geld zerfallen und fährt als Geld los -
		# der Betrag gehört ehrlich in die Zeile SEINES Charms.
		_ledger_money("charm_%d" % index, _charm_name(index), GameRun.PACK_FIZZLE_MONEY)
		return _fly_pack_fizzle(from_px, GameRun.PACK_FIZZLE_MONEY, true)
	if workshop == null or not is_instance_valid(workshop):
		return 0.0
	var material := DieMaterial.by_id(String(grant.get("material_id", "")))
	var tint := material.tint if material != null else CasinoStyle.GOLD
	workshop.expect_pack_delivery(pack.pack_uid)
	var travel := table_screen.charm_engraving_comet(from_px,
		_pack_arrival_px(workshop, pack.pack_uid), tint)
	get_tree().create_timer(maxf(travel, 0.05)).timeout.connect(func() -> void:
		_land_pack_in_magazine(workshop, pack.pack_uid, tint))
	return travel

## Dynamo: die geräumte Runde prägt eine Energie. Gebucht ist sie, bevor das
## Licht startet - der Komet fliegt nur hinterher (book first, fly afterwards),
## darum die reine Anzeige-Salve.
func _play_dynamo_energy(index: int, count: int) -> void:
	if count <= 0:
		return
	run.add_energy(count)
	_ledger_energy(count)
	_flash_charm_and_pad(index)
	_play_deal_energy_volley(count)
	await get_tree().create_timer(CHARM_PAYOUT_STEP_INTERVAL).timeout

## EIN Geld-Charm zahlt sichtbar: Pad blitzt, "+N$" steigt am Pad auf, und der
## Betrag fährt als ECHTE Chip-Pakete (Stückelung 1/5/25/100, je in seiner
## Chipfarbe) dicht gestaffelt vom Pad zum Chip-Tray - jedes Paket bucht
## SEINEN Wert bei Ankunft (das generische Geld-Licht ist unterdrückt, die
## Pakete SIND die Gutschrift). Gewartet wird auf die letzte Ankunft.
## guard: Phase, die die Zeremonie trägt - ein Wechsel (Reset) bricht sie ab.
## Der Goldrausch zahlt beim Nehmen und hält solange SCORING.
func _play_charm_money_payout(index: int, amount: int, guard: Phase = Phase.PAYOUT) -> void:
	_flash_charm_and_pad(index)
	var from_px := _charm_trail_source_px([index])
	table_screen.spawn_gain_number(from_px, "+%d$" % amount, TableScreen.SIDE_MONEY_COLOR)
	var values := ChipStackView.split_gain(amount)
	# Die Auszahlungs-Seite hört an DERSELBEN Ankunft, die bucht - keine zweite Uhr.
	var caption := _charm_name(index)
	var on_book := func(value: int) -> void:
		_ledger_money("charm_%d" % index, caption, value)
	var travel := 0.0
	for i in values.size():
		var value: int = values[i]
		if i == 0:
			travel = _fire_charm_money_packet(from_px, value, guard, on_book)
		else:
			get_tree().create_timer(float(i) * MONEY_PULSE_GAP).timeout.connect(func() -> void:
				if phase == guard:
					_fire_charm_money_packet(from_px, value, guard, on_book))
	var last_arrival := float(maxi(0, values.size() - 1)) * MONEY_PULSE_GAP + maxf(travel, 0.05)
	await get_tree().create_timer(last_arrival).timeout
	if phase != guard:
		return
	await get_tree().create_timer(CHARM_PAYOUT_STEP_INTERVAL).timeout

## Schickt EIN Chip-Paket vom Dock-Pad los und bucht seinen Wert bei ANKUNFT.
## Liefert die Flugzeit.
func _fire_charm_money_packet(from_px: Vector2, value: int, guard: Phase = Phase.PAYOUT,
		on_book := Callable()) -> float:
	var chip_color := ChipStackView.denomination_color(value)
	var travel: float = table_screen.charm_money_comet(from_px, _money_trail_color(chip_color),
		ChipTrayView.rank_of(value))
	_book_money_packet_on_arrival(travel, value, chip_color, guard, on_book)
	return travel

## Name des Charms an Dock-Platz index - die Beschriftung seiner Ledger-Zeile.
func _charm_name(index: int) -> String:
	if run == null or index < 0 or index >= run.owned_charms.size():
		return "Charm"
	return run.owned_charms[index].display_name

## Bucht den Wert eines Chip-Pakets bei ANKUNFT (die Fassung glimmt, der Chip läuft
## ohne eigenen Kometen in seine Rinne). Das generische Geld-Licht bleibt aus: die
## Pakete SIND die Gutschrift.
func _book_money_packet_on_arrival(travel: float, value: int, _chip_color: Color, guard: Phase,
		on_book := Callable()) -> void:
	get_tree().create_timer(maxf(travel, 0.05)).timeout.connect(func() -> void:
		if phase != guard:
			return
		_suppress_money_light = true
		run.add_money(value)
		_suppress_money_light = false
		if on_book.is_valid():
			on_book.call(value)
		if table_screen.treasure_window != null:
			table_screen.treasure_window.glint())

## Geld EINER Zündung (Goldseite, Seelen-Geld): die Summe fährt als ECHTE
## Chip-Pakete dicht gestaffelt AUS DER GRUBE über die Zug-Bahn ins Chip-Tray,
## jedes bucht seinen Wert bei Ankunft. Bewusst nicht abgewartet - die nächste
## Zündung muss nur NACH dem Start kommen, nicht nach der Ankunft.
## Die Zahl STEIGT aus dem Würfel auf - Geld kommt aus ihm heraus, Basis und Mult
## fallen weiter herab.
func _fire_die_money(from_px: Vector2, amount: int) -> void:
	if table_screen == null or amount <= 0:
		return
	table_screen.spawn_gain_number(from_px, "+%d$" % amount, TableScreen.SIDE_MONEY_COLOR, 1.0, true)
	var values := ChipStackView.split_gain(amount)
	for i in values.size():
		var value: int = values[i]
		if i == 0:
			_fire_die_money_packet(from_px, value)
		else:
			get_tree().create_timer(float(i) * MONEY_PULSE_GAP).timeout.connect(func() -> void:
				if phase == Phase.SCORING:
					_fire_die_money_packet(from_px, value))

## Ein Chip-Paket aus der Grube - dieselbe Buchung wie am Dock-Pad, nur reist es
## die Zug-Bahn (Grube -> Hub -> Geld-Leiste -> Tray).
func _fire_die_money_packet(from_px: Vector2, value: int) -> void:
	var chip_color := ChipStackView.denomination_color(value)
	var travel: float = table_screen.take_money_comet(_money_trail_color(chip_color), from_px,
		ChipTrayView.rank_of(value))
	_book_money_packet_on_arrival(travel, value, chip_color, Phase.SCORING)

## Geld eines Zuges, das NICHT an einer Zündung hängt (Zyanidgas/Scheidewasser,
## Neonmarker, Lumpensammler, Jackpotglocke): EIN Komet trägt den
## Rest von der Grube zum Chip-Tray. Rein visuell - gebucht ist beim Nehmen, die
## Ankunft glimmt nur (book first, fly afterwards).
func _play_take_money_comet(amount: int) -> void:
	if amount <= 0 or table_screen == null:
		return
	var launched := run
	var rank := _money_rank(amount)
	var chip_color := ChipStackView.denomination_color(ChipTrayView.VALUES[rank])
	var travel: float = table_screen.take_money_comet(_money_trail_color(chip_color), Vector2.INF, rank)
	if travel <= 0.0:
		return
	get_tree().create_timer(travel).timeout.connect(func() -> void:
		if run != launched or table_screen == null or table_screen.treasure_window == null:
			return
		table_screen.treasure_window.glint()
		table_screen.treasure_window.flash_entry(rank, chip_color))

## Die Frankiermaschine schickt ihre 1er-Pakete als dichte Meteor-Salve auf
## die Adern: die Starts folgen im STAMP_METEOR_GAP-Takt, ohne auf die vorige
## Ankunft zu warten - jedes Paket liegt erst bei SEINER Ankunft im Lager
## (der Meteor ist das Paket, nicht seine Ankündigung).
func _play_stamp_machine_meteors(index: int) -> void:
	_flash_charm_and_pad(index)
	var from_px := _charm_trail_source_px([index])
	var launched := run
	var travel := 0.0
	for i in GameRun.STAMP_PACKS:
		var pack := run.roll_stamp_pack()
		if i == 0:
			travel = _fire_charm_pack(pack, from_px, index)
		else:
			get_tree().create_timer(float(i) * STAMP_METEOR_GAP).timeout.connect(func() -> void:
				if run == launched and phase == Phase.PAYOUT:
					_fire_charm_pack(pack, from_px, index))
	var last_arrival := float(GameRun.STAMP_PACKS - 1) * STAMP_METEOR_GAP + maxf(travel, 0.05)
	await get_tree().create_timer(last_arrival).timeout
	if phase != Phase.PAYOUT:
		return
	await get_tree().create_timer(CHARM_PAYOUT_STEP_INTERVAL).timeout

## Schickt EIN versiegeltes Paket über die Werkstatt-Ader ins Magazin und bucht es
## bei ANKUNFT; dort steigt es als Kassette durch die Fläche. Liefert die Flugzeit.
## Die Ankunft vergleicht die Lauf-INSTANZ, nicht nur die Phase: ein "Neues Spiel"
## im Flug bekäme sonst das Paket des alten Laufs gutgeschrieben.
func _fire_charm_pack(pack: Pack, from_px: Vector2, index := -1) -> float:
	if table_screen == null or table_screen.workshop_window == null:
		run.grant_pack(pack)  # ohne Display: still buchen, nichts verlieren
		return 0.0
	if run.packs_full():
		# Volles Magazin: das Paket zerfällt zu Geld - erst buchen, dann fliegt es
		# als Geld ins Chip-Tray statt als Kassette zur Werkbank.
		run.grant_pack(pack)
		_ledger_money("charm_%d" % index, _charm_name(index), GameRun.PACK_FIZZLE_MONEY)
		return _fly_pack_fizzle(from_px, GameRun.PACK_FIZZLE_MONEY, true)
	var launched := run
	var workshop := table_screen.workshop_window
	var tint: Color = PackIconRenderer.COLORS.get(pack.type, TableScreen.SIDE_ENGRAVING_COLOR)
	# Das Paket entsteht erst bei der Ankunft, hat also noch keine uid: gezielt wird
	# auf den Platz, auf dem die NÄCHSTE Lieferung landet.
	var travel := table_screen.pack_delivery_comet(from_px, tint,
		workshop.arrival_anchor_px(pack))
	get_tree().create_timer(maxf(travel, 0.05)).timeout.connect(func() -> void:
		if run != launched or phase != Phase.PAYOUT or table_screen == null:
			return
		# Gebucht wird bei Ankunft - die Kassette steigt danach durch die Fläche,
		# statt auf ihrem Platz aufzuploppen.
		var stashed := run.grant_pack(pack)
		if stashed != null:
			_rising_packs[stashed.pack_uid] = true
			if is_instance_valid(workshop):
				table_screen.pack_arrival_flash(
					_pack_arrival_px(workshop, stashed.pack_uid), tint)
		table_screen.celebrate_workshop_delivery(tint))
	return travel

## Bank-Entladung: EIN Bank-Komet je geräumter STUFE (oberste zuerst), aus dem
## Zielbalken um die Grube in den Hub. Jede Ankunft entlädt den Balken eine Stufe
## und bucht, was GENAU DIESE Stufe geprägt hat - mit dem Doppellader zwei ⚡
## statt einer, nie zwei Kometen: doppelt so viele Einschläge läsen sich, als hätte
## der Spieler doppelt so viele Stufen geräumt.
## Was in die Börse passt, ist in energy_split vorausgeplant: die ersten stored
## ⚡ der Reihe. Eine Stufe kann darum GETEILT ankommen (ein Teil Energie, der
## Rest Geld) - genau dann, wenn die Börse mittendrin volläuft.
func _play_bank_discharge(stored: int, cleared_stages: int, hub: HubView) -> void:
	var comets := cleared_stages
	if comets <= 0:
		return
	var per_stage := maxi(1, run.energy_per_stage())
	var vein := run.gold_vein_income()
	var gap := BANK_STAGE_GAP_START
	var minted := 0
	for k in range(comets, 0, -1):
		# Die ⚡ DIESER Stufe, soweit sie noch in die Börse paßt - der Rest verfällt.
		var energys := clampi(stored - minted, 0, per_stage)
		# Balken auf die verbleibenden Stufen schrumpfen (in der nächst-tieferen Farbe).
		var remaining_frac := float(k - 1) / float(comets)
		table_screen.drain_goal_bar(remaining_frac, table_screen.stage_fill_color(maxi(k - 1, 1)),
			BANK_BAR_DRAIN_TIME)
		var color := ENERGY_COMET_COLOR if energys > 0 else table_screen.stage_fill_color(k)
		var travel: float = table_screen.bank_comet(color)
		await get_tree().create_timer(travel).timeout
		if phase != Phase.PAYOUT:
			return  # Spiel während der Auszahlung zurückgesetzt
		if hub != null:
			hub.flash_frame(color)
		if energys > 0:
			# Zweite Etappe: vom Hub über die Tray-Leiste zum Energie-Ring.
			# Bewusst NICHT abgewartet - die nächste Stufe startet sofort, wie bei
			# der Frankiermaschinen-Salve; gebucht wird bei der ANKUNFT.
			_fly_energy_to_capacitor(true, energys)
		minted += per_stage
		if vein > 0:
			run.add_money(vein)  # Goldader: je geräumter Stufe, nicht je Energie
			_ledger_money("gold_vein", "Goldader", vein)
		await get_tree().create_timer(gap).timeout
		gap = maxf(BANK_STAGE_GAP_MIN, gap * BANK_STAGE_GAP_DECAY)

## EINEN Kometen vom Hub zum Energie-Ring schicken: über die Hub-Cluster-Ader,
## an deren Eintritt die Bank steht. Gebucht wird bei der Ankunft (dort pulsen
## Bank und Börsen-Anzeige), damit die Zahl mit dem Licht steigt.
## amount = was DIESER Komet trägt: der Doppellader prägt zwei ⚡ je Stufe,
## und die reisen in EINEM Licht - eine Stufe, ein Einschlag.
## book = false: die Energie ist schon gebucht (Sofort-Klausel), es fliegt nur
## das Licht - sonst zählte dieselbe ⚡ zweimal.
func _fly_energy_to_capacitor(book: bool = true, amount: int = 1) -> void:
	var launched := run
	var travel := 0.0
	if table_screen != null and energy_bank != null:
		travel = table_screen.energy_comet(
			Vector2(_energy_bank_px.get_center().x, _energy_bank_px.end.y), ENERGY_COMET_COLOR)
	if travel <= 0.0:
		if book:
			run.add_energy(amount)  # ohne Display still buchen, nichts verlieren
		return
	get_tree().create_timer(travel).timeout.connect(func() -> void:
		if run != launched or (book and phase != Phase.PAYOUT):
			return  # Lauf während des Flugs zurückgesetzt
		if book:
			run.add_energy(amount)
			_ledger_energy(amount)  # book=false sind Sofort-Klauseln, nicht die Runde
		if energy_bank != null:
			energy_bank.pulse()
		if table_screen != null and table_screen.hub != null:
			table_screen.hub.pulse_energy())

## Gebuchte Energie (Startkapital, Pfandflasche, Dynamo): je ⚡ ein Komet, dicht
## gestaffelt wie die Frankiermaschinen-Salve. Reine Anzeige - hier wird NICHTS gebucht.
func _play_deal_energy_volley(count: int) -> void:
	if count <= 0 or table_screen == null:
		return
	var launched := run
	for i in count:
		if i == 0:
			_fly_deal_energy()
		else:
			get_tree().create_timer(float(i) * STAMP_METEOR_GAP).timeout.connect(func() -> void:
				if run == launched:
					_fly_deal_energy())

## EINE unterschriebene Energie: dieselben zwei Etappen wie die Überladungs-
## Auszahlung (Bank-Ader in den Hub, dann Hub-Cluster-Ader zur Bank) - jedes ⚡
## erreicht die Börse auf demselben Weg.
func _fly_deal_energy() -> void:
	var launched := run
	var travel := table_screen.bank_comet(ENERGY_COMET_COLOR)
	if travel <= 0.0:
		_fly_energy_to_capacitor(false)
		return
	get_tree().create_timer(travel).timeout.connect(func() -> void:
		if run != launched:
			return
		if table_screen.hub != null:
			table_screen.hub.flash_frame(ENERGY_COMET_COLOR)
		_fly_energy_to_capacitor(false))

## Auszahlung je noch ungezogenem Würfel, in STAPEL-Reihenfolge: normal überall
## per_die, mit Knallgas wächst der Satz hinter jedem Knallgas-Würfel.
func _leftover_die_payouts(per_die: int, ids: Array[String], entries: Array) -> Array[int]:
	var souls: Array[String] = []
	for entry in entries:
		souls.append((entry["def"] as DieDefinition).essence_id)
	return EssenceEffects.leftover_die_payouts(souls, per_die, ids)

## Alle ÜBRIGEN Würfel der Runde (Zieh-Reihenfolge): die noch nicht gezogenen
## (Warteschlange, dann Pool) UND die noch UNGEWERTET in der Grube liegenden. Die
## Grubenwürfel zählen genau dann mit, wenn der Spieler die Runde per "Beenden"
## beendet, ohne die Hand genommen zu haben - genommen wird die Grube geleert, hier
## liegt also nichts Doppeltes. Jeder Eintrag trägt seine Def (Seele fürs Fuchsfeuer,
## Schmuckkästchen), seine Anzeige (Blitz) und seinen Ton.
func _unused_die_entries() -> Array:
	var entries: Array = []
	for tray in [queue_tray_view, pool_tray_view]:
		for i in tray.slot_roots.size():
			if not tray.slot_roots[i].visible:
				continue
			var def: DieDefinition = tray.slot_defs[i]
			var disp: DieFaceDisplay = tray.slot_face_displays[i]
			entries.append({"def": def, "display": disp, "scale": disp.scale,
				"tint": DiceController.KIND_TINTS.get(def.style_id, Color.WHITE)})
	# Die Grubenwürfel werden von LINKS nach RECHTS gezählt: der Tisch liest +Z als
	# rechts (die Tray-Slots laufen so, siehe DiceTrayView), also aufsteigend nach z.
	var pit: Array[int] = []
	for i in dice.count():
		if i < active_kinds.size() and dice.roots[i].visible:
			pit.append(i)
	pit.sort_custom(func(a: int, b: int) -> bool:
		return dice.bodies[a].global_position.z < dice.bodies[b].global_position.z)
	for i in pit:
		var def: DieDefinition = active_kinds[i]
		var disp: DieFaceDisplay = dice.face_displays[i]
		entries.append({"def": def, "display": disp, "scale": disp.scale,
			"tint": DiceController.KIND_TINTS.get(def.style_id, Color.WHITE)})
	return entries

## Würfel-Blitz beim Auszahlen: schneller Anstieg auf überstrahltes Gold plus
## Pop, langsameres Abklingen - läuft im Hintergrund (Welle statt Warten).
func _flash_die_tint(display: DieFaceDisplay, original_tint: Color, base_scale: Vector3 = Vector3.ONE) -> void:
	var tint_tween := create_tween()
	tint_tween.tween_method(display.set_tint, original_tint, DIE_FLASH_PEAK_COLOR, DIE_FLASH_RAMP_UP) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tint_tween.tween_method(display.set_tint, DIE_FLASH_PEAK_COLOR, original_tint, DIE_FLASH_RAMP_DOWN) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	# base_scale = Ruhegröße der Anzeige (Grubenwürfel sind auf Tray-Größe skaliert).
	var scale_tween := create_tween()
	scale_tween.tween_property(display, "scale", base_scale * DIE_FLASH_SCALE, DIE_FLASH_RAMP_UP) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	scale_tween.tween_property(display, "scale", base_scale, DIE_FLASH_RAMP_DOWN) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _on_debug_win_round_pressed() -> void:
	if not _is_playing():
		return
	hand_total = run.effective_goal()
	_on_round_complete()  # setzt die Phase - stoppt auch einen laufenden Wurf

## Debug: +100$ je Klick (Menü bleibt offen für Mehrfach-Klick).
func _on_debug_money_pressed() -> void:
	if run != null:
		run.add_money(100)

## Debug-Energie, ohne Zeremonie: gebucht wird direkt in die Börse, denn der
## Komet gehört zu einer Wirkung, und hier gibt es keine. Der Deckel gilt weiter -
## was nicht mehr hineinpasst, verfällt.
func _on_debug_energy_pressed() -> void:
	if run != null:
		run.add_energy(10)

func _on_debug_luck_pressed() -> void:
	if run != null:
		run.luck += 5
		_refresh_hub_info()

## Debug: eine Fünfergruppe mehr Speicher, bis zum Limit.
func _on_debug_energy_cap_pressed() -> void:
	if run != null:
		run.storage_rows += 1
		run.energy_changed.emit(run.energy)

## Sichtbarkeit der Spiel-UI nach Spielzustand (false während Shop/GameOver).
func _set_gameplay_ui_visible(is_visible: bool) -> void:
	gameplay_ui_state_visible = is_visible
	_update_gameplay_ui_visibility()

func _on_camera_mode_changed(new_mode: CameraRig.Mode) -> void:
	is_pit_focused = new_mode == CameraRig.Mode.PIT
	# Wer aus der GLAS-ANSICHT wegfährt, hat abgebrochen gemeint: der Vorrat steigt
	# unverändert wieder herauf - und die gemerkte Station wird VERGESSEN, sonst
	# risse der Rückflug eine schon laufende Fahrt zurück. Das gilt seit dem
	# 2026-09-11 für BEIDE Wege hinein, denn beide rahmen eng; der eigene enge
	# Rahmen meldet keinen Wechsel und kommt hier gar nicht an.
	if _deck_glass and not _exchange_forced():
		_deck_glass_home = {}
		_close_deck_glass()
	# Wer aus der INSPEKTION wegzoomt, hat sie zugeklappt gemeint - das Zuhause wird
	# VERGESSEN, der Spieler ist schon unterwegs. Der eigene Fokus-Rahmen meldet
	# keinen Wechsel und kommt hier gar nicht an. Die ZIELWAHL überlebt den Wechsel:
	# das Podest gehört seit der Bühnen-Straße dem Fenster, nicht der Station.
	_die_focus_home = {}
	_sync_screen_reflection()
	# Wer mit offenem Lexikon wegfährt, hat es zugeklappt gemeint: hart zu, ohne
	# Rückflug (der Spieler ist schon unterwegs). Hart und VOR der Laden-Logik
	# unten, damit die Seitenregel einen verdrängten Laden JETZT zurückholt und
	# die Grubenfahrt ihn noch als offen sieht.
	if lexikon_view != null and lexikon_view.visible \
			and new_mode != CameraRig.Mode.HUB and new_mode != CameraRig.Mode.TITLE:
		lexikon_view.visible = false
	# Wer aus dem Laden in die Grube fährt, hat "Fertig" gemeint: der Laden macht
	# zu und die neue Runde steht - sonst säße der Spieler vor gesperrten Knöpfen.
	# Synchron, damit Nachschub-Tray und Vertragsauslage unten dieselbe Fahrt noch
	# erwischen.
	if is_pit_focused and phase == Phase.SHOP and charm_shop != null:
		charm_shop.close()
	# Beim ERSTEN Grubenzoom einer Runde materialisiert das Nachschub-Tray - aber
	# erst nach der Unterschrift: vor dem Deal fährt nichts auf.
	if is_pit_focused and not queue_activated and not route_pending and _is_playing():
		_activate_queue()
	# ...und dort wartet auch die Deal-Wahl: der Spieler nimmt die Runde auf.
	if is_pit_focused and route_pending and phase == Phase.IDLE and not _route_choice_open():
		_open_route_choice()
	# Der Zielwürfel gehört auf die Bühne, solange der Spieler an der Werkstatt steht:
	# das VERLASSEN bringt ihn an seinen Pool-Sitz zurück - derselbe Weg rückwärts.
	_sync_bench_migration()
	_update_gameplay_ui_visibility()

## Aktiviert das Nachschub-Tray dieser Runde (einmalig): die nächsten Würfel
## wandern aus dem Dice-Tray hierher.
func _activate_queue() -> void:
	queue_activated = true
	_refresh_deck_trays()

## Der Hand-Hinweistext ist nur in der fokussierten Grubensicht sichtbar;
## die Display-Buttons steuern sich selbst (_sync_screen_action_buttons).
func _update_gameplay_ui_visibility() -> void:
	var show_ui := gameplay_ui_state_visible and is_pit_focused
	hand_label.visible = show_ui

# --- Reaktionen auf Laden und Werkbank --------------------------------------
# Käufe und Setzungen mutieren den GameRun direkt; die Anzeigen folgen über die
# Run-Signale. Hier nur Reaktionen, die echte Szenen-Arbeit brauchen.

## Ein Pool-Würfel hat sich geändert (Kauf, Paket, Gravur, Nehmen-Effekt,
## Testmodus): alle Anzeigen, die eine Würfel-Instanz zeigen, ziehen nach. Die
## Instanzen werden nie getauscht (GameRun.become), also reicht Neuzeichnen.
func _on_pool_changed() -> void:
	# Vor dem Zurren IST der Stapel der Pool: ein Anordnen (swap_pool) muss
	# darum sofort in den Trays stehen. Danach ist er gemischt und unantastbar -
	# außer im Laden, wo die Runde vorbei ist und schlicht alles im Tray liegt.
	if not round_committed and next_draw_index == 0:
		_load_round_blocks()
		_refresh_dice_trays()
	elif phase == Phase.SHOP:
		_refresh_dice_trays()
	pool_tray_view.refresh_faces()
	queue_tray_view.refresh_faces()
	dice.refresh_faces()  # die liegenden Grubenwürfel zeigen sonst alte Augen
	_refresh_bench_stage_faces()  # die Bühne hält eine geteilte Instanz
	_sync_transform_previews()  # refresh_faces malte gerade den rohen Wert zurück
	if _deck_glass:
		_show_deck_glass_window()  # das Raster auf dem Glas folgt der Buchung

## Shop geschlossen. Beim ERSTEN Mal beginnt damit die nächste Runde; ein
## Wieder-Eintritt (Hub-Knopf) macht beim Schließen nur die Anzeige zu. Nur der
## "Fertig"-Knopf fährt zurück in die Übersicht (dort ist das Wettannahme-Fenster
## im Blick); wer den Laden per Grubenzoom verlässt, ist schon unterwegs und
## bleibt es.
func _on_shop_closed() -> void:
	# Zwei Modi: das ERSTE Schließen eines Besuchs zieht die Runde weiter, ein
	# Wieder-Eintritt macht nur die Anzeige zu. Sonst rückte jeder Blick in den
	# Laden die Runde eine Stelle vor.
	var reopened := shop_reopened
	shop_reopened = false
	phase = Phase.IDLE
	# Die Anzeige kehrt über die Bucht zurück; die Ware bleibt wortlos unten stehen.
	_sync_vitrine_curtain()
	if reopened:
		_set_gameplay_ui_visible(true)
		_sync_editing_lock()
		_refresh_dice_trays()
		_sync_shop_reopen_button()
		if camera_rig.mode == CameraRig.Mode.HUB:
			camera_rig.zoom_out()
		return
	run.advance_round()  # würfelt zugleich die Auslage der neuen Runde
	_set_gameplay_ui_visible(true)
	# Der Deal der neuen Runde wartet in der Grube - ihr Lockruf ruft „DEAL WÄHLEN“.
	if camera_rig.mode == CameraRig.Mode.HUB:
		camera_rig.zoom_out()
	_start_new_round()
	_sfx(&"round_start")
	# Erst NACH dem Rundenstart (der die Sperren zurücksetzt): ab hier steht der
	# Knopf, bis die Runde festgezurrt ist.
	shop_reopen_allowed = true
	_sync_shop_reopen_button()

## Der Laden macht noch einmal auf - dieselbe Auslage, kein neuer Wurf, kein
## zweites Freispiel und keine neue Wettannahme (die gehören dem Besuch).
func _on_shop_reopen_requested() -> void:
	if run == null or not shop_reopen_allowed or phase != Phase.IDLE or charm_shop == null:
		return
	shop_reopened = true
	phase = Phase.SHOP
	_sync_editing_lock()
	_set_gameplay_ui_visible(false)
	_return_dice_to_pool_tray()
	_sync_shop_reopen_button()
	if camera_rig.mode != CameraRig.Mode.HUB:
		camera_rig.zoom_to(CameraRig.Mode.HUB)
	charm_shop.reopen()
	_sync_shop_vitrine(true)

## Zeigt den Laden-Knopf genau im Vorlauf der Runde (Laden zu, noch nichts
## unterschrieben) - sonst nie.
func _sync_shop_reopen_button() -> void:
	if table_screen != null and table_screen.hub != null:
		table_screen.hub.set_shop_reopen_visible(shop_reopen_allowed and phase == Phase.IDLE)

## Öffnet das Lexikon auf entry_id ("" = Index) und merkt sich die Herkunft:
## Schließen fliegt dorthin zurück. Kamera und Seite starten im selben Frame,
## nicht awaited - das Muster des Laden-Wieder-Eintritts. Die Seitenregel
## verdrängt einen offenen Laden und holt ihn beim Schließen zurück (LIFO);
## ShopController.closed feuert dabei nie, die Runde rückt also nicht vor.
func open_lexikon(entry_id := "") -> void:
	if lexikon_view == null or table_screen == null or table_screen.hub == null:
		return
	var fresh := not lexikon_view.visible
	if fresh:
		lexikon_prev_mode = camera_rig.mode
		table_screen.hub.fade_page_in(lexikon_view)
	if entry_id.is_empty():
		lexikon_view.show_index()
	elif fresh:
		# Schlüsselwort-Klick von außen: ein Rechtsklick führt zurück ins Spiel.
		lexikon_view.open_landing(entry_id)
	else:
		lexikon_view.open_entry(entry_id)
	if camera_rig.mode != CameraRig.Mode.HUB:
		camera_rig.zoom_to(CameraRig.Mode.HUB)

## Klappt das Lexikon zu und fliegt zur Herkunft zurück - aber nur, wenn die
## Kamera wirklich noch am Hub steht (die Regel von _on_shop_closed: eine
## laufende Fahrt wird nie zurückgerissen).
func _close_lexikon() -> void:
	if lexikon_view == null or not lexikon_view.visible:
		return
	table_screen.hub.fade_page_out(lexikon_view)  # LIFO holt ggf. den Laden zurück
	if camera_rig.mode == CameraRig.Mode.HUB and lexikon_prev_mode != CameraRig.Mode.HUB:
		if lexikon_prev_mode == CameraRig.Mode.OVERVIEW:
			camera_rig.zoom_out()
		else:
			camera_rig.zoom_to(lexikon_prev_mode)

## Spielende auf dem Display: die Ende-Karte des Titel-HUDs übernimmt die
## Hub-Fläche, die Kamera fährt in die Nahsicht. Ohne Display bleibt das
## 2D-Panel als Rückfall.
func _show_game_over(total: int) -> void:
	_set_gameplay_ui_visible(false)
	_sfx(&"game_over")
	if title_view == null:
		game_over_label.text = "Blind verfehlt: %d / %d Punkte.\nSpiel vorbei – klicke 'Neues Spiel' zum Neustart." % [total, run.effective_goal()]
		game_over_panel.visible = true
		return
	title_view.show_game_over(total, run.effective_goal(), run.round_number)
	table_screen.hub.fade_page_in(title_view)
	camera_rig.show_title()

func _refresh_ui() -> void:
	if log_open:
		return  # der gestellte Tisch gehört der Chronik
	_refresh_round_hud()
	_sync_transform_previews()
	_sync_part_states()

	if not has_rolled_current_hand:
		# Nur transiente Meldungen (Farkle/Anker o.Ä.), sonst leer.
		hand_label.text = hand_note
		_refresh_combos("")
		if phase != Phase.SCORING:
			table_screen.update_pit_score(0, 0)
	else:
		# Die Dauerzahlen über der Grube zeigen die Kombination der gewerteten
		# Würfel (mit Vollzähler die ganze Grube) und springen beim Um-/Abwählen
		# sofort mit; keine gewerteten = keine Hand (0 / 0).
		hand_label.text = ""
		var slots := _hand_slots()
		if slots.is_empty():
			_refresh_combos("")
			if phase != Phase.SCORING:
				table_screen.update_pit_score(0, 0)
		else:
			var all_materials := _rolled_materials()
			var sel_values: Array[int] = []
			var sel_materials: Array[String] = []
			for s in slots:
				sel_values.append(dice.values[s])
				sel_materials.append(all_materials[s])
			var hand := DiceScoring.best_hand(sel_values, run.charm_ids(), hands_taken_this_round == 0, sel_materials, run.scoring_parts(), _score_ctx_for_slots(slots))
			_refresh_combos(hand["key"])
			if phase != Phase.SCORING:
				var chip_values := ComboPartEffects.display_values(run.scoring_parts(), hand["key"])
				if hand["key"] == DiceScoring.NO_HAND:
					chip_values = Vector2i.ZERO
				table_screen.update_pit_score(chip_values.x, chip_values.y)
	_sync_combo_options()

## Verwandlungs-Charms (Glückszigaretten & Co.) am liegenden Würfel sichtbar
## machen: die obere Seite zeigt den WIRKSAMEN Wert in Grün - dieselbe Grammatik
## wie die Gravur-Vorschau an der Werkbank ("grün = steht nicht in der Def").
## Rein Anzeige; gewertet wird der verwandelte Wert ohnehin schon.
## Während des Zählens schweigt die Vorschau: dort führt der Wertwandel
## zwischen den Aktivierungen die Anzeige (siehe _play_die_pulse).
func _sync_transform_previews() -> void:
	if dice == null or run == null or phase == Phase.SCORING or log_open:
		return  # im Rückblick führen die aufgezeichneten laufenden Werte
	var ids := run.charm_ids()
	var sets := _effective_essence_sets()
	var overrides := {}
	for i in dice.count():
		if not dice.roots[i].visible or not dice.settled[i] or dice.face_indices[i] < 0:
			continue
		# Verwandlung UND Essenz-Linse (Wasserstoff verdoppelt) - was die Wertung
		# sieht, steht auch auf dem Würfel.
		var effective := DiceScoring.shown_value(dice.values[i], ids, EssenceEffects.set_at(sets, i))
		if effective != dice.values[i]:
			overrides[i] = effective
	dice.set_value_overrides(overrides)

## Statische Teile der Runden-Anzeige; der Punktestand läuft separat animiert
## über _animate_points_to. Harmlos bei Mehrfachaufruf ohne Änderung.
func _refresh_round_hud() -> void:
	_sync_goal_bar(displayed_points)
	_refresh_hub_info()

## Zählt den Punktestand sichtbar zu target hoch (Balatro-artig) statt zu
## springen; animate=false für den harten Rundenreset auf 0.
func _animate_points_to(target: int, animate: bool = true) -> void:
	if points_tween:
		points_tween.kill()
	if not animate:
		_set_displayed_points(target)
		return
	points_tween = create_tween()
	points_tween.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	points_tween.tween_method(_set_displayed_points, displayed_points, target, 0.6)

func _set_displayed_points(value: int) -> void:
	displayed_points = value
	_sync_goal_bar(value)

## Übergibt den Balken den Überladungs-Fortschritt bei points (Stufe, Punkte in
## der Stufe, Stufengröße, gefüllte Stufen).
func _sync_goal_bar(points: int) -> void:
	if log_open:
		return  # der Balken zeigt den aufgezeichneten Stand
	var p := run.stage_progress(points)
	table_screen.set_goal_progress(p["into_stage"], p["stage_size"], p["stage"], p["cleared"])
	table_screen.hub.set_round_progress(points)

#region Rückblick

## Der Anzeige-Block eines Moments: alles, was der Tisch zeigt, als reine Zahlen
## und Kopien. KEIN GameRun-Abzug - der Erinnerungs-Modus schreibt nie in den
## Lauf zurück, er malt nur die Anzeigen.
func _log_display_state() -> Dictionary:
	var queue_size := _queue_display_capacity()
	var pool_start := next_draw_index + _queue_display_capacity()
	return {
		"money": run.money,
		"energy": run.energy,
		"energy_cap": run.energy_cap(),
		"hand_total": hand_total,
		"round_number": run.round_number,
		"goal": run.stage_progress(hand_total).duplicate(),
		"combo_parts": ComboPart.copy_layout(run.scoring_parts()),
		"sockets": _log_socket_state(),
		"throttled": run.throttled_combos.duplicate(),
		"spotlight": run.spotlight_combo,
		"deal_sides": run.active_deal_sides().duplicate(true),
		"queue_defs": RoundLog.copy_defs(round_pool_kinds.slice(next_draw_index, next_draw_index + queue_size)),
		"pool_defs": RoundLog.copy_defs(round_pool_kinds.slice(pool_start, round_pool_kinds.size())),
		"discard_defs": RoundLog.copy_defs(discarded_this_round),
		"discard_faces": discarded_faces_this_round.duplicate(),
	}

## Die Steckplätze, wie der Chip sie zeigt: volle Belegung samt Hitzestau.
func _log_socket_state() -> Dictionary:
	var layout := {}
	var dimmed := {}
	for key: String in DiceScoring.HAND_PRIORITY:
		var parts := run.parts_of(key)
		var off: Array = []
		for part in parts:
			off.append(run.is_part_disabled(part))
		layout[key] = parts
		dimmed[key] = off
	return {"layout": ComboPart.copy_layout(layout), "dimmed": dimmed}

## Die liegende Grube als Chronik-Zeilen. Aufgezeichnet wird die SEITE, nicht nur
## der Wert: Material und Rune hängen an ihr, und ein Wert kann auf
## mehreren Seiten stehen.
func _log_pit_state() -> Array[Dictionary]:
	var pit: Array[Dictionary] = []
	for i in dice.count():
		pit.append(RoundLog.pit_slot_record(dice.slot_defs[i], dice.face_indices[i],
			dice.values[i], dice.roots[i].visible, dice.selected[i]))
	return pit

func _log_entry_base(kind: String, label: String) -> Dictionary:
	return {
		"kind": kind,
		"hand_index": hands_taken_this_round,
		"label": label,
		"state": _log_display_state(),
		"pit": _log_pit_state(),
		"player_order": player_order.duplicate(),
	}

## Ein gefallener Wurf. Ein verziehener Fumble (Anker, Löschgas, Schornsteinfeger,
## Ankerklausel, Flickenteppich) ist auch einer - seine Notiz steht in der Zeile.
func _log_record_throw() -> void:
	if run == null:
		return
	var entry := _log_entry_base(RoundLog.ENTRY_THROW, "")
	entry["label"] = "Wurf: %s" % RoundLog.values_label(entry["pit"])
	if not hand_note.is_empty():
		entry["label"] += " — %s" % hand_note
	round_log.add_entry(entry)

## Der Zug, aufgezeichnet VOR jeder Buchung: die Schrittliste kommt aus der
## fertigen (schon auf echte Slots geremappten) Zerlegung, die Dock-Plätze der
## Charms reisen mit - der Erinnerungs-Modus fragt den Lauf nie nach ihnen.
func _log_begin_take(breakdown: Dictionary, key: String, ids: Array[String]) -> void:
	if run == null:
		return
	var entry := _log_entry_base(RoundLog.ENTRY_TAKE,
		"Zug: %s — %d Punkte" % [DiceScoring.label_for(key), int(breakdown["total"])])
	entry["breakdown"] = breakdown.duplicate(true)
	entry["steps"] = RoundLog.flatten(entry["breakdown"], ids)
	entry["charm_ids"] = ids.duplicate()
	entry["charm_slots"] = run.charm_slots().duplicate()
	entry["post_state"] = entry["state"].duplicate(true)
	round_log.add_entry(entry)

## Der Stand NACH den Buchungen des Zuges - der Ergebnis-Schritt zeigt ihn.
func _log_finish_entry() -> void:
	if run == null or round_log.is_empty():
		return
	round_log.entries[round_log.entries.size() - 1]["post_state"] = _log_display_state()

func _log_record_farkle() -> void:
	if run == null:
		return
	var entry := _log_entry_base(RoundLog.ENTRY_FARKLE, "")
	entry["label"] = "Fumble: %s" % RoundLog.values_label(entry["pit"])
	entry["post_state"] = entry["state"].duplicate(true)
	round_log.add_entry(entry)

## Der Rückblick steht nur ZWISCHEN zwei Händen offen: die Grube ist leer, es
## gibt keine liegende Auswahl und keinen halben Zug, der zurückgestellt werden
## müsste. Eine unterschriftsreife Runde gehört den Vertragskarten.
func _log_can_open() -> bool:
	return run != null and phase == Phase.IDLE and not has_rolled_current_hand \
		and not route_pending and not round_log.is_empty()

func _on_log_button_pressed() -> void:
	if log_open:
		_close_round_log()
	elif _log_can_open():
		_open_round_log()

## Liste auf dem Grubenboden, Leiste auf dem Marken-Streifen am oberen Rand.
func _place_log_view() -> void:
	if log_view == null or table_screen == null or table_screen.pit_window == null:
		return
	var pit := Rect2(table_screen.pit_window.position, table_screen.pit_window.size)
	var inset := pit.size.x * PIT_FLOOR_INSET
	log_view.set_list_rect(Rect2(pit.position + Vector2(inset, inset),
		pit.size - Vector2(inset, inset) * 2.0))
	# Die Schritt-Leiste steht am oberen Grubenrand über die ganze Breite - der
	# Streifen der Deal-Marken sitzt links der Mitte und wäre viel zu schmal.
	log_view.set_bar_rect(Rect2(pit.position + Vector2(inset, inset),
		Vector2(pit.size.x - inset * 2.0, pit.size.y * LOG_BAR_HEIGHT)))

func _log_entry_rows() -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	for entry in round_log.entries:
		rows.append({
			"label": String(entry.get("label", "")),
			"hand_index": int(entry.get("hand_index", 0)),
			"kind": String(entry.get("kind", "")),
		})
	return rows

func _open_round_log() -> void:
	if log_open or not _log_can_open():
		return
	_log_snapshot_live_pit()
	log_open = true  # ab hier schweigen die Anzeigen-Schreiber je Frame
	log_cursor = Vector2i(-1, 0)
	_log_posed_entry = -1
	if table_screen != null:
		table_screen.set_memory_veil(true)
		table_screen.move_child(log_view, table_screen.get_child_count() - 1)  # über den Schleier
	_place_log_view()
	log_view.open(_log_entry_rows())

## Spiegel der lebenden Grube. Die Defs reisen als REFERENZ mit - die Grube muss
## nach dem Rückblick wieder auf dieselben Instanzen zeigen wie der Pool.
func _log_snapshot_live_pit() -> void:
	var slots: Array[Dictionary] = []
	for i in dice.count():
		slots.append({
			"def": dice.slot_defs[i],
			"transform": dice.bodies[i].global_transform,
			"freeze": dice.bodies[i].freeze,
			"visible": dice.roots[i].visible,
			"selected": dice.selected[i],
			"value": dice.values[i],
			"face_index": dice.face_indices[i],
			"settled": dice.settled[i],
		})
	_log_pit_mirror = {
		"slots": slots,
		"player_order": player_order.duplicate(),
		"overrides": dice.value_overrides.duplicate(),
	}

func _on_log_entry_selected(index: int) -> void:
	if not log_open or index < 0 or index >= round_log.entries.size():
		return
	log_cursor = Vector2i(index, 0)
	log_view.set_compact(true)
	_log_render_cursor()

## Ein Schritt vor oder zurück - auch über Eintragsgrenzen hinweg.
func _log_step(delta: int) -> void:
	if not log_open or log_cursor.x < 0:
		return
	var next := round_log.advance(log_cursor, delta)
	if next == log_cursor:
		return
	log_cursor = next
	_log_render_cursor()

## Malt den Stand des Cursors. Idempotent: jeder Schritt trägt seine
## After-Stände selbst, es wird nie inkrementell animiert - nur so kann der
## Cursor auch rückwärts springen.
func _log_render_cursor() -> void:
	var entry := round_log.entry_at(log_cursor.x)
	if entry.is_empty():
		return
	var steps: Array = entry.get("steps", [])
	var step: Dictionary = steps[log_cursor.y - 1] if log_cursor.y > 0 and log_cursor.y <= steps.size() else {}
	var kind := String(step.get("kind", RoundLog.STEP_POSE))
	var is_result := kind == RoundLog.STEP_RESULT
	_log_apply_display(entry["post_state"] if is_result and entry.has("post_state") else entry["state"])

	var entry_changed := _log_posed_entry != log_cursor.x
	if entry_changed:
		_log_pose_pit(entry)
		_log_posed_entry = log_cursor.x

	if step.is_empty():
		table_screen.update_pit_score(0, 0)
		table_screen.clear_pit_die()
		log_view.set_cursor(log_cursor.x, log_cursor.y, round_log.step_count(log_cursor.x),
			String(entry.get("label", "")))
		return

	_log_apply_overrides(step.get("overrides", {}))
	if int(step.get("total_after", RoundLog.NO_TOTAL)) != RoundLog.NO_TOTAL:
		table_screen.update_pit_total(int(step["total_after"]), false)
	else:
		table_screen.update_pit_score(int(step.get("base_after", 0)), float(step.get("mult_after", 1.0)))
	_log_play_step_effects(entry, step, kind)
	log_view.set_cursor(log_cursor.x, log_cursor.y, round_log.step_count(log_cursor.x),
		String(step.get("label", "")))

## Die einmaligen Effekte eines Schritts: der Würfel blitzt, ein Krit wirft seine
## Zahl, das Glied zeigt sein Netz, die Charm-Pads schlagen an. Die Dock-Plätze
## kommen aus dem EINTRAG - der Rückblick fragt den Lauf nie nach ihnen.
func _log_play_step_effects(entry: Dictionary, step: Dictionary, kind: String) -> void:
	var slot := int(step.get("flash_slot", -1))
	if slot >= 0:
		_flash_scoring_die(slot)
	var net: Dictionary = step.get("net", {})
	if not net.is_empty():
		var pit: Array = entry.get("pit", [])
		var net_slot := int(net.get("slot", -1))
		if net_slot >= 0 and net_slot < pit.size():
			_show_pit_net(pit[net_slot]["def"], int(net.get("face", 0)))
	else:
		table_screen.clear_pit_die()
	var slots: Array = entry.get("charm_slots", [])
	for index: int in step.get("charm_indices", []):
		if index >= 0 and index < slots.size():
			_log_flash_charm(int(slots[index]))
	var part_key := String(step.get("part_key", ""))
	var part_slots: Array = step.get("part_slots", [])
	for part_slot: int in part_slots:
		_flash_part_socket(part_key, part_slot,
			PART_CRIT_FLASH if kind == RoundLog.STEP_CRIT else 1.0)
	for socket: Dictionary in step.get("part_foreign", []):
		_flash_part_socket(String(socket["key"]), int(socket["slot"]))
	if kind == RoundLog.STEP_CRIT and slot < 0 and not part_slots.is_empty():
		table_screen.spawn_gain_number(_part_socket_px(part_key, int(part_slots[0])),
			ScoreBreakdown.format_mult(float(step.get("crit_x", 1.0))), TableScreen.CRIT_COLOR, 1.2)
	if kind == RoundLog.STEP_CRIT and slot >= 0 and slot < dice.count():
		table_screen.spawn_gain_number(
			table_screen.world_to_pixel(dice.bodies[slot].global_position),
			ScoreBreakdown.format_mult(float(step.get("crit_x", 1.0))), TableScreen.CRIT_COLOR, 1.2)

## Charm-Pad und Blende blitzen an einem AUFGEZEICHNETEN Dock-Platz.
func _log_flash_charm(slot: int) -> void:
	if slot < 0:
		return
	if charm_row != null:
		charm_row.flash_charm(slot)

## Die laufenden Werte auf den Würfeln: ungetönt wie in der Zeremonie, denn die
## Änderung war dauerhaft. Trifft der Wert die Seite der Def, verschwindet sie.
func _log_apply_overrides(values: Dictionary) -> void:
	var overrides: Dictionary = {}
	for slot: int in values:
		if slot < 0 or slot >= dice.count() or slot >= dice.face_indices.size():
			continue
		var face := dice.face_indices[slot]
		if face < 0 or face >= dice.slot_defs[slot].faces.size():
			continue
		if int(values[slot]) != dice.slot_defs[slot].faces[face]:
			overrides[slot] = int(values[slot])
	dice.set_value_overrides(overrides, false)

## Der ganze Tisch auf den Stand eines Moments - reine Anzeige, kein Signal.
func _log_apply_display(state: Dictionary) -> void:
	if state.is_empty():
		return
	if chip_tray != null:
		chip_tray.seat_hard(ChipTrayView.belegung(int(state.get("money", 0))))
		_sync_tray_head(int(state.get("money", 0)))
	if energy_bank != null:
		energy_bank.set_energy(int(state.get("energy", 0)), int(state.get("energy_cap", 0)))
	if table_screen != null and table_screen.hub != null:
		table_screen.hub.set_run_info(int(state.get("round_number", 1)), int(state.get("money", 0)), _round_note())
		table_screen.hub.set_energy_display(int(state.get("energy", 0)), int(state.get("energy_cap", 0)))
		var sides: Array[Dictionary] = []
		sides.assign(state.get("deal_sides", []))
		table_screen.hub.set_deal_tokens(sides)
	var goal: Dictionary = state.get("goal", {})
	if table_screen != null and not goal.is_empty():
		table_screen.set_goal_progress(int(goal["into_stage"]), int(goal["stage_size"]),
			int(goal["stage"]), int(goal["cleared"]))
	var parts: Dictionary = state.get("combo_parts", {})
	for key: String in combo_labels:
		var row: ComboCellView = combo_labels[key]
		var values := ComboPartEffects.display_values(parts, key)
		row.set_score(values.x, values.y, ComboPartEffects.display_values({}, key))
		_sync_combo_chip(key)
	var sockets: Dictionary = state.get("sockets", {})
	var layout: Dictionary = sockets.get("layout", {})
	var dimmed: Dictionary = sockets.get("dimmed", {})
	for key: String in combo_chips:
		if layout.has(key):
			combo_chips[key].set_sockets(layout[key], dimmed.get(key, []))
	var throttled: Array[String] = []
	throttled.assign(state.get("throttled", []))
	_set_throttled_combos(throttled)
	_set_spotlight_combo(String(state.get("spotlight", "")))
	_log_fill_trays(state)

func _log_fill_trays(state: Dictionary) -> void:
	var queue_defs: Array[DieDefinition] = []
	queue_defs.assign(state.get("queue_defs", []))
	var pool_defs: Array[DieDefinition] = []
	pool_defs.assign(state.get("pool_defs", []))
	queue_tray_view.ensure_capacity(_queue_capacity())
	queue_tray_view.fill(queue_defs)
	# Der geparkte Träger trägt seinen SITZ-PLAN, keine Aufreihung: ein Rückblick
	# malt dort nichts um, sonst spränge der Vorrat mitten in der Runde.
	if _pool_standing:
		pool_tray_view.fill(pool_defs)

## Stellt die Grube eines Eintrags: aufgezeichnete Defs in die Slots, jede Seite
## nach oben gekippt, dann die Reihe wie nach dem Aufreihen - hart gesetzt, denn
## ein Sprung zurück darf nicht erst hinterhertweenen.
func _log_pose_pit(entry: Dictionary) -> void:
	_cancel_lineup()
	var pit: Array = entry.get("pit", [])
	var defs: Array[DieDefinition] = []
	for slot: Dictionary in pit:
		defs.append(slot["def"])
	dice.set_slot_defs(defs)
	dice.clear_value_overrides()
	var order: Array = entry.get("player_order", [])
	var row: Array[int] = []
	for index: int in order:
		if index >= 0 and index < pit.size() and bool(pit[index].get("visible", false)):
			row.append(index)
	for i in pit.size():
		if bool(pit[i].get("visible", false)) and not row.has(i):
			row.append(i)
	for i in dice.count():
		var shown := i < pit.size() and bool(pit[i].get("visible", false))
		dice.roots[i].visible = shown
		dice.set_selected(i, shown and bool(pit[i].get("selected", false)))
		if not shown:
			continue
		dice.bodies[i].freeze = true
		dice.tip_to_face(i, int(pit[i].get("face_index", 0)))
	dice.note_pit_changed()  # auch die gestellte Erinnerung füllt die Grube
	var rest_y := DicePit.FLOOR_TOP + DiceTrayView.DIE_SCALE * DieBuilder.HALF_EXTENT
	var span := SCORE_ROW_SPACING * float(maxi(row.size() - 1, 0))
	for k in row.size():
		var body := dice.bodies[row[k]]
		body.global_transform = Transform3D(_readable_upright_basis(body.global_basis),
			Vector3(DicePit.PIT_CENTER.x + SCORE_ROW_X, rest_y,
				DicePit.PIT_CENTER.z - span * 0.5 + SCORE_ROW_SPACING * float(k)))
	player_order = row.duplicate()

## Zurück in die Gegenwart: erst schweigt der Erinnerungs-Modus, dann bekommt der
## Tisch seine echten Anzeigen zurück - die Grube wieder mit den POOL-Instanzen,
## nicht mit den Kopien der Chronik.
func _close_round_log() -> void:
	if not log_open:
		return
	log_open = false
	if log_view != null:
		log_view.close()
	if table_screen != null:
		table_screen.set_memory_veil(false)
		table_screen.clear_pit_die()
	dice.clear_value_overrides()
	_log_restore_pit()
	_log_posed_entry = -1
	log_cursor = Vector2i(-1, 0)
	_log_pit_mirror = {}
	if run == null:
		return
	if chip_tray != null:
		chip_tray.seat_hard(ChipTrayView.belegung(run.money))
		_sync_tray_head(run.money)
	_refresh_hub_info()
	if table_screen != null and table_screen.hub != null:
		table_screen.hub.set_energy_display(run.energy, run.energy_cap())
	_sync_capacitor()
	for key: String in combo_labels:
		_refresh_combo_display(key)
	_set_throttled_combos(run.throttled_combos)
	_set_spotlight_combo(run.spotlight_combo)
	_refresh_deck_trays()
	if table_screen != null:
		table_screen.reset_pit_score()
	_refresh_ui()

func _log_restore_pit() -> void:
	var slots: Array = _log_pit_mirror.get("slots", [])
	if slots.is_empty():
		return
	var defs: Array[DieDefinition] = []
	for slot: Dictionary in slots:
		defs.append(slot["def"])  # die LEBENDEN Instanzen, nie die Kopien
	dice.set_slot_defs(defs)
	for i in mini(dice.count(), slots.size()):
		var slot: Dictionary = slots[i]
		dice.roots[i].visible = bool(slot["visible"])
		dice.set_selected(i, bool(slot["selected"]))
		dice.values[i] = int(slot["value"])
		dice.face_indices[i] = int(slot["face_index"])
		dice.settled[i] = bool(slot["settled"])
		dice.bodies[i].global_transform = slot["transform"]
		dice.bodies[i].freeze = bool(slot["freeze"])
	player_order.assign(_log_pit_mirror.get("player_order", []))
	dice.note_pit_changed()
	dice.refresh_faces()

#endregion

#region Die STECKPLAETZE
# Module auf den Kombinations-Chips: Anzeige, Hinweis, der modale EINBAU und
# das UMSTECKEN. Gebucht wird allein in GameRun; hier fahren nur Kamera und Körper.

## Rahmen-Saum des Einbaus (Cluster samt Kopfzeile).
const PART_INSTALL_FRAME_MARGIN := 1.1
const PART_EMPTY_TITLE := "Freier Steckplatz"
const PART_EMPTY_BODY := "Ein Modul aus Laden oder Schwarzmarkt passt hier hinein."
const PART_EMPTY_ACCENT := Color(0.62, 0.66, 0.74)
const PART_DISABLED_NOTE := "Für diese Runde stillgelegt (Hitzestau)."

## Der EINBAU: die gemerkte Lage davor und ob die Kamera schon gerahmt hat.
var _part_install_home: Dictionary = {}
var _part_install_framed := false
## Wohin der Rahmen die Kamera gestellt hat - fährt sie jemand anders weg, rahmt er neu.
var _part_install_frame_origin := Vector3.INF
## Das wartende Modul IN DER HAND: es schwebt über den Chips und folgt dem Zeiger.
var install_ghost: ComboPartBody = null
## Es fährt gerade in seinen Platz - bis es sitzt, bleibt die Kamera an den Chips.
var _install_seating := false
## Schwebehöhe der Hand über dem Deckel und über einem Platz, in Modul-Kanten.
const INSTALL_HOVER := 1.0
const INSTALL_SNAP := 0.4
## Nachzieh-Rate der Hand je Sekunde und ihr leichtes Wiegen.
const INSTALL_FOLLOW := 16.0
const INSTALL_BOB := 0.06
const INSTALL_BOB_SPEED := 2.4
## Der Einbau-Klick: über den Platz fahren, einrasten, kurz stehen lassen.
const INSTALL_SEAT_TIME := 0.14
const INSTALL_LINGER := 0.45
var _install_banner_part: ComboPart = null
var _install_banner_editable := false
var _install_banner_lost: ComboPart = null
var _install_banner_rect := Rect2()
## Der Chip, dessen Platz gerade gesäumt ist ("" = keiner).
var _part_hover_key := ""
## UMSTECKEN: der gegriffene Platz, sein Startpunkt und der Geist in der Hand.
var part_drag_key := ""
var part_drag_slot := -1
var part_drag_start := Vector2.ZERO
var part_dragging := false
var part_drag_ghost: ComboPartBody = null

## Schreibt die Belegung eines Chips aus GameRun auf seinen Deckel.
func _sync_combo_sockets(key: String) -> void:
	if run == null or not combo_chips.has(key) or log_open:
		return  # der Rückblick malt die aufgezeichnete Belegung
	var parts := run.parts_of(key).duplicate()
	var dimmed: Array = []
	for i in parts.size():
		var part: ComboPart = parts[i]
		# Ein Modul im Labor oder auf dem Heimflug liegt DORT: sein Fach steht leer.
		if part != null and (run.part_in_labor(part) or part == _labor_homing_part):
			parts[i] = null
		dimmed.append(parts[i] != null and run.is_part_disabled(parts[i]))
	combo_chips[key].set_sockets(parts, dimmed)
	_sync_part_state(key, hands_taken_this_round == 0)

## Was die Module am Körper zeigen und nur der Lauf weiß: erste Hand der Runde (Anlasser),
## was die Kopplung verdoppelt (ihr Feld leuchtet in der Farbe des ersten anderen Moduls).
func _sync_part_state(key: String, first_hand: bool) -> void:
	var copy: ComboPart = null
	for part in ComboPartEffects.chip(run.scoring_parts(), key):
		if part != null and part.id != ComboPart.COUPLING:
			copy = part
			break
	combo_chips[key].set_part_context({"first_hand": first_hand, "copy": copy})

func _sync_part_states() -> void:
	if run == null or log_open:
		return
	for key: String in combo_chips:
		_sync_part_state(key, hands_taken_this_round == 0)

## Welcher Chip-Platz unter dem Zeiger liegt ({key, slot}; slot -1 = der Chip).
func _part_pick_at(screen_pos: Vector2) -> Dictionary:
	return ComboChipView.pick_of(_ray_pick(screen_pos, ComboChipView.SOCKET_PICK_LAYER).get("collider"))

## Liegt keine Zeremonie? Nur dann darf der Einbau den Spieler holen.
func _part_install_calm() -> bool:
	if run == null or camera_rig == null or log_open:
		return false
	if phase != Phase.IDLE and phase != Phase.SHOP:
		return false
	return camera_rig.mode != CameraRig.Mode.TITLE

## DER EINBAU ist MODAL wie der ZWANG - gerechnet, kein Bit: ein Teil wartet,
## nichts läuft, und der Würfel geht vor. Ohne freien Platz außerhalb des
## Bearbeitungs-Fensters wartet das Teil, statt den Spieler festzuhalten.
func _part_install_forced() -> bool:
	if run == null or run.pending_parts.is_empty() or not _part_install_calm():
		return false
	if _exchange_forced() or _deck_glass or _pack_choice_modal():
		return false
	if not run.pending_dice.is_empty() and _pool_editable():
		return false
	return run.can_install_pending(not _dice_editing_locked())

## Je Bild: Kopfzeile, Glimmen der Plätze und der Rahmen kommen und gehen mit dem
## Zwang; nach dem letzten Teil fährt die Kamera an die gemerkte Lage zurück.
func _sync_part_install() -> void:
	var forced := _part_install_forced()
	var editable := not _dice_editing_locked()
	for key: String in combo_chips:
		combo_chips[key].set_socket_beckon(forced and not _install_seating,
			forced and editable and not _install_seating)
	_sync_module_bag(forced)
	if forced:
		var active := _install_active_part()
		_show_install_banner(active, editable, _install_loss_under_pointer(editable))
		if _part_install_framed and not camera_rig.is_animating \
				and camera_rig.anchor_origin != _part_install_frame_origin:
			# Jemand hat die Kamera weggefahren: dorthin kehrt sie nach dem Einbau
			# zurück, aber bis das Modul sitzt, gehört sie den Chips.
			_part_install_framed = false
		if _part_install_framed and not camera_rig.is_animating \
				and _part_install_frame_pit != _pit_install_mode():
			_frame_part_install(true)  # Wett-Modul fertig, die Paket-Module folgen (oder umgekehrt)
		if not _part_install_framed and _table_operable() and not camera_rig.die_focus \
				and grabbed_stage == null:
			_frame_part_install()
		if _pit_install_mode():
			_drop_install_ghost()
		else:
			_sync_install_ghost()
		return
	if not _install_seating:
		_drop_install_ghost()
	_hide_install_banner()
	if _install_seating or _module_bag != null or _bag_sinking != null:
		return  # das Modul rastet noch ein bzw. der Beutel sinkt - erst danach fährt die Kamera zurück
	if _part_install_framed:
		_part_install_framed = false
		camera_rig.set_tilt_locked(false)
		var home := _part_install_home
		_part_install_home = {}
		if camera_rig.mode != CameraRig.Mode.TITLE:
			camera_rig.restore_pose(home)

## Ein Modul aus einem Paket VERDRÄNGT: welches Modul ginge unter dem Zeiger verloren?
func _install_loss_under_pointer(editable: bool) -> ComboPart:
	var index := _install_active_index()
	if run == null or not run.install_loses_displaced(index) or camera_rig.is_animating:
		return null
	var pick := _part_pick_at(_install_pointer())
	if pick.is_empty() or not combo_chips.has(String(pick["key"])):
		return null
	var key := String(pick["key"])
	var slot := run.install_target(key, int(pick["slot"]), editable)
	return run.install_displaces(key, slot, index) if slot >= 0 else null

## Wo der Zeiger des Einbaus steht: beim Zug aus der Grube die letzte Geste, sonst die Maus.
func _install_pointer() -> Vector2:
	return _pit_pointer if _pit_press != null else get_viewport().get_mouse_position()

## Das Modul, das der nächste Tipp steckt: beim Paket das gezogene, gewählte oder erste
## in der Grube; sonst das erste Wett- bzw. verdrängte Modul.
func _install_active_part() -> ComboPart:
	var index := _install_active_index()
	return run.pending_parts[index] if index >= 0 else null

func _install_active_index() -> int:
	if run == null or run.pending_parts.is_empty():
		return -1
	if not _pit_install_mode():
		return maxi(_plain_install_index(), 0)
	for part in [_pit_press if _pit_dragging else null, _pit_selected]:
		if part != null and run.pending_parts.has(part):
			return run.pending_parts.find(part)
	return 0

func _show_install_banner(part: ComboPart, editable: bool, lost: ComboPart = null) -> void:
	if table_screen == null:
		return
	var keeps := _pit_keeps_shown()
	if part == _install_banner_part and editable == _install_banner_editable \
			and lost == _install_banner_lost and keeps == _install_banner_keeps \
			and table_screen.install_banner_text() != "":
		return
	_install_banner_part = part
	_install_banner_editable = editable
	_install_banner_lost = lost
	_install_banner_keeps = keeps
	var how := "Tipp auf einen Steckplatz - ein belegter tauscht." if editable \
		else "Tipp auf einen freien Steckplatz."
	if part.from_pack and lost != null:
		how = "Ersetzt %s - %s geht verloren." % [lost.display_name, lost.display_name]
	elif part.from_pack and run != null and run.free_socket_count() <= 0:
		how = "Kein Steckplatz frei: ein belegter wird ersetzt, das alte geht verloren. Zurück in den Beutel = verwerfen."
	elif part.from_pack:
		how = "Ziehen oder antippen, dann ein Steckplatz. Zurück in den Beutel = verwerfen."
	if part.from_pack and keeps >= 0:
		how = "Glückswürfel: noch %d einbauen. %s" % [keeps, how]
	_install_banner_rect = table_screen.show_install_banner(
		"Wohin mit %s?" % part.with_dative(), "%s\n%s" % [part.description, how], part.tint())

## Wie viele Paket-Module noch eingebaut werden dürfen - erst, wenn der Glückswürfel liegt
## (-1 = noch keine Zahl).
var _install_banner_keeps := -1

func _pit_keeps_shown() -> int:
	if run == null or luck_die_view == null or luck_die_view.rolling() \
			or not _module_bag_open or (luck_die_view.carrying() and _luck_at == LUCK_PIT):
		return -1
	return run.module_keeps

func _hide_install_banner() -> void:
	_install_banner_keeps = -1
	_install_banner_part = null
	_install_banner_lost = null
	_install_banner_rect = Rect2()
	if table_screen != null:
		table_screen.hide_install_banner()

## Ein TEMPORÄRER Rahmen wie der des Rasters: Cluster samt Kopfzeile, kein
## Moduswechsel; die Lage davor wird gemerkt.
func _frame_part_install(keep_home := false) -> void:
	if table_screen == null:
		return
	var rect := table_screen.cluster_rect.merge(table_screen.part_hint_lane())
	if _install_banner_rect.size.x > 0.0:
		rect = rect.merge(_install_banner_rect)
	var pit := _pit_install_mode()
	if pit:
		rect = rect.merge(_throw_pit_rect_px())
	var a := table_screen.pixel_to_world(rect.position)
	var b := table_screen.pixel_to_world(rect.end)
	var center := (a + b) * 0.5
	center.y = 0.0
	if not keep_home or _part_install_home.is_empty():
		_part_install_home = camera_rig.camera_pose()
	_part_install_framed = true
	_part_install_frame_pit = pit
	camera_rig.set_tilt_locked(true)
	camera_rig.frame_rect(center, Vector2(absf(b.z - a.z) * 0.5, absf(b.x - a.x) * 0.5),
		PIT_PART_FRAME_MARGIN if pit else PART_INSTALL_FRAME_MARGIN)
	_part_install_frame_origin = camera_rig.anchor_origin

## Je Bild: das wartende Modul schwebt über den Chips und folgt dem Zeiger; über
## einem Platz, der es nimmt, steht es genau über dessen Mund.
func _sync_install_ghost() -> void:
	if _install_seating or run == null or run.pending_parts.is_empty() or combo_chips.is_empty():
		return
	var part := _install_active_part()
	if install_ghost == null or not is_instance_valid(install_ghost) \
			or install_ghost.part != part:
		_drop_install_ghost()
		install_ghost = ComboPartBody.new()
		install_ghost.name = "InstallGhost"
		add_child(install_ghost)
		install_ghost.setup(part)
		install_ghost.global_rotation = Vector3.ZERO
		install_ghost.global_position = _install_hand_rest()
	var mouse := get_viewport().get_mouse_position()
	var side := ComboPartBody.SIDE
	var target := Vector3.INF
	var pick := _part_pick_at(mouse) if not camera_rig.is_animating else {}
	if not pick.is_empty() and combo_chips.has(String(pick["key"])):
		var key := String(pick["key"])
		var slot := run.install_target(key, int(pick["slot"]), not _dice_editing_locked())
		if slot >= 0:
			target = combo_chips[key].pin_world(slot) + Vector3.UP * side * INSTALL_SNAP
	if target == Vector3.INF:
		var hit: Variant = _mouse_on_plane(mouse, _install_hand_height())
		target = hit if hit != null else _install_hand_rest()
	target.y += sin(Time.get_ticks_msec() * 0.001 * INSTALL_BOB_SPEED) * INSTALL_BOB
	var share := 1.0 - exp(-INSTALL_FOLLOW * get_process_delta_time())
	install_ghost.global_position = install_ghost.global_position.lerp(target, share)

## Höhe der Hand: eine feste Schwebe über den Deckeln.
func _install_hand_height() -> float:
	var chip: ComboChipView = combo_chips.values()[0]
	return chip.pin_world(0).y + ComboPartBody.SIDE * INSTALL_HOVER

## Wo die Hand ohne Zeiger schwebt: über der Mitte des Clusters.
func _install_hand_rest() -> Vector3:
	var center := table_screen.pixel_to_world(table_screen.cluster_rect.get_center()) \
		if table_screen != null else Vector3.ZERO
	return Vector3(center.x, _install_hand_height(), center.z)

func _drop_install_ghost() -> void:
	if install_ghost != null and is_instance_valid(install_ghost):
		install_ghost.queue_free()
	install_ghost = null

## Der Klick: die Hand fährt über den Platz, das Modul rastet ein (play_plug) und
## sein Mund blitzt; erst danach gibt der Einbau die Kamera frei.
func _seat_install_ghost(key: String, slot: int, body: ComboPartBody = null,
		carry := false) -> void:
	var chip: ComboChipView = combo_chips.get(key)
	var ghost := body
	if ghost == null:
		ghost = install_ghost
		install_ghost = null
	if chip == null or ghost == null or not is_instance_valid(ghost):
		if chip != null:
			_sfx(&"part_install")
			chip.play_plug(slot)
		return
	_install_seating = true
	chip.set_socket_lifted(slot)
	var launched := run
	var start := chip.pin_world(slot) + Vector3.UP * ComboPartBody.SIDE * ComboChipView.PLUG_RISE
	var from := ghost.global_position
	# Aus der Grube ein Trage-Bogen, aus der Hand nur der kurze Griff.
	var peak := PIT_PART_CARRY_PEAK if carry else 0.0
	var tween := create_tween()  # nicht am Geist: der stirbt mitten im Klick
	tween.tween_method(func(t: float) -> void:
		if is_instance_valid(ghost):
			ghost.global_position = from.lerp(start, t) + Vector3.UP * peak * 4.0 * t * (1.0 - t),
		0.0, 1.0, PIT_PART_CARRY_TIME if carry else INSTALL_SEAT_TIME) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	tween.tween_callback(func() -> void:
		ghost.queue_free()
		if run != launched or not is_instance_valid(chip):
			_install_seating = false
			return
		chip.set_socket_lifted(-1)
		_sfx(&"part_install")
		chip.play_plug(slot))
	tween.tween_interval(ComboChipView.PLUG_TIME)
	tween.tween_callback(func() -> void:
		if is_instance_valid(chip):
			chip.flash_socket(slot, 1.6))
	tween.tween_interval(INSTALL_LINGER)
	tween.tween_callback(func() -> void:
		if run == launched:
			_install_seating = false)

## Solange der Einbau steht, gehört jede Geste ihm: nur der Tipp auf einen Platz
## oder Chip zählt, alles andere schweigt.
func _handle_part_install_input(event: InputEvent) -> void:
	if _pit_install_mode():
		_handle_pit_part_input(event)
		return
	var button := event as InputEventMouseButton
	if button == null or not button.pressed or button.button_index != MOUSE_BUTTON_LEFT:
		return
	if camera_rig.is_animating or _install_seating:
		return
	var pick := _part_pick_at(button.position)
	if not pick.is_empty():
		_install_part_at(String(pick["key"]), int(pick["slot"]))

## Steckt ein wartendes Teil (slot -1 = erster freier Platz des Chips); ohne part das
## aktive. Ein Paket-Modul fährt aus seiner Grube in den Platz.
func _install_part_at(key: String, slot: int, part: ComboPart = null, carry := true) -> bool:
	if run == null:
		return false
	var index := run.pending_parts.find(part) if part != null else _install_active_index()
	if index < 0:
		return false
	part = run.pending_parts[index]
	var target := run.install_target(key, slot, not _dice_editing_locked())
	if target < 0 or not run.install_pending_part_at(index, key, target):
		return false
	var body: ComboPartBody = _pit_part_bodies.get(part)
	_pit_part_bodies.erase(part)
	if _pit_selected == part:
		_pit_selected = null
	if body != null and not is_instance_valid(body):
		body = null
	if combo_chips.has(key):
		_seat_install_ghost(key, target, body, body != null and carry)
	elif body != null:
		body.queue_free()
	if not run.last_lapsed_parts.is_empty():
		_lapse_pit_parts(run.last_lapsed_parts)
	return true

## Der Wurf ist aufgebraucht: die übrigen Paket-Module schrumpfen in den Beutel (gebucht
## hat install_pending_part_at), danach zieht der Tisch ihn ein.
func _lapse_pit_parts(parts: Array[ComboPart]) -> void:
	_sfx(&"part_move", 0.0, 0.7)
	for part in parts:
		if _pit_selected == part:
			_pit_selected = null
		var body: ComboPartBody = _pit_part_bodies.get(part)
		_pit_part_bodies.erase(part)
		if body == null or not is_instance_valid(body):
			continue
		var mouth := body.global_position
		if _module_bag != null and is_instance_valid(_module_bag):
			mouth = _bag_mouth(_module_bag)
			_module_bag.flare()
		var gulp := body.create_tween().set_parallel(true)
		gulp.tween_property(body, "global_position", mouth, PIT_DISCARD_TIME) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		gulp.tween_property(body, "scale", Vector3.ONE * 0.05, PIT_DISCARD_TIME) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		gulp.chain().tween_callback(body.queue_free)

## Der EINE harte Aufräum-Pfad (Laufwechsel): kein Rahmen, keine Hand, kein Hinweis,
## kein Beutel und keine Grube - die Teile bleiben in pending_parts.
func _settle_part_install_hard() -> void:
	_part_install_framed = false
	_part_install_home = {}
	_install_seating = false
	_settle_module_bag_hard()
	_drop_install_ghost()
	_hide_install_banner()
	_drop_part_drag()
	if camera_rig != null:
		camera_rig.set_tilt_locked(false)
	if table_screen != null:
		table_screen.hide_part_hint()
	for key: String in combo_chips:
		combo_chips[key].set_socket_hover(-1)
		combo_chips[key].set_socket_beckon(false, false)
	_part_hover_key = ""

## Je Bild: der Platz unter dem Zeiger säumt sich und erklärt sich - aus JEDER
## Pose, in der der Chip zu sehen ist (Sichtbar heißt bedienbar gilt fürs Lesen).
func _sync_part_hover() -> void:
	if table_screen == null or camera_rig == null:
		return
	var pick := {}
	if _table_operable() and not camera_rig.die_focus and not _deck_glass and not log_open:
		pick = _part_pick_at(get_viewport().get_mouse_position())
	var key := String(pick.get("key", ""))
	var slot := int(pick.get("slot", -1))
	if _part_hover_key != "" and _part_hover_key != key and combo_chips.has(_part_hover_key):
		combo_chips[_part_hover_key].set_socket_hover(-1)
	_part_hover_key = key
	if key == "" or slot < 0 or not combo_chips.has(key):
		if combo_chips.has(key):
			combo_chips[key].set_socket_hover(-1)
		# Ein Paket-Modul in der Grube erklärt sich selbst.
		var lying: ComboPart = null
		if _module_bag_open and not _pit_dragging and _table_operable() and _pit_install_mode():
			lying = _pit_part_at(get_viewport().get_mouse_position())
		if lying != null:
			table_screen.show_part_hint(lying.display_name, lying.description, lying.tint())
			return
		table_screen.hide_part_hint()
		return
	var chip: ComboChipView = combo_chips[key]
	chip.set_socket_hover(slot)
	if part_dragging:
		table_screen.hide_part_hint()  # die Hand zeigt schon, was sie trägt
		return
	var part := chip.socket_part(slot)
	var title := PART_EMPTY_TITLE
	var body := PART_EMPTY_BODY
	var accent := PART_EMPTY_ACCENT
	if part != null:
		title = part.display_name
		body = part.description
		accent = part.tint()
		if chip.socket_dimmed(slot):
			body += "\n" + PART_DISABLED_NOTE
	table_screen.show_part_hint(title, body, accent)

## UMSTECKEN nur an der Kombinationen-Station und im Bearbeitungs-Fenster
## (benannte Ausnahme von "Sichtbar heißt bedienbar").
func _part_moves_live() -> bool:
	return run != null and not _dice_editing_locked() and camera_rig.takes_input() \
		and not camera_rig.free_camera and camera_rig.mode == CameraRig.Mode.COMBOS

func _try_start_part_drag(screen_pos: Vector2) -> bool:
	if not _part_moves_live():
		return false
	var pick := _part_pick_at(screen_pos)
	if pick.is_empty() or int(pick["slot"]) < 0:
		return false
	var key := String(pick["key"])
	if not combo_chips.has(key) or combo_chips[key].socket_part(int(pick["slot"])) == null:
		return false
	part_drag_key = key
	part_drag_slot = int(pick["slot"])
	part_drag_start = screen_pos
	part_dragging = false
	camera_rig.set_tilt_locked(true)
	return true

func _handle_part_drag_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var motion := event as InputEventMouseMotion
		if not part_dragging and motion.position.distance_to(part_drag_start) > REORDER_DRAG_THRESHOLD:
			_lift_part_drag()
		if part_dragging:
			_move_part_ghost(motion.position)
		return
	var button := event as InputEventMouseButton
	if button == null:
		return
	if button.pressed and button.button_index == MOUSE_BUTTON_RIGHT:
		_drop_part_drag()
		return
	if not button.pressed and button.button_index == MOUSE_BUTTON_LEFT:
		_finish_part_drag(button.position)

func _lift_part_drag() -> void:
	var chip: ComboChipView = combo_chips.get(part_drag_key)
	if chip == null:
		return
	part_dragging = true
	chip.set_socket_lifted(part_drag_slot)
	part_drag_ghost = ComboPartBody.new()
	part_drag_ghost.name = "PartGhost"
	add_child(part_drag_ghost)
	part_drag_ghost.setup(chip.socket_part(part_drag_slot))
	part_drag_ghost.global_rotation = Vector3.ZERO
	part_drag_ghost.global_position = chip.pin_world(part_drag_slot) \
		+ Vector3.UP * ComboPartBody.SIDE

func _move_part_ghost(screen_pos: Vector2) -> void:
	var chip: ComboChipView = combo_chips.get(part_drag_key)
	if part_drag_ghost == null or chip == null:
		return
	var height := chip.pin_world(part_drag_slot).y + ComboPartBody.SIDE
	var hit: Variant = _mouse_on_plane(screen_pos, height)
	if hit != null:
		part_drag_ghost.global_position = hit

## Loslassen über einem Platz steckt um (belegt = Tausch); sonst schnappt das Teil zurück.
func _finish_part_drag(screen_pos: Vector2) -> void:
	var from_key := part_drag_key
	var from_slot := part_drag_slot
	var moved := part_dragging
	_drop_part_drag()
	if not moved:
		return
	var pick := _part_pick_at(screen_pos)
	if pick.is_empty() or int(pick["slot"]) < 0:
		return
	var to_key := String(pick["key"])
	var to_slot := int(pick["slot"])
	if run.move_part(from_key, from_slot, to_key, to_slot, not _dice_editing_locked()):
		_sfx(&"part_move")
		if combo_chips.has(to_key):
			combo_chips[to_key].play_plug(to_slot)

func _drop_part_drag() -> void:
	if part_drag_key != "" and combo_chips.has(part_drag_key):
		combo_chips[part_drag_key].set_socket_lifted(-1)
	if part_drag_ghost != null and is_instance_valid(part_drag_ghost):
		part_drag_ghost.queue_free()
	part_drag_ghost = null
	if part_drag_key != "" and camera_rig != null:
		camera_rig.set_tilt_locked(_part_install_framed)
	part_drag_key = ""
	part_drag_slot = -1
	part_dragging = false

## Schwarzmarkt-Kauf: erst fährt das Fach mit dem Modul ein, dann fliegt das Licht.
func _on_secret_part_purchased(part: ComboPart) -> void:
	_sfx(&"shop_buy")
	if table_screen == null or run == null or part == null:
		return
	var launched := run
	var depart := _secret_take_depart()
	await get_tree().create_timer(SecretShopBody.close_time()).timeout
	if run != launched or table_screen == null:
		return
	table_screen.part_delivery_comet(depart, part.tint(), true)

## --- Das MODUL-PAKET in der WURFGRUBE ----------------------------------------------
## Gekauft liegen die Module schon in pending_parts (from_pack). Der ESD-Beutel fliegt in
## die Wurfgrube neben dem Cluster, reißt auf, und die Module liegen dort in einer Reihe:
## Reihe i = i-tes Paket-Modul. Gezogen steckt, getippt wählt; zurück in den Beutel
## verwirft. Ist die Reihe leer, zieht der Tisch den Beutel ein. Wett-Module (nicht
## from_pack) gehen vorher den alten Weg aus der Hand.

const PIT_PART_FRAME_MARGIN := 1.04
## Säule und Beutel als Anteil der Grubenbreite (Display-x); Teilung untereinander als
## Vielfaches der Pin-Tiefe, nebeneinander der Pin-Länge; höchstens so viel der Grubenhöhe.
const PIT_ROW_SHARE := 0.36
const PIT_BAG_SHARE := 0.8
const PIT_PART_PITCH := 1.6
const PIT_PART_COLUMN_PITCH := 1.3
const PIT_PART_HEIGHT_SHARE := 0.8
## Ein gewähltes Modul hebt sich so weit; Nachzieh-Rate der Reihe je Sekunde.
const PIT_PART_LIFT := 0.35
const PIT_PART_FOLLOW := 14.0
## Treffer-Radius in Modul-Kanten, mindestens so viele Bildschirm-px.
const PIT_PART_PICK := 1.2
const PIT_PART_PICK_MIN_PX := 12.0
## Der Beutel: Flug aus dem Laden, Mund über ihm, Trefferfläche als Verwerf-Ziel.
const PIT_BAG_FLIGHT := 0.85
const PIT_BAG_PEAK := 4.0
const PIT_BAG_MOUTH := 1.0
const PIT_BAG_HIT_ROOM := 1.15
## Die Module fallen aus dem Mund auf ihre Plätze.
const PIT_PART_FALL := 0.5
const PIT_PART_STAGGER := 0.09
const PIT_PART_PEAK := 1.6
const PIT_PART_BOUNCE := 0.12
## Aus der Grube in den Steckplatz: ein Trage-Bogen.
const PIT_PART_CARRY_TIME := 0.42
const PIT_PART_CARRY_PEAK := 1.6
const PIT_DISCARD_TIME := 0.3
## Der Gold-Saum der Wahl: eine flache Platte unter dem Modul.
const PIT_RIM_ROOM := 1.12
const PIT_RIM_THICK := 0.01
const PIT_RIM_Y := 0.012
const PIT_RIM_COLOR := Color(1.0, 0.78, 0.3)

var _module_bag: CardPackView = null
## Gerissen und gelandet: erst dann steht die Reihe und nimmt Gesten.
var _module_bag_open := false
var _module_bag_gen := 0
## Größe und Stufe des letzten Beutels - der harte Weg baut ihn daraus neu.
var _bag_spec := Vector2i(1, ModulePack.GRADE_COMMON)
var _bag_sinking: CardPackView = null
var _bag_shaft: LiftShaftView = null
## Je wartendem Paket-Modul sein Körper in der Grube.
var _pit_part_bodies := {}
var _pit_selected: ComboPart = null
var _pit_press: ComboPart = null
var _pit_press_pos := Vector2.ZERO
var _pit_dragging := false
var _pit_pointer := Vector2.ZERO
var _pit_rim: MeshInstance3D = null
## Rahmt der Einbau gerade die Grube mit?
var _part_install_frame_pit := false

## Die wartenden Paket-Module in der Reihenfolge von pending_parts.
func _pit_parts() -> Array[ComboPart]:
	var out: Array[ComboPart] = []
	if run == null:
		return out
	for part in run.pending_parts:
		if part.from_pack:
			out.append(part)
	return out

## Das erste wartende Modul, das nicht aus einem Paket kommt (-1 = keines).
func _plain_install_index() -> int:
	if run == null:
		return -1
	for i in run.pending_parts.size():
		if not run.pending_parts[i].from_pack:
			return i
	return -1

## Paket-Module werden aus der Grube gesteckt - erst, wenn kein anderes mehr wartet.
func _pit_install_mode() -> bool:
	return run != null and not run.pending_parts.is_empty() and _plain_install_index() < 0

## Die Wurfgrube in Display-Pixeln.
func _throw_pit_rect_px() -> Rect2:
	var c := dice_pit.global_position if dice_pit != null else Vector3.ZERO
	var a := table_screen.world_to_pixel(c + Vector3(DicePit.PIT_HALF_X, 0.0, -DicePit.PIT_HALF_Z))
	var b := table_screen.world_to_pixel(c + Vector3(-DicePit.PIT_HALF_X, 0.0, DicePit.PIT_HALF_Z))
	return Rect2(a, Vector2.ZERO).expand(b)

func _pit_bag_rest() -> Vector3:
	var r := _throw_pit_rect_px()
	var at := table_screen.pixel_to_world(
		Vector2(r.position.x + r.size.x * PIT_BAG_SHARE, r.get_center().y))
	return Vector3(at.x, DicePit.FLOOR_TOP + VitrineView.FLOOR_CLEAR, at.z)

## Platz i von n in der Reihe - eine reine Rechnung, die Reihe rückt beim Stecken zusammen.
## Die Pins liegen untereinander wie am Chip; reicht die Grubenhöhe nicht, bricht die Säule in
## eine zweite um - die Module bleiben gleich groß.
func _pit_part_rest(i: int, n: int) -> Vector3:
	var r := _throw_pit_rect_px()
	var center := Vector2(r.position.x + r.size.x * PIT_ROW_SHARE, r.get_center().y)
	var pitch := _world_len_px(ComboPartBody.HULL.y * PIT_PART_PITCH)
	var column_pitch := _world_len_px(ComboPartBody.HULL.x * PIT_PART_COLUMN_PITCH)
	var per_column := maxi(n, 1)
	if float(per_column) * pitch > r.size.y * PIT_PART_HEIGHT_SHARE:
		per_column = ceili(float(n) / 2.0)
	var columns := ceili(float(n) / float(per_column))
	var column := i / per_column
	var in_column := mini(per_column, n - column * per_column)
	var at := table_screen.pixel_to_world(center + Vector2(
		(float(column) - float(columns - 1) * 0.5) * column_pitch,
		(float(i - column * per_column) - float(in_column - 1) * 0.5) * pitch))
	return Vector3(at.x, DicePit.FLOOR_TOP + VitrineView.FLOOR_CLEAR, at.z)

## Der Grundriß des liegenden Beutels in Display-Pixeln (wie eine liegende Kassette).
func _bag_footprint_px() -> Vector2:
	return _data_cell_lying_px() * PackDrawerView.CASSETTE_SCALE * CardPackView.FOOT_ROOM

func _bag_mouth(bag: CardPackView) -> Vector3:
	return bag.global_position + Vector3.UP * PIT_BAG_MOUTH

func _spawn_pit_part(part: ComboPart, at: Vector3) -> ComboPartBody:
	var body := ComboPartBody.new()
	body.name = "PitPart"
	add_child(body)
	body.setup(part)
	body.global_rotation = Vector3.ZERO
	body.global_position = at
	return body

func _bag_show_live(generation: int, launched: GameRun, hull: CardPackView) -> bool:
	return generation == _module_bag_gen and run == launched and _module_bag == hull \
		and is_instance_valid(hull)

## Der Kauf: der Beutel fliegt aus seinem Laden-Platz in die Grube, reißt auf, die
## Module fallen in ihre Reihe. Ein Klick springt ans Ende (_end_module_bag_show).
func _start_module_bag_show(hull: CardPackView) -> void:
	if _module_bag != null and is_instance_valid(_module_bag):
		_free_data_cell(hull)  # ein offener Beutel nimmt die neuen Module mit auf
		_send_luck_die_to_pit()
		_roll_luck_die_in_pit()
		return
	_drop_bag_sinking()
	_module_bag_gen += 1
	var generation := _module_bag_gen
	var launched := run
	_module_bag = hull
	_module_bag_open = false
	_send_luck_die_to_pit()
	hull.set_hovered(false)
	hull.set_dimmed(false)
	hull.set_torn(false)
	hull.arc_to(_pit_bag_rest(), PIT_BAG_FLIGHT, PIT_BAG_PEAK)
	await get_tree().create_timer(PIT_BAG_FLIGHT).timeout
	if not _bag_show_live(generation, launched, hull):
		return
	var tear := hull.tear_open()
	_sfx(&"bag_tear")
	await get_tree().create_timer(tear * 0.5).timeout
	if not _bag_show_live(generation, launched, hull):
		return
	var count := _drop_pit_parts_from_bag(hull)
	await get_tree().create_timer(PIT_PART_FALL + PIT_PART_BOUNCE
		+ PIT_PART_STAGGER * float(count)).timeout
	if not _bag_show_live(generation, launched, hull):
		return
	_module_bag_open = true
	# Die Module liegen: der Glückswürfel sagt, wie viele davon eingebaut werden dürfen.
	_roll_luck_die_in_pit()

## Jedes wartende Paket-Modul fällt im Bogen aus dem Mund auf seinen Platz.
func _drop_pit_parts_from_bag(hull: CardPackView) -> int:
	_clear_pit_part_bodies()
	var parts := _pit_parts()
	var from := _bag_mouth(hull)
	for i in parts.size():
		var target := _pit_part_rest(i, parts.size())
		var body := _spawn_pit_part(parts[i], from)
		body.visible = false
		_pit_part_bodies[parts[i]] = body
		var drop := body.create_tween()
		drop.tween_interval(maxf(PIT_PART_STAGGER * float(i), 0.001))
		drop.tween_callback(func() -> void:
			body.visible = true)
		drop.tween_method(func(t: float) -> void:
			body.global_position = from.lerp(target, t) \
				+ Vector3.UP * PIT_PART_PEAK * 4.0 * t * (1.0 - t)
			body.rotation = Vector3(0.0, TAU * (1.0 - t), 0.0),
			0.0, 1.0, PIT_PART_FALL)
		drop.tween_property(body, "global_position", target + Vector3.UP * PIT_PART_BOUNCE,
			PIT_PART_BOUNCE * 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		drop.tween_property(body, "global_position", target, PIT_PART_BOUNCE * 0.55) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		body.set_meta("fall", drop)
	return parts.size()

## Das Ende der Show - auch der Klick dorthin: Beutel offen auf seinem Platz, die Reihe
## baut der Schreiber hart.
func _end_module_bag_show() -> void:
	if _module_bag == null or not is_instance_valid(_module_bag) or _module_bag_open:
		return
	_module_bag_gen += 1
	var rest := _pit_bag_rest()
	_module_bag.glide_to(rest, 0.0)
	_module_bag.lie_on_glass(rest)
	_module_bag.set_torn(true)
	_clear_pit_part_bodies()
	_module_bag_open = true
	_luck_die_to_pit_hard()
	if luck_die_view != null and run != null and not run.last_module_roll.is_empty():
		luck_die_view.roll_to(int(run.last_module_roll["face"]), 0.0)

## Je Bild: der EINE Schreiber von Beutel und Reihe. Fehlt der Beutel (harter Weg), steht
## er offen wieder da; ist die Reihe leer, sinkt er.
func _sync_module_bag(forced: bool) -> void:
	if run == null or table_screen == null:
		return
	var parts := _pit_parts()
	if parts.is_empty():
		_drop_pit_part_gesture()
		_pit_selected = null
		_clear_pit_part_bodies()
		_sync_pit_rim(parts)
		if _module_bag != null:
			_sink_module_bag()
		elif _bag_sinking == null and _luck_at == LUCK_PIT:
			_send_luck_die_home()
		return
	if not forced or not _pit_install_mode():
		return
	if _module_bag == null or not is_instance_valid(_module_bag):
		_module_bag_gen += 1
		var rest := _pit_bag_rest()
		_module_bag = _spawn_bag(ModulePack.make(_bag_spec.x, _bag_spec.y), rest)
		_module_bag.lie_on_glass(rest)
		_module_bag.set_torn(true)
		_module_bag_open = true
		_luck_die_to_pit_hard()
	if not _module_bag_open:
		return
	_write_pit_row(parts)

func _write_pit_row(parts: Array[ComboPart]) -> void:
	for part in _pit_part_bodies.keys():
		if not parts.has(part):
			_free_pit_body(_pit_part_bodies[part])
			_pit_part_bodies.erase(part)
	if _pit_press != null and not parts.has(_pit_press):
		_drop_pit_part_gesture()
	var share := 1.0 - exp(-PIT_PART_FOLLOW * get_process_delta_time())
	for i in parts.size():
		var part := parts[i]
		var rest := _pit_part_rest(i, parts.size())
		var body: ComboPartBody = _pit_part_bodies.get(part)
		if body == null or not is_instance_valid(body):
			body = _spawn_pit_part(part, rest)
			_pit_part_bodies[part] = body
		var fall: Variant = body.get_meta("fall") if body.has_meta("fall") else null
		if fall is Tween and (fall as Tween).is_valid():
			continue
		var goal := rest
		if part == _pit_press and _pit_dragging:
			goal = _pit_drag_goal(body)
		elif part == _pit_selected:
			goal += Vector3.UP * PIT_PART_LIFT
		body.rotation = Vector3.ZERO
		body.global_position = body.global_position.lerp(goal, share)
	_sync_pit_rim(parts)
	if _module_bag != null and is_instance_valid(_module_bag):
		_module_bag.set_hovered(_pit_dragging and _pointer_over_bag(_pit_pointer))

## Wohin das gezogene Modul will: über einen Steckplatz, der es nimmt, in den Beutel-Mund,
## sonst unter den Zeiger.
func _pit_drag_goal(body: ComboPartBody) -> Vector3:
	if not camera_rig.is_animating and not combo_chips.is_empty():
		var pick := _part_pick_at(_pit_pointer)
		if not pick.is_empty() and combo_chips.has(String(pick["key"])):
			var key := String(pick["key"])
			var slot := run.install_target(key, int(pick["slot"]), not _dice_editing_locked())
			if slot >= 0:
				return combo_chips[key].pin_world(slot) \
					+ Vector3.UP * ComboPartBody.SIDE * INSTALL_SNAP
	if _pointer_over_bag(_pit_pointer):
		return _bag_mouth(_module_bag)
	var height := ComboPartBody.SIDE * INSTALL_HOVER
	if not combo_chips.is_empty():
		height = maxf(height, _install_hand_height())
	var hit: Variant = _mouse_on_plane(_pit_pointer, height)
	return hit if hit != null else body.global_position

func _sync_pit_rim(parts: Array[ComboPart]) -> void:
	var on := _pit_selected != null and parts.has(_pit_selected) \
		and not (_pit_dragging and _pit_press == _pit_selected)
	if not on:
		if _pit_rim != null and is_instance_valid(_pit_rim):
			_pit_rim.visible = false
		return
	if _pit_rim == null or not is_instance_valid(_pit_rim):
		_pit_rim = MeshInstance3D.new()
		_pit_rim.name = "PitPartRim"
		var mesh := BoxMesh.new()
		mesh.size = Vector3(ComboPartBody.HULL.y * PIT_RIM_ROOM, PIT_RIM_THICK,
			ComboPartBody.HULL.x * PIT_RIM_ROOM)
		var material := StandardMaterial3D.new()
		material.albedo_color = PIT_RIM_COLOR
		material.emission_enabled = true
		material.emission = PIT_RIM_COLOR
		material.emission_energy_multiplier = 1.4
		mesh.material = material
		_pit_rim.mesh = mesh
		add_child(_pit_rim)
	var rest := _pit_part_rest(parts.find(_pit_selected), parts.size())
	_pit_rim.global_position = Vector3(rest.x, PIT_RIM_Y, rest.z)
	_pit_rim.visible = true

## Das Paket-Modul unter dem Zeiger (null = keines) - gemessen an seiner Projektion.
func _pit_part_at(screen_pos: Vector2) -> ComboPart:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return null
	var best: ComboPart = null
	var best_d := INF
	for part: ComboPart in _pit_part_bodies:
		var body: ComboPartBody = _pit_part_bodies[part]
		if body == null or not is_instance_valid(body) or not body.visible:
			continue
		var center := body.global_position + Vector3.UP * body.height() * 0.5
		if camera.is_position_behind(center):
			continue
		var c := camera.unproject_position(center)
		var reach := c.distance_to(camera.unproject_position(
			center + Vector3(0.0, 0.0, ComboPartBody.HULL.x * 0.5 * PIT_PART_PICK)))
		var d := c.distance_to(screen_pos)
		if d <= maxf(reach, PIT_PART_PICK_MIN_PX) and d < best_d:
			best = part
			best_d = d
	return best

## Liegt der Zeiger auf dem offenen Beutel? Dort verwirft das Loslassen.
func _pointer_over_bag(screen_pos: Vector2) -> bool:
	if _module_bag == null or not is_instance_valid(_module_bag) or table_screen == null:
		return false
	var hit: Variant = _mouse_on_plane(screen_pos, 0.0)
	if hit == null:
		return false
	var foot := _bag_footprint_px() * PIT_BAG_HIT_ROOM
	var center := table_screen.world_to_pixel(_pit_bag_rest())
	return Rect2(center - foot * 0.5, foot).has_point(table_screen.world_to_pixel(hit))

## Solange Paket-Module warten, gehört jede Geste ihnen: gezogen steckt bzw. verwirft,
## getippt wählt (Gold-Saum), ein Tipp auf einen Platz steckt das gewählte.
func _handle_pit_part_input(event: InputEvent) -> void:
	var motion := event as InputEventMouseMotion
	if motion != null:
		_pit_pointer = motion.position
		if _pit_press != null and not _pit_dragging \
				and motion.position.distance_to(_pit_press_pos) > REORDER_DRAG_THRESHOLD:
			_pit_dragging = true
		return
	var button := event as InputEventMouseButton
	if button == null:
		return
	_pit_pointer = button.position
	if button.pressed and button.button_index == MOUSE_BUTTON_RIGHT:
		if _pit_press != null:
			_drop_pit_part_gesture()
		else:
			_pit_selected = null
		return
	if button.button_index != MOUSE_BUTTON_LEFT:
		return
	if button.pressed:
		if not _module_bag_open:
			_end_module_bag_show()
			return
		if luck_die_view != null and luck_die_view.rolling():
			_finish_luck_roll()  # ein Klick: der Glückswürfel liegt
			return
		if camera_rig.is_animating or _install_seating:
			return
		var part := _pit_part_at(button.position)
		if part != null:
			_pit_press = part
			_pit_press_pos = button.position
			_pit_dragging = false
			return
		var pick := _part_pick_at(button.position)
		if not pick.is_empty():
			_install_part_at(String(pick["key"]), int(pick["slot"]))
		return
	if _pit_press == null:
		return
	var pressed := _pit_press
	var dragged := _pit_dragging
	_drop_pit_part_gesture()
	if run == null or not run.pending_parts.has(pressed):
		return
	if not dragged:
		_pit_selected = null if _pit_selected == pressed else pressed
		return
	if _pointer_over_bag(button.position):
		_discard_pit_part(pressed)
		return
	var pick := _part_pick_at(button.position)
	if not pick.is_empty():
		_install_part_at(String(pick["key"]), int(pick["slot"]), pressed, false)

func _drop_pit_part_gesture() -> void:
	_pit_press = null
	_pit_dragging = false
	if _module_bag != null and is_instance_valid(_module_bag):
		_module_bag.set_hovered(false)

## VERWERFEN: gebucht zuerst, dann schrumpft das Modul in den Beutel.
func _discard_pit_part(part: ComboPart) -> void:
	var index := run.pending_parts.find(part)
	if index < 0 or not run.discard_pending_part(index):
		return
	if _pit_selected == part:
		_pit_selected = null
	var body: ComboPartBody = _pit_part_bodies.get(part)
	_pit_part_bodies.erase(part)
	_sfx(&"part_move", 0.0, 0.7)
	if body == null or not is_instance_valid(body):
		return
	var mouth := body.global_position
	if _module_bag != null and is_instance_valid(_module_bag):
		mouth = _bag_mouth(_module_bag)
		_module_bag.flare()
	var gulp := body.create_tween().set_parallel(true)
	gulp.tween_property(body, "global_position", mouth, PIT_DISCARD_TIME) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	gulp.tween_property(body, "scale", Vector3.ONE * 0.05, PIT_DISCARD_TIME) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	gulp.chain().tween_callback(body.queue_free)

func _free_pit_body(body: ComboPartBody) -> void:
	if body == null or not is_instance_valid(body):
		return
	if body.get_parent() != null:
		body.get_parent().remove_child(body)
	body.queue_free()

func _clear_pit_part_bodies() -> void:
	for part in _pit_part_bodies:
		_free_pit_body(_pit_part_bodies[part])
	_pit_part_bodies.clear()

## Der EINZUG: eine Sektion öffnet unter dem leeren Beutel und senkt ihn ein.
func _sink_module_bag() -> void:
	var bag := _module_bag
	_module_bag = null
	_module_bag_open = false
	_module_bag_gen += 1
	_drop_bag_sinking()
	if bag == null or not is_instance_valid(bag):
		return
	bag.set_hovered(false)
	_bag_sinking = bag
	var seat := _pit_bag_rest()
	bag.glide_to(seat, 0.0)
	var shaft := _bag_shaft_on(bag, seat)
	var gone := func() -> void:
		if _bag_sinking == bag:
			_bag_sinking = null
			_free_data_cell(bag)
			_send_luck_die_home()  # der Beutel ist fort - der Glückswürfel fliegt heim
	if shaft == null or shaft.run_take([bag], [seat], 0.0, gone) == null:
		gone.call()

## Die Sektion unter dem Beutel: sein Grundriß plus Saum, auf dem Grubenboden (Tischhöhe).
func _bag_shaft_on(bag: CardPackView, seat: Vector3) -> LiftShaftView:
	if table_screen == null:
		return null
	var corners := bag.case_outline_local()
	if corners.is_empty():
		return null
	var frame := _case_frame(bag, seat)
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for corner in corners:
		var at := frame * corner
		lo = Vector2(minf(lo.x, at.x), minf(lo.y, at.z))
		hi = Vector2(maxf(hi.x, at.x), maxf(hi.y, at.z))
	if _bag_shaft == null or not is_instance_valid(_bag_shaft):
		_bag_shaft = LiftShaftView.new("BagShaft")
		_bag_shaft.glow_rim = false
		add_child(_bag_shaft)
		_bag_shaft.opened.connect(func(spot: Vector3, hole: Vector2) -> void:
			table_screen.set_lift_pit(TableScreen.PIT_BAG, spot, hole))
		_bag_shaft.closed.connect(func() -> void:
			table_screen.clear_pit(TableScreen.PIT_BAG))
	_bag_shaft.deck_skin = table_screen.display_skin()
	_bag_shaft.order_skin(PIT_SKIN)
	var height := bag.thickness() * bag.body_scale()
	_bag_shaft.setup(Vector3((lo.x + hi.x) * 0.5, _table_y_at(seat), (lo.y + hi.y) * 0.5),
		Vector2((hi.x - lo.x) * 0.5, (hi.y - lo.y) * 0.5) + Vector2.ONE * PACK_CASE_SEAM,
		maxf(VitrineView.shaft_depth(), height * VitrineView.SHAFT_ROOM))
	return _bag_shaft

## Der harte Weg des Einzugs: Sektion bündig, Beutel fort.
func _drop_bag_sinking() -> void:
	if _bag_shaft != null and is_instance_valid(_bag_shaft) and _bag_shaft.riding():
		_bag_shaft.settle_hard()
	if _bag_sinking != null and is_instance_valid(_bag_sinking):
		_free_data_cell(_bag_sinking)
	_bag_sinking = null

## Der EINE harte Weg: Beutel, Reihe, Geste und Saum fort - die Module bleiben in
## pending_parts, und der Schreiber stellt alles beim nächsten Hinsehen offen wieder hin.
func _settle_module_bag_hard() -> void:
	_module_bag_gen += 1
	_drop_pit_part_gesture()
	_pit_selected = null
	_clear_pit_part_bodies()
	if _module_bag != null and is_instance_valid(_module_bag):
		_free_data_cell(_module_bag)
	_module_bag = null
	_module_bag_open = false
	_drop_bag_sinking()
	if _pit_rim != null and is_instance_valid(_pit_rim):
		_pit_rim.queue_free()
	_pit_rim = null
	_part_install_frame_pit = false
	if _luck_at == LUCK_PIT:
		_luck_die_home_hard()

#endregion

#region Der GLUECKSWUERFEL
## Der kleine goldene Würfel wohnt auf dem Sitz der GLÜCKS-STATION rechts neben dem Chip-Tray.
## Seine Augen sind gebucht (GameRun.luck_die), der Körper zeigt sie im eigenen Schlag; sein
## Wurf beim Öffnen IST die Zahl der Wahlen. Für jedes Paket fliegt er im Trage-Bogen hin -
## Karten und Würfel an den WURFPLATZ neben der Öffnungs-Fläche, Module in die Wurfgrube -,
## würfelt dort und fliegt heim (die benannte Ausnahme: ein Wurf, kein Hub).

## Sein Wurfplatz in Würfelkanten; die Fuge daneben ist die der Werkstatt.
const LUCK_DIE_ROOM := 1.6
## Der Trage-Bogen zur Wurfgrube und zurück.
const LUCK_DIE_CARRY := 0.6
const LUCK_DIE_PEAK := 3.0
## Der weitere Bogen zwischen Station und Wurfplatz.
const LUCK_ROLL_CARRY := 0.8
const LUCK_ROLL_PEAK := 5.0
## Sein Platz in der Wurfgrube: Anteil der Grubenbreite zwischen Modul-Reihe und Beutel.
const PIT_LUCK_SHARE := 0.62
## Wo er ist: auf der Station, am Wurfplatz, in der Wurfgrube.
const LUCK_HOME := 0
const LUCK_ROLL := 1
const LUCK_PIT := 2
const LUCK_LABOR := 3

var luck_die_view: LuckDieView
## Der Körper der Station: Sockel, Hebel, Chip, Schalterbank, Steckbrücken.
var luck_station_body: LuckStationBody
## Sein Ort (LUCK_*); fliegt er gerade, führt der Bogen dorthin.
var _luck_at := LUCK_HOME
## Die Seite des letzten Wurfs (-1 = in diesem Lauf noch keiner) - die Station säumt sie.
var _luck_last_face := -1
## Die Öffnung, deren Zahl der laufende Wurf nennt (null = keine).
var _luck_roll_choice: PackChoice = null
var _luck_focused := false
var _luck_grabbed := false

func _setup_luck_die() -> void:
	luck_die_view = LuckDieView.new()
	add_child(luck_die_view)
	luck_die_view.visible = false
	luck_die_view.hopped.connect(func(step: int) -> void:
		if case_show != null:
			case_show.play_roll_hop(step))
	luck_die_view.rolled.connect(_on_luck_die_rolled)
	luck_die_view.pip_changed.connect(func(gain: bool, value: int) -> void:
		if case_show != null:
			case_show.play_pip(gain, value))

## Der Körper der Station steht auf ihrem Fenster; jedes Teil kommt als gemeldetes
## Rechteck, um die Stationsmitte in Welt gerechnet (x Bild-rechts, y Bild-unten).
func _setup_luck_station_body() -> void:
	var station := table_screen.luck_station_window
	if station == null or not station.visible:
		return
	if luck_station_body == null:
		luck_station_body = LuckStationBody.new()
		luck_station_body.name = "LuckStationBody"
		add_child(luck_station_body)
	var rect := Rect2(station.position, station.size)
	var at := table_screen.pixel_to_world(rect.get_center())
	luck_station_body.position = Vector3(at.x, 0.0, at.z)
	var ppw := table_screen.pixels_per_world()
	var local := func(px: Rect2) -> Rect2:
		return Rect2((px.position - rect.get_center()) / ppw, px.size / ppw)
	var parts := {}
	for key: String in LuckStationView.PARTS:
		parts[key] = local.call(table_screen.luck_part_px(key))
	var cells: Array[Rect2] = []
	for face in LuckDie.FACES:
		cells.append(local.call(table_screen.luck_cell_px(face)))
	parts["cells"] = cells
	luck_station_body.setup(parts)

## Ein frischer Lauf: der gebuchte Stand steht hart am Platz.
func _seat_luck_die_for_run() -> void:
	if luck_die_view == null or run == null:
		return
	if not run.luck_die_changed.is_connected(_on_luck_die_changed):
		run.luck_die_changed.connect(_on_luck_die_changed)
	_luck_die_home_hard()
	_luck_last_face = -1
	luck_die_view.seat_hard(run.luck_die.faces)

func _on_luck_die_changed(changes: Array) -> void:
	if luck_die_view != null:
		luck_die_view.play_changes(changes)

## Wie weit die Station nach rechts darf: bis eine Fuge vor das nächste Fenster, das neben
## dem Tray steht, höchstens bis an den Rand der Anzeige.
func _luck_station_limit_x(tray: Rect2) -> float:
	var gap := TableScreen.LAYOUT_SIZE.x * 0.005
	var limit := float(TableScreen.RESOLUTION.x) - gap
	for child in table_screen.get_children():
		var other := child as Control
		if other == null or not other.visible or other == table_screen.treasure_window \
				or other == table_screen.luck_station_window or other.size.x <= 0.0:
			continue
		var rect := Rect2(other.position, other.size)
		if rect.position.x >= tray.end.x and rect.position.y < tray.end.y \
				and rect.end.y > tray.position.y:
			limit = minf(limit, rect.position.x - gap)
	return limit

## Das Zuhause in Display-Pixeln: der Sitz der Station (leer = keine Station).
func _luck_die_place_px() -> Rect2:
	if table_screen == null:
		return Rect2()
	var seat := table_screen.luck_seat_px()
	if seat.x < 0.0:
		return Rect2()
	var side := _world_len_px(LuckDieView.half_edge() * 2.0) * LUCK_DIE_ROOM
	return Rect2(seat - Vector2.ONE * side * 0.5, Vector2(side, side))

## Der WURFPLATZ der Karten- und Würfel-Pakete: eine Fuge rechts neben der Öffnungs-Fläche,
## oben bündig mit dem Pool (leer = noch keiner).
func _luck_die_roll_px() -> Rect2:
	if table_screen == null:
		return Rect2()
	var area := _opening_area_rect()
	if area.size.x <= 0.0:
		return Rect2()
	var gap := _workshop_unit() * WorkshopView.DRUM_SHELF_GAP
	var side := _world_len_px(LuckDieView.half_edge() * 2.0) * LUCK_DIE_ROOM
	return Rect2(Vector2(area.end.x + gap, area.position.y), Vector2(side, side))

## Zu Hause ruht er auf dem Sitz des Sockels.
func _luck_die_home() -> Vector3:
	var at := table_screen.pixel_to_world(_luck_die_place_px().get_center())
	return Vector3(at.x, LuckStationBody.SEAT_TOP if luck_station_body != null else 0.0, at.z)

## Der Punkt eines Ortes (ohne Wurfplatz würfelt er zu Hause).
func _luck_spot(where: int) -> Vector3:
	if where == LUCK_PIT:
		return _pit_luck_rest()
	if where == LUCK_LABOR and labor_body != null and is_instance_valid(labor_body):
		return labor_body.lid_point()
	if where == LUCK_ROLL:
		var roll := _luck_die_roll_px()
		if roll.size.x > 0.0:
			var at := table_screen.pixel_to_world(roll.get_center())
			return Vector3(at.x, 0.0, at.z)
	return _luck_die_home()

## Wohin er gehört, solange ihn kein Modul-Paket in der Grube hält.
func _luck_wanted() -> int:
	if _choice != null:
		return LUCK_ROLL
	return LUCK_LABOR if _labor_roll_face >= 0 else LUCK_HOME

## Sein Platz in der Wurfgrube, auf ihrem versenkten Boden.
func _pit_luck_rest() -> Vector3:
	var r := _throw_pit_rect_px()
	var at := table_screen.pixel_to_world(
		Vector2(r.position.x + r.size.x * PIT_LUCK_SHARE, r.get_center().y))
	return Vector3(at.x, DicePit.FLOOR_TOP + VitrineView.FLOOR_CLEAR, at.z)

## Je Bild: der EINE Schreiber seines Ortes (Station oder Wurfplatz; die Grube führt das
## Modul-Paket), der Station und des Hovers.
func _sync_luck_die() -> void:
	if luck_die_view == null or run == null or table_screen == null:
		return
	if luck_station_body != null:
		luck_station_body.set_state(luck_die_view.shown_faces(), _luck_last_face, run.luck_station_state())
		# Der Hebel steht auf, solange der Würfel nicht auf seinem Sitz ruht.
		luck_station_body.set_lever_open(_luck_at != LUCK_HOME or luck_die_view.carrying())
	var place := _luck_die_place_px()
	luck_die_view.visible = place.size.x > 0.0 and camera_rig.mode != CameraRig.Mode.TITLE
	if place.size.x <= 0.0:
		return
	if _luck_at != LUCK_PIT and _luck_wanted() != _luck_at:
		_send_luck_die(_luck_wanted())
	# Am Wurfplatz und in der Grube LIEGT er still, die gewürfelte Seite oben.
	luck_die_view.set_lying(_luck_at != LUCK_HOME)
	_sync_luck_pad()
	if not luck_die_view.carrying():
		var spot := _luck_spot(_luck_at)
		if luck_die_view.global_position != spot:
			luck_die_view.global_position = spot

## Der WURFPLATZ neben der Öffnungs-Zone: eine flache Marke mit Goldsaum, auf der er
## würfelt und liegen bleibt. Sie steht nur, solange er dorthin gehört.
var _luck_pad: Node3D
const LUCK_PAD_RIM := 0.08

func _sync_luck_pad() -> void:
	var roll := _luck_die_roll_px()
	var shown := _luck_at == LUCK_ROLL and roll.size.x > 0.0 and luck_die_view.visible
	if not shown:
		if _luck_pad != null and is_instance_valid(_luck_pad):
			_luck_pad.visible = false
		return
	var side := LuckDieView.half_edge() * 2.0 * LUCK_DIE_ROOM
	if _luck_pad == null or not is_instance_valid(_luck_pad):
		_luck_pad = Node3D.new()
		_luck_pad.name = "LuckPad"
		add_child(_luck_pad)
		for layer in 2:
			var plate := MeshInstance3D.new()
			var mesh := PlaneMesh.new()
			mesh.size = Vector2.ONE * (side - LUCK_PAD_RIM * 2.0 * float(layer))
			plate.mesh = mesh
			var look := StandardMaterial3D.new()
			look.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			look.albedo_color = CasinoStyle.GOLD_DARK if layer == 0 else Color(0.05, 0.045, 0.08)
			plate.material_override = look
			plate.position.y = VitrineView.FLOOR_CLEAR * (0.5 + 0.5 * float(layer))
			plate.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_luck_pad.add_child(plate)
	_luck_pad.visible = true
	_luck_pad.global_position = _luck_spot(LUCK_ROLL)

## Im Trage-Bogen an einen Ort (Endzustand zuerst: der Ort steht, der Bogen fährt hin). Ein
## laufender Wurf liegt sofort - sein Stillstand nennt die Zahl.
func _send_luck_die(where: int) -> void:
	if luck_die_view == null or table_screen == null:
		return
	if _luck_focused:
		_leave_die_focus()
	var from := _luck_at
	_luck_at = where
	luck_die_view.finish_roll()
	var near := from == LUCK_PIT or where == LUCK_PIT
	luck_die_view.carry_to(_luck_spot(where), LUCK_DIE_CARRY if near else LUCK_ROLL_CARRY,
		LUCK_DIE_PEAK if near else LUCK_ROLL_PEAK)

## Hart an einen Ort (ein Wurf, dessen Bogen noch läuft, landet).
func _luck_land_hard(where: int) -> void:
	if luck_die_view == null or table_screen == null:
		return
	_luck_at = where
	luck_die_view.land_at(_luck_spot(where))

## Der harte Weg: kein Wurf, kein Flug, der gebuchte Stand in Ruhe auf der Station.
func _luck_die_home_hard() -> void:
	_luck_at = LUCK_HOME
	_luck_roll_choice = null
	if _luck_focused:
		_leave_die_focus()
	_luck_grabbed = false
	if luck_die_view == null:
		return
	luck_die_view.settle_hard()
	if table_screen != null and _luck_die_place_px().size.x > 0.0:
		luck_die_view.land_at(_luck_die_home())
	if luck_station_body != null:
		luck_station_body.set_lever_open(false)
		luck_station_body.settle_hard()

## Die Optionen liegen: der Glückswürfel rollt auf die gebuchte Seite, und erst sein
## Stillstand nennt die Wahlen (_on_luck_die_rolled).
## Ist er noch nicht am Wurfplatz gelandet, landet er hart - der Zähler wartet nie.
func _roll_luck_die_for(choice: PackChoice) -> void:
	pack_choice_view.await_roll()
	if luck_die_view == null or not luck_die_view.visible or _luck_at == LUCK_PIT:
		pack_choice_view.die_landed()
		return
	if _luck_focused:
		_leave_die_focus()
	if _luck_at != LUCK_ROLL or luck_die_view.carrying():
		_luck_land_hard(LUCK_ROLL)
	_luck_roll_choice = choice
	luck_die_view.roll_to(choice.die_face)

## Ein Klick springt ans Ende: liegt er, nennt das Fenster die Zahl.
func _finish_luck_roll() -> void:
	if luck_die_view != null and luck_die_view.rolling():
		luck_die_view.finish_roll()

## Der Wurf einer Öffnung endet hart auf ihrer Seite (der Klick an das Ende der Show).
func _land_luck_roll_hard(choice: PackChoice) -> void:
	_luck_roll_choice = null
	if luck_die_view == null or choice == null or _luck_at == LUCK_PIT:
		return
	if _luck_at != LUCK_ROLL or luck_die_view.carrying():
		_luck_land_hard(LUCK_ROLL)
	luck_die_view.roll_to(choice.die_face, 0.0)

func _on_luck_die_rolled(face: int) -> void:
	_luck_last_face = face
	if _labor_roll_started:
		_labor_roll_face = -1  # gewürfelt: er fliegt heim
		_labor_roll_started = false
	if case_show != null and run != null:
		case_show.play_roll_land(run.luck_die.value(face))
	var choice := _luck_roll_choice
	_luck_roll_choice = null
	if choice != null and choice == _choice and pack_choice_view != null \
			and pack_choice_view.choice == choice:
		pack_choice_view.die_landed()

func _on_roll_skip_requested() -> void:
	_finish_luck_roll()

## Modul-Paket: der Würfel fliegt im Trage-Bogen neben die Modul-Reihe (dort würfelt er).
func _send_luck_die_to_pit() -> void:
	if _luck_at == LUCK_PIT:
		if _luck_focused:
			_leave_die_focus()
		return
	_send_luck_die(LUCK_PIT)

## Hart in die Grube (der Beutel stand nach einem harten Weg wieder da).
func _luck_die_to_pit_hard() -> void:
	_luck_land_hard(LUCK_PIT)

## Der Wurf in der Grube: die Zahl der Einbauten fällt (gebucht beim Kauf).
func _roll_luck_die_in_pit() -> void:
	if luck_die_view == null or run == null or run.last_module_roll.is_empty():
		return
	luck_die_view.roll_to(int(run.last_module_roll["face"]))

## Der Beutel ist eingezogen: der Würfel fliegt heim (oder an den Wurfplatz einer Öffnung).
func _send_luck_die_home() -> void:
	if _luck_at != LUCK_PIT:
		return
	_send_luck_die(_luck_wanted())

## Doppelklick auf ihn öffnet die INSPEKTION (wie am Podest-Würfel), ein Druck darin greift
## ihn zum Drehen. Modale Rahmen kommen gar nicht hierher.
func _try_luck_die_click(event: InputEvent) -> bool:
	var button := event as InputEventMouseButton
	if button == null or not button.pressed or button.button_index != MOUSE_BUTTON_LEFT \
			or luck_die_view == null or not luck_die_view.visible or camera_rig.is_animating:
		return false
	if not luck_die_view.under(get_viewport().get_camera_3d(), button.position):
		return false
	if _luck_focused:
		_luck_grabbed = true
		return true
	if camera_rig.die_focus or _luck_at != LUCK_HOME or luck_die_view.busy():
		return false
	if not button.double_click:
		# Am Sitz: ein Zug schubst ihn an, der Schwung läuft aus.
		_luck_grabbed = true
		luck_die_view.grab()
		return true
	_focus_luck_die()
	return true

func _focus_luck_die() -> void:
	_luck_focused = true
	_die_focus_home = camera_rig.camera_pose()
	camera_rig.set_tilt_locked(true)
	camera_rig.zoom_die_focus(luck_die_view.center(), LuckDieView.half_edge() * sqrt(3.0))
	luck_die_view.pose_to(CameraRig.die_focus_basis(), CameraRig.ZOOM_DURATION)

func _handle_luck_drag_input(event: InputEvent) -> void:
	var motion := event as InputEventMouseMotion
	if motion != null:
		if _luck_focused:
			luck_die_view.spin(motion.relative, get_viewport().get_camera_3d())
		else:
			luck_die_view.drag(motion.relative, get_viewport().get_camera_3d())
		return
	var button := event as InputEventMouseButton
	if button != null and not button.pressed and button.button_index == MOUSE_BUTTON_LEFT:
		_luck_grabbed = false
		luck_die_view.release()

#endregion

#region Das LABOR
## Das LABOR unter dem Schwarzmarkt (Plan docs/plan_labor.md): das Fenster meldet Teile und
## Zustand, der Körper (LaborBody) stellt Konsole, Arbeitsbereich und Einsatz. Gebucht wird über
## GameRun; die WAHL des Einsatzes ist reine Anzeige, bis START bucht.

var labor_body: LaborBody
var _labor_px := Rect2()
var _labor_hard := true
## Die WAHL: gerüstet, und was gewählt ist (Würfel, Charm, Modul bzw. Karten-uids).
var _labor_picking := false
var _labor_staged: Array = []
var _labor_staged_station := ""
## Der Wurf des Auftrags: die gebuchte Seite, bis der Glückswürfel liegt (-1 = keiner).
var _labor_roll_face := -1
var _labor_roll_started := false

const LABOR_PROJECTOR_TEXT := "PROJEKTOR FREI MACHEN"
const LABOR_ROLL_TEXT := "WÜRFELT"
const LABOR_SEAT_MARK := "IM LABOR"
## Der Gold-Saum der Wahl (überhell wie der rote Saum des Einsetzens).
const LABOR_PICK_RIM := Color(1.6, 1.15, 0.2)
var _labor_marked_dice := {}
var _labor_was_open := false
const LABOR_FLY_TIME := 0.55
## Heimflüge nach dem Abholen: je {body, tween, land}; die Plätze daheim bleiben bis dahin leer.
var _labor_flights: Array = []
var _labor_homing_dice: Array[DieDefinition] = []
var _labor_homing_charm: Charm = null
var _labor_homing_part: ComboPart = null
## Die Diskette der Charm-Kopie, bereit vor der Buchung (_on_charms_changed übernimmt sie).
var _labor_copy_disk: CharmDiskView = null
## Gewählte Karten liegen schon im Labor: ihr Magazin-Platz ist derweil zurückgehalten.
var _labor_held_cards := {}

## Eine Fuge unter dem Schwarzmarkt, links bündig, in Welt-Maßen; reicht die Fuge nicht bis
## zur Hub-Unterkante, rückt es näher heran.
func _place_labor(market: Rect2, hub_r: Rect2, ppw: float) -> void:
	var size := LaborView.UNITS * ppw
	var gap := TableScreen.LAYOUT_SIZE.x * STATION_GAP_SHARE
	gap = clampf(hub_r.end.y - market.end.y - size.y, 0.0, gap)
	var rect := Rect2(Vector2(market.position.x, market.end.y + gap), size)
	if rect.end.y > hub_r.end.y + 0.5 or rect.end.y > float(TableScreen.RESOLUTION.y):
		push_warning("Labor reicht unter die Hub-Unterkante: %s (Hub bis %.1f)" % [rect, hub_r.end.y])
	_labor_px = rect
	table_screen.place_labor_window(rect)
	labor_click_zone = _screen_zoom_zone("LaborClickZone", rect, camera_rig.configure_labor_target)
	labor_click_zone.collision_layer = 0
	camera_rig.configure_labor_target(table_screen.pixel_to_world(rect.get_center()),
		rect.size / ppw * 0.5)
	_setup_labor_body()

func _labor_window() -> LaborView:
	if table_screen == null or table_screen.labor_window == null \
			or not is_instance_valid(table_screen.labor_window):
		return null
	return table_screen.labor_window

func labor_rect_px() -> Rect2:
	return _labor_px

func _setup_labor_body() -> void:
	var view := _labor_window()
	if view == null:
		return
	if labor_body == null or not is_instance_valid(labor_body):
		labor_body = LaborBody.new()
		labor_body.name = "Labor"
		add_child(labor_body)
	var center := view.position + view.size * 0.5
	var ppw := table_screen.pixels_per_world()
	var parts := {}
	for key: String in LaborView.PARTS:
		var rect := table_screen.labor_part_px(key)
		parts[key] = Rect2((rect.position - center) / ppw, rect.size / ppw)
	var at := table_screen.pixel_to_world(center)
	labor_body.global_position = Vector3(at.x, 0.0, at.z)
	labor_body.setup(parts)
	labor_body.visible = false
	if not view.chamber_pressed.is_connected(_on_labor_chamber_pressed):
		view.chamber_pressed.connect(_on_labor_chamber_pressed)
		view.start_pressed.connect(_on_labor_start_pressed)

## Je Bild der EINE Abgleich: Sichtbarkeit, Zustand samt Wahl, Einsatz im Arbeitsbereich, Hover,
## Hinweis und der Wurf. Ungesehen (und nach einem Laufwechsel) wird hart gestellt.
func _sync_labor_body() -> void:
	var view := _labor_window()
	if view == null or labor_body == null or not is_instance_valid(labor_body):
		return
	var open := run != null and run.labor_open()
	table_screen.set_labor_shown(open)
	if labor_click_zone != null:
		labor_click_zone.collision_layer = 8 if open else 0
	var shown := open and view.visible and camera_rig.mode != CameraRig.Mode.TITLE
	labor_body.visible = shown
	# Das erste Öffnen im Lauf leuchtet auf, statt aufzuploppen (nach dem Schreiber unten).
	var appear := open and not _labor_was_open and shown and _table_operable()
	_labor_was_open = open
	if charm_row != null:
		charm_row.set_withheld(run.labor_job.charm if run != null and run.labor_job != null \
			else _labor_homing_charm)
	if not shown:
		if _labor_picking or not _labor_staged.is_empty() or _labor_roll_face >= 0:
			_labor_reset_hard()
		_labor_hard = true
		table_screen.hide_labor_hint()
		return
	# Die Wahl gehört ihrer Station; ein laufender Auftrag oder ein Wechsel räumt sie.
	if run.labor_job != null or _labor_staged_station != run.labor_station:
		if _labor_picking or not _labor_staged.is_empty():
			_drop_labor_pick()
	_sync_labor_marks()
	view.set_state(_labor_view_state())
	var hard := _labor_hard or not _table_operable()
	_labor_hard = false
	var shown_state := view.body_state()
	labor_body.seat(shown_state, hard)
	if appear:
		labor_body.appear()
	labor_body.set_items(_labor_items())
	var part := _labor_part_under_pointer(view)
	labor_body.set_hovered(part)
	labor_body.set_hover_card(_labor_card_hovered())
	labor_body.set_hover_face(_labor_face_under_pointer(part))
	_sync_labor_hint(view, part)
	_sync_labor_roll()

## Der Zustand für das Fenster: GameRun plus die Wahl des Tisches.
func _labor_view_state() -> Dictionary:
	var state := run.labor_state()
	state["staged"] = _labor_staged.size()
	state["staged_max"] = _labor_stage_max(run.labor_station) if run.labor_job == null else 0
	state["staged_ready"] = run.labor_job == null and not _labor_picking \
		and _labor_staged_station == run.labor_station and run.labor_inputs_valid(_labor_inputs())
	state["blocked_text"] = LABOR_PROJECTOR_TEXT if bool(state.get("needs_projector", false)) else ""
	state["info"] = _labor_info()
	# Bis der Glückswürfel liegt, stehen die Felder dunkel und der Fortschritt auf null.
	if _labor_roll_face >= 0 and run.labor_job != null:
		state["phase"] = LaborView.PHASE_RUNNING
		state["die_value"] = 0
		state["rounds_left"] = Labor.LABOR_ROUNDS
		state["blocked_text"] = LABOR_ROLL_TEXT
	return state

## Was der Arbeitsbereich der Station zeigt, als reine Texte und Farben: der laufende Auftrag,
## sonst die Wahl des Tisches.
func _labor_info() -> Dictionary:
	var job: Labor = run.labor_job
	match run.labor_station if job == null else job.station:
		Labor.SEELE:
			var pair: Array = job.dice if job != null else _labor_staged
			if pair.is_empty():
				return {}
			var out := {"source": _labor_soul_info((pair[0] as DieDefinition).essence_id)}
			if pair.size() > 1:
				out["target"] = _labor_soul_info((pair[1] as DieDefinition).essence_id)
			return out
		Labor.CHARM:
			var charm: Charm = job.charm if job != null else (_labor_staged[0] as Charm if not _labor_staged.is_empty() else null)
			if charm == null:
				return {}
			return {"name": charm.display_name, "color": _labor_tint(charm.rarity_color()),
				"rarity": String(CharmDiskView.RARITY_WORDS.get(charm.rarity, "")),
				"projector_free": run.owned_charms.size() < run.charm_capacity()}
		Labor.MODUL:
			var part: ComboPart = job.part if job != null else (_labor_staged[0] as ComboPart if not _labor_staged.is_empty() else null)
			if part == null:
				return {}
			var origin := ""
			for key: String in DiceScoring.HAND_PRIORITY:
				var at := run.parts_of(key).find(part)
				if at >= 0:
					origin = "Aus: %s · Platz %d" % [DiceScoring.label_for(key), at + 1]
			return {"name": part.display_name, "color": _labor_tint(part.tint()), "rarity": part.rarity_name(),
				"rarity_color": _labor_tint(part.rarity_color()), "origin": origin}
		Labor.KARTEN:
			var packs: Array = []
			if job != null:
				packs.assign(job.packs)
			else:
				for uid in _labor_staged:
					var pack := run.pack_by_uid(int(uid))
					if pack != null:
						packs.append(pack)
			var sorts: Array = []
			for pack: Pack in packs:
				sorts.append(_labor_tint(PackDrawerView.pack_tint(pack)))
			var out := {"count": packs.size(), "sorts": sorts}
			var net: Array = GameRun.labor_merge(packs).get("net", [])
			if not net.is_empty():
				out["net"] = net
				var faces: Array = []
				for face in StampNet.FACES:
					faces.append({"rows": _labor_cell_rows(StampNet.cell_at(net, face))})
				out["faces"] = faces
			return out
	return {}

## Eine Farbe, die als Eigenlicht unter der Bloom-Schwelle bleibt.
static func _labor_tint(color: Color) -> Color:
	var peak := maxf(maxf(color.r, color.g), maxf(color.b, 0.001))
	var k := minf(1.0, 0.92 / peak)
	return Color(color.r * k, color.g * k, color.b * k)

func _labor_soul_info(essence_id: String) -> Dictionary:
	if essence_id == "":
		return {"name": "", "symbol": ""}
	var essence := Essence.by_id(essence_id)
	if essence == null:
		return {"name": "", "symbol": ""}
	return {"name": essence.display_name, "symbol": Essence.symbol_of(essence_id),
		"number": Essence.number_of(essence_id), "rarity": Essence.rarity_name(essence.rarity),
		"color": _labor_tint(DieInfoBand.readable(Essence.glow_for(essence_id))),
		"text": essence.short if essence.short != "" else essence.description}

## Die Zeilen der Seiten-Auskunft: Faktor, Augen, Material, Rune - in den Farben der Netz-Zellen.
static func _labor_cell_rows(cell: Dictionary) -> Array:
	var rows: Array = []
	if not StampNet.is_filled(cell):
		return rows
	var factor := int(cell.get("factor", 1))
	if factor > 1:
		rows.append({"value": StampNet.factor_glyph(factor), "word": "Multiplikator",
			"color": _labor_tint(PackDrawerView.MULTIPLIER_TINT.lightened(0.35))})
	var value := int(cell.get("value", 0))
	if value != 0:
		rows.append({"value": "%+d" % value, "word": "Augen",
			"color": _labor_tint(PressNetView.VALUE_TINT)})
	var material := DieMaterial.by_id(String(cell.get("id", "")))
	if material != null:
		var doped := bool(cell.get("dope", false))
		rows.append({"value": material.display_name, "word": "veredelt" if doped else "Material",
			"color": _labor_tint(DieInfoBand.readable(DieMaterial.tint_for(material.id,
				DieMaterial.MAX_LEVEL if doped else 1)))})
	var rune := Rune.by_id(String(cell.get("rune", "")))
	if rune != null:
		rows.append({"value": rune.display_name, "word": "Rune",
			"color": _labor_tint(DieInfoBand.readable(rune.tint))})
	return rows

static func _labor_stage_max(station: String) -> int:
	match station:
		Labor.SEELE:
			return 2
		Labor.KARTEN:
			return Labor.MAX_CARDS
	return 1

## Der Einsatz eines laufenden oder fertigen Auftrags liegt in der Kammer; ohne Auftrag
## liegen dort schon die gewählten Karten (jede Wahl fliegt sofort hinüber).
func _labor_items() -> Array:
	var out: Array = []
	var job: Labor = run.labor_job if run != null else null
	if job == null:
		if run != null and _labor_staged_station == Labor.KARTEN and run.labor_station == Labor.KARTEN:
			for uid in _labor_staged:
				var pack := run.pack_by_uid(int(uid))
				if pack != null:
					out.append({"kind": GameRun.KIND_ENGRAVING, "item": pack})
		return out
	for die in job.dice:
		out.append({"kind": GameRun.KIND_DIE, "item": die})
	if job.charm != null:
		out.append({"kind": GameRun.KIND_CHARM, "item": job.charm})
	if job.part != null:
		out.append({"kind": GameRun.KIND_PART, "item": job.part})
	for pack in job.packs:
		out.append({"kind": GameRun.KIND_ENGRAVING, "item": pack})
	return out

## Das Teil unter dem Zeiger ("" = keins). Hover antwortet überall, wo es zu sehen ist.
func _labor_part_under_pointer(view: LaborView) -> String:
	if not _table_operable():
		return ""
	var pixel := _screen_pixel(get_viewport().get_mouse_position())
	if pixel.x < 0.0 or not Rect2(view.position, view.size).has_point(pixel):
		return ""
	return view.part_at(pixel - view.position)

## Die Seite der Ergebnis-Karte unter dem Zeiger (-1 = keine): die Seiten-Auskunft nennt sie.
func _labor_face_under_pointer(part: String) -> int:
	if part != "chamber" or run.labor_station != Labor.KARTEN:
		return -1
	var at: Variant = _mouse_on_plane(get_viewport().get_mouse_position(), LaborBody.DECK + 0.32)
	return labor_body.result_face_at(at) if at != null else -1

func _sync_labor_hint(view: LaborView, part: String) -> void:
	var pixel := _screen_pixel(get_viewport().get_mouse_position())
	var text := view.hint_at(pixel - view.position) if part != "" else ""
	# Über der Ergebnis-Karte spricht die Seiten-Auskunft, nicht die Hinweis-Karte.
	if text == "" or labor_body.hover_face() >= 0:
		table_screen.hide_labor_hint()
		return
	table_screen.show_labor_hint(table_screen.labor_hint_box(), LaborView.station_name(run.labor_station), text,
		CasinoStyle.ENERGY)

# --- Die WAHL ---------------------------------------------------------------------------

func _on_labor_chamber_pressed() -> void:
	if run == null or not run.labor_open():
		return
	if run.labor_job != null:
		if run.labor_job.done and _labor_roll_face < 0:
			_collect_labor()
		return
	# Ein Klick auf eine gewählte Karte schickt sie zurück ins Magazin.
	var card := _labor_card_under_pointer()
	if card >= 0:
		_unstage_labor_card(int(_labor_staged[card]))
		return
	_arm_labor_pick()

## Die gewählte Karte unter dem Zeiger (Index in der Wahl, -1 = keine).
func _labor_card_under_pointer() -> int:
	if run.labor_job != null or _labor_staged_station != Labor.KARTEN or _labor_staged.is_empty():
		return -1
	var hit := _labor_card_hovered()
	return hit if hit < _labor_staged.size() else -1

## Die Karte im Labor, deren Riegel (oder die gezeigte Karte selbst) unter dem Zeiger liegt:
## sie steigt aus ihrem Schlitz und wird lesbar. Antwortet überall, wo sie zu sehen ist.
func _labor_card_hovered() -> int:
	if labor_body == null or not is_instance_valid(labor_body) or not labor_body.visible \
			or not _table_operable() or _labor_picking:
		return -1
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return -1
	var pos := get_viewport().get_mouse_position()
	return labor_body.card_under_ray(camera.project_ray_origin(pos), camera.project_ray_normal(pos))

## Die Station, an der der Einsatz dieser Labor-Station wohnt.
static func _labor_pick_mode(station: String) -> int:
	match station:
		Labor.SEELE:
			return CameraRig.Mode.POOL
		Labor.CHARM:
			return CameraRig.Mode.CHARMS
		Labor.MODUL:
			return CameraRig.Mode.COMBOS
	return CameraRig.Mode.WORKSHOP

## Darf jetzt gewählt werden? Nie im Zwang, nie in einer Öffnung oder im Einbau, und nur, wo
## der Vorrat bzw. die Steckplätze bearbeitbar wären.
func _labor_pick_allowed() -> bool:
	if run == null or _exchange_forced() or _pack_choice_modal() or _part_install_forced() \
			or _install_seating or _opening_in_use() or log_open:
		return false
	if phase != Phase.IDLE and phase != Phase.SHOP:
		return false
	match run.labor_station:
		Labor.SEELE:
			return _pool_editable()
		Labor.MODUL:
			return not _dice_editing_locked()
		Labor.KARTEN:
			return not _transferring
	return true

func _arm_labor_pick() -> void:
	if not _labor_pick_allowed():
		_sfx(&"ui_denied")
		return
	# Gewählte Karten bleiben im Labor liegen; weitere kommen dazu.
	if _labor_staged_station != run.labor_station or run.labor_station != Labor.KARTEN:
		_labor_staged.clear()
	_labor_staged_station = run.labor_station
	_labor_picking = true
	_zoom_to_mode(_labor_pick_mode(run.labor_station))

## true = die Geste gehörte der Wahl. Bewegungen und Tipps neben jeden Kandidaten laufen
## weiter wie immer (Rollen, Zoom, Hover).
func _handle_labor_pick_input(event: InputEvent) -> bool:
	var button := event as InputEventMouseButton
	if button == null or not button.pressed:
		return false
	if button.button_index == MOUSE_BUTTON_RIGHT:
		_finish_labor_pick()
		return true
	if button.button_index != MOUSE_BUTTON_LEFT or camera_rig.is_animating:
		return false
	var pos := button.position
	match _labor_staged_station:
		Labor.SEELE:
			var slot := _pool_tray_slot_at(pos)
			if slot < 0:
				return false
			_stage_labor_die(pool_tray_view.slot_defs[slot])
		Labor.CHARM:
			var index := charm_row.charm_index_at_screen_pos(camera_rig, pos) if charm_row != null else -1
			if index < 0 or index >= run.owned_charms.size():
				return false
			_stage_labor_thing(run.owned_charms[index])
		Labor.MODUL:
			var pick := _part_pick_at(pos)
			if pick.is_empty() or int(pick["slot"]) < 0:
				return false
			var part: ComboPart = run.parts_of(String(pick["key"]))[int(pick["slot"])]
			if part == null:
				return false
			_stage_labor_thing(part)
		Labor.KARTEN:
			var workshop: WorkshopView = table_screen.workshop_window
			var pixel := _screen_pixel(pos)
			var uid := workshop.shelf_hover_uid_at(pixel) if workshop != null and pixel.x >= 0.0 else 0
			if uid <= 0:
				return false
			_stage_labor_card(uid)
		_:
			return false
	return true

## Seele: erst die Quelle (sie trägt eine Seele), dann das Ziel.
func _stage_labor_die(die: DieDefinition) -> void:
	if die == null or run.die_in_labor(die):
		_sfx(&"ui_denied")
		return
	if _labor_staged.is_empty():
		if die.essence_id == "":
			_sfx(&"ui_denied")
			return
		_labor_staged.append(die)
		_sfx(&"raster_toggle")
		return
	var source: DieDefinition = _labor_staged[0]
	if die == source:
		_labor_staged.clear()  # die Quelle noch einmal: zurückgenommen
		return
	if die.essence_id == source.essence_id:
		_sfx(&"ui_denied")
		return
	_labor_staged.append(die)
	_finish_labor_pick()

## Charm und Modul: ein Tipp, und die Wahl steht.
func _stage_labor_thing(thing: Object) -> void:
	_labor_staged = [thing]
	_finish_labor_pick()

## Karten: bis sechs, und jede gewählte fliegt SOFORT ins Labor; ein Tipp auf eine gewählte
## nimmt sie zurück.
func _stage_labor_card(uid: int) -> void:
	if _labor_staged.has(uid):
		_unstage_labor_card(uid)
		return
	var pack := run.pack_by_uid(uid)
	var workshop: WorkshopView = table_screen.workshop_window
	if not GameRun.labor_card_valid(pack) or _labor_staged.size() >= Labor.MAX_CARDS \
			or (workshop != null and workshop.press_slot_uids().has(uid)):
		_sfx(&"ui_denied")
		return
	# Wo sie liegt - gemessen, bevor das Magazin ihren Körper abgibt.
	var cell: DataCellView = shelf_cells.get(uid)
	var from: Variant = null
	if cell != null and is_instance_valid(cell) and cell.is_visible_in_tree():
		from = cell.global_transform
	_labor_staged.append(uid)
	_sync_labor_marks()
	labor_body.set_items(_labor_items())
	if from != null and _table_operable():
		labor_body.fly_in(_labor_staged.size() - 1, from)
	_sfx(&"card_lift")
	if _labor_staged.size() >= Labor.MAX_CARDS:
		_finish_labor_pick()

## Eine gewählte Karte fliegt aus dem Labor zurück auf ihren Magazin-Platz und WIRD dort
## wieder die Magazin-Karte (der Rückweg der Walze).
func _unstage_labor_card(uid: int) -> void:
	var index := _labor_staged.find(uid)
	if index < 0:
		return
	_labor_staged.remove_at(index)
	var body := labor_body.release_item(index, self) as DataCellView \
		if labor_body != null and is_instance_valid(labor_body) else null
	labor_body.set_items(_labor_items())
	_release_labor_card(uid)
	_sfx(&"card_lift")
	if body == null:
		return
	if not _table_operable() or not labor_body.visible:
		_free_data_cell(body)
		return
	body.badge_on_face = true
	body.set_body_scale(PackDrawerView.CASSETTE_SCALE)
	# Sie richtet sich im Flug flach - die Lage jeder Magazin-Karte.
	create_tween().tween_property(body, "quaternion", Quaternion(Vector3.UP, -PI * 0.5), CARRY_TIME) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	_cell_returns[uid] = body
	_return_data_cell(body, uid)

## Das Magazin hält gewählte Karten zurück (ihr Platz bleibt, der Körper liegt im Labor).
func _hold_labor_card(uid: int) -> void:
	_labor_held_cards[uid] = true
	var workshop: WorkshopView = table_screen.workshop_window if table_screen != null else null
	if workshop != null and is_instance_valid(workshop):
		workshop.expect_pack_delivery(uid)

func _release_labor_card(uid: int) -> void:
	if not _labor_held_cards.erase(uid):
		return
	var workshop: WorkshopView = table_screen.workshop_window if table_screen != null else null
	if workshop != null and is_instance_valid(workshop):
		workshop.release_pack(uid)

## Rechtsklick oder volle Wahl: steht ein vollständiger Einsatz, fährt die Kamera ans Labor
## zurück und START leuchtet; sonst ist die Wahl verworfen.
func _finish_labor_pick() -> void:
	_labor_picking = false
	if _labor_staged.size() < (2 if _labor_staged_station == Labor.SEELE else 1):
		_labor_staged.clear()
	_zoom_to_mode(CameraRig.Mode.LABOR)

func _drop_labor_pick() -> void:
	_labor_picking = false
	_labor_staged.clear()
	_sync_labor_marks()

## Der GOLD-SAUM der Wahl, je Bild: gewählte Vorrats-Würfel tragen ihn und schweben höher;
## gewählte Karten liegen im Labor, ihr Magazin-Platz ist zurückgehalten. Charm und Modul
## brauchen keinen - ihr Tipp schließt die Wahl sofort. Nur der Wechsel stellt zurück.
func _sync_labor_marks() -> void:
	var dice := {}
	var cards := {}
	for thing in _labor_staged:
		if thing is int:
			cards[thing] = true
		elif _labor_picking and thing is DieDefinition and pool_tray_view != null:
			var seat := pool_tray_view.slot_defs.find(thing)
			if seat >= 0:
				dice[seat] = thing
	for uid: int in _labor_held_cards.keys():
		if not cards.has(uid):
			_release_labor_card(uid)
	for uid: int in cards:
		if not _labor_held_cards.has(uid):
			_hold_labor_card(uid)
	for seat: int in _labor_marked_dice.keys():
		if dice.get(seat) != (_labor_marked_dice[seat] as Dictionary)["def"]:
			_unmark_labor_die(seat, _labor_marked_dice[seat])
			_labor_marked_dice.erase(seat)
	for seat: int in dice:
		if not _labor_marked_dice.has(seat):
			var emitter := _doomed_emitter(seat)
			_labor_marked_dice[seat] = {"def": dice[seat],
				"tint": emitter.tint if emitter != null else Color.WHITE}
		var display := _doomed_display(seat)
		if display != null:
			display.set_edge_tint(LABOR_PICK_RIM)
		var lit := _doomed_emitter(seat)
		if lit != null:
			lit.set_tint(LABOR_PICK_RIM)
		pool_tray_view.set_slot_lift(seat, POOL_PIN_LIFT)

func _unmark_labor_die(seat: int, mark: Dictionary) -> void:
	var def: DieDefinition = mark["def"]
	var display := _doomed_display(seat)
	if display != null and def != null:
		display.set_tint(DiceController.KIND_TINTS.get(def.style_id, Color.WHITE))
	var emitter := _doomed_emitter(seat)
	if emitter != null:
		emitter.set_tint(mark["tint"])
	if pool_tray_view != null and seat != _pin_seat:
		pool_tray_view.set_slot_lift(seat, 0.0)

func labor_staged() -> Array:
	return _labor_staged

func labor_picking() -> bool:
	return _labor_picking

## Die Wahl als Einsatz für GameRun (Indizes erst jetzt, die Dinge können gewandert sein).
func _labor_inputs() -> Dictionary:
	match _labor_staged_station:
		Labor.SEELE:
			if _labor_staged.size() == 2:
				return {"dice": [run.owned_pool.find(_labor_staged[0]),
					run.owned_pool.find(_labor_staged[1])]}
		Labor.CHARM:
			if _labor_staged.size() == 1:
				return {"charm": run.owned_charms.find(_labor_staged[0])}
		Labor.MODUL:
			if _labor_staged.size() == 1:
				for key: String in DiceScoring.HAND_PRIORITY:
					var at := run.parts_of(key).find(_labor_staged[0])
					if at >= 0:
						return {"part": {"key": key, "slot": at}}
		Labor.KARTEN:
			if not _labor_staged.is_empty():
				return {"packs": _labor_staged.duplicate()}
	return {}

# --- START und Abholen ------------------------------------------------------------------

## START bucht zuerst; der Einsatz liegt danach im Arbeitsbereich, und der
## Glückswürfel fliegt herbei und würfelt die gebuchte Seite.
func _on_labor_start_pressed() -> void:
	if run == null or _labor_picking:
		_sfx(&"ui_denied")
		return
	var inputs := _labor_inputs()
	var workshop: WorkshopView = table_screen.workshop_window
	# Wo der Einsatz jetzt steht - gemessen VOR der Buchung, die ihn dort verschwinden läßt.
	var origins := _labor_stake_origins()
	if not run.start_labor_job(inputs):
		_sfx(&"ui_denied")
		_labor_staged.clear()
		return
	_labor_staged.clear()
	# Ein Würfel auf dem Podest geht mit ins Labor: abwählen, sonst stünde er zweimal.
	if workshop != null and is_instance_valid(workshop) \
			and run.die_in_labor(workshop.chosen_die()):
		workshop.clear_choice()
	_labor_roll_face = run.labor_job.die_face
	_labor_roll_started = false
	# Gebucht ist; jetzt fliegt der Einsatz im Trage-Bogen in die Kammer.
	labor_body.set_items(_labor_items())
	if _table_operable():
		for i in origins.size():
			if origins[i] != null:
				labor_body.fly_in(i, origins[i])

## Je Einsatz (Reihenfolge wie _labor_items) sein Weltpunkt am Tisch; null = keiner zu sehen.
func _labor_stake_origins() -> Array:
	var out: Array = []
	for thing in _labor_staged:
		var at: Variant = null
		if thing is DieDefinition and pool_tray_view != null:
			var seat := pool_tray_view.slot_defs.find(thing)
			if seat >= 0:
				at = pool_tray_view.slot_global_position(seat)
		elif thing is Charm and charm_row != null:
			var index := run.owned_charms.find(thing)
			if index >= 0 and index < charm_row.readers.size():
				at = charm_row.readers[index].disk_global_transform().origin
		elif thing is ComboPart:
			for key: String in combo_chips:
				var slot := run.parts_of(key).find(thing)
				if slot >= 0:
					at = (combo_chips[key] as ComboChipView).pin_world(slot)
		# Karten liegen schon im Labor (null = sie fliegen nicht noch einmal).
		out.append(at)
	return out

## Liegt der Glückswürfel auf dem Wurfplatz, würfelt er.
func _sync_labor_roll() -> void:
	if _labor_roll_face < 0 or _labor_roll_started or luck_die_view == null:
		return
	if run == null or run.labor_job == null:
		_labor_roll_face = -1
		return
	if _luck_at != LUCK_LABOR or luck_die_view.carrying():
		return
	_labor_roll_started = true
	luck_die_view.roll_to(_labor_roll_face)

## Der Klick ans Ende: der Würfel liegt sofort auf dem Wurfplatz, mit der gebuchten Seite oben.
func _skip_labor_roll() -> void:
	if luck_die_view == null or not luck_die_view.visible:
		_labor_roll_face = -1
		_labor_roll_started = false
		return
	var face := _labor_roll_face
	_labor_roll_started = true
	if _luck_at != LUCK_LABOR or luck_die_view.carrying():
		_luck_land_hard(LUCK_LABOR)
	luck_die_view.roll_to(face, 0.0)

func _collect_labor() -> void:
	if not run.labor_collectable():
		_sfx(&"ui_denied")  # der Status nennt den Grund (PROJEKTOR FREI MACHEN)
		return
	_settle_labor_flights()
	var job := run.labor_job
	var spots: Array[Transform3D] = []
	for body in labor_body.items():
		spots.append(body.global_transform)
	var seen := _table_operable() and labor_body.visible
	# Die Kopie eines Charms fliegt wie ein gekaufter: ihre Diskette steht vor der Buchung bereit.
	if seen and job.charm != null and not spots.is_empty():
		_labor_copy_disk = CharmDiskView.new(job.charm)
		add_child(_labor_copy_disk)
		_labor_copy_disk.global_transform = spots[0]
	var out := run.collect_labor()
	_drop_labor_copy_disk()  # wer nicht übernommen wurde, ist fort
	if out.is_empty():
		return
	_sfx(&"shop_buy")
	labor_body.set_items(_labor_items())  # die Kammer ist leer, bevor etwas heimfliegt
	if seen:
		_fly_labor_home(out, spots)
	# Würfel, Charm-Kopie, Modul-Kopie (EINBAU) und Karten kommen über ihre Signale an.
	_refresh_dice_trays()

## Nach der Buchung fliegt das Ergebnis heim: Würfel auf ihre Sitze, das Charm-Original in
## seinen Projektor, Karten wie jede Lieferung ins Magazin; bis zur Landung bleibt der Platz
## daheim leer. Das Modul-Original fliegt in sein Fach, seine Kopie geht in den EINBAU.
func _fly_labor_home(out: Dictionary, spots: Array[Transform3D]) -> void:
	match String(out.get("station", "")):
		Labor.SEELE:
			var pair := [out.get("source"), out.get("target")]
			for i in mini(pair.size(), spots.size()):
				var die: DieDefinition = pair[i]
				var seat := _pool_tray_source().find(die)
				if die == null or seat < 0 or pool_tray_view == null:
					continue
				_labor_homing_dice.append(die)
				var ghost := _spawn_deck_ghost(die)
				ghost.global_position = spots[i].origin
				var home := pool_tray_view.slot_global_position(seat)
				_labor_fly(ghost, _labor_arc(ghost, home), func() -> void:
					_labor_homing_dice.erase(die)
					_refresh_dice_trays())
		Labor.CHARM:
			var charm: Charm = out.get("charm")
			var index := run.owned_charms.find(charm)
			if charm_row == null or spots.is_empty() or index < 0 \
					or index >= charm_row.readers.size():
				return
			var disk := CharmDiskView.new(charm)
			add_child(disk)
			disk.global_transform = spots[0]
			_labor_homing_charm = charm
			var tween := disk.carry_to(charm_row.readers[index].disk_global_transform(),
				LABOR_FLY_TIME, LaborBody.FLY_PEAK)
			_labor_fly(disk, tween, func() -> void:
				_labor_homing_charm = null)
		Labor.MODUL:
			var part: ComboPart = out.get("part")
			var key := String(out.get("key", ""))
			var slot := int(out.get("slot", -1))
			if part == null or spots.is_empty() or slot < 0 or not combo_chips.has(key):
				return
			var body := _spawn_pit_part(part, spots[0].origin)
			_labor_homing_part = part
			_sync_combo_sockets(key)
			_labor_fly(body, _labor_arc(body, combo_chips[key].pin_world(slot)), func() -> void:
				_labor_homing_part = null
				_sync_combo_sockets(key))
		Labor.KARTEN:
			var workshop: WorkshopView = table_screen.workshop_window
			var from := table_screen.world_to_pixel(labor_body.output_point())
			for pack: Pack in out.get("cards", []):
				if pack != null and pack.pack_uid > 0:
					_fly_pack_to_magazine(workshop, pack.pack_uid, from,
						PackIconRenderer.COLORS.get(pack.type, CasinoStyle.GOLD_INTENSE))

## Ein schlichter Trage-Bogen für einen Körper ohne eigenen (der Würfel-Geist).
func _labor_arc(body: Node3D, to: Vector3) -> Tween:
	var from := body.global_position
	var hump := maxf(from.y, to.y) + LaborBody.FLY_PEAK - (from.y + to.y) * 0.5
	var tween := create_tween()
	tween.tween_method(func(share: float) -> void:
		if is_instance_valid(body):
			var at := from.lerp(to, share)
			at.y += 4.0 * hump * share * (1.0 - share)
			body.global_position = at, 0.0, 1.0, LABOR_FLY_TIME) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	return tween

## Merkt einen Heimflug; seine Landung (oder der harte Weg) gibt den Körper frei und zeigt
## den Platz daheim wieder.
func _labor_fly(body: Node3D, tween: Tween, land: Callable) -> void:
	var flight := {"body": body, "tween": tween, "land": land}
	_labor_flights.append(flight)
	if tween == null:
		_land_labor_flight(flight)
		return
	tween.finished.connect(func() -> void: _land_labor_flight(flight))

func _land_labor_flight(flight: Dictionary) -> void:
	if not _labor_flights.has(flight):
		return
	_labor_flights.erase(flight)
	var tween: Tween = flight["tween"]
	if tween != null and tween.is_valid():
		tween.kill()
	var body: Node3D = flight["body"]
	if is_instance_valid(body):
		body.queue_free()
	(flight["land"] as Callable).call()

## Der EINE harte Weg der Heimflüge: jeder ist gelandet, nichts bleibt daheim verborgen.
func _settle_labor_flights() -> void:
	for flight in _labor_flights.duplicate():
		_land_labor_flight(flight)
	_labor_homing_dice.clear()
	_labor_homing_charm = null
	_drop_labor_copy_disk()

## Die Kopie aus dem Labor ist der neue Charm, den die Reihe noch nicht kennt: seine
## Diskette fliegt hinein wie eine gekaufte.
func _adopt_labor_copy_disk() -> void:
	if _labor_copy_disk == null or not is_instance_valid(_labor_copy_disk) or charm_row == null:
		return
	for charm: Charm in run.owned_charms:
		if charm.id == _labor_copy_disk.charm.id and charm != _labor_copy_disk.charm \
				and not charm_row.current_charms.has(charm):
			_labor_copy_disk.charm = charm
			_incoming_charm_disks[charm] = _labor_copy_disk
			_labor_copy_disk = null
			return

func _drop_labor_copy_disk() -> void:
	if _labor_copy_disk != null and is_instance_valid(_labor_copy_disk) \
			and _labor_copy_disk.get_parent() == self:
		_labor_copy_disk.queue_free()
	_labor_copy_disk = null

## Der harte Weg: keine Wahl, kein Wurf, der Glückswürfel zu Hause, der Körper im Endzustand.
func _labor_reset_hard() -> void:
	_drop_labor_pick()
	_settle_labor_flights()
	_labor_roll_started = false
	if _labor_roll_face >= 0:
		_labor_roll_face = -1
		if _luck_at == LUCK_LABOR:
			_luck_die_home_hard()
	_labor_hard = true
	if labor_body != null and is_instance_valid(labor_body):
		labor_body.settle_hard()

#endregion
