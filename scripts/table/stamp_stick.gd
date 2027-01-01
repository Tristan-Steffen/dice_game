class_name StampStick
extends Node3D
## Der RIEGEL (Plan docs/plan_stempel_riegel.md): ein Stempel als Speicherriegel, überall gleich
## groß. Lokal: Ursprung = Spitze des Steckers, +X zum freien Ende, +Y Deckel oben, Z quer. Platine
## mit Goldfingern, Deckel im Material der Sorte, darauf die ANZEIGE (Form im Mini-Raster, der EINE
## Wert, Ladungs-Lampen am freien Ende, Seltenheits-Lampe an der Schulter, Lichtkante in der Sortenfarbe). Gelesen wird der Deckel mit
## dem freien Ende OBEN. Was in Leser oder Lager steckt, schneidet die Clip-Ebene ab.
## Eine ESSENZ trägt auf demselben Stecker statt des Deckels drei Glasrohre (EssenceVial).

## Auf seinem Bett: Hub unter dem Zeiger, Rate der Fahrt, Zuschlag des Stroms der Rohre.
const RIDE_LIFT := 0.45
const RIDE_RATE := 14.0
const STIR_SPEED := 1.1

const STATE_LOOSE := 0
const STATE_PLUGGED := 1
const STATE_STORED := 2

const WIDTH := 1.7
const LENGTH := 4.4
const THICK := 0.22
const BOARD := 0.07
## Goldfinger am Stecker; der Deckel beginnt eine Fuge dahinter.
const PLUG := 0.4
const DECK_FROM := 0.6
## Die Anzeige, gemessen vom freien Ende: Lampen, Wert, Mitte des Rasters.
const LAMP_AT := 0.38
const LAMP_R := 0.09
const LAMP_PITCH := 0.3
const VALUE_AT := 1.25
const VALUE_H := 0.55
## Quer läuft das Wort längs: Mitte und Länge des Streifens zwischen Lampen und Raster.
const WORD_AT := 0.96
const WORD_ROOM := 0.84
const SCREEN_AT := 2.2
## Die Seltenheits-Lampe hinter dem Schirm, am Rand (wie die Schulter-LED der Module).
const RARITY_AT := 3.3
const RARITY_R := 0.11
const RARITY_GAIN := 0.9
## Der Schirm: längs × quer. Das Raster ist auf den Umriß der Form zugeschnitten (fit_pitch).
const SCREEN_LEN := 1.5
const SCREEN_W := 1.3
const PIXEL_CAP := 0.5
const PIXEL_SHARE := 0.86
const EDGE_ENERGY := 0.95
const HOVER_GAIN := 1.5
## Das BETT eines liegenden Riegels (Schubfach, Öffnung, Wanne): Rand um den Riegel, Höhen.
const BED_PAD := 0.2
const BED_H := 0.05
const BED_RIM := 0.12
const BED_RIM_H := 0.14
const BED_COLOR := Color(0.02, 0.024, 0.034)

const BOARD_COLOR := Color(0.03, 0.07, 0.05)
const GOLD := Color(0.9, 0.7, 0.3)
const SCREEN_COLOR := Color(0.012, 0.016, 0.026)
const LAMP_ON := Color(0.95, 0.92, 0.84)
const LAMP_OFF := Color(0.07, 0.07, 0.09)
## Deckel je Sorte: Onyx-Lack, Quarz, Platine.
const DECK_COLORS := {
	Engraving.CATEGORY_NUMBER: Color(0.035, 0.035, 0.042),
	Engraving.CATEGORY_MATERIAL: Color(0.13, 0.07, 0.11),
	Pack.SHELF_ESSENCE: Color(0.06, 0.042, 0.1),
	Pack.SHELF_SPECIAL: Color(0.08, 0.042, 0.02),
}
const SKIN := preload("res://assets/shaders/stick_skin.gdshader")
const MATERIALIZE_FROM := 0.05
const MATERIALIZE_TIME := 0.3
const BURN_TIME := 0.35
## Der DRILLING einer Essenz: Oberkante (so hoch ist das Maul eines Lesers), Rohre, Kragen, Zeichenplatte.
const VIAL_TOP := 0.27
const TUBE_HALF := Vector2(0.21, 0.12)
const TUBE_PITCH := 0.5
const TUBE_FROM := 1.1
const COLLAR_LEN := 0.2
const PLATE_AT := 2.62
const PLATE_SIZE := Vector2(1.16, 1.6)
const SIGN_H := 1.15
## So hell strömt sie im Lager; draußen und unter dem Zeiger voll.
const STORED_GAIN := 0.62
## Die Terrasse einer höheren Stufe steht heller als ihr Pixel.
const TERRACE_LIGHTEN := 0.45
## Was ein gelagerter Riegel in Ruhe ganz im Schlitz hat.
const TUCKED_PARTS: Array[String] = ["Goldfinger", "Schirm", "Wert", "Grat", "Anzeige/Raster", "Anzeige/Terrassen", "Anzeige/Wert", "Anzeige/Seltenheit"]

var pack: Pack
var _state := STATE_LOOSE
var _tint := Color.WHITE
var _skins: Array[ShaderMaterial] = []
var _lamps: Array[MeshInstance3D] = []
var _lamp_skins: Array[ShaderMaterial] = []
var _lit := 0
var _display: Node3D
var _display_key := ""
var _word := ""
var _cells: Array[Vector2i] = []
var _clip := false
var _tucked := false
var _plane := Plane(Vector3.RIGHT, 1000.0)
var _move: Tween
## Quer liegend (freies Ende Bild-rechts): Wert und Form lesen trotzdem aufrecht.
var across := false
var _hovered := false
var _edge_skin: ShaderMaterial
var _raster_skin: ShaderMaterial
## Je Terrassen-Stufe ihre Haut.
var _terrace_skins := {}
var _level := 1
var _rarity_lamp: MeshInstance3D
var _scale_tween: Tween
var _burning := false
var _tubes: Array[ShaderMaterial] = []
var _drain: Tween
var _drift := 0.0
var _from_pos := Vector3.ZERO
var _to_pos := Vector3.ZERO
var _from_rot := Quaternion.IDENTITY
var _to_rot := Quaternion.IDENTITY
var _hump := 0.0

## Sortenfarbe (wie der Glas-Stempel).
static func tint_of(p: Pack) -> Color:
	if p == null:
		return Color.WHITE
	if p.targets_die():
		return StampShapeView.soul_glow(p.essence_id)
	return StampStoreView.pack_tint(p)

## Die Farbe der Seltenheits-Lampe.
static func rarity_tint(p: Pack) -> Color:
	return Pack.rarity_color(p.rarity if p != null else Pack.RARITY_COMMON)

## Die Form in Ausgangslage (Drehung 0); ohne Stempel eine Zelle.
static func cells_of(p: Pack, turns := 0) -> Array[Vector2i]:
	if p != null and p.stamp != null and p.stamp.size() > 0:
		return p.stamp.offsets(turns)
	return [Vector2i.ZERO] as Array[Vector2i]

## Der EINE Wert in Kurzform („+2“, „RUB“, „×2“, Essenz „O 8“).
static func word_of(p: Pack) -> String:
	if p == null:
		return ""
	if p.targets_die():
		return Essence.symbol_of(p.essence_id)
	if p.is_catalyst():
		return "KAT"
	if p.stamp == null or p.stamp.size() == 0:
		return "?"
	var cell := p.stamp.cell_at(0)
	match StampNet.kind_of(cell):
		StampNet.KIND_VALUE:
			return "+%d" % int(cell.get("value", 0))
		StampNet.KIND_FACTOR:
			return StampNet.factor_glyph(int(cell.get("value", 1)))
		StampNet.KIND_POINTER:
			return "PFL"
	return BossStamp.cell_name(cell).left(3).to_upper()

## Stufe eines Material-Stempels (alle Zellen gleich); 1 für jeden anderen Stempel.
static func level_of(p: Pack) -> int:
	if p == null or p.stamp == null or p.stamp.size() == 0:
		return 1
	var cell := p.stamp.cell_at(0)
	return StampNet.cell_level(cell) if StampNet.kind_of(cell) == StampNet.KIND_MATERIAL else 1

## Ein Pixel der Mini-Form samt Terrassen seiner Stufe (je Stufe über 1 eine kleinere, höhere
## Platte nach DieMaterial.terrace_rect); [Quader, Terrassen ab Stufe 2].
static func pixel_boxes(side: float, height: float, at: Vector3, level: int) -> Array:
	var base := StationParts.cube(Vector3(side, height, side), at)
	var steps: Array[Transform3D] = []
	var inlay := Rect2(Vector2.ONE * -side * 0.5, Vector2.ONE * side)
	for tier in range(2, mini(level, DieMaterial.MAX_LEVEL) + 1):
		var edge := DieMaterial.terrace_rect(inlay, tier).size.x
		steps.append(StationParts.cube(Vector3(edge, height, edge), at + Vector3.UP * height * float(tier - 1)))
	return [base, steps]

## Der Einheits-Körper einer Terrasse: Achteck (2) oder Kreis (3), flache Seiten zu den Achsen.
static var _terrace_meshes := {}

static func terrace_mesh(tier: int) -> Mesh:
	if not _terrace_meshes.has(tier):
		var sides: int = DieMaterial.TERRACE_SIDES[tier - 1]
		var body := CylinderMesh.new()
		body.radial_segments = sides
		body.rings = 0
		body.height = 1.0
		body.top_radius = 0.5 / cos(PI / sides)
		body.bottom_radius = body.top_radius
		var builder := SurfaceTool.new()
		builder.begin(Mesh.PRIMITIVE_TRIANGLES)
		builder.append_from(body, 0, Transform3D(Basis(Vector3.UP, PI / sides), Vector3.ZERO))
		_terrace_meshes[tier] = builder.commit()
	return _terrace_meshes[tier]

static func terrace_tint(tint: Color, tier: int, level: int) -> Color:
	var ring := DieMaterial.tier_color(tint, tier, level)
	return ring if ring != tint else tint.lerp(Color.WHITE, TERRACE_LIGHTEN)

## Stellt die Terrassen vieler Pixel (stacks = je Pixel seine Stapel aus pixel_boxes) unter
## "Terrassen"; skin(tier) liefert das Material.
static func build_terraces(host: Node3D, stacks: Array, level: int, skin: Callable) -> void:
	if level < 2 or stacks.is_empty():
		return
	var root := Node3D.new()
	root.name = "Terrassen"
	host.add_child(root)
	for tier in range(2, mini(level, DieMaterial.MAX_LEVEL) + 1):
		var plates: Array[Transform3D] = []
		for stack: Array in stacks:
			plates.append(stack[tier - 2])
		StationParts.swarm(root, "Stufe%d" % tier, plates, skin.call(tier), terrace_mesh(tier))

## Liegend, freies Ende Bild-oben (+X), Deckel lesbar.
static func basis_flat() -> Basis:
	return Basis()

## Quer liegend, freies Ende Bild-rechts (+Z).
static func basis_across() -> Basis:
	return Basis(Vector3.UP, -PI * 0.5)

## Die Brettzelle (= Würfelkante) in Welt - das Maß, an dem Fenster den Riegel abbilden.
static func board_cell() -> float:
	return DieBuilder.HALF_EXTENT * 2.0 * DiceTrayView.DIE_SCALE

## Die Teilung eines Mini-Rasters: so groß, wie der Umriß der Form in box (x quer = Spalten,
## y = Reihen) paßt, höchstens cap.
static func fit_pitch(cells: Array, box: Vector2, cap: float) -> float:
	if cells.is_empty():
		return cap
	var low := Vector2i(1 << 20, 1 << 20)
	var high := -low
	for v: Vector2i in cells:
		low = Vector2i(mini(low.x, v.x), mini(low.y, v.y))
		high = Vector2i(maxi(high.x, v.x), maxi(high.y, v.y))
	var span := Vector2(high - low + Vector2i.ONE)
	return minf(cap, minf(box.x / span.x, box.y / span.y))

## Der Bogen-Buckel, gedeckelt: der Scheitel liegt nie hinter dem Ziel.
static func arc_hump_cap(from_y: float, to_y: float, peak: float) -> float:
	var d := to_y - from_y
	var k := maxf(from_y, to_y) + maxf(peak, 0.0) - from_y
	if k <= 0.0:
		return absf(d) * 0.25
	return maxf((2.0 * k - d + 2.0 * sqrt(k * (k - d))) * 0.25, 0.0)

## Der Grundriß eines liegenden Riegels samt Bett (x = Welt-X Bild-hoch, y = Welt-Z Bild-breit).
static func bed_size(lie_across: bool) -> Vector2:
	var flat := Vector2(LENGTH, WIDTH) + Vector2.ONE * (BED_PAD + BED_RIM) * 2.0
	return Vector2(flat.y, flat.x) if lie_across else flat

## Eine liegende Riegel-Ware: Wurzel "Karte" mit dem BETT (Lackplatte, Stahlrand, Lichtfuge in
## der Sortenfarbe) und dem Riegel "Stempel" mittig darauf. Ursprung = Bettmitte auf dem Tisch.
static func bedded(p: Pack, host: Node, lie_across := false) -> Node3D:
	var root := Node3D.new()
	root.name = "Karte"
	host.add_child(root)
	var size := bed_size(lie_across)
	var inner := size - Vector2.ONE * BED_RIM * 2.0
	StationParts.box(root, "Bett", Vector3(inner.x, BED_H, inner.y), Vector3(0.0, BED_H * 0.5, 0.0),
		StationParts.lit(BED_COLOR))
	StationParts.swarm(root, "Rahmen", StationParts.frame_boxes(Vector2.ZERO, size, inner, 0.0, BED_RIM_H),
		StationParts.steel(ChipFrameView.STEEL, 0.35))
	var tint := tint_of(p)
	StationParts.swarm(root, "Fuge", StationParts.frame_boxes(Vector2.ZERO, inner, inner - Vector2.ONE * 0.06,
		BED_H, 0.012), StationParts.lit(Color(tint * 0.55, 1.0)))
	var stick := StampStick.new()
	stick.name = "Stempel"
	root.add_child(stick)
	stick.setup(p, lie_across)
	stick.lay_in_bed()
	return root

## Der Riegel einer Bett-Ware (null = keiner).
static func stick_of(ware: Node) -> StampStick:
	if ware == null or not is_instance_valid(ware):
		return null
	if ware is StampStick:
		return ware as StampStick
	return ware.find_child("Stempel", true, false) as StampStick

## Liegt mittig auf seinem Bett (lokal zum Eltern-Knoten "Karte").
func lay_in_bed() -> void:
	var b := basis_across() if across else basis_flat()
	transform = Transform3D(b, b * Vector3(-LENGTH * 0.5, 0.0, 0.0) + Vector3.UP * BED_H)

## Hebt sich auf seinem Bett um lift (0 = eingerastet); die Rohre strömen schneller, solange stir.
func ride(lift: float, stir: bool, delta: float) -> void:
	position.y = lerpf(position.y, BED_H + lift, 1.0 - exp(-RIDE_RATE * delta))
	if stir and not _tubes.is_empty():
		_drift = fmod(_drift + STIR_SPEED * delta, 1000.0)
		for skin in _tubes:
			skin.set_shader_parameter("drift", _drift)

## Im Lager-Schlitz: um tilt (Bogenmaß) aufgerichtet, das freie Ende oben-hinten, der Deckel
## schaut zum Betrachter.
static func basis_stored(tilt: float) -> Basis:
	return Basis(Vector3.BACK, tilt)

## Wo der Ursprung steht, wenn das freie Ende bei end liegt (Mitte der Stirnkante, Unterseite).
static func origin_for_end(end: Vector3, b: Basis) -> Vector3:
	return end - b * Vector3(LENGTH, 0.0, 0.0)

func setup(p: Pack, lie_across := false) -> void:
	pack = p
	across = lie_across
	_tint = tint_of(p)
	_build()

func state() -> int:
	return _state

func set_state(state: int) -> void:
	_state = clampi(state, STATE_LOOSE, STATE_STORED)
	_write_tubes()
	if _state != STATE_STORED:
		set_tucked(false)
	if _state == STATE_LOOSE:
		clear_clip()

## VERSENKT: was im Lager unter dem Pult steckt, wird nicht gezeichnet (neunzig Riegel zugleich).
func set_tucked(on: bool) -> void:
	if on == _tucked:
		return
	_tucked = on
	_write_tuck()

func _write_tuck() -> void:
	for path: String in TUCKED_PARTS:
		var part := get_node_or_null(path) as Node3D
		if part != null:
			part.visible = not _tucked

## Die Clip-Ebene (Welt): was auf der Seite der Normalen jenseits von d liegt, ist fort.
func set_clip(plane: Plane) -> void:
	if _clip and plane.is_equal_approx(_plane):
		return
	_clip = true
	_plane = plane
	for skin in _skins:
		_write_clip(skin)

func clear_clip() -> void:
	if not _clip:
		return
	_clip = false
	for skin in _skins:
		_write_clip(skin)

func clipped() -> bool:
	return _clip

func _write_clip(skin: ShaderMaterial) -> void:
	skin.set_shader_parameter("clip_on", _clip)
	skin.set_shader_parameter("clip_plane", Vector4(_plane.normal.x, _plane.normal.y, _plane.normal.z, _plane.d))

func _skin(color: Color, shaded := false) -> ShaderMaterial:
	var skin := ShaderMaterial.new()
	skin.shader = SKIN
	skin.set_shader_parameter("base", Color(color, 1.0))
	skin.set_shader_parameter("shaded", shaded)
	_write_clip(skin)
	_skins.append(skin)
	return skin

# --- Aufbau ------------------------------------------------------------------------------------

func _build() -> void:
	for child in get_children():
		child.free()
	_skins.clear()
	_lamps.clear()
	_lamp_skins.clear()
	_display = null
	_display_key = ""
	_tubes.clear()
	_edge_skin = null
	_raster_skin = null
	_rarity_lamp = null
	_terrace_skins.clear()
	if is_vial():
		_build_vial()
		return
	var sort := Pack.shelf_of(pack) if pack != null else Engraving.CATEGORY_NUMBER
	StationParts.box(self, "Platine", Vector3(LENGTH, BOARD, WIDTH), Vector3(LENGTH * 0.5, BOARD * 0.5, 0.0),
		_skin(BOARD_COLOR, true))
	_build_fingers()
	var deck_len := LENGTH - DECK_FROM
	var deck_h := THICK - BOARD
	var deck_color: Color = DECK_COLORS.get(sort, DECK_COLORS[Engraving.CATEGORY_NUMBER])
	StationParts.box(self, "Deckel", Vector3(deck_len, deck_h, WIDTH - 0.12),
		Vector3(DECK_FROM + deck_len * 0.5, BOARD + deck_h * 0.5, 0.0), _skin(deck_color, true))
	var inner := Vector2(deck_len - 0.16, WIDTH - 0.28)
	StationParts.swarm(self, "Einlage", StationParts.frame_boxes(Vector2(DECK_FROM + deck_len * 0.5, 0.0),
		inner + Vector2.ONE * 0.08, inner, THICK + 0.003, 0.006), _skin(_tint * 0.45))
	_edge_skin = _skin(_tint * _edge_gain())
	# Steht vor Deckel und Platine vor: bündige Stirnflächen flimmern.
	StationParts.box(self, "Lichtkante", Vector3(0.08, THICK + 0.02, WIDTH - 0.1),
		Vector3(LENGTH - 0.03, THICK * 0.5, 0.0), _edge_skin)
	StationParts.box(self, "Schirm", Vector3(SCREEN_LEN, 0.008, SCREEN_W),
		Vector3(LENGTH - SCREEN_AT, THICK + 0.004, 0.0), _skin(SCREEN_COLOR))
	_write_display()
	_write_lamps()

func _build_fingers() -> void:
	var fingers: Array[Transform3D] = []
	for k in range(-5, 6):
		if k == 1:
			continue  # die Kerbe
		for y: float in [BOARD + 0.004, -0.004]:
			fingers.append(StationParts.cube(Vector3(PLUG, 0.008, 0.09), Vector3(PLUG * 0.5, y, float(k) * 0.14)))
	StationParts.swarm(self, "Goldfinger", fingers, _skin(GOLD, true))

## Trägt dieser Riegel eine Essenz?
func is_vial() -> bool:
	return pack != null and pack.targets_die()

## Der DRILLING: Stecker, Fuß, drei Rohre zwischen Kragen im Metall der Seltenheit, davor die
## Zeichenplatte. Voll sind die Rohre vom Stecker her.
func _build_vial() -> void:
	_word = word_of(pack)
	_cells = cells_of(pack)
	_level = 1
	var wide := WIDTH - 0.1
	StationParts.box(self, "Platine", Vector3(DECK_FROM + 0.3, BOARD, WIDTH),
		Vector3((DECK_FROM + 0.3) * 0.5, BOARD * 0.5, 0.0), _skin(BOARD_COLOR, true))
	_build_fingers()
	var tone := EssenceVial.metal_of(pack.rarity)
	var plate := Vector3(LENGTH - PLATE_AT + 0.6, 0.0, 0.0)
	var bodies: Array[Transform3D] = []
	var ridges: Array[Transform3D] = []
	var grooves: Array[Transform3D] = []
	bodies.append(StationParts.cube(Vector3(0.34, VIAL_TOP - 0.03, wide), Vector3(DECK_FROM + 0.17, (VIAL_TOP - 0.03) * 0.5, 0.0)))
	for x: float in [TUBE_FROM, LENGTH - COLLAR_LEN * 0.5]:
		bodies.append(StationParts.cube(Vector3(COLLAR_LEN, VIAL_TOP - 0.012, wide), Vector3(x, (VIAL_TOP - 0.012) * 0.5, 0.0)))
		grooves.append(StationParts.cube(Vector3(0.035, VIAL_TOP - 0.006, wide + 0.02), Vector3(x, (VIAL_TOP - 0.006) * 0.5, 0.0)))
		ridges.append(StationParts.cube(Vector3(0.03, 0.01, wide - 0.06), Vector3(x + 0.06, VIAL_TOP - 0.01, 0.0)))
	bodies.append(StationParts.cube(Vector3(PLATE_SIZE.x, VIAL_TOP - 0.012, PLATE_SIZE.y),
		plate + Vector3.UP * (VIAL_TOP - 0.012) * 0.5))
	ridges.append_array(StationParts.frame_boxes(Vector2(plate.x, 0.0), PLATE_SIZE - Vector2.ONE * 0.03,
		PLATE_SIZE - Vector2.ONE * 0.09, VIAL_TOP - 0.01, 0.01))
	StationParts.swarm(self, "Beschlag", bodies, _skin(tone, true))
	StationParts.swarm(self, "Grat", ridges, _skin(tone.lerp(Color.WHITE, 0.4), true))
	StationParts.swarm(self, "Rille", grooves, _skin(SCREEN_COLOR))
	StationParts.box(self, "Schirm", Vector3(PLATE_SIZE.x - 0.18, 0.01, PLATE_SIZE.y - 0.18),
		plate + Vector3.UP * (VIAL_TOP - 0.008), _skin(SCREEN_COLOR))
	var length := LENGTH - COLLAR_LEN - TUBE_FROM
	for k in 3:
		var skin := ShaderMaterial.new()
		skin.shader = EssenceVial.TUBE
		EssenceVial.write_tube(skin, _tint, pack.rarity)
		skin.set_shader_parameter("seed", float(k) * 3.7)
		_write_clip(skin)
		_skins.append(skin)
		_tubes.append(skin)
		EssenceVial.tube(self, "Rohr%d" % k, length, TUBE_HALF,
			Vector3(TUBE_FROM + length * 0.5, 0.02 + TUBE_HALF.y, float(k - 1) * TUBE_PITCH), EssenceVial.ALONG_X, skin)
	var at := plate + Vector3.UP * (VIAL_TOP + 0.004)
	var sign := StationParts.label(self, "Wert", _word, at, SIGN_H, _tint.lerp(Color.WHITE, 0.35))
	sign.font = DieFaceDisplay.NUMBER_FONT
	# Lange Zeichen (C₂H₂) bleiben auf der Platte.
	var room := (PLATE_SIZE.x if across else PLATE_SIZE.y) - 0.26
	var span := sign.font.get_string_size(_word, HORIZONTAL_ALIGNMENT_LEFT, -1, sign.font_size).x * sign.pixel_size
	sign.pixel_size *= minf(1.0, room / maxf(span, 0.001))
	if across:
		sign.transform = Transform3D(Basis(Vector3.UP, PI * 0.5) * sign.transform.basis, at)
	# Nur eine ausgebaute Essenz hat mehr als eine Ladung und zeigt sie am vorderen Kragen.
	if pack.charges_max > 1:
		_build_lamps(self, pack.charges_max, LENGTH - COLLAR_LEN * 0.5, VIAL_TOP + 0.004)
	_write_lamps()
	_write_tubes()
	_write_tuck()

func _write_tubes() -> void:
	var gain := STORED_GAIN if _state == STATE_STORED and not _hovered else 1.0
	for skin in _tubes:
		skin.set_shader_parameter("gain", gain)

## Die Essenz läuft in den Würfel: die Rohre leeren sich zum Stecker hin.
func drain(time: float) -> void:
	_kill(_drain)
	if time <= 0.0 or not is_inside_tree():
		_set_fill(0.0)
		return
	_drain = create_tween()
	_drain.tween_method(_set_fill, fill(), 0.0, time)

func fill() -> float:
	if _tubes.is_empty():
		return 0.0
	var now: Variant = _tubes[0].get_shader_parameter("fill")
	return float(now) if now != null else 1.0

func _set_fill(value: float) -> void:
	for skin in _tubes:
		skin.set_shader_parameter("fill", value)

## Lampen, Wert und Raster aus pack; nur ein Wechsel baut die Anzeige neu.
func _write_display() -> void:
	var cap := maxi(pack.charges_max if pack != null else 0, 0)
	_word = word_of(pack)
	_cells = cells_of(pack)
	_level = level_of(pack)
	var rarity := rarity_tint(pack)
	var key := var_to_str([_word, _cells, cap, _tint, across, _level, rarity])
	if key == _display_key and _display != null:
		return
	_display_key = key
	if _display != null:
		_display.free()
	_lamps.clear()
	_lamp_skins.clear()
	_display = Node3D.new()
	_display.name = "Anzeige"
	add_child(_display)
	var low := Vector2(1e9, 1e9)
	var high := Vector2(-1e9, -1e9)
	for at in _cells:
		low = low.min(Vector2(at))
		high = high.max(Vector2(at))
	var mid := (low + high) * 0.5
	var pitch := raster_pitch()
	var pixels: Array[Transform3D] = []
	var stacks: Array = []
	_terrace_skins.clear()
	for at in _cells:
		var d := (Vector2(at) - mid) * pitch
		# Spalten laufen Bild-rechts, Reihen Bild-unten - flach wie quer.
		var local := Vector3(-d.y, 0.0, d.x) if not across else Vector3(d.x, 0.0, d.y)
		var boxes := pixel_boxes(pitch * PIXEL_SHARE, 0.012,
			Vector3(LENGTH - SCREEN_AT, THICK + 0.012, 0.0) + local, _level)
		pixels.append(boxes[0])
		stacks.append(boxes[1])
	_raster_skin = _skin(_tint * _raster_gain())
	StationParts.swarm(_display, "Raster", pixels, _raster_skin)
	build_terraces(_display, stacks, _level, func(tier: int) -> Material:
		_terrace_skins[tier] = _skin(terrace_tint(_tint, tier, _level) * _raster_gain())
		return _terrace_skins[tier])
	var at_value := Vector3(LENGTH - (WORD_AT if across else VALUE_AT), THICK + 0.01, 0.0)
	var upright := Basis(Vector3.UP, PI * 0.5) if across else Basis()
	var label := StationParts.label(_display, "Wert", _word, at_value, VALUE_H,
		_tint.lerp(Color.WHITE, 0.35))
	label.font = DieFaceDisplay.NUMBER_FONT
	if across:
		var span := label.font.get_string_size(_word, HORIZONTAL_ALIGNMENT_LEFT, -1, label.font_size).x * label.pixel_size
		label.pixel_size *= minf(1.0, WORD_ROOM / maxf(span, 0.001))
	label.transform = Transform3D(upright * label.transform.basis, at_value)
	_rarity_lamp = StationParts.cyl(_display, "Seltenheit", RARITY_R, 0.03,
		Vector3(LENGTH - RARITY_AT, THICK + 0.015, -(WIDTH * 0.5 - 0.3)), _skin(rarity * RARITY_GAIN), 16)
	_build_lamps(_display, cap, LENGTH - LAMP_AT, THICK + 0.015)
	_write_tuck()

func _build_lamps(parent: Node3D, count: int, x: float, y: float) -> void:
	for k in count:
		var skin := _skin(LAMP_OFF)
		_lamps.append(StationParts.cyl(parent, "Ladung%d" % k, LAMP_R, 0.03,
			Vector3(x, y, (float(k) - float(count - 1) * 0.5) * LAMP_PITCH), skin, 16))
		_lamp_skins.append(skin)

func _write_lamps() -> void:
	var lit := pack.charges if pack != null else 0
	_lit = maxi(lit, 0) if is_vial() else mini(maxi(lit, 0), _lamps.size())
	for k in _lamp_skins.size():
		_lamp_skins[k].set_shader_parameter("base", LAMP_ON if k < lit else LAMP_OFF)

## Der EINE Schreiber von Lampen und Anzeige (nach dem Prägen, nach einem Wechsel).
func set_pack(p: Pack) -> void:
	var rebuild := is_vial() or (p != null and p.targets_die())
	rebuild = rebuild and (pack == null or p == null or pack.essence_id != p.essence_id or pack.charges_max != p.charges_max)
	pack = p
	var tint := tint_of(p)
	if rebuild or not tint.is_equal_approx(_tint):
		_tint = tint
		_build()
		return
	if not is_vial():
		_write_display()
	_write_lamps()

## Die Teilung des Mini-Rasters auf dem Deckel (auf den Umriß der Form zugeschnitten).
func raster_pitch() -> float:
	var box := Vector2(SCREEN_LEN, SCREEN_W) if across else Vector2(SCREEN_W, SCREEN_LEN)
	return fit_pitch(_cells, box, PIXEL_CAP)

func _edge_gain() -> float:
	return EDGE_ENERGY * (HOVER_GAIN if _hovered else 1.0)

func _raster_gain() -> float:
	return 0.95 * (HOVER_GAIN if _hovered else 1.0)

## Unter dem Zeiger leuchten Lichtkante und Form heller.
func set_hovered(on: bool) -> void:
	if on == _hovered:
		return
	_hovered = on
	_write_tubes()
	if _edge_skin != null:
		_edge_skin.set_shader_parameter("base", Color(_tint * _edge_gain(), 1.0))
	if _raster_skin != null:
		_raster_skin.set_shader_parameter("base", Color(_tint * _raster_gain(), 1.0))
	for tier: int in _terrace_skins:
		(_terrace_skins[tier] as ShaderMaterial).set_shader_parameter("base",
			Color(terrace_tint(_tint, tier, _level) * _raster_gain(), 1.0))

func hovered() -> bool:
	return _hovered

func lit_lamps() -> int:
	return _lit

func lamp_count() -> int:
	return _lamps.size()

func word() -> String:
	return _word

func rarity_lamp() -> MeshInstance3D:
	return _rarity_lamp

func raster_cells() -> Array[Vector2i]:
	return _cells.duplicate()

func tint() -> Color:
	return _tint

## Die Weltmitte der Stirnkante am freien Ende (auf halber Höhe).
func end_point() -> Vector3:
	return global_transform * Vector3(LENGTH, THICK * 0.5, 0.0)

# --- Bewegung ----------------------------------------------------------------------------------

## DER TRAGE-BOGEN: XZ gerade, Y als Parabel, die Lage dreht mit.
func arc_to(target: Vector3, target_basis: Basis, time: float, peak: float, on_done := Callable()) -> void:
	_kill(_move)
	_from_pos = global_position
	_to_pos = target
	_from_rot = global_basis.get_rotation_quaternion()
	_to_rot = target_basis.get_rotation_quaternion()
	var high := maxf(_from_pos.y, target.y) + maxf(peak, 0.0)
	_hump = maxf(high - (_from_pos.y + target.y) * 0.5, 0.0)
	_hump = minf(_hump, arc_hump_cap(_from_pos.y, target.y, maxf(peak, 0.0)))
	if time <= 0.0 or not is_inside_tree():
		_set_arc(1.0)
		if on_done.is_valid():
			on_done.call()
		return
	_move = create_tween()
	_move.tween_method(_set_arc, 0.0, 1.0, time).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	if on_done.is_valid():
		_move.tween_callback(_finish_move.bind(on_done))

func _set_arc(share: float) -> void:
	var at := _from_pos.lerp(_to_pos, share)
	at.y += 4.0 * _hump * share * (1.0 - share)
	global_transform = Transform3D(Basis(_from_rot.slerp(_to_rot, share)).scaled(scale), at)

## Hineingleiten bzw. Herausfahren: gerade, ohne Drehung.
func slide_to(target: Vector3, time: float, on_done := Callable()) -> void:
	_kill(_move)
	if time <= 0.0 or not is_inside_tree():
		global_position = target
		if on_done.is_valid():
			on_done.call()
		return
	_move = create_tween()
	_move.tween_property(self, "global_position", target, time).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	if on_done.is_valid():
		_move.tween_callback(_finish_move.bind(on_done))

## Die Fahrt ist zu Ende, bevor ihr Schluß läuft (ein settle() darin stept sie nicht mehr).
func _finish_move(on_done: Callable) -> void:
	_move = null
	on_done.call()

func moving() -> bool:
	return _move != null and _move.is_valid() and _move.is_running()

## Hart ans Ende der laufenden Fahrt (ihr Schluß läuft mit).
func settle() -> void:
	if moving():
		_move.custom_step(1000.0)
	_kill(_move)

func materialize() -> void:
	_kill(_scale_tween)
	visible = true
	if not is_inside_tree():
		return
	scale = Vector3.ONE * MATERIALIZE_FROM
	_scale_tween = create_tween()
	_scale_tween.tween_property(self, "scale", Vector3.ONE, MATERIALIZE_TIME) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func settle_scale() -> void:
	if not _burning and _scale_tween != null and _scale_tween.is_valid():
		_scale_tween.custom_step(1000.0)
		_kill(_scale_tween)

## Verglüht an Ort und gibt sich frei.
func burn_out() -> void:
	_kill(_move)
	_kill(_scale_tween)
	_burning = true
	for skin in _skins:
		skin.set_shader_parameter("base", Color(_tint.lerp(Color.WHITE, 0.4) * 0.9, 1.0))
	if not is_inside_tree():
		queue_free()
		return
	_scale_tween = create_tween()
	_scale_tween.tween_property(self, "scale", Vector3.ONE * MATERIALIZE_FROM, BURN_TIME) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_scale_tween.tween_callback(queue_free)

## Zerfällt ohne Glut (ungewählte Option) und gibt sich frei.
func dematerialize() -> void:
	_kill(_move)
	_kill(_scale_tween)
	_burning = true
	if not is_inside_tree():
		queue_free()
		return
	_scale_tween = create_tween()
	_scale_tween.tween_property(self, "scale", Vector3.ONE * MATERIALIZE_FROM, MATERIALIZE_TIME) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_scale_tween.tween_callback(queue_free)

func burning() -> bool:
	return _burning

func _kill(tween: Tween) -> void:
	if tween != null and tween.is_valid():
		tween.kill()
