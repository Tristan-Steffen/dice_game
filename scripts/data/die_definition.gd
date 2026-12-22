class_name DieDefinition
extends Resource
## Datensatz eines Würfels: Augenzahl je physischer Seite (Index = Seite,
## siehe DiceController.AXIS_FACE_INDEX) plus Stil und Materialien.
## Resources werden per Referenz geteilt - wer einen Würfel übernimmt, MUSS
## instantiate() aufrufen, sonst mutiert ein Upgrade jeden geteilten Würfel.

@export var faces: Array[int] = [1, 2, 3, 4, 5, 6]
## Seiten-Material je physischer Seite (DieMaterial-id, "" = keins), parallel zu faces.
@export var materials: Array[String] = ["", "", "", "", "", ""]
## Essenz des GANZEN Würfels ("" = keine). Geschrieben über set_essence (Essenz-Karte).
@export var essence_id: String = ""
## Stufe des Materials DIESER Seite (0 = keins, 1 bis DieMaterial.MAX_LEVEL).
## Ein neues Material bringt seine eigene Stufe mit, die alte ist verloren.
@export var levels: Array[int] = [0, 0, 0, 0, 0, 0]
## Treffer je Seite aus ENTLADUNGEN (Nachglühen liest sie); genaue Prägungen zählen nie.
@export var discharge_hits: Array[int] = [0, 0, 0, 0, 0, 0]
@export var style_id: String = "normal"
@export var display_name: String = "Normal"

## Übernimmt den Inhalt von other, OHNE die Instanz zu tauschen: Rundendeck und
## Trays halten dieselbe Referenz wie der Pool und zeigen den neuen Würfel damit
## sofort (ein Tausch ließe sie auf dem alten sitzen).
func become(other: DieDefinition) -> void:
	if other == null:
		return
	faces = other.faces.duplicate()
	materials = other.materials.duplicate()
	levels = other.levels.duplicate()
	discharge_hits = other.discharge_hits.duplicate()
	essence_id = other.essence_id
	style_id = other.style_id
	display_name = other.display_name

## Unabhängige Kopie, sicher zum Verändern.
func instantiate() -> DieDefinition:
	var copy: DieDefinition = duplicate()
	copy.faces = faces.duplicate()
	copy.materials = materials.duplicate()
	copy.levels = levels.duplicate()
	copy.discharge_hits = discharge_hits.duplicate()
	return copy

## Belegt eine Seite mit einem Material in dieser Stufe. EINZIGER Schreibweg.
func set_face_material(face: int, material_id: String, level := 1) -> void:
	if face < 0 or face >= materials.size():
		return
	materials[face] = material_id
	if face < levels.size():
		levels[face] = 0 if material_id == "" else clampi(level, 1, DieMaterial.MAX_LEVEL)

## Der EINE Schreibweg der Essenz (Essenz-Karte); liefert die alte ("" = keine). Die alte ist verloren.
func set_essence(new_id: String) -> String:
	var old := essence_id
	essence_id = new_id
	return old

## Stufe des Materials auf dieser Seite (0 = keins/außerhalb).
func material_level(face: int) -> int:
	if face < 0 or face >= levels.size():
		return 0
	return levels[face]

## Hebt das Material dieser Seite um eine Stufe; false ohne Material oder schon auf MAX_LEVEL.
func raise(face: int) -> bool:
	if face < 0 or face >= levels.size() or face >= materials.size():
		return false
	if materials[face] == "" or levels[face] >= DieMaterial.MAX_LEVEL:
		return false
	levels[face] = maxi(1, levels[face]) + 1
	return true

## Gegenseite eines Seitenindex (Kalibrierung: DiceController.AXIS_FACE_INDEX
## legt die Paare (0,5), (1,4), (2,3) fest).
static func opposite_face(face: int) -> int:
	return 5 - face

## Die 4 Nachbarseiten - alle außer der Seite selbst und ihrer Gegenseite.
static func adjacent_faces(face: int) -> Array[int]:
	var result: Array[int] = []
	for i in 6:
		if i != face and i != opposite_face(face):
			result.append(i)
	return result

static func standard() -> DieDefinition:
	return DieDefinition.new()

## Würfel, dessen 6 Seiten alle denselben Wert zeigen.
static func fixed(value: int, name: String) -> DieDefinition:
	var def := DieDefinition.new()
	def.faces = [value, value, value, value, value, value]
	def.style_id = "fixed_%d" % value
	def.display_name = name
	return def
