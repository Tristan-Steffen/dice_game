class_name StationCoinBody
extends Node3D
## Die STATIONS-MÜNZE: ein schwerer Kupfer-Zahnkranz mit dunkler Rille und glühender Sechskant-Nabe.
## Liegt im Topf (als MultiMesh aus coin_mesh) und wird später in die Stations-Bucht geworfen.
## Ursprung = Mitte der Münze, liegend (Achse Y).

const RADIUS := 1.0
const THICK := 0.3
const TEETH := 12
const COPPER := Color(0.78, 0.42, 0.16)
const GROOVE := Color(0.05, 0.028, 0.018)
const HUB_LIGHT := Color(1.0, 0.56, 0.18)

static var _mesh: ArrayMesh

func _ready() -> void:
	if get_child_count() > 0:
		return
	var coin := MeshInstance3D.new()
	coin.name = "Coin"
	coin.mesh = coin_mesh()
	coin.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(coin)

## Das EINE Netz der Münze, je Material eine Fläche.
static func coin_mesh() -> ArrayMesh:
	if _mesh != null:
		return _mesh
	var copper := StationParts.steel(COPPER, 0.3, 0.12)
	var groove := StationParts.lit(GROOVE)
	var light := StationParts.lit(HUB_LIGHT)
	var parts: Array = []
	parts.append([_cyl(RADIUS * 0.86, THICK, 40), Transform3D.IDENTITY, copper])
	var tooth := BoxMesh.new()
	tooth.size = Vector3(RADIUS * 0.24, THICK * 0.92, RADIUS * 0.3)
	for k in TEETH:
		var a := TAU * float(k) / float(TEETH)
		var b := Basis(Vector3.UP, -a)
		parts.append([tooth, Transform3D(b, b * Vector3(RADIUS * 0.88, 0.0, 0.0)), copper])
	parts.append([_cyl(RADIUS * 0.66, THICK + 0.012, 40), Transform3D.IDENTITY, groove])
	parts.append([_cyl(RADIUS * 0.42, THICK + 0.07, 6), Transform3D.IDENTITY, copper])
	parts.append([_cyl(RADIUS * 0.2, THICK + 0.08, 6), Transform3D.IDENTITY, light])
	_mesh = merged(parts)
	return _mesh

## Teile [Mesh, Transform3D, Material] zu EINEM Netz, je Material eine Fläche.
static func merged(parts: Array) -> ArrayMesh:
	var by_material: Dictionary = {}
	var order: Array = []
	for part: Array in parts:
		var material: Material = part[2]
		if not by_material.has(material):
			by_material[material] = SurfaceTool.new()
			(by_material[material] as SurfaceTool).begin(Mesh.PRIMITIVE_TRIANGLES)
			order.append(material)
		var source: Mesh = part[0]
		for s in source.get_surface_count():
			(by_material[material] as SurfaceTool).append_from(source, s, part[1])
	var mesh := ArrayMesh.new()
	for material: Material in order:
		var tool: SurfaceTool = by_material[material]
		tool.commit(mesh)
		mesh.surface_set_material(mesh.get_surface_count() - 1, material)
	return mesh

static func _cyl(radius: float, height: float, segments: int) -> CylinderMesh:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = segments
	mesh.rings = 0
	return mesh
