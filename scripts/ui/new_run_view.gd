class_name NewRunView
extends PrestigeView
## Die Karte NEUER LAUF im TitleView, solange Prestige.ENABLED aus ist: drei Stufen rund um die gewählte, darunter
## die vier Startsätze mit den Seiten ihrer Würfel. Stand, Signale und Bausteine sind die der PrestigeView.

const TITLE_WORD := "NEUER LAUF"
const STEP_WORD := "BOSSE"
const STEP_NOTE := "Lampen, vom ersten bis zum letzten"
const STEP_RULE := "Jede Stufe macht jeden Boss %d Lampen länger."
const SET_WORD := "STARTSATZ"
const SET_NOTE := "die Würfel von Block 1"

## Zeichenmaße wie DRAW der PrestigeView.
const TITLE_BOX := Rect2(SIDE, 24.0, WIDE, 88.0)
const STEP_HEAD := Rect2(SIDE, 150.0, WIDE, 40.0)
const TILE_BOX := Rect2(SIDE, 198.0, WIDE, 236.0)
const TILE_COUNT := 3
const TILE_GAP := 16.0
const SET_HEAD := Rect2(SIDE, 460.0, WIDE, 40.0)
const SET_BOX := Rect2(SIDE, 508.0, WIDE, 118.0)
const SET_GAP := 10.0
const WARN_BOX := Rect2(SIDE, 1020.0, WIDE, 48.0)
const FOOT_BOX := Rect2(SIDE, 1080.0, WIDE, 106.0)
const BACK_WIDE := 236.0
const FACE := 56.0
const FACE_GAP := 8.0

var tiles: Array[Button] = []

var _tile_parts: Array[Dictionary] = []  # {word, bosses, best, lock}

func layout() -> void:
	if _built or size.x < 40.0:
		return
	_built = true
	var plan := plan_of(size)
	_k = plan["k"]
	put_label(self, plan["title"], TITLE_WORD, 78.0 * _k, INK, HORIZONTAL_ALIGNMENT_CENTER)
	_put_head(plan["step_head"], STEP_WORD, STEP_NOTE)
	for i in TILE_COUNT:
		_build_tile(plan["tiles"][i], i)
	_put_head(plan["set_head"], SET_WORD, SET_NOTE)
	var ids := StartSet.ids()
	for i in ids.size():
		_build_set(ids[i], plan["sets"][i])
	hint_label = put_label(self, plan["hint"], "", 30.0 * _k, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	back_button = put_button(self, plan["back"], "MENÜ", 34.0 * _k, CasinoStyle.PURPLE.lightened(0.3))
	back_button.pressed.connect(func() -> void: back_requested.emit())
	start_button = put_button(self, plan["start"], "STARTEN", 52.0 * _k, CasinoStyle.GOLD, true)
	start_button.pressed.connect(func() -> void: start_requested.emit())
	_write()

## Reine Lage in eigenen Pixeln: title, step_head, tiles (Stufen), set_head, sets (je Startsatz), hint, back, start; k = Maßstab.
static func plan_of(area: Vector2) -> Dictionary:
	var k := minf(area.x / DRAW.x, area.y / DRAW.y)
	var at := (area - DRAW * k) * 0.5
	var steps: Array[Rect2] = []
	var wide := (WIDE - TILE_GAP * (TILE_COUNT - 1)) / TILE_COUNT
	for i in TILE_COUNT:
		steps.append(_scaled(Rect2(SIDE + (wide + TILE_GAP) * i, TILE_BOX.position.y, wide, TILE_BOX.size.y), at, k))
	var sets: Array[Rect2] = []
	for i in StartSet.CATALOG.size():
		sets.append(_scaled(Rect2(SET_BOX.position + Vector2(0.0, (SET_BOX.size.y + SET_GAP) * i), SET_BOX.size), at, k))
	var start := Rect2(FOOT_BOX.position.x + BACK_WIDE + TILE_GAP, FOOT_BOX.position.y, WIDE - BACK_WIDE - TILE_GAP, FOOT_BOX.size.y)
	return {"k": k, "title": _scaled(TITLE_BOX, at, k), "step_head": _scaled(STEP_HEAD, at, k), "tiles": steps,
		"set_head": _scaled(SET_HEAD, at, k), "sets": sets, "hint": _scaled(WARN_BOX, at, k),
		"back": _scaled(Rect2(FOOT_BOX.position, Vector2(BACK_WIDE, FOOT_BOX.size.y)), at, k), "start": _scaled(start, at, k)}

func _put_head(box: Rect2, word: String, note: String) -> void:
	put_label(self, Rect2(box.position, Vector2(box.size.x * 0.4, box.size.y)), word, 32.0 * _k, INK)
	put_label(self, Rect2(box.position + Vector2(box.size.x * 0.4, 0.0), Vector2(box.size.x * 0.6, box.size.y)), note, 28.0 * _k, MUTED,
		HORIZONTAL_ALIGNMENT_RIGHT)

func _build_tile(box: Rect2, i: int) -> void:
	var button := put_button(self, box, "", 30.0 * _k, HubView.STEEL)
	button.pressed.connect(func() -> void: step_requested.emit(_tile_step(i)))
	var wide := box.size.x / _k
	var lock := 40.0
	_tile_parts.append({
		"word": put_label(button, _at(16.0, 16.0, wide - 32.0, 40.0), "", 30.0 * _k, MUTED, HORIZONTAL_ALIGNMENT_CENTER),
		"bosses": put_label(button, _at(16.0, 58.0, wide - 32.0, 88.0), "", 72.0 * _k, INK, HORIZONTAL_ALIGNMENT_CENTER),
		"best": put_label(button, _at(16.0, 150.0, wide - 32.0, 72.0), "", 29.0 * _k, INK, HORIZONTAL_ALIGNMENT_CENTER, true),
		"lock": put_mark(button, _at(wide - lock - 14.0, 14.0, lock, lock), Mark.LOCK, MUTED)})
	tiles.append(button)

func _build_set(id: String, box: Rect2) -> void:
	var kit: Dictionary = StartSet.CATALOG[id]
	var button := put_button(self, box, "", 30.0 * _k, HubView.STEEL)
	button.pressed.connect(func() -> void: start_set_requested.emit(id))
	var row := FACE * 6.0 + FACE_GAP * 5.0
	var room := WIDE - row - 28.0 - 28.0 - 24.0
	put_label(button, _at(28.0, 14.0, room, 44.0), String(kit["name"]), 36.0 * _k, INK)
	put_label(button, _at(28.0, 60.0, room, 42.0), kit_note(kit), 28.0 * _k, MUTED)
	var faces := FaceRow.new()
	faces.faces.assign(kit["faces"])
	faces.ruby = bool(kit["ruby"])
	button.add_child(faces)
	var spot := _at(WIDE - row - 28.0, (SET_BOX.size.y - FACE) * 0.5, row, FACE)
	faces.position = spot.position
	faces.size = spot.size
	set_buttons[id] = button

## Was ein Satz außer seinen Augen ändert; die stehen als Seiten daneben.
static func kit_note(kit: Dictionary) -> String:
	var parts: Array[String] = []
	if bool(kit["ruby"]):
		parts.append("Rubin I auf jeder 6")
	if int(kit["money"]) >= 0:
		parts.append("Startgeld $%d" % int(kit["money"]))
	if int(kit["projectors"]) < 0:
		parts.append("%d Projektor weniger" % -int(kit["projectors"]))
	return " · ".join(parts) if not parts.is_empty() else "die üblichen Würfel"

## Die Stufe auf Kachel i: die gewählte steht in der Mitte, die erste ganz links.
func _tile_step(i: int) -> int:
	return maxi(_step() - 1, 0) + i

func _write() -> void:
	if not _built or _state.is_empty():
		return
	for i in tiles.size():
		_write_tile(i)
	var chosen := String(_state.get("start_set", ""))
	for id: String in set_buttons:
		_style_choice(set_buttons[id], id == chosen, SET_BOX.size.y)
	_write_hint()

func _write_tile(i: int) -> void:
	var step := _tile_step(i)
	var card := _step_card(step)
	var open := bool(card.get("open", false))
	var parts := _tile_parts[i]
	write(parts["word"], "STUFE %d" % (step + 1))
	write(parts["bosses"], bosses_text(step))
	var best := int(card.get("best", 0))
	write(parts["best"], best_text(best, bool(card.get("won", false))) if open else "erst Sieg\nauf Stufe %d" % step)
	parts["best"].modulate = CasinoStyle.GOLD if best > 0 else MUTED
	parts["bosses"].modulate = INK if open else MUTED
	parts["lock"].visible = not open
	tiles[i].disabled = not open
	_style_choice(tiles[i], step == _step(), TILE_BOX.size.y)

## Gewählt ist gold.
func _style_choice(button: Button, on: bool, high: float) -> void:
	HubView.style_steel_button(button, CasinoStyle.GOLD if on else HubView.STEEL, minf(high, 120.0) * _k / 9.0, on)

func _spot_at(_pixel: Vector2) -> String:
	return ""  # hier steht jeder Satz schon da

func _write_hint() -> void:
	if _built and not _state.is_empty():
		write(hint_label, hint_text())
		hint_label.modulate = CasinoStyle.CARD_MALUS if bool(_state.get("unsaved", false)) else MUTED

func hint_text() -> String:
	return unsaved_text() if bool(_state.get("unsaved", false)) else STEP_RULE % Stage.BOSS_PER_STEP

## Die sechs Seiten eines Würfels nebeneinander; mit ruby trägt jede 6 Rubin.
class FaceRow extends Control:
	var faces: Array[int] = []
	var ruby := false

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var side := size.y
		var step := (size.x - side) / maxf(1.0, float(faces.size() - 1))
		var font := get_theme_default_font()
		var grade := maxi(8, int(side * 0.62))
		for i in faces.size():
			var box := Rect2(step * float(i), 0.0, side, side)
			var red := ruby and faces[i] == 6
			var tint := DieMaterial.tint_for(DieMaterial.RUBY) if red else RIM_HOVER
			draw_style_box(CasinoStyle.flat_box(Color(tint, 0.55) if red else Color(PAGE, 0.9), tint, maxf(1.0, side * 0.05), side * 0.18, 0.0), box)
			var text := str(faces[i])
			var wide := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, grade).x
			draw_string(font, box.get_center() + Vector2(-wide * 0.5, float(grade) * 0.36), text, HORIZONTAL_ALIGNMENT_LEFT, -1, grade, INK)
