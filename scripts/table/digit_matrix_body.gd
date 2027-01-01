class_name DigitMatrixBody
extends Node3D
## Der Körper der ZIFFERN-MATRIX (Plan docs/plan_ziffern_matrix_koerper.md): eine
## versenkte Wanne in der Öffnung des Gehäuses (PressBenchBody), darin je Zelle eine GLAS-TASTE (Sitz × 10 + Ziffer), die nach
## der Zahl ihrer Seiten cyan leuchtet; Ziffern, Würfelnummern, Summen und die Fußzeile sind
## gravierte Schrift, unter jeder Nummer ein Strich in der Farbe des Würfelrahmens. Gebaut aus BlockSummaryView.body_rects, geschrieben nur über seat().

## Der Boden der Wanne, unter der Oberseite des Gehäuses (PressBenchBody.SOCKEL).
const PLINTH := 0.6
## Das dunkle Bett unter den Tasten steht eine Haaresbreite über dem Boden.
const BED_H := 0.006
## Taste: Rand je Seite (Anteil der Zelle), Höhe belegt, flach, Hub unter dem Zeiger.
const KEY_INSET := 0.12
const KEY_H := 0.06
const KEY_FLAT := 0.012
const KEY_LIFT := 0.05
const KEY_SPEED := 14.0
## Oberkante einer belegten Taste: dort mißt der Zeiger.
const KEY_TOP := PLINTH + BED_H + KEY_H
## Der goldene Rahmen um eine Zelle, die Seiten verliert.
const GOES_RIM := 0.09
const SHADE := 0.45
## Der Strich unter der Nummer: Höhe über der Unterkante des Felds, Dicke, Breite als Anteil.
const STROKE := Vector3(0.12, 0.09, 0.72)
## Die Nummern so groß wie die auf dem Brett.
const HEAD_SCALE := 0.72
const STROKE_PLAIN := Color(0.62, 0.66, 0.78)
const TEXT_SHARE := 0.72
const COUNT_SHARE := 0.6

const BED_COLOR := Color(0.05, 0.055, 0.07)
const CELL := Color(0.3, 0.75, 0.9)
const CELL_EMPTY := Color(0.07, 0.085, 0.11)
const SEAT_EMPTY := Color(0.035, 0.04, 0.05)
const HOVER := Color(0.95, 0.97, 1.0)
const GOES := Color(1.0, 0.72, 0.15)
const COMES := Color(0.35, 0.95, 0.5)
const INK := Color(0.75, 0.78, 0.86)
const MUTED := Color(0.4, 0.42, 0.5)
const COUNT_INK := Color(0.03, 0.04, 0.06)
## Ungenutzte Zeilen treten fast ganz zurück.
const UNUSED_ALPHA := 0.2
## Die Helligkeit einer Taste nach der Zahl ihrer Seiten (1, 2, 3+).
const COUNT_GLOW: Array[float] = [0.5, 0.78, 1.0]

var _built_key := ""
## Je Taste: {node, material, count, h, target}.
var _keys: Array[Dictionary] = []
var _labels: Array[Label3D] = []
var _totals: Array[Label3D] = []
var _heads: Array[Label3D] = []
var _strokes: Array[StandardMaterial3D] = []
var _foot: Array[Label3D] = []
var _key_states: Array = []
var _row_states: Array = []
var _head_states: Array = []
var _foot_text: Variant = null
var _writes := 0

func _ready() -> void:
	set_process(false)

## parts: BlockSummaryView.body_rects in Display-Pixeln; to_world(px) -> Weltpunkt. Nur ein neuer
## Grundriß baut.
func setup(parts: Dictionary, to_world: Callable) -> void:
	var key := var_to_str([parts.get("plinth"), parts.get("cells"), parts.get("labels"),
		parts.get("totals"), parts.get("heads"), parts.get("foot")])
	if key == _built_key:
		return
	_built_key = key
	for child in get_children():
		child.free()
	_keys.clear()
	_labels.clear()
	_totals.clear()
	_heads.clear()
	_strokes.clear()
	_foot.clear()
	_key_states.clear()
	_row_states.clear()
	_head_states.clear()
	_foot_text = null
	var plinth_px: Rect2 = parts.get("plinth", Rect2())
	if plinth_px.size.x <= 0.0:
		return
	var p := PressBenchBody._world_rect(plinth_px, to_world)
	StationParts.box(self, "Sockel", Vector3(p.size.x, PLINTH, p.size.y),
		Vector3(p.get_center().x, PLINTH * 0.5, p.get_center().y), DrumView.lacquer())
	# Die Wand des Gehäuses wirft ihren Schatten auf den Boden (gemalt).
	var c := p.get_center()
	for side: float in [-1.0, 1.0]:
		StationParts.shade(self, "SchattenQuer", Vector2(p.size.y, SHADE), Vector3(c.x + side * (p.size.x - SHADE) * 0.5, PLINTH + 0.003, c.y),
			Basis(Vector3.BACK, Vector3.RIGHT * side, Vector3.UP * side), PackedFloat32Array([0.8, 0.0]))
		StationParts.shade(self, "SchattenHoch", Vector2(p.size.x, SHADE), Vector3(c.x, PLINTH + 0.003, c.y + side * (p.size.y - SHADE) * 0.5),
			Basis(Vector3.RIGHT, Vector3.BACK * side, Vector3.UP), PackedFloat32Array([0.8, 0.0]))
	var cells: Array = parts.get("cells", [])
	if not cells.is_empty():
		var field := PressBenchBody._world_rect(cells[0], to_world)
		for r: Rect2 in cells:
			field = field.merge(PressBenchBody._world_rect(r, to_world))
		StationParts.box(self, "Bett", Vector3(field.size.x, BED_H, field.size.y),
			Vector3(field.get_center().x, PLINTH + BED_H * 0.5, field.get_center().y), StationParts.lit(BED_COLOR))
	var base := PLINTH + BED_H
	for i in cells.size():
		var r := PressBenchBody._world_rect(cells[i], to_world)
		c = r.get_center()
		var material := StationParts.lit(SEAT_EMPTY)
		var node := StationParts.box(self, "Taste%d" % i,
			Vector3(r.size.x * (1.0 - KEY_INSET * 2.0), 1.0, r.size.y * (1.0 - KEY_INSET * 2.0)),
			Vector3(c.x, base, c.y), material)
		var count := StationParts.label(self, "Zahl%d" % i, "", Vector3(c.x, base, c.y),
			minf(r.size.x, r.size.y) * COUNT_SHARE, COUNT_INK)
		var goes := StationParts.swarm(self, "Geht%d" % i, StationParts.frame_boxes(c,
			r.size * (1.0 - KEY_INSET * 2.0), r.size * (1.0 - KEY_INSET * 2.0) - Vector2.ONE * GOES_RIM * 2.0,
			base + KEY_H + 0.008, 0.01), StationParts.lit(GOES))
		goes.visible = false
		_keys.append({"node": node, "material": material, "count": count, "goes": goes, "h": KEY_FLAT, "target": KEY_FLAT,
			"base": base})
		_key_states.append(null)
		_place_key(i)
	var y := PLINTH + 0.004
	for r: Rect2 in parts.get("labels", []):
		_labels.append(_engrave("Ziffer%d" % _labels.size(), r, y, to_world))
		_row_states.append(null)
	for r: Rect2 in parts.get("totals", []):
		_totals.append(_engrave("Summe%d" % _totals.size(), r, y, to_world))
	for r: Rect2 in parts.get("heads", []):
		var head := _engrave("Nummer%d" % _heads.size(), r, y, to_world)
		head.position.x += STROKE.x
		head.pixel_size *= HEAD_SCALE
		_heads.append(head)
		var w := PressBenchBody._world_rect(r, to_world)
		var look := StationParts.lit(CELL_EMPTY)
		StationParts.swarm(self, "Strich%d" % _strokes.size(), [StationParts.slab(Rect2(w.position.x + STROKE.x,
			w.get_center().y - w.size.y * STROKE.z * 0.5, STROKE.y, w.size.y * STROKE.z), PLINTH, PLINTH + 0.03)] as Array[Transform3D], look)
		_strokes.append(look)
		_head_states.append(null)
	for r: Rect2 in parts.get("foot", []):
		_foot.append(_engrave("Fuss%d" % _foot.size(), r, y, to_world))

## Gravierte Schrift mittig in ihrem Feld; Welt-X ist Bild-oben, also die Zeilenhöhe.
func _engrave(part: String, px: Rect2, y: float, to_world: Callable) -> Label3D:
	var r := PressBenchBody._world_rect(px, to_world)
	var c := r.get_center()
	var label := StationParts.label(self, part, "", Vector3(c.x, y, c.y), r.size.x * TEXT_SHARE, INK)
	label.font = DieFaceDisplay.NUMBER_FONT
	label.set_meta("fit", Vector2(r.size.x * TEXT_SHARE, r.size.y * 0.94))
	return label

## Schreibt Text und schrumpft ihn, bis er in die Breite seines Felds paßt.
static func _write_text(label: Label3D, text: String) -> void:
	label.text = text
	var fit: Vector2 = label.get_meta("fit", Vector2.ZERO)
	if fit.x <= 0.0:
		return
	var size := float(StationParts.FONT_SIZE)
	var wide := label.font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, StationParts.FONT_SIZE).x \
		if label.font != null and text != "" else 0.0
	var pixel := fit.x / size
	if wide > 0.0:
		pixel = minf(pixel, fit.y / wide)
	label.pixel_size = pixel

func _place_key(i: int) -> void:
	var key := _keys[i]
	var h := float(key["h"])
	var node: MeshInstance3D = key["node"]
	if node != null:
		node.scale.y = h
		node.position.y = float(key["base"]) + h * 0.5
	(key["count"] as Label3D).position.y = float(key["base"]) + h + 0.003

## state: BlockSummaryView.body_state() - der EINE Schreiber; nur der Wechsel schreibt, die Tasten
## heben weich, ihr Ziel steht sofort.
func seat(state: Dictionary, hard := false) -> void:
	var cells: Array = state.get("cells", [])
	var moving := false
	for i in _keys.size():
		var want: Dictionary = cells[i] if i < cells.size() else {"kind": "empty", "count": 0}
		if hard or want != _key_states[i]:
			_key_states[i] = want.duplicate()
			_writes += 1
			_write_key(i, want)
		if hard:
			_keys[i]["h"] = _keys[i]["target"]
			_place_key(i)
		moving = moving or not is_equal_approx(float(_keys[i]["h"]), float(_keys[i]["target"]))
	var rows: Array = state.get("rows", [])
	for d in _labels.size():
		var want: Dictionary = rows[d] if d < rows.size() else {"unused": true, "total": ""}
		if not hard and want == _row_states[d]:
			continue
		_row_states[d] = want.duplicate()
		_writes += 1
		_write_row(d, want)
	var heads: Array = state.get("heads", [])
	for s in _heads.size():
		var want: Dictionary = heads[s] if s < heads.size() else {}
		if not hard and want == _head_states[s]:
			continue
		_head_states[s] = want.duplicate()
		_writes += 1
		_write_text(_heads[s], String(want.get("text", "")))
		_heads[s].modulate = tone_color(String(want.get("tone", "muted")))
		var frame: Variant = want.get("frame")
		_strokes[s].albedo_color = CELL_EMPTY if not (frame is Color) else (STROKE_PLAIN if (frame as Color).a == 0.0 else Color(frame as Color, 1.0))
	var foot: Array = state.get("foot", [])
	if hard or foot != _foot_text:
		_foot_text = foot.duplicate()
		_writes += 1
		for i in _foot.size():
			_write_text(_foot[i], foot[i] if i < foot.size() else "")
	set_process(moving)

func _write_key(i: int, want: Dictionary) -> void:
	var key := _keys[i]
	var kind := String(want.get("kind", "empty"))
	var count := int(want.get("count", 0))
	var lit := bool(want.get("lit", false))
	var color := SEAT_EMPTY
	var target := KEY_FLAT
	if kind != "empty":
		color = CELL_EMPTY
		if count > 0:
			var tone := COMES if kind == "comes" else CELL
			color = CELL_EMPTY.lerp(tone, COUNT_GLOW[mini(count, COUNT_GLOW.size()) - 1])
			target = KEY_H
	if lit:
		color = color.lerp(HOVER, 0.55)
		target += KEY_LIFT
	(key["material"] as StandardMaterial3D).albedo_color = color
	key["target"] = target
	(key["goes"] as Node3D).visible = kind == "goes"
	var label: Label3D = key["count"]
	label.text = str(count) if count > 1 and kind != "empty" else ""

func _write_row(d: int, want: Dictionary) -> void:
	var unused := bool(want.get("unused", true))
	var lit := bool(want.get("lit", false))
	var label := _labels[d]
	_write_text(label, str(d))
	label.modulate = HOVER if lit else (Color(MUTED, UNUSED_ALPHA) if unused else INK)
	if d < _totals.size():
		_write_text(_totals[d], String(want.get("total", "")))
		_totals[d].modulate = HOVER if lit else tone_color(String(want.get("tone", "ink")))

static func tone_color(tone: String) -> Color:
	match tone:
		"hover":
			return HOVER
		"goes":
			return GOES
		"comes":
			return COMES
		"muted":
			return MUTED
	return INK

func _process(delta: float) -> void:
	var moving := false
	for i in _keys.size():
		var key := _keys[i]
		var target := float(key["target"])
		var h := move_toward(float(key["h"]), target, delta * KEY_SPEED * KEY_H)
		if h == float(key["h"]):
			continue
		key["h"] = h
		_place_key(i)
		moving = moving or h != target
	if not moving:
		set_process(false)

func key_count() -> int:
	return _keys.size()

## Was Taste i zeigen soll: {goes, color, height (Ziel), count}.
func key_state(i: int) -> Dictionary:
	if i < 0 or i >= _keys.size():
		return {}
	var key := _keys[i]
	return {"goes": (key["goes"] as Node3D).visible, "color": (key["material"] as StandardMaterial3D).albedo_color, "height": float(key["target"]),
		"count": (key["count"] as Label3D).text}

func label_text(d: int) -> String:
	return _labels[d].text if d >= 0 and d < _labels.size() else ""

func label_color(d: int) -> Color:
	return _labels[d].modulate if d >= 0 and d < _labels.size() else Color.BLACK

func total_text(d: int) -> String:
	return _totals[d].text if d >= 0 and d < _totals.size() else ""

func head_text(s: int) -> String:
	return _heads[s].text if s >= 0 and s < _heads.size() else ""

func foot_text() -> String:
	return " · ".join(_foot.map(func(line: Label3D) -> String: return line.text))

func label_count() -> int:
	return _labels.size() + _totals.size() + _heads.size() + _foot.size()

func writes() -> int:
	return _writes

## Harter Weg: Zustände vergessen, die Tasten stehen am Ziel.
func settle_hard() -> void:
	for i in _keys.size():
		_key_states[i] = null
		_keys[i]["h"] = _keys[i]["target"]
		_place_key(i)
	for d in _row_states.size():
		_row_states[d] = null
	for s in _head_states.size():
		_head_states[s] = null
	_foot_text = null
	set_process(false)
