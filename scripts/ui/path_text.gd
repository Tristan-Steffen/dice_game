class_name PathText
extends RefCounted
## Texte von Charm, Modul und Essenz unter den WEGEN des Laufs: der Satz nennt die wirkliche Zahl, darunter stehen die Marken.

## Die vier Marken und ✦ kennt keine unserer Schriften; ohne diese käme je System ein anderes Bild.
const MARK_FONT := preload("res://assets/fonts/FumbleMarks.ttf")
const DONE := "▮"
const OPEN := "▯"
const MASTER := "◆"
const MASTER_OPEN := "◇"

## Meisterschritt eines Moduls, kurz genug für die Notiz seiner Karte.
const PART_NOTES := {ComboPart.STARTER: "in der ersten Hand jedes Blocks"}
const PART_NOTE := "zählt auch in der Nachbarreihe"

## Wege des laufenden Laufs (GameRun.paths); scene_root stellt sie beim Laufwechsel.
static var paths: Dictionary = {}

static func _static_init() -> void:
	give_marks(ThemeDB.fallback_font)

## Lehrt eine Schrift die Marken.
static func give_marks(font: Font) -> void:
	if font != null and not font.fallbacks.has(MARK_FONT):
		font.fallbacks = font.fallbacks + ([MARK_FONT] as Array[Font])

static func step_of(key: String) -> int:
	return ItemPath.step_in(paths, key)

# --- Charm ---

static func charm_text(charm: Charm) -> String:
	return with_marks(plain_charm(charm), ItemPath.charm(charm.id))

## Nur der Satz, ohne Marken.
static func plain_charm(charm: Charm) -> String:
	return _sentence(ItemPath.charm(charm.id), charm.description)

## Für Auskünfte unter dem Zeiger.
static func charm_hover(charm: Charm) -> String:
	return with_hover(plain_charm(charm), ItemPath.charm(charm.id))

# --- Essenz ---

static func plain_essence(essence_id: String) -> String:
	return _sentence(ItemPath.essence(essence_id), Essence.by_id(essence_id).description)

static func essence_hover(essence_id: String) -> String:
	return with_hover(plain_essence(essence_id), ItemPath.essence(essence_id))

## Die Wirkung am Würfel, in den Worten von Essence.short; die Ladungen des Meisterschritts gehören dem Riegel.
static func essence_short(essence_id: String) -> String:
	var key := ItemPath.essence(essence_id)
	var plain := Essence.by_id(essence_id).short
	if step_of(key) <= 0:
		return plain
	if ItemPath.steps(key) == 0:
		return "%s, %s" % [plain, ItemPath.effect_at(key, step_of(key))]
	# Nur die Zahl wechselt: „obere Seite wächst +3“ → „… +6“.
	var number := str(ItemPath.value(key, step_of(key)))
	var out := plain.replace("+" + str(ItemPath.value(key, 0)), "+" + number)
	return out + "en" if out.ends_with("Auslösung") and number != "1" else out

# --- Modul ---

## Die Notiz seiner Karte: nur der Meisterschritt sagt etwas, die Fundstufe steht schon als Stufe da.
static func part_note(part_id: String) -> String:
	return PART_NOTES.get(part_id, PART_NOTE) if ItemPath.mastered(paths, ItemPath.part(part_id)) else ""

static func part_hover(part: ComboPart) -> String:
	var key := ItemPath.part(part.id)
	return with_hover(under(part.description, ItemPath.text(key, step_of(key)) if ItemPath.mastered(paths, key) else ""), key)

# --- Bausteine ---

static func _sentence(key: String, plain: String) -> String:
	return ItemPath.text(key, step_of(key)) if step_of(key) > 0 else plain

## text, darunter die Marken, wenn das Ding ausgebaut ist.
static func with_marks(text: String, key: String) -> String:
	return under(text, own_marks(key))

## Dasselbe mit „Ausbau 2 von 4, vorher +4 Mult“ hinter den Marken.
static func with_hover(text: String, key: String) -> String:
	return under(text, "%s  %s" % [own_marks(key), hover_line(key, step_of(key))]) if step_of(key) > 0 else text

static func under(text: String, line: String) -> String:
	return text if line == "" else text + "\n" + line

## Die Marken des laufenden Laufs, "" ohne Ausbau.
static func own_marks(key: String) -> String:
	return marks(key, step_of(key)) if step_of(key) > 0 else ""

## „▮▮▯◇“: gegangene Schritte voll, zuletzt der Meisterschritt als Raute.
static func marks(key: String, step: int) -> String:
	if not ItemPath.has(key):
		return ""
	var numbers := ItemPath.steps(key)
	return DONE.repeat(clampi(step, 0, numbers)) + OPEN.repeat(numbers - clampi(step, 0, numbers)) \
		+ (MASTER if ItemPath.is_master(key, step) else MASTER_OPEN)

## „Ausbau 2 von 4, vorher +4 Mult“; ohne eigene Zahl davor nur der Stand.
static func hover_line(key: String, step: int) -> String:
	if step <= 0:
		return ""
	var before := ItemPath.effect_at(key, 0) if ItemPath.value(key, 0) > 0 else ""
	return "Ausbau %d von %d" % [step, ItemPath.last(key)] + (", vorher " + before if before != "" else "")
