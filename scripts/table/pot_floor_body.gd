class_name PotFloorBody
extends Node3D
## Der TOPF unter dem GLASBODEN der Wurfgrube, der RINGBUS (docs/plan_ringbus.md): das Glas trägt das Bild
## der Anzeige (sunk_floor_skin) und liegt bündig im Graphit-Rahmen des Schachts. Darunter ist die Grube eine
## gestufte Platine: ringsum der KANAL, den die Gems füllen, in der Mitte das tiefere BECKEN mit dem Abfluß, in
## dem die Beute liegt (PotLootBody). Gems fallen aus dem Einlauf auf den Kanal, laufen auf ihm an ihren Platz und
## werden dort in das MultiMesh ihres Schliffs gebacken; das Bett des Kanals sinkt, wenn sie zu hoch liegen. Lokal:
## Ursprung = Mitte der Glasfläche, +X Bild-oben, +Z Bild-rechts. layout ist die gerechnete Lage.

## Die Gems sind über der Grube zu einem Punkt verschmolzen (merge_world): jetzt übernimmt das Licht.
signal merged

## Drei Schliffe, jeder mit eigenem Shader: Brillant „Feuer“, Quarzspitze „Opal-Film“, Rosenschliff „Mondstein“.
const CUT_BRILLIANT := 0
const CUT_QUARTZ := 1
const CUT_ROSE := 2
const CUTS := 3
## Länge eines Schliffs je Größe (Pot.SIZE_…); jedes Gem weicht um ±SIZE_JITTER ab. [U]
const SIZE_LENGTH := {Pot.SIZE_SMALL: 0.72, Pot.SIZE_MEDIUM: 1.35, Pot.SIZE_LARGE: 2.5, Pot.SIZE_PRISM: 3.4}
const SIZE_JITTER := 0.1
## Regenbogen je Farbe: weiß leicht, farbig gedämpft, prismatisch voll aufgedreht.
const SHIMMER := {Pot.COLOR_WHITE: 1.0, Pot.COLOR_SAPPHIRE: 0.6, Pot.COLOR_GOLD: 0.6, Pot.COLOR_PINK: 0.6,
	Pot.COLOR_PRISM: 2.6}
## So viele eines Belegs laufen über den Kanal, der Rest wächst an seinem Platz auf.
const DROP_STREAM_MAX := 120
const STREAM_TIME := 2.2
## So viele Gems wachsen sichtbar auf (der Rest erscheint), so viele gehen einzeln (der Rest vergeht).
const POP_MAX := 160
const MOVE_MAX := 300
## Ausglimmen im Ring: Dauer je Gem und Staffel über alle.
const FADE_TIME := 0.55
const FADE_STAGGER := 0.45
const VANISH_TIME := 0.5
## Plätze der Schwärme je Schliff: gebacken und in Bewegung.
const BAKED_ROOM := Pot.GEM_CAP + 2048
const MOVING_ROOM := 1200
## Der KANAL als Anteil der Mulde (x, z): außen, innen; sein leeres Bett liegt RING_Y unter dem Glas.
const RING_OUTER := Vector2(0.945, 0.965)
const RING_INNER := Vector2(0.525, 0.765)
const RING_Y := -3.7
## Die Goldlippe zwischen Kanal und Becken: Höhe über dem leeren Bett, Dicke als Anteil.
const LIP_HIGH := 0.3
const LIP_WIDE := Vector2(0.025, 0.012)
## Das BECKEN der Beute: sein Boden als Anteil der Mulde und so tief unter dem Glas.
const BASIN_SHARE := Vector2(0.475, 0.74)
const BASIN_Y := -7.4
## Die Kontaktkämme an beiden Rändern des Kanals (Anteil).
const COMB_WIDE := Vector2(0.085, 0.04)
## Jedes Gem nimmt von TRIES Plätzen den tiefsten.
const TRIES := 3
## Plätze auf dem Kanal: gleichmäßig je Bogenlänge, quer zur Mitte hin dichter.
const GOLDEN_SHARE := 0.61803399
const ARC_STEPS := 720
## Raster des Höhenfelds (Bett-lokal, Punkte im Abstand CELL).
const CELL := 0.25
## Die oberste Lage bleibt GAP unter dem Glas.
const GAP := 0.3
## Der Rahmen liegt eine Haaresbreite UNTER dem Glas: der ganze Schacht ist Bildschirm, Kraftfeld und Rand sind bündig.
const RAIL_LIFT := -0.02 - DicePit.FLOOR_DROP
const RIM := DicePit.FLOOR_DROP + RAIL_LIFT
## Liegen die Gems höher als PILE_ROOM, sinkt das Bett um den Überstand: der Kanal ist randvoll, nie übervoll.
const PILE_ROOM := 1.3
const SINK_MAX := 11.0
const SINK_RATE := 2.5
const RIM_STEPS := 96
## Übervoll ab so vielen Gems (dimmt stärker). [U]
const OVERFULL := 4000

const VEIL_IDLE := 0.0
const VEIL_DICE := 0.15
const VEIL_FULL := 0.25
const DIM_RATE := 4.0

const PENDING_HOLD := 3.0
const LEAVE_HOLD := 3.0
const POP_TIME := 0.25
## Ein Gem fällt FALL_DROP lang auf den Kanal und läuft bis zu FALL_RUN lang an seinen Platz.
const FALL_DROP := 0.35
const FALL_RUN := 1.25
const FALL_TIME := FALL_DROP + FALL_RUN
const PIECE_STAGGER := 0.05
const DROP_STAGGER := 0.45
const LANES := 5

## VERSCHMELZEN: Glas auf, die Gems steigen gestaffelt aus der Schale und ziehen über der Mitte
## zu EINEM Punkt zusammen.
const MERGE_GLASS := 0.5
const MERGE_LIFT := Vector2(0.2, 0.9)
const MERGE_STAGGER := 0.35
const MERGE_GATHER := Vector2(0.9, 1.7)
const MERGE_CLOSE := Vector2(1.8, 2.2)
const MERGE_END := 2.3
## So hoch über dem Glas steigen sie, dort ziehen sie zusammen.
const LIFT_TOP := 1.2
const MERGE_POINT := Vector3(0.0, 3.2, 0.0)

## FUMBLE: die verlorenen Gems springen über die Lippe ins Becken und kreisen in den Abfluß.
const DRAIN_TIME := 1.05
const DRAIN_HOP := 0.9
const SHATTER_STAGGER := 0.35
const SHATTER_END := 1.6
## So weit kreisen sie dabei um den Abfluss (Bogenmaß).
const DRAIN_SWIRL := 2.2

const PULSE_TIME := 0.9

const FRAME_COLOR := Color(0.075, 0.08, 0.095)
## Die Platine: Lagen, Kern, Kupfer, Gold, Kanalbett, Becken; MINT ist ihr Licht.
const BOARD_COLOR := Color(0.025, 0.17, 0.115)
const CORE_COLOR := Color(0.1, 0.13, 0.095)
const COPPER_COLOR := Color(0.62, 0.34, 0.16)
const GOLD_COLOR := Color(0.9, 0.66, 0.26)
const BED_COLOR := Color(0.02, 0.075, 0.06)
const COMB_COLOR := Color(0.02, 0.1, 0.075)
const BASIN_COLOR := Color(0.03, 0.22, 0.15)
const BASIN_WALL_COLOR := Color(0.3, 0.2, 0.09)
const MINT := Color(0.3, 1.0, 0.72)
const PATTERN_PLAIN := 0
const PATTERN_TRACES := 1
const PATTERN_PANELS := 2
const PATTERN_COMB := 3
## Das Kraftfeld über der Mulde: dasselbe Glas wie der Schirm der Wett-Gruben.
const FIELD_COLOR := LiftShaftView.GLOW_COLOR
const FIELD_ALPHA := LiftShaftView.COVER_ALPHA
## Das Feld liegt über dem Rahmen und unter dem Glas: es deckt den ganzen Schacht.
const FIELD_DROP := 0.004
## Der EINLAUF in der oberen Wand, so tief unter dem Glas; drei Formen zur Wahl.
const INLET_Y := -0.78
const INLET_HALF_Z := 1.7
const INLET_HIGH := 0.46
## SCHLITZ: flacher Spalt mit Stahllippen; DÜSE: ein kurzes Rohr; NAHT: eine Lichtlinie, aus der sie entstehen.
const INLET_SLOT := 0
const INLET_NOZZLE := 1
const INLET_SEAM := 2
const INLET_NAMES: Array[String] = ["schlitz", "duese", "naht"]
const NOZZLE_RADIUS := 0.5
const NOZZLE_REACH := 0.9
const SEAM_HALF_Z := 2.4
const RING_COLOR := Color(0.8, 0.6, 0.24)
## Der Topf ist weiß wie seine Zählleiste.
const PULSE_COLOR := Color(1.0, 1.0, 1.0)
const ALARM := Color(1.0, 0.25, 0.3)
## Schatten der Würfel im Schacht: höchstens so viele, halbe Breite, Stärke, Höhe, ab der keiner mehr fällt.
const SHADOWS := 6
const SHADOW_RADIUS := 1.35
const SHADOW_DARK := 0.6
const SHADOW_HIGH := 9.0

## Würfelschatten im Schacht (Körper-lokal): je Meter Tiefe versetzt und weicher.
const SHADE_COMMON := """
uniform vec4 dice[6];
float dice_shade(vec3 p) {
	float s = 1.0;
	float below = max(-p.y, 0.0);
	for (int i = 0; i < 6; i++) {
		vec2 c = dice[i].xy + vec2(-0.17, 0.12) * below;
		float r = dice[i].z * (1.0 + below * 0.03);
		s *= 1.0 - dice[i].w * (1.0 - smoothstep(r * 0.55, r * 1.35, length(p.xz - c)));
	}
	return s;
}
"""

## Die Platine: festes Schlüssellicht, Muster nach pattern, nach unten dunkler; strip_y legt ein Licht an eine
## Kante, alarm (0..1) läßt das Becken vom Abfluß her rot glühen. base = Höhe des Netzes im Körper.
const BOARD_SHADER := """
shader_type spatial;
render_mode unshaded, cull_disabled;
uniform vec3 tint : source_color = vec3(0.2);
uniform vec3 accent : source_color = vec3(0.82, 0.62, 0.26);
uniform vec3 light : source_color = vec3(0.3, 1.0, 0.72);
uniform float gloss = 0.3;
uniform float bottom = 0.35;
uniform float depth = 7.2;
uniform int pattern = 0;
uniform float strip_y = 99.0;
uniform float strip_gain = 0.0;
uniform float base = 0.0;
uniform float alarm = 0.0;
varying vec3 at;
varying vec3 wn;
float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
void vertex() { at = VERTEX + vec3(0.0, base, 0.0); wn = NORMAL; }
void fragment() {
	vec3 n = normalize(wn);
	vec3 v = normalize(CAMERA_POSITION_WORLD - (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz);
	vec3 c0 = tint;
	vec3 glow = vec3(0.0);
	float shine = gloss;
	if (pattern == 1) {
		float cell = 0.55;
		float id = floor(UV.x / cell);
		float shift = floor(hash(vec2(id, 3.0)) * 3.0) - 1.0;
		float bend = hash(vec2(id, 7.0));
		float x = fract(UV.x / cell) - 0.5 + shift * 0.18 * smoothstep(bend, bend + 0.15, fract(UV.y * 0.35));
		float line = 1.0 - smoothstep(0.04, 0.09, abs(x));
		float on = step(0.55, hash(vec2(id, 1.0)));
		c0 = mix(c0, c0 * 1.8, line * on);
		float run = fract(UV.y * 0.12 + hash(vec2(id, 5.0)) - TIME * 0.12);
		glow += light * line * on * step(0.8, hash(vec2(id, 9.0))) * (0.2 + smoothstep(0.75, 1.0, run));
	} else if (pattern == 2) {
		c0 *= 0.93 + 0.12 * noise(vec2(UV.x * 0.25, UV.y * 7.0));
		float joint = abs(fract(UV.x / 4.83) - 0.5) * 4.83;
		c0 *= mix(0.35, 1.0, smoothstep(0.02, 0.07, joint));
	} else if (pattern == 3) {
		float metal = 1.0 - smoothstep(0.2, 0.24, abs(fract(UV.x / 0.42) - 0.5));
		c0 = mix(c0, accent * 0.42, metal);
		shine = mix(shine, 0.45, metal);
	}
	vec3 key = normalize(vec3(0.45, 0.85, -0.3));
	float lit = 0.42 + 0.7 * clamp(dot(n, key), 0.0, 1.0);
	vec3 r = reflect(-v, n);
	float env = smoothstep(0.55, 0.98, r.y) * 0.45 + pow(clamp(dot(r, normalize(vec3(0.5, 0.8, -0.5))), 0.0, 1.0), 14.0);
	float deep = clamp(-at.y / depth, 0.0, 1.0);
	float fall = mix(1.0, bottom, pow(deep, 0.8)) * mix(0.55, 1.0, smoothstep(0.0, 0.5, -at.y));
	vec3 c = c0 * lit * fall + (c0 * 0.6 + 0.12) * env * shine * fall;
	float d = strip_y - at.y;
	if (d > -0.05 && strip_y < 90.0) { glow += light * exp(-d * 1.5) * strip_gain * (0.35 + 0.65 * clamp(1.0 - n.y * 0.4, 0.0, 1.0)); }
	float ember = exp(-length(at.xz * vec2(1.0, 0.55)) * 0.42) * smoothstep(-3.0, -5.0, at.y) * 0.9;
	ALBEDO = min(c * dice_shade(at) + glow * (tint * 0.8 + 0.35) + vec3(1.0, 0.25, 0.3) * ember * alarm, vec3(0.96));
}
"""

## Gemeinsam für alle Schliffe: Farbe aus der Instanz (COLOR), Abweichung aus INSTANCE_CUSTOM
## (x Farbton, y Helligkeit, z warm/kühl, w Regenbogen); Ruhelicht bleibt unter der Bloom-Schwelle.
const GEM_COMMON := """
shader_type spatial;
render_mode unshaded, cull_back;
uniform float glow = 0.0;
uniform float in_pit = 0.0;
uniform vec3 pit_at = vec3(0.0);
uniform float floor_at = -3.7;
uniform float peak = 1.0;
uniform float alarm = 0.0;
varying vec4 v_custom;
varying vec3 v_tint;
varying vec3 v_pit;
void vertex() {
	v_custom = INSTANCE_CUSTOM;
	v_tint = COLOR.rgb;
	v_pit = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - pit_at;
}
vec3 hue(float h) { return clamp(abs(fract(h + vec3(0.0, 2.0 / 3.0, 1.0 / 3.0)) * 6.0 - 3.0) - 1.0, 0.0, 1.0); }
float shimmer() { return mix(1.0, v_custom.w, step(0.001, v_custom.w)); }
vec3 finish(vec3 c) {
	c *= mix(vec3(1.0, 0.97, 0.93), vec3(0.93, 0.97, 1.0), v_custom.z) * mix(1.0, v_custom.y, step(0.001, v_custom.y));
	if (in_pit > 0.0) {
		// Der Haufen hat Tiefe: unten und in den Ritzen dunkel und satt, obenauf hell.
		float h = (v_pit.y - floor_at) / max(peak, 0.6);
		c *= mix(0.4, 1.18, smoothstep(0.0, 0.9, h));
		c = mix(vec3(dot(c, vec3(0.3, 0.55, 0.15))), c, 1.25);
		// Einzelne Gems funkeln kurz auf, jedes in seinem Takt.
		float beat = fract(TIME * 0.16 + v_custom.x * 7.31 + v_custom.z * 3.17);
		c += vec3(0.55) * pow(max(1.0 - abs(beat - 0.5) * 22.0, 0.0), 2.0) * step(0.5, h);
		c *= dice_shade(v_pit);
		c = mix(c, c * vec3(1.1, 0.6, 0.6) + vec3(0.4, 0.03, 0.05) * (1.0 - 0.6 * clamp(h, 0.0, 1.0)), alarm * 0.75);
	}
	return clamp(c, vec3(0.0), vec3(0.97)) * (1.0 + glow);
}
"""

## A Brillant „Feuer“: je Facette ein fester Regenbogen-Blitz.
const SHADE_BRILLIANT := """
void fragment() {
	vec3 n = normalize(NORMAL);
	vec3 key = normalize((VIEW_MATRIX * vec4(0.35, 1.0, 0.45, 0.0)).xyz);
	vec3 wn = (INV_VIEW_MATRIX * vec4(n, 0.0)).xyz;
	float facet = clamp(dot(n, key), 0.0, 1.0);
	float fres = 1.0 - clamp(dot(n, VIEW), 0.0, 1.0);
	vec3 fire = hue(fract(dot(wn, vec3(1.7, 2.9, 1.3)) + v_custom.x));
	vec3 c = v_tint * (0.28 + 0.52 * facet);
	c += fire * 0.32 * shimmer() * smoothstep(0.35, 1.0, facet);
	c += vec3(pow(facet, 30.0) * 1.5);
	c += mix(vec3(0.6, 0.7, 0.9), v_tint, 0.5) * fres * 0.22;
	c = mix(c, c * 0.5 + fire * 0.6, clamp(shimmer() - 1.0, 0.0, 0.8));
	ALBEDO = finish(c);
}
"""

## B Quarzspitze „Opal-Film“: Regenbogen nach Blickwinkel an den Kanten.
const SHADE_QUARTZ := """
void fragment() {
	vec3 n = normalize(NORMAL);
	vec3 key = normalize((VIEW_MATRIX * vec4(0.35, 1.0, 0.45, 0.0)).xyz);
	vec3 wn = (INV_VIEW_MATRIX * vec4(n, 0.0)).xyz;
	float facet = clamp(dot(n, key), 0.0, 1.0);
	float fres = 1.0 - clamp(dot(n, VIEW), 0.0, 1.0);
	vec3 iri = hue(fract(fres * 1.4 + dot(wn, vec3(0.6, 0.3, 0.8)) * 0.5 + v_custom.x));
	vec3 base = v_tint * (0.42 + 0.5 * facet);
	float film = clamp((0.1 + 0.4 * fres) * shimmer(), 0.0, 0.9);
	vec3 c = mix(base, base * 0.55 + iri * 0.6, film);
	c += vec3(pow(facet, 26.0) * 1.5);
	ALBEDO = finish(c);
}
"""

## C Rosenschliff „Mondstein“: milchig, kühles Randleuchten.
const SHADE_ROSE := """
void fragment() {
	vec3 n = normalize(NORMAL);
	vec3 key = normalize((VIEW_MATRIX * vec4(0.35, 1.0, 0.45, 0.0)).xyz);
	float facet = clamp(dot(n, key), 0.0, 1.0);
	float fres = 1.0 - clamp(dot(n, VIEW), 0.0, 1.0);
	vec3 c = v_tint * (0.52 + 0.30 * facet) * (1.0 - 0.3 * fres);
	c += mix(vec3(0.45, 0.66, 1.0), v_tint, 0.4) * pow(fres, 1.6) * 0.65;
	c += hue(fract(fres * 0.8 + v_custom.x)) * pow(fres, 3.0) * 0.18 * shimmer();
	vec3 wn = (INV_VIEW_MATRIX * vec4(n, 0.0)).xyz;
	// Nur prismatisch (Schimmer > 1): voller Regenbogen über die ganze Fläche.
	c = mix(c, c * 0.5 + hue(fract(dot(wn, vec3(1.3, 2.1, 0.9)) + fres + v_custom.x)) * 0.6, clamp(shimmer() - 1.0, 0.0, 0.8));
	c += vec3(pow(facet, 12.0) * 0.7);
	ALBEDO = finish(c);
}
"""

var inlet_style := INLET_SLOT
var _inlet: Node3D
var half := Vector2(7.6, 14.28)
var _floor: Node3D
var _depth := -RING_Y
var _depth_to := -RING_Y
var _frame := Rect2()
var _field: MeshInstance3D
var _glass: MeshInstance3D
var _glass_skin: ShaderMaterial
## Stückelung -> Zahl, wie zuletzt gesetzt; _counts sagt, für welche Schlüssel "d:j" Gems bestehen.
var _state: Dictionary = {}
var _counts: Dictionary = {}
var _layout: Dictionary = {}
## Schlüssel -> {key, kind (Stückelung), cut, size, color, custom, mode, to (Bett-lokal), from, t0, dur,
## since, slot (gebacken), turn (Winkel auf dem Kanal)}. Wer geht, bekommt einen neuen Schlüssel ("x…"): Namen kehren nie zurück.
var _visuals: Dictionary = {}
var _serial := 0
## Wartende Einzahlung je Stückelung, älteste zuerst.
var _pending: Dictionary = {}
## Zeit-Schlangen [t, v]: pending, hold, spawn, grow, vanish.
var _queues: Dictionary = {}
var _moving: Dictionary = {}
var _baked: Array[MultiMesh] = []
var _baked_keys: Array = []
var _moving_mm: Array[MultiMesh] = []
var _materials: Array[ShaderMaterial] = []
## Flächen der Platine (die des Betts sinken mit), und die Würfelschatten (x, z, Radius, Stärke).
var _boards: Array[ShaderMaterial] = []
var _bed_boards: Array[ShaderMaterial] = []
var _shadows := PackedVector4Array()
## Höhenfeld der Gems über dem Bett (Punkte grid_dims).
var _heights := PackedFloat32Array()
var _dims := Vector2i.ONE
var _peak := 0.0
var _heights_stale := false
var _clock := 0.0
var _ring_material: StandardMaterial3D
var _dim := 0.0
var _dim_to := 0.0
var _cover := 0.0
var _cover_to := 0.0
var _last_drop := -100.0
var _merge := {}
## Offenes Glas, durch das die Beute beim Nehmen steigt ({t0, dur}).
var _opening := {}
var _shatter := {}
var _pulse := -100.0
var _glint := -100.0
var _busy := false
var _settled := false

# --- Aufbau --------------------------------------------------------------------------------

## half_size = halbe Mulde (x Bild-oben, z Bild-rechts); skin = sunk_floor_skin(); frame = der
## ganze Schacht (lokal, x und z): zwischen ihm und der Mulde liegt der Graphit-Rahmen.
func setup(half_size: Vector2, skin: ShaderMaterial = null, frame := Rect2()) -> void:
	half = half_size
	_frame = frame
	_glass_skin = skin
	for child in get_children():
		child.free()
	_visuals.clear()
	_moving.clear()
	_dims = grid_dims(half)
	_heights = PackedFloat32Array()
	_heights.resize(_dims.x * _dims.y)
	_glass = MeshInstance3D.new()
	_glass.name = "PitFloor"
	var plane := PlaneMesh.new()
	plane.size = frame.size if frame.has_area() else Vector2(half.x, half.y) * 2.0 + Vector2.ONE * 0.2
	_glass.mesh = plane
	_glass.material_override = skin
	_glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_glass)
	_boards.clear()
	_bed_boards.clear()
	_shadows = PackedVector4Array()
	_shadows.resize(SHADOWS)
	_build_shell()
	_build_bed()
	_build_swarms()
	_state = normalize({})
	_settled = false
	_depth = -RING_Y
	_depth_to = _depth
	_write_floor()
	_write_shadows()
	settle_hard()

## Je Schliff ein Material, ein gebackener Schwarm (am Bett, sinkt mit) und einer für Bewegtes.
func _build_swarms() -> void:
	_materials.clear()
	_baked.clear()
	_baked_keys.clear()
	_moving_mm.clear()
	var low := Vector3(-half.x - 1.0, -2.0, -half.y - 1.0)
	for cut in CUTS:
		var material := cut_material(cut)
		material.set_shader_parameter("in_pit", 1.0)
		_materials.append(material)
		_baked.append(_swarm("Gems_%d" % cut, cut, material, BAKED_ROOM, _floor,
			AABB(low, Vector3(half.x * 2.0 + 2.0, SINK_MAX + 8.0, half.y * 2.0 + 2.0))))
		_baked_keys.append([] as Array[String])
		_moving_mm.append(_swarm("Fliegend_%d" % cut, cut, material, MOVING_ROOM, self,
			AABB(Vector3(-half.x - 2.0, RING_Y - SINK_MAX - 4.0, -half.y - 2.0),
				Vector3(half.x * 2.0 + 4.0, SINK_MAX - RING_Y + MERGE_POINT.y + 8.0, half.y * 2.0 + 4.0))))

func _swarm(part: String, cut: int, material: Material, room: int, parent: Node, box: AABB) -> MultiMesh:
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.use_colors = true
	multi.use_custom_data = true
	multi.mesh = cut_mesh(cut)
	multi.instance_count = room
	multi.visible_instance_count = 0
	var node := MultiMeshInstance3D.new()
	node.name = part
	node.multimesh = multi
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.custom_aabb = box
	parent.add_child(node)
	return multi

func _ready() -> void:
	if _glass == null:
		setup(half)

## Ein Material der Platine; bed = es liegt auf dem sinkenden Bett.
func _board(tint: Color, pattern := PATTERN_PLAIN, gloss := 0.3, bottom := 0.35, bed := false) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = _board_shader()
	m.set_shader_parameter("tint", tint)
	m.set_shader_parameter("pattern", pattern)
	m.set_shader_parameter("gloss", gloss)
	m.set_shader_parameter("bottom", bottom)
	m.set_shader_parameter("accent", GOLD_COLOR)
	m.set_shader_parameter("light", MINT)
	(_bed_boards if bed else _boards).append(m)
	return m

## Was steht: die Lagen der Platine, die Goldlippe, das Becken mit dem Abfluß, der Rahmen und der Einlauf.
func _build_shell() -> void:
	var board := _board(BOARD_COLOR, PATTERN_TRACES, 0.35, 0.65)
	var core := _board(CORE_COLOR, PATTERN_PLAIN, 0.1, 0.6)
	var copper := _board(COPPER_COLOR, PATTERN_PLAIN, 0.6, 0.85)
	var gold := _board(GOLD_COLOR, PATTERN_PLAIN, 0.9, 0.95)
	var step := Vector2(0.972, 0.982)
	var step_y := -1.7
	var o := RING_OUTER
	var i := RING_INNER
	_turned("Schale", [Vector3(1.0, 1.0, RIM), Vector3(1.0, 1.0, step_y)], core)
	_turned("Lage", [Vector3(1.0, 1.0, step_y), Vector3(step.x, step.y, step_y)], board)
	_turned("Saum", [Vector3(step.x + 0.012, step.y + 0.006, step_y + 0.012), Vector3(step.x, step.y, step_y + 0.012)], gold)
	_turned("Kern", [Vector3(step.x, step.y, step_y), Vector3(step.x, step.y, RING_Y)], core)
	for wall: Array in [[Vector2.ONE, RIM], [step, step_y]]:
		var share: Vector2 = wall[0] - Vector2(0.003, 0.002)
		for drop: float in [0.35, 0.75]:
			_turned("Kupfer", [Vector3(share.x, share.y, float(wall[1]) - drop), Vector3(share.x, share.y, float(wall[1]) - drop - 0.07)], copper)
	_turned("Kanalrand", [Vector3(step.x, step.y, RING_Y), Vector3(o.x, o.y, RING_Y), Vector3(o.x, o.y, RING_Y - SINK_MAX)], gold)
	var lip := i - LIP_WIDE
	_turned("Kanallippe", [Vector3(i.x, i.y, RING_Y - SINK_MAX), Vector3(i.x, i.y, RING_Y + LIP_HIGH),
		Vector3(lip.x, lip.y, RING_Y + LIP_HIGH), Vector3(lip.x, lip.y, RING_Y - 0.1)], gold)
	var basin := _board(BASIN_WALL_COLOR, PATTERN_PANELS, 0.8, 0.6)
	basin.set_shader_parameter("strip_y", RING_Y)
	basin.set_shader_parameter("strip_gain", 0.4)
	_turned("Becken", [Vector3(lip.x, lip.y, RING_Y), Vector3(BASIN_SHARE.x, BASIN_SHARE.y, BASIN_Y)], basin)
	_turned("Beckenboden", [Vector3(BASIN_SHARE.x, BASIN_SHARE.y, BASIN_Y), Vector3(0.001, 0.001, BASIN_Y)],
		_board(BASIN_COLOR, PATTERN_TRACES, 0.2, 0.8))
	var oval := Basis.from_scale(Vector3(1.0, 0.5, 1.5))
	var ring := TorusMesh.new()
	ring.inner_radius = 0.42
	ring.outer_radius = 0.6
	_flat("Abflussring", ring, gold).transform = Transform3D(oval, Vector3(0.0, BASIN_Y + 0.03, 0.0))
	var hole := CylinderMesh.new()
	hole.top_radius = 0.44
	hole.bottom_radius = 0.44
	hole.height = 0.02
	_flat("Abfluss", hole, StationParts.lit(Color(0.006, 0.007, 0.009))).transform = Transform3D(oval, Vector3(0.0, BASIN_Y + 0.03, 0.0))
	if _frame.has_area():
		var graphite := StationParts.lit(FRAME_COLOR)
		graphite.cull_mode = BaseMaterial3D.CULL_DISABLED
		_flat("Rahmen", rail_mesh(half, _frame), graphite)
	_ring_material = StationParts.lit(RING_COLOR * 0.75)
	_trim("Messinglippe", rim_points(half), [Vector2(-0.14, RIM + 0.004), Vector2(-0.11, RIM + 0.012),
		Vector2(0.05, RIM + 0.012), Vector2(0.1, RIM - 0.05)])
	_flat("Glaskante", trim_mesh(rim_points(half), [Vector2(-0.06, RIM + 0.014), Vector2(0.05, RIM + 0.014)]),
		StationParts.lit(FIELD_COLOR * 0.9))
	_build_field()
	_build_inlet()

## Das Bett des Kanals: Kontaktkämme an beiden Rändern, dazwischen die Bahn; es sinkt mit den Gems.
func _build_bed() -> void:
	_floor = Node3D.new()
	_floor.name = "Bett"
	add_child(_floor)
	var comb := _board(COMB_COLOR, PATTERN_COMB, 0.3, 0.95, true)
	var o := RING_OUTER
	var i := RING_INNER
	var a := o - COMB_WIDE
	var b := i + COMB_WIDE
	_turned("Kamm", [Vector3(o.x, o.y, 0.0), Vector3(a.x, a.y, 0.0)], comb, _floor)
	_turned("Bahn", [Vector3(a.x, a.y, 0.0), Vector3(b.x, b.y, 0.0)], _board(BED_COLOR, PATTERN_PLAIN, 0.25, 0.95, true), _floor)
	_turned("Kamm", [Vector3(b.x, b.y, 0.0), Vector3(i.x, i.y, 0.0)], comb, _floor)

func _turned(part: String, rows: Array[Vector3], material: Material, parent: Node = null) -> void:
	_flat(part, turned_mesh(half, rows), material, parent)

func _write_floor() -> void:
	if _floor != null:
		_floor.position = Vector3(0.0, -_depth, 0.0)
	for bed in _bed_boards:
		bed.set_shader_parameter("base", -_depth)
	for material in _materials:
		material.set_shader_parameter("floor_at", -_depth)

func _write_shadows() -> void:
	for material: ShaderMaterial in _boards + _bed_boards + _materials:
		material.set_shader_parameter("dice", _shadows)

## Die Würfel über dem Glas (Welt) werfen Schatten in den Schacht; je höher, desto blasser. Je Bild gerufen.
func set_dice(at: Array[Vector3]) -> void:
	var next := PackedVector4Array()
	next.resize(SHADOWS)
	for i in mini(at.size(), SHADOWS):
		var p := to_local(at[i])
		next[i] = Vector4(p.x, p.z, SHADOW_RADIUS, SHADOW_DARK * clampf(1.0 - p.y / SHADOW_HIGH, 0.0, 1.0))
	if next == _shadows:
		return
	_shadows = next
	_write_shadows()

func dice_shadows() -> int:
	var n := 0
	for s in _shadows:
		if s.w > 0.0:
			n += 1
	return n

func _flat(part: String, mesh: Mesh, material: Material, parent: Node = null) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.name = part
	node.mesh = mesh
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	(parent if parent != null else self).add_child(node)
	return node

## Das Kraftfeld: eine fast klare, leuchtende Scheibe knapp unter dem Glas, das die Anzeige trägt.
func _build_field() -> void:
	var glass := StandardMaterial3D.new()
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.albedo_color = Color(FIELD_COLOR.r * 0.5, FIELD_COLOR.g * 0.5, FIELD_COLOR.b * 0.5, FIELD_ALPHA)
	glass.roughness = 0.25
	glass.emission_enabled = true
	glass.emission = FIELD_COLOR
	glass.emission_energy_multiplier = LiftShaftView.COVER_EMISSION_ENERGY
	glass.cull_mode = BaseMaterial3D.CULL_DISABLED
	glass.render_priority = -2
	var points := rim_points(half)
	if _frame.has_area():
		points = PackedVector2Array([_frame.position, Vector2(_frame.end.x, _frame.position.y), _frame.end,
			Vector2(_frame.position.x, _frame.end.y)])
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in points.size():
		var b := points[(i + 1) % points.size()]
		for p: Vector2 in [Vector2.ZERO, points[i], b]:
			st.set_normal(Vector3.UP)
			st.add_vertex(Vector3(p.x, -FIELD_DROP, p.y))
	_field = _flat("Kraftfeld", st.commit(), glass)

## Wechselt die Form des Einlaufs (INLET_…); baut nur ihn neu.
func set_inlet_style(style: int) -> void:
	inlet_style = clampi(style, INLET_SLOT, INLET_SEAM)
	if _inlet != null:
		_inlet.free()
	_build_inlet()

## Der Einlauf in der oberen Wand, in der Form inlet_style.
func _build_inlet() -> void:
	_inlet = Node3D.new()
	_inlet.name = "Einlauf"
	add_child(_inlet)
	var wall := inlet_point().x
	var steel := StationParts.steel(Color(0.42, 0.44, 0.48), 0.3)
	var dark := StationParts.lit(Color(0.01, 0.01, 0.012))
	match inlet_style:
		INLET_SLOT:
			var wide := INLET_HALF_Z * 2.0
			StationParts.box(_inlet, "Mund", Vector3(0.04, INLET_HIGH, wide), Vector3(wall - 0.06, INLET_Y, 0.0), dark)
			for side: float in [-1.0, 1.0]:
				StationParts.box(_inlet, "Lippe", Vector3(0.12, 0.06, wide + 0.24),
					Vector3(wall - 0.08, INLET_Y + side * (INLET_HIGH * 0.5 + 0.03), 0.0), steel)
			StationParts.box(_inlet, "Licht", Vector3(0.03, 0.03, wide - 0.2),
				Vector3(wall - 0.1, INLET_Y + INLET_HIGH * 0.5 - 0.06, 0.0), StationParts.lit(FIELD_COLOR * 0.8))
		INLET_NOZZLE:
			var axis := Basis(Vector3.BACK, PI * 0.5)
			var pipe := CylinderMesh.new()
			pipe.top_radius = NOZZLE_RADIUS
			pipe.bottom_radius = NOZZLE_RADIUS * 1.25
			pipe.height = NOZZLE_REACH + 0.4
			pipe.radial_segments = 28
			var n_pipe := _flat("Rohr", pipe, steel, _inlet)
			n_pipe.transform = Transform3D(axis, Vector3(wall - (NOZZLE_REACH - 0.4) * 0.5, INLET_Y, 0.0))
			var tip := wall - NOZZLE_REACH
			var mouth := CylinderMesh.new()
			mouth.top_radius = NOZZLE_RADIUS * 0.78
			mouth.bottom_radius = NOZZLE_RADIUS * 0.78
			mouth.height = 0.02
			var n_mouth := _flat("Mund", mouth, dark, _inlet)
			n_mouth.transform = Transform3D(axis, Vector3(tip - 0.012, INLET_Y, 0.0))
			var ring := TorusMesh.new()
			ring.inner_radius = NOZZLE_RADIUS * 0.8
			ring.outer_radius = NOZZLE_RADIUS * 0.98
			var n_ring := _flat("Licht", ring, StationParts.lit(FIELD_COLOR * 0.85), _inlet)
			n_ring.transform = Transform3D(axis, Vector3(tip - 0.02, INLET_Y, 0.0))
		INLET_SEAM:
			StationParts.box(_inlet, "Licht", Vector3(0.03, 0.06, SEAM_HALF_Z * 2.0), Vector3(wall - 0.05, INLET_Y, 0.0),
				StationParts.lit(FIELD_COLOR))
			var haze := ShaderMaterial.new()
			haze.shader = _haze_shader()
			haze.set_shader_parameter("tint", FIELD_COLOR)
			var quad := QuadMesh.new()
			quad.size = Vector2(SEAM_HALF_Z * 2.0 + 1.6, 1.4)
			var n_quad := _flat("Schein", quad, haze, _inlet)
			n_quad.transform = Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(wall - 0.07, INLET_Y, 0.0))

static var _haze_res: Shader

## Ein weicher Lichtschein um die Naht: zur Mitte und Linie hin heller, additiv.
static func _haze_shader() -> Shader:
	if _haze_res == null:
		_haze_res = Shader.new()
		_haze_res.code = """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled;
uniform vec4 tint : source_color = vec4(1.0);
void fragment() {
	float across = 1.0 - abs(UV.y * 2.0 - 1.0);
	float along = 1.0 - pow(abs(UV.x * 2.0 - 1.0), 3.0);
	ALBEDO = tint.rgb * pow(across, 3.0) * along * 0.45;
}
"""
	return _haze_res

## Wo der Einlauf in der oberen Wand sitzt (Körper-lokal).
func inlet_point() -> Vector3:
	return Vector3(half.x, INLET_Y, 0.0)

## Wo ein Gem seiner Bahn lane erscheint und wohin er losrollt (Körper-lokal): [Lage, Richtung].
func inlet_launch(lane: int, seed: int) -> Array:
	var wall := inlet_point()
	match inlet_style:
		INLET_NOZZLE:
			var at := wall + Vector3(-NOZZLE_REACH - 0.8, 0.0, _rand(seed, 3) * 0.3)
			return [at, Vector3(-1.0, -0.15, _rand(seed, 5) * 0.25).normalized()]
		INLET_SEAM:
			var span := (float(lane) / float(LANES - 1) - 0.5) * 2.0 * (SEAM_HALF_Z - 0.6)
			return [wall + Vector3(-0.8, 0.0, span), Vector3(-0.6, -0.4, _rand(seed, 5) * 0.2).normalized()]
	var lane_z := (float(lane) / float(LANES - 1) - 0.5) * 2.0 * (INLET_HALF_Z - 0.6)
	return [wall + Vector3(-0.9, 0.0, lane_z), Vector3(-1.0, 0.0, _rand(seed, 5) * 0.3).normalized()]

func _trim(part: String, points: PackedVector2Array, profile: Array) -> void:
	var node := MeshInstance3D.new()
	node.name = part
	node.mesh = trim_mesh(points, profile)
	node.material_override = _ring_material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)

static var _cut_shaders: Array[Shader] = []
static var _cut_meshes: Array[ArrayMesh] = []
static var _board_shader_res: Shader

## Das Netz eines Schliffs in Einheitsgröße (Länge 1); die Größe steckt in der Instanz.
static func cut_mesh(cut: int) -> ArrayMesh:
	if _cut_meshes.is_empty():
		_cut_meshes = [_brilliant(), _quartz(), _rose()] as Array[ArrayMesh]
	return _cut_meshes[clampi(cut, 0, CUTS - 1)]

## Ein eigenes Material des Schliffs (auch für die Probe an der Zählleiste).
static func cut_material(cut: int) -> ShaderMaterial:
	if _cut_shaders.is_empty():
		for code: String in [SHADE_BRILLIANT, SHADE_QUARTZ, SHADE_ROSE]:
			var shader := Shader.new()
			shader.code = GEM_COMMON.replace("varying vec4 v_custom;", SHADE_COMMON + "varying vec4 v_custom;") + code
			_cut_shaders.append(shader)
	var material := ShaderMaterial.new()
	material.shader = _cut_shaders[clampi(cut, 0, CUTS - 1)]
	return material

## Die Farbe einer Stückelung, gedämpft unter die Bloom-Schwelle; nur Pulse gehen darüber.
static func gem_tint(denom: int) -> Color:
	var c := PotReadoutView.tint(denom)
	var top := maxf(c.r, maxf(c.g, c.b))
	if top > 0.0:
		c = Color(c.r / top, c.g / top, c.b / top)
	return Color(c.r * 0.9, c.g * 0.9, c.b * 0.9, 1.0)

## Wie ein Gem aussieht, fest aus seinem Schlüssel "d:j": Schliff, Größe, Farbe, Abweichung.
static func gem_look(key: String) -> Dictionary:
	var denom := int(key.get_slice(":", 0))
	var seed := absi(hash(key))
	var size_class := int(Pot.SIZE_OF.get(denom, Pot.SIZE_SMALL))
	var color := int(Pot.COLOR_OF.get(denom, Pot.COLOR_WHITE))
	var length := float(SIZE_LENGTH[size_class]) * (1.0 + _rand(seed, 24) * 2.0 * SIZE_JITTER)
	return {"kind": denom, "cut": seed % CUTS, "size_class": size_class, "size": length,
		"color": gem_tint(denom), "custom": Color(_rand(seed, 21) + 0.5, 0.88 + 0.22 * (_rand(seed, 22) + 0.5),
			_rand(seed, 23) + 0.5, float(SHIMMER[color]))}

static func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, center := Vector3.ZERO) -> void:
	var n := (b - a).cross(c - a).normalized()
	if n.dot((a + b + c) / 3.0 - center) < 0.0:
		n = -n
		var t := b
		b = c
		c = t
	for v: Vector3 in [a, c, b]:
		st.set_normal(n)
		st.add_vertex(v)

static func _ring(count: int, radius: float, y: float, offset: float) -> Array[Vector3]:
	var out: Array[Vector3] = []
	for i in count:
		var a := TAU * (float(i) + offset) / float(count)
		out.append(Vector3(cos(a) * radius, y, sin(a) * radius))
	return out

## Rund-Brillant: Tafel, Krone, Pavillon, Durchmesser 1.
static func _brilliant() -> ArrayMesh:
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
static func _quartz() -> ArrayMesh:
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
static func _rose() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var drop := 0.14
	var base := _ring(6, 0.45, -drop, 0.0)
	var band := _ring(6, 0.45, 0.08 - drop, 0.0)
	var dome := _ring(6, 0.3, 0.24 - drop, 0.5)
	var apex := Vector3(0, 0.34 - drop, 0)
	var bottom := Vector3(0, -drop, 0)
	for i in 6:
		var j := (i + 1) % 6
		_tri(st, bottom, base[i], base[j])
		_tri(st, base[i], base[j], band[j])
		_tri(st, base[i], band[j], band[i])
		_tri(st, band[i], band[j], dome[i])
		_tri(st, dome[i], dome[j], band[j])
		_tri(st, apex, dome[i], dome[j])
	return st.commit()

## Ein Profil aus Stufen (Anteil x, Anteil z, Höhe), um das Oval der Mulde gedreht; jede Stufe hat harte Kanten.
static func turned_mesh(half_size: Vector2, rows: Array[Vector3]) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rim := rim_points(half_size)
	var n := rim.size()
	var arc := PackedFloat32Array([0.0])
	for i in n:
		arc.append(arc[i] + rim[i].distance_to(rim[(i + 1) % n]))
	# Der Umfang wird auf ganze Musterteile gestreckt, sonst klafft eine Naht.
	var fit := 57.96 / arc[n]
	var v := 0.0
	for k in rows.size() - 1:
		var a := rows[k]
		var b := rows[k + 1]
		var wide := Vector2((a.y - b.y) * 9.0, a.z - b.z).length()
		for i in n:
			var quad: Array = []
			for e: Array in [[i, a, 0.0], [i + 1, a, 0.0], [i + 1, b, wide], [i, b, wide]]:
				var at := int(e[0])
				var p := rim[at % n]
				var row: Vector3 = e[1]
				var ahead := rim[(at + 1) % n] - rim[(at + n - 1) % n]
				var down := Vector3(p.x * (b.x - a.x), b.z - a.z, p.y * (b.y - a.y)).normalized()
				var normal := Vector3(ahead.x, 0.0, ahead.y).normalized().cross(down).normalized()
				if normal.dot(Vector3(-p.x, 6.0, -p.y)) < 0.0:
					normal = -normal
				quad.append([Vector3(p.x * row.x, row.z, p.y * row.y), normal, Vector2(arc[at] * fit, v + float(e[2]))])
			for q: int in [0, 1, 2, 0, 2, 3]:
				st.set_normal(quad[q][1])
				st.set_uv(quad[q][2])
				st.add_vertex(quad[q][0])
		v += wide
	return st.commit()

## Der Rahmen als flacher Ring auf Randhöhe: vom runden Rand der Mulde bis an den eckigen Schacht.
static func rail_mesh(half_size: Vector2, frame: Rect2) -> ArrayMesh:
	var rim := rim_points(half_size)
	var box := frame.grow(0.05)
	var outer := PackedVector2Array()
	for p in rim:
		var t := INF
		if absf(p.x) > 0.0001:
			t = minf(t, ((box.end.x if p.x > 0.0 else box.position.x)) / p.x)
		if absf(p.y) > 0.0001:
			t = minf(t, ((box.end.y if p.y > 0.0 else box.position.y)) / p.y)
		outer.append(p * maxf(t, 1.0))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := rim.size()
	for i in n:
		var j := (i + 1) % n
		var flat: Array[Vector2] = [rim[i], rim[j], outer[j], rim[i], outer[j], outer[i]]
		# Wechselt die Außenkante, füllt ein Dreieck die Ecke des Schachts.
		if not is_equal_approx(outer[i].x, outer[j].x) and not is_equal_approx(outer[i].y, outer[j].y):
			var on_x := outer[i] if is_equal_approx(absf(outer[i].x - box.get_center().x), box.size.x * 0.5) else outer[j]
			var on_z := outer[j] if on_x == outer[i] else outer[i]
			flat.append_array([outer[i], outer[j], Vector2(on_x.x, on_z.y)])
		for p in flat:
			st.set_normal(Vector3.UP)
			st.add_vertex(Vector3(p.x, RIM, p.y))
	return st.commit()

static func _board_shader() -> Shader:
	if _board_shader_res == null:
		_board_shader_res = Shader.new()
		_board_shader_res.code = BOARD_SHADER.replace("varying vec3 at;", SHADE_COMMON + "varying vec3 at;")
	return _board_shader_res

# --- Die Grube (rein) ------------------------------------------------------------------------------

## Wie weit außen ein Punkt liegt: 0 in der Mitte, 1 auf dem Rand (das Oval von half_size).
static func rho_of(at: Vector2, half_size: Vector2) -> float:
	var p := at.abs() / half_size
	return pow(pow(p.x, DicePit.OPEN_POWER) + pow(p.y, DicePit.OPEN_POWER), 1.0 / DicePit.OPEN_POWER)

## Liegt ein Punkt (x, z) auf dem Kanal?
static func on_ring(at: Vector2, half_size: Vector2) -> bool:
	return rho_of(at, half_size * RING_OUTER) <= 1.0 and rho_of(at, half_size * RING_INNER) >= 1.0

## So tief liegt das Bett unter Gems dieser Höhe.
static func depth_for_peak(peak: float) -> float:
	return -RING_Y + clampf(peak - PILE_ROOM, 0.0, SINK_MAX)

static var _arc_half := Vector2.ZERO
static var _arc := PackedVector2Array()

## Der Rand der Mulde bei s (0..1), gleichmäßig je Bogenlänge.
static func _rim_at(half_size: Vector2, s: float) -> Vector2:
	if _arc_half != half_size:
		_arc_half = half_size
		_arc = PackedVector2Array()
		var rim := rim_points(half_size)
		var around := 0.0
		for i in rim.size():
			around += rim[i].distance_to(rim[(i + 1) % rim.size()])
		var walked := 0.0
		for i in rim.size():
			var a := rim[i]
			var b := rim[(i + 1) % rim.size()]
			var span := a.distance_to(b)
			while _arc.size() < ARC_STEPS and around * float(_arc.size()) / float(ARC_STEPS) <= walked + span:
				_arc.append(a.lerp(b, clampf((around * float(_arc.size()) / float(ARC_STEPS) - walked) / span, 0.0, 1.0)))
			walked += span
	return _arc[int(fposmod(s, 1.0) * float(_arc.size())) % _arc.size()]

## Winkel eines Punkts auf dem Kanal: 0 unter dem Einlauf, ± PI gegenüber.
static func turn_of(at: Vector2, half_size: Vector2) -> float:
	return atan2(at.y / half_size.y, at.x / half_size.x)

## Der Punkt des Kanals beim Winkel turn, quer beim Anteil across (0 innen, 1 außen).
static func ring_at(turn: float, across: float, half_size: Vector2) -> Vector2:
	var dir := Vector2(cos(turn), sin(turn))
	return dir / rho_of(dir, Vector2.ONE) * half_size * RING_INNER.lerp(RING_OUTER, across)

# --- Zustand und Lage (rein) ---------------------------------------------------------------------

## state wie GameRun.pot_state() (gems: Stückelung -> Zahl) oder die Zahlen direkt.
static func normalize(state: Dictionary) -> Dictionary:
	return PotReadoutView.counts_of(state)

## Platz i auf dem Kanal für ein Gem der Länge length: fest gewürfelt, große liegen mittig.
static func ring_spot(i: int, half_size: Vector2, length: float) -> Vector2:
	var wide := (RING_OUTER.x - RING_INNER.x) * half_size.x
	var free := 0.5 - clampf(length * 0.42 / wide, 0.1, 0.5)
	var across := 0.5 + (_rand(i, 8) + _rand(i, 9)) * free
	return _rim_at(half_size, float(i) * GOLDEN_SHARE) * RING_INNER.lerp(RING_OUTER, across)

## Punkte des Höhenfelds je Achse: es spannt die ganze Mulde.
static func grid_dims(half_size: Vector2) -> Vector2i:
	return Vector2i(int(ceil(half_size.x * 2.0 / CELL)) + 1, int(ceil(half_size.y * 2.0 / CELL)) + 1)

static func _grid_index(at: Vector2, dims: Vector2i) -> Vector2i:
	return Vector2i(clampi(roundi(at.x / CELL + float(dims.x - 1) * 0.5), 0, dims.x - 1),
		clampi(roundi(at.y / CELL + float(dims.y - 1) * 0.5), 0, dims.y - 1))

## Höhe der Gems über dem Bett am nächsten Punkt.
static func pile_height(heights: PackedFloat32Array, dims: Vector2i, at: Vector2) -> float:
	var g := _grid_index(at, dims)
	return heights[g.y * dims.x + g.x]

## Hebt das Feld im Kreis r um at auf h (mindestens den nächsten Punkt).
static func stamp(heights: PackedFloat32Array, dims: Vector2i, at: Vector2, r: float, h: float) -> void:
	var c := _grid_index(at, dims)
	var reach := int(ceil(r / CELL))
	for k in range(maxi(0, c.y - reach), mini(dims.y - 1, c.y + reach) + 1):
		for i in range(maxi(0, c.x - reach), mini(dims.x - 1, c.x + reach) + 1):
			var p := Vector2((float(i) - float(dims.x - 1) * 0.5) * CELL, (float(k) - float(dims.y - 1) * 0.5) * CELL)
			if (i == c.x and k == c.y) or p.distance_squared_to(at) <= r * r:
				heights[k * dims.x + i] = maxf(heights[k * dims.x + i], h)

## Legt ein Gem der Länge length auf das Feld (Bett-lokal) und hebt es dort; seed wählt Platz und
## Lage.
static func place(heights: PackedFloat32Array, dims: Vector2i, half_size: Vector2, seed: int, length: float) -> Transform3D:
	var at := Vector2.ZERO
	var base := INF
	for c in TRIES:
		var spot := ring_spot(seed * TRIES + c, half_size, length)
		var h := pile_height(heights, dims, spot)
		if h < base:
			base = h
			at = spot
	var turn := Vector3(_rand(seed, 1), _rand(seed, 2), _rand(seed, 3)) * TAU
	var basis := Basis.from_euler(turn).scaled(Vector3.ONE * length)
	stamp(heights, dims, at, length * 0.45, base + length * 0.38)
	return Transform3D(basis, Vector3(at.x, base + length * 0.2, at.y))

## Die ganze Lage: {pieces: key -> {kind (Stückelung), cut, xf (Körper-lokal), lie (Bett-lokal)}, heights,
## peak, top, depth, shown, total, overfull}. Die Stückelungen mischen sich: Gem j von n liegt in der
## Lege-Folge bei (j + ½) / n.
static func layout(state: Dictionary, half_size: Vector2) -> Dictionary:
	var dims := grid_dims(half_size)
	var heights := PackedFloat32Array()
	heights.resize(dims.x * dims.y)
	var order := PackedInt64Array()
	var total := 0
	for di in Pot.DENOMS.size():
		var n := int(state.get(Pot.DENOMS[di], 0))
		total += n
		for j in n:
			order.append(int((float(j) + 0.5) / float(n) * 1e7) * 16 + di)
	order.sort()
	var pieces := {}
	var peak := 0.0
	for entry in order:
		var di := entry % 16
		var d := Pot.DENOMS[di]
		var n := int(state.get(d, 0))
		var j := int(float(entry / 16) / 1e7 * float(n))
		var key := "%d:%d" % [d, j]
		var look := gem_look(key)
		var lie := place(heights, dims, half_size, absi(hash(key)) % 1000003, float(look["size"]))
		peak = maxf(peak, lie.origin.y + float(look["size"]) * 0.38)
		pieces[key] = {"kind": d, "cut": int(look["cut"]), "lie": lie}
	var depth := depth_for_peak(peak)
	for key: String in pieces:
		var lie: Transform3D = pieces[key]["lie"]
		pieces[key]["xf"] = Transform3D(lie.basis, lie.origin + Vector3(0.0, -depth, 0.0))
	return {"pieces": pieces, "heights": heights, "peak": peak, "top": peak - depth, "depth": depth,
		"shown": total, "total": total, "overfull": total >= OVERFULL}

## Fester Pseudo-Zufall (-0.5..0.5) aus Index und Kanal.
static func _rand(a: int, b: int) -> float:
	return fposmod(sin(float(a) * 12.9898 + float(b) * 78.233) * 43758.5453, 1.0) - 0.5

## Ein Topf vom Wert value, gestückelt wie eine Einzahlung (Proben, Tests).
static func sample_state(value: int, seed := 7) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	return {"gems": Pot.split(value, rng)}

## Der Rand als Punktkette (x Bild-oben, y Bild-rechts): das Oval der Mulde.
static func rim_points(half_size: Vector2) -> PackedVector2Array:
	var out := PackedVector2Array()
	for k in RIM_STEPS:
		var a := TAU * float(k) / float(RIM_STEPS)
		var dir := Vector2(cos(a), sin(a))
		out.append(dir / rho_of(dir, half_size))
	return out

## Ein Saum längs einer Punktkette; profile = (nach innen, Höhe) je Kante.
static func trim_mesh(points: PackedVector2Array, profile: Array) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := points.size()
	var rows: Array = []
	for i in n:
		var along := (points[(i + 1) % n] - points[(i + n - 1) % n]).normalized()
		var out := Vector2(along.y, -along.x)
		if out.dot(points[i]) < 0.0:
			out = -out
		var row: Array[Vector3] = []
		for step: Vector2 in profile:
			var at := points[i] - out * step.x
			row.append(Vector3(at.x, step.y, at.y))
		rows.append(row)
	for i in n:
		var a: Array = rows[i]
		var b: Array = rows[(i + 1) % n]
		for k in profile.size() - 1:
			for v: Vector3 in [a[k], b[k], b[k + 1], a[k], b[k + 1], a[k + 1], a[k], b[k + 1], b[k], a[k], a[k + 1], b[k + 1]]:
				st.set_normal(Vector3.UP)
				st.add_vertex(v)
	return st.commit()

# --- Schreiber ---------------------------------------------------------------------------------

## Der EINE Schreiber: setzt den neuen Stand. Weich: Neues wartet auf drop (sonst rollt es von selbst),
## Fortes wartet auf drain/merge (sonst vergeht es), Gebliebenes bleibt liegen. Hart: settle_hard.
func seat(state: Dictionary, hard := false) -> void:
	var next := normalize(state)
	if hard:
		_state = next
		_settled = false
		settle_hard()
		return
	if next == _state:
		return
	_state = next
	_settled = false
	for d: int in Pot.DENOMS:
		var have := int(_counts.get(d, 0))
		var want := int(next.get(d, 0))
		for j in range(have - 1, want - 1, -1):
			_leave("%d:%d" % [d, j])
		for j in range(have, want):
			_arrive("%d:%d" % [d, j])
		_counts[d] = want
	_busy = true

## Der harte Weg: alles liegt in der gerechneten Lage, keine Fahrt schuldet etwas.
func settle_hard() -> void:
	if _settled:
		# Nichts hat sich bewegt: die teure Lage bleibt, nur Dimmen und Decke springen ans Ende.
		_dim = _dim_to
		_cover = _cover_to
		_busy = false
		_write_glass()
		return
	_settled = true
	_visuals.clear()
	_moving.clear()
	_pending.clear()
	_queues.clear()
	for cut in _baked.size():
		_baked_keys[cut] = [] as Array[String]
		_baked[cut].visible_instance_count = 0
	_layout = layout(_state, half)
	var pieces: Dictionary = _layout["pieces"]
	for key: String in pieces:
		var v := _new_visual(key)
		v["to"] = pieces[key]["lie"]
		v["mode"] = "rest"
		_visuals[key] = v
		_bake(v)
	_counts = _state.duplicate()
	_heights = (_layout["heights"] as PackedFloat32Array).duplicate()
	_peak = float(_layout["peak"])
	_heights_stale = false
	_depth_to = float(_layout["depth"])
	_depth = _depth_to
	_write_floor()
	_merge = {}
	_opening = {}
	_shatter = {}
	_pulse = -100.0
	_glint = -100.0
	_dim = _dim_to
	_cover = _cover_to
	_busy = false
	_write_moving()
	_write_glass()

func _new_visual(key: String) -> Dictionary:
	var v := gem_look(key)
	v["key"] = key
	v["mode"] = "pending"
	v["to"] = Transform3D()
	v["from"] = Transform3D()
	v["t0"] = _clock
	v["dur"] = 0.0
	v["since"] = _clock
	return v

func _arrive(key: String) -> void:
	var v := _new_visual(key)
	_visuals[key] = v
	var d := int(v["kind"])
	if not _pending.has(d):
		_pending[d] = [] as Array
	(_pending[d] as Array).append(v)
	_push("pending", _clock + PENDING_HOLD, v)

## Ein Gem verläßt den Stand: es bekommt einen neuen Namen und wartet als "hold" auf Abfluß oder Licht.
func _leave(key: String) -> void:
	var v: Dictionary = _visuals.get(key, {})
	if v.is_empty():
		return
	_visuals.erase(key)
	match String(v["mode"]):
		"pending":
			(_pending.get(int(v["kind"]), []) as Array).erase(v)
			v["mode"] = "gone"
			return
		"fall", "grow", "pop":
			if not v.has("placed"):
				v["mode"] = "gone"
				_moving.erase(key)
				return
			_moving.erase(key)
			_bake(v)
	_serial += 1
	var nk := "x%d" % _serial
	v["key"] = nk
	_visuals[nk] = v
	if v.has("slot"):
		(_baked_keys[int(v["cut"])] as Array)[int(v["slot"])] = nk
	v["mode"] = "hold"
	v["since"] = _clock
	_push("hold", _clock + LEAVE_HOLD, v)

func _push(queue: String, t: float, v: Dictionary) -> void:
	if not _queues.has(queue):
		_queues[queue] = {"items": [], "head": 0}
	(_queues[queue]["items"] as Array).append([t, v])

## Fällige Einträge einer Schlange, deren Gem noch im erwarteten Zustand ist; limit = höchstens so viele.
func _due(queue: String, mode: String, limit := -1) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var q: Dictionary = _queues.get(queue, {})
	if q.is_empty():
		return out
	var items: Array = q["items"]
	var head := int(q["head"])
	while head < items.size() and float(items[head][0]) <= _clock and (limit < 0 or out.size() < limit):
		var v: Dictionary = items[head][1]
		head += 1
		if String(v["mode"]) == mode and is_same(_visuals.get(String(v["key"])), v):
			out.append(v)
	if head >= items.size():
		_queues.erase(queue)
	else:
		q["head"] = head
	return out

func _queued(queue: String) -> bool:
	return _queues.has(queue)

## EINZAHLEN je Beleg (GameRun: {added, fused}): die wartenden Gems rollen aus dem Einlauf (die ersten
## DROP_STREAM_MAX), der Rest wächst an seinem Platz auf. Mehrere Rufe staffeln sich.
## Rückgabe = Dauer bis zum letzten Aufschlag.
func drop(receipt: Dictionary = {}) -> float:
	_settled = false
	var start := maxf(_clock, _last_drop + DROP_STAGGER)
	var claimed: Array[Dictionary] = []
	var added: Dictionary = receipt.get("added", {})
	var all := added.is_empty() or bool(receipt.get("fused", false))
	for d: int in _pending:
		var line: Array = _pending[d]
		var n := line.size() if all else mini(line.size(), int(added.get(d, 0)))
		for i in n:
			claimed.append(line[i])
		_pending[d] = line.slice(n)
	var end := _launch(claimed, start)
	_glint = end - FALL_TIME * 0.3
	_busy = true
	return end - _clock

## Startet wartende Gems: größere zuerst in den Strom, der Rest wächst gestaffelt auf. Liefert das Ende.
func _launch(list: Array[Dictionary], start: float) -> float:
	if list.is_empty():
		return start
	var stream: Array[Dictionary] = []
	var grow: Array[Dictionary] = []
	for v in list:
		v["streamed"] = int(v["size_class"]) != Pot.SIZE_SMALL and stream.size() < DROP_STREAM_MAX
		if v["streamed"]:
			stream.append(v)
	for v in list:
		if v["streamed"]:
			continue
		if stream.size() < DROP_STREAM_MAX:
			v["streamed"] = true
			stream.append(v)
		else:
			grow.append(v)
	stream.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return hash(a["key"]) < hash(b["key"]))
	var gap := minf(PIECE_STAGGER, STREAM_TIME / float(maxi(stream.size(), 1)))
	var end := start
	for i in stream.size():
		var v := stream[i]
		v["mode"] = "fall"
		v["t0"] = start + gap * float(i)
		v["dur"] = FALL_TIME
		v["lane"] = i
		_push("spawn", float(v["t0"]), v)
		end = maxf(end, float(v["t0"]) + FALL_TIME)
	var every := maxi(1, ceili(float(grow.size()) / float(POP_MAX)))
	for i in grow.size():
		var v := grow[i]
		v["mode"] = "grow"
		v["t0"] = start + STREAM_TIME * float(i) / float(grow.size())
		v["animate"] = i % every == 0
		_push("grow", float(v["t0"]), v)
		end = maxf(end, float(v["t0"]) + POP_TIME)
	_last_drop = maxf(_last_drop, start + gap * float(maxi(stream.size() - 1, 0)))
	return end

## FUMBLE: die Gems, die seat schon als fort gemeldet hat, rutschen in den Abfluss (höchstens MOVE_MAX
## einzeln, der Rest vergeht). lost bleibt für die Aufrufer; Rückgabe = Dauer.
func drain(_lost: Dictionary = {}) -> float:
	_settled = false
	var t0 := _clock
	var leavers := _held()
	var stride := maxi(1, ceili(float(leavers.size()) / float(MOVE_MAX)))
	for i in leavers.size():
		var v := leavers[i]
		if i % stride == 0:
			_set_moving(v, "drain", t0 + SHATTER_STAGGER * float(i) / maxf(1.0, float(leavers.size())))
			v["dur"] = DRAIN_TIME
		else:
			v["mode"] = "vanishing"
			_push("vanish", t0 + DRAIN_TIME * float(i) / float(leavers.size()), v)
	_shatter = {"t0": t0}
	_busy = true
	return SHATTER_END

## VERFALLEN oder GESETZT: was seat schon als fort gemeldet hat, glimmt an seinem Platz aus; in den Abfluß fällt
## dabei nichts. Rückgabe = Dauer.
func fade() -> float:
	var leavers := _held()
	if leavers.is_empty():
		return 0.0
	_settled = false
	var stride := maxi(1, ceili(float(leavers.size()) / float(MOVE_MAX)))
	for i in leavers.size():
		var v := leavers[i]
		var late := FADE_STAGGER * float(i) / float(leavers.size())
		if i % stride == 0:
			_set_moving(v, "fade", _clock + late)
		else:
			v["mode"] = "vanishing"
			_push("vanish", _clock + late + FADE_TIME * 0.5, v)
	_busy = true
	return FADE_STAGGER + FADE_TIME

## VERSCHMELZEN nach dem Boss-Sieg: das Glas fährt auf, die Gems, die seat schon als fort gemeldet hat
## (sonst alle), steigen gestaffelt aus der Schale (höchstens MOVE_MAX, der Rest vergeht im Licht) und
## ziehen über der Mitte zu EINEM Punkt (merge_world); dort meldet merged. Rückgabe = Dauer.
func merge() -> float:
	_settled = false
	var t0 := _clock
	var leavers := _held()
	if leavers.is_empty() and Pot.count_of(_state) > 0:
		seat({})
		leavers = _held()
	var stride := maxi(1, ceili(float(leavers.size()) / float(MOVE_MAX)))
	for i in leavers.size():
		var v := leavers[i]
		if i % stride == 0:
			_set_moving(v, "lift", t0 + (_rand(absi(hash(v["key"])), 11) + 0.5) * MERGE_STAGGER)
		else:
			v["mode"] = "vanishing"
			_push("vanish", t0 + MERGE_GLASS + MERGE_STAGGER * float(i) / float(leavers.size()), v)
	_merge = {"t0": t0, "done": false}
	_busy = true
	return MERGE_END

## Was gerade auf Abfluß oder Licht wartet.
func _held() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var q: Dictionary = _queues.get("hold", {})
	if q.is_empty():
		return out
	var items: Array = q["items"]
	for i in range(int(q["head"]), items.size()):
		var v: Dictionary = items[i][1]
		if String(v["mode"]) == "hold" and is_same(_visuals.get(String(v["key"])), v):
			out.append(v)
	return out

## Wo das Licht des Verschmelzens steht (Welt).
func merge_world() -> Vector3:
	return to_global(MERGE_POINT)

## Das Glas fährt für seconds auf (die Beute steigt hindurch).
func open_glass(seconds: float) -> void:
	_settled = false
	_opening = {"t0": _clock, "dur": maxf(seconds, MERGE_GLASS * 2.0)}
	_busy = true

func merging() -> bool:
	return not _merge.is_empty()

## Ein Deal greift (Vorschuß oder Hebel): Gems und Messing pulsen einmal weiß.
func pulse() -> float:
	_settled = false
	_pulse = _clock
	_busy = true
	return PULSE_TIME

## Gedimmt, solange Würfel liegen (0..1); übervoll dunkler. Weich nachgeführt.
func set_dim(amount: float) -> void:
	_dim_to = clampf(amount, 0.0, 1.0)
	if not is_equal_approx(_dim, _dim_to):
		_busy = true

## Liegt eine Karte oder Wahl auf dem Boden, deckt das Glas ganz (1 = undurchsichtig dunkel).
func set_cover(on: bool) -> void:
	_cover_to = 1.0 if on else 0.0
	if not is_equal_approx(_cover, _cover_to):
		_busy = true

func cover() -> float:
	return _cover

# --- Abfragen (Tests) ---------------------------------------------------------------------------

func state() -> Dictionary:
	return _state.duplicate()

## Liegende und ankommende Gems (ohne Wartende und Gehende), wahlweise einer Stückelung.
func shown_count(denom := -1) -> int:
	var n := 0
	for key: String in _visuals:
		var v: Dictionary = _visuals[key]
		if String(v["mode"]) in ["rest", "pop", "fall", "grow"] and (denom < 0 or int(v["kind"]) == denom):
			n += 1
	return n

## Wie viele Gems gerade zum Licht aufsteigen.
func rising_count() -> int:
	return _moving_in("lift")

## Wie viele Gems gerade ausglimmen.
func fading_count() -> int:
	return _moving_in("fade")

## Wie viele Gems gerade zum Abfluss rutschen.
func draining_count() -> int:
	return _moving_in("drain")

func _moving_in(mode: String) -> int:
	var n := 0
	for key: String in _moving:
		if String(_visuals[key]["mode"]) == mode:
			n += 1
	return n

## key -> Körper-lokale Lage, wie sie gerade steht.
func pieces() -> Dictionary:
	var out := {}
	for key: String in _visuals:
		out[key] = _eval(_visuals[key])
	return out

## key -> Körper-lokale Lage der gerechneten Lage dieses Stands (der harte Weg).
func target_pieces() -> Dictionary:
	if not _settled:
		_layout = layout(_state, half)
	var out := {}
	var pieces_now: Dictionary = _layout.get("pieces", {})
	for key: String in pieces_now:
		out[key] = pieces_now[key]["xf"]
	return out

func animating() -> bool:
	return _busy

func veil() -> float:
	return _veil()

func glow_of(cut := CUT_BRILLIANT) -> float:
	return float(_materials[clampi(cut, 0, CUTS - 1)].get_shader_parameter("glow")) if not _materials.is_empty() else 0.0

## Wie tief das Bett des Kanals gerade liegt (Tests).
func floor_depth() -> float:
	return _depth

## Wie viele Gems sich gerade bewegen (Lauf, Aufwachsen, Abfluß, Licht).
func moving_count() -> int:
	return _moving.size()

## Wie viele Gems gebacken liegen (je Schliff gezählt, MultiMesh liest kopflos nichts zurück).
func baked_count() -> int:
	var n := 0
	for keys: Array in _baked_keys:
		n += keys.size()
	return n

## Wie hoch die Gems über dem Bett liegen.
func pile_peak() -> float:
	return _peak

# --- Lauf ---------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	if _busy:
		tick(delta)

## Ein Zeitschritt (auch für Tests).
func tick(delta: float) -> void:
	_clock += delta
	_dim = move_toward(_dim, _dim_to, delta * DIM_RATE)
	_cover = move_toward(_cover, _cover_to, delta * DIM_RATE)
	var still := is_equal_approx(_dim, _dim_to) and is_equal_approx(_cover, _cover_to)
	if not _merge.is_empty():
		still = _tick_merge() and still
	if not _opening.is_empty():
		if _clock - float(_opening["t0"]) >= float(_opening["dur"]):
			_opening = {}
		else:
			still = false
	if not _shatter.is_empty():
		if _clock - float(_shatter["t0"]) >= SHATTER_END:
			_shatter = {}
		else:
			still = false
	if _clock - _pulse < PULSE_TIME or _clock - _glint < PULSE_TIME:
		still = false
	# Was niemand einzahlt, rollt von selbst aus dem Einlauf.
	var late := _due("pending", "pending")
	if not late.is_empty():
		for v in late:
			(_pending.get(int(v["kind"]), []) as Array).erase(v)
		_launch(late, _clock)
	for v in _due("hold", "hold"):
		v["mode"] = "vanishing"
		_push("vanish", _clock + VANISH_TIME * (_rand(absi(hash(v["key"])), 13) + 0.5), v)
	for v in _due("spawn", "fall"):
		_start_fall(v)
	for v in _due("grow", "grow"):
		_place(v)
		if bool(v.get("animate", false)):
			_set_moving(v, "pop", _clock)
		else:
			v["mode"] = "rest"
			_bake(v)
	for v in _due("vanish", "vanishing"):
		_drop_visual(v)
	for key: String in _moving.keys():
		_tick_moving(_visuals[key])
	if _heights_stale and not _queued("vanish") and _moving_in("drain") + _moving_in("lift") + _moving_in("fade") == 0:
		_rebuild_heights()
	_depth_to = depth_for_peak(_peak)
	if not is_equal_approx(_depth, _depth_to):
		_depth = move_toward(_depth, _depth_to, delta * SINK_RATE)
		_write_floor()
		still = false
	if not _moving.is_empty() or not _queues.is_empty() or _heights_stale:
		still = false
	_write_moving()
	_write_glass()
	if still:
		_busy = false

func _tick_moving(v: Dictionary) -> void:
	var key := String(v["key"])
	match String(v["mode"]):
		"fall":
			if v.has("placed") and _clock >= float(v["t0"]) + float(v["dur"]):
				_land(v)
		"pop":
			if _clock >= float(v["t0"]) + POP_TIME:
				_land(v)
		"drain":
			if _clock >= float(v["t0"]) + DRAIN_TIME:
				_drop_visual(v)
		"fade":
			if _clock >= float(v["t0"]) + FADE_TIME:
				_drop_visual(v)
		"lift":
			if _merge.is_empty() or _clock >= float(_merge["t0"]) + MERGE_GATHER.y:
				_drop_visual(v)
	if _moving.has(key) and not _visuals.has(key):
		_moving.erase(key)

## Gelandet: das Gem wird gebacken und hebt das Feld unter sich.
func _land(v: Dictionary) -> void:
	_moving.erase(String(v["key"]))
	v["mode"] = "rest"
	var lie: Transform3D = v["to"]
	var size := float(v["size"])
	stamp(_heights, _dims, Vector2(lie.origin.x, lie.origin.z), size * 0.45, lie.origin.y + size * 0.18)
	_peak = maxf(_peak, lie.origin.y + size * 0.18)
	_bake(v)

## Ein Platz auf dem, was schon liegt.
func _place(v: Dictionary) -> void:
	v["to"] = place(_heights, _dims, half, absi(hash(v["key"])) % 1000003, float(v["size"]))
	v["placed"] = true
	var lie: Transform3D = v["to"]
	_peak = maxf(_peak, lie.origin.y + float(v["size"]) * 0.38)

## Ein Gem startet: es fällt aus dem Einlauf auf den Kanal und läuft links- oder rechtsherum an seinen Platz.
func _start_fall(v: Dictionary) -> void:
	v["t0"] = _clock
	_place(v)
	var to: Transform3D = v["to"]
	var at := Vector2(to.origin.x, to.origin.z)
	v["turn"] = turn_of(at, half)
	var near := ring_at(float(v["turn"]), 0.0, half).length()
	v["across"] = clampf(inverse_lerp(near, ring_at(float(v["turn"]), 1.0, half).length(), at.length()), 0.2, 0.8)
	v["dur"] = FALL_DROP + FALL_RUN * sqrt(absf(float(v["turn"])) / PI)
	v["from"] = Transform3D(to.basis, inlet_launch(int(v.get("lane", 0)) % LANES, absi(hash(v["key"])))[0])
	_moving[String(v["key"])] = true

func _set_moving(v: Dictionary, mode: String, t0: float) -> void:
	v["from"] = _eval(v)
	_unbake(v)
	v["mode"] = mode
	v["t0"] = t0
	_moving[String(v["key"])] = true

func _drop_visual(v: Dictionary) -> void:
	var key := String(v["key"])
	_unbake(v)
	_moving.erase(key)
	_visuals.erase(key)
	v["mode"] = "gone"
	_heights_stale = true

## Das Feld neu aus den Liegenden: nach Abfluß und Licht sackt der Rest nach.
func _rebuild_heights() -> void:
	_heights_stale = false
	_heights.fill(0.0)
	_peak = 0.0
	for keys: Array in _baked_keys:
		for key: String in keys:
			var v: Dictionary = _visuals[key]
			var lie: Transform3D = v["to"]
			var size := float(v["size"])
			stamp(_heights, _dims, Vector2(lie.origin.x, lie.origin.z), size * 0.45, lie.origin.y + size * 0.18)
			_peak = maxf(_peak, lie.origin.y + size * 0.18)

# --- Gebackene Schwärme ----------------------------------------------------------------------------

func _bake(v: Dictionary) -> void:
	if v.has("slot") or _baked.is_empty():
		return
	var cut := int(v["cut"])
	var keys: Array = _baked_keys[cut]
	var multi := _baked[cut]
	if keys.size() >= multi.instance_count:
		_grow_swarm(multi, keys.size() * 2)
	var slot := keys.size()
	keys.append(String(v["key"]))
	v["slot"] = slot
	_write_instance(multi, slot, v["to"], v)
	multi.visible_instance_count = keys.size()

func _unbake(v: Dictionary) -> void:
	if not v.has("slot"):
		return
	var cut := int(v["cut"])
	var keys: Array = _baked_keys[cut]
	var slot := int(v["slot"])
	var last := String(keys.back())
	keys.pop_back()
	v.erase("slot")
	if slot < keys.size():
		var other: Dictionary = _visuals[last]
		keys[slot] = last
		other["slot"] = slot
		_write_instance(_baked[cut], slot, other["to"], other)
	_baked[cut].visible_instance_count = keys.size()

static func _write_instance(multi: MultiMesh, i: int, xf: Transform3D, v: Dictionary) -> void:
	multi.set_instance_transform(i, xf)
	multi.set_instance_color(i, v["color"])
	multi.set_instance_custom_data(i, v["custom"])

## Mehr Plätze, ohne die liegenden zu verlieren (instance_count leert den Puffer).
static func _grow_swarm(multi: MultiMesh, room: int) -> void:
	var old := multi.buffer
	var shown := multi.visible_instance_count
	multi.instance_count = room
	var fresh := multi.buffer
	for i in mini(old.size(), fresh.size()):
		fresh[i] = old[i]
	multi.buffer = fresh
	multi.visible_instance_count = shown

func _write_moving() -> void:
	if _moving_mm.is_empty():
		return
	var used: Array[int] = [0, 0, 0]
	for key: String in _moving:
		var v: Dictionary = _visuals[key]
		var cut := int(v["cut"])
		if used[cut] >= MOVING_ROOM:
			continue
		_write_instance(_moving_mm[cut], used[cut], _eval(v), v)
		used[cut] += 1
	for cut in CUTS:
		_moving_mm[cut].visible_instance_count = used[cut]

func _tick_merge() -> bool:
	var t := _clock - float(_merge["t0"])
	if t >= MERGE_GATHER.y and not bool(_merge["done"]):
		_merge["done"] = true
		merged.emit()
	if t >= MERGE_END:
		_merge = {}
		return true
	return false

static func _ease(u: float) -> float:
	u = clampf(u, 0.0, 1.0)
	return u * u * (3.0 - 2.0 * u)

## Wo ein Gem JETZT steht (Körper-lokal); verborgen = winzig.
func _eval(v: Dictionary) -> Transform3D:
	var to: Transform3D = v["to"]
	var lying := Transform3D(to.basis, to.origin + Vector3(0.0, -_depth, 0.0))
	var t := _clock - float(v["t0"])
	match String(v["mode"]):
		"rest", "hold", "vanishing":
			return lying
		"pending", "grow", "gone":
			return _hidden(lying)
		"pop":
			if t < 0.0:
				return _hidden(lying)
			var s := lerpf(0.2, 1.0, _ease(t / POP_TIME))
			return Transform3D(to.basis.scaled_local(Vector3.ONE * s), lying.origin)
		"fall":
			if t < 0.0 or not v.has("placed"):
				return _hidden(lying)
			return _on_the_bus(v, lying, t)
		"fade":
			var glow := _ease(t / FADE_TIME)
			return Transform3D(to.basis.scaled_local(Vector3.ONE * maxf(1.0 - glow, 0.001)), lying.origin)
		"drain":
			var from: Transform3D = v.get("from", lying)
			if t < 0.0:
				return from
			var u := clampf(t / DRAIN_TIME, 0.0, 1.0)
			var slide := _ease(minf(u / 0.75, 1.0))
			var sink := _ease(maxf(u - 0.75, 0.0) / 0.25)
			var q := (Vector2(from.origin.x, from.origin.z) / half).rotated(slide * slide * DRAIN_SWIRL) * (1.0 - slide) * half
			# Erst über die Lippe, dann ins Becken hinab.
			var over := maxf(from.origin.y, RING_Y + LIP_HIGH) + DRAIN_HOP
			var y := lerpf(from.origin.y, over, _ease(u / 0.22)) if u < 0.22 else lerpf(over, BASIN_Y + 0.4, _ease((u - 0.22) / 0.53))
			return Transform3D(from.basis.scaled_local(Vector3.ONE * maxf(1.0 - 0.85 * sink, 0.001)), Vector3(q.x, y - 1.2 * sink, q.y))
		"lift":
			# Steigen nach eigener Staffel, Zusammenziehen für alle zugleich (in einer Spirale).
			var from: Transform3D = v.get("from", lying)
			var rise := _ease(inverse_lerp(MERGE_LIFT.x, MERGE_LIFT.y, t))
			var gather := _ease(inverse_lerp(MERGE_GATHER.x, MERGE_GATHER.y, _clock - float(_merge.get("t0", _clock))))
			var up := Vector3(from.origin.x, LIFT_TOP, from.origin.z)
			var at := from.origin.lerp(up, rise)
			var swirl := (up - MERGE_POINT).rotated(Vector3.UP, gather * 2.4) * (1.0 - gather)
			at = at.lerp(MERGE_POINT + swirl, gather)
			var spin := Basis(Vector3.UP, rise * 2.0 + gather * 4.0)
			return Transform3D((spin * from.basis).scaled_local(Vector3.ONE * maxf(1.0 - gather * 0.85, 0.001)), at)
	return lying

## Ein Gem auf dem Weg: Fall auf den Kanal, dann rollt es über alles, was dort liegt, bis an seinen Platz.
func _on_the_bus(v: Dictionary, lying: Transform3D, t: float) -> Transform3D:
	var from: Transform3D = v["from"]
	var size := float(v["size"])
	var goal := float(v["turn"])
	var across := float(v["across"])
	var ride := size * 0.3
	var run_time := maxf(float(v["dur"]) - FALL_DROP, 0.001)
	var u := clampf((t - FALL_DROP) / run_time, 0.0, 1.0)
	var went := 1.0 - (1.0 - u) * (1.0 - u)
	var start := turn_of(Vector2(from.origin.x, from.origin.z), half)
	var on := ring_at(lerpf(start, goal, went), across, half)
	var y := -_depth + pile_height(_heights, _dims, on) + ride
	var at := Vector3(on.x, y, on.y)
	if t < FALL_DROP:
		var k := clampf(t / FALL_DROP, 0.0, 1.0)
		at = Vector3(lerpf(from.origin.x, on.x, k), lerpf(from.origin.y, y, k * k), lerpf(from.origin.z, on.y, k))
	at = at.lerp(lying.origin, _ease((u - 0.75) / 0.25))
	var axis := Vector3(on.x, 0.0, on.y).normalized()
	var roll := Basis(axis, (goal - start) * (1.0 - went) * -8.0 / maxf(size, 0.5))
	var grown := lerpf(0.5, 1.0, clampf(t / (FALL_DROP * 0.5), 0.0, 1.0))
	return Transform3D((roll * lying.basis).scaled(Vector3.ONE * grown), at)

func glass_gap() -> Rect2:
	var r := _gap_rect()
	return Rect2(r.x, r.y, r.z - r.x, r.w - r.y)

static func _hidden(xf: Transform3D) -> Transform3D:
	return Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), xf.origin)

func _veil() -> float:
	var full := VEIL_FULL if Pot.count_of(_state) >= OVERFULL else VEIL_DICE
	return lerpf(lerpf(VEIL_IDLE, full, _dim), 1.0, _cover)

## Offene Scheibe (Körper-lokal x0, z0, x1, z1): nur beim Verschmelzen.
func _gap_rect() -> Vector4:
	if not _merge.is_empty():
		var t := _clock - float(_merge["t0"])
		var w := half.y * _ease(t / MERGE_GLASS) * (1.0 - _ease(inverse_lerp(MERGE_CLOSE.x, MERGE_CLOSE.y, t)))
		if w > 0.01:
			return Vector4(-half.x - 0.2, -w, half.x + 0.2, w)
		return Vector4()
	if not _opening.is_empty():
		var t := _clock - float(_opening["t0"])
		var end := float(_opening["dur"])
		var w := half.y * _ease(t / MERGE_GLASS) * (1.0 - _ease(inverse_lerp(end - MERGE_GLASS, end, t)))
		if w > 0.01:
			return Vector4(-half.x - 0.2, -w, half.x + 0.2, w)
	return Vector4()

func _alarm() -> float:
	if _shatter.is_empty():
		return 0.0
	var t := _clock - float(_shatter["t0"])
	return _ease(t / 0.12) * (1.0 - _ease(inverse_lerp(SHATTER_END - 0.4, SHATTER_END, t)))

func _pulse_amount() -> float:
	var t := _clock - _pulse
	if t < 0.0 or t >= PULSE_TIME:
		return 0.0
	return sin(PI * t / PULSE_TIME)

func _write_glass() -> void:
	var alarm := _alarm()
	var pulse_now := _pulse_amount()
	_ring_material.albedo_color = (RING_COLOR * 0.75).lerp(PULSE_COLOR, pulse_now * 0.8).lerp(ALARM, alarm)
	var since := _clock - _glint
	var glint := sin(PI * clampf(since / PULSE_TIME, 0.0, 1.0)) if since >= 0.0 else 0.0
	for material in _materials:
		material.set_shader_parameter("glow", pulse_now * 1.2 + glint * 0.8)
		material.set_shader_parameter("pit_at", global_position if is_inside_tree() else Vector3.ZERO)
		material.set_shader_parameter("peak", _peak)
		material.set_shader_parameter("alarm", alarm)
	for board in _boards:
		board.set_shader_parameter("alarm", alarm)
	if _glass_skin == null:
		return
	_glass_skin.set_shader_parameter("veil", _veil())
	_glass_skin.set_shader_parameter("oval_power", DicePit.OPEN_POWER)
	var g := _gap_rect()
	if g.z > g.x:
		var a := to_global(Vector3(g.x, 0.0, g.y))
		var b := to_global(Vector3(g.z, 0.0, g.w))
		g = Vector4(minf(a.x, b.x), minf(a.z, b.z), maxf(a.x, b.x), maxf(a.z, b.z))
	_glass_skin.set_shader_parameter("gap_rect", g)
	if _field != null:
		_field.visible = g.z <= g.x  # offen steigen die Gems durch, da steht kein Feld
	var lo := to_global(Vector3(-half.x, 0.0, -half.y))
	var hi := to_global(Vector3(half.x, 0.0, half.y))
	_glass_skin.set_shader_parameter("well_rect", Vector4(lo.x, lo.z, hi.x, hi.z))
	var rim := ALARM if alarm >= pulse_now else PULSE_COLOR
	_glass_skin.set_shader_parameter("rim_color", Color(rim.r, rim.g, rim.b, maxf(alarm * 0.45, pulse_now * 0.5) * 0.65))
