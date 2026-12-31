class_name LexikonBand
extends RefCounted
## Die reine Ordnung des Lexikon-Bands (docs/plan_lexikon_grube.md): Zeilen in Einheiten, v nach
## Bild-unten. Charms liegen im Raster mit einem Fach, alles übrige steht in Zeilen.

const WIDTH := 19.4
## Display-Pixel je Einheit; Text wird in ganzen Pixeln gemessen und gemalt.
const PX := 48.0
const TEXT_PX := 30
const TITLE_PX := 50
const META_PX := 26
## Der Weg eines Dings: Überschrift, Zahlenschritte, darunter der Meisterschritt als Satz.
const PATH_PX := 28
const PATH_HEAD := 0.85
const PATH_LINE := 1.05
const PATH_GAP := 0.2
const PATH_MARK := 0.75
## Die Richtungen eines Charms: darüber eine Zeile, die sagt, daß nur eine geht.
const WAYS_HEAD := "Ausbau, nur eine Richtung:"

const KIND_HEADING := "heading"
const KIND_GROUP := "group"
const KIND_GRID := "grid"
const KIND_DRAWER := "drawer"
const KIND_ROW := "row"

const GRID_COLUMNS := 3
const HEADING_HEIGHT := 3.0
const GROUP_HEIGHT := 1.6
const GRID_HEIGHT := 8.4
## Mitte der Diskette unter der Oberkante ihrer Raster-Zeile.
const DISK_V := 3.45
const ROW_GAP := 0.3
const SIDE := 0.4
const TITLE_HEIGHT := 1.55
const TEXT_PAD := 0.35
const DRAWER_PAD := 0.9
const TAIL := 2.0
## Ein Würfel steht hoch und ragt im Bild nach oben: er liegt etwas unter der Zeilenmitte.
const DIE_DROP := 0.4

## Körper-Arten einer Zeile.
const BODY_DISK := "disk"
const BODY_DIE := "die"
const BODY_MATERIAL := "material"
const BODY_STICK := "stick"
const BODY_PART := "part"
const BODY_PACK := "pack"
const BODY_CHIP := "chip"

## Textkante und Mindesthöhe einer Zeile je Kategorie (ohne Eintrag: Schild ohne Körper).
const ROW_SHAPES := {
	Lexikon.CAT_ESSENZEN: Vector2(4.4, 4.2),
	Lexikon.CAT_MATERIALIEN: Vector2(8.2, 4.2),
	Lexikon.CAT_STEMPEL: Vector2(6.2, 3.6),
	Lexikon.CAT_MODULE: Vector2(4.4, 4.2),
	Lexikon.CAT_PAKETE: Vector2(7.4, 5.0),
	Lexikon.CAT_REGELN: Vector2(4.4, 3.6),
}
const PLAIN_SHAPE := Vector2(1.1, 2.6)
## Begriffe mit einem großen Zeichen links.
const SIGNS := {Lexikon.BASISPUNKTE: "+10", Lexikon.MULT: "+4", Lexikon.KRIT: "×2", Lexikon.ENERGIE: "⚡"}
const SIGN_SHAPE := Vector2(5.2, 4.0)
const CHIPS_HEIGHT := 2.6
const CHIP_PITCH := 2.5
const FORMS_ID := "stamp:formen"
const FORM_CELL := 0.42
const FORM_PITCH := Vector2(2.6, 2.8)

static var _text_heights := {}

# --- Zeilen --------------------------------------------------------------------------

## Alle Zeilen {kind, chapter, id, ids, title, v, h}; open_id = der Charm, dessen Fach offen steht.
static func rows(open_id := "") -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for chapter in Lexikon.CATEGORIES:
		var ids := Lexikon.chapter_ids(chapter)
		if ids.is_empty():
			continue
		_push(out, {"kind": KIND_HEADING, "chapter": chapter, "title": chapter, "h": HEADING_HEIGHT})
		if chapter == Lexikon.CAT_CHARMS:
			_push_charms(out, ids, open_id)
		elif chapter == Lexikon.CAT_BEGRIFFE:
			for group: Array in Lexikon.CONCEPT_GROUPS:
				var live: Array = (group[1] as Array).filter(func(id: String) -> bool: return ids.has(id))
				if live.is_empty():
					continue
				_push(out, {"kind": KIND_GROUP, "chapter": chapter, "title": group[0], "h": GROUP_HEIGHT})
				for id: String in live:
					_push(out, {"kind": KIND_ROW, "chapter": chapter, "id": id, "h": row_height(id)})
		else:
			for id in ids:
				_push(out, {"kind": KIND_ROW, "chapter": chapter, "id": id, "h": row_height(id)})
	return out

static func _push_charms(out: Array[Dictionary], ids: Array[String], open_id: String) -> void:
	for rarity in range(Pack.RARITY_COMMON, Pack.RARITY_LEGENDARY + 1):
		var tier: Array = ids.filter(func(id: String) -> bool: return int(Lexikon.entry(id)["rarity"]) == rarity)
		if tier.is_empty():
			continue
		_push(out, {"kind": KIND_GROUP, "chapter": Lexikon.CAT_CHARMS, "title": Pack.rarity_name(rarity),
			"rarity": rarity, "h": GROUP_HEIGHT})
		for start in range(0, tier.size(), GRID_COLUMNS):
			var line := tier.slice(start, start + GRID_COLUMNS)
			_push(out, {"kind": KIND_GRID, "chapter": Lexikon.CAT_CHARMS, "ids": line, "rarity": rarity, "h": GRID_HEIGHT})
			if line.has(open_id):
				_push(out, {"kind": KIND_DRAWER, "chapter": Lexikon.CAT_CHARMS, "id": open_id, "rarity": rarity,
					"column": line.find(open_id), "h": drawer_height(open_id)})

static func _push(out: Array[Dictionary], row: Dictionary) -> void:
	var last: Dictionary = out[-1] if not out.is_empty() else {}
	row["v"] = float(last["v"]) + float(last["h"]) if not last.is_empty() else 0.0
	out.append(row)

static func length(list: Array[Dictionary]) -> float:
	return float(list[-1]["v"]) + float(list[-1]["h"]) + TAIL if not list.is_empty() else 0.0

# --- Fragen --------------------------------------------------------------------------

## Index der Zeile bei v (geklemmt).
static func index_at(list: Array[Dictionary], v: float) -> int:
	var low := 0
	var high := list.size() - 1
	while low < high:
		var mid := (low + high + 1) >> 1
		if float(list[mid]["v"]) <= v:
			low = mid
		else:
			high = mid - 1
	return low

## Index der Zeile eines Eintrags; das Raster zählt für seine Charms, -1 = steht nicht auf dem Band.
static func index_of(list: Array[Dictionary], id: String) -> int:
	for i in list.size():
		if list[i]["kind"] == KIND_ROW and list[i]["id"] == id \
				or list[i]["kind"] == KIND_GRID and (list[i]["ids"] as Array).has(id):
			return i
	return -1

## Anfang eines Kapitels, mit rarity der einer Seltenheit darin.
static func chapter_start(list: Array[Dictionary], chapter: String, rarity := -1) -> float:
	for row in list:
		if row["chapter"] != chapter:
			continue
		if rarity < 0 or row["kind"] == KIND_GROUP and int(row.get("rarity", -1)) == rarity:
			return float(row["v"])
	return 0.0

## Die Kapitel samt ihrem Stück Band: [{chapter, from, to}].
static func chapters(list: Array[Dictionary]) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for row in list:
		if out.is_empty() or out[-1]["chapter"] != row["chapter"]:
			out.append({"chapter": row["chapter"], "from": row["v"], "to": row["v"]})
		out[-1]["to"] = float(row["v"]) + float(row["h"])
	return out

# --- Maße ----------------------------------------------------------------------------

static func row_shape(id: String) -> Vector2:
	if SIGNS.has(id):
		return SIGN_SHAPE
	return ROW_SHAPES.get(Lexikon.entry(id)["category"], PLAIN_SHAPE)

static func text_width(id: String) -> float:
	return WIDTH - row_shape(id).x - SIDE - 0.5

static func row_height(id: String) -> float:
	return maxf(row_shape(id).y, TITLE_HEIGHT + text_height(id, text_width(id)) + path_height(id, text_width(id)) + TEXT_PAD + extra_height(id) + ROW_GAP)

## Was unter dem Text noch Platz braucht: die Chips des Gelds, die Formen der Stempel.
static func extra_height(id: String) -> float:
	if id == Lexikon.GELD:
		return CHIPS_HEIGHT
	if id == FORMS_ID:
		return ceilf(float(shapes().size()) / form_columns()) * FORM_PITCH.y + 0.3
	return 0.0

static func drawer_width() -> float:
	return WIDTH - DRAWER_PAD * 2.0

static func drawer_height(id: String) -> float:
	return TITLE_HEIGHT + 0.6 + text_height(id, drawer_width()) + path_height(id, drawer_width()) + 0.9

static func shapes() -> Array:
	var out := BossStamp.SHAPES.keys()
	out.sort_custom(func(a: String, b: String) -> bool:
		var na: int = BossStamp.SHAPES[a].size()
		var nb: int = BossStamp.SHAPES[b].size()
		return na < nb if na != nb else a < b)
	return out

static func form_columns() -> int:
	return int((WIDTH - 1.6) / FORM_PITCH.x)

## Höhe des Textes in Einheiten, nach der Zeilenregel von LexikonText.
static func text_height(id: String, width: float) -> float:
	return _measured(Lexikon.entry(id)["body"], width)

static func _measured(text: String, width: float) -> float:
	var key := "%s|%s" % [text.hash(), width]
	if not _text_heights.has(key):
		var font := _font()
		_text_heights[key] = line_count(text, width * PX - 6.0, font) * font.get_height(TEXT_PX) / PX
	return _text_heights[key]

static func _font() -> Font:
	return ThemeDB.fallback_font if ThemeDB.get_default_theme() == null else ThemeDB.get_default_theme().get_font("font", "Label")

## Was unter dem Text vom Stärkerwerden steht: der alte Weg (nur mit Prestige), sonst die Richtungen des Charms.
static func path_height(id: String, width: float) -> float:
	if Prestige.ENABLED:
		return float(path_layout(id, width)["h"]) if ItemPath.has(id) else 0.0
	return float(ways_layout(id, width)["h"])

static func ways_of(id: String) -> Array[String]:
	return CharmWay.of(id.get_slice(":", 1)) if id.begins_with("charm:") else ([] as Array[String])

## „Straße: +30 Mult (ungewöhnlich)“
static func way_line(way: String) -> String:
	return "%s (%s)" % [CharmWay.text(way).trim_suffix("."), Lexikon.CHARM_RARITY_NAMES[CharmWay.rarity_of(way)]]

## Die Richtungen unter dem Text, Orte ab dessen Unterkante: {head: Rect2, lines: [{way, text, rect}], h}; ohne Ausbau h = 0.
static func ways_layout(id: String, width: float) -> Dictionary:
	var lines: Array[Dictionary] = []
	var ways := ways_of(id)
	if ways.is_empty():
		return {"head": Rect2(), "lines": lines, "h": 0.0}
	var head := Rect2(0.0, PATH_GAP, width, _measured(WAYS_HEAD, width))
	var y := head.end.y + 0.1
	for way in ways:
		var text := way_line(way)
		var high := _measured(text, width - PATH_MARK)
		lines.append({"way": way, "text": text, "rect": Rect2(PATH_MARK, y, width - PATH_MARK, high)})
		y += high + 0.1
	return {"head": head, "lines": lines, "h": y}

## Der Weg unter dem Text, Orte ab dessen Unterkante: {steps: [{text, step (0 = der Anfang vor der Reihe, ohne Feld), rect}],
## master: {text, rect}, h}.
static func path_layout(id: String, width: float) -> Dictionary:
	var steps: Array[Dictionary] = []
	var at := Vector2(0.0, PATH_GAP + PATH_HEAD)
	for token in path_tokens(id):
		var chip := int(token["step"]) > 0
		var wide := _font().get_string_size(token["text"], HORIZONTAL_ALIGNMENT_LEFT, -1, PATH_PX).x / PX + (0.6 if chip else 0.05)
		if at.x > 0.0 and at.x + wide > width:
			at = Vector2(0.0, at.y + PATH_LINE)
		steps.append({"text": token["text"], "step": token["step"], "rect": Rect2(at, Vector2(wide, PATH_LINE - 0.15))})
		at.x += wide + 0.2
	at.y += PATH_LINE
	var text := ItemPath.text(id, ItemPath.last(id))
	var high := _measured(text, width - PATH_MARK)
	return {"steps": steps, "master": {"text": text, "rect": Rect2(PATH_MARK, at.y, width - PATH_MARK, high)}, "h": at.y + high}

## Der Anfang, dahinter ein Feld je Ausbau, zuletzt das des Meisterschritts („+4 Mult →“ „+8“ „+14“ „+24“ „◇“).
static func path_tokens(id: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var words := PathText.step_words(id)
	if words["start"] != "":
		out.append({"text": words["start"] + " →", "step": 0})
	for i in (words["steps"] as Array).size():
		out.append({"text": words["steps"][i], "step": i + 1})
	out.append({"text": PathText.MASTER_OPEN, "step": ItemPath.last(id)})
	return out

static func line_count(text: String, width: float, font: Font) -> int:
	var space := font.get_string_size(" ", HORIZONTAL_ALIGNMENT_LEFT, -1, TEXT_PX).x
	var count := 0
	for paragraph in text.split("\n"):
		count += 1
		var used := 0.0
		for word in paragraph.split(" ", false):
			var w := font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, TEXT_PX).x
			if used > 0.0 and used + space + w > width:
				count += 1
				used = w
			else:
				used += w + (space if used > 0.0 else 0.0)
	return count

# --- Körper --------------------------------------------------------------------------

static func column_u(column: int) -> float:
	return WIDTH * (column + 0.5) / GRID_COLUMNS

## Was auf einer Zeile liegt: [{key, type, id, level, u, v}], v auf dem Band.
static func bodies(row: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var top := float(row["v"])
	if row["kind"] == KIND_GRID:
		for i in (row["ids"] as Array).size():
			out.append(_body(BODY_DISK, row["ids"][i], 0, column_u(i), top + DISK_V))
		return out
	if row["kind"] != KIND_ROW:
		return out
	var id: String = row["id"]
	var mid := top + (float(row["h"]) - ROW_GAP) * 0.5
	var left := SIDE + (row_shape(id).x - SIDE) * 0.5
	match String(row["chapter"]):
		Lexikon.CAT_ESSENZEN:
			out.append(_body(BODY_DIE, id, 0, left, mid + DIE_DROP))
		Lexikon.CAT_MATERIALIEN:
			for level in range(1, DieMaterial.MAX_LEVEL + 1):
				out.append(_body(BODY_MATERIAL, id, level, left + (level - 2) * 2.4 + 0.2, mid + DIE_DROP))
		Lexikon.CAT_STEMPEL:
			if id != FORMS_ID:
				out.append(_body(BODY_STICK, id, 0, left, mid))
		Lexikon.CAT_MODULE:
			out.append(_body(BODY_PART, id, 0, left, mid))
		Lexikon.CAT_PAKETE:
			out.append(_body(BODY_PACK, id, 0, left, mid))
		Lexikon.CAT_BEGRIFFE:
			if id == Lexikon.GELD:
				for i in ChipTrayView.VALUES.size():
					out.append(_body(BODY_CHIP, id, ChipTrayView.VALUES[i], 2.2 + i * CHIP_PITCH,
						top + float(row["h"]) - ROW_GAP - CHIPS_HEIGHT * 0.5))
	return out

static func _body(type: String, id: String, level: int, u: float, v: float) -> Dictionary:
	return {"key": "%s|%s|%d" % [type, id, level], "type": type, "id": id, "level": level, "u": u, "v": v}
