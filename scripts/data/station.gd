class_name Station
extends Resource
## Eine STATION der Werkstatt: das Gerät in der Bucht rechts unter Tasten und Info. Nur Daten
## und Texte - die Handlungen bucht GameRun über die id; geöffnet wird sie mit einer Münze.

# --- Stations-ids (Single Source of Truth) ---
const FUSER := "fuser"
const CHARGER := "charger"
const RESHAPER := "reshaper"
const DISCHARGER := "discharger"
const MILL := "mill"
const COPIER := "copier"
const CONVERTER := "converter"
const SHREDDER := "shredder"
const SOULFORGE := "soulforge"

## Die neun in Katalog-Reihenfolge (Plan Abschnitt 6).
const IDS: Array[String] = [FUSER, CHARGER, RESHAPER, DISCHARGER, MILL, COPIER, CONVERTER,
	SHREDDER, SOULFORGE]
## Höchstens so viele Einlage-Schlitze hat eine Station.
const MAX_SLOTS := 3

@export var id := ""
@export var display_name := ""
## Kurzzeichen für Knoten und Schild (zwei Buchstaben).
@export var glyph := ""
@export var tint := Color.WHITE
## Einlage-Schlitze in Riegel-Größe (0 = das Ziel ist ein Würfel der Bank).
@export var slots := 1
## Das Wort der EINEN Taste.
@export var key_word := ""
@export var description := ""
## Kosten als Text: die Münze ist der Preis jeder Benutzung.
@export var cost_text := ""
const COIN_COST := "1 Münze"

static func _make(station_id: String, title: String, glyph_text: String, color: Color, slot_count: int,
		key: String, text: String, cost: String) -> Station:
	var s := Station.new()
	s.id = station_id
	s.display_name = title
	s.glyph = glyph_text
	s.tint = color
	s.slots = slot_count
	s.key_word = key
	s.description = text
	s.cost_text = cost
	return s

static func all() -> Array[Station]:
	var out: Array[Station] = []
	for station_id in IDS:
		out.append(by_id(station_id))
	return out

static var _by_id: Dictionary = {}

static func by_id(station_id: String) -> Station:
	if _by_id.is_empty():
		for s: Station in [
			_make(FUSER, "Verschmelzer", "VS", Color("#ff8a3d"), 3, "VERSCHMELZEN",
				"Drei Stempel derselben Sorte werden einer der nächsten Klasse.", COIN_COST),
			_make(CHARGER, "Ladestation", "LS", Color("#ffd319"), 1, "LADEN",
				"+1 Ladung auf einen Stempel, höchstens 3.", COIN_COST),
			_make(RESHAPER, "Umpräger", "UP", Color("#3dd6ff"), 2, "UMPRÄGEN",
				"Die Wirkung eines Stempels geht auf die Form eines anderen.", COIN_COST),
			_make(DISCHARGER, "Entlader", "EN", Color("#a66bff"), 3, "ENTLADEN",
				"Gesteckte Stempel entladen beim PRÄGEN der Bank alle Ladungen zufällig im Block.", COIN_COST),
			_make(MILL, "Formfräse", "FF", Color("#c0c8d8"), 1, "FRÄSEN",
				"Eine Zelle an die Form setzen oder eine abnehmen.", COIN_COST),
			_make(COPIER, "Kopierer", "KO", Color("#4d9bff"), 1, "KOPIEREN",
				"Verdoppelt einen Stempel; die Kopie hat 1 Ladung.", COIN_COST),
			_make(CONVERTER, "Wandler", "WA", Color("#ff5fd2"), 1, "WANDELN",
				"Würfelt die Wirkung in ihrer Sorte neu, Wahl aus drei.", COIN_COST),
			_make(SHREDDER, "Schredder", "SR", Color("#ff4d5e"), 1, "SCHREDDERN",
				"Zerstört einen Stempel für Energie.", "1 Münze, gibt Energie"),
			_make(SOULFORGE, "Seelenschmiede", "SS", Color("#7dffb0"), 0, "SCHMIEDEN",
				"Würfelt die Seele eines Würfels der Bank neu, gleiche Seltenheit, Wahl aus drei.",
				COIN_COST),
		]:
			_by_id[s.id] = s
	return _by_id.get(station_id)

static func is_valid_id(station_id: String) -> bool:
	return IDS.has(station_id)

## Reine Werte für die Ansichten ({} = keine Station).
static func view(station_id: String) -> Dictionary:
	var s := by_id(station_id)
	if s == null:
		return {}
	return {"id": s.id, "name": s.display_name, "glyph": s.glyph, "tint": s.tint, "slots": s.slots,
		"key": s.key_word, "text": s.description, "cost": s.cost_text}
