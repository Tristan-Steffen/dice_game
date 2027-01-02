class_name RunChoiceView
extends Control
## Die WAHLEN nach einem Lauf auf dem Grubenboden (docs/plan_aufwertungskarten_prestige.md, 1.6): auf dem oberen Rahmen links die
## Kopfzeile, in der Mitte je MARKE eine Lampe (PitRailBody) mit ihrem Schild, rechts NEU MISCHEN; darunter bis zu drei Karten, jede
## mit der Reihe aller Ausbauten. Den Körper stellt scene_root an body_center_px. Der erste Klick wählt an, der zweite nimmt; malt
## und meldet nur.

signal marked(card: int)
signal picked(card: int)
signal remix_requested

const REMIX_TEXT := "NEU MISCHEN"
const NEW_TEXT := "neu für dich"
const FOUND_WORDS := "gefunden in "
const DOUBLE_TEXT := "ZÄHLT DOPPELT"
const UNSAVED_TEXT := "NICHT GESPEICHERT"
const SHOP_TEXT := "LIEGT IM NÄCHSTEN LADEN"
const FIRST_RUN_TEXT := "ERSTER LAUF"
const MARK_TEXT := "%d LAMPEN"
const MASTER_TEXT := "◇ Meister: %s"
const COUNT_TEXT := "%d von %d"
const CARDS := RunChoices.CARDS

const CARD_BG := Color(0.035, 0.04, 0.075, 0.94)
const EDGE := Color(0.5, 0.55, 0.68, 0.5)
const HOVER_EDGE := Color(0.85, 0.9, 1.0, 0.9)
const NEST_BG := Color(0.012, 0.014, 0.03)
const NEST_EDGE := Color(0.3, 0.33, 0.46, 0.6)

## Maße in Welt-Einheiten, denn die Körper haben ihre feste Größe; eine Diskette bestimmt Breite und Höhe der Karte.
const HEAD := DicePit.RAIL
const LAMP_FONT := 0.5
## Zwischen Lampe und Schild, zwischen Schild und nächster Lampe, und zu beiden Seiten der Reihe.
const LAMP_NEAR := 0.16
const LAMP_FAR := 0.5
const LAMP_CLEAR := 0.7
const SIDE := 0.5
const GAP := 0.4
const FOOT := 0.4
const PAD := 0.25
const NAME_HIGH := 1.0
const REASON_HIGH := 0.6
const BODY_HIGH := 6.9
## Ein angehobener Körper wächst aufs Auge zu; die Begründung darüber bleibt frei.
const BODY_GAP := 0.4
## Modul und Riegel sind kleiner als eine Diskette: unter ihnen steht, was sie tun.
const SMALL_BODY_HIGH := 3.7
const STEPS_HIGH := 0.8
const MASTER_HIGH := 0.54
const TAG_HIGH := 0.62
const BUTTON := Vector2(5.4, 1.1)
const HEAD_FONT := 0.62
const NAME_FONT := 0.8
const REASON_FONT := 0.44
const DETAIL_FONT := 0.66
const STEP_FONT := 0.5
const MASTER_FONT := 0.44
const CHANGE_FONT := 1.05
const TAG_FONT := 0.44

var state: Dictionary = {}
## Display-Pixel je Welt-Einheit.
var ppw := 1.0
var hovered := -1
## Die angewählte Karte (-1 = keine).
var chosen := -1
## Solange die genommene geht, nimmt die Seite nichts an.
var accepting := true
## Deckkraft der Karten; die Kopfzeile bleibt.
var cards_alpha := 1.0:
	set(value):
		cards_alpha = value
		if _root != null:
			_root.modulate.a = value

var remix_button: Button
var _root: Control
var _panels: Array[Panel] = []

func _init() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE

# --- Reiner Stand --------------------------------------------------------------------

## {level, points, count, current, remix, unsaved (die Datei ließ sich nicht schreiben), lamps (lamps_of), cards: [
## {key, kind, name, rarity (Farbe), reason, detail, steps (Felder der Reihe), from, to, count, last (der Meisterschritt), change,
## tag, master}]};
## ohne offene Wahl ist cards leer und current -1.
static func state_of(prestige: Prestige, unsaved := false) -> Dictionary:
	var current := prestige.current_choice()
	var cards: Array[Dictionary] = []
	if current >= 0:
		for card: Dictionary in prestige.choices[current]["cards"]:
			cards.append(card_of(card))
	return {"level": prestige.choice_level, "points": prestige.choice_points, "count": prestige.choices.size(), "current": current,
		"remix": prestige.can_remix(), "unsaved": unsaved, "lamps": lamps_of(prestige), "cards": cards}

## Je Wahl eine Lampe mit der Marke, die sie brachte, dahinter dunkel die verfehlten: [{label, state, at (Welt-Einheiten von der
## Mitte des Rahmens)}]. „LAMPEN“ steht nur an der ersten Marke.
static func lamps_of(prestige: Prestige) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var current := prestige.current_choice()
	var named := false
	for i in prestige.choices.size():
		var mark := int(prestige.choices[i].get("mark", -1))
		var state := PitRailBody.CHOICE_DONE if int(prestige.choices[i]["done"]) >= 0 \
			else (PitRailBody.CHOICE_NOW if i == current else PitRailBody.CHOICE_WAITS)
		out.append({"label": _mark_label(mark, named), "state": state})
		named = named or mark > 0
	for mark in RunChoices.MARKS:
		if mark > prestige.choice_level:
			out.append({"label": _mark_label(mark, named), "state": PitRailBody.CHOICE_MISSED})
			named = true
	out = out.slice(0, PitRailBody.LAMPS)
	var wide := 0.0
	for lamp in out:
		lamp["at"] = wide + PitRailBody.LAMP_RADIUS
		wide += PitRailBody.LAMP_RADIUS * 2.0 + _label_wide(lamp["label"]) + LAMP_FAR
	for lamp in out:
		lamp["at"] = float(lamp["at"]) - (wide - LAMP_FAR) * 0.5
	return out

static func _mark_label(mark: int, named: bool) -> String:
	if mark < 0:
		return ""
	if mark == RunChoices.FIRST_RUN:
		return FIRST_RUN_TEXT
	return str(mark) if named else MARK_TEXT % mark

static func _label_wide(text: String) -> float:
	return LAMP_NEAR + _string_wide(text, LAMP_FONT) if text != "" else 0.0

## Breite in Welt-Einheiten.
static func _string_wide(text: String, em: float) -> float:
	return ThemeDB.fallback_font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 100).x * em / 100.0

## Halbe Breite, die die Lampen samt Schildern in der Kopfzeile brauchen.
static func lamps_half(lamps: Array) -> float:
	if lamps.is_empty():
		return 0.0
	return PitRailBody.LAMP_RADIUS - float(lamps[0]["at"]) + LAMP_CLEAR

static func card_of(card: Dictionary) -> Dictionary:
	var key := String(card["key"])
	var from := int(card["from"])
	var to := int(card["to"])
	var out := {"key": key, "kind": ItemPath.kind_of(key), "reason": reason_text(card), "detail": "", "steps": steps_of(key),
		"from": from, "to": to, "count": COUNT_TEXT % [to, ItemPath.last(key)], "change": change_of(key, from, to), "tag": tag_text(from, to),
		"master": ItemPath.is_master(key, to), "last": ""}
	if not out["master"]:
		out["last"] = MASTER_TEXT % ItemPath.effect_at(key, ItemPath.last(key))
	var id := ItemPath.id_of(key)
	match String(out["kind"]):
		ItemPath.CHARM:
			var charm := charm_by(id)
			out["name"] = charm.display_name
			out["rarity"] = CharmDiskView.rarity_color(charm.rarity)
		ItemPath.PART:
			var part := part_of(key, to)
			out["name"] = part.base_name
			out["rarity"] = part.rarity_color()
			out["detail"] = part.text_at(part.level) + "\n" + ItemPath.text(key, to)
		ItemPath.ESSENCE:
			var essence := Essence.by_id(id)
			out["name"] = essence.display_name
			out["rarity"] = Pack.rarity_color(int(essence.rarity))
			out["detail"] = ItemPath.text(key, to)
	return out

## Ein Feld je Ausbau, zuletzt der Meisterschritt; eine zweite Zahl in Klammern nennt die Änderung darunter.
static func steps_of(key: String) -> Array[String]:
	var out: Array[String] = []
	for text: String in PathText.step_words(key)["steps"]:
		out.append(text.get_slice(" (", 0))
	out.append(PathText.MASTER_OPEN)
	return out

static func charm_by(id: String) -> Charm:
	for charm in Charm.all():
		if charm.id == id:
			return charm
	return null

## Das Modul in der Stufe, in der es nach dem Ausbau gefunden wird.
static func part_of(key: String, step: int) -> ComboPart:
	var part := ComboPart.make(ItemPath.id_of(key))
	part.level = maxi(1, ItemPath.value(key, step))
	return part

static func reason_text(card: Dictionary) -> String:
	if String(card["role"]) == RunChoices.NEWCOMER:
		return NEW_TEXT
	var hands := int(card["hands"])
	var share := roundi(float(card["share"]) * 100.0)
	var word := "%d Hand" % hands if hands == 1 else "%d Hände" % hands
	return "%s, im Schnitt %d %% der Punkte" % [word, share] if share > 0 else word + " dabei"

## Der erste Ausbau bringt die Zusage; doppelt zählt er nur, wo der Weg zwei Schritte hergibt.
static func tag_text(from: int, to: int) -> String:
	if from > 0:
		return ""
	return "%s · %s" % [DOUBLE_TEXT, SHOP_TEXT] if to - from > 1 else SHOP_TEXT

## Die Änderung als {lead, old, new}: „+14 → +24 Mult“. Gleiches steht nur einmal, am Meisterschritt nur das Neue; daß eine Stufe
## die des FUNDS ist, sagt der Text unter dem Körper.
static func change_of(key: String, from: int, to: int) -> Dictionary:
	if ItemPath.is_master(key, to):
		return {"lead": "", "old": "", "new": ItemPath.effect_at(key, to)}
	var old := ItemPath.effect_at(key, from).trim_prefix(FOUND_WORDS).split(" ")
	var new := ItemPath.effect_at(key, to).trim_prefix(FOUND_WORDS).split(" ")
	var lead: Array[String] = []
	while old.size() > 1 and new.size() > 1 and old[0] == new[0]:
		lead.append(old[0])
		old.remove_at(0)
		new.remove_at(0)
	var back := 0
	# Zwei Zahlen brauchen auf beiden Seiten ihre Wörter: „+5 Basis, +2 Mult → +18 Basis, +5 Mult“.
	var pair := " ".join(old).contains(",") or " ".join(old).contains("(max.")
	while not pair and old.size() > 1 and new.size() - back > 1 and PathText.same_word(old[-1], new[new.size() - 1 - back]):
		old.remove_at(old.size() - 1)
		back += 1
	return {"lead": " ".join(lead), "old": " ".join(old), "new": " ".join(new)}

static func change_plain(change: Dictionary) -> String:
	if change["old"] == "":
		return change["new"]
	return ("%s " % change["lead"] if change["lead"] != "" else "") + "%s → %s" % [change["old"], change["new"]]

# --- Lage ----------------------------------------------------------------------------

## Reine Lage in fenster-lokalen Pixeln: {head, button, cards: [{card, name, reason, body, detail, steps, change, last, tag}]}.
## kinds: je Karte ihre Art; die Spalten sind immer die von dreien, weniger Karten stehen mittig. lamps: lamps_of.
static func layout(area: Vector2, scale_px: float, kinds: Array, lamps: Array = []) -> Dictionary:
	var k := scale_px
	var wide := area.x / k
	var high := area.y / k
	var head := Rect2(SIDE, 0.0, wide * 0.5 - lamps_half(lamps) - SIDE, HEAD)
	var button := Rect2(wide - SIDE - BUTTON.x, (HEAD - BUTTON.y) * 0.5, BUTTON.x, BUTTON.y)
	var col := (wide - SIDE * 2.0 - GAP * float(CARDS - 1)) / float(CARDS)
	var left := (wide - col * kinds.size() - GAP * float(maxi(0, kinds.size() - 1))) * 0.5
	var cards: Array[Dictionary] = []
	for i in kinds.size():
		var card := Rect2(left + float(i) * (col + GAP), HEAD, col, high - HEAD - FOOT)
		var inner := card.position.x + PAD
		var room := col - PAD * 2.0
		var y := card.position.y + PAD * 0.6
		var name_box := Rect2(inner, y, room, NAME_HIGH)
		var reason := Rect2(inner, name_box.end.y, room, REASON_HIGH)
		var field := Rect2(inner, reason.end.y + BODY_GAP, room, BODY_HIGH)
		var small: bool = String(kinds[i]) != ItemPath.CHARM
		var body := Rect2(field.position, Vector2(room, SMALL_BODY_HIGH if small else BODY_HIGH))
		var detail := Rect2(inner + PAD, body.end.y, room - PAD * 2.0, field.end.y - body.end.y)
		var steps := Rect2(inner, field.end.y + PAD * 0.4, room, STEPS_HIGH)
		var tag := Rect2(inner, card.end.y - PAD * 0.6 - TAG_HIGH, room, TAG_HIGH)
		var last := Rect2(inner, tag.position.y - MASTER_HIGH, room, MASTER_HIGH)
		var change := Rect2(inner, steps.end.y, room, last.position.y - steps.end.y)
		var out := {"card": card, "name": name_box, "reason": reason, "body": body, "detail": detail, "steps": steps, "change": change,
			"last": last, "tag": tag}
		for part: String in out:
			out[part] = _scaled(out[part], k)
		cards.append(out)
	return {"head": _scaled(head, k), "button": _scaled(button, k), "cards": cards}

static func _scaled(rect: Rect2, k: float) -> Rect2:
	return Rect2(rect.position * k, rect.size * k)

func current_layout() -> Dictionary:
	return layout(size, ppw, _kinds(), state.get("lamps", []))

func _kinds() -> Array:
	return (state.get("cards", []) as Array).map(func(card: Dictionary) -> String: return card["kind"])

## Mitte des Körpers i in Display-Pixeln.
func body_center_px(i: int) -> Vector2:
	return position + (current_layout()["cards"][i]["body"] as Rect2).get_center()

func card_at(pixel: Vector2) -> int:
	var cards: Array = current_layout()["cards"]
	for i in cards.size():
		if (cards[i]["card"] as Rect2).has_point(pixel - position):
			return i
	return -1

# --- Bedienung -----------------------------------------------------------------------

## Je Bild aus scene_root: der Zeiger liegt auf dem Tisch.
func hover_at(pixel: Vector2) -> void:
	var i := card_at(pixel) if visible and accepting else -1
	if i != hovered:
		hovered = i
		_paint()

func press(i: int) -> void:
	if not accepting or i < 0 or i >= _panels.size():
		return
	if i == chosen:
		picked.emit(i)
		return
	chosen = i
	_paint()
	marked.emit(i)

func _on_card_input(event: InputEvent, i: int) -> void:
	var button := event as InputEventMouseButton
	if button != null and button.pressed and button.button_index == MOUSE_BUTTON_LEFT:
		press(i)

# --- Bau -----------------------------------------------------------------------------

## Der EINE Schreiber: baut die Seite aus state_of; angewählt ist danach nichts.
func set_state(new_state: Dictionary) -> void:
	state = new_state
	hovered = -1
	chosen = -1
	for child in get_children():
		remove_child(child)
		child.queue_free()
	_panels.clear()
	remix_button = null
	var lay := current_layout()
	_build_head(lay["head"])
	_build_lamp_labels()
	if bool(state["remix"]) and int(state["current"]) >= 0:
		remix_button = PrestigeView.put_button(self, lay["button"], REMIX_TEXT, HEAD_FONT * 0.9 * ppw, HubView.STEEL)
		remix_button.name = "Remix"
		remix_button.pressed.connect(func() -> void:
			if accepting:
				remix_requested.emit())
	_root = Control.new()
	_root.name = "Cards"
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.modulate.a = cards_alpha
	add_child(_root)
	for i in (state["cards"] as Array).size():
		_build_card(i, state["cards"][i], lay["cards"][i])
	_paint()

func _build_head(box: Rect2) -> void:
	var row := HBoxContainer.new()
	row.name = "Head"
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.alignment = BoxContainer.ALIGNMENT_BEGIN
	add_child(row)
	var texts := ["%d LAMPEN" % int(state["level"]), "·", "+%s" % BigNumber.short(float(state["points"]))]
	var tints := [CasinoStyle.CREAM, PrestigeView.MUTED, PrestigeView.PRESTIGE_COLOR]
	if bool(state["unsaved"]):
		texts.append_array(["·", UNSAVED_TEXT])  # die Wahlen zählen auch die Lampen
		tints.append_array([PrestigeView.MUTED, CasinoStyle.CARD_MALUS])
	elif int(state["current"]) >= 0:
		texts.append_array(["·", "WAHL %d VON %d" % [int(state["current"]) + 1, int(state["count"])]])
		tints.append_array([PrestigeView.MUTED, CasinoStyle.CREAM])
	var font := get_theme_default_font()
	var grade := HEAD_FONT * ppw
	while grade > 8.0 and font.get_string_size("  ".join(texts), HORIZONTAL_ALIGNMENT_LEFT, -1, int(grade)).x + grade * 2.0 > box.size.x:
		grade *= 0.96
	row.add_theme_constant_override("separation", int(grade * 0.4))
	for i in texts.size():
		if i == 2:
			var mark := PrestigeView.put_mark(row, Rect2(), PrestigeView.Mark.PRESTIGE, PrestigeView.PRESTIGE_COLOR)
			mark.custom_minimum_size = Vector2.ONE * grade
			mark.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(CasinoStyle.label(texts[i], grade, tints[i]))
	row.position = box.position
	row.size = box.size

## Die Schilder rechts neben den Lampen; eine verfehlte Marke steht matt.
func _build_lamp_labels() -> void:
	var lamps: Array = state["lamps"]
	for i in lamps.size():
		var text := String(lamps[i]["label"])
		if text == "":
			continue
		var left := size.x * 0.5 + (float(lamps[i]["at"]) + PitRailBody.LAMP_RADIUS + LAMP_NEAR) * ppw
		var missed: bool = lamps[i]["state"] == PitRailBody.CHOICE_MISSED
		PrestigeView.put_label(self, Rect2(left, 0.0, _string_wide(text, LAMP_FONT) * ppw + 4.0, HEAD * ppw), text, LAMP_FONT * ppw,
			PrestigeView.MUTED if missed else PrestigeView.PRESTIGE_COLOR).name = "Mark%d" % i

func _build_card(i: int, card: Dictionary, lay: Dictionary) -> void:
	var panel := Panel.new()
	panel.name = "Card%d" % i
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	panel.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	panel.gui_input.connect(_on_card_input.bind(i))
	_root.add_child(panel)
	var box: Rect2 = lay["card"]
	panel.position = box.position
	panel.size = box.size
	_panels.append(panel)
	var at := func(part: String) -> Rect2: return Rect2((lay[part] as Rect2).position - box.position, (lay[part] as Rect2).size)
	var center := HORIZONTAL_ALIGNMENT_CENTER
	PrestigeView.put_label(panel, at.call("name"), card["name"], NAME_FONT * ppw, card["rarity"], center).name = "Name"
	PrestigeView.put_label(panel, at.call("reason"), card["reason"], REASON_FONT * ppw, PrestigeView.MUTED.lerp(Color.WHITE, 0.3), center).name = "Reason"
	if String(card["kind"]) != ItemPath.CHARM:
		_build_nest(panel, at.call("body"), String(card["kind"]))
		var detail := PrestigeView.put_label(panel, at.call("detail"), card["detail"], DETAIL_FONT * ppw, CasinoStyle.CREAM, center, true)
		detail.name = "Detail"
		detail.vertical_alignment = VERTICAL_ALIGNMENT_TOP
		EffectText.colorize(detail)
	var steps := StepRow.new()
	steps.name = "Steps"
	steps.words = card["steps"]
	steps.from = card["from"]
	steps.to = card["to"]
	steps.count = card["count"]
	steps.grade = STEP_FONT * ppw
	panel.add_child(steps)
	steps.position = (at.call("steps") as Rect2).position
	steps.size = (at.call("steps") as Rect2).size
	_build_change(panel, at.call("change"), card)
	PrestigeView.put_label(panel, at.call("last"), card["last"], MASTER_FONT * ppw, PrestigeView.MUTED.lerp(Color.WHITE, 0.3), center).name = "Last"
	PrestigeView.put_label(panel, at.call("tag"), card["tag"], TAG_FONT * ppw, CasinoStyle.GOLD, center).name = "Tag"

## Das dunkle Bett unter einem kleinen Körper.
func _build_nest(panel: Panel, box: Rect2, kind: String) -> void:
	var foot := Vector2(ComboPartBody.HULL.x, ComboPartBody.HULL.y) if kind == ItemPath.PART else Vector2(StampStick.LENGTH, StampStick.WIDTH)
	var wide := (foot + Vector2.ONE * 0.5) * ppw
	var nest := Panel.new()
	nest.mouse_filter = Control.MOUSE_FILTER_IGNORE
	nest.add_theme_stylebox_override("panel", CasinoStyle.flat_box(NEST_BG, NEST_EDGE, ppw * 0.04, ppw * 0.25, 0.0))
	panel.add_child(nest)
	nest.position = box.get_center() - wide * 0.5
	nest.size = wide

func _build_change(panel: Panel, box: Rect2, card: Dictionary) -> void:
	var change: Dictionary = card["change"]
	var plain := change_plain(change)
	var font := get_theme_default_font()
	var grade := int(CHANGE_FONT * ppw)
	var need := font.get_multiline_string_size(plain, HORIZONTAL_ALIGNMENT_CENTER, box.size.x, grade)
	while grade > 8 and (need.y > box.size.y or need.x > box.size.x):
		grade -= 1
		need = font.get_multiline_string_size(plain, HORIZONTAL_ALIGNMENT_CENTER, box.size.x, grade)
	var good := PrestigeView.PRESTIGE_COLOR if card["master"] else CasinoStyle.CARD_BONUS
	var text := RichTextLabel.new()
	text.name = "Change"
	text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text.scroll_active = false
	text.add_theme_font_size_override("normal_font_size", grade)
	text.add_theme_constant_override("line_separation", 0)
	panel.add_child(text)
	text.position = Vector2(box.position.x, box.get_center().y - need.y * 0.5)
	text.size = Vector2(box.size.x, need.y + 2.0)
	text.push_paragraph(HORIZONTAL_ALIGNMENT_CENTER)
	if change["old"] != "":
		text.push_color(PrestigeView.INK)
		text.add_text(plain.substr(0, plain.length() - String(change["new"]).length()))
		text.pop()
	text.push_color(good)
	text.add_text(change["new"])
	text.pop()
	text.pop()

func _paint() -> void:
	for i in _panels.size():
		var edge := EDGE
		var width := 0.05
		if i == chosen:
			edge = CasinoStyle.GOLD
			width = 0.13
		elif i == hovered:
			edge = HOVER_EDGE
			width = 0.08
		var box := CasinoStyle.flat_box(CARD_BG, edge, width * ppw, 0.3 * ppw, 0.0)
		if i == chosen:
			box.shadow_color = Color(CasinoStyle.GOLD, 0.35)
			box.shadow_size = int(0.2 * ppw)
		_panels[i].add_theme_stylebox_override("panel", box)

## Die Reihe aller Ausbauten, ein Feld je Schritt: gegangene weiß, was dieser Ausbau dazubringt grün, der Meisterschritt in
## Limette, offene nur umrandet; dahinter „2 von 4“.
class StepRow extends Control:
	const PAD_EM := 0.42
	const GAP_EM := 0.26
	const COUNT_GAP_EM := 0.6

	var words: Array[String] = []
	var from := 0
	var to := 0
	var count := ""
	var grade := 12.0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	## Farbe des Schritts step (ab 1).
	func tint_of(step: int) -> Color:
		if step > to:
			return PrestigeView.MUTED
		if step <= from:
			return PrestigeView.INK
		return PrestigeView.PRESTIGE_COLOR if step == words.size() else CasinoStyle.CARD_BONUS

	func _wide(text: String, px: int) -> float:
		return get_theme_default_font().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x

	## Breite der ganzen Reihe in dieser Schrift.
	func row_wide(px: int) -> float:
		var out := COUNT_GAP_EM * px + _wide(count, px)
		for word in words:
			out += _wide(word, px) + (PAD_EM * 2.0 + GAP_EM) * px
		return out - GAP_EM * px

	func fitting() -> int:
		var px := int(grade)
		while px > 8 and row_wide(px) > size.x:
			px -= 1
		return px

	func _draw() -> void:
		var font := get_theme_default_font()
		var px := fitting()
		var x := (size.x - row_wide(px)) * 0.5
		var base := size.y * 0.5 + (font.get_ascent(px) - font.get_descent(px)) * 0.5
		for i in words.size():
			var full := i < to
			var tint := tint_of(i + 1)
			var box := Rect2(x, size.y * 0.06, _wide(words[i], px) + PAD_EM * 2.0 * px, size.y * 0.88)
			draw_style_box(CasinoStyle.flat_box(tint if full else Color(tint, 0.06), tint, maxf(2.0, px * 0.07), px * 0.25, 0.0), box)
			var text := PathText.MASTER if full and i == words.size() - 1 else words[i]
			draw_string(font, Vector2(x + PAD_EM * px, base), text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, CasinoStyle.INK if full else PrestigeView.INK)
			x = box.end.x + GAP_EM * px
		draw_string(font, Vector2(x + (COUNT_GAP_EM - GAP_EM) * px, base), count, HORIZONTAL_ALIGNMENT_LEFT, -1, px, PrestigeView.INK)
