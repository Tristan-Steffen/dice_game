class_name ShopPlaceBody
extends Node3D
## Ein PAKET-PLATZ des Ladens als festes GERÄT: Lack-Kragen um die Mulde, Nase mit
## Lichtkante und Zustandslampe, hinten das KOPFTEIL mit schrägem Schirm (Sorte, Größe,
## Preis, Güte-Schärpe) und einem Schlitz, aus dem ein ROLLTOR fährt: über dem höchsten
## Paket flach nach vorn, an der Muldenkante senkrecht hinab bis auf den Kragen.
## Gewechselt wird unter dem geschlossenen Tor (restock); im Tisch öffnet sich nichts.
## Lokal: x = Bild-oben, z = Bild-rechts, y = Höhe über dem Tisch.

const SHUT_TIME := 0.34
const HOLD_TIME := 0.12          # zu, bevor es wieder aufgeht
const SOLD_DELAY := 0.45         # erst fliegt das gekaufte Paket, dann schließt das Tor
const COLLAR := 0.1              # Kragen über dem Tisch
const HOUSING_GAP := 0.12        # Kopfteil hinter der Mulde
const TOP_AIR := 0.08            # Tor über dem höchsten Paket
const SLOT_HEAD := 0.2           # Kopfteil über dem Schlitz
const SLOPE_DEG := 30.0          # die Hub-Kamera schaut steil: der Schirm liegt schräg
const SLAT_PITCH := 0.3
const SLAT_THICK := 0.05
const RAIL := 0.08               # Führungsrahmen
const DARK := Color(0.012, 0.012, 0.018)
const SCREEN := Color(0.035, 0.04, 0.075)
const LAMP_OK := Color("#5dff9a")
const LAMP_NO := Color("#ff4d5e")
const SASH_INK := Color(0.07, 0.06, 0.05)
const BUSY_TEXT := "NACHSCHUB"
const SOLD_TEXT := "VERKAUFT"

var plate := Vector2.ONE         # Bild-oben × Bild-rechts in Welt
## Solange ein Wechsel läuft, hält das Gerät sein Tor selbst; der Abgleich schreibt nur
## den Inhalt des Schilds.
var held := false
var _face: Node3D
var _slats: MultiMeshInstance3D
var _grip: MeshInstance3D
var _light_strip: MeshInstance3D
var _lamp: MeshInstance3D
var _info: Dictionary = {}
var _busy := false
var _shut := 0.0
var _shut_target := 0.0
var _tween: Tween
var _pending := Callable()       # der Wechsel unter dem Tor, noch nicht gelaufen
var _reopen := true
var _bay_front := 0.0            # x der Muldenvorderkante
var _housing_x := 0.0            # x der Kopfteil-Front
var _slat_width := 1.0
var _top := 1.0                  # Höhe des Tors
var _housing_front := 1.0
var _run_flat := 1.0             # flacher Weg vom Schlitz bis zur Muldenkante
var _run := 1.0                  # ganzer Weg bis auf den Kragen
var _slope_origin := Vector3.ZERO
var _slope_len := 1.0
var _screen_width := 1.0

## plate_size: x = Tiefe (Bild-oben), y = Breite (Bild-rechts); pad = die Mulde relativ
## zur Platzmitte (position.x = Bild-oben, position.y = Bild-rechts).
func setup(plate_size: Vector2, pad: Rect2) -> void:
	for child in get_children():
		child.queue_free()
	plate = plate_size
	var steel := StationParts.steel()
	var lacquer := MagazinTrayDress.lacquer()
	var x0 := -plate.x * 0.5
	var x1 := plate.x * 0.5
	var width := plate.y
	var inner := pad.size + Vector2(0.04, 0.04)
	var center := pad.get_center()
	_bay_front = center.x - inner.x * 0.5
	_housing_x = minf(center.x + inner.x * 0.5 + HOUSING_GAP, x1 - 0.6)
	_top = ware_top() + TOP_AIR
	_housing_front = _top + SLOT_HEAD
	_run_flat = _housing_x - _bay_front
	_run = _run_flat + _top - COLLAR
	# Kragen um die Mulde, vorn bis zur Nase, hinten bis zum Kopfteil.
	var frame: Array[Transform3D] = []
	var px1 := center.x + inner.x * 0.5
	var pz0 := center.y - inner.y * 0.5
	var pz1 := center.y + inner.y * 0.5
	var y := COLLAR * 0.5
	frame.append(StationParts.cube(Vector3(_bay_front - x0, COLLAR, width), Vector3((x0 + _bay_front) * 0.5, y, 0.0)))
	frame.append(StationParts.cube(Vector3(_housing_x - px1, COLLAR, width), Vector3((px1 + _housing_x) * 0.5, y, 0.0)))
	frame.append(StationParts.cube(Vector3(inner.x, COLLAR, pz0 + width * 0.5), Vector3(center.x, y, (-width * 0.5 + pz0) * 0.5)))
	frame.append(StationParts.cube(Vector3(inner.x, COLLAR, width * 0.5 - pz1), Vector3(center.x, y, (pz1 + width * 0.5) * 0.5)))
	StationParts.swarm(self, "Kragen", frame, lacquer)
	StationParts.swarm(self, "Messing", StationParts.frame_boxes(center, inner + Vector2(0.08, 0.08),
		inner, COLLAR + 0.008, 0.016), _brass())
	# Der Führungsrahmen: je Seite eine Schiene unter dem Tor und ein Pfosten an der Nase.
	_slat_width = inner.y + 0.3
	var rails: Array[Transform3D] = []
	for side in [-1.0, 1.0]:
		var z: float = center.y + side * (_slat_width * 0.5 + RAIL * 0.5)
		rails.append(StationParts.cube(Vector3(_run_flat + RAIL, RAIL, RAIL),
			Vector3((_bay_front + _housing_x) * 0.5 - RAIL * 0.5, _top, z)))
		rails.append(StationParts.cube(Vector3(RAIL, _top - COLLAR, RAIL),
			Vector3(_bay_front - RAIL * 0.5, (_top + COLLAR) * 0.5, z)))
	StationParts.swarm(self, "Torschiene", rails, steel)
	# Nase: Stahlkante, Lichtkante in der Sortenfarbe, rechts die Zustandslampe.
	StationParts.box(self, "Nase", Vector3(0.14, COLLAR + 0.06, width - 0.3),
		Vector3(x0 + 0.07, (COLLAR + 0.06) * 0.5, 0.0), steel)
	_light_strip = StationParts.box(self, "Lichtkante", Vector3(0.02, 0.05, width - 1.6),
		Vector3(x0 - 0.005, COLLAR * 0.6, -0.5), StationParts.lit(DARK))
	_lamp = StationParts.box(self, "Lampe", Vector3(0.03, 0.1, 0.22),
		Vector3(x0 - 0.01, COLLAR * 0.7, width * 0.5 - 0.55), StationParts.lit(DARK))
	_build_housing(x1, width, lacquer)
	# Das Rolltor: Lamellen aus dem Schlitz, dazu der Griff an der Vorderkante.
	var count := int(ceil(_run / SLAT_PITCH)) + 1
	var empty: Array[Transform3D] = []
	for i in count:
		empty.append(Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO))
	_slats = StationParts.swarm(self, "Rolltor", empty, _slat_material())
	_grip = StationParts.box(self, "Torgriff", Vector3(0.06, 0.06, _slat_width - 0.8),
		Vector3.ZERO, StationParts.lit(DARK))
	_face = Node3D.new()
	_face.name = "Schirmbild"
	add_child(_face)
	var shown := _info
	_info = {}
	show_sign(shown)
	_apply_shut(_shut)

## Das Kopfteil: ein Lack-Keil, vorn niedrig mit dem Tor-Schlitz, oben der schräge Schirm.
func _build_housing(x1: float, width: float, lacquer: Material) -> void:
	var depth := x1 - _housing_x
	var slope := deg_to_rad(SLOPE_DEG)
	var back := _housing_front + depth * tan(slope)
	var hw := width * 0.5
	var v := PackedVector3Array([
		Vector3(_housing_x, 0, -hw), Vector3(_housing_x, 0, hw), Vector3(x1, 0, hw), Vector3(x1, 0, -hw),
		Vector3(_housing_x, _housing_front, -hw), Vector3(_housing_x, _housing_front, hw),
		Vector3(x1, back, hw), Vector3(x1, back, -hw)])
	var quads := [[4, 5, 6, 7], [0, 1, 5, 4], [1, 2, 6, 5], [3, 0, 4, 7], [2, 3, 7, 6]]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for q in quads:
		for idx in [q[0], q[2], q[1], q[0], q[3], q[2]]:
			st.add_vertex(v[idx])
	st.generate_normals()
	var housing := MeshInstance3D.new()
	housing.name = "Kopfteil"
	housing.mesh = st.commit()
	housing.material_override = lacquer
	housing.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(housing)
	StationParts.box(self, "Schlitz", Vector3(0.02, 0.14, _slat_width + 0.1),
		Vector3(_housing_x - 0.004, _top, 0.0), StationParts.lit(DARK))
	StationParts.box(self, "Kopfkante", Vector3(0.05, 0.05, width - 0.1),
		Vector3(_housing_x, _housing_front - 0.02, 0.0), _brass())
	_slope_origin = Vector3(_housing_x, _housing_front, 0.0)
	_slope_len = depth / cos(slope)
	_screen_width = width - 0.5

# --- Das Schild ---------------------------------------------------------------------

## Der Inhalt des Schilds (ShopController.place_sign). Gebaut wird nur, was sich ändert.
func show_sign(info: Dictionary) -> void:
	if info == _info or _face == null:
		return
	var was_sold := bool(_info.get("sold", false))
	_info = info.duplicate()
	_write_face()
	var sold := bool(info.get("sold", false))
	if held or riding():
		return
	if sold and not was_sold and is_inside_tree():
		shut_to(wanted_shut(), SHUT_TIME, SOLD_DELAY)
	else:
		shut_to(wanted_shut(), SHUT_TIME)

func sign_info() -> Dictionary:
	return _info

## Das Tor, das das Schild verlangt: zu, wenn verkauft oder leer.
func wanted_shut() -> float:
	return 1.0 if _info.is_empty() or bool(_info.get("sold", false)) else 0.0

func _write_face() -> void:
	for child in _face.get_children():
		_face.remove_child(child)
		child.queue_free()
	var sold := bool(_info.get("sold", false))
	var lit := not _info.is_empty() and not sold and not _busy
	var tint: Color = _info.get("tint", Color.WHITE)
	_light_strip.material_override = StationParts.lit(tint * 1.1 if lit else DARK)
	var lamp := DARK
	if lit:
		lamp = LAMP_OK if bool(_info.get("affordable", true)) else LAMP_NO
	_lamp.material_override = StationParts.lit(lamp)
	_grip.material_override = StationParts.lit(tint * 0.9 if not _info.is_empty() else DARK)
	var length := _slope_len - 0.1
	_face.transform = Transform3D(_slope_basis(), _slope_origin + _slope_basis().z * 0.006)
	StationParts.box(_face, "Schirm", Vector3(_screen_width, length, 0.01),
		Vector3(0.0, length * 0.5 + 0.05, 0.0), StationParts.lit(SCREEN))
	if _busy:
		_label("Zeile", BUSY_TEXT, Vector2(0.0, length * 0.5), length * 0.28, Color(0.5, 0.85, 1.0),
			HORIZONTAL_ALIGNMENT_CENTER, _screen_width * 0.8)
		return
	if _info.is_empty():
		return
	if sold:
		_label("Zeile", SOLD_TEXT, Vector2(0.0, length * 0.5), length * 0.28, Color(0.55, 0.58, 0.68),
			HORIZONTAL_ALIGNMENT_CENTER, _screen_width * 0.8)
		return
	var rim := StationParts.lit(tint)
	var line := 0.035
	for side in [-1.0, 1.0]:
		StationParts.box(_face, "Fassung", Vector3(_screen_width, line, 0.006),
			Vector3(0.0, 0.05 + length * (0.5 + side * 0.5) - side * line * 0.5, 0.008), rim)
		StationParts.box(_face, "Fassung", Vector3(line, length, 0.006),
			Vector3(side * (_screen_width * 0.5 - line * 0.5), length * 0.5 + 0.05, 0.008), rim)
	var pad := 0.22
	var left := -_screen_width * 0.5 + pad
	var right := _screen_width * 0.5 - pad
	var word_h := length * 0.34
	var low_h := length * 0.18
	var price_h := length * 0.36
	_label("Sorte", String(_info.get("word", "")), Vector2(left, length - pad - word_h * 0.35),
		word_h, tint, HORIZONTAL_ALIGNMENT_LEFT, _screen_width - pad * 2.0 - 1.6)
	var price_w := _label("Preis", String(_info.get("price", "")), Vector2(right, pad + price_h * 0.45),
		price_h, _info.get("price_color", LAMP_OK), HORIZONTAL_ALIGNMENT_RIGHT, _screen_width * 0.45)
	_label("Zeile", String(_info.get("line", "")), Vector2(left, pad + low_h * 0.5), low_h,
		Color(0.8, 0.83, 0.92), HORIZONTAL_ALIGNMENT_LEFT, _screen_width - pad * 2.0 - price_w - 0.3)
	var grade := String(_info.get("grade", ""))
	if grade != "":
		_build_sash(grade, _info.get("grade_color", Color.WHITE), bool(_info.get("grade_wide", false)),
			Vector2(_screen_width * 0.5 - line, length + 0.05 - line))

## Schirm-Ebene: x Bild-rechts, y die Schräge hinauf, z aus dem Schirm heraus.
func _slope_basis() -> Basis:
	var slope := deg_to_rad(SLOPE_DEG)
	var up := Vector3(cos(slope), sin(slope), 0.0)
	var right := Vector3(0.0, 0.0, 1.0)
	return Basis(right, up, right.cross(up))

## Eine Zeile auf dem Schirm; schrumpft, bis sie in room paßt. Meldet ihre Breite.
func _label(part: String, text: String, at: Vector2, height: float, color: Color,
		align: HorizontalAlignment, room: float) -> float:
	var label := StationParts.label(_face, part, text, Vector3(at.x, at.y, 0.012), height, color, align)
	label.font = DieFaceDisplay.NUMBER_FONT
	label.basis = Basis.IDENTITY
	var wide := DieFaceDisplay.NUMBER_FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1,
		StationParts.FONT_SIZE).x * label.pixel_size
	if wide > room and room > 0.0:
		label.pixel_size *= room / wide
		wide = room
	return wide

## Die SCHÄRPE über der Ecke oben rechts, wie auf den Paketen.
func _build_sash(grade: String, color: Color, wide: bool, corner: Vector2) -> void:
	var reach := 0.6 if wide else 0.54
	var band_w := 0.34 if wide else 0.28
	var band := MeshInstance3D.new()
	band.name = "Schaerpe"
	var mesh := BoxMesh.new()
	mesh.size = Vector3(reach * 2.0 - band_w, band_w, 0.008)
	band.mesh = mesh
	var foil := StandardMaterial3D.new()
	foil.albedo_color = color
	foil.metallic = 0.6
	foil.roughness = 0.25
	foil.emission_enabled = true
	foil.emission = color
	foil.emission_energy_multiplier = 0.8
	band.material_override = foil
	band.position = Vector3(corner.x - reach * 0.7071, corner.y - reach * 0.7071, 0.014)
	band.rotation.z = -PI * 0.25
	_face.add_child(band)
	if wide:
		for side in [-1.0, 1.0]:
			StationParts.box(band, "Saum", Vector3(reach * 2.0 - band_w, band_w * 0.07, 0.004),
				Vector3(0.0, side * band_w * 0.38, 0.006), StationParts.lit(SASH_INK))
	var text := StationParts.label(band, "Name", grade, Vector3(0.0, 0.0, 0.007), band_w * 0.62, SASH_INK)
	text.font = DieFaceDisplay.NUMBER_FONT
	text.basis = Basis.IDENTITY

# --- Das Rolltor --------------------------------------------------------------------

## 0 = offen, 1 = zu.
func shut() -> float:
	return _shut

func shut_target() -> float:
	return _shut_target

func busy() -> bool:
	return _busy

func riding() -> bool:
	return _tween != null and _tween.is_valid() and _tween.is_running()

## Endzustand zuerst: das Ziel steht, bevor das Tor fährt.
func shut_to(target: float, time: float, delay := 0.0) -> void:
	_shut_target = clampf(target, 0.0, 1.0)
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = null
	if not is_inside_tree() or time <= 0.0 or is_equal_approx(_shut, _shut_target):
		_apply_shut(_shut_target)
		return
	_tween = create_tween()
	if delay > 0.0:
		_tween.tween_interval(delay)
	_tween.tween_method(_apply_shut, _shut, _shut_target, time * absf(_shut_target - _shut)) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

## Der WECHSEL: Tor zu, darunter on_closed (der Wirt tauscht Ware und Schild), dann
## wieder auf - reopen = false läßt es zu. Ein Abbruch holt den Wechsel nach.
func restock(delay: float, on_closed: Callable, reopen := true) -> void:
	settle_hard()
	held = true
	_reopen = reopen
	_pending = on_closed
	_set_busy(true)
	_shut_target = 1.0
	if not is_inside_tree():
		settle_hard()
		return
	_tween = create_tween()
	if delay > 0.0:
		_tween.tween_interval(delay)
	if _shut < 1.0:
		_tween.tween_method(_apply_shut, _shut, 1.0, SHUT_TIME * (1.0 - _shut)) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_tween.tween_callback(_run_pending)
	if not reopen:
		_tween.tween_callback(_finish_restock)
		return
	_tween.tween_interval(HOLD_TIME)
	_tween.tween_callback(func() -> void: _set_busy(false))
	_tween.tween_method(func(s: float) -> void: _apply_shut(s * wanted_shut() + (1.0 - s)),
		0.0, 1.0, SHUT_TIME).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_tween.tween_callback(_finish_restock)

## Der EINE harte Weg: ein schwebender Wechsel läuft nach, das Tor steht, wo es soll.
func settle_hard() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = null
	if _pending.is_valid():
		_apply_shut(1.0)  # der Wechsel läuft unter dem geschlossenen Tor
	_run_pending()
	var target := _shut_target
	if held:
		target = wanted_shut() if _reopen else 1.0
	_finish_restock()
	_shut_target = target
	_apply_shut(target)

func _run_pending() -> void:
	if _pending.is_valid():
		var call := _pending
		_pending = Callable()
		call.call()

func _finish_restock() -> void:
	held = false
	_reopen = true
	_set_busy(false)
	_shut_target = _shut

func _set_busy(on: bool) -> void:
	if _busy == on:
		return
	_busy = on
	if _face != null:
		_write_face()

func _apply_shut(s: float) -> void:
	_shut = clampf(s, 0.0, 1.0)
	if _slats == null:
		return
	var lead := _shut * _run
	var multi := _slats.multimesh
	for i in multi.instance_count:
		var u := lead - SLAT_PITCH * (float(i) + 0.5)
		multi.set_instance_transform(i, _slat_at(u))
	_grip.visible = _shut > 0.02
	var at := _path_point(lead)
	_grip.position = at + (Vector3(-0.03, 0, 0) if lead > _run_flat else Vector3(0, 0.04, 0))

## Ein Punkt des Torwegs, u = Abstand vom Schlitz: erst flach, dann an der Nase hinab.
func _path_point(u: float) -> Vector3:
	if u <= _run_flat:
		return Vector3(_housing_x - u, _top, 0.0)
	return Vector3(_bay_front - SLAT_THICK * 0.5, _top - (u - _run_flat), 0.0)

func _slat_at(u: float) -> Transform3D:
	if u < 0.0:
		return Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO)  # noch im Kopfteil
	var size := Vector3(SLAT_PITCH - 0.03, SLAT_THICK, _slat_width)
	if u > _run_flat:
		size = Vector3(SLAT_THICK, SLAT_PITCH - 0.03, _slat_width)
	return Transform3D(Basis.from_scale(size), _path_point(u))

## Die Oberkante des höchsten liegenden Pakets über dem Tisch.
static func ware_top() -> float:
	var s := PackDrawerView.CASSETTE_SCALE
	return CardPackView.lying_height(s) - DataCellView.DEPTH * s

## Lamellen über der Mulde (kopflos liest die MultiMesh nichts zurück).
func slats_shown() -> int:
	if _slats == null:
		return 0
	var n := 0
	for i in _slats.multimesh.instance_count:
		if _shut * _run - SLAT_PITCH * (float(i) + 0.5) >= 0.0:
			n += 1
	return n

static var _materials: Dictionary = {}

static func _brass() -> StandardMaterial3D:
	if not _materials.has("brass"):
		_materials["brass"] = StationParts.lit(Color("#c9a253") * 0.8)
	return _materials["brass"]

static func _slat_material() -> ShaderMaterial:
	if not _materials.has("slat"):
		_materials["slat"] = StationParts.steel(Color(0.5, 0.52, 0.58), 0.6)
	return _materials["slat"]
