class_name DiceRowView
## Gemeinsame Würfel-Helfer der Netze und des Rasters.

const CHIP_BORDER := Color(0.72, 0.76, 0.8)  # dezenter Rand der Seiten-Chips (wie die echten Würfel)

## Augensumme (Summe aller Seiten) eines Würfels - Sortier- und Anzeigewert.
static func eye_total(def: DieDefinition) -> int:
	var total := 0
	for value in def.faces:
		total += value
	return total
