class_name ExpansionBody
extends Node3D
## Eine WABE: sechseckiger Sockel mit dem PC-Teil der Expansion (expansion_<id>.glb aus
## tools/blender_expansion_export.py), an fünf Seiten docken Patch-Kacheln an, hinten der Anschluß.
## Vor dem Sieg der Etappe liegt ein Deckel mit Siegel darauf, die Maschine wartet unter dem Tisch.
## Ursprung: Sockelmitte auf dem Tisch. Zustand: {id ("" = Deckel), slots: [{id, rarity, firmware} | {}] × 5,
## armed, digits, alarm}.

const SHADER := preload("res://assets/shaders/expansion_body.gdshader")
const MODEL := "res://assets/models/expansions/expansion_%s.glb"
const ROLLBACK := "rollback"
const BACKUP := "backup"
const BOOTLOADER := "bootloader"
const OVERFLOW := "overflow"
const PROGNOSE := "prognose"
const SHADER_ID := "shader"
const HOT_SWAP := "hot_swap"
const RUNTIME := "runtime"
const RECURSION := "recursion"
const ENTLADER := "entlader"
const IDS := [ROLLBACK, BACKUP, BOOTLOADER, OVERFLOW, PROGNOSE, SHADER_ID, HOT_SWAP, RUNTIME, RECURSION,
	ENTLADER]
const SLOTS := 5

## Die EINE Größe der Wabe (dieselbe wie die der Kachel); das Modell ist für SIZE 1 gebaut.
const SIZE := PatchTileBody.SIZE
## Inkreis des Sockels; Kacheln (PatchTileBody.INRADIUS) docken mit GAP Fuge an.
const CORE := 1.0 * SIZE
const GAP := 0.05 * SIZE
## Bildwinkel der Steckplätze (0° = Bild-rechts, 90° = Bild-oben), vorn zuerst; 90° ist der Anschluß.
const SIDES := [270.0, 210.0, 330.0, 150.0, 30.0]
## Höchster Punkt der Maschinen über dem Tisch (Shader-Karte mit Slotblech).
const HEIGHT := 1.45 * SIZE
const LID_INRADIUS := 1.5 * SIZE
const LID_HEIGHT := 0.1 * SIZE
const LID_SLIDE := 1.9 * SIZE
## So tief wartet die Maschine unter dem geschlossenen Deckel.
const RISE_DEPTH := 2.0 * SIZE
const DOCK_FOLD := 80.0
const DOCK_DROP := 0.8 * SIZE
const OPEN_TIME := 0.5
const RISE_TIME := 0.7
const DOCK_TIME := 0.6
const LEAVE_FOLD := 70.0
const FLASH_TIME := 0.6
const BLINK_HZ := 2.5
## Das leere Bett bleibt zurückhaltend: das Siegel liest nur aus der Nähe.
const SEAL_COLOR := Color(0.34, 0.36, 0.42)
const LAMP_ON := 1.0

## Segmente je Ziffer in der Reihenfolge a..g (oben, rechts oben, rechts unten, unten, links unten, links oben, Mitte).
const SEVEN := {"0": "abcdef", "1": "bc", "2": "abdeg", "3": "abcdg", "4": "bcfg", "5": "acdfg", "6": "acdefg",
	"7": "abc", "8": "abcdefg", "9": "abcdfg", "-": "g", " ": ""}
const DIGITS := 3

## Rarität -> Randfarbe, wenn niemand eine Quelle reicht (Normal .. Legendär).
const RARITY_COLORS := [Color("#c9d1e0"), Color("#3ad17a"), Color("#3f6dff"), Color("#a35cff"), Color("#ffc53d")]
const FIRMWARE_COLOR := Color("#ff9416")

## Patch-id -> Array[PackedVector2Array] im Einheitsquadrat; gereicht von scene_root (Patch.glyph_lines).
var glyph_source: Callable
## Rarität -> Color; leer = RARITY_COLORS.
var color_source: Callable

var _state: Dictionary = {}
var _model_id := ""
var _machine: Node3D
var _model: Node3D
var _korpus: ShaderMaterial
var _lid: MeshInstance3D
var _lid_mat: ShaderMaterial
var _seal: Label3D
var _hinges: Array[Node3D] = []
var _flaps: Array = []  # je Platz der Klapp-Knoten der Kachel oder null
var _tiles: Array = []  # je Platz PatchTileBody oder null
var _leaving: Array[Node3D] = []
var _tweens: Array[Tween] = []
var _flash := 0.0
var _blink := -1.0
## Nur Sockel und Maschine, ohne die fünf leeren Betten (die Wahl nach der Etappe).
var core_only := false:
	set(value):
		core_only = value
		_korpus.set_shader_parameter("core_only", value)

static var _scenes := {}

static func empty_state() -> Dictionary:
	var slots := []
	for i in SLOTS:
		slots.append({})
	return {"id": "", "slots": slots, "armed": false, "digits": "", "alarm": false}

static func normalize(state: Dictionary) -> Dictionary:
	var out := empty_state()
	out.id = str(state.get("id", ""))
	var slots: Array = state.get("slots", [])
	for i in mini(slots.size(), SLOTS):
		var s = slots[i]
		out.slots[i] = (s as Dictionary).duplicate() if s is Dictionary and not (s as Dictionary).is_empty() else {}
	out.armed = bool(state.get("armed", false))
	out.digits = str(state.get("digits", ""))
	out.alarm = bool(state.get("alarm", false))
	return out

## Bildwinkel -> Richtung auf dem Tisch (Bild-rechts = +Z, Bild-oben = +X).
static func side_dir(slot: int) -> Vector3:
	var a := deg_to_rad(SIDES[slot])
	return Vector3(sin(a), 0.0, cos(a))

## Mitte der Kachel eines Platzes, auf dem Tisch.
static func slot_center(slot: int) -> Vector3:
	return side_dir(slot) * (CORE + GAP + PatchTileBody.INRADIUS)

## Grundriß von Sockel und Anschluß (x = Welt-X, y = Welt-Z), ohne die Betten.
static func core_bounds() -> Rect2:
	var r := Rect2()
	for k in 6:
		var c := PatchTileBody.Build.hex_corner(CORE, k)
		r = Rect2(Vector2(c.x, c.z), Vector2.ZERO) if k == 0 else r.expand(Vector2(c.x, c.z))
	return r

## So weit reicht die volle Wabe von der Sockelmitte (Ecke der äußeren Kacheln).
static func footprint_radius() -> float:
	return CORE + GAP + PatchTileBody.INRADIUS + PatchTileBody.outer_radius()

## Liegt p (lokal, Tischebene) im Sechseck um c mit Inkreis inr?
static func in_hex(p: Vector3, c: Vector3, inr: float) -> bool:
	var d := Vector2(p.x - c.x, p.z - c.z)
	for k in 6:
		var a := deg_to_rad(30.0 + 60.0 * k)
		if d.x * sin(a) + d.y * cos(a) > inr:
			return false
	return true

## Bitmaske der 21 Segmente für bis zu drei Zeichen, rechtsbündig.
static func segment_mask(digits: String) -> int:
	var text := digits.right(DIGITS)
	while text.length() < DIGITS:
		text = " " + text
	var mask := 0
	for k in DIGITS:
		var lit: String = SEVEN.get(text[k], "")
		for i in 7:
			if lit.contains("abcdefg"[i]):
				mask |= 1 << (k * 7 + i)
	return mask

func _init() -> void:
	_build()
	_state = empty_state()
	_write_hard()

## Läuft noch eine Fahrt?
func riding() -> bool:
	return _busy()

func _busy() -> bool:
	for t in _tweens:
		if t.is_valid() and t.is_running():
			return true
	return not _leaving.is_empty()

func state() -> Dictionary:
	return _state.duplicate(true)

func is_open() -> bool:
	return _state.id != ""

## Der EINE Schreiber: schreibt nur den Wechsel; hard stellt den Endzustand ohne Fahrt.
func seat(p_state: Dictionary, hard := false) -> void:
	var next := normalize(p_state)
	var prev := _state
	if not hard and var_to_str(next) == var_to_str(prev):
		return
	if hard:
		_state = next
		_write_hard()
		return
	# Eine laufende Fahrt springt erst an ihr Ende.
	if _busy():
		_write_hard()
	_state = next
	var opened := false
	if prev.id != next.id:
		if next.id == "":
			_close()
		else:
			_open(prev.id != "")
			opened = true
	if next.id != "":
		var wait := (OPEN_TIME * 0.5 + RISE_TIME) if opened else 0.0
		var order := 0
		for s in SLOTS:
			var was: Dictionary = {} if opened else prev.slots[s]
			var now: Dictionary = next.slots[s]
			if var_to_str(was) == var_to_str(now):
				continue
			if not was.is_empty():
				_leave(s)
			if not now.is_empty():
				_dock(s, now, wait + order * 0.12 + (LEAVE_FOLD / 280.0 + PatchTileBody.BREAK_TIME * 0.6 if not was.is_empty() else 0.0))
				order += 1
	_apply_lights()

## Harter Weg: jede Fahrt am Ende, Abgänge fort.
func settle_hard() -> void:
	_write_hard()

func flash(patch_slot := -1) -> float:
	if not is_open():
		return 0.0
	if patch_slot >= 0:
		var tile: PatchTileBody = _tiles[patch_slot] if patch_slot < _tiles.size() else null
		return tile.flash() if tile != null else 0.0
	var t := create_tween()
	_tweens.append(t)
	t.tween_method(_set_flash, 2.0, 0.0, FLASH_TIME).set_ease(Tween.EASE_OUT)
	return FLASH_TIME

## Nur Anzeige: der Deckel fährt auf, der Zustand bleibt (gleich landet eine Maschine darin). Rückgabe = Dauer.
func open_lid() -> float:
	if is_open():
		return 0.0
	var t := _tween()
	t.tween_property(_seal, "modulate:a", 0.0, 0.15)
	t.tween_method(func(v: float) -> void: _lid_mat.set_shader_parameter("open", v), 0.0, 1.0, OPEN_TIME) \
		.set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_CUBIC)
	return OPEN_TIME + 0.15

## -1 Sockel, Maschine oder Deckel, 0..4 Kachel bzw. Bett, -2 vorbei (p lokal).
func pick(p: Vector3) -> int:
	if not is_open():
		return -1 if in_hex(p, Vector3.ZERO, LID_INRADIUS) else -2
	if in_hex(p, Vector3.ZERO, CORE):
		return -1
	for s in SLOTS:
		if in_hex(p, slot_center(s), PatchTileBody.INRADIUS + GAP * 0.5):
			return s
	return -2

## {place: 0, slot} wie beim Feld; vorbei = {}.
func hit(world_point: Vector3) -> Dictionary:
	var slot := pick(to_local(world_point))
	return {"place": 0, "slot": slot} if slot >= -1 else {}

func slot_world(slot: int) -> Vector3:
	return to_global(slot_local(slot))

## Lokaler Punkt: Oberseite der Kachel bzw. der Maschine (-1).
func slot_local(slot: int) -> Vector3:
	if slot < 0:
		return Vector3(0.0, HEIGHT if is_open() else LID_HEIGHT, 0.0)
	return slot_center(slot) + Vector3(0.0, LiftShaftView.FLOOR_CLEAR + PatchTileBody.HEIGHT, 0.0)

func tile(slot: int) -> PatchTileBody:
	return _tiles[slot] if slot >= 0 and slot < _tiles.size() else null

func draw_calls() -> int:
	var n := 0
	if _machine.visible and _model != null:
		n += 1
		for s in SLOTS:
			if _tiles[s] != null and _flaps[s].visible:
				n += (_tiles[s] as PatchTileBody).draw_calls()
	if _lid.visible:
		n += 1
	if _seal.visible:
		n += 1
	for f in _leaving:
		n += 1
	return n

## Abbild des sichtbaren Zustands (für Tests: hart und weich müssen gleich enden).
func pose() -> Dictionary:
	var tiles := []
	for s in SLOTS:
		var t: PatchTileBody = _tiles[s]
		if t == null:
			tiles.append(null)
		else:
			var f: Node3D = _flaps[s]
			tiles.append({"spec": var_to_str(t.spec), "fold": snappedf(f.rotation.z, 0.001),
				"y": snappedf(f.position.y, 0.001), "shown": f.visible and t.visible and not t.broken})
	return {"id": _model_id if _machine.visible else "", "machine_y": snappedf(_machine.position.y, 0.001),
		"lid": _lid.visible, "lid_open": snappedf(float(_lid_mat.get_shader_parameter("open")), 0.001),
		"seal": _seal.visible and _seal.modulate.a > 0.99, "tiles": tiles, "leaving": _leaving.size(),
		"lamp": snappedf(_lamp_level(), 0.001), "segments": segment_mask(_state.get("digits", ""))}

func lamp_level() -> float:
	return float(_korpus.get_shader_parameter("lamp")) if _korpus != null else 0.0

func _process(_delta: float) -> void:
	if _korpus == null or not bool(_state.get("alarm", false)):
		return
	var on := fmod(Time.get_ticks_msec() * 0.001 * BLINK_HZ, 1.0) < 0.5
	var level := LAMP_ON if on else 0.0
	if level != _blink:
		_blink = level
		_korpus.set_shader_parameter("lamp", level)
		_korpus.set_shader_parameter("segment_gain", 1.0 if on else 0.3)

# --- Aufbau ------------------------------------------------------------------------------------

func _build() -> void:
	_korpus = ShaderMaterial.new()
	_korpus.shader = SHADER
	_machine = Node3D.new()
	_machine.name = "Maschine"
	add_child(_machine)
	for s in SLOTS:
		var hinge := Node3D.new()
		hinge.name = "Scharnier%d" % s
		hinge.position = side_dir(s) * (CORE + GAP * 0.5) + Vector3(0.0, LiftShaftView.FLOOR_CLEAR, 0.0)
		hinge.rotation.y = deg_to_rad(SIDES[s] - 90.0)
		_machine.add_child(hinge)
		_hinges.append(hinge)
		_flaps.append(null)
		_tiles.append(null)
	_lid_mat = ShaderMaterial.new()
	_lid_mat.shader = SHADER
	_lid = MeshInstance3D.new()
	_lid.name = "Deckel"
	_lid.mesh = _lid_mesh()
	_lid.material_override = _lid_mat
	_lid.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_lid)
	_seal = StationParts.label(self, "Siegel", "ZU", Vector3(0.0, LID_HEIGHT + 0.1 * SIZE, 0.0), 0.46 * SIZE, SEAL_COLOR)
	_seal.font_size = 96
	_seal.pixel_size = 0.46 * SIZE / 96.0

func _set_model(id: String) -> void:
	if id == _model_id and _model != null:
		return
	if _model != null:
		_model.queue_free()
		_machine.remove_child(_model)
		_model = null
	_model_id = id
	if id == "":
		return
	var path := MODEL % id
	if not ResourceLoader.exists(path):
		push_warning("ExpansionBody: kein Modell für %s" % id)
		path = MODEL % ROLLBACK
	if not _scenes.has(path):
		_scenes[path] = load(path)
	_model = (_scenes[path] as PackedScene).instantiate() as Node3D
	_model.name = "Modell"
	_model.scale = Vector3.ONE * SIZE
	_machine.add_child(_model)
	for mesh in _model.find_children("*", "MeshInstance3D", true, false):
		(mesh as MeshInstance3D).material_override = _korpus
		(mesh as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _lid_mesh() -> ArrayMesh:
	var b := PatchTileBody.Build.new()
	var iron := Color(0.2, 0.22, 0.27)
	var alu := Color(0.42, 0.44, 0.48)
	var dark := Color(0.006, 0.006, 0.009)
	var brass := Color(0.58, 0.36, 0.1)
	var y0 := LiftShaftView.FLOOR_CLEAR
	for k in 6:
		var a := deg_to_rad(30.0 + 60.0 * k)
		var out := Vector3(sin(a), 0.0, cos(a))
		b.slide = Vector2(out.x, out.z) * LID_SLIDE
		var nudge := out * 0.012 * SIZE
		var c0 := PatchTileBody.Build.hex_corner(LID_INRADIUS, k)
		var c1 := PatchTileBody.Build.hex_corner(LID_INRADIUS, k + 1)
		var pts := [nudge, c0 + nudge, c1 + nudge]
		b.wedge(pts, y0, LID_HEIGHT, iron, 0.68)
		b.tri(pts[0] + Vector3(0, LID_HEIGHT, 0), pts[1] + Vector3(0, LID_HEIGHT, 0), pts[2] + Vector3(0, LID_HEIGHT, 0),
			Vector3.UP, iron, 0.68)
		var r0 := (LID_INRADIUS - 0.1 * SIZE) / LID_INRADIUS
		var top := LID_HEIGHT + 0.006 * SIZE
		b.quad(c0 * r0 + nudge + Vector3(0, top, 0), c0 + nudge + Vector3(0, top, 0), c1 + nudge + Vector3(0, top, 0),
			c1 * r0 + nudge + Vector3(0, top, 0), Vector3.UP, alu, 0.68)
		var s := 0.62 * SIZE / LID_INRADIUS
		var seal := [nudge, c0 * s + nudge, c1 * s + nudge]
		b.wedge(seal, LID_HEIGHT, LID_HEIGHT + 0.08 * SIZE, dark, 0.25)
		var st := Vector3(0, LID_HEIGHT + 0.08 * SIZE, 0)
		b.tri(seal[0] + st, seal[1] + st, seal[2] + st, Vector3.UP, dark, 0.25)
		var ri := 0.54 / 0.62
		st.y += 0.005 * SIZE
		b.quad(seal[1] * ri + st, seal[1] + st, seal[2] + st, seal[2] * ri + st, Vector3.UP, brass, 0.63)
	return b.commit()

# --- Fahrten -----------------------------------------------------------------------------------

func _tween() -> Tween:
	var t := create_tween()
	_tweens.append(t)
	return t

func _kill_tweens() -> void:
	for t in _tweens:
		if t.is_valid():
			t.kill()
	_tweens.clear()

func _write_hard() -> void:
	_kill_tweens()
	for f in _leaving:
		f.queue_free()
	_leaving.clear()
	_flash = 0.0
	var open := is_open()
	_set_model(_state.id if open else "")
	_machine.visible = open
	_machine.position.y = 0.0 if open else -RISE_DEPTH
	_lid.visible = not open
	_lid_mat.set_shader_parameter("open", 1.0 if open else 0.0)
	_seal.visible = not open
	_seal.modulate.a = 1.0
	for s in SLOTS:
		var want: Dictionary = _state.slots[s] if open else {}
		if want.is_empty():
			_drop_tile(s)
		else:
			var t := _ensure_tile(s, want)
			t.settle_hard()
			var f: Node3D = _flaps[s]
			f.visible = true
			f.rotation = Vector3.ZERO
			f.position = Vector3.ZERO
	_apply_lights()

func _apply_lights() -> void:
	_blink = -1.0
	_korpus.set_shader_parameter("lamp", LAMP_ON if bool(_state.get("armed", false)) else 0.0)
	_korpus.set_shader_parameter("segment_gain", 1.0)
	_korpus.set_shader_parameter("segments", segment_mask(_state.get("digits", "")))
	_korpus.set_shader_parameter("flash", _flash)

func _lamp_level() -> float:
	return LAMP_ON if bool(_state.get("armed", false)) else 0.0

func _set_flash(v: float) -> void:
	_flash = v
	_korpus.set_shader_parameter("flash", v)

func _open(swap: bool) -> void:
	_set_model(_state.id)
	_machine.visible = true
	for s in SLOTS:
		_drop_tile(s)
	_machine.position.y = -RISE_DEPTH
	var t := _tween()
	if not swap:
		_lid.visible = true
		_seal.visible = true
		t.tween_property(_seal, "modulate:a", 0.0, 0.15)
		t.tween_method(func(v: float) -> void: _lid_mat.set_shader_parameter("open", v), 0.0, 1.0, OPEN_TIME) \
			.set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_CUBIC)
		t.tween_callback(func() -> void:
			_lid.visible = false
			_seal.visible = false
			_seal.modulate.a = 1.0)
	var r := _tween()
	r.tween_interval(OPEN_TIME * 0.5 if not swap else 0.0)
	r.tween_property(_machine, "position:y", 0.0, RISE_TIME).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)

func _close() -> void:
	_lid.visible = true
	_seal.visible = true
	_seal.modulate.a = 0.0
	_lid_mat.set_shader_parameter("open", 1.0)
	var t := _tween()
	t.tween_property(_machine, "position:y", -RISE_DEPTH, RISE_TIME * 0.7).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_CUBIC)
	t.tween_callback(func() -> void:
		_machine.visible = false
		for s in SLOTS:
			_drop_tile(s)
		_set_model(""))
	t.tween_method(func(v: float) -> void: _lid_mat.set_shader_parameter("open", v), 1.0, 0.0, OPEN_TIME) \
		.set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_CUBIC)
	t.tween_property(_seal, "modulate:a", 1.0, 0.2)

func _ensure_tile(s: int, want: Dictionary) -> PatchTileBody:
	if _flaps[s] == null:
		var flap := Node3D.new()
		flap.name = "Klappe"
		_hinges[s].add_child(flap)
		var t := PatchTileBody.new()
		t.name = "Kachel"
		t.position = Vector3(PatchTileBody.INRADIUS + GAP * 0.5, 0.0, 0.0)
		t.rotation.y = -_hinges[s].rotation.y
		flap.add_child(t)
		_flaps[s] = flap
		_tiles[s] = t
	var tile_body: PatchTileBody = _tiles[s]
	tile_body.setup(tile_spec(want))
	return tile_body

func _drop_tile(s: int) -> void:
	if _flaps[s] != null:
		(_flaps[s] as Node3D).queue_free()
		_hinges[s].remove_child(_flaps[s])
	_flaps[s] = null
	_tiles[s] = null

## Die Kachel legt die Kante an den Sockel und klappt herunter; ihr Endzustand steht schon.
func _dock(s: int, want: Dictionary, delay: float) -> void:
	var flap_now: Node3D = _flaps[s]
	if flap_now != null:
		_drop_tile(s)
	_ensure_tile(s, want)
	var flap: Node3D = _flaps[s]
	flap.visible = false
	flap.rotation.z = deg_to_rad(DOCK_FOLD)
	flap.position.y = DOCK_DROP
	var t := _tween()
	t.tween_interval(delay)
	t.tween_callback(func() -> void: flap.visible = true)
	t.tween_property(flap, "position:y", 0.0, DOCK_TIME * 0.35).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	t.tween_property(flap, "rotation:z", 0.0, DOCK_TIME * 0.55).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	t.tween_property(flap, "rotation:z", deg_to_rad(5.0), 0.06).set_ease(Tween.EASE_OUT)
	t.tween_property(flap, "rotation:z", 0.0, 0.08).set_ease(Tween.EASE_IN)

## Die alte Kachel klappt hoch und zerbricht.
func _leave(s: int) -> void:
	var flap: Node3D = _flaps[s]
	var old: PatchTileBody = _tiles[s]
	if flap == null:
		return
	_flaps[s] = null
	_tiles[s] = null
	flap.name = "Abgang"
	_leaving.append(flap)
	var t := _tween()
	t.tween_property(flap, "rotation:z", deg_to_rad(LEAVE_FOLD), LEAVE_FOLD / 280.0).set_ease(Tween.EASE_OUT)
	t.tween_callback(func() -> void: old.break_apart())
	t.tween_interval(PatchTileBody.BREAK_TIME)
	t.tween_callback(func() -> void:
		_leaving.erase(flap)
		flap.queue_free())

## Kachel-Angaben aus dem Platz-Zustand: gereichte Quellen, sonst eingebaute Farben.
func tile_spec(slot: Dictionary) -> Dictionary:
	var firmware := bool(slot.get("firmware", false))
	var rarity := int(slot.get("rarity", 0))
	var lines: Array = slot.get("lines", [])
	if lines.is_empty() and glyph_source.is_valid():
		lines = glyph_source.call(str(slot.get("id", "")))
	var color: Color
	if slot.has("color"):
		color = slot.color
	elif firmware:
		color = FIRMWARE_COLOR
	elif color_source.is_valid():
		color = color_source.call(rarity)
	else:
		color = RARITY_COLORS[clampi(rarity, 0, RARITY_COLORS.size() - 1)]
	return {"lines": lines, "color": color, "rarity": rarity, "firmware": firmware}
