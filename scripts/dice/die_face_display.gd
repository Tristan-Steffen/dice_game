class_name DieFaceDisplay
extends Node3D
## Hält die 6 Gesichter eines Würfels (Körper-Quad + Label3D-Ziffer je Seite)
## plus Kanten-Rahmen und Boden-Lache. Ziffern werden zur Laufzeit gesetzt,
## damit jeder Wert darstellbar ist. quads/labels befüllt DieBuilder.

## Tron-Prinzip: dunkle Masse, konzentriertes Licht. Der Körper ist dunkles
## Glas (Albedo überall gleich), NUR Kanten-Linien und Ziffern leuchten -
## breite Flächen glimmen kaum. Material-Seiten brechen die Regel bewusst:
## sie sind Einlagen mit Terrassen je Stufe (die_material_face.gdshader).
const BODY_COLOR := Color(0.05, 0.05, 0.08)
## Ziffern als sanftes Neonlicht (knapp überhell -> weicher Bloom, nicht grell).
const NUMBER_COLOR := Color(1.15, 1.14, 1.0)
## Vorläufiger Wert (Verwandlungs-Charm in der Grube, Gravur-Vorschau an der
## Werkbank): grüne Ziffer = eine Zahl, die NICHT in der Def steht. Eine Quelle
## für beide Orte, damit "grün heißt vorläufig" überall dasselbe Grün ist.
const PREVIEW_NUMBER_COLOR := Color(0.5, 1.0, 0.6)
## Sentinel "kein Kanten-Material" (Vergleichswert, siehe edge_base).
const EDGE_COLOR := Color(0.8, 0.8, 0.83)
## Neutrale Linienfarbe der Kanten: Weiß. Kahle Kanten leuchten bewusst
## UNTER der Bloom-Schwelle (EDGE_GLOW) - dadurch bleiben sie weiße Linien
## statt eines farbigen Klumpens und treten hinter jede Material-Kante
## zurück.
const EDGE_NEON := Color(0.95, 0.96, 0.98)
## Emissions-Stärken. Die KANTEN sind die Lichtquelle des Würfels, die
## breiten Flächen glimmen nur. Kahle Kanten bleiben unter der
## Bloom-Schwelle (glow_hdr_threshold 0.95) - der blanke Würfel soll gar
## nicht strahlen; erst ein Material hebt ihn darüber. Das Weittragende ist
## ohnehin das Würfellicht, nicht die Emission.
const FACE_GLOW := 0.06
const EDGE_GLOW := 0.7
## Kanten-Material leuchtet IMMER kräftig, auch wenn das Profil selbst kaum
## glüht (Gold 0.26, Quecksilber 0.22) - die Kante ist die Lampe, nicht die
## Oberfläche. Liegt bewusst ÜBER EDGE_GLOW: eine Material-Kante muss die
## kahle überstrahlen, sonst kehrt sich die Rangfolge um. Ausnahme bleibt
## glow == 0 (Knochen).
const MATERIAL_EDGE_GLOW_FLOOR := 1.15
## Am Würfel tragen die Farben kräftiger als in der UI: Sättigung und
## Helligkeit werden angehoben, bevor sie in Emission, Licht und Schimmer
## gehen. DieMaterial.tint bleibt unangetastet - es ist die UI-Quelle
## (Würfelnetz, Shop, Hinweise) und soll dort ruhig bleiben.
const DIE_SATURATION := 1.2
const DIE_VALUE := 1.12

## Neutrale Oberflächen-Physik der blanken Seite und der Kanten.
const FACE_ROUGHNESS := 0.2
const EDGE_ROUGHNESS := 0.25
const EDGE_METALLIC := 0.35

## Der Würfel wirft KEIN echtes Licht mehr. Ein OmniStrahler beleuchtete in
## dieser Szene nur die anderen Würfel (Grubenboden, Wände und Screens sind
## unshaded): in einer Reihe aus sechs leuchtenden Würfeln addierten sich die
## Strahler, bis die mittleren weiß auswuschen. Er zwang außerdem die
## Ungleichheit, denn 30+ Tray-Würfel hätten das Per-Objekt-Lichtlimit
## gesprengt - ein Würfel sah in der Grube anders aus als im Tray. Ohne ihn
## ist das Aussehen eines Würfels überall dasselbe: reine Emission.
## Was bleibt, ist die Lache auf dem Grubenboden - eine Bodenerscheinung,
## kein Licht am Würfel.
## Ein Kanten-Material bestimmt ihre Farbe ALLEIN und leuchtet am stärksten:
## der Schein auf dem Tisch verrät die Kante, nicht die Seiten. Ohne
## Material trägt er den Ton, den die kahlen Kanten zeigen.
const POOL_BASE_COLOR := EDGE_NEON
const POOL_BASE_STRENGTH := 0.4
const POOL_MATERIAL_STRENGTH := 0.7
const POOL_EDGE_STRENGTH := 0.9

## Additive Lache am Boden: folgt dem Würfel und verblasst mit seiner
## Flughöhe - die Erdung des Würfels auf dem Tisch.
const POOL_Y := 0.03          # knapp über der Tischfläche
const POOL_REST_Y := 1.0      # Körpermitte in Ruhelage (= DieBuilder.HALF_EXTENT)
## Verblassen mit der Flughöhe: soll den GEWORFENEN Würfel in der Luft
## ausblenden, nicht den Tray-Würfel, der dauerhaft ein Stück über der
## Tischfläche schwebt - darum flach.
const POOL_FADE_PER_UNIT := 0.1
## Kantenlänge der Lache in Würfel-Halbbreiten - sie ist das Weitreichende
## am Würfellicht. Darf großzügig sein: set_pool_clip klemmt sie auf den
## Grubeninnenraum, sie kann also nicht auf Filz und Screens auslaufen.
const POOL_SPAN := 26.0
## Bewusst niedrig: die Lachen sind additiv und JEDER Würfel wirft eine -
## im Vorrats-Tray stehen 30 Stück dicht an dicht. Einzeln kräftig hieße
## dort ein weißes Feld.
const POOL_ALPHA_PER_STRENGTH := 0.09

## Atem des Kanten-Neons (statisches Leuchten wirkt aufgemalt, atmendes bestromt).
const PULSE_SPEED := 1.4       # rad/s ~ ruhiger Atem
const PULSE_AMOUNT := 0.08
const PULSE_AMOUNT_MATERIAL := 0.16

## Animationsstufen der Essenz nach Rarität - der Kantenrahmen ist das
## Röhrensystem, in dem das flüssige Licht der Essenz zirkuliert, und die
## Rarität ist seine Erregung: still (gewöhnlich, ungewöhnlich), Strömung (selten), Schübe
## (episch), Sieden + Essenzfunken als übertretende Tropfen (legendär).
## Zwei Lehren binden jede Änderung: Signale sitzen auf ECHTER GEOMETRIE
## (die additive Fresnel-Hülle flimmerte deckungsgleich oder stand abgehoben
## in der Luft - gestrichen), und Bewegung braucht Dunkelheit, die ihr gehört,
## verankert um die kalibrierte Rahmenhelligkeit (siehe die_edge_flow).
## Bewegungsfarbe unter dieser Leuchtdichte -> Void-Ton: additive Bewegung in
## Fast-Schwarz (dunkle Essenz) wäre unsichtbar; die STATISCHE Identität bleibt dunkel.
const SOUL_MOTION_MIN_LUMA := 0.12
const VOID_MOTION_COLOR := Color(0.38, 0.33, 0.5)
## Essenzfunken: wenige Motten je Würfel - legendäre Essenzen sind Unikate,
## mehr als 3 Systeme gibt es also nie.
const MOTE_COUNT := 10
const MOTE_LIFETIME := 2.4
const MOTE_GLOW := 1.5
## Stützpunkte je Kante, aus denen die Funken treten (12 Kanten × 6).
const MOTE_EDGE_SAMPLES := 6

## Höhe der Ziffer über der Seite: unter flachem Blick muss die Tiefen-Auflösung reichen.
const LABEL_LIFT := 0.02

## Interne Glyphen-Auflösung (Font-Atlas-Pixel) - Weltgröße steuert pixel_size.
const LABEL_FONT_SIZE := 160
## Schmal und fett: die Breite begrenzt die Zahl, also trägt eine schmale Schrift sie größer.
const NUMBER_FONT := preload("res://assets/fonts/BarlowCondensed-Bold.ttf")
## Basis-Umrechnung Font-Pixel -> Welteinheiten (Höhe einer einstelligen Ziffer).
## Um DIGIT_SHARE kleiner als 0.0085. EINE Zahl für beide Maße - LABEL_FIT_EXTENT trägt denselben Faktor,
## sonst schrumpfte die einstellige Ziffer stärker als die dreistellige.
const DIGIT_SHARE := 0.72
const LABEL_PIXEL_SIZE := 0.0085 * DIGIT_SHARE
## Ab vier Stellen (FaceValue): Ziffer etwas kleiner und tiefer, die Größe darüber.
const MAGNITUDE_NAME := "Magnitude"
const BIG_DIGIT_SHARE := 0.8
const BIG_DIGIT_DROP := 0.26
const MAGNITUDE_RISE := 0.55
const MAGNITUDE_SHARE := 0.78
const MAGNITUDE_COLOR := Color(0.82, 0.84, 0.9)
## Nutzbare Kantenlänge des Ziffernfelds (< DieBuilder.FACE_SIZE).
const LABEL_FIT_EXTENT := 1.5 * DIGIT_SHARE
## SCHWARZER Saum der Ziffer in Font-Pixeln (15 % von LABEL_FONT_SIZE) - das
## UNTERTITEL-Band: es trennt die Zahl von der Fläche dahinter und schreibt im
## Tiefen-Prepass mit (LABEL_ALPHA_SCISSOR).
const LABEL_OUTLINE_SIZE := 24
## Auf einer MATERIAL-Seite ist der Grund hell und farbig: dort ist das Band
## breiter, damit die Ziffer immer auf eigenem Dunkel steht.
const LABEL_OUTLINE_MATERIAL := 32
## Der Saum ist SCHWARZ, nicht körperfarben: auf einer schwarzen Seite sieht man
## ihn ohnehin nicht, auf einer hellen Material-Seite ist er das Band.
const LABEL_OUTLINE_COLOR := Color(0, 0, 0)
## Ab dieser Deckung schreibt die Ziffer Tiefe (ALPHA_CUT_OPAQUE_PREPASS). Tiefer
## als Godots 0.5, damit auch der weiche Rand des Bandes noch deckt.
const LABEL_ALPHA_SCISSOR := 0.25

var quads: Dictionary = {}   # Achse -> MeshInstance3D (Körper-Quad)
var labels: Dictionary = {}  # Achse -> Label3D (Augenzahl)
## Eck-Kappen der Kanten (Silhouetten-Signal); nur mit Essenz sichtbar. EIN
## Mesh mit eigenem Lampen-Material.
var corner_caps: MeshInstance3D = null
var cap_material: ShaderMaterial = null
## Die 12 Kantenbalken als EIN Mesh mit dem Fluss-Shader; befüllt DieBuilder.
var beam_material: ShaderMaterial = null
## Gemeinsames Material ALLER Kanten-Teile - eine Zuweisung färbt den Rahmen.
var edge_material_res: StandardMaterial3D = null
## STUMM: der Würfel trägt seine AUFLAGEN nicht - Essenz-Funken
## und Lichtlache bleiben fort, Körper und Ziffern nicht. Die
## GLAS-ANSICHT schaltet die versenkten Vorrats-Würfel so: unter dem halb
## durchsichtigen Schirm zögen ihre Effekte quer über
## das Raster. Setzen genügt - die Schreiber fragen selbst.
var effects_muted := false:
	set(value):
		if effects_muted == value:
			return
		effects_muted = value
		_refresh_soul_motion()
		_refresh_pool()

## Lache an? Standard JA - jeder Würfel wirft seinen Schein auf den Tisch,
## in der Grube wie im Tray. Aus nur dort, wo kein Tisch darunter liegt
## (Inspektor-Vorschau, Listen-Miniaturen, Taumel-Würfel in der Hülle).
var pool_allowed: bool = true
## Glanz-Lache (top_level-Quad am Boden) + ihr Material; befüllt DieBuilder.
var glow_pool: MeshInstance3D = null
var pool_material: ShaderMaterial = null
var _pool_color := Color(0, 0, 0, 0)
## Spanne, über die das Polarlicht seinen Farbton wandern lässt (Grün -> Violett).
const AURORA_HUE_SPAN := 0.22

## Lebendiges Licht: das Kanten-Neon atmet langsam - Material-Würfel stärker.
var _pulse_phase := randf() * TAU
var _has_material := false

## Material-Grundfarbe je Achse (Weiß = kein Material); body_tint
## multipliziert darüber, damit Material-Seiten unter jeder Tönung sichtbar bleiben.
var face_base: Dictionary = {}
var edge_base: Color = EDGE_COLOR
var body_tint: Color = Color.WHITE
## Material-id je Achse ("" = ohne) - Schlüssel ins Shading-Profil.
var face_ids: Dictionary = {}
## Material-Stufe je Achse (1 bis DieMaterial.MAX_LEVEL).
var face_levels: Dictionary = {}
## Die zwei Materialien EINER Seite: die blanke Oberfläche vom Bau und die
## Material-Einlage (faul). _dress_face entscheidet, welches hängt.
var face_plain: Dictionary = {}    # Achse -> StandardMaterial3D
var face_inlay: Dictionary = {}    # Achse -> ShaderMaterial
## Phase der bewegten Stufe 3: die Würfel schimmern nie im Gleichschritt.
var _look_phase := randf()
## Essenz des Würfels ("" = keine): sie allein färbt die Kanten.
var essence_id: String = ""
## Rarität der Essenz (-1 = essenzlos) - entscheidet die Animationsstufen.
var essence_rarity: int = -1
## Essenzfunken (nur legendär, faul gebaut).
var soul_motes: CPUParticles3D = null
## Gemeinsames Punktbild aller Funken - einmal für alle Würfel.
static var _mote_tex: GradientTexture2D = null

## Je Zeiger EIN Band (Kind des Displays, nicht eines Quads - es spannt über
## zwei Seiten). Alle teilen ein Material: der Lichtlauf des Würfels ist EIN
## Takt, und ein Zeiger kennt seine Stellung in der Kette ohnehin nicht (die
## obere Seite bestimmt erst die Physik).

## Stellt alle 6 Seiten gemäß def ein (Werte, Material-Farben, Texturen).
func apply_definition(def: DieDefinition) -> void:
	for axis in DiceController.AXIS_FACE_INDEX:
		var face_index: int = DiceController.AXIS_FACE_INDEX[axis]
		var value: int = def.faces[face_index] if face_index < def.faces.size() else 1
		_set_face_value(axis, value)
		var material_id: String = def.materials[face_index] if face_index < def.materials.size() else ""
		face_ids[axis] = material_id
		var level := def.material_level(face_index)
		face_levels[axis] = level
		face_base[axis] = DieMaterial.tint_for(material_id, level)
		(labels[axis] as Label3D).outline_size = LABEL_OUTLINE_MATERIAL if material_id != "" else LABEL_OUTLINE_SIZE
	for axis in labels:
		(labels[axis] as Label3D).modulate = NUMBER_COLOR
	# Ein Zugriff statt is_valid_id + glow_for; die Rarität entscheidet die
	# Animationsstufen der Essenz.
	var essence := Essence.by_id(def.essence_id)
	essence_id = def.essence_id if essence != null else ""
	essence_rarity = essence.rarity if essence != null else -1
	edge_base = essence.glow if essence != null else EDGE_COLOR
	_refresh_face_colors()

func _set_face_value(axis: String, value: int) -> void:
	DieFaceDisplay.write_value(labels[axis], value)

## Schreibt die Ziffer EINER Seite abweichend von der Def (Anzeige-
## Überschreibung: Verwandlungs-Charm, Wertwandel während des Zählens).
## apply_definition stellt den Def-Wert wieder her.
func set_face_value_at(face_index: int, value: int) -> void:
	for axis in labels:
		if DiceController.AXIS_FACE_INDEX[axis] == face_index:
			_set_face_value(axis, value)
			return

## Färbt den Körper aller 6 Seiten (Color.WHITE = Normalzustand); Ziffern bleiben dunkel.
func set_tint(color: Color) -> void:
	body_tint = color
	_refresh_face_colors()

func _refresh_face_colors() -> void:
	for axis in quads:
		var profile := DieMaterial.by_id(face_ids.get(axis, ""))
		var level: int = face_levels.get(axis, 1)
		_dress_face(axis, profile, level)
	_apply_essence_edge()
	if corner_caps != null:
		corner_caps.visible = essence_id != ""
	_has_material = edge_base != EDGE_COLOR
	for axis in face_base:
		if face_base[axis] != Color.WHITE:
			_has_material = true
	_refresh_soul_motion()
	_refresh_pool()

## Würfel-Farbe: kräftiger als der UI-Tint (siehe DIE_SATURATION). Wird auf
## alles gelegt, was Licht trägt - Emission, Würfellicht, Fresnel-Schimmer.
static func intense(color: Color) -> Color:
	var c := color
	c.s = clampf(c.s * DIE_SATURATION, 0.0, 1.0)
	c.v = clampf(c.v * DIE_VALUE, 0.0, 1.0)
	return c

## Emission des Kantenrahmens (Balken, Kappen): mit Essenz ihr Glühen über dem
## Material-Boden, kahl das neutrale Neon unter der Bloom-Schwelle - dieselben
## zwei Fälle wie _apply_essence_edge/_apply_bare für den Füllkörper.
func _frame_glow_color() -> Color:
	return intense(edge_base) * MATERIAL_EDGE_GLOW_FLOOR * body_tint \
		if essence_id != "" else intense(EDGE_NEON) * EDGE_GLOW * body_tint

## Bewegungsfarbe der Essenz (Fluss-Ballungen, Essenzfunken): die Glow-Farbe,
## unter dem Luma-Boden der kalte Void-Ton.
func _soul_motion_color() -> Color:
	var color := intense(edge_base)
	return color if color.get_luminance() >= SOUL_MOTION_MIN_LUMA else VOID_MOTION_COLOR

## Hält Kantenfluss, Eck-Kappen und Essenzfunken mit dem Würfelzustand synchron.
## Sitzt in _refresh_face_colors, damit jede apply_definition (become!) und
## jeder body_tint-Wechsel neu ausspielt - das hebt auch flat_tint der
## Stations-Auswahl wieder auf (set_tint stellt den Rahmen wieder her).
func _refresh_soul_motion() -> void:
	# Balken wie Kappen tragen Farbe UND Körper des Rahmens - body_tint
	# (Gold-Blitz) muss beide erreichen wie bei _apply_bare.
	var lamp := _frame_glow_color()
	var body := BODY_COLOR * body_tint
	if beam_material != null:
		beam_material.set_shader_parameter("lamp_color", Vector3(lamp.r, lamp.g, lamp.b))
		beam_material.set_shader_parameter("body_color", Vector3(body.r, body.g, body.b))
		beam_material.set_shader_parameter("phase", _pulse_phase)
		beam_material.set_shader_parameter("breath_amount",
			PULSE_AMOUNT_MATERIAL if _has_material else PULSE_AMOUNT)
		beam_material.set_shader_parameter("flat_tint", Vector4.ZERO)
		# Erregung der Flüssigkeit nach Rarität; die Ballungen tragen den
		# Void-Boden, damit auch eine fast schwarze Essenz fließt.
		var style := 0.0
		var flow := Color.BLACK
		if essence_rarity >= Essence.Rarity.RARE:
			style = float(essence_rarity - Essence.Rarity.RARE + 1)
			flow = _soul_motion_color() * body_tint
		beam_material.set_shader_parameter("flow_style", style)
		beam_material.set_shader_parameter("flow_color", Vector3(flow.r, flow.g, flow.b))
	if cap_material != null:
		cap_material.set_shader_parameter("lamp_color", Vector3(lamp.r, lamp.g, lamp.b))
		cap_material.set_shader_parameter("body_color", Vector3(body.r, body.g, body.b))
		cap_material.set_shader_parameter("phase", _pulse_phase)
		cap_material.set_shader_parameter("flat_tint", Vector4.ZERO)
	if effects_muted or essence_rarity < Essence.Rarity.LEGENDARY:
		if soul_motes != null:
			soul_motes.queue_free()
			soul_motes = null
		return
	if soul_motes == null:
		soul_motes = _build_soul_motes()
		add_child(soul_motes)
	var mote := _soul_motion_color() * body_tint * MOTE_GLOW
	mote.a = 1.0
	soul_motes.color = mote

## Das einzige Partikelsystem des Spiels, CPU statt GPU - winzige Stückzahl,
## gl_compatibility bleibt außen vor. Welt-Koordinaten: die Funken ziehen dem
## geworfenen Würfel als Schweif nach.
func _build_soul_motes() -> CPUParticles3D:
	var motes := CPUParticles3D.new()
	motes.name = "SoulMotes"
	motes.amount = MOTE_COUNT
	motes.lifetime = MOTE_LIFETIME
	# Beim ersten Blick hängen die Funken schon in der Luft.
	motes.preprocess = MOTE_LIFETIME
	motes.local_coords = false
	# Die Funken lösen sich aus dem KANTENRAHMEN - dort sitzt das Essenzglühen,
	# die Würfelmitte ist dunkles Glas.
	motes.emission_shape = CPUParticles3D.EMISSION_SHAPE_POINTS
	motes.emission_points = _edge_emission_points()
	motes.direction = Vector3.UP
	motes.spread = 60.0
	motes.gravity = Vector3(0.0, 0.55, 0.0)  # Auftrieb statt Fall
	motes.initial_velocity_min = 0.1
	motes.initial_velocity_max = 0.35
	motes.scale_amount_min = 0.5
	motes.scale_amount_max = 1.0
	# Ein- und Ausblenden über die Lebenszeit.
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 0.2, 0.75, 1.0])
	ramp.colors = PackedColorArray([Color(1, 1, 1, 0), Color.WHITE, Color.WHITE, Color(1, 1, 1, 0)])
	motes.color_ramp = ramp
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * 0.16
	motes.mesh = quad
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	material.vertex_color_use_as_albedo = true
	material.albedo_texture = _mote_texture()
	motes.material_override = material
	motes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_inherit_layers(motes)
	return motes

## Stützpunkte auf den 12 Kanten (Halbkante 1, siehe FACE_RIDE): je Achse vier
## Kanten, die Achse selbst ist deren Laufrichtung.
static func _edge_emission_points() -> PackedVector3Array:
	var points := PackedVector3Array()
	for long_axis in 3:
		var a := (long_axis + 1) % 3
		var b := (long_axis + 2) % 3
		for sa: float in [-1.0, 1.0]:
			for sb: float in [-1.0, 1.0]:
				for i in MOTE_EDGE_SAMPLES:
					var point := Vector3.ZERO
					point[a] = sa
					point[b] = sb
					point[long_axis] = -1.0 + 2.0 * float(i) / float(MOTE_EDGE_SAMPLES - 1)
					points.append(point)
	return points

## Weicher Lichtpunkt statt Quad-Kante, einmal für alle Würfel.
static func _mote_texture() -> GradientTexture2D:
	if _mote_tex == null:
		var ramp := Gradient.new()
		ramp.offsets = PackedFloat32Array([0.0, 1.0])
		ramp.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0)])
		_mote_tex = GradientTexture2D.new()
		_mote_tex.gradient = ramp
		_mote_tex.fill = GradientTexture2D.FILL_RADIAL
		_mote_tex.fill_from = Vector2(0.5, 0.5)
		_mote_tex.fill_to = Vector2(0.5, 0.0)
		_mote_tex.width = 32
		_mote_tex.height = 32
	return _mote_tex

## Kantenglühen der Essenz: die Kanten sind kein Ausbau-Slot mehr, sondern die
## Bühne, auf der die Essenz leuchtet - essenzlose Würfel behalten das neutrale
## Neon. set_edge_tint schaltet für die Auswahl auf unschattiert, darum hier zurück.
func _apply_essence_edge() -> void:
	if edge_material_res == null:
		return
	edge_material_res.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
	_apply_bare(edge_material_res, true)
	# EINE Quelle für Balken, Kappen und Füllkörper.
	edge_material_res.emission = _frame_glow_color()

## Dunkler Glas-Körper, das Licht liegt allein in der Emission; body_tint moduliert
## (Auswahl-/Stil-Tints bleiben sichtbar).
func _apply_bare(material: StandardMaterial3D, is_edge: bool) -> void:
	material.albedo_color = BODY_COLOR * body_tint
	material.emission = intense(EDGE_NEON) * (EDGE_GLOW if is_edge else FACE_GLOW) * body_tint
	material.metallic = EDGE_METALLIC if is_edge else 0.0
	material.roughness = EDGE_ROUGHNESS if is_edge else FACE_ROUGHNESS
	material.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED

# --- Die Material-Einlage ------------------------------------------------------
# Die Stufe ist eine ZAHL von Terrassen; Farben und Maße stehen in DieMaterial.
const INLAY_SHADER := preload("res://assets/shaders/die_material_face.gdshader")

## Die blanke Oberfläche einer Seite - vom Bau, auch wenn gerade die Einlage hängt.
func _plain_face(axis: String) -> StandardMaterial3D:
	if not face_plain.has(axis):
		face_plain[axis] = quads[axis].get_surface_override_material(0)
	return face_plain[axis]

## Was an einer Seite hängt: mit Material die Einlage, sonst die blanke Oberfläche.
func _dress_face(axis: String, profile: DieMaterial, level: int) -> void:
	var quad: MeshInstance3D = quads[axis]
	# Erst merken, dann tauschen: sonst hielte der Cache die Einlage für die blanke Seite.
	var plain := _plain_face(axis)
	if profile != null:
		var inlay: ShaderMaterial = face_inlay.get(axis)
		if inlay == null:
			inlay = ShaderMaterial.new()
			inlay.shader = INLAY_SHADER
			face_inlay[axis] = inlay
		write_inlay(inlay, profile, level, body_tint, _look_phase)
		if quad.get_surface_override_material(0) != inlay:
			quad.set_surface_override_material(0, inlay)
		return
	_apply_bare(plain, false)
	if quad.get_surface_override_material(0) != plain:
		quad.set_surface_override_material(0, plain)

## Halbe Breiten von Einlage und Terrassen 2, 3 in Seiten-UV (aus DieMaterial).
static func terrace_halves() -> Vector3:
	var inlay := DieMaterial.inlay_rect(Rect2(0.0, 0.0, 1.0, 1.0))
	return Vector3(inlay.size.x, DieMaterial.terrace_rect(inlay, 2).size.x,
		DieMaterial.terrace_rect(inlay, 3).size.x) * 0.5

## Schreibt eine Einlage; die Stufe 3 (und nur sie) setzt das bewegte Oberflächen-Programm.
static func write_inlay(material: ShaderMaterial, profile: DieMaterial, level: int, tint: Color,
		phase: float) -> void:
	var halves := terrace_halves()
	material.set_shader_parameter("look", profile.look())
	material.set_shader_parameter("level", clampi(level, 1, DieMaterial.MAX_LEVEL))
	for tier in DieMaterial.MAX_LEVEL:
		var c := profile.surface_at(tier + 1)
		material.set_shader_parameter("surface%d" % (tier + 1), Vector3(c.r, c.g, c.b))
	material.set_shader_parameter("shine", Vector3(profile.shine.r, profile.shine.g, profile.shine.b))
	material.set_shader_parameter("glows", profile.glows)
	material.set_shader_parameter("roughs", profile.roughs)
	material.set_shader_parameter("metal", profile.metallic)
	material.set_shader_parameter("tint", Vector3(tint.r, tint.g, tint.b))
	material.set_shader_parameter("phase", phase)
	material.set_shader_parameter("inlay_half", halves.x)
	material.set_shader_parameter("terrace_half", Vector2(halves.y, halves.z))
	material.set_shader_parameter("under", Vector3(profile.under.r, profile.under.g, profile.under.b))
	material.set_shader_parameter("aura", Vector3(profile.aura.r, profile.aura.g, profile.aura.b))

## Bewegt sich diese Einlage? Allein die Stufe 3.
static func inlay_moves(material: ShaderMaterial) -> bool:
	return int(material.get_shader_parameter("level")) >= DieMaterial.MAX_LEVEL

## Grenzen des Bodens, auf den die Lache fällt (abgerundetes Rechteck in
## Weltkoordinaten). Setzt scene_root aus den Grubenmaßen - die Würfel
## selbst kennen die Grube nicht.
## So tief liegt der Boden, auf dem dieser Würfel liegt, unter der Tischfläche (Wurfgrube).
var pool_drop := 0.0

func set_pool_clip(center: Vector3, half_extent: Vector2, corner_radius: float) -> void:
	if pool_material == null:
		return
	pool_material.set_shader_parameter("clip_center", Vector2(center.x, center.z))
	pool_material.set_shader_parameter("clip_half", half_extent)
	pool_material.set_shader_parameter("clip_radius", corner_radius)

## Schaltet die Boden-Lache ab (siehe pool_allowed) - für Würfel ohne Tisch
## unter sich.
func set_pool_enabled(on: bool) -> void:
	pool_allowed = on
	_refresh_pool()

## Je Frame: Kanten-Neon atmet langsam, Quecksilber-Oberflächen fließen; die
## Boden-Lache folgt dem Würfel und verblasst mit seiner Flughöhe.
func _process(delta: float) -> void:
	_pulse_phase = fmod(_pulse_phase + delta * PULSE_SPEED, TAU)
	if edge_material_res != null:
		var amount := PULSE_AMOUNT_MATERIAL if _has_material else PULSE_AMOUNT
		edge_material_res.emission_energy_multiplier = 1.0 + sin(_pulse_phase) * amount
		# Polarlicht WANDERT: sein Farbton kriecht durchs Grünviolett, statt still
		# zu stehen - das einzige Glühen, das seine Farbe ändert. Balken und
		# Kappen hängen an eigenen Shadern, also wandert der Push mit (nur
		# dieser eine Würfel zahlt die Frame-Kosten, Aurora ist Unikat).
		if essence_id == Essence.AURORA:
			var shifted := edge_base
			shifted.h = fmod(edge_base.h + _pulse_phase / TAU * AURORA_HUE_SPAN, 1.0)
			var lamp := intense(shifted) * MATERIAL_EDGE_GLOW_FLOOR * body_tint
			edge_material_res.emission = lamp
			for material: ShaderMaterial in [beam_material, cap_material]:
				if material != null:
					material.set_shader_parameter("lamp_color", Vector3(lamp.r, lamp.g, lamp.b))
	# Ohne Baum gibt es keine Welttransformation - die Lache braucht beides.
	if glow_pool == null or not glow_pool.visible or not is_inside_tree():
		return
	var center := global_position
	# Ruhehöhe skaliert mit dem Würfel - sonst gilt ein kleiner Tray-Würfel
	# schon im Sitzen als "fliegend" und seine Lache verblasst grundlos.
	var scale_factor := _die_scale()
	var height := maxf(0.0, center.y + pool_drop - POOL_REST_Y * scale_factor)
	var fade := clampf(1.0 - height * POOL_FADE_PER_UNIT, 0.0, 1.0)
	glow_pool.global_position = Vector3(center.x, POOL_Y - pool_drop, center.z)
	# top_level erbt keine Skalierung: die Größe des Würfels muss von Hand
	# durchgereicht werden, sonst wirft ein Tray-Würfel dieselbe Riesenlache
	# wie ein Spielwürfel und 30 Stück im Raster waschen den Tisch aus.
	glow_pool.scale = Vector3.ONE * scale_factor * (1.0 + height * 0.08)
	pool_material.set_shader_parameter("tint",
		Vector4(_pool_color.r, _pool_color.g, _pool_color.b, _pool_color.a * fade))

## Weltskalierung des Würfels (Tray und Grube tragen DiceTrayView.DIE_SCALE).
func _die_scale() -> float:
	var basis_scale := global_basis.get_scale()
	return maxf(basis_scale.x, 0.01)

## Farbe und Stärke der Boden-Lache aus dem Zustand: das Kanten-Material gibt
## die Farbe allein vor, sonst mitteln die Seiten-Tints; ganz ohne Material
## bleibt der Ton der kahlen Kanten.
func _refresh_pool() -> void:
	if glow_pool == null:
		return
	glow_pool.visible = pool_allowed and not effects_muted and not _dimmed
	if not glow_pool.visible:
		return
	var color: Color
	var strength: float
	if edge_base != EDGE_COLOR:
		color = intense(edge_base)
		strength = POOL_EDGE_STRENGTH
	else:
		var tints: Array[Color] = []
		for axis in face_base:
			if face_base[axis] != Color.WHITE:
				tints.append(face_base[axis])
		if tints.is_empty():
			color = intense(POOL_BASE_COLOR)
			strength = POOL_BASE_STRENGTH
		else:
			var mixed := Color(0, 0, 0)
			for tint in tints:
				mixed += tint
			color = intense(mixed / float(tints.size()))
			strength = POOL_MATERIAL_STRENGTH
	color *= body_tint
	_pool_color = Color(color.r, color.g, color.b, POOL_ALPHA_PER_STRENGTH * strength)

## Färbt den Kanten-Rahmen absolut (Säume von Wahl, Ersatz und Kandidat im Vorrat).
## Unschattiert, damit exakt die flache Auswahl-Farbe erscheint - beleuchtet
## klemmt derselbe Wert je nach Licht unterschiedlich weg. set_tint stellt
## danach die normale Rahmenfarbe wieder her.
func set_edge_tint(color: Color) -> void:
	if edge_material_res != null:
		edge_material_res.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		edge_material_res.albedo_color = color
		edge_material_res.emission = Color.BLACK  # flach: kein Neon über der Auswahl
	# Balken und Kappen hängen an eigenen Shadern - flat_tint ist dort derselbe
	# flache Auswahl-Modus; _refresh_soul_motion hebt ihn wieder auf.
	for material: ShaderMaterial in [beam_material, cap_material]:
		if material != null:
			material.set_shader_parameter("flat_tint", Vector4(color.r, color.g, color.b, 1.0))

## So dunkel wird ein Würfel unter dem Schleier (geprägter Block im Vorrat).
const DIM := 0.8
var _dim: StandardMaterial3D
var _dimmed := false

## Der Schleier auf EINEM Würfel, die Ziffern bleiben lesbar; nur ein Wechsel schreibt.
func set_dimmed(on: bool) -> void:
	if on == _dimmed:
		return
	_dimmed = on
	if _dim == null:
		_dim = veil()
		_dim.albedo_color.a = DIM
	for part: Node in get_parent().find_children("*", "MeshInstance3D", true, false):
		if part != glow_pool:
			(part as MeshInstance3D).material_overlay = _dim if on else null
	_refresh_pool()

func dimmed() -> bool:
	return _dimmed

## Färbt NUR die Ziffer einer Seite (Auswahl-Hervorhebung); der Körper bleibt
## neutral. Gegenstück: reset_number_tints.
## Der SCHLEIER: legt sich als Überzug auf Körperteile, die zurücktreten sollen; Ziffern bleiben hell.
static func veil() -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = Color(0.0, 0.0, 0.0, 0.0)
	return material

func set_face_number_tint(face_index: int, color: Color) -> void:
	for axis in labels:
		if DiceController.AXIS_FACE_INDEX[axis] == face_index:
			(labels[axis] as Label3D).modulate = color
			return

func reset_number_tints() -> void:
	for axis in labels:
		(labels[axis] as Label3D).modulate = NUMBER_COLOR

## Schreibt eine Augenzahl (FaceValue): ab vier Stellen groß die Kombinationsziffer,
## klein darüber die Größe als Kind-Label - es folgt der Ziffer in Lage und Drehung.
static func write_value(label: Label3D, value: int) -> void:
	label.text = FaceValue.main_text(value)
	var mag := label.get_node_or_null(MAGNITUDE_NAME) as Label3D
	if not FaceValue.is_big(value):
		if mag != null:
			label.remove_child(mag)
			mag.queue_free()
		label.position.y = 0.0
		fit_label(label)
		return
	label.pixel_size = LABEL_PIXEL_SIZE * BIG_DIGIT_SHARE
	label.position.y = -BIG_DIGIT_DROP
	if mag == null:
		mag = Label3D.new()
		mag.name = MAGNITUDE_NAME
		mag.font_size = LABEL_FONT_SIZE
		mag.font = label.font
		mag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		mag.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		mag.alpha_cut = label.alpha_cut
		mag.alpha_scissor_threshold = label.alpha_scissor_threshold
		mag.outline_size = label.outline_size
		mag.outline_modulate = label.outline_modulate
		mag.modulate = MAGNITUDE_COLOR
		mag.layers = label.layers  # spät gebaut: Spiegel-Bit der Ziffer erben
		label.add_child(mag)
	mag.text = FaceValue.magnitude_short(value)
	mag.position = Vector3(0.0, BIG_DIGIT_DROP + MAGNITUDE_RISE, 0.0)
	var font: Font = mag.font if mag.font != null else ThemeDB.fallback_font
	var wide := font.get_string_size(mag.text, HORIZONTAL_ALIGNMENT_CENTER, -1.0,
		mag.font_size).x
	mag.pixel_size = minf(LABEL_PIXEL_SIZE * MAGNITUDE_SHARE,
		LABEL_FIT_EXTENT * 1.2 / maxf(wide, 1.0))

## Spät gebaute Teile erben die Render-Layer eines Seiten-Quads: das Spiegel-Bit des
## Tischglases setzt ScreenReflection nur EINMAL beim Aufbau über den Baum, sonst
## fehlen sie im Spiegelbild. Geerbt statt importiert - dice/ kennt table/ nicht.
func _inherit_layers(part: VisualInstance3D) -> void:
	if not quads.is_empty():
		part.layers = (quads.values()[0] as VisualInstance3D).layers

## Skaliert pixel_size so, dass label.text in LABEL_FIT_EXTENT passt -
## mehrstellige Werte werden proportional verkleinert.
static func fit_label(label: Label3D) -> void:
	var font: Font = label.font if label.font != null else ThemeDB.fallback_font
	var size_px: Vector2 = font.get_string_size(
		label.text, HORIZONTAL_ALIGNMENT_CENTER, -1.0, label.font_size)
	var world_extent: float = maxf(size_px.x, size_px.y) * LABEL_PIXEL_SIZE
	var shrink: float = maxf(1.0, world_extent / LABEL_FIT_EXTENT)
	label.pixel_size = LABEL_PIXEL_SIZE / shrink
