class_name DiceTrayView
extends Node3D
## Der VORRAT: jeder Slot ist ein Sitz in der Fassung des Ladestreifens. Slot-Reihenfolge
## liest wie ein Buch: 0 = oben links, dann zeilenweise. Der Inhalt wird bei jeder
## Änderung komplett neu gesetzt (siehe fill). Führt die Hebebühne draußen einen
## Platz (slot_riding), schweigt der Sitz-Takt.

@export var rows: int = 5
@export var columns: int = 6
const SPACING := Vector2(2.94, 2.94)
## In BLÖCKEN (der Vorrat, Spieler-Wahl „A · Kassette“ 2026-12-07): die sechs Würfel einer Reihe
## rücken auf BLOCK_PITCH zusammen und um BLOCK_SHIFT nach Bild-rechts, links bleibt das
## Nummernschild frei. Der Grundriß (field_offset) bleibt das SPACING-Raster.
const BLOCK_PITCH := 2.4
const BLOCK_SHIFT := 1.54
const DIE_SCALE := 0.96  # gemeinsame Würfelgröße (Tray + Grube)
## Schwebehöhe der Würfel-MITTE über der Tischfläche für schwebende Würfel
## - hoch genug, dass der Emitter darunter sichtbar bleibt.
const FLOAT_HEIGHT := 2.22
## 90° aus der Draufsicht: die Ziffer der Oben-Seite steht für den Spieler
## aufrecht. Die EINE Quelle - Bau und die liegende Pit-Ablage.
const YAW_REST := -PI / 2.0

## Der Vorrat SITZT in der Fassung des PoolFeederSled: kein Wippen, kein Emitter-Körper,
## keine Lichtlache; die Würfelmitte ruht auf seat_floor plus halber Kante.
## Höhe der Sitzfläche über der Tray-Fläche (das Bett der Fassung).
@export var seat_floor := 0.0
## Die Würfel stehen in Blöcken (siehe BLOCK_PITCH).
@export var blocked := false
## Der Versatz der Blöcke längs der Reihe (das Schild wechselt die Seite, die Sitze gleiten).
var block_shift := 0.0

## Die Farbe der Sitze (Zustand DA des Ladestreifens).
@export var tray_color: Color = Color(0.15, 0.35, 0.75)

@onready var tray_mesh_root: Node3D = $TrayMesh
@onready var slots_container: Node3D = $Slots

## Unsichtbarer Klickbereich (Layer 4) für den Kamera-Zoom auf dieses Tray.
@onready var click_zone: StaticBody3D = $ClickZone

## Kollisions-Layer der Slot-Bodies - macht einzelne Tray-Würfel anklickbar.
const SLOT_PICK_LAYER := 16

var slot_roots: Array[Node3D] = []
var slot_bodies: Array[RigidBody3D] = []
var slot_face_displays: Array[DieFaceDisplay] = []
var slot_defs: Array[DieDefinition] = []

## Ungebaute Stasis-Station je Slot: unsichtbar, aber Ort für Welle und Spiegelung.
var slot_emitters: Array[StasisEmitter] = []
## Ruhe-Höhe je Slot.
var slot_base_y: Array[float] = []
## Ein gehaltener HUB je Platz über der Schwebe (der angeheftete Würfel); scene_root schreibt ihn.
var slot_lift: Array[float] = []
## Ein Versatz längs der Reihen (lokal x), mit dem ein Sitz seiner Schale folgt.
var slot_slide: Array[float] = []
## Führt die Hebebühne diesen Platz gerade? Dann schweigt der Sitz-Takt: zwei
## Schreiber auf derselben Höhe zappelten gegeneinander.
var slot_riding: Array[bool] = []

func _ready() -> void:
	tray_mesh_root.visible = false  # die Stasis-Vitrine ersetzt das Plastik-Tray
	_build_slots()

## Der Sitz-Takt: jeder sichtbare Würfel steht auf Sitz, Hub und Versatz seines Platzes.
func _process(_delta: float) -> void:
	for i in slot_roots.size():
		if not slot_roots[i].visible or slot_riding[i]:
			continue
		var seat := slot_offset(i)
		slot_roots[i].position = Vector3(seat.x + slot_slide[i], slot_base_y[i] + slot_lift[i], seat.z)

## Die EINE Quelle der Ruhehöhe der Würfelmitte über der Tray-Fläche: auf dem Bett.
## Jede Rechnung am Vorrat fragt hier, nie die Konstante.
func rest_height() -> float:
	return seat_floor + DIE_SCALE * DieBuilder.HALF_EXTENT

## Der Sitz eines Platzes im Raster (tray-lokal, y = Tischfläche). Die EINE
## Rasterrechnung: Aufbau und Fahrplan lesen sie, statt sie nachzurechnen.
func slot_offset(index: int) -> Vector3:
	if not blocked:
		return field_offset(index)
	return Vector3(field_offset(index).x, 0.0, block_column_z(index % columns, columns) + block_shift)

## Der Platz im GRUNDRISS-Raster: an ihm messen Loch und Werkstatt, nie an den Würfeln.
func field_offset(index: int) -> Vector3:
	var line := index / columns
	var pos_in_line := index % columns
	return Vector3(((rows - 1) / 2.0 - line) * SPACING.x, 0.0,
		(pos_in_line - (columns - 1) / 2.0) * SPACING.y)

## Die z-Mitte der Spalte c in Blöcken (tray-lokal).
static func block_column_z(c: int, column_count: int) -> float:
	return BLOCK_SHIFT + (float(c) - float(column_count - 1) * 0.5) * BLOCK_PITCH

## Und seine HEIMAT in der Welt - gerechnet, nie am Körper gemessen: wer gerade
## fährt, steht woanders. floating = die Ruhehöhe der Würfelmitte statt der Fläche.
func slot_home_position(index: int, floating := false) -> Vector3:
	var at := global_position + slot_offset(index)
	if floating:
		at.y += rest_height()
	return at

## Baut die dekorativen Würfel-Slots (eingefroren, ohne Physik-Overhead) samt
## ihren Emitter-Pucks.
func _build_slots() -> void:
	slot_roots.clear()
	slot_bodies.clear()
	slot_face_displays.clear()
	slot_defs.clear()
	slot_emitters.clear()
	slot_base_y.clear()
	slot_lift.clear()
	slot_slide.clear()
	slot_riding.clear()
	var rest_y := rest_height()
	for i in rows * columns:
		var seat := slot_offset(i)
		var x := seat.x
		var z := seat.z

		var emitter := StasisEmitter.new()
		emitter.name = "Emitter%d" % i
		slots_container.add_child(emitter)
		emitter.position = Vector3(x, 0.0, z)
		emitter.visible = false

		var die := DieBuilder.build()
		slots_container.add_child(die)
		die.position = Vector3(x, rest_y, z)
		die.rotation.y = YAW_REST
		die.scale = Vector3.ONE * DIE_SCALE
		die.visible = false

		var body: RigidBody3D = die.get_node("RigidBody3D")
		body.freeze = true
		body.collision_layer = SLOT_PICK_LAYER
		body.collision_mask = 0

		slot_roots.append(die)
		slot_bodies.append(body)
		var faces: DieFaceDisplay = die.get_node("RigidBody3D/Faces")
		faces.set_pool_enabled(false)  # die Lache fiele durch die Lamelle
		slot_face_displays.append(faces)
		slot_defs.append(DieDefinition.standard())
		slot_emitters.append(emitter)
		slot_base_y.append(rest_y)
		slot_lift.append(0.0)
		slot_slide.append(0.0)
		slot_riding.append(false)

## Erweitert das Raster um Spalten, bis mindestens capacity Slots existieren
## (Ausziehtisch). Den sichtbaren Inhalt setzt der nächste fill()-Aufruf.
func ensure_capacity(capacity: int) -> void:
	if rows * columns >= capacity:
		return
	columns = int(ceil(float(capacity) / rows))
	for child in slots_container.get_children():
		child.queue_free()
	_veil_share = 0.0
	_build_slots()

## Zeigt ein Tray den Körper dieses Würfels, oder steht der gerade WOANDERS? Die
## eine Quelle der Lücken-Regel (scene_root fragt sie für beide Trays). Ein
## Pool-Würfel LIEGT im Pool, bis er auf die PRÄGEBANK fliegt - erst dort
## (on_bench) bleibt sein Sitz leer.
static func seat_shows(def: DieDefinition, on_bench: bool = false) -> bool:
	return def != null and not on_bench

## Setzt den Inhalt komplett neu: Platz i zeigt defs[i], der Rest bleibt leer.
## Ein null-Eintrag ist eine LÜCKE - der Platz bleibt leer, die Reihe rückt nicht
## auf: jeder Würfel hat seinen Platz, auch wenn sein Körper gerade anderswo steht.
func fill(defs: Array[DieDefinition]) -> void:
	for i in slot_roots.size():
		var def: DieDefinition = defs[i] if i < defs.size() else null
		slot_defs[i] = def
		if def == null:
			_set_slot_shown(i, false)
			continue
		_set_slot_shown(i, true)
		slot_face_displays[i].apply_definition(def)
		slot_face_displays[i].set_tint(_style_tint(def))

## Alle Anzeigen des Trays STUMM schalten: ihre Auflagen (Essenz-
## Funken, Lichtlache) bleiben fort, Körper und Ziffern nicht. Idempotent - die
## Anzeige selbst prüft den Wechsel.
func set_effects_muted(muted: bool) -> void:
	for display in slot_face_displays:
		if display != null and is_instance_valid(display):
			display.effects_muted = muted

## So dunkel wird der Vorrat unter vollem Schleier.
const VEIL := 0.62
var _veil: StandardMaterial3D
var _veil_share := 0.0

## Läßt alle Würfel des Trays zurücktreten (0 = gar nicht, 1 = ganz); nur ein Wechsel schreibt.
func set_veil(share: float) -> void:
	share = clampf(share, 0.0, 1.0)
	if is_equal_approx(share, _veil_share):
		return
	var switched := (share > 0.0) != (_veil_share > 0.0)
	_veil_share = share
	if _veil == null:
		_veil = DieFaceDisplay.veil()
	_veil.albedo_color.a = VEIL * share
	if not switched:
		return
	for i in slot_bodies.size():
		if slot_face_displays[i].dimmed():
			continue  # sein eigener Schleier ist dunkler
		for part: Node in slot_bodies[i].find_children("*", "MeshInstance3D", true, false):
			if part != slot_face_displays[i].glow_pool:
				(part as MeshInstance3D).material_overlay = _veil if share > 0.0 else null

func veil_share() -> float:
	return _veil_share

## Diese Reihen stehen dunkel (hergegebene Blöcke); idempotent, je Bild gerufen.
func set_dark_rows(dark: Array[int]) -> void:
	for i in slot_face_displays.size():
		slot_face_displays[i].set_dimmed(dark.has(i / columns))

## Leert das Tray (z.B. zu Rundenbeginn).
func clear() -> void:
	for i in slot_roots.size():
		_set_slot_shown(i, false)

## Blendet nur den WÜRFEL ein/aus - die Emitter-Station bleibt dauerhaft
## sichtbar; die Säule wechselt zwischen Leerlauf-Stummel und voller Trage-Höhe
## (engaged, siehe stasis_beam.gdshader).
func _set_slot_shown(index: int, shown: bool) -> void:
	slot_roots[index].visible = shown

## Der gehaltene Hub eines Platzes (0 = keiner) - der Schwebe-Takt trägt ihn mit.
func set_slot_lift(index: int, lift: float) -> void:
	if index >= 0 and index < slot_lift.size():
		slot_lift[index] = lift

func set_slot_slide(index: int, slide: float) -> void:
	if index >= 0 and index < slot_slide.size():
		slot_slide[index] = slide

## Setzt einen sitzenden Platz sofort auf Hub und Versatz (sonst folgte er ein Bild später).
func seat_now(index: int) -> void:
	if index >= 0 and index < slot_roots.size() and not slot_riding[index]:
		slot_roots[index].position = Vector3(slot_offset(index).x + slot_slide[index],
			slot_base_y[index] + slot_lift[index], slot_offset(index).z)

## Solange die Hebebühne einen Platz führt, hält der Schwebe-Takt still.
func set_slot_riding(index: int, riding: bool) -> void:
	if index >= 0 and index < slot_riding.size():
		slot_riding[index] = riding

## Der PUCK eines Platzes als Körper - er fährt als Cargo mit (Puck UND Würfel).
func slot_emitter(index: int) -> StasisEmitter:
	return slot_emitters[index]

## Lage, die face nach oben bringt und ihre Ziffer aufrecht stehen lässt: die
## Seiten-Achse dreht auf Welt-Oben, die Ziffern-Oben-Richtung auf lokal -Z -
## dieselbe Kalibrierung, aus der die Ruhelage (Gieren um -90°) entstanden ist.
## Die LIEGENDE Ablage im Pit trägt damit die gemerkte Seite oben.
static func face_up_pose(face: int) -> Quaternion:
	if face < 0 or face > 5:
		return Quaternion.IDENTITY
	for axis: String in DiceController.AXIS_FACE_INDEX:
		if DiceController.AXIS_FACE_INDEX[axis] != face:
			continue
		var normal: Vector3 = DiceController.AXIS_DIRECTIONS[axis]
		var text_up: Vector3 = DiceController.FACE_TEXT_UP[axis]
		var from := Basis(normal, text_up, normal.cross(text_up))
		var to := Basis(Vector3.UP, Vector3.FORWARD, Vector3.LEFT)
		return Quaternion(to * from.transposed()).normalized()
	return Quaternion.IDENTITY

func _style_tint(def: DieDefinition) -> Color:
	return DiceController.KIND_TINTS.get(def.style_id, Color.WHITE)

## Zeichnet die Augenzahlen aller sichtbaren Slots neu aus slot_defs (nach
## einer Ätzung - slot_defs hält dieselben Instanzen wie der Pool).
func refresh_faces() -> void:
	for i in slot_roots.size():
		if slot_roots[i].visible:
			slot_face_displays[i].apply_definition(slot_defs[i])
			slot_face_displays[i].set_tint(_style_tint(slot_defs[i]))

## Weltposition eines Slots - auch für leere/unsichtbare (Animations-Ziele).
func slot_global_position(index: int) -> Vector3:
	return slot_roots[index].global_position

## Blendet genau den Würfel eines Slots aus/ein (Drag-Ghost), ohne den Inhalt
## zu ändern; die Station bleibt sichtbar. fill() stellt den Würfel wieder her.
func set_slot_visible(index: int, is_visible: bool) -> void:
	_set_slot_shown(index, is_visible)

## Slot-Index zum per Raycast getroffenen Body, oder -1. Auch leere Slots
## behalten ihre Kollisionsform - darum zusätzlich Sichtbarkeit prüfen.
func find_slot_index(collider: Object) -> int:
	var i := slot_bodies.find(collider)
	if i == -1 or not slot_roots[i].visible:
		return -1
	return i
