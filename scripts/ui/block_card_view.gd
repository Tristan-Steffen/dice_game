class_name BlockCardView
extends RefCounted
## Die BLOCK-RECHNUNG (rein, statisch): je END-ZIFFER, wie oft und auf wie vielen Würfeln
## sie im Block steht, Augen, Schnitt und die Zahl der Seelen, Materialien und Runen. Ihre
## Ansicht ist die Zusammenfassung der Auslage (BlockSummaryView).

# --- Die reine Rechnung --------------------------------------------------------

## Je END-ZIFFER, die vorkommt (aufsteigend), eine Zeile [Ziffer, [Anzahl je Sitz]]: wie
## viele Seiten des Würfels sie tragen, -1 = leerer Sitz. 12 zählt als 2.
static func digit_matrix(dice: Array) -> Array:
	var present := {}
	for die in dice:
		if die != null:
			for value: int in (die as DieDefinition).faces:
				present[absi(value) % 10] = true
	var digits := present.keys()
	digits.sort()
	var out := []
	for digit: int in digits:
		var counts: Array[int] = []
		for die in dice:
			counts.append(-1 if die == null else _count(die as DieDefinition, digit))
		out.append([digit, counts])
	return out

static func _count(def: DieDefinition, digit: int) -> int:
	var count := 0
	for value: int in def.faces:
		if absi(value) % 10 == digit:
			count += 1
	return count

## Wie viele Seiten des ganzen Blocks die End-Ziffer d tragen.
static func digit_total(dice: Array, d: int) -> int:
	var total := 0
	for die in dice:
		if die != null:
			total += _count(die as DieDefinition, d)
	return total

## Wie viele Würfel des Blocks die End-Ziffer d mindestens einmal tragen.
static func dice_with(dice: Array, d: int) -> int:
	var count := 0
	for die in dice:
		if die != null and _count(die as DieDefinition, d) > 0:
			count += 1
	return count

## Die Würfel des Blocks (ohne leere Sitze).
static func die_count(dice: Array) -> int:
	var count := 0
	for die in dice:
		if die != null:
			count += 1
	return count

## Die Ziffer, die die meisten Würfel tragen (bei Gleichstand die mit mehr Seiten, dann die
## höhere): "6 / 6 Würfel mit 4" ("" = leerer Block).
static func best_share(dice: Array) -> String:
	var best := -1
	for row: Array in digit_matrix(dice):
		var digit := int(row[0])
		if best < 0 or _ranks_above(dice, digit, best):
			best = digit
	if best < 0:
		return ""
	return "%d / %d Würfel mit %d" % [dice_with(dice, best), die_count(dice), best]

static func _ranks_above(dice: Array, a: int, b: int) -> bool:
	var wa := dice_with(dice, a)
	var wb := dice_with(dice, b)
	if wa != wb:
		return wa > wb
	var ta := digit_total(dice, a)
	var tb := digit_total(dice, b)
	return ta > tb if ta != tb else a > b

## Die Augen aller Seiten des Blocks.
static func eye_total(dice: Array) -> int:
	var total := 0
	for die in dice:
		if die != null:
			for value: int in (die as DieDefinition).faces:
				total += value
	return total

## Der Schnitt je Seite in Worten ("3,7").
static func average_text(dice: Array) -> String:
	var faces := 0
	for die in dice:
		if die != null:
			faces += (die as DieDefinition).faces.size()
	var avg := float(eye_total(dice)) / float(maxi(faces, 1))
	if is_equal_approx(avg, roundf(avg)):
		return str(int(roundf(avg)))
	return ("%.1f" % avg).replace(".", ",")

## Die Würfel mit Seele, die Seiten mit Material und die Runen des Blocks: [Seelen, Material, Runen].
static func trait_counts(dice: Array) -> Array[int]:
	var out: Array[int] = [0, 0, 0]
	for die in dice:
		var def := die as DieDefinition
		if def == null:
			continue
		if def.essence_id != "":
			out[0] += 1
		for face in def.faces.size():
			if def.materials[face] != "":
				out[1] += 1
			out[2] += def.runes_on(face).size()
	return out

## Die Zeile „Seelen n · Material n · Runen n“.
static func trait_line(dice: Array) -> String:
	var counts := trait_counts(dice)
	return "Seelen %d · Material %d · Runen %d" % [counts[0], counts[1], counts[2]]

## Die Ziffer, die die meisten Würfel tragen (-1 = leerer Block) - dieselbe Wahl wie best_share.
static func best_digit(dice: Array) -> int:
	var best := -1
	for row: Array in digit_matrix(dice):
		var digit := int(row[0])
		if best < 0 or _ranks_above(dice, digit, best):
			best = digit
	return best
