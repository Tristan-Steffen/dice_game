class_name CharmEffects
## Reine Effekt-Logik der Charms, id-dispatcht (ids: Konstanten in Charm).
## Nach Wirkungsort gruppiert; mehrere/duplizierte Charms stapeln sich.
## Ein neuer Charm braucht nur hier + eine Fabrikmethode in charm.gd.
##
## Trigger-Reihenfolge der Wertung (fix, KEINE Ausnahmen). Zwei Charm-Klassen:
##   - WÜRFELGEBUNDEN (die_charm_*-Hooks): der Effekt hängt an einem konkreten
##     Würfel (Mehrfachstecker je Kombi-Würfel, Hochstapler und
##     Quadratur am niedrigsten gewerteten). Sie feuern MIT ihrem Würfel in der
##     Würfelphase - und je Aktivierung erneut (Quecksilber, Hasenpfote & Co.,
##     Echo-Kammer).
##   - STATISCH (charm_*-Hooks): der Effekt hängt an Hand/Zustand, nicht an
##     einem einzelnen Würfel. Sie feuern NACH allen Würfeln, strikt in
##     Besitz-Reihenfolge - Boni und Krits (Einserkult, Beherit & Co.) wirken an
##     ihrer Position.
## Ablauf: 1. Würfel in Reihen-Ordnung (DiceScoring.trigger_order); je
## Aktivierung Augen -> Material -> würfelgebundene Charms (additiv, dann
## Krits). 2. Statische Charms in Besitz-Reihenfolge. 3. Basis × Mult - danach
## kommt nichts mehr. Die Reihen-Ordnung ist wertungsrelevant (Echo-Kammer,
## Wasserfall, Stroboskop, Miasma) - Vorschau, Wertung und Anzeige nutzen
## deshalb dieselbe kanonische Ordnung.

## Roter Knopf: +Mult je Voll-Neuwurf (auch für die Tisch-Anzeige genutzt).
const ALL_OR_NOTHING_MULT := 15

## Volle Hand: so viele Würfel muss eine Kombination nutzen (Midashandschuh,
## Sechserpack).
const FULL_HAND_DICE := 6

## Quadratur: ab so vielen gewerteten Würfeln legt sie los.
const QUADRATURE_MIN_DICE := 4

## Beherit: unter so vielen gewerteten Würfeln bleibt das Siegel stumm. Gezählt wird die GEWERTETE Menge, Vollzähler und
## Krypton also mit.
const BEHERIT_MIN_DICE := 5

## Kleinvieh: was eine beteiligte 1 oder 2 einbringt. BEIDE Anteile sind
## würfelgebunden (die_charm_base_at/die_charm_mult_at) - sie entspringen dem
## Charm, nicht dem Auge, und fliegen darum auch vom Dock-Pad.
const SMALL_FRY_BASE := 5
const SMALL_FRY_MULT := 2

static func is_small_fry_value(value: int) -> bool:
	var digit := DiceScoring._digit(value)
	return digit == 1 or digit == 2

## Charm-Plätze ohne gemeldeten Stand - spiegelt GameRun.START_PROJECTORS; im Spiel
## reist die Projektor-Zahl als DiceScoring.CTX_CHARM_SLOTS mit.
const CHARM_SLOTS := 3

## Leerer Sockel: Mult je freiem Charm-Platz.
const EMPTY_PLINTH_MULT := 3

## Vitrine: Mult je oben liegender Material-Seite nach ihrer Stufe 1/2/3. Schwungrad: je Hand in Folge.
const DISPLAY_CASE_MULTS := [2, 5, 10]
const MOMENTUM_MULT := 2

## Schutzfolie: Basispunkte je gewertetem Würfel ohne Material und Essenz.
const FACTORY_FINISH_BASE := 15

## Metronom: Basispunkte je Paar von Würfeln, die beide genau EINMAL zünden.
const METRONOME_BASE := 6

## Bodensatz: Mult je gewertetem Würfel im letzten Einsatz des Blocks. Stroboskop: Mult je Auslösung,
## die dieser Würfel schon hinter sich hat.
const SEDIMENT_MULT := 3
const STROBE_MULT := 2

## Standby-Licht: Mult je gelagerter Energie. Kilometerzähler: je begonnener
## Etappe. [U] Flaschenregal: je gewertetem Würfel mit Essenz.
const STANDBY_LIGHT_MULT := 1
const ODOMETER_MULT := 2
const BOTTLE_RACK_MULT := 4

## Inventur: Basispunkte je Material-Seite des feuernden Würfels, je Auslösung.
const INVENTORY_BASE_PER_MATERIAL := 5

## Zahnlücke: eine Straße darf EIN Loch tragen (length Ziffern in length+1
## Ringpositionen). Der einzige Charm, der in die Erkennung greift.
static func straight_gap_allowed(charm_ids: Array[String]) -> bool:
	return charm_ids.has(Charm.GAP_TOOTH)

## Pendel: akkumulierter Mult (scene_root: +2 je Neuwurf-Würfel, -1 je genommenem,
## nie unter 0) - überlebt Etappen. Eigene Funktion, weil der Tisch-Chip denselben
## Wert zeigen muss, den die Wertung rechnet.
static func pendulum_mult(ctx: Dictionary) -> int:
	return maxi(0, int(ctx.get(CTX_PENDULUM, 0)))

## Schlüssel des ctx-Dictionaries (Wurf-/Etappen-Zustand der Effektkatalog-Charms).
## const, damit ein Tippfehler beim Setzen (scene_root) ODER Lesen ein Compile-
## Fehler ist - nicht der stille Null-Rückfall von ctx.get(). Werte je Schlüssel:
##   PENDULUM      int   - akkumulierter Pendel-Mult (überlebt Etappen)
##   FULL_REROLLS  int   - Neuwürfe ALLER 6 seit dem letzten Nehmen (Roter Knopf)
##   STREAK        int   - genommene Hände der Etappe in Folge ohne Farkle (Schwungrad)
##   LAST_USE      bool  - die Hand ist der letzte Einsatz ihres Blocks (Feierabendbier)
##   AFTER_FARKLE  bool  - erste Hand nach einem Farkle (Galgenhumor)
##   FARKLE_STACKS int   - Farkles des gesamten Runs (Zerbrochener Spiegel)
##   LATE_SLOTS    Array - Slots einer solchen Hand (Bodensatz)
##   SPOTLIGHT     String- hervorgehobene Kombination der Etappe (Rampenlicht),
##                         "" sobald sie kassiert ist
const CTX_PENDULUM := "pendulum_acc"
const CTX_FULL_REROLLS := "full_rerolls"
const CTX_STREAK := "streak"
const CTX_LAST_USE := "last_use"
const CTX_AFTER_FARKLE := "after_farkle"
const CTX_FARKLE_STACKS := "farkle_stacks"
const CTX_LATE_SLOTS := "late_slots"
const CTX_SPOTLIGHT := "spotlight_combo"
## Kristallkugel: angesagte Kombination; Urlader: gespeicherter Mult (float); Drehtür: Augen, die Würfel dieser Hand
## beim Neuwurf abgaben; Höhenmesser: Level der Mitte.
const CTX_CALLED := "called_combo"
const CTX_BOOT_MULT := "boot_mult"
const CTX_REROLLED_EYES := "rerolled_eyes"
const CTX_LEVEL := "center_level"
## Urlader: diese Hand bringt keine Punkte. Setzt nur GameRun.bar_score_ctx, nie der Fumble-Vergleich.
const CTX_MUTED := "muted_hand"
## Meisterschritt von Straßenmusiker und Zinsgroschen: Charm-id -> $, die er in diesem Lauf zahlte.
const CTX_PATH_PAID := "path_paid"

const ALTIMETER_MULT := 1  # [U]
const CRYSTAL_BALL_CRIT := 6.0  # [U]
## Was die Kristallkugel ansagt: Gewicht und Kurzzeichen fürs Laufwerk. [U]
const CALL_WEIGHTS := {
	DiceScoring.SMALL_STRAIGHT: 6.0, DiceScoring.FULL_HOUSE: 5.0, DiceScoring.FOUR_KIND: 4.0,
	DiceScoring.THREE_PAIRS: 3.0, DiceScoring.DOUBLE_THREE_KIND: 3.0, DiceScoring.FOUR_KIND_AND_PAIR: 2.0,
	DiceScoring.LARGE_STRAIGHT: 2.0, DiceScoring.FIVE_KIND: 1.0, DiceScoring.SIX_KIND: 0.5,
}
const CALL_MARKS := {
	DiceScoring.SMALL_STRAIGHT: "1–5", DiceScoring.FULL_HOUSE: "3+2", DiceScoring.FOUR_KIND: "4×",
	DiceScoring.THREE_PAIRS: "2+2+2", DiceScoring.DOUBLE_THREE_KIND: "3+3", DiceScoring.FOUR_KIND_AND_PAIR: "4+2",
	DiceScoring.LARGE_STRAIGHT: "1–6", DiceScoring.FIVE_KIND: "5×", DiceScoring.SIX_KIND: "6×",
}
## Dominostein: Chance je erneuter Auslösung; so viele weitere bringt eine Hand höchstens.
const DOMINO_CHANCE := 0.3
const DOMINO_FUSE := 100
## Zapfhahn: Anteil der Punkte je Seite. Überlaufventil: Anteil des Überlaufs für die Mitte. [U]
const BAR_TAP_SHARE := 0.1
const RELIEF_VALVE_SHARE := 0.5

## Dominostein: jede erneute Auslösung (retriggers {slot: n}) kann eine weitere bringen, und die wieder. {slot: n}.
static func roll_domino(retriggers: Dictionary, order: Array, charm_ids: Array[String], rng: RandomNumberGenerator) -> Dictionary:
	var out := {}
	var chance := 1.0 - pow(1.0 - DOMINO_CHANCE, charm_ids.count(Charm.DOMINO))
	var budget := DOMINO_FUSE
	if chance <= 0.0:
		return out
	for slot: int in order:
		for n in int(retriggers.get(slot, 0)):
			while budget > 0 and rng.randf() < chance:
				out[slot] = int(out.get(slot, 0)) + 1
				budget -= 1
	return out

## Urlader der Position j: der Mult der ersten Hand, als float, denn er kennt keine Grenze.
static func boot_mult_at(j: int, charm_ids: Array[String], ctx: Dictionary) -> float:
	return float(ctx.get(CTX_BOOT_MULT, 0.0)) if charm_ids[j] == Charm.BOOTSTRAP else 0.0

# --- Zwei getrennte Mechaniken am einzelnen Würfel ---------------------------
# 1. transform_value:  der Würfel ZEIGT einen anderen Wert - wirkt auf
#    Kombinations-Erkennung UND Punkte (läuft VOR DiceScoring).
# 2. retrigger_count:  der Würfel löst zusätzlich aus wie Quecksilber -
#    Augen und Material-Effekte feuern erneut (zählt MaterialEffects).

## Zahl-Charms lesen die ENDZIFFER wie die Kombination; Zehner bleiben (12 -> 13).
## Feste Kettenreihenfolge 1->6, 2->3, 3->4, 4->5, 5->6, 7/9->8: aufsteigend,
## damit die Kette weiterläuft - eine 2 steigt mit allen vier Kettencharms bis
## zur 6. Jedes Ergebnis (6 oder 8) liegt außerhalb der Auslösewerte, die Kette
## bleibt also idempotent - Mehrfachanwendung im Pipeline-Stapel (best_hand ->
## score_category) ist gefahrlos.
static func transform_value(face_value: int, charm_ids: Array[String]) -> int:
	if charm_ids.is_empty():
		return face_value
	var digit := DiceScoring._digit(face_value)
	var tens := face_value - digit
	for charm_id: String in CONVERTERS:
		if (CONVERTERS[charm_id][0] as Array).has(digit) and charm_ids.has(charm_id):
			digit = CONVERTERS[charm_id][1]
	return tens + digit

## Charm -> [Endziffern, die er verwandelt; was sie werden], in Kettenreihenfolge.
const CONVERTERS := {
	Charm.LUCKY_CIGARETTES: [[1], 6], Charm.PENCIL_STUB: [[2], 3], Charm.FOX_TAIL: [[3], 4],
	Charm.TOP_HAT: [[4], 5], Charm.SILVER_DOLLAR: [[5], 6], Charm.EIGHT_KNOT: [[7, 9], 8],
}

## Gewertete Würfel, die dieser Charm in der Kette verwandelt (raw = die liegenden Seiten); mastered zählt
## auch die, die seine Zielziffer von selbst zeigen.
static func converted_dice(charm_id: String, raw: Array[int], scored: Array[int], charm_ids: Array[String], mastered: bool) -> int:
	var count := 0
	var target: int = CONVERTERS[charm_id][1]
	for slot in scored:
		var digit := DiceScoring._digit(raw[slot]) if slot < raw.size() else -1
		for other: String in CONVERTERS:
			var turns := (CONVERTERS[other][0] as Array).has(digit) and charm_ids.has(other)
			if turns:
				digit = CONVERTERS[other][1]
			if other == charm_id:
				count += 1 if turns or mastered and digit == target else 0
				break
	return count

## Die Seite nach dem Nehmen: nur Verwandlungen am Meisterschritt bleiben stehen.
static func kept_value(face_value: int, charm_ids: Array[String], paths: Dictionary) -> int:
	if paths.is_empty():
		return face_value
	var keepers: Array[String] = charm_ids.filter(func(id: String) -> bool:
		return CONVERTERS.has(id) and ItemPath.mastered(paths, ItemPath.charm(id)))
	return transform_value(face_value, keepers)

# --- Wege (ItemPath): die Zahl eines Charms steht nur dort --------------------

static func _amount(charm_id: String, paths: Dictionary) -> int:
	return ItemPath.amount(paths, ItemPath.charm(charm_id))

## Meisterschritt „je N davon +1 Mult“, abgerundet.
static func _mult_per(charm_id: String, amount: int, paths: Dictionary) -> int:
	var key := ItemPath.charm(charm_id)
	@warning_ignore("integer_division")
	return amount / int(ItemPath.CATALOG[key]["per"]) if ItemPath.mastered(paths, key) else 0

## Krit des Meisterschritts der Position j: nur wenn ihre eigene Zahl in dieser Hand zählt.
static func _master_crit_at(j: int, key: String, values: Array[int], charm_ids: Array[String], ctx: Dictionary) -> float:
	var paths := DiceScoring.paths_in(ctx)
	var path := ItemPath.charm(charm_ids[j])
	if not ItemPath.mastered(paths, path) or ItemPath.master_crit(path) == 1.0:
		return 1.0
	var own := mult_bonus_at(j, key, charm_ids, paths) + charm_mult_bonus_at(j, key, values, [], charm_ids, ctx)
	return ItemPath.master_crit(path) if own > 0 else 1.0

static func transform_values(values: Array[int], charm_ids: Array[String]) -> Array[int]:
	if charm_ids.is_empty():
		return values
	var result: Array[int] = []
	for value in values:
		result.append(transform_value(value, charm_ids))
	return result

## Zusätzliche Auslösungen eines Würfels (je Vorkommen) - Hasenpfote 6.
## Gezählt wird der VERWANDELTE Wert: eine 1, die
## per Glückszigaretten 6 zeigt, IST eine 6.
## sixes: Sechsen vor ihm in der Zählreihe (sixes_before), sie zählen erst am Meisterschritt.
static func retrigger_count(value: int, charm_ids: Array[String], paths: Dictionary = {}, sixes: int = 0) -> int:
	if DiceScoring._digit(value) != 6 or not charm_ids.has(Charm.RABBITS_FOOT):
		return 0
	var mastered := ItemPath.mastered(paths, ItemPath.charm(Charm.RABBITS_FOOT))
	return charm_ids.count(Charm.RABBITS_FOOT) * (_amount(Charm.RABBITS_FOOT, paths) + (sixes if mastered else 0))

static func sixes_before(slot: int, order: Array[int], values: Array[int]) -> int:
	var count := 0
	for other in order:
		if other == slot:
			break
		if other < values.size() and DiceScoring._digit(values[other]) == 6:
			count += 1
	return count

# --- Würfelphase: würfelgebundene Charms (feuern MIT ihrem Würfel, je
# Auslösung EINMAL - die Aktivierungs-Schleife liegt beim Aufrufer) -----------

## Basispunkt-Beitrag der Besitz-Position j am beteiligten Würfel slot.
## order: die gewerteten Slots in ZÄHLREIHENFOLGE - die Quadratur misst an ihr.
## value_override > 0: die feuernde Augenzahl dieser Zündung (laufender Wert oder
## Glied); Ziel- und Mengenbezüge bleiben an den liegenden Werten.
## materials: die Material-id der OBEN liegenden Seite je Slot - die Schutzfolie
## ist der einzige Charm hier, der nach ihr fragt.
static func die_charm_base_at(j: int, slot: int, key: String, values: Array[int], charm_ids: Array[String], ctx: Dictionary = {}, order: Array[int] = [], value_override: int = 0, materials: Array[String] = []) -> int:
	match charm_ids[j]:
		Charm.BROADBAND:
			return _amount(Charm.BROADBAND, DiceScoring.paths_in(ctx))
		Charm.FACTORY_FINISH:
			if _is_bare_die(slot, materials, ctx):
				return FACTORY_FINISH_BASE
		Charm.STREET_SWEEPER:
			if key == DiceScoring.SMALL_STRAIGHT or key == DiceScoring.LARGE_STRAIGHT:
				return 15
		Charm.QUADRATURE:
			# Erst ab einer breiten Hand, und dort nur am niedrigsten Würfel.
			if order.size() >= QUADRATURE_MIN_DICE and slot == target_die(values, order, false):
				var value := value_override if value_override > 0 else values[slot]
				return value * value
		Charm.SMALL_FRY:
			var small := value_override if value_override > 0 else (values[slot] if slot < values.size() else 0)
			if is_small_fry_value(small):
				return SMALL_FRY_BASE
		Charm.INVENTORY:
			return INVENTORY_BASE_PER_MATERIAL * DiceScoring.die_materials_for(ctx, slot)
	return 0

## Schutzfolie-Prüfung: der Würfel zeigt eine Seite ohne Material und trägt keine
## eigene Essenz. Gemessen wird an der OBEREN Seite - mehr kennt die Wertung von einem Würfel nicht.
static func _is_bare_die(slot: int, materials: Array[String], ctx: Dictionary) -> bool:
	if slot < materials.size() and materials[slot] != "":
		return false
	return EssenceEffects.essence_at(DiceScoring.essences_in(ctx), slot) == ""

## Mult-Beitrag der Besitz-Position j am beteiligten Würfel slot (Bodensatz:
## im letzten Einsatz des Blocks).
## value_override > 0: feuernde Augenzahl eines Glieds - der Effekt
## rechnet mit ihr, Slot-Bezüge (Bodensatz) bleiben beim Würfel.
static func die_charm_mult_at(j: int, slot: int, values: Array[int], charm_ids: Array[String], ctx: Dictionary = {}, value_override: int = 0) -> int:
	match charm_ids[j]:
		Charm.BROADBAND:
			var paths := DiceScoring.paths_in(ctx)
			return _mult_per(Charm.BROADBAND, _amount(Charm.BROADBAND, paths), paths)
		Charm.SEDIMENT:
			var late: Array = ctx.get(CTX_LATE_SLOTS, [])
			if late.has(slot):
				return SEDIMENT_MULT
		Charm.SMALL_FRY:
			var small := value_override if value_override > 0 else (values[slot] if slot < values.size() else 0)
			if is_small_fry_value(small):
				return SMALL_FRY_MULT
		Charm.EQUAL_GRIND:
			# Sechs gleiche Seiten: Bedingung und Betrag stehen seit Handbeginn im
			# ctx, nie am laufenden Wert - ein Knochen darf sie nicht kippen.
			return DiceScoring.equal_faces_for(ctx, slot)
	return 0

## Ziel-Mult der Besitz-Position j am Würfel slot: der Hochstapler meint den
## niedrigsten Würfel der GEWERTETEN Menge - Vollzähler und Krypton also mit, nicht
## nur die Kombination. Das Ziel bestimmt IMMER die oben liegende Augenzahl -
## value_override ändert nur den Betrag.
static func die_charm_target_mult_at(j: int, slot: int, values: Array[int], charm_ids: Array[String], scored: Array[int] = [], value_override: int = 0) -> int:
	match charm_ids[j]:
		Charm.HIGH_STACKER:
			if slot == target_die(values, scored, false):
				return value_override if value_override > 0 else values[slot]
	return 0

## Krit der Besitz-Position j am Würfel slot: multipliziert den AKTUELLEN Mult -
## mit seinem Würfel, je Auslösung. Ziel immer über die oben liegenden Werte;
## value_override nur für den Betrag. Derzeit hängt hier kein Charm; der Hook
## bleibt als Platz für den nächsten würfelgebundenen Krit stehen.
static func die_charm_crit_at(_j: int, _slot: int, _values: Array[int], _charm_ids: Array[String], _participating: Array[int] = [], _value_override: int = 0) -> float:
	return 1.0

## Wasserfall: der Basis-Beitrag DIESER Zündung. Er löst nur aus, wenn noch keine
## Augenzahl ausgelöst hat (last = CASCADE_UNSET) oder die gezählte STRIKT
## niedriger ist als die letzte auslösende - der Aufrufer schreibt last fort.
## Zustand über die ganze Hand, darum kein die_charm_*-Hook: die sind zustandslos.
const CASCADE_UNSET := -1

static func cascade_base(value: int, last: int, charm_ids: Array[String]) -> int:
	var copies := charm_ids.count(Charm.WATERFALL)
	if copies == 0 or value <= 0:
		return 0
	if last != CASCADE_UNSET and value >= last:
		return 0
	return value * copies

## Dreifacher Boden: die BASISPUNKTE der Kombination zählen dreifach (je
## Vorkommen erneut) - ihr Mult bleibt unberührt, ebenso Augen, Materialien und
## Charms. points_for/mult_for selbst auch: die Zeilen drucken weiter den
## reinen Grundwert.
static func combo_factor(charm_ids: Array[String]) -> float:
	return pow(3.0, charm_ids.count(Charm.DOUBLE_BOTTOM))

## Besitz-Positionen eines Charms (für Schritte, die kein die_charm_*-Hook sind).
static func charm_indices_of(charm_id: String, charm_ids: Array[String]) -> Array[int]:
	var out: Array[int] = []
	for j in charm_ids.size():
		if charm_ids[j] == charm_id:
			out.append(j)
	return out

## Summe aller Pro-Würfel-Basisbeiträge für slot (über alle Besitz-Positionen).
static func die_charm_base(slot: int, key: String, values: Array[int], charm_ids: Array[String], ctx: Dictionary = {}, order: Array[int] = [], materials: Array[String] = []) -> int:
	var bonus := 0
	for j in charm_ids.size():
		bonus += die_charm_base_at(j, slot, key, values, charm_ids, ctx, order, 0, materials)
	return bonus

## Summe aller Pro-Würfel-Multbeiträge für slot.
static func die_charm_mult(slot: int, values: Array[int], charm_ids: Array[String], ctx: Dictionary = {}) -> int:
	var bonus := 0
	for j in charm_ids.size():
		bonus += die_charm_mult_at(j, slot, values, charm_ids, ctx)
	return bonus

# --- Charm-Phase (ganze Hand, strikt in Besitz-Reihenfolge) -------------------

## Kombi-Multiplikator der Position j für die Kategorie key.
static func mult_bonus_at(j: int, key: String, charm_ids: Array[String], paths: Dictionary = {}) -> int:
	var fits := false
	match charm_ids[j]:
		Charm.HORSESHOE:
			fits = key == DiceScoring.FULL_HOUSE
		Charm.LADYBUG:
			fits = key == DiceScoring.TWO_KIND
		Charm.PEARL_NECKLACE:
			fits = key == DiceScoring.THREE_KIND
		Charm.RAINBOW_TROUT:
			fits = key == DiceScoring.SMALL_STRAIGHT or key == DiceScoring.LARGE_STRAIGHT
	return _amount(charm_ids[j], paths) if fits else 0

static func mult_bonus(key: String, charm_ids: Array[String], paths: Dictionary = {}) -> int:
	var bonus := 0
	for j in charm_ids.size():
		bonus += mult_bonus_at(j, key, charm_ids, paths)
	return bonus

# ==============================================================================
# Effektkatalog-Hooks: brauchen Wurf-/Etappen-Zustand als ctx-Dictionary (alle
# Schlüssel optional, Konstanten siehe CTX_* oben).
# ==============================================================================

## Zusätzliche Basispunkte der Position j VOR dem Multiplikator (Hand-Ebene;
## Pro-Würfel-Charms liegen in die_charm_base_at). Der Vollzähler ist KEIN
## base_bonus mehr - er weitet die gewertete Menge (scored_indices), damit auch
## unbeteiligte Würfel Augen, Material und Pro-Würfel-Charms auslösen.
## raw/scored: liegende Seiten und gewertete Slots, für die Verwandlungs-Charms.
static func charm_base_bonus_at(j: int, _key: String, values: Array[int], _participating: Array[int], charm_ids: Array[String], ctx: Dictionary = {}, raw: Array[int] = [], scored: Array[int] = []) -> int:
	if CONVERTERS.has(charm_ids[j]):
		var paths := DiceScoring.paths_in(ctx)
		var amount := _amount(charm_ids[j], paths)
		return amount * converted_dice(charm_ids[j], raw, scored, charm_ids,
			ItemPath.mastered(paths, ItemPath.charm(charm_ids[j]))) if amount > 0 else 0
	match charm_ids[j]:
		Charm.FREE_DRINK:
			return _amount(Charm.FREE_DRINK, DiceScoring.paths_in(ctx))
		Charm.FRONT_RUNNER:
			var total := 0
			for v in pit_values(values, ctx):
				total += v
			return total
		Charm.REVOLVING_DOOR:
			return int(ctx.get(CTX_REROLLED_EYES, 0))
	return 0

static func charm_base_bonus(key: String, values: Array[int], participating: Array[int], charm_ids: Array[String], ctx: Dictionary = {}, raw: Array[int] = [], scored: Array[int] = []) -> int:
	var bonus := 0
	for j in charm_ids.size():
		bonus += charm_base_bonus_at(j, key, values, participating, charm_ids, ctx, raw, scored)
	return bonus

## Die gezeigten Augen ALLER liegenden Würfel, auch der ungewählten. Ohne den Schlüssel
## (Vergleich ganzer Würfe) sind values schon die ganze Grube.
static func pit_values(values: Array[int], ctx: Dictionary) -> Array[int]:
	if not ctx.has(DiceScoring.CTX_PIT_VALUES):
		return values
	var out: Array[int] = []
	out.assign(ctx[DiceScoring.CTX_PIT_VALUES])
	return out

## Slots der exakten Paare eines Wurfs (Zwillingsring): gruppiert wird nach der
## KOMBINATIONSZIFFER wie bei der Hand-Erkennung (11 und 31 sind ein Paar), je
## Gruppe mit genau zwei Würfeln steht hier der NIEDRIGERE Slot - bei
## Gleichstand der kleinere. Einzige Quelle für die Zahl der Paare.
static func twin_pair_slots(values: Array[int]) -> Array[int]:
	var slots: Array[int] = []
	var seen_digits: Array[int] = []
	for i in values.size():
		var digit := DiceScoring._digit(values[i])
		if seen_digits.has(digit):
			continue
		seen_digits.append(digit)
		var group: Array[int] = []
		for k in values.size():
			if DiceScoring._digit(values[k]) == digit:
				group.append(k)
		if group.size() != 2:
			continue
		slots.append(group[0] if values[group[0]] <= values[group[1]] else group[1])
	return slots

## Kombi-Multiplikator der Position j (Effektkatalog; Pendel kann nie negativ
## beitragen). Pro-Würfel-Charms liegen in die_charm_mult_at.
## scored: die GEWERTETEN Slots (Vollzähler/Krypton weiten sie über participating
## hinaus).
static func charm_mult_bonus_at(j: int, _key: String, values: Array[int], materials: Array[String], charm_ids: Array[String], ctx: Dictionary = {}, _participating: Array[int] = [], scored: Array[int] = []) -> int:
	match charm_ids[j]:
		Charm.HOUSE_JOKER:
			return _amount(Charm.HOUSE_JOKER, DiceScoring.paths_in(ctx))
		Charm.FREE_DRINK:
			var paths := DiceScoring.paths_in(ctx)
			return _mult_per(Charm.FREE_DRINK, _amount(Charm.FREE_DRINK, paths), paths)
		Charm.STREET_MUSICIAN, Charm.INTEREST_PENNY:
			# Gezahlt ist die Summe aller Exemplare, darum zählt sie nur am ersten.
			var paid := int((ctx.get(CTX_PATH_PAID, {}) as Dictionary).get(charm_ids[j], 0))
			return _mult_per(charm_ids[j], paid, DiceScoring.paths_in(ctx)) if charm_ids.find(charm_ids[j]) == j else 0
		Charm.EMPTY_PLINTH:
			return EMPTY_PLINTH_MULT * maxi(0, int(ctx.get(DiceScoring.CTX_CHARM_SLOTS, CHARM_SLOTS)) - charm_ids.size())
		Charm.STANDBY_LIGHT:
			return STANDBY_LIGHT_MULT * maxi(0, int(ctx.get(DiceScoring.CTX_ENERGY, 0)))
		Charm.ODOMETER:
			return ODOMETER_MULT * maxi(0, int(ctx.get(DiceScoring.CTX_STAGE, 0)))
		Charm.BOTTLE_RACK:
			var essences := DiceScoring.essences_in(ctx)
			var carriers := scored.filter(func(slot: int) -> bool: return EssenceEffects.essence_at(essences, slot) != "")
			return BOTTLE_RACK_MULT * carriers.size()
		Charm.PENDULUM:
			return pendulum_mult(ctx)
		Charm.ALL_OR_NOTHING:
			return ALL_OR_NOTHING_MULT * int(ctx.get(CTX_FULL_REROLLS, 0))
		Charm.MOMENTUM:
			return MOMENTUM_MULT * int(ctx.get(CTX_STREAK, 0))
		Charm.BROKEN_MIRROR:
			return int(ctx.get(CTX_FARKLE_STACKS, 0))
		Charm.ALTIMETER:
			return ALTIMETER_MULT * int(ctx.get(CTX_LEVEL, 0))
		Charm.EVEN_COMPANY:
			if not values.is_empty() and values.all(func(v: int) -> bool: return v % 2 == 0):
				return _amount(Charm.EVEN_COMPANY, DiceScoring.paths_in(ctx))
		Charm.ODD_PATH:
			if not values.is_empty() and values.all(func(v: int) -> bool: return v % 2 == 1):
				return 8
		Charm.HERMIT_CRAB:
			if charm_ids.size() <= 2:
				return _amount(Charm.HERMIT_CRAB, DiceScoring.paths_in(ctx))
		Charm.DISPLAY_CASE:
			var display := 0
			for i in materials.size():
				if materials[i] == "":
					continue
				var lvl := MaterialEffects.level_in(DiceScoring.level_info_for(ctx, i))
				display += int(DISPLAY_CASE_MULTS[clampi(lvl, 1, DISPLAY_CASE_MULTS.size()) - 1])
			return display
		Charm.COLLECTORS_AMULET:
			return 2 * maxi(0, charm_ids.size() - 1)
	return 0

static func charm_mult_bonus(key: String, values: Array[int], materials: Array[String], charm_ids: Array[String], ctx: Dictionary = {}, participating: Array[int] = [], scored: Array[int] = []) -> int:
	var bonus := 0
	for j in charm_ids.size():
		bonus += charm_mult_bonus_at(j, key, values, materials, charm_ids, ctx, participating, scored)
	return bonus

## Zahl der Kombinationswürfel, wenn sie ALLE auf 1 enden, sonst 0 (Snake Eyes).
static func ones_only(values: Array[int], participating: Array[int]) -> int:
	for i in participating:
		if i >= values.size() or DiceScoring._digit(values[i]) != 1:
			return 0
	return participating.size()

## Echo-Kammer: zusätzliche ANTRITTE des zuerst gewerteten Würfels - das ist der
## KOPF der Zählreihenfolge (Würfel-Achse, additiv), Augen UND Material-Effekte
## feuern erneut. Den Slot bekommt MaterialEffects.die_trigger_count über echo_slot.
static func echo_retriggers(charm_ids: Array[String], paths: Dictionary = {}) -> int:
	return charm_ids.count(Charm.ECHO_CHAMBER) * _amount(Charm.ECHO_CHAMBER, paths)

## Rücklicht: zusätzliche ANTRITTE des zuletzt gewerteten Würfels - das SCHLUSS-
## LICHT der Zählreihenfolge, das Gegenstück zur Echo-Kammer. Bei einer Hand aus
## einem Würfel ist er Kopf UND Schluss und bekommt beide Zugaben.
static func tail_retriggers(charm_ids: Array[String]) -> int:
	return charm_ids.count(Charm.TAIL_LIGHT)

## Metronom: Basispunkte eines Würfels, der genau EINMAL zündet - je Einmal-
## Zünder VOR ihm in der Zählreihenfolge, der Takt baut sich also auf. singles
## sind genau diese Slots in eben dieser Reihenfolge (DiceScoring.
## single_trigger_slots), weil ein zustandsloser die_charm_*-Hook die
## Auslösungen der Mitwürfel nicht kennen kann.
static func metronome_base(slot: int, singles: Array[int], charm_ids: Array[String]) -> int:
	var copies := charm_ids.count(Charm.METRONOME)
	if copies == 0:
		return 0
	var pos := singles.find(slot)
	if pos <= 0:
		return 0
	return METRONOME_BASE * copies * pos

## Stroboskop: Mult DIESER Zündung - die erste bleibt leer, jede weitere zahlt
## +2 je Zündung davor. firing_index ist nullbasiert über beide Achsen des Würfels.
static func strobe_mult(firing_index: int, charm_ids: Array[String]) -> int:
	var copies := charm_ids.count(Charm.STROBE)
	if copies == 0 or firing_index <= 0:
		return 0
	return STROBE_MULT * copies * firing_index

## Sechserpack: zusätzliche Antritte JEDES Würfels, sobald die Hand die volle
## Sechs nutzt (Würfel-Achse, additiv wie die Echo-Kammer). scored_count ist die
## Zahl der gewerteten Würfel - beim Vollzähler also alle liegenden.
static func full_hand_retriggers(charm_ids: Array[String], scored_count: int) -> int:
	if scored_count < FULL_HAND_DICE:
		return 0
	return charm_ids.count(Charm.SIX_PACK)

## Gewertete Slots: normal die beteiligten, mit Vollzähler ALLE liegenden Würfel
## (0..die_count) - so lösen auch unbeteiligte Würfel Augen, Material und Pro-
## Würfel-Charms aus. Immer slot-sortiert (Trigger links nach rechts).
static func scored_indices(participating: Array[int], die_count: int, charm_ids: Array[String]) -> Array[int]:
	if not charm_ids.has(Charm.FULL_COUNTER):
		return participating
	var all: Array[int] = []
	for i in die_count:
		all.append(i)
	return all

## ALLGEMEINE REGEL für Charms, die genau EINEN Würfel nach seiner Augenzahl
## meinen (Hochstapler, Quadratur und Beherit den niedrigsten): bei Gleichstand gewinnt der ERSTE passende Würfel - der mit dem
## kleinsten Slot. Deshalb wird aufsteigend gelaufen und nur bei ECHT besserem
## Wert übernommen. -1 = kein Kandidat.
static func target_die(values: Array[int], candidates: Array[int], highest: bool) -> int:
	var best := -1
	for i in values.size():
		if not candidates.has(i):
			continue
		if best < 0 or (values[i] > values[best] if highest else values[i] < values[best]):
			best = i
	return best

const AFTER_WORK_BEER_CRIT := 4.0

## KRIT der Position j: multipliziert den AKTUELLEN Mult (Mult 10, Krit ×3
## -> 30) - wie jeder Faktor an der Besitz-Position, spätere Mult-Boni
## bleiben unberührt. 1 = kein Krit. Nur STATISCHE Krits (Einserkult je
## gewerteter 1, Galgenhumor nach Farkle, Feierabendbier im letzten
## Einsatz, Snake Eyes auf reine Einsen, Zwillingsring auf die Paare des
## Wurfs, Beherit auf die niedrigste gewertete Augenzahl) - sie feuern EINMAL je
## Hand an ihrer Dock-Position.
## scored: die GEWERTETEN Slots (Vollzähler/Krypton weiten sie über participating
## hinaus) - Beherit fragt nach ihrer Zahl, der Einserkult nach ihren Einsen.
static func charm_crit_at(j: int, values: Array[int], charm_ids: Array[String], ctx: Dictionary = {}, participating: Array[int] = [], key: String = "", scored: Array[int] = []) -> float:
	match charm_ids[j]:
		Charm.CULT_OF_ONE:
			var ones := 0
			for slot in scored:
				if DiceScoring._digit(values[slot]) == 1:
					ones += 1
			return 1.0 + float(ones)
		Charm.BEHERIT:
			# Erst ab BEHERIT_MIN_DICE gewerteten Würfeln; Ziel bleibt der niedrigste Würfel der
			# Kombination, Gleichstand an den kleinsten Slot.
			if scored.size() < BEHERIT_MIN_DICE:
				return 1.0
			var low := target_die(values, participating, false)
			if low >= 0:
				return maxf(1.0, 1.0 + float(values[low]))
		Charm.GALLOWS_HUMOR:
			if ctx.get(CTX_AFTER_FARKLE, false):
				return 4.0
		Charm.AFTER_WORK_BEER:
			if ctx.get(CTX_LAST_USE, false):
				return AFTER_WORK_BEER_CRIT
		Charm.TWIN_RING:
			# Krit ×(1 + Zahl der exakten Paare im Wurf); ohne Paar kein Krit.
			var pairs := twin_pair_slots(pit_values(values, ctx)).size()
			return 1.0 + float(pairs) if pairs > 0 else 1.0
		Charm.SNAKE_EYES:
			return maxf(1.0, float(ones_only(values, participating)))
		Charm.CRYSTAL_BALL:
			if key != "" and key == String(ctx.get(CTX_CALLED, "")):
				return CRYSTAL_BALL_CRIT
		_:
			return _master_crit_at(j, key, values, charm_ids, ctx)
	return 1.0

# --- Geld: Effektkatalog -------------------------------------------------------

## Goldader: Zuschlag DIESER Gold-Zündung - $1 je Gold-Seite, die in dieser Nahme
## schon VOR ihr aktiviert hat (je Charm-Vorkommen). Damit ist sie reihenfolge-
## abhängig: drei Gold-Würfel zu je einer Zündung zahlen $0, $1, $2. Gezählt wird
## die einzelne ZÜNDUNG, also auch jede Wiederholung und jedes gezündete Glied
## mit Gold-Zielseite; den laufenden Zähler führt MaterialEffects.
static func gold_vein_rate(prior_gold_firings: int, charm_ids: Array[String]) -> int:
	return charm_ids.count(Charm.GOLD_VEIN) * maxi(0, prior_gold_firings)

## Trinkgeldglas: JEDER Krit der Hand zahlt seinen ×-Wert bar, aufgerundet und je
## Exemplar - ×1,5 gibt $2, ×2,25 gibt $3. Gezahlt wird je EINZELNEM Einschlag,
## nie am Produkt: zwei Härteofen-Schläge zahlen zweimal. Ein Faktor von genau ×1
## ist kein Krit (dieselbe Zählregel wie beim Ozon).
## Ein absurder Krit zahlt nicht ins int-Nirwana.
const TIP_JAR_MAX := 1.0e6

static func tip_money(crit_x: float, charm_ids: Array[String]) -> int:
	if is_equal_approx(crit_x, 1.0):
		return 0
	return ceili(minf(crit_x, TIP_JAR_MAX)) * charm_ids.count(Charm.TIP_JAR)

## Schutzgeld: Zuwachs und Preis je gewerteter Seite (GameRun.apply_protection_money).
const PROTECTION_GROWTH := 10
const PROTECTION_FEE := 3

## Midashandschuh: die Hand muss ALLE sechs Würfel werten - erst dann vergoldet
## sie die oben liegenden Seiten (GameRun.apply_midas_glove mutiert die Würfel).
static func midas_applies(charm_ids: Array[String], participating_count: int) -> bool:
	return charm_ids.has(Charm.MIDAS_GLOVE) and participating_count >= FULL_HAND_DICE

## Rampenlicht: das Casino stellt je Etappe eine Kombination ins Licht.
static func has_spotlight(charm_ids: Array[String]) -> bool:
	return charm_ids.has(Charm.SPOTLIGHT)

## Löst das Rampenlicht der Position j bei DIESER Hand aus? Es wertet nicht -
## es bekommt trotzdem seinen Schritt in der Zähl-Animation, damit sein Geschenk
## an seiner Dock-Position kommt und nicht erst nach dem Zählen.
static func spotlight_fires_at(j: int, key: String, charm_ids: Array[String], ctx: Dictionary = {}) -> bool:
	return charm_ids[j] == Charm.SPOTLIGHT and key != "" and key == String(ctx.get(CTX_SPOTLIGHT, ""))

## Goldrausch: Anteil des Geldes am Ende einer Etappe ohne Fumble, gedeckelt je Exemplar. [U]
const GOLD_RUSH_PERCENT := 20
const GOLD_RUSH_CAP := 40

## Lumpensammler: $4 je gewertetem Würfel mit der Glückszahl als Endziffer (je Vorkommen).
static func rag_collector_income(scored_values: Array[int], lucky_value: int, charm_ids: Array[String]) -> int:
	if lucky_value < 1:
		return 0
	var hits := scored_values.filter(func(v: int) -> bool: return DiceScoring._digit(v) == lucky_value).size()
	var income := 0
	for charm_id in charm_ids:
		if charm_id == Charm.RAG_COLLECTOR:
			income += 4 * hits
	return income

## Scherbengericht: $2 je verworfenem Würfel eines Farkles (je Vorkommen).
static func farkle_shard_income(dice_count: int, charm_ids: Array[String]) -> int:
	var income := 0
	for charm_id in charm_ids:
		if charm_id == Charm.SHARD_COURT:
			income += 2 * dice_count
	return income

# --- Energie: Effektkatalog ------------------------------------------------------

## Dynamo: Energie, die die Besitz-Position j am Ende einer gewonnenen Etappe
## prägt (0 = kein Dynamo). Gebucht in der Etappenende-Zeremonie, das Licht
## fliegt hinterher - wie jede andere ⚡-Quelle.
const DYNAMO_ENERGY := 3  # [U]

static func stage_end_energy_at(j: int, charm_ids: Array[String]) -> int:
	return DYNAMO_ENERGY if charm_ids[j] == Charm.DYNAMO else 0

## Trostpreis: jeder Fumble wirft eine Energie ab (je Vorkommen).
const CONSOLATION_ENERGY := 1

static func fumble_energy(charm_ids: Array[String]) -> int:
	return charm_ids.count(Charm.CONSOLATION_PRIZE) * CONSOLATION_ENERGY

## Hehlerware: Nachlass auf ein Schwarzmarkt-ANGEBOT (je Vorkommen 1 ⚡). Der
## Neuwurf bleibt flach - er ist keine Ware.
static func secret_price_cut(charm_ids: Array[String]) -> int:
	return charm_ids.count(Charm.FENCED_GOODS)

## Überflieger je vollem Balken der Mitte, Jackpotglocke je verdientem legendären Stück; je Exemplar.
const HIGH_FLYER_PER_LEVEL := 5
const JACKPOT_BELL_MONEY := 10

## Was eine Zuteilung an die Charms zahlt: [{charm_index, charm_id, amount}].
static func bar_income_entries(charm_ids: Array[String], levels: int, legendary: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for j in charm_ids.size():
		var amount := 0
		match charm_ids[j]:
			Charm.HIGH_FLYER:
				amount = levels * HIGH_FLYER_PER_LEVEL
			Charm.JACKPOT_BELL:
				amount = legendary * JACKPOT_BELL_MONEY
		if amount > 0:
			out.append({"charm_index": j, "charm_id": charm_ids[j], "amount": amount})
	return out

## Straßenmusiker: $ je gewertetem Würfel und Exemplar.
static func musician_income(paths: Dictionary) -> int:
	return _amount(Charm.STREET_MUSICIAN, paths)

## Anteil des Geldes, gedeckelt je Exemplar (Zinsgroschen, Goldrausch).
static func percent_income(basis: int, percent: int, cap: int) -> int:
	return mini(maxi(0, basis) * percent / 100, cap)

## Pfandregal: $1 je Stempel im Lager, gedeckelt. [U]
const DEPOSIT_SHELF_CAP := 40

## Etappenende-Einnahmen je Dock-Position. Zinsgroschen und Goldrausch (nur mit clean:
## Etappe ohne Fumble) rechnen auf penny_basis (Geld am Etappenende vor allen Einnahmen),
## der Notgroschen füllt den laufenden Stand ab money auf.
static func stage_end_income_entries(money: int, penny_basis: int, charm_ids: Array[String], penny_payouts: int = 0, pack_stock: int = 0, clean: bool = false, paths: Dictionary = {}) -> Array[Dictionary]:
	var entries: Array[Dictionary] = []
	var projected := money
	for j in charm_ids.size():
		var amount := 0
		match charm_ids[j]:
			Charm.INTEREST_PENNY:
				var path := ItemPath.charm(Charm.INTEREST_PENNY)
				amount = percent_income(penny_basis, ItemPath.amount(paths, path), ItemPath.cap(path, ItemPath.step_in(paths, path)))
			Charm.GOLD_RUSH:
				amount = percent_income(penny_basis, GOLD_RUSH_PERCENT, GOLD_RUSH_CAP) if clean else 0
			Charm.OLD_PENNY:
				amount = old_penny_payout(penny_payouts)
			Charm.DEPOSIT_SHELF:
				amount = mini(maxi(0, pack_stock), DEPOSIT_SHELF_CAP)
			Charm.EMERGENCY_FUND:
				# Schulden füllt er nicht auf.
				amount = maxi(0, money_floor(charm_ids) - maxi(0, projected))
		if amount > 0:
			entries.append({"charm_index": j, "charm_id": charm_ids[j], "amount": amount})
		projected += amount
	return entries

## Summe der Etappenende-Einnahmen - immer deckungsgleich mit den Einzelposten.
static func stage_end_income(money: int, penny_basis: int, charm_ids: Array[String], penny_payouts: int = 0, pack_stock: int = 0, clean: bool = false, paths: Dictionary = {}) -> int:
	var income := 0
	for entry in stage_end_income_entries(money, penny_basis, charm_ids, penny_payouts, pack_stock, clean, paths):
		income += int(entry["amount"])
	return income

## Glücksgroschen: OLD_PENNY_BASE, je bereits geleisteter Auszahlung OLD_PENNY_STEP mehr. [U] Als eigene
## Funktion, weil der Dock-Chip denselben Betrag anzeigt, den die Abrechnung
## später bucht - zwei Formeln liefen sonst irgendwann auseinander.
const OLD_PENNY_BASE := 8
const OLD_PENNY_STEP := 3

static func old_penny_payout(penny_payouts: int) -> int:
	return OLD_PENNY_BASE + OLD_PENNY_STEP * maxi(0, penny_payouts)

## Fumble-Zähler-Charms: Galgenfrist, Schwarze Katze.
const GALLOWS_REPRIEVE_CUT := 0.10
const BLACK_CAT_PER := 0.02
const BLACK_CAT_CAP := 0.30

## Anteil, um den die Ladenpreise sinken (0..BLACK_CAT_CAP), je Kopie gestapelt.
static func black_cat_discount(fumbles: int, charm_ids: Array[String]) -> float:
	var copies := charm_ids.count(Charm.BLACK_CAT)
	return minf(BLACK_CAT_PER * float(maxi(0, fumbles) * copies), BLACK_CAT_CAP)

## Notgroschen: Mindest-Geldstand am Etappenende, sonst 0. [U]
const EMERGENCY_FUND_FLOOR := 100

static func money_floor(charm_ids: Array[String]) -> int:
	return EMERGENCY_FUND_FLOOR if charm_ids.has(Charm.EMERGENCY_FUND) else 0

# --- Farkle: Effektkatalog -----------------------------------------------------

## Anker: der erste Neuwurf jeder Hand kann nicht farkeln (reroll_index
## inklusive des aktuellen).
static func anchor_saves(charm_ids: Array[String], reroll_index: int) -> bool:
	return charm_ids.has(Charm.ANCHOR) and reroll_index == 1

## Phönixfeder: so viel kostet ein Fumble, der sonst nichts kostet (GameRun.forgive_fumble).
const PHOENIX_FEE := 5

# --- Pool / Shop: Effektkatalog --------------------------------------------------

## Bumerang: bei der ersten genommenen Hand der Etappe behält der Block seinen Einsatz.
static func recycles_first_hand(charm_ids: Array[String]) -> bool:
	return charm_ids.has(Charm.RECYCLING)

## Rabatte als Anteil des Preises - feste Abzüge fräßen die günstigen Waren auf.
const CASH_DISCOUNT_CUT := 0.4
const BARGAIN_HUNTER_CUT := 0.3

## Charm-Preis nach Rabattmarke (je Vorkommen -40 %, min. $1).
static func charm_price(base_price: int, charm_ids: Array[String]) -> int:
	var factor := pow(1.0 - CASH_DISCOUNT_CUT, charm_ids.count(Charm.CASH_DISCOUNT))
	return maxi(1, roundi(float(base_price) * factor))

## Verkaufserlös eines Charms - Ansatzpunkt für künftige wertsteigernde Charms.
static func charm_sell_value(base_value: int, _charm_ids: Array[String]) -> int:
	return maxi(1, base_value)

## Pack-Preis: Schnäppchenjäger -30 % je Vorkommen auf JEDE Paketsorte; min. $1.
static func pack_price(base_price: int, _pack_id: String, charm_ids: Array[String]) -> int:
	var price := float(base_price)
	for charm_id in charm_ids:
		if charm_id == Charm.BARGAIN_HUNTER:
			price *= 1.0 - BARGAIN_HUNTER_CUT
	return maxi(1, int(round(price)))

## Zwinge: Chance, daß ein Stempel mit der letzten Ladung nicht ausbrennt. Je Vorkommen
## 25 %, gedeckelt, damit es Zufall bleibt.
const CLAMP_SURVIVE_CHANCE := 0.25
const CLAMP_SURVIVE_CAP := 0.75

static func pack_survive_chance(charm_ids: Array[String]) -> float:
	return minf(charm_ids.count(Charm.CLAMP) * CLAMP_SURVIVE_CHANCE, CLAMP_SURVIVE_CAP)

