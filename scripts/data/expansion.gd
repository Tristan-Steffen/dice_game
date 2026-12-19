class_name Expansion
extends Resource
## Eine EXPANSION: Hardware am Rand der Grube, die eine Regel des Tisches ändert, mit
## fünf Steckplätzen für Patches. Nur Katalog und Bestand; die Regel rechnet ExpansionRig.

const ROLLBACK := "rollback"
const BACKUP := "backup"
const BOOTLOADER := "bootloader"
const OVERFLOW := "overflow"
const PROGNOSE := "prognose"
const SHADER := "shader"
const HOT_SWAP := "hot_swap"
const RUNTIME := "runtime"
const RECURSION := "recursion"
const ENTLADER := "entlader"

const IDS: Array[String] = [ROLLBACK, BACKUP, BOOTLOADER, OVERFLOW, PROGNOSE, SHADER, HOT_SWAP, RUNTIME, RECURSION,
	ENTLADER]
const SLOTS := 5

const NAMES := {
	ROLLBACK: "Rollback", BACKUP: "Backup", BOOTLOADER: "Bootloader", OVERFLOW: "Overflow",
	PROGNOSE: "Prognose", SHADER: "Shader", HOT_SWAP: "Hot-Swap", RUNTIME: "Runtime", RECURSION: "Rekursion",
	ENTLADER: "Entlader",
}

const RULES := {
	ROLLBACK: "Der erste Fumble der Runde wird zurückgerollt: die Würfel liegen wie vor dem Neuwurf. Die Kristalle im Topf halbieren sich trotzdem.",
	BACKUP: "Ein Fumble zerstört nur ein Viertel der Kristalle und senkt den Faktor nicht.",
	BOOTLOADER: "Die erste genommene Hand bringt keine Punkte; ihr Mult kommt zu jeder weiteren Hand der Runde.",
	OVERFLOW: "Schulden bis −$50. Zu jedem Rundenbeginn werden 20 % der Schulden erlassen.",
	PROGNOSE: "Zu Rundenbeginn eine Kombination ansagen. Ein Treffer zählt ×2 bis ×5, jede andere Hand halb.",
	SHADER: "Jedes oben liegende Material läßt die genommene Kombination dauerhaft wachsen: +0,5 Mult, +4 Basis.",
	HOT_SWAP: "Jeder neu geworfene Würfel löst die Seite aus, die er abgibt.",
	RUNTIME: "Jede Rune wirkt auch für den Würfel rechts daneben.",
	RECURSION: "Löst ein Würfel erneut aus, hat er 20 % Chance auf eine weitere Auslösung.",
	ENTLADER: "Taste ENTLADEN an der Prägebank: jeder Stempel gibt alle Ladungen und prägt Ladungen² mal an zufälliger Stelle. 1 Energie je Stempel.",
}

@export var id: String = ""
@export var display_name: String = ""
@export var rule: String = ""
## Länge SLOTS, null = leer.
@export var slots: Array[Patch] = []

static func make(expansion_id: String) -> Expansion:
	if not NAMES.has(expansion_id):
		return null
	var e := Expansion.new()
	e.id = expansion_id
	e.display_name = NAMES[expansion_id]
	e.rule = RULES[expansion_id]
	e.slots.resize(SLOTS)
	return e

static func all() -> Array[Expansion]:
	var out: Array[Expansion] = []
	for key in IDS:
		out.append(make(key))
	return out

static func name_of(expansion_id: String) -> String:
	return NAMES.get(expansion_id, expansion_id)

## Erster leerer Platz oder −1.
func free_slot() -> int:
	for i in slots.size():
		if slots[i] == null:
			return i
	return -1

## Exemplare dieses Patches (Firmware: 0 oder 1).
func count(patch_id: String) -> int:
	var n := 0
	for p in slots:
		if p != null and p.id == patch_id:
			n += 1
	return n

func firmware() -> Patch:
	for p in slots:
		if p != null and p.is_firmware:
			return p
	return null

func installed() -> Array[Patch]:
	var out: Array[Patch] = []
	for p in slots:
		if p != null:
			out.append(p)
	return out

func is_full() -> bool:
	return free_slot() < 0

func glyph() -> String:
	return "expansion_" + id

static func glyph_lines(expansion_id: String) -> Array[PackedVector2Array]:
	return Patch.glyph_lines("expansion_" + expansion_id)
