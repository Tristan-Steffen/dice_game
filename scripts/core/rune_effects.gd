class_name RuneEffects
## Reine Wirkung der Runen (siehe Rune), über die id aufgelöst - nie ein stiller
## Zweig in scene_root. Eine Rune gehört EINER Seite und wirkt nur, wenn diese
## Seite oben liegt; Glieder (fremde Seiten) feuern sie NICHT (siehe DiceScoring).
##
## Materialien sagen, WAS eine Seite beim Werten zahlt; Runen sagen, WIE der Würfel
## sich über die Zeit verhält: Echo öfter, Schild länger, Ernte für den Lauf, Los
## für den Fortschritt. Der Schild wohnt in MaterialEffects.loss_shield.

## Ernte schreibt diesen Anteil der Augen in die genommene Kombination.
const HARVEST_PERCENT := 20

## Los: Glück je Auslösung (höchstens einmal je Runde und Seite, gebucht in GameRun).
const LOT_LUCK := 1

## Stichel: JEDE Rune wirkt doppelt - Echo, Schild, Ernte und Los.
static func burin_factor(charm_ids: Array[String]) -> int:
	return 2 if charm_ids.has(Charm.BURIN) else 1

## ZUSÄTZLICHE Auslösungen aus den Runen der oben liegenden Seite. Additiv wie
## Retrigger-Charms und Sauerstoff - die Essenz bleibt die einzige multiplikative Quelle.
static func extra_activations(rune_ids: Array[String], charm_ids: Array[String] = []) -> int:
	return rune_ids.count(Rune.ECHO) * burin_factor(charm_ids)

## Basispunkte, die eine gewertete Seite in DIESEM Zug in ihre Kombination schreibt
## (Ernte) - je Zug einmal, unabhängig von der Zahl der Auslösungen.
static func harvest_points(rune_ids: Array[String], eyes: int, charm_ids: Array[String] = []) -> int:
	var count := rune_ids.count(Rune.HARVEST)
	if count == 0:
		return 0
	var once := maxi(1, ceili(float(maxi(0, eyes)) * HARVEST_PERCENT * burin_factor(charm_ids) / 100.0))
	return once * count

## Glück, das eine gewertete Seite abgibt (Los); die Runden-Sperre hält GameRun.
static func luck_for_take(rune_ids: Array[String], charm_ids: Array[String] = []) -> int:
	return rune_ids.count(Rune.LOT) * LOT_LUCK * burin_factor(charm_ids)

## Runen eines Slots aus dem ctx-Dictionary ([] = keine).
static func runes_at(runes: Dictionary, slot: int) -> Array[String]:
	var out: Array[String] = []
	out.assign(runes.get(slot, []))
	return out

## Tönung, in der die Runen dieses Würfels leuchten: das Vakuum zieht das
## Kernlicht nach innen, seine Runen sind SCHWARZ - egal welcher Rune.
static func glyph_color(rune_id: String, essence_id: String) -> Color:
	if essence_id == Essence.VACUUM:
		return Color(0.02, 0.02, 0.04)
	return Rune.tint_for(rune_id)
