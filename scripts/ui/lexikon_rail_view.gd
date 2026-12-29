class_name LexikonRailView
extends Control
## Die Leiste neben dem Lexikon-Band: oben ZURÜCK und VOR, darunter je Kapitel ein Stück nach seinem
## Anteil am Band. Sie malt und meldet Treffer (hit_at), gefahren wird in LexikonPitView.

const KEYS_HEIGHT := 1.9
const TOP := 2.4
const KEY_GAP := 0.3
const CHAPTER_MIN := 1.6
const TIER_PITCH := 1.12
const TIER_TOP := 1.25
const WINDOW_MIN := 0.5
const INK := Color(0.025, 0.03, 0.055)
const EDGE := Color(0.25, 0.3, 0.4)
const REST := Color(0.3, 0.36, 0.48)

const HIT_BACK := "back"
const HIT_FORWARD := "forward"
const HIT_CHAPTER := "chapter"
const NOTHING := {"kind": "", "chapter": "", "rarity": -1}

var _bars: Array[Dictionary] = []  # {chapter, from, to, y, h}
var _tiers: Array[int] = []
var _total := 1.0
var _state := {"offset": 0.0, "window": 1.0, "back": false, "forward": false, "hover": NOTHING}

func _init() -> void:
	name = "LexikonRailView"
	mouse_filter = Control.MOUSE_FILTER_IGNORE

## Teilt die Höhe auf: jedes Kapitel hat seine Mindesthöhe, der Rest geht nach Länge.
func set_chapters(chapters: Array[Dictionary], rarities: Array[int]) -> void:
	_tiers = rarities
	_bars.clear()
	var room := size.y / LexikonBand.PX - TOP - 0.3
	_total = maxf(float(chapters[-1]["to"]), 1.0) if not chapters.is_empty() else 1.0
	for chapter in chapters:
		room -= _least(chapter["chapter"])
	var y := TOP + 0.15
	for chapter in chapters:
		var share := (float(chapter["to"]) - float(chapter["from"])) / _total
		var bar := chapter.duplicate()
		bar["y"] = y
		bar["h"] = _least(chapter["chapter"]) + maxf(room, 0.0) * share
		_bars.append(bar)
		y += float(bar["h"])
	queue_redraw()

func _least(chapter: String) -> float:
	return TIER_TOP + TIER_PITCH * _tiers.size() + 0.2 if chapter == Lexikon.CAT_CHARMS else CHAPTER_MIN

## Der EINE Schreiber des Standes; true = es gibt etwas Neues zu malen.
func set_state(state: Dictionary) -> bool:
	if state == _state:
		return false
	_state = state.duplicate()
	queue_redraw()
	return true

func bars() -> Array[Dictionary]:
	return _bars

## Band-Stand -> Höhe auf der Leiste und zurück, je Kapitel linear.
func rail_y(v: float) -> float:
	for bar in _bars:
		if v < float(bar["to"]) or bar == _bars[-1]:
			var share := (v - float(bar["from"])) / maxf(float(bar["to"]) - float(bar["from"]), 0.001)
			return float(bar["y"]) + clampf(share, 0.0, 1.0) * float(bar["h"])
	return TOP

func belt_v(y: float) -> float:
	for bar in _bars:
		if y < float(bar["y"]) + float(bar["h"]) or bar == _bars[-1]:
			var share := (y - float(bar["y"])) / float(bar["h"])
			return lerpf(bar["from"], bar["to"], clampf(share, 0.0, 1.0))
	return 0.0

func active_chapter() -> String:
	for bar in _bars:
		if float(_state["offset"]) + 1.0 < float(bar["to"]):
			return bar["chapter"]
	return _bars[-1]["chapter"] if not _bars.is_empty() else ""

func key_rect(forward: bool) -> Rect2:
	var width := (size.x / LexikonBand.PX - KEY_GAP) * 0.5
	return Rect2((width + KEY_GAP) if forward else 0.0, 0.0, width, KEYS_HEIGHT)

func hit_at(at: Vector2) -> Dictionary:
	if not Rect2(Vector2.ZERO, size / LexikonBand.PX).has_point(at):
		return NOTHING
	for forward: bool in [false, true]:
		if key_rect(forward).has_point(at):
			return {"kind": HIT_FORWARD if forward else HIT_BACK, "chapter": "", "rarity": -1}
	for bar in _bars:
		if at.y < float(bar["y"]) or at.y >= float(bar["y"]) + float(bar["h"]):
			continue
		var rarity := -1
		if bar["chapter"] == Lexikon.CAT_CHARMS:
			var line := int(floorf((at.y - float(bar["y"]) - TIER_TOP) / TIER_PITCH))
			if line >= 0 and line < _tiers.size():
				rarity = _tiers[line]
		return {"kind": HIT_CHAPTER, "chapter": bar["chapter"], "rarity": rarity}
	return NOTHING

func _draw() -> void:
	var u := LexikonBand.PX
	var hover: Dictionary = _state["hover"]
	for forward: bool in [false, true]:
		var live: bool = _state["forward" if forward else "back"]
		var lit: bool = live and hover["kind"] == (HIT_FORWARD if forward else HIT_BACK)
		var tint := CasinoStyle.LEXIKON_LINK if live else Color(REST, 0.6)
		var rect := key_rect(forward)
		draw_style_box(CasinoStyle.flat_box(Color(tint, 0.3) if lit else INK, tint, 3.0, 10.0, 0.0), Rect2(rect.position * u, rect.size * u))
		var mid := rect.get_center() * u
		var reach := Vector2(0.22 if forward else -0.22, 0.42) * u
		draw_polyline(PackedVector2Array([mid + Vector2(-reach.x, -reach.y), mid + Vector2(reach.x, 0.0), mid + Vector2(-reach.x, reach.y)]), tint, 6.0, true)
	draw_style_box(CasinoStyle.flat_box(INK, EDGE, 2.0, 10.0, 0.0), Rect2(0.0, TOP * u, size.x, size.y - TOP * u))
	var active := active_chapter()
	for bar in _bars:
		var on: bool = bar["chapter"] == active
		var over: bool = hover["chapter"] == bar["chapter"] and int(hover["rarity"]) < 0
		var y := float(bar["y"]) * u
		draw_rect(Rect2(0.22 * u, y + 4.0, 0.3 * u, float(bar["h"]) * u - 8.0), CasinoStyle.GOLD if on else REST)
		_write(bar["chapter"], Vector2(0.75 * u, y), 38, CasinoStyle.GOLD if on else (Color.WHITE if over else CasinoStyle.CARD_TEXT))
		if bar["chapter"] == Lexikon.CAT_CHARMS:
			for i in _tiers.size():
				var tint := Pack.rarity_color(_tiers[i])
				if hover["chapter"] == bar["chapter"] and int(hover["rarity"]) == _tiers[i]:
					tint = tint.lightened(0.5)
				_write(Pack.rarity_name(_tiers[i]).capitalize(), Vector2(1.0 * u, y + (TIER_TOP + i * TIER_PITCH) * u), 29, tint)
	var from := rail_y(_state["offset"])
	var to := maxf(rail_y(float(_state["offset"]) + float(_state["window"])), from + WINDOW_MIN)
	# Der Reiter läuft auf dem Balken, damit er keinen Namen durchstreicht.
	draw_style_box(CasinoStyle.flat_box(Color.WHITE, CasinoStyle.LEXIKON_LINK, 5.0, 6.0, 0.0),
		Rect2(0.08 * u, from * u, 0.58 * u, (to - from) * u))

func _write(text: String, at: Vector2, px: int, tint: Color) -> void:
	var font := LexikonBandView.TITLE_FONT
	draw_string(font, at + Vector2(0.0, font.get_ascent(px) + 3.0), text, HORIZONTAL_ALIGNMENT_LEFT, size.x - at.x - 4.0, px, tint)
