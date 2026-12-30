class_name ItemPath
## Die WEGE einzelner Charms, Module und Essenzen (docs/plan_aufwertungskarten_prestige.md, 1.5): Zahlenschritte, zuletzt der
## MEISTERSCHRITT. Der EINE Ort ihrer Zahlen; Schritt 0 ist der Grundwert. Ein Stand ist überall ein Dictionary Schlüssel -> Schritt.

const CHARM := "charm"
const PART := "part"
const ESSENCE := "essence"

const NEIGHBOUR := "Wird in Stufe {r} gefunden und zählt auch in der Reihe darunter (in Reihe 1: darüber)."
const NUMERALS := ["", "I", "II", "III", "IV", "V"]

## Schlüssel -> {values (Schritt 0 zuerst), effect (kurz, {v}), text (Satz, {v}, {c}), master (kurz), master_text (Satz samt letzter Zahl)}.
## Dazu nach Bedarf: caps (zweite Zahl {c}), crit (Krit des Meisterschritts), per (so viel je +1 Mult).
const CATALOG := {
	"charm:house_joker": {"values": [4, 8, 14, 24], "effect": "+{v} Mult", "text": "+{v} Mult.",
		"master": "dazu Krit ×2", "master_text": "+{v} Mult, dann Krit ×2.", "crit": 2.0},
	"charm:ladybug": {"values": [4, 10, 18, 30], "effect": "+{v} Mult", "text": "Paar: +{v} Mult.",
		"master": "dazu Krit ×3", "master_text": "Paar: +{v} Mult, dann Krit ×3.", "crit": 3.0},
	"charm:pearl_necklace": {"values": [6, 12, 20, 32], "effect": "+{v} Mult", "text": "Dreierpasch: +{v} Mult.",
		"master": "dazu Krit ×3", "master_text": "Dreierpasch: +{v} Mult, dann Krit ×3.", "crit": 3.0},
	"charm:horseshoe": {"values": [8, 14, 22, 34], "effect": "+{v} Mult", "text": "Full House: +{v} Mult.",
		"master": "dazu Krit ×3", "master_text": "Full House: +{v} Mult, dann Krit ×3.", "crit": 3.0},
	"charm:rainbow_trout": {"values": [8, 14, 22, 34], "effect": "+{v} Mult", "text": "Straße: +{v} Mult.",
		"master": "dazu Krit ×3", "master_text": "Straße: +{v} Mult, dann Krit ×3.", "crit": 3.0},
	"charm:hermit_crab": {"values": [6, 12, 20, 32], "effect": "+{v} Mult", "text": "Höchstens 2 Charms: +{v} Mult.",
		"master": "dazu Krit ×3", "master_text": "Höchstens 2 Charms: +{v} Mult, dann Krit ×3.", "crit": 3.0},
	"charm:even_company": {"values": [8, 16, 28], "effect": "+{v} Mult", "text": "Nur gerade Augenzahlen: +{v} Mult.",
		"master": "dazu Krit ×2", "master_text": "Nur gerade Augenzahlen: +{v} Mult, dann Krit ×2.", "crit": 2.0},
	"charm:free_drink": {"values": [30, 60, 100, 160], "effect": "+{v} Basis", "text": "+{v} Basispunkte.",
		"master": "je 10 davon +1 Mult", "master_text": "+{v} Basispunkte, je 10 davon +1 Mult.", "per": 10},
	"charm:broadband": {"values": [5, 10, 17, 28], "effect": "+{v} Basis je Würfel", "text": "+{v} Basispunkte je Würfel der Kombination.",
		"master": "je 10 davon +1 Mult", "master_text": "+{v} Basispunkte je Würfel der Kombination, je 10 davon +1 Mult.", "per": 10},
	"charm:street_musician": {"values": [1, 2, 3, 4], "effect": "+${v} je Würfel", "text": "+${v} je gewertetem Würfel.",
		"master": "+1 Mult je $25 von ihm", "master_text": "+${v} je gewertetem Würfel. +1 Mult je $25, die er in diesem Lauf zahlte.", "per": 25},
	"charm:interest_penny": {"values": [10, 15, 20], "caps": [20, 40, 80], "effect": "+{v} % (max. ${c})",
		"text": "Etappenende: Geld +{v} % (max. ${c}).", "master": "+1 Mult je $10 von ihm",
		"master_text": "Etappenende: Geld +{v} % (max. ${c}). +1 Mult je $10, die er in diesem Lauf zahlte.", "per": 10},
	"charm:lucky_cigarettes": {"values": [0, 15, 30, 50], "effect": "+{v} Basis je Verwandlung",
		"text": "Jede Endziffer 1 zählt als 6 und bringt +{v} Basispunkte.", "master": "die 6 bleibt",
		"master_text": "Jede Endziffer 1 wird dauerhaft 6. Jede gewertete 6: +{v} Basispunkte."},
	"charm:pencil_stub": {"values": [0, 15, 30, 50], "effect": "+{v} Basis je Verwandlung",
		"text": "Jede Endziffer 2 zählt als 3 und bringt +{v} Basispunkte.", "master": "die 3 bleibt",
		"master_text": "Jede Endziffer 2 wird dauerhaft 3. Jede gewertete 3: +{v} Basispunkte."},
	"charm:fox_tail": {"values": [0, 15, 30, 50], "effect": "+{v} Basis je Verwandlung",
		"text": "Jede Endziffer 3 zählt als 4 und bringt +{v} Basispunkte.", "master": "die 4 bleibt",
		"master_text": "Jede Endziffer 3 wird dauerhaft 4. Jede gewertete 4: +{v} Basispunkte."},
	"charm:top_hat": {"values": [0, 15, 30, 50], "effect": "+{v} Basis je Verwandlung",
		"text": "Jede Endziffer 4 zählt als 5 und bringt +{v} Basispunkte.", "master": "die 5 bleibt",
		"master_text": "Jede Endziffer 4 wird dauerhaft 5. Jede gewertete 5: +{v} Basispunkte."},
	"charm:silver_dollar": {"values": [0, 15, 30, 50], "effect": "+{v} Basis je Verwandlung",
		"text": "Jede Endziffer 5 zählt als 6 und bringt +{v} Basispunkte.", "master": "die 6 bleibt",
		"master_text": "Jede Endziffer 5 wird dauerhaft 6. Jede gewertete 6: +{v} Basispunkte."},
	"charm:eight_knot": {"values": [0, 15, 30, 50], "effect": "+{v} Basis je Verwandlung",
		"text": "Jede Endziffer 7 und 9 zählt als 8 und bringt +{v} Basispunkte.", "master": "die 8 bleibt",
		"master_text": "Jede Endziffer 7 und 9 wird dauerhaft 8. Jede gewertete 8: +{v} Basispunkte."},
	"charm:rabbits_foot": {"values": [1, 2], "effect": "+{v} Auslösung", "text": "Jede Endziffer 6: +{v} Auslösung.",
		"master": "+1 je 6 davor", "master_text": "Jede Endziffer 6: +{v} Auslösung, dazu +1 je 6 vor ihr in der Zählreihe."},
	"charm:echo_chamber": {"values": [1, 2], "effect": "+{v} Auslösung", "text": "Erster gewerteter Würfel: +{v} Auslösung.",
		"master": "auch der zweite Würfel", "master_text": "Die ersten zwei gewerteten Würfel: +{v} Auslösung."},
	"part:solder_joint": {"values": [1, 2, 3], "effect": "gefunden in Stufe {r}", "text": "Wird in Stufe {r} gefunden.",
		"master": "zählt in zwei Reihen", "master_text": NEIGHBOUR},
	"part:series_resistor": {"values": [1, 2, 3], "effect": "gefunden in Stufe {r}", "text": "Wird in Stufe {r} gefunden.",
		"master": "zählt in zwei Reihen", "master_text": NEIGHBOUR},
	"part:coin_validator": {"values": [1, 2, 3], "effect": "gefunden in Stufe {r}", "text": "Wird in Stufe {r} gefunden.",
		"master": "zählt in zwei Reihen", "master_text": NEIGHBOUR},
	"part:relay": {"values": [1, 2, 3], "effect": "gefunden in Stufe {r}", "text": "Wird in Stufe {r} gefunden.",
		"master": "zählt in zwei Reihen", "master_text": NEIGHBOUR},
	"part:output_stage": {"values": [1, 2, 3], "effect": "gefunden in Stufe {r}", "text": "Wird in Stufe {r} gefunden.",
		"master": "zählt in zwei Reihen", "master_text": NEIGHBOUR},
	"part:starter": {"values": [1, 2, 3], "effect": "gefunden in Stufe {r}", "text": "Wird in Stufe {r} gefunden.",
		"master": "erste Hand jedes Blocks", "master_text": "Wird in Stufe {r} gefunden und wirkt in der ersten Hand jedes Blocks."},
	"essence:halogen": {"values": [5, 9, 16], "effect": "+{v} Mult", "text": "+{v} Mult.",
		"master": "2 Ladungen", "master_text": "+{v} Mult. 2 Ladungen, eine je Würfel."},
	"essence:helium": {"values": [3, 6, 10], "effect": "+{v} Augen", "text": "Obere Seite dauerhaft +{v}.",
		"master": "2 Ladungen", "master_text": "Obere Seite dauerhaft +{v}. 2 Ladungen, eine je Würfel."},
	"essence:argon": {"values": [1, 2], "effect": "+{v} Auslösung", "text": "+{v} Auslösung.",
		"master": "2 Ladungen", "master_text": "+{v} Auslösung. 2 Ladungen, eine je Würfel."},
	"essence:krypton": {"values": [], "effect": "", "text": "Immer gewertet, auch außerhalb der Kombination.",
		"master": "+1 Auslösung", "master_text": "Immer gewertet, auch außerhalb der Kombination, und +1 Auslösung."},
}

static func charm(id: String) -> String:
	return CHARM + ":" + id

static func part(id: String) -> String:
	return PART + ":" + id

static func essence(id: String) -> String:
	return ESSENCE + ":" + id

static func kind_of(key: String) -> String:
	return key.get_slice(":", 0)

static func id_of(key: String) -> String:
	return key.get_slice(":", 1)

static func has(key: String) -> bool:
	return CATALOG.has(key)

static func keys(kind := "") -> Array[String]:
	var out: Array[String] = []
	for key: String in CATALOG:
		if kind == "" or kind_of(key) == kind:
			out.append(key)
	return out

## Zahlenschritte ohne den Meisterschritt.
static func steps(key: String) -> int:
	return maxi(0, (CATALOG[key]["values"] as Array).size() - 1) if has(key) else 0

## Der Meisterschritt, zugleich das Ende des Wegs (0 = kein Weg).
static func last(key: String) -> int:
	return steps(key) + 1 if has(key) else 0

static func is_master(key: String, step: int) -> bool:
	return has(key) and step >= last(key)

## Der erste Ausbau zählt doppelt, aber nie bis in den Meisterschritt.
static func first_jump(key: String) -> int:
	return 2 if steps(key) >= 2 else 1

## Der Schritt nach einem Ausbau; last(key) bleibt.
static func next_step(key: String, step: int) -> int:
	return mini(step + (first_jump(key) if step <= 0 else 1), last(key))

## Die Zahl eines Schritts (der Meisterschritt behält die letzte); 0 ohne Zahl.
static func value(key: String, step: int) -> int:
	return _pick(key, "values", step)

## Die zweite Zahl (Deckel des Zinsgroschens).
static func cap(key: String, step: int) -> int:
	return _pick(key, "caps", step)

static func _pick(key: String, field: String, step: int) -> int:
	var row: Array = (CATALOG.get(key, {}) as Dictionary).get(field, [])
	return int(row[clampi(step, 0, row.size() - 1)]) if not row.is_empty() else 0

## Krit des Meisterschritts, 1 = keiner.
static func master_crit(key: String) -> float:
	return float((CATALOG.get(key, {}) as Dictionary).get("crit", 1.0))

# --- Gegen den Stand eines Laufs (paths: Schlüssel -> Schritt) ---

static func step_in(paths: Dictionary, key: String) -> int:
	return int(paths.get(key, 0))

static func amount(paths: Dictionary, key: String) -> int:
	return value(key, step_in(paths, key))

static func mastered(paths: Dictionary, key: String) -> bool:
	return is_master(key, step_in(paths, key))

# --- Auskunft ---

## Der ganze Satz des Dings auf diesem Schritt.
static func text(key: String, step: int) -> String:
	return _filled(key, "master_text" if is_master(key, step) else "text", step)

## Die Wirkung kurz, wie auf der Karte: „+14 Mult“, am Meisterschritt „dazu Krit ×2“.
static func effect_at(key: String, step: int) -> String:
	return _filled(key, "master" if is_master(key, step) else "effect", step)

static func _filled(key: String, field: String, step: int) -> String:
	if not has(key):
		return ""
	var number := value(key, step)
	var out := String(CATALOG[key][field]).replace("{v}", str(number)).replace("{c}", str(cap(key, step)))
	out = out.replace("{r}", NUMERALS[clampi(number, 0, NUMERALS.size() - 1)])
	return out.replace("+%d Auslösung" % number, "+%d Auslösungen" % number) if number > 1 else out
