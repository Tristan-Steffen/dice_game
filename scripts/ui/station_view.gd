class_name StationView
extends Control
## Die STATION der Werkstatt als Fenster: malt nichts. Sie MELDET die Teile der Bucht in
## Display-Pixeln (Schild, Einlage-Schlitze, Schirm, Taste, Lampe, Ausgabe, Münz-Schild, Wahl)
## und hält reine Daten: welche Station steht, welcher Stempel in welchem Schlitz steckt und
## ob die Station gerade das Ziel des nächsten Lager-Tipps ist. Die Körper stellt scene_root.

## Ein freier Schlitz wurde angetippt: die Station ist jetzt das Ziel.
signal slot_armed(slot: int)
## Die Belegung der Schlitze hat sich geändert.
signal slots_changed
## Ein Stempel verläßt einen Schlitz (Rechtsklick oder Stationswechsel).
signal slot_ejected(slot: int, uid: int)
## Die Taste wurde gedrückt (nur wenn key_enabled).
signal key_pressed
## Auf dem Schirm wurde eine Option oder eine Zelle gewählt.
signal choice_changed
## Die zue Bucht wurde angeklickt und eine Münze liegt bereit.
signal coin_pressed
## Eine der drei ausgelegten Stationen wurde gewählt.
signal offer_chosen(station_id: String)

const CLOSED_TEXT := "MÜNZE EINWERFEN"
const COIN_TEXT := "%d Stations-Münzen"
const ONE_COIN_TEXT := "1 Stations-Münze"
const NO_COIN_TEXT := "keine Münze · aus dem Topf"
const OFFER_TEXT := "STATION WÄHLEN"
## Keine Station hat ein Ziel: die Münze bleibt.
const NO_TARGET_TEXT := "KEIN ZIEL"
const NO_TARGET_LINE := "1 Münze bleibt"
const NO_TARGET_LINES := "%d Münzen bleiben"
## Je Station EINE kurze Zeile für die Wahl-Platte (die volle Wirkung nennt der Info-Schirm).
const OFFER_LINES := {Station.FUSER: "aus 3 gleichen 1 größerer", Station.CHARGER: "+1 Ladung",
	Station.RESHAPER: "Wirkung auf neue Form", Station.DISCHARGER: "entlädt zufällig im Block",
	Station.MILL: "Zelle an oder ab", Station.COPIER: "Stempel verdoppeln",
	Station.CONVERTER: "Wirkung neu, 1 aus 3", Station.SHREDDER: "Stempel gibt Energie",
	Station.SOULFORGE: "Seele neu, 1 aus 3"}
## Gemeldete Pseudo-Station, solange die drei Angebote stehen.
const OFFER_ID := "_wahl"
const INPUT_TEXT := "EINLAGE"
const OUTPUT_TEXT := "AUSGABE"
const READY_TEXT := "1 Benutzung"
## Ablehnungen (rot) und Aufforderungen (blaß) je Fehler-Schlüssel von GameRun.station_preview.
const REFUSALS := {"used": "Diese Runde schon geprägt.", "sort": "Nur Zahl, Material oder Rune.",
	"store": "Lager voll.", "money": "Zu wenig Geld.", "energy": "Zu wenig Energie.",
	"max": "Schon 3 Ladungen.", "mixed": "Alle drei aus derselben Sorte.",
	"donor": "Sonderwirkung kann nicht spenden.", "form": "Form: nur Zahl, Material oder Rune.",
	"soul": "Seelen werden nicht entladen.", "blind_forbidden": "Sonderstempel nur genau prägen.",
	"soulless": "Dieser Würfel hat keine Seele.", "no_souls": "Keine andere Seele dieser Seltenheit."}
const PROMPTS := {"empty": "Stempel aus dem Lager einlegen.", "pick": "Eine Wirkung wählen.",
	"cell": "Zelle wählen.", "die": "Fassung einer Bank-Spalte anklicken."}
const DISCHARGE_STATUS := "entlädt mit PRÄGEN"
## Wie lange eine Ablehnung am Schlitz rot steht.
const DENY_TIME := 1.6
const SLOT_NAMES := {Station.RESHAPER: ["SPENDER", "FORM"]}
const CLASS_WORDS := {BossStamp.CLASS_KLEIN: "kleine", BossStamp.CLASS_MITTEL: "mittlere",
	BossStamp.CLASS_GROSS: "große"}
const LINE_PALE := Color(0.79, 0.82, 0.93)
const LINE_MUTED := Color(0.55, 0.58, 0.68)
const PICK_COLOR := Color(1.0, 0.8, 0.25)

## Maße in Welt-Einheiten (umgerechnet über die Brettzelle).
const FRAME_WORLD := 0.32
const GAP_WORLD := 0.18
const PLATE_WORLD := 1.2
## Oben sitzt der Gitterkasten (StationBayBody.BOX_DEPTH), das Schild beginnt darunter.
const TOP_WORLD := 0.65
## Ein Schlitz faßt einen quer liegenden Riegel samt Luft.
const SLOT_WORLD := Vector2(StampStick.LENGTH + 0.3, StampStick.WIDTH + 0.2)
const KEY_WORLD := 2.4
## Die Taste neben oder unter den Schlitzen, und die Lampe rechts neben ihr.
const KEY_ROW_WORLD := 1.45
const LAMP_SIDE_WORLD := 3.0
const LAMP_WORLD := 0.7
const SIGN_WORLD := Vector2(7.0, 1.6)
## So hoch bleibt der Schirm mindestens, sonst schrumpft alles.
const SCREEN_MIN_WORLD := 2.4
## Schriftgrad des Schirms (Welt): der größte, bei dem alles hineinpaßt.
const EM_STEPS: Array[float] = [0.72, 0.66, 0.6, 0.54, 0.48, 0.42, 0.36, 0.3]
const FONT_PX := 64

## Die stehende Station als reine Werte (Station.view; {} = keine, die Bucht ist zu).
var station: Dictionary = {}
## Die Taste darf auslösen (die Handlungen kommen mit Welle 3).
var key_enabled := false
## Stations-Münzen im Besitz und die ausgelegte Wahl (Station-Ids, leer = keine).
var coins := 0
var offers: Array[String] = []
## Hat irgendeine Station ein Ziel? Ohne nimmt die Bucht keine Münze.
var targets := true
## Die Zelle der Prägebank in Display-Pixeln (Maßstab der Riegel).
var cell := 72.0
var _bay := Rect2()
var _parts: Dictionary = {}
var _slots: Array[int] = [-1, -1, -1]
var _armed := -1
var _hover := ""
var _locked := false
## Die Vorschau von GameRun.station_preview (reine Werte).
var preview: Dictionary = {}
## Die Stempel der Schlitze (null = frei), für Texte und Fräs-Raster.
var _packs: Array = []
var _pack_key := ""
## Die Wahl auf dem Schirm: Option des Wandlers, Zelle der Formfräse.
var option_pick := -1
var mill_cell := Vector2i.ZERO
var mill_add := true
var mill_set := false
## Seelenschmiede: das Ziel (Pool-Index, -1 = keins) und sein Würfel.
var soul_die := -1
var soul_def: DieDefinition
## Ablehnung eines Lager-Tipps (Schlüssel aus REFUSALS) und ihre Restzeit.
var _deny := ""
var _deny_left := 0.0

func _init() -> void:
	name = "Station"
	mouse_filter = Control.MOUSE_FILTER_STOP

# --- LAYOUT (rein gerechnet) ---------------------------------------------------------

## Display-px je Welt-Einheit bei dieser Brettzelle.
static func px_per_world(cell_px: float) -> float:
	return StampStoreView.px_per_world(cell_px)

## So hoch ist der Bedienteil unter dem Schirm bei count Schlitzen (Welt).
static func zone_world(count: int) -> float:
	match count:
		0: return KEY_WORLD + GAP_WORLD + LAMP_WORLD
		1: return SLOT_WORLD.y + GAP_WORLD + KEY_ROW_WORLD
		2: return SLOT_WORLD.y + GAP_WORLD * 2.0 + LAMP_WORLD + KEY_ROW_WORLD
	return SLOT_WORLD.y * 2.0 + GAP_WORLD * 2.0 + KEY_ROW_WORLD

## Die Teile einer Bucht bay (Display-px) mit count Einlage-Schlitzen: oben das Schild, darunter der
## Schirm über die volle Breite, unten der Bedienteil. Ohne Schlitz: Taste quer, Lampe darunter.
## Einer: Schlitz | Ausgabe, darunter Taste | Lampe. Zwei: links die Schlitze, rechts Taste, Lampe,
## Ausgabe. Drei: 2 × 2 (die Ausgabe zuletzt), darunter Taste | Lampe. Was nicht paßt, schrumpft.
static func layout(bay: Rect2, cell_px: float, count: int) -> Dictionary:
	count = clampi(count, 0, Station.MAX_SLOTS)
	var need := Vector2(FRAME_WORLD * 2.0 + SLOT_WORLD.x * 2.0 + GAP_WORLD,
		TOP_WORLD + FRAME_WORLD + PLATE_WORLD + SCREEN_MIN_WORLD + zone_world(count) + GAP_WORLD * 2.0)
	var s := minf(px_per_world(cell_px), minf(bay.size.x / need.x, bay.size.y / need.y))
	var gap := GAP_WORLD * s
	var inner := Rect2(bay.position + Vector2(FRAME_WORLD, TOP_WORLD) * s,
		bay.size - Vector2(FRAME_WORLD * 2.0, FRAME_WORLD + TOP_WORLD) * s)
	var slot := SLOT_WORLD * s
	var lamp_h := LAMP_WORLD * s
	var plate := Rect2(inner.position, Vector2(inner.size.x, PLATE_WORLD * s))
	var zone_h := zone_world(count) * s
	var zone := Rect2(Vector2(inner.position.x, inner.end.y - zone_h), Vector2(inner.size.x, zone_h))
	var screen := Rect2(Vector2(inner.position.x, plate.end.y + gap),
		Vector2(inner.size.x, zone.position.y - plate.end.y - gap * 2.0))
	var right_x := zone.end.x - slot.x
	var slots: Array[Rect2] = []
	for k in count:
		var col := k % 2 if count == 3 else 0
		var row := k / 2 if count == 3 else k
		slots.append(Rect2(Vector2(right_x if col == 1 else zone.position.x,
			zone.position.y + float(row) * (slot.y + gap)), slot))
	var key := Rect2(zone.position, Vector2(zone.size.x, KEY_WORLD * s))
	var lamp := Rect2(Vector2(zone.position.x, zone.end.y - lamp_h), Vector2(zone.size.x, lamp_h))
	var output := Rect2()
	if count == 2:
		output = Rect2(zone.end - slot, slot)
		key = Rect2(Vector2(right_x, zone.position.y), Vector2(slot.x, KEY_ROW_WORLD * s))
		lamp = Rect2(Vector2(right_x, key.end.y + gap), Vector2(slot.x, lamp_h))
	elif count > 0:
		var row_y := zone.end.y - KEY_ROW_WORLD * s
		output = Rect2(Vector2(right_x, row_y - gap - slot.y), slot)
		var lamp_w := LAMP_SIDE_WORLD * s
		key = Rect2(Vector2(zone.position.x, row_y),
			Vector2(zone.size.x - lamp_w - gap, KEY_ROW_WORLD * s))
		lamp = Rect2(Vector2(zone.end.x - lamp_w, key.get_center().y - lamp_h * 0.5), Vector2(lamp_w, lamp_h))
	var sign_size := SIGN_WORLD * s
	var sign := Rect2(bay.get_center() - sign_size * 0.5, sign_size)
	return {"bay": bay, "inner": inner, "plate": plate, "slots": slots, "screen": screen, "key": key,
		"lamp": lamp, "output": output, "sign": sign, "offers": offer_rects(inner, gap), "scale": s}

## Die drei Wahl-Platten nach dem Einwurf: übereinander über die ganze Innenfläche.
static func offer_rects(inner: Rect2, gap: float) -> Array[Rect2]:
	var out: Array[Rect2] = []
	var h := (inner.size.y - gap * float(GameRun.STATION_OFFER_COUNT + 1)) / float(GameRun.STATION_OFFER_COUNT)
	for k in GameRun.STATION_OFFER_COUNT:
		out.append(Rect2(Vector2(inner.position.x + gap, inner.position.y + gap + float(k) * (h + gap)),
			Vector2(inner.size.x - gap * 2.0, h)))
	return out

func offer_rect(k: int) -> Rect2:
	var list: Array = _parts.get("offers", [])
	return list[k] if k >= 0 and k < list.size() else Rect2()

# --- Stellen ---------------------------------------------------------------------------

## Stellt die Bucht (Display-px) und die Brettzelle; die Teile rechnen sich neu.
func place(bay: Rect2, cell_px: float) -> void:
	_bay = bay
	cell = cell_px
	_relayout()

func _relayout() -> void:
	_parts = layout(_bay, cell, slot_count())

## Die Station wechselt (id; "" = keine): steckende Stempel fallen heraus, das Ziel erlischt.
func set_station(station_id: String) -> void:
	if String(station.get("id", "")) == station_id:
		return
	for k in _slots.size():
		if _slots[k] >= 0:
			var uid := _slots[k]
			_slots[k] = -1
			slot_ejected.emit(k, uid)
	_armed = -1
	station = Station.view(station_id)
	clear_soul_target()
	_relayout()
	slots_changed.emit()

func station_id() -> String:
	return String(station.get("id", ""))

## Münzen und Wahl aus dem Lauf (reine Werte, die Teile bleiben).
func set_coins(count: int, offered: Array, any_target := true) -> void:
	coins = count
	offers.assign(offered)
	targets = any_target

## Die zue Bucht nimmt eine Münze an (Gitter zu, keine Wahl offen, eine Münze da, ein Ziel da).
func takes_coin() -> bool:
	return not is_open() and offers.is_empty() and coins > 0 and targets and not _locked

## Läge eine Münze bereit, aber keine Station hat ein Ziel?
func lacks_target() -> bool:
	return not is_open() and offers.is_empty() and coins > 0 and not targets

func coin_text() -> String:
	if coins <= 0:
		return NO_COIN_TEXT
	if lacks_target():
		return NO_TARGET_LINE if coins == 1 else NO_TARGET_LINES % coins
	return ONE_COIN_TEXT if coins == 1 else COIN_TEXT % coins

func sign_text() -> String:
	if not offers.is_empty():
		return OFFER_TEXT
	return NO_TARGET_TEXT if lacks_target() else CLOSED_TEXT

## Die eine Zeile einer Wahl-Platte.
static func offer_line(station_id: String) -> String:
	return String(OFFER_LINES.get(station_id, Station.view(station_id).get("text", "")))

func is_open() -> bool:
	return not station.is_empty()

func slot_count() -> int:
	return int(station.get("slots", 0))

## Gesperrt (Runde festgelegt oder die Prägung läuft): kein Einlegen, kein Auswurf.
func set_locked(on: bool) -> void:
	_locked = on
	if on:
		_armed = -1

func locked() -> bool:
	return _locked

# --- Teile (Display-px) ------------------------------------------------------------------

func parts() -> Dictionary:
	return _parts

func part_rect(part: String) -> Rect2:
	var rect: Variant = _parts.get(part)
	return rect if rect is Rect2 else Rect2()

func bay_rect() -> Rect2:
	return _bay

func slot_rect(k: int) -> Rect2:
	var list: Array = _parts.get("slots", [])
	return list[k] if k >= 0 and k < list.size() else Rect2()

func hit_rects() -> Array[Rect2]:
	return [_bay] as Array[Rect2] if _bay.size.x > 0.0 else [] as Array[Rect2]

## Was unter dem Pixel liegt: {part: "slot", index} | {part: "key"} | {part: "screen"} |
## {part: "plate"} | {part: "output"} | {part: "bay"}; {} = außerhalb.
func hit_at(pixel: Vector2) -> Dictionary:
	if not _bay.has_point(pixel):
		return {}
	if not is_open():
		for k in offers.size():
			if offer_rect(k).has_point(pixel):
				return {"part": "offer", "index": k}
		return {"part": "coin"} if offers.is_empty() else {"part": "bay"}
	for k in slot_count():
		if slot_rect(k).has_point(pixel):
			return {"part": "slot", "index": k}
	for item: Dictionary in screen_items():
		if String(item.get("kind", "")) in ["option", "cell"] and bool(item.get("pickable", false)) \
				and (item["rect"] as Rect2).has_point(pixel):
			return {"part": item["kind"], "index": int(item.get("index", -1)),
				"cell": item.get("cell", Vector2i.ZERO), "add": bool(item.get("add", false))}
	for part: String in ["key", "output", "screen", "plate"]:
		if part_rect(part).has_point(pixel):
			return {"part": part}
	return {"part": "bay"}

# --- Die Schlitze -----------------------------------------------------------------------

## Je Schlitz die uid des Stempels (-1 = frei), nur so viele, wie die Station hat.
func slots() -> Array[int]:
	var out: Array[int] = []
	for k in slot_count():
		out.append(_slots[k])
	return out

## Alle Stempel in der Station (für das Lager: dort fehlen sie).
func uids() -> Array[int]:
	var out: Array[int] = []
	for uid in slots():
		if uid >= 0:
			out.append(uid)
	return out

func slot_of(uid: int) -> int:
	return slots().find(uid)

func free_slot() -> int:
	return slots().find(-1)

## Der Schlitz, in den der nächste Lager-Tipp steckt (-1 = die Station ist nicht das Ziel).
func armed_slot() -> int:
	return _armed

## Die Station ist das Ziel des nächsten Lager-Tipps.
func is_tap_target() -> bool:
	return _armed >= 0 and _armed < slot_count() and _slots[_armed] < 0

## Macht einen freien Schlitz zum Ziel (false = belegt, gesperrt oder keiner).
func arm(k: int) -> bool:
	if _locked or k < 0 or k >= slot_count() or _slots[k] >= 0:
		return false
	_armed = k
	slot_armed.emit(k)
	return true

func disarm() -> void:
	_armed = -1

## Steckt einen Stempel: in den Ziel-Schlitz, sonst den ersten freien. Gibt den Schlitz zurück
## (-1 = voll, gesperrt oder schon drin). Das Ziel rückt auf den nächsten freien Schlitz.
func put(uid: int) -> int:
	if _locked or uid < 0 or slot_of(uid) >= 0:
		return -1
	var k := _armed if is_tap_target() else free_slot()
	if k < 0:
		return -1
	_slots[k] = uid
	_armed = free_slot() if _armed >= 0 else -1
	slots_changed.emit()
	return k

## Wirft den Stempel aus Schlitz k aus (die uid, -1 = leer).
func eject(k: int) -> int:
	if _locked or k < 0 or k >= slot_count() or _slots[k] < 0:
		return -1
	var uid := _slots[k]
	_slots[k] = -1
	slot_ejected.emit(k, uid)
	slots_changed.emit()
	return uid

## Leert alle Schlitze ohne Meldung (harter Weg: Laufwechsel).
func clear() -> void:
	_slots = [-1, -1, -1] as Array[int]
	_armed = -1
	_hover = ""
	_deny = ""
	_deny_left = 0.0
	clear_soul_target()

## Ein Lager-Tipp wurde abgewiesen: der Grund steht kurz rot auf dem Schirm.
func deny(reason: String) -> void:
	_deny = reason
	_deny_left = DENY_TIME
	set_process(true)

func deny_reason() -> String:
	return _deny if _deny_left > 0.0 else ""

func _process(delta: float) -> void:
	_deny_left = maxf(0.0, _deny_left - delta)
	if _deny_left <= 0.0:
		_deny = ""
		set_process(false)

## Seelenschmiede: der Würfel unter dem Klick wird das Ziel (eine andere Wahl räumt die Optionen).
func set_soul_target(index: int, def: DieDefinition) -> void:
	if index != soul_die:
		option_pick = -1
	soul_die = index
	soul_def = def
	choice_changed.emit()

func clear_soul_target() -> void:
	soul_die = -1
	soul_def = null
	option_pick = -1

## Ein Stempel ist fort (verbraucht oder aus dem Lauf): sein Schlitz wird frei.
func forget(uid: int) -> void:
	var k := _slots.find(uid)
	if k >= 0:
		_slots[k] = -1
		slots_changed.emit()

# --- Zustand für den Körper ------------------------------------------------------------------

## Die Zeile des Schirms (vorerst die Beschreibung der Station).
func screen_text() -> String:
	if not is_open():
		return ""
	return String(station.get("text", ""))

## Alles, was der Körper zeigt, als reine Werte.
func body_state() -> Dictionary:
	var wahl: Array[Dictionary] = []
	for k in offers.size():
		var v := Station.view(offers[k])
		wahl.append({"id": offers[k], "name": String(v.get("name", offers[k])), "tint": v.get("tint", Color.WHITE),
			"text": offer_line(offers[k]), "rect": offer_rect(k)})
	return {"station": OFFER_ID if not is_open() and not offers.is_empty() else station_id(),
		"view": station.duplicate(), "slots": slots(), "armed": _armed,
		"screen": screen_text(), "key_lit": key_enabled, "lamp": true,
		"hover": _hover, "sign": sign_text(), "coins": coin_text(), "coin_ready": takes_coin(),
		"offers": wahl, "items": screen_items(), "price": price_text()}

## Die Münze ist der Preis: die Taste nennt nur, was sie EINBRINGT („+2 Energie“, „“ = nichts).
func price_text() -> String:
	if station_id() == Station.SHREDDER and int(preview.get("gain", 0)) > 0:
		return "+%d Energie" % int(preview["gain"])
	return ""

# --- Bedienung ----------------------------------------------------------------------------

func set_hover(pixel: Vector2) -> void:
	var hit := hit_at(pixel)
	_hover = String(hit.get("part", ""))
	if _hover == "slot" or _hover == "option" or _hover == "offer":
		_hover = "%s%d" % [_hover, int(hit["index"])]
	elif _hover == "cell":
		_hover = "cell%s" % str(hit["cell"])

## Linksklick: freier Schlitz wird Ziel, die Taste löst aus. true = genommen.
func click(pixel: Vector2) -> bool:
	var hit := hit_at(pixel)
	match String(hit.get("part", "")):
		"coin":
			if takes_coin():
				coin_pressed.emit()
				return true
			return false
		"offer":
			if _locked:
				return false
			offer_chosen.emit(offers[int(hit["index"])])
			return true
		"slot":
			var k := int(hit["index"])
			if _slots[k] < 0:
				if _armed == k:
					disarm()
					return true
				return arm(k)
			return false
		"option":
			option_pick = int(hit["index"])
			choice_changed.emit()
			return true
		"cell":
			mill_cell = hit["cell"]
			mill_add = bool(hit["add"])
			mill_set = true
			choice_changed.emit()
			return true
		"key":
			if key_enabled and not _locked and station_id() != Station.DISCHARGER:
				key_pressed.emit()
				return true
	return false

## Rechtsklick: über einem belegten Schlitz fährt sein Riegel heraus, über dem Ziel erlischt es.
func right_click(pixel: Vector2) -> bool:
	var hit := hit_at(pixel)
	if String(hit.get("part", "")) != "slot":
		return false
	var k := int(hit["index"])
	if _slots[k] >= 0:
		return eject(k) >= 0
	if _armed == k:
		disarm()
		return true
	return false

func _gui_input(event: InputEvent) -> void:
	var press := event as InputEventMouseButton
	if press == null or not press.pressed:
		return
	# Der Rechtsklick kommt über scene_root (_station_right_click), nie über die Weiterleitung.
	if press.button_index == MOUSE_BUTTON_LEFT and click(press.global_position):
		accept_event()

# --- Die Vorschau auf dem Schirm (Welle 3/4) ----------------------------------------------

## Die Stempel der Schlitze (Pack oder null); ein Wechsel der Belegung räumt die Wahl.
func set_packs(packs: Array) -> void:
	_packs = packs
	var key := str(uids())
	if key != _pack_key:
		_pack_key = key
		reset_choice()

func reset_choice() -> void:
	option_pick = -1
	mill_set = false
	mill_add = true

## Übernimmt die Vorschau; die Taste ist scharf, wenn die Handlung gültig ist.
func set_preview(p: Dictionary) -> void:
	preview = p
	# Der Entlader bucht nie selbst: seine Taste ist nur Anzeige, gebucht wird mit PRÄGEN.
	key_enabled = bool(p.get("ok", false)) and station_id() != Station.DISCHARGER
	var options: Array = p.get("options", [])
	if option_pick >= options.size():
		option_pick = -1

## Das Argument der Handlung für GameRun.station_preview/station_book.
func action_arg() -> Dictionary:
	match station_id():
		Station.CONVERTER:
			return {"option": option_pick}
		Station.MILL:
			return {"cell": mill_cell, "add": mill_add} if mill_set else {}
		Station.SOULFORGE:
			return {"die": soul_die, "option": option_pick}
	return {}

func _pack(k: int) -> Pack:
	return _packs[k] as Pack if k >= 0 and k < _packs.size() else null

## Der Name eines Schlitzes („SPENDER“, „FORM“; "" = schlicht).
func slot_name(k: int) -> String:
	var names: Array = SLOT_NAMES.get(station_id(), [])
	return String(names[k]) if k >= 0 and k < names.size() else ""

## Eine Option in Worten: eine Seele beim Namen, sonst ihre Wirkung.
static func option_word(option: Dictionary) -> String:
	if option.has("essence"):
		var essence := Essence.by_id(String(option["essence"]))
		return essence.display_name if essence != null else String(option["essence"])
	return effect_word(option)

## Eine Wirkung in Worten: „+3 Augen je Zelle“, „Rubin“, „Echo“.
static func effect_word(cell: Dictionary) -> String:
	if StampNet.kind_of(cell) == StampNet.KIND_VALUE:
		return "+%d Augen je Zelle" % int(cell.get("value", 0))
	return BossStamp.cell_name(cell)

## Kurz für den Schirm: Form, der EINE Wert, Ladungen („T-Stück · +2 Augen · 1 Ladung“).
static func _line_of(pack: Pack) -> String:
	if pack == null:
		return "–"
	if pack.stamp != null and pack.stamp.uniform() and pack.stamp.size() > 0 and not pack.targets_die():
		return "%s · %s · %s" % [pack.stamp.shape_name(), pack.stamp.value_word(), Pack.charge_text(pack)]
	return Pack.stamp_line(pack)

## Die Zeilen der Vorschau, höchstens drei kurze: was drin liegt, was herauskommt, Ablehnung bzw.
## Aufforderung. Den Preis nennt die Taste.
func screen_lines() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if not is_open():
		return out
	var id := station_id()
	var error := String(preview.get("error", ""))
	var result := preview.get("result") as Pack
	var first := _pack(0)
	if id == Station.SOULFORGE:
		return _soul_lines(error)
	if deny_reason() != "":
		error = deny_reason()
	if uids().is_empty():
		out.append({"text": String(station.get("text", "")), "color": LINE_PALE})
		out.append({"text": PROMPTS["empty"], "color": LINE_MUTED})
	elif id == Station.RESHAPER:
		out.append({"text": "Spender: " + _line_of(first), "color": LINE_PALE})
		out.append({"text": "Form: " + _line_of(_pack(1)), "color": LINE_PALE})
	elif id == Station.FUSER:
		out.append({"text": "%d von 3 · %s" % [uids().size(), _line_of(first)], "color": LINE_PALE})
	elif id == Station.DISCHARGER:
		out.append({"text": "%d Stempel · %s" % [uids().size(), DISCHARGE_STATUS], "color": LINE_PALE})
	else:
		out.append({"text": _line_of(first), "color": LINE_PALE})
	if id == Station.SHREDDER and first != null:
		out.append({"text": "→ zerstört · +%d Energie" % int(preview.get("gain", 0)),
			"color": CasinoStyle.ENERGY * 0.8})
	elif id == Station.DISCHARGER and not uids().is_empty() and int(preview.get("gain", 0)) > 0:
		out.append({"text": "→ %d zufällig" % int(preview["gain"]),
			"color": CasinoStyle.ENERGY * 0.8})
	elif result != null:
		out.append({"text": "→ " + _after_text(result), "color": PICK_COLOR})
	if REFUSALS.has(error):
		out.append({"text": REFUSALS[error], "color": CasinoStyle.RED})
	elif PROMPTS.has(error) and not uids().is_empty():
		out.append({"text": PROMPTS[error], "color": LINE_MUTED})
	return out.slice(0, 3)

## Seelenschmiede: Ziel, Ablehnung bzw. Aufforderung (die Optionen stehen als Felder darunter).
func _soul_lines(error: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if soul_def == null:
		out.append({"text": screen_text(), "color": LINE_PALE})
		out.append({"text": PROMPTS["die"], "color": LINE_MUTED})
		return out
	var essence := Essence.by_id(soul_def.essence_id) if Essence.is_valid_id(soul_def.essence_id) else null
	if essence == null:
		out.append({"text": "Würfel %d · ohne Seele" % (soul_die + 1), "color": LINE_PALE})
	else:
		out.append({"text": "%s · %s" % [essence.display_name, Essence.rarity_name(essence.rarity)],
			"color": Essence.glow_for(essence.id).lightened(0.2)})
	if REFUSALS.has(error):
		out.append({"text": REFUSALS[error], "color": CasinoStyle.RED})
	elif error == "pick":
		out.append({"text": "Eine Seele wählen · verfällt sonst", "color": LINE_MUTED})
	return out

func _after_text(result: Pack) -> String:
	if bool(preview.get("new_shape", false)) and result.stamp != null:
		var klass := String(result.get_meta("fuse_class", ""))
		var word := result.stamp.value_word()
		if StampNet.kind_of(result.stamp.cell_at(0)) == StampNet.KIND_VALUE:
			word = "+%d Augen gesamt" % int(result.get_meta("fuse_budget", 0))
		return "neue %s Form · %s · %s" % [CLASS_WORDS.get(klass, klass), word, Pack.charge_text(result)]
	if station_id() == Station.COPIER:
		return "Kopie: " + _line_of(result)
	if station_id() == Station.MILL:
		return ("ANSETZEN: " if mill_add else "ABNEHMEN: ") + _line_of(result)
	return _line_of(result)

## Was der Schirm zeigt, in Display-px: Zeilen, Wandler-Optionen, Fräs-Raster.
## [{kind: line|option|cell, rect, em, text, color, fill, rim, pickable, index, cell, add}]
func screen_items() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var screen := part_rect("screen")
	if not is_open() or screen.size.x <= 0.0:
		return out
	var s := float(_parts.get("scale", px_per_world(cell)))
	var area := screen.grow_individual(-0.4 * s, -0.25 * s, -0.4 * s, -0.25 * s)
	var lines := screen_lines()
	var options: Array = preview.get("options", [])
	if not (station_id() in [Station.CONVERTER, Station.SOULFORGE]):
		options = []
	if station_id() == Station.MILL and _pack(0) != null and _pack(0).stamp != null:
		# Links das Raster in voller Höhe, rechts daneben die Zeilen.
		var grid := Rect2(area.position, Vector2(area.size.x * 0.48, area.size.y))
		out.append_array(_grid_items(grid))
		area = Rect2(Vector2(grid.end.x + 0.4 * s, area.position.y),
			Vector2(area.size.x - grid.size.x - 0.4 * s, area.size.y))
	var em := EM_STEPS[EM_STEPS.size() - 1] * s
	for step in EM_STEPS:
		if _stack_height(lines, options.size(), step * s, area.size.x) <= area.size.y:
			em = step * s
			break
	var y := area.position.y
	for i in lines.size():
		var h := text_height(String(lines[i]["text"]), em, area.size.x)
		out.append({"kind": "line", "rect": Rect2(Vector2(area.position.x, y), Vector2(area.size.x, h)), "em": em,
			"text": String(lines[i]["text"]), "color": lines[i]["color"], "fill": Color(0, 0, 0, 0),
			"rim": Color(0, 0, 0, 0), "pickable": false, "index": -1})
		y += h + em * 0.4
		if i > 0:
			continue
		# Die Optionen stehen unter der ersten Zeile, je eine über die volle Breite.
		for k in options.size():
			var picked := k == option_pick
			var hover := _hover == "option%d" % k
			out.append({"kind": "option", "rect": Rect2(Vector2(area.position.x, y), Vector2(area.size.x, em * 1.9)),
				"em": em, "text": option_word(options[k]), "index": k,
				"color": PICK_COLOR if picked else LINE_PALE,
				"fill": Color(0.3, 0.22, 0.05) if picked else Color(0.1, 0.09, 0.17),
				"rim": PICK_COLOR if picked else (LINE_PALE if hover else LINE_MUTED), "pickable": true})
			y += em * 2.2
	return out

static func _stack_height(lines: Array[Dictionary], options: int, em: float, width: float) -> float:
	var sum := float(options) * em * 2.2
	for i in lines.size():
		sum += text_height(String(lines[i]["text"]), em, width) + (em * 0.4 if i > 0 else 0.0)
	return sum

## Höhe eines umbrochenen Textes im Grad em bei dieser Breite (Display-px).
static func text_height(text: String, em: float, width: float) -> float:
	return CharmDiskView.disk_font().get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT,
		width / em * float(FONT_PX), FONT_PX, -1,
		TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE).y / float(FONT_PX) * em

## Das vergrößerte Raster der Form: eigene Zellen (abnehmbare wählbar) und freie Nachbarn (ansetzbar).
func _grid_items(area: Rect2) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var stamp := _pack(0).stamp
	var own := stamp.base_offsets()
	var adds := stamp.add_spots()
	var removes := stamp.remove_spots()
	var all: Array[Vector2i] = own.duplicate()
	all.append_array(adds)
	var lo := own[0]
	var hi := own[0]
	for at in all:
		lo = Vector2i(mini(lo.x, at.x), mini(lo.y, at.y))
		hi = Vector2i(maxi(hi.x, at.x), maxi(hi.y, at.y))
	var span := hi - lo + Vector2i.ONE
	var size := minf(area.size.x / float(span.x), area.size.y / float(span.y))
	var origin := area.get_center() - Vector2(span) * size * 0.5
	var tint: Color = station.get("tint", Color.WHITE)
	for at in all:
		var r := Rect2(origin + Vector2(at - lo) * size, Vector2.ONE * size).grow(-size * 0.07)
		var mine := own.has(at)
		var pickable := (not mine) or removes.has(at)
		var picked := mill_set and mill_cell == at
		var hover := pickable and _hover == "cell%s" % str(at)
		var rim: Color = tint * 0.8 if mine else LINE_MUTED * 0.6
		if hover:
			rim = LINE_PALE
		if picked:
			rim = PICK_COLOR if not mine else CasinoStyle.RED
		var fill := Color(tint * 0.4, 1.0) if mine else Color(0.06, 0.06, 0.1)
		out.append({"kind": "cell", "rect": r, "text": "" if mine else "+", "em": size * 0.75, "color": LINE_MUTED,
			"fill": fill, "rim": Color(rim, 1.0), "pickable": pickable, "cell": at, "add": not mine, "index": -1})
	return out

## Die Auskunft des Info-Schirms für einen Teil der Bucht ({title, body, action}; {} = nichts).
func hint_info(pixel: Vector2) -> Dictionary:
	var hit := hit_at(pixel)
	if hit.is_empty():
		return {}
	if not is_open():
		if String(hit["part"]) == "offer":
			var v := Station.view(offers[int(hit["index"])])
			return {"title": String(v.get("name", "")), "body": String(v.get("text", "")),
				"action": "Klick: diese Station öffnen"}
		if not offers.is_empty():
			return {"title": OFFER_TEXT, "body": "Eine Station wählen und einmal benutzen.", "action": ""}
		if lacks_target():
			return {"title": NO_TARGET_TEXT, "body": "Keine Station fände gerade einen Stempel oder Würfel. Die Münze bleibt dir.",
				"action": ONE_COIN_TEXT if coins == 1 else COIN_TEXT % coins}
		return {"title": CLOSED_TEXT, "body": coin_text(),
			"action": "Klick: Münze einwerfen" if takes_coin() else "Münzen kommen aus dem Topf."}
	var title := String(station.get("name", ""))
	var error := String(preview.get("error", ""))
	var reason := String(REFUSALS.get(error, PROMPTS.get(error, "")))
	match String(hit["part"]):
		"slot":
			var k := int(hit["index"])
			var pack := _pack(k)
			var name := slot_name(k)
			if pack != null:
				return {"title": (name + " · " if name != "" else "") + Pack.stamp_line(pack),
					"body": title, "action": "Rechtsklick: zurück ins Lager"}
			return {"title": name if name != "" else INPUT_TEXT, "body": title,
				"action": "Klick: Ziel des nächsten Lager-Tipps"}
		"key":
			if station_id() == Station.DISCHARGER:
				return {"title": String(station.get("key", "")), "body": title,
					"action": "Entlädt beim PRÄGEN der Bank" if reason == "" else reason}
			return {"title": String(station.get("key", "")), "body": title,
				"action": "Klick: ausführen" if key_enabled else reason}
		"option":
			var options: Array = preview.get("options", [])
			var i := int(hit["index"])
			if i < options.size() and (options[i] as Dictionary).has("essence") and soul_def != null:
				var after := soul_def.instantiate()
				after.essence_id = String(options[i]["essence"])
				var old := Essence.by_id(soul_def.essence_id) if Essence.is_valid_id(soul_def.essence_id) else null
				return {"title": option_word(options[i]), "body": title, "action": "Klick: wählen, dann SCHMIEDEN",
					"compare_old": soul_def, "compare_new": after,
					"note": ("Ersetzt " + old.display_name) if old != null else ""}
			return {"title": option_word(options[i]) if i < options.size() else "", "body": title,
				"action": "Klick: wählen"}
		"cell":
			return {"title": "Zelle ansetzen" if bool(hit["add"]) else "Zelle abnehmen", "body": title,
				"action": "Klick: wählen, dann FRÄSEN"}
		"output":
			return {"title": OUTPUT_TEXT, "body": title, "action": ""}
	return {"title": title, "body": String(station.get("text", "")), "action": reason}
