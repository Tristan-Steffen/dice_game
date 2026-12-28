class_name Lexikon
extends RefCounted
## Das Nachschlagewerk des Tisches: je Begriff ein Eintrag, dazu einer je Charm,
## Essenz, Material, Gravur, Boss-Kondition, Modul und Expansion (aus den data/-Katalogen erzeugt).
## Die Quelltexte in data/ bleiben unmarkiert - linkify() macht bekannte
## Wortformen erst beim Rendern zu BBCode-Verweisen. Wohnt in ui/, nicht data/:
## der Verweis trägt CasinoStyle.LEXIKON_LINK, und ui/ darf aus data/ lesen.

## Kategorien in Index-Reihenfolge.
const CAT_BEGRIFFE := "Begriffe"
const CAT_CHARMS := "Charms"
const CAT_ESSENZEN := "Essenzen"
const CAT_MATERIALIEN := "Materialien"
const CAT_GRAVUREN := "Gravuren"
const CAT_KLAUSELN := "Boss-Konditionen"
const CAT_MODULE := "Module"
const CAT_EXPANSIONS := "Expansions"
const CATEGORIES: Array[String] = [CAT_BEGRIFFE, CAT_CHARMS, CAT_ESSENZEN,
	CAT_MATERIALIEN, CAT_GRAVUREN, CAT_KLAUSELN, CAT_MODULE, CAT_EXPANSIONS]

# --- Konzept-ids (Konvention: Konzepte prefixlos, Items "typ:id") ---
const KRIT := "krit"
const MULT := "mult"
const BASISPUNKTE := "basispunkte"
const ENERGIE := "energie"
const AUSLOESUNG := "ausloesung"
const GRAVUR := "gravur"
const MATERIAL := "material"
const STUFE := "stufe"
const POINTER := "pointer"
const ESSENZ := "essenz"
const CHARM := "charm"
const KOMBINATION := "kombination"
const BALKEN := "balken"
const ABSCHNITT := "abschnitt"
const RUFEN := "boss_rufen"
const BLOCK := "block"
const ABLAGE := "ablage"
const FUMBLE := "fumble"
const BOSS := "boss"
const KONDITION := "kondition"
const NEBENWETTE := "nebenwette"
const LAGER := "lager"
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
const TOPF := "topf"
const GEMS := "gems"
const BEUTE := "beute"
const GEWINN := "gewinn"
const SOFORTGEWINN := "sofortgewinn"
const ENTSCHEIDUNG := "entscheidung"
const EXPANSION := "expansion"
const PATCH := "patch"
const FIRMWARE := "firmware"
const SELTENHEIT := "seltenheit"
const PATCH_FELD := "patch_feld"
const SCHULDEN := "schulden"
const ANSAGE := "ansage"
const ENTLADEN := "entladen"

## Alle Konzept-ids - test_lexikon hält Liste und _build_concepts() im Gleichschritt.
const CONCEPT_IDS: Array[String] = [KRIT, MULT, BASISPUNKTE, ENERGIE, AUSLOESUNG,
	GRAVUR, MATERIAL, STUFE, POINTER, ESSENZ, CHARM, KOMBINATION,
	BALKEN, ABSCHNITT, BLOCK, ABLAGE, RUFEN, FUMBLE, BOSS, KONDITION, NEBENWETTE, LAGER,
	PRESSE, PRAEGENETZ, SERIE, SCHWARZMARKT, LADEN, STECKPLATZ, REIHE, VERSCHMELZEN, RAMPENLICHT,
	KARTE, PAKET, OPTION, ETAPPE, TOPF, GEMS, BEUTE, GEWINN, SOFORTGEWINN, ENTSCHEIDUNG, EXPANSION, PATCH,
	FIRMWARE, SELTENHEIT, PATCH_FELD, SCHULDEN, ANSAGE, ENTLADEN]

## Begriffe geparkter Mechaniken: ohne ihren Schalter fehlen sie samt ihren Verweisen.
const BET_CONCEPTS: Array[String] = [NEBENWETTE]
const EXPANSION_CONCEPTS: Array[String] = [EXPANSION, PATCH, FIRMWARE, PATCH_FELD, SCHULDEN, ANSAGE, ENTLADEN]

## Oberflächenformen -> Eintrags-id, NUR für Formen abseits der Titel (Flexion,
## Verb, Kompositum) - Titel und display_names ergänzt _build() automatisch.
## Der Bindestrich zählt nicht als Wortgrenze, darum brauchen Komposita wie
## "Etappen-Ziel" eigene Zeilen. Jede Ziel-id sichert test_lexikon ab.
const EXTRA_SURFACES := {
	"Krits": KRIT, "kritet": KRIT, "Kritet": KRIT,
	"Basispunkten": BASISPUNKTE,
	"⚡": ENERGIE,
	"Balkens": BALKEN, "Abschnitte": ABSCHNITT, "Abschnitts": ABSCHNITT, "Abschnitten": ABSCHNITT,
	"BOSS RUFEN": RUFEN,
	"Blocks": BLOCK, "Blöcke": BLOCK, "Blöcken": BLOCK, "Einsatz": BLOCK, "Einsätze": BLOCK,
	"Auslösungen": AUSLOESUNG, "auslösen": AUSLOESUNG,
	"Gravuren": GRAVUR,
	"Materialien": MATERIAL,
	"Stufen": STUFE,
	"Essenz": ESSENZ, "Essenzen": ESSENZ,
	"Charms": CHARM,
	"Kombinationen": KOMBINATION,
	"Fumbles": FUMBLE,
	"Konditionen": KONDITION, "Boss-Kondition": KONDITION, "Boss-Konditionen": KONDITION,
	"Etappen": ETAPPE,
	"Boss": BOSS, "Bosse": BOSS, "Bosses": BOSS, "Bosskampf": BOSS,
	"Expansions": EXPANSION, "Patches": PATCH, "Firmwares": FIRMWARE,
	"Seltenheiten": SELTENHEIT, "Schuldenrahmen": SCHULDEN,
	"ansagen": ANSAGE, "Ansagen": ANSAGE, "angesagt": ANSAGE, "angesagte": ANSAGE,
	"Topfs": TOPF, "Gem": GEMS,
	"Gewinntafel": GEWINN, "Topf-Preis": GEWINN, "Topf-Preise": GEWINN,
	"Sofortgewinne": SOFORTGEWINN, "Hand-Preis": SOFORTGEWINN, "Hand-Preise": SOFORTGEWINN,
	"NEHMEN": ENTSCHEIDUNG,
	"Nebenwetten": NEBENWETTE,
	"Pressung": PRESSE, "Prägen": PRESSE, "Prägebank": PRESSE,
	"entladen": ENTLADEN, "ENTLADEN": ENTLADEN, "Entladung": ENTLADEN, "Entladungen": ENTLADEN,
	"entlädt": ENTLADEN, "entladene": ENTLADEN, "entladener": ENTLADEN, "Entladener": ENTLADEN,
	"Stempelformen": PRAEGENETZ,
	"Operatoren": SERIE,
	"Stempel": KARTE, "Pakete": PAKET, "Option": OPTION, "Optionen": OPTION,
	"Theke": LADEN, "Regal": LADEN, "Nachschub": LADEN,
	"Steckplätze": STECKPLATZ, "Modul": STECKPLATZ, "Module": STECKPLATZ,
	"dieser Reihe": REIHE, "Reihe 1": REIHE, "Reihe 2": REIHE, "Reihe 3": REIHE, "Reihe 4": REIHE,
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
	AUSLOESUNG: "Ein Feuern eines gewerteten Würfels: Augen, Material und Charms zählen einmal.",
	GRAVUR: "Eine Aufwertung für Würfel, getragen von einem Stempel.",
	MATERIAL: "Die Belegung einer Würfelseite, etwa Rubin, Gold oder Glas.",
	STUFE: "Wie stark ein Material wirkt: Stufe 1 bis 3.",
	POINTER: "Eine Netz-Zelle, die den Stand ihrer Seite auf die Nachbarseite kopiert.",
	ESSENZ: "Eine Karte für einen ganzen Würfel mit eigener Wirkung.",
	CHARM: "Ein Glücksbringer als Diskette in einem Projektor, höchstens zehn zugleich.",
	KOMBINATION: "Die gewertete Hand eines Wurfs, etwa Paar oder Straße.",
	BALKEN: "Einer von dreien je Etappe: er nimmt ganze Hände auf, zahlt drei Stücke Beute und gehört einem Boss.",
	ABSCHNITT: "Ein Drittel eines Balkens; ist er voll, fällt sein Stück als Beute in den Topf.",
	BLOCK: "Sechs Würfel, die zusammen eine Hand spielen, je Etappe höchstens zweimal.",
	ABLAGE: "Alle Würfel der Blöcke, die in dieser Etappe schon gespielt haben, jeder einmal.",
	RUFEN: "Holt alle wartenden Bosse zugleich an die Grube; danach gibt es kein Zurück.",
	FUMBLE: "Ein Neuwurf ohne Verbesserung: die Hand verfällt, und der Topf verliert Gems und Beute, mit jedem Fumble der Etappe mehr.",
	BOSS: "Der Gegner eines vollen Balkens, mit eigenem Ziel, eigener Kondition und eigenem Lohn.",
	KONDITION: "Die Erschwernis eines Bosses; sie gilt nur für die Hände, die er bekommt.",
	NEBENWETTE: "Ein Einsatz auf eine Bedingung der Etappe.",
	LAGER: "Das Stempellager der Werkstatt, in dem deine Stempel liegen.",
	PRESSE: "Prägt deine Stempel genau auf die Würfel eines Blocks.",
	PRAEGENETZ: "Die Form eines Stempels: was er auf welche Seite prägt.",
	SERIE: "Ein Stempel, der die Seite rechnet statt sie zu belegen: Verdoppler, Spiegel, Raster, Prisma.",
	SCHWARZMARKT: "Unter der Theke: seltene Ware gegen ⚡.",
	LADEN: "Die Theke am Tisch: oben das Regal gegen Geld, darunter der Schwarzmarkt gegen ⚡; offen zwischen den Etappen.",
	STECKPLATZ: "Platz für ein Modul in einer Reihe von Kombinationen.",
	REIHE: "Drei Kombinationen, die sich ihre Steckplätze und Module teilen.",
	VERSCHMELZEN: "Zwei gleiche Module derselben Stufe werden zu einem der nächsten, höchstens Stufe III.",
	KARTE: "Ein Riegel mit Form und Ladungen, den die Prägebank auf die Würfel eines Blocks prägt.",
	PAKET: "Versiegelte Ladenware: geöffnet zeigt es drei Optionen, du nimmst eine.",
	OPTION: "Was ein geöffnetes Paket zeigt: drei, und eine davon nimmst du.",
	ETAPPE: "Balken füllen, mindestens einen ihrer Bosse besiegen, den Topf nehmen.",
	TOPF: "Unter dem Glasboden der Grube: Gems aus den genommenen Händen und Beute aus den Balken, bis ein Boss-Sieg sie auszahlt.",
	GEMS: "Die eine Währung des Topfs: Steine im Wert 1 bis 5000, Farbe gleich Ziffer, Größe gleich Zehnerstufe.",
	BEUTE: "Fertige Stücke im Topf; nach dem Bosskampf gehören sie dir.",
	GEWINN: "Ein Stück einer Seltenheit, das die Gems nach dem Boss-Sieg zum Preis der Gewinntafel kaufen.",
	SOFORTGEWINN: "Eine große Hand wird mit etwas Glück sofort zu einem Stück zum halben Preis und fällt als Beute in den Topf.",
	ENTSCHEIDUNG: "Nach einem Boss-Sieg gehen Beute und Gewinne ohne Wahl an dich, von der höchsten Seltenheit abwärts.",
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

## Rarität der Charms als Spielerwort (Charm.rarity ist ein String).
const CHARM_RARITY_NAMES := {
	Charm.RARITY_COMMON: "gewöhnlich",
	Charm.RARITY_UNCOMMON: "ungewöhnlich",
	Charm.RARITY_RARE: "selten",
	Charm.RARITY_LEGENDARY: "legendär",
}

## Wirk-Phase eines Moduls als Spielerwort.
const PART_PHASE_NAMES := {
	ComboPart.PHASE_COMBO: "Kombination",
	ComboPart.PHASE_DIE: "Würfel",
	ComboPart.PHASE_CRIT: "Krit",
	ComboPart.PHASE_ECONOMY: "Ertrag",
}

static var _entries := {}    # id -> {id, title, body, category}
static var _aliases := {}    # id -> kanonische id (Spiegel-Gravuren)
static var _surfaces := {}   # Oberflächenform -> Eintrags-id
static var _pattern: RegEx = null
static var _link_hex := ""
static var _built_for := -1  # Stellung der Schalter beim letzten Aufbau

# --- Katalog-API -------------------------------------------------------------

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
	return (not SideBet.ENABLED and id in BET_CONCEPTS) or (not ExpansionRig.ENABLED and id in EXPANSION_CONCEPTS)

static func _build() -> void:
	var stand := int(SideBet.ENABLED) + 2 * int(ExpansionRig.ENABLED)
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

static func _add(id: String, title: String, body: String, category: String) -> void:
	if parked(id):
		return
	_entries[id] = {"id": id, "title": title, "body": body, "category": category}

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
		"Die Betriebswährung des Casinos, angezeigt als ⚡ und gelagert in der Akku-Bank. Energie kommt aus Kupfer-Seiten, dem Topf und aus Charms. Ausgegeben wird sie im Schwarzmarkt und in der Werkstatt.",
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
		"Die Essenz eines Würfels: flüssiges Licht, das ihn ganz füllt; ein Stempel ändert nur Seiten. Sie kommt in drei Glasrohren aus Essenz-Paketen oder aus dem Topf und läuft an der Prägebank in EINEN Würfel; eine alte Essenz ersetzt sie. Die Essenz ist der einzige Faktor auf der Würfel-Achse der Auslösungen, und ihr Glühen färbt die Kanten. Geheime Essenzen führt nur der Schwarzmarkt.",
		CAT_BEGRIFFE)
	_add(CHARM, "Charm",
		"Ein Glücksbringer als Diskette in einem Projektor an der Rückwand: drei Projektoren zu Beginn, höchstens zehn; weitere gibt es nur im Schwarzmarkt. Würfelgebundene Charms feuern mit ihrem Würfel, statische nach allen Würfeln in der Reihenfolge der Projektoren - die Reihenfolge ist spielentscheidend. Gekauft im Laden, verkauft über die Auswurf-Taste des Projektors.",
		CAT_BEGRIFFE)
	_add(KOMBINATION, "Kombination",
		"Die gewertete Hand eines Wurfs: Pasch, Straße, Full House und Verwandte. Was physisch liegt, gewinnt - die höchste Kategorie zählt, nie die punktreichste. Je drei Kombinationen bilden eine Reihe und teilen sich deren Module; Punkte und Mult hat jede für sich.",
		CAT_BEGRIFFE)
	_add(BALKEN, "Balken",
		"Drei gleich lange Balken liegen je Etappe über der Grube. Jede genommene Hand geht ganz an EINEN von ihnen, du wählst welchen; was über sein Ende ragt, verfällt. Jeder hat drei Abschnitte mit je einem Stück für den Topf und einen Boss. In Etappe 1 faßt ein Balken %s Punkte, danach wächst er mit jeder Etappe." % PotReadoutView.group_digits(GameRun.BASE_GOAL),
		CAT_BEGRIFFE)
	_add(ABSCHNITT, "Abschnitt",
		"Ein Drittel eines Balkens. Ist er voll, fällt das Stück, das an ihm steht, sofort als Beute in den Topf; je weiter hinten, desto seltener ist es meist. Mit dem dritten wartet der Boss des Balkens. Dein ist die Beute nach dem Bosskampf, bis dahin kann ein Fumble sie nehmen.",
		CAT_BEGRIFFE)
	_add(BLOCK, "Block",
		"%d Würfel des Vorrats, die zusammen in die Grube gehen; %d Blöcke hast du. Vor jeder Hand wählst du einen, auch mehrmals hintereinander denselben. Je Etappe spielt er höchstens %d Hände: die Lampen an seiner Taste zeigen die übrigen Einsätze, und auch ein Fumble kostet einen. Was am Bosskampf noch brennt, ist dein Vorrat gegen die Bosse. Manche Wirkungen zählen nur Hände und Fumbles desselben Blocks." % [
			GameRun.BLOCK_SIZE, GameRun.BLOCK_COUNT, GameRun.USES_PER_BLOCK],
		CAT_BEGRIFFE)
	_add(ABLAGE, "Ablage",
		"Alle Würfel der Blöcke, die in dieser Etappe schon gespielt haben, jeder einmal, mit der Seite, die in seiner letzten Hand oben lag. Spielt ein Block noch einmal, zählen seine Würfel weiter mit. Mit der nächsten Etappe ist die Ablage leer.",
		CAT_BEGRIFFE)
	_add(RUFEN, "Boss rufen",
		"Sobald ein Balken voll ist, darfst du zwischen zwei Händen BOSS RUFEN. Es kommen alle wartenden Bosse zugleich, und danach füllt keine Hand mehr einen Balken. Sind alle drei Balken voll, bleibt nur der Ruf. Ein besiegter Boss genügt zum Sieg; jeder weitere bringt mehr Lohn, aber jede Hand an den Balken fehlt im Kampf.",
		CAT_BEGRIFFE)
	_add(FUMBLE, "Fumble",
		"Ein Neuwurf muß eine höhere Kombination bringen - oder eine Kombination mit mehr Punkten, auch eine tiefere. Sonst verfällt die Hand, und ihr Einsatz ist verbraucht; die Balken behalten ihre Punkte. Im Topf fallen beim ersten Fumble der Etappe 20 % der Gems und 1 Stück Beute durch den Abfluss, beim zweiten 40 % und 2 Stücke, beim fünften alles. Fünf Lampen auf dem Rahmen der Grube zählen mit; nach dem Bosskampf gehen sie aus. Jeder echte Fumble zählt im Lauf mit: Charms wie Zerbrochener Spiegel oder Schwarze Katze lesen ihn.",
		CAT_BEGRIFFE)
	_add(BOSS, "Boss",
		"Jeder Balken gehört einem Boss mit eigener Kondition und eigenem Lohn; ist der Balken voll, wartet er. Gerufen kommen alle wartenden zugleich, jeder mit einem Ziel so groß wie sein Balken (mit Hohe Erwartungen doppelt), und jede Hand geht an einen von ihnen. Der erste besiegte gewinnt die Etappe, jeder weitere bringt nur mehr. Der Kampf endet, wenn keiner mehr steht oder keine Hand übrig ist: jeder besiegte zahlt seinen Lohn, dazu $%d und eine Prägung, du nimmst den Topf, und der Laden öffnet. Ist keiner besiegt, ist der Lauf verloren." % StageRewards.BOSS_MONEY,
		CAT_BEGRIFFE)
	_add(KONDITION, "Kondition",
		"Die Erschwernis eines Bosses, etwa nur eine Hand oder nur gerade Augen. Sie steht unter seinem Balken und gilt nur für die Hände, die ER bekommt: dieselbe Hand ist je Boss verschieden viel wert, und jeder Balken zeigt seinen Wert vorher an.",
		CAT_BEGRIFFE)
	_add(NEBENWETTE, "Nebenwette",
		"Eine Wette auf eine Bedingung der Etappe, ihre Zielwerte skalieren mit den Balken. Der Einsatz kommt aus dem Topf: Gems, ein Stück deiner Beute oder ein Anteil an den Gems jeder Hand; je Besseres dort liegt, desto Besseres bieten die Wetten. Der Gewinn fällt als Beute in den Topf und liegt bis zum Bosskampf im Fumble-Risiko.",
		CAT_BEGRIFFE)
	_add(LAGER, "Stempellager",
		"Das Lager der Werkstatt: eine Speicherbank mit %d Plätzen, jeder Stempel steckt dort als Riegel, nach Sorten sortiert. Ein Tipp steckt ihn in den nächsten freien Leser der Prägebank." % GameRun.STORE_CAPACITY,
		CAT_BEGRIFFE)
	_add(PRESSE, "Presse",
		"Die Prägebank der Werkstatt: du wählst, welcher Block aufliegt - per Klick auf einen Würfel oder ein Nummernschild im Vorrat; sind die Prägungen des Besuchs verbraucht, steht die Wahl. FERTIG fährt von dort an die Grube. Ein Doppelklick auf das Brett holt es nah heran, ein zweiter führt zurück. Bis zu vier Stempel stecken in den Lesern und liegen auf dem Brett, und EIN Anwenden legt sie auf die Würfel dieses Blocks. Jeder Stempel kostet eine Ladung, das Brett zeigt vorher das Ergebnis; eine Essenz gehört dem einen Würfel, auf den sie gelegt wird. Jeder besiegte Boss bringt eine Prägung für den nächsten Besuch, vor der ersten Etappe hast du eine.",
		CAT_BEGRIFFE)
	_add(PRAEGENETZ, "Stempelform",
		"Die Form eines Stempels: zusammenhängende Zellen, alle mit derselben Wirkung - Augen, ein Material samt Stufe, ein Faktor, ein Pfeil oder ein Operator. Er wird bei der Herstellung gewürfelt, steht ab da fest und liegt im Laden offen. Gelegt trifft er die Seiten des Bretts unter seinen Zellen; die Ladungen sagen, wie oft er noch prägt.",
		CAT_BEGRIFFE)
	_add(SERIE, "Operator",
		"Ein Stempel, der eine Seite rechnet statt sie zu belegen. Gelegte Stempel wirken in Planfolge nacheinander. Der Verdoppler verdoppelt die ganze Seite samt den Augen des Würfels (10, +2, ×2 = 24), der Vervierfacher nimmt sie ×4, der Zwilling verdoppelt zwei benachbarte Seiten; der Spiegel kopiert sie auf die Gegenseite - die Reihenfolge ist darum die Entscheidung. Das Raster rundet jede Seite auf die nächste Zahl mit seiner Endziffer, und das Prisma breitet das Material seiner Seite auf alle vier Nachbarseiten aus.",
		CAT_BEGRIFFE)
	_add(SCHWARZMARKT, "Schwarzmarkt",
		"Unter der Theke, wie der Laden nur zwischen zwei Etappen offen. Zwei Schubfächer, nach dem ersten Boss ein drittes, das mit einem Projektor öffnet; bezahlt in Energie statt Geld: seltene und legendäre Charms, Projektoren, Powerbanks, Essenz-Pakete und Sonderbestand. Jedes Fach würfelt für 1 Energie neu, auch ein verkauftes; verkaufte Fächer füllt der Händler nach jedem Bosskampf gratis auf. Geheime Essenzen gibt es nur hier.",
		CAT_BEGRIFFE)
	_add(LADEN, "Laden",
		"Die Theke steht fest am Tisch. Oben das Regal gegen Geld: vier Charms und vier Pakete auf festen Bahnen - Zahlen, Material oder Sonder, Essenzen, Module. Vor der ersten Etappe und nach jedem Bosskampf öffnen die Rolltore; während der Etappe ist alles zu. Jede gewonnene Etappe macht das Regal besser. Nachschub füllt es neu: der erste je Besuch ist frei, dann ab $4, jedes Mal $1 mehr. Ein Rechtsklick sperrt eine Ware: sie bleibt liegen, bis du sie kaufst; das Schloß sperrt alles. Sind alle Projektoren belegt, tauschst du einen Charm: sein Verkaufswert geht vom Preis ab. Den Laden verläßt du nur über Fertig: die Kamera fährt an die Werkstatt, danach beginnt die Etappe. Darunter liegt der Schwarzmarkt.",
		CAT_BEGRIFFE)
	_add(STECKPLATZ, "Steckplatz",
		"Platz für ein Modul: Punkte, Mult, zusätzliche Auslösungen und mehr. Vierzehn Steckplätze verteilen sich auf vier Reihen, je seltener die Reihe, desto mehr. Flache Module gibt es im Laden, vervielfachende nur im Schwarzmarkt. Ein freier Platz nimmt immer; belegte nehmen nur im Laden und vor dem ersten Wurf der Etappe, dann tauscht, ersetzt oder verschmilzt das neue Modul. Umgesteckt wird in derselben Zeit.",
		CAT_BEGRIFFE)
	_add(REIHE, "Kombinations-Reihe",
		"Die zwölf Kombinationen stehen in vier Reihen zu dreien, die seltensten oben: Reihe 4 hat fünf Steckplätze, Reihe 3 vier, Reihe 2 drei und Reihe 1 zwei. Jedes Modul einer Reihe wirkt bei jeder ihrer drei Kombinationen. Drosselt der Boss eine Kombination, wirken die Module bei den anderen beiden weiter.",
		CAT_BEGRIFFE)
	_add(VERSCHMELZEN, "Verschmelzen",
		"Zwei gleiche Module derselben Stufe werden zu einem der nächsten: leg eines auf seinen Zwilling, er leuchtet grün. Das Ergebnis liegt am Ziel, auch zwischen Reihen. Die Form auf dem Modul nennt die Stufe: Quadrat I, Achteck II, Kreis III. Höher geht es nicht, Stufe III braucht also vier Module. Zählwerke addieren ihre Stände. Gekauft und gewonnen wird nur Stufe I; Module des Schwarzmarkts haben keine Stufen. Verschmolzen wird im Laden und vor dem ersten Wurf der Etappe.",
		CAT_BEGRIFFE)
	_add(KARTE, "Stempel",
		"Ein Riegel mit Form, Wirkung und ein bis drei Ladungen: er steckt im Stempellager, bis die Prägebank ihn auf die Würfel eines Blocks prägt; leer brennt er aus. Sorten: Zahlen, Material und Sonder; jeder trägt eine Seltenheit von gewöhnlich bis legendär. Zahlen-Stempel gibt es normal, breit (mehr Zellen, weniger Augen) und hoch (wenige Zellen, viele Augen); je seltener, desto mehr Augen, Zellen und Ladungen. Faktoren (×2, ×4) liegen im Sonderbestand. Der Laden verkauft sie in Paketen und auf dem Sonderposten-Platz einzeln; Schwarzmarkt, Topf und Charms liefern auch einzelne.",
		CAT_BEGRIFFE)
	_add(PAKET, "Paket",
		"Versiegelte Ware des Ladens: von außen sieht man Sorte und Seltenheit, nie den Inhalt. Seine Form nennt die Sorte (Zahlen, Material, Sonder, Essenzen, Module), Metall und Licht nennen die Seltenheit. Gekauft öffnet es sich und zeigt immer drei Optionen, eine davon nimmst du. Zahlen- und Material-Pakete zeigen drei Stempel ihrer Seltenheit, manchmal ist einer eine Stufe seltener; Zahlen immer je einen normalen, breiten und hohen, Material drei verschiedene Materialien. Bei Sonder, Essenzen und Modulen ist eine Option sicher so selten wie das Paket. Der gewählte Stempel fliegt ins Stempellager; Ungewähltes verfällt.",
		CAT_BEGRIFFE)
	_add(OPTION, "Option",
		"Was ein geöffnetes Paket zeigt: immer drei, und eine davon nimmst du. Neu mischen würfelt die Optionen eines Stempel-Pakets einmal neu (1 Energie).",
		CAT_BEGRIFFE)
	_add(RAMPENLICHT, "Rampenlicht",
		"Je Etappe pulst eine Kombination golden. Wertest du sie, wächst sie dauerhaft um +%d Mult und +%d Basispunkte - einmal je Etappe. Das Rampenlicht kommt vom gleichnamigen Charm." % [
			GameRun.SPOTLIGHT_MULT, GameRun.SPOTLIGHT_POINTS],
		CAT_BEGRIFFE)
	_add(ETAPPE, "Etappe",
		"%d Blöcke, jeder höchstens %s: %d Hände für drei Balken und ihre Bosse. Danach Topf, Laden und Werkstatt. %d Etappen sind ein Lauf, danach geht es auf Wunsch endlos weiter: jede Etappe dort legt %d Prozentpunkte mehr auf das Wachstum. Der Lauf endet, wenn keine Hand mehr da ist und kein Boss besiegt wurde." % [
			GameRun.BLOCK_COUNT, StageText.times(GameRun.USES_PER_BLOCK), StageText.stage_hands(), GameRun.STAGE_COUNT, roundi(GameRun.ENDLESS_GROWTH_STEP * 100.0)],
		CAT_BEGRIFFE)
	_add(TOPF, "Topf",
		"Der Schatz unter dem Glasboden der Grube: Gems, gemischt in EINER Schale. Jede genommene Hand zahlt hinein, mehr für mehr Punkte, aber gedämpft: 100 × log10(1 + 4 × Punkte / Abschnitt), mal einem kleinen Zufall. Ein Viertel eines Abschnitts bringt 30, ein ganzer 70, das Zehnfache gut 160. Im Bosskampf zahlt jede Hand doppelt. Eine große Hand kann statt Gems einen Sofortgewinn bringen; er liegt als Beute neben den Gems. Sein Wert ist die Summe der Gems; genommen wird er nur nach dem Bosskampf, dann kaufen die Gems Gewinne, und was übrig bleibt, verfällt. Die Leiste auf dem Rahmen der Grube nennt den Wert, die Gewinntafel rechts daneben, was er heute kauft. Ein Fumble läßt Gems und Beute durch den Abfluss fallen, jeder weitere in der Etappe mehr.",
		CAT_BEGRIFFE)
	_add(GEMS, "Gems",
		"Die eine Währung des Topfs, gestückelt 2-5-10: klein weiß 1, saphirblau 2, golden 5, pink 10; mittel 20, 50, 100; groß 200, 500, 1000 in denselben Farben. Ein prismatischer 5000er entsteht nur, wenn mehr als %s Gems liegen: dann verschmelzen die kleinsten wertgleich zu größeren. Fast alle Gems sind klein, jedes ist ein Brillant, eine Quarzspitze oder ein Rosenschliff. Ihre Summe ist der Wert des Topfs; was beim Nehmen übrig bleibt, verfällt." % [
			PotReadoutView.group_digits(Pot.GEM_CAP)],
		CAT_BEGRIFFE)
	_add(BEUTE, "Beute",
		"Fertige Stücke im Topf: volle Abschnitte der Balken und Sofortgewinne legen sie während der Etappe in den Kanal ringsum; in der Mitte häufen sich die Gems. Ein Fumble zerstört zufällige Stücke: das erste Mal 1, dann 2 und so fort. Ein verziehener Fumble nimmt nichts, ein verlorener Bosskampf alles. Nach dem Sieg gehört die ganze Beute dir.",
		CAT_BEGRIFFE)
	_add(GEWINN, "Gewinn (Topf)",
		"Was der Topf nach einem Boss-Sieg auszahlt: Stücke nach Seltenheit, jede Stufe zu ihrem Topf-Preis in Gems: %s. Der Wert wird von oben nach unten ausgegeben, so viele Stücke der höchsten Stufe wie möglich, vom Rest die nächste; was unter dem kleinsten Preis bleibt, verfällt. Die Art jedes Stücks würfelt der Tisch: Zahlen-, Sonder- oder Material-Stempel, ein Modul, Geld in Chips, Energie (nur wenn sie in den Speicher passt), eine Essenz, episch auch eine Powerbank, legendär auch ein Charm; Essenzen sind in jeder Stufe am seltensten. Gewählt wird nichts. Die Gewinntafel rechts der Grube nennt je Seltenheit den Preis, die Leitung darunter füllt sich bis dorthin, und im Ring steht, wie viele Stücke der Topf heute kaufen würde." % prize_ladder(false),
		CAT_BEGRIFFE)
	_add(SOFORTGEWINN, "Sofortgewinn",
		"Erreicht der Gem-Wert EINER genommenen Hand einen Hand-Preis, die Hälfte des Topf-Preises (%s), wird er mit %d %% Chance sofort zu einem Stück der höchsten Stufe, die er bezahlt. Es fällt fertig aus dem Einlauf als Beute in den Topf, der Rest der Hand fällt als Gems. Jede passende Hand würfelt für sich, ohne Grenze. Billiger als nach dem Boss, aber die Beute liegt bis dahin im Fumble-Risiko." % [
			prize_ladder(true), roundi(PotPrize.MINT_CHANCE * 100.0)],
		CAT_BEGRIFFE)
	_add(ENTSCHEIDUNG, "Topf nehmen",
		"Nach dem gewonnenen Bosskampf nimmst du den Topf, ohne Wahl. Zuerst steigt die Beute durchs Glas. Dann verschmelzen die Gems zu einem Licht, das seine Gewinne von der höchsten Seltenheit abwärts einzeln auswirft, zum Preis der Gewinntafel; was übrig bleibt, verfällt. Stempel und Essenzen fliegen ins Lager, Charms in einen freien Projektor, Module bleiben zum Stecken in der Grube, Chips werden Geld, Energie lädt den Speicher, eine Powerbank erweitert ihn; was keinen Platz mehr findet, zahlt seinen Ladenpreis als Geld. Wer keinen Boss besiegt, verliert ihn samt Beute mit dem Lauf.",
		CAT_BEGRIFFE)
	_add(EXPANSION, "Expansion",
		"Eine kleine Maschine am Rand der Grube, die eine Regel des Spiels ändert. Höchstens zwei je Lauf: nach Boss 1 und 2 liegen bis zu drei zur Wahl, eine steckst du ein. Jede hat fünf Steckplätze für Patches. Alle zehn stehen unter Expansions im Index.",
		CAT_BEGRIFFE)
	_add(PATCH, "Patch",
		"Ein Steckteil für eine Expansion, in fünf Seltenheiten; gleiche Patches addieren sich. Patches gibt es im Patch-Feld des Ladens; nach Boss 3 liegen drei ab Selten zur Wahl, einer steckt gratis. Ist die Expansion voll, wählst du am Feld, welcher Patch weicht.",
		CAT_BEGRIFFE)
	_add(FIRMWARE, "Firmware",
		"Der legendäre Patch einer Expansion: er ändert ihr Verhalten grundlegend und steckt höchstens einmal je Expansion. Nach Boss 4 liegt Firmware zur Wahl, sonst steht sie selten und teuer im Patch-Feld. Manche Firmware schaltet gewöhnliche Patches derselben Expansion ab.",
		CAT_BEGRIFFE)
	_add(SELTENHEIT, "Seltenheit",
		"Die Güte einer Ware, überall in denselben Farben: gewöhnlich (grau), ungewöhnlich (grün), selten (blau), episch (violett), legendär (gold). Stempel, Module und Essenzen kennen vier davon, ungewöhnlich gibt es dort nicht. Beim Stempel bestimmt sie Form, Wert und Preis, die Lampe am Riegel zeigt sie.",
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
	for charm in GameRun.unparked(Charm.all()):
		var rarity: String = CHARM_RARITY_NAMES.get(charm.rarity, "?")
		_add("charm:%s" % charm.id, charm.display_name,
			"%s\nSeltenheit: %s" % [charm.description, rarity], CAT_CHARMS)
	for essence in Essence.all():
		var body := "%s\nSeltenheit: %s" % [essence.description, Essence.rarity_name(essence.rarity)]
		if essence.secret:
			body += "\nSchwarzmarktware."
		_add("essence:%s" % essence.id, essence.display_name, body, CAT_ESSENZEN)
	for material in DieMaterial.all():
		var body := ""
		for level in range(1, DieMaterial.MAX_LEVEL + 1):
			body += "%sStufe %d: %s" % ["" if level == 1 else "\n", level, material.description_for(level)]
		_add("material:%s" % material.id, material.display_name, body, CAT_MATERIALIEN)
	for engraving in Engraving.all():
		var id := "engraving:%s" % engraving.id
		if DieMaterial.is_valid_id(engraving.id):
			_aliases[id] = "material:%s" % engraving.id
		elif engraving.id == Engraving.POINTER:
			_aliases[id] = POINTER
		else:
			_add(id, engraving.display_name,
				"%s\nZahl-Gravur, %s." % [engraving.description,
					Engraving.rarity_name(engraving.rarity)], CAT_GRAVUREN)
	for clause in DealClause.all():
		_add("clause:%s" % clause.id, clause.display_name,
			"%s\nBoss-Kondition." % DealClause.text_for(clause.id, 1), CAT_KLAUSELN)
	for part in ComboPart.all():
		_add("part:%s" % part.id, part.display_name, part_body(part), CAT_MODULE)
	for expansion in Expansion.all() if ExpansionRig.ENABLED else []:
		_add("expansion:%s" % expansion.id, expansion.display_name, expansion_body(expansion.id), CAT_EXPANSIONS)

## Die Preisleiter als Text, oben zuerst: Topf-Preis oder Hand-Preis.
static func prize_ladder(hand: bool) -> String:
	var parts: Array[String] = []
	for tier in PotPrize.TIERS:
		var price := PotPrize.hand_price(tier) if hand else PotPrize.price(tier)
		parts.append("%s %s" % [Pack.rarity_name(tier), PotReadoutView.group_digits(price)])
	return ", ".join(parts)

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

## Wirkung je Stufe, Phase, Seltenheit und Bezugsquelle eines Moduls.
static func part_body(part: ComboPart) -> String:
	var effect := part.description
	if part.has_levels():
		effect += "\nStufe II: %s\nStufe III: %s" % [part.text_at(2), part.text_at(3)]
	var where := "Schwarzmarkt (⚡)" if part.secret else "Laden"
	return "%s\nPhase: %s · Seltenheit: %s\nErhältlich: %s." % [effect,
		PART_PHASE_NAMES.get(part.phase, part.phase), part.rarity_name(), where]

## Titel + Zusatzformen -> ids. Bei Namenskollision (z. B. Rampenlicht als Charm
## UND Klausel) gewinnt der zuerst Eingetragene - Konzepte vor Items, Items in
## Katalog-Reihenfolge; der Verlierer bleibt als Eintrag über den Index erreichbar.
static func _build_surfaces() -> void:
	for surface: String in EXTRA_SURFACES:
		if not parked(EXTRA_SURFACES[surface]):
			_surfaces[surface] = EXTRA_SURFACES[surface]
	for category in CATEGORIES:
		for id: String in _entries:
			var e: Dictionary = _entries[id]
			if e["category"] != category:
				continue
			var title: String = e["title"]
			if not _surfaces.has(title):
				_surfaces[title] = id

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
