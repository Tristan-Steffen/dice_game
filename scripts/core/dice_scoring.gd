class_name DiceScoring
## Reine Wertungslogik (Balatro-artig): Punkte = Basiswert × Multiplikator.
## Basiswert = feste Kategorie-Punkte + beteiligte Würfelaugen. Verwandlungs-
## Charms (CharmEffects.transform_values) ändern die Augen VOR der Erkennung -
## eine verwandelte 1 IST eine 6, auch für die Kategorie. Alle anderen Charms,
## Materialien und Module verändern nur die Wertung.

# Kategorie-Keys als Konstanten: ein Tippfehler wird Compilerfehler statt
# einer still nie zutreffenden Kategorie.
## Kein Treffer: best_hand liefert diesen Key, wenn keine Kategorie zutrifft.
const NO_HAND := ""
const TWO_KIND := "two_kind"
const TWO_PAIR := "two_pair"
const THREE_KIND := "three_kind"
const SMALL_STRAIGHT := "small_straight"
const FOUR_KIND := "four_kind"
const FULL_HOUSE := "full_house"
const THREE_PAIRS := "three_pairs"
const DOUBLE_THREE_KIND := "double_three_kind"
const FOUR_KIND_AND_PAIR := "four_kind_and_pair"
const LARGE_STRAIGHT := "large_straight"
const FIVE_KIND := "five_kind"
const SIX_KIND := "six_kind"

## Was jede Kombination EIGENES zur Hand gibt; dazu kommt alles, was ihr Licht darunter trifft (ComboRows.lit_from).
const CATEGORIES := [
	{"key": TWO_KIND, "label": "Paar", "mult": 2, "points": 4},
	{"key": TWO_PAIR, "label": "Zwei Paare", "mult": 3, "points": 4},
	{"key": THREE_KIND, "label": "Dreierpasch", "mult": 3, "points": 8},
	{"key": SMALL_STRAIGHT, "label": "Kleine Straße", "mult": 3, "points": 8},
	{"key": FOUR_KIND, "label": "Viererpasch", "mult": 1, "points": 2},
	{"key": FULL_HOUSE, "label": "Full House", "mult": 1, "points": 2},
	{"key": THREE_PAIRS, "label": "Drei Zweierpäsche", "mult": 2, "points": 4},
	{"key": DOUBLE_THREE_KIND, "label": "Doppelter Dreierpasch", "mult": 1, "points": 3},
	{"key": FOUR_KIND_AND_PAIR, "label": "Viererpasch mit Paar", "mult": 1, "points": 3},
	{"key": LARGE_STRAIGHT, "label": "Große Straße", "mult": 2, "points": 4},
	{"key": FIVE_KIND, "label": "Fünferpasch", "mult": 3, "points": 7},
	{"key": SIX_KIND, "label": "Sechserpasch", "mult": 3, "points": 8},
]

# Prestigeträchtigste zuerst: best_hand() nimmt den ERSTEN Treffer dieser Liste,
# ohne Punktvergleich. So stehen spezifischere Häuser (3+3, 4+2) vor Full
# House/Zwei Paare, die sie sonst mit abdecken würden.
const HAND_PRIORITY := [
	SIX_KIND, FIVE_KIND, LARGE_STRAIGHT, FOUR_KIND_AND_PAIR, DOUBLE_THREE_KIND,
	THREE_PAIRS, FOUR_KIND, FULL_HOUSE, SMALL_STRAIGHT, THREE_KIND, TWO_PAIR, TWO_KIND,
]

## Drossel (ctx-Schlüssel): Array der gedrosselten Kategorien - sie werten 0,
## best_hand fällt auf die nächstbeste zutreffende zurück. Mehrzahl, weil Regeln (Stammgast, Allrounder, Standardprotokoll) die Liste wachsen lassen.
const CTX_THROTTLED := "throttled"
## Lichtquellen, deren Licht einen Nebenschluss trifft: bei ihnen zählen alle gereichten Würfel mit.
const CTX_SHUNTED := "shunted"
## LICHTQUELLE: die ranghöchste LIEGENDE Kombination, auch wenn weniger gewählt ist. Abwählen bringt so nie andere Module.
const CTX_LIGHT := "light"

## Woher das Licht der Kombination key fällt; ohne Ansage aus ihr selbst.
static func light_start(ctx: Dictionary, key: String) -> String:
	var source := String(ctx.get(CTX_LIGHT, NO_HAND))
	return source if source != NO_HAND else key

## Grundwert samt Wachstum alles Getroffenen: (Punkte, Mult).
static func light_values(ctx: Dictionary, start: String) -> Vector2i:
	var sum := Vector2i.ZERO
	for plate in ComboRows.lit_from(start):
		sum += plate_values(ctx, plate)
	return sum

## Was eine Kombination Eigenes gibt, samt ihrem Wachstum: (Punkte, Mult).
static func plate_values(ctx: Dictionary, key: String) -> Vector2i:
	return Vector2i(points_for(key), mult_for(key)) + combo_growth_in(ctx, key)

## Ob eine Kategorie in diesem Wurf gedrosselt ist.
static func is_throttled(key: String, ctx: Dictionary) -> bool:
	var throttled: Array = ctx.get(CTX_THROTTLED, [])
	return throttled.has(key)

## Augen-Filter (ctx-Schlüssel) einer Hand: Parität und Grenzen (beide einschließlich). Er greift VOR
## der Erkennung - ausgeschlossene Würfel bilden keine Gruppe und keine Straße.
const CTX_PARITY := "parity"
const PARITY_ANY := 0
const PARITY_ODD := 1
const PARITY_EVEN := 2
const CTX_PIPS_MIN := "pips_min"
const CTX_PIPS_MAX := "pips_max"

## Slots, die unter dem Augen-Filter überhaupt werten dürfen. KEINE Essenz
## nimmt einen Würfel aus der Sperre - auch Krypton nicht, dessen "zählt immer
## mit" die Kombination weitet, nicht die Klausel aushebelt.
static func legal_indices(dice: Array[int], ctx: Dictionary) -> Array[int]:
	var legal: Array[int] = []
	var parity := int(ctx.get(CTX_PARITY, PARITY_ANY))
	for i in dice.size():
		if parity != PARITY_ANY and (absi(dice[i]) % 2 == 1) != (parity == PARITY_ODD):
			continue
		if ctx.has(CTX_PIPS_MIN) and dice[i] < int(ctx[CTX_PIPS_MIN]):
			continue
		if ctx.has(CTX_PIPS_MAX) and dice[i] > int(ctx[CTX_PIPS_MAX]):
			continue
		legal.append(i)
	return legal

## Die legalen Würfel als eigene Liste - qualifies/participating rechnen darauf
## und der Aufrufer bildet die Indizes über legal_indices zurück.
static func _legal_dice(dice: Array[int], legal: Array[int]) -> Array[int]:
	var sub: Array[int] = []
	for i in legal:
		sub.append(dice[i])
	return sub

## Essenz-Glieder (ctx-Schlüssel): dieselbe Form, aber JE WÜRFEL-TRIGGER einmal
## gefeuert - das Röntgenlicht belichtet bei jedem Antritt.
const CTX_ESSENCE_LINKS := "essence_links"

## Die Essenz-Glieder eines Slots, aufgeteilt auf die Würfel-Trigger: je Antritt
## die Glieder dieses Antritts (Manometer wiederholt sie). Die Werte wandern über
## die ganze Reihe weiter - ein Knochen-Glied
## zählt beim zweiten Antritt den gewachsenen Wert, und genau dort landet auch die
## Def, weil apply_take_effects dieselbe Zahl von Zündungen läuft.
static func essence_link_groups(ctx: Dictionary, slot: int, die_triggers: int, repeat: int,
		charm_ids: Array[String], essence_ids: Array[String], clause_growth: int = 0) -> Array:
	var links: Dictionary = ctx.get(CTX_ESSENCE_LINKS, {})
	var base: Array = links.get(slot, [])
	var groups: Array = []
	if base.is_empty():
		return groups
	var running := {}
	for _t in maxi(0, die_triggers):
		var group: Array = []
		for _r in maxi(1, repeat):
			for link: Dictionary in base:
				var face := int(link["face"])
				var value: int = running.get(face, int(link["value"]))
				var entry := link.duplicate()
				entry["value"] = value
				group.append(entry)
				running[face] = MaterialEffects.mutate_link_value_once(value, String(link["material"]),
					charm_ids, int(link.get("level", 1)), essence_ids, clause_growth)
		groups.append(group)
	return groups

## Die Essenz-Glieder EINES Würfel-Triggers ([] = keine).
static func essence_links_at(groups: Array, trigger_index: int) -> Array:
	return groups[trigger_index] if trigger_index >= 0 and trigger_index < groups.size() else []

## Material-Stufen (ctx-Schlüssel): Dictionary Slot -> {"level": Stufe} (den Firnis legt
## erst counted_ctx darauf) des Materials der OBEREN Seite (0 = keins). Wie die
## Essenz-Glieder löst der Aufrufer das EINMAL auf.
const CTX_MATERIAL_LEVELS := "material_levels"

## Quarz-Auslösungen des Slots aus Material und Stufe.
static func quartz_extra(materials: Array[String], slot: int, ctx: Dictionary, charm_ids: Array[String]) -> int:
	var material: String = materials[slot] if slot < materials.size() else ""
	return MaterialEffects.quartz_activations(material, MaterialEffects.level_in(level_info_for(ctx, slot)), charm_ids)

## Weitergabe der Quarz-Auslösungen über die Reihe (ExpansionRig.pass_quartz), aus Material und Stufe.
static func quartz_passing(order: Array[int], materials: Array[String], ctx: Dictionary, rig: ExpansionRig, charm_ids: Array[String]) -> Dictionary:
	var own := {}
	var tops := {}
	for i in order:
		own[i] = quartz_extra(materials, i, ctx, charm_ids)
		tops[i] = materials[i] if i < materials.size() else ""
	return rig.pass_quartz(order, own, tops)

## Material-Infos des Slots aus dem ctx ({} = Stufe 1, siehe MaterialEffects.level_in).
static func level_info_for(ctx: Dictionary, slot: int) -> Dictionary:
	var levels: Dictionary = ctx.get(CTX_MATERIAL_LEVELS, {})
	return levels.get(slot, {})

## Essenzen (ctx-Schlüssel): Dictionary Slot -> Essenz-id ("" = keine). Wie die
## Essenz-Glieder löst der Aufrufer das EINMAL auf, damit Vorschau, Nehmen
## und Farkle-Vergleich dieselben Würfel beseelt sehen.
const CTX_ESSENCES := "essences"

## Phosphoreszenz-Speicher (ctx-Schlüssel): Dictionary Slot -> gespeicherte
## Basispunkte bzw. gespeicherter Mult (Leuchtstoffröhre). Zustand am Würfel-
## Exemplar, den nur GameRun führt - er überlebt die Etappe und wächst mit jeder
## Wertung; die Wertung legt ihn nur obendrauf, gebucht wird beim Nehmen.
const CTX_PHOSPHOR_STORE := "phosphor_store"
const CTX_PHOSPHOR_MULT := "phosphor_mult"

## Zähler DIESES Blocks in der Etappe (GameRun.block_mark): Auslösungen und Krits seiner bisherigen
## Hände (Dunkelkammer, Gewitterfront), diese Hände selbst (Mitternachtssonne), seine Fumbles (Vulkanblitz).
const CTX_BLOCK_TRIGGERS := "block_triggers"
const CTX_BLOCK_CRITS := "block_crits"
const CTX_BLOCK_HANDS := "block_hands"
const CTX_BLOCK_FUMBLES := "block_fumbles"

## Die erste genommene Hand der Etappe (GameRun.first_hand; fehlt = ja).
const CTX_FIRST_HAND := "first_hand"

static func first_hand_in(ctx: Dictionary) -> bool:
	return bool(ctx.get(CTX_FIRST_HAND, true))

## Hand-weiter Lauf-/Etappenzustand (ctx-Schlüssel, alle int): gelagerte Energie
## (Tscherenkow, Standby-Licht), Etappen-Nummer (Kilometerzähler), der run-lange
## Vulkanblitz-Zähler (Aschewolke).
const CTX_ENERGY := "energy"
const CTX_STAGE := "stage_number"
const CTX_CHARM_SLOTS := "charm_slots"
const CTX_ASH_FUMBLES := "ash_fumbles"

## Augen der Ablage (ctx-Schlüssel): die OBEN liegenden Werte aller abgelegten
## Würfel dieser Etappe, in Ablage-Reihenfolge. Live aus den Defs gebildet, damit
## spätere Wertwandel durchschlagen (Fuchsfeuer, Pilzgeflecht).
const CTX_DISCARD_VALUES := "discard_values"

## Die oben liegenden Werte der Ablage ([] = leere Ablage).
static func discard_values_in(ctx: Dictionary) -> Array[int]:
	var out: Array[int] = []
	out.assign(ctx.get(CTX_DISCARD_VALUES, []))
	return out

## Was der Vulkanblitz auf ×1 legt: VOLCANIC_PER_FUMBLE je Fumble dieses Blocks, mit
## Aschewolke +1 je Fumble des run-langen Zählers.
static func volcanic_bonus_in(ctx: Dictionary, charm_ids: Array[String]) -> int:
	var bonus := int(ctx.get(CTX_BLOCK_FUMBLES, 0)) * EssenceEffects.VOLCANIC_PER_FUMBLE
	if charm_ids.has(Charm.ASH_CLOUD):
		bonus += int(ctx.get(CTX_ASH_FUMBLES, 0))
	return maxi(0, bonus)

## Gleichschliff (ctx-Schlüssel): Slot -> [obere Zahl, Zahl der Seiten, die sie tragen]. Aus den Defs gelesen, weil die Hooks die
## Würfel nicht kennen; slot-gebunden, also umgeschlüsselt. Bedingung und Betrag stehen damit bei Handbeginn fest.
const CTX_EQUAL_FACES := "equal_faces"

static func equal_faces_for(ctx: Dictionary, slot: int) -> Array:
	return (ctx.get(CTX_EQUAL_FACES, {}) as Dictionary).get(slot, NO_EQUAL_FACES)

const NO_EQUAL_FACES := [0, 0]

## Gewertet wird beim Boss (ctx-Schlüssel): das Elmsfeuer glüht dort vierfach.
const CTX_AT_BOSS := "at_boss"

## Wege des Laufs (ctx-Schlüssel, ItemPath-Schlüssel -> Schritt), aus GameRun.charm_score_ctx.
const CTX_PATHS := "paths"
## Krit je Ebene der Lichtquelle (Reihe wie ComboRows -> Faktor), nur gekaufte.
const CTX_ROW_CRITS := "row_crits"

static func paths_in(ctx: Dictionary) -> Dictionary:
	return ctx.get(CTX_PATHS, {})

static func row_crit_in(ctx: Dictionary, key: String) -> float:
	return float((ctx.get(CTX_ROW_CRITS, {}) as Dictionary).get(ComboRows.row_of(light_start(ctx, key)), 1.0))

## Wirkt der Anlasser? In der ersten Hand, am Meisterschritt in der ersten jedes Blocks.
static func starter_fires(ctx: Dictionary) -> bool:
	return first_hand_in(ctx) or int(ctx.get(CTX_BLOCK_HANDS, 0)) == 0 \
		and ItemPath.mastered(paths_in(ctx), ItemPath.part(ComboPart.STARTER))

## Material-Seiten je Würfel (ctx-Schlüssel, Slot -> Zahl; Inventur), slot-gebunden wie CTX_EQUAL_FACES.
const CTX_DIE_MATERIALS := "die_materials"

static func die_materials_for(ctx: Dictionary, slot: int) -> int:
	return int((ctx.get(CTX_DIE_MATERIALS, {}) as Dictionary).get(slot, 0))

## Gezeigte Augen ALLER liegenden Würfel, wenn nur eine Auswahl gewertet wird (Vorreiter,
## Zwillingsring; CharmEffects.pit_values). Hand-weit, ohne Umschlüsselung.
const CTX_PIT_VALUES := "pit_values"

## Expansions (ctx-Schlüssel, hand-weit): das ExpansionRig, in der Wertung nur gelesen.
## Fehlt es (oder ist es leer), läuft die Wertung wie ohne Rig und kostet nichts.
const CTX_RIG := "expansion_rig"
## Hand-Fakten des Rigs: {money, block, shader: {key: Vector2}}.
const CTX_RIG_FACTS := "rig_facts"
## Beim Nehmen EINMAL gewürfelt (GameRun.roll_hand_chance): {extra: {slot: n}, chain, threads}.
const CTX_RIG_PLAN := "rig_plan"
## Fumble-Vergleich und Neuwurf-Chance: ohne Expansion-Schritte, Schluß-Faktoren und Rekursion.
const CTX_RIG_SAFE := "rig_safe"

static func rig_of(ctx: Dictionary) -> ExpansionRig:
	var rig: ExpansionRig = ctx.get(CTX_RIG, null)
	if rig == null or rig.is_empty():
		return null
	return rig

## Basis eines Rig-Betrags: abgerundet, die Wertung rechnet die Basis ganzzahlig.
static func rig_base(amount: float) -> float:
	return floorf(amount + 0.000001)

## Das EINE Verschmelzen: ceil(Basis × max(1, Mult) × Schluß-Faktor) als float, über 1e308 INF, nie NaN.
static func merge_points(base: float, mult: float, final_x: float = 1.0) -> float:
	if not (base > 0.0):
		return 0.0
	var v := base * maxf(1.0, mult) * final_x
	# NaN entsteht nur aus INF × 0 - übergelaufen zählt als INF.
	if is_nan(v) or is_nan(mult):
		return INF
	return maxf(0.0, ceilf(v))

## Was das Rig an EINER Hand ändert, einmal je Hand gerechnet ({} ohne Rig). order = die
## gewertete Reihe. {passed: {slot: weitergegebene Quarz-Auslösungen}, hits, install, extra: {slot: n},
## growth: {key: Vector2} des Getroffenen, growth_all: {key: Vector2}, materials, chain, threads, steps, finals}.
static func rig_hand(key: String, order: Array[int], materials: Array[String], ctx: Dictionary, charm_ids: Array[String]) -> Dictionary:
	var rig := rig_of(ctx)
	if rig == null:
		return _domino_hand(ctx)
	var passing := quartz_passing(order, materials, ctx, rig, charm_ids)
	var hits: Array = passing["hits"]
	var scored_materials: Array[String] = []
	var scored_levels: Array[int] = []
	for i in order:
		scored_materials.append(materials[i] if i < materials.size() else "")
		scored_levels.append(MaterialEffects.level_in(level_info_for(ctx, i)))
	var safe := bool(ctx.get(CTX_RIG_SAFE, false))
	var plan: Dictionary = {} if safe else ctx.get(CTX_RIG_PLAN, {})
	# Ohne Plan zählt nur der sichere Teil des Threadings, nie eine Kette.
	var extra: Dictionary = plan["extra"] if plan.has("extra") else rig.thread_quartz(hits)
	var facts: Dictionary = ctx.get(CTX_RIG_FACTS, {})
	var growth_all := rig.shader_growth(key, {"materials": scored_materials, "levels": scored_levels})
	var stored: Dictionary = facts.get("shader", {})
	# Je getroffener Kombination ihr Wachstum: {key: Vector2}.
	var growth := {}
	for plate in ComboRows.lit_from(light_start(ctx, key)):
		growth[plate] = stored.get(plate, Vector2.ZERO) + growth_all.get(plate, Vector2.ZERO)
	var out := {"passed": passing["passed"], "hits": hits, "install": passing["install"],
		"extra": extra, "growth": growth, "growth_all": growth_all, "materials": scored_materials,
		"chain": plan.get("chain", {}), "threads": plan.get("threads", {}),
		"steps": [] as Array[Dictionary], "finals": [] as Array[Dictionary]}
	if not safe:
		var step_facts := facts.duplicate()
		step_facts["first_hand"] = first_hand_in(ctx)
		step_facts["scored"] = order
		step_facts["materials"] = scored_materials
		step_facts["quartz_hits"] = hits
		step_facts["chain"] = out["chain"]
		out["steps"] = rig.hand_steps(key, step_facts)
		out["finals"] = rig.final_steps(key, step_facts)
	return out

## Ohne Rig trägt der Plan nur die Kette des Dominosteins ({} = keine).
static func _domino_hand(ctx: Dictionary) -> Dictionary:
	var extra: Dictionary = (ctx.get(CTX_RIG_PLAN, {}) as Dictionary).get("extra", {})
	if extra.is_empty():
		return {}
	return {"passed": {}, "hits": [], "install": {}, "extra": extra, "growth": {}, "growth_all": {},
		"materials": [] as Array[String], "chain": {}, "threads": {},
		"steps": [] as Array[Dictionary], "finals": [] as Array[Dictionary]}

## Vom Spieler in der Grube gelegte Zählreihenfolge (Array von Slot-Indizes).
## Eine ANSAGE, kein Messwert: die Reihe wird aus diesem Array gerendert, nie
## umgekehrt aus den Würfelpositionen gelesen - nur so sind Vorschau, Zug,
## Farkle-Vergleich und Zähl-Animation garantiert derselben Meinung.
const CTX_PLAYER_ORDER := "player_order"
## Dauerhaftes Wachstum je Kombination (Rampenlicht): key -> Vector2i(Basis, Mult).
const CTX_COMBO_GROWTH := "combo_growth"

## Wachstum der Kombination key aus dem ctx; es zählt zu ihrem Grundwert.
static func combo_growth_in(ctx: Dictionary, key: String) -> Vector2i:
	return ctx.get(CTX_COMBO_GROWTH, {}).get(key, Vector2i.ZERO)
## Rang eines Würfels, den die Ansage nicht nennt.
const UNRANKED := 1 << 30

static func essences_in(ctx: Dictionary) -> Dictionary:
	return ctx.get(CTX_ESSENCES, {})

## Die Essenzen, die beim Zählen der Reihe order wirken (Quintessenz borgt ihre Nachbarn).
static func counted_essences(ctx: Dictionary, order: Array[int], charm_ids: Array[String]) -> Dictionary:
	return EssenceEffects.effective_sets(essences_in(ctx), order, EssenceEffects.borrows_whole_hand(charm_ids))

## Der ctx der ZÄHLUNG: geborgte Essenzen eingesetzt, der Firnis auf Stufen und Glieder gelegt.
## Nur einmal je Hand anwenden, hinter hand_shape.
static func counted_ctx(ctx: Dictionary, order: Array[int], charm_ids: Array[String]) -> Dictionary:
	var needed := false
	for slot in essences_in(ctx):
		var own := EssenceEffects.set_at(essences_in(ctx), slot)
		needed = needed or own.has(Essence.QUINTESSENCE) or own.has(Essence.VARNISH)
	if not needed:
		return ctx
	var sets := counted_essences(ctx, order, charm_ids)
	var levels: Dictionary = (ctx.get(CTX_MATERIAL_LEVELS, {}) as Dictionary).duplicate()
	var links: Dictionary = (ctx.get(CTX_ESSENCE_LINKS, {}) as Dictionary).duplicate()
	for slot in sets:
		var ids := EssenceEffects.set_at(sets, slot)
		# Die Gegenseite der Quintessenz reist immer mit, sie zündet nur mit geborgtem Röntgenlicht.
		if ids.has(Essence.QUINTESSENCE) and not ids.has(Essence.XRAY):
			links.erase(slot)
		if EssenceEffects.level_boost_of(ids) <= 0:
			continue
		levels[slot] = {"level": EssenceEffects.boosted_level(MaterialEffects.level_in(levels.get(slot, {})), ids)}
		if links.has(slot):
			var raised: Array = []
			for link: Dictionary in links[slot]:
				var entry := link.duplicate()
				entry["level"] = EssenceEffects.boosted_level(int(link.get("level", 1)), ids)
				raised.append(entry)
			links[slot] = raised
	var out := ctx.duplicate()
	out[CTX_ESSENCES] = sets
	out[CTX_MATERIAL_LEVELS] = levels
	out[CTX_ESSENCE_LINKS] = links
	return out

## Gespeicherte Basispunkte des Slots (Phosphoreszenz; 0 = leer).
static func phosphor_store_for(ctx: Dictionary, slot: int) -> float:
	var store: Dictionary = ctx.get(CTX_PHOSPHOR_STORE, {})
	return float(store.get(slot, 0.0))

## Gespeicherter Mult des Slots (Phosphoreszenz + Leuchtstoffröhre; 0 = leer).
static func phosphor_mult_for(ctx: Dictionary, slot: int) -> float:
	var store: Dictionary = ctx.get(CTX_PHOSPHOR_MULT, {})
	return float(store.get(slot, 0.0))

## Die GEZEIGTEN Werte: erst die Charm-Verwandlungskette, dann die Essenz-Linse
## (Wasserstoff verdoppelt). Alles, was erkennt, ordnet oder zielt, rechnet auf
## ihnen; der physische Wert (raw) bleibt davon unberührt.
static func shown_values(dice: Array[int], charm_ids: Array[String], ctx: Dictionary = {}) -> Array[int]:
	var sets := essences_in(ctx)
	if sets.is_empty():
		return CharmEffects.transform_values(dice, charm_ids)
	var out: Array[int] = []
	for i in dice.size():
		out.append(shown_value(dice[i], charm_ids,
			EssenceEffects.before_count(EssenceEffects.set_at(sets, i))))
	return out

## Gezeigter Wert EINER Seite - dieselbe Reihenfolge wie shown_values.
static func shown_value(value: int, charm_ids: Array[String], essence_ids: Array[String]) -> int:
	return EssenceEffects.lens_value_of(essence_ids, CharmEffects.transform_value(value, charm_ids))

## Anzeige-Beispiele der Kombinationsliste; per Test gegen die echte Wertung
## geprüft (best_hand(Beispiel) muss genau seine Kategorie liefern).
const EXAMPLE_DICE := {
	TWO_KIND: [6, 6],
	TWO_PAIR: [6, 6, 5, 5],
	THREE_KIND: [6, 6, 6],
	SMALL_STRAIGHT: [1, 2, 3, 4, 5],
	FOUR_KIND: [6, 6, 6, 6],
	FULL_HOUSE: [6, 6, 6, 1, 1],
	THREE_PAIRS: [6, 6, 5, 5, 4, 4],
	DOUBLE_THREE_KIND: [6, 6, 6, 5, 5, 5],
	FOUR_KIND_AND_PAIR: [6, 6, 6, 6, 1, 1],
	LARGE_STRAIGHT: [1, 2, 3, 4, 5, 6],
	FIVE_KIND: [6, 6, 6, 6, 6],
	SIX_KIND: [6, 6, 6, 6, 6, 6],
}

static func label_for(key: String) -> String:
	for cat in CATEGORIES:
		if cat["key"] == key:
			return cat["label"]
	return key

## Reiner Kategorie-Mult.
static func mult_for(key: String) -> int:
	for cat in CATEGORIES:
		if cat["key"] == key:
			return cat["mult"]
	return 1

## Feste Basispunkte ("Chips") der Kategorie.
static func points_for(key: String) -> int:
	for cat in CATEGORIES:
		if cat["key"] == key:
			return cat["points"]
	return 0

## Der Joker-Slot (Polarlicht) oder -1. Legendär und damit Unikat: es kann NIE
## mehr als einen geben, darum genügt EIN Index statt einer Liste.
static func wild_slot(ctx: Dictionary) -> int:
	var essences := essences_in(ctx)
	for slot in essences:
		if EssenceEffects.is_wild(EssenceEffects.essence_at(essences, int(slot))):
			return int(slot)
	return -1

## Die Zahl, zu der sich der Joker (Polarlicht) für diese Kategorie macht - 0,
## wenn keiner mitspielt oder keine Belegung trägt. Dieselbe Wahl wie
## participating_indices: der höchste Wert, der die Kategorie hält. Nur der
## Polarfilter fragt danach, er kritet mit ihr.
static func wild_value(key: String, shown: Array[int], ctx: Dictionary, charm_ids: Array[String] = []) -> int:
	var legal := legal_indices(shown, ctx)
	var wild := _wild_index_in(legal, ctx)
	if wild < 0:
		return 0
	var sub := (shown if legal.size() == shown.size() else _legal_dice(shown, legal)).duplicate()
	for value in range(WILD_MAX, 0, -1):
		sub[wild] = value
		if _qualifies_plain(key, sub, charm_ids):
			return value
	return 0

## Der Joker probiert jede Kombinationsziffer: 10 steht für die 0.
const WILD_MAX := 10

## Position des Jokers INNERHALB der gefilterten Liste (-1, wenn er gar nicht
## mitspielt - der Paritätsfilter urteilt über seine AUFGEDRUCKTE Zahl).
static func _wild_index_in(legal: Array[int], ctx: Dictionary) -> int:
	var slot := wild_slot(ctx)
	return legal.find(slot) if slot >= 0 else -1

## Trifft die Kategorie zu? Mit Joker wird jede Belegung durchprobiert - die
## Ersetzung passiert NUR hier in der Erkennung, nach dem legalen Filter.
## charm_ids: nur die Zahnlücke greift in die Erkennung ein (Straße mit Loch).
static func qualifies(key: String, dice: Array[int], ctx: Dictionary = {}, charm_ids: Array[String] = []) -> bool:
	var legal := legal_indices(dice, ctx)
	var sub := dice if legal.size() == dice.size() else _legal_dice(dice, legal)
	var wild := _wild_index_in(legal, ctx)
	if wild < 0:
		return _qualifies_plain(key, sub, charm_ids)
	for value in range(WILD_MAX, 0, -1):
		var variant := sub.duplicate()
		variant[wild] = value
		if _qualifies_plain(key, variant, charm_ids):
			return true
	return false

static func _qualifies_plain(key: String, dice: Array[int], charm_ids: Array[String] = []) -> bool:
	match key:
		SIX_KIND:
			return _has_count_at_least(dice, 6)
		FIVE_KIND:
			return _has_count_at_least(dice, 5)
		LARGE_STRAIGHT:
			return _has_straight_of_length(dice, 6, charm_ids)
		FOUR_KIND_AND_PAIR:
			return _has_count_and_other_count(dice, 4, 2)
		DOUBLE_THREE_KIND:
			return _has_two_groups_with_at_least(dice, 3)
		THREE_PAIRS:
			return _count_groups_with_at_least(dice, 2) >= 3
		FOUR_KIND:
			return _has_count_at_least(dice, 4)
		FULL_HOUSE:
			return _has_count_and_other_count(dice, 3, 2)
		SMALL_STRAIGHT:
			return _has_straight_of_length(dice, 5, charm_ids)
		THREE_KIND:
			return _has_count_at_least(dice, 3)
		TWO_PAIR:
			return _count_groups_with_at_least(dice, 2) >= 2
		TWO_KIND:
			return _has_count_at_least(dice, 2)
	return false

## Wertet eine Kategorie in FESTER Trigger-Reihenfolge (keine Ausnahmen):
## Würfel in Reihen-Ordnung (trigger_order; je Zündung Augen, Material,
## würfelgebundene Charms - Knochen/Glas wandeln den Wert zwischen den
## Zündungen; je Würfel-Trigger danach das Essenz-Glied), dann
## statische Charms strikt in Besitz-Reihenfolge (Boni UND Krits an ihrer
## Position), zuletzt das EINE Verschmelzen. materials: DieMaterial-id je Slot
## ("" = keins). ctx: Wurf-/Etappen-Zustand - dort steht auch, ob es die erste Hand ist.
static func score_category(key: String, dice: Array[int], charm_ids: Array[String] = [], _is_first_hand: bool = false, materials: Array[String] = [], combo_parts: Dictionary = {}, ctx: Dictionary = {}) -> float:
	# raw = die PHYSISCHEN Seitenwerte; nur auf ihnen läuft der Wertwandel
	# (Knochen/Glas/Helium), damit die Wertung genau dort landet, wo die Def landet.
	var raw := dice
	dice = shown_values(dice, charm_ids, ctx)
	if is_throttled(key, ctx) or not qualifies(key, dice, ctx, charm_ids):
		return 0.0
	if bool(ctx.get(CharmEffects.CTX_MUTED, false)):
		return 0.0
	var pair := _base_and_mult(key, dice, raw, charm_ids, materials, combo_parts, ctx)
	# Die EINZIGE Rundung der ganzen Rechnung, hinter den Schluß-Faktoren der Expansions.
	return merge_points(float(pair[0]), float(pair[1]), float(pair[2]))

## Alle zutreffenden, ungedrosselten Kategorien, ranghöchste zuerst - der Filter läuft EINMAL.
## with_throttled nimmt gedrosselte mit (Fumble-Rang).
static func qualifying_keys(shown: Array[int], ctx: Dictionary = {}, charm_ids: Array[String] = [], with_throttled := false) -> Array[String]:
	var out: Array[String] = []
	var legal := legal_indices(shown, ctx)
	var sub := shown if legal.size() == shown.size() else _legal_dice(shown, legal)
	var wild := _wild_index_in(legal, ctx)
	var variants: Array = [sub]
	if wild >= 0:
		variants.clear()
		for value in range(WILD_MAX, 0, -1):
			var variant := sub.duplicate()
			variant[wild] = value
			variants.append(variant)
	for key in HAND_PRIORITY:
		if not with_throttled and is_throttled(key, ctx):
			continue
		for variant: Array[int] in variants:
			if _qualifies_plain(key, variant, charm_ids):
				out.append(key)
				break
	return out

## Kompletter Kombi-Multiplikator - die Mult-Seite derselben Rechnung; min. 1.
## Eine Quelle für Rechnung UND Anzeige.
static func _total_mult(key: String, dice: Array[int], charm_ids: Array[String], materials: Array[String], combo_parts: Dictionary, ctx: Dictionary) -> float:
	var raw := dice
	dice = shown_values(dice, charm_ids, ctx)
	return maxf(1.0, _base_and_mult(key, dice, raw, charm_ids, materials, combo_parts, ctx)[1])

## [Basis, Mult] einer Kategorie für die Vorschau; float64, weil Vector2 nur 32 Bit trägt (~3e38).
static func base_and_mult(key: String, dice: Array[int], charm_ids: Array[String] = [], materials: Array[String] = [], combo_parts: Dictionary = {}, ctx: Dictionary = {}) -> PackedFloat64Array:
	var raw := dice
	dice = shown_values(dice, charm_ids, ctx)
	if is_throttled(key, ctx) or not qualifies(key, dice, ctx, charm_ids):
		return PackedFloat64Array([0.0, 0.0])
	var pair := _base_and_mult(key, dice, raw, charm_ids, materials, combo_parts, ctx)
	return PackedFloat64Array([float(pair[0]), maxf(1.0, pair[1])])

## Wie base_and_mult, dazu der Schluß-Faktor der Expansions ([2]: 1 = keiner, 0 = Bootloader).
static func base_mult_final(key: String, dice: Array[int], charm_ids: Array[String] = [], materials: Array[String] = [], combo_parts: Dictionary = {}, ctx: Dictionary = {}) -> PackedFloat64Array:
	var raw := dice
	dice = shown_values(dice, charm_ids, ctx)
	if is_throttled(key, ctx) or not qualifies(key, dice, ctx, charm_ids):
		return PackedFloat64Array([0.0, 0.0, 1.0])
	var pair := _base_and_mult(key, dice, raw, charm_ids, materials, combo_parts, ctx)
	return PackedFloat64Array([float(pair[0]), maxf(1.0, pair[1]), float(pair[2])])

## Zählreihenfolge der Würfelphase: die Reihe, wie sie beim Nehmen aufgereiht
## liegt - KOMBINATIONS-ERST. Die Kombinationswürfel bilden Blöcke je
## Kombinationsziffer; die Blöcke stehen nach GRÖSSE absteigend, bei gleicher
## Größe nach Ziffer absteigend, innerhalb eines Blocks nach gezeigtem Wert
## absteigend und bei Gleichstand kleinster Slot zuerst. Dahinter die bloß
## MITGEWERTETEN (Vollzähler, Krypton) nach derselben Wert/Slot-Regel.
## So bleibt eine Gruppe beisammen: ein Full House zählt 3-3-3-5-5, nie 5-5-3-3-3.
## Deterministisch aus den Werten, damit Vorschau, Wertung und Grubenanimation
## identisch laufen (die Ordnung ist wertungsrelevant: Echo-Kammer,
## Stroboskop, Miasma, Radon).
## declared = die vom Spieler in der Grube gelegte Reihenfolge (Slot-Indizes).
## Ist sie leer, gilt die kanonische Regel; liegt sie an, ERSETZT sie diesen
## Rang: die Anordnung der Hand ist eine Ansage des Spielers, keine Ableitung
## aus der Physik. Keine Essenz greift mehr in die Reihenfolge ein.
## participating = die Kombinationswürfel. Ohne sie (ältere Aufrufer) gibt es
## keine Blöcke und die Reihe fällt auf die reine Wert-Ordnung zurück.
static func trigger_order(scored: Array[int], dice: Array[int], declared: Array = [], participating: Array[int] = []) -> Array[int]:
	var order := scored.duplicate()
	var rank := {}
	for i in declared.size():
		rank[int(declared[i])] = i
	var block_rank := _block_ranks(dice, participating)
	order.sort_custom(func(a: int, b: int) -> bool:
		if not rank.is_empty():
			# Nicht angesagte Würfel hängen sich hinten an und sortieren sich
			# untereinander wieder kanonisch (gleicher Platzhalter-Rang).
			var ra: int = rank.get(a, UNRANKED)
			var rb: int = rank.get(b, UNRANKED)
			if ra != rb:
				return ra < rb
		var ba: int = block_rank.get(a, UNRANKED)
		var bb: int = block_rank.get(b, UNRANKED)
		if ba != bb:
			return ba < bb
		return dice[a] > dice[b] or (dice[a] == dice[b] and a < b))
	return order

## Slot -> Gruppe der Kombination (0 = vorderste): jedes Paar, jeder Drilling
## seine eigene, eine Straße ist EINE.
static func combo_groups(key: String, dice: Array[int], participating: Array[int]) -> Dictionary:
	if key == SMALL_STRAIGHT or key == LARGE_STRAIGHT:
		var whole := {}
		for slot in participating:
			whole[slot] = 0
		return whole
	return _block_ranks(dice, participating)

## Slot -> Rang seines Kombinations-Blocks (0 = vorderster). Blöcke nach Größe
## absteigend, bei gleicher Größe nach Kombinationsziffer absteigend; der
## Gleichstand muss AUSDRÜCKLICH brechen, sort_custom ist nicht stabil.
static func _block_ranks(dice: Array[int], participating: Array[int]) -> Dictionary:
	var ranks := {}
	if participating.is_empty():
		return ranks
	var members := {}
	for slot in participating:
		if slot < 0 or slot >= dice.size():
			continue
		var digit := _digit(dice[slot])
		if not members.has(digit):
			members[digit] = [] as Array[int]
		members[digit].append(slot)
	var digits: Array[int] = []
	digits.assign(members.keys())
	digits.sort_custom(func(a: int, b: int) -> bool:
		var sa: int = (members[a] as Array).size()
		var sb: int = (members[b] as Array).size()
		if sa != sb:
			return sa > sb
		return a > b)
	for k in digits.size():
		for slot: int in members[digits[k]]:
			ranks[slot] = k
	return ranks

## Der Vorspann jeder Wertung: die gewertete Menge, ihre Zählreihenfolge und der
## Echo-Slot. EINE Quelle für _base_and_mult, ScoreBreakdown und die
## Nehmen-Effekte - sonst zählten sie andere Achsen.
static func hand_shape(key: String, raw: Array[int], charm_ids: Array[String], ctx: Dictionary) -> Dictionary:
	var dice := shown_values(raw, charm_ids, ctx)
	var participating := participating_indices(key, raw, charm_ids, ctx)
	# Vollzähler weitet die gewertete Menge auf ALLE liegenden Würfel; sonst zählen
	# nur die beteiligten. Kombi-Charms (Snake Eyes & Co.) bleiben auf participating.
	var scored := CharmEffects.scored_indices(participating, dice.size(), charm_ids)
	var shunted: Array = ctx.get(CTX_SHUNTED, [])
	if shunted.has(light_start(ctx, key)):
		scored = CharmEffects.scored_indices(participating, dice.size(), [Charm.FULL_COUNTER] as Array[String])
	# Auch der Vollzähler zieht keine paritätsgesperrten Würfel herein.
	var legal := legal_indices(dice, ctx)
	if legal.size() < dice.size():
		var allowed: Array[int] = []
		for i in scored:
			if legal.has(i):
				allowed.append(i)
		scored = allowed
	# Krypton zählt IMMER mit - auch außerhalb der Kombination. Er wächst nur in
	# die gewertete Menge, nie in participating: die Erkennung und die Kombi-Charms
	# bleiben unberührt (dieselbe Trennung wie beim Vollzähler).
	var sets := essences_in(ctx)
	if not sets.is_empty():
		var extra: Array[int] = []
		for i in legal:
			if not scored.has(i) and EssenceEffects.always_scored_of(sets, i):
				extra.append(i)
		if not extra.is_empty():
			# Nie in place: ohne Vollzähler IST scored dieselbe Liste wie participating.
			var widened: Array[int] = scored.duplicate()
			widened.append_array(extra)
			widened.sort()
			scored = widened
	var order := trigger_order(scored, dice, ctx.get(CTX_PLAYER_ORDER, []), participating)
	return {
		"dice": dice,
		"participating": participating,
		"scored": scored,
		"order": order,
		# "Zuerst gewertet" heißt KOPF DER REIHE, nicht kleinster Slot - eine
		# gelegte Ansage verschiebt Echo-Kammer und Vorreiter also mit.
		"echo_slot": order[0] if not order.is_empty() else -1,
		# Schlusslicht der Reihe (Rücklicht). Bei einem einzigen Würfel ist er
		# beides und bekommt beide Zugaben.
		"tail_slot": order[order.size() - 1] if not order.is_empty() else -1,
	}

## Slots der Reihe, die insgesamt GENAU EINMAL zünden (Würfel-Achse × Seiten-
## Achse). Nur das Metronom fragt danach - ein zustandsloser die_charm_*-Hook
## kann die Auslösungen der Mitwürfel nicht kennen, also läuft die Vorabrunde,
## und auch nur dann.
static func single_trigger_slots(order: Array[int], dice: Array[int], charm_ids: Array[String], ctx: Dictionary, echo_slot: int, tail_slot: int, participating: Array[int] = [], chip_parts: Array = [], rig: Dictionary = {}, materials: Array[String] = [], key: String = "") -> Array[int]:
	var singles: Array[int] = []
	var paths := paths_in(ctx)
	var ends := ComboPartEffects.combo_ends(order, participating)
	var essences := essences_in(ctx)
	var passed: Dictionary = rig.get("passed", {})
	var rig_extra: Dictionary = rig.get("extra", {})
	var at_boss := bool(ctx.get(CTX_AT_BOSS, false))
	var block_hands := int(ctx.get(CTX_BLOCK_HANDS, 0))
	for i in order:
		var essence_ids := EssenceEffects.set_at(essences, i)
		var die_triggers := MaterialEffects.die_trigger_count(i, charm_ids, echo_slot, essence_ids, at_boss,
			EssenceEffects.extra_activations(i, order, essences, charm_ids, dice, block_hands, paths)
				+ CharmEffects.extra_die_triggers(equal_faces_for(ctx, i), charm_ids, paths, key, participating.has(i)), order.size(), tail_slot,
			participating.has(i), chip_parts, ends.x, ends.y, paths)
		var face_triggers := MaterialEffects.face_trigger_count(dice[i], charm_ids,
			int(passed.get(i, 0)) + quartz_extra(materials, i, ctx, charm_ids), essence_ids, paths, CharmEffects.sixes_before(i, order, dice))
		if die_triggers * face_triggers + int(rig_extra.get(i, 0)) == 1:
			singles.append(i)
	return singles

## [Punkte, Mult] einer getroffenen Kombination samt Shader-Wachstum (rig_hand).
static func plate_add(ctx: Dictionary, plate: String, rig_growth: Dictionary) -> PackedFloat64Array:
	var own := plate_values(ctx, plate)
	var grown: Vector2 = rig_growth.get(plate, Vector2.ZERO)
	return PackedFloat64Array([own.x + rig_base(grown.x), own.y + grown.y])

## Basis und Mult einer Hand in der festen Trigger-Reihenfolge (dice = die
## GEZEIGTEN Werte, raw = die physischen Seitenwerte). [Basis, Mult, Schluß-Faktor] -
## mult ungeklemmt und ungerundet; gerundet wird erst beim Verschmelzen.
static func _base_and_mult(key: String, dice: Array[int], raw: Array[int], charm_ids: Array[String], materials: Array[String], combo_parts: Dictionary, ctx: Dictionary) -> Array:
	var shape := hand_shape(key, raw, charm_ids, ctx)
	ctx = counted_ctx(ctx, shape["order"], charm_ids)
	var paths := paths_in(ctx)
	var participating: Array[int] = shape["participating"]
	var scored: Array[int] = shape["scored"]
	var echo_slot: int = shape["echo_slot"]
	var tail_slot: int = shape["tail_slot"]
	# Dreifacher Boden vervielfacht NUR die Basispunkte der Kombinationen, als Summe.
	var combo_factor := CharmEffects.combo_factor(charm_ids, paths)
	# Expansions: Shader wächst die Kombinationen VOR der Wertung, Runtime reicht Quarz weiter.
	var rig := rig_hand(key, shape["order"], materials, ctx, charm_ids)
	var rig_growth: Dictionary = rig.get("growth", {})
	var rig_extra: Dictionary = rig.get("extra", {})
	var light := light_start(ctx, key)
	var base := 0.0
	var mult := 0.0
	for plate in ComboRows.lit_from(light):
		var own := plate_add(ctx, plate, rig_growth)
		base += own[0]
		mult += own[1]
	base *= combo_factor
	# Kombi-Teile Steckplatz für Steckplatz, nach dem Dreifachen Boden.
	# Parallelschaltungen ziehen ihre Energie zuerst.
	var energy := maxi(0, int(ctx.get(CTX_ENERGY, 0)))
	var lit := ComboPartEffects.lit_sockets(combo_parts, light, paths)
	var chip := ComboPartEffects.merged_chip(lit, energy)
	energy -= ComboPartEffects.circuit_cost(chip)
	for step in ComboPartEffects.combo_steps(lit, starter_fires(ctx), participating.size()):
		base += float(step["points"])
		mult += float(step["mult"])
	# Acetylen und Schneidbrenner zählen die getroffenen Module.
	var combo_repeats := CharmEffects.combo_repeats(charm_ids, paths)
	base *= 1 + combo_repeats
	mult *= 1 + combo_repeats
	var part_count := ComboPartEffects.part_count(lit)
	var ends := ComboPartEffects.combo_ends(shape["order"], participating)
	var essences := essences_in(ctx)
	var passed: Dictionary = rig.get("passed", {})
	var at_boss := bool(ctx.get(CTX_AT_BOSS, false))
	# Krits dieser Hand, laufend gezählt: Ozon wächst mit ihnen, das Grubengas legt
	# je Krit davor +20 Basis auf SEINE Zündung. Die Gewitterfront startet den
	# Zähler beim Stand der Etappe statt bei null.
	var crits := EssenceEffects.block_crit_offset(charm_ids, int(ctx.get(CTX_BLOCK_CRITS, 0)))
	# Laufender Auslösungszähler der ganzen Hand (Glieder zählen mit):
	# das Photonengas sammelt das Licht aller Auslösungen vor sich - mit
	# Dunkelkammer auch das der bisherigen Hände der Etappe.
	var triggers := EssenceEffects.block_trigger_offset(charm_ids, int(ctx.get(CTX_BLOCK_TRIGGERS, 0)))
	# Einmal je Hand bestimmt, wie der Grubengas-Schritt: der Blitzableiter-
	# Zuschlag darf sich mitten in der Zählung nicht ändern.
	var ball_bonus := EssenceEffects.ball_crit_bonus(scored, essences, charm_ids)
	# Polarfilter: der Joker kritet mit der Zahl, zu der er sich macht.
	var wild := wild_slot(ctx) if charm_ids.has(Charm.POLARIZER) else -1
	var wild_eyes := wild_value(key, dice, ctx, charm_ids) if wild >= 0 else 0
	# Lauf- und Etappenzustand der dritten Welle: einmal je Hand gelesen, damit
	# sich kein Krit mitten in der Zählung verschiebt.
	# Laufender REST der Energie: der Tscherenkow verbrennt je Schlag eine.
	var block_hands := int(ctx.get(CTX_BLOCK_HANDS, 0))
	var first_hand := first_hand_in(ctx)
	var volcanic := volcanic_bonus_in(ctx, charm_ids)
	var discard_values := discard_values_in(ctx)
	# Auch ohne Materialien können Charms und Essenzen Aktivierungen stapeln.
	var has_die_bonus := not materials.is_empty() or not charm_ids.is_empty() \
		or not essences.is_empty() or not passed.is_empty() or ComboPartEffects.has_die_parts(chip)
	var order: Array[int] = shape["order"]
	# LAUFENDE Werte der GANZEN Hand, nicht je Würfel: die Ansteckung (Miasma)
	# schiebt Augen quer über die Reihe, ein später zählender Würfel zählt also
	# schon den gewachsenen Wert.
	var running_values: Array[int] = []
	for i in dice.size():
		running_values.append(raw[i] if i < raw.size() else dice[i])
	# Metronom: die einmal zündenden Würfel stehen VOR der Zählung fest.
	var singles: Array[int] = []
	if charm_ids.has(Charm.METRONOME):
		singles = single_trigger_slots(order, dice, charm_ids, ctx, echo_slot, tail_slot, participating, chip, rig, materials, key)
	# Würfelphase in Reihen-Ordnung. ZWEI Achsen: der Würfel tritt die_triggers-mal
	# an, je Antritt zündet die obere Seite face_triggers-mal; je Zündung Augen ->
	# Material -> würfelgebundene Charms (additiv, dann Krits) - siehe CharmEffects-Kopf.
	for i in order:
		var info := level_info_for(ctx, i)
		var level := MaterialEffects.level_in(info)
		var face_material: String = materials[i] if i < materials.size() else ""
		var essence_ids := EssenceEffects.set_at(essences, i)
		var in_combination := participating.has(i)
		# Phosphoreszenz kippt ihren Speicher als eigenen Basis-Eintrag aus - mit
		# Leuchtstoffröhre dazu den gespeicherten Mult.
		base += phosphor_store_for(ctx, i)
		mult += phosphor_mult_for(ctx, i)
		var die_triggers := 1
		var face_triggers := 1
		if has_die_bonus:
			die_triggers = MaterialEffects.die_trigger_count(i, charm_ids, echo_slot, essence_ids, at_boss,
				EssenceEffects.extra_activations(i, order, essences, charm_ids, dice, block_hands, paths)
				+ CharmEffects.extra_die_triggers(equal_faces_for(ctx, i), charm_ids, paths, key, participating.has(i)), order.size(), tail_slot,
				in_combination, chip, ends.x, ends.y, paths)
			# Quarz (eigenes und weitergegebenes) addiert auf der SEITEN-Achse; die Essenz bleibt
			# der einzige Faktor der Würfel-Achse.
			face_triggers = MaterialEffects.face_trigger_count(dice[i], charm_ids, int(passed.get(i, 0))
				+ MaterialEffects.quartz_activations(face_material, MaterialEffects.level_in(info), charm_ids), essence_ids,
				paths, CharmEffects.sixes_before(i, order, dice))
		# Manometer: wie oft die ESSENZ wirkt - Krit, Wachstum und Glieder, nie der
		# Würfel selbst (das bliebe ein zweiter Faktor auf der Würfel-Achse).
		var essence_repeat := EssenceEffects.essence_repeat_count(i, order, essences, charm_ids)
		# Röntgenlicht: die Gegenseite feuert JE Würfel-Trigger, direkt hinter dem
		# Zündungs-Batch dieses Antritts - ohne Chance und ohne Kette.
		var essence_links := essence_link_groups(ctx, i, die_triggers, essence_repeat,
			charm_ids, essence_ids)
		# Rekursion und Threading: weitere Zündungen als eigene Gruppe hinter den Antritten, ohne Glied.
		var rig_more := int(rig_extra.get(i, 0))
		# LAUFENDER Wert: Knochen/Glas wandeln die obere Seite ZWISCHEN den
		# Zündungen, die zweite zählt also den gewachsenen Wert. Gewandelt wird
		# der PHYSISCHE Wert (raw), die Verwandlung liegt als Linse darüber - sonst
		# endete die Simulation woanders als apply_take_effects. Augen, die Material-
		# Rechnung DIESES Würfels und die BETRÄGE der würfelgebundenen Charms folgen
		# ihm; Trigger-Ordnung, Erkennung und jede ZIELWAHL bleiben an den liegenden
		# Werten.
		for t in die_triggers + (1 if rig_more > 0 else 0):
			for f in (face_triggers if t < die_triggers else rig_more):
				var shown := shown_value(running_values[i], charm_ids, essence_ids)
				# Die gezeigten Augen gehen durch die Essenz (Antimaterie
				# kehrt um); das Photonengas legt das Licht jeder Zündung vor sich
				# obendrauf. Radon addiert hier NICHTS mehr - es schiebt die Augen
				# unten wirklich hinüber (spread_radon_once).
				base += EssenceEffects.eye_value_of(essence_ids, shown, charm_ids) \
					+ EssenceEffects.trigger_eye_bonus_of(essence_ids, triggers) \
					+ EssenceEffects.combo_part_base_of(essence_ids, part_count) \
					+ EssenceEffects.discard_eye_bonus_of(essence_ids, discard_values, charm_ids) \
					+ EssenceEffects.firedamp_base_of(essence_ids, crits)
				triggers += 1
				if has_die_bonus:
					base += float(MaterialEffects.base_bonus_once(i, materials, charm_ids, level, shown))
					mult += float(MaterialEffects.mult_once_for(face_material, shown, charm_ids, level)) \
						+ float(EssenceEffects.mult_bonus_of(essence_ids, paths)) \
						+ float(EssenceEffects.combo_part_mult_of(essence_ids, part_count, charm_ids))
					# Der BETRAG folgt dem laufenden Wert (shown), das ZIEL bleibt an den
					# liegenden Werten - eine Zählung darf sich nie selbst umzielen.
					for j in charm_ids.size():
						base += float(CharmEffects.die_charm_base_at(j, i, key, dice, charm_ids, ctx, order, shown, materials, participating))
						mult += float(CharmEffects.die_charm_mult_at(j, i, dice, charm_ids, ctx, shown))
						mult += float(CharmEffects.die_charm_target_mult_at(j, i, dice, charm_ids, scored, shown, paths))
					# Würfel-Teile neben den würfelgebundenen Charms.
					base += float(ComboPartEffects.firing_base(chip, in_combination))
					mult += float(ComboPartEffects.firing_mult(chip, in_combination))
					base += float(CharmEffects.metronome_base(i, singles, charm_ids))
					mult += float(CharmEffects.strobe_mult(t * face_triggers + f, charm_ids))
					# Material-Krit (Glas), dann der Essenz-Krit - beide in der Würfel-Substufe,
					# VOR den würfelgebundenen Charm-Krits. Ozon liest crits VOR seinem eigenen
					# Schlag, zählt sich also nie selbst mit; das Grubengas zündet an JEDEM Krit mit.
					# Härteofen: der Krit einer Seite der Stufe 3 schlägt zweimal, nie im Quadrat.
					var mat_crit := MaterialEffects.mult_crit_once_for(face_material, shown, charm_ids, level)
					for _r in MaterialEffects.payoff_repeats(level, charm_ids):
						if not is_equal_approx(mat_crit, 1.0):
							crits += 1
						mult *= mat_crit
					# Manometer: der Essenz-Krit schlägt mehrfach - je Schlag ein eigener,
					# nie einer im Quadrat (Härteofen-Grammatik). Ozon liest den Stand VOR
					# der Salve, der Tscherenkow dagegen je Schlag den frischen Energierest.
					var crits_before_essence := crits
					var spends_energy := EssenceEffects.spends_energy(essence_ids, charm_ids)
					for _e in essence_repeat:
						var ess_crit := EssenceEffects.crit_of(essence_ids, shown, crits_before_essence, ball_bonus,
							wild_eyes if i == wild else 0, charm_ids, energy,
							first_hand, volcanic, t == 0 and f == 0)
						if spends_energy and energy > 0:
							energy -= 1
						if not is_equal_approx(ess_crit, 1.0):
							crits += 1
						mult *= ess_crit
					for j in charm_ids.size():
						var die_crit := CharmEffects.die_charm_crit_at(j, i, dice, charm_ids, key, scored, shown, paths, t == 0 and f == 0)
						if not is_equal_approx(die_crit, 1.0):
							crits += 1
						mult *= die_crit
					running_values[i] = MaterialEffects.mutate_value_once(running_values[i], face_material, charm_ids, level, essence_ids, essence_repeat, 0, paths)
					# Ansteckung: der Miasma-Würfel gibt jetzt die Hälfte seiner Augen an
					# jeden anderen gewerteten Würfel ab - vor deren Zündung, also zählen
					# sie den Zuwachs schon mit. Nur die obere Seite steckt an, nie ein Glied.
					MaterialEffects.spread_miasma_once(running_values, i, scored, essence_ids, charm_ids)
					# Bestrahlung: das Radon schiebt bei JEDER Zündung Augen auf jeden
					# anderen gewerteten Würfel - dauerhaft, also auch in die Defs.
					MaterialEffects.spread_radon_once(running_values, i, scored, essence_ids, charm_ids, essence_repeat)
			# Glieder: je Würfel-Trigger das Essenz-Glied (Röntgenlicht). Jedes feuert EINMAL wie eine Zündung mit
			# getauschter Seite (nie retriggert) - noch an der Position dieses Würfels,
			# weil Krits die Reihenfolge werten. Glieder tragen ihren eingefrorenen Wert.
			var links_now: Array = essence_links_at(essence_links, t)
			for link in links_now:
				var link_value := CharmEffects.transform_value(int(link["value"]), charm_ids)
				var link_material := String(link["material"])
				var link_level := int(link.get("level", 1))
				base += link_value
				triggers += 1
				if not has_die_bonus:
					continue
				base += float(MaterialEffects.base_once_for(link_material, charm_ids, link_level, link_value))
				mult += float(MaterialEffects.mult_once_for(link_material, link_value, charm_ids, link_level))
				for j in charm_ids.size():
					base += float(CharmEffects.die_charm_base_at(j, i, key, dice, charm_ids, ctx, order, link_value, materials, participating))
					mult += float(CharmEffects.die_charm_mult_at(j, i, dice, charm_ids, ctx, link_value))
					mult += float(CharmEffects.die_charm_target_mult_at(j, i, dice, charm_ids, scored, link_value, paths))
				var link_crit := MaterialEffects.mult_crit_once_for(link_material, link_value, charm_ids, link_level)
				for _r in MaterialEffects.payoff_repeats(link_level, charm_ids):
					if not is_equal_approx(link_crit, 1.0):
						crits += 1
					mult *= link_crit
				for j in charm_ids.size():
					var link_die_crit := CharmEffects.die_charm_crit_at(j, i, dice, charm_ids, key, scored, link_value, paths)
					if not is_equal_approx(link_die_crit, 1.0):
						crits += 1
					mult *= link_die_crit
	# Krit-Teile nach allen Würfeln, vor den statischen Charms.
	for _round in 1 + combo_repeats:
		for step in ComboPartEffects.crit_steps(lit):
			crits += 1
			mult *= float(step["crit_x"])
	for j in charm_ids.size():
		base += float(CharmEffects.charm_base_bonus_at(j, key, dice, participating, charm_ids, ctx))
		mult += float(CharmEffects.mult_bonus_at(j, key, charm_ids, paths) \
			+ CharmEffects.charm_mult_bonus_at(j, key, dice, materials, charm_ids, ctx, participating, scored)) \
			+ CharmEffects.boot_mult_at(j, charm_ids, ctx)
		var static_crit := CharmEffects.charm_crit_at(j, dice, charm_ids, ctx, participating, key, scored, materials)
		if not is_equal_approx(static_crit, 1.0):
			crits += 1
		mult *= static_crit
		var second_crit := CharmEffects.charm_second_crit_at(j, charm_ids, ctx)
		if not is_equal_approx(second_crit, 1.0):
			crits += 1
		mult *= second_crit
	# Krit der Ebene hinter den Charms, vor den Expansions.
	var row_crit := row_crit_in(ctx, key)
	if not is_equal_approx(row_crit, 1.0):
		crits += 1
	mult *= row_crit
	# Expansions ganz hinten: additive Schritte, dann die Schluß-Faktoren auf die ganze Hand.
	var final_x := 1.0
	if not rig.is_empty():
		for step: Dictionary in rig["steps"]:
			base += rig_base(float(step["base"]))
			mult = (mult + float(step["mult"])) * float(step["x"])
		for step: Dictionary in rig["finals"]:
			final_x *= float(step["x"])
	# Antimaterie zählt negativ - die Basis darf trotzdem nie unter null fallen.
	return [maxf(0.0, base), mult, final_x]

## Beste Hand des Wurfs: die RANGHÖCHSTE zutreffende Kategorie (HAND_PRIORITY von
## oben nach unten, erster Treffer gewinnt). Was physisch daliegt, zählt - Punkte
## vergleichen wir bewusst NICHT mehr über Kategorien hinweg, sonst nimmt das
## Spiel bei drei Zweierpäschen ein hochgestuftes Zwei-Paare. Gedrosselte
## Kategorien werden übersprungen (die Hand rutscht zur nächsten passenden).
static func best_hand(dice: Array[int], charm_ids: Array[String] = [], is_first_hand: bool = false, materials: Array[String] = [], combo_parts: Dictionary = {}, ctx: Dictionary = {}) -> Dictionary:
	# Erkennung auf den verwandelten Werten, Wertung mit den ROHEN: score_category
	# verwandelt selbst und braucht die physischen Werte für den Wertwandel
	# (Knochen/Glas) - zweimal verwandelt käme dort die Linse als Seitenwert an.
	var key := best_key(dice, charm_ids, ctx)
	return {
		"key": key,
		"label": label_for(key),
		"mult": _total_mult(key, dice, charm_ids, materials, combo_parts, ctx),
		"score": 0.0 if key == NO_HAND else score_category(key, dice, charm_ids, is_first_hand, materials, combo_parts, ctx),
	}

## Die ranghöchste zutreffende, ungedrosselte Kombination der ROHEN Werte (NO_HAND = keine).
static func best_key(dice: Array[int], charm_ids: Array[String] = [], ctx: Dictionary = {}) -> String:
	var shown := shown_values(dice, charm_ids, ctx)
	for key: String in HAND_PRIORITY:
		if not is_throttled(key, ctx) and qualifies(key, shown, ctx, charm_ids):
			return key
	return NO_HAND

## Positionen in dice, die zur Kategorie gehören - nur diese zählen für den
## Basiswert, und nur auf ihnen wirken Seiten-Materialien. dice sind die ROHEN
## Werte: die Verwandlung UND die Essenz-Linse legt diese Funktion selbst auf.
## Immer SLOT-sortiert: Würfel triggern links nach rechts, nie in Gruppenfolge.
static func participating_indices(key: String, dice: Array[int], charm_ids: Array[String] = [], ctx: Dictionary = {}) -> Array[int]:
	dice = shown_values(dice, charm_ids, ctx)
	var legal := legal_indices(dice, ctx)
	var sub := dice if legal.size() == dice.size() else _legal_dice(dice, legal)
	# Joker auf die HÖCHSTE tragende Zahl setzen - deterministisch und in einer
	# Linie mit _best_value_with_count, das ebenfalls den höchsten Wert wählt.
	var wild := _wild_index_in(legal, ctx)
	if wild >= 0:
		sub = sub.duplicate()
		for value in range(WILD_MAX, 0, -1):
			sub[wild] = value
			if _qualifies_plain(key, sub, charm_ids):
				break
	var result: Array[int] = []
	if legal.size() == dice.size():
		# assign: die Zweige von _participating_unsorted liefern untypisierte Arrays.
		result.assign(_participating_unsorted(key, sub, charm_ids))
	else:
		# Auf der gefilterten Liste erkennen, dann die Indizes zurückrechnen.
		for k in _participating_unsorted(key, sub, charm_ids):
			result.append(legal[k])
	result.sort()
	return result

static func _participating_unsorted(key: String, dice: Array[int], charm_ids: Array[String] = []) -> Array[int]:
	match key:
		SIX_KIND:
			return _indices_for_value(dice, _best_value_with_count(dice, 6), 6)
		FIVE_KIND:
			return _indices_for_value(dice, _best_value_with_count(dice, 5), 5)
		FOUR_KIND:
			return _indices_for_value(dice, _best_value_with_count(dice, 4), 4)
		THREE_KIND:
			return _indices_for_value(dice, _best_value_with_count(dice, 3), 3)
		TWO_PAIR:
			# Genau zwei Paare: liegen drei (das dritte gesperrt), zählen die beiden höchsten.
			var result: Array[int] = []
			for value in _highest_values_with_count(dice, 2, 2):
				result.append_array(_indices_for_value(dice, value, 2))
			return result
		TWO_KIND:
			return _indices_for_value(dice, _best_value_with_count(dice, 2), 2)
		FOUR_KIND_AND_PAIR:
			var pair := _find_count_and_other_count(dice, 4, 2)
			return _indices_for_value(dice, pair[0], 4) + _indices_for_value(dice, pair[1], 2)
		FULL_HOUSE:
			var pair := _find_count_and_other_count(dice, 3, 2)
			return _indices_for_value(dice, pair[0], 3) + _indices_for_value(dice, pair[1], 2)
		DOUBLE_THREE_KIND:
			var pair := _find_two_groups_with_at_least(dice, 3)
			return _indices_for_value(dice, pair[0], 3) + _indices_for_value(dice, pair[1], 3)
		THREE_PAIRS:
			var result: Array[int] = []
			for value in _values_with_count_at_least(dice, 2):
				result.append_array(_indices_for_value(dice, value, 2))
			return result
		SMALL_STRAIGHT:
			return _indices_for_straight(dice, 5, charm_ids)
		LARGE_STRAIGHT:
			return _indices_for_straight(dice, 6, charm_ids)
	return []

## Fumble-Regel: ein Neuwurf ist sicher, wenn seine ranghöchste Kombination höher steht
## ODER seine beste Kombination mehr Punkte bringt als die beste liegende (auch eine tiefere).
## Für den Rang zählt auch eine gedrosselte Kombination.
## old_ctx trägt, was an den Würfeln VOR dem Neuwurf hing (wie old_materials).
static func is_strictly_better(new_dice: Array[int], old_dice: Array[int], charm_ids: Array[String] = [], new_materials: Array[String] = [], old_materials: Array[String] = [], combo_parts: Dictionary = {}, ctx: Dictionary = {}, old_ctx: Dictionary = {}, is_first_hand: bool = false) -> bool:
	ctx = safe_ctx(ctx)
	old_ctx = safe_ctx(old_ctx)
	var new_options := hand_options(new_dice, charm_ids, is_first_hand, new_materials, combo_parts, ctx)
	var old_options := hand_options(old_dice, charm_ids, is_first_hand, old_materials, combo_parts, ctx if old_ctx.is_empty() else old_ctx)
	return options_beat(new_options, old_options, lying_rank(new_dice, charm_ids, ctx),
		lying_rank(old_dice, charm_ids, ctx if old_ctx.is_empty() else old_ctx))

## Rang der ranghöchsten liegenden Kombination, gedrosselte eingeschlossen.
static func lying_rank(dice: Array[int], charm_ids: Array[String] = [], ctx: Dictionary = {}) -> int:
	var keys := qualifying_keys(shown_values(dice, charm_ids, ctx), ctx, charm_ids, true)
	return hand_rank(keys[0]) if not keys.is_empty() else HAND_PRIORITY.size()

## Der ctx für Fumble-Vergleich und Neuwurf-Chance: ohne Expansion-Schritte, Schluß-Faktoren, Rekursion und Drehtür
## (sie wüchse mit jedem Neuwurf und machte ihn sicher). Beide Lagen werfen ihr eigenes Licht.
static func safe_ctx(ctx: Dictionary) -> Dictionary:
	if int(ctx.get(CharmEffects.CTX_REROLLED_EYES, 0)) != 0:
		ctx = ctx.duplicate()
		ctx.erase(CharmEffects.CTX_REROLLED_EYES)
	if ctx.has(CTX_LIGHT):
		ctx = ctx.duplicate()
		ctx.erase(CTX_LIGHT)
	if not ctx.has(CTX_RIG) or bool(ctx.get(CTX_RIG_SAFE, false)):
		return ctx
	var out := ctx.duplicate()
	out[CTX_RIG_SAFE] = true
	return out

## Zündungen je gewertetem Platz (beide Achsen, mit weitergegebenem Quarz) und die Quarz-Treffer der
## Hand: Grundlage, auf der GameRun.roll_hand_chance Threading und Rekursion würfelt.
## {order, counts: {slot: n}, hits}.
static func firing_counts(key: String, raw: Array[int], charm_ids: Array[String], materials: Array[String], combo_parts: Dictionary, ctx: Dictionary) -> Dictionary:
	var shape := hand_shape(key, raw, charm_ids, ctx)
	ctx = counted_ctx(ctx, shape["order"], charm_ids)
	var dice: Array[int] = shape["dice"]
	var order: Array[int] = shape["order"]
	var participating: Array[int] = shape["participating"]
	var paths := paths_in(ctx)
	var hits: Array = []
	var passed := {}
	var rig := rig_of(ctx)
	if rig != null:
		var passing := quartz_passing(order, materials, ctx, rig, charm_ids)
		hits = passing["hits"]
		passed = passing["passed"]
	var energy := maxi(0, int(ctx.get(CTX_ENERGY, 0)))
	var chip := ComboPartEffects.merged_chip(ComboPartEffects.lit_sockets(combo_parts, light_start(ctx, key), paths), energy)
	var ends := ComboPartEffects.combo_ends(order, participating)
	var essences := essences_in(ctx)
	var at_boss := bool(ctx.get(CTX_AT_BOSS, false))
	var block_hands := int(ctx.get(CTX_BLOCK_HANDS, 0))
	var has_die_bonus := not materials.is_empty() or not charm_ids.is_empty() \
		or not essences.is_empty() or not passed.is_empty() or ComboPartEffects.has_die_parts(chip)
	var counts := {}
	for i in order:
		if not has_die_bonus:
			counts[i] = 1
			continue
		var essence_ids := EssenceEffects.set_at(essences, i)
		var die_triggers := MaterialEffects.die_trigger_count(i, charm_ids, int(shape["echo_slot"]), essence_ids, at_boss,
			EssenceEffects.extra_activations(i, order, essences, charm_ids, dice, block_hands, paths)
				+ CharmEffects.extra_die_triggers(equal_faces_for(ctx, i), charm_ids, paths, key, participating.has(i)), order.size(),
			int(shape["tail_slot"]), participating.has(i), chip, ends.x, ends.y, paths)
		var face_triggers := MaterialEffects.face_trigger_count(dice[i], charm_ids,
			int(passed.get(i, 0)) + quartz_extra(materials, i, ctx, charm_ids), essence_ids, paths, CharmEffects.sixes_before(i, order, dice))
		counts[i] = die_triggers * face_triggers
	return {"order": order, "counts": counts, "hits": hits}

## Die Fumble-Regel auf fertigen Optionen.
## new_rank/old_rank: lying_rank beider Lagen (-1 = aus den Optionen, also ohne Drossel).
static func options_beat(new_options: Array[Dictionary], old_options: Array[Dictionary], new_rank := -1, old_rank := -1) -> bool:
	var new_open := int(new_options[0]["rank"]) if not new_options.is_empty() else HAND_PRIORITY.size()
	var old_open := int(old_options[0]["rank"]) if not old_options.is_empty() else HAND_PRIORITY.size()
	var new_top := new_open if new_rank < 0 else mini(new_rank, new_open)
	var old_top := old_open if old_rank < 0 else mini(old_rank, old_open)
	# Ein höherer Rang ist sicher, auch gedrosselt; ungedrosselt nur, wenn die Lage wertet.
	if new_top < old_top and (new_top < new_open or top_score(new_options) > 0):
		return true
	if top_score(new_options) <= 0:
		return false
	return old_options.is_empty() or top_score(new_options) > top_score(old_options)

## Jede zutreffende, nicht gedrosselte Kategorie des Wurfs, ranghöchste zuerst:
## {key, label, rank, score, participating}. Eintrag 0 ist best_hand.
static func hand_options(dice: Array[int], charm_ids: Array[String] = [], is_first_hand: bool = false, materials: Array[String] = [], combo_parts: Dictionary = {}, ctx: Dictionary = {}) -> Array[Dictionary]:
	var shown := shown_values(dice, charm_ids, ctx)
	var out: Array[Dictionary] = []
	if not ctx.has(CTX_LIGHT):
		ctx = ctx.merged({CTX_LIGHT: best_key(dice, charm_ids, ctx)})
	for key in HAND_PRIORITY:
		if is_throttled(key, ctx) or not qualifies(key, shown, ctx, charm_ids):
			continue
		out.append({
			"key": key,
			"label": label_for(key),
			"rank": hand_rank(key),
			"score": score_category(key, dice, charm_ids, is_first_hand, materials, combo_parts, ctx),
			"participating": participating_indices(key, dice, charm_ids, ctx),
		})
	return out

## Höchste Punktzahl unter den Optionen (0 = keine).
static func top_score(options: Array[Dictionary]) -> float:
	var top := 0.0
	for option in options:
		top = maxf(top, float(option["score"]))
	return top

## Rangplatz einer Kategorie in HAND_PRIORITY (kleiner = ranghöher); unbekannte
## Keys stehen hinter allem.
static func hand_rank(key: String) -> int:
	var index := HAND_PRIORITY.find(key)
	return index if index >= 0 else HAND_PRIORITY.size()

## Für die Kombinationsbildung zählt nur die LETZTE Ziffer (1, 11, 21 -> 1);
## der volle Wert zählt weiterhin für die Punkte.
static func _digit(value: int) -> int:
	return value % 10

static func _counts(dice: Array[int]) -> Dictionary:
	var result := {}
	for value in dice:
		var d := _digit(value)
		result[d] = result.get(d, 0) + 1
	return result

## Kombinationsziffer einer Gruppe mit mindestens n Würfeln - die des Würfels
## mit dem höchsten echten Wert (punktträchtigste Gruppe gewinnt). -1 = keine.
static func _best_value_with_count(dice: Array[int], n: int) -> int:
	var counts := _counts(dice)
	var best_digit := -1
	var best_value := -1
	for i in dice.size():
		var d := _digit(dice[i])
		if counts.get(d, 0) >= n and dice[i] > best_value:
			best_value = dice[i]
			best_digit = d
	return best_digit

static func _has_count_at_least(dice: Array[int], n: int) -> bool:
	for count in _counts(dice).values():
		if count >= n:
			return true
	return false

static func _count_groups_with_at_least(dice: Array[int], n: int) -> int:
	var qualifying := 0
	for count in _counts(dice).values():
		if count >= n:
			qualifying += 1
	return qualifying

static func _has_two_groups_with_at_least(dice: Array[int], n: int) -> bool:
	return _count_groups_with_at_least(dice, n) >= 2

static func _has_count_and_other_count(dice: Array[int], n: int, other_n: int) -> bool:
	var counts := _counts(dice)
	for value in counts:
		if counts[value] < n:
			continue
		for other_value in counts:
			if other_value != value and counts[other_value] >= other_n:
				return true
	return false

## Straßen laufen auf dem ZIFFERNRING 0-9: length aufeinanderfolgende Positionen,
## Start beliebig, Umlauf über die 0 erlaubt (8,9,10,21,22,23 -> 8,9,0,1,2,3 ist
## eine große Straße). 11-12-13-14-15 gilt weiter wie 1-2-3-4-5. Mit Zahnlücke
## genügen length Ziffern in einem Fenster von length+1 - genau ein Loch.
const DIGIT_RING := 10

static func _has_straight_of_length(dice: Array[int], length: int, charm_ids: Array[String] = []) -> bool:
	return not _straight_digits(dice, length, charm_ids).is_empty()

## Die Ziffern der ersten passenden Straße in Ringfolge ([] = keine).
static func _straight_digits(dice: Array[int], length: int, charm_ids: Array[String] = []) -> Array[int]:
	if length <= 0:
		return []
	var unique := {}
	for value in dice:
		unique[_digit(value)] = true
	# Erst lückenlos - ein volles Fenster gewinnt immer vor einem gelochten.
	var plain := _straight_window(unique, length, length)
	if not plain.is_empty() or not CharmEffects.straight_gap_allowed(charm_ids):
		return plain
	return _straight_window(unique, length, length + 1)

## Erstes Fenster aus span Ringpositionen, in dem mindestens length Ziffern
## liegen - geliefert werden genau diese Ziffern in Ringfolge.
static func _straight_window(unique: Dictionary, length: int, span: int) -> Array[int]:
	if span > DIGIT_RING:
		return []
	for start in DIGIT_RING:
		var found: Array[int] = []
		for step in span:
			var d := (start + step) % DIGIT_RING
			if unique.has(d):
				found.append(d)
		if found.size() >= length:
			return found.slice(0, length)
	return []

## Erste n Indizes mit der Kombinationsziffer digit.
static func _indices_for_value(dice: Array[int], digit: int, n: int) -> Array[int]:
	var result: Array[int] = []
	for i in dice.size():
		if _digit(dice[i]) == digit:
			result.append(i)
			if result.size() >= n:
				break
	return result

## Wie _has_count_and_other_count, liefert aber [value, other_value].
static func _find_count_and_other_count(dice: Array[int], n: int, other_n: int) -> Array[int]:
	var counts := _counts(dice)
	for value in counts:
		if counts[value] < n:
			continue
		for other_value in counts:
			if other_value != value and counts[other_value] >= other_n:
				return [value, other_value]
	return [0, 0]

## Wie _has_two_groups_with_at_least, liefert aber die beiden Werte.
static func _find_two_groups_with_at_least(dice: Array[int], n: int) -> Array[int]:
	var counts := _counts(dice)
	var found: Array[int] = []
	for value in counts:
		if counts[value] >= n:
			found.append(value)
			if found.size() >= 2:
				break
	return found

static func _values_with_count_at_least(dice: Array[int], n: int) -> Array[int]:
	var counts := _counts(dice)
	var found: Array[int] = []
	for value in counts:
		if counts[value] >= n:
			found.append(value)
	return found

## Die limit Kombinationsziffern mit mindestens n Würfeln, deren höchster Würfel am größten ist.
static func _highest_values_with_count(dice: Array[int], n: int, limit: int) -> Array[int]:
	var found := _values_with_count_at_least(dice, n)
	if found.size() <= limit:
		return found
	var top := {}
	for value in dice:
		top[_digit(value)] = maxi(value, int(top.get(_digit(value), value)))
	found.sort_custom(func(a: int, b: int) -> bool: return int(top[a]) > int(top[b]))
	return found.slice(0, limit)

## Je ein Index pro Ziffer der ersten passenden Straße; Duplikate bleiben außen
## vor, ein Loch (Zahnlücke) wird schlicht übersprungen.
static func _indices_for_straight(dice: Array[int], length: int, charm_ids: Array[String] = []) -> Array[int]:
	var first_index_of := {}
	for i in dice.size():
		var d := _digit(dice[i])
		if not first_index_of.has(d):
			first_index_of[d] = i
	var result: Array[int] = []
	for d in _straight_digits(dice, length, charm_ids):
		result.append(int(first_index_of[d]))
	return result
