class_name CharmWay
## Die AUSBAUTEN der Charms (docs/plan_charm_ausbau_laden.md): je Charm zwei RICHTUNGEN, die sich ausschließen. Der EINE Ort ihrer
## Zahlen und Sätze. Die id einer Richtung ist zugleich die WIRKUNGS-ID der ausgebauten Diskette: charm_ids() nennt sie statt des Charms.

const JOKER_MULT := "house_joker+mult"
const JOKER_CRIT := "house_joker+crit"
const DRINK_BIG := "free_drink+big"
const DRINK_LEVEL := "free_drink+level"
const BROADBAND_BASE := "broadband+base"
const BROADBAND_MULT := "broadband+mult"
const TROUT_MULT := "rainbow_trout+mult"
const TROUT_TRIGGER := "rainbow_trout+trigger"
const FOOT_TWICE := "rabbits_foot+twice"
const FOOT_CHAIN := "rabbits_foot+chain"
const GALLOWS_BIG := "gallows_humor+big"
const GALLOWS_GROW := "gallows_humor+grow"
const PENDULUM_FAST := "pendulum+fast"
const PENDULUM_FREE := "pendulum+free"
const TWIN_WIDE := "twin_ring+wide"
const TWIN_SQUARE := "twin_ring+square"
const STACKER_MULT := "high_stacker+mult"
const STACKER_CRIT := "high_stacker+crit"
const DIAMOND_EYES := "blood_diamond+eyes"
const DIAMOND_CRIT := "blood_diamond+crit"
const RUSH_ALWAYS := "gold_rush+always"
const RUSH_FREE := "gold_rush+free"
const STANDBY_MULT := "standby_light+mult"
const STANDBY_CRIT := "standby_light+crit"

## Wertungsart, die eine Richtung stark macht; daraus macht der Tisch die Farbe des Lichtkegels.
const LIGHT_BASE := "base"
const LIGHT_MULT := "mult"
const LIGHT_CRIT := "crit"
const LIGHT_MONEY := "money"

## id -> {charm, rarity, light, value, more (zweite Zahl), text (Satz der Diskette), short (in Aufzählungen)}; {v} und {c} sind die beiden
## Zahlen. Die Reihenfolge ist die der Marken (erste, zweite Raute). Zahlen ungemessen. [U]
const CATALOG := {
	JOKER_MULT: {"charm": Charm.HOUSE_JOKER, "rarity": Charm.RARITY_RARE, "light": LIGHT_MULT, "value": 20,
		"text": "+{v} Mult.", "short": "+{v} Mult"},
	JOKER_CRIT: {"charm": Charm.HOUSE_JOKER, "rarity": Charm.RARITY_EPIC, "light": LIGHT_CRIT, "value": 2,
		"text": "Krit ×{v}.", "short": "Krit ×{v}"},
	DRINK_BIG: {"charm": Charm.FREE_DRINK, "rarity": Charm.RARITY_RARE, "light": LIGHT_BASE, "value": 200,
		"text": "+{v} Basispunkte.", "short": "+{v} Basis"},
	DRINK_LEVEL: {"charm": Charm.FREE_DRINK, "rarity": Charm.RARITY_EPIC, "light": LIGHT_BASE, "value": 30, "more": 25,
		"text": "+{v} Basispunkte, dazu +{c} je Level des Laufs.", "short": "+{v} Basis, +{c} je Level des Laufs"},
	BROADBAND_BASE: {"charm": Charm.BROADBAND, "rarity": Charm.RARITY_RARE, "light": LIGHT_BASE, "value": 25,
		"text": "+{v} Basispunkte je Würfel der Kombination.", "short": "+{v} Basis je Würfel"},
	BROADBAND_MULT: {"charm": Charm.BROADBAND, "rarity": Charm.RARITY_EPIC, "light": LIGHT_MULT, "value": 5, "more": 4,
		"text": "+{v} Basispunkte und +{c} Mult je Würfel der Kombination.", "short": "+{v} Basis, +{c} Mult je Würfel"},
	TROUT_MULT: {"charm": Charm.RAINBOW_TROUT, "rarity": Charm.RARITY_UNCOMMON, "light": LIGHT_MULT, "value": 30,
		"text": "Straße: +{v} Mult.", "short": "Straße: +{v} Mult"},
	TROUT_TRIGGER: {"charm": Charm.RAINBOW_TROUT, "rarity": Charm.RARITY_RARE, "light": LIGHT_BASE, "value": 8, "more": 1,
		"text": "Straße: +{v} Mult, jeder ihrer Würfel +{c} Auslösung.", "short": "Straße: +{v} Mult, je Würfel +{c} Auslösung"},
	FOOT_TWICE: {"charm": Charm.RABBITS_FOOT, "rarity": Charm.RARITY_RARE, "light": LIGHT_BASE, "value": 2,
		"text": "Jede Endziffer 6: +{v} Auslösungen.", "short": "je 6: +{v} Auslösungen"},
	FOOT_CHAIN: {"charm": Charm.RABBITS_FOOT, "rarity": Charm.RARITY_EPIC, "light": LIGHT_BASE, "value": 1, "more": 1,
		"text": "Jede Endziffer 6: +{v} Auslösung, dazu +{c} je 6 vor ihr in der Zählreihe.", "short": "je 6: +{v} Auslösung, +{c} je 6 davor"},
	GALLOWS_BIG: {"charm": Charm.GALLOWS_HUMOR, "rarity": Charm.RARITY_UNCOMMON, "light": LIGHT_CRIT, "value": 8,
		"text": "Erste Hand nach einem Fumble: Krit ×{v}.", "short": "Krit ×{v}"},
	GALLOWS_GROW: {"charm": Charm.GALLOWS_HUMOR, "rarity": Charm.RARITY_RARE, "light": LIGHT_CRIT, "value": 3,
		"text": "Erste Hand nach einem Fumble: Krit ×({v} + Fumbles dieses Laufs).", "short": "Krit ×({v} + Fumbles)"},
	PENDULUM_FAST: {"charm": Charm.PENDULUM, "rarity": Charm.RARITY_RARE, "light": LIGHT_MULT, "value": 5, "more": 30,
		"text": "+{v} Mult je neu geworfenem Würfel (max. {c}), −6 je genommener Hand.", "short": "+{v} Mult je Würfel (max. {c})"},
	PENDULUM_FREE: {"charm": Charm.PENDULUM, "rarity": Charm.RARITY_EPIC, "light": LIGHT_MULT, "value": 2,
		"text": "+{v} Mult je neu geworfenem Würfel, −6 je genommener Hand. Ohne Grenze.", "short": "+{v} Mult je Würfel, ohne Grenze"},
	TWIN_WIDE: {"charm": Charm.TWIN_RING, "rarity": Charm.RARITY_RARE, "light": LIGHT_CRIT,
		"text": "Je zwei gleiche Würfel zählen als Paar: Krit ×(1 + Paare im Wurf).", "short": "je zwei gleiche Würfel sind ein Paar"},
	TWIN_SQUARE: {"charm": Charm.TWIN_RING, "rarity": Charm.RARITY_EPIC, "light": LIGHT_CRIT,
		"text": "Krit ×(1 + Paare im Wurf)².", "short": "Krit ×(1 + Paare)²"},
	STACKER_MULT: {"charm": Charm.HIGH_STACKER, "rarity": Charm.RARITY_RARE, "light": LIGHT_MULT, "value": 5,
		"text": "+(niedrigste gewertete Augenzahl × {v}) Mult.", "short": "niedrigste Augen × {v} Mult"},
	STACKER_CRIT: {"charm": Charm.HIGH_STACKER, "rarity": Charm.RARITY_EPIC, "light": LIGHT_CRIT, "value": 2,
		"text": "Krit ×(niedrigste gewertete Augenzahl), mindestens ×{v}.", "short": "niedrigste Augen als Krit"},
	DIAMOND_EYES: {"charm": Charm.BLOOD_DIAMOND, "rarity": Charm.RARITY_UNCOMMON, "light": LIGHT_MULT, "value": 2,
		"text": "Rubin: zusätzlich +(Augenzahl × {v}) Mult. Ohne Grenze.", "short": "Augen × {v} Mult, ohne Grenze"},
	DIAMOND_CRIT: {"charm": Charm.BLOOD_DIAMOND, "rarity": Charm.RARITY_EPIC, "light": LIGHT_CRIT, "value": 3, "more": 3,
		"text": "Rubin: zusätzlich +(Augenzahl) Mult (max. 10). Ab {c} gewerteten Rubinen: Krit ×{v}.", "short": "ab {c} Rubinen dazu Krit ×{v}"},
	RUSH_ALWAYS: {"charm": Charm.GOLD_RUSH, "rarity": Charm.RARITY_RARE, "light": LIGHT_MONEY, "value": 20, "more": 40,
		"text": "Etappenende: Geld +{v} % (max. ${c}), auch nach einem Fumble.", "short": "auch nach einem Fumble"},
	RUSH_FREE: {"charm": Charm.GOLD_RUSH, "rarity": Charm.RARITY_EPIC, "light": LIGHT_MONEY, "value": 20,
		"text": "Etappenende ohne Fumble: Geld +{v} %. Ohne Grenze.", "short": "ohne Grenze"},
	STANDBY_MULT: {"charm": Charm.STANDBY_LIGHT, "rarity": Charm.RARITY_RARE, "light": LIGHT_MULT, "value": 4,
		"text": "+{v} Mult je gelagerter Energie.", "short": "+{v} Mult je Energie"},
	STANDBY_CRIT: {"charm": Charm.STANDBY_LIGHT, "rarity": Charm.RARITY_EPIC, "light": LIGHT_CRIT, "value": 1, "more": 5,
		"text": "+{v} Mult je gelagerter Energie, dazu Krit ×(Energie ÷ {c}).", "short": "+{v} Mult je Energie, dazu Krit ×(Energie ÷ {c})"},
}

## Die Richtungen eines Charms in der Folge ihrer Marken, leer ohne Ausbau.
static func of(charm_id: String) -> Array[String]:
	var out: Array[String] = []
	for way: String in CATALOG:
		if CATALOG[way]["charm"] == charm_id:
			out.append(way)
	return out

static func has(charm_id: String) -> bool:
	return not of(charm_id).is_empty()

## Der Charm hinter einer Wirkungs-id (auch hinter der unausgebauten).
static func base_of(effect_id: String) -> String:
	return String(CATALOG[effect_id]["charm"]) if CATALOG.has(effect_id) else effect_id

## Die Richtung, die diese ausschließt, "" ohne.
static func other(way: String) -> String:
	for sister in of(base_of(way)):
		if sister != way:
			return sister
	return ""

static func rarity_of(way: String) -> String:
	return String(CATALOG[way]["rarity"])

static func light_of(way: String) -> String:
	return String(CATALOG[way]["light"])

static func value(way: String) -> int:
	return int(CATALOG[way].get("value", 0))

static func more(way: String) -> int:
	return int(CATALOG[way].get("more", 0))

static func text(way: String) -> String:
	return _filled(way, "text")

static func short(way: String) -> String:
	return _filled(way, "short")

static func _filled(way: String, field: String) -> String:
	return String(CATALOG[way][field]).format({"v": value(way), "c": more(way)})
