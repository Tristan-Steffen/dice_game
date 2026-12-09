class_name DieViewDress
extends RefCounted
## Reine Rechnungen der Chip-Fassungen um Würfelnetze (die Bauteile der Gleichung sind mit
## der Prägebank gestorben): Kreuz-Ursprung, Fenster und das Schneiden einer Platte.

## So hoch steht das Gehäuse eines Chips über dem Tisch.
const CHIP_HEIGHT := 0.14

## Der Ursprung eines Kreuzes im Rechteck seines Schirms (mittig).
static func net_origin(rect: Rect2, cell: float) -> Vector2:
	return rect.position + ((rect.size - DieNetView.net_size(cell)) * 0.5).max(Vector2.ZERO)

## rect ohne die Fenster, als Rechtecke (zeilenweise geschnitten).
static func cut_plate(rect: Rect2, holes: Array[Rect2]) -> Array[Rect2]:
	var ys: Array[float] = [rect.position.y, rect.end.y]
	for hole in holes:
		ys.append(clampf(hole.position.y, rect.position.y, rect.end.y))
		ys.append(clampf(hole.end.y, rect.position.y, rect.end.y))
	ys.sort()
	var out: Array[Rect2] = []
	for i in ys.size() - 1:
		var y0 := ys[i]
		var y1 := ys[i + 1]
		if y1 - y0 < 0.01:
			continue
		var mid := (y0 + y1) * 0.5
		var spans: Array[Rect2] = []
		for hole in holes:
			if hole.position.y < mid and hole.end.y > mid:
				spans.append(hole)
		spans.sort_custom(func(a: Rect2, b: Rect2) -> bool: return a.position.x < b.position.x)
		var x := rect.position.x
		for hole in spans:
			if hole.position.x > x + 0.01:
				out.append(Rect2(x, y0, hole.position.x - x, y1 - y0))
			x = maxf(x, hole.end.x)
		if rect.end.x > x + 0.01:
			out.append(Rect2(x, y0, rect.end.x - x, y1 - y0))
	return out

## Die Fenster einer Netz-Ansicht: die Ecke der Seele und die sechs Seiten.
static func net_holes(origin: Vector2, cell: float) -> Array[Rect2]:
	var holes: Array[Rect2] = [Rect2(origin, Vector2.ONE * cell)]
	for face in 6:
		holes.append(Rect2(origin + DieNetView.cell_position(face, cell), Vector2.ONE * cell))
	return holes
