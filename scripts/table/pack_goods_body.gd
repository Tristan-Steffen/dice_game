class_name PackGoodsBody
extends Node3D
## Eine PAKET-WARE (Plan docs/plan_paket_magazin.md): je Sorte ein echter Gegenstand, seine Silhouette
## nennt die Sorte, Beschlag und Licht nennen die Seltenheit. Modelle aus tools/blender_pack_goods.py,
## der Name eines Netzes ist sein Material. Ursprung = Glaspunkt, +X Bild-oben, +Z Bild-rechts.

const KIND_NUMBER := "zahlen"
const KIND_MATERIAL := "material"
const KIND_SPECIAL := "sonder"
const KIND_SOUL := "seelen"
const KIND_MODULE := "module"
const KINDS := [KIND_NUMBER, KIND_MATERIAL, KIND_SPECIAL, KIND_SOUL, KIND_MODULE]
const SCENE := "res://assets/models/hardware/pack_goods_%s.glb"

## Grundriß (Bild-hoch, Bild-breit) und Höhe je Sorte; HEIGHT überragt keine Ware.
const FOOT := Vector2(3.6, 5.4)
const HEIGHTS := {KIND_NUMBER: 1.0, KIND_MATERIAL: 1.06, KIND_SPECIAL: 1.06, KIND_SOUL: 0.85, KIND_MODULE: 0.8}
const HEIGHT := 1.06
## Ihre Sorte je Paket-Sorte des Ladens (Modul-Pakete nennen KIND_MODULE selbst).
const KIND_OF_SORT := {CardPack.SORT_NUMBER: KIND_NUMBER, CardPack.SORT_MATERIAL: KIND_MATERIAL,
	CardPack.SORT_SPECIAL: KIND_SPECIAL, CardPack.SORT_SOUL: KIND_SOUL}

## Je Seltenheit (Pack.RARITY_*): das Metall, die Kraft der Lichtkanten, des Hofs und die Breite des
## Lichtspalts. Gewöhnlich bleibt ohne Licht, damit die anderen auffallen.
const METALS := [Color(0.62, 0.65, 0.7), Color(0.08, 0.72, 0.26), Color(0.07, 0.3, 1.0), Color(0.5, 0.1, 1.0),
	Color(0.95, 0.5, 0.12)]
const EDGE_GAINS := [0.0, 0.8, 1.0, 1.05, 1.1]
const HALO_GAINS := [0.0, 0.2, 0.34, 0.5, 0.75]
const SLIT_SCALES := [0.0, 0.95, 0.965, 0.98, 1.0]
const HALO_REACH := 0.75
const EDGE_STEEL := Color(0.5, 0.52, 0.56)
## So weit fährt der Deckel des Modul-Pakets Bild-rechts ab.
const LID_PULL := 2.4

## Netze, deren Druck am eigenen Ursprung hängt: sie dürfen in kein Sammelnetz.
const OWN_SPACE := &"own_space"

const LOOK_LACQUER := 0
const LOOK_METAL := 1
const LOOK_GEM := 2
const LOOK_LIGHT := 3
## Netz -> [Oberfläche, Farbe, Glanz, Sicherheitsdruck].
const SKINS := {
	"Deck": [LOOK_LACQUER, Color(0.04, 0.3, 0.16), 0.7, 0.75],
	"AugenDeck": [LOOK_LIGHT, Color(0.42, 1.0, 0.62), 0.0, 0.0],
	"Leder": [LOOK_LACQUER, Color(0.1, 0.1, 0.12), 0.45, 0.0],
	"SamtRot": [LOOK_LACQUER, Color(0.24, 0.03, 0.11), 0.0, 0.0],
	"SteinRubin": [LOOK_GEM, Color(1.0, 0.07, 0.2), 0.0, 0.0],
	"SteinQuarz": [LOOK_GEM, Color(0.74, 0.88, 1.0), 0.0, 0.0],
	"SteinBernstein": [LOOK_GEM, Color(1.0, 0.56, 0.05), 0.0, 0.0],
	"Rohr": [LOOK_METAL, Color(1.0, 0.38, 0.08), 0.0, 0.0],
	"SternLicht": [LOOK_LIGHT, Color(1.0, 0.86, 0.6), 0.0, 0.0],
	"Fuss": [LOOK_LACQUER, Color(0.06, 0.06, 0.075), 0.3, 0.0],
	"Schild": [LOOK_LACQUER, Color(0.03, 0.03, 0.04), 0.5, 0.0],
	"Tropfen": [LOOK_LIGHT, Color(0.86, 0.93, 1.0), 0.0, 0.0],
	"Platine": [LOOK_LACQUER, Color(0.03, 0.24, 0.29), 0.5, 0.0],
	"Gehaeuse": [LOOK_LACQUER, Color(0.07, 0.07, 0.085), 0.4, 0.0],
	"ChipLicht": [LOOK_LIGHT, Color(0.3, 0.92, 1.0), 0.0, 0.0],
	"Kontakt": [LOOK_METAL, Color(1.0, 0.75, 0.35), 0.0, 0.0],
	"SiegelGrund": [LOOK_LACQUER, Color(0.03, 0.03, 0.04), 0.5, 0.0],
}
## Glas: [Ton samt Dichte, Glanz, Reihenfolge].
const GLASSES := {
	"Schale": [Color(0.7, 0.88, 0.95, 0.02), 0.25, 1],
}
## Die drei Ampullen im Essenz-Paket: Mitte je Ampulle, Teilung, Länge und halbe Maße der Rohre.
## Ihre Flüssigkeit wandert durch den Regenbogen, je Ampulle versetzt: es kann alles darin sein.
const VIAL_PITCH := 1.62
const TUBE_PITCH := 0.44
const TUBE_LEN := 1.9
const TUBE_HALF := Vector2(0.19, 0.2)
const TUBE_Y := 0.48
const SOLID_SHADER := preload("res://assets/shaders/pack_goods.gdshader")
const GLASS_SHADER := preload("res://assets/shaders/pack_goods_glass.gdshader")
const HALO_SHADER := preload("res://assets/shaders/pack_goods_halo.gdshader")

var kind := KIND_NUMBER
var rarity := Pack.RARITY_COMMON
var _skins: Array[ShaderMaterial] = []
var _gain := 1.0
var _halo: ShaderMaterial
var _lid: MeshInstance3D

## Der EINE Eingang: baut die Ware dieser Sorte und Seltenheit.
func setup(goods_kind: String, goods_rarity: int) -> void:
	kind = goods_kind if KINDS.has(goods_kind) else KIND_NUMBER
	rarity = clampi(goods_rarity, Pack.RARITY_COMMON, Pack.RARITY_LEGENDARY)
	for child in get_children():
		child.free()
	_skins.clear()
	_halo = null
	var model := (load(SCENE % kind) as PackedScene).instantiate() as Node3D
	model.name = "Ware"
	# Blender-Breite liegt im glTF auf X, auf dem Tisch ist sie Bild-breit (+Z).
	model.rotation.y = -PI * 0.5
	add_child(model)
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_dress(mesh)
	_lid = model.find_child("Schale", true, false) as MeshInstance3D
	if kind == KIND_SOUL:
		_build_tubes()
	if lit():
		_build_halo(model.find_child("Schein", true, false) as MeshInstance3D)
	set_gain(_gain)

## Trägt diese Seltenheit Licht?
func lit() -> bool:
	return rarity > Pack.RARITY_COMMON

func light_color() -> Color:
	return Pack.rarity_color(rarity)

## Der EINE Schreiber der Helligkeit: 1 = Ruhe.
func set_gain(value: float) -> void:
	_gain = value
	for skin in _skins:
		skin.set_shader_parameter("gain", float(skin.get_meta("gain")) * value)
	if _halo != null:
		_halo.set_shader_parameter("strength", minf(HALO_GAINS[rarity] * value, 1.0))

func gain() -> float:
	return _gain

## Der Deckel des Modul-Pakets: 0 = zu, 1 = abgefahren und fort.
func set_lid(share: float) -> void:
	if _lid == null:
		return
	_lid.position = Vector3(LID_PULL * share, 0.5 * share, 0.0)
	_lid.scale = Vector3.ONE * maxf(1.0 - share * share, 0.001)
	_lid.visible = share < 0.999

func _dress(mesh: MeshInstance3D) -> void:
	var part := String(mesh.name)
	if GLASSES.has(part):
		var spec: Array = GLASSES[part]
		var glass := _skin(GLASS_SHADER)
		glass.set_shader_parameter("tint", spec[0])
		glass.set_shader_parameter("shine", spec[1])
		glass.render_priority = spec[2]
		mesh.material_override = glass
		return
	match part:
		"Beschlag":
			mesh.material_override = _solid(LOOK_METAL, METALS[rarity])
		"Lichtkante":
			mesh.material_override = _solid(LOOK_LIGHT, light_color(), EDGE_GAINS[rarity]) if lit() \
				else _solid(LOOK_METAL, EDGE_STEEL)
		"Siegel":
			mesh.material_override = _solid(LOOK_LIGHT, Color(1.0, 0.95, 0.78)) \
				if rarity == Pack.RARITY_LEGENDARY else _solid(LOOK_METAL, METALS[rarity])
		"Schein":
			mesh.visible = lit()
			mesh.material_override = _solid(LOOK_LIGHT, light_color(), EDGE_GAINS[rarity])
			# Der Spalt wird mit der Seltenheit breiter: um die eigene Mitte skaliert.
			var middle := mesh.get_aabb().get_center()
			var share := maxf(SLIT_SCALES[rarity], 0.9)
			mesh.scale = Vector3(share, 1.0, share)
			mesh.position += Vector3(middle.x, 0.0, middle.z) * (1.0 - share)
		_:
			var spec: Array = SKINS.get(part, SKINS["Leder"])
			mesh.material_override = _solid(spec[0], spec[1], 1.0, spec[2], spec[3])
			if float(spec[3]) > 0.0:
				mesh.set_meta(OWN_SPACE, true)

## Neun strömende Rohre, je Ampulle EINE Haut; sie lesen ihren eigenen Raum (OWN_SPACE).
func _build_tubes() -> void:
	var holder := Node3D.new()
	holder.name = "Rohre"
	add_child(holder)
	for i in 3:
		var skin := _skin(EssenceVial.TUBE)
		EssenceVial.write_tube(skin, Color.WHITE, rarity)
		skin.set_shader_parameter("rainbow", true)
		skin.set_shader_parameter("hue", float(i) / 3.0)
		skin.set_shader_parameter("seed", float(i) * 5.3)
		for k in 3:
			EssenceVial.tube(holder, "Rohr%d" % (i * 3 + k), TUBE_LEN, TUBE_HALF,
				Vector3(0.0, TUBE_Y, float(i - 1) * VIAL_PITCH + float(k - 1) * TUBE_PITCH), EssenceVial.ALONG_X,
				skin).set_meta(OWN_SPACE, true)

func _solid(look: int, color: Color, gain := 1.0, gloss := 0.5, guilloche := 0.0) -> ShaderMaterial:
	var skin := _skin(SOLID_SHADER, gain)
	skin.set_shader_parameter("look", look)
	skin.set_shader_parameter("base", color)
	skin.set_shader_parameter("gloss", gloss)
	skin.set_shader_parameter("guilloche", guilloche)
	return skin

func _skin(shader: Shader, gain := 1.0) -> ShaderMaterial:
	var skin := ShaderMaterial.new()
	skin.shader = shader
	skin.set_meta("gain", gain)
	_skins.append(skin)
	return skin

## Der Hof liegt dicht über dem Grund, rings um den Lichtspalt der Ware.
func _build_halo(slit: MeshInstance3D) -> void:
	if slit == null:
		return
	var box := slit.get_aabb()
	var foot := Vector2(box.size.z, box.size.x)
	var plane := PlaneMesh.new()
	plane.size = foot + Vector2.ONE * HALO_REACH * 2.0
	var halo := MeshInstance3D.new()
	halo.name = "Hof"
	halo.mesh = plane
	halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var skin := ShaderMaterial.new()
	skin.shader = HALO_SHADER
	_halo = skin
	skin.set_shader_parameter("color", light_color())
	skin.set_shader_parameter("foot", foot)
	skin.set_shader_parameter("reach", HALO_REACH)
	halo.material_override = skin
	halo.position = Vector3(0.0, 0.012, box.get_center().x)
	add_child(halo)
