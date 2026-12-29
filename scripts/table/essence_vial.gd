class_name EssenceVial
## Bausteine der ESSENZ: das Glasrohr mit strömender Flüssigkeit und die liegende AMPULLE (Bank,
## Leser-Fenster, Lager-Fenster). Der Riegel einer Essenz (StampStick) baut aus denselben Rohren.

const TUBE := preload("res://assets/shaders/essence_tube.gdshader")
## Fluß und Unruhe je Essence.Rarity (die Stufen des Kantenrahmens).
const SPEEDS := [0.3, 0.37, 0.45, 0.65, 0.95]
const UNREST := [0.1, 0.22, 0.35, 0.6, 1.0]
const INK_DARK := Color(0.012, 0.012, 0.018)
const EMPTY_METAL := Color(0.13, 0.14, 0.17)
## Rohr längs +X (Riegel) bzw. längs +Z (liegende Ampulle), der Anfang der Füllung bei -Y.
const ALONG_X := Basis(Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(0, 1, 0))
const ALONG_Z := Basis(Vector3(-1, 0, 0), Vector3(0, 0, 1), Vector3(0, 1, 0))
## Anteil der Kragen an der Länge, und wie weit sie über das Glas stehen.
const COLLAR := 0.11
const COLLAR_PROUD := 1.1

static var _unit: CylinderMesh

static func metal_of(rarity: int) -> Color:
	return PackGoodsBody.METALS[clampi(rarity, 0, PackGoodsBody.METALS.size() - 1)]

static func rarity_of(essence_id: String) -> int:
	var essence := Essence.by_id(essence_id)
	return int(essence.rarity) if essence != null else 0

## Die hellen Schlieren; eine fast schwarze Essenz fließt im Void-Ton.
static func streak_of(tint: Color) -> Color:
	if tint.get_luminance() < DieFaceDisplay.SOUL_MOTION_MIN_LUMA:
		return DieFaceDisplay.VOID_MOTION_COLOR
	return tint.lerp(Color.WHITE, 0.45)

## Das Zeichen auf voller Flüssigkeit: dunkel, auf dunkler Essenz hell.
static func ink_on(tint: Color) -> Color:
	return INK_DARK if tint.get_luminance() > 0.2 else tint.lerp(Color.WHITE, 0.75)

static func write_tube(skin: ShaderMaterial, tint: Color, rarity: int, toward := -1.0) -> void:
	var step := clampi(rarity, 0, SPEEDS.size() - 1)
	skin.set_shader_parameter("base", Color(tint, 1.0))
	skin.set_shader_parameter("streak", Color(streak_of(tint), 1.0))
	skin.set_shader_parameter("speed", float(SPEEDS[step]) * toward)
	skin.set_shader_parameter("unrest", UNREST[step])

## Ein Rohr: length lang, half = halbe Breite und Höhe, at seine Mitte.
static func tube(host: Node3D, part: String, length: float, half: Vector2, at: Vector3, axes: Basis,
		skin: ShaderMaterial) -> MeshInstance3D:
	if _unit == null:
		_unit = CylinderMesh.new()
		_unit.top_radius = 0.5
		_unit.bottom_radius = 0.5
		_unit.height = 1.0
		_unit.radial_segments = 28
		_unit.rings = 0
	skin.set_shader_parameter("stretch", length / maxf(half.x, 0.001))
	var node := _round(host, part, length, half, at, axes, skin)
	return node

static func _round(host: Node3D, part: String, length: float, half: Vector2, at: Vector3, axes: Basis,
		material: Material) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.name = part
	node.mesh = _unit
	node.material_override = material
	node.transform = Transform3D(Basis(axes.x * half.x * 2.0, axes.y * length, axes.z * half.y * 2.0), at)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	host.add_child(node)
	return node

## Die liegende AMPULLE (quer, Achse Welt-Z), Unterkante auf at; sign_lean rückt das Zeichen zum
## Betrachter, damit es schräg gesehen mittig steht: {node, skin, collars, sign, half}.
static func lying(host: Node3D, length: float, half: Vector2, at: Vector3, sign_height: float,
		sign_lean := 0.0) -> Dictionary:
	var node := Node3D.new()
	node.name = "Ampulle"
	node.position = at + Vector3.UP * half.y * COLLAR_PROUD
	host.add_child(node)
	var skin := ShaderMaterial.new()
	skin.shader = TUBE
	tube(node, "Glas", length * (1.0 - COLLAR), half, Vector3.ZERO, ALONG_Z, skin)
	var collars: Array[MeshInstance3D] = []
	for side: float in [-1.0, 1.0]:
		collars.append(_round(node, "Kragen%d" % (0 if side < 0.0 else 1), length * COLLAR, half * COLLAR_PROUD,
			Vector3(0.0, 0.0, side * length * (0.5 - COLLAR * 0.5)), ALONG_Z, null))
	var label := StationParts.label(node, "Zeichen", "", Vector3(-sign_lean, half.y + 0.015, 0.0), sign_height, INK_DARK)
	label.font = DieFaceDisplay.NUMBER_FONT
	var vial := {"node": node, "skin": skin, "collars": collars, "sign": label, "metal": Color(-1, 0, 0)}
	seat(vial, "", Color.BLACK, 0, 0.0)
	return vial

## Der EINE Schreiber einer liegenden Ampulle; symbol "" = leer.
static func seat(vial: Dictionary, symbol: String, tint: Color, rarity: int, fill: float, gain := 1.0) -> void:
	var skin: ShaderMaterial = vial["skin"]
	write_tube(skin, tint, rarity, 1.0)
	skin.set_shader_parameter("fill", fill if symbol != "" else 0.0)
	skin.set_shader_parameter("gain", gain)
	var metal := metal_of(rarity) if symbol != "" else EMPTY_METAL
	if metal != vial["metal"]:
		vial["metal"] = metal
		var steel := StationParts.steel(metal, 0.25, 0.12 if symbol != "" else 0.0)
		for collar: MeshInstance3D in vial["collars"]:
			collar.material_override = steel
	var label: Label3D = vial["sign"]
	label.text = symbol
	# Halb voll steht das Zeichen auf dunklem Glas.
	label.modulate = ink_on(tint) if fill > 0.75 else tint.lerp(Color.WHITE, 0.45) * maxf(gain, 0.6)
	label.modulate.a = 1.0
