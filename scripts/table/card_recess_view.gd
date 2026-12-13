class_name CardRecessView
extends Node3D

## Die VERTIEFUNG eines Kassetten-Platzes im Laden (Spieler-Wunsch 2026-10-29):
## eine Mulde - Saum, Boden, ausgekleidete Wände -, in die Tischfläche gesenkt. Die
## liegende Karte ist darin bündig mit der Anzeige. Das LOCH darüber schneidet
## scene_root; dieser Körper meldet nur seine Öffnung.

## Wandstärke der Hülle um die Mulde - sie liegt unter der opaken Anzeige, man sieht
## nur ihre Innenseite.
const HULL := 0.06

var _scale := 1.0
var _bay := Vector2.ZERO
var _seam: StandardMaterial3D
var _floor: ShaderMaterial
var _built := false

func _init() -> void:
	name = "Kassettenmulde"

## Die Lippe, die zwischen zwei Nachbar-Mulden mindestens stehen bleibt.
const LIP_MIN := 0.06
## Die Karte liegt eine Spur über dem Muldenboden (koplanar stritten sie im Tiefenpuffer).
const BAY_FLOOR := 0.05
const FLOOR_PROUD := 0.006
const PROUD := BAY_FLOOR + FLOOR_PROUD
const BAY_ROOM := 1.06
const SEAM_WIDTH := 0.05
const SEAM_RISE := 0.006
const FLOOR_RISE := 0.010
## Wand-Auskleidung: Stärke, Abstand zur Lippe, Luft unter der Oberkante.
const WALL_LINING := 0.012
const WALL_INSET := 0.004
const WALL_TOP_GAP := 0.003
const SEAM_EMPTY_ENERGY := 0.85
const SEAM_FILLED_ENERGY := 0.9
const BAY_FLOOR_ALBEDO := Color(0.095, 0.088, 0.14)
const BAY_FLOOR_ENERGY := 1.8
const PLATE_ALBEDO := Color(0.22, 0.212, 0.285)
const PLATE_EMISSION := Color(0.46, 0.48, 0.66)
const PLATE_ENERGY := 0.42

## Der EINE Schreiber: Glaspunkt der Platzmitte und Kartenmaßstab; pitch (> 0) ist
## die Teilung der Reihe - die Mulde wird nie länger, als daß ein Steg bleibt. Gebaut
## wird nur, wenn sich das Maß ändert; der Ort wird immer nachgezogen.
func seat(glass_point: Vector3, cell_scale: float, pitch := 0.0) -> void:
	var bay := bay_size_for(cell_scale)
	if pitch > 0.0:
		bay.y = minf(bay.y, maxf(pitch - LIP_MIN, CardPackView.RAW_HEIGHT * cell_scale))
	if not _built or not is_equal_approx(cell_scale, _scale) or not bay.is_equal_approx(_bay):
		_build(cell_scale, bay)
	global_position = glass_point - Vector3.UP * depth()
	# Das Samt-Licht mißt in Welt an der Öffnung, der Flor bleibt an der Mulde.
	PackPitView.tune_lining(_floor, 1.0, BAY_FLOOR_ALBEDO,
		BAY_FLOOR_ENERGY,
		Rect2(Vector2(glass_point.x, glass_point.z) - _bay * 0.5, _bay), glass_point.y,
		depth(), PackPitView.GLOW_COLOR, null)
	_floor.set_shader_parameter("pattern_local", 1.0)

## Wie tief die Mulde unter die Fläche reicht: genau Muldenboden plus Kartendicke.
func depth() -> float:
	return deck_height_for(_scale)

## Die halbe Öffnung in Welt (X quer, Z längs) - das Loch in der Anzeige.
func opening_half() -> Vector2:
	return _bay * 0.5

## Der Glaspunkt, auf dem die Karte LIEGT: ihre Oberkante schließt mit der Fläche ab.
func card_point(glass_point: Vector3) -> Vector3:
	return glass_point - Vector3.UP * CardPackView.RAW_DEPTH * _scale

## Der Saum trägt die Sortenfarbe der Karte, leer den kühlen Leerton.
func set_tint(tint: Color) -> void:
	if _seam == null:
		return
	_seam.albedo_color = tint
	_seam.emission = tint
	_seam.emission_energy_multiplier = SEAM_EMPTY_ENERGY \
		if tint == StampStoreView.EMPTY_TINT else SEAM_FILLED_ENERGY

func _build(cell_scale: float, bay: Vector2) -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	_scale = cell_scale
	_bay = bay
	_built = true
	var deep := depth()
	var hull := TableProps.metal(PLATE_ALBEDO, PLATE_EMISSION,
		PLATE_ENERGY, 0.35, 0.55)
	# Die Hülle: Boden und vier Wände knapp außerhalb der Öffnung - unter der Anzeige.
	TableProps.box(self, "Huelle", Vector3(_bay.x + HULL * 2.0, HULL, _bay.y + HULL * 2.0),
		Vector3(0.0, -HULL * 0.5, 0.0), hull)
	for side in [-1.0, 1.0]:
		var tag := "A" if side < 0.0 else "B"
		TableProps.box(self, "HuelleL" + tag, Vector3(HULL, deep, _bay.y + HULL * 2.0),
			Vector3(side * (_bay.x + HULL) * 0.5, deep * 0.5, 0.0), hull)
		TableProps.box(self, "HuelleQ" + tag, Vector3(_bay.x, deep, HULL),
			Vector3(0.0, deep * 0.5, side * (_bay.y + HULL) * 0.5), hull)
	_seam = StandardMaterial3D.new()
	_seam.metallic = 0.2
	_seam.roughness = 0.5
	_seam.emission_enabled = true
	set_tint(StampStoreView.EMPTY_TINT)
	_floor = ShaderMaterial.new()
	_floor.shader = load("res://assets/shaders/pit_lining.gdshader")
	build_bay(self, _bay, _seam, cell_scale,
		bay_wall_material(cell_scale), _floor)

## Saum, Wandauskleidung und Boden einer Mulde; der Knoten sitzt auf dem Muldenboden, bay ist
## (Welt-X, Welt-Z).
static func build_bay(node: Node3D, bay: Vector2, seam: StandardMaterial3D,
		cell_scale: float, wall_material: Material, floor_material: Material) -> void:
	TableProps.box(node, "Saum", Vector3(bay.x, SEAM_RISE, bay.y),
		Vector3(0.0, SEAM_RISE * 0.5, 0.0), seam)
	var high := deck_height_for(cell_scale) - WALL_TOP_GAP
	for side: float in [-1.0, 1.0]:
		TableProps.box(node, "WandL%s" % ("A" if side < 0.0 else "B"),
			Vector3(WALL_LINING, high, bay.y), Vector3(side * (bay.x - WALL_LINING) * 0.5 - side
				* WALL_INSET, high * 0.5, 0.0), wall_material)
		TableProps.box(node, "WandQ%s" % ("A" if side < 0.0 else "B"),
			Vector3(bay.x - WALL_INSET * 2.0, high, WALL_LINING), Vector3(0.0, high * 0.5,
				side * (bay.y - WALL_LINING) * 0.5 - side * WALL_INSET), wall_material)
	TableProps.box(node, "Boden",
		Vector3(bay.x - SEAM_WIDTH * 2.0, FLOOR_RISE, bay.y - SEAM_WIDTH * 2.0),
		Vector3(0.0, FLOOR_RISE * 0.5, 0.0), floor_material)

## Das Wand-Material einer Mulde: sein Verlauf mißt an der Wandhöhe.
static func bay_wall_material(cell_scale: float) -> ShaderMaterial:
	var wall := ShaderMaterial.new()
	wall.shader = load("res://assets/shaders/bay_wall.gdshader")
	wall.set_shader_parameter("height", deck_height_for(cell_scale) - WALL_TOP_GAP)
	return wall

## Das Maß EINER Mulde für eine Karte dieses Maßstabs.
static func bay_size_for(cell_scale: float) -> Vector2:
	return Vector2(CardPackView.RAW_WIDTH, CardPackView.RAW_HEIGHT) * cell_scale * BAY_ROOM

## Muldenboden plus Kartendicke: die liegende Karte ist bündig.
static func deck_height_for(cell_scale: float) -> float:
	return PROUD + CardPackView.RAW_DEPTH * cell_scale
