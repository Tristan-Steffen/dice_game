class_name Charm
extends Resource
## Datensatz eines Charms: nur Anzeige-Infos, die Wirkung löst CharmEffects
## über die id auf. Ein neuer Charm braucht eine Fabrikmethode hier (plus
## all()-Eintrag) und die Wirkung in CharmEffects - verdrahtet über dieselbe
## id-Konstante, damit ein Tippfehler Compilerfehler statt stiller No-op ist.

# --- Charm-ids (Single Source of Truth) ---
const RABBITS_FOOT := "rabbits_foot"
const LUCKY_CIGARETTES := "lucky_cigarettes"
const FOX_TAIL := "fox_tail"
const PENCIL_STUB := "pencil_stub"
const TOP_HAT := "top_hat"
const SILVER_DOLLAR := "silver_dollar"
const EIGHT_KNOT := "eight_knot"
const HORSESHOE := "horseshoe"
const LADYBUG := "ladybug"
const PEARL_NECKLACE := "pearl_necklace"
const RAINBOW_TROUT := "rainbow_trout"
const OLD_PENNY := "old_penny"
const CHIMNEY_SWEEP := "chimney_sweep"
const COLLECTORS_AMULET := "collectors_amulet"

# Effektkatalog-Charms (Obsidian "12 Charms - Effektkatalog"):
# Wurf & Neuwurf
const PENDULUM := "pendulum"
const ALL_OR_NOTHING := "all_or_nothing"
const ANCHOR := "anchor"
# Augen & Werte
const ECHO_CHAMBER := "echo_chamber"
const TWIN_RING := "twin_ring"
const CULT_OF_ONE := "cult_of_one"
const STREET_SWEEPER := "street_sweeper"
const EQUAL_GRIND := "equal_grind"
const SMALL_FRY := "small_fry"
const BEHERIT := "beherit"
const HIGH_STACKER := "high_stacker"
const FRONT_RUNNER := "front_runner"
const QUADRATURE := "quadrature"
const SIX_PACK := "six_pack"
const PROTECTION_MONEY := "protection_money"
const WATERFALL := "waterfall"
# Kombinationen & Wertung
const HOUSE_JOKER := "house_joker"
const FREE_DRINK := "free_drink"
const SPOTLIGHT := "spotlight"
const FULL_COUNTER := "full_counter"
const MOMENTUM := "momentum"
const AFTER_WORK_BEER := "after_work_beer"
const BROADBAND := "broadband"
const EVEN_COMPANY := "even_company"
const ODD_PATH := "odd_path"
const SNAKE_EYES := "snake_eyes"
const DOUBLE_BOTTOM := "double_bottom"
# Farkle
const BROKEN_MIRROR := "broken_mirror"
const GRANDFATHER_CLOCK := "grandfather_clock"
const SHARD_COURT := "shard_court"
const GALLOWS_HUMOR := "gallows_humor"
const PHOENIX_FEATHER := "phoenix_feather"
const PATCHWORK_RUG := "patchwork_rug"
# Geld
const GOLD_RUSH := "gold_rush"
const RAG_COLLECTOR := "rag_collector"
const INTEREST_PENNY := "interest_penny"
const STREET_MUSICIAN := "street_musician"
const EMERGENCY_FUND := "emergency_fund"
const CASH_DISCOUNT := "cash_discount"
const HIGH_FLYER := "high_flyer"
# Materialien (Seiten)
const MIDAS_GLOVE := "midas_glove"
const GOLD_VEIN := "gold_vein"
const GOLDSMITH := "goldsmith"
const AMBER_ROOM := "amber_room"
const BLOOD_DIAMOND := "blood_diamond"
const BONE_GLUE := "bone_glue"
const BONE_MARROW := "bone_marrow"
const GLASSBLOWER_LUNG := "glassblower_lung"
const MERCURY_VAPOR := "mercury_vapor"
const DISPLAY_CASE := "display_case"
const RECTIFIER := "rectifier"
# Coupons & Packs
const BARGAIN_HUNTER := "bargain_hunter"
const STAMP_MACHINE := "stamp_machine"
# Pool & Trays
const RECYCLING := "recycling"
const SEDIMENT := "sediment"
# Verträge mit dem Haus
# Meta & Totem-Reihe
const PARROT_TOTEM := "parrot_totem"
const ECHO_TOTEM := "echo_totem"
const HERMIT_CRAB := "hermit_crab"
# Energie & Serie
const DYNAMO := "dynamo"
const STANDBY_LIGHT := "standby_light"
const SOLDERING_IRON := "soldering_iron"
# Werkbank
const KILN := "kiln"
const CLAMP := "clamp"
# Nebenwette & Hinterzimmer
const FENCED_GOODS := "fenced_goods"
const JACKPOT_BELL := "jackpot_bell"
const DEPOSIT_SHELF := "deposit_shelf"
const TIP_JAR := "tip_jar"
const CONSOLATION_PRIZE := "consolation_prize"
# Auslösungen & Zählreihenfolge
const FACTORY_FINISH := "factory_finish"
const BOTTLE_RACK := "bottle_rack"
const PRESSURE_GAUGE := "pressure_gauge"
const EMPTY_PLINTH := "empty_plinth"
const ODOMETER := "odometer"
const TAIL_LIGHT := "tail_light"
const STROBE := "strobe"
const METRONOME := "metronome"
# Erkennung, Hand-Spanne & Vorrat
const GAP_TOOTH := "gap_tooth"
const INVENTORY := "inventory"
# Fumbles als Laufzähler
const GALLOWS_REPRIEVE := "gallows_reprieve"
const BLACK_CAT := "black_cat"
# Balken, Hand & Beute
const BOOTSTRAP := "bootstrap"
const CRYSTAL_BALL := "crystal_ball"
const REVOLVING_DOOR := "revolving_door"
const DOMINO := "domino"
const BACKUP_COPY := "backup_copy"
const FLASHBULB := "flashbulb"
const ALTIMETER := "altimeter"
const BAR_TAP := "bar_tap"
const RELIEF_VALVE := "relief_valve"
const PERPETUAL_MOTION := "perpetual_motion"
const CARBON_PAPER := "carbon_paper"
const COIN_SIEVE := "coin_sieve"
const SPARE_CANISTER := "spare_canister"
# Essenz-Charms: je einer für jede Essenz ab "selten" - siehe ESSENCE_REQUIREMENT.
const AMALGAM := "amalgam"
const LEAD_APRON := "lead_apron"
const STORM_GLASS := "storm_glass"
const LIGHTNING_ROD := "lightning_rod"
const DARKROOM := "darkroom"
const PRESSURE_VESSEL := "pressure_vessel"
const AQUA_FORTIS := "aqua_fortis"
const CONTRAST_AGENT := "contrast_agent"
const CENSER := "censer"
const SOLAR_SAIL := "solar_sail"
const STORM_FRONT := "storm_front"
const GLAZE_BRUSH := "glaze_brush"
const FLUORESCENT_TUBE := "fluorescent_tube"
const POLARIZER := "polarizer"
const ALKAHEST := "alkahest"
const MAGNETIC_TRAP := "magnetic_trap"
const CAMOUFLAGE := "camouflage"
const CUTTING_TORCH := "cutting_torch"
const MODERATOR := "moderator"
const METEORITE := "meteorite"
const MYCELIUM := "mycelium"
const HIGHLIGHTER := "highlighter"
const ASH_CLOUD := "ash_cloud"
const ICE_MIRROR := "ice_mirror"
const POLAR_DAY := "polar_day"
const MAGNETAR := "magnetar"
const RADIO_TELESCOPE := "radio_telescope"

## Essenz, die ein Charm verstärkt (Charm-id -> Essence-id). Sie ist zugleich
## seine ANGEBOTS-BEDINGUNG: ein solcher Charm liegt nur im Laden (Auslage,
## Schwarzmarkt), wenn diese Essenz wirklich im Pool steckt - sonst wäre
## er eine tote Karte, und zwanzig tote Karten verdünnen den Topf.
## Die Quecksilberlampe steht bewusst NICHT hier: sie gehört keiner
## einzelnen Essenz, sondern jedem Auslösungs-Faktor.
const ESSENCE_REQUIREMENT := {
	AMALGAM: Essence.MERCURY_VAPOR,
	LEAD_APRON: Essence.RADON,
	STORM_GLASS: Essence.ST_ELMOS_FIRE,
	LIGHTNING_ROD: Essence.BALL_LIGHTNING,
	DARKROOM: Essence.PHOTON_GAS,
	PRESSURE_VESSEL: Essence.RADIATION_PRESSURE,
	AQUA_FORTIS: Essence.CYANIDE,
	CONTRAST_AGENT: Essence.XRAY,
	CENSER: Essence.MIASMA,
	SOLAR_SAIL: Essence.SOLAR_WIND,
	STORM_FRONT: Essence.OZONE,
	GLAZE_BRUSH: Essence.VARNISH,
	FLUORESCENT_TUBE: Essence.PHOSPHORESCENCE,
	POLARIZER: Essence.AURORA,
	ALKAHEST: Essence.QUINTESSENCE,
	MAGNETIC_TRAP: Essence.ANTIMATTER,
	MODERATOR: Essence.CHERENKOV,
	METEORITE: Essence.SHOOTING_STAR,
	MYCELIUM: Essence.FOXFIRE,
	HIGHLIGHTER: Essence.BLACK_LIGHT,
	ASH_CLOUD: Essence.VOLCANIC_LIGHTNING,
	ICE_MIRROR: Essence.LIGHT_PILLAR,
	POLAR_DAY: Essence.MIDNIGHT_SUN,
	MAGNETAR: Essence.GAMMA_BURST,
	RADIO_TELESCOPE: Essence.BACKGROUND_RADIATION,
	# Ab hier auch HÄUFIGE Essenzen: die Tabelle ist die Angebots-Regel, die
	# Pflicht "je Essenz ab selten genau ein Charm" bleibt davon unberührt.
	CAMOUFLAGE: Essence.KRYPTON,
	CUTTING_TORCH: Essence.ACETYLENE,
}

## Essenz, die dieser Charm voraussetzt ("" = keine).
static func essence_requirement(charm_id: String) -> String:
	return String(ESSENCE_REQUIREMENT.get(charm_id, ""))

## Die Charms, die dem Spieler überhaupt angeboten werden dürfen: alles ohne
## Essenz-Bedingung plus die, deren Essenz er besitzt. EINE Quelle für Auslage
## und Schwarzmarkt.
static func offerable(pool: Array[Charm], owned_essence_ids: Array[String]) -> Array[Charm]:
	var out: Array[Charm] = []
	for charm in pool:
		var needed := essence_requirement(charm.id)
		if needed != "" and not owned_essence_ids.has(needed):
			continue
		out.append(charm)
	return out

## Konvention: Modell-Dateiname = Charm-id (rabbits_foot.glb, ...). Fehlt die
## Datei, bleibt model_path leer und CharmRowView zeigt den Platzhalter.
const MODEL_DIR := "res://assets/models/"

# Raritäten: steuern Shop-Häufigkeit (rarity_weight/pick_weighted) und das
# Kantenlicht der Tisch-Vitrine (rarity_color/CharmRowView).
const RARITY_COMMON := "common"
const RARITY_UNCOMMON := "uncommon"
const RARITY_RARE := "rare"
const RARITY_EPIC := "epic"
const RARITY_LEGENDARY := "legendary"

## Rarität je Charm-id; jeder Charm in all() MUSS hier stehen (per Test
## abgesichert). _make schlägt nach, Standard COMMON.
const RARITIES := {
	# Wurf & Neuwurf
	PENDULUM: RARITY_UNCOMMON,
	ALL_OR_NOTHING: RARITY_UNCOMMON,
	ANCHOR: RARITY_RARE,
	# Augen & Werte
	RABBITS_FOOT: RARITY_COMMON,
	LUCKY_CIGARETTES: RARITY_COMMON,
	FOX_TAIL: RARITY_COMMON,
	PENCIL_STUB: RARITY_COMMON,
	TOP_HAT: RARITY_COMMON,
	SILVER_DOLLAR: RARITY_COMMON,
	EIGHT_KNOT: RARITY_COMMON,
	ECHO_CHAMBER: RARITY_UNCOMMON,
	TWIN_RING: RARITY_UNCOMMON,
	CULT_OF_ONE: RARITY_RARE,
	STREET_SWEEPER: RARITY_UNCOMMON,
	EQUAL_GRIND: RARITY_RARE,
	SMALL_FRY: RARITY_COMMON,
	BEHERIT: RARITY_UNCOMMON,
	HIGH_STACKER: RARITY_UNCOMMON,
	FRONT_RUNNER: RARITY_COMMON,
	QUADRATURE: RARITY_UNCOMMON,
	SIX_PACK: RARITY_RARE,
	PROTECTION_MONEY: RARITY_UNCOMMON,
	WATERFALL: RARITY_UNCOMMON,
	# Kombinationen & Wertung
	HOUSE_JOKER: RARITY_COMMON,
	FREE_DRINK: RARITY_COMMON,
	SPOTLIGHT: RARITY_RARE,
	HORSESHOE: RARITY_COMMON,
	RAINBOW_TROUT: RARITY_COMMON,
	PEARL_NECKLACE: RARITY_COMMON,
	LADYBUG: RARITY_COMMON,
	FULL_COUNTER: RARITY_EPIC,
	MOMENTUM: RARITY_RARE,
	AFTER_WORK_BEER: RARITY_RARE,
	BROADBAND: RARITY_COMMON,
	EVEN_COMPANY: RARITY_UNCOMMON,
	ODD_PATH: RARITY_UNCOMMON,
	SNAKE_EYES: RARITY_COMMON,
	DOUBLE_BOTTOM: RARITY_RARE,
	# Farkle
	CHIMNEY_SWEEP: RARITY_RARE,
	BROKEN_MIRROR: RARITY_LEGENDARY,
	GRANDFATHER_CLOCK: RARITY_RARE,
	SHARD_COURT: RARITY_COMMON,
	GALLOWS_HUMOR: RARITY_COMMON,
	PHOENIX_FEATHER: RARITY_LEGENDARY,
	PATCHWORK_RUG: RARITY_UNCOMMON,
	# Geld
	OLD_PENNY: RARITY_COMMON,
	GOLD_RUSH: RARITY_RARE,
	RAG_COLLECTOR: RARITY_UNCOMMON,
	INTEREST_PENNY: RARITY_UNCOMMON,
	STREET_MUSICIAN: RARITY_COMMON,
	EMERGENCY_FUND: RARITY_COMMON,
	CASH_DISCOUNT: RARITY_UNCOMMON,
	HIGH_FLYER: RARITY_UNCOMMON,
	# Materialien (Seiten)
	MIDAS_GLOVE: RARITY_RARE,
	GOLD_VEIN: RARITY_RARE,
	GOLDSMITH: RARITY_UNCOMMON,
	AMBER_ROOM: RARITY_UNCOMMON,
	BLOOD_DIAMOND: RARITY_UNCOMMON,
	BONE_GLUE: RARITY_UNCOMMON,
	BONE_MARROW: RARITY_UNCOMMON,
	GLASSBLOWER_LUNG: RARITY_COMMON,
	MERCURY_VAPOR: RARITY_LEGENDARY,
	DISPLAY_CASE: RARITY_RARE,
	RECTIFIER: RARITY_RARE,
	# Coupons & Packs
	BARGAIN_HUNTER: RARITY_COMMON,
	STAMP_MACHINE: RARITY_RARE,
	# Pool & Trays
	RECYCLING: RARITY_UNCOMMON,
	SEDIMENT: RARITY_UNCOMMON,
	# Verträge mit dem Haus
	# Meta & Totem-Reihe
	COLLECTORS_AMULET: RARITY_UNCOMMON,
	PARROT_TOTEM: RARITY_LEGENDARY,
	ECHO_TOTEM: RARITY_LEGENDARY,
	HERMIT_CRAB: RARITY_COMMON,
	# Energie & Serie
	DYNAMO: RARITY_UNCOMMON,
	STANDBY_LIGHT: RARITY_RARE,
	SOLDERING_IRON: RARITY_RARE,
	# Werkbank
	KILN: RARITY_LEGENDARY,
	CLAMP: RARITY_UNCOMMON,
	# Nebenwette & Hinterzimmer
	FENCED_GOODS: RARITY_UNCOMMON,
	JACKPOT_BELL: RARITY_UNCOMMON,
	DEPOSIT_SHELF: RARITY_COMMON,
	TIP_JAR: RARITY_COMMON,
	CONSOLATION_PRIZE: RARITY_COMMON,
	# Auslösungen & Zählreihenfolge
	FACTORY_FINISH: RARITY_COMMON,
	BOTTLE_RACK: RARITY_UNCOMMON,
	PRESSURE_GAUGE: RARITY_COMMON,
	EMPTY_PLINTH: RARITY_COMMON,
	ODOMETER: RARITY_RARE,
	TAIL_LIGHT: RARITY_UNCOMMON,
	STROBE: RARITY_UNCOMMON,
	METRONOME: RARITY_COMMON,
	GAP_TOOTH: RARITY_RARE,
	INVENTORY: RARITY_RARE,
	# Fumbles
	GALLOWS_REPRIEVE: RARITY_EPIC,
	BLACK_CAT: RARITY_UNCOMMON,
	# Essenz-Charms: die Rarität misst die STÄRKE mit der Essenz, nicht die Nische -
	# die Nische regelt schon die Angebots-Kopplung (ESSENCE_REQUIREMENT).
	AMALGAM: RARITY_RARE,
	LEAD_APRON: RARITY_RARE,
	STORM_GLASS: RARITY_RARE,
	LIGHTNING_ROD: RARITY_RARE,
	DARKROOM: RARITY_RARE,
	PRESSURE_VESSEL: RARITY_UNCOMMON,
	AQUA_FORTIS: RARITY_RARE,
	CONTRAST_AGENT: RARITY_UNCOMMON,
	CENSER: RARITY_RARE,
	SOLAR_SAIL: RARITY_RARE,
	STORM_FRONT: RARITY_RARE,
	GLAZE_BRUSH: RARITY_RARE,
	FLUORESCENT_TUBE: RARITY_LEGENDARY,
	POLARIZER: RARITY_LEGENDARY,
	ALKAHEST: RARITY_LEGENDARY,
	MAGNETIC_TRAP: RARITY_LEGENDARY,
	CAMOUFLAGE: RARITY_UNCOMMON,
	CUTTING_TORCH: RARITY_RARE,
	MODERATOR: RARITY_RARE,
	METEORITE: RARITY_RARE,
	MYCELIUM: RARITY_RARE,
	HIGHLIGHTER: RARITY_RARE,
	ASH_CLOUD: RARITY_RARE,
	ICE_MIRROR: RARITY_RARE,
	POLAR_DAY: RARITY_RARE,
	# Legendäre Essenzen tragen legendäre Charms (wie Polarfilter/Alkahest).
	MAGNETAR: RARITY_LEGENDARY,
	RADIO_TELESCOPE: RARITY_LEGENDARY,
	BOOTSTRAP: RARITY_EPIC,
	CRYSTAL_BALL: RARITY_RARE,
	REVOLVING_DOOR: RARITY_UNCOMMON,
	DOMINO: RARITY_EPIC,
	BACKUP_COPY: RARITY_UNCOMMON,
	FLASHBULB: RARITY_EPIC,
	ALTIMETER: RARITY_RARE,
	BAR_TAP: RARITY_UNCOMMON,
	RELIEF_VALVE: RARITY_EPIC,
	PERPETUAL_MOTION: RARITY_EPIC,
	CARBON_PAPER: RARITY_LEGENDARY,
	COIN_SIEVE: RARITY_RARE,
	SPARE_CANISTER: RARITY_RARE,
}

const RARITY_WEIGHTS := {
	RARITY_COMMON: 1.0,
	RARITY_UNCOMMON: 0.55,
	RARITY_RARE: 0.25,
	RARITY_EPIC: 0.17,  # [U]
	RARITY_LEGENDARY: 0.1,
}

## Die EINE Skala jeder Ware: Weiß, Grün, Blau, Violett, Gold.
const RARITY_COLORS := {
	RARITY_COMMON: Color(0.85, 0.9, 1.0),
	RARITY_UNCOMMON: Color(0.3, 1.0, 0.5),
	RARITY_RARE: Color(0.25, 0.55, 1.0),
	RARITY_EPIC: Color(0.75, 0.35, 1.0),
	RARITY_LEGENDARY: Color(1.0, 0.75, 0.2),
}

@export var id: String = ""
@export var display_name: String = ""
@export var description: String = ""
@export var rarity: String = RARITY_COMMON
@export var model_path: String = ""  # leer = Platzhalter-Modell
## Ladenpreis nach Seltenheit (RARITY_PRICES); Rabatte rechnet CharmEffects.charm_price.
@export var price: int = 6
## Basis-Verkaufswert: der halbe Ladenpreis, abgerundet.
@export var sell_value: int = 3
## Verbleibende Ladungen am Exemplar (nur Flickenteppich); leer wirkt er nicht mehr.
@export var charges: int = 0

static func _make(charm_id: String, name: String, desc: String) -> Charm:
	var charm := Charm.new()
	charm.id = charm_id
	charm.display_name = name
	charm.description = desc
	charm.rarity = RARITIES.get(charm_id, RARITY_COMMON)
	charm.price = int(RARITY_PRICES.get(charm.rarity, RARITY_PRICES[RARITY_COMMON]))
	charm.sell_value = maxi(1, charm.price / 2)
	var candidate := MODEL_DIR + charm_id + ".glb"
	if ResourceLoader.exists(candidate):
		charm.model_path = candidate
	return charm

## Ladenpreis je Seltenheit. [U]
const RARITY_PRICES := {
	RARITY_COMMON: 8,
	RARITY_UNCOMMON: 18,
	RARITY_RARE: 40,
	RARITY_EPIC: 80,
	RARITY_LEGENDARY: 150,
}

## Besitz dämpft das Ziehgewicht: ein schon gehaltener Archetyp bleibt kaufbar,
## drängelt sich aber nicht mehr vor die ungesehenen.
const OWNED_WEIGHT_FACTOR := 0.5

func rarity_weight() -> float:
	return RARITY_WEIGHTS.get(rarity, 1.0)

func rarity_color() -> Color:
	return RARITY_COLORS.get(rarity, RARITY_COLORS[RARITY_COMMON])

## Ziehgewicht dieses Archetyps: Rarität, halbiert wenn er in owned_ids steht.
func pick_weight(owned_ids: Array[String] = []) -> float:
	return rarity_weight() * (OWNED_WEIGHT_FACTOR if owned_ids.has(id) else 1.0)

## Zieht gewichtet nach Rarität und Besitz; candidates darf nicht leer sein.
## rarity_factors (Seltenheit -> Faktor) hebt einzelne Seltenheiten (Kennerblick).
static func pick_weighted(candidates: Array[Charm], owned_ids: Array[String] = [],
		rarity_factors: Dictionary = {}) -> Charm:
	var total := 0.0
	for charm in candidates:
		total += charm.pick_weight(owned_ids) * float(rarity_factors.get(charm.rarity, 1.0))
	var roll := randf() * total
	for charm in candidates:
		roll -= charm.pick_weight(owned_ids) * float(rarity_factors.get(charm.rarity, 1.0))
		if roll <= 0.0:
			return charm
	return candidates.back()

# --- Augenwert-Charms ---

static func rabbits_foot() -> Charm:
	return _make(RABBITS_FOOT, "Hasenpfote", "Jede Endziffer 6: +1 Auslösung.")

static func lucky_cigarettes() -> Charm:
	return _make(LUCKY_CIGARETTES, "Glückszigaretten", "Jede Endziffer 1 zählt als 6 (11 → 16).")

static func fox_tail() -> Charm:
	return _make(FOX_TAIL, "Fuchsschwanz", "Jede Endziffer 3 zählt als 4 (13 → 14).")

static func pencil_stub() -> Charm:
	return _make(PENCIL_STUB, "Croupier-Bleistift", "Jede Endziffer 2 zählt als 3 (12 → 13).")

static func top_hat() -> Charm:
	return _make(TOP_HAT, "Zylinderhut", "Jede Endziffer 4 zählt als 5 (14 → 15).")

static func silver_dollar() -> Charm:
	return _make(SILVER_DOLLAR, "Silberdollar", "Jede Endziffer 5 zählt als 6 (15 → 16).")

## Der Knoten zieht beide Nachbarn zur 8.
static func eight_knot() -> Charm:
	return _make(EIGHT_KNOT, "Achterknoten", "Jede Endziffer 7 und 9 zählt als 8 (17 → 18).")

# --- Wertungs-Charms ---

static func horseshoe() -> Charm:
	return _make(HORSESHOE, "Hufeisen", "Full House: +8 Mult.")

static func ladybug() -> Charm:
	return _make(LADYBUG, "Marienkäfer", "Paar: +4 Mult.")

static func pearl_necklace() -> Charm:
	return _make(PEARL_NECKLACE, "Perlenkette", "Dreierpasch: +6 Mult.")

static func rainbow_trout() -> Charm:
	return _make(RAINBOW_TROUT, "Regenbogenforelle", "Straße: +8 Mult.")

# --- Geld-Charms ---

static func old_penny() -> Charm:
	return _make(OLD_PENNY, "Glücksgroschen", "Etappenende: +$8, nach jeder Auszahlung $3 mehr.")

# --- Farkle-Charms ---

static func chimney_sweep() -> Charm:
	return _make(CHIMNEY_SWEEP, "Schornsteinfeger", "Erster Fumble jedes Blocks je Etappe: vergeben, die Hand läuft weiter.")

# --- Meta-Charm ---

static func collectors_amulet() -> Charm:
	return _make(COLLECTORS_AMULET, "Sammler-Amulett", "+2 Mult je anderem Charm.")

# === Effektkatalog-Charms ====================================================

# --- Wurf & Neuwurf ---

static func pendulum() -> Charm:
	return _make(PENDULUM, "Pendel", "+2 Mult je neu geworfenem Würfel, −6 je genommener Hand (min. 0).")

static func all_or_nothing() -> Charm:
	return _make(ALL_OR_NOTHING, "Roter Knopf", "Alle 6 Würfel neu geworfen: nächste Hand +15 Mult.")

static func anchor() -> Charm:
	return _make(ANCHOR, "Anker", "Erster Neuwurf jeder Hand kann nicht fumblen.")

# --- Augen & Werte ---

static func echo_chamber() -> Charm:
	return _make(ECHO_CHAMBER, "Echo-Kammer", "Erster gewerteter Würfel: +1 Auslösung.")

static func twin_ring() -> Charm:
	return _make(TWIN_RING, "Zwillingsring", "Krit ×(1 + Paare im Wurf).")

static func cult_of_one() -> Charm:
	return _make(CULT_OF_ONE, "Einserkult", "Krit ×(1 + Zahl der gewerteten Endziffern 1).")

static func street_sweeper() -> Charm:
	return _make(STREET_SWEEPER, "Straßenbesen", "Straße: +15 Basispunkte je Würfel.")

static func equal_grind() -> Charm:
	return _make(EQUAL_GRIND, "Gleichschliff", "Gewerteter Würfel mit 6 gleichen Seiten: +(Augenzahl) Mult.")

static func small_fry() -> Charm:
	return _make(SMALL_FRY, "Kleinvieh", "Jede gewertete Endziffer 1 und 2: +5 Basispunkte, +2 Mult.")

static func beherit() -> Charm:
	return _make(BEHERIT, "Beherit", "Ab 5 gewerteten Würfeln: Krit ×(1 + niedrigste Augenzahl).")

static func high_stacker() -> Charm:
	return _make(HIGH_STACKER, "Hochstapler", "+(niedrigste gewertete Augenzahl) Mult.")

static func front_runner() -> Charm:
	return _make(FRONT_RUNNER, "Vorreiter", "+(Augensumme aller liegenden Würfel) Basispunkte.")

static func quadrature() -> Charm:
	return _make(QUADRATURE, "Quadratur", "Ab 4 gewerteten Würfeln: der niedrigste gibt +(Augenzahl²) Basispunkte.")

static func six_pack() -> Charm:
	return _make(SIX_PACK, "Sechserpack", "Hand mit allen 6 Würfeln: jeder +1 Auslösung.")

static func protection_money() -> Charm:
	return _make(PROTECTION_MONEY, "Schutzgeld", "Nach jeder Hand: jede gewertete Seite wächst dauerhaft um +10 und kostet $3.")

static func waterfall() -> Charm:
	return _make(WATERFALL, "Wasserfall", "Jede gezählte Augenzahl unter der letzten auslösenden: +(Augenzahl) Basispunkte.")

# --- Kombinationen & Wertung ---

static func house_joker() -> Charm:
	return _make(HOUSE_JOKER, "Hausjoker", "+4 Mult.")

static func free_drink() -> Charm:
	return _make(FREE_DRINK, "Freigetränk", "+30 Basispunkte.")

static func spotlight() -> Charm:
	return _make(SPOTLIGHT, "Rampenlicht", "Je Etappe steht eine Kombination im Rampenlicht: gewertet wächst sie dauerhaft um +5 Basispunkte und +2 Mult (einmal je Etappe).")

static func full_counter() -> Charm:
	return _make(FULL_COUNTER, "Vollzähler", "Alle liegenden Würfel werden gewertet.")

static func momentum() -> Charm:
	return _make(MOMENTUM, "Schwungrad", "+2 Mult je Hand in Folge ohne Fumble. Jede Etappe beginnt neu.")

static func after_work_beer() -> Charm:
	return _make(AFTER_WORK_BEER, "Feierabendbier", "Letzter Einsatz eines Blocks: Krit ×4.")

static func broadband() -> Charm:
	return _make(BROADBAND, "Mehrfachstecker", "+5 Basispunkte je Würfel der Kombination.")

static func even_company() -> Charm:
	return _make(EVEN_COMPANY, "Wasserwaage", "Nur gerade Augenzahlen: +8 Mult.")

static func odd_path() -> Charm:
	return _make(ODD_PATH, "Schiefer Turm", "Nur ungerade Augenzahlen: +8 Mult.")

static func snake_eyes() -> Charm:
	return _make(SNAKE_EYES, "Snake Eyes", "Kombination nur aus Endziffern 1: Krit ×(Zahl ihrer Würfel).")

static func double_bottom() -> Charm:
	return _make(DOUBLE_BOTTOM, "Dreifacher Boden", "Basispunkte der Kombination ×3.")

# --- Farkle ---

static func broken_mirror() -> Charm:
	return _make(BROKEN_MIRROR, "Zerbrochener Spiegel", "Fumble: alle Kombinationen dauerhaft +1 Mult.")

static func grandfather_clock() -> Charm:
	return _make(GRANDFATHER_CLOCK, "Standuhr", "Ohne Wirkung.")

static func shard_court() -> Charm:
	return _make(SHARD_COURT, "Scherbengericht", "Fumble: +$2 je verworfenem Würfel.")

static func gallows_humor() -> Charm:
	return _make(GALLOWS_HUMOR, "Galgenhumor", "Erste Hand nach einem Fumble: Krit ×4.")

static func phoenix_feather() -> Charm:
	return _make(PHOENIX_FEATHER, "Phönixfeder", "Ein Fumble kostet nur noch $5: die Hand läuft weiter, keine Beute geht verloren.")

static func patchwork_rug() -> Charm:
	var charm := _make(PATCHWORK_RUG, "Flickenteppich", patchwork_description(PATCHWORK_CHARGES))
	charm.charges = PATCHWORK_CHARGES
	return charm

const PATCHWORK_CHARGES := 3

static func patchwork_description(left: int) -> String:
	if left <= 0:
		return "Alle %d Ladungen verbraucht: ohne Wirkung." % PATCHWORK_CHARGES
	return "Fumble: vergeben, die Hand läuft weiter. Kostet eine Ladung.\nLadungen: %d/%d." \
		% [left, PATCHWORK_CHARGES]

# --- Geld ---

static func gold_rush() -> Charm:
	return _make(GOLD_RUSH, "Goldrausch", "Etappenende ohne Fumble: Geld +20 % (max. $40).")

static func rag_collector() -> Charm:
	return _make(RAG_COLLECTOR, "Lumpensammler", rag_collector_description(0))

## Beschreibung mit der aktuell gewürfelten Glückszahl; 0 = noch keine (Shop).
static func rag_collector_description(value: int) -> String:
	var base := "Je Etappe eine Glückszahl (1–6). Gewerteter Würfel mit ihr als Endziffer: +$4."
	if value >= 1 and value <= 6:
		return "%s\nGlückszahl dieser Etappe: %d." % [base, value]
	return base

static func interest_penny() -> Charm:
	return _make(INTEREST_PENNY, "Zinsgroschen", "Etappenende: Geld +10 % (max. $20).")

static func street_musician() -> Charm:
	return _make(STREET_MUSICIAN, "Straßenmusiker", "+$1 je gewertetem Würfel.")

static func emergency_fund() -> Charm:
	return _make(EMERGENCY_FUND, "Notgroschen", "Etappenende unter $100: auf $100 aufgefüllt.")

static func cash_discount() -> Charm:
	return _make(CASH_DISCOUNT, "Rabattmarke", "Charms kosten 40 % weniger.")

static func high_flyer() -> Charm:
	return _make(HIGH_FLYER, "Überflieger", "+$5 je vollem Balken der Mitte.")

# --- Materialien (Seiten) ---

static func midas_glove() -> Charm:
	return _make(MIDAS_GLOVE, "Midashandschuh", "Hand mit allen 6 Würfeln: obere Seiten ohne Material werden dauerhaft Gold, Gold steigt eine Stufe.")

static func gold_vein() -> Charm:
	return _make(GOLD_VEIN, "Goldader", "Gold-Seite: +$1 je Gold-Seite, die in dieser Hand schon ausgelöst hat.")

static func goldsmith() -> Charm:
	return _make(GOLDSMITH, "Goldschmied", "Gold-Seiten zahlen $3 mehr.")

static func amber_room() -> Charm:
	return _make(AMBER_ROOM, "Bernsteinzimmer", "Bernstein: zusätzlich +30 Basispunkte.")

static func blood_diamond() -> Charm:
	return _make(BLOOD_DIAMOND, "Blutdiamant", "Rubin: zusätzlich +(Augenzahl) Mult (max. 10).")

static func bone_marrow() -> Charm:
	return _make(BONE_MARROW, "Knochenmark", "Knochen-Seite: +1 Auslösung.")

static func bone_glue() -> Charm:
	return _make(BONE_GLUE, "Knochenleim", "Knochen wächst je Auslösung zusätzlich +3.")

static func glassblower_lung() -> Charm:
	return _make(GLASSBLOWER_LUNG, "Glasbläserpfeife", "Glas schrumpft nie unter 6.")

static func mercury_vapor() -> Charm:
	return _make(MERCURY_VAPOR, "Quecksilberlampe", "Essenzen mit Mehrfach-Auslösung: +1 Auslösung.")

static func display_case() -> Charm:
	return _make(DISPLAY_CASE, "Vitrine", "+2 / +5 / +10 Mult je oberer Material-Seite nach Stufe.")

static func rectifier() -> Charm:
	return _make(RECTIFIER, "Gleichrichter", "Nach jeder Hand: alle gewerteten Seiten werden dauerhaft auf ihren Mittelwert gesetzt (aufgerundet).")

# --- Coupons & Packs ---

static func bargain_hunter() -> Charm:
	return _make(BARGAIN_HUNTER, "Schnäppchenjäger", "Pakete kosten 30 % weniger.")

static func stamp_machine() -> Charm:
	return _make(STAMP_MACHINE, "Frankiermaschine", "Etappenende: 2 zufällige Zahlen-Stempel.")

# --- Pool & Trays ---

static func recycling() -> Charm:
	return _make(RECYCLING, "Bumerang", "Erste genommene Hand der Etappe: verbraucht keinen Einsatz.")

static func sediment() -> Charm:
	return _make(SEDIMENT, "Bodensatz", "Letzter Einsatz eines Blocks: +3 Mult je gewertetem Würfel.")

# --- Meta & Totem-Reihe ---

static func parrot_totem() -> Charm:
	return _make(PARROT_TOTEM, "Papagei-Totem", "Kopiert den Charm links.")

static func echo_totem() -> Charm:
	return _make(ECHO_TOTEM, "Echo-Totem", "Kopiert den Charm rechts.")

static func hermit_crab() -> Charm:
	return _make(HERMIT_CRAB, "Einsiedlerkrebs", "Höchstens 2 Charms: +6 Mult.")

# --- Essenz-Charms (je einer ab "selten"; Bedingung siehe ESSENCE_REQUIREMENT) ---

static func amalgam() -> Charm:
	return _make(AMALGAM, "Amalgam", "Quecksilberdampf: +2 Auslösungen.")

static func lead_apron() -> Charm:
	return _make(LEAD_APRON, "Bleischürze", "Radon: +3 statt +2 Augen je Mitwürfel.")

static func storm_glass() -> Charm:
	return _make(STORM_GLASS, "Sturmglas", "Elmsfeuer wirkt immer wie an der Mitte beim Boss.")

static func lightning_rod() -> Charm:
	return _make(LIGHTNING_ROD, "Blitzableiter", "Kugelblitz: Krit ×(2 + gewertete Kugelblitz-Würfel).")

static func darkroom() -> Charm:
	return _make(DARKROOM, "Dunkelkammer", "Photonengas zählt auch Auslösungen früherer Hände desselben Blocks in dieser Etappe.")

static func pressure_vessel() -> Charm:
	return _make(PRESSURE_VESSEL, "Druckkessel", "Strahlungsdruck: +10 % je Seite statt +2.")

static func aqua_fortis() -> Charm:
	return _make(AQUA_FORTIS, "Scheidewasser", "Zyanidgas: +$1 je Gold-Seite jedes anderen gewerteten Würfels.")

static func contrast_agent() -> Charm:
	return _make(CONTRAST_AGENT, "Kontrastmittel", "Röntgenlicht gewertet: obere Seite dauerhaft ÷2, Gegenseite ×3.")

static func censer() -> Charm:
	return _make(CENSER, "Weihrauchfass", "Miasma steckt weiter an, ohne selbst zu verlieren.")

static func solar_sail() -> Charm:
	return _make(SOLAR_SAIL, "Sonnensegel", "Sonnenwind: +2 Auslösungen je verschiedener Essenz vor ihm.")

static func storm_front() -> Charm:
	return _make(STORM_FRONT, "Gewitterfront", "Ozon: Krits früherer Hände desselben Blocks in dieser Etappe zählen mit.")

static func glaze_brush() -> Charm:
	return _make(GLAZE_BRUSH, "Lasurpinsel", "Firnis trifft Stufe 3: stattdessen ein Stempel desselben Materials, Stufe 2.")

static func fluorescent_tube() -> Charm:
	return _make(FLUORESCENT_TUBE, "Leuchtstoffröhre", "Phosphoreszenz speichert auch ihren Mult und zahlt ihn erneut aus.")

static func polarizer() -> Charm:
	return _make(POLARIZER, "Polarfilter", "Polarlicht: Krit ×(Zahl, die es für die Kombination annimmt).")

static func alkahest() -> Charm:
	return _make(ALKAHEST, "Alkahest", "Quintessenz borgt die Essenzen aller gewerteten Würfel statt nur der Nachbarn.")

static func magnetic_trap() -> Charm:
	return _make(MAGNETIC_TRAP, "Magnetfalle", "Antimaterie-Augen zählen nicht mehr negativ, ihr Krit bleibt.")

static func camouflage() -> Charm:
	return _make(CAMOUFLAGE, "Tarnkappe", "Krypton-Würfel: +1 Auslösung.")

static func cutting_torch() -> Charm:
	return _make(CUTTING_TORCH, "Schneidbrenner", "Acetylen: zusätzlich +3 Mult je Modul der Reihe.")

static func moderator() -> Charm:
	return _make(MODERATOR, "Steuerstab", "Tscherenkow-Krits kosten keine Energie und schlagen ×(gelagerte Energie).")

static func meteorite() -> Charm:
	return _make(METEORITE, "Meteorit", "Sternschnuppe kritet in jeder Hand.")

static func mycelium() -> Charm:
	return _make(MYCELIUM, "Pilzgeflecht", "Fuchsfeuer: +(Summe der oberen Seiten in der Ablage) Augen.")

static func highlighter() -> Charm:
	return _make(HIGHLIGHTER, "Neonmarker", "Schwarzlicht: zusätzlich +$1 je materiallosem Würfel, den derselbe Block in dieser Etappe gewertet hat.")

static func ash_cloud() -> Charm:
	return _make(ASH_CLOUD, "Aschewolke", "Fumble mit Vulkanblitz: sein Krit dauerhaft +1.")

static func ice_mirror() -> Charm:
	return _make(ICE_MIRROR, "Eisspiegel", "Lichtsäule: gleiche Endziffern +4 Auslösungen statt +2.")

static func polar_day() -> Charm:
	return _make(POLAR_DAY, "Polartag", "Mitternachtssonne: +2 Auslösungen je Hand statt +1.")

static func magnetar() -> Charm:
	return _make(MAGNETAR, "Magnetar", "Gammablitz kritet in jeder Hand.")

static func radio_telescope() -> Charm:
	return _make(RADIO_TELESCOPE, "Radioteleskop", "Hintergrundstrahlung lässt auch die Ablage wachsen.")

# --- Energie & Serie ---

static func dynamo() -> Charm:
	return _make(DYNAMO, "Dynamo", "Etappenende: +3 ⚡.")

static func standby_light() -> Charm:
	return _make(STANDBY_LIGHT, "Standby-Licht", "+1 Mult je gelagerter Energie.")

static func soldering_iron() -> Charm:
	return _make(SOLDERING_IRON, "Lötkolben", "Pointer addieren ihre Zahl auf die Zielseite, statt sie nur zu heben.")

# --- Werkbank ---

static func kiln() -> Charm:
	return _make(KILN, "Härteofen", "Seiten der Stufe 3 wirken doppelt.")

## bench_clamp statt clamp: clamp() ist eine eingebaute Godot-Funktion.
static func bench_clamp() -> Charm:
	return _make(CLAMP, "Zwinge", "Stempel brennen mit 25 % Chance nicht aus.")

# --- Nebenwette & Hinterzimmer ---

static func fenced_goods() -> Charm:
	return _make(FENCED_GOODS, "Hehlerware", "Schwarzmarkt kostet 1 ⚡ weniger (min. 1).")

static func jackpot_bell() -> Charm:
	return _make(JACKPOT_BELL, "Jackpotglocke", "+$10 je legendärem Stück, das du verdienst.")

static func deposit_shelf() -> Charm:
	return _make(DEPOSIT_SHELF, "Pfandregal", "Etappenende: +$1 je Stempel im Lager (max. $40).")

static func tip_jar() -> Charm:
	return _make(TIP_JAR, "Trinkgeldglas", "Jeder Krit zahlt seinen ×-Wert in $ (aufgerundet).")

static func consolation_prize() -> Charm:
	return _make(CONSOLATION_PRIZE, "Trostpreis", "Fumble: +1 ⚡.")

# --- Auslösungen & Zählreihenfolge ---

static func factory_finish() -> Charm:
	return _make(FACTORY_FINISH, "Schutzfolie", "Würfel ohne Material und Essenz: +15 Basispunkte.")

static func bottle_rack() -> Charm:
	return _make(BOTTLE_RACK, "Flaschenregal", "+4 Mult je gewertetem Würfel mit Essenz.")

static func pressure_gauge() -> Charm:
	return _make(PRESSURE_GAUGE, "Manometer", "Genau 1 Würfel mit Essenz in der Hand: seine Essenz wirkt doppelt.")

static func empty_plinth() -> Charm:
	return _make(EMPTY_PLINTH, "Leerer Sockel", "+3 Mult je freiem Charm-Platz.")

static func odometer() -> Charm:
	return _make(ODOMETER, "Kilometerzähler", "+2 Mult je begonnener Etappe.")

static func tail_light() -> Charm:
	return _make(TAIL_LIGHT, "Rücklicht", "Letzter gewerteter Würfel: +1 Auslösung.")

static func strobe() -> Charm:
	return _make(STROBE, "Stroboskop", "Jede Auslösung: +2 Mult je früherer Auslösung desselben Würfels in dieser Hand.")

static func metronome() -> Charm:
	return _make(METRONOME, "Metronom", "Würfel mit genau 1 Auslösung: +6 Basispunkte je solchem Würfel vor ihm.")

static func zahnluecke() -> Charm:
	return _make(GAP_TOOTH, "Zahnlücke", "Straßen dürfen eine Lücke haben.")

static func inventory() -> Charm:
	return _make(INVENTORY, "Inventur", "Jeder gewertete Würfel: +5 Basispunkte je Material-Seite auf ihm.")

# --- Fumbles -----------------------------------------------------------------

static func gallows_reprieve() -> Charm:
	return _make(GALLOWS_REPRIEVE, "Galgenfrist", "Fumble: sichtbare Kosten aller drei Balken −10 %.")

static func black_cat() -> Charm:
	return _make(BLACK_CAT, "Schwarze Katze", "Ladenpreise −2 % je Fumble im Lauf (max. −30 %).")

# --- Balken, Hand & Beute ------------------------------------------------------

static func bootstrap() -> Charm:
	return _make(BOOTSTRAP, "Urlader", bootstrap_description(""))

## stored: der gespeicherte Mult dieser Etappe als Text ("" = noch keiner).
static func bootstrap_description(stored: String) -> String:
	var base := "Erste Hand der Etappe bringt keine Punkte; ihr Mult kommt zu jeder weiteren Hand der Etappe."
	return base if stored == "" else "%s\nDiese Etappe: +%s Mult." % [base, stored]

static func crystal_ball() -> Charm:
	return _make(CRYSTAL_BALL, "Kristallkugel", crystal_ball_description(""))

## called: Name der angesagten Kombination ("" = noch keine).
static func crystal_ball_description(called: String) -> String:
	var base := "Sagt vor jeder Hand eine Kombination an. Getroffen: Krit ×6."
	return base if called == "" else "%s\nAnsage: %s." % [base, called]

static func revolving_door() -> Charm:
	return _make(REVOLVING_DOOR, "Drehtür", "Jeder neugeworfene Würfel zählt zu den Basispunkten.")

static func domino() -> Charm:
	return _make(DOMINO, "Dominostein", "Löst ein Würfel erneut aus: 30 % Chance auf eine weitere Auslösung.")

static func backup_copy() -> Charm:
	return _make(BACKUP_COPY, "Sicherungskopie", "Fumble zerstört 1 Stück Beute weniger.")

static func flashbulb() -> Charm:
	return _make(FLASHBULB, "Blitzlichtbirne", "Die letzte Ladung eines Stempels prägt doppelt.")

static func altimeter() -> Charm:
	return _make(ALTIMETER, "Höhenmesser", "+1 Mult je Level der Mitte.")

static func bar_tap() -> Charm:
	return _make(BAR_TAP, "Zapfhahn", "Hand an die Mitte: 10 % ihrer Punkte fließen zusätzlich in beide Seiten.")

static func relief_valve() -> Charm:
	return _make(RELIEF_VALVE, "Überlaufventil",
		"Was über einen vollen Seitenbalken hinausgeht, fließt zur Hälfte in die Mitte. Nicht beim Boss.")

static func perpetual_motion() -> Charm:
	return _make(PERPETUAL_MOTION, "Perpetuum mobile", "Hand, die einen Seitenbalken füllt, verbraucht keinen Einsatz.")

static func carbon_paper() -> Charm:
	return _make(CARBON_PAPER, "Durchschlagpapier",
		"Erste Hand der Etappe zählt voll in allen drei Balken. Beim Boss nie zusätzlich in der Mitte.")

static func coin_sieve() -> Charm:
	return _make(COIN_SIEVE, "Münzsieb", "Neue Rohlinge unter der Mitte sind nie Chips.")

static func spare_canister() -> Charm:
	return _make(SPARE_CANISTER, "Reservekanister",
		"Je Hand läuft jeder volle Seitenbalken einmal über: der Rest füllt ihn von vorn.")

## Kanonische Registrierung aller Charm-Archetypen - ein neuer Charm wird
## hier eingehängt.
static func all() -> Array[Charm]:
	return [
		rabbits_foot(), lucky_cigarettes(), fox_tail(), pencil_stub(),
		top_hat(), silver_dollar(), eight_knot(),
		horseshoe(), ladybug(), pearl_necklace(), rainbow_trout(),
		old_penny(),
		chimney_sweep(),
		collectors_amulet(),
		# Effektkatalog
		pendulum(), all_or_nothing(), anchor(),
		echo_chamber(), twin_ring(), cult_of_one(), street_sweeper(), small_fry(),
		equal_grind(),
		beherit(), high_stacker(), front_runner(), quadrature(), six_pack(),
		protection_money(), waterfall(),
		house_joker(), free_drink(), spotlight(),
		full_counter(), momentum(), after_work_beer(),
		broadband(), even_company(), odd_path(), snake_eyes(), double_bottom(),
		broken_mirror(), grandfather_clock(), shard_court(), gallows_humor(), phoenix_feather(), patchwork_rug(),
		gold_rush(), rag_collector(), interest_penny(), street_musician(), emergency_fund(),
		cash_discount(), high_flyer(),
		midas_glove(), gold_vein(), goldsmith(), amber_room(),
		blood_diamond(), bone_glue(), bone_marrow(), glassblower_lung(), mercury_vapor(),
		display_case(), rectifier(),
		bargain_hunter(), stamp_machine(),
		recycling(), sediment(),
		parrot_totem(), echo_totem(), hermit_crab(),
		# Essenz-Charms
		amalgam(), lead_apron(), storm_glass(), lightning_rod(), darkroom(),
		pressure_vessel(), aqua_fortis(), contrast_agent(),
		censer(), solar_sail(), storm_front(),
		glaze_brush(), fluorescent_tube(),
		polarizer(), alkahest(), magnetic_trap(), camouflage(),
		cutting_torch(), moderator(), meteorite(), mycelium(), highlighter(), ash_cloud(),
		ice_mirror(), polar_day(), magnetar(), radio_telescope(),
		# Zweite Welle
		dynamo(), standby_light(), soldering_iron(),
		kiln(), bench_clamp(),
		fenced_goods(), jackpot_bell(), deposit_shelf(),
		tip_jar(), consolation_prize(),
		factory_finish(), bottle_rack(), pressure_gauge(), empty_plinth(), odometer(),
		tail_light(), strobe(), metronome(),
		zahnluecke(), inventory(),
		# Fumbles
		gallows_reprieve(), black_cat(),
		# Balken, Hand & Beute
		bootstrap(), crystal_ball(), revolving_door(), domino(), backup_copy(), flashbulb(), altimeter(),
		bar_tap(), relief_valve(), perpetual_motion(), carbon_paper(), coin_sieve(), spare_canister(),
	]
