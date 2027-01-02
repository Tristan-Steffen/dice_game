class_name Lexikon
extends RefCounted
## Das Nachschlagewerk des Tisches: je Begriff ein Eintrag, dazu einer je Charm,
## Essenz, Material, Stempel-Wirkung, Modul, Paket und Expansion (aus den data/-Katalogen erzeugt).
## Die Quelltexte in data/ bleiben unmarkiert - linkify() macht bekannte
## Wortformen erst beim Rendern zu BBCode-Verweisen. Wohnt in ui/, nicht data/:
## der Verweis trägt CasinoStyle.LEXIKON_LINK, und ui/ darf aus data/ lesen.

## Kategorien in Reihenfolge des Bandes.
const CAT_BEGRIFFE := "Begriffe"
const CAT_CHARMS := "Charms"
const CAT_ESSENZEN := "Essenzen"
const CAT_MATERIALIEN := "Materialien"
const CAT_STEMPEL := "Stempel"
const CAT_MODULE := "Module"
const CAT_PAKETE := "Pakete"
const CAT_EXPANSIONS := "Expansions"
const CATEGORIES: Array[String] = [CAT_BEGRIFFE, CAT_CHARMS, CAT_ESSENZEN,
	CAT_MATERIALIEN, CAT_STEMPEL, CAT_MODULE, CAT_PAKETE, CAT_EXPANSIONS]

# --- Konzept-ids (Konvention: Konzepte prefixlos, Items "typ:id") ---
const KRIT := "krit"
const MULT := "mult"
const BASISPUNKTE := "basispunkte"
const ENERGIE := "energie"
const GELD := "geld"
const AUSLOESUNG := "ausloesung"
const GRAVUR := "gravur"
const MATERIAL := "material"
const STUFE := "stufe"
const POINTER := "pointer"
const ESSENZ := "essenz"
const CHARM := "charm"
const KOMBINATION := "kombination"
const TURM := "turm"
## Die REIHE am Turm; REIHE selbst ist die EBENE der Kombinationen.
const TURMREIHE := "turmreihe"
const ABRISS := "abriss"
const BREITE := "breite"
const CHANCEN := "chancen"
const BIT := "bit"
const REGISTER := "register"
const BOSS := "boss"
const VIERTEL := "viertel"
const PRESTIGE := "prestige"
## Die STUFE des Laufs; STUFE selbst ist die eines Materials.
const LAUFSTUFE := "laufstufe"
const AUSBAU := "ausbau"
const STARTSATZ := "startsatz"
const FREIWURF := "freiwurf"
const VERSICHERUNG := "versicherung"
const ZUGABE := "zugabe"
const BEENDEN := "beenden"
const BLOCK := "block"
const ABLAGE := "ablage"
const FUMBLE := "fumble"
const NEBENWETTE := "nebenwette"
const LAGER := "lager"
const VERSCHMELZER := "verschmelzer"
const PRESSE := "presse"
const PRAEGENETZ := "stempelform"
const SERIE := "operator"
const SCHWARZMARKT := "schwarzmarkt"
const LADEN := "laden"
const STECKPLATZ := "steckplatz"
const REIHE := "reihe"
const VERSCHMELZEN := "verschmelzen"
const RAMPENLICHT := "rampenlicht"
const KARTE := "karte"
const PAKET := "paket"
const OPTION := "option"
const ETAPPE := "etappe"
const BEUTE := "beute"
const TRESOR := "tresor"
const EXPANSION := "expansion"
const PATCH := "patch"
const FIRMWARE := "firmware"
const SELTENHEIT := "seltenheit"
const PATCH_FELD := "patch_feld"
const SCHULDEN := "schulden"
const ANSAGE := "ansage"
const ENTLADEN := "entladen"

## Alle Konzept-ids - test_lexikon hält Liste und _build_concepts() im Gleichschritt.
const CONCEPT_IDS: Array[String] = [KRIT, MULT, BASISPUNKTE, ENERGIE, GELD, AUSLOESUNG,
	GRAVUR, MATERIAL, STUFE, POINTER, ESSENZ, CHARM, KOMBINATION,
	TURM, TURMREIHE, ABRISS, BREITE, CHANCEN, BIT, REGISTER, BOSS, VIERTEL, AUSBAU, PRESTIGE, LAUFSTUFE, STARTSATZ, FREIWURF, VERSICHERUNG,
	ZUGABE, BLOCK, ABLAGE, FUMBLE, BEENDEN, NEBENWETTE, LAGER, VERSCHMELZER,
	PRESSE, PRAEGENETZ, SERIE, SCHWARZMARKT, LADEN, STECKPLATZ, REIHE, VERSCHMELZEN, RAMPENLICHT,
	KARTE, PAKET, OPTION, ETAPPE, BEUTE, TRESOR, EXPANSION, PATCH,
	FIRMWARE, SELTENHEIT, PATCH_FELD, SCHULDEN, ANSAGE, ENTLADEN]

## Begriffe geparkter Mechaniken: ohne ihren Schalter fehlen sie samt ihren Verweisen.
const BET_CONCEPTS: Array[String] = [NEBENWETTE]
const EXPANSION_CONCEPTS: Array[String] = [EXPANSION, PATCH, FIRMWARE, PATCH_FELD, SCHULDEN, ANSAGE, ENTLADEN]
const PRESTIGE_CONCEPTS: Array[String] = [PRESTIGE, FREIWURF, VERSICHERUNG, ZUGABE]

## Die Begriffe nach Thema: [Titel, ids] in Reihenfolge des Bandes.
const CONCEPT_GROUPS := [
	["Wertung", [BASISPUNKTE, MULT, KRIT, AUSLOESUNG, KOMBINATION, REIHE, STECKPLATZ, VERSCHMELZEN, RAMPENLICHT]],
	["Etappe", [ETAPPE, TURM, TURMREIHE, ABRISS, BREITE, BLOCK, ABLAGE, BEUTE, CHANCEN, FUMBLE, BEENDEN]],
	["Lauf", [BIT, REGISTER, BOSS, VIERTEL, PRESTIGE, LAUFSTUFE, STARTSATZ, FREIWURF, VERSICHERUNG, ZUGABE]],
	["Würfel", [MATERIAL, STUFE, ESSENZ, GRAVUR, KARTE, PRAEGENETZ, SERIE, POINTER, LAGER, VERSCHMELZER, PRESSE]],
	["Laden", [GELD, ENERGIE, LADEN, PAKET, OPTION, SELTENHEIT, CHARM, AUSBAU, SCHWARZMARKT, TRESOR]],
	["Geparkt", [NEBENWETTE, EXPANSION, PATCH, FIRMWARE, PATCH_FELD, SCHULDEN, ANSAGE, ENTLADEN]],
]

## Einträge der Stempel: je WIRKUNG einer, dazu die Formen.
const STAMP_PREFIX := "stamp:"
const STAMP_MATERIAL := "stamp:material"
const STAMP_POINTER := "stamp:pointer"
const STAMP_FORMS := "stamp:formen"
## Zahlen-Stempel: Eintrags-id -> [Phänotyp, Titel, erster Satz].
const NUMBER_STAMPS := {
	"stamp:normal": [BossStamp.PHENO_NORMAL, "Normal", "Erhöht jede Seite unter seinen Zellen dauerhaft um seine Augen."],
	"stamp:breit": [BossStamp.PHENO_BIG, "Breit", "Mehr Zellen, weniger Augen: erhöht viele Seiten auf einmal."],
	"stamp:hoch": [BossStamp.PHENO_TALL, "Hoch", "Wenige Zellen, viele Augen: erhöht einzelne Seiten stark."],
}
## Seltenheit der Muster-Stempel ohne feste eigene.
const SAMPLE_RARITY := Pack.RARITY_RARE

const PACK_PREFIX := "pack:"
const PACK_MODULE := "pack:module"

## Stempel verlinken nur mit diesen Titeln: „Hoch“ oder „Spiegel“ sind gewöhnliche Wörter.
const LINKED_STAMPS: Array[String] = ["stamp:" + StampNet.OP_DOUBLER, "stamp:" + StampNet.OP_QUAD,
	"stamp:" + StampNet.OP_PRISM, "stamp:" + Pack.CATALYST_GROUND]

## Oberflächenformen -> Eintrags-id, NUR für Formen abseits der Titel (Flexion,
## Verb, Kompositum) - Titel und display_names ergänzt _build() automatisch.
## Der Bindestrich zählt nicht als Wortgrenze, darum brauchen Komposita wie
## "Boss-Etappe" eigene Zeilen. Jede Ziel-id sichert test_lexikon ab.
const EXTRA_SURFACES := {
	"Krits": KRIT, "kritet": KRIT, "Kritet": KRIT,
	"Basispunkten": BASISPUNKTE,
	"⚡": ENERGIE,
	"Turms": TURM, "Türme": TURM, "Turm-Reihe": TURMREIHE, "abgerissene Reihe": TURMREIHE, "abgerissener Reihe": TURMREIHE,
	"abgerissenen Reihe": TURMREIHE, "angefangene Reihe": TURMREIHE, "angefangenen Reihe": TURMREIHE, "Turmreihen": TURMREIHE,
	"Abrisse": ABRISS, "Abrissen": ABRISS, "Abrisses": ABRISS, "reißt ab": ABRISS, "abreißt": ABRISS, "abgerissen": ABRISS,
	"Breiten": BREITE, "Bits": BIT, "Bosse": BOSS, "Bossen": BOSS, "Bosses": BOSS, "Boss-Etappe": BOSS,
	"Lampe im Hub": REGISTER, "Lampen im Hub": REGISTER, "BEENDEN": BEENDEN,
	"Blocks": BLOCK, "Blöcke": BLOCK, "Blöcken": BLOCK, "Einsatz": BLOCK, "Einsätze": BLOCK,
	"Auslösungen": AUSLOESUNG, "auslösen": AUSLOESUNG,
	"Gravuren": GRAVUR,
	"Materialien": MATERIAL,
	"Stufen": STUFE,
	"Essenz": ESSENZ, "Essenzen": ESSENZ,
	"Charms": CHARM,
	"Kombinationen": KOMBINATION,
	"Fumbles": FUMBLE,
	"Etappen": ETAPPE,
	"Viertels": VIERTEL, "Vierteln": VIERTEL,
	"Ausbauten": AUSBAU, "ausgebaut": AUSBAU, "ausgebauten": AUSBAU, "Richtung": AUSBAU, "Richtungen": AUSBAU, "Wahlen": AUSBAU, "Startsätze": STARTSATZ, "Freiwürfe": FREIWURF,
	"Expansions": EXPANSION, "Patches": PATCH, "Firmwares": FIRMWARE,
	"Seltenheiten": SELTENHEIT, "Schuldenrahmen": SCHULDEN,
	"ansagen": ANSAGE, "Ansagen": ANSAGE, "angesagt": ANSAGE, "angesagte": ANSAGE,
	"Nebenwetten": NEBENWETTE,
	"Pressung": PRESSE, "Prägen": PRESSE, "Prägebank": PRESSE,
	"entladen": ENTLADEN, "ENTLADEN": ENTLADEN, "Entladung": ENTLADEN, "Entladungen": ENTLADEN,
	"entlädt": ENTLADEN, "entladene": ENTLADEN, "entladener": ENTLADEN, "Entladener": ENTLADEN,
	"Stempelformen": PRAEGENETZ,
	"Operatoren": SERIE,
	"Stempel": KARTE, "Pakete": PAKET, "Option": OPTION, "Optionen": OPTION,
	"Theke": LADEN, "Regal": LADEN, "Nachschub": LADEN,
	"Steckplätze": STECKPLATZ, "Modul": STECKPLATZ, "Module": STECKPLATZ,
	"Ebene": REIHE, "Ebenen": REIHE, "Ebene 1": REIHE, "Ebene 2": REIHE, "Ebene 3": REIHE, "Ebene 4": REIHE, "Ebene 5": REIHE,
	"Pyramide": REIHE,
	"Auto-Verschmelzen": VERSCHMELZER, "Joker-Platz": PRESSE,
	"verschmilzt": VERSCHMELZEN, "verschmelzen": VERSCHMELZEN,
	"Modul-Stufe": VERSCHMELZEN, "Modul-Stufen": VERSCHMELZEN,
	# Längste Form gewinnt: der Voll-Kompositum schlägt das nackte "Krit(s)".
	"Tscherenkow-Krit": "essence:cherenkov", "Tscherenkow-Krits": "essence:cherenkov",
}

## Ein Satz je Begriff - die Hover-Karte über einem Schlüsselwort. Items nehmen
## statt dessen die erste Zeile ihres Eintrags (ihre Wirkung).
const SUMMARIES := {
	KRIT: "Multipliziert den Mult, statt zu addieren.",
	MULT: "Der Multiplikator der Wertung: Punkte = Basispunkte × Mult.",
	BASISPUNKTE: "Die linke Hälfte der Wertung: Punkte = Basispunkte × Mult.",
	ENERGIE: "Die Zweitwährung ⚡ für Schwarzmarkt und Werkstatt.",
	GELD: "Die Währung $ für das Regal des Ladens; das Chip-Tray zeigt, was du hast.",
	AUSLOESUNG: "Ein Feuern eines gewerteten Würfels: Augen, Material und Charms zählen einmal.",
	GRAVUR: "Eine Aufwertung für Würfel, getragen von einem Stempel.",
	MATERIAL: "Die Belegung einer Würfelseite, etwa Rubin, Gold oder Glas.",
	STUFE: "Wie stark ein Material wirkt: Stufe 1 bis 3.",
	POINTER: "Ein Pfeil auf einem Stempel: er hebt die Nachbarseite auf die Augen seiner Seite.",
	ESSENZ: "Eine Karte für einen ganzen Würfel mit eigener Wirkung.",
	CHARM: "Ein Glücksbringer als Diskette in einem Projektor, höchstens zehn zugleich.",
	KOMBINATION: "Die gewertete Hand eines Wurfs, etwa Paar oder Straße.",
	TURM: "Die Lampenreihen über der Grube: jede Hand schreibt ihre Punkte als Binärzahl in die unterste.",
	TURMREIHE: "Eine Zahl aus Lampen: brennt ihre letzte, reißt sie ab und gibt ihre Beute.",
	ABRISS: "Die Zahl einer Reihe hat ihre letzte Lampe erreicht: Beute, $1 je brennender Lampe und alle Lampen als Bits.",
	BREITE: "Wie viele Lampen eine Reihe hat; breitere tragen mehr Beute und mehr Bits, reißen aber seltener ab.",
	CHANCEN: "Sagt neben der Grube, wie selten ein Stück der untersten Reihe gerade wird.",
	BIT: "Jede Lampe einer abgerissenen Reihe; 16 Bits zünden eine Lampe im Hub.",
	REGISTER: "Die 16 Plätze im Hub, in denen sich deine Bits zu einer Lampe sammeln.",
	BOSS: "Jede dritte Etappe: eine Kette aus Lampen, die ganz brennen muß, sonst endet der Lauf.",
	BLOCK: "Sechs Würfel, die zusammen eine Hand spielen, je Etappe höchstens zweimal.",
	ABLAGE: "Alle Würfel der Blöcke, die in dieser Etappe schon gespielt haben, jeder einmal.",
	FUMBLE: "Ein Neuwurf ohne Verbesserung: die Hand verfällt, und die angefangene Reihe geht aus.",
	VIERTEL: "Zwei Etappen mit Turm, dann ein Boss; mit jedem Viertel werden die Reihen breiter und der Boss länger.",
	PRESTIGE: "Was jeder beendete Lauf zahlt; damit kaufst du Aufwertungen für alle späteren.",
	LAUFSTUFE: "Die Schwierigkeit eines Laufs: jede Stufe macht jeden Boss länger.",
	AUSBAU: "Macht einen eigenen Charm viel stärker, in einer von zwei Richtungen; er liegt zwischen den Charms im Regal.",
	STARTSATZ: "Die Würfel von Block 1, vor jedem Lauf gewählt.",
	FREIWURF: "Ein Neuwurf ohne Verbesserung, der kein Fumble ist, ein- oder zweimal je Etappe.",
	VERSICHERUNG: "Die angefangene Reihe behält nach einem Fumble einen Teil ihrer Punkte.",
	ZUGABE: "Eine Hand mehr am Ende jeder Etappe.",
	BEENDEN: "Schließt eine Etappe vor der letzten Hand; jede ungespielte Hand gibt 1 ⚡.",
	NEBENWETTE: "Ein Einsatz auf eine Bedingung der Etappe.",
	LAGER: "Das Stempellager der Werkstatt, in dem deine Stempel liegen.",
	VERSCHMELZER: "Macht aus je drei gleich seltenen Stempeln oder Essenzen zufällig ein nächst selteneres Stück, bis zum Halt.",
	PRESSE: "Prägt deine Stempel genau auf die Würfel eines Blocks.",
	PRAEGENETZ: "Die Form eines Stempels: was er auf welche Seite prägt.",
	SERIE: "Ein Stempel, der die Seite rechnet statt sie zu belegen: Verdoppler, Spiegel, Raster, Prisma.",
	SCHWARZMARKT: "Unter der Theke: seltene Ware gegen ⚡.",
	LADEN: "Die Theke am Tisch: oben das Regal gegen Geld, darunter der Schwarzmarkt gegen ⚡; offen zwischen den Etappen.",
	STECKPLATZ: "Platz für ein Modul an einer Kombination, je einer.",
	REIHE: "Ein Stockwerk der Pyramide aus Kombinationen; je höher es liegt, desto mehr zahlt ein Modul dort.",
	VERSCHMELZEN: "Zwei gleiche Module derselben Stufe werden zu einem der nächsten, höchstens Stufe V.",
	KARTE: "Ein Riegel mit Form und Ladungen, den die Prägebank auf die Würfel eines Blocks prägt.",
	PAKET: "Versiegelte Ladenware: geöffnet zeigt es drei Optionen, du nimmst eine.",
	OPTION: "Was ein geöffnetes Paket zeigt: drei, und eine davon nimmst du.",
	ETAPPE: "Eine feste Zahl Hände an einem Turm oder an einem Boss; danach öffnen Laden und Werkstatt.",
	BEUTE: "Was deine abgerissenen Reihen trugen; es ist sicher und gehört dir beim Kassieren.",
	TRESOR: "Das dritte Fach des Schwarzmarkts, offen nach dem ersten besiegten Boss.",
	EXPANSION: "Eine Maschine am Rand der Grube, die eine Regel des Spiels ändert.",
	PATCH: "Ein Steckteil für eine Expansion, nur im Patch-Feld des Ladens.",
	FIRMWARE: "Der legendäre Patch, der das Verhalten seiner Expansion grundlegend ändert.",
	SELTENHEIT: "Die Güte einer Ware, von gewöhnlich bis legendär: sie setzt Wert und Preis.",
	PATCH_FELD: "Drei Patches im Laden neben den Charms; einer je Besuch.",
	SCHULDEN: "Mit Overflow darf das Konto unter null fallen, bis an den Schuldenrahmen.",
	ANSAGE: "Mit Prognose sagst du vor dem ersten Wurf eine Kombination an.",
	ENTLADEN: "Mit dem Entlader prägt jeder Stempel alle Ladungen auf einmal, an zufälliger Stelle.",
	RAMPENLICHT: "Je Etappe pulst eine Kombination golden; gewertet wächst sie dauerhaft.",
}

const AUSBAU_BODY := "Eine zweite Fassung eines Charms, viel stärker oder mit anderer Wirkung. Steckt der Charm in einem Projektor, kann sein Ausbau auf einem der Charm-Plätze im Regal liegen, höchstens einer zugleich. Ein Charm hat zwei Richtungen, und er nimmt nur EINE davon, für immer: jede hat ihre eigene Seltenheit, und nach der gehen Chance und Preis. Auf der Diskette stehen dafür zwei Marken: ◇◇ heißt offen, ◆ ist die gewählte Richtung. Ohne Marken gibt es keinen Ausbau.\nDie neue Diskette ersetzt die alte an ihrem Platz, auch wenn alle Projektoren belegt sind. Verkauft bringt sie die Hälfte von Charm und Ausbau zusammen. Verkaufst oder tauschst du sie, ist der Ausbau weg; ein neu gekaufter Charm beginnt wieder mit ◇◇. Papagei und Echo kopieren ihren Nachbarn samt Ausbau."
const PATH_SUMMARY := "Eine Karte nach dem Lauf macht einen Charm, ein Modul oder eine Essenz dauerhaft stärker."
## Wortformen, die nur mit Prestige.ENABLED ein Verweis sind.
const PATH_SURFACES: Array[String] = ["Wahlen"]

## Rarität der Charms als Spielerwort (Charm.rarity ist ein String).
const CHARM_RARITY_NAMES := {
	Charm.RARITY_COMMON: "gewöhnlich",
	Charm.RARITY_UNCOMMON: "ungewöhnlich",
	Charm.RARITY_RARE: "selten",
	Charm.RARITY_EPIC: "episch",
	Charm.RARITY_LEGENDARY: "legendär",
}

## Wirk-Phase eines Moduls als Spielerwort.
const PART_PHASE_NAMES := {
	ComboPart.PHASE_COMBO: "Kombination",
	ComboPart.PHASE_DIE: "Würfel",
	ComboPart.PHASE_CRIT: "Krit",
	ComboPart.PHASE_ECONOMY: "Ertrag",
}

## Die gespeicherten Wege (Prestige.paths), nach denen Texte und Stufen der Einträge sprechen; Eintrags-id = ItemPath-Schlüssel.
static var _paths := {}

static var _entries := {}    # id -> {id, title, body, category, meta, rarity}
static var _aliases := {}    # id -> kanonische id (Spiegel-Gravuren)
static var _surfaces := {}   # Oberflächenform -> Eintrags-id
static var _pattern: RegEx = null
static var _link_hex := ""
static var _built_for := -1  # Stellung der Schalter beim letzten Aufbau

# --- Katalog-API -------------------------------------------------------------

## true = der Stand ist neu, das Band muß neu gebaut werden.
static func set_paths(paths: Dictionary) -> bool:
	if paths == _paths:
		return false
	_paths = paths.duplicate()
	_entries.clear()
	return true

## Schritt eines Eintrags auf seinem Weg (0 = nicht ausgebaut oder ohne Weg).
static func path_step(id: String) -> int:
	return ItemPath.step_in(_live_paths(), id)

static func _live_paths() -> Dictionary:
	return _paths if Prestige.ENABLED else {}

static func entries() -> Dictionary:
	_build()
	return _entries

static func entry(id: String) -> Dictionary:
	_build()
	var canonical: String = _aliases.get(id, id)
	return _entries.get(canonical, {})

## Ein Satz für die Hover-Karte eines Schlüsselworts.
static func summary(id: String) -> String:
	var e := entry(id)
	if e.is_empty():
		return ""
	var key := String(e["id"])
	if key == AUSBAU and Prestige.ENABLED:
		return PATH_SUMMARY
	if SUMMARIES.has(key):
		return SUMMARIES[key]
	return String(e["body"]).get_slice("\n", 0)

static func has_entry(id: String) -> bool:
	return not entry(id).is_empty()

## Eintrags-ids einer Kategorie, alphabetisch nach Titel.
static func ids_in_category(category: String) -> Array[String]:
	_build()
	var ids: Array[String] = []
	for id: String in _entries:
		var e: Dictionary = _entries[id]
		if e["category"] == category:
			ids.append(id)
	ids.sort_custom(func(a: String, b: String) -> bool:
		var ta: String = _entries[a]["title"]
		var tb: String = _entries[b]["title"]
		# sort_custom ist nicht stabil - die id bricht den Titel-Gleichstand.
		return ta < tb if ta != tb else a < b)
	return ids

## Eintrags-ids einer Kategorie in Reihenfolge des Bandes.
static func chapter_ids(category: String) -> Array[String]:
	_build()
	var ids: Array[String] = []
	match category:
		CAT_BEGRIFFE:
			for group: Array in CONCEPT_GROUPS:
				for id: String in group[1]:
					if _entries.has(id):
						ids.append(id)
		CAT_CHARMS, CAT_ESSENZEN, CAT_MODULE:
			ids = ids_in_category(category)
			ids.sort_custom(func(a: String, b: String) -> bool:
				var ra: int = _entries[a]["rarity"]
				var rb: int = _entries[b]["rarity"]
				var ta: String = _entries[a]["title"]
				var tb: String = _entries[b]["title"]
				if ra != rb:
					return ra < rb
				return ta < tb if ta != tb else a < b)
		_:
			for id: String in _entries:
				if _entries[id]["category"] == category:
					ids.append(id)
	return ids

## Ein Muster-Stempel zum Eintrag, je id immer derselbe (null = Formen oder fremde id).
static func stamp_pack(id: String) -> Pack:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(id)
	if NUMBER_STAMPS.has(id):
		return Pack.number_pack(rng, SAMPLE_RARITY, String(NUMBER_STAMPS[id][0]))
	if id == STAMP_MATERIAL:
		return Pack.material_pack(rng, SAMPLE_RARITY)
	if id == STAMP_POINTER:
		return Pack.fixed_engraving_pack(Engraving.pointer_engraving(), Pack.ENGRAVING_PACK_COUNT, Pack.SPECIAL_PRICE, rng)
	var key := id.trim_prefix(STAMP_PREFIX)
	if not id.begins_with(STAMP_PREFIX) or key == Pack.SPECIAL_ENGRAVING or not Pack.SPECIAL_ROLL_WEIGHTS.has(key):
		return null
	return Pack.special_by_key(key, rng)

# --- Verweis-Markierung ------------------------------------------------------

## Bekannte Wortformen als klickbare BBCode-Verweise ([url=<id>]).
## exclude_id unterdrückt Selbstverweise auf der eigenen Eintragsseite.
static func linkify(text: String, exclude_id := "") -> String:
	return _mark(text, exclude_id, true)

## Nur die Farbe, kein [url] - für Flächen, die (noch) keine Klicks bekommen.
static func decorate(text: String, exclude_id := "") -> String:
	return _mark(text, exclude_id, false)

## Der Text als Stücke [{text, id}] - id "" für schlichten Text. Dieselbe
## Erkennung wie linkify, aber ohne BBCode (für LexikonText).
static func spans(text: String, exclude_id := "") -> Array[Dictionary]:
	_build()
	var out: Array[Dictionary] = []
	var cursor := 0
	for m in _pattern.search_all(text):
		var id: String = _surfaces[m.get_string()]
		if id == exclude_id:
			continue
		if m.get_start() > cursor:
			out.append({"text": text.substr(cursor, m.get_start() - cursor), "id": ""})
		out.append({"text": m.get_string(), "id": id})
		cursor = m.get_end()
	if cursor < text.length():
		out.append({"text": text.substr(cursor), "id": ""})
	return out

static func _mark(text: String, exclude_id: String, clickable: bool) -> String:
	_build()
	# BBCode-Panzerung, bevor eigene Tags dazukommen (billige Versicherung -
	# heute enthält keine Beschreibung eine Klammer).
	var safe := text.replace("[", "[lb]")
	var result := ""
	var cursor := 0
	for m in _pattern.search_all(safe):
		var id: String = _surfaces[m.get_string()]
		if id == exclude_id:
			continue
		result += safe.substr(cursor, m.get_start() - cursor)
		if clickable:
			result += "[url=%s][color=#%s]%s[/color][/url]" % [id, _link_hex, m.get_string()]
		else:
			result += "[color=#%s]%s[/color]" % [_link_hex, m.get_string()]
		cursor = m.get_end()
	result += safe.substr(cursor)
	return result

# --- Aufbau ------------------------------------------------------------------

## Fehlt ein Begriff, weil seine Mechanik geparkt ist?
static func parked(id: String) -> bool:
	return (not SideBet.ENABLED and id in BET_CONCEPTS) or (not ExpansionRig.ENABLED and id in EXPANSION_CONCEPTS) \
		or (not Prestige.ENABLED and id in PRESTIGE_CONCEPTS)

static func _build() -> void:
	var stand := int(SideBet.ENABLED) + 2 * int(ExpansionRig.ENABLED) + 4 * int(Prestige.ENABLED)
	if not _entries.is_empty() and stand == _built_for:
		return
	_built_for = stand
	_entries.clear()
	_aliases.clear()
	_surfaces.clear()
	_link_hex = CasinoStyle.LEXIKON_LINK.to_html(false)
	_build_concepts()
	_build_items()
	_build_surfaces()
	_compile_pattern()

static func _add(id: String, title: String, body: String, category: String, meta := "Begriff", rarity := -1) -> void:
	if parked(id):
		return
	_entries[id] = {"id": id, "title": title, "body": body, "category": category, "meta": meta, "rarity": rarity}

## „8, 10 oder 12, dann 10, 12 oder 14 …“, Viertel für Viertel.
static func _widths_by_quarter() -> String:
	return ", dann ".join(Stage.WIDTHS.map(func(three: Array) -> String: return "%d, %d oder %d" % three))

## Handgeschriebene Begriffe - mit Absicht voller Querverweis-Wörter, denn die
## Verlinkung fällt aus dem Matcher, nie aus Markup im Text.
static func _build_concepts() -> void:
	_add(KRIT, "Krit",
		"Ein Krit schlägt multiplikativ auf den Mult, statt zu addieren - jeder Schlag ist ein eigener Faktor, und mehrere Krits einer Hand wirken nacheinander. Sie kommen aus Glas, aus Essenzen wie Xenon oder Kugelblitz und aus Charms.",
		CAT_BEGRIFFE)
	_add(MULT, "Mult",
		"Der Multiplikator der Wertung: Punkte = Basispunkte × Mult. Die Kombination bringt ihren Grund-Mult mit; Materialien, Charms und Krits treiben ihn während des Zählens weiter. Gerundet wird erst ganz am Ende, ein einziges Mal.",
		CAT_BEGRIFFE)
	_add(BASISPUNKTE, "Basispunkte",
		"Die linke Hälfte der Wertung: Punkte = Basispunkte × Mult. Die Kombination legt ihre Basis, jeder gezählte Würfel wirft seine Augen darauf, und Materialien wie Bernstein legen nach.",
		CAT_BEGRIFFE)
	_add(ENERGIE, "Energie",
		"Die Betriebswährung des Casinos, angezeigt als ⚡ und gelagert in der Akku-Bank. Energie kommt aus Kupfer-Seiten, der Beute und aus Charms. Ausgegeben wird sie im Schwarzmarkt und in der Werkstatt.",
		CAT_BEGRIFFE)
	_add(GELD, "Geld",
		"Die Währung $; ein Lauf beginnt mit $%d. Jeder Abriß zahlt $1 je brennender Lampe seiner Reihe, ein besiegter Boss $1 je Lampe, die deine Hände entzündet haben. Mehr bringen gewertete Gold-Seiten, viele Charms und der Verkauf eines Charms. Beute, die keinen Platz findet, zahlt ihren Ladenpreis. Ausgegeben wird es im Regal des Ladens: für Charms, Pakete und Nachschub; der Schwarzmarkt nimmt nur ⚡. Das Chip-Tray zeigt dein Geld als Chips in %d Werten, von $%d bis $%s." % [
			GameRun.START_MONEY, ChipTrayView.VALUES.size(), ChipTrayView.VALUES[0], BigNumber.grouped(ChipTrayView.VALUES[ChipTrayView.TOP])],
		CAT_BEGRIFFE)
	_add(AUSLOESUNG, "Auslösung",
		"Ein volles Feuern eines gewerteten Würfels: Augen, Material und Charms zählen einmal. Essenzen wie Argon lassen den ganzen Würfel mehrfach auslösen, Quarz legt je Seite Auslösungen obendrauf - Würfel-Faktor und Seiten-Faktor multiplizieren sich.",
		CAT_BEGRIFFE)
	_add(GRAVUR, "Gravur",
		"Die Aufwertungs-Art der Werkstatt. Zahl-Gravuren verändern Augen, Material-Gravuren belegen eine Seite, der Pointer wirkt über die Seite hinaus. Eine Gravur existiert nur in einem Stempel oder angewendet - auf der Prägebank auf die Würfel eines Blocks gelegt.",
		CAT_BEGRIFFE)
	_add(MATERIAL, "Material",
		"Die Belegung einer einzelnen Würfelseite: Rubin, Bernstein, Gold, Knochen, Glas, Kupfer oder Quarz. Ein Material wirkt, wenn seine Seite in der Kombination liegt, und zwar nach seiner Stufe.",
		CAT_BEGRIFFE)
	_add(STUFE, "Stufe",
		"Jedes Material steht in Stufe 1, 2 oder 3, am Namen als „Rubin II“, „Rubin III“. Ein Material-Stempel bringt Stufe 1 bis 3 nach seiner Seltenheit; trifft er dasselbe Material, steigt die Seite um eine Stufe, wenn der Stempel mindestens ihre Stufe trägt. Stufe 3 bringt nur ein legendärer Stempel oder das Heben. Ein fremdes Material überschreibt die Seite samt Stufe.",
		CAT_BEGRIFFE)
	_add(POINTER, "Pointer",
		"Eine Pfeil-Zelle eines Stempels: Beim Prägen hebt sie die Nachbarseite auf dem Brett in Pfeilrichtung auf die Augen ihrer Seite. Liegt dort keine Seite, verpufft er. Zu haben als seltener Sonderposten.",
		CAT_BEGRIFFE)
	_add(ESSENZ, "Essenz",
		"Die Essenz eines Würfels: flüssiges Licht, das ihn ganz füllt; ein Stempel ändert nur Seiten. Sie kommt in drei Glasrohren aus Essenz-Paketen oder aus der Beute und läuft an der Prägebank in EINEN Würfel; eine alte Essenz ersetzt sie. Die Essenz ist der einzige Faktor auf der Würfel-Achse der Auslösungen, und ihr Glühen färbt die Kanten. Geheime Essenzen führt nur der Schwarzmarkt.",
		CAT_BEGRIFFE)
	_add(CHARM, "Charm",
		"Ein Glücksbringer als Diskette in einem Projektor an der Rückwand: drei Projektoren zu Beginn, höchstens zehn; weitere gibt es nur im Schwarzmarkt. Würfelgebundene Charms feuern mit ihrem Würfel, statische nach allen Würfeln in der Reihenfolge der Projektoren - die Reihenfolge ist spielentscheidend. Gekauft im Laden, verkauft über die Auswurf-Taste des Projektors. Trägt die Diskette zwei Rauten ◇◇, gibt es für sie einen Ausbau.",
		CAT_BEGRIFFE)
	_add(KOMBINATION, "Kombination",
		"Die gewertete Hand eines Wurfs: Pasch, Straße, Full House und Verwandte. Was physisch liegt, gewinnt - die höchste Kategorie zählt, nie die punktreichste. Von ihr fällt Licht durch die Pyramide: jede Kombination, die es trifft, gibt einmal ihre Punkte, ihren Mult und ihr Modul dazu.",
		CAT_BEGRIFFE)
	_add(TURM, "Turm",
		"Über der Grube hängen Reihen aus Lampen. Jede genommene Hand schreibt ihre Punkte als Binärzahl in die unterste: die Lampen sind 1, 2, 4, 8 und so fort wert, und was schon brennt, zählt mit. Erreicht die Zahl die letzte Lampe, reißt die Reihe ab, und der Überschuß geht in die nächste; eine große Hand reißt mehrere ab. Jede Etappe hat ihren eigenen Turm. Was an ihrem Ende noch hängt, verfällt.",
		CAT_BEGRIFFE)
	_add(TURMREIHE, "Turmreihe",
		"Eine Zahl aus Lampen, unten am Turm. An ihr hängen ein bis drei Stücke Beute; welcher Art sie sind, siehst du vorher. Ist sie abgerissen, liegen sie als Zeichen im Hub, und kein Fumble nimmt sie mehr. Je höher eine Reihe, desto seltener sind ihre Stücke. Mit den Ebenen der Kombinationen hat sie nichts zu tun.",
		CAT_BEGRIFFE)
	_add(ABRISS, "Abriß",
		"Die Zahl einer Reihe ist so lang wie die Reihe breit: bei 10 Lampen ab 512 Punkten, bei 12 ab 2.048; jede Lampe mehr verdoppelt den Preis. Der Abriß gibt dreierlei: die Beute der Reihe, $1 je brennender Lampe und jede ihrer Lampen, hell oder dunkel, als ein Bit.",
		CAT_BEGRIFFE)
	_add(BREITE, "Breite",
		"An der Grube wählst du vor BEGINNEN eine von drei Breiten; nur die erste Etappe des Laufs kennt allein die schmalste. Eine schmale Reihe trägt %d Stück Beute, eine mittlere %d, eine breite %d. Breite Reihen geben auch mehr Bits, kosten aber ein Vielfaches an Punkten. Zur Wahl stehen %s Lampen." % [
			Stage.PIECES[0], Stage.PIECES[1], Stage.PIECES[2], _widths_by_quarter()],
		CAT_BEGRIFFE)
	_add(BIT, "Bit",
		"Jede Lampe einer abgerissenen Reihe ist ein Bit und fliegt als Licht in das Register im Hub. Ein besiegter Boss gibt auch seine Lampen als Bits. Bits verfällt keins: je %d zünden eine Lampe, und ihre Summe ist %s." % [GameRun.BITS_PER_LAMP,
			"die Grundlage deines Prestiges" if Prestige.ENABLED else "die Wertung des Laufs, dein Bestwert"],
		CAT_BEGRIFFE)
	_add(REGISTER, "Register",
		"%d Plätze im Hub. Jedes Bit belegt einen; ist das Register voll, leert es sich und zündet eine goldene Lampe. Die Lampen im Hub brennen den ganzen Lauf und stehen bei jedem Boss schon in seiner Kette." % GameRun.BITS_PER_LAMP,
		CAT_BEGRIFFE)
	_add(BOSS, "Boss",
		"Jede dritte Etappe hängt statt des Turms eine Kette über der Grube: %s Lampen, Viertel für Viertel. Deine Lampen aus dem Hub brennen darin golden, vom oberen Ende her. Die Punkte deiner Hände zählen zusammen und wachsen als Binärzahl vom unteren Ende entgegen. Treffen sie sich, ist er besiegt: die Etappe endet sofort, jede ungespielte Hand gibt 1 ⚡, und er zahlt seine Lampen als Bits, $1 je Lampe deiner Hände und %d Stücke Beute. Brennt nach der letzten Hand nicht alles, ist der Lauf zu Ende. Ein Fumble kostet hier nur die Hand." % [
			"%d, %d, %d und %d" % range(1, Stage.QUARTERS + 1).map(func(q: int) -> int: return Stage.boss_length(q)), Stage.BOSS_PIECES],
		CAT_BEGRIFFE)
	_add(BLOCK, "Block",
		"%d Würfel des Vorrats, die zusammen in die Grube gehen; %d Blöcke hast du. Vor jeder Hand wählst du einen, auch mehrmals hintereinander denselben. Je Etappe spielt er höchstens %d Hände: die Lampen an seiner Taste zeigen die übrigen Einsätze, und auch ein Fumble kostet einen. Manche Wirkungen zählen nur Hände und Fumbles desselben Blocks." % [
			GameRun.BLOCK_SIZE, GameRun.BLOCK_COUNT, GameRun.USES_PER_BLOCK],
		CAT_BEGRIFFE)
	_add(ABLAGE, "Ablage",
		"Alle Würfel der Blöcke, die in dieser Etappe schon gespielt haben, jeder einmal, mit der Seite, die in seiner letzten Hand oben lag. Spielt ein Block noch einmal, zählen seine Würfel weiter mit. Mit der nächsten Etappe ist die Ablage leer.",
		CAT_BEGRIFFE)
	_add(CHANCEN, "Chancentafel",
		"Sie nennt für jede Seltenheit die Chance, daß ein Stück der untersten Reihe so selten wird. Ungewöhnlich oder besser sind zu Beginn %d %%, im letzten Viertel schon %d %%, und jede Reihe weiter oben hebt alle Chancen noch etwas. Nie ist eine Seltenheit häufiger als die darunter. Im Laden gelten die Chancen des Viertels." % [
			roundi((1.0 - float(Stage.odds_at(Stage.rise_of(1))[Pack.RARITY_COMMON])) * 100.0),
			roundi((1.0 - float(Stage.odds_at(Stage.rise_of(Stage.QUARTERS))[Pack.RARITY_COMMON])) * 100.0)],
		CAT_BEGRIFFE)
	_add(FUMBLE, "Fumble",
		"Ein Neuwurf muß eine höhere Kombination bringen - oder eine Kombination mit mehr Punkten, auch eine tiefere. Sonst verfällt die Hand, ihr Einsatz ist verbraucht, und die angefangene Reihe geht aus: ihre Punkte sind weg. Was schon abgerissen ist, bleibt dir. Am Boss kostet er nur die Hand. Fünf Lampen auf dem Rahmen der Grube zählen mit. Jeder echte Fumble zählt im Lauf mit: Charms wie Zerbrochener Spiegel oder Schwarze Katze lesen ihn.",
		CAT_BEGRIFFE)
	_add(VIERTEL, "Viertel",
		"Ein Lauf hat %d Viertel zu je %d Etappen: erst %d mit einem Turm, dann ein Boss. Mit jedem Viertel werden die Reihen breiter, der Boss länger und die Stücke seltener. Deine Lampen im Hub nimmst du mit. Wer den vierten Boss besiegt, hat den Lauf gewonnen." % [
			Stage.QUARTERS, Stage.PER_QUARTER, Stage.PER_QUARTER - 1],
		CAT_BEGRIFFE)
	_add(PRESTIGE, "Prestige",
		"Jeder beendete Lauf zahlt nach seinen Lampen im Hub, Lampen mal Lampen durch %d, aufgerundet: %d geben %s, %d geben %s, %d geben %s. Jede höhere Stufe macht es mehr. AUFGEBEN im Menü zahlt dasselbe, aber erst ab dem ersten besiegten Boss, vorher nichts; auch ein neues Spiel und das Schließen geben den Lauf auf. Damit kaufst du zwischen den Läufen Aufwertungen; alles zurückgeben erstattet, was du gezahlt hast." % [
			int(Prestige.LAMP_DIVISOR), 10, BigNumber.short(Prestige.payout(10, 0, 0)), 20, BigNumber.short(Prestige.payout(20, 0, 0)),
			30, BigNumber.short(Prestige.payout(30, 0, 0))],
		CAT_BEGRIFFE)
	_add(LAUFSTUFE, "Stufe des Laufs",
		"Vor jedem Lauf wählst du seine Stufe. Jede macht jeden Boss %d Lampen länger: auf Stufe 2 haben sie %s Lampen. %s Die nächste Stufe öffnet, wer auf der höchsten offenen einen Lauf gewinnt; nach oben gibt es keine Grenze." % [
			Stage.BOSS_PER_STEP, "%d, %d, %d und %d" % range(1, Stage.QUARTERS + 1).map(func(q: int) -> int: return Stage.boss_length(q, 1)),
			"Dafür zahlt der Lauf mehr Prestige: %s auf Stufe 2, %s auf Stufe 3 und so weiter." % [BigNumber.factor(Prestige.step_bonus(1)),
				BigNumber.factor(Prestige.step_bonus(2))] if Prestige.ENABLED \
				else "Mehr Beute gibt es dafür nicht; gemerkt wird je Stufe dein Bestwert: ein gewonnener Lauf steht vor jedem verlorenen, danach zählen die Bits."],
		CAT_BEGRIFFE)
	_add(AUSBAU, "Ausbau", AUSBAU_BODY if not Prestige.ENABLED else
		"Nach einem Lauf stehen Wahlen offen: je eine für %d, %d und %d Lampen im Hub, die Hub und Grube als Lampen zeigen; der allererste Lauf bringt immer eine. Jede legt drei Karten in die Grube, eine nimmst du. Sie macht ihren Charm, ihr Modul oder ihre Essenz für alle späteren Läufe stärker, Schritt für Schritt bis zum Meister ◆. Was sich ausbauen läßt, trägt seine Schritte als Marken: ▮ geschafft, ▯ noch offen, ◇ der Meister. Der erste Ausbau zählt meist doppelt, und das Ding liegt im nächsten Eröffnungsladen. Zurückgeben geht nicht." % RunChoices.MARKS,
		CAT_BEGRIFFE)
	_add(STARTSATZ, "Startsatz",
		("Eine Aufwertung für Prestige: vor" if Prestige.ENABLED else "Vor") \
			+ " jedem Lauf wählst du die Würfel von Block 1, jeder Satz außer dem normalen hat einen Nachteil.\n" \
			+ "\n".join(StartSet.ids().map(func(id: String) -> String: return "%s: %s" % [StartSet.CATALOG[id]["name"], StartSet.CATALOG[id]["text"]])),
		CAT_BEGRIFFE)
	_add(FREIWURF, "Freiwurf",
		"Eine Aufwertung für Prestige: einmal je Etappe, voll ausgebaut zweimal, ist ein Neuwurf ohne Verbesserung kein Fumble. Die neuen Würfel bleiben liegen, die Hand läuft weiter. Er greift erst, wenn kein Charm und keine Essenz den Fumble umsonst abfängt. Eine Lampe an der Grube zeigt, ob er noch da ist.",
		CAT_BEGRIFFE)
	_add(VERSICHERUNG, "Versicherung",
		"Eine Aufwertung für Prestige: die angefangene Reihe behält nach einem Fumble einen Teil ihrer Punkte. Die Hand kostet er trotzdem.",
		CAT_BEGRIFFE)
	_add(ZUGABE, "Zugabe",
		"Eine Aufwertung für Prestige: nach der letzten Hand der Etappe spielst du noch eine, mit einem Block deiner Wahl, auch am Boss. Beim BEENDEN gibt sie keine ⚡.",
		CAT_BEGRIFFE)
	_add(BEENDEN, "Beenden",
		"Zwischen zwei Händen heißt die Taste NEHMEN am Turm BEENDEN. Du nimmst die Beute, und jede ungespielte Hand gibt 1 ⚡; was nicht in den Speicher paßt, verfällt, ebenso, was noch am Turm hängt. Mit der letzten Hand endet die Etappe von selbst. Einen Boss beendest du nicht von Hand: er fällt, oder der Lauf ist vorbei.",
		CAT_BEGRIFFE)
	_add(NEBENWETTE, "Nebenwette",
		"Eine Wette auf eine Bedingung der Etappe. Der Einsatz ist ein Stück deiner Beute; je Besseres dort liegt, desto Besseres bieten die Wetten. Der Gewinn kommt zur Beute.",
		CAT_BEGRIFFE)
	_add(LAGER, "Stempellager",
		"Das Lager der Werkstatt, ohne Grenze. Jede Sorte hat ihr eigenes, in den Tisch versenkt neben ihrem Platz der Prägebank; beim Joker liegt der Sonderbestand. Das Beste liegt links, nach Seltenheit, dann nach Ladungen; wer die Reihen zur Seite zieht, sieht mehr. Die Tasten darüber zeigen nur eine Endziffer (1: +1, +11, +21) oder nur ein Material, ALLE zeigt wieder alles. Ein Tipp steckt einen Stempel in seinen Platz; ist der schon voll, tauscht er und das Lager ist dunkler. Ein Rechtsklick behält ihn: er trägt ein Schloß und wird nie verschmolzen.",
		CAT_BEGRIFFE)
	_add(VERSCHMELZER, "Auto-Verschmelzen",
		"Die Tasten in der Mitte der Prägebank. Je drei Zahlen-Stempel, Material-Stempel oder Essenzen derselben Seltenheit werden sofort zu einem zufälligen Stück derselben Sorte, eine Seltenheit höher, immer weiter bis zum Halt. Den Halt setzt ein Klick auf die grüne, blaue oder violette Zahl darüber, ein zweiter schaltet die Sorte aus. Jede Sorte hat ihre eigene, ALLES VERSCHMELZEN meint alle drei. Ein Stempel daraus trägt immer eine Ladung, Form und Wert sind zufällig. Zuerst gehen die schwächsten; Behaltenes, Gestecktes und Sonderbestand bleiben liegen. Es kostet nichts und geht, solange keine Etappe läuft.",
		CAT_BEGRIFFE)
	_add(PRESSE, "Presse",
		"Die Prägebank der Werkstatt: du wählst, welcher Block aufliegt - per Klick auf einen Würfel oder ein Nummernschild im Vorrat. Jeder Block nimmt je Besuch EINE Prägung; ein geprägter steht im Vorrat dunkel. FERTIG fährt von dort an die Grube, ein Rechtsklick neben das Brett zurück in die Übersicht. Ein Doppelklick auf das Brett holt es nah heran, ein zweiter führt zurück. Vier Plätze nehmen je einen Zahlen-Stempel, einen Material-Stempel, eine Essenz und den Joker: er nimmt alles, und nur er Sonderbestand. Ein Stempel geht von selbst in seinen Platz; willst du ihn im Joker, klick zuerst auf den Joker, dann auf den Stempel. EIN Anwenden legt sie auf die Würfel dieses Blocks. Jeder Stempel kostet eine Ladung, das Brett zeigt vorher das Ergebnis; eine Essenz gehört dem einen Würfel, auf den sie gelegt wird. Nach jeder gewonnenen Etappe sind alle Blöcke wieder frei.",
		CAT_BEGRIFFE)
	_add(PRAEGENETZ, "Stempelform",
		"Die Form eines Stempels: zusammenhängende Zellen, alle mit derselben Wirkung - Augen, ein Material samt Stufe, ein Faktor, ein Pfeil oder ein Operator. Er wird bei der Herstellung gewürfelt, steht ab da fest und liegt im Laden offen. Gelegt trifft er die Seiten des Bretts unter seinen Zellen; die Ladungen sagen, wie oft er noch prägt.",
		CAT_BEGRIFFE)
	_add(SERIE, "Operator",
		"Ein Stempel, der eine Seite rechnet statt sie zu belegen. Gelegte Stempel wirken in Planfolge nacheinander. Der Verdoppler verdoppelt die ganze Seite samt den Augen des Würfels (10, +2, ×2 = 24), der Vervierfacher nimmt sie ×4, der Zwilling verdoppelt zwei benachbarte Seiten; der Spiegel kopiert sie auf die Gegenseite - die Reihenfolge ist darum die Entscheidung. Das Raster rundet jede Seite auf die nächste Zahl mit seiner Endziffer, und das Prisma breitet das Material seiner Seite auf alle vier Nachbarseiten aus.",
		CAT_BEGRIFFE)
	_add(SCHWARZMARKT, "Schwarzmarkt",
		"Unter der Theke, wie der Laden nur zwischen zwei Etappen offen. Zwei Schubfächer, nach dem ersten besiegten Boss ein drittes, der Tresor, der mit einem Projektor öffnet; bezahlt in Energie statt Geld: Charms ab selten, Projektoren, Powerbanks, Essenz-Pakete und Sonderbestand. Jedes Fach würfelt für 1 Energie neu, auch ein verkauftes. Sind alle Projektoren belegt, tauschst du einen Charm: er weicht und bringt seinen Verkaufswert. Verkaufte Fächer füllt der Händler nach jeder Etappe gratis auf. Geheime Essenzen gibt es nur hier.",
		CAT_BEGRIFFE)
	_add(LADEN, "Laden",
		"Die Theke steht fest am Tisch. Oben das Regal gegen Geld: vier Charms und vier Pakete auf festen Bahnen - Zahlen, Material oder Sonder, Essenzen, Module. Vor der ersten Etappe und nach jeder gewonnenen Etappe öffnen die Rolltore; während der Etappe ist alles zu. Wie selten die Ware ist, hängt am Viertel: mit jedem wird sie seltener. Jeder Preis schwankt um bis zu 20 %. Nachschub füllt es neu: der erste je Besuch ist frei, dann ab $4, jedes Mal $1 mehr. Ein Rechtsklick sperrt eine Ware: sie bleibt liegen, bis du sie kaufst; das Schloß sperrt alles. Ein Mittelklick ignoriert einen Charm oder Ausbau: er kommt in diesem Lauf nicht wieder; auf dem leeren Platz nimmt er es zurück, bis zum nächsten Nachschub. Sind alle Projektoren belegt, tauschst du einen Charm: sein Verkaufswert geht vom Preis ab. Fertig fährt weiter an die Werkstatt oder die Grube, ein Rechtsklick neben die Ware in die Übersicht. Du kannst jederzeit zurückkommen: der Laden schließt erst, wenn du an der Grube die Etappe beginnst. Darunter liegt der Schwarzmarkt.",
		CAT_BEGRIFFE)
	_add(STECKPLATZ, "Steckplatz",
		"Platz für ein Modul: Punkte, Mult, zusätzliche Auslösungen und mehr. Jede der zwölf Kombinationen hat genau einen. Flache Module gibt es im Laden, vervielfachende nur im Schwarzmarkt. Ein freier Platz nimmt immer; belegte nehmen nur im Laden und vor dem ersten Wurf der Etappe, dann tauscht, ersetzt oder verschmilzt das neue Modul. Umgesteckt wird in derselben Zeit.",
		CAT_BEGRIFFE)
	_add(REIHE, "Ebene",
		"Die zwölf Kombinationen stehen als Pyramide in fünf Ebenen, die seltenste an der Spitze, jede mit einem Steckplatz. Das Licht fällt von der besten liegenden Kombination durch alles, was darunter steht, auch wenn du weniger Würfel wählst. Jede getroffene Kombination zählt einmal: ihre Punkte, ihr Mult und ihr Modul. Ein Full House trifft so auch Dreierpasch und Zwei Paare, ein Sechserpasch alle zwölf. Jede Ebene über der untersten legt einen festen Zuschlag auf ihr Modul, der auf seiner Karte steht: ein Vorwiderstand zahlt je Ebene 2 Punkte mehr. Die Stufe ändert ihn nicht; die Kopplung wirkt überall gleich.",
		CAT_BEGRIFFE)
	_add(VERSCHMELZEN, "Verschmelzen",
		"Zwei gleiche Module derselben Stufe werden zu einem der nächsten: leg eines auf seinen Zwilling, er leuchtet grün. Das Ergebnis liegt dort, wo der Zwilling lag, auch zwischen Ebenen. So viele Paare seiner Pins leuchten, wie es Stufen hat, höchstens fünf; Stufe V braucht sechzehn Module. Zwei einzelne zahlen zusammen meist mehr als das verschmolzene, belegen aber zwei Plätze. Zählwerke addieren ihre Stände. Laden und Beute geben nur Stufe I; Module des Schwarzmarkts haben keine Stufen. Verschmolzen wird im Laden und vor dem ersten Wurf der Etappe.",
		CAT_BEGRIFFE)
	_add(KARTE, "Stempel",
		"Ein Riegel mit Form, Wirkung und ein bis drei Ladungen: er steckt im Stempellager, bis die Prägebank ihn auf die Würfel eines Blocks prägt; leer brennt er aus. Sorten: Zahlen, Material und Sonder; jeder trägt eine Seltenheit von gewöhnlich bis legendär. Zahlen-Stempel gibt es normal, breit (mehr Zellen, weniger Augen) und hoch (wenige Zellen, viele Augen); je seltener, desto mehr Augen, Zellen und Ladungen. Faktoren (×2, ×4) liegen im Sonderbestand. Der Laden verkauft sie in Paketen und auf dem Sonderposten-Platz einzeln; Schwarzmarkt, Beute und Charms liefern auch einzelne.",
		CAT_BEGRIFFE)
	_add(PAKET, "Paket",
		"Versiegelte Ware des Ladens: von außen sieht man Sorte und Seltenheit, nie den Inhalt. Seine Form nennt die Sorte (Zahlen, Material, Sonder, Essenzen, Module), Metall und Licht nennen die Seltenheit. Gekauft öffnet es sich und zeigt immer drei Optionen, eine davon nimmst du. Zahlen- und Material-Pakete zeigen drei Stempel ihrer Seltenheit, manchmal ist einer eine Stufe seltener; Zahlen immer je einen normalen, breiten und hohen, Material drei verschiedene Materialien. Bei Sonder, Essenzen und Modulen ist eine Option sicher so selten wie das Paket. Der gewählte Stempel fliegt ins Stempellager; Ungewähltes verfällt.",
		CAT_BEGRIFFE)
	_add(OPTION, "Option",
		"Was ein geöffnetes Paket zeigt: immer drei, und eine davon nimmst du. Neu mischen würfelt die Optionen eines Stempel-Pakets einmal neu (1 Energie).",
		CAT_BEGRIFFE)
	_add(RAMPENLICHT, "Rampenlicht",
		"Je Etappe pulst eine Kombination golden. Wertest du sie, wächst sie dauerhaft um +%d Basispunkte und +%d Mult, einmal je Etappe. Das Rampenlicht kommt vom gleichnamigen Charm%s." % [
			ItemPath.amount(_live_paths(), ItemPath.charm(Charm.SPOTLIGHT)), ItemPath.second(_live_paths(), ItemPath.charm(Charm.SPOTLIGHT)),
			"; ausgebaut zahlt er mehr, am Meisterschritt pulsen zwei Kombinationen" if Prestige.ENABLED else ""],
		CAT_BEGRIFFE)
	_add(ETAPPE, "Etappe",
		"%d Blöcke, jeder höchstens %s: %d Hände. Zwei von drei Etappen haben einen Turm und sind nicht zu verlieren, jede dritte ist ein Boss; nach Etappe %d ist der Lauf gewonnen. Nach jeder gewonnenen wird kassiert, und Laden und Werkstatt öffnen." % [
			GameRun.BLOCK_COUNT, StageText.times(GameRun.USES_PER_BLOCK), StageText.stage_hands(), Stage.LAST_STAGE],
		CAT_BEGRIFFE)
	_add(BEUTE, "Beute",
		"Jede Reihe des Turms trägt Stücke: Stempel, Module, Essenzen und Energie. Reißt sie ab, gehören sie dir, und kein Fumble nimmt sie zurück; bis zum Ende der Etappe stehen sie als Zeichen im Hub. Erst beim Kassieren werden sie zu echten Stücken: Stempel und Essenzen fliegen ins Lager, Module bleiben zum Stecken in der Grube, Energie lädt den Speicher. Was keinen Platz mehr findet, zahlt seinen Ladenpreis. Ein Boss gibt %d Stücke. Nur eine verlorene Etappe nimmt alles mit." % Stage.BOSS_PIECES,
		CAT_BEGRIFFE)
	_add(TRESOR, "Tresor",
		"Das dritte Fach des Schwarzmarkts. Nach dem ersten besiegten Boss öffnet er mit einem Projektor, danach würfelt er seine Ware wie die beiden anderen.",
		CAT_BEGRIFFE)
	_add(EXPANSION, "Expansion",
		"Eine kleine Maschine am Rand der Grube, die eine Regel des Spiels ändert. Höchstens zwei je Lauf: nach Etappe 1 und 2 liegen bis zu drei zur Wahl, eine steckst du ein. Jede hat fünf Steckplätze für Patches. Alle zehn stehen unter Expansions im Index.",
		CAT_BEGRIFFE)
	_add(PATCH, "Patch",
		"Ein Steckteil für eine Expansion, in fünf Seltenheiten; gleiche Patches addieren sich. Patches gibt es im Patch-Feld des Ladens; nach Etappe 3 liegen drei ab Selten zur Wahl, einer steckt gratis. Ist die Expansion voll, wählst du am Feld, welcher Patch weicht.",
		CAT_BEGRIFFE)
	_add(FIRMWARE, "Firmware",
		"Der legendäre Patch einer Expansion: er ändert ihr Verhalten grundlegend und steckt höchstens einmal je Expansion. Nach Etappe 4 liegt Firmware zur Wahl, sonst steht sie selten und teuer im Patch-Feld. Manche Firmware schaltet gewöhnliche Patches derselben Expansion ab.",
		CAT_BEGRIFFE)
	_add(SELTENHEIT, "Seltenheit",
		"Die Güte einer Ware, überall in denselben Farben: gewöhnlich (grau), ungewöhnlich (grün), selten (blau), episch (violett), legendär (gold). Charms, Stempel, Module, Essenzen, Chips und Energie kennen alle fünf; Sonder-Stempel beginnen bei selten. Beim Stempel bestimmt sie Form, Wert und Preis, die Lampe am Riegel zeigt sie.",
		CAT_BEGRIFFE)
	_add(PATCH_FELD, "Patch-Feld",
		"Der Platz neben den Charms im Regal: ein Patch für eine deiner Expansions, je Besuch des Ladens neu. Ohne Expansion bleibt das Feld leer. Firmware liegt nur aus, wenn ihre Expansion noch keine trägt.",
		CAT_BEGRIFFE)
	_add(SCHULDEN, "Schulden",
		"Mit der Expansion Overflow darf dein Geld unter null fallen, bis an den Schuldenrahmen: kaufen geht, solange der Preis darin Platz hat. Zu Beginn jeder Etappe wird ein Teil der Schulden erlassen. Gebühren und Abzüge ziehen nie ins Minus. Schulden stehen rot im Hub und über dem Chip-Tray.",
		CAT_BEGRIFFE)
	_add(ENTLADEN, "Entladen",
		"Die Taste ENTLADEN an der Prägebank gibt es nur mit der Expansion Entlader. Sie schaltet die ganze Prägung um: jeder gesteckte Stempel gibt ALLE Ladungen und prägt Ladungen² mal an zufälliger Stelle auf dem Block der Bank. Jeder Stempel kostet 1 Energie, und eine Prägung ist verbraucht. Essenzen, Erdungsklemme und Sonderstempel entladen nie; stecken sie, ist die Taste gesperrt. Nach dem Prägen steht sie wieder auf aus.",
		CAT_BEGRIFFE)
	_add(ANSAGE, "Ansage",
		"Mit der Expansion Prognose sagst du vor dem ersten Wurf jeder Etappe eine Kombination an: ein Klick auf ihre Zeile, änderbar bis zum ersten Wurf. Die angesagte Kombination trägt einen blauen Rahmen, links daran ein Schild mit ihrem Faktor. Eine Hand dieser Kombination zählt ×4, jede andere halb.",
		CAT_BEGRIFFE)

## Item-Einträge aus den data/-Katalogen. Spiegel-Gravuren (Material/
## Sonderposten) werden ALIAS statt Dublette: ihr Eintrag IST der des Ziels.
static func _build_items() -> void:
	for charm in Charm.all():
		var rarity: String = CHARM_RARITY_NAMES.get(charm.rarity, "?")
		_add("charm:%s" % charm.id, charm.display_name,
			_own_text("charm:%s" % charm.id, charm.description), CAT_CHARMS, rarity, Pack.RARITY_KEYS.find(charm.rarity))
	for essence in Essence.all():
		var meta := Essence.rarity_name(essence.rarity) + (" · Schwarzmarkt" if essence.secret else "")
		_add("essence:%s" % essence.id, essence.display_name, _own_text("essence:%s" % essence.id, essence.description), CAT_ESSENZEN, meta, int(essence.rarity))
	for material in DieMaterial.all():
		var body := ""
		for level in range(1, DieMaterial.MAX_LEVEL + 1):
			body += "%sStufe %d: %s" % ["" if level == 1 else "\n", level, material.description_for(level)]
		_add("material:%s" % material.id, material.display_name, body, CAT_MATERIALIEN, "Material")
	_build_stamps()
	for engraving in Engraving.all():
		var id := "engraving:%s" % engraving.id
		if DieMaterial.is_valid_id(engraving.id):
			_aliases[id] = "material:%s" % engraving.id
		elif engraving.id == Engraving.POINTER:
			_aliases[id] = POINTER
		else:
			_add(id, engraving.display_name, engraving.description, CAT_STEMPEL,
				Engraving.rarity_name(engraving.rarity), int(engraving.rarity))
	for part in ComboPart.all():
		_add("part:%s" % part.id, part.display_name, part_body(part), CAT_MODULE,
			part_meta(part), Pack.RARITY_KEYS.find(part.rarity))
	_build_packs()
	for expansion in Expansion.all() if ExpansionRig.ENABLED else []:
		_add("expansion:%s" % expansion.id, expansion.display_name, expansion_body(expansion.id), CAT_EXPANSIONS, "Expansion")

static func _own_text(key: String, plain: String) -> String:
	return ItemPath.text(key, path_step(key)) if path_step(key) > 0 else plain

## Regel einer Expansion, dazu ihre Patches und Firmware beim Namen.
static func expansion_body(expansion_id: String) -> String:
	var patches: Array[String] = []
	for patch_id in Patch.ids_for(expansion_id):
		if not Patch.is_firmware_id(patch_id):
			patches.append(Patch.name_of(patch_id))
	var firmware: Array[String] = []
	for patch_id in Patch.firmware_for(expansion_id):
		firmware.append(Patch.name_of(patch_id))
	return "%s\nPatches: %s.\nFirmware: %s." % [Expansion.RULES.get(expansion_id, ""),
		", ".join(patches), ", ".join(firmware)]

## Das Kleingedruckte, das die Karte des Moduls verschweigt.
const PART_FINE := {
	ComboPart.STARTER: "Zählt je Würfel, nicht je Auslösung.",
	ComboPart.AFTERBURNER: "Zündet einmal, in der nächsten Hand, deren Licht ihn trifft.",
	ComboPart.COUPLING: "Zwei Kopplungen übereinander zählen wie eine.",
	ComboPart.PARALLEL_CIRCUIT: "Ohne Energie wirkungslos.",
	ComboPart.SHUNT: "Würfel außerhalb der Kombination zählen sonst nicht.",
	ComboPart.SERIES_RESISTOR: "Zahlt bei jeder Auslösung.",
	ComboPart.SOLDER_JOINT: "Zahlt bei jeder Auslösung.",
}

## Wirkung eines Moduls, wie sie wächst, und sein Kleingedrucktes.
static func part_body(part: ComboPart) -> String:
	return "\n".join([part.description, String(PART_FINE.get(part.id, ""))]).strip_edges()

static func part_meta(part: ComboPart) -> String:
	return "%s · %s%s" % [part.rarity_name(), PART_PHASE_NAMES.get(part.phase, part.phase),
		" · Schwarzmarkt" if part.secret else ""]

# --- Stempel und Pakete ------------------------------------------------------

static func _build_stamps() -> void:
	for id: String in NUMBER_STAMPS:
		_add(id, String(NUMBER_STAMPS[id][1]), _number_stamp_body(id), CAT_STEMPEL, "Zahlen-Stempel")
	_add(STAMP_MATERIAL, "Material", _material_stamp_body(), CAT_STEMPEL, "Material-Stempel")
	for key: String in Pack.SPECIAL_ROLL_WEIGHTS:
		var rarity := Pack.special_rarity(key)
		var meta := "%s · Sonder-Stempel" % Pack.rarity_name(rarity)
		if key == Pack.SPECIAL_ENGRAVING:
			_add(STAMP_POINTER, Engraving.pointer_engraving().display_name, _pointer_body(), CAT_STEMPEL, meta, rarity)
		elif Pack.CATALYSTS.has(key):
			_add(STAMP_PREFIX + key, Pack.catalyst_name(key), _catalyst_body(key), CAT_STEMPEL, meta, rarity)
		else:
			_add(STAMP_PREFIX + key, StampNet.operator_name(key), _operator_body(key), CAT_STEMPEL, meta, rarity)
	_add(STAMP_FORMS, "Formen", _forms_body(), CAT_STEMPEL, "Stempel")

static func _number_stamp_body(id: String) -> String:
	var body := String(NUMBER_STAMPS[id][2])
	for rarity in Pack.RARITIES:
		var recipe := BossStamp.number_recipe(String(NUMBER_STAMPS[id][0]), rarity)
		var eyes: Vector2i = recipe["magnitude"]
		body += "\n%s: +%s %s je Zelle, %s." % [_rarity_word(rarity), _span_text(eyes), "Auge" if eyes.y == 1 else "Augen", _cells_text(recipe["size"])]
	return body + "\n%s, je seltener, desto eher mehr." % _charges_text(Pack.NUMBER_CHARGE_WEIGHTS)

static func _material_stamp_body() -> String:
	var names: Array[String] = []
	for material in DieMaterial.all():
		names.append(material.display_name)
	var body := "Belegt jede Seite unter seinen Zellen mit seinem Material. Trägt sie es schon, steigt sie um eine Stufe, wenn der Stempel mindestens ihre Stufe hat; ein fremdes überschreibt er.\nMaterialien: %s." % ", ".join(names)
	for rarity in Pack.RARITIES:
		var spans := {}
		for variant: Array in BossStamp.MATERIAL_RECIPES[rarity]:
			spans[variant[1]] = _hull(spans.get(variant[1], variant[2]), variant[2])
		var variants: Array[String] = []
		for level: int in spans:
			variants.append("Stufe %s auf %s" % ["I".repeat(level), _cells_text(spans[level])])
		body += "\n%s: %s." % [_rarity_word(rarity), " oder ".join(variants)]
	return body + "\n%s, je kleiner die Form, desto eher mehr." % _charges_text(Pack.CHARGE_WEIGHTS.values())

static func _pointer_body() -> String:
	return "Hebt die Nachbarseite in Pfeilrichtung auf die Augen der Seite, auf der er liegt, auch auf dem Würfel daneben.\nNur die Augen, nicht das Material. Hat die Nachbarseite schon gleich viele oder mehr, oder liegt dort keine Seite, verpufft er.\n%s" % _stamp_foot(STAMP_POINTER)

static func _catalyst_body(key: String) -> String:
	var body := "%s.\n%s" % [Pack.catalyst_effect(key), Pack.catalyst_scope(key)]
	if key == Pack.CATALYST_GROUND:
		body += "\nSie belegt den Joker, aber kein Feld auf dem Brett. Mit ihr läßt sich auch ein schon geprägter Block prägen."
	return body

static func _operator_body(key: String) -> String:
	var effect := StampNet.operator_effect(key)
	var note := ""
	match key:
		StampNet.OP_MIRROR:
			note = "Nur die Augen, nicht das Material."
		StampNet.OP_RASTER:
			effect = String(StampNet.OPERATORS[key]["effect"]).replace("jede Seite", "die Seite").replace("der Endziffer %d", "seiner Endziffer")
			note = "Die Endziffer, %d bis %d, steht auf dem Stempel. Liegen zwei Zahlen gleich nah, gilt die höhere." % StampNet.RASTER_DIGITS
		StampNet.OP_PRISM:
			note = "Die Stufe geht mit; wer dasselbe Material höher trägt, behält seine. Auf einer Seite ohne Material verpufft es."
	return "%s.\n%s%s" % [effect, note + "\n" if note != "" else "", _stamp_foot(STAMP_PREFIX + key)]

## „1 Zelle, 1 Ladung.“
static func _stamp_foot(id: String) -> String:
	var pack := stamp_pack(id)
	return "%s, %s." % [_cells_text(Vector2i.ONE * pack.stamp.size()), Pack.charge_text(pack)]

static func _forms_body() -> String:
	var body := "Die Form sagt, welche Seiten ein Stempel zugleich trifft; je seltener er ist, desto größer kann sie sein.\nIhre Zellen hängen immer über Kanten zusammen und passen in %d × %d Felder. Du drehst sie in Viertelschritten, gespiegelt wird nie. Sie darf über mehrere Würfel des Blocks reichen, aber nicht über den Rand des Bretts." % [
		BossStamp.MAX_SPAN, BossStamp.MAX_SPAN]
	for rarity in Pack.RARITIES:
		var numbers := Vector2i(BossStamp.MAX_SPAN * BossStamp.MAX_SPAN, 0)
		for phenotype: String in BossStamp.NUMBER_RECIPES:
			numbers = _hull(numbers, BossStamp.number_recipe(phenotype, rarity)["size"])
		var materials := Vector2i(BossStamp.MAX_SPAN * BossStamp.MAX_SPAN, 0)
		for variant: Array in BossStamp.MATERIAL_RECIPES[rarity]:
			materials = _hull(materials, variant[2])
		body += "\n%s: Zahlen %s, Material %s." % [_rarity_word(rarity), _cells_text(numbers), _cells_text(materials)]
	return body + "\nSonder-Stempel haben eine Zelle, der Zwilling zwei."

static func _build_packs() -> void:
	for sort: String in CardPack.SORTS:
		_add(PACK_PREFIX + sort, CardPack.sort_name(sort), _card_pack_body(sort), CAT_PAKETE, "Paket")
	_add(PACK_MODULE, ModulePack.make(ModulePack.GRADE_COMMON).display_name,
		"Module für die Steckplätze deiner Kombinationen.\n%s Eines ist sicher so selten wie das Paket, keines seltener.\n%s\nÖffnet sofort beim Kauf über der Grube: du steckst das gewählte an eine Kombination, die übrigen verfallen." % [
			_choice_text(), _rarity_span(ModulePack.GRADES)], CAT_PAKETE, "Paket")

static func _card_pack_body(sort: String) -> String:
	var promise := "Alle haben die Seltenheit des Pakets, manchmal ist einer eine Stufe seltener."
	var target := "der gewählte Stempel fliegt"
	if sort == CardPack.SORT_SPECIAL:
		promise = "Einer ist sicher so selten wie das Paket."
	elif sort == CardPack.SORT_SOUL:
		promise = "Eine ist sicher so selten wie das Paket."
		target = "die gewählte Essenz fliegt"
	var body := "%s\n%s %s\n%s\nÖffnet sofort beim Kauf im Hub: %s ins Stempellager, die übrigen verfallen." % [
		CardPack.CONTENT_LINES[sort], _choice_text(), promise, _rarity_span(CardPack.rarities_of(sort)), target]
	if sort == CardPack.SORT_SOUL:
		body += "\nDer Schwarzmarkt führt ein eigenes: nur Essenzen ab selten, auch geheime."
	return body

static func _choice_text() -> String:
	return "%d Optionen, du nimmst %d." % [CardPack.OPTIONS, PackChoice.PICKS]

## „Es gibt es von selten bis legendär.“
static func _rarity_span(rarities: Array) -> String:
	return "Es gibt es von %s bis %s." % [Pack.rarity_name(rarities[0]), Pack.rarity_name(rarities[-1])]

static func _rarity_word(rarity: int) -> String:
	return Pack.rarity_name(rarity).capitalize()

static func _hull(a: Vector2i, b: Vector2i) -> Vector2i:
	return Vector2i(mini(a.x, b.x), maxi(a.y, b.y))

static func _span_text(span: Vector2i) -> String:
	return str(span.x) if span.x == span.y else "%d bis %d" % [span.x, span.y]

static func _cells_text(span: Vector2i) -> String:
	return "%s %s" % [_span_text(span), "Zelle" if span.y == 1 else "Zellen"]

## Von der kleinsten bis zur größten Ladungszahl mit Gewicht in diesen Zeilen.
static func _charges_text(rows: Array) -> String:
	var span := Vector2i(99, 0)
	for row: Array in rows:
		for i in row.size():
			if int(row[i]) > 0:
				span = _hull(span, Vector2i(i + 1, i + 1))
	return "%s Ladungen" % _span_text(span)

## Titel + Zusatzformen -> ids. Bei Namenskollision (etwa eine Regel, die heißt wie ein Charm) gewinnt der zuerst Eingetragene - Konzepte vor Items, Items in
## Katalog-Reihenfolge; der Verlierer bleibt als Eintrag über den Index erreichbar.
static func _build_surfaces() -> void:
	for surface: String in EXTRA_SURFACES:
		if not parked(EXTRA_SURFACES[surface]) and (Prestige.ENABLED or not surface in PATH_SURFACES):
			_surfaces[surface] = EXTRA_SURFACES[surface]
	for category in CATEGORIES:
		for id: String in _entries:
			var e: Dictionary = _entries[id]
			if e["category"] != category or (id.begins_with(STAMP_PREFIX) and not id in LINKED_STAMPS):
				continue
			var title: String = e["title"]
			if not _surfaces.has(title):
				_surfaces[title] = id
			if category == CAT_PAKETE:
				_surfaces[title + "e"] = id
				_surfaces[title + "en"] = id

## EIN Muster für alle Formen: Alternation längste zuerst (der erste Treffer
## gewinnt, also gewinnt der längste), Wortgrenzen als Lookarounds über deutsche
## Buchstaben - der Bindestrich zählt NICHT, damit "Gold-Seite" das Gold trifft.
static func _compile_pattern() -> void:
	var forms: Array = _surfaces.keys()
	forms.sort_custom(func(a: String, b: String) -> bool:
		return a.length() > b.length() if a.length() != b.length() else a < b)
	var escaped: Array[String] = []
	for form: String in forms:
		escaped.append(_regex_escape(form))
	var boundary := "A-Za-z0-9ÄÖÜäöüß"
	_pattern = RegEx.new()
	_pattern.compile("(?<![%s])(?:%s)(?![%s])" % [boundary, "|".join(escaped), boundary])

static func _regex_escape(text: String) -> String:
	var out := ""
	for ch in text:
		var code := ch.unicode_at(0)
		# Alle ASCII-Sonderzeichen panzern; Buchstaben, Ziffern und Unicode nicht.
		if code < 128 and not ((code >= 48 and code <= 57) or (code >= 65 and code <= 90)
				or (code >= 97 and code <= 122) or ch == "_"):
			out += "\\"
		out += ch
	return out
