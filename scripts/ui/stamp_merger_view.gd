class_name StampMergerView
extends Control
## Der VERSCHMELZER der Werkstatt (Plan docs/plan_verschmelzer.md): drei Schlitze und die Taste. Das
## Fenster führt, welche Stempel stecken, malt nur die Taste und meldet; gebucht wird in GameRun, die Körper gehören scene_root.

signal changed
signal merge_pressed

const TITLE := "VERSCHMELZEN"
const NAME := "Verschmelzer"
const KEY_EMPTY := "drei gleiche"
const KEY_COUNT := "%d von %d"
const KEY_READY := "ergibt %s"
const BODY := "Drei Stempel derselben Sorte und Seltenheit werden ein zufälliger der nächsten: Zahlen, Material oder Essenzen, höchstens episch."
const ACTION := "Rechtsklick im Lager"
const STORE_ACTION := "Rechtsklick: Verschmelzer"
const EJECT_ACTION := "Klick: zurück ins Lager"
const ERROR_TEXTS := {
	"merge_special": "Sonderstempel verschmelzen nicht",
	"merge_top": "Höher als episch geht es nicht",
	"merge_full": "Der Verschmelzer ist voll",
	"merge_unlike": "Nur gleiche Sorte und Seltenheit",
	"block": "Die Etappe läuft – der Verschmelzer ist zu",
}
const DENY_MSEC := 1500
## So blaß steht die Taste, solange nichts zu verschmelzen ist.
const ASLEEP := 0.22
const SLOTS := GameRun.MERGE_COUNT
## Ein Pult mit EINER Reihe des Lagers.
const DEPTH := StampStoreView.ROW_PITCH + StampStoreView.MARGIN_BACK + StampStoreView.MARGIN_FRONT

var run: GameRun
var locked := false:
	set(value):
		if locked != value:
			locked = value
			queue_redraw()
## Das letzte Ergebnis (uid, 0 = keins): der Info-Schirm zeigt es, bis wieder etwas steckt.
var result_uid := 0

var _slots: Array[int] = []
var _pult := Rect2()
var _key := Rect2()
var _cell := 0.0
var _deny := ""
var _awake := false
var _deny_until := 0

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	_slots.resize(SLOTS)

## Pult und Taste in Display-Pixeln, cell die Zelle des LAGERS; origin ist die Ecke des Eltern-Fensters.
func place(pult: Rect2, key: Rect2, cell: float, origin: Vector2) -> void:
	_pult = pult
	_key = key
	_cell = cell
	visible = pult.size.x > 0.0
	var area := pult.merge(key)
	position = area.position - origin
	size = area.size
	queue_redraw()

func pult_rect() -> Rect2:
	return _pult

func key_rect() -> Rect2:
	return _key

func cell_px() -> float:
	return _cell

func covers(pixel: Vector2) -> bool:
	return visible and (_pult.has_point(pixel) or _key.has_point(pixel))

## Die gesteckten Stempel in Schlitz-Folge.
func laid() -> Array[int]:
	return _slots.filter(func(uid: int) -> bool: return uid != 0)

func uid_in(slot: int) -> int:
	return _slots[slot] if slot >= 0 and slot < SLOTS else 0

func slot_at(pixel: Vector2) -> int:
	for k in SLOTS:
		if visible and StampStoreView.slot_rect_in(_pult, _cell, 0, k).has_point(pixel):
			return k
	return -1

## Warum dieser Stempel gerade nicht hineinpaßt ("" = er paßt).
func refusal(uid: int) -> String:
	return "block" if run == null or locked or not run.shop_open() else run.merge_refusal(uid, laid())

## Steckt einen Stempel in den nächsten freien Schlitz; sonst merkt er sich den Grund.
func add(uid: int) -> bool:
	var why := refusal(uid)
	if why != "":
		_deny = why
		_deny_until = Time.get_ticks_msec() + DENY_MSEC
		return false
	_deny_until = 0
	result_uid = 0
	_slots[_slots.find(0)] = uid
	_report()
	return true

func eject(slot: int) -> bool:
	if locked or uid_in(slot) == 0:
		return false
	_slots[slot] = 0
	_report()
	return true

func clear() -> void:
	result_uid = 0
	if laid().is_empty():
		return
	_slots.fill(0)
	_report()

## Gibt es im Lager drei, die zusammenpassen, oder steckt schon einer? Sonst ruht das Gerät dunkel.
func awake() -> bool:
	return _awake

## Je Bild: ein Wechsel malt neu.
func sync_awake() -> void:
	var want := not laid().is_empty() or result_uid != 0 or _has_triple()
	if want != _awake:
		_awake = want
		queue_redraw()

func _has_triple() -> bool:
	if run == null or locked or not run.shop_open():
		return false
	var counts := {}
	for pack in run.owned_packs:
		if run.merge_refusal(pack.pack_uid) != "":
			continue
		var kind := "%s|%d" % [GameRun.merge_sort(pack), pack.rarity]
		counts[kind] = int(counts.get(kind, 0)) + 1
		if int(counts[kind]) >= SLOTS:
			return true
	return false

## Wirft aus, was es nicht mehr gibt.
func prune() -> void:
	for k in SLOTS:
		if _slots[k] != 0 and (run == null or run.pack_by_uid(_slots[k]) == null):
			_slots[k] = 0
			queue_redraw()

func _report() -> void:
	queue_redraw()
	changed.emit()

func deny_text() -> String:
	return String(ERROR_TEXTS.get(_deny, "")) if Time.get_ticks_msec() < _deny_until else ""

## Die Taste: {ready, awake, tint} – bereit leuchtet sie in der Farbe der nächsten Seltenheit.
func key_state() -> Dictionary:
	var ready := run != null and not locked and run.merge_error(laid()) == ""
	return {"ready": ready, "awake": _awake, "tint": Pack.rarity_color(_next_rarity()) if ready else Color.BLACK}

func _next_rarity() -> int:
	var uids := laid()
	return run.pack_by_uid(uids[0]).rarity + 1 if not uids.is_empty() else Pack.RARITY_COMMON

## Der Stand je Schlitz für den Körper (StampStoreView.state_of); away = noch im Flug.
func slot_states(pixel: Vector2, away: Dictionary) -> Array:
	var over := slot_at(pixel)
	var out: Array = []
	for k in SLOTS:
		var pack := run.pack_by_uid(_slots[k]) if run != null and _slots[k] != 0 else null
		out.append(StampStoreView.state_of(pack, away.has(_slots[k]), k == over and not locked))
	return out

## Was der Info-Schirm hier sagt ({} = der Zeiger ist woanders).
func info_at(pixel: Vector2) -> Dictionary:
	if not covers(pixel) or run == null:
		return {}
	var uid := uid_in(slot_at(pixel))
	var pack := run.pack_by_uid(uid if uid != 0 else result_uid)
	if pack == null:
		return {"title": NAME, "sub": key_line(), "body": BODY, "action": ACTION}
	var info := WorkshopInfoView.pack_info(pack)
	info["body"] = Pack.stamp_line(pack)
	if uid != 0 and not locked:
		info["action"] = EJECT_ACTION
	return info

func key_line() -> String:
	if key_state()["ready"]:
		return KEY_READY % Pack.rarity_name(_next_rarity())
	var n := laid().size()
	return KEY_EMPTY if n == 0 else KEY_COUNT % [n, SLOTS]

## Ein Linksklick (Display-Pixel): die Taste verschmilzt, ein Schlitz gibt seinen Stempel zurück.
func click(pixel: Vector2) -> bool:
	if _key.has_point(pixel):
		if not key_state()["ready"]:
			return false
		merge_pressed.emit()
		return true
	return eject(slot_at(pixel))

func _gui_input(event: InputEvent) -> void:
	var button := event as InputEventMouseButton
	if button != null and button.pressed and button.button_index == MOUSE_BUTTON_LEFT:
		click(button.position + get_global_rect().position)
		accept_event()

func _draw() -> void:
	if _key.size.x <= 0.0:
		return
	var font := get_theme_default_font()
	var key := Rect2(_key.position - _pult.merge(_key).position, _key.size)
	var state := key_state()
	var ready: bool = state["ready"]
	var tone := PressBenchView.INK if ready else Color(PressBenchView.MUTED, PressBenchView.KEY_IDLE if _awake else ASLEEP)
	var title_px := PressBenchView._fit(font, TITLE, key.size.x * 0.9, maxi(10, int(key.size.y * 0.4)))
	draw_string(font, key.position + Vector2(0.0, key.size.y * 0.5), TITLE, HORIZONTAL_ALIGNMENT_CENTER, key.size.x, title_px, tone)
	if not _awake:
		return
	var line := key_line()
	var sub_px := PressBenchView._fit(font, line, key.size.x * 0.9, maxi(8, int(key.size.y * 0.3)))
	draw_string(font, key.position + Vector2(0.0, key.size.y * 0.84), line, HORIZONTAL_ALIGNMENT_CENTER, key.size.x, sub_px,
		state["tint"] if ready else PressBenchView.MUTED)
