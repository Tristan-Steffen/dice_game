class_name ExpansionFieldBody
extends Node3D
## Das FELD der Expansions rechts neben der Grube: drei Waben im Zickzack, neben jeder Name und fünf
## Zähler (je steckender Patch einer). Ursprung = Mitte des Felds auf dem Tisch (FIELD_SIZE: x Bild-hoch, z Bild-breit).
## Zustand: Array von drei Platz-Zuständen (ExpansionBody).

const FIELD_SIZE := Vector2(15.2, 10.35)
const PLACES := 3
## Waben und Namen im Zickzack (lokal; x = Bild-oben, z = Bild-rechts), gemessen am gebilligten Entwurf.
const PLACE_AT := [Vector3(5.1, 0.0, -2.5), Vector3(0.35, 0.0, 2.5), Vector3(-4.4, 0.0, -2.5)]
const LABEL_AT := [Vector3(4.8, 0.0, 2.75), Vector3(0.05, 0.0, -2.75), Vector3(-4.7, 0.0, 2.75)]
const NAME_HEIGHT := 0.66
const NAME_LIFT := 0.32
const COUNTER_DROP := -0.48
const COUNTER_INRADIUS := 0.13
const COUNTER_STEP := 0.42
const LABEL_HALF := Vector2(0.85, 1.7)
const INK := Color(0.73, 0.75, 0.8)
const INK_DIM := Color(0.34, 0.36, 0.42)
const SIGNAL := Color("#6cff00")
const COUNTER_OFF := Color(0.075, 0.08, 0.095)
const NAMES := {"rollback": "ROLLBACK", "backup": "BACKUP", "bootloader": "BOOTLOADER", "overflow": "OVERFLOW",
	"prognose": "PROGNOSE", "shader": "SHADER", "hot_swap": "HOT-SWAP", "runtime": "RUNTIME", "recursion": "REKURSION"}

var places: Array[ExpansionBody] = []
var _names: Array[Label3D] = []
var _counters: Array[MeshInstance3D] = []
var _counted: Array[int] = [-1, -1, -1]
var _counter_mat: ShaderMaterial

func _init() -> void:
	_counter_mat = ShaderMaterial.new()
	_counter_mat.shader = ExpansionBody.SHADER
	for i in PLACES:
		var body := ExpansionBody.new()
		body.name = "Wabe%d" % i
		body.position = PLACE_AT[i]
		add_child(body)
		places.append(body)
		var at: Vector3 = LABEL_AT[i]
		var name_label := StationParts.label(self, "Name%d" % i, "", at + Vector3(NAME_LIFT, LiftShaftView.FLOOR_CLEAR, 0.0),
			NAME_HEIGHT, INK)
		name_label.font_size = 96
		name_label.pixel_size = NAME_HEIGHT / 96.0
		_names.append(name_label)
		var counter := MeshInstance3D.new()
		counter.name = "Zaehler%d" % i
		counter.material_override = _counter_mat
		counter.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(counter)
		_counters.append(counter)
	seat([], true)

## Quellen der Kachel-Zeichen (Patch-id -> Linienzüge) und Seltenheits-Farben (Rarität -> Color).
func set_sources(glyphs: Callable, colors := Callable()) -> void:
	for body in places:
		body.glyph_source = glyphs
		body.color_source = colors

## Der EINE Schreiber für alle drei Plätze.
func seat(state: Array, hard := false) -> void:
	for i in PLACES:
		var one: Dictionary = state[i] if i < state.size() and state[i] is Dictionary else {}
		places[i].seat(one, hard)
		_write_label(i)

func riding() -> bool:
	for body in places:
		if body.riding():
			return true
	return false

func pose() -> Array:
	var out := []
	for i in PLACES:
		out.append(places[i].pose())
	return out

func settle_hard() -> void:
	for body in places:
		body.settle_hard()

## Blitz der Maschine (patch_slot -1) oder eines Patch-Zeichens. Rückgabe = Dauer.
func flash(expansion_id: String, patch_slot := -1) -> float:
	for body in places:
		if body.state().id == expansion_id and expansion_id != "":
			return body.flash(patch_slot)
	return 0.0

## Der Deckel eines Platzes fährt auf, ohne den Zustand zu ändern (Landung der gewählten Expansion).
func open_lid(place: int) -> float:
	return places[place].open_lid() if place >= 0 and place < PLACES else 0.0

## {place, slot}: slot -1 = Maschine, Deckel oder Name, 0..4 = Kachel bzw. Bett; vorbei = {}.
func hit(world_point: Vector3) -> Dictionary:
	var p := to_local(world_point)
	for i in PLACES:
		var slot := places[i].pick(p - (PLACE_AT[i] as Vector3))
		if slot >= -1:
			return {"place": i, "slot": slot}
	for i in PLACES:
		var d: Vector3 = p - (LABEL_AT[i] as Vector3)
		if absf(d.x) <= LABEL_HALF.x and absf(d.z) <= LABEL_HALF.y:
			return {"place": i, "slot": -1}
	return {}

## Weltpunkt über einer Kachel (Oberseite) oder über der Maschine (slot -1).
func slot_world(place: int, slot: int) -> Vector3:
	return to_global((PLACE_AT[place] as Vector3) + places[place].slot_local(slot))

func place_world(place: int) -> Vector3:
	return to_global(PLACE_AT[place])

func draw_calls() -> int:
	var n := 0
	for i in PLACES:
		n += places[i].draw_calls() + 2
	return n

func name_label(place: int) -> Label3D:
	return _names[place]

func lit_counters(place: int) -> int:
	return _counted[place]

func _write_label(i: int) -> void:
	var st := places[i].state()
	var open: bool = st.id != ""
	var label := _names[i]
	label.text = NAMES.get(st.id, str(st.id).to_upper()) if open else "BOSS %d" % (i + 1)
	label.modulate = INK if open else INK_DIM
	var n := 0
	for s in st.slots:
		if not (s as Dictionary).is_empty():
			n += 1
	if not open:
		n = 0
	if n == _counted[i] and _counters[i].mesh != null:
		return
	_counted[i] = n
	var b := PatchTileBody.Build.new()
	var at: Vector3 = LABEL_AT[i]
	for k in ExpansionBody.SLOTS:
		var c := at + Vector3(COUNTER_DROP, LiftShaftView.FLOOR_CLEAR, (k - 2) * COUNTER_STEP)
		if k < n:
			b.prism(COUNTER_INRADIUS, COUNTER_INRADIUS, 0.0, 0.03, SIGNAL * 0.85, 0.95, true, c)
		else:
			b.prism(COUNTER_INRADIUS, COUNTER_INRADIUS, 0.0, 0.03, COUNTER_OFF, 0.27, true, c)
	_counters[i].mesh = b.commit()
