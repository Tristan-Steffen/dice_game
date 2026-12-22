class_name CardPackView
extends Node3D
## Ein PAKET als Körper, der sich bewegt: Lage, Flug, Hub, Licht und Öffnen. Wie es aussieht, sagt
## seine Ware (PackGoodsBody). Der Aufrufer dreht es um -90° (Bild-breit); der Ursprung liegt
## auf dem Grund unter ihm.

## Das Roh-Maß eines Pakets; × BODY_SCALE × FOOT_ROOM ist es der Grundriß der Waren (PackGoodsBody.FOOT).
const RAW_HEIGHT := DieBuilder.HALF_EXTENT * 2.0 * 0.6 * 1.35
const RAW_WIDTH := RAW_HEIGHT * 2.0 / 3.0
const RAW_DEPTH := RAW_HEIGHT * 0.28 / 3.0
## Der EINE Maßstab jedes Pakets.
const BODY_SCALE := 3.2
const FOOT_ROOM := 1.04

## Helligkeit der Ware: Ruhe, Zeiger darauf, gedimmt, Aufblitzen.
const REST_GAIN := 1.0
const HOVER_GAIN := 1.3
const DIM_GAIN := 0.35
const FLARE_GAIN := 2.4
const FLARE_TIME := 0.55
const HOVER_LIFT := 0.42
const HOVER_TIME := 0.16
const MATERIALIZE_FROM := 0.12
const MATERIALIZE_TIME := 0.26
const DEMATERIALIZE_TIME := 0.16
const TEAR_TIME := 0.45

var goods: PackGoodsBody
var module_bag := false
var _body: Node3D
var _body_scale := 1.0
var _dimmed := false
var _hovered := false
var _hover_share := 0.0
var _hover_tween: Tween
var _flare_tween: Tween
var _scale_tween: Tween
var _glide_tween: Tween
var _body_scale_tween: Tween
var _arc_from := Vector3.ZERO
var _arc_to := Vector3.ZERO
var _arc_hump := 0.0
var _lid := 0.0
var _tear_tween: Tween
var _torn := false

func _init() -> void:
	name = "CardPack"

## Ein Stempel- oder Seelen-Paket dieser Sorte und Seltenheit.
func setup_pack(pack_sort: String, rarity := Pack.RARITY_COMMON) -> void:
	module_bag = false
	_build(String(PackGoodsBody.KIND_OF_SORT.get(pack_sort, PackGoodsBody.KIND_NUMBER)),
		CardPack.nearest_rarity(pack_sort, rarity))

## Ein Modul-Paket dieser Stufe.
func setup_module_bag(pack_grade: int) -> void:
	module_bag = true
	_build(PackGoodsBody.KIND_MODULE, pack_grade)

func _build(kind: String, rarity: int) -> void:
	for child in get_children():
		child.free()
	_body = Node3D.new()
	_body.name = "Body"
	add_child(_body)
	goods = PackGoodsBody.new()
	goods.name = "Hull"
	# Hebt die Drehung des Aufrufers auf: die Ware liest +X als Bild-oben.
	goods.rotation.y = PI * 0.5
	_body.add_child(goods)
	goods.setup(kind, rarity)
	goods.set_gain(rest_gain())
	_apply_pose()
	_apply_torn()

## Wie hoch das HÖCHSTE Paket über seinem Grund aufragt - das Maß der Schächte.
static func lying_height(cell_scale: float) -> float:
	return PackGoodsBody.HEIGHT * cell_scale / BODY_SCALE

func rise_depth() -> float:
	return float(PackGoodsBody.HEIGHTS[goods.kind]) * _body_scale / BODY_SCALE

# --- Lage, Hub, Licht ------------------------------------------------------------------

## Anzeige-Maßstab des Körpers (Zeit 0 = hart); der Ursprung liegt auf dem Glas.
func set_body_scale(value: float, time := 0.0) -> void:
	var wanted := maxf(value, 0.01)
	_kill(_body_scale_tween)
	if time <= 0.0 or is_equal_approx(_body_scale, wanted):
		_apply_body_scale(wanted)
		return
	_body_scale_tween = create_tween()
	_body_scale_tween.tween_method(_apply_body_scale, _body_scale, wanted, time) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

func body_scale() -> float:
	return _body_scale

func _apply_body_scale(value: float) -> void:
	_body_scale = value
	_apply_pose()

func _apply_pose() -> void:
	if _body == null:
		return
	_body.transform = Transform3D(Basis.from_scale(Vector3.ONE * _body_scale / BODY_SCALE),
		Vector3(0.0, RAW_HEIGHT * HOVER_LIFT * _hover_share * _body_scale, 0.0))

## Der EINE harte Schreiber ihres Platzes: sie LIEGT auf dem genannten GLASPUNKT.
func lie_on_glass(at: Vector3) -> void:
	_kill(_glide_tween)
	_apply_pose()
	global_position = at

func glass_position() -> Vector3:
	return global_position

func busy() -> bool:
	return gliding()

func set_dimmed(on: bool) -> void:
	_dimmed = on
	_rest_light()

func dimmed() -> bool:
	return _dimmed

## Der Zeiger liegt auf ihr: sie hebt sich ein Stück und leuchtet auf. Idempotent.
func set_hovered(on: bool) -> void:
	if _hovered == on:
		return
	_hovered = on
	_rest_light()
	_kill(_hover_tween)
	if not is_inside_tree():
		_set_hover_share(1.0 if on else 0.0)
		return
	_hover_tween = create_tween()
	_hover_tween.tween_method(_set_hover_share, _hover_share, 1.0 if on else 0.0, HOVER_TIME) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

func hovered() -> bool:
	return _hovered

func _set_hover_share(value: float) -> void:
	_hover_share = clampf(value, 0.0, 1.0)
	_apply_pose()

## Der Lese-Moment: das Licht schießt über die Ruhe und klingt zurück.
func flare() -> void:
	_rest_light()
	if not is_inside_tree():
		return
	_flare_tween = create_tween()
	_flare_tween.set_trans(Tween.TRANS_QUINT).set_ease(Tween.EASE_OUT)
	_flare_tween.tween_method(goods.set_gain, FLARE_GAIN, rest_gain(), FLARE_TIME)

func rest_gain() -> float:
	if _dimmed:
		return DIM_GAIN
	return HOVER_GAIN if _hovered else REST_GAIN

func _rest_light() -> void:
	_kill(_flare_tween)
	if goods != null:
		goods.set_gain(rest_gain())

## Aus dem Nichts an ihren Platz - delay: nur das Wachsen wartet.
func materialize(delay: float = 0.0) -> void:
	_kill(_scale_tween)
	visible = true
	scale = Vector3.ONE * MATERIALIZE_FROM
	if not is_inside_tree():
		scale = Vector3.ONE
		return
	_scale_tween = create_tween()
	if delay > 0.0:
		_scale_tween.tween_interval(delay)
	_scale_tween.tween_property(self, "scale", Vector3.ONE, MATERIALIZE_TIME) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

## Abtreten, ohne freigegeben zu werden.
func dematerialize() -> void:
	if not visible:
		return
	_kill(_scale_tween)
	if not is_inside_tree():
		visible = false
		return
	_scale_tween = create_tween()
	_scale_tween.tween_property(self, "scale", Vector3.ONE * MATERIALIZE_FROM, DEMATERIALIZE_TIME) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_scale_tween.tween_callback(func() -> void: visible = false)

## Gleitet auf einen anderen GLASPUNKT; Zeit 0 setzt hart.
func glide_to(glass_target: Vector3, time: float) -> void:
	_kill(_glide_tween)
	if time <= 0.0 or not is_inside_tree():
		global_position = glass_target
		return
	_glide_tween = create_tween()
	_glide_tween.tween_property(self, "global_position", glass_target, time) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

func gliding() -> bool:
	return _glide_tween != null and _glide_tween.is_valid()

## DER TRAGE-BOGEN: XZ gerade, Y als Parabel über dem höheren Ende.
func arc_to(glass_target: Vector3, time: float, peak: float) -> void:
	_kill(_glide_tween)
	_arc_from = global_position
	_arc_to = glass_target
	var chord := (_arc_from.y + glass_target.y) * 0.5
	var high := maxf(_arc_from.y, glass_target.y) + maxf(peak, 0.0)
	_arc_hump = minf(maxf(high - chord, 0.0),
		StampStick.arc_hump_cap(_arc_from.y, glass_target.y, maxf(peak, 0.0)))
	if time <= 0.0 or not is_inside_tree():
		global_position = glass_target
		return
	_glide_tween = create_tween()
	_glide_tween.tween_method(_set_arc_share, 0.0, 1.0, time) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)

func _set_arc_share(share: float) -> void:
	var seat := _arc_from.lerp(_arc_to, share)
	seat.y += 4.0 * _arc_hump * share * (1.0 - share)
	global_position = seat

func _kill(tween: Tween) -> void:
	if tween != null and tween.is_valid():
		tween.kill()

# --- Öffnen --------------------------------------------------------------------------

## Der Moment des Aufbrechens: das Licht lodert, dann zerfällt die Hülle.
func burst() -> void:
	flare()
	dematerialize()

## Das Modul-Paket ÖFFNET: der Deckel fährt ab. Endzustand zuerst - offen ist es sofort;
## zurück kommt die Dauer.
func tear_open(time := TEAR_TIME) -> float:
	_torn = true
	_kill(_tear_tween)
	if time <= 0.0 or not is_inside_tree():
		_apply_torn()
		return 0.0
	_tear_tween = create_tween()
	_tear_tween.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	_tear_tween.tween_method(_set_lid, _lid, 1.0, time)
	return time

## Offen oder zu - hart gesetzt.
func set_torn(on: bool) -> void:
	_torn = on
	_kill(_tear_tween)
	_apply_torn()

func torn() -> bool:
	return _torn

## Wie weit der Deckel abgefahren ist (0 = zu, 1 = fort).
func lid_share() -> float:
	return _lid

func _set_lid(share: float) -> void:
	_lid = share
	if goods != null and module_bag:
		goods.set_lid(share)

func _apply_torn() -> void:
	_set_lid(1.0 if _torn else 0.0)

# --- Der GRUNDRISS ---------------------------------------------------------------------

## Was ein Paket QUER mißt (Roh-Maß) - daran messen Rinne, Laden-Platz und Öffnungs-Fläche.
static func max_case_across() -> float:
	return RAW_WIDTH * FOOT_ROOM

## Der Außen-Grundriß auf der Unterseite im EIGENEN Raum (samt Körper-Maßstab) - der Zuschnitt
## einer Sektion.
func case_outline_local() -> Array[Vector3]:
	var half := Vector2(RAW_HEIGHT, RAW_WIDTH) * FOOT_ROOM * 0.5 * _body_scale
	var out: Array[Vector3] = []
	for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		out.append(Vector3(half.x * corner.x, 0.0, half.y * corner.y))
	return out
