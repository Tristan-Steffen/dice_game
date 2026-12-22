class_name Engraving
extends Resource
## Ein Gravur: die einzige Aufwertungs-Art im Spiel. Nur Anzeige-Infos; die
## Wirkung löst EtchingEffects/MaterialEffects/GameRun über die id auf. ids sind
## Konstanten, damit Tippfehler Compilerfehler sind. Gravuren kommen in drei
## Kategorien: Zahl (verändert Augen), Material (belegt eine Seite), Würfel
## (verdrahtet den ganzen Würfel). Kombinationen wertet die Systemkonsole auf.

enum Rarity { COMMON, UNCOMMON, RARE, EPIC, LEGENDARY }

# categories: ZAHL hebt Augen (nur noch als nackte Netz-Zelle, ohne Archetyp),
# MATERIAL belegt eine Seite (id = Material-id), WÜRFEL wirkt auf den ganzen
# Würfel (nur noch der Pointer, als Sonderposten).
const CATEGORY_NUMBER := "number"
const CATEGORY_MATERIAL := "material"
const CATEGORY_DICE := "dice"

# --- Würfel-Gravur ohne Material: der Pointer (die Kopie im Stempel) ---
const POINTER := "pointer"

## Sonderposten: Spezial-Gravuren, die auf keinem Ikonensatz liegen. Sie behalten
## ihre Kategorie (und damit Paketsorte), liegen aber NICHT im normalen Regal,
## sondern im Sonderbestand: gekauft im Hinterzimmer, versiegelt als Fixinhalt,
## gepresst wie alles andere.
const SPECIAL_IDS := [POINTER]

static func is_special_id(engraving_id: String) -> bool:
	return SPECIAL_IDS.has(engraving_id)

## Ziehgewichte der Sonderposten.
const SPECIAL_WEIGHTS := {POINTER: 1}

## Gewichteter Griff unter den Sonderposten-ids (leer = alle).
static func roll_special_id(among: Array = []) -> String:
	var pool: Array = among if not among.is_empty() else SPECIAL_IDS
	var total := 0
	for id in pool:
		total += int(SPECIAL_WEIGHTS.get(id, 1))
	var pick := randi() % maxi(total, 1)
	for id in pool:
		pick -= int(SPECIAL_WEIGHTS.get(id, 1))
		if pick < 0:
			return String(id)
	return String(pool[0])

## Die käuflichen/ziehbaren Kategorien.
const CATEGORIES := [CATEGORY_NUMBER, CATEGORY_MATERIAL]

## CATEGORY_NUMBER hat keine Gravuren: eine Zahl-Zelle im Stempel ist ein nackter
## Bonus; die Kategorie lebt als Regal- und Paketsorte.

## Konvention: Textur-Dateiname = Gravur-id (gold.jpg, ...).
const TEXTURE_DIR := "res://assets/textures/engravings/"

## Seltenheit -> Akzentfarbe: die EINE Skala jeder Ware (Charm.RARITY_COLORS).
const RARITY_COLORS := {
	Rarity.COMMON: Color(0.78, 0.81, 0.88, 0.55),
	Rarity.UNCOMMON: Color("#3ad17a"),
	Rarity.RARE: Color("#3f6dff"),
	Rarity.EPIC: Color("#a35cff"),
	Rarity.LEGENDARY: Color("#ffc53d"),
}

@export var id: String = ""
@export var display_name: String = ""
@export var description: String = ""
@export var category: String = CATEGORY_NUMBER
@export var rarity: Rarity = Rarity.COMMON
@export var texture_path: String = ""

func rarity_color() -> Color:
	return RARITY_COLORS.get(rarity, RARITY_COLORS[Rarity.COMMON])

static func _make(engraving_id: String, name: String, desc: String, rarity: Rarity, category := CATEGORY_NUMBER) -> Engraving:
	var engraving := Engraving.new()
	engraving.id = engraving_id
	engraving.display_name = name
	engraving.description = desc
	engraving.rarity = rarity
	engraving.category = category
	engraving.texture_path = TEXTURE_DIR + engraving_id + ".jpg"
	return engraving


## Pointer: die Netz-Zelle, die den Serien-Stand ihrer Seite auf die Nachbarseite kopiert.
static func pointer_engraving() -> Engraving:
	return _make(POINTER, "Pointer", "Kopiert beim Prägen die ganze Seite, wie sie bis hierhin steht (Augenzahl, Material samt Stufe), auf die Nachbarseite, auf die er zeigt. Die Kopie überdeckt.", Rarity.EPIC, CATEGORY_DICE)

# --- Material-Gravuren: Name/Beschreibung kommen direkt vom DieMaterial ---

static func material_engraving(material: DieMaterial, rarity: Rarity) -> Engraving:
	return _make(material.id, material.display_name, material.description, rarity, CATEGORY_MATERIAL)

const MATERIAL_RARITY := {
	DieMaterial.GOLD: Rarity.COMMON,
	DieMaterial.AMBER: Rarity.COMMON,
	DieMaterial.GLASS: Rarity.UNCOMMON,
	DieMaterial.BONE: Rarity.UNCOMMON,
	DieMaterial.RUBY: Rarity.UNCOMMON,
	DieMaterial.COPPER: Rarity.UNCOMMON,
	DieMaterial.QUARTZ: Rarity.RARE,
}

## Kanonische Registrierung aller Gravur-Archetypen; die Material-Gravuren
## kommen aus DieMaterial.all().
static func all() -> Array[Engraving]:
	var result: Array[Engraving] = [pointer_engraving()]
	for material in DieMaterial.all():
		result.append(material_engraving(material, MATERIAL_RARITY.get(material.id, Rarity.UNCOMMON)))
	return result

## Archetyp zur id (null bei unbekannter id).
static func by_id(engraving_id: String) -> Engraving:
	for engraving in all():
		if engraving.id == engraving_id:
			return engraving
	return null

## DieMaterial-id hinter dieser Gravur ("" bei Zahl-Gravuren und Sonderposten).
## Spezial-Gravuren belegen nie ein Material - sie behalten nur die Kategorie.
func material_id() -> String:
	if is_special_id(id):
		return ""
	return id if category == CATEGORY_MATERIAL else ""

## Ziehgewicht je Seltenheit - EINE Quelle für jeden Wurf, der eine Gravur zieht.
## Dieselbe Halbierungs-Kurve wie bei den Charms (Charm.RARITY_WEIGHTS), um EPIC
## nach unten fortgesetzt: häufig fällt oft, episch fast nie.
const RARITY_WEIGHTS := {
	Rarity.COMMON: 1.0,
	Rarity.UNCOMMON: 0.55,
	Rarity.RARE: 0.25,
	Rarity.EPIC: 0.12,
	Rarity.LEGENDARY: 0.05,
}

static func rarity_weight(value: Rarity) -> float:
	return float(RARITY_WEIGHTS.get(value, 1.0))

## Ziehgewicht einer Gravur an ihrer id (unbekannt = häufig).
static func weight_of(engraving_id: String) -> float:
	var archetype := by_id(engraving_id)
	return rarity_weight(archetype.rarity) if archetype != null else 1.0

static func rarity_name(value: Rarity) -> String:
	match value:
		Rarity.COMMON:
			return "häufig"
		Rarity.UNCOMMON:
			return "ungewöhnlich"
		Rarity.RARE:
			return "selten"
		Rarity.EPIC:
			return "episch"
		Rarity.LEGENDARY:
			return "legendär"
	return "?"
