extends Node3D
## Spielablauf-Koordinator: Rundenziele, Shop, Würfel-Pool und UI-Verdrahtung.
##
## Kernregeln: Der Pool hat fest GameRun.POOL_SIZE Würfel und liegt im Pool-Tray;
## gezogen wird in Pool-Reihenfolge, direkt von den Sitzen in den Wurf. "Nehmen"
## wertet die AUSGEWÄHLTEN Würfel als Hand und legt alle 6 ab; die Auswahl
## schützt außerdem vor dem nächsten "Neu würfeln" (nur ungeschützte Slots
## bekommen frisch gezogene Würfel). Farkle: bringt ein Neu-Würfeln nicht
## strikt mehr Punkte, wird die Hand ohne Punkte verworfen (der erste Wurf
## einer Hand kann nie farkeln). Die Runde endet, sobald der Rundenstand das
## Ziel erreicht - oder der Pool leer ist (Game Over); der Rest des Pools wird
## als kleinere Hand ausgespielt.

@export var throw_force: float = 50.0 * DieBuilder.ROLL_TEMPO
@export var spin_strength: float = 14.0 * DieBuilder.ROLL_TEMPO
@export var rest_linear_threshold: float = 0.15 * DieBuilder.ROLL_TEMPO
@export var rest_angular_threshold: float = 0.15 * DieBuilder.ROLL_TEMPO
@export var rest_time_required: float = 0.2 / DieBuilder.ROLL_TEMPO

const HAND_SIZE := RoundEngine.HAND_SIZE

## Auszahlungs-Animation der Rundenbonus-Zeilen im Hub.
const PAYOUT_FLASH_DURATION := 0.3
const PAYOUT_TEXT_HOLD_DURATION := 0.35
## Charms zahlen langsamer als Würfel - jeder Posten soll einzeln lesbar sein.
const CHARM_PAYOUT_STEP_INTERVAL := 0.45
## Start-Takt der Frankiermaschinen-Salve: die Meteore starten dicht
## hintereinander, ohne auf die vorige Ankunft zu warten.
const STAMP_METEOR_GAP := 0.18
## Flugzeit eines Stempel-Körpers an seinen Lager-Platz.
const STAMP_HOME_TIME := 0.6
## Pendel-Schwung: verlorener Mult steigt in Warnrot auf, gewonnener in Gold.
const PENDULUM_LOSS_COLOR := Color(1.0, 0.35, 0.3)
const PENDULUM_SWING_FONT := 0.7

## Energie-Licht fährt violett.
const ENERGY_COMET_COLOR := CasinoStyle.ENERGY


## Würfel-Blitz beim Auszahlen: schneller Anstieg auf überstrahltes Gold plus
## Größen-Pop, langsameres Abklingen - die Blitze überlappen wie eine Welle.
const DIE_FLASH_PEAK_COLOR := Color(1.9, 1.55, 0.6)
const DIE_FLASH_RAMP_UP := 0.07
const DIE_FLASH_RAMP_DOWN := 0.38
const DIE_FLASH_SCALE := 1.25

## Ruhefarbe der Tisch-Texte: leicht ÜBERHELLES Weiß (> 1.0), damit sie mit dem
## Szenen-Glow dezent leuchten; beim Aufleuchten wechseln sie auf das Gold.
const PAYOUT_LABEL_BASE_COLOR := Color(1.35, 1.35, 1.3)
const PAYOUT_LABEL_GLOW_COLOR := Color(2.1, 1.7, 0.15)

## Der SAUM eines Hebebühnen-Lochs um das Slotraster: ein halber Platz ringsum.
const TRAY_PIT_SEAM := DiceTrayView.SPACING * 0.5
## So weit ragt die Oberseite der SITZENDEN Vorrats-Würfel im Runden-Park über die
## Fläche; die Park-Tiefe rechnet _pool_park_depth daraus.
const POOL_SEATED_PROUD := 0.25
## Der HEIMWEG nach der Hand: je Würfel ein Trage-Bogen von der Grube an seinen Sitz, gestaffelt.
const DICE_HOME_TIME := 0.3
const DICE_HOME_STAGGER := 0.035
const DICE_HOME_LIFT := 1.6
const DICE_HOME_HUMP := 2.8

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
const HUB_LID_IN := 0.3  # so weit greift der Deckel über Grube und Hub; dort beginnt der Schacht
## Der Flansch des Deckelrahmens um Grube und Hub (Welt).
const HUB_FLANGE := 0.7
## Die Gewinntafel rechts der Grube (Welt-Breite); so hoch wie die Mulde.
const POT_TABLE_WIDTH_WORLD := 11.0
const HUB_WIDTH_WORLD := 28.5
## So weit steht die Theke links vor der Kante der Kombinationen: Luft zum Hub.
const SHOP_LEFT_WORLD := 0.8
const HUB_BASE_HEIGHT_WORLD := 30.0  # ohne das Wachstum bis zur Grube (_hub_grow)
const REROLL_ODDS_BUDGET_USEC := 5000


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

## Wuchs-Faktor des Wett-Tresens: die Fenster-
## EINHEIT ist seine eigene Breite (SideBetPanel: size.x/UNIT_DIV), also wachsen
## Plots, Fassungen, Löcher UND Schrift gemeinsam um dieses Maß.
## Fuge zwischen Wetten, Chips und Energie als Anteil der Layout-Breite.
const STATION_GAP_SHARE := 0.011
const WETTEN_ROOM := 1.3

## Ein Würfel schwebt über der Werkbank wie ein Tray-Würfel, auf derselben Höhe
## und über derselben Stasis-Station - er liegt nicht auf, er steht IM Feld.
const ENGRAVE_HOVER := DiceTrayView.FLOAT_HEIGHT

## DER TRAGE-BOGEN: was der SPIELER bewegt, fliegt ÜBER dem Tisch -
## Lager <-> Leser ist ein Spieler-Zug.
const CARRY_TIME := 0.45
const CARRY_PEAK := CardPackView.RAW_HEIGHT * 1.2
## Die zwei Sitze, auf denen ein Trage-Bogen endet - danach richtet sich sein
## harter Endzustand.

## Zähl-Animation beim Nehmen (siehe _play_take_animation).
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
## Die Würfel-Auskunft (DieInfoBand, EINE Zeile) IM Gruben-Screen, zwischen Netz-Feld und Grubenwand.
const PIT_HINT_INSET_X := 3.85  # Leistenmitte, im Oval der Mulde
const PIT_HINT_HALF_X := 0.75   # halbe Leistenhöhe (Welt-X)
const PIT_HINT_HALF_Z := 7.2  # halbe Leistenbreite (Welt-Z), im Oval der Mulde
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

const SHELL_FLY_DURATION := 0.2

## Reihe der geschützten Würfel am oberen Grubenrand: nah an der Mitte und eng
## gestellt, damit eine volle 6er-Reihe nicht in der elliptischen Wand steckt.
const PIT_TOP_ROW_X := 4.0
const PIT_TOP_ROW_SPACING := 3.0

## Nach dem Ausrollen gleiten ALLE Würfel in die Zähl-Reihe (PitRow), über dem Netz-Feld.
const LINEUP_DURATION := 0.35

## Verschiebung des Grubenzooms Richtung Charms (+X = Screen-oben); waagerecht steht die Grube mittig.
const PIT_ZOOM_UP := 1.9

## Mausrad-Navigation: EIN Rad-Schritt = EINE Zoomstufe, also genau die Fahrten,
## die auch Klick und Rechtsklick auslösen - die Zoom-Distanzen sind gerechnet
## (Texturauflösung, gerahmte Rechtecke) und vertragen kein freies Heranfahren.
## Trackpads melden Bruchteile in factor, darum wird bis zu einer vollen Kerbe
## gesammelt; ein Richtungswechsel verwirft das Angesammelte.
const WHEEL_STEP_THRESHOLD := 1.0
var wheel_accum := 0.0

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
## ein voller Stapel ins Regal, damit die Prägebank ohne
## Einkaufsrunden geprüft werden kann.
var test_engravings_button: Button
const TEST_PACK_COUNT := 20
## Die Testlieferung würfelt auf der höchsten Stufe - sonst taugt sie nicht zum Testen.
const TEST_PACK_TIER := GameRun.TIER_MAX

var charm_library: CharmLibraryView
@onready var hand_label: Label = $UI/HandLabel

## Der Shop lebt als Neon-Panel auf der Hub-Fläche (ohne Screen-Mesh als
## Fenster-UI); scene_root spricht ihn nur über open()/closed an.
var charm_shop: ShopController
var debug_parts: DebugPartsView
## Die Ladungs-Bank in der Geld-Ecke - das physische Gegenstück der ⚡-Börse.
var energy_bank: EnergyBankView
var _energy_bank_px := Rect2()
## Klickzone des Schwarzmarkt-Fensters; erst mit der Entdeckung anfassbar.
var secret_shop_click_zone: StaticBody3D
## Das Boss-Angebot auf dem Grubenboden; es erscheint beim Grubenzoom, solange es liegt.
## Bis zur Entscheidung ruhen die Rundenbeginn-Wirkungen und der Wurf ist gesperrt.
var boss_offer_view: BossOfferView
var pit_bet_offer_view: PitBetOfferView
## Die Runde ist festgezurrt: der Boss ist entschieden bzw. der erste Wurf ist gefallen.
## Bis dahin bleibt die Werkbank offen (siehe _dice_editing_locked), danach sind die Würfel tabu.
var round_committed := false
## Das Regal verkauft noch im Vorlauf der Runde: gesetzt mit FERTIG, gelöscht mit der
## Entscheidung bzw. dem ersten Wurf - dasselbe Fenster wie die Werkbank.
var shop_reopen_allowed := false
## Rand des Rückblicks und des Boss-Angebots als Anteil der Grubenbreite (rundum gleich).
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

@onready var game_over_panel: Panel = $UI/GameOverPanel
@onready var game_over_label: Label = $UI/GameOverPanel/VBoxContainer/GameOverLabel
@onready var game_over_reset_button: Button = $UI/GameOverPanel/VBoxContainer/GameOverResetButton

@onready var pool_tray_view: DiceTrayView = $PoolTrayView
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
var workshop_click_zone: StaticBody3D
var chips_click_zone: StaticBody3D
var bank_click_zone: StaticBody3D
var house_bank: TableBankView
var jukebox_click_zone: StaticBody3D
var jukebox: JukeboxView
var table_body: TableBodyView
var _jukebox_restored := false
## Ein gedrücktes Cover (Song) und wo der Druck begann; erst ab JUKEBOX_DRAG_PX wird gezogen.
var _jukebox_press := -1
var _jukebox_press_at := Vector2.ZERO
var _jukebox_dragging := false
const JUKEBOX_DRAG_PX := 8.0
## Brett, Leser und Info-Spalte (Display-Pixel): Ziel der Nahsicht und zugleich die
## Fläche, auf der ein Doppelklick sie öffnet und schließt.
var workshop_close_rect := Rect2()
## Letzter weitergereichter Display-Pixel (relative-Feld der Motion-Events).
var last_screen_pixel := Vector2(-1, -1)

## Generation der laufenden Prägung.
var _press_gen := 0
## Läuft gerade eine Prägung?
var _transferring := false
## Stempel, die beim nächsten Abgleich auf ihrem Lager-Platz ERSCHEINEN (die eine Ankunft des
## Lagers, wer auch immer liefert; uid -> true).
var _rising_packs: Dictionary = {}
## uid → Körper (Riegel oder gläserner Stempel), der gerade selbst ins Lager fliegt.
var _flying_stamps: Dictionary = {}
## Die Pakete, die der laufende Einsatz gleich verzehrt (gefragt vor der Buchung).
var _bet_stake_packs: Array[Pack] = []
## Das STEMPELLAGER: das Pult und je gelagertem Stempel EIN StampStick (uid -> Riegel). Ein
## Riegel gehört immer genau einem von store_stamps, _bench_stamps und _bench_stamps_homing.
var store_body: StampStoreBody
var store_stamps: Dictionary = {}
## Die PAKET-WANNEN der Theke: je belegtem Platz eine LIEGENDE Hülle bzw. Karte
## (Platz-Index -> Körper). Das Regal meldet den Stellplatz, die Körper gehören scene_root.
var shop_pack_cells: Dictionary = {}
## Identität des Pakets je Platz: ein Nachschub bringt neue Körper.
var _shop_pack_keys: Dictionary = {}
var _shop_pack_gen := 0
## Die Wannen wechseln überlappend, je Wanne um diesen Versatz später.
const SHOP_PACK_STAGGER := 0.05
## Das GERÄT je Paket-Platz (Platz -> ShopPlaceBody): Schild, Kragen, Torkasten, Rolltor.
## Es steht fest; die Ware wechselt unter dem geschlossenen Tor.
var shop_place_bodies: Dictionary = {}
## Dasselbe Gerät je Charm-Platz (Platz -> ShopPlaceBody).
var shop_charm_bodies: Dictionary = {}
## Der Charm, den eine Charm-Wanne gerade zeigt (Platz -> Charm oder null): er wechselt nur
## unter dem geschlossenen Tor.
var _shop_charm_shown: Dictionary = {}
## Das PATCH-FELD: je Platz ein Gerät (ShopPlaceBody) und die liegende Kachel (Platz -> PatchTileBody).
var shop_patch_bodies: Dictionary = {}
var shop_patch_tiles: Dictionary = {}
## Der Patch, den eine Patch-Wanne zeigt (Platz -> Patch oder null); wechselt nur unter dem Tor.
var _shop_patch_shown: Dictionary = {}
## Die fliegende Kachel eines Kaufs: {tile, tween, home, run} oder {}.
var _patch_flight: Dictionary = {}
const PATCH_FLIGHT_TIME := 1.0
const PATCH_FLIGHT_PEAK := 6.0
const PATCH_DOCK_HOLD := 0.9
const PATCH_HOVER_GLOW := 1.7
## Die VERTIEFUNG je Paket-Platz der Theke.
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
## Lichtleisten (tools/gen_pit_skin.py). JEDE Grube des Tisches trägt sie - Wett-Tresen und Theke -, damit keine Vertiefung anders liest als die nächste.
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

## Die WÜRFEL-HEBEBÜHNE (siehe die Region "Die WUERFEL-BUEHNE"): der Vorrat auf seinem Platz.
var pool_shaft: LiftShaftView = null
## Steht das Pool-Tray oben auf dem Tisch? Ab dem Zurren der Runde ist es der TRÄGER
## im offenen Pit - sichtbar, nur tiefer. EIN Schreiber, alle fragen ihn.
var _pool_standing := true
## Sein Heimat-Ort - gemerkt, bevor er das erste Mal fährt; die Fahrt schreibt an
## global_position, gemessen wäre er danach falsch.
var _pool_tray_home := Vector3.ZERO
## Der eingefrorene Grundriß des offenen Pits ({at, half}). Neu gemessen ließe ein
## Würfelkauf mitten in der Runde das Loch unter dem Träger springen.
var _pool_parked_field: Dictionary = {}
## So viele Sitze hat der Vorrat in dieser Runde: Phönix und Bumerang hängen Blöcke an den
## Stapel, ihre Würfel sitzen aber weiter auf ihrem eigenen Platz (_seat_of).
var _round_seat_count := 0
## Würfel auf dem Heimweg (def-Instanz -> {body, tween}); ihr Sitz bleibt leer, bis sie landen.
var _dice_flying: Dictionary = {}
## Die Lauf-/Generationsmarke der Bühnen-Zeremonien - jeder Abbruch dreht sie weiter.
var _tray_stage_gen := 0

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
## Die zurückgehaltenen Gewinn-Pakete: sie erscheinen erst NACH dem Kassieren im Lager.
var _payout_packs: Array[int] = []
## Was beim Kassieren noch als Licht an sein Ziel reist: je Wette {bet, money, energy}.
var _payout_claims: Array[Dictionary] = []
## Die Körper, die gerade VERSINKEN - freigegeben am Ende ihres Band-Schritts, und vom
## EINEN Aufräum-Pfad, falls er sie dort überholt.
var _payout_leaving: Array = []
## Laufende Nummer der Ablage - nur die jüngste räumt sie ab.
var _payout_gen := 0

## Der SCHWARZMARKT als Bauteil (seit 2026-11-26): Gehäuse und zwei Schubfächer, dazu
## der Inhalt seines INFO-DISPLAYS.
var secret_body: SecretShopBody
var secret_info: SecretShopInfoView
## Das Fach, dessen Ware gerade gebucht wird (-1 = keins), und wo ihr Licht startet.
var _secret_buying := -1
var _secret_depart_px := Vector2(-1, -1)
## Der nächste Abgleich stellt hart (Laufwechsel); der zuletzt gesehene Neuwurf-Stand.
var _secret_hard := true
var _secret_rolls_seen := 0
## Was das INFO-DISPLAY zeigt ({} = Ruhe; sonst {kind, index, key} wie ShopController.hit_at,
## ein Schubfach als kind "bay") und bis wann es ohne Zeiger verweilt.
var _secret_info_src: Dictionary = {}
var _secret_info_until := 0.0
const SECRET_INFO_LINGER := 0.5

## Der Stempel, den der Zeiger gerade im Lager anhebt (0 = keiner).
var _hovered_pack_uid := 0

var phase: Phase = Phase.IDLE
var has_rolled_current_hand: bool = false
## Punkte der laufenden Runde: steht in GameRun.round_points (dort bucht advance_round sie).
var hand_total: float:
	get:
		return run.round_points if run != null else 0.0
	set(value):
		if run != null:
			run.round_points = value

var displayed_points: float = 0.0  # läuft hand_total animiert hinterher
var points_tween: Tween

## Der persistente Zustand des Spiellaufs (siehe GameRun) - bei jedem Neustart
## frisch erzeugt und an Shop/Gravur-Station gereicht.
var run: GameRun

var hands_taken_this_round: int = 0
var phoenix_used_this_round: bool = false

var round_pool_kinds: Array[DieDefinition] = []  # feste Zieh-Reihenfolge der Runde
## Kurzarbeit: die vom Stapel-Ende gestrichenen Würfel - sie kehren erst mit dem Rundenende zurück.
var next_draw_index: int = 0
var active_kinds: Array[DieDefinition] = []  # aktuell den 6 Slots zugewiesen

var last_throw_was_reroll: bool = false
## Slots des LETZTEN Wurfs - die Fumble-Umrisse blinken nur bei diesen.
var last_thrown_slots: Array[int] = []
var pre_reroll_values: Array[int] = []  # Werte VOR dem Neu-Würfeln (Farkle-Vergleich)
var pre_reroll_materials: Array[String] = []
var pre_reroll_essences: Dictionary = {}  # Essenzen VOR dem Neu-Würfeln
var pre_reroll_essence_links: Dictionary = {}  # Röntgen-Glieder VOR dem Neu-Würfeln
var pre_reroll_levels: Dictionary = {}  # Material-Zustände VOR dem Neu-Würfeln
var pre_reroll_phosphor: Dictionary = {}  # Phosphor-Speicher VOR dem Neu-Würfeln
var pre_reroll_phosphor_mult: Dictionary = {}  # dito für den Mult-Speicher
var pre_reroll_order: Array[int] = []  # angesagte Reihenfolge VOR dem Neu-Würfeln
## Für Undo und Rollback: Seiten, Wahl und Lage der Würfel VOR dem Neuwurf.
var pre_reroll_faces: Array[int] = []
var pre_reroll_selected: Array[bool] = []
var pre_reroll_poses: Array[Transform3D] = []
## Was GameRun.note_throw beim Landen braucht: Seiten und Ansage vor dem Wurf.
var _throw_faces_before: Array[int] = []
var _throw_order_before: Array[int] = []
var _part_energy_shown := 0
## Vom Spieler gelegte Zählreihenfolge der liegenden Würfel (Slot-Indizes).
## Jeder Wurf setzt sie auf die kanonische Reihe zurück; Ziehen permutiert sie,
## und die Reihe in der Grube wird DARAUS gerendert - nie umgekehrt.
var player_order: Array[int] = []

# Zustand der Effektkatalog-Charms (ctx-Schlüssel siehe CharmEffects):
var rerolls_this_hand: int = 0  # Anker
var taken_dice_this_round: int = 0  # gewählte Würfel aller Hände (Nebenwetten)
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
var round_best_hand_score: float = 0.0   # höchster Einzel-Hand-Score
var round_first_hand_score: float = 0.0  # Wertung der ERSTEN Hand (einmal gesetzt)
var round_farkled: bool = false
var round_combo_keys: Dictionary = {}   # Kombination -> wie oft genommen
var round_combo_repeated: bool = false  # eine Sorte zweimal genommen
var round_high_hand: bool = false       # Hand aus 3+ Würfeln mit je 6+ Augen
var round_max_hand_dice: int = 0        # größte genommene Hand
var round_full_combos: int = 0         # Hände mit einer Kombination aus sechs Würfeln
var round_blind_hand: int = 0          # die Hand, mit der der Blind stand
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

## Umlegen der Zählreihenfolge in der Grube: Druck merkt sich den Würfel, erst
## der Weg entscheidet zwischen Auswahl-Klick und Ziehen (EINFÜGE-Semantik - die
## anderen rücken auf, wie in Balatro).
## Umlegen im Pool-Tray (-1 = keine Geste). Auch hier entscheidet erst der Weg
## zwischen Klick (Station öffnen) und Ziehen (Plätze tauschen).
var tray_drag_index: int = -1
## Block-Tausch am Seitenband der Fassung: gegriffene Reihe und die unter dem Zeiger (-1 = keine).
var block_drag_row := -1
var block_drag_over := -1
var _block_posed := {}
var tray_drag_start_pos: Vector2
var tray_is_dragging: bool = false
var tray_drag_ghost: Node3D
var pit_drag_index: int = -1
var pit_drag_start_pos: Vector2
var pit_is_dragging: bool = false

## Umsortieren der Tisch-Charms per Ziehen (gleiche Klick-oder-Drag-Logik).
var charm_drag_index: int = -1
## Die DISKETTEN-Körper außerhalb der Reihe: gekauft und unterwegs (Charm -> Körper, die
## Reihe übernimmt sie in set_charms), im Laden (Charm -> Körper), am Schwarzmarkt-Sitz,
## und die eine ausgeworfene samt ihrer Sektion.
var _incoming_charm_disks := {}
var _shop_charm_disks := {}
var _shop_charm_projectors: Array[CharmProjectorView] = []
## Der gekaufte Projektor des Schwarzmarkts auf dem Weg zum Port.
var _flying_projector: CharmReaderView
var secret_trenches: Array[PackPitView] = []
const PROJECTOR_CARRY_TIME := 0.7
const PROJECTOR_CARRY_PEAK := 6.0
var _charm_sinking: CharmDiskView
var _charm_shaft: LiftShaftView
## Ein Verkauf läßt das Geld am Laufwerk starten statt am Hub (INF = Hub).
var _money_comet_origin := Vector2.INF
## Das Geld des Topfs ist gebucht, das Tray füllt sich aber erst, wenn die Chips vom Glas gehen.
var _pot_money_held := false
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
	# Der Heimat-Ort des Vorrats steht schon in der Szene - die Werkbank mißt gleich an ihm.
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
			Vector2(DicePit.PLAY_HALF_X, DicePit.PLAY_HALF_Z), DicePit.PLAY_HALF_X * 0.8)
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
	for prop: Node in [pool_tray_view, dice_shell]:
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
		table_screen.world_to_pixel(_hub_center()),
		Vector2(HUB_WIDTH_WORLD * ppw, _hub_height() * ppw), true)
	_setup_hub_zoom()
	_refresh_hub_info()
	# Gruben-Fenster: der Rahmen zeichnet EXAKT die Kollisionslinie der
	# Energiewände nach (±PIT_HALF um die Grubenmitte, Eckenrundung der Wände).
	# Das Fenster der Grube ist die MULDE im Graphit-Rahmen; Fassung und Schacht messen am ganzen Loch.
	var open_a := table_screen.world_to_pixel(DicePit.PIT_CENTER + Vector3(DicePit.OPEN_HALF_X, 0.0, -DicePit.OPEN_HALF_Z))
	var open_b := table_screen.world_to_pixel(DicePit.PIT_CENTER + Vector3(-DicePit.OPEN_HALF_X, 0.0, DicePit.OPEN_HALF_Z))
	table_screen.place_pit_window(Rect2(open_a, Vector2.ZERO).expand(open_b), 0.0, true)
	_setup_chip_frames(pit_rect)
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
	table_screen.log_action_button.pressed.connect(_on_log_button_pressed)

	# Rechts NEBEN der Grube der Wett-Tresen, dann das Chip-Tray. Der Tresen ist die Knopf-Spalte und meldet seine Maße selbst
	# (SideBetPanel.preferred_units); der Zuschnitt wächst um WETTEN_ROOM, und weil die
	# Fenster-Einheit die eigene Breite ist, wachsen Plots, Löcher und Schrift gemeinsam mit.
	var pit_r := Rect2(table_screen.pit_window.position, table_screen.pit_window.size)
	var win_size := SideBetPanel.preferred_units() \
		* (table_screen.cluster_anchor_rect.size.x / 100.0) * WETTEN_ROOM
	# Nie höher als die Grube — der Tresen ist ihr Beiwerk, kein Turm.
	win_size.y = minf(win_size.y, pit_r.size.y)
	# Links neben jedem Wett-Chip steht sein Einsatz-Halter: der Tresen rückt um ihn
	# nach rechts, und alles rechts von ihm rückt mit.
	var holder_room := maxf((BetChipBody.reach() + BET_HOLDER_CLEAR_WORLD) * ppw
		- win_size.x * SideBetPanel.MARGIN_UNITS / SideBetPanel.UNIT_DIV, 0.0)
	var station_gap := TableScreen.LAYOUT_SIZE.x * STATION_GAP_SHARE
	_setup_expansion_field()
	_setup_pot_views()
	# Direkt neben dem Deckelrahmen die Gewinntafel, dahinter der Tresen samt allem rechts von ihm.
	var frame_end := maxf(pit_rect.end.x, table_screen.hub.position.x + table_screen.hub.size.x) + HUB_FLANGE * ppw
	var pay_rect := Rect2(Vector2(frame_end + TableScreen.PIT_SIDE_GAP, pit_r.position.y),
		Vector2(POT_TABLE_WIDTH_WORLD * ppw, pit_r.size.y))
	table_screen.place_pot_table_window(pay_rect)
	var win_pos := Vector2(pay_rect.end.x + TableScreen.PIT_SIDE_GAP + holder_room, pit_r.end.y - win_size.y)
	table_screen.place_side_bet_window(Rect2(win_pos, win_size))
	_setup_side_bets_zoom()
	# Wurf und Auszahlung hängen am Fenster (einmalig verdrahtet - es überlebt
	# Run-Wechsel, nur sein run wird neu gesetzt).
	table_screen.side_bet_window.bet_selected.connect(_on_side_bet_selected)
	table_screen.side_bet_window.bet_placed.connect(_on_side_bet_placed)

	# Dahinter das CHIP-TRAY, genau so groß wie der Tresen.
	var side_r := Rect2(table_screen.side_bet_window.position, table_screen.side_bet_window.size)
	var t_rect := TreasureChestView.placed_beside(side_r, station_gap)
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
	# Die AKKU-BANK eine Fuge rechts neben dem Tray; Klickzone und Station CHIPS rahmen
	# Tray und Bank.
	var chips_rect := t_rect
	var bank_x := t_rect.end.x + TableScreen.LAYOUT_SIZE.x * STATION_GAP_SHARE
	_energy_bank_px = Rect2(Vector2(bank_x, t_rect.position.y),
		Vector2(maxf(minf(t_rect.size.x * ENERGY_BANK_WIDTH_SHARE,
			_station_limit_x(t_rect) - bank_x), 0.0), t_rect.size.y))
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

	# Die THEKE (Regal + Schwarzmarkt) als Bauteil: in der Spalte des Kombi-Clusters, unten
	# bündig mit dem Hub und bis knapp unter die Kombinationen, in Welt-Maßen.
	var hub_r := Rect2(table_screen.hub.position, table_screen.hub.size)
	var secret_rect := Rect2(Vector2(table_screen.cluster_anchor_rect.position.x - SHOP_LEFT_WORLD * ppw,
			hub_r.end.y - SecretShopView.UNITS.y * ppw),
		SecretShopView.UNITS * ppw)
	table_screen.place_secret_shop_window(secret_rect)
	secret_shop_click_zone = _screen_zoom_zone("SecretShopClickZone", secret_rect,
		camera_rig.configure_shop_target)
	camera_rig.configure_shop_target(table_screen.pixel_to_world(secret_rect.get_center()),
		secret_rect.size / ppw * 0.5)
	_setup_secret_body()

	# Werkstatt: unter dem Pool, linksbündig mit ihm, rechts daneben die Prägebank. Alle Kanten leiten sich aus den echten
	# Pool-Slot-Positionen ab.
	var pool_bounds := Rect2()
	var first_pool_slot := true
	for i in pool_tray_view.slot_roots.size():
		var seat := pool_tray_view.global_position + pool_tray_view.field_offset(i)
		var slot_px := table_screen.world_to_pixel(seat)
		pool_bounds = Rect2(slot_px, Vector2.ZERO) if first_pool_slot else pool_bounds.expand(slot_px)
		first_pool_slot = false
	# Slot-Mitten -> Außenkante, ringsum: je eine halbe Spaltenbreite Saum.
	var slot_half := DiceTrayView.SPACING.y * ppw * 0.5
	pool_bounds = pool_bounds.grow(slot_half)
	_pool_seam_px = slot_half  # dieselbe Naht trennt den Streifen von der Reihe

	# Rechts am Pool die Prägebank.
	_pool_row_px = pool_bounds
	var corner := _place_workshop_strip()
	_place_pit_net_field()
	_setup_deck_glass()
	_setup_screen_spill_lights(corner)

## Netz-Feld der Grube über der Erklärleiste: seine Zellen sind so groß wie die der
## Netze der Prägebank; die Aktions-Knöpfe flankieren es.
func _place_pit_net_field() -> void:
	var hint_cx := DicePit.PIT_CENTER.x - PIT_HINT_INSET_X
	var hint_a := table_screen.world_to_pixel(Vector3(
		hint_cx + PIT_HINT_HALF_X, 0.0, DicePit.PIT_CENTER.z - PIT_HINT_HALF_Z))
	var hint_b := table_screen.world_to_pixel(Vector3(
		hint_cx - PIT_HINT_HALF_X, 0.0, DicePit.PIT_CENTER.z + PIT_HINT_HALF_Z))
	var hint := Rect2(hint_a, Vector2.ZERO).expand(hint_b)
	table_screen.place_pit_net_hint(hint)
	var cell := table_screen.press_bench.cell_size()
	var size := DieNetView.net_size(cell) + Vector2.ONE * cell * PIT_NET_PAD_CELLS * 2.0
	var bottom := hint.position.y - PIT_NET_HINT_GAP * table_screen.pixels_per_world()
	var cz := table_screen.world_to_pixel(DicePit.PIT_CENTER).x
	var frame := Rect2(Vector2(cz - size.x * 0.5, bottom - size.y), size)
	var net := TableScreen.pit_net_fit(frame, cell, _pit_row_low_px(false), PIT_NET_PAD_CELLS)
	table_screen.place_pit_info_bar(net["field"], float(net["cell"]))
	# Die Knöpfe flankieren den vollen Rahmen: das kleinere Netz rückt sie nicht.
	table_screen.place_pit_actions(frame)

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
	var furniture: Array = [["POOL", _pool_feeder_px(), PcbDeckView.KIND_POOL]]
	table_screen.bake_deck(furniture, reserved)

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
## Die PRÄGEBANK samt Streifen in Display-Pixeln (Bank-Kette aus drum_layout).
var _bank_px: Dictionary = {}

## Der EINE Schreiber der WERKSTATT: die Kette (WorkshopView.drum_layout) - die PRÄGEBANK
## rechts am Pool, darunter Matrix und Info, darunter das STEMPELLAGER -, Loch, Klickzone und
## die beiden Kamera-Rahmen. Das Fenster des Lagers endet auf der Hub-Unterkante. Idempotent. Gibt die Ecke zurück, an der das Spill-Licht misst.
func _place_workshop_strip() -> Rect2:
	var workshop: WorkshopView = table_screen.workshop_window
	var u := _workshop_unit()
	# Die sichtbare Unterkante des Hubs ist die Außenkante seines Deckelrahmens.
	var hub_bottom := table_screen.hub.position.y + table_screen.hub.size.y \
		+ _world_len_px(ChipFrameView.LID_OUT)
	var frame := WorkshopView.drum_layout(_pool_row_px, _die_edge_px(), u, hub_bottom,
		_world_len_px(PoolFeederFrame.TOP),
		float(TableScreen.RESOLUTION.x) - WORKSHOP_RIGHT_MARGIN)
	_bank_px = frame["bank"]
	var bounds: Rect2 = frame["bounds"]
	if workshop != null:
		# Die Maße ZUERST: das Fenster legt seine Kette damit aus.
		workshop.unit_px = u
		workshop.die_face_px = _die_face_px()
		workshop.drum_frame = frame
	table_screen.place_workshop_window(bounds)
	table_screen.place_press_bench(_bank_px)
	_place_press_bench_body()
	_place_digit_matrix_body()
	var quiet: Array[Rect2] = []
	# Ruhig liegt nur, was die Bank wirklich belegt: Brett samt Steigleitung, Tasten, Band, Info; die Matrix ist ein Möbel.
	var bank_bench: Rect2 = _bank_px["bench"]
	var bank_board: Rect2 = _bank_px["board"]
	quiet.append(Rect2(bank_bench.position, Vector2(bank_board.end.x - bank_bench.position.x,
		bank_bench.size.y)).grow(u))
	for part: String in ["keys", "band", "info", "digits", "done"]:
		quiet.append((_bank_px[part] as Rect2).grow(u))
	quiet.append((frame["store"] as Rect2).grow(u))
	table_screen.store_rect = frame["store"]
	var bench_rect := workshop.bench_rect() if workshop != null else bounds
	bench_rect = bench_rect.merge(_bank_px["bench"])
	# Das Lager endet auf der Hub-Unterkante.
	var window_end := (frame["store_window"] as Rect2).end.y
	if window_end > hub_bottom + 0.5:
		push_warning("Lager-Fenster reicht unter den Hub: %.1f gegen %.1f px"
			% [window_end, hub_bottom])
	if (frame["store"] as Rect2).end.y > float(TableScreen.RESOLUTION.y):
		push_warning("Lager reicht über den Displayrand: %.1f px"
			% (frame["store"] as Rect2).end.y)
	if bench_rect.end.x > float(TableScreen.RESOLUTION.x) - WORKSHOP_RIGHT_MARGIN:
		push_warning("Werkstatt reicht über die Anzeige: %.1f px" % bench_rect.end.x)
	table_screen.set_deck_quiet_rects(quiet)
	if workshop != null:
		_place_store_body(workshop)
	_free_own_child("WorkshopClickZone")  # eine Neuplatzierung ersetzt sie
	var hits: Array[Rect2] = workshop.hit_rects() if workshop != null \
		else [bench_rect] as Array[Rect2]
	workshop_click_zone = _screen_zoom_zone("WorkshopClickZone", hits[0],
		camera_rig.configure_workshop_target)
	for i in range(1, hits.size()):
		if hits[i].size.x > 0.0 and hits[i].size.y > 0.0:
			_add_zone_shape(workshop_click_zone, hits[i])
	# Die Weitsicht rahmt die ganze Werkstatt, die Nahsicht nur die Bank.
	var seam := _pool_seam_px
	var station := bench_rect
	if station.end.x > float(TableScreen.RESOLUTION.x):
		push_warning("Werkstatt-Station reicht über die Anzeige: %.1f px" % station.end.x)
	var corner := station.grow(seam * 0.5)
	camera_rig.configure_workshop_target(table_screen.pixel_to_world(corner.get_center()),
		_world_half(corner), DiceTrayView.FLOAT_HEIGHT
		+ DiceTrayView.DIE_SCALE * DieBuilder.HALF_EXTENT)
	workshop_close_rect = _bank_px["bench"]
	var close_frame := workshop_close_rect.grow(seam)
	camera_rig.configure_workshop_close_target(
		table_screen.pixel_to_world(close_frame.get_center()), _world_half(close_frame))
	return bench_rect.grow(seam)

## Die halbe Welt-Ausdehnung eines Kamera-Rahmens (x quer = Welt-Z, y = Welt-X).
func _world_half(rect: Rect2) -> Vector2:
	var a := table_screen.pixel_to_world(rect.position)
	var b := table_screen.pixel_to_world(rect.end)
	return Vector2(absf(a.z - b.z), absf(a.x - b.x)) * 0.5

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
	_pool_tray_home = pool_tray_view.global_position
	# Die POOL-Station rahmt Vorrat UND Pit - sie stehen auf demselben Platz.
	camera_rig.configure_tray_targets(_pool_tray_home)
	# Grubenziel auf Tisch-Screen-Höhe (0), etwas Richtung Charms (+X = oben)
	# verschoben, damit die Charm-Konsolen mit im Blick sind.
	camera_rig.configure_pit_target(Vector3(DicePit.PIT_CENTER.x + PIT_ZOOM_UP, 0.0, DicePit.PIT_CENTER.z))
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
	table_body = get_tree().root.find_child("TableBody", true, false) as TableBodyView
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
	jukebox.set_levels(music_director.music_levels(get_process_delta_time()))
	jukebox.set_hover(_jukebox_pick())
	_sync_jukebox_drag()

## Die Fuge um den Tisch glüht in der Boss-Runde rot.
func _sync_table_seam() -> void:
	if table_body != null:
		table_body.set_boss(run != null and run.is_boss_round())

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
	# Das REGAL liegt auf dem Grundriß der Theke; ohne Screen-Mesh ersatzweise als Fenster-UI.
	if table_screen != null and table_screen.shop_window != null:
		charm_shop = table_screen.shop_window
	else:
		charm_shop = ShopController.new()
		$UI.add_child(charm_shop)
	charm_shop.closed.connect(_on_shop_closed)
	charm_shop.charm_purchasing.connect(_on_shop_charm_purchasing)
	charm_shop.charm_swap_requested.connect(_on_shop_charm_swap)
	charm_shop.patch_pressed.connect(_on_shop_patch_pressed)
	# Das Regal MELDET seine Auslage, die Körper stellt scene_root.
	charm_shop.vitrine_changed.connect(_on_vitrine_changed)
	charm_shop.purchase_denied.connect(_sfx.bind(&"ui_denied", 0.0, 1.0))
	# Die Stellplätze sind auf den ECHTEN liegenden Grundriß und die breiteste Schale
	# geschnitten - das Regal muss beides kennen, bevor es auslegt.
	charm_shop.pack_lie_px = _pack_lying_px()
	charm_shop.charm_disk_px = _charm_disk_px()
	if table_screen != null:
		charm_shop.dice_case_across_px = _world_len_px(CardPackView.max_case_across()
			* CardPackView.BODY_SCALE)


	# Das Boss-Angebot liegt IN DER GRUBE, direkt über dem Boden, auf dem gleich die Würfel landen.
	boss_offer_view = BossOfferView.new()
	if table_screen != null:
		table_screen.add_child(boss_offer_view)
		_place_boss_offer()
	else:
		$UI.add_child(boss_offer_view)
	boss_offer_view.accepted.connect(_decide_boss.bind(true))
	boss_offer_view.postponed.connect(func(deal_index: int) -> void: _decide_boss(false, deal_index))
	# Das Wett-Angebot liegt vor dem ersten Wurf ebenfalls auf dem Grubenboden.
	pit_bet_offer_view = PitBetOfferView.new()
	if table_screen != null:
		table_screen.add_child(pit_bet_offer_view)
		pit_bet_offer_view.place_requested.connect(_on_pit_bet_place)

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

	# Der Rückblick ist Gruben-Mobiliar und reist mit der Kamera ab.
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
		title_view.endless_requested.connect(_on_title_endless)
		title_view.quit_requested.connect(func() -> void: get_tree().quit())
		camera_rig.configure_title_target(
			_hub_center(),
			Vector2(HUB_WIDTH_WORLD * 0.5, _hub_height() * 0.5))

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
		# Die Seite ÖFFNUNG: ein leerer Platzhalter trägt die Eine-Seite-Regel, die Auslage
		# (pack_choice_view) steht darüber im Hub-Rechteck.
		opening_page = Control.new()
		opening_page.name = "OpeningPage"
		opening_page.mouse_filter = Control.MOUSE_FILTER_IGNORE
		opening_page.visible = false
		table_screen.hub.attach_panel(opening_page)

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
		table_screen.hub.debug_energy_cap_requested.connect(_on_debug_energy_cap_pressed)
		table_screen.hub.debug_random_faces_requested.connect(func() -> void:
			if run != null:
				run.debug_randomize_faces())
		table_screen.hub.test_materials_requested.connect(_on_test_materials_pressed)
		table_screen.hub.test_engravings_requested.connect(_on_test_engravings_pressed)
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
	# Der Aufbau (alle Würfel neu bauen) kostet ein Fünftel einer Sekunde. Er läuft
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

## Boss-Drossel (Thermal Throttling) auf den genannten Chips (leer = keine).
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
	var grown := run.combo_bonus_of(key) + _shader_shown(key)
	var values := ComboPartEffects.display_values(run.scoring_parts(), key) + grown
	row.set_score(values.x, values.y, ComboPartEffects.display_values({}, key) + grown)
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
				var souls := RoundEngine.discard_souls(discarded_this_round)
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
	if _pot_money_held:
		return
	var delta := new_money - _shown_money
	_shown_money = new_money
	_refresh_hub_info()
	_refresh_side_bet_affordability()
	_play_tray_transition(new_money, delta)

## Installiert das Nebenwetten-Fenster und zeigt die
## Fortschrittsstufe am Hub. Idempotent - bei Spielstart und nach Reset gerufen.
func _sync_installed_windows() -> void:
	if run == null:
		return
	if table_screen != null and table_screen.hub != null:
		table_screen.hub.set_progress_tier(run.progress_tier())
	if table_screen != null:
		table_screen.set_side_bet_installed(true)

## Die Sonderposten, die das Füllhorn an diesem Rundenende gebucht hat - je
## Dock-Exemplar eines, gezeigt an seinem Platz in der Charm-Zeremonie.
var _encore_packs: Array[Pack] = []

## Unterdrückt das generische Tray<->Hub-Geld-Licht, während eine Nebenwetten-
## Transaktion (Einsatz/Auszahlung) ihr eigenes Licht fährt.
var _suppress_money_light := false
## Die Lager-Plätze der Pakete, die der nächste Einsatz verzehrt, und die Chips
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
## noch liegen, ihre Lager-Plätze. Danach steht an beiden Orten nichts mehr.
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
## Lager-Sitz, ⚡ als lose Zelle von der Bank. Er landet auf der PLATTFORM, und die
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
				+ StampStick.THICK
		SideBet.Stake.ENERGY:
			return BetPrizeView.FLOOR_CLEAR + ElkoBody.height()
	return BetPrizeView.FLOOR_CLEAR + ChipStackView.CHIP_HEIGHT \
		+ ChipStackView.stack_lift(mini(chips.size(), THROW_SALVO_CAP) - 1)

## ⚡-Salve aus der Grube auf die bestehende ⚡-Route (Dynamo, Trostpreis, Module).
## Die Energie ist beim Aufruf SCHON gebucht - reine Anzeige.
func _play_pit_energy_volley(count: int) -> void:
	var launched := run
	for i in count:
		if i == 0:
			_fly_energy_to_capacitor()
		else:
			get_tree().create_timer(float(i) * STAMP_METEOR_GAP).timeout.connect(func() -> void:
				if run == launched:
					_fly_energy_to_capacitor())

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
			_fly_energy_to_capacitor()
		else:
			get_tree().create_timer(float(i) * STAMP_METEOR_GAP).timeout.connect(func() -> void:
				if run == launched:
					_fly_energy_to_capacitor())

## Spiegelt die Lauf-Übersicht in den Hub - null-tolerant (kein Run/kein Hub).
func _refresh_hub_info() -> void:
	if run == null or table_screen == null or table_screen.hub == null:
		return
	var leg := run.leg_state()
	table_screen.hub.set_run_info(leg, run.money, run.credit_limit())
	leg["stops"] = LegStripView.leg_stops(run)
	table_screen.hub.set_leg_state(leg)
	_refresh_clause_rows()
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
		var percent := roundi(clampf((typical / float(blind) - 1.0) * 100.0, -100.0, 1.0e9))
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
			"color": colors[HubView.STAT_TREND] if caught < 0 else CasinoStyle.CARD_MALUS,
			"hint": run.trend_hint()})
	if run.best_hand > 0:
		entries.append({"key": HubView.STAT_BEST, "title": "Beste Hand",
			"text": BigNumber.short(run.best_hand), "sub": "in diesem Lauf", "color": colors[HubView.STAT_BEST],
			"hint": "Die höchste Punktzahl einer einzelnen Hand in diesem Lauf."})
	if run.farkle_count > 0:
		entries.append({"key": HubView.STAT_FUMBLES, "title": "Fumbles",
			"text": BigNumber.short(run.farkle_count),
			"sub": "%s in dieser Etappe" % BigNumber.short(run.leg_fumbles),
			"color": colors[HubView.STAT_FUMBLES], "hint": run.fumble_hint()})
	return entries

## Die wirkende Boss-Kondition steht als Zeile am Hub.
func _refresh_clause_rows() -> void:
	var sides := run.active_clause_sides()
	table_screen.hub.set_clause_rows(sides)

## Boss-Kondition angenommen oder abgerechnet: Hub und die offene Wett-Auslage nachziehen.
func _on_clauses_changed() -> void:
	_refresh_hub_info()
	if table_screen != null and table_screen.side_bet_window != null:
		table_screen.side_bet_window.refresh_betting()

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
	# Ein Klick, während die Würfel der Prägebank fliegen oder aufklappen, springt ans Ende.
	_skip_bench_dice(event)
	_skip_patch_flight(event)
	_skip_dice_home(event)
	_skip_pit_row(event)

	if tray_drag_index != -1:
		_handle_tray_drag_input(event)
		return

	if block_drag_row != -1:
		_handle_block_drag_input(event)
		return


	if pit_drag_index != -1:
		_handle_pit_drag_input(event)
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

	# Die Wahl der weichenden Kachel ist modal, ebenso die Wahl nach dem Boss.
	if not _slot_pick.is_empty():
		_handle_slot_pick_input(event)
		return
	if not _charm_swap.is_empty():
		_handle_charm_swap_input(event)
		return
	if _rig_choice_open():
		_handle_rig_choice_input(event)
		return
	if _pot_holding:
		_handle_pot_payout_input(event)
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


	# Die PAKET-AUSWAHL ebenso: das geöffnete Paket will seine Wahl.
	if _pack_choice_modal():
		_handle_pack_choice_input(event)
		return

	# DER EINBAU ebenso: ein wartendes Modul will seinen Steckplatz.
	if _part_install_forced() or _install_seating:
		_handle_part_install_input(event)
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

	if _try_jukebox_click(event):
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


	# Display-UI: Mausereignisse über der Hub-Fläche gehen an die Controls AUF
	# dem Display - ein weitergereichter Klick löst keine 3D-Aktion mehr aus.
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT \
			and _try_pit_key_click(event.position):
		return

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
		# Rechtsklick auf Ware im Regal: sperren oder freigeben.
		if _try_shop_hold_click():
			return
		# Rechtsklick an der Prägebank: drehen, heimschicken oder den Block abwählen.
		if _bench_right_click(event.position):
			return
		# Die Grube ist während der Runde frei begehbar - der Spieler darf sich
		# umsehen (auch bei liegendem Boss-Angebot); nur das Bearbeiten der Würfel bleibt
		# bis zum Laden gesperrt und der Wurf bis zur Entscheidung.
		# Aus der Werkbank-Nahsicht geht es eine Stufe zurück, nicht ganz raus.
		if camera_rig.workshop_close:
			camera_rig.zoom_workshop_wide()
			return
		if _shop_holds_camera():
			return  # aus dem Laden führt nur FERTIG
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
			# Loslassen.
			pit_drag_index = index
			pit_drag_start_pos = event.position
			pit_is_dragging = false
			camera_rig.set_tilt_locked(true)
			return

	if not _dice_in_motion() and _try_remote_block_click(event.position):
		return

	if not _dice_in_motion() and _try_start_pool_tray_drag(event.position):
		return

	if not _dice_in_motion() and _try_start_block_drag(event.position):
		return

	if _try_rig_call_click(event.position):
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
	# Grube und Hub tragen EINEN Deckelrahmen; die Grube ist darin nur eine Vertiefung.
	for entry: Array in [[hub_rect.merge(pit_rect), "FUMBLE  FX-6  HUB  ·  L0420B117", HUB_LID_IN, HUB_FLANGE],
			[table_screen.score_rect, "FUMBLE  FX-2  ·  B117", 0.14, TableScreen.SCORE_FLANGE_WORLD]]:
		var rect: Rect2 = entry[0]
		var frame := ChipFrameView.new()
		frame.name = "ChipFrame"
		add_child(frame)
		frame.global_position = table_screen.pixel_to_world(rect.get_center())
		frame.setup_spreader(Vector2(rect.size.y, rect.size.x) * 0.5 / ppw,
			CHIP_FRAME_RADIUS, entry[1], entry[2], entry[3])
	# Der Schacht der Grube: links, oben, rechts die Innenkante des Deckelrahmens, unten der Sims.
	var merged := hub_rect.merge(pit_rect)
	var lid_in := HUB_LID_IN * ppw
	var well := Rect2(merged.position.x + lid_in, merged.position.y + lid_in, merged.size.x - lid_in * 2.0,
		pit_rect.end.y - ChipFrameView.SILL_WIDE * 0.5 * ppw - merged.position.y - lid_in)
	var socket := ChipFrameView.new()
	socket.name = "PitSocket"
	add_child(socket)
	socket.global_position = table_screen.pixel_to_world(well.get_center())
	socket.setup_pit_well(Vector2(well.size.y, well.size.x) * 0.5 / ppw, TableScreen.FRAME_COLOR,
		DicePit.FLOOR_DROP)
	# Das Loch endet unter Deckel und Sims, der Boden darunter trägt das Bild der Grube.
	table_screen.set_sunk_pit(well.grow(0.04 * ppw), 0.0, DicePit.FLOOR_DROP)
	# Der Boden ist Glas, darunter der Topf.
	if pot_floor == null:
		pot_floor = PotFloorBody.new()
		pot_floor.name = "PotFloor"
		add_child(pot_floor)
	# Mulde = Schacht ohne den Rahmen, ringsum gleich breit; die Zählplatte liegt auf dem Kopf des Rahmens.
	var well_half := Vector2(well.size.y, well.size.x) * 0.5 / ppw
	_pit_well_half = well_half
	if dice != null:
		for faces: DieFaceDisplay in dice.face_displays:
			faces.set_pool_clip(socket.global_position, well_half, ChipFrameView.WELL_RADIUS)
	_pit_screen_px = well
	table_screen.set_pit_backing(well)
	pot_floor.global_position = socket.global_position + Vector3.UP * DicePit.FLOOR_TOP
	pot_floor.setup(well_half - Vector2.ONE * DicePit.RAIL, table_screen.sunk_floor_skin(),
		Rect2(-well_half, well_half * 2.0))
	if pot_blob == null:
		pot_blob = PotBlobBody.new()
		pot_blob.name = "PotBlob"
		add_child(pot_blob)
	pot_blob.global_position = pot_floor.merge_world()
	if pot_loot == null:
		pot_loot = PotLootBody.new()
		pot_loot.name = "PotLoot"
		add_child(pot_loot)
	pot_loot.global_position = pot_floor.global_position
	if pot_counter == null:
		pot_counter = PotCounterBody.new()
		pot_counter.name = "PotCounter"
		add_child(pot_counter)
	pot_counter.global_position = socket.global_position + Vector3(well_half.x - DicePit.RAIL * 0.5,
		PotFloorBody.RAIL_LIFT, 0.0)
	# NEHMEN links, WÜRFELN rechts auf den unteren Ecken des Rahmens.
	for side: float in [-1.0, 1.0]:
		var i := 0 if side < 0.0 else 1
		if pit_keys.size() <= i:
			var key := PitKeyBody.new()
			key.name = "PitKey%d" % i
			add_child(key)
			key.setup("NEHMEN" if i == 0 else "WÜRFELN")
			pit_keys.append(key)
		pit_keys[i].global_position = socket.global_position + Vector3(-(well_half.x - PIT_KEY_INSET.x),
			PotFloorBody.RAIL_LIFT, side * (well_half.y - PIT_KEY_INSET.y))
	table_screen.pit_keys_physical = true
	# Dazwischen steht die Neuwurf-Regel, so breit wie der freie Rahmen.
	var rule_half := (well_half.y - PIT_KEY_INSET.y - PitKeyBody.HALF.y - PIT_RULE_GAP) * ppw
	table_screen.place_pit_rule(Rect2(well.get_center().x - rule_half, well.end.y - DicePit.RAIL * ppw,
		rule_half * 2.0, DicePit.RAIL * ppw))
	pot_counter.setup()
	# Die Würfel rollen bis an die Metallkante des Schachts; Zählplatte und Tasten auf dem Rahmen weisen sie ab.
	var blocks: Array[AABB] = []
	var plate := Vector3(PotCounterBody.DEPTH, 0.0, PotCounterBody.WIDTH)
	blocks.append(AABB(dice_pit.to_local(pot_counter.global_position) - plate * 0.5, plate))
	for key: PitKeyBody in pit_keys:
		var foot := Vector3(PitKeyBody.HALF.x, 0.0, PitKeyBody.HALF.y) * 2.0
		blocks.append(AABB(dice_pit.to_local(key.global_position) - foot * 0.5, foot))
	dice_pit.set_shaft(dice_pit.to_local(socket.global_position), well_half, blocks)

## Die Höhe der Fläche unter einem Punkt: in der Wurfgrube ihr versenkter Boden.
func _table_y_at(at: Vector3) -> float:
	var d := Vector2(at.x - DicePit.PIT_CENTER.x, at.z - DicePit.PIT_CENTER.z).abs()
	return DicePit.FLOOR_TOP if d.x < DicePit.PLAY_HALF_X and d.y < DicePit.PLAY_HALF_Z else 0.0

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

## Landepunkt über einem Display-Pixel: auf die Tischfläche zurückprojiziert und
## senkrecht auf Schwebehöhe gehoben. Der ANKER ist der Projektor, nicht der
## Körper - die Station steht auf dem Glas, also in derselben Ebene wie das Netz,
## und zwei Dinge in einer Ebene treffen unter JEDER Kamera dasselbe Pixel. Darum
## braucht dieser Platz keine Kamera und keinen Ausgleich.
## height: die Höhe der KÖRPERMITTE über der Fläche; ein Körper, der auf dem Glas
## LIEGEN soll, übergibt seine halbe Kantenlänge (0 = der Körper hebt sich selbst).
func _bench_hover_target(px: Vector2, height: float = ENGRAVE_HOVER) -> Vector3:
	return table_screen.pixel_to_world(px) + Vector3.UP * height

#region DAS PRÄGEN
# Gebucht wird ZUERST (GameRun.press_cards), dann spielt die Bank die Schritte; die Stempel
# bleiben dabei liegen. Danach brennen die verbrauchten an Ort aus und die übrigen fliegen
# heim (_sync_bench_stamps). Der EINE Aufräum-Pfad ist _settle_transfer.

## Die Bank will prägen: buchen, dann die Schritte.
func _on_bench_press_requested() -> void:
	var bench := table_screen.press_bench if table_screen != null else null
	if bench == null or run == null or bench.ceremony_running():
		return
	var result := run.press_cards(bench.plan(), null, bench.discharge)
	if result.is_empty():
		return
	_sfx(&"bench_press")
	_press_gen += 1
	_transferring = true
	var generation := _press_gen
	var launched := run
	for uid: Variant in result.get("burned", []):
		_press_burned[int(uid)] = true
	bench.play_steps(result.get("steps", []), func() -> void:
		if run != launched or generation != _press_gen:
			return
		_transferring = false
		_on_pool_changed())

## Der EINE Aufräum-Pfad, HART: die Bank springt ans Ende, die Stempel liegen sofort daheim.
func _settle_transfer() -> void:
	var bench := table_screen.press_bench if table_screen != null else null
	if bench != null and bench.ceremony_running():
		bench.skip()
	_press_gen += 1
	_bench_stamps_home_hard()
	_transferring = false

#endregion

# --- Die Stempel im Lager --------------------------------------------------------
# Die Körper gehören scene_root, ihre Plätze nennt das Fenster. Sie tragen keine
# Kollision: getroffen wird allein das Fenster unter ihnen.

## Nach jedem Neuaufbau des Werkstatt-Fensters: Loch und Körper des Lagers stehen.
func _sync_data_cells() -> void:
	var workshop: WorkshopView = table_screen.workshop_window if table_screen != null else null
	if workshop == null or not is_instance_valid(workshop) or run == null:
		_drop_data_cells()
		return
	_place_store_body(workshop)

## Rechtsklick an der Bank (nur an der Werkstatt-Station): über einem Leser fährt sein Riegel
## heraus und heim, über dem Brett dreht der geführte Stempel.
func _bench_right_click(screen_pos: Vector2) -> bool:
	var bench := table_screen.press_bench if table_screen != null else null
	if bench == null or not bench.visible or bench.ceremony_running():
		return false
	if camera_rig.mode != CameraRig.Mode.WORKSHOP:
		return false
	var pixel := _screen_pixel(screen_pos)
	if bench.reader_at(pixel) >= 0:
		return bench.right_click(pixel)  # der Riegel unter dem Zeiger fährt heraus und heim
	if not bench.held().is_empty():
		var turning := bench.can_rotate() and bench.rotate_rect().has_point(pixel)
		bench.right_click(pixel)
		_sfx(&"pack_pick", 0.0, 1.2 if turning else 0.8)
		return true
	if int(bench.laid_at(pixel)["index"]) >= 0:
		return bench.right_click(pixel)
	return false

## Die halbe Welt-Ausdehnung eines Display-Rechtecks (x quer, y längs).
func _pit_half(rect: Rect2) -> Vector2:
	var a := table_screen.pixel_to_world(rect.position)
	var b := table_screen.pixel_to_world(rect.end)
	return Vector2(absf(a.x - b.x), absf(a.z - b.z)) * 0.5

# --- Das STEMPELLAGER (Plan docs/plan_stempel_riegel.md, Welle 2) ---------------------------
# Das Fenster (StampStoreView) ordnet die festen Plätze, der Körper (StampStoreBody) ist das Pult,
# und je gelagertem Stempel steckt EIN StampStick schräg in seinem Maul. _sync_store_stamps ist
# der EINE Abgleich je Bild, _store_stamps_hard der EINE harte Weg.

var _store_hover_uid := 0
## Der Platz je gelagertem Riegel beim letzten Abgleich (uid -> Vector2i(row, col)).
var _store_slots: Dictionary = {}

## Das Pult der Speicherbank (kein Loch). Möbel, idempotent.
func _place_store_body(workshop: WorkshopView) -> void:
	if table_screen == null:
		return
	var rect := workshop.store_rect_global()
	if rect.size.x <= 0.0 or rect.size.y <= 0.0:
		return
	if store_body == null or not is_instance_valid(store_body):
		store_body = StampStoreBody.new()
		store_body.name = "Stempellager"
		add_child(store_body)
	store_body.setup(rect, workshop.store_cell_px(), table_screen.pixel_to_world)
	table_screen.set_raised_floor(rect, StampStoreBody.TOP, &"store")

## Je Bild: die gelagerten Riegel gegen run.owned_packs und die festen Plätze; was auf der Bank,
## im Heimflug oder unterwegs ist, fehlt im Lager (sein Fenster dimmt).
func _sync_store_stamps() -> void:
	var workshop: WorkshopView = table_screen.workshop_window if table_screen != null else null
	if (workshop == null or not is_instance_valid(workshop) or run == null
			or store_body == null or not store_body.built()):
		return
	var store := workshop.store()
	store.set_hover(_store_hover_uid)
	var slots: Array = []
	var wanted := {}
	for row in StampStoreView.ROWS:
		for col in StampStoreView.COLS:
			var state := store.slot_state(row, col)
			slots.append(state)
			var uid := int(state["uid"])
			if uid != 0 and not bool(state["away"]):
				wanted[uid] = Vector2i(row, col)
	store_body.seat({"slots": slots})
	for uid: int in store_stamps.keys():
		if wanted.has(uid):
			continue
		var gone: StampStick = store_stamps[uid]
		store_stamps.erase(uid)
		_store_slots.erase(uid)
		if gone != null and is_instance_valid(gone):
			gone.queue_free()
	for uid: int in wanted:
		var at: Vector2i = wanted[uid]
		var pack := run.pack_by_uid(uid)
		var stick: StampStick = store_stamps.get(uid)
		# Ohne packs_changed verschwundener Stempel: das Fenster hängt nach, der Riegel geht jetzt.
		if pack == null:
			store_stamps.erase(uid)
			_store_slots.erase(uid)
			if stick != null and is_instance_valid(stick):
				stick.queue_free()
			continue
		if stick == null or not is_instance_valid(stick):
			stick = _spawn_store_stick(uid, pack)
		elif stick.pack != pack or stick.lit_lamps() != pack.charges:
			stick.set_pack(pack)
		if stick.moving():
			continue
		_store_slots[uid] = at
		var grown := stick.scale
		stick.global_transform = store_body.slot_pose(at.x, at.y, store_body.slot_out(at.x, at.y))
		stick.scale = grown

func _spawn_store_stick(uid: int, pack: Pack) -> StampStick:
	var stick := StampStick.new()
	stick.name = "Lagerriegel%d" % uid
	add_child(stick)
	stick.setup(pack)
	_store_stick(stick)
	store_stamps[uid] = stick
	# Die eine Ankunft: geliefert erscheint er in seinem Maul.
	if _rising_packs.erase(uid):
		stick.materialize()
	return stick

## Ein Riegel steckt im Pult: gelagert, unter der Pult-Oberseite abgeschnitten.
func _store_stick(stick: StampStick) -> void:
	stick.set_state(StampStick.STATE_STORED)
	stick.set_clip(store_body.clip_plane())

## Gibt einen gelagerten Riegel an die Bank ab (null = es gab keinen).
func _take_store_stamp(uid: int) -> StampStick:
	var stick: StampStick = store_stamps.get(uid)
	store_stamps.erase(uid)
	_store_slots.erase(uid)
	if stick != null and is_instance_valid(stick):
		stick.visible = true
		stick.settle_scale()
		stick.set_state(StampStick.STATE_LOOSE)
		return stick
	return null

## Ein heimgekehrter Riegel steckt wieder im Pult.
func _give_store_stamp(uid: int, stick: StampStick) -> void:
	var old: StampStick = store_stamps.get(uid)
	if old != null and is_instance_valid(old) and old != stick:
		old.queue_free()
	if run != null and run.pack_by_uid(uid) != null:
		stick.set_pack(run.pack_by_uid(uid))
	_store_stick(stick)
	store_stamps[uid] = stick

## Wo ein Riegel im Lager steckt (Welt-Lage) und wo sein Maul ist. {} = kein Platz.
func _store_home(uid: int) -> Dictionary:
	var workshop: WorkshopView = table_screen.workshop_window if table_screen != null else null
	if workshop == null or store_body == null or not store_body.built():
		return {}
	var at := workshop.store().slot_of(uid)
	if at.is_empty():
		return {}
	var row := int(at["row"])
	var col := int(at["col"])
	return {"at": store_body.slot_point(row, col), "seen": true,
		"pose": store_body.slot_pose(row, col, StampStoreBody.OUT_REST)}

## Der EINE harte Weg: jeder Lager-Riegel fort - der nächste Abgleich stellt neu.
func _store_stamps_hard() -> void:
	for uid: int in store_stamps:
		var body: Variant = store_stamps[uid]
		if body is Node and is_instance_valid(body):
			(body as Node).queue_free()
	store_stamps.clear()
	_store_slots.clear()
	_store_hover_uid = 0
	if store_body != null and is_instance_valid(store_body):
		store_body.settle_hard()

# --- Die EINE Ankunft des Lagers --------------------------------------------
# Wer auch immer liefert - Laden, Hub-Prämie, Charm, Nebenwette, Hinterzimmer -,
# die Landung ist derselbe Vorgang: das Licht endet auf dem reservierten Platz
# (sein Schlitz in der Speicherbank), und dort erscheint der Riegel in seinem Maul.

## Wohin ein Liefer-Licht fliegt: auf den ANKER seines reservierten Platzes.
func _pack_arrival_px(workshop: WorkshopView, uid: int) -> Vector2:
	return workshop.pack_anchor_px(uid) if workshop != null else Vector2.ZERO

## Die Ankunft selbst: kurzes Blitzen am Platz, dann erscheint der Stempel. Nichts wird
## hier gebucht - gebucht war längst, das hier ist die Bühne.
func _land_pack_in_store(workshop: WorkshopView, uid: int, tint: Color) -> void:
	if workshop == null or not is_instance_valid(workshop):
		return
	_rising_packs[uid] = true
	if not workshop.deliver_pack(uid):
		_rising_packs.erase(uid)  # war gar nicht unterwegs
		return
	if table_screen != null:
		table_screen.pack_arrival_flash(_pack_arrival_px(workshop, uid), tint)

## Ein RIEGEL fliegt SELBST im Trage-Bogen an seinen Lager-Platz und steckt dort ein - von der
## Bank, aus der Theke, aus einer Wette. Gebucht war längst.
func _fly_stamp_home(stick: StampStick, uid: int, delay := 0.0) -> void:
	var workshop: WorkshopView = table_screen.workshop_window if table_screen != null else null
	if stick == null or not is_instance_valid(stick):
		return
	if workshop == null or not is_instance_valid(workshop) or run == null or run.pack_by_uid(uid) == null:
		stick.queue_free()
		return
	workshop.expect_pack_delivery(uid)
	var keep := stick.global_transform
	if stick.get_parent() != self:
		if stick.get_parent() != null:
			stick.get_parent().remove_child(stick)
		add_child(stick)
	stick.global_transform = keep
	stick.visible = true
	stick.set_hovered(false)
	stick.set_state(StampStick.STATE_LOOSE)
	_flying_stamps[uid] = stick
	if delay > 0.0:
		await get_tree().create_timer(delay).timeout
		if _flying_stamps.get(uid) != stick or not is_instance_valid(stick):
			return
	var home := _store_home(uid)
	if home.is_empty():
		_land_flying_stamp(uid)
		return
	var pose: Transform3D = home["pose"]
	stick.arc_to(pose.origin, pose.basis, STAMP_HOME_TIME, CARRY_PEAK, func() -> void:
		_land_flying_stamp(uid))

## Die Landung (auch der harte Weg): der Riegel steckt wieder ein.
func _land_flying_stamp(uid: int) -> void:
	var held: Variant = _flying_stamps.get(uid)
	_flying_stamps.erase(uid)
	var workshop: WorkshopView = table_screen.workshop_window if table_screen != null else null
	if not is_instance_valid(held) or not (held is StampStick):
		return
	var stick := held as StampStick
	if workshop == null or not is_instance_valid(workshop) or run == null or run.pack_by_uid(uid) == null:
		stick.queue_free()
		return
	stick.settle()
	_give_store_stamp(uid, stick)
	workshop.deliver_pack(uid)
	_sfx(&"pool_latch")
	if table_screen != null:
		table_screen.pack_arrival_flash(_pack_arrival_px(workshop, uid), StampStick.tint_of(run.pack_by_uid(uid)))

## Ein Abbruch mitten in einer Zeremonie darf keinen Stempel vergessen: was noch
## schwebt, kommt sofort an.
func _land_pending_packs(workshop: WorkshopView, uids: Array[int]) -> void:
	for uid in uids:
		_land_pack_in_store(workshop, uid, CasinoStyle.GOLD_INTENSE)

## Eine Lieferung von aussen (Hinterzimmer, Charm): Quelle und Flug
## bleiben, das Ziel ist der Lager-Platz. Liefert die Flugzeit.
func _fly_pack_to_store(workshop: WorkshopView, uid: int, from_px: Vector2,
		tint: Color) -> float:
	if workshop == null or not is_instance_valid(workshop) or table_screen == null:
		return 0.0
	var launched := run
	workshop.expect_pack_delivery(uid)
	var travel := table_screen.pack_delivery_comet(from_px, tint,
		_pack_arrival_px(workshop, uid))
	get_tree().create_timer(maxf(travel, 0.05)).timeout.connect(func() -> void:
		if run == launched:
			_land_pack_in_store(workshop, uid, tint))
	return travel

# --- Die THEKE: das REGAL ----------------------------------------------------
# Das Regal (ShopController) MELDET drei Charm- und vier Paket-Wannen samt Schildern,
# scene_root stellt die Geräte (ShopPlaceBody) und die Ware darin. Die Tore folgen der
# Runde: offen vom Kassieren bis zum ersten Wurf, sonst zu. Gewechselt wird unter dem Tor.

## Verkauft das Regal? Im Laden und im Vorlauf der Runde bis zum ersten Wurf.
func _shop_selling() -> bool:
	return run != null and (phase == Phase.SHOP
		or (phase == Phase.IDLE and shop_reopen_allowed and not round_committed))

## Das Regal meldet einen Wechsel: ein Auftritt oder Nachschub tauscht gestaffelt unter
## den Toren, alles andere stellt hart (die Schilder ziehen die Tore nach).
func _on_vitrine_changed() -> void:
	if charm_shop == null or not is_instance_valid(charm_shop):
		return
	if charm_shop.vitrine_grade() == ShopController.GRADE_RISE:
		_write_shop_packs(ShopController.GRADE_RISE)
		_sfx(&"shop_flip")
		return
	_write_shop_packs()

## Der EINE idempotente Schreiber der Wannen. Steht das Regal, liegt die Ware hart; wechselt
## es (Auftritt, Nachschub), schließt je Wanne das ROLLTOR, darunter wird nachgefüllt, und es
## öffnet mit dem neuen Angebot - im Tisch öffnet sich nichts.
func _write_shop_packs(grade := ShopController.GRADE_STAND) -> void:
	if charm_shop == null or not is_instance_valid(charm_shop) or table_screen == null \
			or not charm_shop.places_laid_out():
		return
	_settle_shop_pack_shaft()
	_write_shop_places()
	var restock := grade == ShopController.GRADE_RISE
	var step := 0
	for seat in charm_shop.place_count():
		var body: ShopPlaceBody = shop_place_bodies.get(seat)
		# Verkaufte Sonder-Karte: das Tor deckt sie, bevor sie geht.
		var leaving := not restock and _shop_seat_stale(seat) and shop_pack_cells.has(seat)
		# Gesperrte Ware bleibt liegen: ihr Tor macht den Wechsel nicht mit.
		if body != null and (leaving or (restock and not charm_shop.is_held("pack", seat))):
			body.restock(SHOP_PACK_STAGGER * float(step) if restock else 0.0,
				_restock_shop_seat.bind(seat, false))
		else:
			_restock_shop_seat(seat, true)
		step += 1
	for i in SecretShopView.CHARMS:
		var body: ShopPlaceBody = shop_charm_bodies.get(i)
		if body != null and restock and not charm_shop.is_held("charm", i):
			body.restock(SHOP_PACK_STAGGER * float(step), _restock_shop_charm.bind(i))
		else:
			_restock_shop_charm(i)
		step += 1
	for k in SecretShopView.PATCHES:
		var body: ShopPlaceBody = shop_patch_bodies.get(k)
		# Verkauft leert das ganze Feld: die übrigen Kacheln gehen unter dem Tor.
		var leaving: bool = not restock and _shop_patch_shown.get(k) != null \
			and charm_shop.patch_stock()[k] != _shop_patch_shown.get(k)
		if body != null and restock and not charm_shop.is_held("patch", k):
			body.restock(SHOP_PACK_STAGGER * float(step), _restock_shop_patch.bind(k))
		elif body != null and leaving:
			body.restock(ShopPlaceBody.SOLD_DELAY, _restock_shop_patch.bind(k), true, false)
			body.show_sign(charm_shop.patch_sign(k))
		else:
			_restock_shop_patch(k)
		step += 1

## Eine Patch-Wanne bekommt den Patch des Regals (unter dem Tor bzw. hart). Die Kachel eines
## eben gekauften Patches fliegt schon: hier bleibt nur die leere Mulde.
func _restock_shop_patch(index: int) -> void:
	if charm_shop == null or not is_instance_valid(charm_shop) or table_screen == null:
		return
	var patch: Patch = charm_shop.patch_stock()[index]
	_shop_patch_shown[index] = patch
	var tile: PatchTileBody = shop_patch_tiles.get(index)
	if patch != null:
		if tile == null or not is_instance_valid(tile):
			tile = PatchTileBody.new()
			tile.name = "LadenKachel%d" % index
			add_child(tile)
			shop_patch_tiles[index] = tile
		tile.setup(_patch_tile_spec(patch))
		tile.global_position = _shop_patch_seat(index)
		tile.rotation = Vector3.ZERO
		tile.visible = _shop_packs_visible()
	elif tile != null and is_instance_valid(tile):
		tile.visible = false
	var body: ShopPlaceBody = shop_patch_bodies.get(index)
	if body != null and is_instance_valid(body):
		body.show_sign(charm_shop.patch_sign(index))

## Die Kachel eines Patches, wie sie an der Wabe steckt.
static func _patch_tile_spec(patch: Patch) -> Dictionary:
	return {"lines": Patch.glyph_lines(patch.glyph()), "rarity": patch.rarity, "firmware": patch.is_firmware,
		"color": Patch.FIRMWARE_COLOR if patch.is_firmware else Patch.rarity_color(patch.rarity)}

## Der Fuß einer Kachel im Schacht ihrer Wanne (Welt).
func _shop_patch_seat(index: int) -> Vector3:
	var rects := charm_shop.patch_seat_rects()
	if index < 0 or index >= rects.size():
		return Vector3.ZERO
	return _data_cell_seat(rects[index].get_center()) + _shop_well(PatchTileBody.HEIGHT)

## Klick auf einen Patch: bei freiem Platz sofort gebucht, bei voller Expansion wählt der Spieler am
## Feld, was weicht (Abbruch bucht nichts). Gebucht wird zuerst, dann fliegt die Kachel in ihr Bett.
func _on_shop_patch_pressed(index: int) -> void:
	if run == null or charm_shop == null or not is_instance_valid(charm_shop) or not _shop_selling():
		return
	_patch_flight_hard(false)
	var patch := charm_shop.patch_at(index)
	if patch == null or expansion_field == null:
		return
	var launched := run
	var home := camera_rig.mode
	var slot := -1
	if charm_shop.patch_needs_slot(index):
		# Erst ans Feld: _pick_patch_slot kehrt dann nicht selbst zurück, der Flug folgt dort.
		if home != RIG_STATION:
			camera_rig.zoom_to(RIG_STATION)
		slot = await _pick_patch_slot(patch.expansion, charm_shop.patch_slots(index))
		if run != launched:
			return
		if slot < 0 or charm_shop.patch_at(index) != patch or not _shop_selling():
			_patch_camera_home(home)
			return
	var place := run.rig.owned_ids().find(patch.expansion)
	var expansion := run.rig.get_expansion(patch.expansion)
	var bed := slot if slot >= 0 else (expansion.free_slot() if expansion != null else -1)
	var replaces := bed >= 0 and expansion != null and expansion.slots[bed] != null
	var tile: PatchTileBody = shop_patch_tiles.get(index)
	shop_patch_tiles.erase(index)
	_field_hold = run.expansion_field_state().duplicate(true)
	if not charm_shop.buy_patch(index, slot):
		_field_hold = []
		if tile != null:
			shop_patch_tiles[index] = tile
		_patch_camera_home(home)
		return
	_sfx(&"shop_buy")
	_fly_patch_tile(tile, place, bed, replaces, home)

## Die gekaufte Kachel fliegt im Trage-Bogen von ihrer Wanne zum Bett und endet hochgeklappt am
## Sockel, wo die Wabe sie übernimmt. Gebucht ist längst; das Feld zeigt bis dahin den alten Stand.
func _fly_patch_tile(tile: PatchTileBody, place: int, bed: int, replaces: bool, home: CameraRig.Mode) -> void:
	if tile == null or not is_instance_valid(tile) or place < 0 or bed < 0 \
			or place >= expansion_field.places.size():
		if tile != null and is_instance_valid(tile):
			tile.queue_free()
		_field_hold = []
		_patch_camera_home(home)
		return
	if camera_rig.mode != RIG_STATION:
		camera_rig.zoom_to(RIG_STATION)
	tile.set_glow(1.0)
	tile.visible = true
	var from := tile.global_transform
	var to := _patch_dock_start(place, bed)
	var from_q := from.basis.get_rotation_quaternion()
	var to_q := to.basis.get_rotation_quaternion()
	var peak := maxf(from.origin.y, to.origin.y) + PATCH_FLIGHT_PEAK
	# Am Koordinator, nicht an der Kachel: der Takt überlebt ihr Ende (Kamera heim).
	var tween := create_tween()
	tween.tween_method(func(t: float) -> void:
		var at := from.origin.lerp(to.origin, t)
		at.y = lerpf(from.origin.y, to.origin.y, t) + sin(t * PI) * (peak - maxf(from.origin.y, to.origin.y))
		tile.global_transform = Transform3D(Basis(from_q.slerp(to_q, clampf(t * 1.4 - 0.4, 0.0, 1.0))), at),
		0.0, 1.0, PATCH_FLIGHT_TIME).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_callback(func() -> void: _field_hold = [])
	# Ersetzt die Kachel eine alte, wartet sie, bis die alte zerbrochen ist (ExpansionBody._dock).
	if replaces:
		tween.tween_interval(ExpansionBody.LEAVE_FOLD / 280.0 + PatchTileBody.BREAK_TIME * 0.6)
	tween.tween_callback(tile.queue_free)
	tween.tween_interval(ExpansionBody.DOCK_TIME + PATCH_DOCK_HOLD)
	tween.tween_callback(_patch_flight_done)
	_patch_flight = {"tile": tile, "tween": tween, "home": home}
	_sfx(&"card_lift")

## Die Lage einer Kachel im Augenblick, in dem die Wabe sie andockt (hochgeklappt am Sockelrand).
func _patch_dock_start(place: int, bed: int) -> Transform3D:
	var yaw := deg_to_rad(float(ExpansionBody.SIDES[bed]) - 90.0)
	var hinge := Transform3D(Basis(Vector3.UP, yaw), ExpansionBody.side_dir(bed)
		* (ExpansionBody.CORE + ExpansionBody.GAP * 0.5) + Vector3.UP * LiftShaftView.FLOOR_CLEAR)
	var flap := Transform3D(Basis(Vector3.BACK, deg_to_rad(ExpansionBody.DOCK_FOLD)),
		Vector3.UP * ExpansionBody.DOCK_DROP)
	var seat := Transform3D(Basis(Vector3.UP, -yaw),
		Vector3(PatchTileBody.INRADIUS + ExpansionBody.GAP * 0.5, 0.0, 0.0))
	return expansion_field.places[place].global_transform * hinge * flap * seat

func _patch_flight_done() -> void:
	var home: CameraRig.Mode = _patch_flight.get("home", CameraRig.Mode.SHOP)
	_patch_flight = {}
	_patch_camera_home(home)

## Zurück zur Station, von der der Kauf kam (nur wenn die Kamera noch am Feld steht).
func _patch_camera_home(home: CameraRig.Mode) -> void:
	if home != RIG_STATION and camera_rig.mode == RIG_STATION:
		camera_rig.zoom_to(home)

## Der harte Weg des Flugs: die Kachel ist fort, das Feld steht am Ziel; return_camera = ein Klick
## hat übersprungen (sonst Laufwechsel oder neuer Kauf).
func _patch_flight_hard(return_camera := false) -> void:
	if _patch_flight.is_empty():
		return
	var flight := _patch_flight
	_patch_flight = {}
	var tween: Variant = flight.get("tween")
	if tween is Tween and (tween as Tween).is_valid():
		(tween as Tween).kill()
	var tile: Variant = flight.get("tile")
	if is_instance_valid(tile):
		(tile as Node).queue_free()
	_field_hold = []
	_sync_expansion_field(true)
	if return_camera:
		_patch_camera_home(flight.get("home", CameraRig.Mode.SHOP))

## Ein Linksklick springt den Flug einer gekauften Kachel ans Ende.
func _skip_patch_flight(event: InputEvent) -> void:
	var button := event as InputEventMouseButton
	if button != null and button.pressed and button.button_index == MOUSE_BUTTON_LEFT \
			and not _patch_flight.is_empty():
		_patch_flight_hard(true)

## Liegt auf dem Platz noch ein anderes Paket als das des Regals?
func _shop_seat_stale(seat: int) -> bool:
	var wanted: Resource = charm_shop.place_stock()[seat] if seat < charm_shop.place_count() else null
	var cell: Node3D = shop_pack_cells.get(seat)
	if cell == null or not is_instance_valid(cell):
		return wanted != null
	return wanted == null or int(_shop_pack_keys.get(seat, 0)) != wanted.get_instance_id()

## Ein Platz bekommt die Ware des Regals: das alte Paket ist fort, das neue liegt in der
## Mulde, das Schild nennt es. visible_now = vor Augen (sonst unter dem Tor).
func _restock_shop_seat(seat: int, visible_now: bool) -> void:
	if charm_shop == null or not is_instance_valid(charm_shop) or table_screen == null:
		return
	var anchors := charm_shop.place_anchors()
	var stock := charm_shop.place_stock()
	if seat >= anchors.size():
		return
	var wanted: Resource = stock[seat] if seat < stock.size() else null
	if _shop_seat_stale(seat):
		var old: Node3D = shop_pack_cells.get(seat)
		shop_pack_cells.erase(seat)
		_shop_pack_keys.erase(seat)
		if old != null and is_instance_valid(old):
			_free_body(old)
	if wanted != null and not shop_pack_cells.has(seat):
		var target := _data_cell_seat(anchors[seat]) + _shop_well()
		var cell := _spawn_shop_pack(wanted, target)
		shop_pack_cells[seat] = cell
		_shop_pack_keys[seat] = wanted.get_instance_id()
		cell.visible = _shop_packs_visible()
		_lay_shop_pack(cell, target)
		if visible_now:
			_materialize_ware(cell)
	var body: ShopPlaceBody = shop_place_bodies.get(seat)
	if body != null and is_instance_valid(body):
		body.show_sign(charm_shop.place_sign(seat))

## Eine Charm-Wanne bekommt den Charm des Regals (unter dem Tor bzw. hart).
func _restock_shop_charm(index: int) -> void:
	if charm_shop == null or not is_instance_valid(charm_shop):
		return
	var stock := charm_shop.charm_stock()
	_shop_charm_shown[index] = stock[index] if index < stock.size() else null
	var body: ShopPlaceBody = shop_charm_bodies.get(index)
	if body != null and is_instance_valid(body):
		body.show_sign(charm_shop.charm_sign(index))
	_sync_shop_charm_disks()

## Die Geräte der Wannen: je Wanne eines, es steht über Besuche und Läufe und zieht nur
## nach, wenn sich der Grundriß ändert.
func _write_shop_places() -> void:
	var plates := charm_shop.place_plate_rects()
	var pads := charm_shop.place_rects()
	for seat in charm_shop.place_count():
		_seat_place_body(shop_place_bodies, seat, "ShopPlace%d" % seat, plates[seat], pads[seat], -1.0)
	var wells := pads.duplicate()
	plates = charm_shop.charm_plate_rects()
	pads = charm_shop.charm_seat_rects()
	for i in SecretShopView.CHARMS:
		_seat_place_body(shop_charm_bodies, i, "ShopCharm%d" % i, plates[i], pads[i],
			_shop_charm_height())
	wells.append_array(pads)
	plates = charm_shop.patch_plate_rects()
	pads = charm_shop.patch_seat_rects()
	for k in SecretShopView.PATCHES:
		_seat_place_body(shop_patch_bodies, k, "ShopPatch%d" % k, plates[k], pads[k],
			PatchTileBody.HEIGHT, "patch_sign0")
	wells.append_array(pads)
	_sync_shop_deck_pads(wells)

## Der Sockel läßt die Schächte der Wannen offen.
func _sync_shop_deck_pads(pads: Array[Rect2]) -> void:
	var market := _secret_window()
	if secret_body == null or not is_instance_valid(secret_body) or market == null:
		return
	var center := market.position + market.size * 0.5
	var ppw := table_screen.pixels_per_world()
	var local: Array[Rect2] = []
	for pad in pads:
		local.append(Rect2((pad.position - center) / ppw, pad.size / ppw).grow(0.06))
	secret_body.set_pads(local)

func _seat_place_body(bodies: Dictionary, key: int, part: String, plate: Rect2, pad: Rect2,
		gate_top: float, sign_part := "pack_sign0") -> void:
	var frame := _shop_place_frame(plate, pad)
	if frame.is_empty():
		return
	var body: ShopPlaceBody = bodies.get(key)
	var sign_depth := charm_shop.part_px(sign_part).size.y / table_screen.pixels_per_world()
	if body == null or not is_instance_valid(body):
		body = ShopPlaceBody.new()
		body.name = part
		add_child(body)
		body.setup(frame["size"], frame["pad"], sign_depth, gate_top)
		body.shut_to(1.0, 0.0)  # ein neues Gerät steht zu, bis es bestückt ist
		bodies[key] = body
	elif body.plate != frame["size"]:
		body.setup(frame["size"], frame["pad"], sign_depth, gate_top)
	body.global_position = frame["seat"]

## Das Regal steht auf dem Sockel der Theke.
func _shop_deck() -> Vector3:
	return Vector3.UP * SecretShopBody.DECK

## Die Ware steht im Schacht ihrer Wanne, unter dem bündigen Tor.
func _shop_well(ware_height := -1.0) -> Vector3:
	return Vector3.UP * (SecretShopBody.DECK - ShopPlaceBody.well_for(ware_height))

func _shop_charm_height() -> float:
	return CharmProjectorView.TOP + LiftShaftView.FLOOR_CLEAR

## Grundriß einer Wanne in Welt: Mitte auf dem Sockel, Größe (Bild-oben, Bild-rechts)
## und die Mulde relativ dazu. Leer = noch nicht ausgelegt.
func _shop_place_frame(plate: Rect2, pad: Rect2) -> Dictionary:
	if table_screen == null or plate.size.x <= 0.0 or pad.size.x <= 0.0:
		return {}
	var origin := table_screen.pixel_to_world(plate.get_center()) + _shop_deck()
	var per_px := absf(table_screen.pixel_to_world(plate.get_center() + Vector2(1, 0)).z - origin.z)
	var offset := (pad.get_center() - plate.get_center()) * per_px
	return {"seat": origin, "size": Vector2(plate.size.y, plate.size.x) * per_px,
		"pad": Rect2(Vector2(-offset.y, offset.x) - Vector2(pad.size.y, pad.size.x) * per_px * 0.5,
			Vector2(pad.size.y, pad.size.x) * per_px)}

## Das Paket LIEGT auf seinem Platz, flach; ein Sonder-Stempel liegt als Riegel in seinem Bett.
func _lay_shop_pack(body: Node3D, target: Vector3) -> void:
	var hull := body as CardPackView
	if hull != null:
		hull.set_body_scale(CardPackView.BODY_SCALE)
		hull.lie_on_glass(target)
	else:
		body.global_position = target

## Ein Stück der Wanne: Karten- und Modul-Paket als HÜLLE (EINE Größe je Ding), der
## Sonder-Stempel als Riegel quer in seinem Bett.
func _spawn_shop_pack(ware: Resource, at: Vector3) -> Node3D:
	if ware is CardPack:
		var card_pack := ware as CardPack
		return _spawn_hull(card_pack.sort, at, card_pack.rarity)
	if ware is ModulePack:
		return _spawn_bag(ware as ModulePack, at)
	var root := SecretShopBody.dock_card(ware as Pack, self, true)
	root.global_position = at
	return root

## Ein Körper der Ware erscheint: Hülle oder Stempel.
func _materialize_ware(body: Node3D) -> void:
	if body is CardPackView:
		(body as CardPackView).materialize()
		return
	var stamp := SecretShopBody.stamp_of(body)
	if stamp != null:
		stamp.materialize()

func _ware_hover(body: Node3D, on: bool) -> void:
	if body is CardPackView:
		(body as CardPackView).set_hovered(on)
		return
	var stamp := SecretShopBody.stamp_of(body)
	if stamp != null:
		stamp.set_hovered(on)

## Wechselt gerade irgendeine Wanne unter ihrem Tor?
func _shop_packs_riding() -> bool:
	for bodies: Dictionary in [shop_place_bodies, shop_charm_bodies, shop_patch_bodies]:
		for key: int in bodies:
			var body: ShopPlaceBody = bodies[key]
			if is_instance_valid(body) and (body.held or body.riding()):
				return true
	return false

## Der Abbruch: jeder schwebende Wechsel läuft nach, jedes Tor steht. Der EINE Aufräum-Pfad.
func _settle_shop_pack_shaft() -> void:
	for bodies: Dictionary in [shop_place_bodies, shop_charm_bodies, shop_patch_bodies]:
		for key: int in bodies:
			var body: ShopPlaceBody = bodies[key]
			if is_instance_valid(body):
				body.settle_hard()

## Die Theke ist ein Möbel: ihre Körper stehen, solange ein Lauf läuft.
func _shop_packs_visible() -> bool:
	return run != null and charm_shop != null and is_instance_valid(charm_shop)

## Je Bild: Tore folgen der Runde, Schilder lesen Preis und Kaufkraft, die Mulden folgen.
func _sync_shop_pack_visibility() -> void:
	if charm_shop == null or not is_instance_valid(charm_shop):
		return
	charm_shop.set_selling(_shop_selling())
	# Vor dem ersten Kassieren stehen die Wannen schon - leer, mit geschlossenem Tor.
	if shop_place_bodies.is_empty() and _shop_packs_visible():
		_write_shop_packs()
	var show := _shop_packs_visible()
	for seat: int in shop_pack_cells:
		var cell: Node3D = shop_pack_cells[seat]
		if cell != null and is_instance_valid(cell) and cell.visible != show:
			cell.visible = show
	for seat: int in shop_place_bodies:
		var body: ShopPlaceBody = shop_place_bodies[seat]
		if not is_instance_valid(body):
			continue
		body.visible = show
		if show and not body.held:
			body.show_sign(charm_shop.place_sign(seat))
	for i: int in shop_charm_bodies:
		var body: ShopPlaceBody = shop_charm_bodies[i]
		if not is_instance_valid(body):
			continue
		body.visible = show
		if show and not body.held:
			body.show_sign(charm_shop.charm_sign(i))
	for k: int in shop_patch_bodies:
		var body: ShopPlaceBody = shop_patch_bodies[k]
		if not is_instance_valid(body):
			continue
		body.visible = show
		if show and not body.held:
			body.show_sign(charm_shop.patch_sign(k))
		var tile: PatchTileBody = shop_patch_tiles.get(k)
		if tile != null and is_instance_valid(tile):
			tile.visible = show and _shop_patch_shown.get(k) != null
	_sync_shop_pack_recesses(show)

## Die Mulden der Paket-Wannen: je Platz Körper, Saumfarbe und Loch; steht kein Wechsel,
## liegt jedes Paket in seiner Mulde.
func _sync_shop_pack_recesses(show: bool) -> void:
	if table_screen == null:
		return
	var slots: Array[Dictionary] = []
	if show and charm_shop.places_laid_out():
		var anchors := charm_shop.place_anchors()
		var stock := charm_shop.place_stock()
		for i in anchors.size():
			slots.append({"point": _data_cell_seat(anchors[i]) + _shop_well(),
				"pack": stock[i] if i < stock.size() else null})
	var no_shafts: Array[int] = []
	_sync_recess_row(_shop_pack_recesses, TableScreen.SHOP_BAY_PITS, slots, no_shafts)
	if _shop_packs_riding():
		return
	for i in slots.size():
		var rest: Vector3 = slots[i]["point"]
		var cell := shop_pack_cells.get(i) as CardPackView
		if cell == null:
			var root: Node3D = shop_pack_cells.get(i)
			if root != null and is_instance_valid(root):
				root.global_position = rest
			continue
		if not is_instance_valid(cell) or cell.busy():
			continue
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
			recess.seat(glass, CardPackView.BODY_SCALE, float(slots[i].get("pitch", 0.0)))
			wanted = not _recess_covered(_recess_rect(glass, recess.opening_half()), covering)
		if not wanted:
			table_screen.clear_pit(pit)
			if recess != null and is_instance_valid(recess):
				recess.visible = false
			continue
		recess.visible = true
		var ware: Variant = slots[i]["pack"]
		var shade: Color = StampStoreView.EMPTY_TINT
		if ware is Pack:
			var pack := ware as Pack
			shade = StampStoreView.pack_tint(pack)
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

## Der Griff auf eine offene Wanne: das liegende Paket hebt sich an und leuchtet auf.
## GEFRAGT je Bild (der Zeiger liegt auf dem Tisch).
func _sync_shop_pack_hover() -> void:
	if charm_shop == null or not is_instance_valid(charm_shop):
		return
	var pixel := Vector2(-1, -1)
	if _shop_packs_visible() and charm_shop.selling and _table_operable() and not _shop_packs_riding():
		pixel = _screen_pixel(get_viewport().get_mouse_position())
	var rects := charm_shop.place_rects()
	var hovered := -1
	for seat: int in shop_pack_cells:
		if pixel.x >= 0.0 and seat < rects.size() and rects[seat].has_point(pixel):
			hovered = seat
			break
	for seat: int in shop_pack_cells:
		var cell: Node3D = shop_pack_cells[seat]
		if cell != null and is_instance_valid(cell):
			_ware_hover(cell, seat == hovered)
	# Die Kachel unter dem Zeiger leuchtet auf (Wanne samt Schild).
	var plates := charm_shop.patch_plate_rects()
	for k: int in shop_patch_tiles:
		var tile: PatchTileBody = shop_patch_tiles[k]
		if tile != null and is_instance_valid(tile) and not tile.broken:
			var on := pixel.x >= 0.0 and k < plates.size() and plates[k].has_point(pixel)
			tile.set_glow(PATCH_HOVER_GLOW if on else 1.0)

## Laufwechsel: die Ware des alten Ladens liegt nirgends mehr, die Tore stehen zu.
func _drop_shop_packs() -> void:
	_settle_shop_pack_shaft()
	_patch_flight_hard()
	for seat: int in shop_pack_cells:
		_free_body(shop_pack_cells[seat])
	shop_pack_cells.clear()
	_shop_pack_keys.clear()
	_shop_charm_shown.clear()
	_shop_patch_shown.clear()
	for k: int in shop_patch_tiles:
		var tile: PatchTileBody = shop_patch_tiles[k]
		if tile != null and is_instance_valid(tile):
			tile.visible = false
	for bodies: Dictionary in [shop_place_bodies, shop_charm_bodies, shop_patch_bodies]:
		for key: int in bodies:
			var body: ShopPlaceBody = bodies[key]
			if is_instance_valid(body):
				body.show_sign({})
				body.shut_to(1.0, 0.0)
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

## Ein Stempel als Wurfkörper - sein Riegel, quer liegend: geopfert wird, was der Knopf
## genannt hat.
func _throw_cell_body(at: Vector3, pack: Pack) -> Node3D:
	var holder := Node3D.new()
	holder.name = "WurfStempel"
	add_child(holder)
	holder.global_position = at
	var stick := StampStick.new()
	holder.add_child(stick)
	stick.setup(pack, true)
	stick.lay_in_bed()
	return holder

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
# Mit dem Zurren der Runde sinkt das ganze Pool-Tray als TRÄGER auf die Plattform und
# bleibt dort sichtbar stehen. Jeder Würfel hat EINEN festen Sitz; was in der Grube liegt,
# hinterläßt eine Lücke. Nach der Hand fliegt jeder Würfel im Trage-Bogen auf seinen Sitz
# zurück (_fly_dice_home), am Rundenende hebt die Plattform den vollen Träger herauf.

## Wie tief eine Würfel-Hebebühne fährt: der Würfel muß durch sein Öffnungsband passen
## (Ruhehöhe plus halber Würfel), sonst streift er den Sturz. rest: die Ruhehöhe des Trays.
func _tray_shaft_depth(rest := DiceTrayView.FLOAT_HEIGHT) -> float:
	var top := rest + DiceTrayView.DIE_SCALE * DieBuilder.HALF_EXTENT
	return maxf(LiftShaftView.standard_depth(), top * LiftShaftView.SHAFT_ROOM)

## Die Park-Tiefe der RUNDE: die sitzenden Würfel stehen mit ihrer Oberseite
## POOL_SEATED_PROUD über der Fläche. Kein Schirm darüber - sie durchstießen ihn.
func _pool_park_depth() -> float:
	return _pool_rest() + DiceTrayView.DIE_SCALE * DieBuilder.HALF_EXTENT - POOL_SEATED_PROUD

## Die Ruhehöhe der Vorrats-Würfel (sitzend), für jede Rechnung am Vorrat.
func _pool_rest() -> float:
	return pool_tray_view.rest_height() if pool_tray_view != null else DiceTrayView.FLOAT_HEIGHT

## Der Grundriß des Vorrats-Platzes - und damit des offenen PITs: das ganze
## Slotraster des Trays plus Saum, gerechnet vom HEIMAT-Ort. Der Träger rückt
## darunter vor, das Loch bleibt stehen.
func _pool_field() -> Dictionary:
	if pool_tray_view == null or pool_tray_view.slot_roots.is_empty():
		return {}
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for i in pool_tray_view.slot_roots.size():
		var at := _pool_tray_home + pool_tray_view.field_offset(i)
		lo = Vector2(minf(lo.x, at.x), minf(lo.y, at.z))
		hi = Vector2(maxf(hi.x, at.x), maxf(hi.y, at.z))
	return _field_of(lo, hi)

func _field_of(lo: Vector2, hi: Vector2) -> Dictionary:
	return {
		"at": Vector3((lo.x + hi.x) * 0.5, 0.0, (lo.y + hi.y) * 0.5),
		"half": Vector2((hi.x - lo.x) * 0.5 + TRAY_PIT_SEAM.x,
			(hi.y - lo.y) * 0.5 + TRAY_PIT_SEAM.y),
	}

## Wie weit der vordere Hohlraum des Vorrats reichen darf: bis vor die Prägebank - darunter
## liegt die Prägebank. Zwilling von _bet_cavity_reach.
func _pool_cavity_reach(field: Dictionary) -> float:
	if table_screen == null or field.is_empty():
		return 0.0
	var workshop: WorkshopView = table_screen.workshop_window
	if workshop == null or not is_instance_valid(workshop):
		return 0.0
	var area := workshop.store_rect_global()
	if area.size.x <= 0.0 or area.size.y <= 0.0:
		return 0.0
	var at: Vector3 = field["at"]
	var front := at.x - (field["half"] as Vector2).x
	# Bild-oben ist Welt +X: die Oberkante des Lagers liegt dem Pool am nächsten.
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

# --- Der TRÄGER: Sitz-Plan und Park ---------------------------------------------

## Der Träger steht die ganze Runde auf der Grubensohle unter seinem Heimat-Ort; gespielte
## Würfel fliegen auf ihre Sitze zurück, darum rollt nichts.
func _carrier_park() -> Vector3:
	var at := _pool_tray_home
	if pool_shaft != null and is_instance_valid(pool_shaft):
		at.y -= pool_shaft.park_y()
	return at

## Der harte Stand des Trägers - jeder Abbruch geht durch ihn.
func _seat_carrier_hard() -> void:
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
	# Der Vorrat braucht jeden Sitz: die Würfel der Prägebank sind sofort daheim.
	_bench_dice_home_hard()
	# Der Träger braucht seinen ganzen Sitz-Plan, bevor sein Loch daran gemessen wird.
	pool_tray_view.ensure_capacity(maxi(_round_seat_count, 1))
	var field := _pool_field()
	if field.is_empty():
		return
	_pool_standing = false
	_pool_parked_field = field
	_tray_stage_gen += 1
	_refresh_deck_trays()  # ab hier trägt das Tray den Sitz-Plan, nicht die Aufreihung
	# Versenkt spiegelt der Vorrat nicht - sein Bild geisterte sonst über der Fläche.
	ScreenReflection.set_reflective(pool_tray_view, false)
	var shaft := _pool_shaft_on(field)
	if shaft == null:
		_seat_carrier_hard()
		return
	var tween := shaft.run_park([], [], [], [], 0.0, Callable(),
		[pool_tray_view], [_pool_tray_home])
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

## Die Belegung des geparkten Trägers: Sitz i IST Stapel-Eintrag i; was in der Grube liegt
## oder heimfliegt, ist Lücke.
func _carrier_seats() -> Array[DieDefinition]:
	var seats: Array[DieDefinition] = []
	for d in mini(_round_seat_count, round_pool_kinds.size()):
		var def: DieDefinition = round_pool_kinds[d]
		seats.append(def if def != null and not _die_out(def) and _tray_shows(def) else null)
	return seats

## Der Sitz eines Stapel-Eintrags: ein angehängter Block (Phönix, Bumerang) sitzt auf seinem eigenen Platz.
func _seat_of(deck_index: int) -> int:
	if deck_index < _round_seat_count or deck_index >= round_pool_kinds.size():
		return deck_index
	return round_pool_kinds.find(round_pool_kinds[deck_index])

## Liegt der Würfel gerade nicht im Vorrat (Grube oder Heimweg)?
func _die_out(def: DieDefinition) -> bool:
	return active_kinds.has(def) or _dice_flying.has(def)

## Wird der Sitz in dieser Runde noch gezogen?
func _seat_pending(seat: int) -> bool:
	for d in range(next_draw_index, round_pool_kinds.size()):
		if _seat_of(d) == seat and not _sits_out(round_pool_kinds[d]):
			return true
	return false

# --- Der HEIMWEG: nach der Hand fliegt jeder Würfel an seinen Sitz zurück --------

## Die liegenden Würfel heben ab und fliegen im Trage-Bogen gestaffelt (von links) an ihren Sitz im
## Vorrat. Gebucht ist nichts: der Vorrat hält sie längst, bis zur Landung bleibt ihr Sitz leer.
## from[i] = Weltlage des Grubenkörpers oder null (ohne Körper ist er sofort daheim).
func _fly_dice_home(defs: Array[DieDefinition], from: Array) -> void:
	var items: Array[Dictionary] = []
	for i in defs.size():
		if defs[i] != null and i < from.size() and from[i] != null and _home_seat(defs[i]) >= 0:
			items.append({"def": defs[i], "at": from[i]})
	if _pool_standing or table_screen == null or pool_tray_view == null:
		return
	items.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return (a["at"] as Transform3D).origin.z < (b["at"] as Transform3D).origin.z)
	var generation := _tray_stage_gen
	for k in items.size():
		var def: DieDefinition = items[k]["def"]
		var start: Transform3D = items[k]["at"]
		var body := _exit_die_body(def, start)
		var seat := _home_seat(def)
		var tween := create_tween()
		tween.tween_interval(float(k) * DICE_HOME_STAGGER)
		tween.tween_method(func(t: float) -> void: _pose_die_home(body, start, seat, t), 0.0, 1.0, DICE_HOME_TIME) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		tween.tween_callback(func() -> void:
			if generation == _tray_stage_gen:
				_land_die_home(def))
		_dice_flying[def] = {"body": body, "tween": tween}
	if not items.is_empty():
		_sfx(&"card_lift")

## Der eigene Sitz eines Würfels in dieser Runde (-1 = keiner).
func _home_seat(def: DieDefinition) -> int:
	var d := round_pool_kinds.find(def)
	return d if d >= 0 and d < _round_seat_count else -1

## Die Lage eines Sitzes, wie der Vorrat seinen Würfel dort zeigt (Welt).
func _seat_transform(seat: int) -> Transform3D:
	var root := pool_tray_view.slot_roots[seat]
	var local := Vector3(pool_tray_view.slot_offset(seat).x + pool_tray_view.slot_slide[seat],
		pool_tray_view.slot_base_y[seat] + pool_tray_view.slot_lift[seat], pool_tray_view.slot_offset(seat).z)
	return (root.get_parent() as Node3D).global_transform * Transform3D(
		Basis(Vector3.UP, DiceTrayView.YAW_REST).scaled(Vector3.ONE * DiceTrayView.DIE_SCALE), local)

## Erst steil aus der Grube, dann im Bogen auf den Sitz; die Lage dreht sich unterwegs in die des Sitzes.
func _pose_die_home(body: Node3D, start: Transform3D, seat: int, t: float) -> void:
	if not is_instance_valid(body):
		return
	var to := _seat_transform(seat)
	var rise := smoothstep(0.0, 0.2, t)
	var h := smoothstep(0.1, 1.0, t)
	var at := start.origin.lerp(to.origin, h)
	at.y = lerpf(start.origin.y, to.origin.y, h) + DICE_HOME_LIFT * rise * (1.0 - h) + DICE_HOME_HUMP * 4.0 * h * (1.0 - h)
	var from_q := start.basis.orthonormalized().get_rotation_quaternion()
	var to_q := to.basis.orthonormalized().get_rotation_quaternion()
	body.global_transform = Transform3D(Basis(from_q.slerp(to_q, smoothstep(0.1, 0.8, t)))
		.scaled(Vector3.ONE * DiceTrayView.DIE_SCALE), at)

## Gelandet: der Körper geht, der Sitz zeigt den Würfel wieder.
func _land_die_home(def: DieDefinition) -> void:
	var flight: Dictionary = _dice_flying.get(def, {})
	_dice_flying.erase(def)
	_drop_stage_body(flight.get("body"))
	if pool_tray_view != null and run != null:
		_refresh_dice_trays()

func _dice_home_busy() -> bool:
	return not _dice_flying.is_empty()

## Der harte Weg: alle Würfel sofort daheim (Klick, Rundenende, Laufwechsel).
func _dice_home_hard() -> void:
	if _dice_flying.is_empty():
		return
	for def in _dice_flying.keys():
		var flight: Dictionary = _dice_flying[def]
		var tween: Variant = flight.get("tween")
		if tween is Tween and (tween as Tween).is_valid():
			(tween as Tween).kill()
		_drop_stage_body(flight.get("body"))
	_dice_flying.clear()
	if pool_tray_view != null and run != null:
		_refresh_dice_trays()

## Ein Linksklick springt den Heimweg ans Ende.
func _skip_dice_home(event: InputEvent) -> void:
	var button := event as InputEventMouseButton
	if button != null and button.pressed and button.button_index == MOUSE_BUTTON_LEFT and _dice_home_busy():
		_dice_home_hard()

## Der Wegwerf-Körper des Heimwegs: derselbe Bau wie ein Grubenwürfel, ohne Physik, in der Lage
## des Originals gespawnt - der Tausch ist unsichtbar.
func _exit_die_body(def: DieDefinition, pose: Transform3D) -> Node3D:
	var die := _lying_die_body(def, -1)
	add_child(die)
	die.global_transform = Transform3D(pose.basis.orthonormalized(), pose.origin)
	die.scale = Vector3.ONE * DiceTrayView.DIE_SCALE
	ScreenReflection.mark_reflective(die)
	return die

func _drop_stage_body(body: Variant) -> void:
	if body == null or not is_instance_valid(body):
		return
	var node := body as Node
	if node.get_parent() != null:
		node.get_parent().remove_child(node)
	node.queue_free()

## Ein Würfel in Tray-Lage: die gemerkte Seite oben, die Ziffer aufrecht.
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

# --- Das Rundenende: der Vorrat steigt -------------------------------------------

## Erst wenn der letzte Würfel daheim ist, hebt die Plattform den Träger herauf. Fire-and-forget
## mit Lauf- und Generationsmarke (Polling: ein Reset darf nicht auf ein Signal warten, das nie kommt).
func _play_tray_return() -> void:
	var generation := _tray_stage_gen
	var launched := run
	while _dice_home_busy():
		await get_tree().process_frame
		if generation != _tray_stage_gen or run != launched:
			return
	if _pool_standing or pool_shaft == null or not is_instance_valid(pool_shaft):
		_stand_pool_tray_hard()
		return
	# Endzustand zuerst: der Träger steht ab hier auf seinem Heimat-Sitz.
	_pool_standing = true
	pool_tray_view.visible = true
	pool_tray_view.global_position = _carrier_park()
	_refresh_dice_trays()
	var rise := pool_shaft.run_rise([pool_tray_view], [_pool_tray_home], 0.0)
	if rise == null:
		_stand_pool_tray_hard()
		return
	await rise.finished
	if generation != _tray_stage_gen or run != launched:
		return
	_stand_pool_tray_hard()

## Der harte Endzustand des Vorrats: das Tray steht gefüllt auf seinem Platz, die Grube ist zu.
func _stand_pool_tray_hard() -> void:
	_dice_home_hard()
	_pool_standing = true
	_pool_parked_field = {}
	_seat_carrier_hard()
	if pool_shaft != null and is_instance_valid(pool_shaft):
		pool_shaft.settle_hard()
	# Wieder oben: alle Würfel stehen im Pool, die Bank ist leer.
	if run != null:
		_refresh_dice_trays()
	# Der Vorrat spiegelt wieder - NACH dem Auffüllen, damit neu gebaute Slots die
	# Marke bekommen (ensure_capacity baut den Würfelkörper frisch).
	if pool_tray_view != null:
		ScreenReflection.set_reflective(pool_tray_view, true)

## Der EINE harte Aufräum-Pfad der ganzen Bühne: Heimweg am Ziel, die Plattform bündig, alle Löcher
## zu, das Pool-Tray steht. Laufwechsel, Rundenstart und jeder Abbruch gehen durch ihn.
func _reset_tray_stage_hard() -> void:
	_tray_stage_gen += 1
	_dice_home_hard()
	_settle_deck_glass_hard()  # und eine offene Glas-Ansicht
	_stand_pool_tray_hard()
	_sync_pool_feeder(true)
#endregion

#region Die GLAS-ANSICHT
# Der Vorrat hat ZWEI Ansichten, und ein DOPPELKLICK aufs Pool-Feld legt um: die
# KÖRPER (die schwebenden Würfel) oder das RASTER. Im Raster versinkt der Vorrat per
# Plattform TIEF im Tisch (unter dem Glas darf nichts herausragen), der Gruben-Schirm
# fährt darüber zu und trägt die ANZEIGE - und darauf liegt das Netz-Raster des ganzen
# Vorrats, Sitz i = Zelle i. Ein Tipp legt den Block auf die Prägebank, ein Zug tauscht
# zwei Würfel eines Blocks. Hinein führt der DOPPELKLICK, hinaus der Rechtsklick; danach
# steht die RUNDEN-Konfiguration der Maschine wieder unverändert da (flach, ohne Schirm).

## Der Akzent des Glases: das Teal der Maschine, keine Wett-Farbe.
const DECK_GLASS_TINT := LiftShaftView.GLOW_COLOR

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

## Die Kopfzeile sagt, was der Tipp tut.
const DECK_GLASS_TITLE := "Ziehen tauscht zwei Würfel im Block · Tippen fährt zur Werkstatt"

## Steht die Ansicht? Dieses Bit ist der EINE Schreiber, und die Marke schützt jede
## Fahrt.
var _deck_glass := false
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

## Die Kamera eng auf diesen Rahmen (kein Moduswechsel - die Station bleibt).
## Die Ansicht schaut senkrecht von oben allein aufs Raster.
func _frame_deck_glass() -> void:
	var field := _pool_parked_field if not _pool_parked_field.is_empty() else _pool_field()
	if field.is_empty():
		return
	var half: Vector2 = field["half"]
	# Die Kopfzeile darf aus dem Bild fallen: oben (Welt +X) wird ihr Band abgeschnitten.
	var at: Vector3 = field["at"] - Vector3(half.x * DECK_GLASS_TOP_CROP, 0.0, 0.0)
	camera_rig.frame_rect_top(at, Vector2(half.y, half.x * (1.0 - DECK_GLASS_TOP_CROP)),
		DECK_GLASS_TOP_MARGIN)

## Zurück an die gemerkte Station - idempotent, denn Wahl, Abbruch und der harte
## Weg gehen alle hier durch.
func _restore_deck_glass_camera() -> void:
	camera_rig.release_tilt_immediately()
	if _deck_glass_home.is_empty():
		return
	var home := _deck_glass_home
	_deck_glass_home = {}
	camera_rig.restore_pose(home)

## Der gesäumte Sitz des Rasters: keiner (die Prägebank zeigt einen ganzen Block).
func _deck_glass_target() -> int:
	return -1

## ÖFFNEN: der Vorrat sinkt TIEF und mit bestelltem Schirm, und erst wenn das Glas
## GESCHLOSSEN steht, geht das Raster darauf auf. Fire-and-forget mit Lauf- und
## Generationsmarke; jeder Abbruch landet hart.
func _open_deck_glass() -> void:
	if _deck_glass or run == null or not _fach_swap_live():
		return
	if pool_tray_view == null or table_screen == null:
		return
	var field := _pool_field()
	if field.is_empty():
		return
	_deck_glass = true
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
	window.show_pool(DECK_GLASS_TITLE, run.owned_pool, pool_tray_view.columns,
		_deck_glass_target())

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
	_deck_glass_closing = true
	_deck_glass_gen += 1
	var generation := _deck_glass_gen
	var launched := run
	_restore_deck_glass_camera()  # der Rückflug läuft neben der Auffahrt
	_hide_deck_glass_window()
	if pool_shaft == null or not is_instance_valid(pool_shaft) or pool_tray_view == null:
		_settle_deck_glass_hard()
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
## sie quer über die Kacheln. Sobald der Vorrat wieder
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
	var waiting: Array[bool] = []
	var live := not _pool_standing and not _deck_glass
	for i in rows * columns:
		shown.append(i < pool_tray_view.slot_defs.size() and pool_tray_view.slot_defs[i] != null)
		# In der Runde leuchten nur Sitze, die noch gezogen werden; gespielte Würfel sitzen dunkel.
		waiting.append(shown[i] and (not live or _seat_pending(i)))
	var next_draw := int(_next_live_draw()["draw"])
	var first := _seat_of(next_draw) if live and next_draw < round_pool_kinds.size() else -1
	var state := PoolFeederSled.feeder_state(rows, columns, waiting, _pool_feeder_marks(), live, 0, first)
	hard = hard or not pool_tray_view.is_visible_in_tree()
	pool_feeder_sled.seat(state["seats"], hard)
	if _pool_standing:
		# Ein Tipp, der nur anheften darf, hebt keine Schale.
		var carried := block_drag_row if block_drag_row < 0 or _block_swap_live() else -1
		pool_feeder_sled.carry(carried, block_drag_over if carried >= 0 else -1, hard)
	elif pool_feeder_sled.rows_moved():
		pool_feeder_sled.settle_rows_hard()
	pool_feeder_sled.set_muted(_deck_glass and not _deck_glass_closing)
	# An der Werkstatt steht das Schild rechts der Würfel, zur Bank hin.
	pool_feeder_sled.set_label_side(camera_rig.mode == CameraRig.Mode.WORKSHOP, hard)
	pool_tray_view.block_shift = pool_feeder_sled.seat_shift()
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
	var marked: Array[int] = [grip] if grip >= 0 else _block_shown_rows()
	for row in marked:
		if row >= 0 and row < lamps.size():
			lamps[row] = PoolFeederSled.GEWAEHLT
	# Überspannung: der aussetzende Block steht rot; Treffer neben der Bank blitzen.
	var out_row := _sitting_out_row()
	if out_row >= 0 and out_row < lamps.size():
		lamps[out_row] = PoolFeederSled.ERSATZ
	var now := Time.get_ticks_msec()
	for row: int in _vorrat_flash.keys():
		if int(_vorrat_flash[row]) < now:
			_vorrat_flash.erase(row)
		elif row < lamps.size():
			lamps[row] = PoolFeederSled.NAECHSTER
	if block_drag_over >= 0 and block_drag_over != block_drag_row and block_drag_over < lamps.size():
		lamps[block_drag_over] = PoolFeederSled.NAECHSTER
	pool_feeder_sled.set_row_states(lamps, 0)
	pool_feeder_frame.seat({"count": state["count"], "live": live,
		"next_col": state["next_col"], "col_shift": pool_feeder_sled.seat_shift()}, hard)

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
	}

## Sitz -> GEWAEHLT/ERSATZ: der Vorrat ist fest, es gibt keine Marken mehr.
func _pool_feeder_marks() -> Dictionary:
	return {}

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

## Tipp auf ein Netz: das Raster schließt, sein Block kommt auf die Bank, und die Kamera fährt an
## die WERKSTATT. Die gemerkte Station wird dabei vergessen.
func _on_deck_glass_cell_pressed(index: int) -> void:
	if not _deck_glass or run == null:
		return
	if index < 0 or index >= run.owned_pool.size():
		return
	_deck_glass_home = {}
	_close_deck_glass()
	_choose_bench_block(GameRun.block_of(index))
	# again: wer das Raster AN der Werkstatt aufschlug, steht schon im Modus WORKSHOP.
	_zoom_to_mode(CameraRig.Mode.WORKSHOP, true)

## Netz auf Netz gezogen: die beiden tauschen, das Raster folgt über pool_changed.
func _on_deck_glass_reordered(from_index: int, to_index: int) -> void:
	if not _deck_glass or run == null or _dice_editing_locked():
		return
	if not run.swap_pool(from_index, to_index):
		_sfx(&"pack_pick", 0.0, 0.6)  # getauscht wird nur im eigenen Block
		_show_deck_glass_window()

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

## Die eine Rolle, die ein Plot trägt: sein GEWINN; die Rechnung der Steuerwetten
## reist als Licht.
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
## nicht erst in einer Wett-Pose: die Auffahrt einer erfüllten Wette spielt SOFORT.
## Nur eine laufende Kamerafahrt und ein verdeckter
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
			# Am Tresen sind Geld und Energie ein ganzes Tablett ihres Geräts.
			prize["tray"] = true
			out[_bet_slot(index, BET_ROLE_PRIZE)] = prize
	return out

## Der Körper eines GEWINNS - was die Wette NENNT, liegt da: Geld als echte
## Stückelung, Energie als lose Elkos, ein Einzelstück als geprägte
## Marke. Und jedes Paket als versiegelte Karte IHRER Sorte und Größe: die stehen
## seit dem Auswürfeln der Auslage fest, also wirbt der Tresen mit dem, was er wirklich
## ausschüttet.
func _bet_price_spec(bet: SideBet) -> Dictionary:
	match bet.payout_kind:
		SideBet.Payout.MONEY:
			return {"body": "chips", "amount": CharmEffects.side_bet_money(
				bet.reward_money(), run.charm_ids())}
		SideBet.Payout.ENERGY:
			return {"body": "energy", "count": bet.reward_energy()}
		SideBet.Payout.PART:
			return {"body": "token", "text": "MODUL", "tint": CasinoStyle.GOLD_INTENSE,
				"part": bet.reward_part()}
		SideBet.Payout.POWERBANK:
			return {"body": "token", "text": "POWERBANK", "tint": CasinoStyle.ENERGY}
		SideBet.Payout.CARD_PACK:
			# Die Hülle: geöffnet wird nach dem Kassieren, in der Grube.
			var card_pack := bet.reward_card_pack()
			return {"body": "card_pack", "sort": card_pack.sort,
				"count": 1, "rarity": card_pack.rarity}
		SideBet.Payout.DICE_PACK:
			var soul_pack := bet.reward_soul_pack()
			return {"body": "card_pack", "sort": soul_pack.sort,
				"count": 1, "rarity": soul_pack.rarity}
	return _bet_pack_spec(bet)

## Die Karten eines Karten-Gewinns in ihrer echten Sorte und Seltenheit.
func _bet_pack_spec(bet: SideBet) -> Dictionary:
	var packs := bet.reward_cards()
	var rarity := packs[0].rarity if not packs.is_empty() else Pack.RARITY_COMMON
	return {"body": "cell", "sort": bet.reward_shelf(), "rarity": rarity,
		"count": maxi(packs.size(), 1), "packs": packs}

## Die Signatur eines Platzes: eine andere heißt ANDERER Körper. Der ORT (unten/oben)
## steht bewusst NICHT darin - die Auffahrt ist eine FAHRT desselben Körpers, kein
## Neubau.
func _bet_spec_key(spec: Dictionary) -> String:
	return "%s|%s|%d|%d|%d|%s|%s|%s" % [spec.get("body", ""), spec.get("sort", ""),
		int(spec.get("rarity", Pack.RARITY_COMMON)), int(spec.get("count", 0)),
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
		return _spawn_hull(String(spec.get("sort", "")), target,
			int(spec.get("rarity", Pack.RARITY_COMMON)))
	if body_kind == "cell":
		# Jeder gewonnene Stempel liegt selbst da, 1:1.
		var stack := BetCardStack.new()
		add_child(stack)
		var packs: Array[Pack] = []
		packs.assign(spec.get("packs", []))
		stack.setup(packs, float(spec.get("span", _bet_plot_world_span(int(spec.get("spot", -1))))))
		stack.seat_hard(target)
		return stack
	var prize := BetPrizeView.new()
	add_child(prize)
	var tint: Color = spec.get("tint", CasinoStyle.GOLD_INTENSE)
	match body_kind:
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
		"cell":
			var packs: Array = spec.get("packs", [])
			if packs.is_empty():
				return null
			var pack: Pack = packs[0]
			var sort := Pack.shelf_of(pack)
			return BetRewardBody.card(pack, sort, StampStoreView.COLORS.get(sort, Color.WHITE),
				pack.display_name)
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
		return CardPackView.lying_height(CardPackView.BODY_SCALE)
	return 0.0

## Hart auf seinen Platz - der Endzustand steht zuerst, gefahren wird nur der Weg.
func _seat_bet_body(body: Node3D, target: Vector3) -> void:
	if body is CardPackView:
		(body as CardPackView).lie_on_glass(target)
	elif body is BetPrizeView:
		(body as BetPrizeView).seat_hard(target)
	elif body is BetCardStack:
		(body as BetCardStack).seat_hard(target)
	else:
		body.global_position = target

## Ein Körper taucht an Ort und Stelle auf - der Weg ohne Maschine (niemand sieht
## hin, also fährt nichts).
func _appear_bet_body(body: Node3D) -> void:
	if body is CardPackView:
		(body as CardPackView).materialize()
	elif body is BetPrizeView:
		(body as BetPrizeView).materialize()
	elif body is BetCardStack:
		(body as BetCardStack).materialize()

func _flare_bet_body(body: Node3D) -> void:
	if body == null or not is_instance_valid(body):
		return
	if body is CardPackView:
		(body as CardPackView).flare()
	elif body is BetPrizeView:
		(body as BetPrizeView).flare()
	elif body is BetCardStack:
		(body as BetCardStack).flare()

func _set_bet_hovered(body: Node3D, on: bool) -> void:
	if body is CardPackView:
		(body as CardPackView).set_hovered(on)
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
	return maxf(LiftShaftView.standard_depth(), tallest * LiftShaftView.SHAFT_ROOM)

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
## hebt an, was OBEN unter dem Zeiger steht (gefragt, nie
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
## je Ware-Gewinn seine Karte (bzw. Marke) am Tresen, reist als Meteor zum Hub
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
	# ALLE ZUGLEICH: jede Karte versinkt in ihrer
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
# bei seiner Ankunft tickt ihre Zeile. Einen KÖRPER stellt dabei nur WARE (Karte,
# Marke) - als Ablage-ZEILE unter GESAMT, links ihr Name, rechts die Fassung, aus der
# er steigt; Geld und ⚡ sind Zeilen wie jede andere Quelle. Das KASSIEREN senkt die
# Körper wieder ein, und erst DANN reist der Gewinn als Licht an sein Ziel. Die Körper
# sind reine ANZEIGE - jede Zahl steht längst in GameRun, keine Buchung hängt an ihnen.

## Ob der Gewinn dieser Wette als Körper auf der Ablage steht: Ware ja, Geld und ⚡
## nein.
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
	return maxf(LiftShaftView.standard_depth(), _bet_body_height(body) * LiftShaftView.SHAFT_ROOM)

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
		var cell_rect: Rect2 = _payout_cells()[slot]
		var mid_y := cell_rect.get_center().y
		spec["span"] = absf(table_screen.pixel_to_world(Vector2(cell_rect.end.x, mid_y)).z
			- table_screen.pixel_to_world(Vector2(cell_rect.position.x, mid_y)).z)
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
## ⚡ zur Bank, Paket und Sonderposten auf ihren reservierten Lager-Platz, wo der
## zurückgehaltene Stempel erscheint, ein Modul fährt zu den
## Chips. Die Presse-Marke zeigt sich selbst.
func _fly_payout_targets() -> void:
	if table_screen == null:
		_payout_claims.clear()
		_payout_packs.clear()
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

## Das Licht EINER kassierten Wette. JEDES gewährte Paket
## bekommt seinen eigenen Kometen auf seinen reservierten Lager-Platz.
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
				_fly_pack_to_store(workshop, pack.pack_uid, hub_px, tint)
			else:
				get_tree().create_timer(float(i) * STAMP_METEOR_GAP).timeout.connect(
					func() -> void:
						if run == launched and is_instance_valid(workshop):
							_fly_pack_to_store(workshop, pack.pack_uid, hub_px, tint))
	# Das Modul wartet längst in pending_parts - sein Licht fährt Hub -> Chips.
	if bet.payout_kind == SideBet.Payout.PART:
		var part := bet.reward_part()
		if part != null:
			table_screen.part_delivery_comet(hub_px, part.tint())
	# Die Powerbank ist längst gebucht; ihr Licht fährt zur Akku-Bank.
	if bet.payout_kind == SideBet.Payout.POWERBANK:
		_fly_energy_to_capacitor()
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
## sie erscheinen erst nach dem Kassieren im Lager. Armiert wird im selben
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


func _free_payout_bodies(bodies: Array) -> void:
	for body in bodies:
		_payout_leaving.erase(body)
		_free_bet_body(body)

func _settle_payout_shafts() -> void:
	if payout_shaft != null and is_instance_valid(payout_shaft):
		payout_shaft.settle_hard()

## Der EINE Aufräum-Pfad der Ablage: jeder Körper frei, jede Sektion bündig, jedes Loch
## zu - und ein zurückgehaltener Stempel kommt sofort an, damit keiner vergessen wird. Reset und Laufwechsel laufen hier durch.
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
	_payout_pending_plots = []
	_payout_plot_specs.clear()
	_payout_depth = 0.0  # die nächste Ablage mißt ihre Tiefe neu
	_settle_payout_shafts()

## Die Lager-Plätze der Pakete, die dieser Einsatz gleich verzehrt - gefragt VOR
## der Buchung, denn danach steht dort nichts mehr. WELCHE es sind, sagt GameRun
## (typ- und größengenau); hier wird nicht zweitgewählt.
func _bet_stake_pack_anchors(bet: SideBet) -> Array[Vector2]:
	var out: Array[Vector2] = []
	var workshop: WorkshopView = table_screen.workshop_window if table_screen != null else null
	if workshop == null or run == null or bet.stake_kind != SideBet.Stake.PACKS:
		return out
	_bet_stake_packs.clear()
	for pack in run.stake_packs_for(bet):
		out.append(workshop.pack_anchor_px(pack.pack_uid))
		_bet_stake_packs.append(pack)
	return out

## Der EINSATZ wird GEWORFEN: was der Spieler zahlt, fliegt als Körper von seinem
## echten Zuhause MITTIG auf den Plot - Geld als gestaffelte Salve vom Einlauf seiner
## Rinne im Chip-Tray, die sich dort zu EINEM flachen Turm stapelt, jedes geopferte Paket von
## SEINEM Lager-Sitz, ⚡ als lose Zelle vom Energie-Ring. Erst wenn der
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
			# Je geopfertem Paket EIN Stempel, jeder von SEINEM Sitz - ohne Lager
			# (Werkbank nicht gestellt) wirft das Chip-Tray vom Hub-Rand her.
			var anchors := pack_anchors.duplicate()
			if anchors.is_empty():
				anchors.append(Vector2(-1, -1))  # kein Lager: der Hub zahlt
			for i in anchors.size():
				var from := _data_cell_seat(anchors[i]) if anchors[i].x >= 0.0 \
					else _treasure_throw_point()
				var pack: Pack = _bet_stake_packs[i] if i < _bet_stake_packs.size() else null
				entries.append({
					"body": _throw_cell_body(from, pack),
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
## auf dem Tisch, mouse_entered erreicht die Auslage nie.
## Der Griff hebt das Stück, das Fenster schreibt seine Beschriftung.
func _sync_vitrine_hover() -> void:
	# Der Tausch-Wähler hat kein Signal und der Kamera-Fokus keinen eigenen Ruf -
	# also wird beides hier je Bild mitgefragt.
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

# --- Der VORRAT darf bearbeitet werden ----------------------------------------

## Darf am Vorrat überhaupt gerührt werden? Der reine ZUSTAND, ohne die Frage nach der Station.
func _pool_editable() -> bool:
	return run != null and not _dice_editing_locked() and _pool_standing

## Darf jetzt am Vorrat gerührt werden? Dasselbe Fenster wie das Umlegen im Tray: der
## Vorrat steht, die Runde ist noch nicht festgelegt, und das Tray ist die lokale Bühne.
func _fach_swap_live() -> bool:
	return _pool_editable() \
		and (_felt_pick_live(CameraRig.Mode.WORKSHOP) or _felt_pick_live(CameraRig.Mode.POOL))

## Laufwechsel mitten in der Geste: ein gegriffener Block fällt zurück.
func _drop_fach_drag_hard() -> void:
	if block_drag_row != -1:
		_end_block_drag()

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
	var shelf := table_screen.secret_part_px("housing").merge(table_screen.secret_part_px("leiste"))
	table_screen.set_raised_floor(shelf, SecretShopBody.DECK)
	# Je Schubfach ein Graben im Tisch: dunkle Wand, eine violette Lichtlinie.
	for i in SecretShopView.BAYS:
		var trench := SecretShopBody.trench_rect(parts["bay%d" % i])
		var px := Rect2(center + trench.position * ppw, trench.size * ppw)
		table_screen.set_pit(TableScreen.SECRET_TRENCH_PITS[i], px)
		while secret_trenches.size() <= i:
			var pit := PackPitView.new("Schubgraben%d" % secret_trenches.size())
			pit.rimmed = false
			pit.seams = false
			pit.wall_color = Color(0.03, 0.028, 0.045)
			pit.glow_color = CasinoStyle.ENERGY.darkened(0.35)
			add_child(pit)
			secret_trenches.append(pit)
		secret_trenches[i].setup(table_screen.pixel_to_world(px.get_center()), _pit_half(px),
			SecretShopBody.SINK + 0.03)
	if not market.offer_buying.is_connected(_on_secret_offer_buying):
		market.offer_buying.connect(_on_secret_offer_buying)
		market.purchase_denied.connect(_sfx.bind(&"ui_denied", 0.0, 1.0))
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
	# Unter der Theke öffnet erst nach der ersten Runde.
	market.held_back = run != null and run.round_number <= 1 and phase != Phase.SHOP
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
	if charm_shop != null and is_instance_valid(charm_shop):
		var keys := {}
		var pointed := _shop_item_under_pointer() if shown else {}
		for key: String in ShopController.KEYS:
			keys[key] = charm_shop.key_state(key)
			keys[key]["hover"] = String(pointed.get("key", "")) == key
		secret_body.set_keys(keys)
	var reroll_hovered := _secret_reroll_under_pointer() if shown else -1
	secret_body.set_reroll_hovered(reroll_hovered)
	var hovered := _secret_bay_under_pointer(market) if shown and reroll_hovered < 0 else -1
	secret_body.set_hovered(hovered)
	_sync_secret_info(market, hovered if shown else -2)

## Das INFO-DISPLAY spricht für JEDE Ware der Theke: der Zeiger darf von Fach oder Wanne
## hinauf zum Display wandern, ohne daß die Auskunft fällt - über dem Display hält sie, sonst
## verweilt sie SECRET_INFO_LINGER. Über dem Netz eines Würfels spricht die überfahrene Seite.
## Ohne Ware die Ruhe-Zeilen des Regals (samt Wett-Ergebnis). -2 = harter Abbau.
func _sync_secret_info(market: SecretShopView, hovered: int) -> void:
	if secret_info == null:
		return
	var now := Time.get_ticks_msec() / 1000.0
	var info_px := _secret_info_pixel() if hovered > -2 else Vector2(-1, -1)
	var src: Dictionary = {"kind": "bay", "index": hovered} if hovered >= 0 else {}
	if src.is_empty() and hovered > -2:
		src = _shop_item_under_pointer()
	if not src.is_empty():
		_secret_info_src = src
		_secret_info_until = now + SECRET_INFO_LINGER
	elif hovered == -2:
		_secret_info_src = {}
	elif info_px.x >= 0.0 and not _secret_info_src.is_empty():
		_secret_info_until = now + SECRET_INFO_LINGER
	elif now >= _secret_info_until:
		_secret_info_src = {}
	var data := _secret_info_data(market, _secret_info_src)
	if data.is_empty():
		secret_info.clear()
		if charm_shop != null and is_instance_valid(charm_shop):
			var idle := charm_shop.idle_info()
			secret_info.show_idle(String(idle.get("title", "")), String(idle.get("sub", "")),
				idle.get("sub_color", SecretShopInfoView.HINT_COLOR), String(idle.get("status", "")))
		return
	var face := secret_info.face_at(info_px) if info_px.x >= 0.0 and src.is_empty() else -1
	secret_info.show_info(data, face)

## Die Auskunft einer Quelle des INFO-DISPLAYS ({} = Ruhe).
func _secret_info_data(market: SecretShopView, src: Dictionary) -> Dictionary:
	if src.is_empty():
		return {}
	var index := int(src.get("index", -1))
	match String(src.get("kind", "")):
		"bay":
			return market.bay_info(index)
		"charm":
			return charm_shop.charm_info(index) if charm_shop != null else {}
		"pack":
			return charm_shop.pack_info(index) if charm_shop != null else {}
		"patch":
			return charm_shop.patch_info(index) if charm_shop != null else {}
		"key":
			return charm_shop.key_info(String(src.get("key", ""))) if charm_shop != null else {}
	return {}

## Die Regal-Ware (Wanne samt Schild oder Gehäuse-Taste) unter dem Zeiger; {} = nichts.
func _shop_item_under_pointer() -> Dictionary:
	if charm_shop == null or not is_instance_valid(charm_shop) or not _table_operable():
		return {}
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return {}
	var mouse := get_viewport().get_mouse_position()
	var pixel := _shop_key_pixel(camera.project_ray_origin(mouse), camera.project_ray_normal(mouse))
	if pixel.x < 0.0:
		return {}
	return charm_shop.hit_at(pixel)

## Display-Pixel eines Strahls; die Gehäuse-Tasten stehen erhöht auf der Schräge, darum zählt
## dort der Treffer am Körper: die ganze Taste nimmt an, ihr Schatten auf der Tischebene nicht.
func _shop_key_pixel(origin: Vector3, direction: Vector3) -> Vector2:
	var pixel := table_screen.pixel_from_ray(origin, direction)
	# Die Neuwurf-Taste steht erhöht vor dem Fach: ihr Treffer schlägt den Kauf dahinter.
	var market := _secret_window()
	if market != null and secret_body != null and is_instance_valid(secret_body):
		var reroll := secret_body.reroll_at(origin, direction)
		if reroll >= 0:
			return market.position + market.reroll_rect(reroll).get_center()
	if charm_shop == null or not is_instance_valid(charm_shop) or secret_body == null \
			or not is_instance_valid(secret_body) or not charm_shop.places_laid_out():
		return pixel
	var key := secret_body.key_at(origin, direction)
	if key != "":
		return charm_shop.part_px(key).get_center()
	for other: String in ShopController.KEYS:
		if charm_shop.part_px(other).has_point(pixel):
			return charm_shop.part_px("info").get_center()
	return pixel

## Das Pixel des INFO-DISPLAYS unter dem Zeiger ((-1, -1) = daneben).
func _secret_info_pixel() -> Vector2:
	var camera := get_viewport().get_camera_3d()
	if camera == null or not _table_operable() or secret_body == null \
			or not is_instance_valid(secret_body):
		return Vector2(-1, -1)
	var mouse := get_viewport().get_mouse_position()
	return secret_body.info_pixel(camera.project_ray_origin(mouse),
		camera.project_ray_normal(mouse))

## Die Neuwurf-Taste unter dem Zeiger (-1 = keine).
func _secret_reroll_under_pointer() -> int:
	var camera := get_viewport().get_camera_3d()
	if camera == null or not _table_operable() or secret_body == null or not is_instance_valid(secret_body):
		return -1
	var mouse := get_viewport().get_mouse_position()
	return secret_body.reroll_at(camera.project_ray_origin(mouse), camera.project_ray_normal(mouse))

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

## Gekaufte Karte: das Fach fährt mit ihr ein, dann fährt ein Komet die Schwarzmarkt-Ader in
## den Hub und landet auf ihrem Lager-Platz. Gebucht hat buy_secret_offer längst.
func _on_secret_goods_purchased(uids: Array[int]) -> void:
	_sfx(&"shop_buy")
	var workshop: WorkshopView = table_screen.workshop_window if table_screen != null else null
	if workshop == null or not is_instance_valid(workshop) or run == null or uids.is_empty():
		return
	var launched := run
	# Eine Karte im Fach: ihr Stempel-Körper verläßt das Fach und fliegt selbst ins Lager.
	if uids.size() == 1 and secret_body != null and is_instance_valid(secret_body) and _secret_buying >= 0:
		var ware := secret_body.release_ware(_secret_buying)
		var stamp := SecretShopBody.stamp_of(ware)
		if stamp != null:
			_secret_take_depart()
			_fly_stamp_home(stamp, uids[0])
			ware.queue_free()
			return
		if ware != null:
			ware.queue_free()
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
		var tint := StampStoreView.pack_tint(pack)
		var travel := table_screen.secret_delivery_comet(
			depart, _pack_arrival_px(workshop, uid), tint)
		get_tree().create_timer(maxf(travel, 0.05)).timeout.connect(func() -> void:
			if run == launched:
				_land_pack_in_store(workshop, uid, tint))
		if i < uids.size() - 1:
			await get_tree().create_timer(STAMP_METEOR_GAP).timeout

## Standplatz einer Zelle über einem Display-Pixel: OHNE Hub. Der Körper hebt
## sich selbst auf halbe Dicke, sein Ursprung liegt also schon auf dem
## Glas - und damit projiziert er unter jeder Kamera auf genau diesen Punkt.
func _data_cell_seat(px: Vector2) -> Vector3:
	return _bench_hover_target(px, 0.0)

## Laufwechsel: alle Körper fallen weg, auch die noch unterwegs sind - der EINZIGE Abgang des
## Lagers.
func _drop_data_cells() -> void:
	_settle_transfer()  # eine Zeremonie des alten Laufs schuldet nichts mehr
	_rising_packs.clear()  # eine Fahrt des alten Laufs endet nirgends mehr
	for flying: Variant in _flying_stamps.values():
		if flying is Node and is_instance_valid(flying):
			(flying as Node).queue_free()
	_flying_stamps.clear()
	_store_stamps_hard()
	_hovered_pack_uid = 0

func _free_body(body: Node3D) -> void:
	if body == null or not is_instance_valid(body):
		return
	if body.get_parent() != null:
		body.get_parent().remove_child(body)
	body.queue_free()

## Fußabdruck einer LIEGENDEN Paket-Hülle (Roh-Maß × BODY_SCALE) in Display-Pixeln: die
## Langseite waagerecht im Bild. Danach sind die Stellplätze des Regals geschnitten.
func _pack_lying_px() -> Vector2:
	if table_screen == null:
		return Vector2.ZERO
	var origin := table_screen.world_to_pixel(Vector3.ZERO)
	var wide := absf(table_screen.world_to_pixel(
		Vector3(0.0, 0.0, CardPackView.RAW_HEIGHT * CardPackView.BODY_SCALE)).x - origin.x)
	var deep := absf(table_screen.world_to_pixel(
		Vector3(CardPackView.RAW_WIDTH * CardPackView.BODY_SCALE, 0.0, 0.0)).y - origin.y)
	return Vector2(wide, deep)

## --- Die PAKET-AUSWAHL auf der ÖFFNUNGS-FLÄCHE ---------------------------------------
## Gekauft ist geöffnet (GameRun): Optionen und Wahlen stehen fest, die Hülle fliegt
## aus ihrem Laden-Platz auf die Öffnungs-Fläche, die Kamera rahmt sie (ein temporärer
## Rahmen wie das Raster), und die Ansicht ist MODAL.
## Der Laden bleibt unberührt. Jeder Abbruch läuft durch _settle_pack_openings - ein offenes Paket bleibt
## in GameRun stehen und öffnet beim nächsten Hinsehen neu.

const PACK_DROP_HEIGHT := 9.0
const PACK_HULL_REST := 3.2
const PACK_HULL_FALL := 0.35
## Die Riegel der Buchten erscheinen versetzt je Option.
const PACK_FAB_STAGGER := 0.18
const PACK_LEAVE_TIME := 0.4
## Der Trage-Bogen einer gekauften Hülle aus ihrem Laden-Platz; der Saum ihrer Sektion.
const PACK_CASE_FLIGHT := 0.85
const PACK_CASE_PEAK := 4.0
const PACK_CASE_SEAM := 0.15

## Die Kamera rahmt die Öffnungs-Fläche mit diesem Saum.
const PACK_OPENING_MARGIN := 1.06
## Die Oberkante jedes Öffnungs-Rahmens hebt sich um die Höhe der Vorrats-Würfel (Welt) -
## der Rahmen steht oben bündig, über der Werkstatt bleibt kein Tisch.
const PACK_FRAME_RISE := 2.1
## Luft über der oberen Würfelreihe des Vorrats (Welt, quer zur Tischkante).
const PACK_FRAME_HEAD_AIR := 1.2
## Karten-Paket: Fläche ∪ Lager, und die Gewählten tragen sich im Bogen auf ihren Platz.
const PACK_CARD_FRAME_MARGIN := 1.03
const PACK_CARD_CARRY_TIME := 0.6
const PACK_CARD_CARRY_PEAK := 1.4
const PACK_CARD_CARRY_STAGGER := 0.08
const ASSIGN_DOOMED_RIM := Color(1.6, 0.18, 0.12)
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
## Je Option ihr Stempel-Körper (null = keiner), index-treu, und ihr Platz.
var _choice_bodies: Array[Node3D] = []
var _choice_rest: Array[Vector3] = []
var _choice_landed := false
## Die Betten der Buchten (je Option eines, der Riegel "Stempel" darauf).
var _choice_trays: Array[Node3D] = []
## Die gekaufte Hülle zwischen Kauf und Öffnen: sie hat ihren Laden-Platz verlassen.
var _case_bought: CardPackView = null
## Wo das Fenster der Auswahl gerade steht (die Seite im Hub).
var _choice_window_rect := Rect2()

## Die Hülle eines Pakets, liegend im Anzeigemaß der Karten.
func _spawn_hull(pack_sort: String, at: Vector3,
		rarity := Pack.RARITY_COMMON) -> CardPackView:
	var hull := CardPackView.new()
	add_child(hull)
	hull.setup_pack(pack_sort, rarity)
	hull.rotation.y = -PI / 2.0
	hull.set_body_scale(CardPackView.BODY_SCALE)
	hull.global_position = at
	return hull

## Die Schale eines Modul-Pakets, liegend im Anzeigemaß der Karten.
func _spawn_bag(module_pack: ModulePack, at: Vector3) -> CardPackView:
	var bag := CardPackView.new()
	add_child(bag)
	bag.setup_module_bag(module_pack.grade)
	bag.rotation.y = -PI / 2.0
	bag.set_body_scale(CardPackView.BODY_SCALE)
	bag.global_position = at
	return bag

## Ein Paket-Platz ist gekauft. Ein Karten- oder Seelen-Paket ist damit schon geöffnet
## (GameRun): seine Hülle wird die Hülle der Öffnung und fliegt im Trage-Bogen in die
## Fläche (_open_pack_choice). Die Sonder-Karte sinkt mit ihrer Sektion (der Schreiber
## fährt sie), und ein Komet bringt sie ins Lager. Gebucht ist längst.
func _on_shop_pack_purchased(seat: int) -> void:
	_sfx(&"shop_buy")
	if run == null or charm_shop == null or not is_instance_valid(charm_shop):
		return
	var ware := charm_shop.pack_at(seat)
	if ware is Pack:
		var root: Node3D = shop_pack_cells.get(seat)
		var stamp := SecretShopBody.stamp_of(root)
		shop_pack_cells.erase(seat)
		_shop_pack_keys.erase(seat)
		if stamp != null:
			_fly_stamp_home(stamp, (ware as Pack).pack_uid)
		else:
			_deliver_shop_special(charm_shop.place_anchor(seat), (ware as Pack).pack_uid)
		if root != null and is_instance_valid(root):
			_free_body(root)
		return
	var cell: Node3D = shop_pack_cells.get(seat)
	shop_pack_cells.erase(seat)
	_shop_pack_keys.erase(seat)
	var hull := cell as CardPackView
	if ware is CardPack and hull != null and is_instance_valid(hull):
		_drop_bought_case()
		hull.set_hovered(false)
		hull.set_dimmed(false)
		_case_bought = hull
		_sync_pack_choice()
		return
	# Module liegen schon in pending_parts: der Beutel fliegt in die Wurfgrube.
	if ware is ModulePack and hull != null and is_instance_valid(hull):
		_bag_grade = (ware as ModulePack).grade
		_start_module_bag_show(hull)
		return
	if cell != null and is_instance_valid(cell):
		_free_body(cell)

## Die Sonder-Karte: nach dem Absinken fährt ein Komet die Werkstatt-Ader entlang,
## und auf dem Lager-Platz erscheint sie.
func _deliver_shop_special(from_px: Vector2, uid: int) -> void:
	var workshop: WorkshopView = table_screen.workshop_window if table_screen != null else null
	if workshop == null or not is_instance_valid(workshop) or run == null:
		return
	var pack := run.pack_by_uid(uid)
	if pack == null:
		return
	var launched := run
	workshop.expect_pack_delivery(uid)
	var tint := StampStoreView.pack_tint(pack)
	await get_tree().create_timer(LiftShaftView.take_out_time()).timeout
	if run != launched or table_screen == null or not is_instance_valid(workshop):
		return
	var travel := table_screen.pack_delivery_comet(from_px, tint,
		_pack_arrival_px(workshop, uid))
	if travel > 0.0:
		await get_tree().create_timer(travel).timeout
	if run != launched:
		return
	_land_pack_in_store(workshop, uid, tint)

func _pack_choice_modal() -> bool:
	return _choice != null and not _choice_leaving

## Fenster, Display und Tasten der Auslage.
func _pack_choice_hit(pixel: Vector2) -> bool:
	return pack_choice_view != null and pack_choice_view.visible \
		and pack_choice_view.has_pixel(pixel)

## Je Bild: liegt ein geöffnetes Paket bereit und darf am Vorrat gerührt werden, öffnet
## es sich auf der Seite ÖFFNUNG. Ein wartendes Modul geht vor.
func _sync_pack_choice() -> void:
	if _choice != null:
		if _choice_leaving:
			return
		if run == null or run.current_pack_choice() != _choice:
			_settle_pack_openings()
			return
		return
	if run == null or run.current_pack_choice() == null:
		_drop_bought_case()  # die Auswahl öffnet später mit einer frischen Hülle
		return
	if not _pack_opening_ready():
		return
	_open_pack_choice(run.current_pack_choice())

## Darf JETZT eine Öffnung beginnen? Keine Runde läuft, nichts Modales steht, und die letzte
## Auswahl ist fort - zwei lägen übereinander.
func _pack_opening_ready() -> bool:
	if run == null or not _packs_unlocked():
		return false
	if not _card_carries.is_empty() or _bag_sinking != null or _transferring:
		return false
	if not _table_operable() or _deck_glass or log_open \
			or _hub_page_blocked():
		return false
	return not _part_install_forced() and not _install_seating

## Geöffnet wird, solange keine Runde läuft: im Laden und vor dem ersten Wurf -
## genau dann, wenn auch am Vorrat gerührt werden darf.
func _packs_unlocked() -> bool:
	return run != null and (phase == Phase.SHOP or phase == Phase.IDLE) and _pool_editable()

## Bis die Fläche ihre Plätze gelegt hat: true, wenn die Öffnung noch dieselbe ist.
func _await_opening_ready(generation: int, launched: GameRun) -> bool:
	await get_tree().process_frame
	return generation == _choice_gen and run == launched

## Die Rasterzelle einer Bucht in Display-Pixeln: eine Würfelkante (Stempel liegen 1:1).
func _pack_option_px(_choice_now: PackChoice) -> Vector2:
	if table_screen == null:
		return Vector2(60, 60)
	return Vector2.ONE * _die_edge_px()

## Die Würfelkante in Display-Pixeln - der Platz eines Würfels in der Aufstellung.
func _die_edge_px() -> float:
	return _world_len_px(DieBuilder.HALF_EXTENT * 2.0 * DiceTrayView.DIE_SCALE)

## Eine Weltlänge (quer, Welt Z) in Display-Pixeln.
func _world_len_px(length: float) -> float:
	var origin := table_screen.world_to_pixel(Vector3.ZERO)
	return absf(table_screen.world_to_pixel(Vector3(0.0, 0.0, length)).x - origin.x)

## Die Kamera rahmt die Öffnung - ein TEMPORÄRER Rahmen ohne Moduswechsel; die Lage
## davor wird gemerkt.
func _frame_opening() -> void:
	if table_screen == null or pack_choice_view == null or _opening_rect.size.x <= 0.0:
		return
	if _choice_home.is_empty():
		_choice_home = camera_rig.camera_pose()
	camera_rig.set_tilt_locked(true)
	var rect := _opening_rect
	var margin := PACK_OPENING_MARGIN
	if _choice != null:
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

## Das Hub-Rechteck in Display-Pixeln - dort steht die Seite ÖFFNUNG.
func _hub_rect_px() -> Rect2:
	return _window_rect(table_screen.hub) if table_screen != null else Rect2()

## Ein Karten-Paket rahmt NUR den Hub (das Lager bliebe zu klein).
func _card_opening_frame_px() -> Rect2:
	return _hub_rect_px()

## Die Öffnung endet: die Kamera kehrt heim.
func _leave_opening_frame() -> void:
	camera_rig.release_tilt_immediately()
	var home := _choice_home
	_choice_home = {}
	if home.is_empty():
		return
	camera_rig.restore_pose(home)

func _open_pack_choice(choice: PackChoice) -> void:
	_bench_dice_home_hard()
	_choice = choice
	_choice_leaving = false
	_choice_landed = false
	_choice_gen += 1
	var generation := _choice_gen
	var launched := run
	_place_choice_window()
	_frame_opening()
	var hull := _case_bought
	_case_bought = null
	pack_choice_view.open(choice, _pack_option_px(choice), run.pack_reshuffle_cost(choice),
		run.energy)
	if not await _await_opening_ready(generation, launched):
		if hull != null and is_instance_valid(hull):
			_free_body(hull)
		return
	var seat := table_screen.pixel_to_world(pack_choice_view.hull_seat_px())
	var rest := Vector3(seat.x, PACK_HULL_REST, seat.z)
	if hull != null and is_instance_valid(hull):
		# Die Hülle fliegt aus dem Laden über die Mitte der Seite.
		_choice_hull = hull
		hull.set_hovered(false)
		hull.set_dimmed(false)
		hull.arc_to(rest, PACK_CASE_FLIGHT, PACK_CASE_PEAK)
		await get_tree().create_timer(PACK_CASE_FLIGHT).timeout
	else:
		# Ohne gekaufte Hülle (Wett-Gewinn, Schwarzmarkt) fällt sie von oben.
		var drop := Vector3(seat.x, PACK_DROP_HEIGHT, seat.z)
		var pack_sort := String(choice.pack.get("sort"))
		_choice_hull = _spawn_hull(pack_sort, drop, choice.rarity)
		_choice_hull.lie_on_glass(drop)
		_choice_hull.materialize()
		_choice_hull.glide_to(rest, PACK_HULL_FALL)
		await get_tree().create_timer(PACK_HULL_FALL).timeout
	if generation != _choice_gen or run != launched:
		return
	var from := _choice_hull.global_position if is_instance_valid(_choice_hull) else rest
	if is_instance_valid(_choice_hull):
		_choice_hull.burst()
		_sfx(&"pack_burst")
	_drop_pack_options(choice, from)
	await _await_fabrication(generation, launched, _fab_total(choice))
	if generation != _choice_gen or run != launched:
		return
	_choice_landed = true
	pack_choice_view.options_landed()

## Wartet die Fertigung ab - ein Klick hat sie schon ans Ende gesprungen.
func _await_fabrication(generation: int, launched: GameRun, time: float) -> void:
	var left := time
	while left > 0.0 and _choice_fabricating():
		await get_tree().process_frame
		if generation != _choice_gen or run != launched:
			return
		left -= get_process_delta_time()

## Je Bucht ein BETT mit dem quer liegenden Riegel der Option; die Riegel erscheinen versetzt.
## Endzustand zuerst: jeder Riegel liegt schon in seinem Bett, nur das Erscheinen läuft.
func _drop_pack_options(choice: PackChoice, _from: Vector3) -> void:
	_clear_choice_bodies()
	var beds := pack_choice_view.bed_rects_px()
	var generation := _choice_gen
	for i in choice.option_count():
		var pack := choice.options[i] as Pack
		if pack == null or i >= beds.size():
			_choice_bodies.append(null)
			continue
		var root := StampStick.bedded(pack, self, true)
		root.name = "Bett%d" % i
		root.global_position = _data_cell_seat(beds[i].get_center())
		_choice_trays.append(root)
		var stick := StampStick.stick_of(root)
		stick.visible = false
		_choice_bodies.append(stick)
		_choice_rest.append(root.global_position)
		get_tree().create_timer(PACK_FAB_STAGGER * float(i)).timeout.connect(func() -> void:
			if generation == _choice_gen and is_instance_valid(stick) and not stick.visible:
				stick.materialize()
				_sfx(&"pool_latch"))

## Wie lange das Erscheinen aller Optionen dauert.
func _fab_total(choice: PackChoice) -> float:
	return PACK_FAB_STAGGER * float(maxi(choice.option_count() - 1, 0)) + StampStick.MATERIALIZE_TIME

## Ein Klick überspringt das Erscheinen: jeder Riegel liegt.
func _skip_choice_fabrication() -> void:
	for body in _choice_bodies:
		var stick := body as StampStick
		if stick == null or not is_instance_valid(stick):
			continue
		if not stick.visible:
			stick.materialize()
		stick.settle_scale()

## Erscheint noch ein Riegel?
func _choice_fabricating() -> bool:
	for body in _choice_bodies:
		var stick := body as StampStick
		if stick != null and is_instance_valid(stick) and (not stick.visible or stick.scale.x < 0.999):
			return true
	return false

## Die ÖFFNUNG ist eine SEITE im HUB (docs/plan_oeffnung_im_hub.md): die Auslage steht im
## Hub-Rechteck, die Werkstatt verwandelt sich nie. Idempotent je Bild.
func _sync_pack_areas() -> void:
	if table_screen == null or pack_choice_view == null or table_screen.hub == null:
		return
	var rect := _opening_area_rect()
	if rect.size.x <= 0.0 or rect.size.y <= 0.0:
		return
	_opening_rect = rect
	_place_choice_window()
	_sync_opening_page()
	_sync_magazin_counts()

## Die Seite ÖFFNUNG: ein Platzhalter im Hub trägt die Eine-Seite-Regel und die Blende.
var opening_page: Control
## Steht die Seite (oder blendet sie gerade ein)? Der EINE Schreiber ist _sync_opening_page.
var _opening_page_up := false

## Der EINE Abgleich der Seite, je Bild: sie steht, solange die Auslage etwas zeigt; Titel
## und Lexikon verdrängen sie - dann geht die Öffnung den harten Weg (die Auswahl bleibt in
## GameRun und öffnet neu).
func _sync_opening_page() -> void:
	var hub := table_screen.hub
	if opening_page == null or not is_instance_valid(opening_page):
		table_screen.show_opening_window(pack_choice_view.mode() != PackChoiceView.MODE_NONE)
		return
	var want := pack_choice_view.mode() != PackChoiceView.MODE_NONE
	if want and _hub_page_blocked():
		_settle_pack_openings()
		want = false
	if want != _opening_page_up:
		_opening_page_up = want
		if want:
			hub.fade_page_in(opening_page)
		else:
			hub.fade_page_out(opening_page)
	if not _opening_page_up:
		# Verdrängt oder ausgeblendet kehrt sie nie als totes Standbild zurück.
		hub.forget_page(opening_page)
	var shown := opening_page.visible and (_opening_page_up or opening_page.modulate.a > 0.0)
	table_screen.show_opening_window(shown)
	pack_choice_view.modulate.a = opening_page.modulate.a if shown else 1.0

## Titel und Lexikon schlagen die Seite ÖFFNUNG.
func _hub_page_blocked() -> bool:
	return (title_view != null and title_view.visible) \
		or (lexikon_view != null and lexikon_view.visible) \
		or (camera_rig != null and camera_rig.mode == CameraRig.Mode.TITLE)

## Die Auskunft einer Karten-Option nennt, wie viele Stempel ihrer Sorte das Lager hält.
func _sync_magazin_counts() -> void:
	var workshop: WorkshopView = table_screen.workshop_window
	if pack_choice_view.mode() != PackChoiceView.MODE_CARDS or workshop == null \
			or not is_instance_valid(workshop):
		return
	var counts := []
	for section in Pack.SHELF_ORDER.size():
		counts.append(workshop.store_count(section))
	pack_choice_view.magazin_counts = counts

## Die Seite ÖFFNUNG in Display-Pixeln: das Hub-Rechteck, eingerückt um den Deckelrahmen
## (oben um den Sims zur Grube) und etwas Luft (leer = kein Hub).
func _opening_area_rect() -> Rect2:
	var hub := _hub_rect_px()
	if hub.size.x <= 0.0 or hub.size.y <= 0.0:
		return Rect2()
	var side := _world_len_px(HUB_LID_IN + OPENING_PAGE_AIR)
	var top := _world_len_px(ChipFrameView.SILL_WIDE * 0.5 + OPENING_PAGE_AIR)
	return hub.grow_individual(-side, -top, -side, -side)

## Luft zwischen dem Deckelrahmen des Hubs und der Seite ÖFFNUNG (Welt).
const OPENING_PAGE_AIR := 0.25

func _drop_bought_case() -> void:
	if _case_bought != null and is_instance_valid(_case_bought):
		_free_body(_case_bought)
	_case_bought = null

## Die Lage einer Hülle auf einem Glaspunkt - gerechnet, auch solange sie noch fliegt.
func _case_frame(hull: CardPackView, at: Vector3) -> Transform3D:
	return Transform3D(hull.global_transform.basis.orthonormalized(), at)


## Das Fenster der Auswahl steht im Hub-Rechteck - für jede Art. Idempotent; gebaut wird
## erst danach (open), denn die Ansicht mißt am Fenster.
func _place_choice_window() -> void:
	if table_screen == null or pack_choice_view == null:
		return
	var rect := _opening_rect
	if rect == _choice_window_rect or rect.size.x <= 0.0:
		return
	_choice_window_rect = rect
	var shown := pack_choice_view.visible
	table_screen.place_opening_window(pack_choice_view, rect)
	table_screen.show_opening_window(shown)
	pack_choice_view.relayout()

## Der Modal-Weg: nur das Fenster der Auswahl bekommt den Zeiger.
func _handle_pack_choice_input(event: InputEvent) -> void:
	var mouse := event as InputEventMouse
	if mouse == null or table_screen == null:
		return
	if mouse is InputEventMouseButton \
			and (mouse as InputEventMouseButton).button_index != MOUSE_BUTTON_LEFT:
		return
	# Ein Klick springt eine laufende Fertigung ans Ende (Endzustand stand schon).
	if mouse is InputEventMouseButton and mouse.is_pressed() and _choice_fabricating():
		_skip_choice_fabrication()
		return
	if camera_rig.is_animating:
		return
	var pixel := _screen_pixel(mouse.position)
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

## NEU MISCHEN: GameRun würfelt die Optionen neu (gebucht samt ⚡), die alten Körper
## treten ab, die neuen fallen aus der Seitenmitte.
func _on_pack_choice_reshuffle() -> void:
	if not _pack_choice_modal() or not _choice_landed:
		return
	if not run.reshuffle_pack_choice(_choice):
		return
	_sfx(&"pack_reshuffle")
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
	await _await_fabrication(generation, launched, _fab_total(_choice))
	if generation == _choice_gen and run == launched:
		_choice_landed = true
		pack_choice_view.options_landed()

## BESTÄTIGT: GameRun bucht die Wahl, dann fliegt die Karte im Trage-Bogen ins Lager
## und Ungewähltes zerfällt.
func _on_pack_choice_confirmed(indices: Array) -> void:
	if not _pack_choice_modal() or run == null:
		return
	var choice := _choice
	_sfx(&"pack_confirm")
	var workshop: WorkshopView = table_screen.workshop_window
	var result := run.confirm_pack_choice(choice, indices)
	_choice_leaving = true
	pack_choice_view.close()
	var cards: Array[Pack] = result.get("cards", [] as Array[Pack])
	var sorted := indices.duplicate()
	sorted.sort()
	var card_index := 0
	var delay := 0.0
	_skip_choice_fabrication()
	for i in _choice_bodies.size():
		var body := _choice_bodies[i]
		if not sorted.has(i):
			_vanish_choice_body(body)
			continue
		if card_index < cards.size():
			var card := cards[card_index]
			card_index += 1
			if body is StampStick and is_instance_valid(body) and workshop != null \
					and is_instance_valid(workshop):
				_carry_choice_card(body as StampStick, card, workshop, delay)
				delay += PACK_CARD_CARRY_STAGGER
				continue
			if workshop != null and is_instance_valid(workshop):
				# Ohne Körper (sollte nie sein): die Karte steigt schlicht auf ihrem Platz.
				workshop.expect_pack_delivery(card.pack_uid)
				_land_pack_in_store(workshop, card.pack_uid, StampStoreView.pack_tint(card))
		_vanish_choice_body(body)
	_choice_bodies.clear()
	_choice_rest.clear()
	var generation := _choice_gen
	await get_tree().create_timer(PACK_LEAVE_TIME).timeout
	if generation == _choice_gen:
		# Mit Karten im Bogen bleibt die Kamera, bis die letzte liegt (_land_choice_card).
		_finish_pack_choice(not _card_carries.is_empty())

## --- Die gewählten KARTEN tragen sich ins Lager -----------------------------------
## Ein Spieler-Zug: der Körper der Option fliegt im Trage-Bogen von seinem Platz auf
## der Fläche auf seinen Lager-Platz (hinausgerollt an die Haube); dort zerfällt er, und
## der Stempel erscheint wie bei jeder Lieferung.

## Je Bogen {cell, uid, tint, run, tween}; der harte Weg ist _settle_card_carries.
var _card_carries: Array[Dictionary] = []

func _carry_choice_card(cell: StampStick, card: Pack, workshop: WorkshopView,
		delay: float) -> void:
	var uid := card.pack_uid
	var entry := {"cell": cell, "uid": uid, "tint": StampStoreView.pack_tint(card),
		"run": run, "tween": null}
	_card_carries.append(entry)
	# Gebucht ist längst: der Platz steht (ohne Chip), und der Abgleich stellt keinen
	# zweiten Körper auf, solange dieser hier fliegt.
	workshop.expect_pack_delivery(uid)
	cell.set_hovered(false)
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
			# Er hebt sich aus seinem Bett und fliegt vor sein Lager-Maul.
			var keep := cell.global_transform
			cell.get_parent().remove_child(cell)
			add_child(cell)
			cell.global_transform = keep
			cell.set_state(StampStick.STATE_LOOSE)
			cell.arc_to(target.origin, target.basis, PACK_CARD_CARRY_TIME, PACK_CARD_CARRY_PEAK)
			_sfx(&"card_lift"))
	flight.tween_interval(PACK_CARD_CARRY_TIME)
	flight.tween_callback(_land_choice_card.bind(entry, false))

## Das Ziel des Bogens: die Lage des Riegels in seinem Lager-Schlitz.
func _card_carry_target(workshop: WorkshopView, uid: int) -> Transform3D:
	var home := _store_home(uid)
	if home.is_empty():
		return Transform3D(StampStick.basis_flat(), _data_cell_seat(_pack_arrival_px(workshop, uid)))
	return home["pose"]

## Gelandet (oder hart gesetzt): der Körper zerfällt, der Stempel erscheint auf seinem Platz.
func _land_choice_card(entry: Dictionary, hard: bool) -> void:
	if not _card_carries.has(entry):
		return
	_card_carries.erase(entry)
	var tween := entry.get("tween") as Tween
	if tween != null and tween.is_valid():
		tween.kill()
	var held: Variant = entry["cell"]
	var cell: StampStick = held as StampStick if is_instance_valid(held) else null
	var uid := int(entry["uid"])
	var workshop: WorkshopView = table_screen.workshop_window if table_screen != null else null
	var live: bool = entry["run"] == run and run != null and run.pack_by_uid(uid) != null \
		and workshop != null and is_instance_valid(workshop)
	if not live:
		_free_body(cell)
	else:
		if not hard:
			_sfx(&"card_drop")
		if cell == null:
			_land_pack_in_store(workshop, uid, entry["tint"])
		else:
			# Der Körper SELBST wird der Lager-Stempel - kein Zerfall, kein neues Erscheinen.
			if cell.get_parent() != self:
				var keep := cell.global_transform
				cell.get_parent().remove_child(cell)
				add_child(cell)
				cell.global_transform = keep
			_flying_stamps[uid] = cell
			_land_flying_stamp(uid)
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
	if body is StampStick:
		(body as StampStick).dematerialize()
	else:
		var shrink := create_tween()
		shrink.tween_property(body, "scale", Vector3.ONE * 0.01, PACK_LEAVE_TIME * 0.6) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	get_tree().create_timer(PACK_LEAVE_TIME).timeout.connect(func() -> void:
		_free_choice_body(body))

func _free_choice_body(body: Node3D) -> void:
	if body == null or not is_instance_valid(body):
		return
	if body.get_parent() != null:
		body.get_parent().remove_child(body)
	body.queue_free()

func _clear_choice_bodies() -> void:
	for body in _choice_bodies:
		_free_choice_body(body)
	_choice_bodies.clear()
	_choice_rest.clear()
	for tray in _choice_trays:
		_free_body(tray)
	_choice_trays.clear()

## Das Ende einer Auswahl (bestätigt oder abgebrochen): Körper fort, Fenster zu.
## keep_frame = die Kamera bleibt, bis die Karten liegen.
func _finish_pack_choice(keep_frame := false) -> void:
	_choice_gen += 1
	_clear_choice_bodies()
	if _choice_hull != null and is_instance_valid(_choice_hull):
		_free_body(_choice_hull)
	_choice_hull = null
	if pack_choice_view != null:
		pack_choice_view.close()
	if _choice != null and not _choice_home.is_empty() and not keep_frame:
		_leave_opening_frame()
	_choice = null
	_choice_leaving = false
	_choice_landed = false

## Der EINE harte Aufräum-Pfad (Laufwechsel, verlorene Auswahl): alles fort, die Kamera
## heim. Eine noch offene Auswahl bleibt in GameRun und öffnet neu.
func _settle_pack_openings() -> void:
	_settle_card_carries()
	_drop_bought_case()
	if _choice != null:
		_finish_pack_choice()
	if not _choice_home.is_empty():
		_leave_opening_frame()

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

## Umlegen im Pool-Tray: Drücken merkt sich den Würfel, Loslassen über einem
## anderen SETZT ihn dort ein (die anderen rücken auf). Nur im Werkbank-Fenster
## (vor dem ersten Wurf bzw. im Laden) - danach ist der Vorrat für die Runde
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
	if _pack_choice_modal() or not deck_shift_ghosts.is_empty():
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
	return _label_row_at(get_viewport().get_mouse_position())

## Die Reihe, deren NUMMERNSCHILD unter dem Zeiger liegt (-1 = keins): der Griff des Blocks.
func _label_row_at(screen_pos: Vector2) -> int:
	if pool_feeder_sled == null or not is_instance_valid(pool_feeder_sled):
		return -1
	var hit: Variant = _mouse_on_plane(screen_pos,
		pool_feeder_sled.global_position.y + PoolFeederSled.SIGN_TOP)
	if hit == null:
		return -1
	return pool_feeder_sled.label_row_at(pool_feeder_sled.to_local(hit))

## Der Block, dessen Würfel in dieser Reihe des Trays sitzen (-1 = leer).
func _block_of_row(row: int) -> int:
	for k in pool_tray_view.columns:
		var slot := row * pool_tray_view.columns + k
		if slot < pool_tray_view.slot_defs.size() and pool_tray_view.slot_defs[slot] != null:
			var seat := run.owned_pool.find(pool_tray_view.slot_defs[slot])
			if seat >= 0:
				return run.block_of(seat)
	# Die Sitze des Bank-Blocks sind leer: seine Würfel merken sich, woher sie kamen.
	for def: DieDefinition in _bench_blooms.keys():
		var from := int((_bench_blooms[def] as Node).get_meta("seat", -1))
		if from >= 0 and from / maxi(pool_tray_view.columns, 1) == row:
			return run.block_of(run.owned_pool.find(def))
	return -1

func _try_start_block_drag(screen_pos: Vector2) -> bool:
	if not _block_swap_live():
		return false
	var row := _label_row_at(screen_pos)
	if row < 0 or _block_of_row(row) < 0:
		return false
	block_drag_row = row
	block_drag_over = row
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
		_end_block_drag()
		if to >= 0 and to != from and _block_swap_live():
			_swap_block_rows(from, to)
		elif to == from:
			# Nur getippt: das Nummernschild legt seinen Block auf die Bank.
			_choose_bench_block(_block_of_row(from))

func _end_block_drag() -> void:
	block_drag_row = -1
	block_drag_over = -1
	camera_rig.release_tilt_immediately()

# --- Die AUFGEKLAPPTEN WÜRFEL der PRÄGEBANK (Plan docs/plan_wuerfel_abwicklung.md) ---------
# Die Blöcke der Bank kommen als ECHTE Würfel: Trage-Bogen vom Sitz in ihre Spalte ihres Bretts,
# dort klappt er zum Kreuz auf und gleitet in die Spalte (DieBloom, Plan docs/plan_block_brett.md);
# zurück klappt er zu und fliegt heim. Sein Pool-Sitz bleibt
# derweil leer. Der EINE Abgleich ist _sync_bench_dice, der EINE harte Weg
# _bench_dice_home_hard.

const BENCH_DIE_FLIGHT := 0.42
const BENCH_DIE_PEAK := 2.2
const BENCH_DIE_OPEN := 0.5
const BENCH_DIE_CLOSE := 0.3
const BENCH_DIE_SLIDE := 0.28
## Der Geist hebt seine Platten (Welt), die Heftung leuchtet gold.
const BENCH_GHOST_LIFT := 0.2
## Der Spiegel-Geist auf dem anderen Brett hebt nur halb so hoch.
const BENCH_MIRROR_LIFT := 0.5
const BENCH_RIM_ENERGY := 3.0
## Die Heftung steht zwischen Ruhe und Geist.
const BENCH_PIN_RIM_ENERGY := 5.0
const BENCH_FOCUS_TIME := 0.15
## Der Saum des Geists leuchtet deutlich über der Ruhe, damit man sieht, was wohin geht.
const BENCH_GHOST_RIM_ENERGY := 7.0
## Die Seiten der überfahrenen Matrix-Zelle: deren Cyan, satter (ruhige Säume sind weiß).
const BENCH_LINK_TINT := Color(0.1, 0.75, 1.0)
const BENCH_DISCHARGE_SPEED := 4.0
const BENCH_DISCHARGE_LOW := 0.8
## Bloom-Lokal (x Netz-rechts, y oben, z Netz-unten) in Welt: Netz-rechts = +Z, Netz-unten = -X.
const BENCH_BLOOM_BASIS := Basis(Vector3(0, 0, 1), Vector3(0, 1, 0), Vector3(-1, 0, 0))

var press_bench_body: PressBenchBody
var digit_matrix_body: DigitMatrixBody
## Die Würfel des Bank-Blocks (im Flug, beim Aufklappen oder offen): Definition → DieBloom;
## Meta "bay" = Brett × BLOCK + Spalte.
var _bench_blooms := {}
## Auf dem Heimweg: Definition → DieBloom.
var _bench_homing := {}
var _bench_plate_keys := {}

## Die Reihen, deren Reiter golden stehen: die Blöcke der Prägebank.
func _block_shown_rows() -> Array[int]:
	var out: Array[int] = []
	var bench := table_screen.press_bench if table_screen != null else null
	if bench == null or pool_tray_view == null:
		return out
	var blocks := bench.rows()
	if blocks.is_empty() or run == null:
		return out
	for row in ceili(float(pool_tray_view.slot_defs.size()) / float(maxi(pool_tray_view.columns, 1))):
		if blocks.has(_block_of_row(row)):
			out.append(row)
	return out

## Die sechs Sitze eines Blocks (null = leer).
func _block_dice(block: int) -> Array:
	if block < 0 or run == null:
		return []
	var out: Array = []
	for k in GameRun.BLOCK_SIZE:
		var index := block * GameRun.BLOCK_SIZE + k
		var die: DieDefinition = run.owned_pool[index] if index < run.owned_pool.size() else null
		out.append(die)
	return out

## Dürfen die Würfel in der Bank liegen? Nie im Raster, einer Öffnung oder im Einbau, und nur, solange der Vorrat steht.
func _bench_dice_allowed() -> bool:
	if run == null or not _pool_standing or _deck_glass:
		return false
	if pool_feeder_frame == null or not is_instance_valid(pool_feeder_frame):
		return false
	if _pack_choice_modal() or _case_bought != null or run.current_pack_choice() != null:
		return false
	return not _part_install_forced() and not _install_seating

## Liegt ein Würfel in der Bank oder fliegt? Sein Pool-Sitz bleibt dann leer.
func _bench_holds(def: DieDefinition) -> bool:
	return _bench_blooms.has(def) or _bench_homing.has(def)

## Der Ursprung eines aufgeklappten Würfels: unter der Mitte seiner Spalte, auf dem Sockel.
func _bench_bay_origin(bay: int) -> Vector3:
	var bench := table_screen.press_bench
	return table_screen.pixel_to_world(bench.net_rect(bay).get_center()) + Vector3.UP * PressBenchBody.SOCKEL

## Die zwölf Sitze der Bank, Bucht für Bucht (Brett × BLOCK + Spalte; null = leer).
func _bench_bay_dice(bench: PressBenchView) -> Array:
	var out: Array = []
	for board in PressBenchView.BOARDS:
		var block := _block_dice(bench.row_of(board))
		for k in PressBenchView.BLOCK:
			out.append(block[k] if k < block.size() else null)
	return out

## Je Bild: die Blöcke des Tisches gegen die Würfel in der Bank; dann Platten und Bett.
func _sync_bench_dice() -> void:
	var bench := table_screen.press_bench if table_screen != null else null
	if bench == null or pool_tray_view == null:
		return
	bench.sync_rows()
	if not _bench_dice_allowed():
		if not _bench_blooms.is_empty() or not _bench_homing.is_empty():
			_bench_dice_home_hard()
		_sync_bench_body()
		_sync_matrix_body()
		return
	var want: Array = _bench_bay_dice(bench)
	for def: DieDefinition in _bench_blooms.keys():
		var bloom: DieBloom = _bench_blooms[def]
		var bay := want.find(def)
		if bay < 0:
			_send_bloom_home(def)
		elif bay != int(bloom.get_meta("bay", -1)):
			_slide_bloom(bloom, bay)
	if bench.cell_size() > 0.0:
		for bay in want.size():
			var def := want[bay] as DieDefinition
			if def != null and not _bench_holds(def):
				_bring_bloom(def, bay)
	_sync_bench_focus()
	_sync_bench_plates()
	_sync_bench_souls()
	_sync_bench_body()
	_sync_matrix_body()

func _bring_bloom(def: DieDefinition, bay: int) -> void:
	var seat := pool_tray_view.slot_defs.find(def)
	if seat < 0:
		return
	var bloom := DieBloom.new()
	bloom.name = "BankWuerfel%d" % bay
	add_child(bloom)
	bloom.basis = BENCH_BLOOM_BASIS
	bloom.setup(def, DiceTrayView.DIE_SCALE)
	var from := pool_tray_view.slot_home_position(seat, true)
	bloom.global_position = Vector3(from.x, 0.0, from.z)
	bloom.configure(from.y, PressBenchBody.BED_TOP)
	bloom.lean_from(pool_tray_view.slot_bodies[seat].global_basis)
	bloom.set_lean(0.0)
	bloom.set_meta("bay", bay)
	bloom.set_meta("seat", seat)
	_bench_blooms[def] = bloom
	_refresh_dice_trays()
	var start := bloom.global_position
	var to := _bench_bay_origin(bay)
	var tween := bloom.create_tween()
	tween.tween_method(func(t: float) -> void:
		bloom.global_position = start.lerp(to, t) + Vector3.UP * BENCH_DIE_PEAK * 4.0 * t * (1.0 - t)
		bloom.set_lean(t),
		0.0, 1.0, BENCH_DIE_FLIGHT).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_callback(func() -> void: bloom.open(BENCH_DIE_OPEN))
	bloom.set_meta("tween", tween)
	_sfx(&"pack_pick", 0.0, 1.1)

## Ein Tausch im Block: der Würfel gleitet offen in seine neue Spalte (Endzustand zuerst:
## die Spalte ist sofort seine).
func _slide_bloom(bloom: DieBloom, bay: int) -> void:
	bloom.set_meta("bay", bay)
	bloom.name = "BankWuerfel%d" % bay
	_bench_plate_keys.erase(bloom)
	var old: Variant = bloom.get_meta("tween", null)
	if old is Tween and (old as Tween).is_valid():
		(old as Tween).kill()
		bloom.set_lean(1.0)
		bloom.open(BENCH_DIE_OPEN)
	var tween := bloom.create_tween()
	tween.tween_property(bloom, "global_position", _bench_bay_origin(bay), BENCH_DIE_SLIDE) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	bloom.set_meta("tween", tween)

## Klappt zu und fliegt heim; erst die Landung zeigt den Sitz wieder.
func _send_bloom_home(def: DieDefinition) -> void:
	var bloom: DieBloom = _bench_blooms[def]
	_bench_blooms.erase(def)
	_bench_plate_keys.erase(bloom)
	var old: Variant = bloom.get_meta("tween", null)
	if old is Tween and (old as Tween).is_valid():
		(old as Tween).kill()
	var stale: Variant = _bench_homing.get(def)
	if stale is Node and is_instance_valid(stale):
		(stale as Node).queue_free()
	_bench_homing[def] = bloom
	# Der Sitz steht im Tray als LÜCKE (er bleibt leer, solange der Würfel unterwegs ist):
	# gesucht wird im Vorrat, nicht im Tray.
	var seat := run.owned_pool.find(def) if run != null else -1
	if seat < 0 or seat >= pool_tray_view.slot_roots.size():
		_land_bloom(def, bloom)
		return
	for face in 6:
		bloom.reset_plate(face)
	bloom.faces.reset_number_tints()
	bloom.apply_definition(def)
	bloom.lean_from(pool_tray_view.slot_bodies[seat].global_basis)
	# Erst ZUSAMMENKLAPPEN, dann heim; die Klappe ist kürzer als das Aufblühen.
	var shut := bloom.close_time(BENCH_DIE_CLOSE)
	bloom.close(BENCH_DIE_CLOSE)
	var tween := bloom.create_tween()
	tween.tween_interval(shut)
	var start := bloom.global_position
	tween.tween_method(func(t: float) -> void:
		# Das Ziel je Bild: gleiten die Sitze (Schild wechselt die Seite), folgt die Landung.
		var home := pool_tray_view.slot_home_position(seat, true)
		var to := Vector3(home.x, 0.0, home.z)
		bloom.global_position = start.lerp(to, t) + Vector3.UP * BENCH_DIE_PEAK * 4.0 * t * (1.0 - t)
		bloom.set_lean(1.0 - t),
		0.0, 1.0, BENCH_DIE_FLIGHT).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_callback(func() -> void: _land_bloom(def, bloom))

func _land_bloom(def: DieDefinition, bloom: DieBloom) -> void:
	if _bench_homing.get(def) == bloom:
		_bench_homing.erase(def)
	if is_instance_valid(bloom):
		bloom.queue_free()
	_refresh_dice_trays()

## Der EINE harte Weg: jeder Würfel der Bank sofort auf seinem Sitz.
func _bench_dice_home_hard() -> void:
	_bench_stamps_home_hard()  # die Stempel zuerst: sie liegen auf den Würfeln
	var had := not _bench_blooms.is_empty() or not _bench_homing.is_empty()
	for bloom: Variant in _bench_blooms.values() + _bench_homing.values():
		if bloom is Node and is_instance_valid(bloom):
			(bloom as Node).queue_free()
	_bench_blooms.clear()
	_bench_homing.clear()
	_bench_plate_keys.clear()
	_bench_focus = 0.0
	if pool_tray_view != null:
		pool_tray_view.set_veil(0.0)
	if had:
		_refresh_dice_trays()

func _bench_dice_moving() -> bool:
	if not _bench_homing.is_empty():
		return true
	for bloom: DieBloom in _bench_blooms.values():
		if not bloom.is_open():
			return true
	return false

## Ein Linksklick springt jede laufende Fahrt der Bank-Würfel ans Ende (Endzustand zuerst).
func _skip_bench_dice(event: InputEvent) -> void:
	var button := event as InputEventMouseButton
	if button == null or not button.pressed or button.button_index != MOUSE_BUTTON_LEFT \
			or not _bench_dice_moving():
		return
	for def: DieDefinition in _bench_homing.keys():
		_land_bloom(def, _bench_homing[def])
	for bloom: DieBloom in _bench_blooms.values():
		var old: Variant = bloom.get_meta("tween", null)
		if old is Tween and (old as Tween).is_valid():
			(old as Tween).kill()
		bloom.global_position = _bench_bay_origin(int(bloom.get_meta("bay", 0)))
		bloom.set_lean(1.0)
		bloom.settle(true)

## Der FOKUS: 0..1, wie weit der Rest zurücktritt, solange der Spieler einen Stempel führt.
var _bench_focus := 0.0

func _sync_bench_focus() -> void:
	var aim := table_screen.press_bench.aiming() and camera_rig.mode == CameraRig.Mode.WORKSHOP
	_bench_focus = move_toward(_bench_focus, 1.0 if aim else 0.0, get_process_delta_time() / BENCH_FOCUS_TIME)
	pool_tray_view.set_veil(_bench_focus)

## Die Platten zeigen, was die Bank meldet: Ziffern des gezeigten Stands (Vorschau grün),
## der Geist hebt seine Platten mit Saum in der Scheibenfarbe (ungültig rot), Heftung gold.
func _sync_bench_plates() -> void:
	var bench := table_screen.press_bench
	var aimed := not bench.ghost_area().is_empty()
	for bloom: DieBloom in _bench_blooms.values():
		var bay := int(bloom.get_meta("bay", -1))
		var state := bench.bay_state(bay / PressBenchView.BLOCK, bay % PressBenchView.BLOCK)
		if state.is_empty():
			continue
		var shown := state.get("die") as DieDefinition
		var changed: Array = state.get("changed", [])
		var digits := bool(state.get("digits", false))
		# Unter einem angedockten Stempel trägt eine geänderte Zahl SEINE Farbe, sonst grün.
		var under := {}
		for pin: Dictionary in state.get("pins", []):
			for face: int in pin["faces"]:
				under[face] = pin["tint"]
		var linked: Array = state.get("linked", [])
		var key := "%d|%s|%s|%s|%s|%s" % [shown.get_instance_id() if shown != null else 0,
			PressBenchView._signature(shown) if shown != null else "", str(changed), digits,
			str(under), str(linked)]
		if _bench_plate_keys.get(bloom) != key:
			_bench_plate_keys[bloom] = key
			if shown != null:
				bloom.apply_definition(PressBenchView.digit_copy(shown) if digits else shown)
			bloom.faces.reset_number_tints()
			for face: int in linked:
				bloom.faces.set_face_number_tint(face, BENCH_LINK_TINT)
			for face: int in changed:
				var tint: Color = under.get(face, DieFaceDisplay.PREVIEW_NUMBER_COLOR)
				bloom.faces.set_face_number_tint(face, tint)
		var marks := {}
		for face: int in under:
			marks[face] = [under[face], 0.0, BENCH_PIN_RIM_ENERGY]
		# Der Geist meldet je Spalte nur die Seiten, die in ihr liegen; ungültig rot ohne Hub.
		var ghost: Dictionary = state.get("ghost", {})
		if not ghost.is_empty():
			var valid := bool(ghost["valid"])
			var tint: Color = ghost["tint"]
			for face: int in ghost["faces"]:
				if valid:
					marks[face] = [PressBenchView.HOVER_RIM if bool(ghost["hover"]) else tint,
						BENCH_GHOST_LIFT * (BENCH_MIRROR_LIFT if bool(ghost.get("mirror", false)) else 1.0),
						BENCH_GHOST_RIM_ENERGY]
				else:
					marks[face] = [PressBenchView.INVALID_RIM, 0.0, BENCH_GHOST_RIM_ENERGY]
		# Die überfahrene Matrix-Zelle hebt ihre Seiten in der Farbe der Matrix.
		for face: int in linked:
			marks[face] = [BENCH_LINK_TINT, BENCH_GHOST_LIFT]
		# Nur mit dem Geist auf dem Brett treten die übrigen Platten zurück.
		var back: Array = []
		if aimed:
			for face in 6:
				if not marks.has(face):
					back.append(face)
		bloom.set_plate_veil(back, _bench_focus if aimed else 0.0)
		# ENTLADEN: jede Platte kann getroffen werden - ein violetter Schimmer wandert.
		var discharge := bool(state.get("discharge", false))
		var beat := Time.get_ticks_msec() * 0.001 * BENCH_DISCHARGE_SPEED
		for face in 6:
			if marks.has(face):
				bloom.set_plate_rim(face, marks[face][0],
					float(marks[face][2]) if (marks[face] as Array).size() > 2 else BENCH_RIM_ENERGY)
				bloom.set_plate_lift(face, float(marks[face][1]))
			elif discharge:
				var wave := 0.5 + 0.5 * sin(beat + float(int(state["bay"])) * 1.1 + float(face) * 0.9)
				bloom.set_plate_rim(face, PressBenchView.VIOLET,
					lerpf(BENCH_DISCHARGE_LOW, BENCH_RIM_ENERGY, wave))
				bloom.set_plate_lift(face, 0.0)
			else:
				bloom.reset_plate(face)

## Die SEELEN-Vorschau der Bank: je Bucht der Geist bzw. die angeheftete Seelen-Karte
## in der Fassung des Betts (der EINE Schreiber, je Bild).
func _sync_bench_souls() -> void:
	if press_bench_body == null or not is_instance_valid(press_bench_body):
		return
	var bench := table_screen.press_bench
	for bay in PressBenchView.BOARDS * PressBenchView.BLOCK:
		var state := bench.bay_state(bay / PressBenchView.BLOCK, bay % PressBenchView.BLOCK)
		var ghost: Dictionary = state.get("soul_ghost", {})
		var pin: Dictionary = state.get("soul_pin", {})
		if not ghost.is_empty():
			press_bench_body.set_soul_preview(bay, String(ghost["essence"]), false)
		elif not pin.is_empty():
			press_bench_body.set_soul_preview(bay, String(pin["essence"]), true)
		else:
			press_bench_body.set_soul_preview(bay, "", false)

## Eine Seelen-Karte schlägt ein: die neue Seele zündet in der Fassung (gebucht ist längst).
func _on_bench_soul_struck(bay: int, essence_id: String) -> void:
	if press_bench_body != null and is_instance_valid(press_bench_body):
		press_bench_body.ignite_soul(bay, essence_id)
	_sfx(&"pack_confirm")

## Die Reihe, die Überspannung rot zeigt: in der Runde der aussetzende Block, im Laden der der
## nächsten Runde (-1 = keine).
func _sitting_out_row() -> int:
	if run == null:
		return -1
	if phase == Phase.SHOP:
		return run.sit_out_next
	return run.sitting_out_block()

## Ist dieser Würfel Teil des Blocks, der die Runde aussetzt?
func _sits_out(def: DieDefinition) -> bool:
	return run != null and def != null and run.sitting_out_dice().has(def)

## Treffer neben der Bank (Überschlag, Flächenbrand): die Reihe des Blocks blitzt im Vorrat.
const VORRAT_FLASH_MSEC := 260
var _vorrat_flash: Dictionary = {}

func _on_bench_block_struck(block: int) -> void:
	if block >= 0:
		_vorrat_flash[block] = Time.get_ticks_msec() + VORRAT_FLASH_MSEC

func _on_bench_struck(bay: int, face: int) -> void:
	for bloom: DieBloom in _bench_blooms.values():
		if int(bloom.get_meta("bay", -1)) == bay:
			bloom.strike(face)

## Das Bett: je Bucht Nummer, Seele und Lichtfuge (an, sobald der Würfel offen liegt), dazu je
## Leser Fenster und Lampe und je Reihe die Marke.
func _sync_bench_body() -> void:
	if press_bench_body == null or not is_instance_valid(press_bench_body):
		return
	var bench := table_screen.press_bench
	var bays: Array = []
	var shown := _bench_bay_dice(bench)
	for i in shown.size():
		var def := shown[i] as DieDefinition
		if def == null:
			bays.append({})
			continue
		var soul := Essence.is_valid_id(def.essence_id)
		var lit := false
		var bloom: DieBloom = _bench_blooms.get(def)
		if bloom != null and bloom.is_open():
			lit = true
		var row := bench.row_of(i / PressBenchView.BLOCK)
		bays.append({"exists": true, "number": str(row * PressBenchView.BLOCK + i % PressBenchView.BLOCK + 1),
			"soul_tint": Essence.by_id(def.essence_id).glow if soul else null,
			"symbol": Essence.symbol_of(def.essence_id) if soul else "", "lit": lit, "discharge": bench.discharging()})
	var readers: Array = []
	for k in PressBenchView.READERS:
		var state := bench.reader_state(k)
		# Ein Fenster zeigt erst, wenn sein Riegel steckt.
		if int(state["uid"]) >= 0 and _bench_gliding.has(int(state["uid"])):
			state = {"uid": -1, "deny": state.get("deny", 0.0), "discharge": state.get("discharge", false)}
		readers.append(state)
	press_bench_body.seat({"bays": bays, "readers": readers, "ghost": bench.ghost_area(), "pins": bench.pin_areas(), "keys": bench.key_state(),
		"discharge_key": {"shown": bench.discharge_available(), "on": bench.discharge}})

## Baut Sockel, Band und Leser der Bank aus den gemeldeten Rechtecken (nur ein neuer Grundriß
## baut); über dem Sockel mißt der Zeiger auf seiner Höhe.
func _place_press_bench_body() -> void:
	if table_screen == null or _bank_px.is_empty():
		return
	if press_bench_body == null or not is_instance_valid(press_bench_body):
		press_bench_body = PressBenchBody.new()
		press_bench_body.name = "PressBenchBody"
		add_child(press_bench_body)
	press_bench_body.setup(_bank_px, table_screen.pixel_to_world)
	table_screen.set_raised_floor(_bank_px.get("sockel", Rect2()), PressBenchBody.SOCKEL, &"bench")

## Baut die Ziffern-Matrix aus dem gemeldeten Grundriß (nur ein neuer baut); über dem Sockel
## mißt der Zeiger auf Tastenhöhe.
func _place_digit_matrix_body() -> void:
	var bench := table_screen.press_bench if table_screen != null else null
	if bench == null or bench.matrix_rect().size.x <= 0.0:
		return
	if digit_matrix_body == null or not is_instance_valid(digit_matrix_body):
		digit_matrix_body = DigitMatrixBody.new()
		digit_matrix_body.name = "DigitMatrixBody"
		add_child(digit_matrix_body)
	digit_matrix_body.setup(bench.matrix_view().body_rects(bench.matrix_rect().position), table_screen.pixel_to_world)
	table_screen.set_raised_floor(bench.matrix_rect(), DigitMatrixBody.KEY_TOP, &"matrix")

## Je Bild: der Stand der Matrix auf ihren Körper; sie steht, solange die Bank steht.
func _sync_matrix_body() -> void:
	if digit_matrix_body == null or not is_instance_valid(digit_matrix_body):
		return
	var bench := table_screen.press_bench
	digit_matrix_body.visible = bench.visible
	if bench.visible:
		digit_matrix_body.seat(bench.matrix_view().body_state())

# --- Die RIEGEL der PRÄGEBANK (Plan docs/plan_stempel_riegel.md, Welle 2) ----------------------
# Jeder Stempel auf der Bank steckt als StampStick in einem LESER; auf dem
# Brett liegt kein Körper, die Platten zeigen die Lage. Die Bank meldet, was wo steckt
# (reader_state); _sync_bench_stamps ist der EINE Abgleich je Bild, _bench_stamps_home_hard der
# EINE harte Weg. Was die Bank verläßt, fährt heraus und fliegt im Trage-Bogen heim ins Lager bzw.
# brennt nach dem Prägen aus.

## Der Trage-Bogen vom Lager vor den Leser, das Hineingleiten, das Umstecken.
const BENCH_STICK_FLIGHT := 0.42
const BENCH_STICK_GLIDE := 0.16

## In der Bank: uid → StampStick, und der Leser, in dem er steckt bzw. den er anfährt.
var _bench_stamps := {}
var _bench_slots := {}
## Riegel, die noch zu ihrem Leser unterwegs sind (uid → true): ihr Fenster bleibt dunkel.
var _bench_gliding := {}
## Auf dem Heimflug: uid → StampStick; ihr Lager-Platz bleibt bis zur Landung frei.
var _bench_stamps_homing := {}
## Nach dem Prägen verbrauchte Karten (uid → true): sie fahren heraus und brennen aus.
var _press_burned := {}

## Je Bild: was in den Lesern stecken soll, gegen die Riegel.
func _sync_bench_stamps() -> void:
	var bench := table_screen.press_bench if table_screen != null else null
	if bench == null or run == null or press_bench_body == null or not is_instance_valid(press_bench_body) \
			or press_bench_body.reader_count() == 0:
		return
	var want := {}
	for k in PressBenchView.READERS:
		var uid := int(bench.reader_state(k)["uid"])
		if uid >= 0:
			want[uid] = k
	for uid: int in _bench_stamps.keys():
		if not want.has(uid):
			_release_bench_stamp(uid)
	for uid: int in want:
		var pack := run.pack_by_uid(uid)
		if pack == null:
			continue
		var stick: StampStick = _bench_stamps.get(uid)
		if stick == null or not is_instance_valid(stick):
			_spawn_bench_stamp(uid, pack, int(want[uid]))
		elif int(_bench_slots.get(uid, -1)) != int(want[uid]):
			_plug_bench_stick(stick, uid, int(want[uid]), true)
		elif stick.lit_lamps() != pack.charges:
			stick.set_pack(pack)
	_sync_stamp_homing()

## Der Lager-Riegel dieser Karte fliegt vor seinen Leser und gleitet hinein (ohne Lager-Riegel
## entsteht einer vor dem Leser).
func _spawn_bench_stamp(uid: int, pack: Pack, reader: int) -> StampStick:
	var stick := _take_store_stamp(uid)
	var fresh := stick == null
	if fresh:
		stick = StampStick.new()
		stick.name = "Riegel%d" % uid
		add_child(stick)
		stick.setup(pack)
		stick.global_transform = press_bench_body.reader_approach(reader)
	stick.clear_clip()
	stick.set_state(StampStick.STATE_LOOSE)
	_bench_stamps[uid] = stick
	_plug_bench_stick(stick, uid, reader, not fresh)
	if fresh:
		stick.materialize()
	_sfx(&"card_lift")
	return stick

## Fährt einen Riegel in Leser reader: im Bogen vor den Schlitz, dann hinein; die Klemme rastet.
## Endzustand zuerst: sein Leser steht sofort, das Fenster folgt beim Einrasten.
func _plug_bench_stick(stick: StampStick, uid: int, reader: int, fly: bool) -> void:
	_bench_slots[uid] = reader
	_bench_gliding[uid] = true
	var approach := press_bench_body.reader_approach(reader)
	var seat := press_bench_body.reader_pose(reader)
	var launched := run
	var glide := func() -> void:
		if run != launched or _bench_stamps.get(uid) != stick or int(_bench_slots.get(uid, -1)) != reader:
			return
		stick.slide_to(seat.origin, BENCH_STICK_GLIDE, func() -> void:
			if _bench_stamps.get(uid) != stick:
				return
			_bench_gliding.erase(uid)
			stick.set_state(StampStick.STATE_PLUGGED)
			_sfx(&"pool_latch"))
	if fly:
		stick.arc_to(approach.origin, approach.basis, BENCH_STICK_FLIGHT, CARRY_PEAK, glide)
	else:
		stick.global_transform = approach
		glide.call()

## Ein Riegel verläßt die Bank: er fährt aus dem Schlitz; verbraucht brennt er aus, sonst fliegt
## er im Trage-Bogen heim.
func _release_bench_stamp(uid: int) -> void:
	var stick: StampStick = _bench_stamps.get(uid)
	var reader := int(_bench_slots.get(uid, 0))
	_bench_stamps.erase(uid)
	_bench_slots.erase(uid)
	_bench_gliding.erase(uid)
	if stick == null or not is_instance_valid(stick):
		return
	var pack := run.pack_by_uid(uid) if run != null else null
	var out := press_bench_body.reader_approach(reader).origin
	_sfx(&"pool_release")
	if pack == null or _press_burned.has(uid):
		_press_burned.erase(uid)
		stick.slide_to(out, BENCH_STICK_GLIDE, func() -> void:
			_sfx(&"card_burnout")
			stick.burn_out())
		return
	stick.set_pack(pack)  # die Ladungslampen zeigen, was blieb
	stick.set_state(StampStick.STATE_LOOSE)
	_bench_stamps_homing[uid] = stick
	_sync_stamp_homing()
	var launched := run
	stick.slide_to(out, BENCH_STICK_GLIDE, func() -> void:
		if run != launched or _bench_stamps_homing.get(uid) != stick:
			return
		var home := _store_home(uid)
		if home.is_empty():
			_land_bench_stamp(uid)
			return
		var pose: Transform3D = home["pose"]
		stick.arc_to(pose.origin, pose.basis, CARRY_TIME, CARRY_PEAK, func() -> void:
			if run != launched or _bench_stamps_homing.get(uid) != stick:
				return
			_land_bench_stamp(uid)))

## Gelandet: der Riegel steckt wieder im Lager.
func _land_bench_stamp(uid: int) -> void:
	var stick: StampStick = _bench_stamps_homing.get(uid)
	_bench_stamps_homing.erase(uid)
	if stick != null and is_instance_valid(stick):
		if run != null and run.pack_by_uid(uid) != null:
			_give_store_stamp(uid, stick)
		else:
			stick.queue_free()
	_sfx(&"card_drop")
	_sync_stamp_homing()

## Meldet dem Lager, wessen Platz bis zur Landung frei bleibt.
func _sync_stamp_homing() -> void:
	var workshop: WorkshopView = table_screen.workshop_window if table_screen != null else null
	if workshop == null or not is_instance_valid(workshop):
		return
	var uids: Array[int] = []
	for uid: int in _bench_stamps_homing:
		uids.append(uid)
	workshop.set_homing(uids)

## Der EINE harte Weg: die Bank leer, jeder Riegel sofort fort - die Karten stecken wieder im
## Lager (der nächste Abgleich stellt ihre Riegel neu).
func _bench_stamps_home_hard() -> void:
	var bench := table_screen.press_bench if table_screen != null else null
	if bench != null and is_instance_valid(bench) and not bench.ceremony_running():
		bench.clear()
	for body: Variant in _bench_stamps.values() + _bench_stamps_homing.values():
		if body is Node and is_instance_valid(body):
			(body as Node).queue_free()
	_bench_stamps.clear()
	_bench_slots.clear()
	_bench_gliding.clear()
	_bench_stamps_homing.clear()
	_press_burned.clear()
	if press_bench_body != null and is_instance_valid(press_bench_body):
		press_bench_body.settle_hard()
	if digit_matrix_body != null and is_instance_valid(digit_matrix_body):
		digit_matrix_body.settle_hard()
	_sync_stamp_homing()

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
		# Nur getippt: der Block dieses Würfels kommt auf die Bank.
		var block := _block_of_tray_slot(tray_drag_index)
		_end_tray_drag()
		if block >= 0:
			_choose_bench_block(block)

## Ein Klick auf einen Vorrats-Würfel oder ein Nummernschild von AUSSERHALB der Pool- und
## Werkstatt-Station (Hub, Übersicht …): sein Block kommt auf die Bank, die Kamera fährt an die
## Werkstatt (true = verbraucht).
func _try_remote_block_click(screen_pos: Vector2) -> bool:
	if _felt_pick_live(CameraRig.Mode.POOL) or _felt_pick_live(CameraRig.Mode.WORKSHOP):
		return false
	if not _table_operable() or not _bench_dice_allowed() or tray_drag_index != -1 \
			or _shop_holds_camera():
		return false
	var block := _block_of_tray_slot(_pool_tray_slot_at(screen_pos))
	if block < 0:
		var row := _label_row_at(screen_pos)
		block = _block_of_row(row) if row >= 0 else -1
	if block < 0:
		return false
	_choose_bench_block(block)
	_go_to_workshop()
	return true

## Der Block des Würfels auf diesem Tray-Sitz (-1 = keiner).
func _block_of_tray_slot(slot: int) -> int:
	if run == null or slot < 0 or slot >= pool_tray_view.slot_defs.size() \
			or pool_tray_view.slot_defs[slot] == null:
		return -1
	var seat := run.owned_pool.find(pool_tray_view.slot_defs[slot])
	return GameRun.block_of(seat) if seat >= 0 else -1

## Legt einen Block auf die Bank (false = gesperrt). Gesteckte Stempel des alten Blocks schickt
## der Abgleich der Bank heim (PressBenchView.sync_rows).
func _choose_bench_block(block: int) -> bool:
	var bench := table_screen.press_bench if table_screen != null else null
	if run == null or _dice_editing_locked() or (bench != null and bench.ceremony_running()):
		return false
	var before := run.bench_block
	if not run.choose_bench_block(block):
		if bench != null:
			bench.deny("block")
		_sfx(&"ui_denied")
		return false
	if run.bench_block != before:
		_sfx(&"pool_latch")
	return true

## FERTIG an der Werkstatt: weiter in die Grube; im Laden zurück an die Theke.
func _on_workshop_done() -> void:
	var target := CameraRig.Mode.SHOP if phase == Phase.SHOP else CameraRig.Mode.PIT
	if camera_rig.mode != target or camera_rig.free_camera:
		camera_rig.zoom_to(target)

## Fährt an die Werkstatt, falls die Kamera nicht schon dort steht.
func _go_to_workshop() -> void:
	if camera_rig.mode != CameraRig.Mode.WORKSHOP or camera_rig.free_camera:
		_zoom_to_mode(CameraRig.Mode.WORKSHOP, true)

## Der DOPPELKLICK aufs Pool-Feld öffnet das RASTER (true = verbraucht) - unter derselben
## Bedingung, unter der am Vorrat gerührt werden darf.
func _try_pool_double_click(event: InputEvent) -> bool:
	var button := event as InputEventMouseButton
	if button == null or not button.pressed or not button.double_click \
			or button.button_index != MOUSE_BUTTON_LEFT:
		return false
	if _deck_glass or _pack_choice_modal() or not _fach_swap_live() \
			or camera_rig.workshop_close:
		return false
	var field := _deck_glass_rect()
	var pixel := _screen_pixel(button.position)
	if field.size.x <= 0.0 or pixel.x < 0.0 or not field.has_point(pixel):
		return false
	_sfx(&"raster_toggle")
	_open_deck_glass()
	return true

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
## Ghost folgt ab jetzt der Maus.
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

## Loslassen: über einem anderen belegten Platz DESSELBEN Blocks tauschen die beiden,
## sonst gleitet der Ghost auf seinen alten Platz zurück.
func _finish_tray_drag(screen_pos: Vector2) -> void:
	var from_slot := tray_drag_index
	var to_slot := _pool_tray_slot_at(screen_pos)
	var from_pool := -1
	var to_pool := -1
	if to_slot >= 0 and to_slot != from_slot:
		from_pool = run.owned_pool.find(pool_tray_view.slot_defs[from_slot])
		to_pool = run.owned_pool.find(pool_tray_view.slot_defs[to_slot])
	if from_pool >= 0 and to_pool >= 0 and GameRun.block_of(from_pool) == GameRun.block_of(to_pool):
		_animate_tray_swap(from_slot, to_slot, from_pool, to_pool)
	else:
		if from_pool >= 0 and to_pool >= 0:
			_sfx(&"pack_pick", 0.0, 0.6)  # getauscht wird nur im eigenen Block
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
	rest.origin.y = LiftShaftView.FLOOR_CLEAR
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
		maxf(LiftShaftView.standard_depth(), CharmDiskView.SIZE.y * LiftShaftView.SHAFT_ROOM))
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
	if not _charm_swap.is_empty():
		charm_row.set_sale(index, "TAUSCH " + _swap_price_text(index)
			if charm_shop.can_swap(int(_charm_swap["index"]), index) else "ZU TEUER")
		return
	charm_row.set_sale(index, "VERKAUF $%d" % run.charm_sell_value(index))

# --- TAUSCH am vollen Dock ---

## So lange bleibt die Kamera nach dem Tausch an der Reihe: Auswurf und Flug der Disketten.
const CHARM_SWAP_HOLD := 1.4
## {index: Platz im Regal, result: −2 wartet, −1 Abbruch, sonst der Charm, der weicht} oder {}.
var _charm_swap: Dictionary = {}

## Alle Projektoren belegt: der Spieler wählt an der Reihe, welcher Charm weicht (Abbruch bucht
## nichts). Gebucht wird zuerst, dann springt die alte Diskette heraus und die neue fliegt herüber.
func _on_shop_charm_swap(index: int) -> void:
	if run == null or charm_row == null or not _shop_selling() or not _charm_swap.is_empty():
		return
	var launched := run
	var home := camera_rig.mode
	var charm := charm_shop.charm_options[index]
	_charm_swap = {"index": index, "result": -2}
	var offers := {}
	for i in run.owned_charms.size():
		offers[i] = _swap_price_text(i)
	charm_row.set_offers(offers)
	if home != CameraRig.Mode.CHARMS:
		camera_rig.zoom_to(CameraRig.Mode.CHARMS)
	while run == launched and not _charm_swap.is_empty() and int(_charm_swap["result"]) == -2:
		await get_tree().process_frame
	var leaves := int(_charm_swap.get("result", -1)) if run == launched else -1
	charm_row.set_offers({})
	charm_row.set_sale(-1, "")
	if run != launched:
		return
	if leaves >= 0 and charm_shop.charm_options[index] == charm and charm_shop.can_swap(index, leaves):
		var disk := charm_row.release_disk(leaves)
		_money_comet_origin = _charm_anchor_px(leaves)
		charm_shop.swap_charm(index, leaves)
		_money_comet_origin = Vector2.INF
		_sfx(&"shop_buy")
		if disk != null:
			_eject_charm_disk(disk)
		await get_tree().create_timer(CHARM_SWAP_HOLD).timeout
		if run != launched:
			return
	_charm_swap = {}
	if home != CameraRig.Mode.CHARMS and camera_rig.mode == CameraRig.Mode.CHARMS:
		camera_rig.zoom_to(home)

## Was der Tausch gegen Platz i kostet; bringt er Geld, steht ein Plus davor.
func _swap_price_text(i: int) -> String:
	var cost := charm_shop.swap_cost(int(_charm_swap["index"]), i)
	return "$%d" % cost if cost >= 0 else "+$%d" % -cost

## Modal, solange gewählt wird: Linksklick auf einen Projektor wählt, Rechtsklick oder Escape bricht ab.
func _handle_charm_swap_input(event: InputEvent) -> void:
	if int(_charm_swap["result"]) != -2:
		return
	var button := event as InputEventMouseButton
	if event.is_action_pressed("ui_cancel") or (button != null and button.pressed
			and button.button_index == MOUSE_BUTTON_RIGHT):
		_charm_swap["result"] = -1
		return
	if button == null or not button.pressed or button.button_index != MOUSE_BUTTON_LEFT \
			or camera_rig.is_animating:
		return
	var i := charm_row.charm_index_at_screen_pos(camera_rig, button.position)
	if charm_shop.can_swap(int(_charm_swap["index"]), i):
		_charm_swap["result"] = i
	else:
		_sfx(&"ui_denied")

## Rechtsklick auf Ware im Regal, nur an der Theke: sperren oder freigeben.
func _try_shop_hold_click() -> bool:
	if camera_rig.mode != CameraRig.Mode.SHOP or camera_rig.is_animating or not _shop_selling():
		return false
	var item := _shop_item_under_pointer()
	if item.is_empty() or not charm_shop.toggle_hold(String(item["kind"]), int(item["index"])):
		return false
	_sfx(&"card_drop")
	return true

# --- Disketten im LADEN und im SCHWARZMARKT ---------------------------------

## Das Regal meldet: gleich bucht GameRun den Charm dieses Platzes - seine Diskette
## wird zur ankommenden der Reihe (set_charms fliegt sie hinein).
func _on_shop_charm_purchasing(index: int) -> void:
	if index < 0 or index >= charm_shop.charm_options.size():
		return
	var charm := charm_shop.charm_options[index]
	var disk: CharmDiskView = _shop_charm_disks.get(charm)
	if disk == null or not is_instance_valid(disk):
		return
	_shop_charm_disks.erase(charm)
	_shop_charm_shown[index] = null
	disk.visible = true
	_incoming_charm_disks[charm] = disk
	if index < _shop_charm_projectors.size():
		var projector := _shop_charm_projectors[index]
		disk.set_meta(&"pull_out", projector.mouth_global_transform())
		projector.set_charm(null)

## Je Bild: in jeder Charm-Wanne steht ein Projektor, in dem die Diskette des Charms steckt,
## den die Wanne zeigt (_shop_charm_shown - er wechselt nur unter dem geschlossenen Tor).
## Das Hologramm steht nur bei offenem Tor. Der EINE Schreiber der Laden-Disketten.
func _sync_shop_charm_disks() -> void:
	if charm_shop == null or not is_instance_valid(charm_shop) or table_screen == null:
		return
	if run == null or not charm_shop.charm_seats_laid_out():
		_drop_shop_charm_disks()
		return
	var rects := charm_shop.charm_seat_rects()
	for i in rects.size():
		if i >= _shop_charm_projectors.size():
			var fresh := CharmProjectorView.new()
			fresh.name = "LadenProjektor%d" % i
			add_child(fresh)
			_shop_charm_projectors.append(fresh)
		_shop_charm_projectors[i].global_position = CharmProjectorView.origin_for(
			table_screen.pixel_to_world(rects[i].get_center())) + _shop_well(_shop_charm_height())
	var wanted := {}
	for i in rects.size():
		var shown: Variant = _shop_charm_shown.get(i)
		if shown is Charm:
			wanted[shown] = i
	for charm: Charm in _shop_charm_disks.keys():
		if not wanted.has(charm):
			var gone: CharmDiskView = _shop_charm_disks[charm]
			_shop_charm_disks.erase(charm)
			if is_instance_valid(gone):
				gone.queue_free()
	var hover := _hovered_disk_rect(rects) if charm_shop.selling else Rect2()
	for i in rects.size():
		var projector := _shop_charm_projectors[i]
		var shown: Variant = _shop_charm_shown.get(i)
		var body: ShopPlaceBody = shop_charm_bodies.get(i)
		var open := body != null and is_instance_valid(body) and body.shut() < 0.05
		projector.set_charm(shown as Charm if shown is Charm else null)
		projector.set_projecting(open)
		projector.set_price("")
		projector.set_hovered(open and rects[i] == hover)
		if not shown is Charm:
			continue
		var disk: CharmDiskView = _shop_charm_disks.get(shown)
		if disk == null or not is_instance_valid(disk):
			disk = _spawn_lying_disk(shown as Charm)
			_shop_charm_disks[shown] = disk
		if not disk.carrying():
			disk.global_transform = projector.disk_global_transform()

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
	for projector in _shop_charm_projectors:
		if is_instance_valid(projector):
			projector.queue_free()
	_shop_charm_projectors.clear()

func _spawn_lying_disk(charm: Charm) -> CharmDiskView:
	var disk := CharmDiskView.new(charm)
	disk.name = "LadenDiskette_%s" % charm.id
	add_child(disk)
	return disk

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

## Die Akku-Bank ist so breit wie dieser Anteil des Chip-Trays.
const ENERGY_BANK_WIDTH_SHARE := 0.6

## Wie weit die Akku-Bank nach rechts darf: bis eine Fuge vor das nächste Fenster, das neben
## dem Tray steht, höchstens bis an den Rand der Anzeige.
func _station_limit_x(tray: Rect2) -> float:
	var gap := TableScreen.LAYOUT_SIZE.x * 0.005
	var limit := float(TableScreen.RESOLUTION.x) - gap
	for child in table_screen.get_children():
		var other := child as Control
		if other == null or not other.visible or other == table_screen.treasure_window \
				or other.size.x <= 0.0:
			continue
		var rect := Rect2(other.position, other.size)
		if rect.position.x >= tray.end.x and rect.position.y < tray.end.y \
				and rect.end.y > tray.position.y:
			limit = minf(limit, rect.position.x - gap)
	return limit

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

## Die EXPANSIONS links und rechts des Wertungs-Bildschirms; vor ihrem Boss je ein dunkles Bett.
## Sie gehören zur GRUBEN-Station: ein Klick aus der Übersicht fährt dorthin.
var expansion_field: ExpansionFieldBody
var expansions_click_zone: StaticBody3D
## Hier wählt der Spieler am Feld und sieht Kacheln andocken.
const RIG_STATION := CameraRig.Mode.PIT

func _setup_expansion_field() -> void:
	if expansion_field == null:
		expansion_field = ExpansionFieldBody.new()
		expansion_field.name = "ExpansionField"
		add_child(expansion_field)
		expansion_field.set_sources(Patch.glyph_lines, Patch.rarity_color)
	var score := table_screen.score_rect
	var a := table_screen.pixel_to_world(score.position)
	var b := table_screen.pixel_to_world(score.end)
	expansion_field.position = Vector3.ZERO
	expansion_field.arrange(ExpansionFieldBody.flank(minf(a.z, b.z), maxf(a.z, b.z), (a.x + b.x) * 0.5))
	expansion_field.seat(_expansion_field_state(), true)
	var rects: Array[Rect2] = []
	var zone := Rect2()
	for i in ExpansionFieldBody.PLACES:
		var f := expansion_field.place_footprint(i)
		var p0 := table_screen.world_to_pixel(Vector3(f.end.x, 0.0, f.position.y))
		var p1 := table_screen.world_to_pixel(Vector3(f.position.x, 0.0, f.end.y))
		var r := Rect2(p0, Vector2.ZERO).expand(p1)
		rects.append(r)
		zone = r if i == 0 else zone.merge(r)
	table_screen.place_expansion_field(rects)
	if expansions_click_zone == null:
		expansions_click_zone = _screen_zoom_zone("ExpansionsClickZone", zone, func(_c: Vector3) -> void: pass)

## Der Zustand der Plätze, rein aus GameRun.
func _expansion_field_state() -> Array:
	return run.expansion_field_state() if run != null else []

## Der EINE Abgleich je Bild; hart beim Laufwechsel. Während eine gewählte Expansion oder Firmware
## noch fliegt, zeigt das Feld den Stand davor (_field_hold).
func _sync_expansion_field(hard := false) -> void:
	if expansion_field == null:
		return
	if hard:
		_field_hold = []
	expansion_field.seat(_field_hold if not _field_hold.is_empty() else _expansion_field_state(), hard)
	_sync_slot_pick_marks()

var _field_hold: Array = []

# --- Patch-Platz wählen: geteilt von Boss-Firmware und Laden ---

const SLOT_PICK_TITLE := "WELCHER PATCH WEICHT?"
const SLOT_PICK_SUB := "Klick auf eine Kachel · Rechtsklick bricht ab"
const SLOT_PICK_GLOW := 1.9
## {expansion, place, allowed: Array[int], result: −2 wartet, −1 Abbruch, 0..4 Platz} oder {}.
var _slot_pick: Dictionary = {}
var _slot_pick_lit := false

## Wartet, bis der Spieler am Feld die Kachel wählt, die weicht (0..4), oder abbricht (−1).
## allowed leer = alle Plätze. Die Kamera fährt ans Feld und kehrt danach zurück.
func _pick_patch_slot(expansion_id: String, allowed: Array = []) -> int:
	if run == null or expansion_field == null:
		return -1
	var place := run.rig.owned_ids().find(expansion_id)
	if place < 0:
		return -1
	if not _slot_pick.is_empty():
		_slot_pick["result"] = -1
		await get_tree().process_frame
	var slots: Array[int] = []
	for s in Expansion.SLOTS:
		if allowed.is_empty() or allowed.has(s):
			slots.append(s)
	var launched := run
	var home := camera_rig.mode
	_slot_pick = {"expansion": expansion_id, "place": place, "allowed": slots, "result": -2}
	if home != RIG_STATION:
		camera_rig.zoom_to(RIG_STATION)
	while run == launched and not _slot_pick.is_empty() and int(_slot_pick["result"]) == -2:
		await get_tree().process_frame
	var result := int(_slot_pick.get("result", -1)) if run == launched else -1
	_slot_pick = {}
	_sync_slot_pick_marks()
	if run == launched and home != RIG_STATION and camera_rig.mode == RIG_STATION:
		camera_rig.zoom_to(home)
	return result

## Modal, solange gewählt wird: Linksklick auf eine erlaubte Kachel wählt, Rechtsklick oder Escape bricht ab.
func _handle_slot_pick_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_slot_pick["result"] = -1
		return
	var button := event as InputEventMouseButton
	if button == null or not button.pressed:
		return
	if button.button_index == MOUSE_BUTTON_RIGHT:
		_slot_pick["result"] = -1
		return
	if button.button_index != MOUSE_BUTTON_LEFT:
		return
	var slot := _slot_pick_at(button.position)
	if slot >= 0:
		_slot_pick["result"] = slot
	else:
		_sfx(&"ui_denied")

## Erlaubte Kachel unter dem Zeiger oder −1.
func _slot_pick_at(screen_pos: Vector2) -> int:
	if _slot_pick.is_empty() or expansion_field == null:
		return -1
	var point = _mouse_on_plane(screen_pos, PatchTileBody.HEIGHT)
	if point == null:
		return -1
	var hit := expansion_field.hit(point)
	if hit.is_empty() or int(hit["place"]) != int(_slot_pick["place"]):
		return -1
	var slot := int(hit["slot"])
	return slot if (_slot_pick["allowed"] as Array).has(slot) else -1

## Erlaubte Kacheln atmen (die Frage steht als Kopf des Datenblatts in der Grube); ohne Wahl ruht alles.
func _sync_slot_pick_marks() -> void:
	if expansion_field == null:
		return
	var picking := not _slot_pick.is_empty()
	if not picking and not _slot_pick_lit:
		return
	_slot_pick_lit = picking
	var breath := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.001 * TAU * 0.9)
	for place in ExpansionFieldBody.PLACES:
		var body: ExpansionBody = expansion_field.places[place]
		for s in Expansion.SLOTS:
			var tile := body.tile(s)
			if tile == null:
				continue
			var lit := picking and place == int(_slot_pick["place"]) and (_slot_pick["allowed"] as Array).has(s)
			tile.set_glow(lerpf(1.0, SLOT_PICK_GLOW, breath) if lit else 1.0)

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
## So weit wächst der Hub nach Bild-oben: bis an die Unterkante der Wurfgrube.
func _hub_grow() -> float:
	return maxf(DicePit.PIT_CENTER.x - DicePit.PIT_HALF_X
		- (hub_anchor.global_position.x + HUB_BASE_HEIGHT_WORLD * 0.5), 0.0)

func _hub_height() -> float:
	return HUB_BASE_HEIGHT_WORLD + _hub_grow()

func _hub_center() -> Vector3:
	var anchor := hub_anchor.global_position
	return Vector3(anchor.x + _hub_grow() * 0.5, 0.0, anchor.z)  # 0 = Screen-Oberfläche

func _setup_hub_zoom() -> void:
	var center := _hub_center()
	# Halbe Fenstermaße mit: der Hub-Abstand wird daraus gerechnet (hub_distance),
	# damit die Fußzeile im geneigten Blick nicht unten herausfällt.
	camera_rig.configure_hub_target(center,
		Vector2(HUB_WIDTH_WORLD * 0.5, _hub_height() * 0.5))
	# Welt-X = Bildschirm-Höhe des Hubs, Welt-Z = seine Breite.
	hub_click_zone = _add_click_zone("HubClickZone", center,
		Vector3(_hub_height(), 4.0, HUB_WIDTH_WORLD))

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
	var pixel := _shop_key_pixel(camera.project_ray_origin(event.position),
		camera.project_ray_normal(event.position))

	# Die GLAS-ANSICHT wohnt in ihrem EIGENEN Viewport: sie bekommt den Zeiger
	# umgerechnet, nicht die Anzeige darunter. Modal - unter ihr liegt keine Fläche.
	if _deck_glass and pixel.x >= 0.0 and table_screen.push_deck_glass_input(event, pixel):
		last_screen_pixel = Vector2(-1, -1)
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
	# Und der EINBAU: wer ein Modul schuldet, bedient nur die Chips.
	if _part_install_forced():
		return false
	# Die PAKET-AUSWAHL nimmt allein ihre Seite im Hub - von jeder Station aus.
	if _pack_choice_modal():
		return _pack_choice_hit(pixel)
	# Die Wahl nach dem Boss nimmt allein ihr Feld auf dem Grubenboden.
	if _rig_choice_open():
		return rig_choice_view != null and rig_choice_view.visible \
			and Rect2(rig_choice_view.position, rig_choice_view.size).has_point(pixel)
	# Das Nehmen des Topfs ist modal.
	if _pot_holding:
		return false
	if not _slot_pick.is_empty() or not _charm_swap.is_empty():
		return false
	var flying := camera_rig.is_animating
	# Die GLAS-ANSICHT wird VOR dieser Kette bedient (_forward_screen_mouse reicht sie
	# in ihren eigenen Viewport) - hier taucht sie darum nicht mehr auf.
	# Das Gruben-Mobiliar meldet sich selbst: es steht nur, solange die Grube im
	# Blick ist, und hat keine leere Fläche, die etwas schlucken dürfte.
	if not flying and _pit_forwards_pixel(pixel):
		return true
	# Gewettet wird, wo der Knopf zu sehen ist - auch aus
	# der Grube, ohne erst an den Tresen zu fahren; ein Klick neben die Knöpfe zoomt.
	var bets_focused := camera_rig.mode == CameraRig.Mode.SIDE_BETS
	if TableScreen.window_takes_pixel(table_screen.side_bet_window,
			_window_rect(table_screen.side_bet_window), pixel, is_click,
			bets_focused, flying):
		return true
	# Die THEKE verkauft nur an der eigenen Station (benannte Ausnahme): aus der Ferne
	# wird der Klick zum Zoom; Bewegungen laufen überall.
	var shop_focused := camera_rig.mode == CameraRig.Mode.SHOP
	if (not is_click or shop_focused) and TableScreen.window_takes_pixel(
			table_screen.secret_shop_window, _window_rect(table_screen.secret_shop_window),
			pixel, is_click, shop_focused, flying):
		return true
	# Die Werkbank mißt sich samt SCHÜRZE - Konsole und Regal-Buchten hängen unter
	# der Fensterkante und müssen Klicks bekommen. BEDIENT wird sie nur an der
	# EIGENEN Station: aus der
	# Ferne fällt der Klick durch und wird zum Zoom auf den Streifen; Bewegungen
	# laufen weiter, damit Knopf-Hover und Info-Schirm sauber bleiben.
	var workshop: WorkshopView = table_screen.workshop_window
	var workshop_focused := camera_rig.mode == CameraRig.Mode.WORKSHOP
	if workshop != null and is_instance_valid(workshop):
		# Nur ihre Bauteile - der leere Filz dazwischen gehört nicht dazu.
		for rect in workshop.hit_rects():
			if TableScreen.window_takes_pixel(workshop, rect, pixel, is_click,
					workshop_focused, flying):
				return not is_click or workshop_focused
	return TableScreen.window_takes_pixel(hub, _window_rect(hub), pixel, is_click,
		camera_rig.mode == CameraRig.Mode.HUB, flying)

## Rechteck eines Display-Fensters in Display-Pixeln (leer = kein Fenster).
func _window_rect(window: Control) -> Rect2:
	if window == null or not is_instance_valid(window):
		return Rect2()
	return Rect2(window.position, window.size)

## Die Bedienteile der Grube: liegt das Boss-Angebot auf dem Boden, gehören die Klicks
## ihm, der Rückblick nimmt Liste wie Schritt-Leiste, sonst sind es die Aktions-Knöpfe.
func _pit_forwards_pixel(pixel: Vector2) -> bool:
	if _boss_offer_open() and Rect2(boss_offer_view.position, boss_offer_view.size).has_point(pixel):
		return true
	if pit_bet_offer_view != null and pit_bet_offer_view.hit(pixel):
		return true
	if _undo_button_hit(pixel):
		return true
	if log_view != null and log_view.hit(pixel):
		return true
	return table_screen.pit_actions_hit(pixel)

## Doppelklick auf die Bank wechselt zwischen Weit- und Nahsicht. Auf Tasten, Lesern und beim
## Setzen eines Stempels passiert nichts: dort ist er nur ein schneller zweiter Klick.
func _try_workshop_close_zoom(event: InputEvent) -> bool:
	if camera_rig.mode != CameraRig.Mode.WORKSHOP or camera_rig.is_animating:
		return false
	var button := event as InputEventMouseButton
	if button == null or not button.pressed or not button.double_click \
			or button.button_index != MOUSE_BUTTON_LEFT:
		return false
	if not _workshop_close_zoom_allowed(button.position):
		return false
	if camera_rig.workshop_close:
		camera_rig.zoom_workshop_wide()
	else:
		camera_rig.zoom_workshop_close()
	return true

## Ob ein Doppelklick an diesem Bildschirmpunkt die Zoomstufe der Bank wechselt.
func _workshop_close_zoom_allowed(screen_pos: Vector2) -> bool:
	if table_screen == null or table_screen.press_bench == null or _deck_glass:
		return false
	var pixel := _screen_pixel(screen_pos)
	return pixel.x >= 0.0 and workshop_close_rect.has_point(pixel) \
		and table_screen.press_bench.takes_zoom(pixel)

## Spiegelung aus, wo gespiegelte Würfel ins Bild geistern: im Titel-HUD und in
## der Werkbank-Nahsicht (die Trays liegen dort knapp außerhalb des Rahmens und
## spiegelten sich quer über das Werkstattfenster).
func _sync_screen_reflection() -> void:
	if screen_reflection == null:
		return
	screen_reflection.set_enabled(camera_rig.mode != CameraRig.Mode.TITLE
		and not camera_rig.workshop_close)

## Klick auf eine Zoom-Zone (Layer 8): Kamera fährt heran. Der Grubenklick zoomt
## nur noch (kein Wurf mehr - dafür Energie-Hülle oder der "Würfeln"-Knopf).
func _try_zoom_click(screen_pos: Vector2) -> void:
	# Auf der Bank selbst fährt ein Klick nirgendwohin: er kann der erste eines Doppelklicks sein.
	if camera_rig.mode == CameraRig.Mode.WORKSHOP and workshop_close_rect.has_point(_screen_pixel(screen_pos)):
		return
	var target := _zone_mode_at(screen_pos)
	# An der WERKSTATT führt der Tisch-Klick zum VORRAT:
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
		and not camera_rig.workshop_close \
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
	elif collider == pool_tray_view.click_zone:
		station = CameraRig.Mode.POOL
	elif collider == combos_click_zone:
		station = CameraRig.Mode.COMBOS
	elif collider == charms_click_zone:
		station = CameraRig.Mode.CHARMS
	elif collider == hub_click_zone:
		station = CameraRig.Mode.HUB
	elif collider == side_bets_click_zone:
		station = CameraRig.Mode.SIDE_BETS
	elif collider == expansions_click_zone:
		station = RIG_STATION
	elif collider == workshop_click_zone:
		station = CameraRig.Mode.WORKSHOP
	elif collider == score_click_zone:
		station = CameraRig.Mode.SCORE
	elif collider == chips_click_zone:
		station = CameraRig.Mode.CHIPS
	elif collider == bank_click_zone:
		station = CameraRig.Mode.BANK
	elif collider == secret_shop_click_zone:
		station = CameraRig.Mode.SHOP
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
	if target == -1 or _shop_holds_camera():
		return
	camera_rig.zoom_to(target as CameraRig.Mode, CameraRig.ZOOM_DURATION,
		Tween.EASE_IN_OUT, again)

## Im Laden steht die Kamera an der Theke fest: hinaus führt nur FERTIG (Fahrten des Systems
## gehen an zoom_to direkt und kehren zurück).
func _shop_holds_camera() -> bool:
	return phase == Phase.SHOP and camera_rig != null and camera_rig.mode == CameraRig.Mode.SHOP

## Ein Rad-Schritt. Taub während einer Kamerafahrt (das ist zugleich die Sperre
## gegen nachlaufende Flicks). Gezoomt wird NUR aus der Übersicht: dort schaltet das Rad
## in die Freikamera und zoomt stufenlos. An
## jeder Station steht die Kamera fest, und das Rad rollt das Lager.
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
	if camera_rig.mode != CameraRig.Mode.OVERVIEW \
			or camera_rig.workshop_close:
		_wheel_station(event.position, up)
		return
	if not camera_rig.free_camera:
		if not camera_rig.begin_free():
			return
		last_screen_pixel = Vector2(-1, -1)  # Hover-Verlauf neu ansetzen
	camera_rig.free_zoom(1.0 if up else -1.0)

## Das Rad über dem Lager rollt seinen Schlitten um eine Spalte - nur an der Werkstatt. An
## der HUB-Station rollt es die Laufwerte unter dem Zeiger, an der JUKEBOX blättert es die Cover.
func _wheel_station(screen_pos: Vector2, up: bool) -> void:
	if camera_rig.mode == CameraRig.Mode.JUKEBOX and jukebox != null:
		jukebox.scroll(-1 if up else 1)
		return
	if camera_rig.mode == CameraRig.Mode.HUB:
		_wheel_hub(screen_pos, up)
		return
	if camera_rig.mode != CameraRig.Mode.WORKSHOP or _deck_glass:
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
	var bench := table_screen.press_bench
	if bench != null and bench.visible and bench.can_rotate():
		bench.rotate(-1 if up else 1)  # mit einem Stempel in der Hand dreht das Rad ihn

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
## nur die Trays herein. Sonst sperrt nur der Laden (_shop_holds_camera).
func _free_camera_allowed() -> bool:
	if camera_rig == null or log_open:
		return false
	# Der TITEL ist modal und die INSPEKTION auch; die Werkstatt-NAHSICHT nicht (die
	# Werkstatt-Kamera bewegt sich wie die Übersicht).
	if camera_rig.mode == CameraRig.Mode.TITLE or _shop_holds_camera():
		return false
	if _part_install_forced() or _install_seating or _pack_choice_modal():
		return false  # der Einbau hält die Kamera an den Chips, die Öffnung am Hub
	return part_drag_key == "" and tray_drag_index == -1 and block_drag_row == -1 and pit_drag_index == -1 \
		and charm_drag_index == -1 and not shell_drag_active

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
	_update_pit_hover(delta)
	_update_workshop_hover()
	_sync_vitrine_hover()
	_update_selection_glows()
	_sync_screen_action_buttons()
	_sync_shell_hold()
	_park_pool_shaft()  # das PIT ist Möbel: es steht beim nächsten Hinsehen wieder
	_sync_part_install()  # ein wartendes Modul holt die Kamera an die Chips
	_sync_pack_areas()  # die Öffnungs-Fläche unter dem Vorrat
	_sync_pack_choice()  # und ein geöffnetes Paket die Kamera an die Öffnungs-Fläche
	_sync_chip_dress()  # und die Fassung des Chip-Trays folgt seinen Schritten
	_sync_expansion_field()
	_sync_rig_choice()  # die Wahl nach dem Boss folgt dem Zeiger
	_sync_rig_marks()  # Ansage-Marken, ZURÜCK-Taste, Schulden-Schild, Tooltip des Felds
	_sync_pit_row()  # und die Würfelreihe weicht dem Blatt bzw. der Karte nach oben
	_sync_pit_keys(delta)
	_sync_pot()  # und der Topf unter dem Glas samt Anzeige und nächster Ware
	_sync_house_bank()  # und der Schirm der Bank nennt, was der Zeiger trifft
	_sync_jukebox()
	_sync_table_seam()
	_sync_bench_dice()  # die Würfel der Prägebank fliegen und klappen auf
	_sync_bench_stamps()  # und die Stempel liegen in der Hand, auf dem Brett oder im Dock
	_sync_store_stamps()  # und die übrigen auf ihren Plätzen im Lager
	_sync_part_hover()  # und der Steckplatz unter dem Zeiger erklärt sich
	_sync_deck_glass_hint()  # und die Hinweis-Zeile des Rasters, was der Zeiger trifft
	_sync_pool_die_effects()  # und die versenkten Würfel schweigen unter dem Raster
	_sync_pool_feeder()  # und der Ladestreifen zeigt, was jeder Sitz gerade ist
	if _combo_options_live and (phase != Phase.IDLE or not has_rolled_current_hand):
		_sync_combo_options()  # die Ansage der Chips schweigt, sobald keine Hand mehr zur Wahl liegt
	_sync_reroll_panel()  # und das Hand-Band nennt die Chance des Neuwurfs
	_sync_music()  # und die Musik-Schichten folgen der Phase
	_sync_pit_beckon(delta)  # und die Grube ruft, solange die Runde auf ihren ersten Wurf wartet

## Der LOCKRUF der Grube: vor dem ersten Wurf der Runde atmen ihre Wände grün und
## im leeren Boden steht WÜRFELN. Gefragt je Bild, linear geführt.
const PIT_BECKON_FADE := 2.5  # Anteil/s
var _pit_beckon_share := 0.0

func _pit_beckons() -> bool:
	return run != null and phase == Phase.IDLE and gameplay_ui_state_visible \
		and camera_rig.mode != CameraRig.Mode.TITLE \
		and next_draw_index == 0 and not has_rolled_current_hand \
		and _remaining_in_pool() > 0 and not log_open \
		and not _boss_waits()

## Liegt das Boss-Angebot, ruft das Schild der Grube zur Entscheidung statt zum Würfeln
## (die Wände atmen dann nicht). Liegt die Karte, gehört ihr der Boden.
const PIT_MOVE_TITLE := "BOSS WARTET"
const PIT_READY_TITLE := "BEREIT"

func _pit_awaits_move() -> bool:
	return _boss_waits() and phase == Phase.IDLE and gameplay_ui_state_visible \
		and camera_rig.mode != CameraRig.Mode.TITLE and not log_open \
		and not _boss_offer_open()

func _sync_pit_beckon(delta: float) -> void:
	var awaits_move := _pit_awaits_move()
	# Die Ansage ruft vor dem ersten Wurf mit eigenem Schild.
	var calling := not awaits_move and _call_open() and phase == Phase.IDLE and not has_rolled_current_hand \
		and not log_open and gameplay_ui_state_visible and camera_rig.mode != CameraRig.Mode.TITLE
	var target := 1.0 if _pit_beckons() or awaits_move or calling else 0.0
	_pit_beckon_share = move_toward(_pit_beckon_share, target, PIT_BECKON_FADE * delta)
	if _boss_offer_open() or _sheet_hides_pit() or _pit_bet_offer_open():
		_pit_beckon_share = 0.0  # das Schild verblaßt nicht über Karte oder Datenblatt
	var breath := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.001 * DicePit.BECKON_RATE)
	var sub := "" if is_pit_focused else "Klick auf die Grube"
	if calling:
		table_screen.set_pit_beckon(_pit_beckon_share, breath, CALL_SUB,
			MONO_TITLE if _mono_live() else CALL_TITLE, RigTable.CALL_COLOR, is_pit_focused)
		return
	if awaits_move:
		pass
	elif is_pit_focused:
		table_screen.set_pit_beckon(_pit_beckon_share, breath, "", PIT_READY_TITLE, CasinoStyle.GREEN, true)
		return
	if awaits_move:
		table_screen.set_pit_beckon(_pit_beckon_share, breath, sub, PIT_MOVE_TITLE, CasinoStyle.BOSS_COLOR, is_pit_focused)
		return
	table_screen.set_pit_beckon(_pit_beckon_share, breath, sub)

## Der ZEIGER an der Werkstatt-Station: er hebt den Stempel im Lager, stellt das Hover-Highlight der Serie (Karte <-> Netz-Zellen)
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
		workshop.sync_hover_at(Vector2(-1, -1))
		_write_press_bench_hint(Vector2(-1, -1), Vector2.ZERO, 0)
		if table_screen.press_bench != null and is_instance_valid(table_screen.press_bench):
			table_screen.press_bench.hover_block(-1)
			table_screen.press_bench.clear_link()
		return
	var mouse := get_viewport().get_mouse_position()
	var pixel := _screen_pixel(mouse)
	var bench := table_screen.press_bench
	if bench != null and is_instance_valid(bench):
		bench.hover_block(_pool_hover_block(pixel, mouse))
		bench.zoomed = camera_rig.workshop_close
	# Die Hand folgt dem Zeiger auch außerhalb der Bank, aber nicht aus dem Fenster hinaus.
	if bench != null and is_instance_valid(bench) and get_viewport().get_visible_rect().has_point(mouse):
		bench.hover_at(pixel)
	elif bench != null and is_instance_valid(bench):
		bench.clear_link()
	var hover_uid := workshop.store_hover_uid_at(pixel)
	_sync_pack_hover(hover_uid)
	workshop.sync_hover_at(pixel, hover_uid)
	_write_press_bench_hint(pixel, mouse, hover_uid)

## Der INFO-SCHIRM der Prägebank (je Bild): Stempel in der Hand bzw. unter dem Zeiger (Lager
## oder Bank), sonst eine Seite eines Bank-Würfels, sonst ein ganzer Würfel (Bank oder Vorrat),
## sonst der nächste Schritt.
func _write_press_bench_hint(pixel: Vector2, mouse: Vector2, hover_uid: int) -> void:
	var bench := table_screen.press_bench if table_screen != null else null
	if bench == null or not is_instance_valid(bench) or run == null:
		return
	var pack: Pack = run.pack_by_uid(hover_uid) if hover_uid != 0 else null
	var held := bench.held()
	if pack == null and not held.is_empty():
		pack = run.pack_by_uid(int(held["uid"]))
	if pack == null and pixel.x >= 0.0:
		var reader := bench.reader_at(pixel)
		if reader >= 0:
			pack = run.pack_by_uid(int(bench.reader_state(reader)["uid"]))
	if pack == null and pixel.x >= 0.0:
		var on := bench.laid_at(pixel)
		if int(on["index"]) >= 0:
			pack = run.pack_by_uid(int(bench.laid()[int(on["index"])]["uid"]))
	if pack != null:
		var info := WorkshopInfoView.pack_info(pack)
		info["body"] = Pack.stamp_line(pack)
		var workshop: WorkshopView = table_screen.workshop_window
		if hover_uid != 0 and workshop != null and is_instance_valid(workshop):
			var hit := workshop.store().hit_at(pixel)
			if int(hit.get("uid", 0)) == hover_uid:
				var cell_hint := StampStoreView.cell_hint_of(pack, int(hit["index"]))
				if cell_hint != "":
					info["body"] = cell_hint
		var reason := String(held.get("reason", "")) if not held.is_empty() else ""
		if reason == "":
			reason = bench.deny_reason()
		if reason != "":
			info["body"] = String(PressBenchView.ERROR_TEXTS.get(reason, reason))
		elif hover_uid != 0 and bench.readers_full():
			info["action"] = String(PressBenchView.ERROR_TEXTS["readers"])
		elif not held.is_empty() and hover_uid == 0:
			info["action"] = PressBenchView.STEP_PLACE
		bench.show_text_info(info)
		return
	if pixel.x >= 0.0:
		var shown := bench.shown_dice()
		var slot := bench.die_at(pixel)
		# Liegt eine Seelen-Karte für diese Bucht bereit, vergleicht der Schirm vorher und nachher.
		if slot >= 0 and shown[slot] != null:
			var swap := bench.soul_compare(slot)
			if String(swap.get("fresh", "")) != "":
				var after := (shown[slot] as DieDefinition).instantiate()
				after.essence_id = String(swap["fresh"])
				bench.show_soul_compare(shown[slot], after, String(swap.get("replaces", "")))
				return
		var hit := bench.cell_at(pixel)
		if not hit.is_empty() and shown[int(hit["bay"])] != null:
			bench.show_die_info(shown[int(hit["bay"])], int(hit["face"]))
			return
		if slot >= 0 and shown[slot] != null:
			bench.show_die_info(shown[slot])
			return
		var pool_die := _workshop_hover_die(pixel)
		if pool_die != null:
			bench.show_die_info(pool_die)
			return
		if bench.digits_rect().has_point(pixel):
			bench.show_digits_info()
			return
		if bench.discharge_available() and bench.discharge_rect().has_point(pixel):
			bench.show_discharge_info()
			return
		var plate := _pool_hover_block(pixel, mouse)
		if plate >= 0 and bool(bench.block_state(plate)["exists"]):
			bench.show_block_info(plate)
			return
		if bench.done_rect().has_point(pixel):
			bench.show_done_info()
			return
	var workshop_now: WorkshopView = table_screen.workshop_window
	bench.store_waiting = workshop_now.store_waiting() if workshop_now != null else 0
	bench.show_idle_info()

## Der überfahrene Vorrats-Würfel (null = keiner).
func _workshop_hover_die(pixel: Vector2) -> DieDefinition:
	if pixel.x >= 0.0 and not _deck_glass:
		var seat := _pool_tray_slot_at(get_viewport().get_mouse_position())
		if seat >= 0:
			return pool_tray_view.slot_defs[seat]
	return null

## Der Block des Vorrats unter dem Zeiger (Würfel oder Nummernschild, -1 = keiner): die Matrix zeigt ihn.
func _pool_hover_block(pixel: Vector2, mouse: Vector2) -> int:
	var die := _workshop_hover_die(pixel)
	if die != null:
		var seat := run.owned_pool.find(die)
		return run.block_of(seat) if seat >= 0 else -1
	if _deck_glass or pixel.x < 0.0:
		return -1
	var row := _label_row_at(mouse)
	return _block_of_row(row) if row >= 0 else -1

## Der Riegel unter dem Zeiger fährt aus seinem Maul (geschrieben in _sync_store_stamps).
func _sync_pack_hover(uid: int) -> void:
	_hovered_pack_uid = uid
	_store_hover_uid = uid

## Würfelnetz-Feld der Grube: zeigt den ruhenden Grubenwürfel unter der Maus
## (mit Gold-Rahmen auf der oben liegenden Seite).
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

## Hält die On-Screen-Buttons (Nehmen/Würfeln) jeden Frame im Takt des
## Spielzustands - unabhängig von den verstreuten Zustandswechseln.
func _sync_screen_action_buttons() -> void:
	if table_screen == null or table_screen.pit_actions_root == null:
		return
	# Das Angebot ist Gruben-Mobiliar: verlässt die Kamera die Grube, geht es mit
	# (der nächste Grubenzoom legt es wieder auf - _on_camera_mode_changed).
	if _boss_offer_open() and not (gameplay_ui_state_visible and is_pit_focused and _boss_waits()):
		boss_offer_view.close()
	_sync_pit_bet_offer()
	# Der Rückblick ist ebenso Gruben-Mobiliar: die Grube zu verlassen schließt
	# ihn samt Wiederherstellung des lebenden Tisches.
	if log_open and not (gameplay_ui_state_visible and is_pit_focused):
		_close_round_log()
	if log_open:
		# Im Erinnerungs-Modus gehört der Grubenboden der Chronik; nur das
		# Netz-Feld bleibt, es zeigt die Glieder der Vergangenheit.
		table_screen.pit_actions_root.visible = false
		table_screen.pit_info_bar.visible = true
		table_screen.clear_fumble_marks()
		return
	# Hier - nicht an den Setz-Stellen -, weil diese Funktion je Frame läuft und damit
	# auch zurücknimmt, was update_pit_score/_refresh_ui nebenher wieder einschalten.
	# Das Boss-Angebot braucht den ganzen Grubenboden: solange es liegt, weicht das Mobiliar.
	var choosing := _boss_offer_open() or _rig_choice_open()
	var show := gameplay_ui_state_visible and is_pit_focused and not choosing
	# Das Datenblatt des Felds nimmt den Boden unter der Würfelreihe, solange der Zeiger auf dem Feld liegt.
	var captions := show and not _sheet_hides_pit()
	table_screen.pit_actions_root.visible = captions
	# Das Netz-Feld steht nur, solange es einen Würfel zeigt - leer verstellte es die Grube.
	table_screen.pit_info_bar.visible = captions and table_screen.pit_net_shown()
	if choosing:
		table_screen.set_pit_die_info(null)
		table_screen.hide_pit_score()
	table_screen.set_pit_rule(_pit_rule_text + _rig_carry_note(), PIT_RULE_COLOR, captions)
	table_screen.set_pit_hand(_pit_hand_text(), captions)
	if pot_counter != null:
		pot_counter.set_hand(_pit_hand_text() if captions else "", PIT_HAND_INSET - _pit_well_half.y)
	if not show:
		table_screen.clear_fumble_marks()  # Nachglühen ist Gruben-Mobiliar
		return
	var interactable := phase == Phase.IDLE and has_rolled_current_hand
	var can_take := interactable and _hand_scores()
	table_screen.take_action_button.disabled = not can_take
	# Der erste Wurf braucht einen Block, ein Neuwurf einen ungehaltenen Würfel.
	var can_roll := phase == Phase.IDLE and not _boss_waits() \
		and (not _reroll_slots().is_empty() if has_rolled_current_hand else _remaining_in_pool() > 0)
	table_screen.roll_action_button.disabled = not can_roll
	_sync_pit_decision(can_take)
	# Der Rückblick öffnet nur zwischen zwei Händen - dann liegt nichts, was er
	# verstellen könnte.
	table_screen.log_action_button.visible = _log_can_open()

## Nehmen ist der ruhige Knopf; der Neuwurf trägt die Farbe seines Fumble-Risikos.
const PIT_TAKE_ACCENT := Color("dfe6ee")
const PIT_TAKE_DARK := Color("8d99a8")
const PIT_RULE_COLOR := Color("f6efdd")

const POT_AT_RISK_TEXT := " · Topf!"

## Was die Kombination selbst bringt: Grundwert × Mult wie am Chip (Module und Stufe, ohne Augen,
## Charms, Materialien und Expansions); 0 ohne Chip.
func _combo_chip_value(key: String) -> int:
	var cell: ComboCellView = combo_labels.get(key)
	return cell.points * cell.mult if cell != null else 0

## „Nehmen · 112“: der Wert der Kombination, nie die genaue Punktzahl der Hand. Ohne Namen, denn ab
## „Drilling“ ragte der Knopf über die Grube (gemessen, tools/godot_pit_decision_probe.gd).
func _take_text() -> String:
	var value := _combo_chip_value(_take_preview_key)
	if _take_preview_key == "" or value <= 0:
		return "Nehmen"
	return "Nehmen · %s" % BigNumber.short(value)

## Die Aufschriften der Entscheidung: was die Kombination bringt, was ein Neuwurf riskiert.
func _sync_pit_decision(can_take: bool) -> void:
	var take_text := _take_text() if can_take and _take_preview_score > 0 else "Nehmen"
	var roll_text := "Würfeln"
	var roll_accent := CasinoStyle.GREEN
	var roll_dark := CasinoStyle.GREEN_DARK
	if has_rolled_current_hand:
		roll_text = "Neuwurf (%d)" % _reroll_slots().size()
		roll_accent = CasinoStyle.BLUE
		roll_dark = CasinoStyle.BLUE_DARK
		if _reroll_odds != null and _reroll_odds.level() >= 0:
			var risk := _reroll_odds.risk()
			roll_accent = RerollPanelView.STEP_COLORS[_reroll_odds.level()]
			roll_dark = roll_accent.darkened(0.35)
			if risk > 0.0 and run.pot.total() > 0:
				roll_text += POT_AT_RISK_TEXT
	table_screen.set_pit_decision(take_text, PIT_TAKE_ACCENT, PIT_TAKE_DARK,
		roll_text, roll_accent, roll_dark)

## „HAND 2 / 5“: die laufende Hand gegen die Blöcke, die diese Runde spielen kann.
func _pit_hand_text() -> String:
	if run == null or round_block_sizes.is_empty():
		return ""
	# Der aussetzende Block zählt nicht mit.
	var played := next_block
	var out_block := 1 if run.sitting_out_block() >= 0 else 0
	if out_block > 0 and next_block + _blocks_left() == round_block_sizes.size():
		played -= 1
	var total := mini(round_block_sizes.size() - out_block, run.max_hands_this_round())
	# Der Wurf zählt den Block schon beim Abflug weiter, „gewürfelt“ steht erst bei der Landung.
	var thrown := has_rolled_current_hand or phase == Phase.SHELL_ANIMATING or phase == Phase.ROLLING
	var current := played if thrown else played + 1
	return "HAND %d / %d" % [clampi(current, 1, total), total]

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
	_sync_reroll_marks(want and not log_open, glow_side)

## Fährt der Zeiger über „Neuwurf“, leuchten die Würfel, die er werfen würde, in seiner Risikofarbe.
const REROLL_MARK_PULSE := 3.0
const REROLL_MARK_ALPHA := 0.42
const REROLL_MARK_BREATH := 0.12
var _reroll_marks := {}

func _sync_reroll_marks(want: bool, glow_side: float) -> void:
	var button := table_screen.roll_action_button
	# Gemessen am Zeiger selbst: is_hovered() hört kein Verlassen, wenn die Maus dabei die Anzeige verläßt.
	var hovering := want and has_rolled_current_hand and button != null \
		and button.is_visible_in_tree() and not button.disabled \
		and button.get_global_rect().has_point(_screen_pixel(get_viewport().get_mouse_position()))
	var slots: Array[int] = []
	if hovering:
		slots = _reroll_slots()
	var color := CasinoStyle.BLUE
	if _reroll_odds != null and _reroll_odds.level() >= 0:
		color = RerollPanelView.STEP_COLORS[_reroll_odds.level()]
	var pulse := REROLL_MARK_ALPHA + REROLL_MARK_BREATH * sin(Time.get_ticks_msec() * 0.001 * REROLL_MARK_PULSE)
	for i: int in _reroll_marks.keys():
		if not slots.has(i):
			_reroll_marks[i].queue_free()
			_reroll_marks.erase(i)
	for i in slots:
		var center := table_screen.world_to_pixel(dice.bodies[i].global_position)
		if not _reroll_marks.has(i):
			_reroll_marks[i] = table_screen.spawn_glow(center, glow_side, pulse, color)
		var g: Control = _reroll_marks[i]
		g.position = center - g.size / 2.0
		g.modulate.a = pulse
		TableScreen.set_glow_color(g, color)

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
	var lim_x := DicePit.PLAY_HALF_X - DiceShell.SHAKE_MARGIN
	var lim_z := DicePit.PLAY_HALF_Z - DiceShell.SHAKE_MARGIN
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
## Die Werkbank bleibt offen bis zum ersten Wurf der Runde - erst dann sind die Würfel im Spiel.
func _dice_editing_locked(_def: DieDefinition = null) -> bool:
	return round_committed and phase != Phase.SHOP

## Zieht die Sperre der Werkbank nach (Boss-Entscheidung/erster Wurf).
func _sync_editing_lock() -> void:
	if table_screen != null and table_screen.workshop_window != null:
		table_screen.workshop_window.editing_locked = _dice_editing_locked()
	if table_screen != null and table_screen.press_bench != null:
		table_screen.press_bench.choice_locked = _dice_editing_locked()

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
		{DiceScoring.CTX_ESSENCES: _slot_essences()})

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

## Essenz-Glieder je Wurf-Slot (Röntgenlicht) - sie feuern JE Würfel-Trigger;
## über die Antritte rollt die Wertung sie selbst weiter.
func _essence_links() -> Dictionary:
	var links := {}
	for i in dice.count():
		var face: int = dice.face_indices[i]
		var def: DieDefinition = dice.slot_defs[i]
		if face < 0 or def == null:
			continue
		var chain: Array[int] = EssenceEffects.carried_link_faces(def, face)
		if chain.is_empty():
			continue
		var entries: Array[Dictionary] = []
		for link_face in chain:
			entries.append({
				"face": link_face,
				"value": def.faces[link_face],
				"material": def.materials[link_face] if link_face < def.materials.size() else "",
				"level": MaterialEffects.face_level(def, link_face),
			})
		links[i] = entries
	return links

## Material-Infos je Wurf-Slot: die Stufe des Materials der OBEREN Seite.
func _material_levels() -> Dictionary:
	var levels := {}
	for i in dice.count():
		var def: DieDefinition = dice.slot_defs[i]
		if def == null:
			continue
		levels[i] = {"level": MaterialEffects.face_level(def, dice.face_indices[i])}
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
		DiceScoring.CTX_COMBO_GROWTH: run.scoring_combo_growth(),
		DiceScoring.CTX_THROTTLED: run.throttled_combos,  # Klausel-/Boss-Drossel
		DiceScoring.CTX_SHUNTED: ComboPartEffects.shunted_keys(run.scoring_parts(), run.throttled_combos, run.energy),
		DiceScoring.CTX_PARITY: run.parity_filter(),  # Schieflage/Gleichgewicht
		DiceScoring.CTX_ESSENCE_LINKS: _essence_links(),  # Röntgenlicht
		DiceScoring.CTX_MATERIAL_LEVELS: _material_levels(),  # Stufen der Seiten
		DiceScoring.CTX_ESSENCES: _slot_essences(),  # Seele je Würfel
		DiceScoring.CTX_EQUAL_FACES: RoundEngine.equal_face_values(dice.slot_defs, dice.count()),  # Gleichschliff
		DiceScoring.CTX_BOSS: run.is_boss_round(),
		DiceScoring.CTX_PHOSPHOR_STORE: _phosphor_stores(),  # Speicherlicht
		DiceScoring.CTX_PHOSPHOR_MULT: _phosphor_mults(),  # Speicherlicht + Leuchtstoffröhre
		# Was die bisherigen Hände der Runde gebracht haben - Dunkelkammer und
		# Gewitterfront lesen es, alle anderen fangen bei null an.
		DiceScoring.CTX_ROUND_TRIGGERS: run.round_trigger_count,
		DiceScoring.CTX_ROUND_CRITS: run.round_crit_count,
		# Lauf- und Rundenzustand der dritten Welle - alle hand-weit, also ohne Umschlüsselung.
		DiceScoring.CTX_ENERGY: run.energy,
		DiceScoring.CTX_ROUND: run.round_number,
		DiceScoring.CTX_CHARM_SLOTS: run.charm_capacity(),
		DiceScoring.CTX_HANDS_TAKEN: hands_taken_this_round,
		DiceScoring.CTX_FUMBLES: run.round_fumbles,
		DiceScoring.CTX_ASH_FUMBLES: run.ash_fumbles,
		DiceScoring.CTX_DISCARD_SOULS: RoundEngine.discard_souls(discarded_this_round),
		DiceScoring.CTX_DISCARD_VALUES: _discard_values(),
		DiceScoring.CTX_POOL_MATERIALS: run.pool_material_faces(),  # Inventur
	}.merged(run.rig_score_ctx())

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
	# Material-Stufen hängen ebenso am Slot - ohne Umschlüsselung wertet jede
	# Auswahl-Vorschau die Stufen der falschen Würfel.
	var mapped_levels := {}
	var levels: Dictionary = ctx.get(DiceScoring.CTX_MATERIAL_LEVELS, {})
	for s in levels:
		if to_filtered.has(s):
			mapped_levels[to_filtered[s]] = levels[s]
	ctx[DiceScoring.CTX_MATERIAL_LEVELS] = mapped_levels
	# Essenzen und der Phosphor-Speicher hängen ebenso am Slot.
	for essence_key in [DiceScoring.CTX_ESSENCES,
			DiceScoring.CTX_PHOSPHOR_STORE, DiceScoring.CTX_PHOSPHOR_MULT,
			DiceScoring.CTX_EQUAL_FACES]:
		var mapped := {}
		var source: Dictionary = ctx.get(essence_key, {})
		for slot in source:
			if to_filtered.has(slot):
				mapped[to_filtered[slot]] = source[slot]
		ctx[essence_key] = mapped
	var shown := _shown_pit_values()
	var pit: Array[int] = []
	for s in _visible_pit_slots():
		pit.append(shown[s])
	ctx[DiceScoring.CTX_PIT_VALUES] = pit
	return ctx

## Bodensatz: die Hand aus dem LETZTEN Block der Runde.
func _late_slots() -> Array:
	var late: Array = []
	if _remaining_in_pool() <= 0:
		for i in active_kinds.size():
			late.append(i)
	return late

func _remaining_in_pool() -> int:
	var left := 0
	for d in range(next_draw_index, round_pool_kinds.size()):
		if not _sits_out(round_pool_kinds[d]):
			left += 1
	return left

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

## Legt die ganze liegende Grube ab - je Würfel mit der Seite, die oben lag - und schickt sie heim.
func _discard_pit() -> void:
	for i in active_kinds.size():
		_discard_kind(active_kinds[i], dice.face_indices[i] if i < dice.face_indices.size() else -1)
	_send_pit_home()

## Die liegenden Würfel verlassen die Grube im selben Bild und fliegen an ihre Sitze (ein Würfel
## wird nie zweimal gezeigt).
func _send_pit_home() -> void:
	var defs: Array[DieDefinition] = []
	var from: Array = []
	for i in active_kinds.size():
		defs.append(active_kinds[i])
		if i < dice.count() and dice.roots[i].visible:
			from.append(dice.bodies[i].global_transform)
			dice.roots[i].visible = false
		else:
			from.append(null)
	_fly_dice_home(defs, from)

## Die liegenden Würfel, die ein Neuwurf wieder wirft: alles Ungehaltene.
func _reroll_slots() -> Array[int]:
	var slots: Array[int] = []
	for i in dice.count():
		if dice.roots[i].visible and not dice.selected[i]:
			slots.append(i)
	return slots

## Das Pool-Tray zeigt den ungezogenen Pool-Rest.
func _refresh_deck_trays() -> void:
	if not deck_shift_ghosts.is_empty():
		return  # Aufrück-Animation ruft am Ende selbst _refresh_deck_trays
	if _pool_seated_standing():
		var seats := _tray_holes(_pool_tray_source())
		pool_tray_view.ensure_capacity(seats.size())  # Lücken belegen ihren Platz mit
		pool_tray_view.fill(seats)
		return
	# Geparkt trägt das Tray den SITZ-PLAN: Platz i IST Stapel-Eintrag i, was draußen ist, ist Lücke.
	pool_tray_view.ensure_capacity(maxi(_round_seat_count, 1))
	pool_tray_view.fill(_carrier_seats())

## Die Belegung des Pool-Trays MIT allen Würfeln - auch denen, deren Körper
## gerade woanders steht. Im Laden ist die Runde vorbei und der ganze Vorrat
## liegt da, sonst der noch ungezogene Rest.
func _pool_tray_source() -> Array[DieDefinition]:
	if run == null:
		return [] as Array[DieDefinition]
	if phase == Phase.SHOP:
		return run.owned_pool
	return round_pool_kinds.slice(next_draw_index, round_pool_kinds.size())

## Zeigt ein Bank-Tray den Körper dieses Würfels? REINE Anzeige: gezogen, geworfen und
## gewertet wird er wie jeder andere.
func _tray_shows(def: DieDefinition) -> bool:

	# Ein Würfel der PRÄGEBANK liegt aufgeklappt in seiner Bucht oder fliegt.
	if def != null and _bench_holds(def):
		return false
	return DiceTrayView.seat_shows(def, false)

## Dieselbe Liste mit LÜCKEN statt Auslassungen: der Platz eines abwesenden
## Würfels bleibt leer, alle anderen behalten ihren Sitz. Nur so bleibt Platz i
## derselbe Würfel wie vorher - das Pool-Tray ist eine Ordnung, keine Aufreihung.
func _tray_holes(defs: Array[DieDefinition]) -> Array[DieDefinition]:
	var seats: Array[DieDefinition] = []
	for def in defs:
		seats.append(def if _tray_shows(def) else null)
	return seats

## Shop-Eröffnung: der ganze Bestand ruht sichtbar im Pool-Tray.
func _return_dice_to_pool_tray() -> void:
	if not _pool_seated_standing():
		return  # der Vorrat fährt gerade erst herauf (siehe _play_tray_return)
	pool_tray_view.ensure_capacity(run.owned_pool.size())
	pool_tray_view.fill(_tray_holes(_pool_tray_source()))

## Legt die Blöcke der Runde fest: je Pool-Block seine spielbaren Würfel.
func _load_round_blocks() -> void:
	round_pool_kinds = [] as Array[DieDefinition]
	round_block_sizes = []
	next_block = 0
	# Der aussetzende Block (Überspannung) bleibt auf seinem Sitz; gezogen wird an ihm vorbei.
	for block: Array in run.round_blocks(true):
		round_block_sizes.append(block.size())
		for die: DieDefinition in block:
			round_pool_kinds.append(die)
	_round_seat_count = round_pool_kinds.size()

## Der Stapel-Eintrag, den der nächste erste Wurf zieht: am aussetzenden Block vorbei.
## {draw, block}; draw = Stapel-Index, block = Index in round_block_sizes.
func _next_live_draw() -> Dictionary:
	var draw := next_draw_index
	var block := next_block
	while block < round_block_sizes.size() and draw < round_pool_kinds.size() \
			and _sits_out(round_pool_kinds[draw]):
		draw += round_block_sizes[block]
		block += 1
	return {"draw": draw, "block": block}

## Vor dem ersten Wurf einer Hand: der aussetzende Block wird übersprungen.
func _skip_sitting_out() -> void:
	var live := _next_live_draw()
	next_draw_index = int(live["draw"])
	next_block = int(live["block"])

## Blöcke, die diese Runde noch spielen können (ohne den aussetzenden).
func _blocks_left() -> int:
	var left := 0
	var draw := next_draw_index
	for b in range(next_block, round_block_sizes.size()):
		if draw < round_pool_kinds.size() and not _sits_out(round_pool_kinds[draw]):
			left += 1
		draw += round_block_sizes[b]
	return left

## Ein gespielter Block kehrt als eigene Hand ans Stapel-Ende zurück (Phönix, Bumerang).
func _append_block(defs: Array[DieDefinition]) -> void:
	if defs.is_empty():
		return
	round_pool_kinds.append_array(defs)
	round_block_sizes.append(defs.size())

## Der Sitz des Deck-Eintrags im Pool-Tray: geparkt IST Platz i Eintrag i, stehend
## zeigt das Tray nur den ungezogenen Rest.
func _deck_seat_position(deck_index: int) -> Vector3:
	var seat := _seat_of(deck_index) if not _pool_seated_standing() else deck_index - next_draw_index
	return pool_tray_view.slot_global_position(seat)

## Freier, nicht-kollidierender Würfel für die Gleit-Animationen.
func _spawn_deck_ghost(def: DieDefinition) -> Node3D:
	var ghost := FloatingDie.build_ghost(def)
	add_child(ghost)
	ScreenReflection.mark_reflective(ghost)  # gleitet über das Glas -> spiegelt sich
	return ghost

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


func _cancel_deck_shift() -> void:
	if deck_shift_tween:
		deck_shift_tween.kill()
		deck_shift_tween = null
	for ghost in deck_shift_ghosts:
		ghost.queue_free()
	deck_shift_ghosts.clear()

## Der Wurf wartet auf die Ansage: das Schild der Grube ruft schon, die Chips nehmen den Klick.
func _open_rig_call() -> void:
	_sfx(&"ui_denied")
	if not is_pit_focused and camera_rig.mode != CameraRig.Mode.COMBOS:
		camera_rig.zoom_to(CameraRig.Mode.PIT)

func _on_throw_button_pressed() -> void:
	if phase != Phase.IDLE or _boss_waits():
		return
	# Der erste Wurf braucht einen Block, ein Neuwurf einen ungehaltenen Würfel.
	var reroll_slots := _reroll_slots() if has_rolled_current_hand else ([] as Array[int])
	if has_rolled_current_hand and reroll_slots.is_empty():
		return
	if not has_rolled_current_hand and _remaining_in_pool() <= 0:
		return
	# Prognose und Monochrom: ohne Ansage fällt der erste Wurf nicht.
	if not has_rolled_current_hand and not _call_complete():
		_open_rig_call()
		return
	# Ohne Boss-Angebot zurrt der erste Wurf die Runde fest.
	_commit_round()
	# Eine laufende Aufreihung beenden - der neue Wurf übernimmt die Würfel.
	_cancel_lineup()
	_close_side_bet_betting()  # der erste Wurf schließt die Wettannahme
	if not has_rolled_current_hand:
		_skip_sitting_out()

	# Was in die Energie-Hülle fliegt: beim ersten Wurf der Block von seinen
	# Pool-Sitzen, beim Neuwurf dieselben Würfel von ihrem Liegeplatz.
	var fly_positions: Array[Vector3] = []
	var fly_defs: Array[DieDefinition] = []
	if has_rolled_current_hand:
		for i in reroll_slots:
			fly_positions.append(dice.bodies[i].global_position)
			fly_defs.append(active_kinds[i])
			dice.roots[i].visible = false
	else:
		for i in round_block_sizes[next_block]:
			fly_positions.append(_deck_seat_position(next_draw_index + i))
			fly_defs.append(round_pool_kinds[next_draw_index + i])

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

	last_throw_was_reroll = has_rolled_current_hand
	# Jeder Wurf setzt die Ansage zurück - die neue Lage legt der Spieler selbst;
	# der Fumble-Vergleich bekommt vorher noch die ALTE Ansage geschnappt.
	var declared_before := player_order.duplicate()
	_throw_order_before = declared_before.duplicate()
	_throw_faces_before = dice.face_indices.duplicate()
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
		pre_reroll_essence_links = _essence_links()
		pre_reroll_levels = _material_levels()
		pre_reroll_phosphor = _phosphor_stores()
		pre_reroll_phosphor_mult = _phosphor_mults()
		pre_reroll_order = declared_before
		pre_reroll_faces = dice.face_indices.duplicate()
		pre_reroll_selected = dice.selected.duplicate()
		pre_reroll_poses.clear()
		for body in dice.bodies:
			pre_reroll_poses.append(body.global_transform)
		thrown_indices = reroll_slots.duplicate()
		# Effektkatalog-Zähler: Pendel, Anker, Roter Knopf.
		rerolls_this_hand += 1
		pendulum_acc += 2 * thrown_indices.size()  # Pendel schwingt hoch (überlebt Runden)
		if thrown_indices.size() == active_kinds.size():
			full_reroll_stacks += 1
		_update_charm_badges()
	last_thrown_slots = thrown_indices.duplicate()
	# Die gezogenen Sitze sind ab jetzt leer - ihre Würfel fliegen als Geister.
	if not last_throw_was_reroll:
		_cancel_deck_shift()
		_dice_home_hard()  # ein Würfel ist nie zugleich daheim-fliegend und im Wurf
		_refresh_deck_trays()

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
	var lim_x := DicePit.PLAY_HALF_X - 2.0
	var lim_z := DicePit.PLAY_HALF_Z - 2.0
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
		var target := Vector3(_pit_row_x(), rest_y,
			DicePit.PIT_CENTER.z - span * 0.5 + SCORE_ROW_SPACING * float(k))
		lineup_tween.tween_property(body, "global_transform",
			Transform3D(_readable_upright_basis(body.global_basis), target), LINEUP_DURATION)

## Die Würfelreihe weicht an den oberen Grubenrand, solange Datenblatt, Wahl nach dem Boss oder
## Topf-Karte den Boden brauchen (PitRow).
var pit_row := PitRow.new()

func _pit_row_x() -> float:
	return pit_row.row_x()

func _pit_row_floor_wanted() -> bool:
	return _sheet_hides_pit() or _rig_choice_open()

## Wurf und Zählung führen die Würfel selbst; nur in Ruhe darf die Reihe wandern.
func _pit_row_shiftable() -> bool:
	return phase != Phase.SHELL_ANIMATING and phase != Phase.ROLLING and phase != Phase.SCORING and not log_open

func _sync_pit_row() -> void:
	if dice != null and _pit_row_shiftable():
		_seat_pit_row(_pit_row_floor_wanted())

func _seat_pit_row(raised: bool, hard := false) -> void:
	if raised == pit_row.raised and not hard:
		return
	# Die Aufreihung endet zuerst, sonst schriebe sie die alte Lage nach.
	if lineup_tween != null and lineup_tween.is_valid() and lineup_tween.is_running():
		lineup_tween.custom_step(60.0)
	var lying: Array = []
	for i in dice.count():
		if dice.roots[i].visible:
			lying.append(dice.bodies[i])
	pit_row.seat(raised, lying, self, hard)

## Harter Weg (Laufwechsel, neue Hand): die Reihe steht wieder in der Mitte.
func _pit_row_hard() -> void:
	if dice != null:
		_seat_pit_row(false, true)

func _skip_pit_row(event: InputEvent) -> void:
	var button := event as InputEventMouseButton
	if button != null and button.pressed and button.button_index == MOUSE_BUTTON_LEFT:
		pit_row.finish()

## Unterkante der Würfelreihe in Display-Pixeln (oben bzw. in der Mitte), samt Fuge.
func _pit_row_low_px(raised: bool) -> float:
	var die_half := DiceTrayView.DIE_SCALE * DieBuilder.HALF_EXTENT
	var x := PitRow.x_of(raised) - die_half * SHEET_DICE_CLEAR
	return table_screen.world_to_pixel(Vector3(x, 0.0, DicePit.PIT_CENTER.z)).y

## Der Grubenboden für eine Karte: liegen Würfel, beginnt er unter der Reihe am oberen Rand.
func _pit_card_rect(inset: float) -> Rect2:
	var pit := _pit_screen_rect()
	var rect := Rect2(pit.position + Vector2(inset, inset), pit.size - Vector2(inset, inset) * 2.0)
	if _pit_dice_lie():
		var top := maxf(rect.position.y, _pit_row_low_px(true))
		rect = Rect2(rect.position.x, top, rect.size.x, rect.end.y - top)
	return rect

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
	_note_rig_throw()

	# Farkle-Prüfung: nur ein echtes Neu-Würfeln kann farkeln. Die alte Seite
	# rechnet mit IHREN Essenz-Gliedern (vor dem Neuwurf), wie mit den
	# alten Materialien.
	var old_ctx := _score_ctx()
	old_ctx[DiceScoring.CTX_ESSENCE_LINKS] = pre_reroll_essence_links
	old_ctx[DiceScoring.CTX_MATERIAL_LEVELS] = pre_reroll_levels
	old_ctx[DiceScoring.CTX_ESSENCES] = pre_reroll_essences
	old_ctx[DiceScoring.CTX_PHOSPHOR_STORE] = pre_reroll_phosphor
	old_ctx[DiceScoring.CTX_PHOSPHOR_MULT] = pre_reroll_phosphor_mult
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

## Was die Expansions am Nehmen gebucht haben (Geld, Wachstum, Installer-Quarz); Welle 3 zeigt es.
func _note_rig_take(rig_take: Dictionary) -> void:
	if not (rig_take.get("growth", {}) as Dictionary).is_empty() or not (rig_take.get("installs", []) as Array).is_empty():
		dice.refresh_faces()
	for slot in rig_take.get("growth", {}):
		if int(slot) < dice.count() and dice.roots[int(slot)].visible:
			table_screen.spawn_gain_number(_die_px_for(int(slot)), "+%d" % int(rig_take["growth"][slot]),
				TableScreen.TRAIL_BASE_COLOR, 1.0, true)
	if int(rig_take.get("money", 0)) > 0:
		_rig_flash(Expansion.PROGNOSE if run.rig.has(Expansion.PROGNOSE) else Expansion.RECURSION)
	_play_shader_growth(rig_take.get("shader", {}))

## Der Wurf ist gelandet, VOR der Fumble-Prüfung: die Expansions buchen ihn (Hot-Swap), danach
## gelten die Augen wieder aus den Defs, denn eine gehaltene Seite kann gewachsen sein.
func _note_rig_throw() -> void:
	var thrown := last_thrown_slots.duplicate()
	var kept: Array[int] = []
	for i in dice.count():
		if dice.roots[i].visible and dice.face_indices[i] >= 0 and not thrown.has(i):
			kept.append(i)
	var first := not last_throw_was_reroll
	var result := run.note_throw({"defs": dice.slot_defs, "faces_before": _throw_faces_before, "faces": dice.face_indices,
		"thrown": thrown, "kept": kept, "first_throw": first,
		"anchored": not first and CharmEffects.anchor_saves(run.charm_ids(), rerolls_this_hand),
		"order": _throw_order_before})
	_reread_pit_values()
	_play_rig_throw(result)

func _reread_pit_values() -> void:
	for i in dice.count():
		var face := dice.face_indices[i]
		if dice.roots[i].visible and face >= 0 and dice.slot_defs[i] != null:
			dice.values[i] = dice.slot_defs[i].faces[face]
	dice.refresh_faces()

## Undo und Rollback: Werte, Seiten, Wahl und Ansage wie VOR dem Neuwurf; die Würfel gleiten zurück.
func _restore_before_reroll() -> void:
	_cancel_lineup()
	for i in mini(dice.count(), pre_reroll_faces.size()):
		dice.face_indices[i] = pre_reroll_faces[i]
		dice.selected[i] = pre_reroll_selected[i] if i < pre_reroll_selected.size() else false
	player_order = pre_reroll_order.duplicate()
	_reread_pit_values()
	if not pre_reroll_poses.is_empty():
		lineup_tween = create_tween()
		lineup_tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT).set_parallel(true)
		for i in mini(dice.count(), pre_reroll_poses.size()):
			if not dice.roots[i].visible:
				continue
			var body := dice.bodies[i]
			body.freeze = true
			var pose: Transform3D = pre_reroll_poses[i]
			pose.origin.x = _pit_row_x()
			lineup_tween.tween_property(body, "global_transform", pose, RESTORE_GLIDE_TIME)
	has_rolled_current_hand = true
	last_throw_was_reroll = false
	_log_record_throw()
	_refresh_deck_trays()
	_refresh_ui()

const RESTORE_GLIDE_TIME := 0.45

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

## Fumble: der ganze Block geht ohne Punkte in die Ablage, GameRun.resolve_failed_reroll bucht alles
## Übrige (Punkte, Gems, Beute, Zähler, Charms) - wie RoundEngine._on_farkle. Der Flickenteppich
## rettet die Hand, die Phönixfeder schickt den Block ans Stapel-Ende.
func _on_farkle() -> void:
	var ids := run.charm_ids()

	# Flickenteppich: einmal je Hand bleibt der höchste Würfel gehalten liegen,
	# und die Hand läuft mit ihm weiter.
	if CharmEffects.farkle_keeps_high_die(ids) and not patchwork_used_this_hand:
		patchwork_used_this_hand = true
		_keep_highest_die_and_continue(ids)
		return

	# Undo und Rollback der Expansions retten die Hand; sonst ist der Fumble schon gebucht.
	var thrown_eyes := 0
	for i in last_thrown_slots:
		thrown_eyes += dice.values[i]
	var booking := run.resolve_failed_reroll(_volcanic_in_pit(),
		{"dice": active_kinds, "faces": dice.face_indices, "thrown_eyes": thrown_eyes})
	if String(booking["kind"]) != "fumble":
		_restore_before_reroll()
		if bool(booking["fork"]):
			_append_block(active_kinds)
		hand_note = ("Rollback" if booking["kind"] == "rollback" else "Undo") \
			+ ": Der Neuwurf ist zurückgenommen."
		_play_rig_rescue(booking)
		_refresh_ui()
		return

	hand_note = ""
	# Der Fumble geht in die Chronik, solange die Würfel noch liegen.
	_log_record_farkle()
	_sfx(&"round_fumble")
	if table_screen != null:
		table_screen.pit_fumble()
	round_farkled = true
	_refresh_side_bet_panel()

	# Die Strafgebühr wählt GameRun; die Diskette muß heraus, bevor der Charm fällt.
	var disk: CharmDiskView = null
	var lost := int(booking["charm_loss"])
	if lost >= 0:
		var lost_name := run.owned_charms[lost].display_name
		disk = charm_row.release_disk(lost) if charm_row != null else null
		run.destroy_charm(lost)
		hand_note = "Strafgebühr: %s ist zerstört." % lost_name
	if disk != null:
		_eject_charm_disk(disk)
	if int(booking["energy"]) > 0:
		_flash_charm_and_pad(ids.find(Charm.CONSOLATION_PRIZE))
		_play_pit_energy_volley(int(booking["energy"]))
	if int(booking["money"]) > 0:
		_flash_charm_and_pad(ids.find(Charm.SHARD_COURT))
	if bool(booking["point_free"]):
		_flash_charm_and_pad(ids.find(Charm.CHIMNEY_SWEEP))
		hand_note = "Schornsteinfeger: Fumble ohne Punktverlust – die Gems halbieren sich."
	elif CharmEffects.farkle_doubles_points(ids) and float(booking["lost_points"]) == 0.0 and hand_total > 0.0:
		_flash_charm_and_pad(ids.find(Charm.GRANDFATHER_CLOCK))
		hand_note = "Standuhr: Fumble – die Rundenpunkte verdoppeln sich!"
	# Beim Fumble fliegen die Würfel zu schnell weg, um sie zu lesen: an ihrer Stelle bleibt
	# der Umriss samt Augenzahl stehen. Vor dem Verwerfen.
	if table_screen != null:
		_show_fumble_marks()
	momentum_streak = 0
	_update_charm_badges()
	first_hand_after_farkle = true
	# Die Punkte FALLEN sichtbar, die verlorenen Gems fallen durch den Abfluß.
	if float(booking["lost_points"]) > 0.0 and table_screen != null:
		table_screen.flash_goal_loss()
	_animate_points_to(hand_total)
	_play_pot_fumble(booking)

	# Phönixfeder: beim ERSTEN Fumble der Runde kehrt der Block als weitere Hand
	# ans Stapel-Ende zurück (die Hand bleibt trotzdem verloren).
	if CharmEffects.has_phoenix(ids) and not phoenix_used_this_round:
		phoenix_used_this_round = true
		_append_block(active_kinds)
		hand_note = "Phönixfeder: Fumble – der Block kehrt ans Ende des Vorrats zurück."
		_send_pit_home()
	else:
		_discard_pit()

	_log_finish_entry()

	if _round_should_end():
		_on_round_complete()
	else:
		# Überlebter Farkle: Kristallkugel zahlt.
		var income := CharmEffects.farkle_survival_income(ids)
		if income > 0:
			run.add_money(income)
		_start_new_hand()
		_auto_throw_next_hand()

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
	# Threading und Rekursion würfeln EINMAL; der Plan reist durch alle Läufe dieses Zugs.
	var rig_plan := run.roll_hand_chance(String(hand["key"]), sel_values, sel_materials, sel_ctx)
	if not rig_plan.is_empty():
		sel_ctx[DiceScoring.CTX_RIG_PLAN] = rig_plan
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
		int(sel_shape["echo_slot"]), DiceScoring.counted_essences(sel_ctx, sel_order, ids), sel_order,
		run.is_boss_round(), hands_taken_this_round,
		sel_participating,
		run.chain_chip(String(hand["key"])), breakdown.get("rig", {})))
	RoundEngine.remap_breakdown_to_slots(breakdown, slots)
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
	var old_total := hand_total
	var new_total: float = hand_total + float(breakdown["total"])
	# Steuerwetten hängen an der HAND und fallen an, wenn sie gebankt wird - vor dem Zählen.
	_tax_side_bets(slots.size())  # bucht wie eh und läßt je Zahlung einen Chip auflaufen
	await _play_take_animation(breakdown, new_total)
	if phase != Phase.SCORING:
		return  # Reset während der Animation - nichts mehr anwenden
	hand_total = new_total
	# Jede genommene Hand zahlt Gems in den Topf; sie fallen nach dem Einlauf der Hand.
	_suppress_money_light = true
	run.pay_overcharge(old_total, new_total)
	_play_pot_deposits([run.pay_hand_gems(float(breakdown["total"]))] as Array[Dictionary])
	_suppress_money_light = false
	_play_high_flyer_payouts(run.last_flyer_payouts)

	round_best_hand_score = maxf(round_best_hand_score, float(breakdown["total"]))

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
	_note_hand_for_side_bets(String(hand["key"]), float(breakdown["total"]), slots.size(), combination.size(),
		CharmEffects.transform_values(sel_values, ids), sel_scored)
	# Echo-Kammer: Kopf der Zählreihe, in Auswahl-Indizes bestimmt, dann auf den
	# echten Slot zurück.
	var echo_sel: int = sel_shape["echo_slot"]
	var echo_slot := slots[echo_sel] if echo_sel >= 0 else -1
	var take_order := DiceScoring.trigger_order(participating, _shown_pit_values(), player_order, combination)
	var report := MaterialEffects.apply_take_effects(active_kinds, dice.face_indices, materials, participating,
		ids, echo_slot, EssenceEffects.effective_sets(_slot_essences(), take_order,
			EssenceEffects.borrows_whole_hand(ids)), take_order,
		run.is_boss_round(), _visible_pit_slots(),
		hands_taken_this_round - 1, run.round_bare_dice, discarded_this_round, combination,
		0, take_parts, breakdown.get("rig", {}))
	# Trinkgeldglas: nur die Bilanz - die Zeremonie hat jedes Paket längst an
	# seinem Krit losgeschickt, gebucht wird bei Ankunft.
	report.tip_money = ScoreBreakdown.tip_money_total(breakdown)
	# Der Neonmarker-Zähler gehört dem Zug, nicht der Vorschau.
	run.note_bare_dice(report.bare_dice)
	# Phosphoreszenz: der Anteil dieses Zuges wächst in den Speicher hinein - er
	# wird nie geleert. GameRun bucht, die Wertung bleibt pur. Dieselbe Stelle
	# schreibt die Hand-Zähler der Runde fort (Dunkelkammer, Gewitterfront).
	run.note_phosphor_stores(active_kinds, breakdown)
	run.note_hand_counters(breakdown)
	# Lasurpinsel: läuft die Firnis-Schicht auf einer Stufe-III-Seite ins Leere,
	# fällt stattdessen eine Material-Kopie in den Vorrat.
	run.apply_glaze_brush(active_kinds, dice.face_indices, participating)
	var taken_key := String(hand["key"])
	# Shader: der Chip zeigt den alten Wert, bis das Licht der Maschine ankommt.
	_shader_held = ((breakdown.get("rig", {}) as Dictionary).get("growth_all", {}) as Dictionary).duplicate()
	_note_rig_take(run.note_take(taken_key, breakdown, active_kinds, dice.face_indices))
	# Parallelschaltungen und Tscherenkow-Krits ziehen Energie. Ausgeben animiert nicht -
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

	# Lumpensammler beim Nehmen. Straßenmusiker zahlt NICHT hier, sondern pro
	# ausgelöstem Würfel während der Zähl-Animation (siehe _play_take_animation).
	take_money += CharmEffects.rag_collector_income(dice.values, run.lumpensammler_value, ids)
	# Jackpotglocke: schlägt die ERSTE Hand der Runde das Rundenziel, klingelt es.
	var jackpot := CharmEffects.jackpot_income(ids, float(breakdown["total"]),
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
	pendulum_acc = maxi(0, pendulum_acc - dice.count())  # Pendel schwingt zurück, nie unter 0
	full_reroll_stacks = 0
	# Das Schutzgeld ist längst kassiert, an seinem Charm-Schritt.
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
		_auto_throw_next_hand()

## Pause zwischen Heimkehr der Würfel und dem selbsttätigen Wurf des nächsten Blocks.
const AUTO_THROW_DELAY := 0.12
var _auto_throw_gen := 0

## Nach dem Nehmen und nach einem Fumble fällt der nächste Block von selbst, sobald die Würfel daheim sind;
## mit offener Ansage wartet er auf den Spieler.
func _auto_throw_next_hand() -> void:
	_auto_throw_gen += 1
	var gen := _auto_throw_gen
	var for_run := run
	while _dice_home_busy():
		await get_tree().process_frame
		if gen != _auto_throw_gen or run != for_run:
			return
	await get_tree().create_timer(AUTO_THROW_DELAY).timeout
	if gen != _auto_throw_gen or run != for_run or has_rolled_current_hand or not _call_complete():
		return
	_on_throw_button_pressed()

## Zähl-Animation beim Nehmen (siehe ScoreBreakdown): Würfel gleiten in eine
## Reihe, dann bauen sich BASIS × MULT Schritt für Schritt auf (Kombination →
## Würfel → Charms), verschmelzen und fliegen in den Zielbalken. Ein Reset
## bricht sauber ab (phase != SCORING) - der Aufrufer wendet nichts mehr an.
func _play_take_animation(breakdown: Dictionary, new_total: float) -> void:
	phase = Phase.SCORING
	_score_seq = 0
	_score_applied = -1
	_score_pending = 0
	_score_gap = SCORE_STEP_GAP_START
	_eye_tick_applied.clear()
	_eye_planned.clear()
	_cancel_lineup()
	score_audio.begin_hand()
	# Die Vorschau stand auf dem Endwert; die Wertung baut ihn von null auf.
	table_screen.update_pit_score(0, 0)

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
			var target := Vector3(_pit_row_x(), hover_y,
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
	var combo_base: float = breakdown["combo"]["base_add"]
	var combo_mult: float = breakdown["combo"]["mult_add"]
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
		var factor_base: float = step["base_after"]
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

	# 3) Würfel-Schritte in Reihen-Ordnung: je Aktivierung Augen + Material,
	# dann die würfelgebundenen Charms DIESES Würfels (additiv, dann Krit) -
	# sie feuern mit ihm, nicht in der Charm-Phase. Alles strömt.
	for step_index in breakdown["die_steps"].size():
		var step: Dictionary = breakdown["die_steps"][step_index]
		var slot: int = step["slot"]
		_pay_street_musician(musician_indices)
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
		var cbase: float = step["base_after"]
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

	# 4c) Expansions ganz hinten: je Schritt blitzt die Maschine, ihr Licht fährt in Basis und Mult.
	for step: Dictionary in breakdown.get("expansion_steps", []):
		if not await _play_rig_step(step):
			return

	# 5) Auf alle fliegenden Kometen warten, dann zu Basis × Mult verschmelzen.
	if not await _wait_score_comets():
		return
	# Überheiß, wenn diese Hand eine neue Überladungs-Stufe knackt.
	var clears_goal := run.stages_cleared(new_total) > run.stages_cleared(hand_total)
	# Verschmelzungs-Zeremonie (Aufladen→Umkreisen→Hit-Stop→Einschlag→Halten):
	# genau ihre Gesamtdauer abwarten, dann weiter.
	var merge_dur := table_screen.merge_orbs(float(breakdown["merge_total"]), clears_goal)
	if not await _score_step_wait(merge_dur):
		return
	# 5b) Schluß-Faktoren der Expansions schlagen auf die fertige Summe ein.
	for step: Dictionary in breakdown.get("final_steps", []):
		if not await _play_rig_final(step, clears_goal, key):
			return
	if not await _wait_score_comets():
		return

	# 6) Nach-Schritte arbeiten auf der Gesamtzahl - Kometen vom Dock in die Summe.
	for step: Dictionary in breakdown["post_steps"]:
		for charm_index: int in step["charm_indices"]:
			_flash_charm_and_pad(charm_index)
		var post_source := _charm_trail_source_px(step["charm_indices"])
		var total_after := float(step["total_after"])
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

## Würfel-Schritt: jede Auslösung als eigene Kette Würfel-Puls (Augen+Material)
## -> Charm-Anteil (würfelgebundene Charms, Komet vom Dock-Pad) -> Krit-Schläge
## (Material, Essenz), mit eigener Ankunftspause je Glied - so ist das Mehrfach-Auslösen
## (Quecksilber, Retrigger-Charms, Echo-Kammer) als Verzahnung sichtbar.
## false = Abbruch (Reset).
func _play_die_step(step: Dictionary, slot: int, die_px: Vector2, gain_px: Vector2, glow_by_slot: Dictionary) -> bool:
	# Je Würfel-Trigger erst seine Seiten-Zündungen, dann sein Röntgen-Glied.
	var chain := 0
	for group: Dictionary in step["die_triggers"]:
		# Weitere Auslösungen der Expansions (Rekursion, Threading) tragen ein Kettenzeichen.
		if bool(group.get("recursion", false)):
			chain += 1
			table_screen.spawn_gain_number(die_px + Vector2(0.0, -60.0), "↻%d" % chain, RECURSION_COLOR, 1.2, true)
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
	var p_base: float = pulse["base_after"]
	var p_mult: float = pulse["mult_after"]
	var ptargets: Array[String] = ["base"]
	if float(pulse["mult_add"]) != 0:
		ptargets.append("mult")
	_spawn_score_gains(gain_px, float(pulse["base_add"]), float(pulse["mult_add"]))
	var travel := _fire_score_light(die_px, "pit", ptargets,
		func() -> void: table_screen.update_pit_score(p_base, p_mult))
	if not await _score_arrival_gap(travel):
		return false
	# Würfelgebundene Charms: der Anteil DIESER Auslösung vom Dock-Pad.
	var pc_base := float(pulse["charm_base_add"])
	var pc_mult := int(pulse["charm_mult_add"])
	if pc_base != 0 or pc_mult != 0:
		var pca_base: float = pulse["charm_base_after"]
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
	# dann schlägt der heiße Komet am Mult ein (Hit-Stop, Stoßwellen).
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
		var crit_base: float = crit["base_after"]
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
	var cbase: float = step["base_after"]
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
	var pbase: float = step["base_after"]
	var pmult: float = step["mult_after"]
	var targets: Array[String] = []
	if float(step["base_add"]) != 0:
		targets.append("base")
	if float(step["mult_add"]) != 0:
		targets.append("mult")
	_spawn_score_gains(part_px, float(step["base_add"]), float(step["mult_add"]))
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
	var cbase: float = step["base_after"]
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
	_play_pit_energy_volley(_part_energy_shown)
	_part_energy_shown = 0
	_release_part_growth()

## Überflieger (gebucht mit der Überladung): je Exemplar ein Geld-Komet vom Charm zum Chip-Tray.
func _play_high_flyer_payouts(payouts: Array[Dictionary]) -> void:
	for entry in payouts:
		var index := int(entry["charm_index"])
		_flash_charm_and_pad(index)
		_play_part_money(_charm_trail_source_px([index]), int(entry["amount"]))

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
		var pbase: float = pulse["base_after"]
		var pmult: float = pulse["mult_after"]
		var ptargets: Array[String] = []
		if float(pulse["base"]) != 0:
			ptargets.append("base")
		if float(pulse["mult"]) != 0:
			ptargets.append("mult")
		_spawn_score_gains(source_px, float(pulse["base"]), float(pulse["mult"]))
		var ptravel := 0.0
		if not ptargets.is_empty():
			ptravel = _fire_score_light(source_px, "charm", ptargets,
				func() -> void: table_screen.update_pit_score(pbase, pmult))
		if not await _score_arrival_gap(ptravel):
			return false
	return true

## Segmentierter Drain aus from_points auf to_points: Orb-Schrumpfen und
## Balken-Füllung laufen 1:1 parallel, mit Mikro-Halt an jeder Überladungs-Schwelle.
func _drain_total_to_goal(from_points: float, to_points: float) -> void:
	if points_tween:
		points_tween.kill()
	var thresholds := run.thresholds_crossed(from_points, to_points)
	var duration := minf(DRAIN_BASE_TIME + DRAIN_PER_ROLLOVER * float(thresholds.size()), DRAIN_MAX_TIME)
	# INF läßt sich nicht interpolieren: die Fahrt läuft bis kurz über die letzte Schwelle, das Ende setzt INF.
	if is_inf(from_points):
		_set_displayed_points(to_points)
		table_screen.finish_total_drain()
		return
	var anim_to := to_points
	if is_inf(anim_to):
		anim_to = (thresholds.back() if not thresholds.is_empty() else maxf(from_points, 1.0)) * 2.0
	var span := maxf(1.0, anim_to - from_points)
	var bounds: Array[float] = [from_points]
	bounds.append_array(thresholds)
	bounds.append(anim_to)
	table_screen.begin_total_drain(duration)
	score_audio.begin_climb()
	var drain := create_tween()
	var done := 0.0
	for i in range(bounds.size() - 1):
		var seg_from: float = bounds[i]
		var seg_to: float = bounds[i + 1]
		var seg_span := seg_to - seg_from
		var seg_dur := maxf(DRAIN_SEGMENT_MIN, duration * seg_span / span)
		var frac_from := done / span
		done += seg_span
		var frac_to := done / span
		drain.tween_method(func(t: float) -> void:
			_set_displayed_points(roundf(lerpf(seg_from, seg_to, t)))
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
	if is_inf(to_points):
		drain.tween_callback(func() -> void: _set_displayed_points(to_points))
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
func _spawn_score_gains(source_px: Vector2, base_add: float, mult_add: float, base_x: int = 1, mult_x: float = 1.0) -> void:
	if base_add != 0.0:
		table_screen.spawn_gain_number(source_px, "+" + ScoreBreakdown.format_points(base_add), table_screen.TRAIL_BASE_COLOR)
	if base_x != 1:
		table_screen.spawn_gain_number(source_px, "×%d" % base_x, table_screen.TRAIL_BASE_COLOR)
	if not is_zero_approx(mult_add):
		var text := "+" + ScoreBreakdown.format_number(mult_add) if is_equal_approx(mult_add, roundf(mult_add)) else "+%.1f" % mult_add
		table_screen.spawn_gain_number(source_px, text, table_screen.TRAIL_MULT_COLOR)
	if not is_equal_approx(mult_x, 1.0):
		table_screen.spawn_gain_number(source_px, ScoreBreakdown.format_mult(mult_x), table_screen.TRAIL_MULT_COLOR)

## Zuwachs eines Nach-Schritts auf der GESAMTZAHL; ganzzahlige Faktoren als
## "×N", sonst mit einer Nachkommastelle.
func _spawn_total_gain(source_px: Vector2, total_add: float, total_x: float) -> void:
	if total_add != 0.0:
		table_screen.spawn_gain_number(source_px, "+" + ScoreBreakdown.format_points(total_add), PitScoreView.TOTAL_COLOR)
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


## Lässt den Wurf-Würfel in slot golden aufblitzen (Zähl-Animation).
func _flash_scoring_die(slot: int) -> void:
	if slot < 0 or slot >= dice.count() or not dice.roots[slot].visible:
		return
	var tint: Color = DiceController.KIND_TINTS.get(dice.slot_defs[slot].style_id, Color.WHITE)
	_flash_die_tint(dice.face_displays[slot], tint, Vector3.ONE * DiceTrayView.DIE_SCALE)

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

## Der EINE Abgleich der Ansage: je Chip, ob seine Kombination liegt (samt Punkten) oder gewählt
## ist - und die Zeile, was ein Neuwurf schlagen muß.
func _sync_combo_options() -> void:
	_pit_option_cache = _pit_options()
	var by_key := {}
	for option in _pit_option_cache:
		by_key[option["key"]] = option
	var live := has_rolled_current_hand and phase == Phase.IDLE and not log_open
	_combo_options_live = live
	for key: String in combo_chips:
		var chip: ComboChipView = combo_chips[key]
		if by_key.has(key):
			var state := ComboChipView.Option.BEST if key == highlighted_combo_key 				else ComboChipView.Option.POSSIBLE
			chip.set_option(state, float(by_key[key]["score"]))
		else:
			chip.set_option(ComboChipView.Option.OFF)
	_pit_rule_text = ""
	if live:
		var top: Dictionary = _pit_option_cache[0] if not _pit_option_cache.is_empty() else {}
		_pit_rule_text = reroll_line(String(top.get("label", "")),
			DiceScoring.top_score(_pit_option_cache))

var _reroll_odds: RerollOdds
var _reroll_odds_key := 0
## Schon gerechnete Lagen dieses Wurfs (Schlüssel -> RerollOdds): ein Hin- und Zurückwählen rechnet nicht neu.
var _reroll_odds_cache: Dictionary = {}
const REROLL_ODDS_CACHE := 12
## Das erste Bild einer neuen Lage rechnet länger: die Stufe steht dann meist schon.
const REROLL_ODDS_FIRST_USEC := 14000

## Die NEUWURF-AUSKUNFT im Hand-Band des Hubs: Ziffern der ungehaltenen Würfel und die Stufe des
## Fumble-Risikos (vorläufig ab dem ersten Bild, fertig, sobald sie feststeht).
func _sync_reroll_panel() -> void:
	var hub := table_screen.hub
	var slots := _reroll_slots() if has_rolled_current_hand and phase == Phase.IDLE and not log_open else ([] as Array[int])
	if slots.is_empty():
		_reroll_odds = null
		_reroll_odds_key = 0
		_reroll_odds_cache.clear()
		hub.set_reroll({})
		return
	var key := hash([dice.values, dice.face_indices, dice.selected, slots, rerolls_this_hand, run.charm_ids()])
	if _reroll_odds == null or key != _reroll_odds_key:
		_reroll_odds_key = key
		_reroll_odds = _reroll_odds_cache.get(key)
		if _reroll_odds == null:
			var reroll := {}
			for slot in slots:
				var def: DieDefinition = dice.slot_defs[slot]
				reroll[slot] = {"values": def.faces, "materials": def.materials}
			_reroll_odds = RerollOdds.new(dice.values, _rolled_materials(), reroll, run.charm_ids(),
				run.scoring_parts(), _score_ctx(), hands_taken_this_round == 0, key)
			if _reroll_odds_cache.size() >= REROLL_ODDS_CACHE:
				_reroll_odds_cache.clear()
			_reroll_odds_cache[key] = _reroll_odds
			_reroll_odds.step_for(REROLL_ODDS_FIRST_USEC)
	if not _reroll_odds.done():
		_reroll_odds.step_for(REROLL_ODDS_BUDGET_USEC)
	var rows: Array = []
	for slot in slots:
		rows.append({"label": "W%d" % (slot + 1), "digits": RerollPanelView.digit_counts(dice.slot_defs[slot])})
	var held: Array = []
	for i in dice.count():
		if dice.roots[i].visible and dice.selected[i] and not held.has(FaceValue.digit(dice.values[i])):
			held.append(FaceValue.digit(dice.values[i]))
	var anchored := run.charm_ids().has(Charm.ANCHOR) and rerolls_this_hand == 0
	hub.set_reroll({"dice": rows, "held": held, "risk": _reroll_odds.risk(),
		"note": "Anker schützt" if anchored else ""})

## Die Neuwurf-Regel des liegenden Wurfs, gezeigt in der Grube unter den Knöpfen.
var _pit_rule_text := ""

## Was ein Neuwurf schlagen muß: die ranghöchste liegende Kombination (label) oder ihre Punkte, ohne Zahl.
static func reroll_line(label: String, points: float) -> String:
	if label == "" or points <= 0.0:
		return "Neuwurf: jede Kombination zählt."
	return "Neuwurf: höher als %s oder mehr Punkte,\nsonst Fumble." % label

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
	var sets := _slot_essences()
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
## Material und der Sonderbestand. Rührt die Würfel nicht an, darum auch
## kein Rundenneustart; mehrfaches Drücken legt nach.
func _on_test_engravings_pressed() -> void:
	if run == null:
		return
	var delivery: Array[Pack] = GameRun.debug_cards(TEST_PACK_COUNT, TEST_PACK_TIER)
	for i in TEST_PACK_COUNT:
		for special_id in Engraving.SPECIAL_IDS:
			var special := Engraving.by_id(String(special_id))
			if special != null:
				delivery.append(Pack.fixed_engraving_pack(special))
	run.grant_packs(delivery)

func _reset_game() -> void:
	phase = Phase.IDLE  # bricht auch laufende Wurf-/Zähl-Koroutinen ab
	_cancel_deck_shift()
	_settle_charm_disks_hard()
	_cancel_lineup()
	_cleanup_take_animation()
	_reset_tray_stage_hard()  # Ablage, Löcher und alle drei Maschinen des alten Laufs
	if table_body != null:
		table_body.settle_hard()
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
	run = GameRun.new_run()
	_connect_run()

	_encore_packs.clear()
	last_thrown_slots.clear()
	if table_screen != null:
		table_screen.clear_fumble_marks()
	betting_open = false  # frische Auslage eröffnet die erste Runde
	if table_screen != null and table_screen.hub != null:
		table_screen.hub.reset_pages()
	_opening_page_up = false
	if lexikon_view != null:
		lexikon_view.reset()  # die Verweis-Historie stirbt mit dem Lauf
	if payout_ledger != null:
		payout_ledger.reset()  # eine offene Abrechnung gehört dem alten Lauf
	game_over_panel.visible = false
	if title_view != null:
		title_view.clear_game_over()
	_set_gameplay_ui_visible(true)
	if boss_offer_view != null:
		boss_offer_view.close()  # ein offenes Angebot gehört zum alten Lauf
	if pit_bet_offer_view != null:
		pit_bet_offer_view.close()
	_rig_choice_hard()  # ebenso eine Wahl nach dem Boss und die Platzwahl
	_slot_pick = {}
	_charm_swap = {}
	_rig_hard()
	_pit_row_hard()
	if log_open:
		_close_round_log()
	round_log.clear()
	_start_new_round()

## Verdrahtet einen frisch erzeugten Run: Shop/Gravur-Station bekommen ihn
## gereicht, seine Signale halten die Anzeigen aktuell. Der alte Run wird
## mitsamt Verbindungen freigegeben (RefCounted).
func _connect_run() -> void:
	charm_shop.run = run
	if table_screen != null and table_screen.secret_shop_window != null:
		table_screen.secret_shop_window.run = run
		if not table_screen.secret_shop_window.energy_spent.is_connected(_on_secret_shop_energy_spent):
			table_screen.secret_shop_window.energy_spent.connect(_on_secret_shop_energy_spent)
		if not table_screen.secret_shop_window.powerbank_purchased.is_connected(_on_secret_powerbank_purchased):
			table_screen.secret_shop_window.powerbank_purchased.connect(_on_secret_powerbank_purchased)
		if not table_screen.secret_shop_window.goods_purchased.is_connected(_on_secret_goods_purchased):
			table_screen.secret_shop_window.goods_purchased.connect(_on_secret_goods_purchased)
		if not table_screen.secret_shop_window.soul_pack_purchased.is_connected(_on_secret_soul_pack_purchased):
			table_screen.secret_shop_window.soul_pack_purchased.connect(_on_secret_soul_pack_purchased)
		if not table_screen.secret_shop_window.part_purchased.is_connected(_on_secret_part_purchased):
			table_screen.secret_shop_window.part_purchased.connect(_on_secret_part_purchased)
	if table_screen != null and table_screen.side_bet_window != null:
		table_screen.side_bet_window.run = run
	if table_screen != null and table_screen.workshop_window != null:
		if not table_screen.workshop_window.layout_changed.is_connected(_sync_data_cells):
			table_screen.workshop_window.layout_changed.connect(_sync_data_cells)
		var bench := table_screen.press_bench
		if bench != null and not bench.press_requested.is_connected(_on_bench_press_requested):
			bench.press_requested.connect(_on_bench_press_requested)
			bench.docked.connect(func(_uid: int) -> void: _sfx(&"card_drop"))
			bench.done_pressed.connect(_on_workshop_done)
		_drop_data_cells()  # die Ware des alten Laufs liegt nicht mehr auf der Bank
		table_screen.workshop_window.run = run
		if bench != null:
			bench.set_run(run)
		if bench != null and not bench.struck.is_connected(_on_bench_struck):
			bench.struck.connect(_on_bench_struck)
			bench.soul_struck.connect(_on_bench_soul_struck)
			bench.block_struck.connect(_on_bench_block_struck)
	_drop_fach_drag_hard()  # ein Block-Zug des alten Laufs schuldet nichts mehr
	_shop_pack_gen += 1
	_drop_shop_packs()  # die Ware des alten Ladens liegt nirgends mehr
	_drop_bet_bodies()  # und der Wett-Tresen des alten Laufs ebenso
	_drop_payout_bodies()  # samt der Ablage seiner Auszahlungs-Seite
	# Und die Schubfächer stellen die neue Auslage hart, ohne Fahrt.
	_secret_depart_px = Vector2(-1, -1)
	_secret_buying = -1
	_secret_hard = true
	_secret_rolls_seen = run.secret_rerolls if run != null else 0
	if secret_body != null and is_instance_valid(secret_body):
		secret_body.settle_hard()
	_bench_dice_home_hard()
	if charm_shop != null \
			and not charm_shop.shop_pack_purchased.is_connected(_on_shop_pack_purchased):
		charm_shop.shop_pack_purchased.connect(_on_shop_pack_purchased)
	_settle_pack_openings()  # eine offene Auswahl gehört dem alten Lauf
	if charm_shop != null and not charm_shop.pack_refunded.is_connected(_on_pack_refunded):
		charm_shop.pack_refunded.connect(_on_pack_refunded)
	_settle_part_install_hard()  # ein Einbau des alten Laufs schuldet nichts mehr
	if chip_dress != null:
		chip_dress.settle_hard()  # und die Fassung des Trays trägt keinen Blitz hinüber
	_sync_expansion_field(true)
	_pot_hard()
	charm_library.run = run
	run.money_changed.connect(_on_money_changed)
	_sfx_charm_count = run.owned_charms.size()
	run.charms_changed.connect(_on_charms_changed)
	run.projectors_changed.connect(_on_projectors_changed)
	_on_projectors_changed(true)
	# Würfel-Änderungen (Kauf, Paket, Gravur, Nehmen-Effekt) laufen über EINEN Weg.
	run.pool_changed.connect(_on_pool_changed)

	run.combo_parts_changed.connect(_on_combo_parts_changed)
	# Boss-Kondition und Etappe: Hub und Wett-Preise sofort nachziehen.
	run.clauses_changed.connect(_on_clauses_changed)
	run.leg_changed.connect(_refresh_hub_info)

	_sfx_energy = run.energy
	run.energy_changed.connect(_on_energy_changed)
	# Paket-Einsätze werden bezahlbar oder knapp, während die Wettannahme offen ist.
	run.packs_changed.connect(_refresh_side_bet_affordability)
	_shown_money = run.money  # kein Geld-Licht beim Spielstart
	_on_money_changed(run.money)
	_on_charms_changed()
	_refresh_combo_label_texts()
	_sync_installed_windows()  # Stufen-Plakette, Nebenwetten-Fenster
	_sync_secret_shop_state()  # Börse + Eintrag (frischer Lauf: leer und verborgen)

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
	if pack_choice_view != null:
		pack_choice_view.set_energy(value)

## Energie für Ware oder Neuwurf: sie fährt dieselbe Ader wie das Eintrittsgeld.
func _on_secret_shop_energy_spent(_amount: int) -> void:
	if table_screen != null:
		table_screen.secret_shop_pay_comet(CasinoStyle.ENERGY)

## Gekauftes Seelen-Paket: es ist schon geöffnet (GameRun); seine Hülle verläßt das Fach
## und wird die Hülle der Öffnung - sie fliegt im Trage-Bogen auf die Hub-Seite.
func _on_secret_soul_pack_purchased(_choice_now: PackChoice) -> void:
	_sfx(&"shop_buy")
	if secret_body == null or not is_instance_valid(secret_body) or _secret_buying < 0:
		return
	var hull := secret_body.release_ware(_secret_buying) as CardPackView
	if hull == null:
		return
	_drop_bought_case()
	hull.set_hovered(false)
	hull.set_dimmed(false)
	_case_bought = hull
	_sync_pack_choice()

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

## Ob das Boss-Angebot gerade auf dem Grubenboden liegt: dann weicht ihm das Mobiliar.
## Die Grube bleibt begehbar - gesperrt ist nur der Wurf.
func _boss_offer_open() -> bool:
	return boss_offer_view != null and boss_offer_view.visible

## Liegt ein Boss-Angebot, das noch entschieden werden muß?
func _boss_waits() -> bool:
	return run != null and run.boss_pending()

## Das Wett-Angebot auf dem Grubenboden: offen, solange am Tresen gesetzt werden darf und
## vor dem ersten Wurf nichts anderes den Boden braucht.
func _pit_bet_offer_wanted() -> bool:
	if pit_bet_offer_view == null or table_screen == null or run == null:
		return false
	var panel := table_screen.side_bet_window
	if panel == null or panel.mode != SideBetPanel.Mode.BETTING or panel.offers.is_empty():
		return false
	return betting_open and gameplay_ui_state_visible and is_pit_focused and phase == Phase.IDLE \
		and not has_rolled_current_hand and not _boss_waits() and not _pit_screen_covered() \
		and _call_complete() and not log_open and not _sheet_hides_pit() and not _pit_install_mode()

func _pit_bet_offer_open() -> bool:
	return pit_bet_offer_view != null and pit_bet_offer_view.visible

func _sync_pit_bet_offer() -> void:
	if pit_bet_offer_view == null:
		return
	if not _pit_bet_offer_wanted():
		if pit_bet_offer_view.visible:
			pit_bet_offer_view.close()
		return
	var pit := _pit_screen_rect()
	var inset := pit.size.x * PIT_FLOOR_INSET * 0.5
	pit_bet_offer_view.position = pit.position + Vector2(inset, inset)
	pit_bet_offer_view.size = pit.size - Vector2(inset, inset) * 2.0
	pit_bet_offer_view.show_offers(table_screen.side_bet_window)

## Setzen auf der Grubenkarte bucht über denselben Weg wie der Knopf am Tresen.
func _on_pit_bet_place(index: int) -> void:
	if _pit_bet_offer_wanted():
		table_screen.side_bet_window.place(index)

## Spannt das Angebot über den GANZEN Grubenboden.
func _place_boss_offer() -> void:
	if boss_offer_view == null or table_screen == null or table_screen.pit_window == null:
		return
	var pit := _pit_screen_rect()
	var inset := pit.size.x * PIT_FLOOR_INSET * 0.5
	boss_offer_view.position = pit.position + Vector2(inset, inset)
	boss_offer_view.size = pit.size - Vector2(inset, inset) * 2.0

## Grubenzoom mit liegendem Angebot: die Karte kommt auf den Grubenboden. Ohne Display-Fläche
## nimmt der 2D-Rückfall an.
func _open_boss_offer() -> void:
	if not _boss_waits():
		return
	if boss_offer_view == null or table_screen == null:
		_decide_boss(true)
		return
	_place_boss_offer()
	boss_offer_view.open(run.leg_state())

## ANNEHMEN oder AUFSCHIEBEN mit Deal: GameRun bucht, dann Zurren und Rundenbeginn-Wirkungen, wie
## RoundEngine._start_decided_round.
func _decide_boss(accept: bool, deal_index := 0) -> void:
	if not _boss_waits() or phase != Phase.IDLE:
		return
	var booked := run.accept_boss() if accept else run.postpone_boss(deal_index)
	if not booked:
		return
	_sfx(&"pack_confirm")
	if not accept:
		_play_deal(run.last_deal)
	_note_bet_refund()
	_refresh_side_bet_panel()
	if boss_offer_view != null:
		boss_offer_view.close()
	if next_draw_index == 0:
		_load_round_blocks()
	_commit_round()
	_apply_round_start_effects()
	_refresh_round_hud()
	_animate_points_to(hand_total, false)
	_refresh_hub_info()
	_refresh_ui()
	# Zur Werkstatt nur, wenn dort etwas zu prägen liegt.
	if run.press_allowed() and not run.owned_packs.is_empty() and camera_rig.mode != CameraRig.Mode.WORKSHOP:
		camera_rig.zoom_to(CameraRig.Mode.WORKSHOP)

## Rundenbeginn-Wirkungen (Charms und Boss-Kondition): Glückszahl, Drossel, Rampenlicht.
## Läuft direkt beim Rundenstart oder, liegt ein Boss-Angebot, mit der Entscheidung.
func _apply_round_start_effects() -> void:
	_call_draft.clear()
	# Erlaß und Zins der Expansions buchen hier: ihr Geld-Licht startet an der Overflow-Maschine.
	if run.rig.has(Expansion.OVERFLOW) and expansion_field != null and table_screen != null:
		_money_comet_origin = table_screen.world_to_pixel(
			expansion_field.slot_world(run.rig.owned_ids().find(Expansion.OVERFLOW), -1))
	run.apply_round_start_charms()
	_money_comet_origin = Vector2.INF
	_play_rig_round_begin()
	_update_charm_badges()  # frisch gewürfelte Glückszahl (Lumpensammler)
	if table_screen != null:
		_set_spotlight_combo(run.spotlight_combo)
		_set_throttled_combos(run.throttled_combos)  # Boss-Kondition: Chips auf AUS

func _start_new_round() -> void:
	_cancel_deck_shift()
	_cancel_charm_drag()
	_cancel_lineup()
	# Die Runde ist noch nicht festgezurrt: die Werkbank bleibt bis zur
	# Boss-Entscheidung bzw. bis zum ersten Wurf bearbeitbar.
	round_committed = false
	_sync_editing_lock()
	hands_taken_this_round = 0
	phoenix_used_this_round = false
	taken_dice_this_round = 0
	recycling_used_this_round = false
	first_hand_after_farkle = false
	round_best_hand_score = 0.0
	round_first_hand_score = 0.0
	round_farkled = false
	round_combo_keys = {}
	round_combo_repeated = false
	round_high_hand = false
	round_max_hand_dice = 0
	round_full_combos = 0
	round_blind_hand = 0
	discarded_this_round = []
	discarded_faces_this_round = []
	# Der Rückblick reicht genau eine Runde weit.
	if log_open:
		_close_round_log()
	round_log.clear()

	# Liegt ein Boss-Angebot, warten die Rundenbeginn-Wirkungen auf die Entscheidung:
	# sonst stünde die Drossel fest, bevor die Boss-Kondition gilt.
	if not _boss_waits():
		_apply_round_start_effects()
	elif table_screen == null:
		_decide_boss.call_deferred(true)  # ohne Display-Fläche: annehmen

	if test_materials_enabled:
		run.randomize_all_materials()
		run.randomize_all_essences()

	# Der Stapel IST der Pool in seiner Ordnung, geteilt in Blöcke.
	_load_round_blocks()
	if table_screen != null and table_screen.press_bench != null:
		table_screen.press_bench.set_discharge(false)

	next_draw_index = 0
	_reset_tray_stage_hard()
	hand_total = 0.0
	hand_note = ""
	_refresh_round_hud()
	_animate_points_to(0, false)
	# Nebenwetten öffnen allein mit dem Laden: die erste Runde hat keine.
	_start_new_hand()

## Zurren der Runde - die Boss-Entscheidung oder der erste Wurf. Beides macht dasselbe
## und darf je Runde nur EINMAL passieren: die Werkbank schließt und der Vorrat versinkt.
func _commit_round() -> void:
	if round_committed:
		return
	round_committed = true
	_sfx(&"round_commit")
	# Ab hier ist die Ladenzeit vorbei - die Tore des Regals schließen.
	shop_reopen_allowed = false
	_sync_editing_lock()
	# Das RASTER darf nur stehen, solange der Vorrat stehen dürfte: das Zurren
	# schließt es HART, sonst fände _sink_pool_tray einen schon versenkten Vorrat.
	_settle_deck_glass_hard()
	# Die Runde läuft: die Prägebank ruht ohne Block.
	_bench_dice_home_hard()
	# Ab hier ist der Vorrat der TRÄGER im offenen Pit: das Pool-Tray sinkt und
	# steht dort sichtbar weiter. Vor dem Refresh, damit der ihn schon als Träger
	# füllt.
	_sink_pool_tray()
	_refresh_deck_trays()

func _start_new_hand() -> void:
	has_rolled_current_hand = false
	active_kinds = []
	rerolls_this_hand = 0
	patchwork_used_this_hand = false
	smother_used_this_hand = false
	run.begin_hand()
	_update_charm_badges()
	# full_reroll_stacks bleibt stehen - der Rote Knopf stapelt bis zum
	# nächsten NEHMEN, nicht je Hand.
	dice.reset()
	_pit_row_hard()
	_refresh_deck_trays()
	_refresh_ui()

## Die Runde endet nur mit leerem Stapel oder am Hand-Deckel, nie vorher.
func _round_should_end() -> bool:
	return hands_taken_this_round >= run.max_hands_this_round() or _remaining_in_pool() <= 0

## Die WAREN-Plots der Seite, gemerkt bei der Buchung und gesetzt erst in der
## Karten-Phase - die Namen erscheinen, wenn die Karten gezählt werden.
var _payout_pending_plots: Array[Dictionary] = []
## Die Körper-Spezifikation je Plot (id -> _bet_price_spec, bei gesammelten
## Paket-Plots mit SUMMIERTER Stückzahl) - der Ablage-Auftritt baut daraus.
var _payout_plot_specs: Dictionary = {}

## Der Sammel-Schlüssel der Ablage: PAKET-Gewinne GLEICHER Sorte und Seltenheit stehen
## als EINE Zeile mit summierter Stückzahl; alles andere (Sonderposten, Marken)
## bleibt je Wette eigen - ein summierter Sonderposten löge über seinen Inhalt.
func _payout_merge_key(bet: SideBet) -> String:
	if bet.payout_kind == SideBet.Payout.PACKS and not bet.awarded_packs.is_empty():
		return "%s|%d" % [bet.reward_pack_type, bet.awarded_packs[0].rarity]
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
		# DER AUFDECK-SCHLAG ZUERST: jede noch offene
		# Wette mit Reiß-Bedingung hebt ihren Gewinn als GEWONNEN aus der Grube,
		# Verlierer sinken - und die Sieger BLEIBEN STEHEN. Gezählt (genommen, Meteor,
		# Zeile) werden sie erst NACH dem Geld der Runde, in ihren eigenen Phasen.
		# Gebucht ist trotzdem alles hier. Der Zinsgroschen zinst den Stand vor dem Kassieren.
		var penny_basis := run.money
		_resolve_side_bets(true)
		if _bet_stage == SideBetPanel.STAGE_WON:
			await get_tree().create_timer(LiftShaftView.swap_cycle_time()).timeout
			if phase != Phase.PAYOUT:
				return  # Spiel wurde während des Aufdeckens zurückgesetzt
		var ids := run.charm_ids()
		# Füllhorn: die Prämie hängt am BALKEN, also an den geräumten Stufen -
		# gebucht hier, gezeigt an seinem Dock-Platz.
		_encore_packs = run.apply_encore(stages)
		await _play_round_clear_payout(stages)
		if phase != Phase.PAYOUT:
			return  # Spiel wurde während der Auszahlung zurückgesetzt
		# Expansions zahlen am Rundenende (gebucht von GameRun), je Patch eine Zeile.
		for row: Dictionary in run.round_end_rig_income():
			_ledger_money("rig:%s" % row["patch"], String(row["name"]), int(row["money"]))
		# Rundenende-Charms: strikt links nach rechts, je Charm eine sichtbare
		# Wirkung (Geld-Komet zum Chip-Tray, Gravur-Meteore in die Schublade).
		await _play_round_end_charm_ceremony(ids, penny_basis)
		if phase != Phase.PAYOUT:
			return  # Spiel wurde während der Charm-Zeremonie zurückgesetzt
		# Glücksgroschen wächst ERST nach seiner Auszahlung (erste Runde: $3).
		if ids.has(Charm.OLD_PENNY):
			run.old_penny_payouts += 1
			_update_charm_badges()  # sein Chip zeigt ab jetzt die nächste Summe
		# NACH dem Geld der Runde werden die Wett-Gewinne gezählt: erst die
		# Geld-/⚡-Wetten (Preis versinkt, Meteor, Zeile), dann die KARTEN (Karte
		# versinkt, Meteor, Auftritt auf der Seite) - eine nach der anderen.
		await _play_bet_money_payouts()
		if phase != Phase.PAYOUT:
			return
		await _play_bet_goods_payouts()
		if phase != Phase.PAYOUT:
			return
		_bet_stage = SideBetPanel.STAGE_NONE  # der Tresen ist abgerechnet und leer
		# Boss-Sieg: erst wischt die Kondition sichtbar, dann bucht GameRun Einzahlung, Gewinne und Sieg.
		var boss_won := run.is_boss_round()
		if boss_won:
			await _sweep_clause_rows()
			if phase != Phase.PAYOUT:
				return  # Spiel wurde während des Wischs zurückgesetzt
			var reward := run.grant_boss_reward()
			_play_pot_deposits([reward.get("receipt", {})] as Array[Dictionary])
			# Vor dem Kassieren nimmt der Spieler an der Grube Beute und Gewinne.
			await _pot_payout_hold()
			if phase != Phase.PAYOUT:
				return
		else:
			_play_round_cleared_income(run.round_cleared_income())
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
			# dann erst reist jeder Gewinn als Licht an sein Ziel - eine Karte, die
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
		if boss_won:
			# Nach dem fünften Boss ist der Lauf gewonnen: weiter nur über ENDLOS.
			if run.victory_pending():
				_show_run_won()
				return
			await _boss_choice_hold()
			if phase != Phase.PAYOUT:
				return
		_open_round_shop()
	else:
		phase = Phase.GAME_OVER
		shop_reopen_allowed = false
		_show_game_over(hand_total)

func _open_round_shop(travel := CameraRig.ZOOM_DURATION, ease_mode := Tween.EASE_IN_OUT) -> void:
	phase = Phase.SHOP
	# Die Ladenzeit ist Werkbankzeit: die Sperre hängt an der Phase, also muss
	# jeder Phasenwechsel sie nachziehen.
	_sync_editing_lock()
	# Die Drossel ist mit der Runde vorbei - der Chip soll im Shop kaufbar wirken.
	_set_throttled_combos([] as Array[String])
	_set_gameplay_ui_visible(false)
	# Sind alle Würfel daheim, hebt die Plattform den Träger heraus (_play_tray_return).
	_play_tray_return()
	# Kamera an die THEKE: das Regal würfelt und öffnet seine Tore gestaffelt.
	camera_rig.zoom_to(CameraRig.Mode.SHOP, travel, ease_mode)
	# Nebenwetten werden ZUGLEICH mit dem Laden verfügbar.
	_open_side_bet_betting()
	charm_shop.open()

## ENDLOS WEITER auf der Sieg-Karte: der Lauf geht vom Laden aus weiter.
func _on_title_endless() -> void:
	if title_view == null or run == null or not run.enter_endless():
		return
	title_view.clear_game_over()
	table_screen.hub.fade_page_out(title_view)
	_open_round_shop(CameraRig.TITLE_TRAVEL, Tween.EASE_OUT)

## Rundenende: die Konditions-Zeilen am Hub wischen (sie laufen mit der Runde ab).
func _sweep_clause_rows() -> void:
	var hub := table_screen.hub if table_screen != null else null
	var sweep := hub.sweep_clause_rows() if hub != null else 0.0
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
	var ids := run.charm_ids()
	var energy_room := maxi(run.energy_cap() - run.energy, 0)
	_drop_payout_bodies()  # was die Vorrunde etwa liegenließ, geht VOR der Buchung
	_suppress_money_light = true
	var won := run.resolve_side_bets(result)
	_suppress_money_light = false
	# Im SELBEN synchronen Zug wie die Buchung: das Lager hält die Gewinn-Karte
	# zurück, bis kassiert ist - dazwischen liegt kein Bild, sie blitzt also nie auf.
	_withhold_payout_packs(won)
	var plan := _bet_ledger_plan(won, ids, energy_room)
	_refresh_side_bet_panel()  # Wetten geleert -> Fenster zeigt "keine aktiv"
	# Die STELLPLÄTZE der Seite: nur WARE stellt einen Körper (Geld und ⚡ sind
	# Zeilen), je Stück mit seinem NAMEN aus der EINEN Formulierung des Fensters
	# (prize_label - hier wird nichts formuliert). PAKET-Gewinne GLEICHER Sorte
	# und Seltenheit SAMMELN sich dabei in EINER Zeile mit summierter Stückzahl
	# ("4 Seltene Zahlen-Stempel" statt zweimal "2 …");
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
				var merged: Array = (_payout_plot_specs[plot_id].get("packs", []) as Array).duplicate()
				merged.append_array(spec.get("packs", []))
				_payout_plot_specs[plot_id]["packs"] = merged
				plot["label"] = Pack.amount_phrase(bet.reward_pack_type,
					bet.awarded_packs[0].rarity, total)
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
	if won.is_empty():
		charm_shop.pending_bet_notice = "Nebenwetten: 0/%d gewonnen." % placed
		return
	var names: Array[String] = []
	for bet in won:
		names.append(bet.display_name)
	charm_shop.pending_bet_notice = "Nebenwette gewonnen (%d/%d): %s – Gewinn gutgeschrieben." \
		% [won.size(), placed, ", ".join(names)]

## Die Boss-Runde hat Wetten auf mehr Überladungen erstattet: Stempel fliegen heim, Geld und
## Energie bucht GameRun schon mit ihrem Licht.
func _note_bet_refund() -> void:
	var refund := run.last_side_bet_refund
	var packs: Array = refund.get("packs", [])
	var workshop: WorkshopView = table_screen.workshop_window if table_screen != null else null
	if workshop != null and is_instance_valid(workshop):
		var hub_px := table_screen.hub.position + table_screen.hub.size * 0.5 \
			if table_screen.hub != null else Vector2.ZERO
		for pack: Pack in packs:
			workshop.expect_pack_delivery(pack.pack_uid)
			_fly_pack_to_store(workshop, pack.pack_uid, hub_px,
				PackIconRenderer.COLORS.get(pack.type, CasinoStyle.GOLD_INTENSE))
	run.last_side_bet_refund = {}

## Was JEDE gewonnene Wette der Auszahlungs-Seite meldet: dieselben Formeln wie
## GameRun._pay_side_bet, gerechnet gegen den Stand VOR der Buchung. Sachgewinne
## (Karten, Modul, Seele) melden nichts.
func _bet_ledger_plan(won: Array[SideBet], ids: Array[String],
		energy_room: int) -> Array[Dictionary]:
	var plan: Array[Dictionary] = []
	var room := energy_room
	for bet in won:
		var money := 0
		var energy := 0
		match bet.payout_kind:
			SideBet.Payout.MONEY:
				money = CharmEffects.side_bet_money(bet.reward_money(), ids)
			SideBet.Payout.ENERGY:
				var minted := bet.reward_energy()
				energy = clampi(minted, 0, room)
				room -= energy
		plan.append({"money": money, "energy": energy})
	return plan

## Öffnet die Wettannahme im Tisch-Fenster mit frischer Auslage.
func _open_side_bet_betting() -> void:
	if run == null:
		return
	betting_open = true
	if table_screen != null and table_screen.side_bet_window != null:
		# Ziele frieren HIER ein: der GESPEICHERTE Blind, nicht der wirksame.
		# Und das LAGER reicht seine Inventar-Sicht mit: eine Paket-Einsatz-Vorlage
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
		"best_hand_score": round_best_hand_score,
		"first_hand_score": round_first_hand_score,
		"dice_taken": taken_dice_this_round,
		"farkled": round_farkled,
		"stages_cleared": run.stages_cleared(hand_total),
		"distinct_combos": round_combo_keys.size(),
		"combo_counts": round_combo_keys.duplicate(),
		"hands_taken": hands_taken_this_round,
		"combo_repeated": round_combo_repeated,
		"high_hand": round_high_hand,
		"max_hand_dice": round_max_hand_dice,
		"full_combos": round_full_combos,
		"blind_hand": round_blind_hand,
	}

## Schreibt die Rundenbilanz nach einer genommenen Hand fort. values = die
## ANGEZEIGTEN (verwandelten) Augen der Auswahl, scored = deren gewertete Indizes.
func _note_hand_for_side_bets(combo_key: String, score: float, hand_dice: int, combo_dice: int,
		values: Array[int], scored: Array[int]) -> void:
	if hands_taken_this_round == 1:
		round_first_hand_score = score
	# Dublette VOR dem Eintragen prüfen - danach steht die Sorte ja drin.
	if round_combo_keys.has(combo_key):
		round_combo_repeated = true
	round_combo_keys[combo_key] = int(round_combo_keys.get(combo_key, 0)) + 1
	taken_dice_this_round += hand_dice
	round_max_hand_dice = maxi(round_max_hand_dice, hand_dice)
	if combo_dice >= SideBet.FULL_HAND_DICE:
		round_full_combos += 1
	if round_blind_hand == 0 and run.stages_cleared(hand_total) >= 1:
		round_blind_hand = hands_taken_this_round
	if RoundEngine.is_high_dice_hand(values, scored):
		round_high_hand = true

## Zählt den Lohn der Runde ab und MELDET ihn an die Auszahlungs-Seite: erst der Blind,
## dann die Balken darüber als EIN Posten, zuletzt die Energie der Runde.
func _play_round_clear_payout(stages: int) -> void:
	if table_body != null:
		table_body.celebrate(0.4 + 0.2 * stages)
	camera_rig.zoom_out()
	await get_tree().create_timer(CameraRig.ZOOM_DURATION).timeout

	var hub := table_screen.hub
	var over := run.round_income(stages) - GameRun.ROUND_CLEAR_MONEY
	var posts := [["quota", "Blind", GameRun.ROUND_CLEAR_MONEY, 1]]
	if over > 0:
		posts.append(["overcharge", "Überladung ×%d" % (stages - 1), over, stages])
	for post: Array in posts:
		var travel := table_screen.bank_comet(table_screen.stage_fill_color(int(post[3])))
		await get_tree().create_timer(maxf(travel, 0.05)).timeout
		if phase != Phase.PAYOUT:
			return
		if hub != null:
			hub.flash_frame(CasinoStyle.GOLD_INTENSE)
		run.add_money(int(post[2]))
		_ledger_money(String(post[0]), String(post[1]), int(post[2]))
		await get_tree().create_timer(PAYOUT_TEXT_HOLD_DURATION).timeout
	var energy := run.round_energy(stages)
	if energy > 0:
		run.add_energy(energy)
		_ledger_energy(energy)
		_play_energy_volley(energy)
		await get_tree().create_timer(PAYOUT_TEXT_HOLD_DURATION).timeout

## Rundenende-Charms in Dock-Reihenfolge, nach dem Lohn; Geld bucht bei Ankunft, Beträge einmal vorab.
## penny_basis: Geld vor dem Kassieren (Zinsgroschen).
func _play_round_end_charm_ceremony(ids: Array[String], penny_basis: int) -> void:
	var amounts := {}
	for entry in CharmEffects.round_end_income_entries(run.money, penny_basis, ids,
			run.old_penny_payouts, run.owned_packs.size(), run.farkle_count):
		amounts[int(entry["charm_index"])] = int(entry["amount"])
	var encore_copy := 0
	for j in ids.size():
		match ids[j]:
			Charm.INTEREST_PENNY, Charm.OLD_PENNY, Charm.EMERGENCY_FUND, \
					Charm.DEPOSIT_SHELF, Charm.FUMBLE_PENSION:
				if amounts.has(j):
					await _play_charm_money_payout(j, amounts[j])
			Charm.STAMP_MACHINE:
				await _play_stamp_machine_meteors(j)
			Charm.DYNAMO:
				await _play_dynamo_energy(j, CharmEffects.round_end_energy_at(j, ids))
			Charm.ENCORE:
				await _play_encore_meteor(j, encore_copy)
				encore_copy += 1
		if phase != Phase.PAYOUT:
			return

## Füllhorn: ab fünf geräumten Überladungs-Stufen fällt je Exemplar ein
## versiegelter Sonderposten an. Gebucht ist er, bevor das Licht startet - der
## Komet fliegt hinterher auf den Lager-Platz, und dort erscheint sein Stempel.
func _play_encore_meteor(index: int, copy: int) -> void:
	if copy >= _encore_packs.size():
		return
	var pack := _encore_packs[copy]
	_flash_charm_and_pad(index)
	var workshop: WorkshopView = table_screen.workshop_window if table_screen != null else null
	var travel := 0.0
	if pack != null and workshop != null and is_instance_valid(workshop):
		var tint: Color = StampStoreView.COLORS.get(Pack.shelf_of(pack), CasinoStyle.GOLD_INTENSE)
		travel = _fly_pack_to_store(workshop, pack.pack_uid,
			_charm_trail_source_px([index]), tint)
	await get_tree().create_timer(maxf(travel, 0.05)).timeout
	if phase != Phase.PAYOUT:
		return
	await get_tree().create_timer(CHARM_PAYOUT_STEP_INTERVAL).timeout

## Dynamo: die geräumte Runde prägt eine Energie. Gebucht ist sie, bevor das
## Licht startet - der Komet fliegt nur hinterher (book first, fly afterwards),
## darum die reine Anzeige-Salve.
func _play_dynamo_energy(index: int, count: int) -> void:
	if count <= 0:
		return
	run.add_energy(count)
	_ledger_energy(count)
	_flash_charm_and_pad(index)
	_play_energy_volley(count)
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
			travel = _fire_charm_pack(pack, from_px)
		else:
			get_tree().create_timer(float(i) * STAMP_METEOR_GAP).timeout.connect(func() -> void:
				if run == launched and phase == Phase.PAYOUT:
					_fire_charm_pack(pack, from_px))
	var last_arrival := float(GameRun.STAMP_PACKS - 1) * STAMP_METEOR_GAP + maxf(travel, 0.05)
	await get_tree().create_timer(last_arrival).timeout
	if phase != Phase.PAYOUT:
		return
	await get_tree().create_timer(CHARM_PAYOUT_STEP_INTERVAL).timeout

## Schickt EIN Paket als Kometen ins Lager und bucht es bei ANKUNFT. Liefert die Flugzeit.
## Die Ankunft vergleicht die Lauf-INSTANZ, nicht nur die Phase: ein "Neues Spiel"
## im Flug bekäme sonst das Paket des alten Laufs gutgeschrieben.
func _fire_charm_pack(pack: Pack, from_px: Vector2) -> float:
	if table_screen == null or table_screen.workshop_window == null:
		run.grant_pack(pack)  # ohne Display: still buchen, nichts verlieren
		return 0.0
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
		# Gebucht wird bei Ankunft.
		var stashed := run.grant_pack(pack)
		_rising_packs[stashed.pack_uid] = true
		if is_instance_valid(workshop):
			table_screen.pack_arrival_flash(
				_pack_arrival_px(workshop, stashed.pack_uid), tint)
		table_screen.celebrate_workshop_delivery(tint))
	return travel

## EINEN Kometen vom Hub zum Energie-Ring schicken: über die Hub-Cluster-Ader, an deren
## Eintritt die Bank steht. Gebucht ist die Energie schon; bei der Ankunft pulsen Bank und Börse.
func _fly_energy_to_capacitor() -> void:
	var launched := run
	var travel := 0.0
	if table_screen != null and energy_bank != null:
		travel = table_screen.energy_comet(
			Vector2(_energy_bank_px.get_center().x, _energy_bank_px.end.y), ENERGY_COMET_COLOR)
	if travel <= 0.0:
		return
	get_tree().create_timer(travel).timeout.connect(func() -> void:
		if run != launched:
			return  # Lauf während des Flugs zurückgesetzt
		if energy_bank != null:
			energy_bank.pulse()
		if table_screen != null and table_screen.hub != null:
			table_screen.hub.pulse_energy())

## Gebuchte Energie (Startkapital, Pfandflasche, Dynamo): je ⚡ ein Komet, dicht
## gestaffelt wie die Frankiermaschinen-Salve. Reine Anzeige - hier wird NICHTS gebucht.
func _play_energy_volley(count: int) -> void:
	if count <= 0 or table_screen == null:
		return
	var launched := run
	for i in count:
		if i == 0:
			_fly_booked_energy()
		else:
			get_tree().create_timer(float(i) * STAMP_METEOR_GAP).timeout.connect(func() -> void:
				if run == launched:
					_fly_booked_energy())

## EINE gebuchte Energie: dieselben zwei Wege wie die Überladungs-
## Auszahlung (Bank-Ader in den Hub, dann Hub-Cluster-Ader zur Bank) - jedes ⚡
## erreicht die Börse auf demselben Weg.
func _fly_booked_energy() -> void:
	var launched := run
	var travel := table_screen.bank_comet(ENERGY_COMET_COLOR)
	if travel <= 0.0:
		_fly_energy_to_capacitor()
		return
	get_tree().create_timer(travel).timeout.connect(func() -> void:
		if run != launched:
			return
		if table_screen.hub != null:
			table_screen.hub.flash_frame(ENERGY_COMET_COLOR)
		_fly_energy_to_capacitor())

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
	hand_total = float(run.effective_goal())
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
	# risse der Rückflug eine schon laufende Fahrt zurück. Das gilt für BEIDE Wege
	# hinein, denn beide rahmen eng; der eigene enge
	# Rahmen meldet keinen Wechsel und kommt hier gar nicht an.
	if _deck_glass:
		_deck_glass_home = {}
		_close_deck_glass()
	# Ebenso eine Öffnung, die schon abgeht: ihr Rückflug risse die neue Fahrt zurück.
	if _choice_leaving or pack_choice_view == null \
			or pack_choice_view.mode() == PackChoiceView.MODE_NONE:
		_choice_home = {}
	_sync_screen_reflection()
	# Wer mit offenem Lexikon wegfährt, hat es zugeklappt gemeint: hart zu, ohne
	# Rückflug (der Spieler ist schon unterwegs). Hart und VOR der Laden-Logik
	# unten, damit die Seitenregel einen verdrängten Laden JETZT zurückholt und
	# die Grubenfahrt ihn noch als offen sieht.
	if lexikon_view != null and lexikon_view.visible \
			and new_mode != CameraRig.Mode.HUB and new_mode != CameraRig.Mode.TITLE:
		lexikon_view.visible = false
	# In der Grube wartet das Boss-Angebot.
	if is_pit_focused and _boss_waits() and phase == Phase.IDLE and not _boss_offer_open():
		_open_boss_offer()
	_update_gameplay_ui_visibility()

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
	if _transferring:
		return  # die Prägebank zeigt den alten Stand bis zum Einschlag; ihr Ende holt das nach
	# Vor dem Zurren IST der Stapel der Pool: ein Anordnen (swap_pool) muss
	# darum sofort in den Trays stehen. Danach ist er gemischt und unantastbar -
	# außer im Laden, wo die Runde vorbei ist und schlicht alles im Tray liegt.
	if not round_committed and next_draw_index == 0:
		_load_round_blocks()
		_refresh_dice_trays()
	elif phase == Phase.SHOP:
		_refresh_dice_trays()
	pool_tray_view.refresh_faces()
	dice.refresh_faces()  # die liegenden Grubenwürfel zeigen sonst alte Augen
	_sync_transform_previews()  # refresh_faces malte gerade den rohen Wert zurück
	if _deck_glass:
		_show_deck_glass_window()  # das Raster auf dem Glas folgt der Buchung
	if table_screen != null and table_screen.press_bench != null:
		table_screen.press_bench.check_pins()  # das Brett folgt einem Tausch im selben Bild

## FERTIG an der Theke: die nächste Runde beginnt, die Kamera fährt an die Werkstatt (von dort
## führt deren FERTIG in die Grube), und die Tore bleiben bis zum ersten Wurf offen. Ein FERTIG
## im Vorlauf der Runde fährt nur an die Werkstatt.
func _on_shop_closed() -> void:
	if phase != Phase.SHOP:
		if phase == Phase.IDLE and camera_rig.mode != CameraRig.Mode.WORKSHOP:
			camera_rig.zoom_to(CameraRig.Mode.WORKSHOP)
		return
	phase = Phase.IDLE
	run.advance_round()  # nach der Etappe liegt jetzt das Boss-Angebot
	_set_gameplay_ui_visible(true)
	# Wartet ein Boss-Angebot, erst die Entscheidung in der Grube: die Prägung der Runde öffnet erst mit ihr.
	var station := CameraRig.Mode.PIT if _boss_waits() else CameraRig.Mode.WORKSHOP
	if camera_rig.mode != station:
		camera_rig.zoom_to(station)
	_start_new_round()
	_sfx(&"round_start")
	# Erst NACH dem Rundenstart (der die Sperren zurücksetzt): ab hier verkauft das Regal
	# weiter, bis die Runde festgezurrt ist.
	shop_reopen_allowed = true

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
func _show_game_over(total: float) -> void:
	_set_gameplay_ui_visible(false)
	_sfx(&"game_over")
	if title_view == null:
		game_over_label.text = "Blind verfehlt: %s / %d Punkte.\nSpiel vorbei – klicke 'Neues Spiel' zum Neustart." % [ScoreBreakdown.format_points(total), run.effective_goal()]
		game_over_panel.visible = true
		return
	title_view.show_game_over(total, run.effective_goal(), run.round_number, run.is_boss_round(), run.endless_stage())
	table_screen.hub.fade_page_in(title_view)
	camera_rig.show_title()

# --- Der TOPF unter dem Glasboden der Grube ---------------------------------------
# GameRun bucht; der Körper zeigt _pot_shown, den Stand bis zur nächsten Zeremonie: neue Gems
# fallen erst, wenn keine Würfel mehr liegen, Fortes rutscht in den Abfluss (Fumble); nach dem Boss-Sieg
# bucht das Nehmen Beute und Gewinne, die Zeremonie zeigt sie nur.

var pot_floor: PotFloorBody
var pot_blob: PotBlobBody
## Die Beute als Haufen im Becken und beim Nehmen als Reihen auf dem Glas.
var pot_loot: PotLootBody
## Stand der Zeremonie des Nehmens ({} = keine): {loot, shelf, plan, counts}; Körper und Tafel lesen ihn.
var _pot_take: Dictionary = {}
## Gebuchte Stempel des Nehmens, die noch nicht ins Lager geflogen sind.
var _pot_withheld: Array[int] = []
var next_ware: NextWareView
## Tasten NEHMEN und WÜRFELN auf dem Rahmen der Grube; so weit sitzen sie von unterer Kante und Seite.
const PIT_KEY_INSET := Vector2(1.15, 2.45)
## Luft zwischen einer Taste und der Neuwurf-Regel.
const PIT_RULE_GAP := 0.5
var pit_keys: Array[PitKeyBody] = []
## Der Hand-Zähler steht oben links auf dem Rahmen, so weit von dessen linker Kante.
const PIT_HAND_INSET := 0.5
var _pit_well_half := Vector2(DicePit.PIT_HALF_X, DicePit.PIT_HALF_Z)
## Der ganze Schacht der Grube in Display-Pixeln: das Glas darüber ist ein Bildschirm bis an den Rahmen.
var _pit_screen_px := Rect2()

## Die Fläche für Karten auf dem Grubenboden: der ganze eckige Schacht, nicht nur die Mulde.
func _pit_screen_rect() -> Rect2:
	if _pit_screen_px.has_area():
		return _pit_screen_px
	return Rect2(table_screen.pit_window.position, table_screen.pit_window.size)

## Liegt eine Karte über dem ganzen Schacht? Dann weichen Zählleiste, Hand-Zähler und Tasten.
func _pit_screen_covered() -> bool:
	return _boss_offer_open() or _rig_choice_open()
var pot_counter: PotCounterBody
var _pot_shown: Dictionary = {}
var _pot_drops: Array[Dictionary] = []
## Ein Klick springt die Zeremonie ans Ende.
var _pot_skip := false
var _pot_holding := false
const POT_ENERGY_LIGHTS := 6
const POT_LIGHT_GAP := 0.08
const POT_DIM_DICE := 1.0
## Nach dem Nehmen bleibt die Kamera so lange an der Grube.
const POT_TAKE_HOLD := 1.6
## Zwischen zwei Auswürfen der Kugel; danach stehen die Namen so lange, bevor alles geht.
const POT_EJECT_GAP := 0.45
const POT_PRIZE_HOLD := 1.2
## Der Name steht so weit unter seinem Stück (Welt).
const POT_LABEL_GAP := 0.35

func _setup_pot_views() -> void:
	if next_ware == null:
		next_ware = NextWareView.new()
		next_ware.name = "NextWare"
		table_screen.add_child(next_ware)
	next_ware.place(Rect2(table_screen.goal_bar.position, table_screen.goal_bar.size))

## Der EINE Abgleich je Bild: Körper unter dem Glas, Zählleiste an der Wand, nächste Überladung am Zielbalken.
## Die Tasten der Grube zeigen den Zustand der Knöpfe NEHMEN und WÜRFELN; ein Druck löst deren Signal aus.
func _pit_key_buttons() -> Array[Button]:
	return [table_screen.take_action_button, table_screen.roll_action_button]

## Taste unter dem Zeiger: 0 NEHMEN, 1 WÜRFELN, -1 keine.
func _pit_key_at(screen_pos: Vector2) -> int:
	for i in pit_keys.size():
		var at: Variant = _mouse_on_plane(screen_pos, pit_keys[i].top_y())
		if at != null and pit_keys[i].hit(at):
			return i
	return -1

func _sync_pit_keys(delta: float) -> void:
	if pit_keys.is_empty():
		return
	var over := _pit_key_at(get_viewport().get_mouse_position())
	var buttons := _pit_key_buttons()
	for i in pit_keys.size():
		var button := buttons[i]
		var box := button.get_theme_stylebox("normal") as StyleBoxFlat
		var shown := not _pit_screen_covered() and not _pot_holding  # beim Nehmen stehen dort Namen
		pit_keys[i].seat({"shown": button.is_visible_in_tree() and shown, "enabled": not button.disabled,
			"color": box.bg_color if box != null else CasinoStyle.GOLD, "hover": over == i})
		pit_keys[i].visible = shown
		pit_keys[i].tick(delta)

func _try_pit_key_click(screen_pos: Vector2) -> bool:
	if pit_keys.is_empty() or not camera_rig.takes_input() or _part_install_forced() or _pack_choice_modal():
		return false
	var i := _pit_key_at(screen_pos)
	if i < 0:
		return false
	if pit_keys[i].live():
		pit_keys[i].press()
		_pit_key_buttons()[i].pressed.emit()
	return true

func _sync_pot() -> void:
	if run == null or pot_floor == null or next_ware == null or pot_counter == null:
		return
	pot_floor.seat(_pot_shown)
	var dice_lie := has_rolled_current_hand or phase == Phase.ROLLING or phase == Phase.SCORING
	pot_floor.set_dim(POT_DIM_DICE if dice_lie else 0.0)
	pot_floor.set_dice(_dice_over_pit())
	if not _pot_drops.is_empty() and not _pit_dice_lie():
		_release_pot_drops()
	var state := run.pot_state()
	# Gems wie unter dem Glas (bis zur Zeremonie).
	var view := state.duplicate()
	if _pot_shown.has("gems"):
		view["gems"] = _pot_shown["gems"]
	# Liegt eine Karte oder Wahl auf dem Boden, deckt das Glas ganz: sonst liest sie sich über den Gems nicht.
	pot_floor.set_cover(_boss_offer_open() or _rig_choice_open() or _pit_bet_offer_open() or _sheet_hides_pit())
	pot_counter.seat(view)
	pot_counter.visible = not _pit_screen_covered()
	if pot_loot != null:
		pot_loot.seat(_pot_loot_state())
	if table_screen.pot_table_window != null:
		table_screen.pot_table_window.seat(_pot_take if not _pot_take.is_empty() else _pot_shown)
	next_ware.visible = table_screen.goal_bar.visible
	if next_ware.visible:
		next_ware.show_state({"missing_points": maxf(float(state["missing"]), 0.0), "bars_paid": int(state["bars_paid"])})

## Die sichtbaren Würfel über der Mulde (Welt): sie werfen Schatten in den Schacht.
func _dice_over_pit() -> Array[Vector3]:
	var out: Array[Vector3] = []
	if dice == null:
		return out
	for i in _visible_pit_slots():
		out.append(dice.bodies[i].global_position)
	return out

func _pit_dice_lie() -> bool:
	return dice != null and not dice.visible_slot_defs().is_empty()

## Was die Beute zeigt: im Becken der Stand unter dem Glas, beim Nehmen der Stand der Zeremonie.
func _pot_loot_state() -> Dictionary:
	var state := {"half": pot_floor.half, "inlet": pot_floor.inlet_point(),
		"eject_from": pot_loot.to_local(pot_blob.global_position) if pot_blob != null else PotFloorBody.MERGE_POINT}
	if _pot_take.is_empty():
		state["loot"] = _pot_shown.get("loot", [])
		return state
	state["loot"] = _pot_take["loot"]
	state["shelf"] = _pot_take["shelf"]
	state["plan"] = _pot_take["plan"]
	return state

## Der harte Weg (Laufwechsel): der Körper steht auf dem gebuchten Stand, nichts wartet.
func _pot_hard() -> void:
	_pot_drops.clear()
	_pot_skip = false
	_pot_holding = false
	if pot_blob != null:
		pot_blob.seat({"mode": PotBlobBody.MODE_OFF}, true)
	_pot_shown = run.pot_state() if run != null else {}
	# Laufwechsel: zurückgehaltene Stempel gehörten dem alten Lauf.
	_pot_withheld.clear()
	_pot_money_held = false
	_pot_take_hard()
	if pot_floor != null:
		pot_floor.seat(_pot_shown, true)
		pot_floor.settle_hard()
	if pot_counter != null:
		pot_counter.seat(_pot_shown, true)

## Belege der eingezahlten Gems (gebucht): sie fallen, sobald die Grube frei ist.
func _play_pot_deposits(receipts: Array[Dictionary]) -> void:
	for receipt in receipts:
		if not receipt.is_empty():
			_pot_drops.append(receipt)
	if not _pot_drops.is_empty() and not _pit_dice_lie():
		_release_pot_drops()

func _release_pot_drops() -> void:
	_pot_shown = run.pot_state()
	pot_floor.seat(_pot_shown)
	var launched := run
	for receipt in _pot_drops:
		var minted: Dictionary = receipt.get("loot", {})
		if minted.is_empty():
			pot_floor.drop(receipt)
			continue
		# Die Hand prägt: erst fällt das Stück aus dem Licht im Einlauf, dahinter der Rest als Gems.
		if table_screen.pot_table_window != null:
			table_screen.pot_table_window.flash(int(minted.get("tier", 0)))
		get_tree().create_timer(PotLootBody.MINT_TIME).timeout.connect(func() -> void:
			if run == launched and pot_floor != null:
				pot_floor.drop(receipt))
		_sfx(&"pack_confirm")
	_pot_drops.clear()
	_sfx(&"energy_gain")

## Fumble (gebucht): die verlorenen Gems fallen durch den Abfluß.
func _play_pot_fumble(booking: Dictionary) -> void:
	_pot_drops.clear()
	var lost: Dictionary = booking.get("pot_lost", {})
	_pot_shown = run.pot_state()
	if PotReadoutView.total_of(PotReadoutView.counts_of(lost)) <= 0 or pot_floor == null:
		return
	pot_floor.seat(_pot_shown)
	pot_floor.drain(lost)

func _pot_alive(launched: GameRun) -> bool:
	return run == launched and phase == Phase.PAYOUT and _pot_holding

## Wartet seconds ab; ein Klick (_pot_skip) endet früher. false = Abbruch.
func _pot_wait(seconds: float, launched: GameRun) -> bool:
	var left := seconds
	while left > 0.0 and _pot_alive(launched) and not _pot_skip:
		await get_tree().process_frame
		left -= get_process_delta_time()
	return _pot_alive(launched)

## Nach dem Boss-Sieg, vor dem Kassieren (grant_boss_reward stellt pot_payout_pending): Kamera an die
## Grube, die Einzahlung des Bosses fällt, dann bucht take_pot ALLES in einem Zug; die Zeremonie zeigt
## nur: die Beute steigt aufs Glas, die Gems verschmelzen zum Licht, das seine Gewinne von oben nach
## unten auswirft, die Namen stehen, dann gehen alle ihre Wege und der Rest fällt zurück. Was nicht in zwei
## Reihen paßt, kommt in Gruppen. Ein Klick springt ans Ende; ohne Beute und Gewinne bleibt alles liegen.
func _pot_payout_hold() -> void:
	if run == null or not run.pot_payout_pending:
		return
	var launched := run
	if pot_floor == null or pot_loot == null or pot_blob == null or table_screen == null:
		run.take_pot()
		_pot_hard()
		return
	_pot_holding = true
	_pot_skip = false
	camera_rig.zoom_to(CameraRig.Mode.PIT)
	await get_tree().create_timer(CameraRig.ZOOM_DURATION).timeout
	if not _pot_alive(launched):
		_pot_ceremony_hard()
		return
	if not _pot_drops.is_empty():
		_release_pot_drops()
	var settle := 2.0
	while settle > 0.0 and pot_floor.animating() and _pot_alive(launched) and not _pot_skip:
		await get_tree().process_frame
		settle -= get_process_delta_time()
	if not _pot_alive(launched):
		_pot_ceremony_hard()
		return
	pot_floor.settle_hard()
	var before := run.pot_state()
	var receipt := _book_pot_take()
	var loot: Array = receipt.get("loot", [])
	var prizes: Array = receipt.get("prizes", [])
	if loot.is_empty() and prizes.is_empty():
		_pot_ceremony_hard()
		return
	_pot_take = {"loot": loot.duplicate(), "shelf": [], "plan": [],
		"counts": PotPayTableView.counts_of(before), "take_value": PotPayTableView.worth_of(before), "spend": true}
	pot_loot.seat(_pot_loot_state(), true)
	if not await _pot_take_show(receipt, before, launched):
		return
	_pot_send_home(receipt)
	await _pot_wait(POT_TAKE_HOLD, launched)
	if run == launched:
		_pot_ceremony_hard()

## Folge 2 bis 4 in Gruppen zu SHELF_PAGE: Beute aufs Glas, einmal Verschmelzen, Auswurf, Namen; jede Gruppe
## vor der letzten geht gleich ihren Weg. false = abgebrochen (hart geräumt).
func _pot_take_show(receipt: Dictionary, before: Dictionary, launched: GameRun) -> bool:
	var loot := PotLootBody.gather(receipt["loot"])
	var prizes: Array = receipt["prizes"]
	var all := loot + prizes
	var worth := int(before.get("take_value", 0))
	var left := worth
	for first in range(0, all.size(), PotLootBody.SHELF_PAGE):
		var last := mini(first + PotLootBody.SHELF_PAGE, all.size())
		var risen := loot.slice(first, mini(last, loot.size())) if first < loot.size() else []
		_pot_take["plan"] = all.slice(first, last)
		if not risen.is_empty() and not await _pot_raise(risen, launched):
			return false
		if last > loot.size() and worth > 0:
			if left == worth and not await _pot_merge(worth, before, launched):
				return false
			for i in range(maxi(first, loot.size()), last):
				_pot_eject(all[i], i - first, i - loot.size(), left, worth, before)
				left -= PotPrize.price(int((all[i] as Dictionary).get("tier", 0)))
				if not await _pot_step(POT_EJECT_GAP, launched):
					return false
			if not await _pot_step(PotLootBody.EJECT_TIME - POT_EJECT_GAP + 0.1, launched):
				return false
		if last < all.size():
			_show_pot_prize_labels()
			_sfx(&"pack_confirm")
			if not await _pot_step(POT_PRIZE_HOLD, launched):
				return false
			table_screen.set_pit_prize_labels([])
			_pot_stamps_home()
			_pot_take["shelf"] = []
			if not await _pot_step(PotLootBody.TAKE_TIME, launched):
				return false
	_show_pot_prize_labels()
	_sfx(&"pack_confirm")
	return await _pot_step(POT_PRIZE_HOLD, launched)

## Diese Stücke steigen aus dem Becken aufs offene Glas; gesammeltes Geld nimmt seine Quellen mit.
func _pot_raise(risen: Array, launched: GameRun) -> bool:
	var rise := PotLootBody.RISE_TIME + PotLootBody.RISE_STAGGER * float(risen.size())
	pot_floor.open_glass(rise + 0.2)
	var gone := {}
	for item: Dictionary in risen:
		for source: Dictionary in item.get("from", [item]):
			gone[PotLootBody.key_of(source)] = true
	_pot_take["loot"] = (_pot_take["loot"] as Array).filter(func(item: Dictionary) -> bool:
		return not gone.has(PotLootBody.key_of(item)))
	_pot_take["shelf"] = risen.duplicate()
	_sfx(&"part_move")
	return await _pot_step(rise, launched)

## Alle Gems verschmelzen über der Mitte zum Licht.
func _pot_merge(worth: int, before: Dictionary, launched: GameRun) -> bool:
	pot_blob.global_position = pot_floor.merge_world()
	_pot_shown = run.pot_state()
	_pot_shown["gems"] = Pot.empty_gems()
	pot_floor.seat(_pot_shown)
	pot_floor.merge()
	_sfx(&"pack_open")
	var lead := PotFloorBody.MERGE_GATHER.x + 0.3
	if not await _pot_step(lead, launched):
		return false
	pot_blob.seat({"mode": PotBlobBody.MODE_GLOW, "value": worth, "gems": before.get("gems", {})})
	return await _pot_step(PotFloorBody.MERGE_END - lead, launched)

## Das Licht wirft einen Gewinn auf Platz slot der Reihen; die Zeile der Gewinntafel zählt herunter.
func _pot_eject(prize: Dictionary, slot: int, serial: int, left: int, worth: int, before: Dictionary) -> void:
	var tier := int(prize.get("tier", 0))
	var row := PotPrize.TIERS.find(tier)
	if row >= 0:
		(_pot_take["counts"] as Array)[row] = maxi(int(_pot_take["counts"][row]) - 1, 0)
		_pot_take["take_value"] = maxi(int(_pot_take["take_value"]) - PotPrize.price(PotPrize.TIERS[row]), 0)
	(_pot_take["shelf"] as Array).append(prize)
	pot_loot.seat(_pot_loot_state())
	pot_blob.seat({"mode": PotBlobBody.MODE_EJECT, "value": left - PotPrize.price(tier), "from_value": left,
		"full": worth, "gems": before.get("gems", {}), "target": pot_loot.shelf_slot_world(slot),
		"tint": Pack.rarity_color(tier), "serial": serial})
	_sfx(&"ui_click")

## Wartet einen Schritt; ein Klick springt ans Ende (der Rest der Folge entfällt), ein Abbruch räumt hart.
func _pot_step(seconds: float, launched: GameRun) -> bool:
	if not _pot_skip:
		await _pot_wait(seconds, launched)
	if not _pot_alive(launched):
		if run == launched:
			_pot_ceremony_hard()
		return false
	if _pot_skip:
		_pot_ceremony_hard()
		return false
	return true

## Folge 5 und 6: Riegel ins Lager, Module bleiben in der Grube-Reihe, Charms stehen schon im Projektor;
## was vom Licht bleibt, fällt als Gems aus dem Einlauf zurück.
func _pot_send_home(receipt: Dictionary) -> void:
	table_screen.set_pit_prize_labels([])
	_pot_stamps_home()
	_keep_pot_parts(receipt.get("parts", []))
	_release_pot_money()
	_play_pit_energy_volley(int(receipt.get("energy", 0)))
	_pot_take["shelf"] = []
	var left_state := run.pot_state()
	_pot_take["counts"] = PotPayTableView.counts_of(left_state)
	_pot_take["take_value"] = PotPayTableView.worth_of(left_state)
	if int(receipt.get("left", 0)) > 0 and not (receipt["prizes"] as Array).is_empty():
		pot_blob.seat({"mode": PotBlobBody.MODE_BURST, "value": int(receipt["left"]), "at": pot_floor.merge_world(),
			"gems": run.pot.gems.duplicate()})
		_pot_shown = run.pot_state()
		pot_floor.seat(_pot_shown)
		pot_floor.drop()
	else:
		pot_blob.seat({"mode": PotBlobBody.MODE_OFF}, true)
	_sfx(&"pack_confirm")

## Stempel und Seelen auf dem Glas fliegen ins Lager.
func _pot_stamps_home() -> void:
	var workshop: WorkshopView = table_screen.workshop_window
	for point: Dictionary in pot_loot.shelf_points():
		var item: Dictionary = point["item"]
		if String(item.get("kind", "")) in [PotPrize.ITEM_STAMP, PotPrize.ITEM_SOUL]:
			var pack: Pack = item["pack"]
			if pack != null and _pot_withheld.has(pack.pack_uid):
				_pot_withheld.erase(pack.pack_uid)
				_fly_pack_to_store(workshop, pack.pack_uid, table_screen.world_to_pixel(point["at"]),
					StampStick.tint_of(pack))

## Die Module vom Glas bleiben als DIESELBEN Körper liegen: die Grube-Reihe übernimmt sie (from_pot).
func _keep_pot_parts(parts: Array) -> void:
	var bodies := pot_loot.release_parts()
	# Module früherer Gruppen sind schon vom Glas: sie erscheinen in der Reihe, die Körper gehören den letzten Teilen.
	var early := maxi(parts.size() - bodies.size(), 0)
	for k in early:
		if run.pending_parts.has(parts[k]):
			_free_pit_body(_pit_part_bodies.get(parts[k]))
			_pit_part_bodies[parts[k]] = _spawn_pit_part(parts[k], _pit_part_rest(k, parts.size()))
	parts = parts.slice(early)
	for k in bodies.size():
		var body := bodies[k]
		var at: Vector3 = body.get_meta("loot_at")
		add_child(body)
		body.global_position = at if early == 0 else _pit_part_rest(early + k, early + parts.size())
		body.global_rotation = Vector3.ZERO
		if k < parts.size() and run.pending_parts.has(parts[k]):
			_free_pit_body(_pit_part_bodies.get(parts[k]))
			_pit_part_bodies[parts[k]] = body
		else:
			body.queue_free()

## Unter jedem Stück auf dem Glas sein Name in der Farbe seiner Seltenheit.
func _show_pot_prize_labels() -> void:
	var ppw := table_screen.pixels_per_world()
	var entries: Array = []
	for point: Dictionary in pot_loot.shelf_points():
		var item: Dictionary = point["item"]
		var foot: Vector2 = point["foot"]
		var under := (point["at"] as Vector3) - Vector3(foot.x * 0.5 + POT_LABEL_GAP, 0.0, 0.0)
		entries.append({"text": PotPayTableView.item_name(item), "color": Pack.rarity_color(int(item.get("tier", 0))),
			"center": table_screen.world_to_pixel(under), "width": float(point["width"]) * ppw})
	table_screen.set_pit_prize_labels(entries)

## Der harte Weg der Zeremonie: Licht aus, Beute und Namen fort, Schale und Tafel auf ihrem Stand,
## zurückgehaltene Stempel landen; gebucht wird hier nichts.
func _pot_ceremony_hard() -> void:
	_pot_holding = false
	_pot_skip = false
	if pot_blob != null:
		pot_blob.seat({"mode": PotBlobBody.MODE_OFF}, true)
	if pot_floor != null and run != null:
		_pot_shown = run.pot_state()
		pot_floor.seat(_pot_shown)
		pot_floor.settle_hard()
	_pot_take_hard()

## Beute, Namen, Tafel und zurückgehaltene Stempel auf den gebuchten Stand.
func _pot_take_hard() -> void:
	_pot_take = {}
	_release_pot_money()
	if table_screen != null:
		table_screen.set_pit_prize_labels([])
		if table_screen.pot_table_window != null:
			table_screen.pot_table_window.seat(_pot_shown)
			table_screen.pot_table_window.settle_hard()
		var workshop: WorkshopView = table_screen.workshop_window
		for uid in _pot_withheld:
			var pack := run.pack_by_uid(uid) if run != null else null
			_land_pack_in_store(workshop, uid, StampStick.tint_of(pack) if pack != null else CasinoStyle.CREAM)
	_pot_withheld.clear()
	if pot_loot != null and pot_floor != null:
		pot_loot.seat(_pot_loot_state(), true)

## Modal, solange der Topf genommen wird: ein Klick springt ans Ende.
func _handle_pot_payout_input(event: InputEvent) -> void:
	var button := event as InputEventMouseButton
	if button == null or not button.pressed or button.button_index != MOUSE_BUTTON_LEFT:
		return
	_pot_skip = true

## Läßt das gehaltene Geld als Licht von der Grube ins Tray fahren (idempotent).
func _release_pot_money() -> void:
	if not _pot_money_held:
		return
	_pot_money_held = false
	if run == null or run.money == _shown_money:
		return
	if table_screen != null and pot_floor != null:
		_money_comet_origin = table_screen.world_to_pixel(pot_floor.merge_world())
	_on_money_changed(run.money)
	_money_comet_origin = Vector2.INF

## Bucht Beute und Gewinne (Buchung vor dem Licht); Stempel und Seelen bleiben zurückgehalten, bis sie
## vom Glas ins Lager fliegen, das Geld, bis die Chips gehen (_release_pot_money).
func _book_pot_take() -> Dictionary:
	_pot_money_held = true
	var receipt := run.take_pot()
	if receipt.is_empty():
		_sfx(&"ui_denied")
		return receipt
	_ledger_money("pot", "Topf", int(receipt.get("money", 0)))
	_ledger_energy(int(receipt.get("energy", 0)))
	var workshop: WorkshopView = table_screen.workshop_window
	if workshop != null and is_instance_valid(workshop):
		for uid in receipt.get("uids", []):
			workshop.expect_pack_delivery(int(uid))
			_pot_withheld.append(int(uid))
	return receipt

## Die normale Runde ist geschafft (gebucht): der Wartungsvertrag zahlt als Licht von der Grube.
func _play_round_cleared_income(receipt: Dictionary) -> void:
	if int(receipt.get("money", 0)) > 0:
		_ledger_money("pot_keep", "Wartungsvertrag", int(receipt["money"]))
		_sfx(&"energy_gain")

## Der Deal des Aufschiebens (gebucht): der Vorschuß rollt ein wie eine Hand, der Hebel pulst den Topf.
func _play_deal(deal: Dictionary) -> void:
	var receipt: Dictionary = deal.get("receipt", {})
	if not receipt.is_empty():
		_play_pot_deposits([receipt] as Array[Dictionary])
	if not deal.is_empty() and pot_floor != null:
		pot_floor.pulse()

## Der fünfte Boss ist geschlagen: das eigene Ende am Titel, wie die Niederlage.
func _show_run_won() -> void:
	phase = Phase.GAME_OVER
	shop_reopen_allowed = false
	if payout_ledger != null and table_screen != null:
		table_screen.hub.fade_page_out(payout_ledger)
	_set_gameplay_ui_visible(false)
	_sfx(&"round_won")
	if title_view == null:
		game_over_label.text = "Lauf gewonnen in %d Runden." % run.round_number
		game_over_panel.visible = true
		return
	title_view.show_run_won(run.round_number, run.best_hand)
	table_screen.hub.fade_page_in(title_view)
	camera_rig.show_title()

# --- Die Wahl nach dem Boss: Expansion (Boss 1–2), seltener Patch (Boss 3) oder Firmware (Boss 4) ---
# Die Angebote fahren als echte Körper aus dem Grubenboden; gebucht wird mit EINSTECKEN, dann fliegt
# der gewählte im Trage-Bogen an seinen Platz im Feld, die übrigen sinken.

const CHOICE_RISE := 2.6
const CHOICE_RISE_TIME := 0.7
const CHOICE_STAGGER := 0.16
const CHOICE_SINK_TIME := 0.45
const CHOICE_ARC_TIME := 1.0
const CHOICE_ARC_HUMP := 5.0
const CHOICE_HOVER_LIFT := 0.25
const CHOICE_PICK_LIFT := 0.55
const CHOICE_LINGER := 0.9
var rig_choice_view: ExpansionChoiceView
## {firmware, offers: Array (ids bzw. Patches), bodies: Array[Node3D], confirmed, skip, tweens} oder {}.
var _rig_choice: Dictionary = {}

func _rig_choice_open() -> bool:
	return not _rig_choice.is_empty()

## Nach einem Boss-Sieg hält die Runde, bis der Spieler eingesteckt hat; ohne Angebot geht es weiter.
func _boss_choice_hold() -> void:
	if run == null or table_screen == null:
		return
	if run.expansion_offers.is_empty() and run.firmware_offers.is_empty():
		return
	var launched := run
	camera_rig.zoom_to(CameraRig.Mode.PIT)
	await get_tree().create_timer(CameraRig.ZOOM_DURATION).timeout
	if run != launched or phase != Phase.PAYOUT:
		return
	_open_rig_choice()
	if not await _rig_choice_wait(CHOICE_RISE_TIME + CHOICE_STAGGER * 2.0, launched):
		_rig_choice_hard()
		return
	while _rig_choice_alive(launched):
		var index := int(_rig_choice["confirmed"])
		if index < 0:
			await get_tree().process_frame
			continue
		_rig_choice["confirmed"] = -1
		if await _book_rig_choice(index, launched):
			break
	_rig_choice_hard()

func _rig_choice_alive(launched: GameRun) -> bool:
	return run == launched and phase == Phase.PAYOUT and not _rig_choice.is_empty()

## Wartet seconds ab; ein Klick (skip) springt alle laufenden Fahrten ans Ende. false = Abbruch.
func _rig_choice_wait(seconds: float, launched: GameRun) -> bool:
	var left := seconds
	while left > 0.0 and _rig_choice_alive(launched):
		if bool(_rig_choice.get("skip", false)):
			_rig_choice["skip"] = false
			for t: Tween in _rig_choice["tweens"]:
				if t.is_valid() and t.is_running():
					t.custom_step(60.0)
			return _rig_choice_alive(launched)
		await get_tree().process_frame
		left -= get_process_delta_time()
	return _rig_choice_alive(launched)

func _rig_choice_tween() -> Tween:
	var t := create_tween()
	(_rig_choice["tweens"] as Array).append(t)
	return t

## Die Karte auf dem Grubenboden und die Körper darunter; sie steigen gestaffelt durchs gedeckte Glas.
const CHOICE_BOTTOM_COVER := 0.04

func _open_rig_choice() -> void:
	var firmware := run.expansion_offers.is_empty()
	var offers: Array = run.firmware_offers.duplicate() if firmware else run.expansion_offers.duplicate()
	if rig_choice_view == null:
		rig_choice_view = ExpansionChoiceView.new()
		rig_choice_view.name = "ExpansionChoice"
		table_screen.add_child(rig_choice_view)
		rig_choice_view.confirmed.connect(func(i: int) -> void:
			if not _rig_choice.is_empty():
				_rig_choice["confirmed"] = i)
		rig_choice_view.selected.connect(func(_i: int) -> void: _sfx(&"ui_click"))
	var pit := _pit_screen_rect()
	var card := _pit_card_rect(pit.size.x * PIT_FLOOR_INSET * 0.5)
	rig_choice_view.position = card.position
	rig_choice_view.size = card.size
	# Der Rahmen von Grube und Hub deckt aus der Grubenkamera den unteren Rand: die Karten enden darüber.
	rig_choice_view.size.y -= pit.size.y * CHOICE_BOTTOM_COVER
	var ppw := table_screen.pixels_per_world()
	var core := ExpansionBody.core_bounds()
	var body_world := PatchTileBody.INRADIUS * 2.0 if firmware else core.size.x
	var entries: Array = []
	for offer in offers:
		entries.append(_firmware_choice_entry(offer) if firmware else _expansion_choice_entry(String(offer)))
	rig_choice_view.open(entries, body_world * ppw, firmware, run.bosses_beaten)
	_rig_choice = {"firmware": firmware, "offers": offers, "bodies": [], "confirmed": -1, "skip": false, "tweens": []}
	for i in offers.size():
		var node: Node3D
		if firmware:
			var tile := PatchTileBody.new()
			add_child(tile)
			var patch: Patch = offers[i]
			tile.setup(_patch_tile_spec(patch))
			node = tile
		else:
			var body := ExpansionBody.new()
			body.set_meta("expansion", String(offers[i]))
			add_child(body)
			body.core_only = true
			body.seat({"id": String(offers[i])}, true)
			node = body
		node.name = "ChoiceBody%d" % i
		var rest := table_screen.pixel_to_world(rig_choice_view.body_center_px(i))
		rest.y = DicePit.FLOOR_TOP + LiftShaftView.FLOOR_CLEAR
		node.set_meta("rest", rest)
		node.global_position = rest - Vector3(0.0, CHOICE_RISE, 0.0)
		(_rig_choice["bodies"] as Array).append(node)
		var t := _rig_choice_tween()
		t.tween_interval(CHOICE_STAGGER * i)
		t.tween_property(node, "global_position", rest, CHOICE_RISE_TIME) \
			.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	_sfx(&"pack_open")

func _expansion_choice_entry(id: String) -> Dictionary:
	return {"title": Expansion.name_of(id), "text": Expansion.RULES.get(id, "")}

func _firmware_choice_entry(patch: Patch) -> Dictionary:
	var warn := ""
	var conflicts := run.rig.firmware_conflicts(patch.id)
	if not conflicts.is_empty():
		var names: Array[String] = []
		for c in conflicts:
			names.append(Patch.name_of(c))
		warn = "Steckt schon und wirkt dann nicht mehr: %s" % ", ".join(names)
	var e := run.rig.get_expansion(patch.expansion)
	if e != null and e.is_full():
		warn = ("%s\n" % warn if warn != "" else "") + "Alle Plätze belegt: du wählst den Patch, der weicht."
	var sub := "Firmware für %s" % Expansion.name_of(patch.expansion) if patch.is_firmware \
		else "%s · %s" % [patch.rarity_label(), Expansion.name_of(patch.expansion)]
	return {"title": patch.display_name, "sub": sub, "text": patch.text(), "warn": warn}

## EINSTECKEN: erst buchen, dann fliegen. Bricht die Platzwahl ab, liegt die Wahl wieder offen (false).
func _book_rig_choice(index: int, launched: GameRun) -> bool:
	var firmware := bool(_rig_choice["firmware"])
	var offers: Array = _rig_choice["offers"]
	if index < 0 or index >= offers.size():
		return false
	var before := run.expansion_field_state()
	var place := -1
	var slot := -1
	if firmware:
		var patch: Patch = offers[index]
		if run.patch_refusal(patch, -1) != "":
			rig_choice_view.visible = false
			slot = await _pick_patch_slot(patch.expansion)
			if not _rig_choice_alive(launched):
				return true
			rig_choice_view.visible = true
			if slot < 0:
				camera_rig.zoom_to(CameraRig.Mode.PIT)
				return false
		if not run.take_firmware(index, slot):
			_sfx(&"ui_denied")
			return false
		place = run.rig.owned_ids().find(patch.expansion)
		if slot < 0:
			var e := run.rig.get_expansion(patch.expansion)
			slot = e.slots.find(patch) if e != null else 0
	else:
		var id := String(offers[index])
		if not run.take_expansion(id):
			_sfx(&"ui_denied")
			return false
		place = run.rig.owned_ids().find(id)
	_sfx(&"pack_confirm")
	_field_hold = before
	await _fly_rig_choice(index, place, slot, launched)
	_field_hold = []
	if run == launched and expansion_field != null:
		expansion_field.seat(_expansion_field_state(), not firmware)
	await _rig_choice_wait(CHOICE_LINGER, launched)
	return true

## Der gewählte Körper fliegt im Trage-Bogen ans Feld, die übrigen sinken zurück unter das Glas.
func _fly_rig_choice(index: int, place: int, slot: int, launched: GameRun) -> void:
	var bodies: Array = _rig_choice["bodies"]
	var firmware := bool(_rig_choice["firmware"])
	rig_choice_view.visible = false
	for i in bodies.size():
		if i == index:
			continue
		var other: Node3D = bodies[i]
		var t := _rig_choice_tween()
		t.tween_property(other, "global_position", (other.get_meta("rest") as Vector3) - Vector3(0.0, CHOICE_RISE, 0.0),
			CHOICE_SINK_TIME).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_CUBIC)
		t.tween_callback(other.hide)
	if expansion_field == null or place < 0:
		return
	var chosen: Node3D = bodies[index]
	var from := chosen.global_position
	var to := expansion_field.slot_world(place, slot) if firmware else expansion_field.place_world(place)
	if firmware:
		to.y -= PatchTileBody.HEIGHT
	camera_rig.zoom_to(RIG_STATION)
	var arc := _rig_choice_tween()
	arc.tween_method(func(u: float) -> void:
		chosen.global_position = from.lerp(to, u) + Vector3.UP * CHOICE_ARC_HUMP * 4.0 * u * (1.0 - u),
		0.0, 1.0, CHOICE_ARC_TIME).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_SINE)
	if not firmware:
		var lid := ExpansionBody.OPEN_TIME + 0.15
		var lid_wait := _rig_choice_tween()
		lid_wait.tween_interval(maxf(0.0, CHOICE_ARC_TIME - lid))
		lid_wait.tween_callback(func() -> void:
			if run == launched:
				expansion_field.open_lid(place))
	await _rig_choice_wait(CHOICE_ARC_TIME, launched)
	chosen.hide()

## Der harte Weg: Karte zu, Körper fort, Feld auf dem gebuchten Stand.
func _rig_choice_hard() -> void:
	if not _rig_choice.is_empty():
		for t: Tween in _rig_choice["tweens"]:
			if t.is_valid():
				t.kill()
		for node: Node3D in _rig_choice["bodies"]:
			if is_instance_valid(node):
				node.queue_free()
	_rig_choice = {}
	_field_hold = []
	if rig_choice_view != null:
		rig_choice_view.close()

## Modal: Bewegung und Klick gehen auf die Karte; jeder andere Klick springt die Fahrten ans Ende.
func _handle_rig_choice_input(event: InputEvent) -> void:
	if event is InputEventMouse and _forward_screen_mouse(event):
		return
	var button := event as InputEventMouseButton
	if button == null or not button.pressed or button.button_index != MOUSE_BUTTON_LEFT:
		return
	var pixel := _screen_pixel(button.position)
	var column := rig_choice_view.column_at(pixel) if rig_choice_view != null and rig_choice_view.visible else -1
	if column >= 0:
		rig_choice_view.pick(column)
		return
	_rig_choice["skip"] = true

## Je Bild: Hover der Spalten; die überfahrene Wabe hebt sich etwas, die gewählte mehr.
func _sync_rig_choice() -> void:
	if _rig_choice.is_empty() or rig_choice_view == null or not rig_choice_view.visible:
		return
	rig_choice_view.hover_at(_screen_pixel(get_viewport().get_mouse_position()))
	for t: Tween in _rig_choice["tweens"]:
		if t.is_valid() and t.is_running():
			return
	var bodies: Array = _rig_choice["bodies"]
	var dt := get_process_delta_time()
	for i in bodies.size():
		var node: Node3D = bodies[i]
		var lift := CHOICE_PICK_LIFT if i == rig_choice_view.picked else (CHOICE_HOVER_LIFT if i == rig_choice_view.hovered else 0.0)
		var want: Vector3 = (node.get_meta("rest") as Vector3) + Vector3.UP * lift
		node.global_position = node.global_position.lerp(want, 1.0 - exp(-dt * 10.0))

# --- Expansions am Tisch: Ansage, Marken, ZURÜCK, Schulden, Tooltip, Zeremonien ---

const CALL_TITLE := "ANSAGE"
const MONO_TITLE := "MONOCHROM"
const CALL_SUB := "KOMBINATION WÄHLEN"
const CALL_FLAG_TIME := 2.8
const UNDO_TEXT := "ZURÜCK"
## Quelle der Zähl-Kometen aus dem Feld (läuft über die Leiste der Grube, ohne Grubenpuls).
const RIG_SOURCE := "expansion"
const RIG_SHOUT_SCALE := 2.2
const RIG_FIRE_GAP := 0.1
const RECURSION_COLOR := Color("b8f0ff")
## So viele halbe Würfelkanten unter der Mitte der Würfelreihe beginnt das Datenblatt (Vorderseite samt Fuge).
const SHEET_DICE_CLEAR := 1.7
## Den untersten Rand der Grube deckt aus der Grubenkamera der Rahmen (Anteil der Grubenhöhe).
const SHEET_BOTTOM_COVER := 0.02
var _call_draft: Array[String] = []
## key -> {text, color, until}: Treffer und Fehlschuß der Ansage stehen kurz an der Marke.
var _call_flags: Dictionary = {}
var _undo_button: Button
var _debt_sign: Label3D
## Das DATENBLATT des Felds auf dem Grubenboden; „place:slot“ unter dem Zeiger oder "".
var expansion_sheet: ExpansionSheetView
var _sheet_key := ""
## Nur für Sichtproben im Fenster außerhalb des Bildschirms: Zeiger des Datenblatts (x < 0 = echte Maus).
var probe_pointer := Vector2(-1.0, -1.0)
var _shown_wrap := ""

## Prognose wartet auf ihre Ansage: änderbar bis zum ersten Wurf der Runde.
func _call_live() -> bool:
	return run != null and run.call_needed() > 0 and not run.rig_round_thrown and phase == Phase.IDLE \
		and not _boss_waits() and not has_rolled_current_hand

## Monochrom wählt einmal, sobald die Firmware steckt.
func _mono_live() -> bool:
	return run != null and run.monochrome_pending() and (phase == Phase.IDLE or phase == Phase.SHOP)

func _call_open() -> bool:
	return _call_live() or _mono_live()

## Steht die Ansage? Sonst fällt der erste Wurf nicht.
func _call_complete() -> bool:
	if run == null:
		return true
	if run.monochrome_pending():
		return false
	var need := run.call_needed()
	return need == 0 or run.rig_round_thrown or (not run.call_pending() and _call_draft.size() == need)

## Ein Klick auf einen Kombi-Chip sagt an (Grube oder Kombinationen-Station).
func _try_rig_call_click(screen_pos: Vector2) -> bool:
	if not _call_open() or camera_rig.free_camera or camera_rig.is_animating:
		return false
	if not is_pit_focused and camera_rig.mode != CameraRig.Mode.COMBOS:
		return false
	var pick := _part_pick_at(screen_pos)
	if pick.is_empty() or int(pick.get("slot", -1)) >= 0:
		return false
	var key := String(pick["key"])
	if _mono_live():
		if run.choose_monochrome(key):
			_sfx(&"pack_confirm")
			_flag_call([key], "MONOCHROM ×" + Patch.number(ExpansionRig.MONO_FACTOR), RigTable.CALL_COLOR)
		else:
			_sfx(&"ui_denied")
		return true
	var need := run.call_needed()
	var draft := RigTable.toggle_call(_call_draft, key, need)
	if draft.size() == need and not run.announce(draft):
		_sfx(&"ui_denied")
		return true
	_call_draft = draft
	_sfx(&"pack_confirm" if draft.size() == need else &"ui_click")
	_refresh_ui()
	return true

func _flag_call(keys: Array, text: String, color: Color) -> void:
	var until := Time.get_ticks_msec() * 0.001 + CALL_FLAG_TIME
	for k in keys:
		_call_flags[String(k)] = {"text": text, "color": color, "until": until}

## Je Bild: Marken der Ansage an den Chips, ZURÜCK, Schulden-Schild, Datenblatt des Felds, Wraparound.
func _sync_rig_marks() -> void:
	if run == null or table_screen == null:
		return
	if run.rig_round_thrown and run.call_needed() > 0:
		_call_draft.assign(run.rig.calls)
	_sync_call_marks()
	_sync_undo_button()
	_sync_debt_sign()
	_sync_expansion_sheet()
	var wrap := var_to_str(run.last_wraparound) if not run.last_wraparound.is_empty() else ""
	if wrap != _shown_wrap:
		_shown_wrap = wrap
		if wrap != "":
			_rig_shout(Expansion.OVERFLOW, "WRAPAROUND", CasinoStyle.GREEN)
			hand_note = " · ".join(RigTable.round_begin_notes({}, run.last_wraparound))

## Die Plakette der Ansage steht am Chip selbst (Rahmen und Schild), auch während die Hand läuft.
func _sync_call_marks() -> void:
	var wanted := {} if log_open else RigTable.call_marks(run, _call_draft)
	var now := Time.get_ticks_msec() * 0.001
	for key in _call_flags.keys():
		if float(_call_flags[key]["until"]) < now:
			_call_flags.erase(key)
		else:
			wanted[key] = _call_flags[key]
	for key: String in combo_chips:
		var chip: ComboChipView = combo_chips[key]
		if wanted.has(key):
			chip.set_call(String(wanted[key]["text"]), wanted[key]["color"])
		else:
			chip.set_call("", Color.WHITE)

## ZURÜCK steht in der Grube, solange die Firmware Undo den letzten Neuwurf zurücknehmen darf.
func _sync_undo_button() -> void:
	var roll := table_screen.roll_action_button
	var show := roll != null and is_pit_focused and phase == Phase.IDLE and gameplay_ui_state_visible \
		and not log_open and has_rolled_current_hand and run.undo_available() and roll.is_visible_in_tree()
	if show and _undo_button == null:
		_undo_button = Button.new()
		_undo_button.name = "UndoButton"
		_undo_button.text = UNDO_TEXT
		_undo_button.focus_mode = Control.FOCUS_NONE
		_undo_button.pressed.connect(_on_undo_pressed)
		table_screen.add_child(_undo_button)
	if _undo_button == null:
		return
	_undo_button.visible = show
	if not show:
		return
	var h := roll.size.y
	var u := h / 4.0
	if not _undo_button.has_meta("u") or not is_equal_approx(float(_undo_button.get_meta("u")), u):
		_undo_button.set_meta("u", u)
		HubView.style_steel_button(_undo_button, RigTable.CALL_COLOR, u)
		_undo_button.add_theme_font_size_override("font_size", int(roll.get_theme_font_size("font_size")))
	_undo_button.size = Vector2(h * 2.4, h)
	# Über dem Neuwurf, rechtsbündig: rechts daneben endet die Grube.
	_undo_button.position = roll.global_position + Vector2(roll.size.x - h * 2.4, -h * 1.35)

func _undo_button_hit(pixel: Vector2) -> bool:
	return _undo_button != null and _undo_button.visible \
		and Rect2(_undo_button.position, _undo_button.size).has_point(pixel)

## Undo von Hand: kostet nichts; die Gems bleiben, die Würfel gleiten zurück.
func _on_undo_pressed() -> void:
	if run == null or phase != Phase.IDLE or not run.undo_available():
		return
	if run.undo_reroll().is_empty():
		return
	_restore_before_reroll()
	_rig_shout(Expansion.ROLLBACK, "UNDO", RigTable.CALL_COLOR)
	hand_note = "Undo: Der Neuwurf ist zurückgenommen."
	_refresh_ui()

## Schulden stehen rot über dem leeren Chip-Tray, samt Rahmen.
func _sync_debt_sign() -> void:
	var window: Control = table_screen.treasure_window
	var debt := run.money < 0 and window != null and not log_open
	if debt and _debt_sign == null:
		_debt_sign = StationParts.label(self, "DebtSign", "", Vector3.ZERO, 0.8, CasinoStyle.RED)
		_debt_sign.font_size = 96
		_debt_sign.pixel_size = 0.8 / 96.0
		_debt_sign.outline_size = 24
		_debt_sign.outline_modulate = Color(0.0, 0.0, 0.0, 0.9)
	if _debt_sign == null:
		return
	_debt_sign.visible = debt
	if debt:
		_debt_sign.text = HubView.money_text(run.money, run.credit_limit())
		_debt_sign.global_position = table_screen.pixel_to_world(window.position + window.size * 0.5) + Vector3.UP * 0.9

## Das Datenblatt von jeder Station, an der das Feld zu sehen ist: der Zeiger über Maschine oder Kachel legt es
## auf den Grubenboden. Während der Platzwahl steht es für die wählende Maschine, mit der Frage als Kopf.
func _sync_expansion_sheet() -> void:
	var data := {}
	var key := ""
	if expansion_field != null and table_screen.pit_window != null and _rig_choice.is_empty() \
			and not camera_rig.is_animating and camera_rig.mode != CameraRig.Mode.TITLE and not log_open \
			and not _part_install_forced() and not _pack_choice_modal() and not _pot_holding:
		var hit := {}
		var mouse := probe_pointer if probe_pointer.x >= 0.0 else get_viewport().get_mouse_position()
		var point = _mouse_on_plane(mouse, PatchTileBody.HEIGHT)
		if point != null:
			hit = expansion_field.hit(point)
		if not _slot_pick.is_empty():
			var place := int(_slot_pick["place"])
			var slot := int(hit.get("slot", -2)) if int(hit.get("place", -1)) == place else -2
			if not (_slot_pick["allowed"] as Array).has(slot):
				slot = -2
			data = RigTable.sheet(run, place, -1, SLOT_PICK_TITLE)
			data["hint"] = SLOT_PICK_SUB
			data["focus"] = slot
			key = "pick:%d:%d" % [place, slot]
		elif not hit.is_empty():
			data = RigTable.sheet(run, int(hit["place"]), int(hit["slot"]))
			key = "%d:%d" % [int(hit["place"]), int(hit["slot"])]
	if data.is_empty():
		_sheet_key = ""
		if expansion_sheet != null:
			expansion_sheet.hide_sheet()
		return
	if expansion_sheet == null:
		expansion_sheet = ExpansionSheetView.new()
		expansion_sheet.name = "ExpansionSheet"
		table_screen.add_child(expansion_sheet)
	if key != _sheet_key:
		# Über Boss-Karte und Grubenschildern: nur, solange der Zeiger auf dem Feld liegt.
		table_screen.move_child(expansion_sheet, -1)
		_sheet_key = key
	var rect := _expansion_sheet_rect()
	expansion_sheet.position = rect.position
	expansion_sheet.size = rect.size
	expansion_sheet.show_sheet(data)

## Das Blatt liegt unter der Würfelreihe am oberen Rand bis zum Rand, den der Rahmen aus der Grubenkamera
## deckt; nur solange Wurf oder Zählung die Würfel in der Mitte halten, beginnt es unter der mittleren Reihe.
func _expansion_sheet_rect() -> Rect2:
	var pit := Rect2(table_screen.pit_window.position, table_screen.pit_window.size)
	var raised := pit_row.raised or _pit_row_shiftable() or not _pit_dice_lie()
	return ExpansionSheetView.floor_rect(pit, _pit_row_low_px(raised), pit.size.x * PIT_FLOOR_INSET,
		pit.size.y * SHEET_BOTTOM_COVER)

## Solange das Blatt steht, weichen Knöpfe, Regel, Hand und Lockruf der Grube.
func _sheet_hides_pit() -> bool:
	return expansion_sheet != null and expansion_sheet.hides_pit_captions()

## Der harte Weg beim Laufwechsel.
func _rig_hard() -> void:
	_call_draft.clear()
	_call_flags.clear()
	for key: String in combo_chips:
		(combo_chips[key] as ComboChipView).set_call("", Color.WHITE)
	_shown_wrap = ""
	if _undo_button != null:
		_undo_button.visible = false
	_sheet_key = ""
	if expansion_sheet != null:
		expansion_sheet.hide_sheet()

## Die Maschine (und ihr Patch) blitzt; liefert den Display-Punkt, an dem ihr Licht startet.
func _rig_flash(expansion_id: String, patch_id := "") -> Vector2:
	var center := table_screen.pit_window.position + table_screen.pit_window.size * 0.5
	if run == null or expansion_field == null:
		return center
	var place := run.rig.owned_ids().find(expansion_id)
	if place < 0:
		return center
	var slot := RigTable.patch_slot(run.rig, expansion_id, patch_id)
	expansion_field.flash(expansion_id, -1)
	if slot >= 0:
		expansion_field.flash(expansion_id, slot)
	return table_screen.world_to_pixel(expansion_field.slot_world(place, slot))

## Großes Wort mitten in der Grube, die Maschine blitzt.
func _rig_shout(expansion_id: String, text: String, color: Color) -> void:
	if table_screen == null:
		return
	_rig_flash(expansion_id)
	var center := table_screen.pit_window.position + table_screen.pit_window.size * 0.5
	table_screen.spawn_gain_number(center, text, color, RIG_SHOUT_SCALE, true)

## Hot-Swap-Guthaben der liegenden Hand für die Regel-Zeile der Grube ("" = keins).
func _rig_carry_note() -> String:
	if run == null or not has_rolled_current_hand or not run.rig.has(Expansion.HOT_SWAP):
		return ""
	var carry := run.rig.carry
	var base := float(carry.get("base", 0.0))
	var mult := float(carry.get("mult", 0.0))
	var crits: Array = carry.get("crits", [])
	if is_zero_approx(base) and is_zero_approx(mult) and crits.is_empty():
		return ""
	var parts: Array[String] = []
	if not is_zero_approx(base):
		parts.append("+%s Basis" % Patch.number(snappedf(base, 0.1)))
	if not is_zero_approx(mult):
		parts.append("+%s Mult" % Patch.number(snappedf(mult, 0.1)))
	for c in crits:
		parts.append(ScoreBreakdown.format_mult(float(c)))
	return "  ·  Hot-Swap " + " ".join(parts)

## Hot-Swap feuert: je Würfel steigen Augen und Mult der abgegebenen Seite in die Anzeige.
func _play_rig_throw(result: Dictionary) -> void:
	var fires: Array = result.get("fires", [])
	if fires.is_empty() or table_screen == null:
		return
	_rig_flash(Expansion.HOT_SWAP)
	var launched := run
	for i in fires.size():
		var fire: Dictionary = fires[i]
		var slot := int(fire.get("slot", -1))
		if slot < 0 or slot >= dice.count():
			continue
		var fly := func() -> void:
			if run != launched or table_screen == null or not dice.roots[slot].visible:
				return
			var px := table_screen.world_to_pixel(dice.bodies[slot].global_position)
			if bool(fire.get("chained", false)):
				table_screen.spawn_gain_number(px, "↻", RECURSION_COLOR, 1.1, true)
			table_screen.spawn_gain_number(px, "+%d" % int(fire.get("base", 0)), TableScreen.TRAIL_BASE_COLOR, 1.0, true)
			table_screen.score_comet(px, RIG_SOURCE, "base")
			if not is_zero_approx(float(fire.get("mult", 0.0))):
				table_screen.spawn_gain_number(px + Vector2(0.0, 40.0), "+" + Patch.number(float(fire["mult"])),
					TableScreen.TRAIL_MULT_COLOR, 1.0, true)
				table_screen.score_comet(px, RIG_SOURCE, "mult")
			if not is_equal_approx(float(fire.get("crit", 1.0)), 1.0):
				table_screen.spawn_gain_number(px, ScoreBreakdown.format_mult(float(fire["crit"])), TableScreen.CRIT_COLOR, 1.2, true)
		if i == 0:
			fly.call()
		else:
			get_tree().create_timer(RIG_FIRE_GAP * i).timeout.connect(fly)

## Undo oder Rollback hat den Fumble zurückgenommen: Wort, Maschine, Crashdump/Diff, Fork.
func _play_rig_rescue(booking: Dictionary) -> void:
	var kind := String(booking.get("kind", ""))
	_rig_shout(Expansion.ROLLBACK, "ROLLBACK" if kind == "rollback" else "UNDO", RigTable.CALL_COLOR)
	var from := _rig_flash(Expansion.ROLLBACK)
	var base := float(booking.get("base", 0.0))
	var mult := float(booking.get("mult", 0.0))
	if base > 0.0:
		table_screen.spawn_gain_number(from, "Diff +%d Basis" % roundi(base), TableScreen.TRAIL_BASE_COLOR, 1.0, true)
	if mult > 0.0:
		table_screen.spawn_gain_number(from + Vector2(0.0, 50.0), "Crashdump +%s Mult" % Patch.number(mult),
			TableScreen.TRAIL_MULT_COLOR, 1.0, true)
	if bool(booking.get("fork", false)):
		hand_note += " Fork: der Block kommt am Ende der Runde noch einmal."

## Rundenbeginn der Expansions (gebucht in apply_round_start_charms): Licht aus der Maschine und eine Notiz.
func _play_rig_round_begin() -> void:
	if run == null or table_screen == null:
		return
	_play_leg_pot_clear()
	var report := run.rig_round_begin
	if report.is_empty():
		return
	if int(report.get("forgiven", 0)) + int(report.get("money", 0)) > 0:
		_rig_flash(Expansion.OVERFLOW, Patch.UNDERFLOW)
	if int(report.get("energy", 0)) > 0:
		_play_rebooking_energy(int(report["energy"]))
	if int(report.get("pot_added", 0)) > 0:
		var from := _rig_flash(Expansion.BACKUP, Patch.ARCHIVE)
		table_screen.press_meteor(from, table_screen.pit_window.position + table_screen.pit_window.size * 0.5,
			CasinoStyle.MONEY)
		_pot_shown = run.pot_state()
	var notes := RigTable.round_begin_notes(report, run.last_wraparound)
	if notes.is_empty():
		return
	_shown_wrap = var_to_str(run.last_wraparound) if not run.last_wraparound.is_empty() else ""
	# Der Rundenstart leert die Notiz danach noch; sie kommt im nächsten Takt.
	var note := " · ".join(notes)
	var launched := run
	(func() -> void:
		if run == launched and not has_rolled_current_hand:
			hand_note = note
			_refresh_ui()).call_deferred()

## Umbuchung: gebucht ist die Energie schon; je ⚡ ein Meteor von der Overflow-Maschine in die Akku-Bank.
func _play_rebooking_energy(count: int) -> void:
	var from := _rig_flash(Expansion.OVERFLOW, Patch.REBOOKING)
	var to := Vector2(_energy_bank_px.get_center().x, _energy_bank_px.end.y)
	var launched := run
	for i in mini(count, POT_ENERGY_LIGHTS):
		get_tree().create_timer(float(i) * POT_LIGHT_GAP).timeout.connect(func() -> void:
			if run != launched or table_screen == null:
				return
			var travel := table_screen.press_meteor(from, to, ENERGY_COMET_COLOR)
			get_tree().create_timer(maxf(travel, 0.05)).timeout.connect(func() -> void:
				if run == launched and energy_bank != null:
					energy_bank.pulse()))

var _leg_clear_shown := ""

## Live-System: die neue Etappe beginnt mit leerem Topf; die Ware stürzt einmal sichtbar weg.
func _play_leg_pot_clear() -> void:
	var mark := "%d:%d" % [run.get_instance_id(), run.bosses_beaten]
	if run.last_leg_pot_cleared.is_empty() or _leg_clear_shown == mark or pot_floor == null:
		return
	_leg_clear_shown = mark
	_rig_flash(Expansion.BACKUP, Patch.LIVE_SYSTEM)
	_rig_shout(Expansion.BACKUP, "LIVE-SYSTEM", CasinoStyle.RED)
	_pot_drops.clear()
	_pot_shown = run.pot_state()
	pot_floor.seat(_pot_shown)
	pot_floor.drain(run.last_leg_pot_cleared)

## Ein additiver Schritt einer Expansion in der Zählung: Maschine blitzt, Licht fährt in Basis und Mult.
func _play_rig_step(step: Dictionary) -> bool:
	var from := _rig_flash(String(step.get("expansion", "")), String(step.get("patch", "")))
	var b: float = step["base_after"]
	var m: float = step["mult_after"]
	var x := float(step.get("x", 1.0))
	if not is_equal_approx(x, 1.0):
		table_screen.spawn_gain_number(from, ScoreBreakdown.format_mult(x), TableScreen.CRIT_COLOR, 1.2)
		var crit_travel := _fire_score_light(from, RIG_SOURCE, ["mult"],
			func() -> void: table_screen.crit_pit_mult(b, m, x), TableScreen.CRIT_COLOR)
		return await _score_arrival_gap(crit_travel)
	var targets: Array[String] = []
	if float(step.get("base_add", 0)) != 0:
		targets.append("base")
	if not is_zero_approx(float(step.get("mult_add", 0.0))):
		targets.append("mult")
	if targets.is_empty():
		return true
	_spawn_score_gains(from, float(step.get("base_add", 0)), float(step.get("mult_add", 0.0)))
	var travel := _fire_score_light(from, RIG_SOURCE, targets, func() -> void: table_screen.update_pit_score(b, m))
	return await _score_arrival_gap(travel)

## Ein Schluß-Faktor auf die fertige Summe: Gewinn grün, Verlust rot; der Faktor 0 des Bootloaders
## läßt die Summe auf 0 fallen und schickt den Mult in die Maschine.
func _play_rig_final(step: Dictionary, clears_goal: bool, key: String) -> bool:
	var expansion := String(step.get("expansion", ""))
	var x := float(step.get("x", 1.0))
	var total_after := float(step.get("total_after", 0.0))
	var from := _rig_flash(expansion, String(step.get("patch", "")))
	var tint := RigTable.factor_tint(x)
	table_screen.spawn_gain_number(from, ScoreBreakdown.format_mult(x), tint, 1.4)
	if expansion == Expansion.PROGNOSE:
		var called: Array = [key] if x >= 1.0 else (run.rig.calls if not run.rig.calls.is_empty() else [run.autopilot_call()])
		_flag_call(called, ("TREFFER " if x >= 1.0 else "DANEBEN ") + ScoreBreakdown.format_mult(x), tint)
	if expansion == Expansion.BOOTLOADER and x < 1.0:
		var back := table_screen.score_route(from, RIG_SOURCE, "mult")
		back.reverse()
		var pulse := TracePulseView.new()
		table_screen.add_child(pulse)
		var travel_back := maxf(0.15, _polyline_length(back) / TableScreen.SCORE_PULSE_SPEED)
		pulse.setup(back, TableScreen.SCORE_MULT_COLOR, TableScreen.SCORE_PULSE_CORE, TableScreen.SCORE_PULSE_GLOW,
			travel_back, TableScreen.SCORE_COMET)
		table_screen.update_pit_total(total_after, clears_goal)
		return await _score_arrival_gap(travel_back)
	var travel := _fire_score_light(from, RIG_SOURCE, ["total"],
		func() -> void: table_screen.update_pit_total(total_after, clears_goal), tint)
	return await _score_arrival_gap(travel)

static func _polyline_length(path: PackedVector2Array) -> float:
	var sum := 0.0
	for i in range(1, path.size()):
		sum += path[i - 1].distance_to(path[i])
	return sum

## Shader: das Licht fährt von der Maschine an den Chip, der mit dem Einschlag gewachsen steht.
func _play_shader_growth(growth: Dictionary) -> void:
	if growth.is_empty() or table_screen == null:
		return
	var from := _rig_flash(Expansion.SHADER)
	var launched := run
	for k in growth:
		var key := String(k)
		if not combo_labels.has(key):
			_shader_held.erase(key)
			continue
		var add: Vector2 = growth[k]
		var to_px := _part_socket_px(key, -1)
		var travel := table_screen.press_meteor(from, to_px, TableScreen.TRAIL_MULT_COLOR)
		get_tree().create_timer(maxf(travel, 0.05)).timeout.connect(func() -> void:
			_shader_held.erase(key)
			if run != launched or table_screen == null:
				return
			_refresh_combo_display(key)
			if combo_chips.has(key):
				combo_chips[key].play_arrival_flash()
			if add.y > 0.0:
				table_screen.spawn_gain_number(to_px, "+" + Patch.number(snappedf(add.y, 0.01)), TableScreen.TRAIL_MULT_COLOR, 1.0, true)
			if add.x > 0.0:
				table_screen.spawn_gain_number(to_px + Vector2(0.0, 40.0), "+" + Patch.number(snappedf(add.x, 0.01)),
					TableScreen.TRAIL_BASE_COLOR, 1.0, true))

## Shader-Wachstum, das der Chip zeigt (ganze Zahlen; der Rest wächst unsichtbar weiter).
func _shader_shown(key: String) -> Vector2i:
	if run == null:
		return Vector2i.ZERO
	var g := run.shader_growth_of(key) - (_shader_held.get(key, Vector2.ZERO) as Vector2)
	return Vector2i(floori(g.x + 0.000001), floori(g.y + 0.000001))

## Shader-Zuwachs der laufenden Hand, solange sein Licht unterwegs ist (der Chip zeigt den alten Wert).
var _shader_held: Dictionary = {}

## Punkte der gewerteten Würfel (0 = keine Hand) und ihre Kombination für die Aufschrift „Nehmen“.
var _take_preview_score := 0.0
var _take_preview_key := ""

func _refresh_ui() -> void:
	_take_preview_score = 0.0
	_take_preview_key = ""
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
			_take_preview_score = float(hand["score"])
			_take_preview_key = String(hand["key"])
			if phase != Phase.SCORING:
				# Die Vorschau nennt Basis samt Augen: Basis × Mult = die Zahl am Chip.
				var preview := DiceScoring.base_and_mult(hand["key"], sel_values, run.charm_ids(),
					sel_materials, run.scoring_parts(), _score_ctx_for_slots(slots))
				table_screen.update_pit_score(preview[0], preview[1])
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
	var sets := _slot_essences()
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
func _animate_points_to(target: float, animate: bool = true) -> void:
	if points_tween:
		points_tween.kill()
	# INF interpoliert zu NaN: springen.
	if not animate or is_inf(target) or is_inf(displayed_points):
		_set_displayed_points(target)
		return
	points_tween = create_tween()
	points_tween.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	points_tween.tween_method(_set_displayed_points, displayed_points, target, 0.6)

func _set_displayed_points(value: float) -> void:
	displayed_points = value
	_sync_goal_bar(value)

## Übergibt den Balken den Überladungs-Fortschritt bei points (Stufe, Punkte in
## der Stufe, Stufengröße, gefüllte Stufen).
func _sync_goal_bar(points: float) -> void:
	if log_open:
		return  # der Balken zeigt den aufgezeichneten Stand
	var p := run.stage_progress(points)
	table_screen.set_goal_progress(p["into_stage"], p["stage_size"], p["stage"], p["cleared"],
		points, run.effective_goal(), _next_stage_at(int(p["cleared"])))
	table_screen.hub.set_round_progress(points)

## Schwelle der nächsten Überladungs-Stufe; 0, wenn alle gefüllt sind.
func _next_stage_at(cleared: int) -> float:
	return run.cumulative_threshold(cleared + 1)

## Der Balken-Stand samt Rundenstand für den Rückblick.
func _goal_display(points: float) -> Dictionary:
	var p := run.stage_progress(points).duplicate()
	p["points"] = points
	p["goal"] = run.effective_goal()
	p["next_at"] = _next_stage_at(int(p["cleared"]))
	return p

#region Rückblick

## Der Anzeige-Block eines Moments: alles, was der Tisch zeigt, als reine Zahlen
## und Kopien. KEIN GameRun-Abzug - der Erinnerungs-Modus schreibt nie in den
## Lauf zurück, er malt nur die Anzeigen.
func _log_display_state() -> Dictionary:
	return {
		"money": run.money,
		"energy": run.energy,
		"energy_cap": run.energy_cap(),
		"hand_total": hand_total,
		"round_number": run.round_number,
		"goal": _goal_display(hand_total),
		"combo_parts": ComboPart.copy_layout(run.scoring_parts()),
		"sockets": _log_socket_state(),
		"throttled": run.throttled_combos.duplicate(),
		"spotlight": run.spotlight_combo,
		"clause_sides": run.active_clause_sides().duplicate(true),
		"pool_defs": RoundLog.copy_defs(round_pool_kinds.slice(next_draw_index, round_pool_kinds.size())),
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
			off.append(false)
		layout[key] = parts
		dimmed[key] = off
	return {"layout": ComboPart.copy_layout(layout), "dimmed": dimmed}

## Die liegende Grube als Chronik-Zeilen. Aufgezeichnet wird die SEITE, nicht nur
## der Wert: das Material hängt an ihr, und ein Wert kann auf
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
		"Zug: %s — %s Punkte" % [DiceScoring.label_for(key), ScoreBreakdown.format_points(float(breakdown["total"]))])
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
## müsste. Ein liegendes Boss-Angebot gehört der Grube.
func _log_can_open() -> bool:
	return run != null and phase == Phase.IDLE and not has_rolled_current_hand \
		and not _boss_waits() and not round_log.is_empty()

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
	# Die Schritt-Leiste steht am oberen Grubenrand über die ganze Breite.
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
	if float(step.get("total_after", RoundLog.NO_TOTAL)) != float(RoundLog.NO_TOTAL):
		table_screen.update_pit_total(float(step["total_after"]), false)
	else:
		table_screen.update_pit_score(float(step.get("base_after", 0)), float(step.get("mult_after", 1.0)))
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
	# Expansions: die Maschine blitzt, Krit und Schluß-Faktor werfen ihre Zahl.
	if kind == RoundLog.STEP_EXPANSION or kind == RoundLog.STEP_FINAL:
		var source := _rig_flash(String(step.get("expansion", "")), String(step.get("patch", "")))
		var x := float(step.get("crit_x", 1.0))
		if not is_equal_approx(x, 1.0) or kind == RoundLog.STEP_FINAL:
			table_screen.spawn_gain_number(source, ScoreBreakdown.format_mult(x),
				TableScreen.CRIT_COLOR if kind == RoundLog.STEP_EXPANSION else RigTable.factor_tint(x), 1.2)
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
		table_screen.hub.set_run_info(run.leg_state(), int(state.get("money", 0)))
		table_screen.hub.set_energy_display(int(state.get("energy", 0)), int(state.get("energy_cap", 0)))
		var sides: Array[Dictionary] = []
		sides.assign(state.get("clause_sides", []))
		table_screen.hub.set_clause_rows(sides)
	var goal: Dictionary = state.get("goal", {})
	if table_screen != null and not goal.is_empty():
		table_screen.set_goal_progress(float(goal["into_stage"]), float(goal["stage_size"]),
			int(goal["stage"]), int(goal["cleared"]), float(goal.get("points", -1.0)),
			int(goal.get("goal", 0)), float(goal.get("next_at", 0.0)))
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
	var pool_defs: Array[DieDefinition] = []
	pool_defs.assign(state.get("pool_defs", []))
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
			Vector3(_pit_row_x(), rest_y,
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
	combo_chips[key].set_sockets(parts)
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

## DER EINBAU ist MODAL - gerechnet, kein Bit: ein Teil wartet und nichts läuft. Ohne freien Platz außerhalb des
## Bearbeitungs-Fensters wartet das Teil, statt den Spieler festzuhalten.
func _part_install_forced() -> bool:
	if run == null or run.pending_parts.is_empty() or not _part_install_calm():
		return false
	if _deck_glass or _pack_choice_modal():
		return false
	return run.can_install_pending(not _dice_editing_locked())

## Je Bild: Kopfzeile, Glimmen der Plätze und der Rahmen kommen und gehen mit dem
## Einbau; nach dem letzten Teil fährt die Kamera an die gemerkte Lage zurück.
func _sync_part_install() -> void:
	var forced := _part_install_forced()
	var editable := not _dice_editing_locked()
	for key: String in combo_chips:
		combo_chips[key].set_socket_beckon(forced and not _install_seating,
			forced and editable and not _install_seating)
	_sync_module_bag(forced)
	if forced:
		_show_pit_module_info(_install_active_part(), editable, _install_loss_under_pointer(editable))
		if _part_install_framed and not camera_rig.is_animating \
				and camera_rig.anchor_origin != _part_install_frame_origin:
			# Jemand hat die Kamera weggefahren: dorthin kehrt sie nach dem Einbau
			# zurück, aber bis das Modul sitzt, gehört sie den Chips.
			_part_install_framed = false
		if _part_install_framed and not camera_rig.is_animating \
				and _part_install_frame_pit != _pit_install_mode():
			_frame_part_install(true)  # Wett-Modul fertig, die Paket-Module folgen (oder umgekehrt)
		if not _part_install_framed and _table_operable():
			_frame_part_install()
		if _pit_install_mode():
			_drop_install_ghost()
		else:
			_sync_install_ghost()
		return
	if not _install_seating:
		_drop_install_ghost()
	_sync_pot_loot_info()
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

## Das Modul, das der nächste Tipp steckt: in der Grube das gezogene oder gewählte (null = beim
## Paket noch keins gewählt); sonst das erste Wett- bzw. verdrängte Modul.
func _install_active_part() -> ComboPart:
	var index := _install_active_index()
	return run.pending_parts[index] if index >= 0 else null

func _install_active_index() -> int:
	if run == null or run.pending_parts.is_empty():
		return -1
	if not _pit_install_mode():
		return maxi(_plain_install_index(), 0)
	for part in [_pit_press if _pit_dragging else null, _pit_chosen()]:
		if part != null and run.pending_parts.has(part):
			return run.pending_parts.find(part)
	return -1

## Das gewählte Modul der Grube: Topf-Module wählen sich der Reihe nach selbst, aus dem Paket wählt
## der Spieler.
func _pit_chosen() -> ComboPart:
	if run == null:
		return null
	if _pit_selected != null and run.pending_parts.has(_pit_selected):
		return _pit_selected
	for part in run.pending_parts:
		if part.from_pot:
			return part
	return null

## Wie das Modul gesteckt wird, in Worten.
func _install_how(part: ComboPart, editable: bool, lost: ComboPart) -> String:
	var how := "Tipp auf einen Steckplatz - ein belegter tauscht." if editable \
		else "Tipp auf einen freien Steckplatz."
	if part.from_pot:
		var left := _pit_parts().size() - 1
		if left > 0:
			how = "%s Danach folgt das nächste - noch %d." % [how, left]
	elif part.from_pack and lost != null:
		how = "Ersetzt %s - %s geht verloren." % [lost.display_name, lost.display_name]
	elif part.from_pack and run != null and run.free_socket_count() <= 0:
		how = "Kein Steckplatz frei: ein belegter wird ersetzt, das alte geht verloren. Zurück in den Beutel = verwerfen."
	elif part.from_pack:
		how = "%s Zurück in den Beutel = verwerfen." % how
	var keeps := _pit_keeps_shown()
	if part.from_pack and keeps >= 0:
		how = "Noch %d einbauen. %s" % [keeps, how]
	return how

var pit_module_info: PitModuleInfoView
## Die Auskunft der Grube steht links der Reihe (Anteile des Grubenschirms).
const PIT_INFO_RECT := Rect2(0.03, 0.1, 0.33, 0.8)

## Jeder Einbau erklärt sich auf dem Grubenschirm: das überfahrene liegende Modul, sonst das aktive;
## ohne Wahl aus dem Paket die Aufforderung zu wählen.
func _show_pit_module_info(part: ComboPart, editable: bool, lost: ComboPart) -> void:
	if table_screen == null:
		return
	if pit_module_info == null:
		pit_module_info = PitModuleInfoView.new()
		pit_module_info.name = "PitModuleInfo"
		table_screen.add_child(pit_module_info)
	var pit := _pit_screen_rect()
	pit_module_info.position = pit.position + pit.size * PIT_INFO_RECT.position
	pit_module_info.size = pit.size * PIT_INFO_RECT.size
	var lying: ComboPart = null
	if _pit_row_open() and not _pit_dragging and not camera_rig.is_animating:
		lying = _pit_part_at(get_viewport().get_mouse_position())
	if lying != null and lying != part:
		pit_module_info.show_info(lying.display_name, lying.description, lying.tint())
		return
	if part == null:
		var keeps := maxi(_pit_keeps_shown(), 1)
		pit_module_info.show_info("Wähle ein Modul" if keeps == 1 else "Wähle %d Module" % keeps,
			"Tipp auf ein Modul in der Grube, dann auf einen Steckplatz. Die übrigen verfallen.",
			CasinoStyle.CREAM)
		return
	pit_module_info.show_info("Wohin mit %s?" % part.with_dative(),
		"%s\n\n%s" % [part.description, _install_how(part, editable, lost)], part.tint())

## Der Zeiger über einem Stück im Haufen der Beute nennt es auf dem Grubenschirm.
func _sync_pot_loot_info() -> void:
	var item := {}
	if pot_loot != null and run != null and _pot_take.is_empty() and not _pot_holding and not log_open \
			and not _pit_dice_lie() and not _pit_screen_covered() and not _pit_bet_offer_open() \
			and not _pack_choice_modal() and camera_rig != null and not camera_rig.is_animating \
			and camera_rig.mode != CameraRig.Mode.TITLE:
		var camera := get_viewport().get_camera_3d()
		var mouse := get_viewport().get_mouse_position()
		item = pot_loot.piece_at_ray(camera.project_ray_origin(mouse), camera.project_ray_normal(mouse))
	if item.is_empty():
		_hide_pit_module_info()
		return
	_show_pit_info(PotPayTableView.item_name(item), PotPayTableView.item_body(item),
		Pack.rarity_color(int(item.get("tier", 0))))

## Die Auskunft der Grube an ihrem Platz links der Reihe.
func _show_pit_info(title: String, body: String, accent: Color) -> void:
	if table_screen == null:
		return
	if pit_module_info == null:
		pit_module_info = PitModuleInfoView.new()
		pit_module_info.name = "PitModuleInfo"
		table_screen.add_child(pit_module_info)
	var pit := _pit_screen_rect()
	pit_module_info.position = pit.position + pit.size * PIT_INFO_RECT.position
	pit_module_info.size = pit.size * PIT_INFO_RECT.size
	pit_module_info.show_info(title, body, accent)

func _hide_pit_module_info() -> void:
	if pit_module_info != null:
		pit_module_info.hide_info()

## Wie viele Paket-Module noch eingebaut werden dürfen - erst, wenn die Module liegen
## (-1 = noch keine Zahl).
func _pit_keeps_shown() -> int:
	if run == null or not _module_bag_open:
		return -1
	return run.module_keeps

## Ein TEMPORÄRER Rahmen wie der des Rasters: Cluster samt Kopfzeile, kein
## Moduswechsel; die Lage davor wird gemerkt.
func _frame_part_install(keep_home := false) -> void:
	if table_screen == null:
		return
	# Die Auskunft steht in der Grube: sie wird immer mitgerahmt.
	var rect := table_screen.cluster_rect.merge(table_screen.part_hint_lane()).merge(_pit_screen_rect())
	var pit := _pit_install_mode()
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
	_hide_pit_module_info()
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
	if _table_operable() and not _deck_glass and not log_open:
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
		if _pit_row_open() and not _pit_dragging and _table_operable() and _pit_install_mode():
			lying = _pit_part_at(get_viewport().get_mouse_position())
		if lying != null:
			table_screen.hide_part_hint()  # es erklärt sich auf dem Grubenschirm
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
## Gekauft liegen die Module schon in pending_parts (from_pack). Das Modul-Paket fliegt in
## die Wurfgrube neben dem Cluster, reißt auf, und die Module liegen dort in einer Reihe:
## Reihe i = i-tes Paket-Modul. Gezogen steckt, getippt wählt; zurück in den Beutel
## verwirft. Ist die Reihe leer, zieht der Tisch den Beutel ein. Topf-Module (from_pot) liegen
## in derselben Reihe ohne Beutel, alle werden gesteckt. Wett-Module gehen vorher den Weg aus der Hand.

const PIT_PART_FRAME_MARGIN := 1.04
## Säule und Beutel als Anteil der Grubenbreite (Display-x); Teilung untereinander als
## Vielfaches der Pin-Tiefe, nebeneinander der Pin-Länge; höchstens so viel der Grubenhöhe.
const PIT_ROW_SHARE := 0.5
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
## Die Stufe des letzten Beutels - der harte Weg baut ihn daraus neu.
var _bag_grade := ModulePack.GRADE_COMMON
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
		if part.from_pack or part.from_pot:
			out.append(part)
	return out

## Liegt ein Paket-Modul in der Grube? Nur dann gibt es einen Beutel.
func _pit_has_pack_parts() -> bool:
	if run == null:
		return false
	for part in run.pending_parts:
		if part.from_pack:
			return true
	return false

## Steht die Reihe und nimmt Gesten? Mit Beutel erst, wenn er offen liegt.
func _pit_row_open() -> bool:
	return _module_bag_open or (_module_bag == null and not _pit_has_pack_parts())

## Das erste wartende Modul, das nicht aus einem Paket kommt (-1 = keines).
func _plain_install_index() -> int:
	if run == null:
		return -1
	for i in run.pending_parts.size():
		if not run.pending_parts[i].from_pack and not run.pending_parts[i].from_pot:
			return i
	return -1

## Paket-Module werden aus der Grube gesteckt - erst, wenn kein anderes mehr wartet.
func _pit_install_mode() -> bool:
	return run != null and not run.pending_parts.is_empty() and _plain_install_index() < 0

## Die Wurfgrube in Display-Pixeln.
func _throw_pit_rect_px() -> Rect2:
	var c := dice_pit.global_position if dice_pit != null else Vector3.ZERO
	var a := table_screen.world_to_pixel(c + Vector3(DicePit.PLAY_HALF_X, 0.0, -DicePit.PLAY_HALF_Z))
	var b := table_screen.world_to_pixel(c + Vector3(-DicePit.PLAY_HALF_X, 0.0, DicePit.PLAY_HALF_Z))
	return Rect2(a, Vector2.ZERO).expand(b)

func _pit_bag_rest() -> Vector3:
	var r := _throw_pit_rect_px()
	var at := table_screen.pixel_to_world(
		Vector2(r.position.x + r.size.x * PIT_BAG_SHARE, r.get_center().y))
	return Vector3(at.x, DicePit.FLOOR_TOP + LiftShaftView.FLOOR_CLEAR, at.z)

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
	return Vector3(at.x, DicePit.FLOOR_TOP + LiftShaftView.FLOOR_CLEAR, at.z)

## Der Grundriß des liegenden Beutels in Display-Pixeln.
func _bag_footprint_px() -> Vector2:
	return _pack_lying_px() * CardPackView.FOOT_ROOM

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
		_free_body(hull)  # ein offener Beutel nimmt die neuen Module mit auf
		return
	_drop_bag_sinking()
	_module_bag_gen += 1
	var generation := _module_bag_gen
	var launched := run
	_module_bag = hull
	_module_bag_open = false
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
		return
	if not forced or not _pit_install_mode():
		# Topf-Module warten liegend; unter einer Karte auf dem Grubenboden sind sie fort.
		var shown := not _boss_offer_open() and not _rig_choice_open()
		for part: ComboPart in _pit_part_bodies:
			var waiting: ComboPartBody = _pit_part_bodies[part]
			if is_instance_valid(waiting):
				waiting.visible = shown
		return
	if not _pit_has_pack_parts():
		if _module_bag != null:
			_sink_module_bag()
		_write_pit_row(parts)
		return
	if _module_bag == null or not is_instance_valid(_module_bag):
		_module_bag_gen += 1
		var rest := _pit_bag_rest()
		_module_bag = _spawn_bag(ModulePack.make(_bag_grade), rest)
		_module_bag.lie_on_glass(rest)
		_module_bag.set_torn(true)
		_module_bag_open = true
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
		body.visible = true
		var fall: Variant = body.get_meta("fall") if body.has_meta("fall") else null
		if fall is Tween and (fall as Tween).is_valid():
			continue
		var goal := rest
		if part == _pit_press and _pit_dragging:
			goal = _pit_drag_goal(body)
		elif part == _pit_chosen():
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
	var chosen := _pit_chosen()
	var on := chosen != null and parts.has(chosen) \
		and not (_pit_dragging and _pit_press == chosen)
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
	var rest := _pit_part_rest(parts.find(chosen), parts.size())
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
## getippt wählt (Gold-Saum), ein Tipp auf einen Platz steckt das gewählte - ohne Wahl nichts.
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
		if not _pit_row_open():
			_end_module_bag_show()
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
		_pit_selected = pressed  # ein Tipp wählt immer, abgewählt wird nie ins Leere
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
			_free_body(bag)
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
	var height := bag.rise_depth()
	_bag_shaft.setup(Vector3((lo.x + hi.x) * 0.5, _table_y_at(seat), (lo.y + hi.y) * 0.5),
		Vector2((hi.x - lo.x) * 0.5, (hi.y - lo.y) * 0.5) + Vector2.ONE * PACK_CASE_SEAM,
		maxf(LiftShaftView.standard_depth(), height * LiftShaftView.SHAFT_ROOM))
	return _bag_shaft

## Der harte Weg des Einzugs: Sektion bündig, Beutel fort.
func _drop_bag_sinking() -> void:
	if _bag_shaft != null and is_instance_valid(_bag_shaft) and _bag_shaft.riding():
		_bag_shaft.settle_hard()
	if _bag_sinking != null and is_instance_valid(_bag_sinking):
		_free_body(_bag_sinking)
	_bag_sinking = null

## Der EINE harte Weg: Beutel, Reihe, Geste und Saum fort - die Module bleiben in
## pending_parts, und der Schreiber stellt alles beim nächsten Hinsehen offen wieder hin.
func _settle_module_bag_hard() -> void:
	_module_bag_gen += 1
	_drop_pit_part_gesture()
	_pit_selected = null
	_clear_pit_part_bodies()
	if _module_bag != null and is_instance_valid(_module_bag):
		_free_body(_module_bag)
	_module_bag = null
	_module_bag_open = false
	_drop_bag_sinking()
	if _pit_rim != null and is_instance_valid(_pit_rim):
		_pit_rim.queue_free()
	_pit_rim = null
	_part_install_frame_pit = false

#endregion
