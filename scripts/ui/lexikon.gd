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
const QUOTA := "quota"
const UEBERLADUNG := "ueberladung"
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
const AUFSCHUB := "aufschub"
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
	QUOTA, UEBERLADUNG, FUMBLE, BOSS, KONDITION, NEBENWETTE, LAGER,
	PRESSE, PRAEGENETZ, SERIE, SCHWARZMARKT, LADEN, STECKPLATZ, REIHE, VERSCHMELZEN, RAMPENLICHT,
	KARTE, PAKET, OPTION, ETAPPE, TOPF, AUFSCHUB, GEMS, BEUTE, GEWINN, SOFORTGEWINN, ENTSCHEIDUNG, EXPANSION, PATCH,
	FIRMWARE, SELTENHEIT, PATCH_FELD, SCHULDEN, ANSAGE, ENTLADEN]

## Oberflächenformen -> Eintrags-id, NUR für Formen abseits der Titel (Flexion,
## Verb, Kompositum) - Titel und display_names ergänzt _build() automatisch.
## Der Bindestrich zählt nicht als Wortgrenze, darum brauchen Komposita wie
## "Überladungs-Stufe" eigene Zeilen. Jede Ziel-id sichert test_lexikon ab.
const EXTRA_SURFACES := {
	"Krits": KRIT, "kritet": KRIT, "Kritet": KRIT,
	"Basispunkten": BASISPUNKTE,
	"⚡": ENERGIE,
	"Blinds": QUOTA,
	"Auslösungen": AUSLOESUNG, "auslösen": AUSLOESUNG,
	"Gravuren": GRAVUR,
	"Materialien": MATERIAL,
	"Stufen": STUFE,
	"Essenz": ESSENZ, "Essenzen": ESSENZ,
	"Charms": CHARM,
	"Kombinationen": KOMBINATION,
	"Überladungs-Stufe": UEBERLADUNG, "Überladungs-Stufen": UEBERLADUNG,
	"Fumbles": FUMBLE,
	"Konditionen": KONDITION, "Boss-Kondition": KONDITION, "Boss-Konditionen": KONDITION,
	"Etappen": ETAPPE, "Überladungen": UEBERLADUNG,
	"Boss": BOSS, "Bosse": BOSS, "Bosses": BOSS, "Aufschub": BOSS, "Aufschieben": BOSS,
	"Annehmen": BOSS,
	"Expansions": EXPANSION, "Patches": PATCH, "Firmwares": FIRMWARE,
	"Seltenheiten": SELTENHEIT, "Schuldenrahmen": SCHULDEN,
	"ansagen": ANSAGE, "Ansagen": ANSAGE, "angesagt": ANSAGE, "angesagte": ANSAGE,
	"Topfs": TOPF, "Gem": GEMS, "Vorschuß": AUFSCHUB, "Hebel": AUFSCHUB, "HEBEL": AUFSCHUB,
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
	QUOTA: "Die Punktzahl, die eine Runde besteht.",
	UEBERLADUNG: "Jeder volle Balken über dem Blind zahlt am Rundenende Geld und Energie.",
	FUMBLE: "Ein Neuwurf ohne Verbesserung: die Hand verfällt, die Rundenpunkte halbieren sich, und der Topf verliert Gems und Beute, mit jedem Fumble mehr.",
	BOSS: "Nach jeder Etappe bietet sich der Boss an: annehmen oder mit Vorschuß oder Hebel aufschieben.",
	KONDITION: "Die Erschwernis einer Boss-Runde, neu gewürfelt bei jedem Angebot.",
	NEBENWETTE: "Ein Einsatz auf eine Bedingung dieser Runde.",
	LAGER: "Das Stempellager der Werkstatt, in dem deine Stempel liegen.",
	PRESSE: "Prägt deine Stempel genau auf die Würfel eines Blocks.",
	PRAEGENETZ: "Die Form eines Stempels: was er auf welche Seite prägt.",
	SERIE: "Ein Stempel, der die Seite rechnet statt sie zu belegen: Verdoppler, Spiegel, Raster, Prisma.",
	SCHWARZMARKT: "Unter der Theke: seltene Ware gegen ⚡.",
	LADEN: "Die Theke am Tisch: oben Regal und Patch-Feld gegen Geld, darunter der Schwarzmarkt gegen ⚡.",
	STECKPLATZ: "Platz für ein Modul in einer Reihe von Kombinationen.",
	REIHE: "Drei Kombinationen, die sich ihre Steckplätze und Module teilen.",
	VERSCHMELZEN: "Zwei gleiche Module derselben Stufe werden zu einem der nächsten, höchstens Stufe III.",
	KARTE: "Ein Riegel mit Form und Ladungen, den die Prägebank auf die Würfel eines Blocks prägt.",
	PAKET: "Versiegelte Ladenware: geöffnet zeigt es drei Optionen, du nimmst eine.",
	OPTION: "Was ein geöffnetes Paket zeigt: drei, und eine davon nimmst du.",
	ETAPPE: "Die Runden bis zum nächsten Boss-Angebot.",
	TOPF: "Unter dem Glasboden der Grube: Gems und Beute aus den genommenen Händen, bis ein Boss-Sieg sie auszahlt.",
	AUFSCHUB: "Wer den Boss aufschiebt, wählt: Vorschuß (Gems sofort in den Topf) oder Hebel (jede Hand dieser Runde zahlt ein Vielfaches).",
	GEMS: "Die eine Währung des Topfs: Steine im Wert 1 bis 5000, Farbe gleich Ziffer, Größe gleich Zehnerstufe.",
	BEUTE: "Fertige Stücke im Topf, schon in der Runde gewonnen; nach dem Boss-Sieg gehören sie dir.",
	GEWINN: "Ein Stück einer Seltenheit, das die Gems nach dem Boss-Sieg zum Preis der Gewinntafel kaufen.",
	SOFORTGEWINN: "Eine große Hand wird mit etwas Glück sofort zu einem Stück zum halben Preis und fällt als Beute in den Topf.",
	ENTSCHEIDUNG: "Nach einem Boss-Sieg gehen Beute und Gewinne ohne Wahl an dich, von der höchsten Seltenheit abwärts.",
	EXPANSION: "Eine Maschine am Rand der Grube, die eine Regel des Spiels ändert.",
	PATCH: "Ein Steckteil für eine Expansion, nur im Patch-Feld des Ladens.",
	FIRMWARE: "Der legendäre Patch, der das Verhalten seiner Expansion grundlegend ändert.",
	SELTENHEIT: "Die Stufe eines Patches, von Normal bis Legendär: sie setzt seine Zahl und seinen Preis.",
	PATCH_FELD: "Drei Patches im Laden neben den Charms; einer je Besuch.",
	SCHULDEN: "Mit Overflow darf das Konto unter null fallen, bis an den Schuldenrahmen.",
	ANSAGE: "Mit Prognose sagst du vor dem ersten Wurf eine Kombination an.",
	ENTLADEN: "Mit dem Entlader prägt jeder Stempel alle Ladungen auf einmal, an zufälliger Stelle.",
	RAMPENLICHT: "Je Runde pulst eine Kombination golden; gewertet wächst sie dauerhaft um +1 Mult und +5 Basispunkte.",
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
	ComboPart.PHASE_LINK: "Verbindung",
}

static var _entries := {}    # id -> {id, title, body, category}
static var _aliases := {}    # id -> kanonische id (Spiegel-Gravuren)
static var _surfaces := {}   # Oberflächenform -> Eintrags-id
static var _pattern: RegEx = null
static var _link_hex := ""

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

static func _build() -> void:
	if not _entries.is_empty():
		return
	_link_hex = CasinoStyle.LEXIKON_LINK.to_html(false)
	_build_concepts()
	_build_items()
	_build_surfaces()
	_compile_pattern()

static func _add(id: String, title: String, body: String, category: String) -> void:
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
		"Die Betriebswährung des Casinos, angezeigt als ⚡ und gelagert in der Akku-Bank. Energie kommt aus geschafften Runden, aus Nebenwetten, Kupfer-Seiten und aus Charms. Ausgegeben wird sie im Schwarzmarkt und in der Werkstatt.",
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
		"Die Essenz eines Würfels: flüssiges Licht, das ihn ganz füllt; ein Stempel ändert nur Seiten. Sie kommt in drei Glasrohren aus Essenz-Paketen, Wetten oder dem Topf und läuft an der Prägebank in EINEN Würfel; eine alte Essenz ersetzt sie. Die Essenz ist der einzige Faktor auf der Würfel-Achse der Auslösungen, und ihr Glühen färbt die Kanten. Geheime Essenzen führt nur der Schwarzmarkt.",
		CAT_BEGRIFFE)
	_add(CHARM, "Charm",
		"Ein Glücksbringer als Diskette in einem Projektor an der Rückwand: drei Projektoren zu Beginn, höchstens zehn; weitere gibt es nur im Schwarzmarkt. Würfelgebundene Charms feuern mit ihrem Würfel, statische nach allen Würfeln in der Reihenfolge der Projektoren - die Reihenfolge ist spielentscheidend. Gekauft im Laden, verkauft über die Auswurf-Taste des Projektors.",
		CAT_BEGRIFFE)
	_add(KOMBINATION, "Kombination",
		"Die gewertete Hand eines Wurfs: Pasch, Straße, Full House und Verwandte. Was physisch liegt, gewinnt - die höchste Kategorie zählt, nie die punktreichste. Je drei Kombinationen bilden eine Reihe und teilen sich deren Module; Punkte und Mult hat jede für sich.",
		CAT_BEGRIFFE)
	_add(QUOTA, "Blind",
		"Die Punktzahl, die eine Runde besteht. Er startet bei %d und wächst mit jeder Runde, in der ersten Runde einer Etappe um %d %%, dann um je %d Prozentpunkte mehr; nach einem Boss beginnt das Wachstum wieder unten. Gezeigt wird er abgerundet auf volle %d. Ein verfehlter Blind beendet den Lauf. Der Blind selbst ist die erste Überladung. Nach dem Sieg geht es auf Wunsch endlos weiter: jede Etappe dort legt %d Prozentpunkte mehr auf jedes Wachstum." % [
			GameRun.BASE_GOAL, roundi(GameRun.BLIND_GROWTH_BASE * 100.0), roundi(GameRun.BLIND_GROWTH_STEP * 100.0),
			GameRun.BLIND_ROUNDING, roundi(GameRun.ENDLESS_GROWTH_STEP * 100.0)],
		CAT_BEGRIFFE)
	_add(UEBERLADUNG, "Überladung",
		"Die Balken einer Runde, nach oben offen: der erste ist der Blind, der zweite die Hälfte des Blinds, danach verdoppelt sich jeder. Eine geschaffte Runde zahlt $10 und $5 je Balken über dem Blind, dazu 1 Energie und 1 je Balken darüber; in der Boss-Runde zählt jeder dieser Balken fürs Geld doppelt. In den Topf zahlen nicht die Balken, sondern die Hände. Die Runde endet erst, wenn alle Blöcke gespielt sind.",
		CAT_BEGRIFFE)
	_add(FUMBLE, "Fumble",
		"Ein Neuwurf muß eine höhere Kombination bringen - oder eine Kombination mit mehr Punkten, auch eine tiefere. Sonst verfällt die Hand, dazu die Hälfte der Punkte der Runde - nie unter den letzten vollen Balken. Im Topf fallen beim ersten Fumble 20 % der Gems und 1 Stück Beute durch den Abfluss, beim zweiten 40 % und 2 Stücke, beim fünften alles. Fünf Lampen auf dem Rahmen der Grube zählen mit; nach jedem Boss-Sieg gehen sie aus. Ein Hebel gilt weiter, die Runde bringt nur weniger. Jeder echte Fumble zählt im Lauf mit: Charms wie Pechvogel oder Fumble-Rente lesen ihn. Rollback, Backup und Undo mildern ihn.",
		CAT_BEGRIFFE)
	_add(BOSS, "Boss-Runde",
		"Nach jeder Etappe bietet sich der Boss als Karte in der Grube an. ANNEHMEN: die Boss-Runde beginnt, ihr Ziel sind 250 % des laufenden Blinds (mit Hohe Erwartungen 500 %), dazu genau eine Boss-Kondition. AUFSCHIEBEN: eine weitere normale Runde, der Blind wächst wie gewohnt, und du wählst dazu Vorschuß oder Hebel; danach liegt ein neues Angebot mit neuer Kondition. Der Sieg zahlt in den Topf, und du nimmst ihn: Beute und Gewinne; dazu nach Boss 1 und 2 eine Expansion, nach Boss 3 einen seltenen Patch, nach Boss 4 eine Firmware; Boss 5 ist das Finale des Laufs.",
		CAT_BEGRIFFE)
	_add(KONDITION, "Kondition",
		"Die Erschwernis einer Boss-Runde, etwa nur eine Hand oder nur gerade Augen. Sie steht auf der Karte des Bosses in der Grube, wird bei jedem Angebot neu gewürfelt und ist nie zweimal hintereinander dieselbe.",
		CAT_BEGRIFFE)
	_add(NEBENWETTE, "Nebenwette",
		"Eine Wette neben dem Rundenziel: ein Einsatz auf eine Bedingung dieser Runde, ihre Zielwerte skalieren mit dem Blind. Der Einsatz kommt aus dem Topf: Gems, ein Stück deiner Beute oder ein Anteil an den Gems jeder Hand; je Besseres dort liegt, desto Besseres bieten die Wetten. Der Gewinn fällt nach der Runde als Beute in den Topf und liegt bis zum Boss im Fumble-Risiko. In der ersten Runde nach einem Boss ist der Topf leer, dann gibt es keine Wetten.",
		CAT_BEGRIFFE)
	_add(LAGER, "Stempellager",
		"Das Lager der Werkstatt: eine Speicherbank mit %d Plätzen, jeder Stempel steckt dort als Riegel, nach Sorten sortiert. Ein Tipp steckt ihn in den nächsten freien Leser der Prägebank." % GameRun.STORE_CAPACITY,
		CAT_BEGRIFFE)
	_add(PRESSE, "Presse",
		"Die Prägebank der Werkstatt: du wählst, welcher Block aufliegt - per Klick auf einen Würfel oder ein Nummernschild im Vorrat; nach der Prägung der Runde steht die Wahl, und sie bleibt über die Runden. FERTIG fährt von dort an die Grube. Ein Doppelklick auf das Brett holt es nah heran, ein zweiter führt zurück. Bis zu vier Stempel stecken in den Lesern und liegen auf dem Brett, und EIN Anwenden je Runde legt sie auf die Würfel dieses Blocks. Jeder kostet eine Ladung und zeigt vorher das Ergebnis; eine Essenz gehört dem einen Würfel, auf den sie gelegt wird. Mit der Expansion Entlader steht daneben die Taste ENTLADEN.",
		CAT_BEGRIFFE)
	_add(PRAEGENETZ, "Stempelform",
		"Die Form eines Stempels: zusammenhängende Zellen, alle mit derselben Wirkung - Augen, ein Material samt Stufe, ein Faktor, ein Pfeil oder ein Operator. Er wird bei der Herstellung gewürfelt, steht ab da fest und liegt im Laden offen. Gelegt trifft er die Seiten des Bretts unter seinen Zellen; die Ladungen sagen, wie oft er noch prägt.",
		CAT_BEGRIFFE)
	_add(SERIE, "Operator",
		"Ein Stempel, der eine Seite rechnet statt sie zu belegen. Gelegte Stempel wirken in Planfolge nacheinander. Der Verdoppler verdoppelt die ganze Seite samt den Augen des Würfels (10, +2, ×2 = 24), der Vervierfacher nimmt sie ×4, der Zwilling verdoppelt zwei benachbarte Seiten; der Spiegel kopiert sie auf die Gegenseite - die Reihenfolge ist darum die Entscheidung. Das Raster rundet jede Seite auf die nächste Zahl mit seiner Endziffer, und das Prisma breitet das Material seiner Seite auf alle vier Nachbarseiten aus.",
		CAT_BEGRIFFE)
	_add(SCHWARZMARKT, "Schwarzmarkt",
		"Unter der Theke, offen ab dem ersten Kassieren und danach auch während der Runde. Zwei Schubfächer, nach dem ersten Boss ein drittes, das mit einem Projektor öffnet; bezahlt in Energie statt Geld: seltene und legendäre Charms, Projektoren, Powerbanks, Essenz-Pakete und Sonderbestand. Jedes Fach würfelt für 1 Energie neu, auch ein verkauftes; verkaufte Fächer füllt der Händler nach jeder geschafften Boss-Runde gratis auf. Geheime Essenzen gibt es nur hier.",
		CAT_BEGRIFFE)
	_add(LADEN, "Laden",
		"Die Theke steht fest am Tisch. Oben das Regal gegen Geld: drei Charms, rechts daneben das Patch-Feld, und vier Pakete auf festen Bahnen - Zahlen, Material oder Sonder, Essenzen, Module. Nach dem Kassieren öffnen die Rolltore, und sie schließen erst mit dem ersten Wurf der nächsten Runde. Jeder geschlagene Boss macht das Regal besser. Nachschub füllt es neu (ab $4, jedes Mal $1 mehr). Ein Rechtsklick sperrt eine Ware: sie bleibt liegen, bis du sie kaufst; das Schloß sperrt alles. Sind alle Projektoren belegt, tauschst du einen Charm: sein Verkaufswert geht vom Preis ab. Den Laden verläßt du nur über Fertig: die Runde beginnt, und die Kamera fährt an die Werkstatt. Darunter liegt der Schwarzmarkt.",
		CAT_BEGRIFFE)
	_add(STECKPLATZ, "Steckplatz",
		"Platz für ein Modul: Punkte, Mult, zusätzliche Auslösungen und mehr. Vierzehn Steckplätze verteilen sich auf vier Reihen, je seltener die Reihe, desto mehr. Flache Module gibt es im Laden, vervielfachende nur im Schwarzmarkt. Ein freier Platz nimmt immer; belegte nehmen nur im Laden und vor dem ersten Wurf, dann tauscht, ersetzt oder verschmilzt das neue Modul. Umgesteckt wird in derselben Zeit.",
		CAT_BEGRIFFE)
	_add(REIHE, "Kombinations-Reihe",
		"Die zwölf Kombinationen stehen in vier Reihen zu dreien, die seltensten oben: Reihe 4 hat fünf Steckplätze, Reihe 3 vier, Reihe 2 drei und Reihe 1 zwei. Jedes Modul einer Reihe wirkt bei jeder ihrer drei Kombinationen. Eine Brücke zündet auch die Module der Reihe darunter. Drosselt der Boss eine Kombination, wirken die Module bei den anderen beiden weiter.",
		CAT_BEGRIFFE)
	_add(VERSCHMELZEN, "Verschmelzen",
		"Zwei gleiche Module derselben Stufe werden zu einem der nächsten: leg eines auf seinen Zwilling, er leuchtet grün. Das Ergebnis liegt am Ziel, auch zwischen Reihen. Die Form auf dem Modul nennt die Stufe: Quadrat I, Achteck II, Kreis III. Höher geht es nicht, Stufe III braucht also vier Module. Zählwerke addieren ihre Stände. Gekauft und gewonnen wird nur Stufe I; Module des Schwarzmarkts haben keine Stufen. Verschmolzen wird im Laden und vor dem ersten Wurf.",
		CAT_BEGRIFFE)
	_add(KARTE, "Stempel",
		"Ein Riegel mit Form, Wirkung und ein bis drei Ladungen: er steckt im Stempellager, bis die Prägebank ihn auf die Würfel eines Blocks prägt; leer brennt er aus. Sorten: Zahlen, Material und Sonder; jeder trägt eine Seltenheit von gewöhnlich bis legendär. Zahlen-Stempel gibt es normal, breit (mehr Zellen, weniger Augen) und hoch (wenige Zellen, viele Augen); je seltener, desto mehr Augen, Zellen und Ladungen. Faktoren (×2, ×4) liegen im Sonderbestand. Der Laden verkauft sie in Paketen und auf dem Sonderposten-Platz einzeln; Schwarzmarkt, Nebenwetten und Charms liefern auch einzelne.",
		CAT_BEGRIFFE)
	_add(PAKET, "Paket",
		"Versiegelte Ware des Ladens: von außen sieht man Sorte und Seltenheit, nie den Inhalt. Seine Form nennt die Sorte (Zahlen, Material, Sonder, Essenzen, Module), Metall und Licht nennen die Seltenheit. Gekauft öffnet es sich und zeigt immer drei Optionen, eine davon nimmst du. Zahlen- und Material-Pakete zeigen drei Stempel ihrer Seltenheit, manchmal ist einer eine Stufe seltener; Zahlen immer je einen normalen, breiten und hohen, Material drei verschiedene Materialien. Bei Sonder, Essenzen und Modulen ist eine Option sicher so selten wie das Paket. Der gewählte Stempel fliegt ins Stempellager; Ungewähltes verfällt.",
		CAT_BEGRIFFE)
	_add(OPTION, "Option",
		"Was ein geöffnetes Paket zeigt: immer drei, und eine davon nimmst du. Neu mischen würfelt die Optionen eines Stempel-Pakets einmal neu (1 Energie).",
		CAT_BEGRIFFE)
	_add(RAMPENLICHT, "Rampenlicht",
		"Je Runde pulst eine Kombination golden. Wertest du sie, wächst sie dauerhaft um +1 Mult und +5 Basispunkte - einmal je Runde. Das Rampenlicht kommt vom gleichnamigen Charm; eine gedrosselte Kombination steht nie darin.",
		CAT_BEGRIFFE)
	_add(ETAPPE, "Etappe",
		"%d Runden, danach bietet sich der Boss an. Wer ihn aufschiebt, spielt eine weitere Runde; nach einem Boss beginnt eine neue Etappe, und wieder vergehen %d Runden bis zum nächsten Angebot. %d Bosse sind ein Lauf, der letzte gewinnt ihn." % [
			GameRun.LEG_ROUNDS, GameRun.LEG_ROUNDS, GameRun.BOSS_COUNT],
		CAT_BEGRIFFE)
	_add(TOPF, "Topf",
		"Der Schatz unter dem Glasboden der Grube: Gems, gemischt in EINER Schale. Jede genommene Hand zahlt hinein, mehr für mehr Punkte, aber gedämpft: 100 × log10(1 + 4 × Punkte / Ziel der Runde), mal einem kleinen Zufall, in einer Hebel-Runde mal dem Hebel. Ein Viertel des Ziels bringt 30, das ganze Ziel in einer Hand 70, das Zehnfache gut 160. In der Boss-Runde zahlt jede Hand doppelt, der Sieg noch einmal einen festen Betrag. Eine große Hand kann statt Gems einen Sofortgewinn bringen; er liegt als Beute neben den Gems. Sein Wert ist die Summe der Gems; genommen wird er nur nach einem Boss-Sieg, dann kaufen die Gems Gewinne, und was übrig bleibt, verfällt. Auch die Nebenwetten nehmen ihren Einsatz aus dem Topf und zahlen in ihn. Die Leiste auf dem Rahmen der Grube nennt Hebel und Wert, die Gewinntafel rechts daneben, was er heute kauft. Ein Fumble läßt Gems und Beute durch den Abfluss fallen, jeder weitere in der Etappe mehr.",
		CAT_BEGRIFFE)
	_add(GEMS, "Gems",
		"Die eine Währung des Topfs, gestückelt 2-5-10: klein weiß 1, saphirblau 2, golden 5, pink 10; mittel 20, 50, 100; groß 200, 500, 1000 in denselben Farben. Ein prismatischer 5000er entsteht nur, wenn mehr als %s Gems liegen: dann verschmelzen die kleinsten wertgleich zu größeren. Fast alle Gems sind klein, jedes ist ein Brillant, eine Quarzspitze oder ein Rosenschliff. Ihre Summe ist der Wert des Topfs; was beim Nehmen übrig bleibt, verfällt." % [
			PotReadoutView.group_digits(Pot.GEM_CAP)],
		CAT_BEGRIFFE)
	_add(AUFSCHUB, "Vorschuß und Hebel",
		"Wer den Boss aufschiebt, wählt dazu eines von zwei Angeboten, je eine Taste AUFSCHIEBEN auf der Karte. VORSCHUSS: sofort %s Gems und %s mehr je früherem Aufschub der Etappe (± 10 %%, Inkrement obendrauf) in den Topf, sicher. HEBEL: jede Hand der aufgeschobenen Runde zahlt ×%d Gems, ×1 mehr je früherem Aufschub; nur diese eine Runde, und ein Fumble kostet wie immer. Mit Cold Storage gibt es nur den Vorschuß. Die Leiste auf dem Rahmen der Grube zeigt einen laufenden Hebel." % [
			PotReadoutView.group_digits(GameRun.DEAL_GEMS_BASE), PotReadoutView.group_digits(GameRun.DEAL_GEMS_STEP),
			GameRun.DEAL_MULT_BASE],
		CAT_BEGRIFFE)
	_add(BEUTE, "Beute",
		"Fertige Stücke im Topf: ein Sofortgewinn legt sie schon während der Runde in den Kanal ringsum; in der Mitte häufen sich die Gems. Ein Fumble zerstört zufällige Stücke: das erste Mal 1, dann 2 und so fort, mit Backup eines weniger. Eine Nebenwette kann ein Stück als Einsatz nehmen und zahlt ihren Gewinn hier ein. Ein verziehener Fumble nimmt nichts, ein verlorener Boss alles. Nach dem Boss-Sieg gehört die ganze Beute dir, auch mit Live-System.",
		CAT_BEGRIFFE)
	_add(GEWINN, "Gewinn (Topf)",
		"Was der Topf nach einem Boss-Sieg auszahlt: Stücke nach Seltenheit, jede Stufe zu ihrem Topf-Preis in Gems: %s. Der Wert wird von oben nach unten ausgegeben, so viele Stücke der höchsten Stufe wie möglich, vom Rest die nächste; was unter dem kleinsten Preis bleibt, verfällt. Die Art jedes Stücks würfelt der Tisch: Zahlen-, Sonder- oder Material-Stempel, ein Modul, Geld in Chips, Energie (nur wenn sie in den Speicher passt), eine Essenz, episch auch eine Powerbank, legendär auch ein Charm; Essenzen sind in jeder Stufe am seltensten. Gewählt wird nichts. Die Gewinntafel rechts der Grube nennt je Seltenheit den Preis, die Leitung darunter füllt sich bis dorthin, und im Ring steht, wie viele Stücke der Topf heute kaufen würde." % prize_ladder(false),
		CAT_BEGRIFFE)
	_add(SOFORTGEWINN, "Sofortgewinn",
		"Erreicht der Gem-Wert EINER genommenen Hand einen Hand-Preis, die Hälfte des Topf-Preises (%s), wird er mit %d %% Chance sofort zu einem Stück der höchsten Stufe, die er bezahlt. Es fällt fertig aus dem Einlauf als Beute in den Topf, der Rest der Hand fällt als Gems. Jede passende Hand würfelt für sich, ohne Grenze je Runde. Billiger als nach dem Boss, aber die Beute liegt bis dahin im Fumble-Risiko." % [
			prize_ladder(true), roundi(PotPrize.MINT_CHANCE * 100.0)],
		CAT_BEGRIFFE)
	_add(ENTSCHEIDUNG, "Topf nehmen",
		"Nach einem Boss-Sieg, vor dem Kassieren, nimmst du den Topf, ohne Wahl. Zuerst steigt die Beute durchs Glas. Dann verschmelzen die Gems zu einem Licht, das seine Gewinne von der höchsten Seltenheit abwärts einzeln auswirft, zum Preis der Gewinntafel; was übrig bleibt, verfällt. Stempel und Essenzen fliegen ins Lager, Charms in einen freien Projektor, Module bleiben zum Stecken in der Grube, Chips werden Geld, Energie lädt den Speicher, eine Powerbank erweitert ihn; was keinen Platz mehr findet, zahlt seinen Ladenpreis als Geld. Wer den Boss aufschiebt, füllt den Topf eine Runde länger; wer am Boss scheitert, verliert ihn samt Beute mit dem Lauf.",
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
		"Die Stufe eines Patches: Normal (grau), Ungewöhnlich (grün), Selten (blau), Episch (violett), Legendär (gold); jede Ware trägt dieselben Farben, Firmware ist orange. Sie bestimmt die Zahl des Patches und seinen Preis; die LED an der Kachel zeigt sie. Stempel, Module und Essenzen kennen vier: gewöhnlich, selten, episch, legendär; beim Stempel bestimmt sie Form, Wert und Preis, die Lampe am Riegel zeigt sie.",
		CAT_BEGRIFFE)
	_add(PATCH_FELD, "Patch-Feld",
		"Der Platz neben den Charms im Regal: ein Patch für eine deiner Expansions, je Besuch des Ladens neu. Ohne Expansion bleibt das Feld leer. Firmware liegt nur aus, wenn ihre Expansion noch keine trägt.",
		CAT_BEGRIFFE)
	_add(SCHULDEN, "Schulden",
		"Mit der Expansion Overflow darf dein Geld unter null fallen, bis an den Schuldenrahmen: kaufen geht, solange der Preis darin Platz hat. Zu jedem Rundenbeginn wird ein Teil der Schulden erlassen. Gebühren und Abzüge ziehen nie ins Minus. Schulden stehen rot im Hub und über dem Chip-Tray.",
		CAT_BEGRIFFE)
	_add(ENTLADEN, "Entladen",
		"Die Taste ENTLADEN an der Prägebank gibt es nur mit der Expansion Entlader. Sie schaltet die ganze Prägung um: jeder gesteckte Stempel gibt ALLE Ladungen und prägt Ladungen² mal an zufälliger Stelle auf dem Block der Bank. Jeder Stempel kostet 1 Energie, und die Prägung der Runde ist verbraucht. Essenzen, Erdungsklemme und Sonderstempel entladen nie; stecken sie, ist die Taste gesperrt. Nach dem Prägen steht sie wieder auf aus.",
		CAT_BEGRIFFE)
	_add(ANSAGE, "Ansage",
		"Mit der Expansion Prognose sagst du vor dem ersten Wurf jeder Runde eine Kombination an: ein Klick auf ihre Zeile, änderbar bis zum ersten Wurf. Die angesagte Kombination trägt einen blauen Rahmen, links daran ein Schild mit ihrem Faktor. Eine Hand dieser Kombination zählt ×4, jede andere halb.",
		CAT_BEGRIFFE)

## Item-Einträge aus den data/-Katalogen. Spiegel-Gravuren (Material/
## Sonderposten) werden ALIAS statt Dublette: ihr Eintrag IST der des Ziels.
static func _build_items() -> void:
	for charm in Charm.all():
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
	for expansion in Expansion.all():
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
