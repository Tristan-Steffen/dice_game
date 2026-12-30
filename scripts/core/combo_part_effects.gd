class_name ComboPartEffects
## Wirkung der Module in den Steckplätzen der Kombinations-Reihen - rein und
## statisch, über die ComboPart-id verteilt. combo_parts ist Reihe -> Array
## (ComboPart oder null je Steckplatz); die Wertung fragt mit der Kombination.
## tier ist überall ComboRows.tier_of der Reihe, in der das Modul steckt.

const COUNTER_BASE_MULT := ComboPart.COUNTER_START
## Zehntel, sonst summieren sich Rundungsfehler in die Anzeige.
const RESONATOR_START_TENTHS := ComboPart.RESONATOR_START_TENTHS
## Was die Parallelschaltung je Zündung aus dem Speicher zieht.
const CIRCUIT_ENERGY := 1

## Der ganzzahlige Wert eines Moduls in seiner Reihe.
static func whole(part: ComboPart, tier: int) -> int:
	return roundi(part.value_at(part.level, tier))

## Die Steckplätze einer Reihe ([] = keine Belegung).
static func row_sockets(combo_parts: Dictionary, row: int) -> Array:
	var sockets = combo_parts.get(row, [])
	return sockets if sockets is Array else []

## Die Steckplätze, die eine Kombination bedienen: die ihrer Reihe.
static func chip(combo_parts: Dictionary, key: String) -> Array:
	return row_sockets(combo_parts, ComboRows.row_of(key))

## Module, die am Meisterschritt auch in der Reihe darunter zählen (die unterste: in der darüber).
const NEIGHBOUR_PARTS: Array[String] = [ComboPart.SOLDER_JOINT, ComboPart.SERIES_RESISTOR, ComboPart.COIN_VALIDATOR,
	ComboPart.RELAY, ComboPart.OUTPUT_STAGE]

static func neighbour_of(row: int) -> int:
	return row + 1 if row + 1 < ComboRows.ROWS else row - 1

## Wo die GÄSTE einer Reihe wirklich stecken: Vector2i(Reihe, Steckplatz), in der Folge ihrer Gast-Plätze.
static func guest_homes(combo_parts: Dictionary, row: int, paths: Dictionary) -> Array[Vector2i]:
	var homes: Array[Vector2i] = []
	for home in ComboRows.ROWS:
		if neighbour_of(home) != row:
			continue
		var sockets := row_sockets(combo_parts, home)
		for slot in sockets.size():
			if sockets[slot] != null and NEIGHBOUR_PARTS.has(sockets[slot].id) \
					and ItemPath.mastered(paths, ItemPath.part(sockets[slot].id)):
				homes.append(Vector2i(home, slot))
	return homes

## Die Belegung, mit der gewertet wird: Gäste hinter den Steckplätzen ihrer Nachbarreihe, als eigene Exemplare
## (merged_chip stellt jedes auf seine Reihe). Ohne Gast dieselbe Belegung.
static func with_guests(combo_parts: Dictionary, paths: Dictionary) -> Dictionary:
	if not NEIGHBOUR_PARTS.any(func(id: String) -> bool: return ItemPath.mastered(paths, ItemPath.part(id))):
		return combo_parts
	var out := combo_parts.duplicate()
	for row in ComboRows.ROWS:
		var homes := guest_homes(combo_parts, row, paths)
		if homes.is_empty():
			continue
		var sockets := row_sockets(combo_parts, row).duplicate()
		sockets.resize(ComboRows.SLOTS_PER_ROW)
		for home in homes:
			sockets.append((combo_parts[home.x][home.y] as ComboPart).instantiate())
		out[row] = sockets
	return out

## Gesteckte Teile einer Reihe, Körper statt Stufen (Acetylen, Schneidbrenner, Hitzewarnung).
static func part_count(sockets: Array) -> int:
	var count := 0
	for part in sockets:
		if part != null:
			count += 1
	return count

## Kopplung: jedes andere Modul ihrer Reihe zählt einmal mehr; je Reihe wirkt höchstens eine.
static func weight(sockets: Array, part: ComboPart) -> int:
	if part == null or part.id == ComboPart.COUPLING:
		return 1
	return 2 if has_part(sockets, ComboPart.COUPLING) else 1

## Die Wirk-Liste einer Reihe: jedes Modul so oft, wie es zählt (Kopplung), und auf seine Reihe gestellt. Die Energie
## speist die Parallelschaltungen der Reihe nach, je Zählung einmal; eine ohne Energie fällt als null aus
## (energy < 0 = unbegrenzt).
static func merged_chip(sockets: Array, tier: int, energy: int = -1) -> Array:
	var budget := energy
	var merged: Array = []
	for part in sockets:
		if part != null:
			part.tier = tier
		for _n in weight(sockets, part):
			var fires: ComboPart = part
			if part != null and part.id == ComboPart.PARALLEL_CIRCUIT and budget >= 0:
				if budget < CIRCUIT_ENERGY:
					fires = null
				else:
					budget -= CIRCUIT_ENERGY
			merged.append(fires)
	return merged

## Parallel zu merged_chip: der Steckplatz jedes Eintrags.
static func merged_slots(sockets: Array) -> Array[int]:
	var slots: Array[int] = []
	for slot in sockets.size():
		for _n in weight(sockets, sockets[slot]):
			slots.append(slot)
	return slots

## Energie, die die gespeisten Parallelschaltungen ziehen.
static func circuit_cost(merged: Array) -> int:
	return CIRCUIT_ENERGY * count_of(merged, ComboPart.PARALLEL_CIRCUIT)

## Kombinationen, deren Reihe einen Nebenschluss trägt.
static func shunted_keys(combo_parts: Dictionary) -> Array[String]:
	var keys: Array[String] = []
	for key: String in DiceScoring.HAND_PRIORITY:
		if has_part(chip(combo_parts, key), ComboPart.SHUNT):
			keys.append(key)
	return keys

static func has_part(sockets: Array, part_id: String) -> bool:
	return count_of(sockets, part_id) > 0

static func count_of(sockets: Array, part_id: String) -> int:
	var count := 0
	for part in sockets:
		if part != null and part.id == part_id:
			count += 1
	return count

## Punkte (x) und Mult (y) eines Kombi-Teils, einmal gezählt. sockets = seine eigene Reihe
## (Reihenklemme), first_hand und combo_dice = DiceScoring.starter_fires und die Kombinationswürfel (Anlasser).
static func combo_values(part: ComboPart, tier: int, sockets: Array = [], first_hand: bool = false, combo_dice: int = 0) -> Vector2i:
	match part.id:
		ComboPart.SERIES_TERMINAL:
			return Vector2i(0, whole(part, tier) * part_count(sockets))
		ComboPart.STARTER:
			return Vector2i(0, whole(part, tier) * combo_dice if first_hand else 0)
		ComboPart.COUNTER:
			return Vector2i(0, COUNTER_BASE_MULT + maxi(0, part.counter))
	return Vector2i.ZERO

## Um wie viel der Zähler eines Moduls in seiner Reihe je Wertung steigt (Zählwerk in Mult, Schwingkreis in Zehnteln).
static func growth_of(part: ComboPart, tier: int) -> int:
	match part.id:
		ComboPart.COUNTER:
			return whole(part, tier)
		ComboPart.RESONATOR:
			return roundi(part.value_at(part.level, tier) * 10.0)
	return 0

## Kombi-Schritte einer Reihe in Steckplatz-Reihenfolge, je Zählung eines Teils einer (die
## Kopplung wiederholt): {row, slot, id, level, points, mult}. Teile ohne Beitrag fehlen.
static func combo_steps(combo_parts: Dictionary, row: int, first_hand: bool = false, combo_dice: int = 0) -> Array[Dictionary]:
	var steps: Array[Dictionary] = []
	var sockets := row_sockets(combo_parts, row)
	for slot in sockets.size():
		var part: ComboPart = sockets[slot]
		if part == null or part.phase != ComboPart.PHASE_COMBO:
			continue
		var values := combo_values(part, ComboRows.tier_of(row), sockets, first_hand, combo_dice)
		if values == Vector2i.ZERO:
			continue
		for _n in weight(sockets, part):
			steps.append({"row": row, "slot": slot, "id": part.id, "level": part.level,
				"points": values.x, "mult": values.y})
	return steps

## Was die Kombination sicher bringt: Grundwert plus die festen Kombi-Teile ihrer Reihe (Punkte, Mult).
static func display_values(combo_parts: Dictionary, key: String) -> Vector2i:
	var points := DiceScoring.points_for(key)
	var mult := DiceScoring.mult_for(key)
	for step in combo_steps(combo_parts, ComboRows.row_of(key)):
		points += int(step["points"])
		mult += int(step["mult"])
	return Vector2i(points, mult)

## display_values als [Punkte, Mult].
static func display_score(combo_parts: Dictionary, key: String) -> PackedFloat64Array:
	var plain := Vector2i(DiceScoring.points_for(key), DiceScoring.mult_for(key))
	var parts := display_values(combo_parts, key) - plain
	return PackedFloat64Array([plain.x + float(parts.x), plain.y + float(parts.y)])

## Kopf (x) und Schluss (y) der KOMBINATION in der Zählreihe (-1 = keine).
static func combo_ends(order: Array[int], combination: Array[int]) -> Vector2i:
	var walk: Array[int] = []
	for i in order:
		if combination.has(i) and not walk.has(i):
			walk.append(i)
	for i in combination:
		if not walk.has(i):
			walk.append(i)
	if walk.is_empty():
		return Vector2i(-1, -1)
	return Vector2i(walk[0], walk[walk.size() - 1])

## Würfel-Achse: Relais auf dem Kopf, Endstufe auf dem Schluss der Kombination. Ein Einzelwürfel ist Kopf und
## Schluss und bekommt beides. Nebenschlüsse nennen ALLE Auslösungen der übrigen Würfel, die erste zählt der Aufrufer.
static func die_retriggers(sockets: Array, i: int, head: int, tail: int, in_combination: bool = false) -> int:
	var extra := 0
	var shunted := 0
	for part in sockets:
		if part == null:
			continue
		if part.id == ComboPart.RELAY and i == head and head >= 0 \
				or part.id == ComboPart.OUTPUT_STAGE and i == tail and tail >= 0 \
				or part.id == ComboPart.PARALLEL_CIRCUIT and in_combination:
			extra += whole(part, part.tier)
		elif part.id == ComboPart.SHUNT and not in_combination:
			shunted += whole(part, part.tier)
	return extra + maxi(shunted - 1, 0)

## Punkte je Zündung eines Kombinationswürfels (Vorwiderstand).
static func firing_base(sockets: Array, in_combination: bool) -> int:
	if not in_combination:
		return 0
	var base := 0
	for part in sockets:
		if part != null and part.id == ComboPart.SERIES_RESISTOR:
			base += whole(part, part.tier)
	return base

## Mult je Zündung eines Kombinationswürfels (Lötpunkt).
static func firing_mult(sockets: Array, in_combination: bool) -> float:
	if not in_combination:
		return 0.0
	var mult := 0.0
	for part in sockets:
		if part != null and part.id == ComboPart.SOLDER_JOINT:
			mult += part.value_at(part.level, part.tier)
	return mult

## [Punkte, Mult], die eine Zündung aus der Wirk-Liste holt: dieselbe Rechnung für Wertung und Anzeige am Modul.
static func firing_share(sockets: Array, in_combination: bool) -> PackedFloat64Array:
	return PackedFloat64Array([float(firing_base(sockets, in_combination)),
		float(firing_mult(sockets, in_combination))])

## Steckplätze, die an dieser Zündung etwas beitragen - der Blitz am Platz.
static func firing_slots(sockets: Array, in_combination: bool) -> Array[int]:
	var slots: Array[int] = []
	if not in_combination:
		return slots
	for slot in sockets.size():
		var part: ComboPart = sockets[slot]
		if part == null:
			continue
		if part.id == ComboPart.SERIES_RESISTOR or part.id == ComboPart.SOLDER_JOINT:
			slots.append(slot)
	return slots

## Krit-Schritte nach allen Würfeln, je Zählung eines Teils einer: {slot, id, level, crit_x}.
static func crit_steps(sockets: Array, tier: int) -> Array[Dictionary]:
	var steps: Array[Dictionary] = []
	for slot in sockets.size():
		var part: ComboPart = sockets[slot]
		if part == null:
			continue
		var crit := 1.0
		match part.id:
			ComboPart.AMPLIFIER_TUBE, ComboPart.HIGH_VOLTAGE_TUBE:
				crit = part.value_at(part.level, tier)
			ComboPart.RESONATOR:
				crit = resonator_crit(part)
			ComboPart.AFTERBURNER:
				if part.counter > 0:
					crit = part.value_at(part.level, tier)
		if is_equal_approx(crit, 1.0):
			continue
		for _n in weight(sockets, part):
			steps.append({"slot": slot, "id": part.id, "level": part.level, "crit_x": crit})
	return steps

## Der Schwingkreis wächst mit seinem Zähler; er reist beim Umstecken mit.
static func resonator_crit(part: ComboPart) -> float:
	return float(RESONATOR_START_TENTHS + maxi(0, part.counter)) / 10.0

## Geld je Wertung (Münzprüfer), sockets = eine Reihe.
static func scoring_money(sockets: Array, tier: int) -> int:
	var money := 0
	for part in merged_chip(sockets, tier):
		if part != null and part.id == ComboPart.COIN_VALIDATOR:
			money += whole(part, tier)
	return money

## Energie je Wertung (Stromabnehmer), sockets = die Wirk-Liste (merged_chip).
static func scoring_energy(sockets: Array) -> int:
	var energy := 0
	for part in sockets:
		if part != null and part.id == ComboPart.POWER_PICKUP:
			energy += whole(part, part.tier)
	return energy

## Trägt die Wirk-Liste irgendein Teil, das in der Würfelphase wirkt?
static func has_die_parts(sockets: Array) -> bool:
	for part in sockets:
		if part != null and part.phase == ComboPart.PHASE_DIE:
			return true
	return false
