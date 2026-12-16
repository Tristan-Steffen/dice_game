class_name FloatingDie
extends RefCounted
## Baut den gezeigten Würfel ohne Physik.

## Freier, nicht-kollidierender Würfel in Tray-Größe und Tray-Ausrichtung - die
## Grundform jedes Würfels, der außerhalb von Grube und Tray gezeigt wird.
static func build_ghost(def: DieDefinition) -> Node3D:
	var ghost := DieBuilder.build()
	# 90° aus der Draufsicht wie im Tray: die Ziffer der Oben-Seite steht aufrecht.
	ghost.rotation.y = -PI / 2.0
	ghost.scale = Vector3.ONE * DiceTrayView.DIE_SCALE
	var body: RigidBody3D = ghost.get_node("RigidBody3D")
	body.freeze = true
	body.collision_layer = 0
	body.collision_mask = 0
	var display: DieFaceDisplay = ghost.get_node("RigidBody3D/Faces")
	display.apply_definition(def)
	display.set_tint(DiceController.KIND_TINTS.get(def.style_id, Color.WHITE))
	return ghost
