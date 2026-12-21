extends SceneTree
## Sichtprobe zu docs/plan_material_stufen.md: das ECHTE Aussehen der Stufen auf echten Würfeln
## (DieDefinition + DieFaceDisplay, nichts überschrieben). Zeilen Rubin, Bernstein, Gold, Knochen,
## Glas, Kupfer, Quarz; Spalten Stufe 1 bis 3.
##   Godot --fixed-fps 20 --path . --resolution 640x360 --position 4000,2400 --quit-after 400 \
##     --script tools/godot_material_levels_probe.gd
## Schreibt terrassen_echt.png (nah), terrassen_echt_fern.png (etwa Grubengröße) und
## frames_echt/f_NN.png (2 s Schleife). Bilder: E:/Generated Images/Fumble/material_stufen_2026-12-21/

const OUT := "E:/Generated Images/Fumble/material_stufen_2026-12-21/"
const CELL := 240
const CELL_FAR := 56
const SPACING := 4.4
const FACES := [7, 59, 193, 24, 3, 86]
const FRAMES := 40
const WARMUP := 150

var game: Node
var near: SubViewport
var far: SubViewport
var tick := 0
var shot := 0

func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(OUT + "frames_echt")
	game = (load("res://scenes/scene_root.tscn") as PackedScene).instantiate()
	root.add_child(game)
	current_scene = game

## Ein orthogonales Raster in der Bildebene der Kamera: jeder Würfel sieht gleich aus.
func _view(cell: int, center: Vector3) -> SubViewport:
	var view := SubViewport.new()
	view.size = Vector2i(cell * 3, cell * DieMaterial.LOOKS.size())
	view.world_3d = root.world_3d
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = SPACING * DieMaterial.LOOKS.size()
	view.add_child(cam)
	cam.global_position = center + Vector3(4.2, 5.0, 5.4).normalized() * 30.0
	cam.look_at(center, Vector3.UP)
	cam.current = true
	return view

func _setup() -> void:
	var center := Vector3(0, 80, 0)
	near = _view(CELL, center)
	far = _view(CELL_FAR, center)
	var cam := near.get_camera_3d()
	var right := cam.global_transform.basis.x
	var up := cam.global_transform.basis.y
	var rows := DieMaterial.LOOKS.size()
	for row in rows:
		for col in DieMaterial.MAX_LEVEL:
			var die := DieBuilder.build()
			game.add_child(die)
			die.global_position = center + right * (col - 1.0) * SPACING \
				+ up * ((rows - 1) * 0.5 - row) * SPACING
			(die.get_node("RigidBody3D") as RigidBody3D).freeze = true
			var def := DieDefinition.standard()
			for face in 6:
				def.faces[face] = FACES[face]
				def.set_face_material(face, DieMaterial.LOOKS[row], col + 1)
			var display := die.get_node("RigidBody3D/Faces") as DieFaceDisplay
			display.set_pool_enabled(false)
			display.apply_definition(def)

func _process(_delta: float) -> bool:
	tick += 1
	if tick < WARMUP:
		return false
	if near == null:
		_setup()
		return false
	if tick < WARMUP + 20:
		return false
	var image := near.get_texture().get_image()
	image.convert(Image.FORMAT_RGB8)
	if shot == 0:
		image.save_png(OUT + "terrassen_echt.png")
		var small := far.get_texture().get_image()
		small.convert(Image.FORMAT_RGB8)
		small.save_png(OUT + "terrassen_echt_fern.png")
	image.save_png(OUT + "frames_echt/f_%02d.png" % shot)
	shot += 1
	return shot >= FRAMES
