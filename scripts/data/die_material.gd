class_name DieMaterial
extends Resource
## Datensatz eines Materials (Belegung EINER Würfelseite).
## Anzeige-Infos hier, Wirkung löst MaterialEffects über die id auf; die
## Gravur-id der Material-Gravuren IST die Material-id.

# --- Material-ids (Single Source of Truth) ---
const RUBY := "ruby"
const AMBER := "amber"
const GOLD := "gold"
const BONE := "bone"
const GLASS := "glass"
const COPPER := "copper"
const QUARTZ := "quartz"

const NONE := ""

## Stufe eines Seiten-Materials: 0 = keins, 1 bis MAX_LEVEL. Stufe 3 entsteht nur durch Heben.
const MAX_LEVEL := 3
const LEVEL_NUMERALS := ["", "", " II", " III"]

## Reihenfolge der Oberflächen-Programme in die_material_face.gdshader (Uniform look).
const LOOKS := [RUBY, AMBER, GOLD, BONE, GLASS, COPPER, QUARTZ]
## Die Stufe als ZAHL von Terrassen: Fuge je Rand als Anteil der Seite, Breite der Terrasse je
## Stufe als Anteil der Einlage. Jede Stufe hat ihre FORM: Quadrat, Achteck, Kreis - auf Distanz
## liest die Form, nicht der Ring. EINE Quelle für 3D und 2D.
const INLAY_GAP := 0.08
const TERRACE_SIDES := [4, 8, 32]
const TERRACE_EDGES := [1.0, 0.96, 0.75]

@export var id: String = ""
@export var display_name: String = ""
## Kurzwirkung und Beschreibung je Stufe (Index = Stufe − 1).
@export var shorts: Array[String] = []
@export var descriptions: Array[String] = []
## UI-Farbe je Stufe (Netz, Karten, Lache); hell genug für die dunkle Ziffer im Netz.
@export var tints: Array[Color] = []
## Grundfarbe der Oberfläche je Stufe am Würfel (linear, wie im Shader).
@export var surfaces: Array[Color] = []
## Glanzfarbe der bewegten Stufe 3.
@export var shine: Color = Color.WHITE
## Leuchtfarbe der Stufe 3: Saum des Kreises, sein kreisender Funke und der Schein auf dem Achteck.
@export var aura: Color = Color.WHITE
## Tönung des Achtecks unter dem Kreis der Stufe 3.
@export var under := Color(0.36, 0.36, 0.36)
## Eigenlicht und Rauheit je Stufe (x, y, z = Stufe 1, 2, 3).
@export var glows := Vector3(0.6, 0.8, 1.0)
@export var roughs := Vector3(0.3, 0.1, 0.05)
@export var metallic: float = 0.0

var tint: Color:
	get:
		return tints[0] if not tints.is_empty() else Color.WHITE
var short: String:
	get:
		return short_for(1)
var description: String:
	get:
		return description_for(1)

static func _make(material_id: String, name: String, short_texts: Array[String],
		descs: Array[String], face_tints: Array[Color], face_surfaces: Array[Color]) -> DieMaterial:
	var material := DieMaterial.new()
	material.id = material_id
	material.display_name = name
	material.shorts = short_texts
	material.descriptions = descs
	material.tints = face_tints
	material.surfaces = face_surfaces
	return material

static func ruby() -> DieMaterial:
	var m := _make(RUBY, "Rubin", ["+4 Mult", "+10 Mult", "+Augen Mult"],
		["+4 Mult, wenn diese Seite in der Kombination liegt.",
		"+10 Mult, wenn diese Seite in der Kombination liegt.",
		"Die Augen dieser Seite als Mult, wenn sie in der Kombination liegt."],
		[Color(0.82, 0.12, 0.29), Color(1.0, 0.07, 0.27), Color(1.0, 0.45, 0.55)],
		[Color(0.74, 0.05, 0.17), Color(0.88, 0.04, 0.17), Color(1.0, 0.05, 0.2)])
	m.shine = Color(1.0, 0.62, 0.66)
	m.aura = Color(1.0, 0.12, 0.3)
	m.glows = Vector3(0.66, 0.8, 1.0)
	m.roughs = Vector3(0.3, 0.08, 0.05)
	return m

static func amber() -> DieMaterial:
	var m := _make(AMBER, "Bernstein", ["+20 + Augen Basis", "10 × Augen Basis", "Augen² Basis"],
		["+20 Basispunkte plus die Augen dieser Seite, wenn sie in der Kombination liegt.",
		"Die zehnfachen Augen dieser Seite als Basispunkte.",
		"Die Augen dieser Seite im Quadrat als Basispunkte."],
		[Color(0.91, 0.48, 0.07), Color(1.0, 0.6, 0.05), Color(1.0, 0.82, 0.35)],
		[Color(0.92, 0.34, 0.05), Color(1.0, 0.5, 0.05), Color(1.0, 0.4, 0.02)])
	m.shine = Color(1.0, 0.88, 0.38)
	m.aura = Color(1.0, 0.45, 0.06)
	m.glows = Vector3(0.6, 0.85, 1.1)
	m.roughs = Vector3(0.3, 0.3, 0.3)
	return m

static func gold() -> DieMaterial:
	var m := _make(GOLD, "Gold", ["+$ Einerstelle", "+$ Einer + Zehner", "+$ Quersumme"],
		["Die Einerstelle der Augen als $, wenn diese Seite in der genommenen Kombination liegt.",
		"Einer- plus Zehnerstelle der Augen als $ (59 → +$14).",
		"Die Quersumme der Augen als $ (9999 → +$36)."],
		[Color(0.94, 0.8, 0.1), Color(1.0, 0.88, 0.2), Color(1.0, 0.97, 0.62)],
		[Color(1.0, 0.74, 0.12), Color(1.0, 0.8, 0.08), Color(1.0, 0.77, 0.06)])
	# Der Glanz bleibt gelb: Weiß verschluckte die Ziffer.
	m.shine = Color(1.0, 0.95, 0.5)
	m.aura = Color(1.0, 0.6, 0.08)
	# Bronze: neutral abgedunkelt kippt Gold ins Oliv.
	m.under = Color(0.42, 0.22, 0.3)
	m.glows = Vector3(0.68, 0.85, 1.0)
	m.roughs = Vector3(0.55, 0.15, 0.05)
	m.metallic = 0.6
	return m

static func bone() -> DieMaterial:
	var m := _make(BONE, "Knochen", ["Seite wächst +3", "Seite wächst 10 %", "Seite wächst 20 %"],
		["Diese Seite wächst dauerhaft +3, wenn sie in der genommenen Kombination liegt.",
		"Diese Seite wächst dauerhaft um 10 % (aufgerundet).",
		"Diese Seite wächst dauerhaft um 20 % (aufgerundet)."],
		[Color(0.9, 0.82, 0.62), Color(0.96, 0.92, 0.8), Color(1.0, 0.98, 0.93)],
		[Color(0.98, 0.9, 0.74), Color(1.0, 0.95, 0.84), Color(1.0, 0.95, 0.85)])
	m.aura = Color(1.0, 0.58, 0.28)
	m.under = Color(0.42, 0.29, 0.19)
	# Bein, nicht Leder: hell und warm, matt mit Poren und Haarrissen.
	m.glows = Vector3(0.68, 0.92, 0.98)
	m.roughs = Vector3(0.9, 0.4, 0.2)
	return m

static func glass() -> DieMaterial:
	var m := _make(GLASS, "Glas", ["Krit ×2", "Krit ×3", "Krit × höchste Ziffer"],
		["Krit ×2; danach schrumpft die Seite dauerhaft um 20 %.",
		"Krit ×3; danach schrumpft die Seite dauerhaft um 20 %.",
		"Krit × die höchste Ziffer der Augen (193 → ×9); danach schrumpft die Seite dauerhaft um 20 %."],
		[Color(0.25, 0.52, 0.9), Color(0.2, 0.65, 1.0), Color(0.55, 0.85, 1.0)],
		[Color(0.36, 0.52, 0.8), Color(0.16, 0.5, 1.0), Color(0.25, 0.6, 1.0)])
	m.aura = Color(0.3, 0.7, 1.0)
	m.glows = Vector3(0.55, 0.8, 1.0)
	m.roughs = Vector3(0.6, 0.05, 0.05)
	return m

static func copper() -> DieMaterial:
	var m := _make(COPPER, "Kupfer", ["+1 ⚡", "+2 ⚡", "+3 ⚡"],
		["+1 ⚡, wenn diese Seite in der genommenen Kombination liegt.",
		"+2 ⚡, wenn diese Seite in der genommenen Kombination liegt.",
		"+3 ⚡, wenn diese Seite in der genommenen Kombination liegt."],
		[Color(0.18, 0.66, 0.54), Color(0.1, 0.88, 0.69), Color(0.5, 1.0, 0.88)],
		[Color(0.16, 0.6, 0.5), Color(0.05, 0.72, 0.56), Color(0.05, 0.76, 0.6)])
	# PATINA-Grün: warm läge es zu dicht an Bernstein.
	m.shine = Color(0.5, 1.0, 0.8)
	m.aura = Color(0.1, 1.0, 0.7)
	m.glows = Vector3(0.62, 0.8, 0.95)
	m.roughs = Vector3(0.7, 0.15, 0.1)
	m.metallic = 0.6
	return m

static func quartz() -> DieMaterial:
	var m := _make(QUARTZ, "Quarz", ["+1 Auslösung", "+2 Auslösungen", "+3 Auslösungen"],
		["Diese Seite zündet +1 Mal, wenn sie in der Kombination liegt.",
		"Diese Seite zündet +2 Mal, wenn sie in der Kombination liegt.",
		"Diese Seite zündet +3 Mal, wenn sie in der Kombination liegt."],
		[Color(0.8, 0.83, 0.97), Color(0.88, 0.9, 1.0), Color(0.95, 0.96, 1.0)],
		[Color(0.68, 0.71, 0.9), Color(0.84, 0.88, 1.0), Color(0.73, 0.78, 1.0)])
	# Eisblau: neutral läge es auf dem grauen Rahmen, satter bei Glas, violett bei der Energie.
	m.shine = Color(0.85, 0.9, 1.0)
	m.aura = Color(0.3, 0.48, 1.0)
	m.glows = Vector3(0.66, 0.86, 1.0)
	m.roughs = Vector3(0.3, 0.04, 0.04)
	return m

## Kanonische Registrierung aller ERWERBBAREN Materialien - jede Ziehung, jede
## Gravur und jeder Würfelkauf rollt aus dieser Liste.
static func all() -> Array[DieMaterial]:
	return [ruby(), amber(), gold(), bone(), glass(), copper(), quartz()]

## Einmal gebaut: der Katalog-Neubau je Abfrage kostete ~30× pro apply_definition
## und war der halbe Ruckler beim Würfeln. Die Records sind schreibgeschützt.
static var _by_id := {}

static func by_id(material_id: String) -> DieMaterial:
	if _by_id.is_empty():
		for material in all():
			_by_id[material.id] = material
	return _by_id.get(material_id)

static func is_valid_id(material_id: String) -> bool:
	return by_id(material_id) != null

## UI-Farbe zur id in ihrer Stufe - Weiß bei NONE/unbekannt (kein Sonderfall in der Anzeige).
static func tint_for(material_id: String, level := 1) -> Color:
	var material := by_id(material_id)
	return material.tint_at(level) if material != null else Color.WHITE

func tint_at(level: int) -> Color:
	return tints[clampi(level, 1, tints.size()) - 1]

func surface_at(level: int) -> Color:
	return surfaces[clampi(level, 1, surfaces.size()) - 1]

## Die Einlage einer Seite (face = ganze Seite, ohne die Fuge am Rand).
static func inlay_rect(face: Rect2) -> Rect2:
	return face.grow_individual(-face.size.x * INLAY_GAP, -face.size.y * INLAY_GAP,
		-face.size.x * INLAY_GAP, -face.size.y * INLAY_GAP)

## Der Rahmen der Terrasse der Stufe tier (1 = die ganze Einlage), mittig in der Einlage.
static func terrace_rect(inlay: Rect2, tier: int) -> Rect2:
	var edge: float = TERRACE_EDGES[clampi(tier, 1, MAX_LEVEL) - 1]
	var size := inlay.size * edge
	return Rect2(inlay.get_center() - size * 0.5, size)

## Der Umriß der Terrasse, um grow nach außen versetzt.
static func terrace_outline(inlay: Rect2, tier: int, grow := 0.0) -> PackedVector2Array:
	var sides: int = TERRACE_SIDES[clampi(tier, 1, MAX_LEVEL) - 1]
	var rect := terrace_rect(inlay, tier).grow(grow)
	# Vielecke tragen ihr Maß über die flachen Seiten, darum der Zuschlag auf den Eckradius.
	var reach := rect.size * 0.5 / cos(PI / sides)
	var points := PackedVector2Array()
	for k in sides:
		points.append(rect.get_center() + Vector2.from_angle(TAU * (k + 0.5) / sides) * reach)
	return points

## Farbe einer Terrasse unter der Stufe level: nur das Achteck unter dem Kreis liegt dunkel.
static func tier_color(color: Color, tier: int, level: int, shade := Color(0.36, 0.36, 0.36)) -> Color:
	return color * shade if tier == 2 and level >= MAX_LEVEL else color

## Index des Oberflächen-Programms im Seiten-Shader.
func look() -> int:
	return LOOKS.find(id)

func short_for(level: int) -> String:
	return _text_at(shorts, level)

func description_for(level: int) -> String:
	return _text_at(descriptions, level)

static func _text_at(texts: Array[String], level: int) -> String:
	if texts.is_empty():
		return ""
	return texts[clampi(level, 1, texts.size()) - 1]

## Name samt Stufe: „Rubin“, „Rubin II“, „Rubin III“.
func name_for(level: int) -> String:
	return display_name + String(LEVEL_NUMERALS[clampi(level, 0, MAX_LEVEL)])

## Kurz-Erklärzeile einer Seite fürs Hover-Feld ("" ohne Material): «Name Stufe»: Wirkung.
static func face_hint(material_id: String, level := 1) -> String:
	var material := by_id(material_id)
	if material == null:
		return ""
	return "%s: %s" % [material.name_for(level), material.short_for(level)]

## Die EINE Oberflächen-Textur des Würfelkörpers (Kanten, blanke Seite); null, falls sie fehlt.
const BASE_TEXTURE_PATH := "res://assets/textures/dice/dice_base.png"

static var _base_texture: Texture2D
static var _base_texture_loaded := false

static func base_texture() -> Texture2D:
	if not _base_texture_loaded:
		_base_texture_loaded = true
		if ResourceLoader.exists(BASE_TEXTURE_PATH):
			_base_texture = load(BASE_TEXTURE_PATH)
	return _base_texture
