class_name ExpansionFieldBody
extends Node3D
## Die EXPANSIONS links und rechts des Wertungs-Bildschirms: je Platz eine Wabe, außen daneben Name und fünf
## Zähler (je steckender Patch einer). Lagen lokal (x = Bild-oben, z = Bild-rechts), gestellt über arrange.
## Zustand: Array von PLACES Platz-Zuständen (ExpansionBody).

const PLACES := ExpansionRig.MAX_OWNED
## Fuge zwischen Bildschirm (samt Blende) und Wabe sowie zwischen Wabe und Schild (Welt).
const FLANK_GAP := 1.4
const LABEL_GAP := 0.3
## Die Wabe steht so weit über der Mitte des Bildschirms: unten beginnen Kombinations-Reihen und Wett-Fassungen.
const FLANK_LIFT := 0.3
## Name und Zähler lesen von der Grube aus (ab etwa 10 Bildschirm-px).
const NAME_HEIGHT := 1.25
const NAME_LIFT := 0.55
const COUNTER_DROP := -0.8
const COUNTER_INRADIUS := 0.22
const COUNTER_STEP := 0.68
const LABEL_HALF := Vector2(1.45, 3.8)
const INK := Color(0.73, 0.75, 0.8)
const INK_DIM := Color(0.3, 0.32, 0.37)
const SIGNAL := Color("#6cff00")
const COUNTER_OFF := Color(0.075, 0.08, 0.095)
const NAMES := {"rollback": "ROLLBACK", "backup": "BACKUP", "bootloader": "BOOTLOADER", "overflow": "OVERFLOW",
	"prognose": "PROGNOSE", "shader": "SHADER", "hot_swap": "HOT-SWAP", "runtime": "RUNTIME", "recursion": "REKURSION"}

var places: Array[ExpansionBody] = []
var _place_at: Array[Vector3] = []
var _label_at: Array[Vector3] = []
## Innere Kante des Schilds (lokales z, an der Wabe).
var _label_in: Array[float] = []
var _names: Array[Label3D] = []
var _counters: Array[MeshInstance3D] = []
var _counted: Array[int] = []
var _counter_mat: ShaderMaterial

## Hülle der vollen Wabe um die Sockelmitte (x = Bild-oben, y = Bild-rechts), samt Deckel.
static func wabe_bounds() -> Rect2:
	var r := Rect2()
	for k in 6:
		var c := PatchTileBody.Build.hex_corner(ExpansionBody.LID_INRADIUS, k)
		r = Rect2(Vector2(c.x, c.z), Vector2.ZERO) if k == 0 else r.expand(Vector2(c.x, c.z))
	for s in ExpansionBody.SLOTS:
		for k in 6:
			var c := ExpansionBody.slot_center(s) + PatchTileBody.Build.hex_corner(PatchTileBody.INRADIUS, k)
			r = r.expand(Vector2(c.x, c.z))
	return r

## Sockelmitten links und rechts eines Bildschirms (Welt-z lo..hi, senkrechte Mitte mid_x):
## die Wabe steht mittig zu ihm, eine Fuge daneben.
static func flank(lo_z: float, hi_z: float, mid_x: float) -> Array[Vector3]:
	var b := wabe_bounds()
	var x := mid_x + FLANK_LIFT - b.get_center().x
	return [Vector3(x, 0.0, lo_z - FLANK_GAP - b.end.y), Vector3(x, 0.0, hi_z + FLANK_GAP - b.position.y)]

## Wieviel Welt ein Platz samt Schild nach außen braucht (ab der Kante des Bildschirms).
static func flank_reach() -> float:
	var b := wabe_bounds()
	return FLANK_GAP + b.size.y + LABEL_GAP + LABEL_HALF.y * 2.0

func _init() -> void:
	_counter_mat = ShaderMaterial.new()
	_counter_mat.shader = ExpansionBody.SHADER
	for i in PLACES:
		var body := ExpansionBody.new()
		body.name = "Wabe%d" % i
		add_child(body)
		places.append(body)
		var name_label := StationParts.label(self, "Name%d" % i, "", Vector3.ZERO, NAME_HEIGHT, INK)
		name_label.font_size = 96
		name_label.pixel_size = NAME_HEIGHT / 96.0
		_names.append(name_label)
		var counter := MeshInstance3D.new()
		counter.name = "Zaehler%d" % i
		counter.material_override = _counter_mat
		counter.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(counter)
		_counters.append(counter)
		_counted.append(-1)
	arrange(flank(-1.0, 1.0, 0.0))
	seat([], true)

## Stellt die Sockel (lokal); das Schild steht außen, auf der Seite weg von der Mitte aller Plätze.
func arrange(centers: Array) -> void:
	var mid := 0.0
	for c: Vector3 in centers:
		mid += c.z / float(centers.size())
	var b := wabe_bounds()
	_place_at.clear()
	_label_at.clear()
	_label_in.clear()
	for i in PLACES:
		var at: Vector3 = centers[i] if i < centers.size() else Vector3.ZERO
		var out := -1.0 if at.z < mid else 1.0
		var edge := b.position.y if out < 0.0 else b.end.y
		_place_at.append(at)
		_label_at.append(Vector3(at.x + b.get_center().x, 0.0, at.z + edge + out * (LABEL_GAP + LABEL_HALF.y)))
		_label_in.append(at.z + edge + out * LABEL_GAP)
		places[i].position = at
		# Das Schild hängt an der Wabe: bündig an ihrer Seite, kurze Namen schweben nicht fort.
		_names[i].horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT if out < 0.0 else HORIZONTAL_ALIGNMENT_LEFT
		_names[i].position = Vector3(_label_at[i].x + NAME_LIFT, LiftShaftView.FLOOR_CLEAR, _label_in[i])
		_counted[i] = -1
		_write_label(i)

## Quellen der Kachel-Zeichen (Patch-id -> Linienzüge) und Seltenheits-Farben (Rarität -> Color).
func set_sources(glyphs: Callable, colors := Callable()) -> void:
	for body in places:
		body.glyph_source = glyphs
		body.color_source = colors

## Der EINE Schreiber für alle Plätze.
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
		var slot := places[i].pick(p - _place_at[i])
		if slot >= -1:
			return {"place": i, "slot": slot}
	for i in PLACES:
		var d: Vector3 = p - _label_at[i]
		if absf(d.x) <= LABEL_HALF.x and absf(d.z) <= LABEL_HALF.y:
			return {"place": i, "slot": -1}
	return {}

## Weltpunkt über einer Kachel (Oberseite) oder über der Maschine (slot -1).
func slot_world(place: int, slot: int) -> Vector3:
	return to_global(_place_at[place] + places[place].slot_local(slot))

func place_world(place: int) -> Vector3:
	return to_global(_place_at[place])

func label_world(place: int) -> Vector3:
	return to_global(_label_at[place])

## Grundriß eines Platzes samt Schild (Welt; x = Bild-oben, y = Bild-rechts).
func place_footprint(place: int) -> Rect2:
	var b := wabe_bounds()
	var c := place_world(place)
	var r := Rect2(b.position + Vector2(c.x, c.z), b.size)
	var l := label_world(place)
	return r.merge(Rect2(Vector2(l.x, l.z) - LABEL_HALF, LABEL_HALF * 2.0))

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
	label.text = NAMES.get(st.id, str(st.id).to_upper()) if open else "ETAPPE %d" % (i + 1)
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
	var out := signf(_label_at[i].z - _label_in[i])
	for k in ExpansionBody.SLOTS:
		var c := Vector3(_label_at[i].x + COUNTER_DROP, LiftShaftView.FLOOR_CLEAR,
			_label_in[i] + out * (COUNTER_INRADIUS + k * COUNTER_STEP))
		if k < n:
			b.prism(COUNTER_INRADIUS, COUNTER_INRADIUS, 0.0, 0.03, SIGNAL * 0.85, 0.95, true, c)
		else:
			b.prism(COUNTER_INRADIUS, COUNTER_INRADIUS, 0.0, 0.03, COUNTER_OFF, 0.27, true, c)
	_counters[i].mesh = b.commit()
