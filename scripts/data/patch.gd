class_name Patch
extends Resource
## Ein PATCH für einen Steckplatz einer Expansion, oder ihre Firmware. Nur Katalog,
## Texte und Zeichen; die Wirkung rechnet ExpansionRig (core/) über die id.

enum Rarity { COMMON, UNCOMMON, RARE, EPIC, LEGENDARY }

# --- Rollback ---
const CRASHDUMP := "crashdump"
const DIFF := "diff"
const FALLBACK := "fallback"
const VERSIONING := "versioning"
const ERROR_BOUNTY := "error_bounty"
const CLEAN_RUN := "clean_run"
const UNDO := "undo"
const FORK := "fork"
# --- Backup ---
const INCREMENT := "increment"
const REDUNDANCY := "redundancy"
const ARCHIVE := "archive"
const RELEASE := "release"
const MAINTENANCE := "maintenance"
const SNAPSHOT := "snapshot"
const COLD_STORAGE := "cold_storage"
const LIVE_SYSTEM := "live_system"
# --- Bootloader ---
const QUICKSTART := "quickstart"
const CLOCK_RATE := "clock_rate"
const DRIVER := "driver"
const SIGNATURE := "signature"
const CONTINUOUS := "continuous"
# --- Overflow ---
const ADDRESS_SPACE := "address_space"
const UNDERFLOW := "underflow"
const UPTIME := "uptime"
const DISCOUNT_CODE := "discount_code"
const REBOOKING := "rebooking"
const WRAPAROUND := "wraparound"
const ABSOLUTE := "absolute"
# --- Prognose ---
const MODEL_SIZE := "model_size"
const FAULT_TOLERANCE := "fault_tolerance"
const OVERSHOOT := "overshoot"
const LEARNING_RATE := "learning_rate"
const TRAINING_DATA := "training_data"
const REWARD := "reward"
const AUTOPILOT := "autopilot"
const ENSEMBLE := "ensemble"
# --- Shader ---
const SATURATION := "saturation"
const PRIMER := "primer"
const COLOR_DEPTH := "color_depth"
const CONTRAST := "contrast"
const RELIEF := "relief"
const GLOBAL_ILLUMINATION := "global_illumination"
const MONOCHROME := "monochrome"
# --- Hot-Swap ---
const THROUGHPUT := "throughput"
const QUEUE := "queue"
const BURST := "burst"
const BUFFER := "buffer"
const BURN_IN := "burn_in"
const SWAP_BONUS := "swap_bonus"
const SUSTAINED_LOAD := "sustained_load"
const PLUG_AND_PLAY := "plug_and_play"
# --- Runtime ---
const LOGBOOK := "logbook"
const THREADING := "threading"
const HEAP := "heap"
const FIREWALL := "firewall"
const BROADCAST := "broadcast"
const INSTALLER := "installer"
# --- Rekursion ---
const BRANCHING := "branching"
const STACK_DEPTH := "stack_depth"
const TAIL_CALL := "tail_call"
const BASE_CASE := "base_case"
const RETURN_VALUE := "return_value"
const MEMOIZATION := "memoization"
const BINARY_TREE := "binary_tree"
const LOOP_COUNTER := "loop_counter"
# --- Entlader ---
const CAPACITOR := "capacitor"
const RESIDUAL := "residual"
const RECOVERY := "recovery"
const FLASHOVER := "flashover"
const AFTERGLOW := "afterglow"
const REIGNITION := "reignition"
const WILDFIRE := "wildfire"
const OVERVOLTAGE := "overvoltage"

## Je Patch: Expansion, Name, die fünf Zuschläge (Normal..Legendär) in der Einheit des
## Textes, Satz mit {v} für die Zahl. Firmware trägt keine Werte.
const CATALOG := {
	CRASHDUMP: {"exp": "rollback", "name": "Crashdump", "values": [4, 7, 11, 16, 25],
		"text": "Zurückgerollte Hand: +{v} Mult."},
	DIFF: {"exp": "rollback", "name": "Diff", "values": [50, 75, 100, 150, 250],
		"text": "Rollback: {v} % der verworfenen Augen als Basis."},
	FALLBACK: {"exp": "rollback", "name": "Fallback", "values": [2, 4, 6, 8, 10],
		"text": "Weitere Fumbles der Runde: Punkteverlust −{v} %."},
	VERSIONING: {"exp": "rollback", "name": "Versionierung", "values": [10, 15, 20, 30, 40],
		"text": "Je Runde lädt {v} % eines weiteren Rollbacks."},
	ERROR_BOUNTY: {"exp": "rollback", "name": "Fehlerprämie", "values": [2, 4, 6, 9, 12],
		"text": "Rollback: +${v}."},
	CLEAN_RUN: {"exp": "rollback", "name": "Clean Run", "values": [3, 6, 9, 13, 18],
		"text": "Rundenende ohne Rollback: +${v}."},
	UNDO: {"exp": "rollback", "name": "Undo", "firmware": true,
		"text": "Einmal je Hand den letzten Neuwurf zurücknehmen. Jeder andere Fumble kostet alle Punkte."},
	FORK: {"exp": "rollback", "name": "Fork", "firmware": true,
		"text": "Der zurückgerollte Block kommt am Rundenende noch einmal als Hand."},

	INCREMENT: {"exp": "backup", "name": "Inkrement", "values": [5, 10, 15, 20, 30],
		"text": "Einzahlen: +{v} % Kristalle."},
	REDUNDANCY: {"exp": "backup", "name": "Redundanz", "values": [2, 4, 6, 8, 10],
		"text": "Fumble: Kristall-Verlust −{v} Prozentpunkte."},
	ARCHIVE: {"exp": "backup", "name": "Archiv", "values": [2, 4, 6, 8, 10],
		"text": "Rundenbeginn: Kristalle im Topf +{v} %."},
	RELEASE: {"exp": "backup", "name": "Freigabe", "values": [0.5, 1.0, 1.5, 2.5, 3.5],
		"text": "+{v} Mult je halbem Schritt des Faktors über ×1."},
	MAINTENANCE: {"exp": "backup", "name": "Wartungsvertrag", "values": [2, 4, 6, 9, 12],
		"text": "Topf stehen lassen: +${v}."},
	SNAPSHOT: {"exp": "backup", "name": "Snapshot", "values": [5, 10, 15, 20, 30],
		"text": "Nehmen: +{v} % Kristalle vor dem Umwandeln."},
	COLD_STORAGE: {"exp": "backup", "name": "Cold Storage", "firmware": true,
		"text": "Fumbles zerstören keine Kristalle, der Faktor fällt dabei auf ×1. Nehmen nur in der Entscheidung nach einem Boss."},
	LIVE_SYSTEM: {"exp": "backup", "name": "Live-System", "firmware": true,
		"text": "Der Topf wird nie genommen, der Faktor steigt von selbst. Jede Hand zählt +1 % je Kristall. Nach jedem Boss leer."},

	QUICKSTART: {"exp": "bootloader", "name": "Schnellstart", "values": [8, 15, 25, 35, 50],
		"text": "Erste Hand: bringt doch {v} % ihrer Punkte."},
	CLOCK_RATE: {"exp": "bootloader", "name": "Taktrate", "values": [4, 8, 12, 18, 25],
		"text": "Nach jeder Hand: Zuschlag +{v} % des ersten Mult."},
	DRIVER: {"exp": "bootloader", "name": "Treiber", "values": [10, 20, 30, 45, 60],
		"text": "Jede weitere Hand: +{v} % der Basis der ersten."},
	SIGNATURE: {"exp": "bootloader", "name": "Signatur", "values": [25, 50, 75, 100, 150],
		"text": "Kombination der ersten Hand wiederholt: Zuschlag +{v} %."},
	CONTINUOUS: {"exp": "bootloader", "name": "Dauerbetrieb", "firmware": true,
		"text": "Jede Hand gibt ihren Mult an alle folgenden Hände der Runde weiter."},

	ADDRESS_SPACE: {"exp": "overflow", "name": "Adressraum", "values": [10, 20, 30, 45, 60],
		"text": "Schuldenrahmen +${v}."},
	UNDERFLOW: {"exp": "overflow", "name": "Unterlauf", "values": [5, 10, 15, 22, 30],
		"text": "Rundenbeginn: +{v} % Erlaß, über 100 % als Geld."},
	UPTIME: {"exp": "overflow", "name": "Uptime", "values": [1, 2, 3, 4, 6],
		"text": "+{v} Mult je Runde in Folge mit Schulden."},
	DISCOUNT_CODE: {"exp": "overflow", "name": "Rabattcode", "values": [3, 5, 8, 11, 15],
		"text": "Mit Schulden: Regal −{v} %."},
	REBOOKING: {"exp": "overflow", "name": "Umbuchung", "values": [0.5, 1.0, 1.5, 2.0, 3.0],
		"text": "{v} % der erlassenen Dollar als Energie."},
	WRAPAROUND: {"exp": "overflow", "name": "Wraparound", "firmware": true,
		"text": "Schuldenrahmen genau getroffen: das Konto springt ins Plus. Einmal je Etappe."},
	ABSOLUTE: {"exp": "overflow", "name": "Absolutwert", "firmware": true,
		"text": "Im Plus: Zins zum Satz des Erlasses, bis zum Dreifachen des Schuldenrahmens."},

	MODEL_SIZE: {"exp": "prognose", "name": "Modellgröße", "values": [0.25, 0.5, 0.75, 1.0, 1.5],
		"text": "Treffer: Faktor +{v}."},
	FAULT_TOLERANCE: {"exp": "prognose", "name": "Fehlertoleranz", "values": [4, 7, 10, 15, 20],
		"text": "Daneben: zählt +{v} % mehr."},
	OVERSHOOT: {"exp": "prognose", "name": "Übertreffer", "values": [5, 10, 15, 20, 30],
		"text": "Höhere Kombination als angesagt: zählt +{v} % mehr."},
	LEARNING_RATE: {"exp": "prognose", "name": "Lernrate", "values": [2, 3, 5, 8, 12],
		"text": "+{v} Mult je Treffer in Folge."},
	TRAINING_DATA: {"exp": "prognose", "name": "Trainingsdaten", "values": [0.5, 1.0, 1.5, 2.0, 3.0],
		"text": "+{v} Mult je Runde mit Treffer, dauerhaft."},
	REWARD: {"exp": "prognose", "name": "Belohnung", "values": [1, 2, 3, 4, 5],
		"text": "Treffer: +${v}."},
	AUTOPILOT: {"exp": "prognose", "name": "Autopilot", "firmware": true,
		"text": "Das Gerät sagt je Block selbst an. Treffer ×25, daneben zählt voll."},
	ENSEMBLE: {"exp": "prognose", "name": "Ensemble", "firmware": true,
		"text": "Drei Ansagen, jede einmal mit doppeltem Faktor. Jede andere Hand zählt nichts."},

	SATURATION: {"exp": "shader", "name": "Sättigung", "values": [0.2, 0.4, 0.6, 0.8, 1.0],
		"text": "Je Material: Mult-Wachstum +{v}."},
	PRIMER: {"exp": "shader", "name": "Grundierung", "values": [1, 2, 3, 4, 6],
		"text": "Je Material: Basis-Wachstum +{v}."},
	COLOR_DEPTH: {"exp": "shader", "name": "Farbtiefe", "values": [10, 20, 30, 45, 60],
		"text": "Wachstum +{v} % je verschiedenem Material."},
	CONTRAST: {"exp": "shader", "name": "Kontrast", "values": [0.5, 0.75, 1.0, 1.5, 2.0],
		"text": "Drei gleiche Materialien: Mult-Wachstum +{v}."},
	RELIEF: {"exp": "shader", "name": "Relief", "values": [20, 40, 60, 80, 100],
		"text": "Eine Rune zählt {v} % eines Materials."},
	GLOBAL_ILLUMINATION: {"exp": "shader", "name": "Global Illumination", "firmware": true,
		"text": "Material läßt jede Kombination wachsen, jede um ein Viertel."},
	MONOCHROME: {"exp": "shader", "name": "Monochrom", "firmware": true,
		"text": "Nur die gewählte Kombination wächst, doppelt und durch jede Hand."},

	THROUGHPUT: {"exp": "hot_swap", "name": "Durchsatz", "values": [5, 8, 12, 18, 30],
		"text": "Abgegebene Augen +{v} %."},
	QUEUE: {"exp": "hot_swap", "name": "Warteschlange", "values": [0.5, 1.0, 1.5, 2.5, 4.0],
		"text": "+{v} Mult je neu geworfenem Würfel, steigend (1×, 2×, 3× …)."},
	BURST: {"exp": "hot_swap", "name": "Burst", "values": [5, 10, 15, 23, 35],
		"text": "Vier Würfel oder mehr neu geworfen: +{v} Mult."},
	BUFFER: {"exp": "hot_swap", "name": "Puffer", "values": [2, 4, 6, 8, 10],
		"text": "Fumble: Punkteverlust −{v} %."},
	BURN_IN: {"exp": "hot_swap", "name": "Einbrennen", "values": [1, 2, 3, 4, 6],
		"text": "Abgegebene Seite: +{v} Augen, je Würfel einmal je Runde."},
	SWAP_BONUS: {"exp": "hot_swap", "name": "Tauschprämie", "values": [1, 2, 3, 4, 5],
		"text": "Erster Neuwurf der Hand: +${v}."},
	SUSTAINED_LOAD: {"exp": "hot_swap", "name": "Dauerlast", "firmware": true,
		"text": "Beim Neuwurf lösen die behaltenen Würfel aus, nicht die geworfenen."},
	PLUG_AND_PLAY: {"exp": "hot_swap", "name": "Plug and Play", "firmware": true,
		"text": "Auch der erste Wurf zählt: alle Würfel lösen beim Landen aus."},

	LOGBOOK: {"exp": "runtime", "name": "Logbuch", "values": [1.5, 2.0, 2.5, 3.0, 4.0],
		"text": "+{v} Mult je wirkender Rune, steigend (1×, 2×, 3× …)."},
	THREADING: {"exp": "runtime", "name": "Threading", "values": [10, 20, 30, 40, 60],
		"text": "Weitergegebenes Echo: {v} % Chance auf eine weitere Auslösung."},
	HEAP: {"exp": "runtime", "name": "Heap", "values": [10, 15, 20, 30, 40],
		"text": "Weitergegebene Ernte: Wachstum +{v} %."},
	FIREWALL: {"exp": "runtime", "name": "Firewall", "values": [6, 10, 15, 22, 35],
		"text": "+{v} Basis je weitergegebenem Schild."},
	BROADCAST: {"exp": "runtime", "name": "Broadcast", "firmware": true,
		"text": "Eine Rune wirkt für alle Würfel der Hand, jede Sorte einmal."},
	INSTALLER: {"exp": "runtime", "name": "Installer", "firmware": true,
		"text": "Trägt die Seite rechts keine Rune, wird sie dauerhaft kopiert. Einmal je Hand."},

	BRANCHING: {"exp": "recursion", "name": "Verzweigung", "values": [3, 6, 10, 15, 20],
		"text": "Schließt {v} % der Lücke bis 100 % Chance."},
	STACK_DEPTH: {"exp": "recursion", "name": "Stapeltiefe", "values": [1, 2, 3, 4, 6],
		"text": "+{v} Mult je Auslösung aus einer Kette."},
	TAIL_CALL: {"exp": "recursion", "name": "Tail Call", "values": [5, 10, 15, 22, 30],
		"text": "Letzter Würfel: schließt {v} % der Lücke bis 100 %."},
	BASE_CASE: {"exp": "recursion", "name": "Basisfall", "values": [1, 2, 3, 4, 6],
		"text": "Greift die Rekursion nicht: die Seite +{v} Augen."},
	RETURN_VALUE: {"exp": "recursion", "name": "Rückgabewert", "values": [1, 2, 3, 4, 6],
		"text": "+${v} je Kettenglied ab dem dritten."},
	MEMOIZATION: {"exp": "recursion", "name": "Memoisierung", "values": [1, 2, 3, 4, 6],
		"text": "+{v} Mult je Glied der längsten Kette, für die weiteren Hände der Runde."},
	BINARY_TREE: {"exp": "recursion", "name": "Binärbaum", "firmware": true,
		"text": "Ein Treffer löst zwei zufällige Würfel aus. Chance fest 30 %."},
	LOOP_COUNTER: {"exp": "recursion", "name": "Schleifenzähler", "firmware": true,
		"text": "Jede zehnte Auslösung des Laufs: alle Würfel der Hand lösen noch einmal aus."},

	CAPACITOR: {"exp": "entlader", "name": "Kondensator", "values": [1, 2, 3, 4, 6],
		"text": "Entladen: +{v} Prägungen je Stempel."},
	RESIDUAL: {"exp": "entlader", "name": "Restladung", "values": [10, 15, 20, 30, 40],
		"text": "Entladen: {v} % Chance, daß der Stempel 1 Ladung behält."},
	RECOVERY: {"exp": "entlader", "name": "Rückgewinnung", "values": [1, 2, 3, 4, 6],
		"text": "Entladener Stempel: +${v}."},
	FLASHOVER: {"exp": "entlader", "name": "Überschlag", "values": [10, 20, 30, 45, 60],
		"text": "{v} % der Prägungen treffen zusätzlich einen zufälligen dritten Block."},
	AFTERGLOW: {"exp": "entlader", "name": "Nachglühen", "values": [1, 2, 3, 4, 6],
		"text": "Schon getroffene Seite erneut getroffen: Wert +{v} je früherem Treffer."},
	REIGNITION: {"exp": "entlader", "name": "Nachzündung", "values": [10, 15, 20, 30, 40],
		"text": "Jede Prägung: {v} % Chance auf eine weitere."},
	WILDFIRE: {"exp": "entlader", "name": "Flächenbrand", "firmware": true,
		"text": "Entladen trifft alle fünf Blöcke. Jeder Stempel prägt Ladungen × 2 mal statt Ladungen²."},
	OVERVOLTAGE: {"exp": "entlader", "name": "Überspannung", "firmware": true,
		"text": "Stempel prägen Ladungen³ mal. Der erste Bank-Block setzt die nächste Runde aus."},
}

## Live-System: Prozent je Kristall im Topf auf die ganze Hand; steht auch im Text oben. [V]
const LIVE_PER_CRYSTAL := 1.0

## Was eine Firmware abschafft: diese Patches liegen nicht mehr aus.
const ABOLISHED_BY := {
	COLD_STORAGE: [REDUNDANCY],
	LIVE_SYSTEM: [SNAPSHOT],
	AUTOPILOT: [FAULT_TOLERANCE],
	ENSEMBLE: [FAULT_TOLERANCE, OVERSHOOT],
	BINARY_TREE: [BRANCHING, TAIL_CALL],
	WILDFIRE: [FLASHOVER],
}

const RARITY_NAMES := ["Normal", "Ungewöhnlich", "Selten", "Episch", "Legendär"]
## Randfarben wie bei Modulen und Charms (Blau, Violett), die Punkte sagen dasselbe ohne Farbe.
const RARITY_COLORS := [Color("#c9d1e0"), Color("#3ad17a"), Color("#3f6dff"), Color("#a35cff"), Color("#ff9416")]
const FIRMWARE_COLOR := Color("#ffc53d")
const FIRMWARE_NAME := "Firmware"
## Chance je Platz im Patch-Feld, in Prozent; der letzte Eintrag ist Firmware.
const OFFER_CHANCES := [40, 28, 18, 10, 3, 1]
const PRICES := [10, 14, 19, 26, 38]
const FIRMWARE_PRICE := 60

@export var id: String = ""
@export var expansion: String = ""
@export var display_name: String = ""
@export var rarity: int = Rarity.COMMON
@export var is_firmware: bool = false
## Zuschlag dieses Exemplars in der Einheit seines Textes.
@export var value: float = 0.0

static func make(patch_id: String, patch_rarity: int = Rarity.COMMON) -> Patch:
	if not CATALOG.has(patch_id):
		return null
	var entry: Dictionary = CATALOG[patch_id]
	var p := Patch.new()
	p.id = patch_id
	p.expansion = entry["exp"]
	p.display_name = entry["name"]
	p.is_firmware = entry.get("firmware", false)
	p.rarity = Rarity.LEGENDARY if p.is_firmware else clampi(patch_rarity, Rarity.COMMON, Rarity.LEGENDARY)
	p.value = 0.0 if p.is_firmware else float(entry["values"][p.rarity])
	return p

## Gewöhnliche Patches einer Expansion, in Katalog-Reihenfolge.
static func ids_for(expansion_id: String) -> Array[String]:
	var out: Array[String] = []
	for key: String in CATALOG:
		var entry: Dictionary = CATALOG[key]
		if entry["exp"] == expansion_id and not entry.get("firmware", false):
			out.append(key)
	return out

static func firmware_for(expansion_id: String) -> Array[String]:
	var out: Array[String] = []
	for key: String in CATALOG:
		var entry: Dictionary = CATALOG[key]
		if entry["exp"] == expansion_id and entry.get("firmware", false):
			out.append(key)
	return out

static func values(patch_id: String) -> Array[float]:
	var out: Array[float] = []
	if CATALOG.has(patch_id):
		out.assign(CATALOG[patch_id].get("values", []))
	return out

static func is_firmware_id(patch_id: String) -> bool:
	return CATALOG.has(patch_id) and CATALOG[patch_id].get("firmware", false)

static func name_of(patch_id: String) -> String:
	return CATALOG[patch_id]["name"] if CATALOG.has(patch_id) else patch_id

static func abolished_by(firmware_id: String) -> Array[String]:
	var out: Array[String] = []
	out.assign(ABOLISHED_BY.get(firmware_id, []))
	return out

## Der Satz mit einer beliebigen Zahl (Summe gleicher Exemplare im Tooltip).
static func text_for(patch_id: String, amount: float) -> String:
	if not CATALOG.has(patch_id):
		return ""
	var template: String = CATALOG[patch_id]["text"]
	return template.replace("{v}", number(amount))

## Deutsche Zahl ohne überflüssige Nachkommastellen: 2, 0,25, 1,5.
static func number(amount: float) -> String:
	if is_equal_approx(amount, roundf(amount)):
		return str(int(roundf(amount)))
	var text := ("%.2f" % amount).rstrip("0").rstrip(".")
	return text.replace(".", ",")

func text() -> String:
	return text_for(id, value)

func glyph() -> String:
	return id

func price() -> int:
	return FIRMWARE_PRICE if is_firmware else PRICES[rarity]

func rarity_label() -> String:
	return FIRMWARE_NAME if is_firmware else rarity_name(rarity)

static func rarity_name(r: int) -> String:
	return RARITY_NAMES[clampi(r, 0, RARITY_NAMES.size() - 1)]

static func rarity_color(r: int) -> Color:
	return RARITY_COLORS[clampi(r, 0, RARITY_COLORS.size() - 1)]

## Punkte der Kachel: 1 (Normal) bis 5 (Legendär, auch Firmware).
func dots() -> int:
	return rarity + 1

# --- Zeichen: Polylinien im Einheitsquadrat, x nach rechts, y nach UNTEN ---

static func _seg(a: Vector2, b: Vector2) -> PackedVector2Array:
	return PackedVector2Array([a, b])

static func _poly(points: Array, closed := false) -> PackedVector2Array:
	var out := PackedVector2Array(points)
	if closed:
		out.append(points[0])
	return out

static func _rect(x0: float, y0: float, x1: float, y1: float) -> PackedVector2Array:
	return _poly([Vector2(x0, y0), Vector2(x1, y0), Vector2(x1, y1), Vector2(x0, y1)], true)

## Bogen in Grad (0° = rechts, 90° = unten); von > bis läuft gegen den Uhrzeiger.
static func _arc(c: Vector2, r: float, from_deg: float, to_deg: float, steps := 0) -> PackedVector2Array:
	var n := steps if steps > 0 else maxi(4, ceili(absf(to_deg - from_deg) / 12.0))
	var out := PackedVector2Array()
	for i in n + 1:
		var a := deg_to_rad(lerpf(from_deg, to_deg, float(i) / n))
		out.append(c + Vector2(cos(a), sin(a)) * r)
	return out

static func _circle(c: Vector2, r: float) -> PackedVector2Array:
	return _arc(c, r, 0.0, 360.0, 24)

## Pfeilspitze an tip, dir zeigt in Flugrichtung.
static func _head(tip: Vector2, dir: Vector2, size := 0.14) -> PackedVector2Array:
	var d := dir.normalized()
	return PackedVector2Array([tip - d.rotated(0.55) * size, tip, tip - d.rotated(-0.55) * size])

static func _plus(c: Vector2, half: float) -> Array[PackedVector2Array]:
	return [_seg(c + Vector2(-half, 0), c + Vector2(half, 0)), _seg(c + Vector2(0, -half), c + Vector2(0, half))]

static func _rays(c: Vector2, inner: float, outer: Array, count: int, offset_deg := 0.0) -> Array[PackedVector2Array]:
	var out: Array[PackedVector2Array] = []
	for i in count:
		var a := deg_to_rad(offset_deg + 360.0 * i / count)
		var dir := Vector2(cos(a), sin(a))
		out.append(_seg(c + dir * inner, c + dir * float(outer[i % outer.size()])))
	return out

static func _star(c: Vector2, outer: float, inner: float) -> PackedVector2Array:
	var pts: Array = []
	for i in 10:
		var a := deg_to_rad(-90.0 + 36.0 * i)
		pts.append(c + Vector2(cos(a), sin(a)) * (outer if i % 2 == 0 else inner))
	return _poly(pts, true)

static func _lines(list: Array) -> Array[PackedVector2Array]:
	var out: Array[PackedVector2Array] = []
	for item in list:
		if item is PackedVector2Array:
			out.append(item)
		else:
			for sub: PackedVector2Array in item:
				out.append(sub)
	return out

const C := Vector2(0.5, 0.5)

## Das Zeichen eines Patches (Schlüssel = id) oder einer Expansion (Expansion.glyph()).
static func glyph_lines(key: String) -> Array[PackedVector2Array]:
	match key:
		# Expansions
		"expansion_rollback":
			var arc := _arc(C, 0.34, 330.0, 30.0)
			return _lines([arc, _head(arc[arc.size() - 1], Vector2(0.5, -0.87))])
		"expansion_backup":
			return _lines([_rect(0.16, 0.12, 0.84, 0.34), _rect(0.16, 0.39, 0.84, 0.61), _rect(0.16, 0.66, 0.84, 0.88)])
		"expansion_bootloader":
			return _lines([_arc(Vector2(0.5, 0.55), 0.33, -55.0, 235.0), _seg(Vector2(0.5, 0.08), Vector2(0.5, 0.5))])
		"expansion_overflow":
			return _lines([_poly([Vector2(0.18, 0.4), Vector2(0.18, 0.9), Vector2(0.82, 0.9), Vector2(0.82, 0.4)]),
				_seg(Vector2(0.5, 0.78), Vector2(0.5, 0.08)), _head(Vector2(0.5, 0.08), Vector2(0, -1))])
		"expansion_prognose":
			return _lines([_poly([Vector2(0.06, 0.5), Vector2(0.28, 0.3), Vector2(0.5, 0.24), Vector2(0.72, 0.3), Vector2(0.94, 0.5),
				Vector2(0.72, 0.7), Vector2(0.5, 0.76), Vector2(0.28, 0.7)], true), _circle(C, 0.13)])
		"expansion_shader":
			return _lines([_poly([Vector2(0.36, 0.14), Vector2(0.08, 0.84), Vector2(0.64, 0.84)], true),
				_seg(Vector2(0.56, 0.5), Vector2(0.92, 0.3)), _seg(Vector2(0.58, 0.56), Vector2(0.92, 0.52)), _seg(Vector2(0.6, 0.62), Vector2(0.92, 0.74))])
		"expansion_hot_swap":
			return _lines([_seg(Vector2(0.12, 0.34), Vector2(0.86, 0.34)), _head(Vector2(0.88, 0.34), Vector2(1, 0)),
				_seg(Vector2(0.88, 0.66), Vector2(0.14, 0.66)), _head(Vector2(0.12, 0.66), Vector2(-1, 0))])
		"expansion_runtime":
			return _lines([_poly([Vector2(0.14, 0.24), Vector2(0.46, 0.5), Vector2(0.14, 0.76)]), _seg(Vector2(0.52, 0.8), Vector2(0.88, 0.8))])
		"expansion_entlader":
			return _lines([_poly([Vector2(0.6, 0.06), Vector2(0.3, 0.48), Vector2(0.54, 0.48), Vector2(0.38, 0.78)]),
				_head(Vector2(0.38, 0.78), Vector2(-0.5, 1.0), 0.12), _rect(0.14, 0.84, 0.86, 0.94)])
		"expansion_recursion":
			var pts: Array = []
			for i in 41:
				var t := float(i) / 40.0
				var a := t * TAU * 2.25
				pts.append(C + Vector2(cos(a), sin(a)) * (0.04 + 0.38 * t))
			return _lines([_poly(pts)])
		# Rollback
		CRASHDUMP:
			return _lines([_rect(0.14, 0.14, 0.86, 0.86),
				_poly([Vector2(0.46, 0.14), Vector2(0.58, 0.38), Vector2(0.42, 0.6), Vector2(0.56, 0.86)])])
		DIFF:
			return _lines([_plus(Vector2(0.5, 0.34), 0.24), _seg(Vector2(0.26, 0.82), Vector2(0.74, 0.82))])
		FALLBACK:
			return _lines([_arc(Vector2(0.5, 0.46), 0.38, 180.0, 360.0), _seg(Vector2(0.12, 0.46), Vector2(0.88, 0.46)),
				_seg(Vector2(0.12, 0.46), Vector2(0.5, 0.9)), _seg(Vector2(0.88, 0.46), Vector2(0.5, 0.9)), _seg(Vector2(0.5, 0.46), Vector2(0.5, 0.9))])
		VERSIONING:
			return _lines([_rect(0.12, 0.34, 0.64, 0.88),
				_poly([Vector2(0.34, 0.34), Vector2(0.34, 0.12), Vector2(0.88, 0.12), Vector2(0.88, 0.66), Vector2(0.64, 0.66)])])
		ERROR_BOUNTY:
			return _lines([_poly([Vector2(0.5, 0.1), Vector2(0.92, 0.86), Vector2(0.08, 0.86)], true),
				_seg(Vector2(0.5, 0.36), Vector2(0.5, 0.62)), _seg(Vector2(0.5, 0.7), Vector2(0.5, 0.76))])
		CLEAN_RUN:
			return _lines([_poly([Vector2(0.12, 0.52), Vector2(0.4, 0.8), Vector2(0.9, 0.2)])])
		UNDO:
			return _lines([_head(Vector2(0.12, 0.38), Vector2(-1, 0)), _seg(Vector2(0.12, 0.38), Vector2(0.6, 0.38)),
				_arc(Vector2(0.6, 0.6), 0.22, -90.0, 90.0), _seg(Vector2(0.6, 0.82), Vector2(0.3, 0.82))])
		FORK:
			return _lines([_seg(Vector2(0.08, 0.5), Vector2(0.42, 0.5)), _seg(Vector2(0.42, 0.5), Vector2(0.88, 0.2)),
				_seg(Vector2(0.42, 0.5), Vector2(0.88, 0.8)), _head(Vector2(0.9, 0.19), Vector2(0.84, -0.55)), _head(Vector2(0.9, 0.81), Vector2(0.84, 0.55))])
		# Backup
		INCREMENT:
			return _lines([_plus(Vector2(0.28, 0.5), 0.18), _plus(Vector2(0.72, 0.5), 0.18)])
		REDUNDANCY:
			return _lines([_circle(Vector2(0.36, 0.5), 0.26), _circle(Vector2(0.64, 0.5), 0.26)])
		ARCHIVE:
			return _lines([_rect(0.12, 0.38, 0.88, 0.88), _rect(0.08, 0.16, 0.92, 0.38), _seg(Vector2(0.4, 0.56), Vector2(0.6, 0.56))])
		RELEASE:
			return _lines([_rect(0.2, 0.48, 0.8, 0.9),
				_poly([Vector2(0.3, 0.48), Vector2(0.3, 0.3)]), _arc(Vector2(0.5, 0.3), 0.2, 180.0, 360.0), _seg(Vector2(0.7, 0.3), Vector2(0.7, 0.36))])
		MAINTENANCE:
			return _lines([_arc(Vector2(0.66, 0.34), 0.18, 0.0, 270.0), _seg(Vector2(0.53, 0.47), Vector2(0.14, 0.86))])
		SNAPSHOT:
			return _lines([_rect(0.1, 0.3, 0.9, 0.82), _circle(Vector2(0.5, 0.56), 0.16),
				_poly([Vector2(0.32, 0.3), Vector2(0.38, 0.18), Vector2(0.62, 0.18), Vector2(0.68, 0.3)])])
		COLD_STORAGE:
			var flake: Array = _rays(C, 0.0, [0.42], 6, -90.0)
			for i in 6:
				var a := deg_to_rad(-90.0 + 60.0 * i)
				var dir := Vector2(cos(a), sin(a))
				var p := C + dir * 0.28
				flake.append(_poly([p + dir.rotated(2.4) * 0.1, p, p + dir.rotated(-2.4) * 0.1]))
			return _lines(flake)
		LIVE_SYSTEM:
			return _lines([_poly([Vector2(0.06, 0.56), Vector2(0.3, 0.56), Vector2(0.38, 0.4), Vector2(0.46, 0.82), Vector2(0.56, 0.14),
				Vector2(0.64, 0.56), Vector2(0.94, 0.56)])])
		# Bootloader
		QUICKSTART:
			return _lines([_poly([Vector2(0.12, 0.2), Vector2(0.42, 0.5), Vector2(0.12, 0.8)]), _poly([Vector2(0.5, 0.2), Vector2(0.8, 0.5), Vector2(0.5, 0.8)])])
		CLOCK_RATE:
			return _lines([_circle(C, 0.4), _seg(C, Vector2(0.5, 0.22)), _seg(C, Vector2(0.7, 0.6))])
		DRIVER:
			return _lines([_circle(C, 0.4), _circle(C, 0.08), _rays(C, 0.08, [0.4], 3, 90.0)])
		SIGNATURE:
			return _lines([_poly([Vector2(0.08, 0.6), Vector2(0.2, 0.32), Vector2(0.3, 0.62), Vector2(0.42, 0.28), Vector2(0.5, 0.6),
				Vector2(0.62, 0.36), Vector2(0.72, 0.58), Vector2(0.92, 0.44)]), _seg(Vector2(0.08, 0.8), Vector2(0.92, 0.8))])
		CONTINUOUS:
			var loop: Array = []
			for i in 41:
				var t := TAU * i / 40.0
				var d := 1.0 + sin(t) * sin(t)
				loop.append(C + Vector2(0.42 * cos(t) / d, 0.42 * sin(t) * cos(t) / d))
			return _lines([_poly(loop)])
		# Overflow
		ADDRESS_SPACE:
			return _lines([_poly([Vector2(0.28, 0.14), Vector2(0.1, 0.14), Vector2(0.1, 0.86), Vector2(0.28, 0.86)]),
				_poly([Vector2(0.72, 0.14), Vector2(0.9, 0.14), Vector2(0.9, 0.86), Vector2(0.72, 0.86)]),
				_seg(Vector2(0.28, 0.5), Vector2(0.72, 0.5)), _head(Vector2(0.26, 0.5), Vector2(-1, 0), 0.1), _head(Vector2(0.74, 0.5), Vector2(1, 0), 0.1)])
		UNDERFLOW:
			return _lines([_seg(Vector2(0.1, 0.38), Vector2(0.9, 0.38)), _seg(Vector2(0.5, 0.1), Vector2(0.5, 0.9)), _head(Vector2(0.5, 0.9), Vector2(0, 1))])
		UPTIME:
			return _lines([_poly([Vector2(0.1, 0.86), Vector2(0.34, 0.86), Vector2(0.34, 0.62), Vector2(0.58, 0.62), Vector2(0.58, 0.38),
				Vector2(0.82, 0.38), Vector2(0.82, 0.12)]), _head(Vector2(0.82, 0.1), Vector2(0, -1), 0.12)])
		DISCOUNT_CODE:
			return _lines([_circle(Vector2(0.28, 0.28), 0.12), _circle(Vector2(0.72, 0.72), 0.12), _seg(Vector2(0.82, 0.14), Vector2(0.18, 0.86))])
		REBOOKING:
			return _lines([_poly([Vector2(0.62, 0.06), Vector2(0.26, 0.54), Vector2(0.5, 0.54), Vector2(0.38, 0.94), Vector2(0.76, 0.42),
				Vector2(0.52, 0.42)], true)])
		WRAPAROUND:
			return _lines([_seg(Vector2(0.3, 0.9), Vector2(0.3, 0.42)), _arc(Vector2(0.5, 0.42), 0.2, 180.0, 360.0),
				_seg(Vector2(0.7, 0.42), Vector2(0.7, 0.8)), _head(Vector2(0.7, 0.84), Vector2(0, 1))])
		ABSOLUTE:
			return _lines([_seg(Vector2(0.14, 0.12), Vector2(0.14, 0.88)), _seg(Vector2(0.86, 0.12), Vector2(0.86, 0.88)),
				_poly([Vector2(0.5, 0.28), Vector2(0.68, 0.5), Vector2(0.5, 0.72), Vector2(0.32, 0.5)], true)])
		# Prognose
		MODEL_SIZE:
			return _lines([_poly([Vector2(0.1, 0.34), Vector2(0.1, 0.1), Vector2(0.34, 0.1)]), _poly([Vector2(0.66, 0.1), Vector2(0.9, 0.1), Vector2(0.9, 0.34)]),
				_poly([Vector2(0.9, 0.66), Vector2(0.9, 0.9), Vector2(0.66, 0.9)]), _poly([Vector2(0.34, 0.9), Vector2(0.1, 0.9), Vector2(0.1, 0.66)]),
				_rect(0.4, 0.4, 0.6, 0.6)])
		FAULT_TOLERANCE:
			var waves: Array = []
			for y in [0.36, 0.64]:
				var pts: Array = []
				for i in 17:
					var t := float(i) / 16.0
					pts.append(Vector2(0.1 + 0.8 * t, y + 0.08 * sin(t * TAU * 1.5)))
				waves.append(_poly(pts))
			return _lines(waves)
		OVERSHOOT:
			return _lines([_seg(Vector2(0.5, 0.5), Vector2(0.5, 0.9)), _seg(Vector2(0.38, 0.9), Vector2(0.62, 0.9)),
				_arc(Vector2(0.5, 0.64), 0.36, 180.0, 360.0), _head(Vector2(0.86, 0.68), Vector2(0, 1))])
		LEARNING_RATE:
			return _lines([_rect(0.1, 0.62, 0.3, 0.88), _rect(0.4, 0.4, 0.6, 0.88), _rect(0.7, 0.12, 0.9, 0.88)])
		TRAINING_DATA:
			return _lines([_rect(0.1, 0.16, 0.9, 0.84), _seg(Vector2(0.1, 0.38), Vector2(0.9, 0.38)), _seg(Vector2(0.1, 0.61), Vector2(0.9, 0.61)),
				_seg(Vector2(0.38, 0.16), Vector2(0.38, 0.84))])
		REWARD:
			return _lines([_star(Vector2(0.5, 0.54), 0.42, 0.18)])
		AUTOPILOT:
			return _lines([_circle(C, 0.42), _poly([Vector2(0.32, 0.74), Vector2(0.5, 0.24), Vector2(0.68, 0.74)]),
				_seg(Vector2(0.39, 0.56), Vector2(0.61, 0.56))])
		ENSEMBLE:
			return _lines([_circle(Vector2(0.5, 0.27), 0.16), _circle(Vector2(0.26, 0.7), 0.16), _circle(Vector2(0.74, 0.7), 0.16)])
		# Shader
		SATURATION:
			var drop := PackedVector2Array([Vector2(0.5, 0.08)])
			drop.append_array(_arc(Vector2(0.5, 0.62), 0.28, -30.0, 210.0))
			drop.append(Vector2(0.5, 0.08))
			return _lines([drop])
		PRIMER:
			return _lines([_rect(0.1, 0.12, 0.76, 0.34), _poly([Vector2(0.76, 0.23), Vector2(0.9, 0.23), Vector2(0.9, 0.5), Vector2(0.5, 0.5), Vector2(0.5, 0.9)])])
		COLOR_DEPTH:
			return _lines([_circle(C, 0.4), _circle(C, 0.26), _circle(C, 0.12)])
		CONTRAST:
			var hatch: Array = [_circle(C, 0.38), _seg(Vector2(0.5, 0.12), Vector2(0.5, 0.88))]
			for y in [0.3, 0.5, 0.7]:
				hatch.append(_seg(Vector2(0.5, y), Vector2(0.5 + sqrt(0.38 * 0.38 - (y - 0.5) * (y - 0.5)), y)))
			return _lines(hatch)
		RELIEF:
			return _lines([_poly([Vector2(0.06, 0.84), Vector2(0.36, 0.28), Vector2(0.52, 0.56), Vector2(0.68, 0.38), Vector2(0.94, 0.84)], true)])
		GLOBAL_ILLUMINATION:
			return _lines([_circle(C, 0.17), _rays(C, 0.27, [0.44], 8)])
		MONOCHROME:
			return _lines([_rect(0.14, 0.14, 0.86, 0.86), _seg(Vector2(0.14, 0.5), Vector2(0.5, 0.14)),
				_seg(Vector2(0.14, 0.86), Vector2(0.86, 0.14)), _seg(Vector2(0.5, 0.86), Vector2(0.86, 0.5))])
		# Hot-Swap
		THROUGHPUT:
			return _lines([_poly([Vector2(0.1, 0.16), Vector2(0.9, 0.16), Vector2(0.58, 0.54), Vector2(0.58, 0.88), Vector2(0.42, 0.88),
				Vector2(0.42, 0.54)], true)])
		QUEUE:
			return _lines([_rect(0.06, 0.38, 0.3, 0.62), _rect(0.38, 0.38, 0.62, 0.62), _rect(0.7, 0.38, 0.94, 0.62)])
		BURST:
			return _lines(_rays(C, 0.12, [0.44, 0.3], 8, -90.0))
		BUFFER:
			return _lines([_rect(0.08, 0.3, 0.82, 0.7), _rect(0.82, 0.42, 0.92, 0.58),
				_seg(Vector2(0.24, 0.42), Vector2(0.24, 0.58)), _seg(Vector2(0.38, 0.42), Vector2(0.38, 0.58))])
		BURN_IN:
			return _lines([_poly([Vector2(0.5, 0.92), Vector2(0.24, 0.78), Vector2(0.18, 0.55), Vector2(0.3, 0.3), Vector2(0.38, 0.48), Vector2(0.46, 0.08),
				Vector2(0.62, 0.36), Vector2(0.7, 0.26), Vector2(0.82, 0.52), Vector2(0.76, 0.78)], true)])
		SWAP_BONUS:
			return _lines([_circle(C, 0.42), _seg(Vector2(0.5, 0.18), Vector2(0.5, 0.82)),
				_poly([Vector2(0.64, 0.34), Vector2(0.5, 0.29), Vector2(0.37, 0.35), Vector2(0.39, 0.47), Vector2(0.61, 0.54), Vector2(0.63, 0.66),
				Vector2(0.5, 0.71), Vector2(0.36, 0.66)])])
		SUSTAINED_LOAD:
			return _lines([_poly([Vector2(0.22, 0.88), Vector2(0.3, 0.44), Vector2(0.7, 0.44), Vector2(0.78, 0.88)], true),
				_arc(Vector2(0.5, 0.4), 0.18, 180.0, 360.0)])
		PLUG_AND_PLAY:
			return _lines([_rect(0.26, 0.32, 0.72, 0.68), _seg(Vector2(0.72, 0.42), Vector2(0.92, 0.42)), _seg(Vector2(0.72, 0.58), Vector2(0.92, 0.58)),
				_seg(Vector2(0.26, 0.5), Vector2(0.06, 0.5))])
		# Runtime
		LOGBOOK:
			return _lines([_poly([Vector2(0.5, 0.24), Vector2(0.1, 0.16), Vector2(0.1, 0.78), Vector2(0.5, 0.86)]),
				_poly([Vector2(0.5, 0.24), Vector2(0.9, 0.16), Vector2(0.9, 0.78), Vector2(0.5, 0.86)]), _seg(Vector2(0.5, 0.24), Vector2(0.5, 0.86))])
		THREADING:
			var threads: Array = []
			for y in [0.22, 0.5, 0.78]:
				threads.append(_seg(Vector2(0.1, y), Vector2(0.86, y)))
				threads.append(_head(Vector2(0.88, y), Vector2(1, 0), 0.1))
			return _lines(threads)
		HEAP:
			return _lines([_rect(0.08, 0.64, 0.36, 0.88), _rect(0.36, 0.64, 0.64, 0.88), _rect(0.64, 0.64, 0.92, 0.88),
				_rect(0.22, 0.4, 0.5, 0.64), _rect(0.5, 0.4, 0.78, 0.64), _rect(0.36, 0.16, 0.64, 0.4)])
		FIREWALL:
			return _lines([_rect(0.08, 0.18, 0.92, 0.82), _seg(Vector2(0.08, 0.5), Vector2(0.92, 0.5)),
				_seg(Vector2(0.36, 0.18), Vector2(0.36, 0.5)), _seg(Vector2(0.64, 0.18), Vector2(0.64, 0.5)),
				_seg(Vector2(0.22, 0.5), Vector2(0.22, 0.82)), _seg(Vector2(0.5, 0.5), Vector2(0.5, 0.82)), _seg(Vector2(0.78, 0.5), Vector2(0.78, 0.82))])
		BROADCAST:
			var top := Vector2(0.5, 0.4)
			return _lines([_seg(Vector2(0.5, 0.46), Vector2(0.5, 0.9)), _circle(top, 0.06),
				_arc(top, 0.2, 135.0, 225.0), _arc(top, 0.2, -45.0, 45.0),
				_arc(top, 0.36, 140.0, 220.0), _arc(top, 0.36, -40.0, 40.0)])
		INSTALLER:
			return _lines([_seg(Vector2(0.5, 0.08), Vector2(0.5, 0.62)), _head(Vector2(0.5, 0.64), Vector2(0, 1)),
				_poly([Vector2(0.12, 0.56), Vector2(0.12, 0.88), Vector2(0.88, 0.88), Vector2(0.88, 0.56)])])
		# Rekursion
		BRANCHING:
			return _lines([_seg(Vector2(0.5, 0.9), Vector2(0.5, 0.56)), _seg(Vector2(0.5, 0.56), Vector2(0.24, 0.24)), _seg(Vector2(0.5, 0.56), Vector2(0.76, 0.24)),
				_circle(Vector2(0.2, 0.19), 0.07), _circle(Vector2(0.8, 0.19), 0.07)])
		STACK_DEPTH:
			return _lines([_seg(Vector2(0.1, 0.3), Vector2(0.58, 0.3)), _seg(Vector2(0.1, 0.5), Vector2(0.58, 0.5)), _seg(Vector2(0.1, 0.7), Vector2(0.58, 0.7)),
				_seg(Vector2(0.8, 0.12), Vector2(0.8, 0.86)), _head(Vector2(0.8, 0.88), Vector2(0, 1), 0.12)])
		TAIL_CALL:
			return _lines([_seg(Vector2(0.08, 0.72), Vector2(0.62, 0.72)), _arc(Vector2(0.62, 0.48), 0.24, 90.0, -180.0),
				_head(Vector2(0.38, 0.5), Vector2(0, 1), 0.1)])
		BASE_CASE:
			return _lines([_seg(Vector2(0.5, 0.12), Vector2(0.5, 0.82)), _seg(Vector2(0.12, 0.82), Vector2(0.88, 0.82))])
		RETURN_VALUE:
			return _lines([_poly([Vector2(0.84, 0.14), Vector2(0.84, 0.62), Vector2(0.16, 0.62)]), _head(Vector2(0.14, 0.62), Vector2(-1, 0))])
		MEMOIZATION:
			return _lines([_poly([Vector2(0.26, 0.1), Vector2(0.74, 0.1), Vector2(0.74, 0.9), Vector2(0.5, 0.68), Vector2(0.26, 0.9)], true)])
		BINARY_TREE:
			var root := Vector2(0.5, 0.14)
			var kids := [Vector2(0.28, 0.48), Vector2(0.72, 0.48)]
			var tree: Array = [_seg(root, kids[0]), _seg(root, kids[1])]
			tree.append(_seg(kids[0], Vector2(0.12, 0.86)))
			tree.append(_seg(kids[0], Vector2(0.4, 0.86)))
			tree.append(_seg(kids[1], Vector2(0.6, 0.86)))
			tree.append(_seg(kids[1], Vector2(0.88, 0.86)))
			return _lines(tree)
		LOOP_COUNTER:
			return _lines([_seg(Vector2(0.2, 0.2), Vector2(0.2, 0.8)), _seg(Vector2(0.36, 0.2), Vector2(0.36, 0.8)), _seg(Vector2(0.52, 0.2), Vector2(0.52, 0.8)),
				_seg(Vector2(0.68, 0.2), Vector2(0.68, 0.8)), _seg(Vector2(0.08, 0.72), Vector2(0.84, 0.28))])
		# Entlader
		CAPACITOR:
			return _lines([_seg(Vector2(0.5, 0.08), Vector2(0.5, 0.38)), _seg(Vector2(0.18, 0.38), Vector2(0.82, 0.38)),
				_seg(Vector2(0.18, 0.62), Vector2(0.82, 0.62)), _seg(Vector2(0.5, 0.62), Vector2(0.5, 0.92))])
		RESIDUAL:
			return _lines([_rect(0.1, 0.3, 0.8, 0.7), _rect(0.8, 0.42, 0.9, 0.58), _rect(0.18, 0.38, 0.34, 0.62)])
		RECOVERY:
			var turn := _arc(C, 0.36, -60.0, 240.0)
			return _lines([turn, _head(turn[turn.size() - 1], Vector2(0.87, -0.5)),
				_seg(Vector2(0.5, 0.3), Vector2(0.5, 0.7))])
		FLASHOVER:
			return _lines([_seg(Vector2(0.18, 0.9), Vector2(0.18, 0.52)), _seg(Vector2(0.82, 0.9), Vector2(0.82, 0.52)),
				_poly([Vector2(0.18, 0.52), Vector2(0.34, 0.2), Vector2(0.5, 0.42), Vector2(0.66, 0.14), Vector2(0.82, 0.52)])])
		AFTERGLOW:
			return _lines([_arc(Vector2(0.5, 0.78), 0.12, 180.0, 360.0), _arc(Vector2(0.5, 0.78), 0.26, 180.0, 360.0),
				_arc(Vector2(0.5, 0.78), 0.4, 180.0, 360.0), _seg(Vector2(0.06, 0.78), Vector2(0.94, 0.78))])
		REIGNITION:
			return _lines([_poly([Vector2(0.34, 0.08), Vector2(0.14, 0.46), Vector2(0.32, 0.46), Vector2(0.2, 0.8)]),
				_poly([Vector2(0.8, 0.2), Vector2(0.6, 0.58), Vector2(0.78, 0.58), Vector2(0.66, 0.92)])])
		WILDFIRE:
			return _lines([_poly([Vector2(0.08, 0.84), Vector2(0.22, 0.44), Vector2(0.36, 0.84)]),
				_poly([Vector2(0.34, 0.84), Vector2(0.5, 0.14), Vector2(0.66, 0.84)]),
				_poly([Vector2(0.64, 0.84), Vector2(0.78, 0.44), Vector2(0.92, 0.84)]), _seg(Vector2(0.06, 0.9), Vector2(0.94, 0.9))])
		OVERVOLTAGE:
			return _lines([_poly([Vector2(0.5, 0.08), Vector2(0.94, 0.88), Vector2(0.06, 0.88)], true),
				_poly([Vector2(0.56, 0.32), Vector2(0.42, 0.6), Vector2(0.56, 0.6), Vector2(0.46, 0.8)])])
	return []
