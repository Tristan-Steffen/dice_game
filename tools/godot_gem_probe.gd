extends SceneTree

const OUT := "E:/Generated Images/Fumble/gem_designs_2026-12-20/"
const FELT := Color(0.06, 0.46, 0.22)
const PILE_COUNT := 2600
const MIX := true
var _pile_half := Vector2(6.8, 2.4) if MIX else Vector2(2.5, 2.0)
const SMALL := 0.32
const COLS := [-7.6, 0.0, 7.6]
const NAMES := ["A  Brillant (Feuer)", "B  Quarzspitze (Opal-Film)", "C  Rosenschliff (Mondstein)"]

const COMMON := """
shader_type spatial;
render_mode unshaded, cull_back;
varying vec4 v_custom;
void vertex() { v_custom = INSTANCE_CUSTOM; }
vec3 hue(float h) { return clamp(abs(fract(h + vec3(0.0, 2.0 / 3.0, 1.0 / 3.0)) * 6.0 - 3.0) - 1.0, 0.0, 1.0); }
"""

const SHADE_A := """
void fragment() {
	vec3 n = normalize(NORMAL);
	vec3 key = normalize((VIEW_MATRIX * vec4(0.35, 1.0, 0.45, 0.0)).xyz);
	vec3 wn = (INV_VIEW_MATRIX * vec4(n, 0.0)).xyz;
	float facet = clamp(dot(n, key), 0.0, 1.0);
	float fres = 1.0 - clamp(dot(n, VIEW), 0.0, 1.0);
	vec3 fire = hue(fract(dot(wn, vec3(1.7, 2.9, 1.3)) + v_custom.x));
	vec3 c = vec3(0.80, 0.83, 0.88) * (0.28 + 0.52 * facet);
	c += fire * 0.32 * smoothstep(0.35, 1.0, facet);
	c += vec3(pow(facet, 30.0) * 1.5);
	c += vec3(0.6, 0.7, 0.9) * fres * 0.22;
	c *= mix(vec3(1.0, 0.97, 0.93), vec3(0.93, 0.97, 1.0), v_custom.z) * mix(1.0, v_custom.y, step(0.001, v_custom.y));
	ALBEDO = c;
}
"""

const SHADE_B := """
void fragment() {
	vec3 n = normalize(NORMAL);
	vec3 key = normalize((VIEW_MATRIX * vec4(0.35, 1.0, 0.45, 0.0)).xyz);
	vec3 wn = (INV_VIEW_MATRIX * vec4(n, 0.0)).xyz;
	float facet = clamp(dot(n, key), 0.0, 1.0);
	float fres = 1.0 - clamp(dot(n, VIEW), 0.0, 1.0);
	vec3 iri = hue(fract(fres * 1.4 + dot(wn, vec3(0.6, 0.3, 0.8)) * 0.5 + v_custom.x));
	vec3 base = vec3(0.88, 0.89, 0.92) * (0.42 + 0.5 * facet);
	vec3 c = mix(base, base * 0.55 + iri * 0.6, 0.1 + 0.4 * fres);
	c += vec3(pow(facet, 26.0) * 1.5);
	c *= mix(vec3(1.0, 0.97, 0.93), vec3(0.93, 0.97, 1.0), v_custom.z) * mix(1.0, v_custom.y, step(0.001, v_custom.y));
	ALBEDO = c;
}
"""

const SHADE_C := """
void fragment() {
	vec3 n = normalize(NORMAL);
	vec3 key = normalize((VIEW_MATRIX * vec4(0.35, 1.0, 0.45, 0.0)).xyz);
	float facet = clamp(dot(n, key), 0.0, 1.0);
	float fres = 1.0 - clamp(dot(n, VIEW), 0.0, 1.0);
	vec3 c = vec3(0.88, 0.90, 0.94) * (0.52 + 0.30 * facet) * (1.0 - 0.3 * fres);
	c += vec3(0.45, 0.66, 1.0) * pow(fres, 1.6) * 0.65;
	c += hue(fract(fres * 0.8 + v_custom.x)) * pow(fres, 3.0) * 0.18;
	c += vec3(pow(facet, 12.0) * 0.7);
	c *= mix(vec3(1.0, 0.97, 0.93), vec3(0.93, 0.97, 1.0), v_custom.z) * mix(1.0, v_custom.y, step(0.001, v_custom.y));
	ALBEDO = c;
}
"""

var _frame := 0
var _cam: Camera3D
var _rng := RandomNumberGenerator.new()


func _initialize() -> void:
	_rng.seed = 20261220
	DirAccess.make_dir_recursive_absolute(OUT)
	var root := Node3D.new()
	get_root().add_child(root)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.015, 0.02, 0.03)
	env.environment.glow_enabled = true
	env.environment.glow_hdr_threshold = 1.0
	env.environment.glow_intensity = 0.6
	root.add_child(env)
	var felt := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(40, 24)
	felt.mesh = plane
	var fm := StandardMaterial3D.new()
	fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fm.albedo_color = FELT * 0.45
	felt.material_override = fm
	root.add_child(felt)
	var meshes := [_brilliant(), _quartz(), _rose()]
	var shades := [SHADE_A, SHADE_B, SHADE_C]
	for i in 3:
		var mat := ShaderMaterial.new()
		var sh := Shader.new()
		sh.code = COMMON + shades[i]
		mat.shader = sh
		root.add_child(_closeups(meshes[i], mat, COLS[i]))
		root.add_child(_pile(meshes[i], mat, 0.0 if MIX else COLS[i]))
		if MIX:
			continue
		var label := Label3D.new()
		label.text = NAMES[i]
		label.pixel_size = 0.009
		label.font_size = 48
		label.outline_size = 0
		label.modulate = Color(0.92, 0.94, 0.98)
		label.rotation_degrees = Vector3(-90, 0, 0)
		label.position = Vector3(COLS[i], 0.02, -6.4)
		label.shaded = false
		root.add_child(label)
	_cam = Camera3D.new()
	_cam.fov = 40.0
	root.add_child(_cam)
	_cam.look_at_from_position(Vector3(0, 21, 11.5), Vector3(0, 0, -0.6))


func _process(_delta: float) -> bool:
	_frame += 1
	if _frame == 40:
		get_root().get_texture().get_image().save_png(OUT + ("gems_mix.png" if MIX else "gems_nah.png"))
		_cam.position = Vector3(0, 8.5, 6.5)
		_cam.look_at(Vector3(0, 0, 1.4))
	elif _frame == 80:
		get_root().get_texture().get_image().save_png(OUT + ("gems_mix_nah.png" if MIX else "gems_haufen_nah.png"))
		print("saved ", OUT)
		quit()
	return false


func _multi(mesh: Mesh, mat: Material, xforms: Array, customs: Array) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = mesh
	mm.instance_count = xforms.size()
	for k in xforms.size():
		mm.set_instance_transform(k, xforms[k])
		mm.set_instance_custom_data(k, customs[k])
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.material_override = mat
	return node


func _custom() -> Color:
	return Color(_rng.randf(), _rng.randf_range(0.88, 1.1), _rng.randf(), 0.0)


func _closeups(mesh: Mesh, mat: Material, x: float) -> MultiMeshInstance3D:
	var xs: Array = []
	var cs: Array = []
	var rots := [Vector3(0.2, 0.3, 0.1), Vector3(-0.9, 1.4, 0.5), Vector3(1.3, -0.6, 2.1)]
	for k in 3:
		var b := Basis.from_euler(rots[k]).scaled(Vector3.ONE * 2.3)
		xs.append(Transform3D(b, Vector3(x + (k - 1) * 2.4, 1.2, -3.9)))
		cs.append(Color(0.1 + 0.3 * k, 1.0, 0.5, 0.0))
	return _multi(mesh, mat, xs, cs)


func _pile(mesh: Mesh, mat: Material, x: float) -> MultiMeshInstance3D:
	var xs: Array = []
	var cs: Array = []
	var half := _pile_half
	for k in PILE_COUNT:
		var r := sqrt(_rng.randf())
		var a := _rng.randf() * TAU
		var p := Vector2(cos(a), sin(a)) * r * half
		var mound := 0.9 * exp(-r * r * 2.2)
		var y := mound * (0.55 + 0.45 * _rng.randf()) + 0.05
		var q := Quaternion.from_euler(Vector3(_rng.randf() * TAU, _rng.randf() * TAU, _rng.randf() * TAU))
		var s := SMALL * _rng.randf_range(0.9, 1.1)
		xs.append(Transform3D(Basis(q).scaled(Vector3.ONE * s), Vector3(x + p.x, y, 1.6 + p.y)))
		cs.append(_custom())
	return _multi(mesh, mat, xs, cs)


func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, center := Vector3.ZERO) -> void:
	var n := (b - a).cross(c - a).normalized()
	if n.dot((a + b + c) / 3.0 - center) < 0.0:
		n = -n
		var t := b
		b = c
		c = t
	for v in [a, c, b]:
		st.set_normal(n)
		st.add_vertex(v)


func _ring(count: int, radius: float, y: float, offset: float) -> Array[Vector3]:
	var out: Array[Vector3] = []
	for i in count:
		var a := TAU * (float(i) + offset) / float(count)
		out.append(Vector3(cos(a) * radius, y, sin(a) * radius))
	return out


## Rund-Brillant: Tafel, Krone mit Sternfacetten, Pavillon, Durchmesser 1.
func _brilliant() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 8
	var table := _ring(n, 0.28, 0.17, 0.5)
	var girdle := _ring(n, 0.5, 0.0, 0.0)
	var top := Vector3(0, 0.17, 0)
	var culet := Vector3(0, -0.44, 0)
	for i in n:
		var j := (i + 1) % n
		_tri(st, top, table[i], table[j])
		_tri(st, girdle[i], girdle[j], table[i])
		_tri(st, table[i], table[j], girdle[j])
		_tri(st, girdle[i], girdle[j], culet)
	return st.commit()


## Quarzspitze: Sechskant-Prisma, lange Spitze vorn, kurze hinten, Länge 1.
func _quartz() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var r := 0.2
	var tip := Vector3(0.52, 0.0, 0.0)
	var tail := Vector3(-0.48, 0.0, 0.0)
	var front: Array[Vector3] = []
	var back: Array[Vector3] = []
	for i in 6:
		var a := TAU * float(i) / 6.0
		front.append(Vector3(0.22, cos(a) * r, sin(a) * r))
		back.append(Vector3(-0.34, cos(a) * r * 0.92, sin(a) * r * 0.92))
	for i in 6:
		var j := (i + 1) % 6
		_tri(st, tip, front[i], front[j])
		_tri(st, front[i], front[j], back[j])
		_tri(st, front[i], back[j], back[i])
		_tri(st, tail, back[i], back[j])
	return st.commit()


## Rosenschliff: flacher Boden, Facettenkuppel, Durchmesser 0.9.
func _rose() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var drop := 0.14
	var center := Vector3.ZERO
	var base := _ring(6, 0.45, -drop, 0.0)
	var band := _ring(6, 0.45, 0.08 - drop, 0.0)
	var dome := _ring(6, 0.3, 0.24 - drop, 0.5)
	var apex := Vector3(0, 0.34 - drop, 0)
	var bottom := Vector3(0, -drop, 0)
	for i in 6:
		var j := (i + 1) % 6
		_tri(st, bottom, base[i], base[j], center)
		_tri(st, base[i], base[j], band[j], center)
		_tri(st, base[i], band[j], band[i], center)
		_tri(st, band[i], band[j], dome[i], center)
		_tri(st, dome[i], dome[j], band[j], center)
		_tri(st, apex, dome[i], dome[j], center)
	return st.commit()
