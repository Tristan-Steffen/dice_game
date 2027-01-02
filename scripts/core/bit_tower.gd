class_name BitTower
extends RefCounted
## EIN Turm aus Lampenreihen für eine Etappe, nach oben endlos. Eine Hand wird in die unterste hängende Reihe addiert; wird
## die Zahl so lang wie die Reihe, reißt sie ab, was darüber hinausgeht, läuft in der nächsten weiter. Rein: kennt GameRun
## nicht, die Beute der Reihen legt ihm jemand hin (lay). Lampe 0 ist die kleinste, ganz rechts.

## So viele Reihen liegen mindestens aus.
const AHEAD := 16
## Mehr bringt keine Hand: hält die Rechnung endlich und die Zahl der Reihen klein.
const MAX_POINTS := 1.0e150

## Lampen je Reihe und Beute je Reihe.
var width: int
var pieces: int
## Die hängenden Reihen, 0 = die unterste: {prizes: [{kind, tier}]}.
var rows: Array[Dictionary] = []
## Abgerissene Reihen; zugleich die laufende Nummer der untersten.
var torn := 0
## Die Zahl, die in der untersten Reihe brennt (ganz, kleiner als 2^(width − 1)).
var value := 0.0
## lay(nummer) -> Array[Dictionary]: die Beute der Reihe dieser laufenden Nummer.
var _lay := Callable()

func _init(lamps: int, prizes: int, lay := Callable()) -> void:
	width = maxi(1, lamps)
	pieces = prizes
	_lay = lay
	_fill()

## Unabhängige Kopie für Vorschauen: legt keine neuen Reihen aus.
func copy() -> BitTower:
	var out := BitTower.new(width, pieces)
	out.rows = rows.duplicate()
	out.torn = torn
	out.value = value
	return out

func _fill() -> void:
	while rows.size() < AHEAD:
		rows.append({"prizes": _lay.call(torn + rows.size()) if _lay.is_valid() else []})

## Länge einer Zahl in Lampen (0 = keine brennt).
static func length_of(number: float) -> int:
	if number < 1.0:
		return 0
	var n := int(floorf(log(number) / log(2.0)))
	# Der Logarithmus trifft Zweierpotenzen nicht genau.
	while pow(2.0, n) > number:
		n -= 1
	while pow(2.0, n + 1) <= number:
		n += 1
	return n + 1

## Je Lampe 0/1 der ersten width Lampen, die kleinste zuerst.
static func digits_of(number: float, lamps: int) -> PackedByteArray:
	var out := PackedByteArray()
	out.resize(lamps)
	var rest := floorf(number)
	for i in lamps:
		out[i] = int(fmod(rest, 2.0))
		rest = floorf(rest / 2.0)
	return out

static func lit_in(number: float, lamps: int) -> int:
	return digits_of(number, lamps).count(1)

## Die Punkte einer Hand, wie der Turm sie schreibt: ganz und endlich.
static func clean(points: float) -> float:
	return 0.0 if is_nan(points) else minf(floorf(maxf(0.0, points)), MAX_POINTS)

## Schreibt eine Hand. Der Beleg {points, before, after, torn, steps}; je Schritt {row (laufende Nummer), width, from, to
## (was diese Reihe danach zeigt), tears, lit (brennende Lampen), prizes}.
func write(points: float) -> Dictionary:
	points = clean(points)
	var before := value
	var size := pow(2.0, width)
	var rest := value + points
	var steps: Array[Dictionary] = []
	var from := value
	var torn_before := torn
	while true:
		var shown := fmod(rest, size)
		var tears := length_of(rest) >= width
		steps.append({"row": torn, "width": width, "from": from, "to": shown, "tears": tears,
			"lit": lit_in(shown, width), "prizes": rows[0]["prizes"]})
		if not tears:
			value = shown
			break
		rows.pop_front()
		torn += 1
		_fill()
		rest = floorf(rest / size)
		from = 0.0
		value = 0.0
		if rest <= 0.0:
			break
	return {"points": points, "before": before, "after": value, "torn": torn - torn_before, "steps": steps}

## Nimmt der angefangenen Reihe alles bis auf share ihrer Punkte; liefert, wie viele Lampen vorher brannten.
func darken(share := 0.0) -> int:
	var burned := lit_in(value, width)
	# 1 − (1 − 0,2) liegt knapp unter 0,2: ohne den Zuschlag blieben von 100 nur 19.
	value = minf(value, floorf(value * clampf(share, 0.0, 1.0) * (1.0 + 1.0e-12)))
	return burned

## Lampen, die der angefangenen Reihe bis zum Abriß fehlen.
func missing() -> int:
	return width - length_of(value)
