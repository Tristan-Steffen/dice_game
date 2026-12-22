class_name DieNet
## Das Kreuz des Würfelnetzes als EINE Quelle: Zelle (Spalte, Reihe) -> Seiten-Index.
## Das 2D-Netz (DieNetView) und der aufgeklappte Würfel (DieBloom) lesen beide hier.
##          [3]
##     [1]  [0]  [4]  [5]
##          [2]
## Die Mitte (Seite 0) liegt am aufgeklappten Würfel OBEN.

const LAYOUT := [
	[-1, 3, -1, -1],
	[1, 0, 4, 5],
	[-1, 2, -1, -1],
]
## Die SPALTE eines Würfels auf dem BRETT der Prägebank: Reihe r von oben trägt Seite
## LINE[r] (S1..S6 = Seite 0..5). BossStamp-Reihen sind Indizes in diese Liste.
const LINE := [0, 1, 2, 3, 4, 5]
const COLUMNS := 4
const ROWS := 3
const CENTER := Vector2i(1, 1)
## Die freie Ecke oben links: Fassung der Essenz bzw. Kanten-Chip.
const SOUL_CELL := Vector2i(0, 0)

## Zelle (Spalte, Reihe) einer Seite; (-1, -1) = keine.
static func cell_of(face: int) -> Vector2i:
	for row in LAYOUT.size():
		for col in (LAYOUT[row] as Array).size():
			if LAYOUT[row][col] == face:
				return Vector2i(col, row)
	return Vector2i(-1, -1)

## Seite einer Zelle; -1 = frei oder außerhalb.
static func face_at(cell: Vector2i) -> int:
	if cell.y < 0 or cell.y >= ROWS or cell.x < 0 or cell.x >= COLUMNS:
		return -1
	return int(LAYOUT[cell.y][cell.x])

## Die Scharnier-Kette: je Seite die Seite, an deren Kante sie hängt (Mitte: -1).
## Breitensuche über die Zell-Nachbarn ab der Mitte - eine Seite hängt an der ersten,
## die sie erreicht.
static func hinge_parent(face: int) -> int:
	var parents := hinge_parents()
	return int(parents.get(face, -1))

static func hinge_parents() -> Dictionary:
	var root := face_at(CENTER)
	var parents := {root: -1}
	var queue: Array[int] = [root]
	while not queue.is_empty():
		var at: int = queue.pop_front()
		var cell := cell_of(at)
		for step: Vector2i in [Vector2i(0, -1), Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, 1)]:
			var other := face_at(cell + step)
			if other < 0 or parents.has(other):
				continue
			parents[other] = at
			queue.append(other)
	return parents
