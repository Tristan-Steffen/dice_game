class_name ComboPartEffects
## Wirkung der Module an den Kombinationen - rein und statisch, über die ComboPart-id verteilt. combo_parts ist
## Reihe -> Array (ComboPart oder null je Platz). Gewertet wird mit lit, den GETROFFENEN Steckplätzen: zwölf Einträge
## nach Platten-Index (ComboRows.ORDER), ohne Licht null. lit_sockets stellt jedes Modul auf die Ebene seines Platzes.

const COUNTER_BASE_MULT := ComboPart.COUNTER_START
## Zehntel, sonst summieren sich Rundungsfehler in die Anzeige.
const RESONATOR_START_TENTHS := ComboPart.RESONATOR_START_TENTHS
## Was die Parallelschaltung je Zündung aus dem Speicher zieht.
const CIRCUIT_ENERGY := 1
## Module, die am Meisterschritt auch zählen, wenn das Licht direkt unter ihrer Platte beginnt (geparkt).
const NEIGHBOUR_PARTS: Array[String] = [ComboPart.SOLDER_JOINT, ComboPart.SERIES_RESISTOR, ComboPart.COIN_VALIDATOR,
	ComboPart.RELAY, ComboPart.OUTPUT_STAGE]

## Der ganzzahlige Wert eines Moduls auf seiner Ebene.
static func whole(part: ComboPart, tier: int) -> int:
	return roundi(part.value_at(part.level, tier))

## Das Modul einer Kombination (null = leerer Platz).
static func part_at(combo_parts: Dictionary, key: String) -> ComboPart:
	var home := ComboRows.home_of(key)
	var sockets: Array = combo_parts.get(home.x, [])
	return sockets[home.y] if home.y >= 0 and home.y < sockets.size() else null

## Was das Licht ab der Kombination start trifft.
static func lit_sockets(combo_parts: Dictionary, start: String, paths: Dictionary = {}) -> Array:
	var lit: Array = []
	lit.resize(ComboRows.SLOTS)
	if combo_parts.is_empty():
		return lit
	var plates := ComboRows.lit_from(start)
	for index in ComboRows.SLOTS:
		var plate := ComboRows.ORDER[index]
		var part := part_at(combo_parts, plate)
		if part != null and (plates.has(plate) or _reaches_down(part, plate, start, paths)):
			part.tier = ComboRows.tier_of(ComboRows.row_of(plate))
			lit[index] = part
	return lit

static func _reaches_down(part: ComboPart, plate: String, start: String, paths: Dictionary) -> bool:
	return not paths.is_empty() and NEIGHBOUR_PARTS.has(part.id) and (ComboRows.FALLS.get(plate, []) as Array).has(start) \
		and ItemPath.mastered(paths, ItemPath.part(part.id))

## Gesteckte Teile, Körper statt Stufen (Reihenklemme, Acetylen, Schneidbrenner).
static func part_count(sockets: Array) -> int:
	return sockets.size() - sockets.count(null)

## Kopplung: jedes getroffene Modul UNTER ihr, in ihrem Teil der Pyramide, zählt doppelt, nie öfter.
static func weight(lit: Array, index: int) -> int:
	var part: ComboPart = lit[index]
	if part == null or part.id == ComboPart.COUPLING:
		return 1
	for above in index:
		if lit[above] != null and lit[above].id == ComboPart.COUPLING \
				and ComboRows.lit_from(ComboRows.ORDER[above]).has(ComboRows.ORDER[index]):
			return 2
	return 1

## Die WIRK-LISTE: jedes getroffene Modul so oft, wie es zählt. Die Energie speist die Parallelschaltungen der Reihe
## nach, je Zählung einmal; eine ohne Energie fällt als null aus (energy < 0 = unbegrenzt).
static func merged_chip(lit: Array, energy: int = -1) -> Array:
	var budget := energy
	var merged: Array = []
	for index in lit.size():
		for _n in weight(lit, index):
			var fires: ComboPart = lit[index]
			if fires != null and fires.id == ComboPart.PARALLEL_CIRCUIT and budget >= 0:
				if budget < CIRCUIT_ENERGY:
					fires = null
				else:
					budget -= CIRCUIT_ENERGY
			merged.append(fires)
	return merged

## Parallel zu merged_chip: der Platten-Index jedes Eintrags.
static func merged_slots(lit: Array) -> Array[int]:
	var slots: Array[int] = []
	for index in lit.size():
		for _n in weight(lit, index):
			slots.append(index)
	return slots

## Energie, die die gespeisten Parallelschaltungen ziehen.
static func circuit_cost(merged: Array) -> int:
	return CIRCUIT_ENERGY * count_of(merged, ComboPart.PARALLEL_CIRCUIT)

## Lichtquellen, deren Licht einen Nebenschluss trifft.
static func shunted_keys(combo_parts: Dictionary) -> Array[String]:
	var keys: Array[String] = []
	for key: String in ComboRows.ORDER:
		if has_part(lit_sockets(combo_parts, key), ComboPart.SHUNT):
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

## Punkte (x) und Mult (y) eines Kombi-Teils, einmal gezählt. first_hand und combo_dice = DiceScoring.starter_fires
## und die Kombinationswürfel (Anlasser).
static func combo_values(part: ComboPart, lit: Array = [], first_hand: bool = false, combo_dice: int = 0) -> Vector2i:
	match part.id:
		ComboPart.SERIES_TERMINAL:
			return Vector2i(0, whole(part, part.tier) * part_count(lit))
		ComboPart.STARTER:
			return Vector2i(0, whole(part, part.tier) * combo_dice if first_hand else 0)
		ComboPart.COUNTER:
			return Vector2i(0, COUNTER_BASE_MULT + maxi(0, part.counter))
	return Vector2i.ZERO

## Um wie viel der Zähler eines Moduls je Wertung steigt (Zählwerk in Mult, Schwingkreis in Zehnteln).
static func growth_of(part: ComboPart) -> int:
	match part.id:
		ComboPart.COUNTER:
			return whole(part, part.tier)
		ComboPart.RESONATOR:
			return roundi(part.value_at(part.level, part.tier) * 10.0)
	return 0

## Kombi-Schritte in Fallfolge, je Zählung eines Teils einer (die Kopplung wiederholt):
## {row, slot, id, level, points, mult}. Teile ohne Beitrag fehlen.
static func combo_steps(lit: Array, first_hand: bool = false, combo_dice: int = 0) -> Array[Dictionary]:
	var steps: Array[Dictionary] = []
	for index in lit.size():
		var part: ComboPart = lit[index]
		if part == null or part.phase != ComboPart.PHASE_COMBO:
			continue
		var values := combo_values(part, lit, first_hand, combo_dice)
		if values == Vector2i.ZERO:
			continue
		var home := ComboRows.home_at(index)
		for _n in weight(lit, index):
			steps.append({"row": home.x, "slot": home.y, "id": part.id, "level": part.level,
				"points": values.x, "mult": values.y})
	return steps

## Was EINE Platte sicher gibt, [Punkte, Mult]: ihr Grundwert und, was ihr Modul ohne das übrige Licht zahlt (Zählwerk).
static func display_score(combo_parts: Dictionary, key: String) -> PackedFloat64Array:
	var part := part_at(combo_parts, key)
	var own := combo_values(part) if part != null else Vector2i.ZERO
	return PackedFloat64Array([float(DiceScoring.points_for(key) + own.x), float(DiceScoring.mult_for(key) + own.y)])

## Was alles Getroffene ab start sicher gibt, [Punkte, Mult]; growth = Wachstum je Kombination (CTX_COMBO_GROWTH).
static func light_score(combo_parts: Dictionary, start: String, growth: Dictionary = {}) -> PackedFloat64Array:
	var sum := DiceScoring.light_values({DiceScoring.CTX_COMBO_GROWTH: growth}, start)
	for step in combo_steps(lit_sockets(combo_parts, start)):
		sum += Vector2i(step["points"], step["mult"])
	return PackedFloat64Array([float(sum.x), float(sum.y)])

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

## Plätze der Wirk-Liste, die an dieser Zündung etwas beitragen (merged_slots nennt ihre Platten).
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

## Krit-Schritte nach allen Würfeln, je Zählung eines Teils einer: {row, slot, id, level, crit_x}.
static func crit_steps(lit: Array) -> Array[Dictionary]:
	var steps: Array[Dictionary] = []
	for index in lit.size():
		var part: ComboPart = lit[index]
		if part == null:
			continue
		var crit := 1.0
		match part.id:
			ComboPart.AMPLIFIER_TUBE, ComboPart.HIGH_VOLTAGE_TUBE:
				crit = part.value_at(part.level, part.tier)
			ComboPart.RESONATOR:
				crit = resonator_crit(part)
			ComboPart.AFTERBURNER:
				if part.counter > 0:
					crit = part.value_at(part.level, part.tier)
		if is_equal_approx(crit, 1.0):
			continue
		var home := ComboRows.home_at(index)
		for _n in weight(lit, index):
			steps.append({"row": home.x, "slot": home.y, "id": part.id, "level": part.level, "crit_x": crit})
	return steps

## Der Schwingkreis wächst mit seinem Zähler; er reist beim Umstecken mit.
static func resonator_crit(part: ComboPart) -> float:
	return float(RESONATOR_START_TENTHS + maxi(0, part.counter)) / 10.0

## Geld je Wertung (Münzprüfer), sockets = die Wirk-Liste (merged_chip).
static func scoring_money(sockets: Array) -> int:
	return _sum_of(sockets, ComboPart.COIN_VALIDATOR)

## Energie je Wertung (Stromabnehmer), sockets = die Wirk-Liste.
static func scoring_energy(sockets: Array) -> int:
	return _sum_of(sockets, ComboPart.POWER_PICKUP)

static func _sum_of(sockets: Array, part_id: String) -> int:
	var sum := 0
	for part in sockets:
		if part != null and part.id == part_id:
			sum += whole(part, part.tier)
	return sum

## Trägt die Wirk-Liste irgendein Teil, das in der Würfelphase wirkt?
static func has_die_parts(sockets: Array) -> bool:
	for part in sockets:
		if part != null and part.phase == ComboPart.PHASE_DIE:
			return true
	return false
