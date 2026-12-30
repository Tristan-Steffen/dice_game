class_name BossStamp
extends Resource
## Ein STEMPEL (Pack.stamp): eine Form aus 1-16 Zellen, jede trägt genau EINE Wirkung (eine StampNet-Zelle).
## Er darf über jede Würfelkante laufen, gedreht in Vierteldrehungen, nie gespiegelt; gebucht wird in CardStamping.

const PUNKT := "punkt"
const PAAR := "paar"
const LINIE3 := "linie3"
const WINKEL3 := "winkel3"
const T4 := "t4"
const LINIE4 := "linie4"
const KREUZ := "kreuz"
const L5 := "l5"
const Y5 := "y5"
const T5 := "t5"
const RING3 := "ring3"
const QUADRAT := "quadrat"
const S4 := "s4"
const U5 := "u5"
const ECKE5 := "ecke5"
const RING4 := "ring4"
const BARREN := "barren"
const TREPPE4 := "treppe4"
const BLITZ5 := "blitz5"
const L4 := "l4"
const Z4 := "z4"
const BLOCK6 := "block6"
const KLAMMER := "klammer"
const FAHNE := "fahne"
const SCHLANGE := "schlange"
const SCHWERT := "schwert"
const HAMMER := "hammer"
const KELCH := "kelch"
const KEIL := "keil"
const BOGEN := "bogen"
const TRAEGER := "traeger"
const LINSE := "linse"
const RAMPE := "rampe"
const PFANNE := "pfanne"
const PLATTE := "platte"
const BEIL := "beil"
const WAPPEN := "wappen"
const SCHLUESSEL := "schluessel"
const DREIECK := "dreieck"
const BRUECKE := "bruecke"
const SCHAUFEL := "schaufel"
const PORTAL := "portal"
const SOCKEL := "sockel"
const SCHARTE := "scharte"
const ZANGE := "zange"
const LUKE := "luke"
const KASKADE := "kaskade"
const FLANKE := "flanke"
const TAFEL := "tafel"
const ACHTECK := "achteck"
const AMBOSS := "amboss"
const LAWINE := "lawine"
const SPORN := "sporn"
const KIESEL := "kiesel"
const ZINNE := "zinne"
const SCHLOSS := "schloss"
const KRISTALL := "kristall"
const KUPPEL := "kuppel"
const SCHLITZ := "schlitz"
const WANNE := "wanne"
const SIEB := "sieb"
const KERBE := "kerbe"
const LUECKE := "luecke"
const NUT := "nut"
const OESE := "oese"
const SIEGEL := "siegel"

## Jede Form hängt über KANTEN zusammen (nie nur über Ecken).
## Form -> Zell-Versätze (Spalte, Zeile; Zeile wächst nach Bild-unten) in Ausgangslage.
const SHAPES := {
	PUNKT: [Vector2i(0, 0)],
	PAAR: [Vector2i(0, 0), Vector2i(1, 0)],
	LINIE3: [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0)],
	WINKEL3: [Vector2i(0, 0), Vector2i(0, 1), Vector2i(1, 1)],
	T4: [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(1, 1)],
	LINIE4: [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(3, 0)],
	KREUZ: [Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(2, 1), Vector2i(1, 2)],
	L5: [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(3, 0), Vector2i(0, 1)],
	Y5: [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(3, 0), Vector2i(1, 1)],
	T5: [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(1, 1), Vector2i(1, 2)],
	RING3: [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(0, 1), Vector2i(2, 1),
		Vector2i(0, 2), Vector2i(1, 2), Vector2i(2, 2)],
	QUADRAT: [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)],
	S4: [Vector2i(1, 0), Vector2i(2, 0), Vector2i(0, 1), Vector2i(1, 1)],
	U5: [Vector2i(0, 0), Vector2i(2, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(2, 1)],
	ECKE5: [Vector2i(0, 0), Vector2i(0, 1), Vector2i(0, 2), Vector2i(1, 2), Vector2i(2, 2)],
	RING4: [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(3, 0), Vector2i(0, 1),
		Vector2i(3, 1), Vector2i(0, 2), Vector2i(3, 2), Vector2i(0, 3), Vector2i(1, 3),
		Vector2i(2, 3), Vector2i(3, 3)],
	BARREN: [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(3, 0), Vector2i(0, 1),
		Vector2i(1, 1), Vector2i(2, 1), Vector2i(3, 1)],
	TREPPE4: [Vector2i(0, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(1, 2), Vector2i(2, 2),
		Vector2i(2, 3), Vector2i(3, 3)],
	BLITZ5: [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(2, 1), Vector2i(3, 1)],
	L4: [Vector2i(0, 0), Vector2i(0, 1), Vector2i(0, 2), Vector2i(1, 2)],
	Z4: [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(2, 1)],
	BLOCK6: [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(0, 1), Vector2i(1, 1),
		Vector2i(2, 1)],
	KLAMMER: [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(3, 0), Vector2i(0, 1),
		Vector2i(3, 1)],
	FAHNE: [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(0, 2),
		Vector2i(0, 3)],
	SCHLANGE: [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(2, 1), Vector2i(2, 2),
		Vector2i(3, 2)],
	SCHWERT: [Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(2, 1), Vector2i(1, 2),
		Vector2i(1, 3)],
	HAMMER: [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(0, 1), Vector2i(1, 1),
		Vector2i(2, 1), Vector2i(1, 2)],
	KELCH: [Vector2i(0, 0), Vector2i(2, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(2, 1),
		Vector2i(1, 2), Vector2i(1, 3)],
	KEIL: [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(3, 0), Vector2i(0, 1),
		Vector2i(1, 1), Vector2i(2, 1)],
	BOGEN: [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(0, 1), Vector2i(2, 1),
		Vector2i(0, 2), Vector2i(2, 2)],
	TRAEGER: [Vector2i(0, 0), Vector2i(3, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(2, 1),
		Vector2i(3, 1), Vector2i(0, 2), Vector2i(3, 2)],
	LINSE: [Vector2i(1, 0), Vector2i(2, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(2, 1),
		Vector2i(3, 1), Vector2i(1, 2), Vector2i(2, 2)],
	RAMPE: [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(3, 0), Vector2i(0, 1),
		Vector2i(1, 1), Vector2i(2, 1), Vector2i(0, 2)],
	PFANNE: [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(0, 1), Vector2i(1, 1),
		Vector2i(2, 1), Vector2i(1, 2), Vector2i(1, 3)],
	PLATTE: [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(0, 1), Vector2i(1, 1),
		Vector2i(2, 1), Vector2i(0, 2), Vector2i(1, 2), Vector2i(2, 2)],
	BEIL: [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(3, 0), Vector2i(0, 1),
		Vector2i(1, 1), Vector2i(2, 1), Vector2i(3, 1), Vector2i(0, 2)],
	WAPPEN: [Vector2i(0, 0), Vector2i(2, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(2, 1),
		Vector2i(0, 2), Vector2i(1, 2), Vector2i(2, 2), Vector2i(1, 3)],
	SCHLUESSEL: [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(0, 1), Vector2i(2, 1),
		Vector2i(0, 2), Vector2i(1, 2), Vector2i(2, 2), Vector2i(1, 3)],
	DREIECK: [Vector2i(0, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(0, 2), Vector2i(1, 2),
		Vector2i(2, 2), Vector2i(0, 3), Vector2i(1, 3), Vector2i(2, 3), Vector2i(3, 3)],
	BRUECKE: [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(3, 0), Vector2i(0, 1),
		Vector2i(1, 1), Vector2i(2, 1), Vector2i(3, 1), Vector2i(0, 2), Vector2i(3, 2)],
	SCHAUFEL: [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(0, 1), Vector2i(1, 1),
		Vector2i(2, 1), Vector2i(0, 2), Vector2i(1, 2), Vector2i(2, 2), Vector2i(1, 3)],
	PORTAL: [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(3, 0), Vector2i(0, 1),
		Vector2i(3, 1), Vector2i(0, 2), Vector2i(3, 2), Vector2i(0, 3), Vector2i(3, 3)],
	SOCKEL: [Vector2i(1, 0), Vector2i(2, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(2, 1),
		Vector2i(3, 1), Vector2i(0, 2), Vector2i(1, 2), Vector2i(2, 2), Vector2i(3, 2)],
	SCHARTE: [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(3, 0), Vector2i(0, 1),
		Vector2i(1, 1), Vector2i(2, 1), Vector2i(3, 1), Vector2i(0, 2), Vector2i(1, 2), Vector2i(2, 2)],
	ZANGE: [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(0, 1), Vector2i(1, 1),
		Vector2i(2, 1), Vector2i(0, 2), Vector2i(1, 2), Vector2i(2, 2), Vector2i(0, 3), Vector2i(2, 3)],
	LUKE: [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(0, 1), Vector2i(2, 1),
		Vector2i(0, 2), Vector2i(1, 2), Vector2i(2, 2), Vector2i(0, 3), Vector2i(1, 3), Vector2i(2, 3)],
	KASKADE: [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(2, 1),
		Vector2i(0, 2), Vector2i(1, 2), Vector2i(2, 2), Vector2i(3, 2), Vector2i(2, 3), Vector2i(3, 3)],
	FLANKE: [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(3, 0), Vector2i(0, 1),
		Vector2i(1, 1), Vector2i(2, 1), Vector2i(3, 1), Vector2i(0, 2), Vector2i(1, 2), Vector2i(0, 3)],
	TAFEL: [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(3, 0), Vector2i(0, 1),
		Vector2i(1, 1), Vector2i(2, 1), Vector2i(3, 1), Vector2i(0, 2), Vector2i(1, 2), Vector2i(2, 2),
		Vector2i(3, 2)],
	ACHTECK: [Vector2i(1, 0), Vector2i(2, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(2, 1),
		Vector2i(3, 1), Vector2i(0, 2), Vector2i(1, 2), Vector2i(2, 2), Vector2i(3, 2), Vector2i(1, 3),
		Vector2i(2, 3)],
	AMBOSS: [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(3, 0), Vector2i(1, 1),
		Vector2i(2, 1), Vector2i(1, 2), Vector2i(2, 2), Vector2i(0, 3), Vector2i(1, 3), Vector2i(2, 3),
		Vector2i(3, 3)],
	LAWINE: [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(2, 1),
		Vector2i(0, 2), Vector2i(1, 2), Vector2i(2, 2), Vector2i(3, 2), Vector2i(1, 3), Vector2i(2, 3),
		Vector2i(3, 3)],
	SPORN: [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(3, 0), Vector2i(0, 1),
		Vector2i(1, 1), Vector2i(2, 1), Vector2i(3, 1), Vector2i(0, 2), Vector2i(1, 2), Vector2i(2, 2),
		Vector2i(3, 2), Vector2i(0, 3)],
	KIESEL: [Vector2i(1, 0), Vector2i(2, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(2, 1),
		Vector2i(3, 1), Vector2i(0, 2), Vector2i(1, 2), Vector2i(2, 2), Vector2i(3, 2), Vector2i(0, 3),
		Vector2i(1, 3), Vector2i(2, 3)],
	ZINNE: [Vector2i(0, 0), Vector2i(3, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(2, 1),
		Vector2i(3, 1), Vector2i(0, 2), Vector2i(1, 2), Vector2i(2, 2), Vector2i(3, 2), Vector2i(0, 3),
		Vector2i(1, 3), Vector2i(2, 3)],
	SCHLOSS: [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(3, 0), Vector2i(0, 1),
		Vector2i(1, 1), Vector2i(3, 1), Vector2i(0, 2), Vector2i(3, 2), Vector2i(0, 3), Vector2i(1, 3),
		Vector2i(2, 3), Vector2i(3, 3)],
	KRISTALL: [Vector2i(1, 0), Vector2i(2, 0), Vector2i(3, 0), Vector2i(0, 1), Vector2i(1, 1),
		Vector2i(2, 1), Vector2i(3, 1), Vector2i(0, 2), Vector2i(1, 2), Vector2i(2, 2), Vector2i(3, 2),
		Vector2i(0, 3), Vector2i(1, 3), Vector2i(2, 3)],
	KUPPEL: [Vector2i(1, 0), Vector2i(2, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(2, 1),
		Vector2i(3, 1), Vector2i(0, 2), Vector2i(1, 2), Vector2i(2, 2), Vector2i(3, 2), Vector2i(0, 3),
		Vector2i(1, 3), Vector2i(2, 3), Vector2i(3, 3)],
	SCHLITZ: [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(3, 0), Vector2i(0, 1),
		Vector2i(3, 1), Vector2i(0, 2), Vector2i(1, 2), Vector2i(2, 2), Vector2i(3, 2), Vector2i(0, 3),
		Vector2i(1, 3), Vector2i(2, 3), Vector2i(3, 3)],
	WANNE: [Vector2i(0, 0), Vector2i(3, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(2, 1),
		Vector2i(3, 1), Vector2i(0, 2), Vector2i(1, 2), Vector2i(2, 2), Vector2i(3, 2), Vector2i(0, 3),
		Vector2i(1, 3), Vector2i(2, 3), Vector2i(3, 3)],
	SIEB: [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(3, 0), Vector2i(0, 1),
		Vector2i(2, 1), Vector2i(3, 1), Vector2i(0, 2), Vector2i(1, 2), Vector2i(3, 2), Vector2i(0, 3),
		Vector2i(1, 3), Vector2i(2, 3), Vector2i(3, 3)],
	KERBE: [Vector2i(1, 0), Vector2i(2, 0), Vector2i(3, 0), Vector2i(0, 1), Vector2i(1, 1),
		Vector2i(2, 1), Vector2i(3, 1), Vector2i(0, 2), Vector2i(1, 2), Vector2i(2, 2), Vector2i(3, 2),
		Vector2i(0, 3), Vector2i(1, 3), Vector2i(2, 3), Vector2i(3, 3)],
	LUECKE: [Vector2i(0, 0), Vector2i(2, 0), Vector2i(3, 0), Vector2i(0, 1), Vector2i(1, 1),
		Vector2i(2, 1), Vector2i(3, 1), Vector2i(0, 2), Vector2i(1, 2), Vector2i(2, 2), Vector2i(3, 2),
		Vector2i(0, 3), Vector2i(1, 3), Vector2i(2, 3), Vector2i(3, 3)],
	NUT: [Vector2i(0, 0), Vector2i(1, 0), Vector2i(3, 0), Vector2i(0, 1), Vector2i(1, 1),
		Vector2i(2, 1), Vector2i(3, 1), Vector2i(0, 2), Vector2i(1, 2), Vector2i(2, 2), Vector2i(3, 2),
		Vector2i(0, 3), Vector2i(1, 3), Vector2i(2, 3), Vector2i(3, 3)],
	OESE: [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(3, 0), Vector2i(0, 1),
		Vector2i(2, 1), Vector2i(3, 1), Vector2i(0, 2), Vector2i(1, 2), Vector2i(2, 2), Vector2i(3, 2),
		Vector2i(0, 3), Vector2i(1, 3), Vector2i(2, 3), Vector2i(3, 3)],
	SIEGEL: [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(3, 0), Vector2i(0, 1),
		Vector2i(1, 1), Vector2i(2, 1), Vector2i(3, 1), Vector2i(0, 2), Vector2i(1, 2), Vector2i(2, 2),
		Vector2i(3, 2), Vector2i(0, 3), Vector2i(1, 3), Vector2i(2, 3), Vector2i(3, 3)],
}
const SHAPE_NAMES := {
	PUNKT: "Punkt", PAAR: "Paar", LINIE3: "Linie", WINKEL3: "Winkel", T4: "T-Stück", LINIE4: "Linie",
	KREUZ: "Kreuz", L5: "Haken", Y5: "Gabel", T5: "Anker", RING3: "Ring", QUADRAT: "Quadrat",
	S4: "Stufe", U5: "Bügel", ECKE5: "Ecke", RING4: "Rahmen", BARREN: "Barren",
	TREPPE4: "Treppe", BLITZ5: "Blitz",
	L4: "Stiefel", Z4: "Zacke", BLOCK6: "Block", KLAMMER: "Klammer", FAHNE: "Fahne", SCHLANGE:
	"Schlange", SCHWERT: "Schwert", HAMMER: "Hammer", KELCH: "Kelch", KEIL: "Keil", BOGEN: "Bogen",
	TRAEGER: "Träger", LINSE: "Linse", RAMPE: "Rampe", PFANNE: "Pfanne", PLATTE: "Platte", BEIL: "Beil",
	WAPPEN: "Wappen", SCHLUESSEL: "Schlüssel", DREIECK: "Dreieck", BRUECKE: "Brücke", SCHAUFEL:
	"Schaufel", PORTAL: "Portal", SOCKEL: "Sockel", SCHARTE: "Scharte", ZANGE: "Zange", LUKE: "Luke",
	KASKADE: "Kaskade", FLANKE: "Flanke", TAFEL: "Tafel", ACHTECK: "Achteck", AMBOSS: "Amboss", LAWINE:
	"Lawine", SPORN: "Sporn", KIESEL: "Kiesel", ZINNE: "Zinne", SCHLOSS: "Schloss", KRISTALL:
	"Kristall", KUPPEL: "Kuppel", SCHLITZ: "Schlitz", WANNE: "Wanne", SIEB: "Sieb", KERBE: "Kerbe",
	LUECKE: "Lücke", NUT: "Nut", OESE: "Öse", SIEGEL: "Siegel",
}
## GRÖSSENKLASSE nach Umriß: klein = höchstens 3 Zellen in 3 × 2, mittel = bis 3 × 3, groß = eine Seite 4.
const CLASS_KLEIN := "klein"
const CLASS_MITTEL := "mittel"
const CLASS_GROSS := "gross"
## Die Formen der MATERIAL-Stempel je Klasse (der Zug ist gleichverteilt).
const MATERIAL_SHAPES := {
	CLASS_KLEIN: [PUNKT, PAAR, LINIE3, WINKEL3],
	CLASS_MITTEL: [T4, KREUZ, T5, RING3, QUADRAT, S4, U5, ECKE5],
}
## Die Form eines Fixinhalts je Zellzahl (filled).
const FILL_SHAPES := {1: PUNKT, 2: PAAR, 3: LINIE3, 4: T4, 5: KREUZ}
## Kein Stempel ragt über dieses Quadrat: so groß sind die Raster der Paket-Fenster.
const MAX_SPAN := 4
## Ein Pfeil des Stempels zeigt in eine dieser Richtungen (im Bild des ungedrehten Stempels).
const DIRECTIONS: Array[Vector2i] = [Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1)]
## Ein Pfeil hebt die Nachbarseite nur, wenn seine Seite mehr Augen trägt.
const FIZZLE_LOW := "low"

## Das BRETT eines Blocks: Spalte = Würfel des Blocks, Reihe = Seite (S1..S6).
const BOARD_COLUMNS := 6
const BOARD_ROWS := 6
## Kein Feld (Pfeil ins Leere, ungültige Lage).
const NO_CELL := Vector2i(-1, -1)

## Stufe eines Stempels.
enum Tier { ONE, TWO, THREE }

@export var shape_id: String = PUNKT
@export var tier: int = Tier.ONE
## Je Zelle {at: Vector2i (Versatz in Ausgangslage), cell: StampNet-Zelle}.
@export var cells: Array[Dictionary] = []

static func make(shape: String, cell_list: Array, stamp_tier: int = Tier.ONE) -> BossStamp:
	var stamp := BossStamp.new()
	stamp.shape_id = shape
	stamp.tier = stamp_tier
	var offsets: Array = SHAPES.get(shape, SHAPES[PUNKT])
	for i in offsets.size():
		var cell: Dictionary = cell_list[i] if i < cell_list.size() else StampNet.value_cell(1)
		stamp.cells.append({"at": offsets[i], "cell": cell.duplicate()})
	return stamp

func size() -> int:
	return cells.size()

func cell_at(i: int) -> Dictionary:
	return cells[i]["cell"] if i >= 0 and i < cells.size() else {}

static func shape_class(shape: String) -> String:
	var offs: Array = SHAPES.get(shape, SHAPES[PUNKT])
	var box := Vector2i.ZERO
	for at: Vector2i in offs:
		box = Vector2i(maxi(box.x, at.x + 1), maxi(box.y, at.y + 1))
	if maxi(box.x, box.y) >= 4:
		return CLASS_GROSS
	if offs.size() <= 3 and mini(box.x, box.y) <= 2:
		return CLASS_KLEIN
	return CLASS_MITTEL

static var _by_size: Dictionary = {}

## Alle Formen mit genau count Zellen, in Tabellen-Reihenfolge.
static func shapes_of_size(count: int) -> Array:
	if _by_size.is_empty():
		for shape: String in SHAPES:
			var n := (SHAPES[shape] as Array).size()
			if not _by_size.has(n):
				_by_size[n] = []
			(_by_size[n] as Array).append(shape)
	return _by_size.get(count, [])

## Umriß des Stempels in Ausgangslage (Breite, Höhe).
func bounds() -> Vector2i:
	var high := Vector2i(-1, -1)
	for at in base_offsets():
		high = Vector2i(maxi(high.x, at.x), maxi(high.y, at.y))
	return high + Vector2i.ONE

## Teilen zwei Feldlisten ein Feld?
static func cells_overlap(a: Array[Vector2i], b: Array[Vector2i]) -> bool:
	for at in a:
		if b.has(at):
			return true
	return false

func base_offsets() -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for entry in cells:
		out.append(entry["at"])
	return out

## Versätze nach turns Vierteldrehungen im Uhrzeigersinn, auf (0,0) geschoben; Reihenfolge = Zellen.
func offsets(turns: int) -> Array[Vector2i]:
	return rotate_offsets(base_offsets(), turns)

static func rotate_offsets(list: Array[Vector2i], turns: int) -> Array[Vector2i]:
	var out: Array[Vector2i] = list.duplicate()
	for t in posmod(turns, 4):
		for i in out.size():
			out[i] = Vector2i(-out[i].y, out[i].x)
	if out.is_empty():
		return out
	var low := out[0]
	for v in out:
		low = Vector2i(mini(low.x, v.x), mini(low.y, v.y))
	for i in out.size():
		out[i] -= low
	return out

## Eine gedrehte Kopie (die Zellen behalten ihre Wirkung).
func rotated(turns: int) -> BossStamp:
	var copy := BossStamp.new()
	copy.shape_id = shape_id
	copy.tier = tier
	var turned := offsets(turns)
	for i in cells.size():
		var cell := (cells[i]["cell"] as Dictionary).duplicate()
		if cell.has("dir"):
			cell["dir"] = rotate_dir(cell["dir"], turns)
		copy.cells.append({"at": turned[i], "cell": cell})
	return copy

## Eine Richtung nach turns Vierteldrehungen im Uhrzeigersinn (wie rotate_offsets).
static func rotate_dir(dir: Vector2i, turns: int) -> Vector2i:
	var out := dir
	for t in posmod(turns, 4):
		out = Vector2i(-out.y, out.x)
	return out

## Je Zelle ihr Brettfeld (Spalte, Reihe), wenn Zelle cell auf (col, row) liegt und der
## Stempel um turns Vierteldrehungen gedreht ist; leer = ein Feld läge neben dem Brett.
func board_cells(col: int, row: int, cell: int, turns: int) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var offs := offsets(turns)
	if cell < 0 or cell >= offs.size():
		return out
	var anchor := Vector2i(col, row) - offs[cell]
	for off in offs:
		var at := anchor + off
		if not on_board(at):
			out.clear()
			return out
		out.append(at)
	return out

static func on_board(at: Vector2i) -> bool:
	return at.x >= 0 and at.x < BOARD_COLUMNS and at.y >= 0 and at.y < BOARD_ROWS

## Das Brettfeld, auf das der Pfeil der Zelle i in dieser Lage zeigt (NO_CELL = kein Pfeil,
## ungültige Lage oder neben dem Brett).
func board_pointer_target(col: int, row: int, cell: int, turns: int, i: int) -> Vector2i:
	var dir: Variant = cell_at(i).get("dir")
	if dir == null:
		return NO_CELL
	var at := board_cells(col, row, cell, turns)
	if i < 0 or i >= at.size():
		return NO_CELL
	var to: Vector2i = at[i] + rotate_dir(dir, turns)
	return to if on_board(to) else NO_CELL

## Alle gültigen Lagen {col, row, cell, turns, cells}; Zelle 0 ist der Anker, gleiche
## Feldmengen (symmetrische Formen) stehen nur einmal in der Liste.
func board_placements() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if cells.is_empty():
		return out
	var seen := {}
	for turns in 4:
		for row in BOARD_ROWS:
			for col in BOARD_COLUMNS:
				var at := board_cells(col, row, 0, turns)
				if at.is_empty():
					continue
				var key := str(at)
				if seen.has(key) and not _has_pointer():
					continue
				seen[key] = true
				out.append({"col": col, "row": row, "cell": 0, "turns": turns, "cells": at})
	return out

func _has_pointer() -> bool:
	for entry in cells:
		if (entry["cell"] as Dictionary).has("dir"):
			return true
	return false

## --- Die KARTEN-Stempel ---------------------------------------------------------
## Material je Seltenheit (Pack.RARITY_*): die Varianten [Klasse, Stufe, Spanne der Zellzahl].
const MATERIAL_RECIPES := [
	[[CLASS_KLEIN, 1, Vector2i(1, 3)]],
	[[CLASS_MITTEL, 1, Vector2i(4, 4)]],
	[[CLASS_MITTEL, 1, Vector2i(5, 8)]],
	[[CLASS_KLEIN, 2, Vector2i(1, 3)], [CLASS_MITTEL, 2, Vector2i(4, 8)]],
	[[CLASS_KLEIN, 3, Vector2i(1, 3)], [CLASS_MITTEL, 2, Vector2i(4, 8)]],
]

## Die drei PHÄNOTYPEN der Zahlen-Stempel: Breit deckt mehr Zellen mit weniger Augen, Hoch umgekehrt.
const PHENO_NORMAL := "normal"
const PHENO_BIG := "big"
const PHENO_TALL := "tall"
const PHENOTYPE_WEIGHTS := {PHENO_NORMAL: 60.0, PHENO_BIG: 20.0, PHENO_TALL: 20.0}
## Je Phänotyp und Seltenheit die Spannen: Augen je Zelle und Zellzahl (alles ungemessen).
const NUMBER_RECIPES := {
	PHENO_NORMAL: [
		{"magnitude": Vector2i(1, 3), "size": Vector2i(1, 3)},
		{"magnitude": Vector2i(2, 4), "size": Vector2i(2, 4)},
		{"magnitude": Vector2i(3, 6), "size": Vector2i(3, 6)},
		{"magnitude": Vector2i(6, 12), "size": Vector2i(5, 10)},
		{"magnitude": Vector2i(10, 20), "size": Vector2i(8, 16)},
	],
	PHENO_BIG: [
		{"magnitude": Vector2i(1, 1), "size": Vector2i(3, 5)},
		{"magnitude": Vector2i(1, 2), "size": Vector2i(4, 7)},
		{"magnitude": Vector2i(1, 3), "size": Vector2i(5, 9)},
		{"magnitude": Vector2i(3, 6), "size": Vector2i(8, 14)},
		{"magnitude": Vector2i(5, 10), "size": Vector2i(12, 16)},
	],
	PHENO_TALL: [
		{"magnitude": Vector2i(3, 6), "size": Vector2i(1, 1)},
		{"magnitude": Vector2i(5, 10), "size": Vector2i(1, 1)},
		{"magnitude": Vector2i(6, 12), "size": Vector2i(1, 2)},
		{"magnitude": Vector2i(12, 24), "size": Vector2i(2, 4)},
		{"magnitude": Vector2i(20, 40), "size": Vector2i(3, 6)},
	],
}
## Der AUSGLEICH: liegen die Augen über der Mitte ihrer Spanne, fällt eine große Zellzahl
## seltener (und umgekehrt). 0 = aus, 1 = das Beste aus beidem wäre unmöglich.
const BALANCE := 0.6

static func number_recipe(phenotype: String, card_rarity: int) -> Dictionary:
	var rows: Array = NUMBER_RECIPES.get(phenotype, NUMBER_RECIPES[PHENO_NORMAL])
	return rows[clampi(card_rarity, 0, rows.size() - 1)]

## Lage eines Werts in seiner Spanne: -1 unten, 0 Mitte, +1 oben.
static func deviation(value: int, span: Vector2i) -> float:
	if span.y <= span.x:
		return 0.0
	return (float(value) - float(span.x + span.y) * 0.5) / (float(span.y - span.x) * 0.5)

## Gewicht der Zellzahl size nach dem Ausgleich gegen die Abweichung der Augen.
static func size_weight(size: int, span: Vector2i, magnitude_dev: float) -> float:
	return 1.0 - BALANCE * magnitude_dev * deviation(size, span)

static func roll_phenotype(rng: RandomNumberGenerator = null) -> String:
	return StampNet._pick_weighted(PHENOTYPE_WEIGHTS, rng)

## Ein Zahlen-Stempel: erst die Augen, dann die Zellzahl mit Ausgleich, dann eine Form dieser Zellzahl.
static func roll_number(card_rarity: int, rng: RandomNumberGenerator = null, phenotype := "") -> BossStamp:
	var rec := number_recipe(phenotype if phenotype != "" else roll_phenotype(rng), card_rarity)
	var mags: Vector2i = rec["magnitude"]
	var sizes: Vector2i = rec["size"]
	var magnitude := StampNet._range(rng, mags.x, mags.y)
	var dev := deviation(magnitude, mags)
	var total := 0.0
	for n in range(sizes.x, sizes.y + 1):
		total += size_weight(n, sizes, dev)
	var roll := StampNet._roll_float(rng) * total
	var count := sizes.y
	for n in range(sizes.x, sizes.y + 1):
		roll -= size_weight(n, sizes, dev)
		if roll < 0.0:
			count = n
			break
	var shapes := shapes_of_size(count)
	var shape := String(shapes[StampNet._range(rng, 0, shapes.size() - 1)])
	var cell_list: Array[Dictionary] = []
	for i in count:
		cell_list.append(StampNet.value_cell(magnitude))
	return make(shape, cell_list)

## Stempel einer Regal-Karte: category ist die Engraving-Kategorie (Zahl, Material), rarity
## wählt das Rezept; ALLE Zellen tragen dieselbe EINE Wirkung. kind = Phänotyp bzw. Material
## (leer = gewürfelt).
static func roll_card(category: String, card_rarity: int, rng: RandomNumberGenerator = null, kind := "") -> BossStamp:
	if category != Engraving.CATEGORY_MATERIAL:
		return roll_number(card_rarity, rng, kind)
	var options: Array = MATERIAL_RECIPES[clampi(card_rarity, 0, MATERIAL_RECIPES.size() - 1)]
	var pick: Array = options[StampNet._range(rng, 0, options.size() - 1)]
	var span: Vector2i = pick[2]
	var shapes := (MATERIAL_SHAPES[String(pick[0])] as Array).filter(func(form: String) -> bool:
		var n := (SHAPES[form] as Array).size()
		return n >= span.x and n <= span.y)
	var shape := String(shapes[StampNet._range(rng, 0, shapes.size() - 1)])
	var cell := StampNet.material_cell(kind if kind != "" else StampNet._pick_material(rng), int(pick[1]))
	var cell_list: Array[Dictionary] = []
	for i in (SHAPES[shape] as Array).size():
		cell_list.append(cell.duplicate())
	return make(shape, cell_list)

## Eine Kopie mit extra Augen mehr je Zahl-Zelle.
func with_eyes(extra: int) -> BossStamp:
	var out := copy()
	for entry in out.cells:
		var cell: Dictionary = entry["cell"]
		if StampNet.kind_of(cell) == StampNet.KIND_VALUE:
			cell["value"] = int(cell["value"]) + extra
	return out

## Eine Form mit extra Zellen mehr, jede mit der Wirkung der ersten; über SHAPES hinaus bleibt der Stempel, wie er ist.
func grown(extra: int, rng: RandomNumberGenerator = null) -> BossStamp:
	var count := size() + extra
	var shapes := material_shapes_of_size(count)
	if extra <= 0 or shapes.is_empty():
		return self
	var cell_list: Array[Dictionary] = []
	for i in count:
		cell_list.append(cell_at(0))
	return make(String(shapes[StampNet._range(rng, 0, shapes.size() - 1)]), cell_list, tier)

## Die Material-Formen dieser Zellzahl; führt MATERIAL_SHAPES keine, alle.
static func material_shapes_of_size(count: int) -> Array:
	var out: Array = []
	for list: Array in MATERIAL_SHAPES.values():
		out.append_array(list.filter(func(shape: String) -> bool: return (SHAPES[shape] as Array).size() == count))
	return out if not out.is_empty() else shapes_of_size(count)

## Ein Faktor-Stempel (×2, ×4 auf den aktuellen Wert der Seite)?
func is_factor() -> bool:
	return StampNet.kind_of(cell_at(0)) == StampNet.KIND_FACTOR

## Tragen alle Zellen dieselbe Wirkung?
func uniform() -> bool:
	for entry in cells:
		if entry["cell"] != cells[0]["cell"]:
			return false
	return true

## Sonder-Wirkungen (Pfeil, Operator) gibt es nur einzellig; Faktoren auch auf zwei Zellen.
static func is_special_kind(kind: String) -> bool:
	return kind in [StampNet.KIND_POINTER, StampNet.KIND_OPERATOR]

## Der EINE Wert der Karte im Klartext: „+2 Augen“, „Rubin II“, „×2“, „Pfeil“ …
func value_word() -> String:
	var cell := cell_at(0)
	match StampNet.kind_of(cell):
		StampNet.KIND_VALUE:
			return "+%d Augen" % int(cell.get("value", 0))
		StampNet.KIND_FACTOR:
			return StampNet.factor_glyph(int(cell.get("value", 1)))
		StampNet.KIND_POINTER:
			return "Pfeil"
		StampNet.KIND_OPERATOR:
			return StampNet.operator_cell_title(cell)
	return cell_name(cell)

## Ein Stempel aus count Zellen derselben Wirkung (Fixinhalt); Form nach Zellzahl, höchstens fünf.
static func filled(cell: Dictionary, count := 1) -> BossStamp:
	var n := clampi(count, 1, 5)
	var cell_list: Array[Dictionary] = []
	for i in n:
		cell_list.append(cell)
	return make(String(FILL_SHAPES[n]), cell_list)

## Die Pfeil-Karte (Pointer): der Spieler dreht sie in die Richtung, die er will.
static func pointer_card(dir := Vector2i(1, 0)) -> BossStamp:
	return filled(pointer_cell(dir))

static func factor_card(factor := 2) -> BossStamp:
	return filled(StampNet.factor_cell(factor))

static func operator_card(op_id: String, digit := 0) -> BossStamp:
	return filled(StampNet.operator_cell(op_id, digit))

## Ein Pfeil des Stempels: hebt die Nachbarseite in Richtung dir auf die Augen seiner Seite.
static func pointer_cell(dir: Vector2i) -> Dictionary:
	return {"kind": StampNet.KIND_POINTER, "dir": dir}

func eye_total() -> int:
	var total := 0
	for entry in cells:
		var cell: Dictionary = entry["cell"]
		if StampNet.kind_of(cell) == StampNet.KIND_VALUE:
			total += int(cell.get("value", 0))
	return total

## Name einer Sonder-Zelle („Rubin“, „Rubin II“; "" für Augen).
static func cell_name(cell: Dictionary) -> String:
	match StampNet.kind_of(cell):
		StampNet.KIND_MATERIAL:
			var material := DieMaterial.by_id(String(cell.get("id", "")))
			return material.name_for(StampNet.cell_level(cell)) if material != null else ""
	return ""

## „3 Zellen · +10 Augen · Rubin“.
func summary() -> String:
	var parts: Array[String] = ["%d %s" % [size(), "Zelle" if size() == 1 else "Zellen"]]
	var eyes := eye_total()
	if eyes > 0:
		parts.append("+%d Augen" % eyes)
	for entry in cells:
		var name := cell_name(entry["cell"])
		if name != "":
			parts.append(name)
	return " · ".join(parts)

## Reine Werte für die Ansicht.
func view() -> Dictionary:
	var list: Array[Dictionary] = []
	for entry in cells:
		var cell: Dictionary = entry["cell"]
		var kind := StampNet.kind_of(cell)
		list.append({"at": entry["at"], "kind": kind,
			"value": int(cell.get("value", 0)) if kind == StampNet.KIND_VALUE else 0,
			"material": String(cell.get("id", "")) if kind == StampNet.KIND_MATERIAL else "",
			"level": StampNet.cell_level(cell) if kind == StampNet.KIND_MATERIAL else 0,
			"name": cell_name(cell)})
	return {"cells": list, "size": size(), "shape": shape_id,
		"shape_name": SHAPE_NAMES.get(shape_id, ""), "summary": summary(), "tier": tier}

func shape_name() -> String:
	return String(SHAPE_NAMES.get(shape_id, "Form"))

## Eine echte Kopie (Zellen samt Wirkung).
func copy() -> BossStamp:
	var out := BossStamp.new()
	out.shape_id = shape_id
	out.tier = tier
	for entry in cells:
		out.cells.append({"at": entry["at"], "cell": (entry["cell"] as Dictionary).duplicate(true)})
	return out

## Augen je Zelle (0 = keine Zahl-Wirkung).
func value() -> int:
	var cell := cell_at(0)
	return int(cell.get("value", 0)) if StampNet.kind_of(cell) == StampNet.KIND_VALUE else 0
