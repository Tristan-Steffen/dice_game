class_name BetChipBody
extends Node3D
## Der Körper EINER Nebenwette: gefaster Stahlrahmen um ihre Anzeige mit Zustandslicht,
## Beinchen rechts (die oberen zählen den Stand) und links das EINSATZ-MODUL: oben das
## Preisfenster, darunter der KAMM - eine Mulde mit festen Kerben, in der die gesetzten
## Chips hochkant und halb im Tisch stehen. Reine Anzeige.

const FRAME := 0.18
const HIGH := 0.3
const CORNER := 0.24
const PINS := 6
const GAUGE := 3
## So viele Chips faßt der Kamm - mehr wirft ein Einsatz nie (scene_root.THROW_SALVO_CAP).
const NOTCHES := 8
const NOTCH_PITCH := 0.31
## Einsatz-Modul: quer (Bild-rechts) so breit wie der Kamm samt Fassung; längs so hoch wie der Plot.
const ZONE_WIDE := float(NOTCHES) * NOTCH_PITCH + 0.62
const ZONE_GAP := 0.14
const ZONE_HIGH := 0.1
const PRICE_SHARE := 0.46
const PRICE_MAX := 1.45
const RECESS := 0.96
const WELL := Color(0.055, 0.06, 0.08)
const PLATE := Color(0.03, 0.032, 0.042)
const SCREEN := Color(0.012, 0.014, 0.02)
const SILK := Color(0.5, 0.56, 0.52)
const GAUGE_ON := Color("#50fa7b")
const GAUGE_OFF := Color(0.03, 0.035, 0.045)
const LIGHT_OFF := Color(0.05, 0.055, 0.07)

## Halbe Plot-Maße: x = quer (Welt Z), y = längs (Welt X).
var half := Vector2.ZERO
var _glow: StandardMaterial3D
var _well_glow: StandardMaterial3D
var _lamps: Array[MeshInstance3D] = []
var _lamp_on: StandardMaterial3D
var _lamp_off: StandardMaterial3D
var _price: Label3D
var _price_text := ""

## Wie weit das Einsatz-Modul links über den Plot hinausreicht.
static func reach() -> float:
	return FRAME + ZONE_GAP + ZONE_WIDE

func setup(center: Vector3, plot: Vector2) -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	_lamps.clear()
	_price_text = ""
	global_position = center
	half = plot * 0.5
	_glow = _light(LIGHT_OFF)
	_well_glow = _light(LIGHT_OFF)
	_lamp_on = _light(GAUGE_ON)
	_lamp_off = _light(GAUGE_OFF)
	_build_frame()
	_build_pins()
	_build_zone()
	_build_comb()

func _zone_z() -> float:
	return -(half.x + FRAME + ZONE_GAP + ZONE_WIDE * 0.5)

## Mitte des Kamms (untere Hälfte des Moduls), lokal.
func _seat_local() -> Vector3:
	return Vector3(-half.y * PRICE_SHARE, 0.0, _zone_z())

func _build_frame() -> void:
	var steel := StationParts.steel(ChipFrameView.STEEL, 0.4)
	var along := Vector2(half.y, half.x)
	_ring("Rahmen", along, CORNER, ChipFrameView.collar(-FRAME, 0.0, HIGH, 0.05), steel, Vector3.ZERO)
	var a := -FRAME * 0.66
	var b := -FRAME * 0.34
	_ring("Zustandslicht", along, CORNER, [Vector2(a, HIGH), Vector2(a, HIGH + 0.012),
		Vector2(b, HIGH + 0.012), Vector2(b, HIGH)], _glow, Vector3.ZERO)

func _build_pins() -> void:
	var steel := StationParts.steel(ChipFrameView.STEEL, 0.25)
	var boxes: Array[Transform3D] = []
	var z := half.x + FRAME
	for i in PINS:
		var x := (float(i) - float(PINS - 1) * 0.5) * (half.y * 2.0 / float(PINS))
		boxes.append(StationParts.cube(Vector3(0.26, 0.07, 0.2), Vector3(x, HIGH * 0.62, z + 0.08)))
		boxes.append(StationParts.cube(Vector3(0.26, HIGH * 0.62, 0.07), Vector3(x, HIGH * 0.31, z + 0.185)))
		boxes.append(StationParts.cube(Vector3(0.26, 0.05, 0.2), Vector3(x, 0.025, z + 0.3)))
		if i >= PINS - GAUGE:
			_lamps.append(StationParts.box(self, "Stand%d" % (i - PINS + GAUGE),
				Vector3(0.17, 0.014, 0.12), Vector3(x, HIGH * 0.62 + 0.043, z + 0.08), _lamp_off))
	StationParts.swarm(self, "Beinchen", boxes, steel)

## Das Modul selbst: Stahlkragen, Preisfenster oben, Steg in den Chip.
func _build_zone() -> void:
	var z0 := _zone_z()
	var zone := Vector2(half.y, ZONE_WIDE * 0.5)
	_ring("Modulkragen", zone, 0.2, ChipFrameView.collar(0.0, 0.12, ZONE_HIGH, 0.04),
		StationParts.steel(ChipFrameView.STEEL_DARK, 0.3), Vector3(0.0, 0.0, z0))
	var win := Vector2(half.y * 2.0 * PRICE_SHARE - 0.3, ZONE_WIDE - 0.4)
	var wx := half.y - 0.2 - win.x * 0.5
	StationParts.box(self, "Preisfenster", Vector3(win.x, 0.06, win.y), Vector3(wx, 0.03, z0),
		StationParts.lit(SCREEN))
	_ring("Preisrahmen", win * 0.5, 0.1, ChipFrameView.collar(-0.06, 0.0, 0.09, 0.03),
		StationParts.steel(ChipFrameView.STEEL, 0.3), Vector3(wx, 0.0, z0))
	_price = StationParts.label(self, "Preis", "", Vector3(wx, 0.066, z0), PRICE_MAX, Color.WHITE)
	var bridge := -half.x - FRAME - ZONE_GAP * 0.5
	StationParts.box(self, "Steg", Vector3(0.5, 0.05, ZONE_GAP + 0.06), Vector3(0.0, 0.025, bridge),
		StationParts.steel(ChipFrameView.GOLD, 0.3))
	StationParts.box(self, "StegLicht", Vector3(0.12, 0.012, ZONE_GAP + 0.02),
		Vector3(0.0, 0.056, bridge), _glow)

## KAMM: eine Mulde mit Messing-Kragen und festen Kerben - je Chip ein Platz.
func _build_comb() -> void:
	var at := _seat_local()
	var hole := holder_hole()
	var brass := StationParts.steel(ChipFrameView.GOLD, 0.3)
	# Deckplatte rings um die Mulde
	var boxes: Array[Transform3D] = []
	var top := half.y - 0.1
	var bottom := -half.y + 0.1
	var left := _zone_z() - ZONE_WIDE * 0.5 + 0.1
	var right := _zone_z() + ZONE_WIDE * 0.5 - 0.1
	boxes.append(StationParts.cube(Vector3(top - (at.x + hole.x), 0.02, right - left),
		Vector3((top + at.x + hole.x) * 0.5, 0.01, _zone_z())))
	boxes.append(StationParts.cube(Vector3((at.x - hole.x) - bottom, 0.02, right - left),
		Vector3((bottom + at.x - hole.x) * 0.5, 0.01, _zone_z())))
	boxes.append(StationParts.cube(Vector3(hole.x * 2.0, 0.02, (at.z - hole.y) - left),
		Vector3(at.x, 0.01, (left + at.z - hole.y) * 0.5)))
	boxes.append(StationParts.cube(Vector3(hole.x * 2.0, 0.02, right - (at.z + hole.y)),
		Vector3(at.x, 0.01, (right + at.z + hole.y) * 0.5)))
	StationParts.swarm(self, "Modulplatte", boxes, StationParts.lit(PLATE))
	_ring("Fassung", hole, 0.1, ChipFrameView.collar(-0.14, 0.0, 0.09, 0.04), brass, at)
	var wall := StationParts.steel(ChipFrameView.STEEL_DARK.lightened(0.12), 0.2)
	var t := 0.06
	for side: float in [-1.0, 1.0]:
		StationParts.box(self, "MuldeLang", Vector3(t, RECESS, hole.y * 2.0 + t * 2.0),
			at + Vector3(side * (hole.x + t * 0.5), -RECESS * 0.5, 0.0), wall)
		StationParts.box(self, "MuldeQuer", Vector3(hole.x * 2.0, RECESS, t),
			at + Vector3(0.0, -RECESS * 0.5, side * (hole.y + t * 0.5)), wall)
		StationParts.box(self, "MuldenLicht", Vector3(0.09, 0.02, hole.y * 2.0 - 0.1),
			at + Vector3(side * (hole.x - 0.08), -RECESS + 0.01, 0.0), _well_glow)
	StationParts.box(self, "MuldenBoden", Vector3(hole.x * 2.0, t, hole.y * 2.0),
		at + Vector3(0.0, -RECESS - t * 0.5, 0.0), StationParts.lit(WELL))
	# Zinken an beiden Langseiten trennen die Plätze
	var teeth: Array[Transform3D] = []
	for i in NOTCHES + 1:
		var z := at.z + (float(i) - float(NOTCHES) * 0.5) * NOTCH_PITCH
		for side: float in [-1.0, 1.0]:
			teeth.append(StationParts.cube(Vector3(0.3, 0.14, 0.05),
				Vector3(at.x + side * (hole.x - 0.13), 0.02, z)))
	StationParts.swarm(self, "Kamm", teeth, brass)

## tone = Zustandsfarbe (Alpha 0 = dunkel), share = Stand 0..1 auf den Zähl-Beinchen.
func set_state(tone: Color, share: float) -> void:
	if _glow == null:
		return
	var live := tone.a > 0.0
	_glow.albedo_color = Color(tone.r, tone.g, tone.b) if live else LIGHT_OFF
	_well_glow.albedo_color = Color(tone.r * 0.6, tone.g * 0.6, tone.b * 0.6) if live else LIGHT_OFF
	var lit := int(floor(clampf(share, 0.0, 1.0) * float(GAUGE) + 0.001))
	for i in _lamps.size():
		_lamps[i].material_override = _lamp_on if i < lit else _lamp_off

## Der Einsatz im Preisfenster: kurz groß, lang kleiner und umbrochen.
func set_stake(text: String, tint: Color) -> void:
	if _price == null:
		return
	_price.modulate = tint
	if text == _price_text:
		return
	_price_text = text
	_price.text = text
	# So groß, wie es ins Fenster paßt: ein kurzer Betrag einzeilig, ein langer Einsatz umbrochen.
	var room := Vector2(half.y * 2.0 * PRICE_SHARE - 0.5, ZONE_WIDE - 0.6)
	var tall := PRICE_MAX
	while tall > 0.16:
		var per_line := floorf(room.y / (tall * 0.62))
		if float(text.length()) <= per_line and tall <= room.x:
			break
		var lines := ceilf(float(text.length()) / maxf(per_line, 1.0) * 1.15)
		if per_line >= 6.0 and lines * tall * 1.1 <= room.x:
			break
		tall -= 0.04
	_price.pixel_size = tall / float(StationParts.FONT_SIZE)
	_price.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_price.width = room.y / _price.pixel_size

func price_text() -> String:
	return _price_text

## Mitte des Kamms in der Welt.
func holder_center() -> Vector3:
	return global_position + _seat_local()

## Die halbe Öffnung der Mulde (Welt X, Welt Z) - danach schneidet scene_root das Loch.
func holder_hole() -> Vector2:
	return Vector2(ChipStackView.CHIP_RADIUS + 0.06, float(NOTCHES) * NOTCH_PITCH * 0.5 + 0.04)

## Die Mitte des i-ten Chips: jeder in SEINER Kerbe, gefüllt von links, halb im Tisch.
func chip_seat(index: int, _count: int) -> Vector3:
	var first := -float(NOTCHES - 1) * 0.5 * NOTCH_PITCH
	return holder_center() + Vector3(0.0, 0.0, first + float(mini(index, NOTCHES - 1)) * NOTCH_PITCH)

## Wohin ein Wurfkörper (Ursprung an der Chip-Unterseite) gehört: hochkant, Achse Bild-rechts.
func chip_transform(index: int, count: int) -> Transform3D:
	return Transform3D(Basis(Vector3.RIGHT, PI / 2.0),
		chip_seat(index, count) - Vector3(0.0, 0.0, ChipStackView.CHIP_HEIGHT * 0.5))

func _light(color: Color) -> StandardMaterial3D:
	var material := StationParts.lit(color)
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	return material

func _ring(part: String, ring_half: Vector2, radius: float, profile: Array, material: Material,
		at: Vector3) -> void:
	var body := MeshInstance3D.new()
	body.name = part
	body.mesh = ChipFrameView.ring_mesh(ring_half, radius, profile)
	body.material_override = material
	body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body.position = at
	add_child(body)
