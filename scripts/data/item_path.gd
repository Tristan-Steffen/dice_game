class_name ItemPath
## Die WEGE einzelner Charms, Module und Essenzen (docs/plan_aufwertungskarten_prestige.md, 1.5, docs/plan_ausbau_wege_welle1.md): Zahlenschritte,
## zuletzt der MEISTERSCHRITT. Der EINE Ort ihrer Zahlen; Schritt 0 ist der Grundwert. Ein Stand ist überall ein Dictionary Schlüssel -> Schritt.

const CHARM := "charm"
const PART := "part"
const ESSENCE := "essence"

const NEIGHBOUR := "Wird in Stufe {r} gefunden und zählt auch in der Reihe darunter (in Reihe 1: darüber)."
const NUMERALS := ["", "I", "II", "III", "IV", "V"]

## Schlüssel -> {values (Schritt 0 zuerst), effect (kurz, {v}), text (Satz, {v}, {c}), master (kurz), master_text (Satz samt letzter Zahl)};
## effect und text dürfen je Schritt eine eigene Zeile haben (Array); ein leerer effect heißt: auf diesem Schritt noch keine
## eigene Zahl. Sätze ohne ³: auf der Diskette liest es sich wie ². Dazu nach Bedarf: caps (zweite Zahl {c}), master_value (Zahl des
## Meisterschritts, sonst die letzte), crit (Krit des Meisterschritts), per (so viel je +1 Mult).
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
	"charm:broadband": {"values": [5, 10, 17, 28], "effect": "+{v} Basis je Würfel", "text": "+{v} Basispunkte je Würfel der Kombination.",
		"master": "je 10 davon +1 Mult", "master_text": "+{v} Basispunkte je Würfel der Kombination, je 10 davon +1 Mult.", "per": 10},
	"charm:street_musician": {"values": [1, 2, 3, 4], "effect": "+${v} je Würfel", "text": "+${v} je gewertetem Würfel.",
		"master": "+1 Mult je $25 von ihm", "master_text": "+${v} je gewertetem Würfel. +1 Mult je $25, die er in diesem Lauf zahlte.", "per": 25},
	"charm:interest_penny": {"values": [10, 15, 20], "caps": [20, 40, 80], "effect": "+{v} % (max. ${c})",
		"text": "Etappenende: Geld +{v} % (max. ${c}).", "master": "+1 Mult je $10 von ihm",
		"master_text": "Etappenende: Geld +{v} % (max. ${c}). +1 Mult je $10, die er in diesem Lauf zahlte.", "per": 10},
	"charm:rabbits_foot": {"values": [1, 2], "effect": "+{v} Auslösung", "text": "Jede Endziffer 6: +{v} Auslösung.",
		"master": "+1 je 6 davor", "master_text": "Jede Endziffer 6: +{v} Auslösung, dazu +1 je 6 vor ihr in der Zählreihe."},
	"charm:pendulum": {"values": [2, 3, 4, 5], "caps": [12, 18, 24, 30], "effect": "+{v} Mult (max. {c})",
		"text": "+{v} Mult je neu geworfenem Würfel (max. {c}), −6 je genommener Hand.",
		"master": "ohne Grenze",
		"master_text": "+{v} Mult je neu geworfenem Würfel, −6 je genommener Hand (min. 0)."},
	"charm:all_or_nothing": {"values": [15, 25, 40, 60], "effect": "+{v} Mult",
		"text": "Alle 6 Würfel neu geworfen: nächste Hand +{v} Mult.",
		"master": "schon ab 5 Würfeln",
		"master_text": "Mindestens 5 Würfel neu geworfen: nächste Hand +{v} Mult."},
	"charm:lucky_cigarettes": {"values": [], "effect": "",
		"text": "Jede Endziffer 1 zählt als 2 (11 → 12).",
		"master": "die 2 bleibt",
		"master_text": "Jede Endziffer 1 wird dauerhaft 2."},
	"charm:pencil_stub": {"values": [], "effect": "",
		"text": "Jede Endziffer 2 zählt als 3 (12 → 13).",
		"master": "die 3 bleibt",
		"master_text": "Jede Endziffer 2 wird dauerhaft 3."},
	"charm:fox_tail": {"values": [], "effect": "",
		"text": "Jede Endziffer 3 zählt als 4 (13 → 14).",
		"master": "die 4 bleibt",
		"master_text": "Jede Endziffer 3 wird dauerhaft 4."},
	"charm:top_hat": {"values": [], "effect": "",
		"text": "Jede Endziffer 4 zählt als 5 (14 → 15).",
		"master": "die 5 bleibt",
		"master_text": "Jede Endziffer 4 wird dauerhaft 5."},
	"charm:silver_dollar": {"values": [], "effect": "",
		"text": "Jede Endziffer 5 zählt als 6 (15 → 16).",
		"master": "die 6 bleibt",
		"master_text": "Jede Endziffer 5 wird dauerhaft 6."},
	"charm:eight_knot": {"values": [], "effect": "",
		"text": "Jede Endziffer 7 und 9 zählt als 8 (17 → 18).",
		"master": "die 8 bleibt",
		"master_text": "Jede Endziffer 7 und 9 wird dauerhaft 8."},
	"charm:echo_chamber": {"values": [1, 2, 3, 4], "effect": "+{v} Auslösung",
		"text": "Erster gewerteter Würfel: +{v} Auslösung.",
		"master": "erste zwei Würfel: +{v}",
		"master_text": "Die ersten zwei gewerteten Würfel: +{v} Auslösung.", "master_value": 3},
	"charm:twin_ring": {"values": [1, 2], "effect": ["Krit ×(1+Paare)", "Krit ×Paare²"],
		"text": ["Krit ×(1 + Paare im Wurf).", "Krit ×(Paare im Wurf)², ab einem Paar mindestens ×2."],
		"master": "Krit ×Paare³",
		"master_text": "Krit ×(Paare im Wurf) hoch 3, ab einem Paar mindestens ×2.", "master_value": 3},
	"charm:street_sweeper": {"values": [15, 25, 40], "effect": "+{v} Basis je Würfel",
		"text": "Straße: +{v} Basispunkte je Würfel.",
		"master": "dazu Krit ×1,5 je Würfel",
		"master_text": "Straße: +{v} Basispunkte und Krit ×1,5 je Würfel.", "crit": 1.5},
	"charm:small_fry": {"values": [5, 10, 18, 30], "caps": [2, 3, 5, 8], "effect": "+{v} Basis, +{c} Mult",
		"text": "Jede gewertete Endziffer 1 und 2: +{v} Basispunkte, +{c} Mult.",
		"master": "dazu je Krit ×2",
		"master_text": "Jede gewertete Endziffer 1 und 2: +{v} Basispunkte, +{c} Mult, dann Krit ×2.", "crit": 2.0},
	"charm:equal_grind": {"values": [6, 5, 4], "effect": "ab {v} gleichen Seiten",
		"text": ["Gewerteter Würfel mit 6 gleichen Seiten: +(Augenzahl) Mult.", "Gewerteter Würfel, der seine obere Zahl auf mindestens {v} Seiten trägt: +(Augenzahl) Mult.", "Gewerteter Würfel, der seine obere Zahl auf mindestens {v} Seiten trägt: +(Augenzahl) Mult."],
		"master": "je gleicher Seite +1 Auslösung",
		"master_text": "Gewerteter Würfel mit seiner oberen Zahl auf mindestens {v} Seiten: +(Augenzahl) Mult; ab 2 Seiten je Seite +1 Auslösung."},
	"charm:beherit": {"values": [5, 4, 3], "effect": "ab {v} Würfeln",
		"text": "Ab {v} gewerteten Würfeln: Krit ×(1 + niedrigste Augenzahl).",
		"master": "zweitniedrigste Augenzahl",
		"master_text": "Ab {v} gewerteten Würfeln: Krit ×(1 + zweitniedrigste Augenzahl)."},
	"charm:high_stacker": {"values": [1, 2, 3, 5], "effect": "niedrigste Augen ×{v}",
		"text": ["+(niedrigste gewertete Augenzahl) Mult.", "+(niedrigste gewertete Augenzahl × {v}) Mult.", "+(niedrigste gewertete Augenzahl × {v}) Mult.", "+(niedrigste gewertete Augenzahl × {v}) Mult."],
		"master": "dazu als Krit",
		"master_text": "+(niedrigste gewertete Augenzahl × {v}) Mult, dann Krit ×(niedrigste Augenzahl)."},
	"charm:front_runner": {"values": [1, 2, 3, 4], "effect": "Augensumme ×{v}",
		"text": ["+(Augensumme aller liegenden Würfel) Basispunkte.", "+(Augensumme aller liegenden Würfel × {v}) Basispunkte.", "+(Augensumme aller liegenden Würfel × {v}) Basispunkte.", "+(Augensumme aller liegenden Würfel × {v}) Basispunkte."],
		"master": "dazu die Augen aller Seiten",
		"master_text": "+(Augensumme aller liegenden Würfel × {v}) Basispunkte, dazu die Augen aller ihrer Seiten."},
	"charm:quadrature": {"values": [4, 3], "effect": "ab {v} Würfeln",
		"text": "Ab {v} gewerteten Würfeln: der niedrigste gibt +(Augenzahl²) Basispunkte.",
		"master": "Augenzahl³",
		"master_text": "Ab {v} gewerteten Würfeln: der niedrigste gibt +(Augenzahl hoch 3) Basispunkte."},
	"charm:six_pack": {"values": [1, 2, 3], "effect": "+{v} Auslösung",
		"text": "Hand mit allen 6 Würfeln: jeder +{v} Auslösung.",
		"master": "+{v} Auslösung",
		"master_text": "Hand mit allen 6 Würfeln: jeder +{v} Auslösung.", "master_value": 6},
	"charm:protection_money": {"values": [10, 20, 30], "effect": "+{v} Augen",
		"text": "Nach jeder Hand: jede gewertete Seite wächst dauerhaft um +{v} und kostet $3.",
		"master": "zahlt 10 %, wächst um Zahlung²",
		"master_text": "Nach jeder Hand zahlst du 10 % deines Geldes: jede gewertete Seite wächst dauerhaft um Zahlung². Klick: aus und ein."},
	"charm:free_drink": {"values": [30, 60, 100, 160], "effect": "+{v} Basis",
		"text": "+{v} Basispunkte.",
		"master": "dazu +25 je Level des Laufs",
		"master_text": "+{v} Basispunkte, dazu +25 je Level des Laufs."},
	"charm:spotlight": {"values": [5, 8, 12], "caps": [2, 3, 4], "effect": "+{v} Basis, +{c} Mult",
		"text": "Je Etappe steht eine Kombination im Rampenlicht: einmal gewertet wächst sie dauerhaft um +{v} Basispunkte und +{c} Mult.",
		"master": "zwei Kombinationen",
		"master_text": "Je Etappe stehen zwei Kombinationen im Rampenlicht: einmal gewertet wächst jede dauerhaft um +{v} Basispunkte und +{c} Mult."},
	"charm:full_counter": {"values": [0, 10, 25], "effect": ["", "+{v} Basis außerhalb", "+{v} Basis außerhalb"],
		"text": ["Alle liegenden Würfel werden gewertet.", "Alle liegenden Würfel werden gewertet, außerhalb der Kombination je +{v} Basispunkte.", "Alle liegenden Würfel werden gewertet, außerhalb der Kombination je +{v} Basispunkte."],
		"master": "dazu die Basis früherer Würfel",
		"master_text": "Alle liegenden Würfel werden gewertet, außerhalb der Kombination je +{v} Basispunkte. Dazu die Basispunkte früherer Würfel der Etappe."},
	"charm:momentum": {"values": [2, 3, 5], "effect": "+{v} Mult je Hand",
		"text": "+{v} Mult je Hand in Folge ohne Fumble. Jede Etappe beginnt neu.",
		"master": "über Etappen hinweg",
		"master_text": "+{v} Mult je Hand in Folge ohne Fumble, auch über Etappen hinweg."},
	"charm:after_work_beer": {"values": [4, 6, 8], "effect": "Krit ×{v}",
		"text": "Letzter Einsatz eines Blocks: Krit ×{v}.",
		"master": "dazu Krit je leerem Block",
		"master_text": "Letzter Einsatz eines Blocks: Krit ×{v}, dann Krit ×(1 + Blöcke, die in dieser Etappe schon ausgespielt sind)."},
	"charm:odd_path": {"values": [8, 16, 28], "effect": "+{v} Mult",
		"text": "Nur ungerade Augenzahlen: +{v} Mult.",
		"master": "eine gerade geht, keine: Krit ×2",
		"master_text": "Höchstens eine gerade Augenzahl: +{v} Mult. Alle ungerade: dann Krit ×2.", "crit": 2.0},
	"charm:snake_eyes": {"values": [0, 1, 2, 3], "effect": ["Krit ×Würfelzahl", "Würfelzahl +{v}", "Würfelzahl +{v}", "Würfelzahl +{v}"],
		"text": ["Kombination nur aus Endziffern 1: Krit ×(Zahl ihrer Würfel).", "Kombination nur aus Endziffern 1: Krit ×(Zahl ihrer Würfel + {v}).", "Kombination nur aus Endziffern 1: Krit ×(Zahl ihrer Würfel + {v}).", "Kombination nur aus Endziffern 1: Krit ×(Zahl ihrer Würfel + {v})."],
		"master": "Krit ×Würfelzahl²",
		"master_text": "Kombination nur aus Endziffern 1: Krit ×(Zahl ihrer Würfel)², mindestens ×(Zahl + {v})."},
	"charm:double_bottom": {"values": [3, 5, 7, 10], "effect": "Basis ×{v}",
		"text": "Basispunkte der Kombination ×{v}.",
		"master": "löst 3-mal aus",
		"master_text": "Basispunkte der Kombination ×{v}. Die Kombination und ihre Module lösen 3-mal aus."},
	"charm:broken_mirror": {"values": [1, 2, 3, 5], "effect": "+{v} Mult je Fumble",
		"text": "Fumble: alle Kombinationen dauerhaft +{v} Mult.",
		"master": "dazu Mult ×1,5",
		"master_text": "Fumble: alle Kombinationen dauerhaft +{v} Mult und ihr eigener Mult ×1,5."},
	"charm:shard_court": {"values": [2, 3, 5], "effect": "+${v} je Würfel",
		"text": "Fumble: +${v} je verworfenem Würfel.",
		"master": "+$10 je zerstörtem Stück",
		"master_text": "Fumble: +${v} je verworfenem Würfel, dazu $10 je zerstörtem Stück Beute."},
	"charm:gallows_humor": {"values": [4, 6, 8, 10], "effect": "Krit ×{v}",
		"text": "Erste Hand nach einem Fumble: Krit ×{v}.",
		"master": "je Fumble verdoppelt",
		"master_text": "Erste Hand nach einem Fumble: Krit ×2, je Fumble dieses Laufs verdoppelt, mindestens ×{v}."},
	"charm:patchwork_rug": {"values": [3, 4, 5], "effect": "{v} Ladungen",
		"text": "Fumble: vergeben, die Hand läuft weiter. Kostet eine von {v} Ladungen.",
		"master": "+1 je gewonnener Etappe",
		"master_text": "Fumble: vergeben, die Hand läuft weiter. Kostet eine von {v} Ladungen, jede gewonnene Etappe bringt eine zurück."},
	"charm:gallows_reprieve": {"values": [10, 12, 15], "effect": "+{v} % des Fehlenden",
		"text": "Fumble: füllt jeden Balken um {v} % der Punkte, die ihm noch fehlen.",
		"master": "+{v} % des Fehlenden",
		"master_text": "Fumble: füllt jeden Balken um {v} % der Punkte, die ihm noch fehlen.", "master_value": 50},
	"charm:black_cat": {"values": [2, 3, 4], "caps": [30, 40, 50], "effect": "−{v} % (max. {c} %)",
		"text": "Ladenpreise −{v} % je Fumble im Lauf (max. −{c} %).",
		"master": "auch im Schwarzmarkt",
		"master_text": "Preise in Laden und Schwarzmarkt −{v} % je Fumble im Lauf (max. −{c} %)."},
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

## Die Zahl eines Schritts (der Meisterschritt behält ohne master_value die letzte); 0 ohne Zahl.
static func value(key: String, step: int) -> int:
	if is_master(key, step) and (CATALOG[key] as Dictionary).has("master_value"):
		return int(CATALOG[key]["master_value"])
	return _pick(key, "values", step)

## Die zweite Zahl, etwa ein Deckel.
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

static func second(paths: Dictionary, key: String) -> int:
	return cap(key, step_in(paths, key))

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
	var line: Variant = CATALOG[key][field]
	if line is Array:
		line = line[clampi(step, 0, (line as Array).size() - 1)]
	var out := String(line).replace("{v}", str(number)).replace("{c}", str(cap(key, step)))
	out = out.replace("{r}", NUMERALS[clampi(number, 0, NUMERALS.size() - 1)])
	return out.replace("+%d Auslösung" % number, "+%d Auslösungen" % number) if number > 1 else out
