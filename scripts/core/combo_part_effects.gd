class_name ComboPartEffects
## Wirkung der Module in den Steckplätzen der Kombinations-Reihen - rein und
## statisch, über die ComboPart-id verteilt. combo_parts ist Reihe -> Array
## (ComboPart oder null je Steckplatz); die Wertung fragt mit der Kombination.
## factor ist überall ComboRows.factor_of der Reihe, in der das Modul steckt.

const COUNTER_BASE_MULT := 1
## Zehntel, sonst summieren sich Rundungsfehler in die Anzeige.
const RESONATOR_START_TENTHS := 11
## Was die Parallelschaltung je Zündung aus dem Speicher zieht.
const CIRCUIT_ENERGY := 1

## Der Wert eines Moduls aus seiner Stufen-Tabelle, in Reihe 1.
static func at_level(table: Array, part: ComboPart) -> Variant:
	return table[clampi(part.level, 1, table.size()) - 1]

## Die Steckplätze einer Reihe ([] = keine Belegung).
static func row_sockets(combo_parts: Dictionary, row: int) -> Array:
	var sockets = combo_parts.get(row, [])
	return sockets if sockets is Array else []

## Die Steckplätze, die eine Kombination bedienen: die ihrer Reihe.
static func chip(combo_parts: Dictionary, key: String) -> Array:
	return row_sockets(combo_parts, ComboRows.row_of(key))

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

## Die Wirk-Liste einer Reihe: jedes Modul so oft, wie es zählt (Kopplung), je Zählung factor-mal. Was addiert, ist damit
## vervielfacht. Die Energie speist die Parallelschaltungen der Reihe nach, je Zählung einmal; eine ohne Energie
## fällt als null aus (energy < 0 = unbegrenzt).
static func merged_chip(sockets: Array, factor: int, energy: int = -1) -> Array:
	var budget := energy
	var merged: Array = []
	for part in sockets:
		for _n in weight(sockets, part):
			var fires: ComboPart = part
			if part != null and part.id == ComboPart.PARALLEL_CIRCUIT and budget >= 0:
				if budget < CIRCUIT_ENERGY:
					fires = null
				else:
					budget -= CIRCUIT_ENERGY
			for _f in factor:
				merged.append(fires)
	return merged

## Parallel zu merged_chip: der Steckplatz jedes Eintrags.
static func merged_slots(sockets: Array, factor: int) -> Array[int]:
	var slots: Array[int] = []
	for slot in sockets.size():
		for _n in weight(sockets, sockets[slot]) * factor:
			slots.append(slot)
	return slots

## Energie, die die gespeisten Parallelschaltungen ziehen.
@warning_ignore("integer_division")
static func circuit_cost(merged: Array, factor: int) -> int:
	return CIRCUIT_ENERGY * count_of(merged, ComboPart.PARALLEL_CIRCUIT) / factor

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
## (Reihenklemme), first_hand und combo_dice = erste Hand der Etappe und ihre Kombinationswürfel (Anlasser).
static func combo_values(part: ComboPart, factor: int, sockets: Array = [], first_hand: bool = false, combo_dice: int = 0) -> Vector2i:
	match part.id:
		ComboPart.SERIES_TERMINAL:
			var count := part_count(sockets) * factor
			return Vector2i(int(at_level(ComboPart.SERIES_TERMINAL_POINTS, part)) * count, int(at_level(ComboPart.SERIES_TERMINAL_MULT, part)) * count)
		ComboPart.STARTER:
			return Vector2i(0, int(at_level(ComboPart.STARTER_MULT, part)) * combo_dice * factor if first_hand else 0)
		ComboPart.COUNTER:
			return Vector2i(0, COUNTER_BASE_MULT + maxi(0, part.counter))
	return Vector2i.ZERO

## Um wie viel der Zähler eines Moduls in seiner Reihe je Wertung steigt (Zählwerk in Mult, Schwingkreis in Zehnteln).
static func growth_of(part: ComboPart, factor: int) -> int:
	match part.id:
		ComboPart.COUNTER:
			return int(at_level(ComboPart.COUNTER_GROWTH, part)) * factor
		ComboPart.RESONATOR:
			return roundi(ComboPart.RESONATOR_GROWTH * 10.0) * factor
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
		var values := combo_values(part, ComboRows.factor_of(row), sockets, first_hand, combo_dice)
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

## Würfel-Achse: Relais auf dem Kopf, Endstufe auf dem Schluss der Kombination, Nebenschluss
## neben ihr. Ein Einzelwürfel ist Kopf und Schluss und bekommt beides.
static func die_retriggers(sockets: Array, i: int, head: int, tail: int, in_combination: bool = false) -> int:
	var extra := 0
	for part in sockets:
		if part == null:
			continue
		if part.id == ComboPart.RELAY and i == head and head >= 0:
			extra += int(at_level(ComboPart.RELAY_RETRIGGERS, part))
		elif part.id == ComboPart.OUTPUT_STAGE and i == tail and tail >= 0:
			extra += int(at_level(ComboPart.OUTPUT_STAGE_RETRIGGERS, part))
		elif part.id == ComboPart.PARALLEL_CIRCUIT and in_combination:
			extra += ComboPart.PARALLEL_RETRIGGERS
		elif part.id == ComboPart.SHUNT and not in_combination:
			extra += int(at_level(ComboPart.SHUNT_RETRIGGERS, part))
	return extra

## Punkte je Zündung eines Kombinationswürfels (Vorwiderstand).
static func firing_base(sockets: Array, in_combination: bool) -> int:
	if not in_combination:
		return 0
	var base := 0
	for part in sockets:
		if part != null and part.id == ComboPart.SERIES_RESISTOR:
			base += int(at_level(ComboPart.SERIES_RESISTOR_POINTS, part))
	return base

## Mult je Zündung eines Kombinationswürfels (Lötpunkt).
static func firing_mult(sockets: Array, in_combination: bool) -> float:
	if not in_combination:
		return 0.0
	var mult := 0.0
	for part in sockets:
		if part != null and part.id == ComboPart.SOLDER_JOINT:
			mult += float(at_level(ComboPart.SOLDER_JOINT_MULT, part))
	return mult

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
static func crit_steps(sockets: Array, factor: int) -> Array[Dictionary]:
	var steps: Array[Dictionary] = []
	for slot in sockets.size():
		var part: ComboPart = sockets[slot]
		if part == null:
			continue
		var crit := 1.0
		match part.id:
			ComboPart.AMPLIFIER_TUBE:
				crit = part.in_row([ComboPart.AMPLIFIER_TUBE_CRIT], 1, factor)
			ComboPart.HIGH_VOLTAGE_TUBE:
				crit = part.in_row([ComboPart.HIGH_VOLTAGE_TUBE_CRIT], 1, factor)
			ComboPart.RESONATOR:
				crit = resonator_crit(part)
			ComboPart.AFTERBURNER:
				if part.counter > 0:
					crit = part.in_row([ComboPart.AFTERBURNER_CRIT], 1, factor)
		if is_equal_approx(crit, 1.0):
			continue
		for _n in weight(sockets, part):
			steps.append({"slot": slot, "id": part.id, "level": part.level, "crit_x": crit})
	return steps

## Der Schwingkreis wächst mit seinem Zähler; er reist beim Umstecken mit.
static func resonator_crit(part: ComboPart) -> float:
	return float(RESONATOR_START_TENTHS + maxi(0, part.counter)) / 10.0

## Geld je Wertung (Münzprüfer), sockets = eine Reihe.
static func scoring_money(sockets: Array, factor: int) -> int:
	var money := 0
	for part in merged_chip(sockets, factor):
		if part != null and part.id == ComboPart.COIN_VALIDATOR:
			money += int(at_level(ComboPart.COIN_VALIDATOR_MONEY, part))
	return money

## Energie je Wertung (Stromabnehmer), sockets = die Wirk-Liste (merged_chip).
static func scoring_energy(sockets: Array) -> int:
	var energy := 0
	for part in sockets:
		if part != null and part.id == ComboPart.POWER_PICKUP:
			energy += int(at_level(ComboPart.POWER_PICKUP_ENERGY, part))
	return energy

## Trägt die Wirk-Liste irgendein Teil, das in der Würfelphase wirkt?
static func has_die_parts(sockets: Array) -> bool:
	for part in sockets:
		if part != null and part.phase == ComboPart.PHASE_DIE:
			return true
	return false
