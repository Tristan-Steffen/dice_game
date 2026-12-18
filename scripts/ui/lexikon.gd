class_name Lexikon
extends RefCounted
## Das Nachschlagewerk des Tisches: je Begriff ein Eintrag, dazu einer je Charm,
## Essenz, Material, Rune, Gravur, Boss-Kondition, Modul, Station und Expansion (aus den data/-Katalogen erzeugt).
## Die Quelltexte in data/ bleiben unmarkiert - linkify() macht bekannte
## Wortformen erst beim Rendern zu BBCode-Verweisen. Wohnt in ui/, nicht data/:
## der Verweis trägt CasinoStyle.LEXIKON_LINK, und ui/ darf aus data/ lesen.

## Kategorien in Index-Reihenfolge.
const CAT_BEGRIFFE := "Begriffe"
const CAT_CHARMS := "Charms"
const CAT_ESSENZEN := "Essenzen"
const CAT_MATERIALIEN := "Materialien"
const CAT_RUNEN := "Runen"
const CAT_GRAVUREN := "Gravuren"
const CAT_KLAUSELN := "Boss-Konditionen"
const CAT_MODULE := "Module"
const CAT_STATIONEN := "Stationen"
const CAT_EXPANSIONS := "Expansions"
const CATEGORIES: Array[String] = [CAT_BEGRIFFE, CAT_CHARMS, CAT_ESSENZEN,
	CAT_MATERIALIEN, CAT_RUNEN, CAT_GRAVUREN, CAT_KLAUSELN, CAT_MODULE, CAT_STATIONEN, CAT_EXPANSIONS]

# --- Konzept-ids (Konvention: Konzepte prefixlos, Items "typ:id") ---
const KRIT := "krit"
const MULT := "mult"
const BASISPUNKTE := "basispunkte"
const ENERGIE := "energie"
const AUSLOESUNG := "ausloesung"
const RUNE := "rune"
const GRAVUR := "gravur"
const MATERIAL := "material"
const VEREDELUNG := "veredelung"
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
const RAMPENLICHT := "rampenlicht"
const KARTE := "karte"
const PAKET := "paket"
const OPTION := "option"
const STATION := "station"
const ETAPPE := "etappe"
const TOPF := "topf"
const FAKTOR := "faktor"
const KRISTALLE := "kristalle"
const ENTSCHEIDUNG := "entscheidung"
const MUENZE := "muenze"
const EXPANSION := "expansion"
const PATCH := "patch"
const FIRMWARE := "firmware"
const SELTENHEIT := "seltenheit"
const PATCH_FELD := "patch_feld"
const SCHULDEN := "schulden"
const ANSAGE := "ansage"

## Alle Konzept-ids - test_lexikon hält Liste und _build_concepts() im Gleichschritt.
const CONCEPT_IDS: Array[String] = [KRIT, MULT, BASISPUNKTE, ENERGIE, AUSLOESUNG,
	RUNE, GRAVUR, MATERIAL, VEREDELUNG, POINTER, ESSENZ, CHARM, KOMBINATION,
	QUOTA, UEBERLADUNG, FUMBLE, BOSS, KONDITION, NEBENWETTE, LAGER,
	PRESSE, PRAEGENETZ, SERIE, SCHWARZMARKT, LADEN, STECKPLATZ, RAMPENLICHT,
	KARTE, PAKET, OPTION, STATION, ETAPPE, TOPF, FAKTOR, KRISTALLE, ENTSCHEIDUNG, MUENZE, EXPANSION, PATCH,
	FIRMWARE, SELTENHEIT, PATCH_FELD, SCHULDEN, ANSAGE]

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
	"Runen": RUNE,
	"Gravuren": GRAVUR,
	"Materialien": MATERIAL,
	"veredelt": VEREDELUNG, "Veredelt": VEREDELUNG,
	"veredelte": VEREDELUNG, "veredelten": VEREDELUNG, "veredelter": VEREDELUNG,
	"Essenzen": ESSENZ, "Seele": ESSENZ, "Seelen": ESSENZ,
	"Charms": CHARM,
	"Kombinationen": KOMBINATION,
	"Überladungs-Stufe": UEBERLADUNG, "Überladungs-Stufen": UEBERLADUNG,
	"Fumbles": FUMBLE,
	"Konditionen": KONDITION, "Boss-Kondition": KONDITION, "Boss-Konditionen": KONDITION,
	"Etappen": ETAPPE, "Überladungen": UEBERLADUNG,
	"Boss": BOSS, "Bosse": BOSS, "Bosses": BOSS, "Aufschub": BOSS, "Aufschieben": BOSS,
	"Annehmen": BOSS,
	"Stations-Münzen": MUENZE, "Münze": MUENZE, "Münzen": MUENZE,
	"Expansions": EXPANSION, "Patches": PATCH, "Firmwares": FIRMWARE,
	"Seltenheiten": SELTENHEIT, "Schuldenrahmen": SCHULDEN,
	"ansagen": ANSAGE, "Ansagen": ANSAGE, "angesagt": ANSAGE, "angesagte": ANSAGE,
	"Topfs": TOPF, "Kristall": KRISTALLE, "Kristallen": KRISTALLE, "FAKTOR": FAKTOR,
	"STEHEN LASSEN": ENTSCHEIDUNG, "stehen lassen": ENTSCHEIDUNG, "stehen gelassen": ENTSCHEIDUNG,
	"stehen gelassener": ENTSCHEIDUNG, "NEHMEN": ENTSCHEIDUNG,
	"Nebenwetten": NEBENWETTE,
	"Pressung": PRESSE, "Prägen": PRESSE, "Prägebank": PRESSE,
	"Stempelformen": PRAEGENETZ,
	"Operatoren": SERIE,
	"Stempel": KARTE, "Pakete": PAKET, "Option": OPTION, "Optionen": OPTION,
	"Theke": LADEN, "Regal": LADEN, "Nachschub": LADEN,
	"Steckplätze": STECKPLATZ, "Modul": STECKPLATZ, "Module": STECKPLATZ,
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
	RUNE: "Ein Zeichen auf einer Würfelseite mit eigener Wirkung.",
	GRAVUR: "Eine Aufwertung für Würfel, getragen von einem Stempel.",
	MATERIAL: "Die Belegung einer Würfelseite, etwa Rubin, Gold oder Glas.",
	VEREDELUNG: "Die starke Form eines Materials.",
	POINTER: "Eine Netz-Zelle, die den Stand ihrer Seite auf die Nachbarseite kopiert.",
	ESSENZ: "Die angeborene Seele eines Würfels mit eigener Wirkung.",
	CHARM: "Ein Glücksbringer als Diskette in einem Projektor, höchstens zehn zugleich.",
	KOMBINATION: "Die gewertete Hand eines Wurfs, etwa Paar oder Straße.",
	QUOTA: "Die Punktzahl, die eine Runde besteht.",
	UEBERLADUNG: "Jeder volle Balken ab dem Blind legt sofort Kristalle in den Topf.",
	FUMBLE: "Ein Neuwurf ohne Verbesserung: die Hand verfällt, Punkte und Kristalle halbieren sich, der Faktor sinkt; Münzen bleiben.",
	BOSS: "Nach jeder Etappe bietet sich der Boss an: annehmen oder aufschieben.",
	KONDITION: "Die Erschwernis einer Boss-Runde, neu gewürfelt bei jedem Angebot.",
	NEBENWETTE: "Ein Einsatz auf eine Bedingung dieser Runde.",
	LAGER: "Das Stempellager der Werkstatt, in dem deine Stempel liegen.",
	PRESSE: "Prägt deine Stempel genau auf die Würfel eines Blocks.",
	PRAEGENETZ: "Die Form eines Stempels: was er auf welche Seite prägt.",
	SERIE: "Ein Stempel, der die Seite rechnet statt sie zu belegen: Verdoppler, Spiegel, Raster, Prisma.",
	SCHWARZMARKT: "Unter der Theke: seltene Ware gegen ⚡.",
	LADEN: "Die Theke am Tisch: oben Regal und Patch-Feld gegen Geld, darunter der Schwarzmarkt gegen ⚡.",
	STECKPLATZ: "Platz für ein Modul auf einem Kombinations-Chip.",
	KARTE: "Ein Riegel mit Form und Ladungen, den die Prägebank auf die Würfel eines Blocks prägt.",
	PAKET: "Versiegelte Ladenware: geöffnet zeigt es drei Optionen, du nimmst eine.",
	OPTION: "Was ein geöffnetes Paket zeigt: drei, und eine davon nimmst du.",
	STATION: "Das Gerät in der Werkstatt-Bucht: eine Stations-Münze öffnet es für eine Benutzung.",
	ETAPPE: "Vier Runden, danach bietet sich der Boss an.",
	TOPF: "Unter dem Glasboden der Grube: Kristalle und Münzen aus den Überladungen, bis du sie nach einer Runde nimmst.",
	FAKTOR: "Vervielfacht jede Einzahlung in den Topf: ×1, je stehen gelassener Runde +0,5, höchstens ×3.",
	KRISTALLE: "Was der Topf sammelt, gemischt in drei Sorten: Geld, Energie oder Ware.",
	ENTSCHEIDUNG: "Nach jeder geschafften Runde: den Topf NEHMEN oder STEHEN LASSEN und den Faktor heben.",
	MUENZE: "Öffnet die Station für eine Benutzung; kommt nur aus dem Topf.",
	EXPANSION: "Eine Maschine am Rand der Grube, die eine Regel des Spiels ändert.",
	PATCH: "Ein Steckteil für eine Expansion, nur im Patch-Feld des Ladens.",
	FIRMWARE: "Der legendäre Patch, der das Verhalten seiner Expansion grundlegend ändert.",
	SELTENHEIT: "Die Stufe eines Patches, von Normal bis Legendär: sie setzt seine Zahl und seinen Preis.",
	PATCH_FELD: "Drei Patches im Laden neben den Charms; einer je Besuch.",
	SCHULDEN: "Mit Overflow darf das Konto unter null fallen, bis an den Schuldenrahmen.",
	ANSAGE: "Mit Prognose sagst du vor dem ersten Wurf eine Kombination an.",
	RAMPENLICHT: "Je Runde pulst eine Kombination golden; gewertet wächst sie dauerhaft um +1 Mult und +5 Basispunkte.",
}

## Rarität der Charms als Spielerwort (Charm.rarity ist ein String).
const CHARM_RARITY_NAMES := {
	Charm.RARITY_COMMON: "häufig",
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
	ComboPart.PHASE_NONE: "keine",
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
		"Ein Krit schlägt multiplikativ auf den Mult, statt zu addieren - jeder Schlag ist ein eigener Faktor, und mehrere Krits einer Hand wirken nacheinander. Sie kommen aus veredelten Materialien wie Rubin und Glas, aus Essenzen wie Xenon oder Kugelblitz und aus Charms.",
		CAT_BEGRIFFE)
	_add(MULT, "Mult",
		"Der Multiplikator der Wertung: Punkte = Basispunkte × Mult. Die Kombination bringt ihren Grund-Mult mit; Materialien, Charms und Krits treiben ihn während des Zählens weiter. Gerundet wird erst ganz am Ende, ein einziges Mal.",
		CAT_BEGRIFFE)
	_add(BASISPUNKTE, "Basispunkte",
		"Die linke Hälfte der Wertung: Punkte = Basispunkte × Mult. Die Kombination legt ihre Basis, jeder gezählte Würfel wirft seine Augen darauf, und Materialien wie Bernstein legen nach.",
		CAT_BEGRIFFE)
	_add(ENERGIE, "Energie",
		"Die Betriebswährung des Casinos, angezeigt als ⚡ und gelagert in der Akku-Bank. Energie kommt aus dem Topf, aus Nebenwetten, Kupfer-Seiten und aus Charms. Ausgegeben wird sie im Schwarzmarkt und in der Werkstatt.",
		CAT_BEGRIFFE)
	_add(AUSLOESUNG, "Auslösung",
		"Ein volles Feuern eines gewerteten Würfels: Augen, Material und Charms zählen einmal. Essenzen wie Argon lassen den ganzen Würfel mehrfach auslösen, die Rune Echo legt je Seite eine Auslösung obendrauf - Würfel-Faktor und Seiten-Faktor multiplizieren sich.",
		CAT_BEGRIFFE)
	_add(RUNE, "Rune",
		"Ein uraltes Zeichen aus dem Futhark, in die Würfelschale geschlagen. Materialien sagen, was eine Seite beim Werten zahlt; Runen sagen, wie der Würfel sich über die Zeit verhält. Jede Seite trägt höchstens eine Rune; nur das Vakuum erlaubt zwei. Runen kommen von Runen-Stempeln über die Prägebank.",
		CAT_BEGRIFFE)
	_add(GRAVUR, "Gravur",
		"Die Aufwertungs-Art der Werkstatt. Zahl-Gravuren verändern Augen, Material-Gravuren belegen eine Seite, Würfel-Gravuren (Pointer, Runen) wirken über die Seite hinaus. Eine Gravur existiert nur in einem Stempel oder angewendet - auf der Prägebank auf die Würfel eines Blocks gelegt.",
		CAT_BEGRIFFE)
	_add(MATERIAL, "Material",
		"Die Belegung einer einzelnen Würfelseite: Rubin, Bernstein, Gold, Knochen, Glas oder Kupfer. Ein Material wirkt, wenn seine Seite in der Kombination liegt. Die Veredelung hebt es in seine starke Form.",
		CAT_BEGRIFFE)
	_add(VEREDELUNG, "Veredelung",
		"Der starke Zustand eines Materials: die Veredelung sättigt die Glasur einer Seite, die schon ein Material trägt - es wirkt fortan in seiner starken Form (Rubin etwa kritet ×2, statt Mult zu addieren). Nackte und schon veredelte Seiten sind kein Ziel. Zu haben als Sonderposten im Laden und im Schwarzmarkt.",
		CAT_BEGRIFFE)
	_add(POINTER, "Pointer",
		"Eine Pfeil-Zelle eines Stempels: Beim Prägen hebt sie die Nachbarseite auf dem Brett in Pfeilrichtung auf die Augen ihrer Seite. Liegt dort keine Seite, verpufft er. Zu haben als epischer Sonderposten.",
		CAT_BEGRIFFE)
	_add(ESSENZ, "Essenz",
		"Die Seele eines Würfels: ein Leuchtgas, beim Guss in der Schale versiegelt. Sie ist angeboren - kein Auftragen, kein Entfernen, kein Tauschen. Die Essenz ist der einzige Faktor auf der Würfel-Achse der Auslösungen, und ihr Glühen färbt die Kanten. Geheime Seelen führt nur der Schwarzmarkt.",
		CAT_BEGRIFFE)
	_add(CHARM, "Charm",
		"Ein Glücksbringer als Diskette in einem Projektor an der Rückwand: drei Projektoren zu Beginn, höchstens zehn; weitere gibt es nur im Schwarzmarkt. Würfelgebundene Charms feuern mit ihrem Würfel, statische nach allen Würfeln in der Reihenfolge der Projektoren - die Reihenfolge ist spielentscheidend. Gekauft im Laden, verkauft über die Auswurf-Taste des Projektors.",
		CAT_BEGRIFFE)
	_add(KOMBINATION, "Kombination",
		"Die gewertete Hand eines Wurfs: Pasch, Straße, Full House und Verwandte. Was physisch liegt, gewinnt - die höchste Kategorie zählt, nie die punktreichste. Jede Kombination steht als Chip auf dem Filz und trägt drei Steckplätze für Module.",
		CAT_BEGRIFFE)
	_add(QUOTA, "Blind",
		"Die Punktzahl, die eine Runde besteht. Er startet bei %d und wächst mit jeder Runde, in der ersten Runde einer Etappe um %d %%, dann um je %d Prozentpunkte mehr; nach einem Boss beginnt das Wachstum wieder unten. Gezeigt wird er abgerundet auf volle %d. Ein verfehlter Blind beendet den Lauf. Der Blind selbst ist die erste Überladung." % [
			GameRun.BASE_GOAL, roundi(GameRun.BLIND_GROWTH_BASE * 100.0), roundi(GameRun.BLIND_GROWTH_STEP * 100.0),
			GameRun.BLIND_ROUNDING],
		CAT_BEGRIFFE)
	_add(UEBERLADUNG, "Überladung",
		"Die fünf Balken einer Runde: der erste ist der Blind, der zweite die Hälfte des Blinds, danach verdoppelt sich jeder. Jeder volle Balken zahlt einmal je Runde Kristalle in den Topf: Zufall 2 bis 5 × Nummer der Überladung × Faktor, aufgerundet. Jeder Kristall zieht seine Sorte selbst, meist Geld; etwa jeder fünfzigste ist gleich eine ganze Stations-Münze. Die Spanne der nächsten steht am Zielbalken. Nach der fünften endet die Runde.",
		CAT_BEGRIFFE)
	_add(FUMBLE, "Fumble",
		"Ein Neuwurf muß eine höhere Kombination bringen - oder eine Kombination mit mehr Punkten, auch eine tiefere. Sonst verfällt die Hand, dazu die Hälfte der Punkte der Runde - nie unter den letzten vollen Balken. Im Topf zerspringt die Hälfte der Kristalle jeder Sorte, und der Faktor sinkt um 1, nie unter ×1; Münzen bleiben ganz. Jeder echte Fumble zählt im Lauf mit: Charms wie Pechvogel oder Fumble-Rente lesen ihn. Rollback, Backup und Undo mildern ihn.",
		CAT_BEGRIFFE)
	_add(BOSS, "Boss-Runde",
		"Nach jeder Etappe bietet sich der Boss als Karte in der Grube an. ANNEHMEN: die Boss-Runde beginnt, ihr Ziel sind 250 % des laufenden Blinds (mit Hohe Erwartungen 500 %), dazu genau eine Boss-Kondition. AUFSCHIEBEN: eine weitere normale Runde, der Blind wächst wie gewohnt, und der Lohn im Topf steigt um eine Überladung; danach liegt ein neues Angebot mit neuer Kondition und Seele. Der Sieg zahlt in den Topf, bringt eine Seelen-Karte, nach Boss 1 und 2 eine Expansion, nach Boss 3 einen seltenen Patch, nach Boss 4 eine Firmware; Boss 5 ist das Finale des Laufs.",
		CAT_BEGRIFFE)
	_add(KONDITION, "Kondition",
		"Die Erschwernis einer Boss-Runde, etwa nur eine Hand oder nur gerade Augen. Sie steht auf der Karte des Bosses in der Grube, wird bei jedem Angebot neu gewürfelt und ist nie zweimal hintereinander dieselbe.",
		CAT_BEGRIFFE)
	_add(NEBENWETTE, "Nebenwette",
		"Eine Wette neben dem Rundenziel: ein Einsatz auf eine Bedingung dieser Runde, ihre Zielwerte skalieren mit dem Blind. Manche Einsätze kosten nichts im Voraus und besteuern stattdessen jede Hand oder jeden Würfel - reicht das Geld nicht mehr, platzt die Wette.",
		CAT_BEGRIFFE)
	_add(LAGER, "Stempellager",
		"Das Lager der Werkstatt: eine Speicherbank mit 30 Plätzen, jeder Stempel steckt dort als Riegel, nach Sorten sortiert. Ein Tipp steckt ihn in den nächsten freien Leser der Prägebank.",
		CAT_BEGRIFFE)
	_add(PRESSE, "Presse",
		"Die Prägebank der Werkstatt: bis zu vier Stempel stecken in den Lesern und liegen auf dem Brett, und EIN Prägen je Runde legt sie auf die Würfel EINES Blocks. Jeder kostet eine Ladung und zeigt vorher das Ergebnis. Steht der Entlader in der Bucht, entladen seine Stempel beim selben Prägen alle Ladungen zufällig im Block.",
		CAT_BEGRIFFE)
	_add(PRAEGENETZ, "Stempelform",
		"Die Form eines Stempels: zusammenhängende Zellen, alle mit derselben Wirkung - Augen, ein Material, eine Rune, eine Veredelung, ein Faktor, ein Pfeil oder ein Operator. Er wird bei der Herstellung gewürfelt, steht ab da fest und liegt im Laden offen. Gelegt trifft er die Seiten des Bretts unter seinen Zellen; die Ladungen sagen, wie oft er noch prägt.",
		CAT_BEGRIFFE)
	_add(SERIE, "Operator",
		"Ein Stempel, der eine Seite rechnet statt sie zu belegen. Gelegte Stempel wirken in Planfolge nacheinander. Der Verdoppler verdoppelt die ganze Seite samt den Augen des Würfels (10, +2, ×2 = 24), der Spiegel kopiert sie auf die Gegenseite - die Reihenfolge ist darum die Entscheidung. Das Raster rundet jede Seite auf die nächste Zahl mit seiner Endziffer, und das Prisma breitet das Material seiner Seite auf alle vier Nachbarseiten aus.",
		CAT_BEGRIFFE)
	_add(SCHWARZMARKT, "Schwarzmarkt",
		"Unter der Theke, offen ab dem ersten Kassieren und danach auch während der Runde. Drei Schubfächer - legendärer Charm, Sonderbestand, Wildcard - bezahlt in Energie statt Geld. Jedes Fach würfelt für 1 Energie neu, auch ein verkauftes; verkaufte Fächer füllt der Händler nach jeder geschafften Boss-Runde gratis auf. Geheime Essenzen gibt es nur hier.",
		CAT_BEGRIFFE)
	_add(LADEN, "Laden",
		"Die Theke steht fest am Tisch. Oben das Regal gegen Geld: drei Charms, rechts daneben das Patch-Feld, und vier Pakete auf festen Bahnen - zwei Stempel-Pakete, Seelen, Module. Nach dem Kassieren öffnen die Rolltore, und sie schließen erst mit dem ersten Wurf der nächsten Runde. Nachschub füllt das Regal neu (ab $2, jedes Mal $1 mehr), Sperre hält das Sortiment für die nächste Runde, Fertig beginnt die Runde. Darunter liegt der Schwarzmarkt.",
		CAT_BEGRIFFE)
	_add(STECKPLATZ, "Steckplatz",
		"Jeder Kombinations-Chip hat drei Steckplätze für Module - Punkte, Mult, zusätzliche Auslösungen und mehr. Flache Module gibt es im Laden, vervielfachende nur im Schwarzmarkt. Gesteckt wird nach dem Kauf, umgesteckt im Laden und vor dem ersten Wurf.",
		CAT_BEGRIFFE)
	_add(KARTE, "Stempel",
		"Ein Riegel mit Form, Wirkung und ein bis drei Ladungen: er steckt im Stempellager, bis die Prägebank ihn auf die Würfel eines Blocks prägt; leer brennt er aus. Sorten: Zahlen, Material, Runen und Sonder. Der Laden verkauft sie in Paketen und auf dem Sonderposten-Platz einzeln; Schwarzmarkt, Nebenwetten und Charms liefern auch einzelne.",
		CAT_BEGRIFFE)
	_add(PAKET, "Paket",
		"Versiegelte Ware des Ladens: von außen sieht man Art, Sorte und Güte. Stempel-Pakete (Zahlen, Material, Runen, Sonder) zeigen im Sichtfenster EINEN Stempel - er ist beim Öffnen sicher unter den Optionen, genau so, auch nach Neu mischen -, dazu Seelen- und Modul-Pakete. Gekauft öffnet es sich und zeigt immer drei Optionen, eine davon nimmst du. Die Güte (Standard, Edel, Royal) macht den Inhalt besser. Der gewählte Stempel fliegt ins Stempellager; Ungewähltes verfällt.",
		CAT_BEGRIFFE)
	_add(OPTION, "Option",
		"Was ein geöffnetes Paket zeigt: immer drei, und eine davon nimmst du. Neu mischen würfelt die Optionen eines Stempel-Pakets einmal neu (1 Energie).",
		CAT_BEGRIFFE)
	_add(RAMPENLICHT, "Rampenlicht",
		"Je Runde pulst eine Kombination golden. Wertest du sie, wächst sie dauerhaft um +1 Mult und +5 Basispunkte - einmal je Runde. Das Rampenlicht kommt vom gleichnamigen Charm; eine gedrosselte Kombination steht nie darin.",
		CAT_BEGRIFFE)
	_add(STATION, "Station",
		"Das Gerät in der Bucht der Werkstatt. Eine Stations-Münze öffnet sie: drei der neun Stationen stehen zur Wahl, du nimmst eine und benutzt sie einmal - Stempel in die Einlage, Taste drücken, das Ergebnis liegt in der Ausgabe. Danach schließt das Gitter. Die Münze ist der Preis.",
		CAT_BEGRIFFE)
	_add(ETAPPE, "Etappe",
		"Vier Runden, danach bietet sich der Boss an. Wer ihn aufschiebt, spielt eine weitere Runde; nach einem Boss beginnt eine neue Etappe, und wieder vergehen vier Runden bis zum nächsten Angebot. Fünf Bosse sind ein Lauf, der fünfte gewinnt ihn.",
		CAT_BEGRIFFE)
	_add(TOPF, "Topf",
		"Der Schatz unter dem Glasboden der Grube: ein Haufen, in dem sich die Kristalle aller Sorten mischen. Jede Überladung zahlt hinein, meist Geld, seltener Energie oder Ware, ab und zu liegt eine ganze Stations-Münze dabei. Kristalle werden erst beim NEHMEN zu Stücken. Die Leiste auf dem Glas nennt Faktor, Kristalle je Sorte, was Nehmen jetzt daraus machte, und die Münzen. Ein Fumble zerschlägt die Hälfte der Kristalle.",
		CAT_BEGRIFFE)
	_add(KRISTALLE, "Kristalle",
		"Die Füllung des Topfs, gemischt, jede Sorte in ihrer Farbe: Geld grün, Energie violett, Ware türkis. Ein ganzes Stück kostet %d Kristalle je Dollar, %d je Energie und %d je Ware (Stempel oder Modul, halb und halb). Was beim Nehmen kein ganzes Stück ergibt, bleibt als Saat im Topf." % [
			int(Pot.PRICE[Pot.WARE_MONEY]), int(Pot.PRICE[Pot.WARE_ENERGY]), int(Pot.PRICE[Pot.WARE_GOODS])],
		CAT_BEGRIFFE)
	_add(FAKTOR, "Faktor (Topf)",
		"Vervielfacht jede Einzahlung in den Topf, nie das Umwandeln. Er beginnt bei ×1, steigt um 0,5 je stehen gelassener Runde bis ×3, fällt beim Nehmen auf ×1 und sinkt mit jedem Fumble um 1.",
		CAT_BEGRIFFE)
	_add(ENTSCHEIDUNG, "Nehmen oder stehen lassen",
		"Nach jeder geschafften Runde, vor dem Kassieren, liegt die Karte des Topfs in der Grube. NEHMEN wandelt je Sorte so viele ganze Stücke um, wie die Kristalle decken, und nimmt alle Münzen mit: Geld ins Chip-Tray, Energie in die Bank (über dem Speicher wird sie Geld), Münzen an die Station, Stempel ins Lager, Module auf ihre Chips. Der Faktor fällt auf ×1. STEHEN LASSEN hebt den Faktor um 0,5. Während der Runde und im Laden wird nie genommen.",
		CAT_BEGRIFFE)
	_add(MUENZE, "Stations-Münze",
		"Ein schwerer Kupfer-Zahnkranz. Er fällt ganz in den Topf, etwa einer je fünfzig Kristalle, übersteht jeden Fumble und geht beim Nehmen mit. Eingeworfen öffnet er die Station für eine Benutzung. Münzen verfallen nicht.",
		CAT_BEGRIFFE)
	_add(EXPANSION, "Expansion",
		"Eine kleine Maschine am Rand der Grube, die eine Regel des Spiels ändert. Höchstens zwei je Lauf: nach Boss 1 und 2 liegen bis zu drei zur Wahl, eine steckst du ein. Jede hat fünf Steckplätze für Patches. Alle neun stehen unter Expansions im Index.",
		CAT_BEGRIFFE)
	_add(PATCH, "Patch",
		"Ein Steckteil für eine Expansion, in fünf Seltenheiten; gleiche Patches addieren sich. Patches gibt es im Patch-Feld des Ladens; nach Boss 3 liegen drei ab Selten zur Wahl, einer steckt gratis. Ist die Expansion voll, wählst du am Feld, welcher Patch weicht.",
		CAT_BEGRIFFE)
	_add(FIRMWARE, "Firmware",
		"Der legendäre Patch einer Expansion: er ändert ihr Verhalten grundlegend und steckt höchstens einmal je Expansion. Nach Boss 4 liegt Firmware zur Wahl, sonst steht sie selten und teuer im Patch-Feld. Manche Firmware schaltet gewöhnliche Patches derselben Expansion ab.",
		CAT_BEGRIFFE)
	_add(SELTENHEIT, "Seltenheit",
		"Die Stufe eines Patches: Normal (grau), Ungewöhnlich (grün), Selten (blau), Episch (violett), Legendär (orange). Sie bestimmt die Zahl des Patches und seinen Preis; die LED an der Kachel zeigt sie.",
		CAT_BEGRIFFE)
	_add(PATCH_FELD, "Patch-Feld",
		"Der Platz neben den Charms im Regal: ein Patch für eine deiner Expansions, je Besuch des Ladens neu. Ohne Expansion bleibt das Feld leer. Firmware liegt nur aus, wenn ihre Expansion noch keine trägt.",
		CAT_BEGRIFFE)
	_add(SCHULDEN, "Schulden",
		"Mit der Expansion Overflow darf dein Geld unter null fallen, bis an den Schuldenrahmen: kaufen geht, solange der Preis darin Platz hat. Zu jedem Rundenbeginn wird ein Teil der Schulden erlassen. Gebühren und Abzüge ziehen nie ins Minus. Schulden stehen rot im Hub und über dem Chip-Tray.",
		CAT_BEGRIFFE)
	_add(ANSAGE, "Ansage",
		"Mit der Expansion Prognose sagst du vor dem ersten Wurf jeder Runde eine Kombination an: ein Klick auf ihren Kombi-Chip, änderbar bis zum ersten Wurf. Die angesagte Kombination trägt einen blauen Rahmen samt Schild mit ihrem Faktor. Eine Hand dieser Kombination zählt mehr, jede andere halb.",
		CAT_BEGRIFFE)

## Item-Einträge aus den data/-Katalogen. Spiegel-Gravuren (Material/Rune/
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
		var body := material.description
		if material.description_doped != "":
			body += "\nVeredelt: %s" % material.description_doped
		_add("material:%s" % material.id, material.display_name, body, CAT_MATERIALIEN)
	for rune in Rune.all():
		_add("rune:%s" % rune.id, rune.display_name,
			"%s\nKlasse: %s" % [rune.description, rune.kind], CAT_RUNEN)
	for engraving in Engraving.all():
		var id := "engraving:%s" % engraving.id
		if Engraving.is_rune_id(engraving.id):
			_aliases[id] = "rune:%s" % Engraving.rune_id_of(engraving.id)
		elif DieMaterial.is_valid_id(engraving.id):
			_aliases[id] = "material:%s" % engraving.id
		elif engraving.id == Engraving.POINTER:
			_aliases[id] = POINTER
		elif engraving.id == Engraving.DOPING:
			_aliases[id] = VEREDELUNG
		else:
			_add(id, engraving.display_name,
				"%s\nZahl-Gravur, %s." % [engraving.description,
					Engraving.rarity_name(engraving.rarity)], CAT_GRAVUREN)
	for clause in DealClause.all():
		_add("clause:%s" % clause.id, clause.display_name,
			"%s\nBoss-Kondition." % DealClause.text_for(clause.id, 1), CAT_KLAUSELN)
	for part in ComboPart.all():
		_add("part:%s" % part.id, part.display_name, part_body(part), CAT_MODULE)
	for station in Station.all():
		_add("station:%s" % station.id, station.display_name, station_body(station), CAT_STATIONEN)
	for expansion in Expansion.all():
		_add("expansion:%s" % expansion.id, expansion.display_name, expansion_body(expansion.id), CAT_EXPANSIONS)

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

## Je Station: Einlage und Ausgabe; bezahlt wird mit der Münze.
const STATION_FACTS := {
	Station.FUSER: ["3 Stempel derselben Sorte und Klasse", "1 Stempel der nächsten Klasse"],
	Station.CHARGER: ["1 Stempel", "derselbe mit +1 Ladung, höchstens 3"],
	Station.RESHAPER: ["2 Stempel: Wirkung und Form", "1 Stempel, der Formgeber verfällt"],
	Station.DISCHARGER: ["bis 3 Stempel", "Ladungen² zufällige Stempelungen im Block der Bank, beim PRÄGEN"],
	Station.MILL: ["1 Stempel", "eine Zelle mehr oder weniger"],
	Station.COPIER: ["1 Stempel", "Original und Kopie mit 1 Ladung"],
	Station.CONVERTER: ["1 Stempel", "neue Wirkung derselben Sorte, Wahl aus drei"],
	Station.SHREDDER: ["1 Stempel", "Energie: Zellen × Ladungen / 3, mindestens 1"],
	Station.SOULFORGE: ["ein beseelter Würfel der Bank", "neue Seele gleicher Seltenheit, Wahl aus drei"],
}

static func station_body(station: Station) -> String:
	var facts: Array = STATION_FACTS.get(station.id, ["", ""])
	return "%s\nEinlage: %s\nAusgabe: %s\nKosten: eine Stations-Münze, eine Benutzung." % [station.description,
		facts[0], facts[1]]

## Wirkung, Phase, Seltenheit und Bezugsquelle eines Moduls.
static func part_body(part: ComboPart) -> String:
	var where := "Schwarzmarkt (⚡)" if part.secret else "Laden"
	return "%s\nPhase: %s · Seltenheit: %s\nErhältlich: %s." % [part.description,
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
