extends RefCounted
## Belegungen der Pyramide für Tests: {Kombination: Modul} -> combo_parts.

static func layout(by_key: Dictionary) -> Dictionary:
	var out := {}
	for row in ComboRows.ROWS:
		var sockets: Array = []
		sockets.resize(ComboRows.slots_of(row))
		out[row] = sockets
	for key: String in by_key:
		var home := ComboRows.home_of(key)
		out[home.x][home.y] = by_key[key]
	return out

## Jeder Platz mit einem eigenen Exemplar von part_id.
static func full(part_id: String) -> Dictionary:
	var by_key := {}
	for key in ComboRows.ORDER:
		by_key[key] = ComboPart.make(part_id)
	return layout(by_key)

## Was eine Hand zahlt, aus den Grundwerten gerechnet: eyes (alles auf der Basis außer den Punkten der Kombination),
## add (Mult vor dem Krit), crit, late (Mult danach).
static func pays(eyes: float, add := 0.0, crit := 1.0, late := 0.0, key := DiceScoring.TWO_KIND) -> float:
	var own := DiceScoring.light_values({}, key)
	return ceilf((own.x + eyes) * ((own.y + add) * crit + late))
