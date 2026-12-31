class_name LoadoutView
extends Control
## Der BESTAND im Hub: solange der Zeiger an der Theke auf einem Charm oder Patch liegt, stehen hier die
## eigenen Charms bzw. Expansions samt Patches. Malt nur; die Daten bauen charms() und expansions().

## Schrift (u = Hub-Breite / 100): alle Karten teilen sich EINE Größe, die größte, mit der jede ganz dasteht.
const FONT_UNITS := 2.6
const FONT_FLOOR := 1.3
const FONT_STEP := 0.1
const NAME_SCALE := 1.12
const TITLE_UNITS := 2.8
const PAD_UNITS := 0.9
const GAP_UNITS := 0.8
const STRIPE_UNITS := 0.45
const CARD_BG := Color(0.07, 0.065, 0.16, 0.9)
const LIT_BG := Color(0.16, 0.13, 0.08, 0.95)

const CHARMS_TITLE := "DEINE CHARMS"
const CHARMS_EMPTY := "Noch kein Charm im Projektor."
const RIG_TITLE := "DEINE EXPANSIONS"
const RIG_EMPTY := "Noch keine Expansion. Die erste kommt nach Etappe 1."

var unit_px := 10.0
## {title, count, empty, cards: [{name, tag, color, body, lit, rows: [{name, color, effect}]}]}; leer = fort.
var data := {}
var _built_for := Vector2.ZERO
var _cards: Array[Rect2] = []
var _font_px := 0
## Ein volles Dock langer Texte: der Name läuft in den Satz hinein, statt über ihm zu stehen.
var _run_in := false

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false

## Der EINE Schreiber: baut nur bei neuem Inhalt oder neuer Größe.
func seat(next: Dictionary) -> void:
	visible = not next.is_empty()
	if next == data and size == _built_for:
		return
	data = next.duplicate(true)
	_built_for = size
	_build()

## Der Charm auf Platz lit (dem der überfahrene Ausbau gilt) steht golden.
static func charms(run: GameRun, lit := -1) -> Dictionary:
	var cards: Array = []
	for charm in run.owned_charms:
		# Die Marken stehen beim Namen: eine eigene Zeile sprengte das volle Dock.
		cards.append({"name": ("%s %s" % [charm.display_name, PathText.charm_marks(charm)]).strip_edges(), "tag": "",
			"color": charm.rarity_color(), "body": PathText.plain_charm(charm), "lit": cards.size() == lit, "rows": []})
	return {"title": CHARMS_TITLE, "count": "%d / %d" % [run.owned_charms.size(), run.charm_capacity()],
		"empty": CHARMS_EMPTY, "cards": cards}

## Die Expansion lit_id (die der überfahrene Patch meint) steht golden.
static func expansions(run: GameRun, lit_id := "") -> Dictionary:
	var cards: Array = []
	for place in run.rig.owned.size():
		var sheet := RigTable.sheet(run, place)
		var rows: Array = []
		var seen: Array[String] = []
		var free := 0
		for row: Dictionary in sheet["rows"]:
			if bool(row["empty"]):
				free += 1
			elif not seen.has(String(row["name"])):
				# Gleiche Patches addieren sich: eine Zeile mit ×n.
				seen.append(String(row["name"]))
				var n := int(row["count"])
				rows.append({"name": String(row["name"]) + (" ×%d" % n if n > 1 else ""),
					"color": row["color"], "effect": String(row["effect"])})
		cards.append({"name": String(sheet["title"]),
			"tag": "%d Plätze frei" % free if free > 1 else ("1 Platz frei" if free == 1 else "voll"),
			"color": CasinoStyle.CREAM, "body": String(sheet["rule"]),
			"lit": run.rig.owned[place].id == lit_id, "rows": rows})
	return {"title": RIG_TITLE, "count": "%d / %d" % [run.rig.owned.size(), ExpansionRig.MAX_OWNED],
		"empty": RIG_EMPTY, "cards": cards}

func card_rects() -> Array[Rect2]:
	return _cards

func font_px() -> int:
	return _font_px

## Klartext des Bestands (Tests).
func plain_text() -> String:
	var out: Array[String] = []
	for child in get_children():
		if child is RichTextLabel:
			out.append((child as RichTextLabel).get_parsed_text())
		elif child is Label:
			out.append((child as Label).text)
	return "\n".join(out)

## Die Zeilen einer Karte: [{plain, bb, scale}].
func _lines_of(card: Dictionary) -> Array:
	if _run_in and String(card["body"]) != "" and (card["rows"] as Array).is_empty():
		return [{"plain": "%s  %s" % [card["name"], card["body"]],
			"bb": "%s  %s" % [_tinted(String(card["name"]), card["color"]), EffectText.bbcode(String(card["body"]))], "scale": 1.0}]
	var out: Array = [{"plain": String(card["name"]), "bb": _tinted(String(card["name"]), card["color"]), "scale": NAME_SCALE}]
	if String(card["body"]) != "":
		out.append({"plain": String(card["body"]), "bb": EffectText.bbcode(String(card["body"])), "scale": 1.0})
	for row: Dictionary in card["rows"]:
		out.append({"plain": "%s  %s" % [row["name"], row["effect"]],
			"bb": "%s  %s" % [_tinted(String(row["name"]), row["color"]), EffectText.bbcode(String(row["effect"]))], "scale": 1.0})
	return out

static func _tinted(text: String, color: Color) -> String:
	return "[color=#%s]%s[/color]" % [color.to_html(false), text.replace("[", "[lb]")]

func _text_width() -> float:
	return size.x - unit_px * (PAD_UNITS * 2.0 + STRIPE_UNITS)

func _line_height(line: Dictionary, px: int) -> float:
	var font := get_theme_font("normal_font", "RichTextLabel")
	var grade := int(px * float(line["scale"]))
	# Etwas schmaler gemessen als gesetzt: die Überlagerung bricht nie später um als das Maß.
	return ShopController.wrapped_height(font, String(line["plain"]), _text_width() * 0.97, grade, 1)

func _card_height(card: Dictionary, px: int) -> float:
	var h := unit_px * PAD_UNITS
	for line: Dictionary in _lines_of(card):
		h += _line_height(line, px)
	return h

func _build() -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	_cards.clear()
	queue_redraw()
	if data.is_empty() or size.x < 20.0:
		return
	var head_h := unit_px * TITLE_UNITS * 1.6
	var pad := unit_px * PAD_UNITS
	for entry: Array in [["Titel", String(data["title"]), CasinoStyle.GOLD, HORIZONTAL_ALIGNMENT_LEFT],
			["Zahl", String(data["count"]), CasinoStyle.CARD_TEXT, HORIZONTAL_ALIGNMENT_RIGHT]]:
		var head := CasinoStyle.label(entry[1], unit_px * TITLE_UNITS, entry[2], entry[3])
		head.name = entry[0]
		head.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		head.size = Vector2(size.x, head_h)
		add_child(head)
	var cards: Array = data["cards"]
	if cards.is_empty():
		var note := CasinoStyle.label(String(data["empty"]), unit_px * 2.2, CasinoStyle.CARD_MUTED)
		note.name = "Leer"
		note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		note.position = Vector2(0.0, head_h)
		note.size = Vector2(size.x, unit_px * 10.0)
		add_child(note)
		return
	var gap := unit_px * GAP_UNITS
	var room := size.y - head_h - gap * float(cards.size() - 1)
	var share := FONT_UNITS
	_run_in = false
	while true:
		_font_px = maxi(8, int(unit_px * share))
		var need := 0.0
		for card: Dictionary in cards:
			need += _card_height(card, _font_px)
		if need <= room or (_run_in and share <= FONT_FLOOR):
			break
		share -= FONT_STEP
		if share <= FONT_FLOOR and not _run_in:
			_run_in = true
			share = FONT_UNITS
	var y := head_h
	for i in cards.size():
		var card: Dictionary = cards[i]
		var h := _card_height(card, _font_px)
		_cards.append(Rect2(0.0, y, size.x, h))
		var at := y + pad * 0.5
		for line: Dictionary in _lines_of(card):
			var line_h := _line_height(line, _font_px)
			_text("Zeile%d_%d" % [i, get_child_count()], String(line["bb"]), int(_font_px * float(line["scale"])),
				Rect2(unit_px * (PAD_UNITS + STRIPE_UNITS), at, _text_width(), line_h))
			at += line_h
		if String(card["tag"]) != "":
			var tag := CasinoStyle.label(String(card["tag"]), _font_px, CasinoStyle.CARD_MUTED, HORIZONTAL_ALIGNMENT_RIGHT)
			tag.position = Vector2(0.0, y + pad * 0.5)
			tag.size = Vector2(size.x - pad, unit_px)
			add_child(tag)
		y += h + gap

func _text(part: String, bb: String, px: int, rect: Rect2) -> void:
	var rich := RichTextLabel.new()
	rich.name = part
	rich.bbcode_enabled = true
	rich.scroll_active = false
	rich.clip_contents = false
	rich.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rich.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rich.add_theme_font_size_override("normal_font_size", px)
	rich.add_theme_color_override("default_color", CasinoStyle.CARD_TEXT)
	rich.text = bb
	rich.position = rect.position
	rich.size = rect.size
	add_child(rich)

func _draw() -> void:
	var cards: Array = data.get("cards", [])
	for i in mini(cards.size(), _cards.size()):
		var lit := bool(cards[i]["lit"])
		var rect := _cards[i]
		draw_style_box(CasinoStyle.flat_box(LIT_BG if lit else CARD_BG, CasinoStyle.GOLD if lit else Color(1, 1, 1, 0.12),
			unit_px * (0.25 if lit else 0.12), unit_px * 0.6, 0.0), rect)
		draw_rect(Rect2(rect.position + Vector2(0.0, rect.size.y * 0.12), Vector2(unit_px * STRIPE_UNITS, rect.size.y * 0.76)),
			CasinoStyle.GOLD if lit else cards[i]["color"])
